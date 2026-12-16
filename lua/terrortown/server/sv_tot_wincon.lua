-- Town of Terror - Win Conditions (SERVER)

if not SERVER then return end

local TOT_last_win_was_bees = false

hook.Add("TTTCheckForWin", "TOTCheckForWin", function()
	-- this hook short-circuits vanilla's own TTTCheckForWin before it can honor this convar
	if GetConVar("ttt_debug_preventwin"):GetInt() ~= 0 then return WIN_NONE end

	TOT_last_win_was_bees = false
	if GetGlobalBool("TOT_BeesWin", false) then SetGlobalBool("TOT_BeesWin", false) end

	if GAMEMODE and (GAMEMODE.MapWin == WIN_TRAITOR or GAMEMODE.MapWin == WIN_INNOCENT) then
		local mw = GAMEMODE.MapWin
		GAMEMODE.MapWin = WIN_NONE
		return mw
	end

	local traitor_alive, innocent_alive = false, false
	local independent_teams = {}

	-- a Phoenix/Jester mid-respawn or a victim mid-infection is only fake-dead, don't count them as gone from the win check
	local function IsAliveForWinCheck(v)
		if v:Alive() then return true end
		if v.GetPhoenixRespawning and v:GetPhoenixRespawning() then return true end
		if v.GetJesterRespawning and v:GetJesterRespawning() then return true end
		if v.GetInfectedConverting and v:GetInfectedConverting() then return true end
		-- RMH: generic "dead but coming back" flag (Swapper, Medic/Hypnotist revives in progress)
		if v:GetNWBool("rmh_respawning", false) then return true end
		return false
	end

	for _, v in player.Iterator() do
		if IsAliveForWinCheck(v) and v:IsTerror() then
			local role = v:GetRole()

			-- RMH: GetTraitor covers ROLE.is_traitor_team roles (sh_tot_playermeta.lua)
			if v:GetTraitor() then
				traitor_alive = true
			elseif role == ROLE_INNOCENT or role == ROLE_DETECTIVE then
				innocent_alive = true
			elseif TOT_ROLES[role] and TOT_ROLES[role].is_innocent_team then
				innocent_alive = true
			elseif TOT_ROLES[role] and TOT_ROLES[role].is_own_team and TOT_ROLES[role].counts_for_win_condition ~= false then
				independent_teams[TOT_ROLES[role].name_lower] = true
			end
		end
	end

	local teams_alive = (traitor_alive and 1 or 0) + (innocent_alive and 1 or 0) + table.Count(independent_teams)

	if teams_alive > 1 then
		return WIN_NONE
	end

	-- nobody survived at all - counts as a traitor win, client displays it as "BEES WIN"
	if teams_alive == 0 then
		TOT_last_win_was_bees = true
		SetGlobalBool("TOT_BeesWin", true) -- RMH: the round report reads this instead of guessing from the traitor count
		return WIN_TRAITOR
	end

	if traitor_alive then return WIN_TRAITOR end
	if innocent_alive then return WIN_INNOCENT end

	for team_name, _ in pairs(independent_teams) do
		for _, role_data in pairs(TOT_ROLES) do
			if role_data.name_lower == team_name and role_data.win_id then
				return role_data.win_id
			end
		end
	end

	return WIN_NONE
end)

hook.Add("Initialize", "TOTPrintResultOverride", function()
	timer.Simple(0, function()
		local OriginalPrintResultMessage = PrintResultMessage

		function PrintResultMessage(win_type)
			if win_type == WIN_TRAITOR and TOT_last_win_was_bees then
				LANG.Msg("win_bees", nil, MSG_PRINTCENTER)
				ServerLog("Result: bees win.\n")
				return
			end

			for _, role_data in pairs(TOT_ROLES) do
				if role_data.win_id and win_type == role_data.win_id then
					LANG.Msg("win_" .. role_data.name_lower, nil, MSG_PRINTCENTER)
					ServerLog("Result: " .. role_data.name .. " wins.\n")
					return
				end
			end

			OriginalPrintResultMessage(win_type)
		end
	end)
end)
