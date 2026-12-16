-- Town of Terror - Modular Role Loader (SHARED)
if engine.ActiveGamemode() ~= "terrortown" then return end

TOT_ROLES = TOT_ROLES or {}

local shared_files, _ = file.Find("terrortown/shared/*.lua", "LUA")
table.sort(shared_files)

for _, filename in ipairs(shared_files) do
	if SERVER then
		AddCSLuaFile("terrortown/shared/" .. filename)
	end
	include("terrortown/shared/" .. filename)
end
