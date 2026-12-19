-- RMH Sprint : settings menu (client)
--
-- Open with:  F1 (TTT settings) -> "Sprint" page (with RMH TTT) or "RMH Sprint" tab (standalone)
--             chat: !sprint  or  /sprint
--             console: rmh_sprint_menu

local SP = RMHSprint

---------------------------------------------------------------------------
-- Permission (asked from the server; the server re-checks every change)
---------------------------------------------------------------------------
SP.HasPerm = SP.HasPerm or false
local permCallbacks = {}

function SP.RequestPermission(cb)
	if cb then permCallbacks[#permCallbacks + 1] = cb end
	net.Start("RMHSprint_Perm")
	net.SendToServer()
end

net.Receive("RMHSprint_Perm", function()
	SP.HasPerm = net.ReadBool()
	local cbs = permCallbacks
	permCallbacks = {}
	for _, cb in ipairs(cbs) do
		local ok, err = pcall(cb, SP.HasPerm)
		if not ok then ErrorNoHalt("[RMH Sprint] " .. tostring(err) .. "\n") end
	end
end)

local function SendServerSetting(name, value)
	net.Start("RMHSprint_SetConVar")
		net.WriteString(name)
		net.WriteFloat(value)
	net.SendToServer()
end

---------------------------------------------------------------------------
-- Small UI helpers
---------------------------------------------------------------------------
local ACCENT = Color(70, 150, 255)

-- RMH: with RMH TTT's interface loaded the menu is built from the RMH frame and controls (same look as the
-- shop, round report and F1 window). Standalone, the plain Derma version below is used. Set per build.
local RMH = false
local function RMHAvailable()
	local R = RMHTTT
	return R and R.Theme and R.Theme.S and R.Controls and R.Controls.Header and R.Controls.Themify
		and vgui.GetControlTable("RMHFrame") and vgui.GetControlTable("RMHCheckbox") and true or false
end
local function S(px) return RMH and RMHTTT.Theme.S(px) or px end
local function F(size, weight)
	local R = RMHTTT
	return R.Skin and R.Skin.F and R.Skin.F(size, weight) or R.Theme.Font(size, weight)
end

local function Scroll(parent)
	if RMH then
		local scroll = vgui.Create("RMHScroll", parent)
		scroll:Dock(FILL)
		local canvas = scroll:GetCanvas()
		canvas:DockPadding(0, 0, S(10), S(10))
		-- wrapped help labels grow after their first layout; re-measure now and then
		canvas.Think = function(c)
			if (c.rmh_nextmeasure or 0) > RealTime() then return end
			c.rmh_nextmeasure = RealTime() + 0.5
			c:InvalidateLayout()
		end
		return scroll
	end
	local scroll = vgui.Create("DScrollPanel", parent)
	scroll:Dock(FILL)
	scroll:DockPadding(4, 4, 4, 4)
	return scroll
end

-- RMH sections: a header plus controls docked into the scroll canvas, with the DForm methods this file
-- uses (CheckBox, NumSlider, ComboBox, Button, Help, ControlHelp, AddItem) so the tabs work either way.
local SECTION = {}
SECTION.__index = SECTION

function SECTION:Add(pnl, mb)
	pnl:SetParent(self.canvas)
	pnl:Dock(TOP)
	pnl:DockMargin(0, 0, 0, S(mb or 6))
	return pnl
end

function SECTION:CheckBox(label, cvar)
	local cb = vgui.Create("RMHCheckbox")
	cb:SetText(label)
	if cvar then cb:SetConVar(cvar) end
	return self:Add(cb)
end

function SECTION:NumSlider(label, cvar, min, max, dec)
	local sl = vgui.Create("RMHSlider")
	sl:SetText(label)
	sl:SetMinMax(min or 0, max or 1)
	sl:SetDecimals(dec or 0)
	if cvar then sl:SetConVar(cvar) end
	return self:Add(sl)
end

function SECTION:ComboBox(label)
	local C = RMHTTT.Controls
	local row = C.Row(self.canvas, 34)
	local lbl = C.Label(row, label, 15, 500)
	lbl:Dock(LEFT)
	lbl:SetWide(S(220))
	local combo = vgui.Create("RMHCombo", row)
	combo:Dock(FILL)
	return combo, lbl
end

