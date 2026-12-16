-- Town of Terror - Main Initialization
if engine.ActiveGamemode() ~= "terrortown" then return end

TOWNOFTERROR_LOADED = true

if SERVER then
	AddCSLuaFile("terrortown/role_loader_shared.lua")
end

include("terrortown/role_loader_shared.lua")

if SERVER then
	include("terrortown/role_loader_server.lua")
else
	include("terrortown/role_loader_client.lua")
end

LoadTOTRoles()
