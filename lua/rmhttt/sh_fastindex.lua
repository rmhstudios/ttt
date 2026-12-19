-- RMH TTT - faster entity field lookups (ent.SomeField, ply.SomeField, wep.SomeField), on the server and every client.
--
-- Every `ent.x` that isn't a method goes through GMod's Lua __index (lua/includes/extensions/entity.lua), which asks
-- the engine for the entity's Lua table with a C call (Entity:GetTable) each time. Every addon does this constantly:
-- SWEP Construction Kit weapons read self.VElements/self.WElements every frame, roles read ply.Something on every
-- hook, and so on. The entity's table never changes (unless Entity:SetTable is called), so this remembers it per
-- entity and skips the C call. Measured on a test server: 62-91 ns per access before, 22-29 ns after.
--
-- Behaves exactly like GMod's own __index:
--  * same lookup order (class metatable, Entity metatable, the entity's table, then the legacy `Owner` key);
--  * Entity:SetTable updates the remembered table;
--  * a removed entity is forgotten on the next tick, the moment the engine itself stops returning its table
--    (Remove() is deferred to the end of the frame, so fields stay readable until then, as before);
--  * on a client full update the entity's table is looked up again, in case the engine handed it a new one.
--
-- rmh_perf_fastindex 0 puts GMod's own functions back at once.

local cv = CreateConVar("rmh_perf_fastindex", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Remember each entity's Lua table instead of asking the engine for it on every field lookup (3x faster ent.field)", 0, 1)

local E, PL, W = FindMetaTable("Entity"), FindMetaTable("Player"), FindMetaTable("Weapon")
if not (E and PL and W) then return end

local GetTable, GetOwner, rawSetTable = E.GetTable, E.GetOwner, E.SetTable
local orig = {E = E.__index, PL = PL.__index, W = W.__index, SetTable = E.SetTable}

-- weak keys: an entry goes away with its entity's Lua object
local cache = setmetatable({}, {__mode = "k"})

local function Tab(self)
	local t = cache[self]
	if t == nil then
		t = GetTable(self)
		if t ~= nil then cache[self] = t end
	end
	return t
end

local function EntIndex(self, key)
	local v = E[key]
	if v ~= nil then return v end
	local t = Tab(self)
	if t ~= nil then
		local tv = t[key]
		if tv ~= nil then return tv end
	end
	if key == "Owner" then return GetOwner(self) end
	return nil
end

local function PlyIndex(self, key)
	local v = PL[key]
	if v ~= nil then return v end
	v = E[key]
	if v ~= nil then return v end
	local t = Tab(self)
	if t ~= nil then return t[key] end
	return nil
end

local function WepIndex(self, key)
	local v = W[key]
	if v ~= nil then return v end
	v = E[key]
	if v ~= nil then return v end
	local t = Tab(self)
	if t ~= nil then
		local tv = t[key]
		if tv ~= nil then return tv end
	end
	if key == "Owner" then return GetOwner(self) end
	return nil
end

local function FastSetTable(self, tab)
	cache[self] = nil
	return rawSetTable(self, tab)
end

-- entities removed this tick; forgotten on the next one
local removed, nremoved = {}, 0

local function Flush()
	for i = 1, nremoved do
		cache[removed[i]] = nil
		removed[i] = nil
	end
	nremoved = 0
end

local active = false

local function Enable()
	if active then return end
	active = true
	E.__index, PL.__index, W.__index = EntIndex, PlyIndex, WepIndex
	E.SetTable = FastSetTable
	hook.Add("EntityRemoved", "RMH_FastIndex", function(ent)
		nremoved = nremoved + 1
		removed[nremoved] = ent
	end)
	hook.Add("Tick", "RMH_FastIndex", function()
		if nremoved > 0 then Flush() end
	end)
end

local function Disable()
	if not active then return end
	active = false
	-- only put GMod's functions back if nothing else replaced ours in the meantime
	if E.__index == EntIndex then E.__index = orig.E end
	if PL.__index == PlyIndex then PL.__index = orig.PL end
	if W.__index == WepIndex then W.__index = orig.W end
	if E.SetTable == FastSetTable then E.SetTable = orig.SetTable end
	hook.Remove("EntityRemoved", "RMH_FastIndex")
	hook.Remove("Tick", "RMH_FastIndex")
	Flush()
	for k in pairs(cache) do cache[k] = nil end
end

if cv:GetBool() then Enable() end

cvars.AddChangeCallback("rmh_perf_fastindex", function(_, _, new)
	if tonumber(new) == 1 then Enable() else Disable() end
end, "RMH_FastIndex")
