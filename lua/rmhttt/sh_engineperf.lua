-- RMH TTT - engine-level server work: model precache, a lighter round reset, and multi-threaded snapshot sending.
-- The convars are created in both realms so the F1 server settings page lists them; the work is server-only.

RMHTTT = RMHTTT or {}
local R = RMHTTT

local cv_precache = R.CVar("rmh_perf_precache", 1,
	"Load TTT weapon models while players join instead of the first time someone sees each gun (removes mid-round hitches)", 0, 1)
local cv_precache_max = R.CVar("rmh_perf_precache_max", 500,
	"Most weapon models rmh_perf_precache may add (it also always leaves half of the engine's model table free)", 0, 2000)
local cv_resetkeep = R.CVar("rmh_perf_reset_keep", 1,
	"At the round reset, keep map lights, fires and ambient sounds that nothing on the map can switch, instead of re-creating them", 0, 1)
local cv_parallel = R.CVar("rmh_perf_parallel_send", 1,
	"Send network updates on several CPU threads (sv_parallel_sendsnapshot) during rounds; off automatically whenever it is unsafe", 0, 1)

if not SERVER then return end

---------------------------------------------------------------------------------------------------------------------
-- 1. Weapon model precache
--
-- A model the engine hasn't loaded yet is read from disk (model, then its materials and textures) the moment it
-- first has to be drawn: when someone pulls out a gun nobody has used yet this map, every player who sees it
-- hitches. util.PrecacheModel puts the model in the engine's model table, which players load while they join
-- (and the server keeps loaded), so that first sight costs nothing.
--
-- It must never crowd out what matters: the model table has a hard limit (4096 entries on older builds, 8192 on
-- current ones; overflowing it crashes the server) and the map, every entity and every other addon share it.
-- So, assuming the smaller limit:
--  * the map's own use is counted first: its static props (read from the map file) and every entity's model;
--  * whatever happens, at least half of the table (2048 entries) plus a 256-entry margin stays free;
--  * at most rmh_perf_precache_max models are added, in priority order: world models of floor weapons, then of
--    shop weapons, then of other TTT weapons, then view models (only the holder sees those), and only models
--    that exist on disk and aren't already loaded;
--  * it runs once per map, as the map finishes loading, before players are in.
---------------------------------------------------------------------------------------------------------------------
local MODEL_LIMIT = 4096
local KEEP_FREE = MODEL_LIMIT / 2
local MARGIN = 256
local SPRP = 1936749168 -- 'sprp' game lump id (static props)

-- number of distinct static prop models in the map file, or nil if it can't be read
local function StaticPropModels()
	local f = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
	if not f then return nil end
	local ok, n = pcall(function()
		if f:Read(4) ~= "VBSP" then return nil end
		f:Seek(8 + 35 * 16) -- LUMP_GAME_LUMP in the header's lump directory
		local ofs, len = f:ReadLong(), f:ReadLong()
		if not ofs or ofs <= 0 or len < 4 then return 0 end
		f:Seek(ofs)
		local count = f:ReadLong()
		for _ = 1, math.min(count or 0, 64) do
			local id = f:ReadLong()
			local flags = f:ReadUShort()
			f:ReadUShort() -- version
			local gofs = f:ReadLong()
			f:ReadLong() -- length
			if id == SPRP then
				if bit.band(flags, 1) ~= 0 then return nil end -- compressed lump: unknown
				f:Seek(gofs)
				return f:ReadLong()
			end
		end
		return 0
	end)
	f:Close()
	if ok and isnumber(n) and n >= 0 and n < MODEL_LIMIT then return n end
	return nil
end

local function SwepField(t, key)
	for _ = 1, 16 do -- walk the base classes without copying anything
		if not t then return nil end
		local v = rawget(t, key)
		if v ~= nil then return v end
		t = t.Base and weapons.GetStored(t.Base)
	end
end