function SECTION:Button(text)
	local row = RMHTTT.Controls.Row(self.canvas, 32)
	local btn = vgui.Create("RMHButton", row)
	btn:Dock(LEFT)
	btn:SetText(text)
	surface.SetFont(F(15, 600))
	btn:SetWide(surface.GetTextSize(text) + S(32))
	return btn
end

function SECTION:Help(text)
	return RMHTTT.Controls.Help(self.canvas, text)
end

function SECTION:ControlHelp(text)
	local l = RMHTTT.Controls.Help(self.canvas, text)
	l:DockMargin(S(2), 0, 0, S(10))
	return l
end

-- AddItem(label, control) puts both on one row; AddItem(panel) adds a full-width panel
function SECTION:AddItem(a, b)
	if not b then return self:Add(a, 8) end
	local row = RMHTTT.Controls.Row(self.canvas, 34)
	a:SetParent(row)
	a:Dock(LEFT)
	a:SetWide(S(300))
	b:SetParent(row)
	b:Dock(LEFT)
	b:SetWide(S(170))
	RMHTTT.Controls.Themify(b)
	return row
end

local function Form(scroll, title)
	if RMH then
		local canvas = scroll:GetCanvas()
		RMHTTT.Controls.Header(canvas, title)
		return setmetatable({canvas = canvas}, SECTION)
	end
	local form = vgui.Create("DForm", scroll)
	form:Dock(TOP)
	form:DockMargin(0, 0, 0, 8)
	form:SetName(title)
	form:SetSpacing(6)
	return form
end

local function Label(text, bold)
	if RMH then
		local lbl = RMHTTT.Controls.Label(nil, text, 15, bold and 700 or 500)
		lbl:SetContentAlignment(4)
		return lbl
	end
	local lbl = vgui.Create("DLabel")
	lbl:SetText(text)
	lbl:SetDark(true)
	if bold then lbl:SetFont("DermaDefaultBold") end
	lbl:SizeToContents()
	return lbl
end

local function Button(parent, text)
	local btn = vgui.Create(RMH and "RMHButton" or "DButton", parent)
	btn:SetText(text)
	if RMH then btn:SetTall(S(32)) end
	return btn
end

-- A combo box bound to an integer client convar, showing labels.
local function ComboFor(form, labelText, convarName, choices, onChange)
	local combo = form:ComboBox(labelText)
	local cv = GetConVar(convarName)
	local current = cv and cv:GetInt() or 0
	for _, c in ipairs(choices) do
		combo:AddChoice(c.label, c.id, c.id == current)
	end
	combo.OnSelect = function(_, _, _, data)
		RunConsoleCommand(convarName, tostring(data))
		if onChange then onChange(data) end
	end
	return combo
end

local function BinderFor(form, labelText, convarName)
	local lbl = Label(labelText)
	local binder = vgui.Create("DBinder")
	binder:SetSize(S(140), S(RMH and 30 or 22))
	local cv = GetConVar(convarName)
	binder:SetValue(cv and cv:GetInt() or 0)
	binder.OnChange = function(_, num)
		RunConsoleCommand(convarName, tostring(num or 0))
	end
	form:AddItem(lbl, binder)
	return binder
end

local function SetLocked(pnl, locked)
	if not IsValid(pnl) then return end
	pnl:SetMouseInputEnabled(not locked)
	pnl:SetAlpha(locked and 120 or 255)
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------
local function BuildControlsTab(sheet)
	local scroll = Scroll(sheet)

	local f = Form(scroll, "Sprint key")
	ComboFor(f, "Activation", "rmh_sprint_cl_key_mode", SP.KeyModes)
	BinderFor(f, "Custom key (for 'Custom key' mode)", "rmh_sprint_cl_key")
	f:ControlHelp("Click the button, then press a key or mouse button. Right-click clears it.")
	f:NumSlider("Double-tap window (seconds)", "rmh_sprint_cl_doubletap_window", 0.1, 0.6, 2)
	f:CheckBox("Toggle sprint (press once instead of holding)", "rmh_sprint_cl_toggle")
	f:ControlHelp("In toggle mode sprint stops when you stop moving, run out of stamina or press the key again.")

	local t = Form(scroll, "Traitors and team voice chat")
	t:Help("In TTT, holding Shift (+speed) as a traitor also turns on traitor team voice chat. "
		.. "If you sprint with Shift you will talk to your team whenever you run as a traitor.\n\n"
		.. "Set a separate key here (for example Left Alt or a side mouse button) and it is used for sprinting "
		.. "only while you are a traitor, leaving Shift for voice chat.")
	BinderFor(t, "Traitor sprint key (NONE = use the normal key)", "rmh_sprint_cl_traitor_key")

	local r = Form(scroll, "Reset")
	local btn = r:Button("Reset control settings to defaults")
	btn.DoClick = function()
		SP.ResetClientSettings(function(s)
			return s.id == "key_mode" or s.id == "key" or s.id == "traitor_key" or s.id == "toggle" or s.id == "doubletap_window"
		end)
		timer.Simple(0.1, function() if SP.ReopenMenu then SP.ReopenMenu("Controls") end end)
	end

	return scroll
