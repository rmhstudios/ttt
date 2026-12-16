-- RMH TTT - role helpers shared by every Town of Terror role (RMH traitor roles, innocent/neutral roles, ...).
-- Loaded by lua/autorun/rmhttt_init.lua (both realms) BEFORE Town of Terror, so nothing here may touch
-- TOT_ROLES / ROLE_* at file scope - everything resolves lazily at call time.
--
-- =====================================================================================================
-- API  (RMHTTT.Roles, also reachable as RMH_ROLES)
-- =====================================================================================================
-- SHARED
--   Roles.Data(role_or_ply)              -> ToT role table (TOT_ROLES[id]) or nil for vanilla roles
--   Roles.IsTraitorTeam(role_or_ply)     -> true for ROLE_TRAITOR and every ROLE.is_traitor_team role
--   Roles.IsInnocentTeam(role_or_ply)    -> innocent, detective and every ROLE.is_innocent_team role
--   Roles.Team(role_or_ply)              -> "traitor" | "innocent" | independent team name (same as scoring)
--   Roles.CV(role, key)                  -> ConVar "ttt_<name_lower>_<key>" (cached) or nil
--   Roles.CVInt / CVFloat / CVBool(role, key, default)
--   Roles.RoundID()                      -> increments every TTTPrepareRound (GlobalInt, both realms)
--   Roles.AimTrace(ply, range)           -> eye trace (MASK_SHOT, line then small hull fallback)
--   Roles.IsCorpse(ent)                  -> ent is a TTT player corpse (prop_ragdoll with a player nick)
--   Roles.IsActive(ply)                  -> alive, terror team, round active
--
-- SERVER
--   Roles.SetRole(ply, role, opts)       -> proper mid-round role change: SetRole, own-role net msg,
--                                           TTTPlayerRoleChanged(ply, old, new), loadout, SendFullStateUpdate.
--                                           opts: {credits = n, no_loadout = bool, no_sync = bool, silent = bool}
--   Roles.GiveLoadout(ply, role, force)  -> gives ROLE.loadout (list of weapon classes or function(ply)).
--                                           Once per round per role unless ROLE.loadout_respawn or force.
--                                           Called automatically at round start, on Roles.SetRole and ttt_force_*.
--   Roles.FindCorpse(ply)                -> that player's corpse entity or nil
--   Roles.CorpseOwner(rag)               -> player who owns the corpse (or nil if disconnected)
--   Roles.RemoveCorpse(rag, reason, by)  -> deletes the body and its DNA sample, unhooks spectators,
--                                           fires hook RMH_CorpseRemoved(rag, owner, reason, by)
--   Roles.TakeCorpseCredits(ply, rag)    -> moves the body's equipment credits to ply (returns amount)
--   Roles.FindFreeSpot(pos, ignore)      -> free player-hull position on a ring around pos, or nil
--   Roles.Revive(ply, opts)              -> revive a dead player. opts: {role, corpse, pos, ang, health,
--                                           credits, remove_corpse = true, notify = "text"}  -> bool
--   Roles.FakeDeath(victim, obs_mode)    -> call from a PlayerDeath hook to keep a dying player on
--                                           TEAM_TERROR (respawn mechanics). Do NOT return true from the hook:
--                                           GM:PlayerDeath is wrapped and skips vanilla for this victim.
--   Roles.Notify(ply_or_list, text, kind)-> themed toast. kind: "info"|"good"|"bad"|"warn" or a Color
--   Roles.RegisterHoldAction(id, def)    -> "hold a key on a target for N seconds" actions with a progress bar.
--        def = {
--          key       = IN_USE,            -- key to hold (IN_USE / IN_ATTACK / IN_ATTACK2 / IN_RELOAD)
--          target    = "corpse",          -- "corpse" | "player" (alive) | "any" | function(ply, ent) -> bool
--          range     = 90,                -- max distance from the eyes
--          duration  = 3,                 -- seconds, or function(ply, ent) -> seconds
--          label     = "Draining",        -- text on the bar, or function(ply, ent) -> string
--          color     = Color(...),        -- bar colour (default: the player's role colour)
--          weapon    = nil,               -- optional weapon class that must stay in hand
--          priority  = 0,                 -- higher is tried first when several actions match
--          auto      = true,              -- start automatically on key press (false: only via StartHold)
--          max_move  = nil,               -- cancel if the player moves further than this from the start
--          can_start = function(ply, ent) return true end,  -- return false, "reason" to show a toast,
--                                                           -- or nil/false (no reason) to stay silent
--          on_start / on_complete(ply, ent) / on_cancel(ply, ent, why)
--        }
--        IN_USE holds longer than 0.3 s suppress the corpse-search popup normally shown on key release.
--   Roles.StartHold(ply, id, ent)        -> start a registered action by hand (e.g. from a SWEP); -> bool
--   Roles.CancelHold(ply, why) / Roles.GetHold(ply)
--
-- CLIENT
--   Roles.DrawStatus(id, title, color, lines) -> standard role HUD panel (TOT_DrawRoleFX "rmh_role_status").
--        lines = { {label = "Charges", value = "2/3", frac = 0.66, col = Color} , ... }  (reuse your tables!)
--   Roles.Hold                           -> current hold state from the server (nil when none)
--
-- ROLE table keys understood by the framework (in addition to Town of Terror's):
--   is_traitor_team = true   counts as Traitor everywhere (GetTraitor/IsTraitor/IsActiveTraitor, chat, voice,
--                            win checks, credits, karma, radar, traitor buttons, C4...). Selection converts
--                            existing traitors instead of innocents unless select_from = "innocent".
--   shop_from_traitor = true (default for traitor-team roles with has_shop) mirror the Traitor shop
--   loadout = {"weapon_x"} | function(ply)    loadout_strip = {"weapon_zm_improvised"}   loadout_respawn = bool
--   icon_mat = "vgui/ttt/rmh/icon_x.png"      full material path for corpse search / UI icons
-- Lower-case keys holding functions (loadout, ...) are NOT wired as hooks; PascalCase functions are.
-- =====================================================================================================

RMHTTT = RMHTTT or {}
local R = RMHTTT
R.Roles = R.Roles or {}
local Roles = R.Roles
RMH_ROLES = Roles

---------------------------------------------------------------------------
-- Shared lookups
---------------------------------------------------------------------------
local function RoleOf(x)
	if isnumber(x) then return x end
	if IsValid(x) and x.GetRole then return x:GetRole() end
	return nil
end

function Roles.Data(x)
	local r = RoleOf(x)
	return r and TOT_ROLES and TOT_ROLES[r] or nil
end

function Roles.IsTraitorTeam(x)
	local r = RoleOf(x)
	if r == nil then return false end
	if r == ROLE_TRAITOR then return true end
	local d = TOT_ROLES and TOT_ROLES[r]
	return d ~= nil and d.is_traitor_team == true
end

function Roles.IsInnocentTeam(x)
	local r = RoleOf(x)
	if r == nil then return false end
	if r == ROLE_INNOCENT or r == ROLE_DETECTIVE then return true end
	local d = TOT_ROLES and TOT_ROLES[r]
	return d ~= nil and d.is_innocent_team == true
end

function Roles.Team(x)
	local r = RoleOf(x)
	if Roles.IsTraitorTeam(r) then return "traitor" end
	local d = TOT_ROLES and TOT_ROLES[r]
	if d and d.is_own_team then return d.team_name or d.name_lower end
	return "innocent"
end

local cv_cache = {}
function Roles.CV(role, key)
	local d = Roles.Data(role)
	if not d then return nil end
	local name = "ttt_" .. d.name_lower .. "_" .. key
	local cv = cv_cache[name]
	if cv == nil then
		cv = GetConVar(name) or false
		if cv then cv_cache[name] = cv end
	end
	return cv or nil
end

function Roles.CVInt(role, key, def)
	local cv = Roles.CV(role, key)
	return cv and cv:GetInt() or def or 0
end

function Roles.CVFloat(role, key, def)
	local cv = Roles.CV(role, key)
	return cv and cv:GetFloat() or def or 0
end

function Roles.CVBool(role, key, def)
	local cv = Roles.CV(role, key)
	if not cv then return def or false end
	return cv:GetBool()
end

function Roles.RoundID()
	return GetGlobalInt("RMH_RoundID", 0)
end

function Roles.IsActive(ply)
	return IsValid(ply) and ply:Alive() and ply:IsTerror() and GetRoundState() == ROUND_ACTIVE
end

function Roles.IsCorpse(ent)
	if not IsValid(ent) or ent:GetClass() ~= "prop_ragdoll" then return false end
	if SERVER then return ent.player_ragdoll == true end
	return CORPSE and CORPSE.GetPlayerNick(ent, false) ~= false or false
end

function Roles.AimTrace(ply, range)
	local start = ply:GetShootPos()
	local endpos = start + ply:GetAimVector() * (range or 90)
	local tr = util.TraceLine({start = start, endpos = endpos, filter = ply, mask = MASK_SHOT})
	if not IsValid(tr.Entity) then
		tr = util.TraceHull({start = start, endpos = endpos, filter = ply, mask = MASK_SHOT,
			mins = Vector(-4, -4, -4), maxs = Vector(4, 4, 4)})
	end
	return tr
end

if CLIENT then
	---------------------------------------------------------------------------
	-- CLIENT: toasts, hold progress and the standard status panel
	---------------------------------------------------------------------------
	Roles.Toasts = Roles.Toasts or {}
	local KIND_COLORS = {}

	local function KindColor(kind)
		if IsColor(kind) then return kind end
		local T = R.Theme
		if kind == "good" then return T and T.Good or Color(46, 204, 113) end
		if kind == "bad" then return T and T.Bad or Color(231, 76, 60) end
		if kind == "warn" then return T and T.Warn or Color(241, 196, 15) end
		return nil -- accent at draw time
	end

	net.Receive("RMH_RoleNotify", function()
		local text = net.ReadString()
		local has_col = net.ReadBool()
		local col
		if has_col then col = net.ReadColor(false) else col = KindColor(net.ReadString()) end
		table.insert(Roles.Toasts, {text = text, col = col, start = CurTime(), dur = 4.5})
		if #Roles.Toasts > 4 then table.remove(Roles.Toasts, 1) end
		surface.PlaySound("buttons/lightswitch2.wav")
	end)

	net.Receive("RMH_RoleHold", function()
		if net.ReadBool() then
			Roles.Hold = {
				label = net.ReadString(),
				start = net.ReadFloat(),
				finish = net.ReadFloat(),
				color = net.ReadColor(false),
				ent = net.ReadEntity(),
			}
		else
			Roles.Hold = nil
		end
	end)

	-- reused every frame so no table is allocated while drawing
	local hold_fx = {}
	local toast_fx = {}

	hook.Add("HUDPaint", "RMH_RoleHoldAndToasts", function()
		if not TOT_DrawRoleFX then return end
		local h = Roles.Hold
		if h then
			local now = CurTime()
			if now > h.finish + 0.5 then
				Roles.Hold = nil
			else
				hold_fx.label = h.label
				hold_fx.color = h.color
				hold_fx.frac = math.Clamp((now - h.start) / math.max(0.01, h.finish - h.start), 0, 1)
				hold_fx.time_left = math.max(0, h.finish - now)
				TOT_DrawRoleFX("rmh_progress", hold_fx)
			end
		end

		local toasts = Roles.Toasts
		if #toasts > 0 then
			local now = CurTime()
			for i = #toasts, 1, -1 do
				if now - toasts[i].start > toasts[i].dur then table.remove(toasts, i) end
			end
			for i, t in ipairs(toasts) do
				toast_fx.text = t.text
				toast_fx.color = t.col
				toast_fx.index = #toasts - i -- 0 = newest
				toast_fx.age = now - t.start
				toast_fx.dur = t.dur
				TOT_DrawRoleFX("rmh_toast", toast_fx)
			end
		end
	end)

	local status_fx = {}
	function Roles.DrawStatus(id, title, color, lines)
		if not TOT_DrawRoleFX then return end
		status_fx.id = id
		status_fx.title = title
		status_fx.color = color
		status_fx.lines = lines
		TOT_DrawRoleFX("rmh_role_status", status_fx)
	end

	return
end

---------------------------------------------------------------------------
-- SERVER
---------------------------------------------------------------------------
util.AddNetworkString("RMH_RoleNotify")
util.AddNetworkString("RMH_RoleHold")

hook.Add("TTTPrepareRound", "RMH_RoundID", function()
	SetGlobalInt("RMH_RoundID", GetGlobalInt("RMH_RoundID", 0) + 1)
end)

function Roles.Notify(target, text, kind)
	if target == nil then return end
	net.Start("RMH_RoleNotify")
	net.WriteString(tostring(text))
	if IsColor(kind) then
		net.WriteBool(true)
		net.WriteColor(kind, false)
	else
		net.WriteBool(false)
		net.WriteString(kind or "info")
	end
	if target == true then net.Broadcast() else net.Send(target) end
end

-- role change + client sync in one place, so every mechanic changes roles the same way
function Roles.SetRole(ply, role, opts)
	if not IsValid(ply) then return end
	opts = opts or {}
	local old = ply:GetRole()
	ply:SetRole(role)

	if opts.credits then ply:SetCredits(opts.credits) end

	net.Start("TOT_Role")
	net.WriteUInt(role, 8)
	net.Send(ply)

	if old ~= role then
		hook.Run("TTTPlayerRoleChanged", ply, old, role)
	end

	if not opts.no_loadout and GetRoundState() == ROUND_ACTIVE and ply:Alive() then
		Roles.GiveLoadout(ply, role)
	end

	if not opts.no_sync and SendFullStateUpdate then SendFullStateUpdate() end
end

function Roles.GiveLoadout(ply, role, force)
	if not (IsValid(ply) and ply:Alive() and ply:IsTerror()) then return end
	role = role or ply:GetRole()
	local d = Roles.Data(role)
	if not (d and d.loadout) then return end

	local rid = Roles.RoundID()
	ply.rmh_loadout_given = ply.rmh_loadout_given or {}
	if not force and not d.loadout_respawn and ply.rmh_loadout_given[role] == rid then return end
	ply.rmh_loadout_given[role] = rid

	for _, cls in ipairs(d.loadout_strip or {}) do
		if ply:HasWeapon(cls) then ply:StripWeapon(cls) end
	end

	if isfunction(d.loadout) then
		R.SafeCall("loadout " .. d.name, d.loadout, ply)
	else
		for _, cls in ipairs(d.loadout) do
			if not ply:HasWeapon(cls) then
				if R.GiveWithoutSwitch then R.GiveWithoutSwitch(ply, cls) else ply:Give(cls) end
			end
		end
	end
end

-- round start: ToT assigns roles inside SelectRoles, so loadouts can go out right after TTTBeginRound
hook.Add("TTTBeginRound", "RMH_RoleLoadouts", function()
	timer.Simple(0.2, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end
		for _, ply in player.Iterator() do
			Roles.GiveLoadout(ply)
		end
	end)
end)

-- respawned mid-round (Phoenix, Jester, revives): roles that want it get their loadout back
hook.Add("PlayerLoadout", "RMH_RoleLoadoutRespawn", function(ply)
	if GetRoundState() ~= ROUND_ACTIVE then return end
	local d = Roles.Data(ply)
	if d and d.loadout and d.loadout_respawn then
		timer.Simple(0, function() if IsValid(ply) then Roles.GiveLoadout(ply) end end)
	end
end)

function Roles.CorpseOwner(rag)
	if not IsValid(rag) or not rag.sid64 then return nil end
	local p = player.GetBySteamID64(rag.sid64)
	return IsValid(p) and p or nil
end

function Roles.FindCorpse(ply)
	if not IsValid(ply) then return nil end
	if IsValid(ply.server_ragdoll) and ply.server_ragdoll.player_ragdoll then return ply.server_ragdoll end
	local sid = ply:SteamID64()
	for _, ent in ipairs(ents.FindByClass("prop_ragdoll")) do
		if ent.player_ragdoll and ent.sid64 == sid then return ent end
	end
	return nil
end

-- hand a body's equipment credits to a player (what a search by a shop role would have done)
function Roles.TakeCorpseCredits(ply, rag)
	if not (IsValid(ply) and IsValid(rag) and CORPSE) then return 0 end
	local credits = CORPSE.GetCredits(rag, 0)
	if credits <= 0 then return 0 end
	ply:AddCredits(credits)
	CORPSE.SetCredits(rag, 0)
	LANG.Msg(ply, "body_credits", {num = credits})
	if SCORE and SCORE.HandleCreditFound then SCORE:HandleCreditFound(ply, CORPSE.GetPlayerNick(rag, "someone"), credits) end
	return credits
end

function Roles.RemoveCorpse(rag, reason, by)
	if not IsValid(rag) then return end
	local owner = Roles.CorpseOwner(rag)
	rag.killer_sample = nil -- DNA goes with the body
	rag.kills = {}

	-- spectators locked onto this body (the owner in eye/chase cam) would be stuck on a deleted entity
	for _, p in player.Iterator() do
		if p:GetObserverTarget() == rag then
			p:Spectate(OBS_MODE_ROAMING)
			p:SpectateEntity(nil)
		end
	end
	if IsValid(owner) and owner.server_ragdoll == rag then owner.server_ragdoll = nil end

	hook.Run("RMH_CorpseRemoved", rag, owner, reason, by)
	rag:Remove()
end

local HULL_MINS, HULL_MAXS = Vector(-16, -16, 0), Vector(16, 16, 72)

function Roles.FindFreeSpot(pos, ignore)
	local function Free(p)
		local tr = util.TraceHull({start = p + Vector(0, 0, 2), endpos = p + Vector(0, 0, 2),
			mins = HULL_MINS, maxs = HULL_MAXS, filter = ignore, mask = MASK_PLAYERSOLID})
		return not tr.Hit
	end
	if Free(pos) then return pos end
	for _, dist in ipairs({40, 64, 96}) do
		for a = 0, 330, 30 do
			local rad = math.rad(a)
			local p = pos + Vector(math.cos(rad) * dist, math.sin(rad) * dist, 0)
			-- drop to the floor so we never spawn mid-air
			local down = util.TraceHull({start = p + Vector(0, 0, 32), endpos = p - Vector(0, 0, 64),
				mins = HULL_MINS, maxs = Vector(16, 16, 36), filter = ignore, mask = MASK_PLAYERSOLID})
			local cand = down.Hit and down.HitPos or p
			if Free(cand) and util.IsInWorld(cand + Vector(0, 0, 36)) then return cand end
		end
	end
	return nil
end

function Roles.Revive(ply, opts)
	opts = opts or {}
	if not IsValid(ply) or (ply:Alive() and ply:IsTerror()) then return false end
	if GetRoundState() ~= ROUND_ACTIVE then return false end
	if ply:IsSpec() and ply:GetForceSpec() then return false end

	local rag = opts.corpse
	if rag == nil then rag = Roles.FindCorpse(ply) end
	local pos = opts.pos
	if not pos and IsValid(rag) then pos = Roles.FindFreeSpot(rag:GetPos(), {rag, ply}) end

	local old = ply:GetRole()
	if opts.role then ply:SetRole(opts.role) end -- before spawning so PlayerLoadout sees the new role

	ply:SpawnForRound(true)
	if not ply:Alive() then
		ply:SetRole(old)
		return false
	end

	if pos then ply:SetPos(pos) end
	if opts.ang then ply:SetEyeAngles(opts.ang) elseif IsValid(rag) then ply:SetEyeAngles(Angle(0, rag:GetAngles().y, 0)) end
	ply:SetHealth(opts.health or ply:GetMaxHealth())
	ply:SetNWBool("body_found", false)
	if opts.credits then ply:SetCredits(opts.credits) end

	if IsValid(rag) and opts.remove_corpse ~= false then Roles.RemoveCorpse(rag, "revive") end

	net.Start("TOT_Role")
	net.WriteUInt(ply:GetRole(), 8)
	net.Send(ply)
	if old ~= ply:GetRole() then hook.Run("TTTPlayerRoleChanged", ply, old, ply:GetRole()) end
	Roles.GiveLoadout(ply)
	if SendFullStateUpdate then SendFullStateUpdate() end

	if opts.notify then Roles.Notify(ply, opts.notify, "warn") end
	return true
end

-- PlayerDeath hooks used to "return true" to stop vanilla moving a respawning player to TEAM_SPEC.
-- That also silenced every other addon's PlayerDeath hook for that death (hook.Call stops at the
-- first non-nil return). Now: do the death effects here, flag the victim, and the wrapped
-- GM:PlayerDeath skips only the vanilla part.
function Roles.FakeDeath(victim, obs_mode)
	if not IsValid(victim) then return end
	util.StopBleeding(victim)
	GAMEMODE:PlayerSilentDeath(victim)
	victim:Freeze(false)
	victim:SetRagdollSpec(true)
	victim:Spectate(obs_mode or OBS_MODE_IN_EYE)
	victim:SpectateEntity(victim.server_ragdoll or victim:GetRagdollEntity())
	victim:Flashlight(false)
	victim:Extinguish()

	if not victim.rmh_fake_death and HasteMode() and GetRoundState() == ROUND_ACTIVE then
		IncRoundEnd(GetConVar("ttt_haste_minutes_per_death"):GetFloat() * 60)
	end
	victim.rmh_fake_death = true
end

R.AfterInit("RMH_FakeDeathWrapper", function()
	if not GAMEMODE or GAMEMODE.PlayerDeath == Roles._PlayerDeathWrapper then return end
	local original = GAMEMODE.PlayerDeath
	Roles._PlayerDeathWrapper = function(gm, victim, infl, attacker)
		if IsValid(victim) and victim.rmh_fake_death then
			victim.rmh_fake_death = nil
			return
		end
		return original(gm, victim, infl, attacker)
	end
	GAMEMODE.PlayerDeath = Roles._PlayerDeathWrapper
end)

hook.Add("PlayerSpawn", "RMH_ClearFakeDeath", function(ply) ply.rmh_fake_death = nil end)

---------------------------------------------------------------------------
-- Hold actions
---------------------------------------------------------------------------
Roles.HoldActions = Roles.HoldActions or {}
local sorted_actions = {}
local holds = {} -- ply -> state

local function ResortActions()
	sorted_actions = {}
	for id, def in pairs(Roles.HoldActions) do sorted_actions[#sorted_actions + 1] = def end
	table.sort(sorted_actions, function(a, b)
		if a.priority ~= b.priority then return a.priority > b.priority end
		return a.id < b.id
	end)
end

function Roles.RegisterHoldAction(id, def)
	def.id = id
	def.key = def.key or IN_USE
	def.range = def.range or 90
	def.priority = def.priority or 0
	if def.auto == nil then def.auto = true end
	Roles.HoldActions[id] = def
	ResortActions()
end

local function TargetMatches(def, ply, ent)
	if not IsValid(ent) then return false end
	local t = def.target or "corpse"
	if isfunction(t) then return t(ply, ent) == true end
	if t == "corpse" then return ent.player_ragdoll == true end
	if t == "player" then return ent:IsPlayer() and ent:Alive() and ent:IsTerror() end
	return true -- "any"
end

local function Resolve(v, ply, ent, default)
	if isfunction(v) then return v(ply, ent) end
	if v == nil then return default end
	return v
end

local function SendHold(ply, st)
	net.Start("RMH_RoleHold")
	net.WriteBool(st ~= nil)
	if st then
		net.WriteString(st.label)
		net.WriteFloat(st.start)
		net.WriteFloat(st.finish)
		net.WriteColor(st.color, false)
		net.WriteEntity(st.ent)
	end
	net.Send(ply)
end

function Roles.GetHold(ply) return holds[ply] end

function Roles.CancelHold(ply, why)
	local st = holds[ply]
	if not st then return end
	holds[ply] = nil
	if IsValid(ply) then SendHold(ply, nil) end
	if st.def.on_cancel then R.SafeCall("hold cancel " .. st.def.id, st.def.on_cancel, ply, st.ent, why) end
end

local function CheckStart(def, ply, ent, explicit)
	if not TargetMatches(def, ply, ent) then return false end
	if def.weapon then
		local w = ply:GetActiveWeapon()
		if not (IsValid(w) and w:GetClass() == def.weapon) then return false end
	end
	if ent:GetPos():Distance(ply:GetShootPos()) > def.range + 40 then return false end
	if def.can_start then
		local ok, reason = def.can_start(ply, ent)
		if not ok then
			if reason then Roles.Notify(ply, reason, "bad") end
			return false
		end
	end
	return true
end

function Roles.StartHold(ply, id, ent)
	local def = Roles.HoldActions[id]
	if not def or not Roles.IsActive(ply) or holds[ply] then return false end
	if not CheckStart(def, ply, ent, true) then return false end

	local dur = math.max(0.05, tonumber(Resolve(def.duration, ply, ent, 3)) or 3)
	local now = CurTime()
	local st = {
		def = def, ent = ent, start = now, finish = now + dur, origin = ply:GetPos(),
		label = tostring(Resolve(def.label, ply, ent, "Working")),
		color = Resolve(def.color, ply, ent, nil) or (R.RoleColor and R.RoleColor(ply:GetRole())) or color_white,
	}
	holds[ply] = st
	if def.key == IN_USE then ply.rmh_hold_suppress = now end
	SendHold(ply, st)
	if def.on_start then R.SafeCall("hold start " .. id, def.on_start, ply, ent) end
	return true
end

hook.Add("KeyPress", "RMH_RoleHoldStart", function(ply, key)
	if holds[ply] or not Roles.IsActive(ply) then return end
	local tr
	for _, def in ipairs(sorted_actions) do
		if def.auto and def.key == key then
			tr = tr or Roles.AimTrace(ply, 120)
			local ent = tr.Entity
			if IsValid(ent) and tr.HitPos:Distance(ply:GetShootPos()) <= def.range and CheckStart(def, ply, ent) then
				Roles.StartHold(ply, def.id, ent)
				return
			end
		end
	end
end)

-- a corpse search popup on releasing E after a drain/clean would leak the action (and, with
-- DetectiveMode, publicly identify the body), so long IN_USE holds swallow that release
hook.Add("KeyRelease", "RMH_RoleHoldSuppressSearch", function(ply, key)
	if key ~= IN_USE or not ply.rmh_hold_suppress then return end
	local started = ply.rmh_hold_suppress
	ply.rmh_hold_suppress = nil
	if CurTime() - started >= 0.3 then return true end
end)

local next_aim_check = 0
hook.Add("Think", "RMH_RoleHoldThink", function()
	if next(holds) == nil then return end
	local now = CurTime()
	local check_aim = now >= next_aim_check
	if check_aim then next_aim_check = now + 0.1 end

	for ply, st in pairs(holds) do
		local def = st.def
		local why
		if not IsValid(ply) then
			holds[ply] = nil
		else
			if not Roles.IsActive(ply) then why = "dead"
			elseif not IsValid(st.ent) then why = "target"
			elseif not ply:KeyDown(def.key) then why = "released"
			elseif def.weapon and not (IsValid(ply:GetActiveWeapon()) and ply:GetActiveWeapon():GetClass() == def.weapon) then why = "weapon"
			elseif def.max_move and ply:GetPos():Distance(st.origin) > def.max_move then why = "moved"
			elseif check_aim then
				local tr = Roles.AimTrace(ply, def.range + 30)
				if tr.Entity ~= st.ent then why = "aim" end
			end

			if why then
				Roles.CancelHold(ply, why)
			elseif now >= st.finish then
				holds[ply] = nil
				SendHold(ply, nil)
				if def.on_complete then R.SafeCall("hold complete " .. def.id, def.on_complete, ply, st.ent) end
			end
		end
	end
end)

hook.Add("PlayerDisconnected", "RMH_RoleHoldCleanup", function(ply) holds[ply] = nil end)
hook.Add("TTTPrepareRound", "RMH_RoleHoldCleanup", function()
	for ply in pairs(holds) do Roles.CancelHold(ply, "round") end
end)
hook.Add("TTTEndRound", "RMH_RoleHoldCleanup", function()
	for ply in pairs(holds) do Roles.CancelHold(ply, "round") end
end)
