-- RMH TTT - pings (server). The client only says "I pinged" (and whether it was a team or danger ping); the
-- server traces from the player's own view to find what they are pointing at, so a modified client can't place
-- pings it couldn't see or learn anything from them.
--
-- Who sees a ping:
--   * living players: everyone (alive and dead)
--   * traitor team + Walk held: the traitor team only
--   * dead players and spectators: other dead players and spectators only (no ghosting through pings)
-- A pinged player is marked where they stood when pinged (the marker doesn't follow them through walls) and is
-- named "Someone" while disguised; a player you can't see (cloaked, hidden as a prop) is pinged as a spot.

local R = RMHTTT
local P = R.Ping

util.AddNetworkString("RMH_Ping")      -- client -> server: ping (bool team, bool danger)
util.AddNetworkString("RMH_PingShow")  -- server -> clients: a ping to draw

local BURST, BURST_TIME, MIN_GAP = 4, 5, 0.25
local next_id = 0

local function Alive(ply) return IsValid(ply) and ply:Alive() and ply:IsTerror() end

local function Hidden(ply)
	if ply:GetNoDraw() then return true end
	local c = ply:GetColor()
	return c and c.a < 60
end

-- the player closest to the crosshair within ~2.5 degrees that the pinger can see
local function AimedPlayer(ply, eye, dir)
	local best, best_dot = nil, math.cos(math.rad(2.5))
	for _, p in player.Iterator() do
		if p ~= ply and Alive(p) and not Hidden(p) then
			local pos = p:WorldSpaceCenter()
			local to = pos - eye
			local dist = to:Length()
			if dist < P.RANGE and dist > 1 then
				local dot = dir:Dot(to / dist)
				if dot > best_dot then
					local tr = util.TraceLine({start = eye, endpos = pos, filter = {ply, p}, mask = MASK_SHOT})
					if not tr.Hit then best, best_dot = p, dot end
				end
			end
		end
	end
	return best
end

local function BodyLabel(rag)
	if CORPSE and CORPSE.GetFound and CORPSE.GetFound(rag, false) and CORPSE.GetPlayerNick then
		local nick = CORPSE.GetPlayerNick(rag, false)
		if nick then return "Body: " .. nick end
	end
	return "Body"
end

-- what is the player pointing at: kind, position, label, item class
local function Resolve(ply)
	local eye = ply:EyePos()
	local dir = ply:GetAimVector()
	local tr = util.TraceLine({start = eye, endpos = eye + dir * P.RANGE, filter = ply, mask = MASK_SHOT})
	local ent = tr.Entity

	local target = (IsValid(ent) and ent:IsPlayer() and Alive(ent) and not Hidden(ent)) and ent or AimedPlayer(ply, eye, dir)
	if target and (not tr.Hit or eye:Distance(target:WorldSpaceCenter()) <= eye:Distance(tr.HitPos) + 64) then
		local name = target:GetNWBool("disguised", false) and "Someone" or target:Nick()
		return P.KIND_PLAYER, target:GetPos() + Vector(0, 0, 74), name, ""
	end

	if not tr.Hit then return nil end
	if IsValid(ent) then
		if ent.player_ragdoll or (CORPSE and CORPSE.IsValidBody and CORPSE.IsValidBody(ent)) then
			return P.KIND_BODY, ent:WorldSpaceCenter() + Vector(0, 0, 16), BodyLabel(ent), ""
		end
		if ent:IsWeapon() and not IsValid(ent:GetOwner()) then
			return P.KIND_ITEM, ent:WorldSpaceCenter() + Vector(0, 0, 12), "", ent:GetClass()
		end
		local cls = ent:GetClass()
		if string.StartWith(cls, "item_") and not IsValid(ent:GetOwner()) then
			return P.KIND_ITEM, ent:WorldSpaceCenter() + Vector(0, 0, 12), "", cls
		end
	end
	return P.KIND_SPOT, tr.HitPos + tr.HitNormal * 4, "", ""
end

local function Recipients(ply, team)
	local rf = {}
	if not Alive(ply) then
		for _, p in player.Iterator() do
			if not Alive(p) then rf[#rf + 1] = p end
		end
		return rf, false
	end
	if team and R.IsTraitorTeam(ply) then
		for _, p in player.Iterator() do
			if R.IsTraitorTeam(p) then rf[#rf + 1] = p end
		end
		return rf, true
	end
	for _, p in player.Iterator() do rf[#rf + 1] = p end
	return rf, false
end

net.Receive("RMH_Ping", function(_, ply)
	local team, danger = net.ReadBool(), net.ReadBool()
	if not P.cv_enabled:GetBool() or not IsValid(ply) then return end

	-- rate limit: a few in a burst, never two in the same instant. The danger version of a ping right after it
	-- (the client's double press, which can come within MIN_GAP) replaces it, once, and doesn't count again.
	local now = CurTime()
	local since = now - (ply.rmh_ping_last or 0)
	local upgrade = danger and ply.rmh_ping_id ~= nil and not ply.rmh_ping_upgraded and since < 0.6
	if not upgrade and since < MIN_GAP then return end
	local hist = ply.rmh_ping_hist or {}
	ply.rmh_ping_hist = hist
	while hist[1] and now - hist[1] > BURST_TIME do table.remove(hist, 1) end
	if not upgrade and #hist >= BURST then return end

	local kind, pos, label, cls = Resolve(ply)
	if not kind then return end
	if not upgrade then
		hist[#hist + 1] = now
		next_id = (next_id + 1) % 65536
		ply.rmh_ping_id = next_id
	end
	ply.rmh_ping_last = now
	ply.rmh_ping_upgraded = upgrade

	local rf, team_only = Recipients(ply, team)
	net.Start("RMH_PingShow")
	net.WriteUInt(ply.rmh_ping_id, 16)
	net.WriteEntity(ply)
	net.WriteUInt(kind, 3)
	net.WriteVector(pos)
	net.WriteString(string.sub(label, 1, 48))
	net.WriteString(string.sub(cls, 1, 64))
	net.WriteBool(team_only)
	net.WriteBool(danger)
	net.WriteBool(not Alive(ply))
	net.Send(rf)
end)
