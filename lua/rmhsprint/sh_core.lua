-- RMH Sprint : core sprint logic (shared, predicted)
--
-- How it works
--   * The client adds SP.SPRINT_BUTTON (IN_BULLRUSH) to its usercmd while the
--     player wants to sprint (see cl_input.lua). The server never trusts any
--     speed value from the client, only "the sprint key is held".
--   * TTT applies every movement speed modifier in GM:Move through
--     hook.Call("TTTPlayerSpeedModifier", ...). RMH Sprint applies the sprint
--     bonus at exactly that point, so it is predicted, multiplies cleanly with
--     every other speed effect (ironsights, Randomat, Blue Bull, roles, ...)
--     and needs no extra Move/SetupMove hooks that other addons could block.
--   * Stamina runs in the same predicted move code on the server
--     (authoritative) and on the local client (for a lag-free HUD), and the
--     server corrects the client when they drift apart.

local SP = RMHSprint

local IN_SPRINT = SP.SPRINT_BUTTON
local MAX = SP.MAX_STAMINA

local IsValid = IsValid
local isnumber = isnumber
local isstring = isstring
local isfunction = isfunction
local pcall = pcall
local pairs = pairs
local CurTime = CurTime
local math_min = math.min
local math_max = math.max

SP.State = SP.State or setmetatable({}, { __mode = "k" })

-- Set in Initialize once the gamemode (and TTT2 / Custom Roles, if present)
-- has loaded.
SP.Deferred = SP.Deferred or false

function SP.GetState(ply)
	local st = SP.State[ply]
	if not st then
		st = {
			stamina     = MAX,
			sprinting   = false,
			exhausted   = false,
			lastSprint  = -1000,
			sprintStart = 0,
			lastProcess = -1,
			lastSync    = 0,
		}
		SP.State[ply] = st
	end
	return st
end

function SP.IsActive()
	return SP.GetBool("enabled") and not SP.Deferred
end

function SP.GetStamina(ply)
	return SP.GetState(ply).stamina
end

function SP.IsSprinting(ply)
	return SP.GetState(ply).sprinting
end

function SP.IsExhausted(ply)
	return SP.GetState(ply).exhausted
end

-- Whether Custom Roles compatible hooks should be run by RMH Sprint.
-- Never when Custom Roles itself is installed (it runs them already).
function SP.BridgeCR()
	return SP.GetBool("bridge_cr_hooks") and not CR_VERSION
end

---------------------------------------------------------------------------
-- Teams (vanilla TTT + Town of Terror aware)
---------------------------------------------------------------------------
-- RMH (performance): this runs for every sprinting player on every user command, on both realms, and the Town
-- of Terror lookup is a pcall. The team only depends on the role, so the answer is cached per role number
-- (cleared each round, in case roles are registered or changed later).
local teamByRole = {}
hook.Add("TTTPrepareRound", "RMHSprint_TeamCache", function() teamByRole = {} end)

local function TeamKeyUncached(ply)
	if ply.GetTraitor and ply:GetTraitor() then return "traitor" end
	if ply.GetDetective and ply:GetDetective() then return "detective" end

	-- Town of Terror: roles that win on their own (Jester, Serial Killer, ...)
	if isfunction(GetTOTRole) and ply.GetRole then
		local ok, role_data = pcall(GetTOTRole, ply:GetRole())
		if ok and istable(role_data) and role_data.is_own_team then
			return "neutral"
		end
	end

	return "innocent"
end

function SP.GetTeamKey(ply)
	local role = ply.GetRole and ply:GetRole()
	if role == nil then return TeamKeyUncached(ply) end
	local key = teamByRole[role]
	if not key then
		key = TeamKeyUncached(ply)
		teamByRole[role] = key
	end
	return key
end

-- "mult_traitor", "drain_innocent", ... built once instead of on every command
local MULT_ID = setmetatable({}, {__index = function(t, k) local v = "mult_" .. k; t[k] = v; return v end})
local DRAIN_ID = setmetatable({}, {__index = function(t, k) local v = "drain_" .. k; t[k] = v; return v end})

---------------------------------------------------------------------------
-- Sprint rules
---------------------------------------------------------------------------
local function DirectionHeld(ply, mv)
	if SP.GetBool("allow_omni") then
		return mv:KeyDown(IN_FORWARD) or mv:KeyDown(IN_BACK)
			or mv:KeyDown(IN_MOVELEFT) or mv:KeyDown(IN_MOVERIGHT)
	end

	local key = IN_FORWARD
	if SP.BridgeCR() then
		-- Randomat "Opposite Day" returns IN_BACK here.
		local k = hook.Run("TTTSprintKey", ply)
		if isnumber(k) then key = k end
	end

	return mv:KeyDown(key)
end

