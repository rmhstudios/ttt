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

	-- RMH: the server creates ROLE.convars FCVAR_REPLICATED, but a replicated convar only reaches the client
	-- if the client creates it too - client code (speed modifiers, HUDs) read nil before this
	for cvar_name, cvar_data in pairs(role_data.convars or {}) do
		local name = "ttt_" .. role_data.name_lower .. "_" .. cvar_name
		if not ConVarExists(name) then
			CreateConVar(name, tostring(cvar_data.default), {FCVAR_REPLICATED}, cvar_data.description or "")
		end
	end

	hook.Add("Initialize", "TOTLang_" .. role_data.name, function()
		timer.Simple(0.5, function()
			if not LANG then return end

			local role_lower = role_data.name_lower
			local role_short = string.sub(role_lower, 1, 3)
			local function Default(key, text)
				if not LANG.GetRawTranslation(key) then LANG.AddToLanguage("english", key, text) end
			end

			-- RMH: only fill strings the language files don't define (this used to overwrite e.g.
			-- body_found_inf "They were Infected!" with the bare word "Infected"); full-name keys are what
			-- sv_tot_corpse.lua now sends, 3-letter keys kept for old addons
			Default(role_lower, role_data.name)
			local article = string.match(role_lower, "^[aeiou]") and "an " or "a "
			Default("search_role_" .. role_lower, "This person was " .. article .. role_data.name .. "!")
			Default("body_found_" .. role_lower, "They were " .. article .. role_data.name .. "!")
			Default("search_role_" .. role_short, "This person was " .. article .. role_data.name .. "!")
			Default("body_found_" .. role_short, "They were " .. article .. role_data.name .. "!")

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
