-- RMH TTT - karma is off by default. The toggle is "Karma enabled" on the Admin page (ttt_karma).
--
-- This file runs before the gamemode, so the setting made here (with TTT's own flags) is the one TTT then uses,
-- with 0 as its default instead of TTT's 1. Both realms need the same default: a replicated setting is only sent
-- to clients when it differs from the server's default.

RMHTTT = RMHTTT or {}
local R = RMHTTT

local cv = CreateConVar("ttt_karma", "0", SERVER and (FCVAR_ARCHIVE + FCVAR_REPLICATED) or FCVAR_REPLICATED)

function R.KarmaOn()
	return cv:GetBool()
end

if not SERVER then return end

-- Servers with TTT's old default (1) saved are switched off once. After that, whatever an admin sets is kept.
local KARMA_MOVED = "rmhttt/karma_off.txt"
hook.Add("InitPostEntity", "RMH_KarmaOff", function()
	if file.Exists(KARMA_MOVED, "DATA") then return end
	if cv:GetBool() then
		RunConsoleCommand("ttt_karma", "0")
		R.Log("karma: on -> off (the new default; turn it on from the Admin page or with ttt_karma 1)")
	end
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write(KARMA_MOVED, "1")
end)

-- TTT only refreshes the damage penalty at the start of a round with karma on, so switching it off would leave
-- low-karma players dealing reduced damage until the map changes.
cvars.AddChangeCallback("ttt_karma", function()
	if KARMA and KARMA.ApplyKarmaAll then KARMA.ApplyKarmaAll() end
end, "RMH_KarmaToggle")

-- TTT's kick for low karma at the start of a round doesn't check whether karma is on.
hook.Add("TTTKarmaLow", "RMH_KarmaOff", function()
	if not cv:GetBool() then return false end
end)
