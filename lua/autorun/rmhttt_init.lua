-- RMH TTT - loader. Loads lua/rmhttt/*.lua: sh_* (both realms) first, then sv_* (server) and cl_* (client),
-- each group in alphabetical order so the files can rely on a stable load order.
if engine.ActiveGamemode() ~= "terrortown" then return end

RMHTTT = RMHTTT or {}
RMHTTT.Version = "1.0.0"

local DIR = "rmhttt/"

local function Group(prefix)
	local out = {}
	for _, f in ipairs(file.Find(DIR .. prefix .. "*.lua", "LUA") or {}) do
		out[#out + 1] = f
	end
	table.sort(out)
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
