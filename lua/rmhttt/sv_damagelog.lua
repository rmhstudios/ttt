-- RMH TTT - damage log (server): records the round's player damage and deaths and sends them to players who may
-- read them (see sh_damagelog.lua for the settings and the rule).
--
-- Each entry: t = seconds since the round started, a/v = attacker/victim (index into the round's player list,
-- 0 = the world), ar/vr = their roles at that moment, d = health taken, h = hits merged into the entry,
-- w = weapon or entity class, ty = damage type, k = kind (damage or kill).
--
-- Hits from the same attacker on the same victim with the same weapon less than 1.5 s apart are merged into one
-- entry ("47 damage, 3 hits"), so a burst of SMG fire is one line. Fall and crush damage within 4 s of a crowbar
-- or magneto-stick push, and prop damage from a prop someone threw, are put on the player who caused them.
--
-- Admins (RMHTTT.Configure) and the server console can print the full log, roles included, with rmh_dmglog_print.

local R = RMHTTT
local DL = R.DamageLog

util.AddNetworkString("RMH_DmgLog_Req")
util.AddNetworkString("RMH_DmgLog")

local MERGE_TIME = 1.5
local PUSH_TIME = 4

local log -- the current (or last finished) round

local function NewLog()
	log = {
		entries = {},
		players = {},       -- {n = name, s = SteamID64}
		index = {},         -- player entity -> index in players
		merge = {},         -- "a:v:w" -> entry (for merging hits)
		start = CurTime(),
		final = false,
		round = log and (log.round + 1) or 0, -- 0 until the first round starts
		rev = 0,            -- bumped on every change; with the round and the roles shown, names a version of the log
		cache = nil,        -- {sig, blob} of the last version sent with every role shown (the same for everyone)
	}
end
NewLog()

local function PlayerIndex(ply)
	if not (IsValid(ply) and ply:IsPlayer()) then return 0 end
	local i = log.index[ply]
	if i then return i end
	i = #log.players + 1
	log.players[i] = {n = ply:Nick(), s = ply:SteamID64() or ""}
	log.index[ply] = i
	return i
end

local function Recording()
	return DL.cv_enabled:GetBool() and GetRoundState() == ROUND_ACTIVE and not log.final
		and #log.entries < DL.MAX_ENTRIES
end

local TYPES = {
	{DMG_FALL, "fall"}, {DMG_BURN, "burn"}, {DMG_BLAST, "blast"}, {DMG_DROWN, "drown"}, {DMG_CRUSH, "crush"},
	{DMG_BULLET, "bullet"}, {DMG_BUCKSHOT, "bullet"}, {DMG_SLASH, "slash"}, {DMG_CLUB, "club"},
	{DMG_SHOCK, "shock"}, {DMG_DISSOLVE, "dissolve"}, {DMG_POISON, "poison"}, {DMG_NERVEGAS, "poison"},
	{DMG_SONIC, "sonic"}, {DMG_ACID, "acid"},
}

local function TypeOf(dmginfo)
	for _, t in ipairs(TYPES) do
		if dmginfo:IsDamageType(t[1]) then return t[2] end
	end
	return "other"
end

local function WeaponClass(dmginfo)
	if util.WeaponFromDamage then
		local ok, wep = pcall(util.WeaponFromDamage, dmginfo)
		if ok and IsValid(wep) then return wep:GetClass() end
	end
	local inf = dmginfo:GetInflictor()
	if IsValid(inf) and inf:IsPlayer() then inf = inf:GetActiveWeapon() end
	if IsValid(inf) and not inf:IsWorld() then return inf:GetClass() end
	return ""
end

-- the player behind a hit: the attacker, the thrower of a prop, or whoever pushed the victim off a ledge
local function ResolveAttacker(victim, dmginfo, ty)
	local att = dmginfo:GetAttacker()
	if IsValid(att) and att:IsPlayer() then return att, nil end

	if (ty == "fall" or ty == "crush") and istable(victim.was_pushed) then
		local p = victim.was_pushed
		if IsValid(p.att) and p.att:IsPlayer() and p.att ~= victim and (CurTime() - (p.t or 0)) < PUSH_TIME then
			return p.att, isstring(p.wep) and p.wep or nil, "push"
		end
	end

	if IsValid(att) and not att:IsWorld() and att.GetPhysicsAttacker then
		local ok, pa = pcall(att.GetPhysicsAttacker, att, PUSH_TIME)
		if ok and IsValid(pa) and pa:IsPlayer() then return pa, att:GetClass() end
	end
	return nil, nil
end