end

local function BuildHudTab(sheet)
	local scroll = Scroll(sheet)

	-- Live preview
	local preview = vgui.Create("DPanel", scroll)
	preview:Dock(TOP)
	preview:SetTall(S(120))
	preview:DockMargin(0, 0, 0, S(8))
	local themed = RMH
	preview.Paint = function(self, w, h)
		if themed then
			local T = RMHTTT.Theme
			RMHTTT.Controls.Box(0, 0, w, h, T.Col("solid_bg"), T.Radius())
			local l = T.Col("line")
			surface.SetDrawColor(l.r, l.g, l.b, l.a)
			for i = 0, w, S(16) do surface.DrawLine(i, 0, i, h) end
			draw.SimpleText("Preview", F(13, 700), S(10), S(8), T.Col("dim"))
		else
			draw.RoundedBox(6, 0, 0, w, h, Color(45, 50, 58))
			surface.SetDrawColor(255, 255, 255, 8)
			for i = 0, w, 16 do surface.DrawLine(i, 0, i, h) end
			draw.SimpleText("Preview", "DermaDefaultBold", 8, 6, Color(255, 255, 255, 120))
		end

		local t = RealTime()
		local cycle = (t % 8) / 8
		local stamina, sprinting, exhausted
		if cycle < 0.45 then
			stamina, sprinting, exhausted = 100 - cycle / 0.45 * 100, true, false
		elseif cycle < 0.6 then
			stamina, sprinting, exhausted = 0, false, true
		else
			stamina, sprinting, exhausted = (cycle - 0.6) / 0.4 * 100, false, (cycle - 0.6) / 0.4 * 100 < SP.GetFloat("min_restart")
		end

		local opts = SP.GetHudOptions()
		opts.scale = math.min(opts.scale, 1.6)
		SP.DrawWidget(w / 2, h / 2 + 6, stamina, sprinting, exhausted, opts)
	end

	local f = Form(scroll, "Stamina display")
	f:CheckBox("Show the stamina HUD", "rmh_sprint_cl_hud")
	ComboFor(f, "Style", "rmh_sprint_cl_hud_style", SP.HudStyles)
	ComboFor(f, "Position", "rmh_sprint_cl_hud_anchor", SP.HudAnchors)

	local place = f:Button("Drag to place on screen...")
	place.DoClick = function()
		-- close the window holding this page (the RMH Sprint window or the F1 window)
		local frame = SP.MenuFrame
		if not IsValid(frame) then
			frame = place
			local world = vgui.GetWorldPanel()
			while IsValid(frame:GetParent()) and frame:GetParent() ~= world do frame = frame:GetParent() end
		end
		if IsValid(frame) and frame ~= vgui.GetWorldPanel() then frame:Remove() end
		SP.OpenHUDEditor(function() SP.OpenMenu("HUD") end)
	end

	f:NumSlider("Size", "rmh_sprint_cl_hud_scale", 0.5, 3, 2)
	f:NumSlider("Opacity", "rmh_sprint_cl_hud_alpha", 30, 255, 0)
	f:CheckBox("Fade out when stamina is full", "rmh_sprint_cl_hud_autohide")
	f:CheckBox("Show stamina number", "rmh_sprint_cl_hud_text")
	f:CheckBox("Show 'STAMINA' label", "rmh_sprint_cl_hud_label")

	-- RMH: theme option, only when the RMH TTT interface is installed
	if RMHTTT and RMHTTT.Theme and GetConVar("rmh_sprint_cl_hud_rmhtheme") then
		f:CheckBox("Use the RMH interface theme (colours, font, position above the RMH HUD)", "rmh_sprint_cl_hud_rmhtheme")
		f:ControlHelp("While this is on the bar uses your RMH accent colour; the colour below is used when it is off.")
	end

	local c = Form(scroll, "Bar colour")
	if RMH then
		local picker = vgui.Create("RMHColorPicker")
		picker:SetColor(Color(SP.ClInt("hud_r"), SP.ClInt("hud_g"), SP.ClInt("hud_b")))
		picker.OnChange = function(_, col)
			RunConsoleCommand("rmh_sprint_cl_hud_r", tostring(col.r))
			RunConsoleCommand("rmh_sprint_cl_hud_g", tostring(col.g))
			RunConsoleCommand("rmh_sprint_cl_hud_b", tostring(col.b))
		end
		c:AddItem(picker)
	else
	local mixer = vgui.Create("DColorMixer")
	mixer:SetTall(150)
	mixer:SetPalette(true)
	mixer:SetAlphaBar(false)
	mixer:SetWangs(true)
	mixer:SetConVarR("rmh_sprint_cl_hud_r")
	mixer:SetConVarG("rmh_sprint_cl_hud_g")
	mixer:SetConVarB("rmh_sprint_cl_hud_b")
	mixer:SetColor(Color(SP.ClInt("hud_r"), SP.ClInt("hud_g"), SP.ClInt("hud_b")))
	c:AddItem(mixer)
	end
	c:ControlHelp("The bar turns red when you are low and pulses when you are exhausted.")

	local r = Form(scroll, "Reset")
	local btn = r:Button("Reset HUD settings to defaults")
	btn.DoClick = function()
		SP.ResetClientSettings(function(s) return string.sub(s.id, 1, 3) == "hud" end)
		timer.Simple(0.1, function() if SP.ReopenMenu then SP.ReopenMenu("HUD") end end)
	end

	return scroll
