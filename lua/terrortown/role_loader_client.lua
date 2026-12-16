-- Town of Terror - Modular Role Loader (CLIENT)
if engine.ActiveGamemode() ~= "terrortown" then return end
if not CLIENT then return end

CreateClientConVar("ttt_infectedability", "Leap", true, false, "Selected Infected ability")

-- keep the server's copy of the ability selection in sync without polling every tick
cvars.AddChangeCallback("ttt_infectedability", function(name, old, new)
	net.Start("infectedabilitieclient")
	net.WriteString(new)
	net.SendToServer()
end, "TOTInfectedAbilitySync")

hook.Add("Initialize", "TOTLoadLanguageFiles", function()
	timer.Simple(0, function()
		if LANG then
			include("terrortown/lang/tot_english.lua")
		end
	end)
end)

local client_files, _ = file.Find("terrortown/client/*.lua", "LUA")
if client_files then
	for _, filename in ipairs(client_files) do
		include("terrortown/client/" .. filename)
	end
end

-- each terrortown/skins/<name>/ folder is one skin, picked by name via tot_hud etc
local _, skin_folders = file.Find("terrortown/skins/*", "LUA")
if skin_folders then
	for _, folder in ipairs(skin_folders) do
		local skin_files = file.Find("terrortown/skins/" .. folder .. "/*.lua", "LUA")
		for _, filename in ipairs(skin_files or {}) do
			include("terrortown/skins/" .. folder .. "/" .. filename)
		end
	end
end

-- wraps registration so every role auto-gets language strings, a win screen color, and a corpse search icon
local OriginalRegisterTOTRole = RegisterTOTRole

function RegisterTOTRole(role_data)
	role_data = OriginalRegisterTOTRole(role_data)
	if not role_data then return nil end

	hook.Add("Initialize", "TOTLang_" .. role_data.name, function()
		timer.Simple(0.5, function()
			if not LANG then return end

			local role_lower = role_data.name_lower
			local role_short = string.sub(role_lower, 1, 3)

			LANG.AddToLanguage("english", role_lower, role_data.name)
			LANG.AddToLanguage("english", "search_role_" .. role_short, "This person was a " .. role_data.name .. "!")
			LANG.AddToLanguage("english", "body_found_" .. role_short, role_data.name)

			if not LANG.GetRawTranslation("hilite_win_" .. role_lower) then
				LANG.AddToLanguage("english", "hilite_win_" .. role_lower, "THE " .. string.upper(role_data.name) .. " SURVIVED")
			end
			if not LANG.GetRawTranslation("win_" .. role_lower) then
				LANG.AddToLanguage("english", "win_" .. role_lower, "The " .. role_data.name .. " Won!")
			end
			if not LANG.GetRawTranslation("info_popup_" .. role_lower) then
				LANG.AddToLanguage("english", "info_popup_" .. role_lower, "You are a " .. role_data.name .. "!")
			end

			timer.Simple(3, function()
				if TypeToMat and TypeToMat.role then
					TypeToMat.role[role_data.id] = role_data.icon or role_short
				end
			end)
		end)
	end)

	if role_data.win_id then
		hook.Add("Initialize", "TOTWinScreen_" .. role_data.name, function()
			timer.Simple(5, function()
				if CLSCORE and CLSCORE.WinTypes then
					CLSCORE.WinTypes[role_data.win_id] = {
						Text = "hilite_win_" .. role_data.name_lower,
						BoxColor = role_data.color,
						TextColor = COLOR_WHITE,
						BackgroundColor = Color(50, 50, 50, 255)
					}
				end
			end)
		end)
	end

	if role_data.color then
		TOT_RegisterRoleHUD(role_data)
		TOT_RegisterRoleScoreboard(role_data)
	end

	return role_data
end