local function RulesAllow(ply, mv, st)
	local movetype = ply:GetMoveType()
	if movetype == MOVETYPE_LADDER or movetype == MOVETYPE_NOCLIP or movetype == MOVETYPE_OBSERVER then
		return false
	end

	if not SP.GetBool("allow_crouch") and (ply:Crouching() or mv:KeyDown(IN_DUCK)) then
		return false
	end

	if not SP.GetBool("allow_water") and ply:WaterLevel() >= 2 then
		return false
	end

	if not SP.GetBool("allow_ironsights") then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and wep.GetIronsights and wep:GetIronsights() then
			return false
		end
	end

	if SP.GetBool("attack_cancels") and mv:KeyDown(IN_ATTACK) then
		return false
	end

	if not ply:OnGround() and not (SP.GetBool("allow_air") and st.sprinting) then
		return false
	end

	-- Public API: return false to block sprinting.
	if hook.Run("RMHSprintCanSprint", ply, mv) == false then
		return false
	end

	return true
end

function SP.GetSprintMultiplier(ply)
	local team = SP.GetTeamKey(ply)
	local mult = 1 + SP.GetFloat("speed") * SP.GetFloat(MULT_ID[team])

	-- Public API: return a number to replace the sprint multiplier.
	local r = hook.Run("RMHSprintSpeedMultiplier", ply, mult)
	if isnumber(r) then mult = r end

	return math_max(mult, 0)
end

---------------------------------------------------------------------------
-- Predicted per-command processing
---------------------------------------------------------------------------
local function SetSprinting(ply, st, sprinting)
	local was = st.sprinting
	st.sprinting = sprinting
	if sprinting == was then return end

	hook.Run("RMHSprintStateChanged", ply, sprinting, was)
	if SP.BridgeCR() then
		hook.Run("TTTSprintStateChange", ply, sprinting, was)
	end
end