end

local function BuildEffectsTab(sheet)
	local scroll = Scroll(sheet)

	local f = Form(scroll, "Effects")
	f:CheckBox("Darken screen edges while sprinting / exhausted", "rmh_sprint_cl_fx_vignette")
	f:CheckBox("Heavy breathing when out of breath (only you hear it)", "rmh_sprint_cl_fx_breath")
	f:NumSlider("Breathing volume", "rmh_sprint_cl_fx_volume", 0, 1, 2)
	f:Help("RMH Sprint deliberately does not change your field of view or crosshair. "
		.. "Weapons, scopes and other addons already control those, and changing them causes conflicts.")

	return scroll
end

local CATEGORY_ORDER = {
	{ id = "General",       title = "Stamina" },
	{ id = "Rules",         title = "Movement rules" },
	{ id = "Teams",         title = "Per-team tuning" },
	{ id = "Compatibility", title = "Compatibility" },
}

local function BuildServerTab(sheet)
	local scroll = Scroll(sheet)

	local status = Form(scroll, "Server settings")
	local statusLabel = status:Help("Checking your permissions...")

	local controls = {}
	local function AllControls(fn)
		for _, c in ipairs(controls) do fn(c) end
	end

	for _, cat in ipairs(CATEGORY_ORDER) do
		local form = Form(scroll, cat.title)
		for _, s in ipairs(SP.ServerSettings) do
			if s.cat == cat.id then
				local ctrl = { setting = s, lastEdit = 0, suppress = false }

				if s.type == "bool" then
					local cb = form:CheckBox(s.label)
					ctrl.panel = cb
					ctrl.set = function(v) ctrl.suppress = true cb:SetChecked(v ~= 0) ctrl.suppress = false end
					cb.OnChange = function(_, val)
						if ctrl.suppress then return end
						ctrl.lastEdit = RealTime()
						SendServerSetting(s.name, val and 1 or 0)
					end
				else
					local slider = form:NumSlider(s.label, nil, s.min or 0, s.max or 1, s.dec or 2)
					ctrl.panel = slider
					ctrl.set = function(v) ctrl.suppress = true slider:SetValue(v) ctrl.suppress = false end
					slider.OnValueChanged = function(_, val)
						if ctrl.suppress then return end
						ctrl.lastEdit = RealTime()
						timer.Create("RMHSprint_Send_" .. s.name, 0.25, 1, function()
							SendServerSetting(s.name, tonumber(val) or 0)
						end)
					end
				end

				if s.help then form:ControlHelp(s.help) end

				local cv = GetConVar(s.name)
				ctrl.set(cv and cv:GetFloat() or s.default)
				controls[#controls + 1] = ctrl
			end
		end
	end

	local resetForm = Form(scroll, "Reset")
	local resetBtn = resetForm:Button("Reset ALL server settings to defaults")
	resetBtn.DoClick = function()
		Derma_Query("Reset every RMH Sprint server setting to its default value?", "RMH Sprint",
			"Reset", function()
				net.Start("RMHSprint_ResetConVars")
				net.SendToServer()
			end,
			"Cancel")
	end

	-- Keep values in sync with the server (other admins, console changes,
	-- resets) without fighting the user while they drag a slider.
	local nextRefresh = 0
	scroll.Think = function()
		local now = RealTime()
		if now < nextRefresh then return end
		nextRefresh = now + 0.5
		AllControls(function(c)
			if now - c.lastEdit > 1.5 then
				local cv = GetConVar(c.setting.name)
				if cv then
					local v = cv:GetFloat()
					local current
					if c.setting.type == "bool" then
						current = c.panel:GetChecked() and 1 or 0
					else
						current = c.panel:GetValue()
					end
					if math.abs((tonumber(current) or 0) - v) > 0.0001 then c.set(v) end
				end
			end
		end)
	end

	local function ApplyPermission(allowed)
		if not IsValid(scroll) then return end
		if allowed then
			statusLabel:SetText("You can change these settings. Changes apply to everyone immediately and are saved on the server.")
		else
			statusLabel:SetText("Only superadmins (or players with the 'RMHSprint.Configure' privilege) can change these. "
				.. "The values below are the server's current settings.")
		end
		AllControls(function(c) SetLocked(c.panel, not allowed) end)
		SetLocked(resetBtn, not allowed)
	end

	ApplyPermission(SP.HasPerm)
	SP.RequestPermission(ApplyPermission)

	return scroll
end

local STATUS_ICONS = {
	ok   = "icon16/accept.png",
	info = "icon16/information.png",
	warn = "icon16/error.png",
}

local function BuildCompatTab(sheet)
	local scroll = Scroll(sheet)

	local function Row(status, title, text)
		local row = vgui.Create("DPanel", RMH and scroll:GetCanvas() or scroll)
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, S(6))
		row:DockPadding(S(30), S(6), S(8), S(6))
		local themed = RMH
		row.Paint = function(self, w, h)
			if themed then
				local T = RMHTTT.Theme
				local stripe = (status == "warn" and Color(230, 150, 30)) or (status == "ok" and Color(70, 180, 90)) or T.Accent()
				RMHTTT.Controls.Box(0, 0, w, h, T.Col("solid_panel"), T.Radius())
				surface.SetDrawColor(stripe.r, stripe.g, stripe.b, 255)
				surface.DrawRect(0, 0, S(4), h)
				return
			end
			draw.RoundedBox(4, 0, 0, w, h, Color(240, 242, 245))
			if status == "warn" then
				draw.RoundedBox(4, 0, 0, 4, h, Color(230, 150, 30))
			elseif status == "ok" then
				draw.RoundedBox(4, 0, 0, 4, h, Color(70, 180, 90))
			else
				draw.RoundedBox(4, 0, 0, 4, h, ACCENT)
			end
		end

		local icon = vgui.Create("DImage", row)
		icon:SetImage(STATUS_ICONS[status] or STATUS_ICONS.info)
		icon:SetSize(S(16), S(16))
		icon:SetPos(S(9), S(7))

		local t = vgui.Create("DLabel", row)
		t:Dock(TOP)
		t:SetFont(RMH and F(15, 700) or "DermaDefaultBold")
		t:SetDark(true)
		t:SetText(title)
		t:SizeToContents()

		local d = vgui.Create("DLabel", row)
		d:Dock(TOP)
		d:SetDark(true)
		d:SetWrap(true)
		d:SetAutoStretchVertical(true)
		d:SetText(text)
		if RMH then
			d:SetFont(F(14, 400))
			t.UpdateColours = function(s) return s:SetTextStyleColor(RMHTTT.Theme.Col("text")) end
			d.UpdateColours = function(s) return s:SetTextStyleColor(RMHTTT.Theme.Col("dim")) end
			t:ApplySchemeSettings()
			d:ApplySchemeSettings()
		end

		row.PerformLayout = function(self)
			self:SizeToChildren(false, true)
			self:SetTall(math.max(self:GetTall() + 6, 30))
		end
		return row
	end

	for _, entry in ipairs(SP.GetCompatReport()) do
		Row(entry.status, entry.title, entry.text)
	end

	-- The old TTT Sprint set ttt_crosshair_size to 0 while sprinting and
	-- could leave it there.
	local cross = GetConVar("ttt_crosshair_size")
	if cross and cross:GetFloat() <= 0 then
		local row = Row("warn", "Your crosshair size is 0",
			"The old TTT Sprint hid the crosshair by setting ttt_crosshair_size to 0 and sometimes left it like that.")
		local btn = Button(row, "Restore crosshair (ttt_crosshair_size 1)")
		btn:Dock(TOP)
		btn:DockMargin(0, S(6), 0, 0)
		btn.DoClick = function(self)
			RunConsoleCommand("ttt_crosshair_size", "1")
			self:SetText("Crosshair restored")
			self:SetEnabled(false)
		end
	end

	local btn = Button(RMH and scroll:GetCanvas() or scroll, "Print this report to the console")
	btn:Dock(TOP)
	btn:DockMargin(0, S(6), 0, 0)
	btn.DoClick = function() RunConsoleCommand("rmh_sprint_status") end

	return scroll
