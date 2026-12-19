-- RMH TTT - "Admin" settings page backend (the page itself is cl_admin.lua).
-- The server decides which settings the page shows and sends their current values, because most TTT server
-- convars (karma, credits, round times) are not replicated to clients. Changes go through RMHTTT_SetCVar
-- (sh_core.lua), which checks R.CanConfigure and the convar prefix whitelist. Round actions go through
-- RMHTTT_AdminAction with a fixed list of actions, also R.CanConfigure-only.

local R = RMHTTT
R.Admin = R.Admin or {}
local A = R.Admin

-- {convar, label, type ("b" on/off, "i" whole number, "f" decimal), min, max, decimals}
A.Sections = {
	{"Round", {
		{"ttt_roundtime_minutes", "Round length (minutes)", "i", 1, 60},
		{"ttt_preptime_seconds", "Preparation time (seconds)", "i", 0, 120},
		{"ttt_firstpreptime", "Preparation time on a new map (seconds)", "i", 0, 300},
		{"ttt_posttime_seconds", "Time after a round ends (seconds)", "i", 0, 120},
		{"ttt_haste", "Haste mode (deaths add time, round starts short)", "b"},
		{"ttt_haste_starting_minutes", "Haste: starting time (minutes)", "i", 1, 30},
		{"ttt_haste_minutes_per_death", "Haste: minutes added per death", "f", 0, 5, 1},
		{"ttt_round_limit", "Rounds per map", "i", 1, 30},
		{"ttt_time_limit_minutes", "Minutes per map", "i", 5, 300},
		{"ttt_minimum_players", "Players needed to start a round", "i", 1, 32},
		{"rmh_postround_dm", "Damage and kills after the round ends", "b"},
		{"ttt_postround_dm", "TTT: free-for-all after the round ends (only used when the RMH setting above is off)", "b"},
	}},
	{"Karma", {
		{"ttt_karma", "Karma enabled", "b"},
		{"ttt_karma_strict", "Strict karma (harsher damage penalty)", "b"},
		{"ttt_karma_starting", "Starting karma", "i", 0, 2000},
		{"ttt_karma_max", "Maximum karma", "i", 100, 2000},
		{"ttt_karma_clean_bonus", "Bonus karma for a clean round", "i", 0, 200},
		{"ttt_karma_persist", "Keep karma across reconnects and map changes", "b"},
		{"ttt_karma_low_autokick", "Kick players whose karma drops too low", "b"},
		{"ttt_karma_low_amount", "Low karma threshold", "i", 0, 1000},
		{"ttt_karma_low_ban", "Ban instead of kick for low karma", "b"},
	}},
	{"Credits", {
		{"ttt_credits_starting", "Traitor starting credits", "i", 0, 20},
		{"ttt_det_credits_starting", "Detective starting credits", "i", 0, 20},
		{"ttt_credits_award_pct", "Share of innocents dead before traitors earn credits", "f", 0, 1, 2},
		{"ttt_credits_award_size", "Credits per traitor award", "i", 0, 10},
		{"ttt_credits_award_repeat", "Traitor award repeats", "b"},
		{"ttt_credits_detectivekill", "Credits for a traitor who kills a detective", "i", 0, 10},
		{"ttt_det_credits_traitorkill", "Credits for a detective who kills a traitor", "i", 0, 10},
		{"ttt_det_credits_traitordead", "Detective credits whenever a traitor dies", "i", 0, 10},
	}},
	{"Role distribution", {
		{"ttt_traitor_pct", "Share of players who are traitors", "f", 0, 1, 2},
		{"ttt_traitor_max", "Most traitors per round", "i", 1, 32},
		{"ttt_detective_pct", "Share of players who are detectives", "f", 0, 1, 2},
		{"ttt_detective_max", "Most detectives per round", "i", 0, 32},
		{"ttt_detective_min_players", "Players needed for a detective", "i", 1, 32},
		{"ttt_detective_karma_min", "Karma needed to be detective", "i", 0, 2000},
		{"ttt_randomnewroles", "Special roles: 0 off, 1 random, 2 one per round", "i", 0, 2},
		{"rmh_roles_traitor_special_pct", "Most traitors with a special role (share)", "f", 0, 1, 2},
		{"rmh_roles_innocent_special_pct", "Most players with a special innocent role (share)", "f", 0, 1, 2},
		{"rmh_roles_neutral_pct", "Most players with a neutral/killer role (share)", "f", 0, 1, 2},
		{"rmh_roles_neutral_max", "Most neutral/killer roles per round", "i", 0, 8},
	}},
	{"Gameplay", {
		{"rmh_sprint_enabled", "Sprinting", "b"},
		{"rmh_sprint_speed", "Sprint speed bonus (0.5 = 50% faster)", "f", 0, 2, 2},
		{"ttt_no_nade_throw_during_prep", "No grenades during preparation", "b"},
		{"ttt_allow_discomb_jump", "Allow discombobulator jumps", "b"},
		{"ttt_spec_prop_control", "Spectators can possess props", "b"},
		{"ttt_ragdoll_pinning", "Traitors can pin bodies to walls", "b"},
		{"ttt_ragdoll_pinning_innocents", "Innocents can pin bodies too", "b"},
		{"ttt_weapon_carrying", "Magneto-stick can carry weapons", "b"},
		{"ttt_teleport_telefrags", "Teleporting onto a player kills them", "b"},
		{"ttt_voice_drain", "Voice chat drains a battery", "b"},
		{"ttt_idle_limit", "Seconds idle before moving to spectator", "i", 0, 600},
		{"ttt_namechange_kick", "Kick players who change name mid-round", "b"},
		{"ttt_death_panel_damage_taken", "Death panel shows the damage taken", "b"},
		{"ttt_fortnite_buildings_limit", "Fortnite builder: pieces per round (-1 = unlimited)", "i", -1, 200},
		{"ttt_debug_preventwin", "Rounds never end (for testing)", "b"},
	}},
	{"Randomat", {
		{"ttt_randomat_auto", "Start a random event every round", "b"},
		{"ttt_randomat_auto_chance", "Chance of that event", "f", 0, 1, 2},
	}},
	{"Weapon tuning", {
		{"rmh_gun_damage_scale", "Gun damage (1 = normal, 0.8 = about 25% longer to kill; AWP and one-shot guns excluded)", "f", 0.1, 1, 2},
		{"rmh_katana_speed", "Genji's Katana: move speed multiplier", "f", 1, 2, 2},
		{"rmh_katana_dash_cooldown", "Genji's Katana: dash recharge (seconds)", "i", 1, 60},
		{"rmh_katana_dash_distance", "Genji's Katana: dash distance (0 = no dash)", "i", 0, 1000},
		{"rmh_katana_dash_damage", "Genji's Katana: dash damage per player", "i", 0, 200},
		{"rmh_rpg_spare_rockets", "RPG: rockets in reserve (tube starts empty)", "i", 0, 10},
		{"rmh_stungun_paralyze", "Stungun: paralysis (seconds)", "i", 1, 30},
		{"rmh_stungun_mute", "Stungun: mute (seconds)", "i", 0, 60},
		{"rmh_superdiscomb_force", "Super Discombobulator: push strength", "i", 0, 5000},
		{"rmh_gravnade_time", "Grav Nade: float time (seconds)", "i", 1, 30},
		{"rmh_melon_damage", "Melon Launcher: damage", "i", 0, 1000},
		{"rmh_melon_radius", "Melon Launcher: blast radius", "i", 0, 1000},
		{"rmh_cannibal_heal", "Cannibalism: health per body", "i", 0, 200},
		{"rmh_minifier_health", "Minifier: share of health kept", "f", 0.1, 1, 2},
		{"rmh_mimic_min", "Mimic Spawner: fewest mimics", "i", 1, 100},
		{"rmh_mimic_max", "Mimic Spawner: most mimics", "i", 1, 100},
	}},
}