-- Runs once per user command (called from the TTTPlayerSpeedModifier
-- wrapper inside TTT's GM:Move). Returns whether the player is sprinting
-- for this command.
function SP.ProcessMove(ply, mv)
	local st = SP.GetState(ply)

	if not SP.IsActive() then
		if st.sprinting then SetSprinting(ply, st, false) end
		return false
	end

	local wants = mv:KeyDown(IN_SPRINT) and DirectionHeld(ply, mv) and RulesAllow(ply, mv, st)
	local sprinting = wants and st.stamina > 0 and not st.exhausted

	-- The client re-runs old commands when it gets corrected by the server.
	-- Only simulate stamina the first time a command is predicted.
	if CLIENT and not IsFirstTimePredicted() then
		return sprinting
	end

	-- Never simulate the same command twice (e.g. if some addon calls the
	-- speed hook a second time for the same move).
	local now = CurTime()
	if st.lastProcess == now then
		return st.sprinting
	end
	st.lastProcess = now

	local dt = engine.TickInterval()
	local bridge = SP.BridgeCR()

	if sprinting then
		if not st.sprinting then st.sprintStart = now end

		local team = SP.GetTeamKey(ply)
		local drain = SP.GetFloat("drain") * SP.GetFloat(DRAIN_ID[team]) * dt
		local stamina = st.stamina - drain

		if mv:KeyPressed(IN_JUMP) and ply:OnGround() then
			stamina = stamina - SP.GetFloat("jump_cost")
		end

		if bridge then
			-- Randomat "Olympic Sprint" / "Cave Troll" return 100 here.
			local r = hook.Run("TTTSprintStaminaPost", ply, stamina, now - st.sprintStart, drain)
			if isnumber(r) then stamina = r end
		end

		if stamina <= 0 then
			stamina = 0
			st.exhausted = true
			sprinting = false
		end

		st.stamina = math_min(stamina, MAX)
		st.lastSprint = now
	else
		if st.stamina < MAX and now - st.lastSprint >= SP.GetFloat("regen_delay") then
			local rate = SP.GetFloat("regen")
			if mv:GetVelocity():Length2DSqr() < 100 then
				rate = rate * SP.GetFloat("regen_idle_mult")
			end

			if bridge then
				local r = hook.Run("TTTSprintStaminaRecovery", ply, rate)
				if isnumber(r) then rate = r end
			end

			st.stamina = math_max(0, math_min(MAX, st.stamina + rate * dt))
		end

		if st.exhausted and st.stamina >= math_max(SP.GetFloat("min_restart"), 0.01) then
			st.exhausted = false
		end
	end

	SetSprinting(ply, st, sprinting)

	if SERVER and SP.ServerSync then
		SP.ServerSync(ply, st, false)
	end

	return sprinting
end

---------------------------------------------------------------------------
-- Speed modifier aggregation
---------------------------------------------------------------------------
local reported = {}
local function ReportHookError(event, id, err)
	local key = event .. tostring(id)
	if reported[key] then return end
	reported[key] = true
	ErrorNoHalt("[RMH Sprint] Error in " .. event .. " hook '" .. tostring(id) .. "' (not caused by RMH Sprint): " .. tostring(err) .. "\n")
end

-- Under ULib the hook table is rebuilt on every hook.GetTable() call, which
-- would be expensive every tick for every player. Cache it briefly there.
local hookTableCache, hookTableCacheTime = nil, -1
local function GetHooks(event)
	if ULib or HOOK_MONITOR_HIGH then
		local t = RealTime()
		if not hookTableCache or t - hookTableCacheTime > 0.5 then
			hookTableCache = hook.GetTable()
			hookTableCacheTime = t
		end
		return hookTableCache[event]
	end

	local all = hook.GetTable()
	return all and all[event]
end

-- Calls every hook of an event and multiplies all numeric results together
-- (instead of stopping at the first hook that returns something).
local function MultiplyAll(event, gm, ...)
	local mult = 1

	local hooks = GetHooks(event)
	if hooks then
		for id, fn in pairs(hooks) do
			local ok, r = true, nil
			if isstring(id) then
				ok, r = pcall(fn, ...)
			elseif IsValid(id) then
				ok, r = pcall(fn, id, ...)
			end

			if not ok then
				ReportHookError(event, id, r)
			elseif isnumber(r) and r == r then -- r == r filters NaN
				mult = mult * r
			end
		end
	end

	if gm then
		local gmfn = gm[event]
		if isfunction(gmfn) then
			local ok, r = pcall(gmfn, gm, ...)
			if ok and isnumber(r) and r == r then mult = mult * r end
		end
	end

	return mult
end

local speedMults = {}

-- Replacement for hook.Call("TTTPlayerSpeedModifier", gm, ply, slowed, mv, ...)
function SP.SpeedModifierCall(orig, gm, ply, slowed, mv, ...)
	-- TTT2 / Custom Roles have their own speed systems: hands off.
	if SP.Deferred or not (IsValid(ply) and ply:IsPlayer()) then
		return orig("TTTPlayerSpeedModifier", gm, ply, slowed, mv, ...)
	end

	local mult
	if SP.GetBool("fix_speed_stacking") then
		mult = MultiplyAll("TTTPlayerSpeedModifier", gm, ply, slowed, mv, ...)
		if SP.GetBool("bridge_legacy_hook") then
			mult = mult * MultiplyAll("TTTPlayerSpeed", gm, ply, slowed, mv, ...)
		end
	else
		mult = orig("TTTPlayerSpeedModifier", gm, ply, slowed, mv, ...)
		if not isnumber(mult) then mult = 1 end
		if SP.GetBool("bridge_legacy_hook") then
			local legacy = orig("TTTPlayerSpeed", gm, ply, slowed, mv, ...)
			if isnumber(legacy) then mult = mult * legacy end
		end
	end

	local sprinting
	if TypeID(mv) == TYPE_MOVEDATA then
		sprinting = SP.ProcessMove(ply, mv)
	else
		sprinting = SP.IsActive() and SP.GetState(ply).sprinting or false
	end

	if SP.BridgeCR() then
		-- Custom Roles style: hooks insert multipliers into a table.
		-- one table reused for every call (RMH performance), emptied after use
		local mults = speedMults
		orig("TTTSpeedMultiplier", gm, ply, mults, sprinting)
		for k, m in pairs(mults) do
			if isnumber(m) and m == m then mult = mult * m end
			mults[k] = nil
		end
	end

	if sprinting then
		mult = mult * SP.GetSprintMultiplier(ply)
	end

	return mult
end

---------------------------------------------------------------------------
-- hook.Call wrapper
---------------------------------------------------------------------------
local PROBE_EVENT = "RMHSprint.__probe"
local PROBE_RESULT = {}

-- Wraps hook.Call so the TTTPlayerSpeedModifier event goes through
-- SP.SpeedModifierCall. Everything else is passed straight through (as a
-- tail call, so return values are untouched).
-- Safe to call repeatedly: if our wrapper is still somewhere in the
-- hook.Call chain (even if other addons wrapped it again on top), nothing
-- happens. If something replaced the hook library entirely (e.g. ULib
-- loading after us) the wrapper is installed again.
function SP.InstallSpeedHook()
	if hook.Call(PROBE_EVENT) == PROBE_RESULT then return false end

	local orig = hook.Call
	hook.Call = function(name, gm, ...)
		if name == "TTTPlayerSpeedModifier" then
			return SP.SpeedModifierCall(orig, gm, ...)
		elseif name == PROBE_EVENT then
			return PROBE_RESULT
		end
		return orig(name, gm, ...)
	end

	return true
end

SP.InstallSpeedHook()

---------------------------------------------------------------------------
-- Deferral to built-in sprint systems
---------------------------------------------------------------------------
function SP.UpdateDeferred()
	local builtin = (TTT2 ~= nil and TTT2 ~= false) or CR_VERSION ~= nil
	SP.Deferred = builtin and SP.GetBool("defer_builtin") or false
	return SP.Deferred
end

hook.Add("Initialize", "RMHSprint_Init", function()
	SP.InstallSpeedHook()
	SP.UpdateDeferred()
end)

hook.Add("InitPostEntity", "RMHSprint_InitPost", function()
	SP.InstallSpeedHook()
	SP.UpdateDeferred()
end)

hook.Add("TTTPrepareRound", "RMHSprint_Reinstall", function()
	SP.InstallSpeedHook()
	SP.UpdateDeferred()
end)

cvars.AddChangeCallback("rmh_sprint_defer_builtin", function()
	SP.UpdateDeferred()
end, "RMHSprint")