end

local function BuildAboutTab(sheet)
	local scroll = Scroll(sheet)

	local f = Form(scroll, "RMH Sprint " .. SP.Version)
	f:Help("Predicted, server-authoritative sprinting with stamina for Trouble in Terrorist Town and Town of Terror. "
		.. "Replaces the old 'TTT Sprint' addon (workshop 933056549).")
	f:Help("Open this menu: F1 -> Sprint, type !sprint in chat, or run rmh_sprint_menu in the console.")

	local c = Form(scroll, "Console commands")
	c:Help("rmh_sprint_menu - open this menu\n"
		.. "rmh_sprint_status - print the compatibility report\n"
		.. "rmh_sprint_reset_server_settings - (admin/console) reset server settings\n"
		.. "All server settings are convars named rmh_sprint_<setting>, so they can also go in server.cfg.")

	local d = Form(scroll, "For addon developers")
	d:Help("RMHSprint.GetStamina(ply), RMHSprint.IsSprinting(ply), RMHSprint.IsExhausted(ply)\n"
		.. "RMHSprint.SetStamina(ply, amount), RMHSprint.AddStamina(ply, amount)  (server)\n"
		.. "Hooks: RMHSprintCanSprint(ply, mv) -> false blocks sprinting\n"
		.. "       RMHSprintSpeedMultiplier(ply, mult) -> number replaces the sprint multiplier\n"
		.. "       RMHSprintStateChanged(ply, sprinting, wasSprinting)\n"
		.. "Custom Roles compatible hooks are also run: TTTSprintKey, TTTSprintStaminaPost, "
		.. "TTTSprintStaminaRecovery, TTTSprintStateChange, TTTSpeedMultiplier.")

	return scroll
