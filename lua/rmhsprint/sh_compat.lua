-- RMH Sprint : compatibility with other addons (shared)

local SP = RMHSprint

SP.Compat = SP.Compat or {}

---------------------------------------------------------------------------
-- Old "TTT Sprint" by Fresh Garry (workshop 933056549)
---------------------------------------------------------------------------
-- Problems with it that RMH Sprint replaces:
--  * it returns its multiplier from TTTPlayerSpeedModifier, so whichever
--    addon's hook runs first wins. Town of Terror's role hooks return 1 for
--    everybody, which silently cancels the sprint.
--  * it stores LocalPlayer() at load time (a NULL entity) and indexes it.
--  * the server accepts any speed multiplier a client sends (speed hack).
--  * it zeroes the player's ttt_crosshair_size while sprinting and can leave
--    it at 0.
-- If it is still installed we switch it off so the two never double up.

local LEGACY_HOOKS = {
	{ "TTTPlayerSpeedModifier", "TTTSprint4TTTPlayerSpeed" },
	{ "TTTPlayerSpeed",         "TTTSprint4TTTPlayerSpeed" },
	{ "HUDPaint",               "SprintHUD" },
	{ "TTTPrepareRound",        "TTTSprint4TTTPrepareRound" },
	{ "Think",                  "TTTSprint4Think" },
	{ "TTTSettingsTabs",        "TTTSprint4TTTSettingsTabs" },
}

function SP.DetectLegacySprint()
	local hooks = hook.GetTable()
	for _, h in ipairs(LEGACY_HOOKS) do
		if hooks[h[1]] and hooks[h[1]][h[2]] then return true end
	end
	return false
end

-- The old addon's client file defines a global TTTSprint table.
function SP.LegacySprintInstalled()
	return SP.DetectLegacySprint() or (istable(TTTSprint) and TTTSprint.percent ~= nil) or false
end

function SP.DisableLegacySprint()
	if not SP.GetBool("disable_legacy_sprint") then return false end
	if not SP.DetectLegacySprint() then return false end

	for _, h in ipairs(LEGACY_HOOKS) do
		hook.Remove(h[1], h[2])
	end

	if SERVER then
		-- Block the client-controlled speed multiplier exploit.
		net.Receive("SprintSpeedset", function(_, ply)
			if IsValid(ply) then ply.mult = nil end
		end)

		for _, p in ipairs(player.GetAll()) do p.mult = nil end
	else
		-- Its round-start chat advert is shared with other "FG" addons;
		-- only remove our entry from it.
		if istable(TTTFGAddons) then
			for i = #TTTFGAddons, 1, -1 do
				if TTTFGAddons[i] == "TTT Sprint" then table.remove(TTTFGAddons, i) end
			end
			if #TTTFGAddons == 0 then
				hook.Remove("TTTBeginRound", "TTTBeginRound4TTTFGAddons")
			end
		end

		local lp = LocalPlayer()
		if IsValid(lp) then lp.mult = nil end
	end

	if SP.Compat.legacyDisabled then return true end
	SP.Compat.legacyDisabled = true
	MsgN("[RMH Sprint] The old 'TTT Sprint' addon was found and has been disabled. RMH Sprint replaces it.")
	return true
end

local function RunCompat()
	SP.DisableLegacySprint()
end

hook.Add("Initialize", "RMHSprint_Compat", RunCompat)
hook.Add("InitPostEntity", "RMHSprint_Compat", RunCompat)
hook.Add("TTTPrepareRound", "RMHSprint_Compat", RunCompat)

---------------------------------------------------------------------------
-- Detection report (shown in the menu's Compatibility tab and in
-- the rmh_sprint_status console command)
---------------------------------------------------------------------------
-- status: "ok" | "info" | "warn"
function SP.GetCompatReport()
	local report = {}
	local function add(status, title, text)
		report[#report + 1] = { status = status, title = title, text = text }
	end

	local hooks = hook.GetTable()

	if SP.Deferred then
		add("warn", "RMH Sprint is deferring",
			"TTT2 or Custom Roles for TTT was detected. They have their own sprint, so RMH Sprint is inactive. "
			.. "Turn off 'Defer to TTT2 / Custom Roles built-in sprint' to force RMH Sprint on.")
	elseif not SP.GetBool("enabled") then
		add("warn", "RMH Sprint is disabled", "The server has turned sprinting off (rmh_sprint_enabled 0).")
	else
		add("ok", "RMH Sprint is active", "Version " .. SP.Version .. ".")
	end

	if TOWNOFTERROR_LOADED then
		add("ok", "Town of Terror detected",
			"Role speed boosts (Infected, Serial Killer) stack with sprint. Independent roles use the 'Independent' team settings.")
	end

	local count = 0
	if hooks.TTTPlayerSpeedModifier then
		for _ in pairs(hooks.TTTPlayerSpeedModifier) do count = count + 1 end
	end
	if SP.GetBool("fix_speed_stacking") then
		add("ok", "Speed modifier stacking fix: on",
			count .. " TTTPlayerSpeedModifier hook(s) from other addons are being combined instead of overriding each other.")
	else
		add("info", "Speed modifier stacking fix: off",
			"Other addons' speed hooks use vanilla behaviour (first hook to return a value wins). Sprint still works.")
	end

	if CR_VERSION then
		add("info", "Custom Roles for TTT detected", "Custom Roles runs its own sprint/speed hooks.")
	elseif Randomat then
		if SP.BridgeCR() then
			add("ok", "Randomat detected",
				"RMH Sprint provides the Custom Roles speed hooks, so Randomat speed events (Pump You Up, Flu, shrinking, Murder ...) affect movement. "
				.. "Sprint-only events (Olympic Sprint, Run For Your Life) need the real Custom Roles addon, because Randomat checks for it.")
		else
			add("info", "Randomat detected", "The Custom Roles hook bridge is off, so Randomat speed events will not change movement speed.")
		end
	end

	if SP.Compat.legacyDisabled then
		add("ok", "Old 'TTT Sprint' disabled",
			"Workshop item 933056549 is still installed but has been switched off. You can unsubscribe it from the collection.")
	elseif SP.DetectLegacySprint() then
		add("warn", "Old 'TTT Sprint' is active",
			"Turn on 'Disable the old TTT Sprint addon' or remove workshop item 933056549, otherwise both sprints will apply.")
	end

	if hooks.CreateMove and hooks.CreateMove.CLHR_CreateMove then
		add("ok", "Clientside Hitreg detected",
			"Sprint input is sent through two separate paths, so sprint does not cut out while shooting.")
	end

	if CAMI then
		add("ok", "Admin mod (CAMI) detected", "Privilege 'RMHSprint.Configure' controls who may change server settings.")
	end

	return report
end
