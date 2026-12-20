-- RMH TTT - role cards: the server remembers which role cards each player has seen (sv.db, rmh_rolecards), so a
-- card is shown once per role per player even after a restart or on another PC. See sh_rolecards.lua.

local R = RMHTTT
local RC = R.RoleCards

util.AddNetworkString("RMH_RoleCards_Hello") -- client -> server: ready, send me what I've seen
util.AddNetworkString("RMH_RoleCards_Seen")  -- server -> client: the list
util.AddNetworkString("RMH_RoleCards_Mark")  -- client -> server: I've just seen this card

local MAX_ROLES = 128

local ok_table = sql.Query([[CREATE TABLE IF NOT EXISTS rmh_rolecards (
	sid TEXT NOT NULL,
	role TEXT NOT NULL,
	seen INTEGER NOT NULL,
	PRIMARY KEY (sid, role)
)]]) ~= false
if not ok_table then R.Log("role cards: could not create the rmh_rolecards table: %s", tostring(sql.LastError())) end

local function SID(ply)
	local sid = ply:SteamID64()
	if not sid or sid == "" or sid == "0" then return nil end -- bots and listen-server oddities: nothing to store
	return sid
end

local function Seen(ply)
	local sid = SID(ply)
	if not sid then return {} end
	local rows = sql.Query("SELECT role FROM rmh_rolecards WHERE sid = " .. sql.SQLStr(sid) .. " LIMIT " .. MAX_ROLES)
	local out = {}
	if istable(rows) then
		for _, r in ipairs(rows) do
			if RC.ValidKey(r.role) then out[#out + 1] = r.role end
		end
	end
	return out
end

local function Mark(ply, key)
	local sid = SID(ply)
	if not sid or not RC.ValidKey(key) then return end
	sql.Query("INSERT OR IGNORE INTO rmh_rolecards (sid, role, seen) VALUES (" .. sql.SQLStr(sid) .. ", "
		.. sql.SQLStr(key) .. ", " .. os.time() .. ")")
end

net.Receive("RMH_RoleCards_Hello", function(_, ply)
	if (ply.rmh_rc_hello or 0) > CurTime() then return end
	ply.rmh_rc_hello = CurTime() + 5
	local list = Seen(ply)
	net.Start("RMH_RoleCards_Seen")
	net.WriteUInt(#list, 8)
	for _, k in ipairs(list) do net.WriteString(k) end
	net.Send(ply)
end)

net.Receive("RMH_RoleCards_Mark", function(_, ply)
	local key = net.ReadString()
	-- a handful per round at most (role changes); anything faster is spam
	ply.rmh_rc_marks = (ply.rmh_rc_marks or 0) + 1
	if ply.rmh_rc_marks > 40 then return end
	Mark(ply, key)
end)

hook.Add("TTTPrepareRound", "RMH_RoleCards", function()
	for _, p in player.Iterator() do p.rmh_rc_marks = 0 end
end)
