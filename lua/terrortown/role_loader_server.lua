-- Town of Terror - Modular Role Loader (SERVER)
if engine.ActiveGamemode() ~= "terrortown" then return end
if not SERVER then return end

AddCSLuaFile("terrortown/role_loader_client.lua")
AddCSLuaFile("terrortown/lang/tot_english.lua")

-- AddCSLuaFile's every client file so a connecting client actually has them to file.Find()
local client_files_to_send, _ = file.Find("terrortown/client/*.lua", "LUA")
if client_files_to_send then
	for _, filename in ipairs(client_files_to_send) do
		AddCSLuaFile("terrortown/client/" .. filename)
	end
end

local _, skin_folders_to_send = file.Find("terrortown/skins/*", "LUA")
if skin_folders_to_send then
	for _, folder in ipairs(skin_folders_to_send) do
		local skin_files = file.Find("terrortown/skins/" .. folder .. "/*.lua", "LUA")
		for _, filename in ipairs(skin_files or {}) do
			AddCSLuaFile("terrortown/skins/" .. folder .. "/" .. filename)
			include("terrortown/skins/" .. folder .. "/" .. filename) -- lets a skin's own sv_*.lua (resource.AddFile etc) actually run
		end
	end
end

local server_files, _ = file.Find("terrortown/server/*.lua", "LUA")
if server_files then
	table.sort(server_files)
	for _, filename in ipairs(server_files) do
		include("terrortown/server/" .. filename)
	end
end
