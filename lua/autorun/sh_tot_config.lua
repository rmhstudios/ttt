-- Town of Terror - Admin Config Plumbing (SHARED): net protocol + TOTConfigTooltip, shared by cl_tot_config.lua and cl_tot_mapconfig.lua

if engine.ActiveGamemode() ~= "terrortown" then return end

if SERVER then
	util.AddNetworkString("TOT_ConfigUpdate")
	util.AddNetworkString("TOT_ConfigSave")
	util.AddNetworkString("TOT_ConfigRequest")
	util.AddNetworkString("TOT_ConfigResponse")

	-- RMH: security fixes.
	--  * TOT_ConfigUpdate ran game.ConsoleCommand(name .. " " .. value): ANY existing convar could be set (rcon_password,
	--    sv_password, sv_cheats...) and a value like "1;exec x;quit" ran arbitrary console commands. Names are now
	--    allowlisted (the same rule as the RMH settings menu plus the random-shop convars this menu edits) and values
	--    are sanitized and set with RunConsoleCommand.
	--  * TOT_ConfigRequest let an admin read any convar (rcon_password). Same allowlist now.
	--  * TOT_ConfigSave tried file.Write("cfg/server.cfg") - file.Write can only write .txt/.json/... under data/,
	--    so it always failed silently while telling the admin it had saved. Values are now saved to
	--    data/tot_config/saved_cvars.txt and re-applied on every map load (tot_config_autoload 1, the default).
	local extra_patterns = {"^weaponsrandom", "^random%w+weaponson$", "^%w+weaponlimit$"}

	local function TOT_IsEditableCVar(name)
		if not isstring(name) or #name == 0 or #name > 96 or not ConVarExists(name) then return false end
		if not string.match(name, "^[%w_]+$") then return false end

		if RMHTTT and isfunction(RMHTTT.IsEditableCVar) then
			if RMHTTT.IsEditableCVar(name) then return true end
		else
			for _, p in ipairs({"rmh_", "ttt_", "tot_", "randomat_", "ttt2_"}) do
				if string.StartWith(name, p) then return true end
			end
		end

		for _, pat in ipairs(extra_patterns) do
			if string.match(name, pat) then return true end
		end

		return false
	end

	local function SanitizeValue(value)
		value = string.gsub(tostring(value or ""), "[;\n\r\"]", "")
		return string.sub(value, 1, 256)
	end

	local function IsConfigAdmin(ply)
		return IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin())
	end

	local EditedThisMap = {} -- general-tab edits, so a later Save includes them

	net.Receive("TOT_ConfigUpdate", function(len, ply)
		if not IsConfigAdmin(ply) then return end

		local cvar_name = net.ReadString()
		local value = SanitizeValue(net.ReadString())

		if TOT_IsEditableCVar(cvar_name) then
			RunConsoleCommand(cvar_name, value)
			EditedThisMap[cvar_name] = true
			print("[TOT Config] Admin " .. ply:Nick() .. " updated " .. cvar_name .. " to " .. value)

			net.Start("TOT_ConfigUpdate")
			net.WriteString(cvar_name)
			net.WriteString(value)
			net.Broadcast()
		else
			print("[TOT Config] Rejected change of non-editable convar '" .. cvar_name .. "' from " .. ply:Nick())
		end
	end)

	local SAVE_DIR = "tot_config"
	local SAVE_PATH = SAVE_DIR .. "/saved_cvars.txt"
	local autoload = CreateConVar("tot_config_autoload", "1", FCVAR_ARCHIVE, "Re-apply convars saved from the ToT config menu (data/tot_config/saved_cvars.txt) on every map load", 0, 1)

	local function CollectToTCvars()
		local all_tot_cvars = {"ttt_startpopup_duration", "ttt_randomnewroles", "ttt_roles_in_play_public", "tot_debug", "tot_radar_debug"}

		if TOT_ROLES then
			for role_id, role_data in pairs(TOT_ROLES) do
				if type(role_id) == "number" and role_data.name_lower then
					for cvar_key in pairs(role_data.convars or {}) do
						table.insert(all_tot_cvars, "ttt_" .. role_data.name_lower .. "_" .. cvar_key)
					end
				end
			end
		end

		return all_tot_cvars
	end

	net.Receive("TOT_ConfigSave", function(len, ply)
		if not IsConfigAdmin(ply) then return end

		-- keep values saved earlier for convars that are not in the current list (e.g. general-tab convars changed
		-- through TOT_ConfigUpdate); re-read every listed one
		local saved = util.JSONToTable(file.Read(SAVE_PATH, "DATA") or "") or {}

		for _, cvar_name in ipairs(CollectToTCvars()) do
			local cv = GetConVar(cvar_name)
			if cv then saved[cvar_name] = cv:GetString() end
		end

		for name in pairs(EditedThisMap) do
			saved[name] = saved[name] or ""
		end

		-- refresh every stored value (drops convars that no longer exist / are no longer editable)
		for name in pairs(saved) do
			local cv = TOT_IsEditableCVar(name) and GetConVar(name)
			if cv then saved[name] = cv:GetString() else saved[name] = nil end
		end

		if not file.IsDir(SAVE_DIR, "DATA") then file.CreateDir(SAVE_DIR) end
		file.Write(SAVE_PATH, util.TableToJSON(saved, true))

		local ok = file.Exists(SAVE_PATH, "DATA")
		print("[TOT Config] Admin " .. ply:Nick() .. (ok and " saved" or " FAILED to save") .. " TOT configuration to data/" .. SAVE_PATH)
		ply:ChatPrint(ok and "[TOT Config] Configuration saved (data/" .. SAVE_PATH .. ", re-applied every map load)." or "[TOT Config] Saving failed!")
	end)

	hook.Add("InitPostEntity", "RMH_TOTConfigAutoload", function()
		if not autoload:GetBool() then return end
		local saved = util.JSONToTable(file.Read(SAVE_PATH, "DATA") or "")
		if not saved then return end

		-- a tick later so it lands after server.cfg / the gamemode's own convar setup
		timer.Simple(1, function()
			local n = 0
			for name, value in pairs(saved) do
				if TOT_IsEditableCVar(name) then
					RunConsoleCommand(name, SanitizeValue(value))
					n = n + 1
				end
			end
			print("[TOT Config] Re-applied " .. n .. " saved convars from data/" .. SAVE_PATH)
		end)
	end)

	net.Receive("TOT_ConfigRequest", function(len, ply)
		if not IsConfigAdmin(ply) then return end

		local cvar_name = net.ReadString()
		if not TOT_IsEditableCVar(cvar_name) then return end -- RMH: no reading rcon_password & co.

		local cv = GetConVar(cvar_name)
		if cv then
			net.Start("TOT_ConfigResponse")
			net.WriteString(cvar_name)
			net.WriteString(cv:GetString())
			net.Send(ply)
		end
	end)
