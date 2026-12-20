-- Town of Terror - Round Start Popup (CLIENT): vanilla's popup doesn't know custom roles, so this shows our own via info_popup_<role>

if not CLIENT then return end

local function GetTextForRole(role)
	local menukey = Key("+menu_context", "C")

	if role == ROLE_INNOCENT then return LANG.GetTranslation("info_popup_innocent") end
	if role == ROLE_DETECTIVE then return LANG.GetParamTranslation("info_popup_detective", {menukey = menukey}) end
	if role == ROLE_TRAITOR then
		local traitors = {}
		for _, ply in player.Iterator() do
			if ply:IsTraitor() and ply ~= LocalPlayer() then table.insert(traitors, ply) end
		end

		if #traitors > 0 then
			local traitorlist = ""
			for _, ply in ipairs(traitors) do
				traitorlist = traitorlist .. string.rep(" ", 42) .. ply:Nick() .. "\n"
			end
			return LANG.GetParamTranslation("info_popup_traitor", {menukey = menukey, traitorlist = traitorlist})
		end
		return LANG.GetParamTranslation("info_popup_traitor_alone", {menukey = menukey})
	end

	local role_data = GetTOTRole(role)
	if role_data then
		local params = {role = role_data.name}
		if role_data.has_shop or role == ROLE_INFECTED then
			params.menukey = menukey
		end
		local text = LANG.GetParamTranslation("info_popup_" .. role_data.name_lower, params)
		-- RMH: special traitor roles (ROLE.is_traitor_team) get the same "your fellow traitors" list as the Traitor
		if role_data.is_traitor_team then
			local names = {}
			for _, ply in player.Iterator() do
				if ply ~= LocalPlayer() and ply:IsTraitor() then names[#names + 1] = ply:Nick() end
			end
			text = text .. "\n\n" .. (#names > 0 and ("Your fellow traitors:\n    " .. table.concat(names, "\n    "))
				or "You are the only traitor this round.")
		end
		return text
	end

	return "You have been assigned a role!"
end

local function RoleTitleAndColor(role)
	if role == ROLE_TRAITOR then return "Traitor", Color(200, 50, 50) end
	if role == ROLE_DETECTIVE then return "Detective", Color(50, 100, 200) end

	local role_data = GetTOTRole(role)
	if role_data then return role_data.name, role_data.color end

	return "Innocent", Color(100, 100, 100)
end

-- per-role "don't remind me" opt-out, persisted like the old mod's totreminder.txt pattern
local REMINDER_FILE = "tot_role_reminders.txt"

local function LoadReminderPrefs()
	if not file.Exists(REMINDER_FILE, "DATA") then return {} end
	return util.JSONToTable(file.Read(REMINDER_FILE, "DATA")) or {}
end

-- prefixed so the key never looks like a bare integer - a "3" key risks TableToJSON serializing this as an array, not an object
local function RoleKey(role)
	return "role_" .. tostring(role)
end

local function IsRoleSuppressed(role)
	return LoadReminderPrefs()[RoleKey(role)] == true
end

local function SuppressRole(role)
	local prefs = LoadReminderPrefs()
	prefs[RoleKey(role)] = true
	file.Write(REMINDER_FILE, util.TableToJSON(prefs))
end

local function TutorialPopup(role)
	local ply = LocalPlayer()
	if not IsValid(ply) or role == ROLE_INNOCENT or IsRoleSuppressed(role) then return end

	local role_name, role_color = RoleTitleAndColor(role)
	local w, h = 500, 400

	local dframe = vgui.Create("DFrame")
	dframe:SetSize(w, h)
	dframe:Center()
	dframe:SetTitle(role_name)
	dframe:SetDeleteOnClose(true)
	dframe:MakePopup()
	dframe:SetKeyboardInputEnabled(false)
	dframe.OnClose = function() gui.EnableScreenClicker(false) end
	gui.EnableScreenClicker(true)

	dframe.Paint = function(self, fw, fh)
		Derma_DrawBackgroundBlur(self, SysTime())
		draw.RoundedBox(8, 0, 0, fw, fh, Color(25, 25, 25, 255))
		draw.RoundedBoxEx(8, 0, 0, fw, 50, role_color, true, true, false, false)
		draw.SimpleText(role_name, "DermaLarge", fw / 2, 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end

	local inner = vgui.Create("DPanel", dframe)
	inner:SetPos(10, 60)
	inner:SetSize(w - 20, h - 120)
	inner.Paint = function(self, pw, ph) draw.RoundedBox(6, 0, 0, pw, ph, Color(40, 40, 40, 255)) end

	local text = vgui.Create("DLabel", inner)
	text:SetPos(15, 15)
	text:SetSize(w - 50, h - 150)
	text:SetFont("Trebuchet24")
	text:SetWrap(true)
	text:SetAutoStretchVertical(true)
	text:SetTextColor(color_white)
	text:SetText(GetTextForRole(role))

	local btn_w = (w - 40) / 2

	local ok_btn = vgui.Create("DButton", dframe)
	ok_btn:SetPos(15, h - 45)
	ok_btn:SetSize(btn_w, 35)
	ok_btn:SetText("OK, I understand")
	ok_btn:SetFont("DermaDefaultBold")
	ok_btn:SetTextColor(color_white)
	ok_btn.Paint = function(self, bw, bh)
		draw.RoundedBox(6, 0, 0, bw, bh, self:IsHovered() and Color(60, 140, 60) or Color(50, 120, 50))
	end
	ok_btn.DoClick = function() dframe:Close() end

	local dont_btn = vgui.Create("DButton", dframe)
	dont_btn:SetPos(25 + btn_w, h - 45)
	dont_btn:SetSize(btn_w, 35)
	dont_btn:SetText("Don't remind me again")
	dont_btn:SetFont("DermaDefaultBold")
	dont_btn:SetTextColor(color_white)
	dont_btn.Paint = function(self, bw, bh)
		draw.RoundedBox(6, 0, 0, bw, bh, self:IsHovered() and Color(140, 60, 60) or Color(120, 50, 50))
	end
	dont_btn.DoClick = function()
		SuppressRole(role)
		dframe:Close()
	end
end

-- vanilla's cl_popups.lua already creates this convar; grab the existing one
local startshowtime = GetConVar("ttt_startpopup_duration") or CreateConVar("ttt_startpopup_duration", "17", FCVAR_ARCHIVE)
local flash_frame = nil

local function RoundStartPopup()
	if startshowtime:GetInt() <= 0 then return end

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	local role = ply:GetRole()

	local dframe = vgui.Create("Panel")
	dframe:SetDrawOnTop(true)
	dframe:SetMouseInputEnabled(false)
	dframe:SetKeyboardInputEnabled(false)
	dframe.Paint = function(self, w, h) draw.RoundedBox(8, 0, 0, w, h, Color(0, 0, 0, 200)) end

	local dtext = vgui.Create("DLabel", dframe)
	dtext:SetFont("TabLarge")
	dtext:SetText(GetTextForRole(role))
	dtext:SizeToContents()
	dtext:SetContentAlignment(5)
	dtext:SetTextColor(color_white)

	local w, h = dtext:GetSize()
	dtext:SetPos(10, 10)
	dframe:SetSize(w + 20, h + 20)
	dframe:Center()
	dframe:AlignBottom(10)

	if IsValid(flash_frame) then flash_frame:Remove() end
	flash_frame = dframe

	timer.Simple(startshowtime:GetInt(), function()
		if IsValid(dframe) then dframe:Remove() end
	end)

	-- RMH: RMH TTT's role cards (lua/rmhttt/cl_rolecards.lua) explain each role once, without grabbing the mouse;
	-- this per-round tutorial window only opens when they are turned off (rmh_rolecards 0)
	local RC = RMHTTT and RMHTTT.RoleCards
	if RC and RC.HandlesTutorial and RC.HandlesTutorial() then return end
	timer.Simple(0.5, function()
		if IsValid(LocalPlayer()) then TutorialPopup(role) end
	end)
end

concommand.Add("ttt_role_popup", function()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	-- RMH: show the role card of your current role instead
	local RC = RMHTTT and RMHTTT.RoleCards
	if RC and RC.ShowCurrent and RC.HandlesTutorial and RC.HandlesTutorial() then
		RC.ShowCurrent()
		return
	end
	TutorialPopup(ply:GetRole())
end)

-- re-registered on Initialize so we win the "last registered" race against vanilla's own cl_popups.lua (which treats unknown roles as Traitor)
hook.Add("Initialize", "TOTOverrideStartPopup", function()
	timer.Simple(0, function()
		concommand.Add("ttt_cl_startpopup", RoundStartPopup)
	end)
end)
