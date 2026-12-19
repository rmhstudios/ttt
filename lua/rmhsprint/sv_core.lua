-- RMH Sprint : server

local SP = RMHSprint

util.AddNetworkString("RMHSprint_Stamina")
util.AddNetworkString("RMHSprint_SetConVar")
util.AddNetworkString("RMHSprint_ResetConVars")
util.AddNetworkString("RMHSprint_Perm")
util.AddNetworkString("RMHSprint_OpenMenu")

local MAX = SP.MAX_STAMINA

---------------------------------------------------------------------------
-- Stamina sync
---------------------------------------------------------------------------
-- NW2 vars let the client correct its prediction (and let spectators see
-- the stamina of the player they are watching).
function SP.ServerSync(ply, st, force)
	local now = CurTime()
	if not force and now - st.lastSync < 0.2 and st.exhausted == st.syncedExhausted then return end

	st.lastSync = now
	st.syncedExhausted = st.exhausted

	ply:SetNW2Float("RMHSprint_Stamina", st.stamina)
	ply:SetNW2Bool("RMHSprint_Exhausted", st.exhausted)
	ply:SetNW2Bool("RMHSprint_Sprinting", st.sprinting)
end

-- Instantly set a player's stamina (server API; also corrects the client).
function SP.SetStamina(ply, amount, exhausted)
	if not IsValid(ply) then return end

	local st = SP.GetState(ply)
	st.stamina = math.Clamp(amount, 0, MAX)
	if exhausted ~= nil then st.exhausted = exhausted end
	if st.stamina >= MAX then st.exhausted = false end

	SP.ServerSync(ply, st, true)

	net.Start("RMHSprint_Stamina")
		net.WriteFloat(st.stamina)
		net.WriteBool(st.exhausted)
	net.Send(ply)
end

function SP.AddStamina(ply, amount)
	if not IsValid(ply) then return end
	SP.SetStamina(ply, SP.GetState(ply).stamina + amount)
end

function SP.RefillStamina(ply)
	local st = SP.GetState(ply)
	st.refillTick = engine.TickCount()
	st.lastSprint = -1000
	st.sprinting = false
	SP.SetStamina(ply, MAX, false)
end

hook.Add("PlayerSpawn", "RMHSprint_Spawn", function(ply)
	if SP.GetBool("reset_on_spawn") then
		SP.RefillStamina(ply)
	end
end)

hook.Add("TTTPrepareRound", "RMHSprint_RoundReset", function()
	if not SP.GetBool("reset_on_spawn") then return end
	-- RMH (performance): players respawned for the new round were already refilled by PlayerSpawn in this same tick
	local tick = engine.TickCount()
	for _, ply in ipairs(player.GetAll()) do
		if SP.GetState(ply).refillTick ~= tick then SP.RefillStamina(ply) end
	end
end)

hook.Add("PlayerDeath", "RMHSprint_KillRefill", function(victim, _, attacker)
	local amount = SP.GetFloat("kill_refill")
	if amount <= 0 then return end
	if not (IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim and attacker:Alive()) then return end
	SP.AddStamina(attacker, amount)
end)

hook.Add("PlayerDisconnected", "RMHSprint_Cleanup", function(ply)
	SP.State[ply] = nil
end)

---------------------------------------------------------------------------
-- Permissions
---------------------------------------------------------------------------
local PRIVILEGE = "RMHSprint.Configure"

local function RegisterPrivilege()
	if CAMI and CAMI.RegisterPrivilege then
		CAMI.RegisterPrivilege({
			Name = PRIVILEGE,
			MinAccess = "superadmin",
			Description = "Change RMH Sprint server settings",
		})
	end
end
RegisterPrivilege()
hook.Add("Initialize", "RMHSprint_CAMI", RegisterPrivilege)

function SP.CheckPermission(ply, callback)
	if not IsValid(ply) then callback(true) return end -- server console
	if ply:IsSuperAdmin() then callback(true) return end
	if SP.GetBool("admins_can_edit") and ply:IsAdmin() then callback(true) return end

	if CAMI and CAMI.PlayerHasAccess then
		local answered = false
		CAMI.PlayerHasAccess(ply, PRIVILEGE, function(allowed)
			if answered then return end
			answered = true
			callback(allowed and true or false)
		end)
		return
	end

	callback(false)
end

net.Receive("RMHSprint_Perm", function(_, ply)
	-- RMH: CAMI lookups can be costly (some admin mods hit a database); one ask per second is plenty
	if not IsValid(ply) or (ply.rmh_cd_sprperm or 0) > CurTime() then return end
	ply.rmh_cd_sprperm = CurTime() + 1
	SP.CheckPermission(ply, function(allowed)
		if not IsValid(ply) then return end
		net.Start("RMHSprint_Perm")
			net.WriteBool(allowed)
		net.Send(ply)
	end)
end)

---------------------------------------------------------------------------
-- Changing server settings from the menu
---------------------------------------------------------------------------
local lastChange = {}

local function ApplySetting(setting, value)
	if setting.type == "bool" then
		value = (value ~= 0) and 1 or 0
	else
		if setting.min then value = math.max(value, setting.min) end
		if setting.max then value = math.min(value, setting.max) end
		if setting.type == "int" then value = math.Round(value) end
	end

	local cv = SP.CV[setting.id]
	if not cv then return end
	cv:SetString(tostring(value))
	return value
end

net.Receive("RMHSprint_SetConVar", function(_, ply)
	local name = net.ReadString()
	local value = net.ReadFloat()

	local setting = SP.ServerSettingIndex[name]
	if not setting or value ~= value then return end

	-- Light rate limit (sliders send while dragging, debounced client side).
	local now = RealTime()
	local key = ply:SteamID64() .. name
	if lastChange[key] and now - lastChange[key] < 0.05 then return end
	lastChange[key] = now

	SP.CheckPermission(ply, function(allowed)
		if not allowed or not IsValid(ply) then return end
		local applied = ApplySetting(setting, value)
		if applied ~= nil then
			MsgN(string.format("[RMH Sprint] %s (%s) set %s to %s", ply:Nick(), ply:SteamID(), name, tostring(applied)))
		end
	end)
end)

local function ResetAll()
	for _, s in ipairs(SP.ServerSettings) do
		ApplySetting(s, s.default)
	end
end

net.Receive("RMHSprint_ResetConVars", function(_, ply)
	SP.CheckPermission(ply, function(allowed)
		if not allowed or not IsValid(ply) then return end
		ResetAll()
		MsgN(string.format("[RMH Sprint] %s (%s) reset all server settings to defaults", ply:Nick(), ply:SteamID()))
	end)
end)

concommand.Add("rmh_sprint_reset_server_settings", function(ply)
	SP.CheckPermission(ply, function(allowed)
		if not allowed then return end
		ResetAll()
		MsgN("[RMH Sprint] Server settings reset to defaults.")
	end)
end, nil, "Reset all RMH Sprint server settings to their defaults.")

---------------------------------------------------------------------------
-- Chat commands
---------------------------------------------------------------------------
local CHAT_COMMANDS = {
	["!sprint"] = true, ["/sprint"] = true,
	["!sprintmenu"] = true, ["/sprintmenu"] = true,
	["!stamina"] = true, ["/stamina"] = true,
}

hook.Add("PlayerSay", "RMHSprint_ChatCommand", function(ply, text)
	local cmd = string.lower(string.Trim(text or ""))
	if CHAT_COMMANDS[cmd] then
		net.Start("RMHSprint_OpenMenu")
		net.Send(ply)
		return ""
	end
end)
