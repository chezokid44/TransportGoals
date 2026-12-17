function TransportGoals::UpdateGoalList()
{
	// Was a previous game loaded from a save game?
	if (this._loaded_data != null) {
		// Load company data from the save game
		foreach (_, company_table in this._loaded_data)
		{
			if (company_table.company != null) {
				GSLog.Info("Loading data for company " + GSCompany.GetName(company_table.company));
				this._per_company.append(
					CompanyData.CreateFromTable(company_table)
				);
			}
		}

		this._loaded_data = null; // clear loaded data

	}

	// Loop over all possibly company IDs
	for(local c = GSCompany.COMPANY_FIRST; c < GSCompany.COMPANY_LAST; c++)
	{
		// Has goals already been set up for this company?
		local existing = null;
		local existing_index = 0;
		foreach(company_data in this._per_company)
		{
			if (company_data._company == c) {
				existing = company_data;
				break;
			}
			existing_index++;
		}


		// Does the company exist in the game?
		if (GSCompany.ResolveCompanyID(c) == GSCompany.COMPANY_INVALID) {
			if (existing != null) {
				// Remove data for no longer existing company (and its HQ sign)
				if (existing._hq_sign != null && GSSign.IsValidSign(existing._hq_sign)) GSSign.RemoveSign(existing._hq_sign);
				this._per_company.remove(existing_index);
			}
			continue;
		}

		// If the company can be resolved and exist (goals has been setup) => don't do anything
		if (existing != null) continue;

		// Company goals has not yet been setup for this company
		local company_data = CompanyData(c);
		company_data._goal_value = GetGoalStepSize();
		company_data.CreateGoal();

		this._per_company.append(company_data);
	}
}

// Has any goals been fulfilled?
function TransportGoals::ScanGoals()
{
	foreach(company_data in this._per_company)
	{
		UpdateHQSign(company_data);

		// Cargo type goals are checked once a month in ScanCargoGoals()
		if (IsCargoMode() && company_data._cargo != null) continue;

		local delivered = GSCompany.GetQuarterlyCargoDelivered(company_data._company, GSCompany.CURRENT_QUARTER + 1	);
		local veh_list = GSVehicleList();
		veh_list.Valuate(GSVehicle.GetOwner);
		veh_list.KeepValue(company_data._company);
		local veh_count = veh_list.Count();

		company_data._vehicle_count_average = (company_data._vehicle_count_average * 5 + veh_count * 100) / 6;

		local cargo_per_veh = company_data._vehicle_count_average == 0 ? 0 :
			delivered * 100 / company_data._vehicle_count_average;

		GSLog.Info("Cargo/Vehicle for " + GSCompany.GetName(company_data._company) + ": " + cargo_per_veh);

		if (cargo_per_veh > company_data._goal_value) {
			// Goal has been fulfilled
			GSGoal.Remove(company_data._goal_id);
			company_data._goal_value += GOAL_STEP_SIZE;
			company_data.CreateGoal();
			GSLog.Info("Goal fulfilled for company " + GSCompany.GetName(company_data._company) + ".");
		}
	}
}

// Called at the start of each month when cargo type goals are enabled:
// records last month's deliveries of each company's goal cargo and checks
// whether the amount over the last CARGO_GOAL_MONTHS months meets the goal.
function TransportGoals::ScanCargoGoals()
{
	foreach(company_data in this._per_company)
	{
		if (company_data._cargo == null) continue;

		if (!GSCargo.IsValidCargo(company_data._cargo)) {
			// Cargo disappeared (e.g. NewGRF change) => pick a new one
			GSGoal.Remove(company_data._goal_id);
			company_data._cargo = null;
			company_data.CreateGoal();
			continue;
		}

		local delivered = company_data.CollectCargoDelivered(true);
		company_data._cargo_history.append(delivered);
		while (company_data._cargo_history.len() > CARGO_GOAL_MONTHS) company_data._cargo_history.remove(0);

		local total = company_data.GetCargoDeliveredInPeriod();
		GSLog.Info(GSCargo.GetCargoLabel(company_data._cargo) + " delivered by " +
				GSCompany.GetName(company_data._company) + " in the last " +
				company_data._cargo_history.len() + " month(s): " + total + " / " + company_data._goal_value);

		if (total >= company_data._goal_value) {
			// Goal has been fulfilled => raise the target and pick a different cargo
			GSGoal.Remove(company_data._goal_id);
			company_data.CollectCargoDelivered(false); // stop monitoring the old cargo

			local old_cargo = company_data._cargo;
			company_data._goal_value += GetGoalStepSize();
			company_data._cargo = PickRandomCargo(old_cargo);
			company_data._cargo_history = [];
			company_data.CollectCargoDelivered(true); // start monitoring the new cargo
			company_data.CreateGoal();

			GSLog.Info("Cargo goal fulfilled for company " + GSCompany.GetName(company_data._company) + ".");
		} else {
			company_data.UpdateGoalProgress();
		}
	}
}
