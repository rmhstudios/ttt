-- RMH TTT - shared helpers for the B2 innocent/neutral roles (lua/terrortown/roles/rmh_i_*.lua, rmh_n_*.lua)
-- and their role weapons (lua/weapons/weapon_rmh_i_*.lua, weapon_rmh_n_*.lua).
--
-- Everything lives in RMHTTT.B2. Loaded from lua/autorun/rmhttt_init.lua, i.e. BEFORE Town of Terror's
-- autorun loads the role files, so role files can use these helpers at file scope.
--  * team classification of roles (innocent team / traitor team / killer neutrals)
--  * private per-player state sent only to that player (no NW vars, so other clients can't read it)
--  * chat notes + centre banners with role colours
--  * corpse lookup, spawn-spot search, revive, role change with loadout/credits (server)
--  * themed role HUD panel drawn with RMHTTT.UI / RMHTTT.Theme (client)
-- If B1's lua/rmhttt/sh_roles_util.lua provides equivalents, these can be pointed at it later; the role files
-- only ever call RMHTTT.B2.*.

if engine.ActiveGamemode() ~= "terrortown" then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
local B2 = R.B2 or {}
R.B2 = B2

---------------------------------------------------------------------------
-- Convars. ToT creates "ttt_<name_lower>_<key>" for every ROLE.convars entry on the server only; the client
-- needs a FCVAR_REPLICATED twin to be able to read the server value (HUD, prediction).
---------------------------------------------------------------------------
function B2.NameLower(name)
	return (string.lower((string.gsub(name, " ", ""))))
end

function B2.MirrorConVars(role)
	if not CLIENT then return end
	local nl = B2.NameLower(role.name)
	for key, data in pairs(role.convars or {}) do
		local cname = "ttt_" .. nl .. "_" .. key
		if not GetConVar(cname) then
			CreateConVar(cname, tostring(data.default), FCVAR_REPLICATED, data.description or "")
		end
	end
end

local cv_cache = {}
function B2.CV(name_lower, key)
	local cname = "ttt_" .. name_lower .. "_" .. key
	local cv = cv_cache[cname]
	if cv == nil then
		cv = GetConVar(cname) or false
		if cv then cv_cache[cname] = cv end
	end
	return cv or nil
end

function B2.Num(name_lower, key, default)
	local cv = B2.CV(name_lower, key)
	if not cv then return default end
	return cv:GetFloat()
end

function B2.Int(name_lower, key, default)
	local cv = B2.CV(name_lower, key)
	if not cv then return default end
	return cv:GetInt()
end

function B2.Bool(name_lower, key, default)
	local cv = B2.CV(name_lower, key)
	if not cv then return default end
	return cv:GetBool()
end

---------------------------------------------------------------------------
-- Role classification
---------------------------------------------------------------------------
function B2.RoleData(role)
	return TOT_ROLES and TOT_ROLES[role] or nil
end

function B2.IsInnocentTeamRole(role)
	if role == ROLE_INNOCENT or role == ROLE_DETECTIVE then return true end
	local data = B2.RoleData(role)
	return data and data.is_innocent_team and true or false
end

function B2.IsTraitorTeamRole(role)
	if role == ROLE_TRAITOR then return true end
	local data = B2.RoleData(role)
	return data and data.is_traitor_team and true or false
end

function B2.IsTraitorTeam(ply)
	if R.IsTraitorTeam then return R.IsTraitorTeam(ply) end
	return IsValid(ply) and B2.IsTraitorTeamRole(ply:GetRole())
end

-- independent killers: own team that has to outlast everyone (Serial Killer, Infected, Arsonist ...)
function B2.IsKillerRole(role)
	local data = B2.RoleData(role)
	if not data or data.is_traitor_team or data.is_innocent_team then return false end
	return data.is_own_team and data.counts_for_win_condition ~= false and data.win_id ~= nil or false
end

function B2.IsAliveTerror(ply)
	return IsValid(ply) and ply:IsPlayer() and ply:IsTerror() and ply:Alive()
end

function B2.RoundActive()
	return GetRoundState and GetRoundState() == ROUND_ACTIVE
end

-- living innocent-team players, optional exclusion
function B2.AliveInnocentTeam(exclude)
	local out = {}
	for _, p in player.Iterator() do
		if p ~= exclude and B2.IsAliveTerror(p) and B2.IsInnocentTeamRole(p:GetRole()) then
			out[#out + 1] = p
		end
	end
	return out
end

function B2.RoleName(role)
	return R.RoleName and R.RoleName(role) or tostring(role)
end

function B2.RoleColor(role)
	return R.RoleColor and R.RoleColor(role) or Color(200, 200, 200)
end

---------------------------------------------------------------------------
-- Private per-player state: server -> that player only.
--   B2.SetPrivate(ply, key, value)  value: nil | number | bool | string | Player | {Player, ...}
--   client: B2.GetPrivate(key, default)   (players come back as entities, lists as tables of entities)
-- Cleared on both realms at TTTPrepareRound.
---------------------------------------------------------------------------
local T_NIL, T_NUM, T_BOOL, T_STR, T_PLY, T_LIST, T_CLEAR = 0, 1, 2, 3, 4, 5, 6

if SERVER then
	util.AddNetworkString("RMH_B2_Priv")
	util.AddNetworkString("RMH_B2_Note")

	function B2.SetPrivate(ply, key, val)
		if not (IsValid(ply) and ply:IsPlayer()) or ply:IsBot() then return end
		net.Start("RMH_B2_Priv")
		net.WriteString(key)
		if val == nil then
			net.WriteUInt(T_NIL, 3)
		elseif isnumber(val) then
			net.WriteUInt(T_NUM, 3)
			net.WriteDouble(val)
		elseif isbool(val) then
			net.WriteUInt(T_BOOL, 3)
			net.WriteBool(val)
		elseif isstring(val) then
			net.WriteUInt(T_STR, 3)
			net.WriteString(val)
		elseif istable(val) then
			net.WriteUInt(T_LIST, 3)
			local n = 0
			for _, p in ipairs(val) do if IsValid(p) then n = n + 1 end end
			net.WriteUInt(math.min(n, 255), 8)
			local w = 0
			for _, p in ipairs(val) do
				if IsValid(p) and w < 255 then
					net.WriteUInt(p:EntIndex(), 8)
					w = w + 1
				end
			end
		elseif IsEntity(val) then
			net.WriteUInt(T_PLY, 3)
			net.WriteUInt(IsValid(val) and val:EntIndex() or 0, 8)
		else
			net.WriteUInt(T_NIL, 3)
		end
		net.Send(ply)
	end

	function B2.ClearPrivate(ply)
		net.Start("RMH_B2_Priv")
		net.WriteString("")
		net.WriteUInt(T_CLEAR, 3)
		if IsValid(ply) then net.Send(ply) else net.Broadcast() end
	end

	-- chat line (+ optional on-screen toast) to one player, a list, or everyone (nil).
	-- The toast uses the shared RMH role toast (RMHTTT.Roles.Notify) when available, else our own banner.
	function B2.Notify(target, col, text, banner, duration)
		local shared_toast = banner and R.Roles and R.Roles.Notify
		net.Start("RMH_B2_Note")
		net.WriteColor(col or color_white, false)
		net.WriteString(text)
		net.WriteBool(banner and not shared_toast and true or false)
		net.WriteFloat(duration or 5)
		if target == nil then
			net.Broadcast()
		else
			net.Send(target)
		end
		if shared_toast then R.Roles.Notify(target == nil and true or target, text, col or color_white) end
	end
else
	B2.Priv = B2.Priv or {}

	net.Receive("RMH_B2_Priv", function()
		local key = net.ReadString()
		local t = net.ReadUInt(3)
		if t == T_CLEAR then B2.Priv = {} return end
		local val
		if t == T_NUM then
			val = net.ReadDouble()
		elseif t == T_BOOL then
			val = net.ReadBool()
		elseif t == T_STR then
			val = net.ReadString()
		elseif t == T_PLY then
			local idx = net.ReadUInt(8)
			val = idx > 0 and Entity(idx) or nil
		elseif t == T_LIST then
			val = {}
			for i = 1, net.ReadUInt(8) do
				local p = Entity(net.ReadUInt(8))
				if IsValid(p) then val[#val + 1] = p end
			end
		end
		B2.Priv[key] = val
	end)

	function B2.GetPrivate(key, default)
		local v = B2.Priv[key]
		if v == nil then return default end
		return v
	end

	B2.Banners = B2.Banners or {}

	function B2.ShowBanner(text, col, duration)
		local b = {text = text, col = col or color_white, start = CurTime(), dur = duration or 5}
		table.insert(B2.Banners, 1, b)
		while #B2.Banners > 3 do table.remove(B2.Banners) end
	end

	net.Receive("RMH_B2_Note", function()
		local col = net.ReadColor(false)
		local text = net.ReadString()
		local banner = net.ReadBool()
		local dur = net.ReadFloat()
		chat.AddText(col, "[RMH] ", color_white, text)
		if banner then B2.ShowBanner(text, col, dur) end
	end)
end

hook.Add("TTTPrepareRound", "RMH_B2_ClearPrivate", function()
	if CLIENT then
		B2.Priv = {}
		B2.Banners = {}
	end
end)

---------------------------------------------------------------------------
-- Server: corpses, spawning, revive, role changes
---------------------------------------------------------------------------
if SERVER then
	function B2.CorpseOwner(rag)
		if not (IsValid(rag) and rag.player_ragdoll and rag.sid64) then return nil end
		local p = player.GetBySteamID64(rag.sid64)
		return IsValid(p) and p or nil
	end

	function B2.FindCorpse(ply)
		if not IsValid(ply) then return nil end
		if IsValid(ply.server_ragdoll) and ply.server_ragdoll.sid64 == ply:SteamID64() then return ply.server_ragdoll end
		local sid = ply:SteamID64()
		for _, ent in ipairs(ents.FindByClass("prop_ragdoll")) do
			if ent.player_ragdoll and ent.sid64 == sid then return ent end
		end
		return nil
	end

	-- player ragdoll the player is looking at within range
	function B2.TraceCorpse(ply, range)
		local tr = util.TraceLine({
			start = ply:GetShootPos(),
			endpos = ply:GetShootPos() + ply:GetAimVector() * (range or 96),
			filter = ply,
			mask = MASK_SHOT,
		})
		local ent = tr.Entity
		if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and ent.player_ragdoll then return ent end
		return nil
	end

	local HULL_MIN, HULL_MAX = Vector(-16, -16, 0), Vector(16, 16, 72)

	local function Clear(pos)
		local tr = util.TraceHull({start = pos + Vector(0, 0, 4), endpos = pos + Vector(0, 0, 4), mins = HULL_MIN, maxs = HULL_MAX, mask = MASK_PLAYERSOLID})
		return not tr.Hit
	end

	-- free standing spot at/around pos (ring search like ToT's FindRespawnLocation, plus the spot itself)
	function B2.FindSpawnNear(pos)
		if not pos then return nil end
		-- drop to the floor first so corpses lying on stairs/props still give a sane height
		local down = util.TraceLine({start = pos + Vector(0, 0, 32), endpos = pos - Vector(0, 0, 128), mask = MASK_PLAYERSOLID_BRUSHONLY})
		local base = down.Hit and down.HitPos or pos
		if Clear(base) then return base end
		for _, dist in ipairs({40, 64, 96}) do
			for a = 0, 330, 30 do
				local r = math.rad(a)
				local p = base + Vector(math.cos(r) * dist, math.sin(r) * dist, 0)
				-- must be reachable from the corpse, not on the other side of a wall
				local los = util.TraceLine({start = base + Vector(0, 0, 36), endpos = p + Vector(0, 0, 36), mask = MASK_PLAYERSOLID_BRUSHONLY})
				if not los.Hit and Clear(p) then return p end
			end
		end
		return nil
	end

	function B2.StartingCredits(role)
		if role == ROLE_TRAITOR then
			local cv = GetConVar("ttt_credits_starting")
			return cv and cv:GetInt() or 2
		elseif role == ROLE_DETECTIVE then
			local cv = GetConVar("ttt_det_credits_starting")
			return cv and cv:GetInt() or 1
		end
		local data = B2.RoleData(role)
		if data then
			local cv = GetConVar("ttt_" .. data.name_lower .. "_credits_starting")
			-- -1 = "as before" (see sv_credits_aliases.lua): fall through to the traitor value below
			if cv and cv:GetInt() >= 0 then return cv:GetInt() end
			if data.is_traitor_team and data.has_shop then
				local tcv = GetConVar("ttt_credits_starting")
				return tcv and tcv:GetInt() or 2
			end
		end
		return 0
	end

	-- role-specific weapons ToT's own roles only hand out at round start (no PlayerLoadout hook)
	local function GiveToTRoleExtras(ply, role)
		if role == ROLE_SERIALKILLER then
			ply:StripWeapon("weapon_zm_improvised")
			ply:Give("weapon_sk_knife")
			if ply.ResetSKSmokeTimer then ply:ResetSKSmokeTimer() end
		elseif role == ROLE_INFECTED then
			ply:Give("weapon_inf_claw")
		end
	end

	-- full role loadout for the player's CURRENT role: vanilla InLoadoutFor weapons/items + every role's
	-- PlayerLoadout hook (Jester stick, RMH role weapons ...). Note: resets equipment items like vanilla spawn.
	function B2.GiveRoleLoadout(ply)
		if not B2.IsAliveTerror(ply) then return end
		hook.Call("PlayerLoadout", GAMEMODE, ply)
		GiveToTRoleExtras(ply, ply:GetRole())
		-- RMH role framework loadouts (ROLE.loadout of the traitor-team roles etc.)
		if R.Roles and R.Roles.GiveLoadout then R.Roles.GiveLoadout(ply) end
	end

	-- change a player's role mid-round, tell everyone's client, give loadout and starting credits.
	-- opts.loadout (default true), opts.credits (default true), opts.sync (default true)
	function B2.ChangeRole(ply, new_role, opts)
		if not IsValid(ply) then return end
		opts = opts or {}
		local old_role = ply:GetRole()
		ply:SetRole(new_role)
		hook.Call("TTTPlayerRoleChanged", nil, ply, old_role, new_role)
		if B2.IsAliveTerror(ply) then
			if opts.loadout ~= false then B2.GiveRoleLoadout(ply) end
			if opts.credits ~= false then
				local c = B2.StartingCredits(new_role)
				if c > ply:GetCredits() then ply:SetCredits(c) end
			end
		end
		if opts.sync ~= false then SendFullStateUpdate() end
	end

	-- vanilla GM:PlayerDeath minus SetTeam(TEAM_SPEC): the player stays TEAM_TERROR while "dead" so a pending
	-- respawn doesn't flicker the win check. Call from a PlayerDeath hook and return true from it.
	-- ToT's win check counts such players as alive only through the jester_respawning NWBool, so it is set
	-- too (RMH: ask B1 to add a generic "rmh_respawning" check to IsAliveForWinCheck; we set both).
	-- Returns true when the caller still has to "return true" from its PlayerDeath hook (no RMH framework
	-- PlayerDeath wrapper available); with the framework the hook must return nil.
	function B2.FakeDeath(victim)
		local Roles = R.Roles
		if Roles and Roles.FakeDeath and Roles._PlayerDeathWrapper and GAMEMODE.PlayerDeath == Roles._PlayerDeathWrapper then
			Roles.FakeDeath(victim)
			victim:SetNWBool("rmh_respawning", true)
			victim:SetNWBool("jester_respawning", true)
			return false
		end
		util.StopBleeding(victim)
		GAMEMODE:PlayerSilentDeath(victim)
		victim:Freeze(false)
		victim:SetRagdollSpec(true)
		victim:Spectate(OBS_MODE_IN_EYE)
		victim:SpectateEntity(victim.server_ragdoll or victim:GetRagdollEntity())
		victim:Flashlight(false)
		victim:Extinguish()
		victim:SetNWBool("rmh_respawning", true)
		victim:SetNWBool("jester_respawning", true)
		if HasteMode() and GetRoundState() == ROUND_ACTIVE then
			IncRoundEnd(GetConVar("ttt_haste_minutes_per_death"):GetFloat() * 60)
		end
		return true
	end

	function B2.ClearFakeDeath(ply)
		if not IsValid(ply) then return end
		if ply:GetNWBool("rmh_respawning", false) then
			ply:SetNWBool("rmh_respawning", false)
			ply:SetNWBool("jester_respawning", false)
		end
	end

	-- bring a dead player back at their corpse (or rag/pos given) keeping their role.
	-- opts.health, opts.role (override role), opts.keep_corpse, opts.credits (number, default corpse credits)
	-- returns true on success
	function B2.Revive(ply, rag, opts)
		if not IsValid(ply) or ply:Alive() then return false end
		if not B2.RoundActive() then return false end
		opts = opts or {}
		rag = rag or B2.FindCorpse(ply)
		local role = opts.role or ply:GetRole()
		local pos = IsValid(rag) and B2.FindSpawnNear(rag:GetPos()) or nil
		local yaw = IsValid(rag) and rag:GetAngles().y or nil
		local credits = opts.credits
		if credits == nil then credits = IsValid(rag) and CORPSE.GetCredits(rag, 0) or 0 end

		-- RMH role framework revive: proper corpse removal (DNA, spectators), loadouts, role sync
		local Roles = R.Roles
		if Roles and Roles.Revive then
			local ok = Roles.Revive(ply, {
				role = role, corpse = rag, health = opts.health,
				credits = credits > 0 and credits or nil,
				remove_corpse = not opts.keep_corpse,
			})
			if not ok then return false end
			B2.ClearFakeDeath(ply)
			ply:SetRagdollSpec(false)
			GiveToTRoleExtras(ply, ply:GetRole())
			hook.Run("RMHTTT_PlayerRevived", ply, opts.reviver)
			return true
		end

		ply:SetRagdollSpec(false)
		if not ply:SpawnForRound(true) then
			B2.ClearFakeDeath(ply)
			return false
		end
		ply:SetRole(role)
		B2.ClearFakeDeath(ply)
		if pos then
			ply:SetPos(pos)
			if yaw then ply:SetEyeAngles(Angle(0, yaw, 0)) end
		end
		if opts.health then ply:SetHealth(math.min(opts.health, ply:GetMaxHealth())) end
		if credits and credits > 0 then ply:SetCredits(credits) end

		if IsValid(rag) and not opts.keep_corpse then
			rag:Remove()
		end
		ply.server_ragdoll = nil

		-- Spawn already ran PlayerLoadout for the role; ToT roles without a PlayerLoadout hook need extras
		GiveToTRoleExtras(ply, role)
		hook.Run("RMHTTT_PlayerRevived", ply, opts.reviver)
		SendFullStateUpdate()
		return true
	end
end

---------------------------------------------------------------------------
-- Weapons: common setup for role-only SWEPs (not buyable, not droppable, vanish when dropped on death)
---------------------------------------------------------------------------
function B2.SetupRoleSWEP(SWEP)
	SWEP.Base = "weapon_tttbase"
	-- unique Kind: WEAPON_ROLE (8) is also the detective DNA scanner's, which blocked Give() after a role change
	SWEP.Kind = RMHTTT.UniqueKind(RMHTTT.SWEPClass(SWEP))
	SWEP.Slot = 7
	SWEP.CanBuy = nil
	SWEP.LimitedStock = false
	SWEP.AllowDrop = false
	SWEP.AutoSpawnable = false
	SWEP.Spawnable = false
	SWEP.AdminSpawnable = true
	SWEP.NoSights = true
	SWEP.IsSilent = true
	SWEP.Category = "RMH TTT Roles"

	function SWEP:PreDrop(death_drop)
		if SERVER then self:Remove() end
	end

	function SWEP:OnDrop()
		if SERVER and IsValid(self) then self:Remove() end
	end

	-- role SWEPs never show up as a ground pickup for someone else
	function SWEP:ShouldDropOnDie() return false end
end

---------------------------------------------------------------------------
-- Client: role HUD. Uses the shared RMH role UI from Town of Terror's role-FX skin when it exists
-- (RMHTTT.Roles.DrawStatus -> TOT_DrawRoleFX "rmh_role_status", "rmh_progress"), so every role looks the
-- same and server owners can reskin it through tot_rolefx; otherwise draws an equivalent panel itself.
--   B2.DrawStatus(role_data, lines)   lines = {{label=, value=, frac=, col=}, ...}  (keep and reuse the table)
--   B2.DrawHoldProgress(frac, label, col, time_left)
---------------------------------------------------------------------------
if CLIENT then
	local function FallbackStatus(role_data, lines)
		local T, UI = R.Theme, R.UI
		if not (T and UI) then return end
		local S = T.S
		local w, row = S(240), S(26)
		local h = S(36) + #lines * row + S(6)
		local x, y = S(16), math.floor(ScrH() * 0.5 - h / 2)
		local col = role_data.color
		UI.Panel(x, y, w, h, {accent = col})
		UI.Text(role_data.name, T.Font(18, 800), x + S(16), y + S(18), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local ly = y + S(36)
		for _, ln in ipairs(lines) do
			UI.Text(ln.label or "", T.Font(15, 500), x + S(16), ly + S(8), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			UI.Text(ln.value or "", T.Font(15, 700), x + w - S(12), ly + S(8), ln.col or T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			if ln.frac then UI.Bar(x + S(16), ly + S(17), w - S(28), S(4), ln.frac, ln.col or col) end
			ly = ly + row
		end
	end

	function B2.DrawStatus(role_data, lines)
		local Roles = R.Roles
		if Roles and Roles.DrawStatus and TOT_DrawRoleFX then
			Roles.DrawStatus(role_data.name_lower or B2.NameLower(role_data.name), role_data.name, role_data.color, lines)
		else
			FallbackStatus(role_data, lines)
		end
	end

	local hold_fx = {}
	function B2.DrawHoldProgress(frac, label, col, time_left)
		frac = math.Clamp(frac or 0, 0, 1)
		if TOT_DrawRoleFX and R.Roles then
			hold_fx.label = label
			hold_fx.color = col
			hold_fx.frac = frac
			hold_fx.time_left = time_left or 0
			TOT_DrawRoleFX("rmh_progress", hold_fx)
			return
		end
		local T, UI = R.Theme, R.UI
		if not (T and UI) then return end
		local S = T.S
		local w, h = S(260), S(18)
		UI.Bar((ScrW() - w) / 2, ScrH() / 2 + S(60), w, h, frac, col or T.Accent(), {left = label})
	end

	-- is the local player an active member of this role? (common HUD guard)
	function B2.LocalIs(role_id)
		local c = LocalPlayer()
		return IsValid(c) and c:GetRole() == role_id and c:Alive() and c:IsTerror() and GetRoundState() == ROUND_ACTIVE
	end

	-- centre banners from B2.Notify(..., banner=true)
	hook.Add("HUDPaint", "RMH_B2_Banners", function()
		local list = B2.Banners
		if not list or #list == 0 then return end
		local T, UI = R.Theme, R.UI
		if not (T and UI) then return end
		local now = CurTime()
		local S = T.S
		local font = T.Font(22, 800)
		local y = math.floor(ScrH() * 0.18)
		for i = #list, 1, -1 do
			if now - list[i].start > list[i].dur then table.remove(list, i) end
		end
		for _, b in ipairs(list) do
			local age = now - b.start
			local a = math.Clamp(math.min(age * 4, (b.dur - age) * 2), 0, 1)
			local tw, th = UI.TextSize(b.text, font)
			local w, h = tw + S(40), th + S(16)
			local x = (ScrW() - w) / 2
			surface.SetAlphaMultiplier(a)
			UI.Panel(x, y, w, h, {accent = b.col, blur = false})
			UI.Text(b.text, font, ScrW() / 2 + S(3), y + h / 2, b.col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			surface.SetAlphaMultiplier(1)
			y = y + h + S(6)
		end
	end)

	-- role description strings: overrides the generic text role_loader_client adds at Initialize+0.5
	function B2.AddLanguage(role, strings)
		hook.Add("Initialize", "RMH_B2_Lang_" .. role.name, function()
			timer.Simple(0.75, function()
				if not LANG then return end
				for k, v in pairs(strings) do LANG.AddToLanguage("english", k, v) end
			end)
		end)
		-- lua refresh / late load
		if LANG and GAMEMODE then
			for k, v in pairs(strings) do LANG.AddToLanguage("english", k, v) end
		end
	end
end
