-- Town of Terror - Round Restart Fix (SERVER): vanilla ttt_roundrestart doesn't reliably respawn weapons, so this forces a cleanup+spawn+prepare cycle

if engine.ActiveGamemode() ~= "terrortown" then return end
if not SERVER then return end

local function ForceRoundRestartFixed(ply, command, args)
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin() or cvars.Bool("sv_cheats", 0)) then
		ply:PrintMessage(HUD_PRINTCONSOLE, "You must be a GMod Admin or SuperAdmin on the server to use this command, or sv_cheats must be enabled.")
		return
	end

	timer.Stop("wait2prep")
	timer.Stop("prep2begin")
	timer.Stop("end2prep")
	timer.Stop("winchecker")

	-- RMH: Misc TTT tweaks' round-end slow motion: a pending slowmo EndRound would otherwise fire during the 0.7s
	-- rebuild below and re-arm end2prep (double PrepareRound), and the timescale could stay at 0.25
	timer.Remove("ttt_roundend_slowmo_endround")
	if timer.Exists("ttt_roundend_slowmo_timer") then
		timer.Remove("ttt_roundend_slowmo_timer")
		game.SetTimeScale(1)
	end

	if not ents.TTT then
		ErrorNoHalt("[TOT] ERROR: ents.TTT is nil! Cannot spawn weapons.\n")
		return
	end

	if GAMEMODE then
		GAMEMODE.RespawningWeapons = true
	end

	game.CleanUpMap()

	for _, v in player.Iterator() do
		if IsValid(v) then v:StripWeapons() end
	end

	timer.Simple(0.5, function()
		local et = ents.TTT
		local map_name = game.GetMap()

		if et.CanImportEntities and et.CanImportEntities(map_name) then
			if et.ProcessImportScript then et.ProcessImportScript(map_name) end
		else
			if et.ReplaceEntities then et.ReplaceEntities() end
			if et.PlaceExtraWeapons then et.PlaceExtraWeapons() end
		end

		timer.Simple(0.1, function()
			if GAMEMODE then
				GAMEMODE.RespawningWeapons = false
			end

			timer.Simple(0.1, function()
				if PrepareRound then PrepareRound() end
			end)
		end)
	end)
end

hook.Add("Initialize", "TOTRoundRestartFixInstall", function()
	timer.Simple(1, function()
		concommand.Remove("ttt_roundrestart")
		concommand.Add("ttt_roundrestart", ForceRoundRestartFixed)
	end)
end)