local function PrecacheWeaponModels()
	if not cv_precache:GetBool() then return end
	local t0 = SysTime()

	local loaded = {}
	local used = 1 -- the world
	for _, e in ents.Iterator() do
		local m = e:GetModel()
		if isstring(m) and m ~= "" then
			m = string.lower(m)
			if not loaded[m] then loaded[m] = true used = used + 1 end
		end
	end
	local props = StaticPropModels()
	used = used + (props or 600) -- unreadable map file: assume a prop-heavy map

	local room = math.min(cv_precache_max:GetInt(), MODEL_LIMIT - KEEP_FREE - MARGIN - used)
	if room <= 0 then
		R.Log("Weapon model precache skipped: the map already uses about %d of the model table", used)
		return
	end

	local tiers = {{}, {}, {}, {}}
	for _, swep in ipairs(weapons.GetList()) do
		local stored = weapons.GetStored(swep.ClassName) or swep
		if SwepField(stored, "Kind") then -- TTT weapons only
			local wm, vm = SwepField(stored, "WorldModel"), SwepField(stored, "ViewModel")
			local canbuy = SwepField(stored, "CanBuy")
			local tier = SwepField(stored, "AutoSpawnable") and 1 or (istable(canbuy) and #canbuy > 0) and 2 or 3
			if isstring(wm) then table.insert(tiers[tier], wm) end
			if isstring(vm) then table.insert(tiers[4], vm) end
		end
	end

	local added = 0
	for _, list in ipairs(tiers) do
		table.sort(list) -- stable order from map to map
		for _, m in ipairs(list) do
			if added >= room then break end
			local lm = string.lower(m)
			if lm ~= "" and not loaded[lm] and string.EndsWith(lm, ".mdl") and file.Exists(lm, "GAME") then
				loaded[lm] = true
				util.PrecacheModel(lm)
				added = added + 1
			end
		end
	end

	R.Log("Precached %d weapon models in %.0f ms (map uses about %d of %d model slots%s; at least %d stay free)",
		added, (SysTime() - t0) * 1000, used, MODEL_LIMIT, props and "" or ", static props estimated",
		MODEL_LIMIT - used - added)
end

hook.Add("InitPostEntity", "RMH_PrecacheWeaponModels", PrecacheWeaponModels)

---------------------------------------------------------------------------------------------------------------------
-- 2. Round reset: keep map entities that cannot have changed
--
-- Every round TTT calls game.CleanUpMap(), which deletes every map entity and spawns it again from the map file:
-- about 1,200 on a typical map, almost all of the reset hitch (measured: Lua is ~10 ms of ~155 ms). Lights, fires
-- and ambient sounds are often a third of them, and on most maps nothing ever touches them. game.CleanUpMap takes
-- a list of classes to leave alone; a class is added to it for the current map only when, for every entity of that
-- class the map spawns:
--  * no output anywhere on the map (buttons, triggers, logic, traitor buttons, AddOutput parameters) targets its
--    name, its class name, or a wildcard that could match either;
--  * it isn't parented to anything (a re-created parent would leave it behind);
--  * ambient_generic: it plays from its own position (no source entity that would be re-created);
--  * env_fire: it burns forever and isn't deleted when it goes out, so it looks the same every round (its
--    _firesmoke helper is kept with it).
-- Copies of those classes that Lua created (an incendiary's fire, ...) are still removed at the reset, as before.
-- rmh_perf_reset_keep 0 goes back to re-creating everything.
---------------------------------------------------------------------------------------------------------------------
local CANDIDATES = {light = true, light_spot = true, ambient_generic = true, env_fire = true}
local FIRE_INFINITE, FIRE_DELETE_WHEN_OUT = 1, 128

local mapNames = {}     -- class -> {targetname = true}
local unsafe = {}       -- class -> reason
local present = {}      -- class -> count spawned by the map
local targets = {}      -- every output target name on the map (lower case)
local wildcards = {}    -- output targets ending in *
local capturing = true
local keepList          -- computed once per map

local function AddTarget(t)
	t = string.Trim(string.lower(t))
	if t == "" or string.sub(t, 1, 1) == "!" then return end
	if string.EndsWith(t, "*") then wildcards[#wildcards + 1] = string.sub(t, 1, -2) else targets[t] = true end
end

-- "target,input,param,delay,refire" (older maps) or the same separated by ESC (char 27)
local function ParseOutput(value)
	local sep = string.find(value, "\27", 1, true) and "\27" or ","
	local parts = string.Explode(sep, value, false)
	-- an output has exactly 5 fields, the last two numbers (delay, times to fire)
	if #parts ~= 5 or not tonumber(parts[4]) or not tonumber(parts[5]) then return end
	AddTarget(parts[1])
	-- AddOutput can create new outputs at run time: "OutName target:input:param:delay:refire"
	if string.lower(string.Trim(parts[2] or "")) == "addoutput" then
		local spec = string.match(parts[3] or "", "^%s*%S+%s+(.+)$")
		if spec then
			local t = string.match(spec, "^([^:]+):")
			if t then AddTarget(t) end
		end
	end
end

hook.Add("EntityKeyValue", "RMH_ResetKeep", function(ent, key, value)
	if not capturing or not isstring(value) then return end
	local k = string.lower(key)
	-- any keyvalue shaped like an output counts, whatever the output is called (OnTrigger, PressedForward, ...)
	if string.find(value, "\27", 1, true) or string.find(value, ",.*,.*,.*,") then ParseOutput(value) end
	local cls = ent:GetClass()
	if not CANDIDATES[cls] then return end
	if k == "targetname" then
		mapNames[cls] = mapNames[cls] or {}
		mapNames[cls][string.lower(value)] = true
	elseif k == "parentname" and value ~= "" then
		unsafe[cls] = "parented"
	elseif k == "sourceentityname" and value ~= "" and cls == "ambient_generic" then
		unsafe[cls] = "plays from another entity"
	elseif k == "spawnflags" and cls == "env_fire" then
		local f = tonumber(value) or 0
		if bit.band(f, FIRE_INFINITE) == 0 or bit.band(f, FIRE_DELETE_WHEN_OUT) ~= 0 then unsafe[cls] = "burns out" end
	end
end)

local function ComputeKeepList()
	capturing = false
	for _, e in ents.Iterator() do
		local c = e:GetClass()
		if CANDIDATES[c] and e:CreatedByMap() then present[c] = (present[c] or 0) + 1 end
	end
	local keep, report = {}, {}
	for cls in pairs(CANDIDATES) do
		local reason = unsafe[cls]
		if not present[cls] then reason = reason or "none on map" end
		if not reason and targets[cls] then reason = "targeted by class" end
		if not reason then
			for name in pairs(mapNames[cls] or {}) do
				if targets[name] then reason = "switched by the map (" .. name .. ")" break end
			end
		end
		if not reason then
			for _, w in ipairs(wildcards) do
				if string.StartWith(cls, w) then reason = "wildcard target" break end
				for name in pairs(mapNames[cls] or {}) do
					if string.StartWith(name, w) then reason = "wildcard target" break end
				end
				if reason then break end
			end
		end
		if reason then
			report[#report + 1] = cls .. ": " .. reason
		else
			keep[#keep + 1] = cls
			if cls == "env_fire" then keep[#keep + 1] = "_firesmoke" end
			report[#report + 1] = string.format("%s: kept (%d)", cls, present[cls])
		end
	end
	keepList = keep
	table.sort(report)
	R.Log("Round reset: %s", table.concat(report, ", "))
end

hook.Add("InitPostEntity", "RMH_ResetKeep", ComputeKeepList)

-- remove what Lua created of a kept class (the engine won't, since the class is filtered)
local function RemoveNonMapCopies()
	local fires
	for _, cls in ipairs(keepList) do
		for _, e in ipairs(ents.FindByClass(cls)) do
			if cls == "_firesmoke" then
				-- the map's fires create their smoke themselves: keep the smoke sitting on a map fire
				if not fires then
					fires = {}
					for _, f in ipairs(ents.FindByClass("env_fire")) do
						if f:CreatedByMap() then fires[#fires + 1] = f:GetPos() end
					end
				end
				local pos, onMapFire = e:GetPos(), false
				for i = 1, #fires do
					if pos:DistToSqr(fires[i]) < 4 then onMapFire = true break end
				end
				if not onMapFire then e:Remove() end
			elseif not e:CreatedByMap() then
				e:Remove()
			end
		end
	end
end

local origCleanUpMap = game.CleanUpMap
function game.CleanUpMap(dontSendToClients, extraFilters, callback)
	if keepList and #keepList > 0 and cv_resetkeep:GetBool() then
		local ok, err = pcall(RemoveNonMapCopies)
		if not ok then R.Log("Round reset keep: %s", tostring(err)) end
		local filters = {}
		if istable(extraFilters) then for _, c in ipairs(extraFilters) do filters[#filters + 1] = c end end
		for _, c in ipairs(keepList) do filters[#filters + 1] = c end
		return origCleanUpMap(dontSendToClients, filters, callback)
	end
	return origCleanUpMap(dontSendToClients, extraFilters, callback)
end

---------------------------------------------------------------------------------------------------------------------
-- 3. Multi-threaded snapshot sending (sv_parallel_sendsnapshot), only while it is safe
--
-- The engine can build and send each player's network update on its own CPU thread. It's off by default because
-- of crash reports going back to 2013. What is known about them (Facepunch garrysmod-issues #697, #5316, #6465,
-- Valve Source-1-Games #11, the June/July 2023 GMod updates):
--  * a race between the sending threads and the frame snapshot list: fixed with a lock in June 2023;
--  * a player is kicked from inside a sending thread ("SendData reliable data too big" / "Couldn't send snapshot",
--    when too much reliable data is queued for them, most often a big burst as they join), which ran Lua
--    (player_disconnect, OnRequestFullUpdate) off the main thread: Sys_Error crash. GMod now drops such events
--    instead of crashing, so they can go missing instead;
--  * the remaining unfixed race shows up when the server misses frames (a hitch, then catch-up frames).
-- So it is only on during the part of a round where none of that happens, and off (single-threaded, as before):
--  * while any player is joining: from the moment their player entity is created until 20 s after they are fully
--    in (their full update, join data and gameevents all happen single-threaded);
--  * from the end of a round until 5 s after the next one starts (map clean-up, respawns, role and shop data,
--    map vote, map change);
--  * for 10 s after any server hitch (a tick 4x longer than it should be), covering the catch-up frames;
--  * for the first 30 s of each map.
-- Nothing in this addon pack listens for OnRequestFullUpdate or player_disconnect. Changing it takes effect between
-- frames (the engine reads it once per frame). rmh_perf_parallel_send 0 puts back the value server.cfg had.
-- Bots don't receive snapshots, so this can only be judged with real players.
---------------------------------------------------------------------------------------------------------------------
local cv_engine = GetConVar("sv_parallel_sendsnapshot")
local ownerValue = cv_engine and cv_engine:GetInt() or 0
local managing = false
local joining = {}      -- player -> time until which they count as joining
local holdUntil = 0     -- off until this SysTime() (hitches, map start, round start)
local roundActive = false
local lastTick = SysTime()
local HITCH = 4

-- Lua may not set an engine convar directly; the console command runs at the start of the next server frame.
local pending
local function SetEngine(v)
	if not cv_engine then return end
	if pending == nil and cv_engine:GetInt() == v then return end
	if pending == v then return end
	pending = v
	RunConsoleCommand("sv_parallel_sendsnapshot", tostring(v))
end

local function Safe(now)
	if not roundActive or now < holdUntil then return false end
	for ply, untilT in pairs(joining) do
		if not IsValid(ply) or now >= untilT then joining[ply] = nil else return false end
	end
	return true
end

local function Hold(seconds)
	holdUntil = math.max(holdUntil, SysTime() + seconds)
	if managing then SetEngine(0) end
end

hook.Add("Tick", "RMH_ParallelSend", function()
	if pending ~= nil and cv_engine and cv_engine:GetInt() == pending then pending = nil end
	local now = SysTime()
	local dt = now - lastTick
	lastTick = now
	if not cv_parallel:GetBool() then
		if managing then managing = false SetEngine(ownerValue) end
		return
	end
	if not managing then
		managing = true
		ownerValue = cv_engine and cv_engine:GetInt() or 0
		SetEngine(0)
	end
	if dt > engine.TickInterval() * HITCH then Hold(10) end
	SetEngine(Safe(now) and 1 or 0)
end)

hook.Add("InitPostEntity", "RMH_ParallelSend", function() Hold(30) end)

hook.Add("PlayerInitialSpawn", "RMH_ParallelSend", function(ply)
	if ply:IsBot() then return end -- bots get no network updates (and never send player_activate)
	joining[ply] = SysTime() + 120 -- until they are fully in (+20 s), at most 2 minutes
	if managing then SetEngine(0) end
end)

gameevent.Listen("player_activate")
hook.Add("player_activate", "RMH_ParallelSend", function(data)
	local ply = Player(data.userid)
	if IsValid(ply) then joining[ply] = SysTime() + 20 end
end)

hook.Add("TTTBeginRound", "RMH_ParallelSend", function()
	roundActive = true
	Hold(5)
end)
local function RoundOver()
	roundActive = false
	if managing then SetEngine(0) end
end
hook.Add("TTTEndRound", "RMH_ParallelSend", RoundOver)
hook.Add("TTTPrepareRound", "RMH_ParallelSend", RoundOver)
hook.Add("PreCleanupMap", "RMH_ParallelSend", RoundOver)

-- for rmh_perf_status / debugging
R.Perf = R.Perf or {}
function R.Perf.ParallelState()
	local n = 0
	for ply in pairs(joining) do if IsValid(ply) then n = n + 1 end end
	return {managing = managing, roundActive = roundActive, holdFor = math.max(0, holdUntil - SysTime()), joining = n,
		engine = cv_engine and cv_engine:GetInt()}
end

hook.Add("ShutDown", "RMH_ParallelSend", function()
	-- the next map starts single-threaded (or with whatever server.cfg had, if we stopped managing it)
	if managing then SetEngine(0) end
end)
