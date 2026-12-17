GOAL_STEP_SIZE <- 5;
CARGO_GOAL_MONTHS <- 3; // length of the delivery period used by cargo type goals
require("version.nut"); // get SELF_VERSION

// Is the "deliver a specific cargo type" goal mode switched on?
function IsCargoMode()
{
	return GSController.GetSetting("cargo_goal") == 1;
}

// How much the goal grows each time it is fulfilled
function GetGoalStepSize()
{
	if (IsCargoMode()) {
		local step = GSController.GetSetting("cargo_goal_step");
		return step > 0 ? step : 500;
	}
	return GOAL_STEP_SIZE;
}

// Pick a random cargo type that can be delivered somewhere on the map.
// exclude: cargo to avoid (e.g. the previous goal's cargo), or null.
function PickRandomCargo(exclude)
{
	local candidates = [];
	foreach (cargo, _ in GSCargoList()) {
		if (cargo == exclude) continue;

		local accepted_by_towns = GSCargo.GetTownEffect(cargo) != GSCargo.TE_NONE;
		local accepted_by_industries = !GSIndustryList_CargoAccepting(cargo).IsEmpty();
		if (accepted_by_towns || accepted_by_industries) candidates.append(cargo);
	}

	if (candidates.len() == 0) {
		// Nothing else available, keep the old cargo if there was one
		return (exclude != null && GSCargo.IsValidCargo(exclude)) ? exclude : null;
	}
	return candidates[GSBase.RandRange(candidates.len())];
}

class CompanyData
{
	_company = null;
	_goal_id = null;
	_goal_value = null;
	_vehicle_count_average = 0; // average * 100
	_transported = 0;
	_hq_sign = null; // sign id of the sign sitting ontop of the HQ

	// Cargo type goal mode
	_cargo = null;          // cargo type the company has to deliver
	_cargo_history = null;  // amounts delivered in the last completed months (oldest first)

	constructor(company)
	{
		this._company = company;
		this._goal_id = null;
		this._goal_value = null;
		this._vehicle_count_average = 0;
		this._transported = 0;
		this._hq_sign = null;
		this._cargo = null;
		this._cargo_history = [];
	}

	function CreateGoal();
	function CollectCargoDelivered(keep_monitoring);
	function GetCargoDeliveredInPeriod();
	function UpdateGoalProgress();

	// For save/load
	function SaveToTable();
	function CreateFromTable(table);
}

function CompanyData::CreateGoal()
{
	if (IsCargoMode()) {
		if (this._cargo == null || !GSCargo.IsValidCargo(this._cargo)) {
			this._cargo = PickRandomCargo(null);
			this._cargo_history = [];
			// Start the cargo monitors for the new cargo
			this.CollectCargoDelivered(true);
		}

		if (this._cargo == null) {
			GSLog.Warning("No deliverable cargo found, falling back to the cargo per vehicle goal");
			this._goal_id =
				GSGoal.New(this._company, GSText(GSText.STR_GOAL, this._goal_value), GSGoal.GT_NONE, 0);
			return;
		}

		GSLog.Info("Cargo goal for " + GSCompany.GetName(this._company) + ": " +
				this._goal_value + " " + GSCargo.GetCargoLabel(this._cargo));
		this._goal_id = GSGoal.New(this._company,
				GSText(GSText.STR_CARGO_GOAL, this._cargo, this._goal_value), GSGoal.GT_NONE, 0);
		this.UpdateGoalProgress();
	} else {
		this._goal_id =
			GSGoal.New(this._company, GSText(GSText.STR_GOAL, this._goal_value), GSGoal.GT_NONE, 0);
	}
}

// Read how much of this company's goal cargo has been delivered (to towns and
// industries) since the last call. keep_monitoring = false stops the monitors.
function CompanyData::CollectCargoDelivered(keep_monitoring)
{
	if (this._cargo == null) return 0;

	local total = 0;
	foreach (town, _ in GSTownList()) {
		local amount = GSCargoMonitor.GetTownDeliveryAmount(this._company, this._cargo, town, keep_monitoring);
		if (amount > 0) total += amount; // -1 means invalid input
	}
	foreach (industry, _ in GSIndustryList_CargoAccepting(this._cargo)) {
		local amount = GSCargoMonitor.GetIndustryDeliveryAmount(this._company, this._cargo, industry, keep_monitoring);
		if (amount > 0) total += amount;
	}
	return total;
}

