-- RMH TTT - engine-level savings that change nothing in game.
--
-- * Widgets: GMod's base runs the widgets system (the sandbox bone/axis editing handles) for every player on
--   every tick (PlayerTick "TickWidgets": a trace per player per tick) and renders it every frame
--   (PostDrawEffects "RenderWidgets"), on the server and every client. TTT has no widgets and no addon here
--   uses them. The hooks are put back if something creates a widget entity, so nothing can break.
--
-- rmh_perf_widgets 0 keeps GMod's widget hooks.

RMHTTT = RMHTTT or {}
local R = RMHTTT

local cv_widgets = CreateConVar("rmh_perf_widgets", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Turn off GMod's sandbox widgets system (unused in TTT; back on automatically if a widget is ever created)", 0, 1)

local saved = {}
local function TakeHook(event, name)
	local tbl = hook.GetTable()[event]
	local fn = tbl and tbl[name]
	if isfunction(fn) then
		saved[#saved + 1] = {event, name, fn}
		hook.Remove(event, name)
	end
end

local function RestoreWidgets()
	for _, h in ipairs(saved) do hook.Add(h[1], h[2], h[3]) end
	saved = {}
end

local function DropWidgets()
	if not cv_widgets:GetBool() or #saved > 0 then return end
	TakeHook("PlayerTick", "TickWidgets")
	if CLIENT then TakeHook("PostDrawEffects", "RenderWidgets") end
end

hook.Add("Initialize", "RMH_PerfWidgets", DropWidgets)
hook.Add("InitPostEntity", "RMH_PerfWidgets", DropWidgets)

-- a widget entity appearing means something wants them after all: give the hooks back
hook.Add("OnEntityCreated", "RMH_PerfWidgets", function(ent)
	if #saved == 0 then return end
	local cls = ent:GetClass()
	if string.sub(cls, 1, 7) == "widget_" then RestoreWidgets() end
end)

cvars.AddChangeCallback("rmh_perf_widgets", function(_, _, new)
	if tonumber(new) == 1 then DropWidgets() else RestoreWidgets() end
end, "RMH_PerfWidgets")

R.Perf = R.Perf or {}
R.Perf.RestoreWidgets = RestoreWidgets

-- * Loadouts at the round reset: TTT respawns every player in the same server tick as the map clean-up, and each
--   respawn gives that player's loadout weapons (each one a new scripted entity, about 1.5 ms per player measured
--   on a test server). With a full server that is 35-50 ms added to the reset hitch. During the prep phase, after
--   the first rmh_perf_loadouts_per_tick players in a tick, the rest get their loadout on the following ticks
--   (24 players at 4 per tick: all done within 0.1 s of the prep phase). Nothing changes once the round is active:
--   the round-start loadouts (role weapons) are still given at once, before TTTBeginRound's hooks run.
if SERVER then
	local cv_loadouts = CreateConVar("rmh_perf_loadouts_per_tick", "4", {FCVAR_ARCHIVE},
		"Prep-phase respawn loadouts handed out per server tick (0 = all at once, as TTT does)", 0, 128)

	local queue, tickNo, givenThisTick = {}, -1, 0

	local function RunQueue()
		local per = math.max(1, cv_loadouts:GetInt())
		local n = 0
		while #queue > 0 and n < per do
			local job = table.remove(queue, 1)
			local ply = job[1]
			if IsValid(ply) and ply:Alive() and not (ply.IsSpec and ply:IsSpec()) then
				job[2](GAMEMODE, ply)
				n = n + 1
			end
		end
		if #queue == 0 then hook.Remove("Tick", "RMH_PerfLoadouts") end
	end

	local function Wrap()
		local gm = GAMEMODE or GM
		if not gm or not isfunction(gm.PlayerLoadout) or gm.RMH_LoadoutWrapped then return end
		local orig = gm.PlayerLoadout
		gm.RMH_LoadoutWrapped = true
		gm.PlayerLoadout = function(self, ply)
			local per = cv_loadouts:GetInt()
			if per <= 0 or not GetRoundState or GetRoundState() ~= ROUND_PREP then return orig(self, ply) end
			local t = engine.TickCount()
			if t ~= tickNo then tickNo, givenThisTick = t, 0 end
			if givenThisTick < per and #queue == 0 then
				givenThisTick = givenThisTick + 1
				return orig(self, ply)
			end
			for _, job in ipairs(queue) do if job[1] == ply then return end end -- already queued
			queue[#queue + 1] = {ply, orig}
			hook.Add("Tick", "RMH_PerfLoadouts", RunQueue)
		end
	end
	hook.Add("PostGamemodeLoaded", "RMH_PerfLoadouts", Wrap)
	hook.Add("Initialize", "RMH_PerfLoadouts", Wrap)
	-- a round that ends or restarts mid-queue: whoever is left gets the loadout now
	hook.Add("TTTBeginRound", "RMH_PerfLoadouts", function()
		if #queue == 0 then return end
		local q = queue
		queue = {}
		hook.Remove("Tick", "RMH_PerfLoadouts")
		for _, job in ipairs(q) do
			if IsValid(job[1]) and job[1]:Alive() and not job[1]:IsSpec() then job[2](GAMEMODE, job[1]) end
		end
	end)
end

-- Network rate floor. The engine's default sv_minrate is 3500 bytes/s, a dial-up era value: a client whose own
-- "rate" is low gets "choke" (dropped snapshots: other players and props stutter or rubber-band) whenever a lot
-- changes at once, which in TTT is exactly the round reset and round start. A floor of 100 KB/s per player is far
-- below any modern connection. Applied after server.cfg, and only while sv_minrate is still the engine default,
-- so a value the server owner set is never touched. rmh_perf_netrate 0 leaves it alone.
if SERVER then
	local cv_net = CreateConVar("rmh_perf_netrate", "1", {FCVAR_ARCHIVE},
		"Raise sv_minrate from the engine default 3500 to 100000 (players' minimum bandwidth); 0 = leave it", 0, 1)
	hook.Add("InitPostEntity", "RMH_PerfNetRate", function()
		if not cv_net:GetBool() then return end
		local minrate = GetConVar("sv_minrate")
		if minrate and minrate:GetInt() == 3500 then
			RunConsoleCommand("sv_minrate", "100000")
			if RMHTTT and RMHTTT.Log then RMHTTT.Log("sv_minrate raised from 3500 to 100000 (rmh_perf_netrate 0 to keep the engine default)") end
		end
	end)
end
