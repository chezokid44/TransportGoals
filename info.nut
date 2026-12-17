require("version.nut");

class FTransportGoals extends GSInfo {
	function GetAuthor()		{ return "Chezokid"; }
	function GetName()			{ return "TransportGoals"; }
	function GetDescription() 	{ return "Goal: Have a high ratio of cargo delivered / vehicle"; }
	function GetVersion()		{ return SELF_VERSION; }
	function GetDate()			{ return "2026-12-17"; }
	function CreateInstance()	{ return "TransportGoals"; }
	function GetShortName()		{ return "CHTG"; }
	function GetAPIVersion()	{ return "14"; }
	function GetUrl()			{ return "https://github.com/chezokid44/TransportGoals"; }

	function GetSettings() {
		AddSetting({name = "cargo_goal", description = "Goal type: deliver an amount of a specific cargo type within 3 months (off = cargo per vehicle)", easy_value = 0, medium_value = 0, hard_value = 0, custom_value = 0, flags = CONFIG_BOOLEAN});
		AddSetting({name = "cargo_goal_step", description = "Cargo type goal: starting amount, and how much it rises after each goal", easy_value = 300, medium_value = 500, hard_value = 1000, custom_value = 500, flags = CONFIG_NONE, min_value = 50, max_value = 100000, step_size = 50});
		AddSetting({name = "log_level", description = "Debug: Log level (higher = print more)", easy_value = 1, medium_value = 1, hard_value = 1, custom_value = 1, flags = CONFIG_INGAME, min_value = 1, max_value = 3});
	}
}

RegisterGS(FTransportGoals());


