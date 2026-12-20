-- RMH TTT - damage log: shared settings and the rule for who may read it.
-- The server records every bit of player damage and every death of the round (sv_damagelog.lua); players read it
-- in the scoreboard (Tab, "Damage log" button) and in the round report ("Damage log" tab), see cl_damagelog.lua.
--
--   rmh_dmglog       1   record and show the damage log (0 = off)
--   rmh_dmglog_dead  1   0 = only after the round has ended
--                        1 = dead players and spectators can read it during the round too, with roles hidden
--                            (except their own and identified bodies); everyone sees all roles once the round ends
--                        2 = like 1, but with every role shown during the round
--
-- During the preparation phase the log of the round that just ended stays readable.

local R = RMHTTT
R.DamageLog = R.DamageLog or {}
local DL = R.DamageLog

DL.cv_enabled = R.CVar("rmh_dmglog", 1, "Record a damage log every round, readable in the scoreboard and round report", 0, 1)
DL.cv_dead = R.CVar("rmh_dmglog_dead", 1,
	"Damage log during the round: 0 = only after it ends, 1 = dead players and spectators (roles hidden), 2 = dead players and spectators (roles shown)", 0, 2)

DL.MAX_ENTRIES = 2000

-- entry kinds
DL.KIND_DAMAGE = 1
DL.KIND_KILL = 2

-- role id sent for a role the reader may not know yet
DL.ROLE_HIDDEN = -1

local function Alive(ply)
	return IsValid(ply) and ply:Alive() and ply:IsTerror()
end

-- may this player read the damage log right now? Same rule on both realms (the client only uses it to show
-- the button; the server enforces it on every request)
function DL.CanRead(ply)
	if not DL.cv_enabled:GetBool() or not IsValid(ply) then return false end
	local state = GetRoundState and GetRoundState()
	if state == ROUND_ACTIVE then
		return DL.cv_dead:GetInt() >= 1 and not Alive(ply)
	end
	-- post round (this round) and preparation (the round that just ended); nothing while waiting for players
	return state == ROUND_POST or state == ROUND_PREP
end
