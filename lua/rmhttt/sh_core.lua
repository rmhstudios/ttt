-- RMH TTT - shared core: logging, safe calls, late-init scheduling, server convar helpers,
-- role name/colour lookup (vanilla + Town of Terror roles) and admin permission checks.

RMHTTT = RMHTTT or {}
local R = RMHTTT

R.TAG = "[RMH TTT] "

function R.Log(...)
	MsgC(Color(120, 200, 255), R.TAG, color_white, string.format(...), "\n")
end

-- pcall that reports the error with a stack instead of silently swallowing it
function R.SafeCall(name, fn, ...)
	local ok, a, b, c = xpcall(fn, debug.traceback, ...)
	if not ok then
		ErrorNoHalt(R.TAG .. name .. " failed: " .. tostring(a) .. "\n")
		return nil
	end
	return a, b, c
end

---------------------------------------------------------------------------
-- Late init: Town of Terror and several addons replace gamemode functions from
-- Initialize + timer.Simple(0..5). RMHTTT.AfterInit runs a function once those are done
-- (Initialize + delay) and again on InitPostEntity, so our overrides always end up on top.
---------------------------------------------------------------------------
R.InitQueue = R.InitQueue or {}

function R.AfterInit(id, fn, delay)
	R.InitQueue[id] = {fn = fn, delay = delay or 0.25}
	-- already initialised (lua refresh / late load): run straight away
	if R.InitDone then R.SafeCall("AfterInit " .. id, fn) end
end

hook.Add("Initialize", "RMHTTT_AfterInit", function()
	for id, job in pairs(R.InitQueue) do
		timer.Simple(job.delay, function() R.SafeCall("AfterInit " .. id, job.fn) end)
	end
	timer.Simple(0.3, function() R.InitDone = true end)
end)

hook.Add("InitPostEntity", "RMHTTT_AfterInit", function()
	-- second pass: anything that re-overrode us during the Initialize timers gets replaced again
	timer.Simple(0, function()
		for id, job in pairs(R.InitQueue) do R.SafeCall("AfterInit(post) " .. id, job.fn) end
	end)
end)

---------------------------------------------------------------------------
-- Server convars: archived + replicated so clients (menus, prediction) can read them
---------------------------------------------------------------------------
R.ServerCVars = R.ServerCVars or {}

function R.CVar(name, default, help, min, max)
	local cv = GetConVar(name)
	if not cv then
		cv = CreateConVar(name, tostring(default), {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}, help or "", min, max)
	end
	R.ServerCVars[name] = {default = tostring(default), help = help, min = min, max = max}
	return cv
end

---------------------------------------------------------------------------
-- Roles: vanilla + every Town of Terror role, with a colour and display name
---------------------------------------------------------------------------
R.VanillaRoleColors = {
	[0] = Color(46, 204, 113), -- innocent
	[1] = Color(231, 76, 60), -- traitor
	[2] = Color(52, 152, 219), -- detective
}
local VANILLA_NAMES = {[0] = "Innocent", [1] = "Traitor", [2] = "Detective"}

function R.RoleData(role)
	return TOT_ROLES and TOT_ROLES[role] or nil
end

function R.RoleColor(role)
	if role == nil then return Color(150, 150, 150) end
	local data = R.RoleData(role)
	if data and data.color then return data.color end
	return R.VanillaRoleColors[role] or Color(150, 150, 150)
end

function R.RoleName(role)
	local data = R.RoleData(role)
	if data and data.name then return data.name end
	return VANILLA_NAMES[role] or "Unknown"
end

-- "traitor", "innocent" or the independent team's name_lower (same rule ToT's scoring uses)
function R.RoleTeam(role)
	if role == (ROLE_TRAITOR or 1) then return "traitor" end
	local data = R.RoleData(role)
	if data then
		if data.is_traitor_team then return "traitor" end
		if data.is_own_team then return data.team_name or data.name_lower end
	end
	return "innocent"
end

function R.IsTraitorTeam(ply)
	if not IsValid(ply) then return false end
	if ply.GetTraitor and ply:GetTraitor() then return true end
	local data = R.RoleData(ply:GetRole())
	return data and data.is_traitor_team or false
end

---------------------------------------------------------------------------
-- Permissions: CAMI privilege when an admin mod provides it, otherwise superadmin
---------------------------------------------------------------------------
if CAMI and CAMI.RegisterPrivilege then
	CAMI.RegisterPrivilege({Name = "RMHTTT.Configure", MinAccess = "superadmin", Description = "Change RMH TTT server settings"})
end

function R.CanConfigure(ply)
	if not IsValid(ply) then return true end -- server console
	if CAMI and CAMI.PlayerHasAccess then
		local allowed = CAMI.PlayerHasAccess(ply, "RMHTTT.Configure", nil)
		if allowed ~= nil then return allowed end
	end
	return ply:IsSuperAdmin()
end

---------------------------------------------------------------------------
-- Admin convar editing from the settings menu. Only these prefixes may be changed.
---------------------------------------------------------------------------
R.EditablePrefixes = {"rmh_", "ttt_", "tot_", "randomat_", "ttt2_", "healthregen_"}

function R.IsEditableCVar(name)
	if not isstring(name) or #name > 96 or not GetConVar(name) then return false end
	for _, p in ipairs(R.EditablePrefixes) do
		if string.StartWith(name, p) then return true end
	end
	return false
end

if SERVER then
	util.AddNetworkString("RMHTTT_SetCVar")

	net.Receive("RMHTTT_SetCVar", function(_, ply)
		local name, value = net.ReadString(), net.ReadString()
		if not R.CanConfigure(ply) then return end
		if not R.IsEditableCVar(name) or #value > 256 then return end
		-- strip anything that could chain console commands
		value = string.gsub(value, "[;\n\r\"]", "")
		RunConsoleCommand(name, value)
		R.Log("%s set %s to %q", ply:Nick(), name, value)
	end)
else
	function R.SetServerCVar(name, value)
		net.Start("RMHTTT_SetCVar")
		net.WriteString(name)
		net.WriteString(tostring(value))
		net.SendToServer()
	end
end

-- Unique weapon Kind for role-granted tools, stable on server and client (derived from the class name).
-- TTT refuses to give a weapon whose Kind the player already carries, so role tools sharing WEAPON_ROLE (8)
-- with the detective's DNA scanner would silently fail when a detective changes role mid-round.
function R.UniqueKind(class)
	class = string.lower(tostring(class or ""))
	return 1000 + (tonumber(util.CRC(class)) or 0) % 1000000
end

-- class name of a SWEP table while its file is being loaded (SWEP.Folder = "weapons/<class>[.lua]")
function R.SWEPClass(SWEP)
	local f = SWEP.ClassName or SWEP.Folder or ""
	f = string.GetFileFromFilename(f)
	return (string.gsub(f, "%.lua$", ""))
end
