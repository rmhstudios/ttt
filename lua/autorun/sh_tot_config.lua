-- Town of Terror - Admin Config Plumbing (SHARED): net protocol + TOTConfigTooltip, shared by cl_tot_config.lua and cl_tot_mapconfig.lua

if engine.ActiveGamemode() ~= "terrortown" then return end

if SERVER then
	util.AddNetworkString("TOT_ConfigUpdate")
	util.AddNetworkString("TOT_ConfigSave")
	util.AddNetworkString("TOT_ConfigRequest")
	util.AddNetworkString("TOT_ConfigResponse")

	net.Receive("TOT_ConfigUpdate", function(len, ply)
		if not (IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin())) then return end

		local cvar_name = net.ReadString()
		local value = net.ReadString()

		if ConVarExists(cvar_name) then
			game.ConsoleCommand(cvar_name .. " " .. value .. "\n")
			print("[TOT Config] Admin " .. ply:Nick() .. " updated " .. cvar_name .. " to " .. value)

			net.Start("TOT_ConfigUpdate")
			net.WriteString(cvar_name)
			net.WriteString(value)
			net.Broadcast()
		end
	end)

	net.Receive("TOT_ConfigSave", function(len, ply)
		if not (IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin())) then return end

		local cfg_path = "cfg/server.cfg"
		local existing_cfg = file.Read(cfg_path, "GAME") or ""
		local lines = string.Explode("\n", existing_cfg)
		local new_lines = {}
		local updated = {}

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

		for _, line in ipairs(lines) do
			local trimmed = string.Trim(line)
			local matched = false

			for _, cvar_name in ipairs(all_tot_cvars) do
				if string.find(trimmed, "^" .. string.PatternSafe(cvar_name) .. "%s") then
					local cv = GetConVar(cvar_name)
					if cv then
						table.insert(new_lines, cvar_name .. " " .. cv:GetString())
						updated[cvar_name] = true
					else
						table.insert(new_lines, line)
					end
					matched = true
					break
				end
			end

			if not matched then
				table.insert(new_lines, line)
			end
		end

		table.insert(new_lines, "")
		table.insert(new_lines, "// Town of Terror Configuration")
		for _, cvar_name in ipairs(all_tot_cvars) do
			if not updated[cvar_name] then
				local cv = GetConVar(cvar_name)
				if cv then
					table.insert(new_lines, cvar_name .. " " .. cv:GetString())
				end
			end
		end

		file.Write(cfg_path, table.concat(new_lines, "\n"))
		print("[TOT Config] Admin " .. ply:Nick() .. " saved TOT configuration to server.cfg")
		ply:ChatPrint("[TOT Config] Configuration saved to server.cfg!")
	end)

	net.Receive("TOT_ConfigRequest", function(len, ply)
		if not (IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin())) then return end

		local cvar_name = net.ReadString()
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

	function PANEL:Paint(w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(10, 10, 10, 250))
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(50, 50, 50, 255))

		local x, y = 10, 10
		local line = ""
		surface.SetFont("DermaDefaultBold")

		for _, word in ipairs(string.Explode(" ", self.Text)) do
			local test = line .. word .. " "
			local lw, lh = surface.GetTextSize(test)
			if lw > 380 then
				draw.SimpleText(line, "DermaDefaultBold", x, y, Color(255, 255, 255))
				y = y + lh
				line = word .. " "
			else
				line = test
			end
		end
		draw.SimpleText(line, "DermaDefaultBold", x, y, Color(255, 255, 255))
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
