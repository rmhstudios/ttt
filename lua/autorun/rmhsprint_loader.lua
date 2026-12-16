-- RMH Sprint loader
-- Only runs in Trouble in Terrorist Town (including Town of Terror, which
-- runs on top of the terrortown gamemode).
if engine.ActiveGamemode() ~= "terrortown" then return end

local shared_files = {
	"rmhsprint/sh_config.lua",
	"rmhsprint/sh_core.lua",
	"rmhsprint/sh_compat.lua",
}

local client_files = {
	"rmhsprint/cl_input.lua",
	"rmhsprint/cl_hud.lua",
	"rmhsprint/cl_menu.lua",
}

if SERVER then
	for _, f in ipairs(shared_files) do AddCSLuaFile(f) end
	for _, f in ipairs(client_files) do AddCSLuaFile(f) end

	for _, f in ipairs(shared_files) do include(f) end
	include("rmhsprint/sv_core.lua")
else
	for _, f in ipairs(shared_files) do include(f) end
	for _, f in ipairs(client_files) do include(f) end
end