// Total delivered over the last CARGO_GOAL_MONTHS completed months
function CompanyData::GetCargoDeliveredInPeriod()
{
	local total = 0;
	foreach (amount in this._cargo_history) total += amount;
	return total;
}

function CompanyData::UpdateGoalProgress()
{
	if (this._goal_id == null || this._cargo == null) return;
	GSGoal.SetProgress(this._goal_id,
			GSText(GSText.STR_CARGO_PROGRESS, this.GetCargoDeliveredInPeriod(), this._goal_value));
}

function CompanyData::SaveToTable()
{
	local result = {
		company = this._company,
		goal_id = this._goal_id,
		goal_value = this._goal_value,
		vehicle_count_average = this._vehicle_count_average,
		transported = this._transported,
		hq_sign = this._hq_sign,
		cargo = this._cargo,
		cargo_history = this._cargo_history,
	};

	return result;
}

function CompanyData::CreateFromTable(table)
{
	local result = CompanyData(table.company);

	result._goal_id = table.goal_id;
	result._goal_value = table.goal_value;
	result._vehicle_count_average = table.vehicle_count_average;
	result._transported = table.transported;
	result._hq_sign = table.hq_sign;
	// Added in version 2
	result._cargo = ("cargo" in table) ? table.cargo : null;
	result._cargo_history = ("cargo_history" in table && table.cargo_history != null) ? table.cargo_history : [];

	return result;
}

class TransportGoals extends GSController
{
	_per_company = null;

	_loaded_data = null; // assigned when loading a save game
	_loaded_from_version = null; // assigned when loading a save game


	constructor()
	{
		_per_company = [];
	}

	function Save();
	function Load();
}

require("goals.nut");
require("comp_hq.nut");
require("save_load.nut");

function TransportGoals::Start()
{
	this.UpdateGoalList();

	GSLog.Info("Setup Done")
	if (IsCargoMode()) GSLog.Info("Cargo type goals are enabled");

	this.Sleep(1);

	local last_goal_setup = GSDate.GetCurrentDate();
	local last_month = GSDate.GetMonth(last_goal_setup);
	while(true) {
		local loop_start_tick = GSController.GetTick();
		this.HandleEvents();

		local current_date = GSDate.GetCurrentDate();
		if(current_date > last_goal_setup + 30)
		{
			// Check goals setup once a month to fix problems when events has been lost
			//GSLog.Info("Checking goal setup");
			this.UpdateGoalList();
			last_goal_setup = current_date;
		}

		local current_month = GSDate.GetMonth(current_date);
		if (current_month != last_month) {
			last_month = current_month;
			if (IsCargoMode()) this.ScanCargoGoals();
		}

		this.ScanGoals();

		local ticks_used = GSController.GetTick() - loop_start_tick;
		this.Sleep(max(1, 5 * 74 - ticks_used)); // 5 ticks per second, 74 ticks per second is the default game speed
	}


}

// Helper function to get the maximum of two values
function max(x1, x2)
{
	return x1 > x2 ? x1 : x2;
}


function TransportGoals::HandleEvents()
{
	if(GSEventController.IsEventWaiting())
	{
		local ev = GSEventController.GetNextEvent();

		if(ev == null)
			return;

		local ev_type = ev.GetEventType();
		if(ev_type == GSEvent.ET_COMPANY_NEW ||
				ev_type == GSEvent.ET_COMPANY_BANKRUPT ||
				ev_type == GSEvent.ET_COMPANY_MERGER)
		{
			GSLog.Info("A company was created/bankrupt/merged => update goal list");

			// Update the goal list when:
			// - a new company has been created
			// - a company has gone bankrupt
			// - a company has been bought by another company
			this.UpdateGoalList();
		}
	}
}

