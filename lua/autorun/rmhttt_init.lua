-- RMH TTT - loader. Loads lua/rmhttt/*.lua: sh_* (both realms) first, then sv_* (server) and cl_* (client),
-- each group in alphabetical order (sh_core.lua and cl_theme.lua always first) for a stable load order.
if engine.ActiveGamemode() ~= "terrortown" then return end

RMHTTT = RMHTTT or {}
RMHTTT.Version = "1.0.0"

local DIR = "rmhttt/"

local function Group(prefix)
	local out = {}
	for _, f in ipairs(file.Find(DIR .. prefix .. "*.lua", "LUA") or {}) do
		out[#out + 1] = f
	end
	table.sort(out, function(a, b)
		-- sh_core.lua / cl_theme.lua are the foundations every other file uses: always first in their group
		local pa = (a == "sh_core.lua" or a == "cl_theme.lua") and 0 or 1
		local pb = (b == "sh_core.lua" or b == "cl_theme.lua") and 0 or 1
		if pa ~= pb then return pa < pb end
		return a < b
	end)
	return out
end

local shared, server, client = Group("sh_"), Group("sv_"), Group("cl_")

for _, f in ipairs(shared) do
	if SERVER then AddCSLuaFile(DIR .. f) end
	include(DIR .. f)
end

if SERVER then
	for _, f in ipairs(client) do AddCSLuaFile(DIR .. f) end
	for _, f in ipairs(server) do include(DIR .. f) end
else
	for _, f in ipairs(client) do include(DIR .. f) end
end