-- one "Roles" section built from Town of Terror's registered roles (ttt_<role>_enabled/_chance/_min_players)
local function RoleSection()
	local items = {}
	local roles = {}
	for id, rd in pairs(TOT_ROLES or {}) do
		if isnumber(id) and istable(rd) and rd.name_lower then roles[#roles + 1] = rd end
	end
	table.sort(roles, function(a, b) return tostring(a.name) < tostring(b.name) end)
	for _, rd in ipairs(roles) do
		local base = "ttt_" .. rd.name_lower .. "_"
		local name = tostring(rd.name or rd.name_lower)
		items[#items + 1] = {base .. "enabled", name .. ": enabled", "b", group = name}
		items[#items + 1] = {base .. "chance", name .. ": chance per round", "f", 0, 1, 2, group = name}
		items[#items + 1] = {base .. "min_players", name .. ": players needed", "i", 0, 32, group = name}
	end
	return {"Roles", items}
end

if SERVER then
	util.AddNetworkString("RMHTTT_AdminRequest")
	util.AddNetworkString("RMHTTT_AdminData")
	util.AddNetworkString("RMHTTT_AdminAction")

	function A.Snapshot()
		local out = {}
		local sections = table.Copy(A.Sections)
		sections[#sections + 1] = RoleSection()
		for _, sec in ipairs(sections) do
			local list = {}
			for _, it in ipairs(sec[2]) do
				local cv = GetConVar(it[1])
				if cv and R.IsEditableCVar(it[1]) then
					list[#list + 1] = {c = it[1], l = it[2], t = it[3], mn = it[4], mx = it[5], d = it[6], v = cv:GetString(), def = cv:GetDefault(), g = it.group}
				end
			end
			if #list > 0 then out[#out + 1] = {title = sec[1], items = list} end
		end
		return out
	end

	local function Send(ply)
		local data = util.Compress(util.TableToJSON(A.Snapshot()) or "[]")
		if not data then return end
		net.Start("RMHTTT_AdminData")
		net.WriteUInt(#data, 32)
		net.WriteData(data, #data)
		net.Send(ply)
	end

	net.Receive("RMHTTT_AdminRequest", function(_, ply)
		if not R.CanConfigure(ply) then return end
		if (ply.RMH_NextAdminReq or 0) > RealTime() then return end
		ply.RMH_NextAdminReq = RealTime() + 1
		Send(ply)
	end)

	A.Actions = {
		restart = {"restarted the round", function() RunConsoleCommand("ttt_roundrestart") end},
		mapvote = {"started a map vote", function()
			if MapVote and MapVote.Start then MapVote.Start() return true end
			return false
		end},
		reloadmap = {"reloaded the map", function() RunConsoleCommand("changelevel", game.GetMap()) end},
	}

	net.Receive("RMHTTT_AdminAction", function(_, ply)
		local id = net.ReadString()
		if not R.CanConfigure(ply) then return end
		local act = A.Actions[id]
		if not act then return end
		if (ply.RMH_NextAdminAct or 0) > RealTime() then return end
		ply.RMH_NextAdminAct = RealTime() + 2
		if act[2]() == false then
			ply:ChatPrint("[RMH] That action is not available on this server.")
			return
		end
		R.Log("%s %s", IsValid(ply) and ply:Nick() or "console", act[1])
		for _, p in ipairs(player.GetAll()) do
			p:ChatPrint("[RMH] " .. (IsValid(ply) and ply:Nick() or "An admin") .. " " .. act[1] .. ".")
		end
	end)
else
	function A.Request()
		net.Start("RMHTTT_AdminRequest")
		net.SendToServer()
	end

	function A.Action(id)
		net.Start("RMHTTT_AdminAction")
		net.WriteString(id)
		net.SendToServer()
	end

	net.Receive("RMHTTT_AdminData", function()
		local len = net.ReadUInt(32)
		local raw = util.Decompress(net.ReadData(len) or "")
		local data = raw and util.JSONToTable(raw)
		if not istable(data) then return end
		A.Data = data
		hook.Run("RMHTTT_AdminData", data)
	end)
end