end

---------------------------------------------------------------------------
-- Settings panel (used by the window and by the TTT F1 menu)
---------------------------------------------------------------------------
function SP.BuildSettingsPanel(parent, startTab)
	RMH = RMHAvailable()
	-- RMH: themed tabs when the RMH TTT controls are loaded (same DPropertySheet API)
	local sheet = vgui.Create(vgui.GetControlTable("RMHSheet") and "RMHSheet" or "DPropertySheet", parent)
	sheet:Dock(FILL)

	local tabs = {
		{ "Controls",      BuildControlsTab, "icon16/keyboard.png",    "Sprint key and toggle" },
		{ "HUD",           BuildHudTab,      "icon16/layout.png",      "Stamina display" },
		{ "Effects",       BuildEffectsTab,  "icon16/color_wheel.png", "Screen and sound effects" },
		{ "Server",        BuildServerTab,   "icon16/server.png",      "Server settings (admins)" },
		{ "Compatibility", BuildCompatTab,   "icon16/plugin.png",      "Detected addons" },
		{ "About",         BuildAboutTab,    "icon16/information.png", "Help" },
	}

	for _, t in ipairs(tabs) do
		local ok, pnl = pcall(t[2], sheet)
		if ok and IsValid(pnl) then
			local added = sheet:AddSheet(t[1], pnl, t[3], false, false, t[4])
			if startTab == t[1] and added and added.Tab then
				sheet:SetActiveTab(added.Tab)
			end
		else
			ErrorNoHalt("[RMH Sprint] Could not build menu tab " .. t[1] .. ": " .. tostring(pnl) .. "\n")
		end
	end

	return sheet
