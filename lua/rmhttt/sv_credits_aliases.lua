-- RMH TTT - "ttt_<role>_credits_starting" works for every role that can buy things.
--
-- Vanilla TTT names its two starting-credit settings ttt_credits_starting (traitors) and
-- ttt_det_credits_starting (detectives), while Town of Terror's own shop roles use ttt_<role>_credits_starting
-- (ttt_survivalist_credits_starting...). So "ttt_traitor_credits_starting 4" did nothing. Now:
--   * ttt_traitor_credits_starting / ttt_detective_credits_starting are commands that read and set the vanilla
--     settings (one value, no copy to keep in sync)
--   * roles with a space in their name also answer to the underscored spelling
--     (ttt_serial_killer_credits_starting -> ttt_serialkiller_credits_starting)
--   * shop roles with no setting of their own (traitor-team roles like Hypnotist, Janitor, Vampire) get a real
--     ttt_<role>_credits_starting. Its default, -1, means "same as the traitors", which is what they got before.

if not SERVER then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
R.CreditAliases = R.CreditAliases or {}
local A = R.CreditAliases

-- Traitors start with 3 credits. This file runs before the gamemode, so the setting made here (with TTT's own
-- flags) is the one TTT then uses, with 3 as its default instead of TTT's 2. A value saved on the server or set in
-- server.cfg still wins.
CreateConVar("ttt_credits_starting", "3", FCVAR_ARCHIVE + FCVAR_NOTIFY)

-- Servers that ran with 13 (the old setting) are moved to 3 once. After that, whatever an admin sets is kept.
local CREDITS_MOVED = "rmhttt/traitor_credits_3.txt"
hook.Add("InitPostEntity", "RMH_TraitorCredits3", function()
	if file.Exists(CREDITS_MOVED, "DATA") then return end
	local cv = GetConVar("ttt_credits_starting")
	if not cv then return end
	if cv:GetInt() == 13 then
		RunConsoleCommand("ttt_credits_starting", "3")
		R.Log("traitor starting credits: 13 -> 3 (the new default; set ttt_credits_starting to change it)")
	end
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write(CREDITS_MOVED, "1")
end)

local function CanUse(ply)
	return not IsValid(ply) or ply:IsSuperAdmin()
end

local function Reply(ply, msg)
	if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, msg) else print(msg) end
end

-- a console command that stands in for another convar
local function Alias(name, target)
	if A[name] or GetConVar(name) or not GetConVar(target) then return end
	A[name] = target
	concommand.Add(name, function(ply, _, args)
		local cv = GetConVar(target)
		if not cv then return end
		if not args[1] then
			Reply(ply, string.format("%s = \"%s\" (same setting as %s)", name, cv:GetString(), target))
			return
		end
		if not CanUse(ply) then
			Reply(ply, name .. ": superadmins only")
			return
		end
		RunConsoleCommand(target, args[1])
	end, nil, "Starting credits (same setting as " .. target .. ")")
end

function A.Install()
	Alias("ttt_traitor_credits_starting", "ttt_credits_starting")
	Alias("ttt_detective_credits_starting", "ttt_det_credits_starting")

	if not istable(TOT_ROLES) then return end
	local seen = {}
	for _, data in pairs(TOT_ROLES) do -- listed by id and by name: once each
		if istable(data) and not seen[data] and data.has_shop and data.name_lower then
			seen[data] = true
			local own = "ttt_" .. data.name_lower .. "_credits_starting"
			if not GetConVar(own) then
				CreateConVar(own, "-1", {FCVAR_NOTIFY, FCVAR_ARCHIVE, FCVAR_REPLICATED},
					"Starting credits for " .. tostring(data.name) .. " (-1 = as before: " ..
					(data.is_traitor_team and "same as traitors" or "TTT's default") .. ")", -1, 100)
			end
			local spaced = "ttt_" .. string.lower(string.gsub(tostring(data.name or ""), "%s+", "_")) .. "_credits_starting"
			if spaced ~= own then Alias(spaced, own) end
		end
	end
end

-- Starting credits for a Town of Terror role from its own setting, or nil when it has none. -1 (the default of
-- the settings made above) means "as before": traitor-team roles get the traitor value, others are left alone.
function A.StartingCredits(role_data)
	local cv = role_data and role_data.name_lower and GetConVar("ttt_" .. role_data.name_lower .. "_credits_starting")
	if not cv then return nil end
	local n = cv:GetInt()
	if n >= 0 then return n end
	if not role_data.is_traitor_team then return nil end
	local base = GetConVar("ttt_credits_starting")
	return base and base:GetInt() or nil
end

A.Install()
hook.Add("Initialize", "RMH_CreditAliases", A.Install)
hook.Add("PostGamemodeLoaded", "RMH_CreditAliases", A.Install)
hook.Add("InitPostEntity", "RMH_CreditAliases", A.Install)
