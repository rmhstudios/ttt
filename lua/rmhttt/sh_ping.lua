-- RMH TTT - pings: shared settings. Press the ping key (middle mouse by default, F1 > Pings) to mark what you are
-- looking at for others: a spot, a player, a body or an item. Press it twice quickly for a red "danger" ping.
-- Traitors hold Walk (ALT) while pinging to ping only their team. Dead players and spectators ping only each
-- other. See sv_ping.lua (who gets what) and cl_ping.lua (key, drawing).
--
--   rmh_ping           1    pings on (0 = off)
--   rmh_ping_duration  7    seconds a ping stays on screen

local R = RMHTTT
R.Ping = R.Ping or {}
local P = R.Ping

P.cv_enabled = R.CVar("rmh_ping", 1, "Players can ping spots, players, bodies and items (middle mouse by default)", 0, 1)
P.cv_duration = R.CVar("rmh_ping_duration", 7, "Seconds a ping stays on screen", 2, 30)

P.KIND_SPOT = 0
P.KIND_PLAYER = 1
P.KIND_BODY = 2
P.KIND_ITEM = 3

P.RANGE = 8000
