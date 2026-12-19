-- RMH TTT - damage and kills after the round ends.
-- Vanilla TTT blocks player damage once a round is over unless ttt_postround_dm is 1 (default 0), through
-- GM:AllowPVP. rmh_postround_dm (default 1, Admin page) allows it without touching the gamemode convar, so a
-- server.cfg value of ttt_postround_dm still works when this is set to 0. Karma is not affected: TTT only
-- counts karma while a round is active.

local R = RMHTTT

local cv = R.CVar("rmh_postround_dm", 1, "Players can hurt and kill each other after the round ends", 0, 1)

local function Install()
	local GM = GAMEMODE or GM
	if not GM or GM.RMH_PostRoundInstalled or not isfunction(GM.AllowPVP) then return end
	GM.RMH_PostRoundInstalled = true
	local base = GM.AllowPVP
	GM.AllowPVP = function(self, ...)
		if cv:GetBool() and GetRoundState and GetRoundState() == ROUND_POST then return true end
		return base(self, ...)
	end
end

hook.Add("PostGamemodeLoaded", "RMH_PostRoundDM", Install)
hook.Add("Initialize", "RMH_PostRoundDM", Install)
Install()
