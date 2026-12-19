-- RMH TTT (performance): RMH_EntsByClass(class) returns the client's entities of one class, like
-- ents.FindByClass(class), but without walking the whole entity list (1000+ entities on most maps) and building a
-- new table every time. A class is tracked from the first time it is asked for; entity create/remove hooks keep the
-- list current. Meant for hooks that run every frame (PreRender dynamic lights and the like). The returned table is
-- shared: read it, don't change it.
local IsValid, pairs = IsValid, pairs
local sets, lists, dirty = {}, {}, {}

function RMH_EntsByClass(cls)
	local set = sets[cls]
	if not set then
		set = {}
		sets[cls] = set
		for _, e in ipairs(ents.FindByClass(cls)) do set[e] = true end
		dirty[cls] = true
	end
	if dirty[cls] then
		local l = {}
		for e in pairs(set) do
			if IsValid(e) then l[#l + 1] = e else set[e] = nil end
		end
		lists[cls] = l
		dirty[cls] = false
	end
	return lists[cls]
end

local function Added(e)
	if not IsValid(e) then return end
	local set = sets[e:GetClass()]
	if set and not set[e] then
		set[e] = true
		dirty[e:GetClass()] = true
	end
end
hook.Add("OnEntityCreated", "RMH_EntsByClass", Added)
hook.Add("NetworkEntityCreated", "RMH_EntsByClass", Added)
hook.Add("EntityRemoved", "RMH_EntsByClass", function(e, fullUpdate)
	if fullUpdate then return end -- the entity stays; only its state is being refreshed
	local cls = e:GetClass()
	local set = sets[cls]
	if set and set[e] then
		set[e] = nil
		dirty[cls] = true
	end
end)