end

---------------------------------------------------------------------------
-- Main window
---------------------------------------------------------------------------
function SP.OpenMenu(startTab)
	if IsValid(SP.MenuFrame) then
		SP.MenuFrame:Remove()
	end

	-- RMH: with RMH TTT the sprint settings are a page of the F1 window, which opens at that page
	local R = RMHTTT
	if RMHAvailable() and R.Help and R.Help.Open and R.Settings and R.Settings.pages and R.Settings.pages.sprint then
		local ok, frame = pcall(R.Help.Open, "sprint", startTab)
		if ok and IsValid(frame) then
			SP.MenuFrame = frame
			return frame
		end
		ErrorNoHalt("[RMH Sprint] F1 window failed, using the sprint window: " .. tostring(frame) .. "\n")
	end

	if RMHAvailable() then
		RMH = true
		local frame = vgui.Create("RMHFrame")
		frame:SetTitle("RMH Sprint")
		frame:SetSubtitle("v" .. SP.Version .. "  -  sprint and stamina settings")
		frame:SetIcon("icon16/lightning.png")
		frame:SetSizable(true)
		frame:SetMinSize(560, 420)
		frame:SetRemember("sprint", math.min(ScrW(), S(860)), math.min(ScrH(), S(660)))
		SP.BuildSettingsPanel(frame, startTab)
		frame:MakePopup()
		SP.MenuFrame = frame
		return frame
	end

	local w = math.min(760, ScrW() - 40)
	local h = math.min(620, ScrH() - 40)

	local frame = vgui.Create("DFrame")
	frame:SetSize(w, h)
	frame:Center()
	frame:SetTitle("")
	frame:SetSizable(true)
	frame:SetMinWidth(520)
	frame:SetMinHeight(400)
	frame:DockPadding(8, 44, 8, 8)
	frame:MakePopup()
	frame.Paint = function(self, pw, ph)
		draw.RoundedBox(8, 0, 0, pw, ph, Color(32, 36, 42, 250))
		draw.RoundedBoxEx(8, 0, 0, pw, 36, Color(24, 27, 32), true, true, false, false)
		surface.SetDrawColor(ACCENT)
		surface.DrawRect(0, 36, pw, 2)
		draw.SimpleText("RMH Sprint", "DermaLarge", 12, 18, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("v" .. SP.Version .. "  -  sprint & stamina settings", "DermaDefault", 170, 20, Color(200, 205, 215), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	SP.BuildSettingsPanel(frame, startTab)
	SP.MenuFrame = frame
	return frame
end

function SP.ReopenMenu(tab)
	if IsValid(SP.MenuFrame) then
		SP.OpenMenu(tab)
	end
end

concommand.Add("rmh_sprint_menu", function(_, _, args)
	SP.OpenMenu(args and args[1])
end, nil, "Open the RMH Sprint settings menu.")

net.Receive("RMHSprint_OpenMenu", function()
	SP.OpenMenu()
end)

concommand.Add("rmh_sprint_status", function()
	MsgC(ACCENT, "[RMH Sprint] ", color_white, "Version " .. SP.Version .. "\n")
	for _, e in ipairs(SP.GetCompatReport()) do
		local col = (e.status == "ok" and Color(90, 200, 110)) or (e.status == "warn" and Color(240, 170, 40)) or Color(150, 190, 255)
		MsgC(col, "  [" .. string.upper(e.status) .. "] ", color_white, e.title .. "\n")
		MsgC(Color(190, 190, 190), "        " .. e.text .. "\n")
	end
end, nil, "Print the RMH Sprint compatibility report.")

---------------------------------------------------------------------------
-- TTT F1 settings integration
---------------------------------------------------------------------------
hook.Add("TTTSettingsTabs", "RMHSprint_SettingsTab", function(dtabs)
	-- RMH: the RMH F1 window already lists the Sprint page in its side menu
	if dtabs.rmh_unified then return end
	local holder = vgui.Create("DPanel", dtabs)
	holder:StretchToParent(0, 0, dtabs:GetPadding() * 2, 0)
	holder.Paint = function() end

	RMH = RMHAvailable()
	local top = Button(holder, RMH and "Open the RMH window at Sprint (or type !sprint in chat)"
		or "Open the full RMH Sprint window (or type !sprint in chat)")
	top:Dock(TOP)
	if RMH then
		holder.rmh_native = true -- already themed: the RMH F1 window's restyle pass leaves it alone
		-- a solid backing: the RMH colours are made for a dark window, TTT's grey one made them hard to read
		holder.Paint = function(_, w, h)
			RMHTTT.Controls.Box(0, 0, w, h, RMHTTT.Theme.Col("solid_bg"), RMHTTT.Theme.Radius())
		end
		holder:DockPadding(S(6), S(6), S(6), S(6))
		top:SetStyle("primary")
		top:DockMargin(0, 0, 0, S(6))
	else
		top:SetTall(24)
		top:DockMargin(0, 0, 0, 4)
	end
	top.DoClick = function()
		-- Close TTT's settings window (the top-level panel holding the tabs).
		local p = dtabs
		local world = vgui.GetWorldPanel()
		while IsValid(p:GetParent()) and p:GetParent() ~= world do
			p = p:GetParent()
		end
		if IsValid(p) and p ~= world then
			if p.Close then p:Close() else p:Remove() end
		end
		SP.OpenMenu()
	end

	SP.BuildSettingsPanel(holder)

	dtabs:AddSheet("RMH Sprint", holder, "icon16/lightning.png", false, false, "RMH Sprint settings")
end)

---------------------------------------------------------------------------
-- HUD position editor
---------------------------------------------------------------------------
function SP.OpenHUDEditor(onDone)
	if IsValid(SP.HudEditor) then SP.HudEditor:Remove() end

	local editor = vgui.Create("EditablePanel")
	editor:SetSize(ScrW(), ScrH())
	editor:SetPos(0, 0)
	editor:MakePopup()
	editor:SetKeyboardInputEnabled(true)
	editor:SetCursor("sizeall")
	SP.HudEditorOpen = true

	local function Finish(save)
		if save then
			local mx, my = gui.MousePos()
			RunConsoleCommand("rmh_sprint_cl_hud_anchor", "0")
			RunConsoleCommand("rmh_sprint_cl_hud_x", string.format("%.4f", mx / ScrW()))
			RunConsoleCommand("rmh_sprint_cl_hud_y", string.format("%.4f", my / ScrH()))
		end
		SP.HudEditorOpen = false
		editor:Remove()
		if onDone then timer.Simple(0.05, onDone) end
	end

	editor.Paint = function(self, w, h)
		surface.SetDrawColor(0, 0, 0, 120)
		surface.DrawRect(0, 0, w, h)

		draw.SimpleTextOutlined("Move the mouse to position the stamina HUD", "DermaLarge", w / 2, 60, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 200))
		draw.SimpleTextOutlined("Left click: place     Right click / Esc: cancel", "DermaDefaultBold", w / 2, 95, Color(220, 220, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 200))

		local opts = SP.GetHudOptions()
		opts.alpha = 255
		local mx, my = gui.MousePos()
		SP.DrawWidget(mx, my, 65, true, false, opts)

		surface.SetDrawColor(ACCENT.r, ACCENT.g, ACCENT.b, 120)
		surface.DrawLine(mx, 0, mx, h)
		surface.DrawLine(0, my, w, my)
	end

	editor.OnMousePressed = function(self, code)
		if code == MOUSE_LEFT then
			Finish(true)
		elseif code == MOUSE_RIGHT then
			Finish(false)
		end
	end

	editor.OnKeyCodePressed = function(self, code)
		if code == KEY_ESCAPE then Finish(false) end
	end

	editor.Think = function(self)
		if input.IsKeyDown(KEY_ESCAPE) then
			gui.HideGameUI()
			Finish(false)
		end
	end

	editor.OnRemove = function()
		SP.HudEditorOpen = false
	end

	SP.HudEditor = editor
end

---------------------------------------------------------------------------
-- RMH: page in the F1 window's side menu when RMH TTT is installed; standalone nothing changes
---------------------------------------------------------------------------
hook.Add("Initialize", "RMHSprint_RMHSettingsPage", function()
	local R = RMHTTT
	if not (R and R.Settings and R.Settings.Register) then return end
	R.Settings.Register("sprint", {
		title = "Sprint",
		icon = "icon16/lightning.png",
		order = 30,
		build = function(parent, startTab)
			-- the window holding the page, so "Drag to place" and the reset buttons can close / reopen it
			SP.MenuFrame = RMHTTT.Help and RMHTTT.Help.Frame or SP.MenuFrame
			return SP.BuildSettingsPanel(parent, startTab or nil)
		end,
	})
end)