end

if CLIENT then
	TOT_CONVAR_CACHE = TOT_CONVAR_CACHE or {}

	net.Receive("TOT_ConfigUpdate", function()
		TOT_CONVAR_CACHE[net.ReadString()] = net.ReadString()
	end)

	net.Receive("TOT_ConfigResponse", function()
		TOT_CONVAR_CACHE[net.ReadString()] = net.ReadString()
	end)

	function TOT_GetConVarValue(cvar_name)
		if TOT_CONVAR_CACHE[cvar_name] then
			return tonumber(TOT_CONVAR_CACHE[cvar_name]) or TOT_CONVAR_CACHE[cvar_name]
		end
		if ConVarExists(cvar_name) then
			local cv = GetConVar(cvar_name)
			if cv then return cv:GetFloat() end
		end
		return nil
	end

	function TOT_RequestConVar(cvar_name)
		net.Start("TOT_ConfigRequest")
		net.WriteString(cvar_name)
		net.SendToServer()
	end

	function TOT_RequestAllRoleConVars(role_data)
		if not role_data then return end

		for cvar_key in pairs(role_data.convars or {}) do
			TOT_RequestConVar("ttt_" .. role_data.name_lower .. "_" .. cvar_key)
		end
	end

	local PANEL = {}

	function PANEL:Init()
		self:SetDrawOnTop(true)
		self:SetSize(300, 50)
		self.Text = ""
	end

	function PANEL:SetText(txt)
		self.Text = txt
		surface.SetFont("DermaDefaultBold")

		local tw, th = surface.GetTextSize(txt)
		if tw <= 380 then
			self:SetSize(tw + 20, th + 20)
			return
		end

		-- mirrors Paint's own word-wrap so the box sizes to the real wrapped line count, not a guessed multiplier
		local line, lines, line_height = "", 0, th
		for _, word in ipairs(string.Explode(" ", txt)) do
			local test = line .. word .. " "
			local lw, lh = surface.GetTextSize(test)
			line_height = lh
			if lw > 380 then
				lines = lines + 1
				line = word .. " "
			else
				line = test
			end
		end
		if line ~= "" then lines = lines + 1 end

		-- extra line of headroom so a small font-metric rounding difference can never clip the last line
		self:SetSize(400, (lines + 1) * line_height + 20)
	end

	-- RMH perf: constant colours hoisted out of Paint (were rebuilt every frame / every wrapped line)
	local tip_border, tip_bg, tip_text = Color(10, 10, 10, 250), Color(50, 50, 50, 255), Color(255, 255, 255)
	function PANEL:Paint(w, h)
		draw.RoundedBox(4, 0, 0, w, h, tip_border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, tip_bg)

		local x, y = 10, 10
		local line = ""
		surface.SetFont("DermaDefaultBold")

		for _, word in ipairs(string.Explode(" ", self.Text)) do
			local test = line .. word .. " "
			local lw, lh = surface.GetTextSize(test)
			if lw > 380 then
				draw.SimpleText(line, "DermaDefaultBold", x, y, tip_text)
				y = y + lh
				line = word .. " "
			else
				line = test
			end
		end
		draw.SimpleText(line, "DermaDefaultBold", x, y, tip_text)
	end

	vgui.Register("TOTConfigTooltip", PANEL, "EditablePanel")

	-- keeps the tooltip on-screen instead of clipping off the right/bottom edge near the mouse
	function TOT_PositionTooltip(tooltip, mx, my)
		local tw, th = tooltip:GetSize()
		local x = math.Clamp(mx + 15, 0, ScrW() - tw - 5)
		local y = math.Clamp(my + 15, 0, ScrH() - th - 5)
		tooltip:SetPos(x, y)
	end
end