hook.Add("PostEntityTakeDamage", "RMH_DamageLog", function(victim, dmginfo, took)
	if not took or not (IsValid(victim) and victim:IsPlayer()) or not Recording() then return end

	local dmg = dmginfo:GetDamage()
	local hp = victim:Health()
	if hp < 0 then dmg = dmg + hp end -- only the health that was actually there
	dmg = math.Round(dmg)
	if dmg < 1 then return end

	local ty = TypeOf(dmginfo)
	local att, wep_override, ty_override = ResolveAttacker(victim, dmginfo, ty)
	local wep = wep_override or WeaponClass(dmginfo)
	ty = ty_override or ty

	local now = CurTime() - log.start
	local a, v = PlayerIndex(att), PlayerIndex(victim)
	local key = a .. ":" .. v .. ":" .. wep .. ":" .. ty
	local last = log.merge[key]
	if last and last.k == DL.KIND_DAMAGE and (now - last.last) < MERGE_TIME then
		last.d = last.d + dmg
		last.h = last.h + 1
		last.last = now
		log.rev = log.rev + 1
		victim.rmh_dl_last = last
		return
	end

	local e = {
		k = DL.KIND_DAMAGE, t = now, last = now, a = a, v = v, d = dmg, h = 1, w = wep, ty = ty,
		ar = IsValid(att) and att:GetRole() or nil, vr = victim:GetRole(),
	}
	log.entries[#log.entries + 1] = e
	log.rev = log.rev + 1
	log.merge[key] = e
	victim.rmh_dl_last = e
end)

-- deaths. The killer and weapon come from the last hit on the victim when it was just now (the death hook's own
-- attacker is the world for pushes, fire and props).
hook.Add("PlayerDeath", "RMH_DamageLog", function(victim, inflictor, attacker)
	if not IsValid(victim) or not Recording() then return end
	local now = CurTime() - log.start
	local last = victim.rmh_dl_last
	victim.rmh_dl_last = nil

	local a, wep, ty = 0, "", "other"
	if last and (now - last.last) < 1 then
		a, wep, ty = last.a, last.w, last.ty
	end
	if IsValid(attacker) and attacker:IsPlayer() then
		a = PlayerIndex(attacker)
	end
	if wep == "" and IsValid(inflictor) and not inflictor:IsPlayer() and not inflictor:IsWorld() then
		wep = inflictor:GetClass()
	end

	local att = log.players[a] and IsValid(attacker) and attacker:IsPlayer() and attacker or nil
	local ar
	if att then ar = att:GetRole()
	elseif last and last.a == a then ar = last.ar end

	log.entries[#log.entries + 1] = {
		k = DL.KIND_KILL, t = now, last = now, a = a, v = PlayerIndex(victim), d = 0, h = 0, w = wep, ty = ty,
		ar = ar, vr = victim:GetRole(),
	}
	log.rev = log.rev + 1
end)

hook.Add("TTTBeginRound", "RMH_DamageLog", function()
	NewLog()
	for _, p in player.Iterator() do p.rmh_dl_last = nil end
end)

---------------------------------------------------------------------------
-- sending
---------------------------------------------------------------------------
-- roles the reader may see: everything once the round is over (or with rmh_dmglog_dead 2), otherwise only their
-- own and those of identified bodies
local function RoleFilter(reader)
	if log.final or GetRoundState() ~= ROUND_ACTIVE or DL.cv_dead:GetInt() >= 2 then return nil end
	local known = {}
	for ply, i in pairs(log.index) do
		if IsValid(ply) and (ply == reader or ply:GetNWBool("body_found", false)) then known[i] = true end
	end
	return known
end

-- names the version of the log a reader gets: the round, its changes, and which roles they may see
local function Signature(known)
	local sig = log.round .. ":" .. log.rev .. ":" .. (log.final and "f" or "l")
	if not known then return sig .. ":all" end
	local ids = {}
	for i = 1, #log.players do
		if known[i] then ids[#ids + 1] = i end
	end
	return sig .. ":" .. table.concat(ids, ",")
end

local function Payload(known, sig)
	local out = {}
	for i, e in ipairs(log.entries) do
		local ar, vr = e.ar, e.vr
		if known then
			if not known[e.a] then ar = DL.ROLE_HIDDEN end
			if not known[e.v] then vr = DL.ROLE_HIDDEN end
		end
		out[i] = {e.k, math.Round(e.t, 1), e.a, e.v, e.d, e.h, e.w, e.ty, ar or DL.ROLE_HIDDEN, vr or DL.ROLE_HIDDEN}
	end
	return {
		v = 1, sig = sig, round = log.round, final = log.final, hidden = known ~= nil,
		live = GetRoundState() == ROUND_ACTIVE and not log.final,
		players = log.players, entries = out,
	}
end

local function Build(known, sig)
	local data = Payload(known, sig)
	local blob = util.Compress(util.TableToJSON(data))
	-- one net message holds 64 KB; keep the newest entries if a huge round doesn't fit
	while blob and #blob > 60000 and #data.entries > 50 do
		local keep = math.floor(#data.entries * 0.75)
		local trimmed = {}
		for i = #data.entries - keep + 1, #data.entries do trimmed[#trimmed + 1] = data.entries[i] end
		data.entries = trimmed
		data.truncated = true
		blob = util.Compress(util.TableToJSON(data))
	end
	return blob
end

-- sends the log unless the reader already has this version (have = the version they told us they hold).
-- The version with every role shown is the same for everyone, so it is built and compressed once.
local function Send(ply, have)
	local known = RoleFilter(ply)
	local sig = Signature(known)
	if have == sig then return end
	local blob
	if known then
		blob = Build(known, sig)
	else
		if not (log.cache and log.cache.sig == sig) then log.cache = {sig = sig, blob = Build(nil, sig)} end
		blob = log.cache.blob
	end
	if not blob then return end
	net.Start("RMH_DmgLog")
	net.WriteUInt(#blob, 32)
	net.WriteData(blob, #blob)
	net.Send(ply)
end

net.Receive("RMH_DmgLog_Req", function(_, ply)
	local have = net.ReadString()
	if (ply.rmh_dl_cd or 0) > CurTime() then return end
	ply.rmh_dl_cd = CurTime() + 1
	if not DL.CanRead(ply) then return end
	Send(ply, string.sub(have or "", 1, 600))
end)

-- the round is over: everyone gets the full log, so the round report's tab is ready when it opens. A few players
-- per tick, so a big server doesn't get every copy in the same instant.
hook.Add("TTTEndRound", "RMH_DamageLog", function()
	log.final = true
	log.rev = log.rev + 1
	if not DL.cv_enabled:GetBool() then return end
	local queue = {}
	for _, p in player.Iterator() do queue[#queue + 1] = p end
	local round = log.round
	local i = 0
	timer.Create("RMH_DamageLogSend", 0.1, math.ceil(#queue / 4) + 1, function()
		if log.round ~= round then timer.Remove("RMH_DamageLogSend") return end
		for _ = 1, 4 do
			i = i + 1
			local p = queue[i]
			if not p then return end
			if IsValid(p) and DL.CanRead(p) then Send(p) end
		end
	end)
end)

---------------------------------------------------------------------------
-- console print for admins (handling reports) and the server console
---------------------------------------------------------------------------
local function Line(e)
	local function Name(i, role)
		local p = log.players[i]
		if not p then return "<world>" end
		return p.n .. (role and role >= 0 and (" [" .. R.RoleName(role) .. "]") or "")
	end
	local ts = string.format("%02d:%02d", math.floor(e.t / 60), math.floor(e.t % 60))
	if e.k == DL.KIND_KILL then
		if e.a == 0 then return ts .. "  " .. Name(e.v, e.vr) .. " died (" .. e.ty .. ")" end
		if e.a == e.v then return ts .. "  " .. Name(e.v, e.vr) .. " killed themselves (" .. (e.w ~= "" and e.w or e.ty) .. ")" end
		return ts .. "  " .. Name(e.a, e.ar) .. " KILLED " .. Name(e.v, e.vr) .. " (" .. (e.w ~= "" and e.w or e.ty) .. ")"
	end
	return string.format("%s  %s -> %s  %d dmg%s  %s", ts, Name(e.a, e.ar), Name(e.v, e.vr), e.d,
		e.h > 1 and (" (" .. e.h .. " hits)") or "", e.w ~= "" and e.w or e.ty)
end

concommand.Add("rmh_dmglog_print", function(ply)
	if IsValid(ply) and not R.CanConfigure(ply) then return end
	local lines = {"RMH damage log, round " .. log.round .. (log.final and " (finished)" or " (in progress)") .. ", "
		.. #log.entries .. " entries"}
	for _, e in ipairs(log.entries) do lines[#lines + 1] = Line(e) end
	if not IsValid(ply) then
		for _, l in ipairs(lines) do print(l) end
		return
	end
	-- to an admin's console, a few lines per tick so a long log doesn't overflow the reliable channel
	local i = 1
	local tname = "RMH_DmgLogPrint_" .. ply:EntIndex()
	timer.Create(tname, 0.05, 0, function()
		if not IsValid(ply) then timer.Remove(tname) return end
		for _ = 1, 20 do
			if not lines[i] then timer.Remove(tname) return end
			ply:PrintMessage(HUD_PRINTCONSOLE, lines[i])
			i = i + 1
		end
	end)
end)
