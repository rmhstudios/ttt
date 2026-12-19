-- RMH TTT - the F1 "Help and Settings" window in the RMH style. This is the one RMH menu: a side menu with
-- TTT's Tutorial and Settings, every RMH settings page (Interface, Shop, Sound, Sprint, Credits, and the admin
-- pages for admins) and the tabs other addons add. !rmh, rmh_menu and !sprint open this same window.
-- It replaces HELPSCRN:Show and the ttt_helpscreen command from TTT's cl_help.lua and keeps what relies on them:
--   * the same convars on the Tutorial and Settings pages (with TTT's translated labels and tooltips)
--   * hook.Call("TTTSettingsTabs", GAMEMODE, dtabs) with a real (RMHSheet) DPropertySheet whose tab strip is
--     hidden: tabs other addons add (Randomat...) are listed in the side menu under "Addons"
--   * the Settings tab is found by its translated name and keeps :AddItem(panel) (Grenade Trajectories uses it)
--   * every TTTSettingsTabs function runs on its own, protected, so one broken addon can't keep the others out
--   * settings other addons put in the sandbox spawn menu (spawnmenu.AddToolMenuOption from PopulateToolMenu,
--     e.g. Viewmodel Stains, Hit Numbers) get a page under "Addons", since TTT has no spawn menu
-- Tabs other addons build out of plain Derma are restyled with RMHTTT.Controls.Themify.
-- F1 opens it and F1 again closes it; it reopens at the page you had open. TTT's own grey window is gone: if
-- the RMH window ever fails to build, the error is printed and a chat line says so.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
local H = R.Help or {}
R.Help = H

local function S(px) return R.Theme.S(px) end
local function F(size, weight) return R.Skin and R.Skin.F(size, weight) or R.Theme.Font(size, weight) end
local function L(key, fallback)
	if R.Skin and R.Skin.Lang then return R.Skin.Lang(key, fallback) end
	if LANG and LANG.GetRawTranslation then return LANG.GetRawTranslation(key) or fallback or key end
	return fallback or key
end

local function Ready()
	return R.Theme and R.Theme.S and R.Controls and R.Controls.Header and R.Controls.Themify
		and vgui.GetControlTable("RMHFrame") and true or false
end

---------------------------------------------------------------------------
-- small builders (same look as the RMH settings window)
---------------------------------------------------------------------------
local function Add(canvas, pnl, mb)
	pnl:SetParent(canvas)
	pnl:Dock(TOP)
	pnl:DockMargin(0, 0, 0, S(mb or 6))
	return pnl
end

local function Check(canvas, label, cvar, tip)
	if not GetConVar(cvar) then return end
	local cb = vgui.Create("RMHCheckbox")
	cb:SetText(label)
	if tip and tip ~= "" then
		cb:SetTooltip(tip)
		-- short tips also show under the label; long ones only as the hover tooltip (the line does not wrap)
		if #tip <= 80 then cb:SetDescription(tip) end
	end
	cb:SetConVar(cvar)
	return Add(canvas, cb)
end

local function Slider(canvas, label, cvar, min, max, dec, suffix)
	if not GetConVar(cvar) then return end
	local sl = vgui.Create("RMHSlider")
	sl:SetText(label)
	sl:SetMinMax(min, max)
	sl:SetDecimals(dec or 0)
	if suffix then sl:SetSuffix(suffix) end
	sl:SetConVar(cvar)
	return Add(canvas, sl)
end

-- a tooltip key only when the gamemode has a translation for it
local function Tip(key)
	local s = L(key, "")
	return s ~= key and s or ""
end

---------------------------------------------------------------------------
-- Tutorial tab
---------------------------------------------------------------------------
local TUT_PAGES = 6
local TUT_PATH = "vgui/ttt/help/tut0%d"
-- the art sits in the top-left 606x330 of each 1024x512 texture (TTT's old window showed exactly that area)
local TUT_U, TUT_V = 606 / 1024, 330 / 512
local TUT_ASPECT = 606 / 330

local function BuildTutorial(parent)
	local T, C = R.Theme, R.Controls
	local pnl = vgui.Create("Panel", parent)
	pnl.page = 1
	pnl.mats = {}

	local bar = vgui.Create("Panel", pnl)
	bar:Dock(BOTTOM)
	bar:SetTall(S(34))
	bar:DockMargin(0, S(8), 0, 0)

	local prev = vgui.Create("RMHButton", bar)
	prev:Dock(LEFT)
	prev:SetWide(S(120))
	prev:SetText(L("prev", "Previous"))
	prev:SetIcon("icon16/resultset_previous.png")

	local nextb = vgui.Create("RMHButton", bar)
	nextb:Dock(RIGHT)
	nextb:SetWide(S(120))
	nextb:SetStyle("primary")
	nextb:SetText(L("next", "Next"))

	local function Go(n)
		pnl.page = math.Clamp(n, 1, TUT_PAGES)
		prev:SetEnabled(pnl.page > 1)
		nextb:SetEnabled(pnl.page < TUT_PAGES)
	end
	prev.DoClick = function() Go(pnl.page - 1) surface.PlaySound("ui/buttonclick.wav") end
	nextb.DoClick = function() Go(pnl.page + 1) surface.PlaySound("ui/buttonclick.wav") end
	Go(1)

	-- page dots, clickable
	local dots = vgui.Create("Panel", bar)
	dots:Dock(FILL)
	dots.Paint = function(s, w, h)
		local d, gap = S(10), S(10)
		local total = TUT_PAGES * d + (TUT_PAGES - 1) * gap
		local x0 = math.floor((w - total) / 2)
		local mx, my = s:CursorPos()
		s.hot = nil
		for i = 1, TUT_PAGES do
			local x = x0 + (i - 1) * (d + gap)
			local y = math.floor((h - d) / 2)
			local hot = mx >= x - 3 and mx <= x + d + 3 and my >= 0 and my <= h
			if hot then s.hot = i end
			local col = i == pnl.page and T.Accent() or (hot and T.Col("text") or T.Col("solid_panel"))
			C.Box(x, y, d, d, col, math.floor(d / 2))
		end
		draw.SimpleText(pnl.page .. " / " .. TUT_PAGES, F(13, 600), w / 2, h - S(1), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end
	dots:SetCursor("hand")
	dots.OnMousePressed = function(s)
		if s.hot then Go(s.hot) surface.PlaySound("ui/buttonclick.wav") end
	end

	-- the picture, scaled to fit and centred
	local view = vgui.Create("Panel", pnl)
	view:Dock(FILL)
	view.Paint = function(s, w, h)
		C.Box(0, 0, w, h, T.Col("solid_bg"), T.Radius())
		local mat = pnl.mats[pnl.page]
		if mat == nil then
			mat = Material(string.format(TUT_PATH, pnl.page))
			if mat:IsError() then mat = false end
			pnl.mats[pnl.page] = mat
		end
		if not mat then
			draw.SimpleText("Tutorial image missing", F(16, 600), w / 2, h / 2, T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end
		local pad = S(8)
		local aw, ah = w - pad * 2, h - pad * 2
		local iw, ih = aw, aw / TUT_ASPECT
		if ih > ah then ih = ah iw = ah * TUT_ASPECT end
		iw, ih = math.floor(iw), math.floor(ih)
		surface.SetMaterial(mat)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRectUV(math.floor((w - iw) / 2), math.floor((h - ih) / 2), iw, ih, 0, 0, TUT_U, TUT_V)
	end

	-- arrow keys / mouse wheel flip pages while the pointer is over the tab
	pnl.OnMouseWheeled = function(_, d) Go(pnl.page - d) return true end
	view.OnMouseWheeled = pnl.OnMouseWheeled
	return pnl
end

---------------------------------------------------------------------------
-- Settings tab (TTT's own client settings)
---------------------------------------------------------------------------
local function BuildSettings(parent)
	local C = R.Controls
	local scroll = vgui.Create("RMHScroll", parent)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		s:GetCanvas():InvalidateLayout()
	end
	-- DPanelList compatibility: addons (e.g. Grenade Trajectories) add their DForm to this tab with AddItem
	scroll.AddItem = function(s, item)
		if not IsValid(item) then return end
		item:SetParent(canvas)
		item:Dock(TOP)
		item:DockMargin(0, S(8), 0, S(4))
		C.Themify(item)
	end
	scroll.EnableVerticalScrollbar = function() end
	scroll.SetSpacing = function() end

	-- Interface
	C.Header(canvas, L("set_title_gui", "Interface"))
	Check(canvas, L("set_tips", "Show gameplay tips at the bottom of the screen while spectating"), "ttt_tips_enable")
	Slider(canvas, L("set_startpopup", "Start of round info popup duration"), "ttt_startpopup_duration", 0, 60, 0, " s")
	Check(canvas, L("set_minimal_id", "Minimalist Target ID under crosshair (no karma text, hints, etc)"), "ttt_minimal_targetid")
	Check(canvas, L("set_healthlabel", "Show health status label on health bar"), "ttt_health_label")
	Check(canvas, L("set_lowsights", "Lower weapon when using ironsights"), "ttt_ironsights_lowered", Tip("set_lowsights_tip"))
	Check(canvas, L("set_fastsw", "Fast weapon switch"), "ttt_weaponswitcher_fast", Tip("set_fastsw_tip"))
	Check(canvas, L("set_fastsw_menu", "Enable menu with fast weapon switch"), "ttt_weaponswitcher_displayfast", Tip("set_fastswmenu_tip"))
	Check(canvas, L("set_wswitch", "Disable weapon switch menu auto-closing"), "ttt_weaponswitcher_stay", Tip("set_wswitch_tip"))
	Check(canvas, L("set_cues", "Play sound cue when a round begins or ends"), "ttt_cl_soundcues")
	Check(canvas, L("set_msg_cue", "Play sound cue when a message is received"), "ttt_cl_msg_soundcue")
	Check(canvas, L("set_hide_unbuyable", "Hide unbuyable equipment"), "ttt_equipment_hide_unbuyable")

	-- Gameplay
	C.Header(canvas, L("set_title_play", "Gameplay settings"))
	Check(canvas, L("set_avoid_det", "Avoid being selected as Detective"), "ttt_avoid_detective", Tip("set_avoid_det_tip"))
	Check(canvas, L("set_specmode", "Spectate-only mode (always stay spectator)"), "ttt_spectator_mode", Tip("set_specmode_tip"))
	Check(canvas, L("set_mute", "Mute living players when dead"), "ttt_mute_team_check", Tip("set_mute_tip"))

	-- Language
	C.Header(canvas, L("set_title_lang", "Language settings"))
	if GetConVar("ttt_language") then
		local row = C.Row(canvas, 34)
		row:SetParent(canvas)
		local lbl = C.Label(row, L("set_title_lang", "Language"), 15, 500)
		lbl:Dock(LEFT)
		lbl:SetWide(S(170))
		local combo = vgui.Create("RMHCombo", row)
		combo:Dock(FILL)
		combo:AddChoice("Server default", "server default")
		combo:AddChoice("GMod language setting", "auto")
		local names = {}
		for id, name in pairs(LANG and LANG.GetLanguageNames and LANG.GetLanguageNames() or {}) do
			names[#names + 1] = {id = id, name = name}
		end
		table.sort(names, function(a, b) return tostring(a.name) < tostring(b.name) end)
		for _, n in ipairs(names) do combo:AddChoice(n.name, n.id) end
		combo:SetConVar("ttt_language")
		if not combo:GetSelectedID() then combo:SetValue(GetConVar("ttt_language"):GetString()) end
		C.Help(canvas, L("set_lang", "Select language:"))
	end

	-- Crosshair
	C.Header(canvas, L("set_title_cross", "Crosshair settings"))
	Check(canvas, L("set_cross_disable", "Disable crosshair completely"), "ttt_disable_crosshair")
	Check(canvas, L("set_cross_color_enable", "Enable custom crosshair color"), "ttt_crosshair_color_enable")
	if GetConVar("ttt_crosshair_color_r") then
		C.Help(canvas, L("set_cross_color", "Crosshair color"))
		local picker = Add(canvas, vgui.Create("RMHColorPicker"), 10)
		picker:SetColor(Color(GetConVar("ttt_crosshair_color_r"):GetInt(), GetConVar("ttt_crosshair_color_g"):GetInt(), GetConVar("ttt_crosshair_color_b"):GetInt()))
		picker.OnChange = function(_, col)
			RunConsoleCommand("ttt_crosshair_color_r", tostring(col.r))
			RunConsoleCommand("ttt_crosshair_color_g", tostring(col.g))
			RunConsoleCommand("ttt_crosshair_color_b", tostring(col.b))
		end
	end
	Slider(canvas, L("set_hip_cross_opacity", "Crosshair opacity"), "ttt_crosshair_opacity", 0, 1, 1)
	Slider(canvas, L("set_cross_opacity", "Ironsight crosshair opacity"), "ttt_ironsights_crosshair_opacity", 0, 1, 1)
	Slider(canvas, L("set_cross_brightness", "Crosshair brightness"), "ttt_crosshair_brightness", 0, 1, 1)
	Slider(canvas, L("set_cross_size", "Crosshair size"), "ttt_crosshair_size", 0.1, 3, 1)
	Slider(canvas, L("set_cross_thickness", "Crosshair thickness"), "ttt_crosshair_thickness", 1, 10, 0)
	Slider(canvas, L("set_cross_outlinethickness", "Crosshair outline thickness"), "ttt_crosshair_outlinethickness", 0, 4, 0)

	return scroll
end

---------------------------------------------------------------------------
-- other addons' settings
---------------------------------------------------------------------------
-- Run one hook's functions one by one, each protected: hook.Call stops at the first function that errors, so
-- one broken addon used to keep every addon after it out of the window (and could stop it from opening).
local function CallEach(event, ...)
	local fns = {}
	for id, fn in pairs(hook.GetTable()[event] or {}) do
		if isfunction(fn) then fns[#fns + 1] = {id = id, fn = fn} end
	end
	table.sort(fns, function(a, b) return tostring(a.id) < tostring(b.id) end)
	if GAMEMODE and isfunction(GAMEMODE[event]) then table.insert(fns, 1, {id = "GAMEMODE", fn = GAMEMODE[event], gm = true}) end
	for _, h in ipairs(fns) do
		local ok, err
		if h.gm then
			ok, err = xpcall(h.fn, debug.traceback, GAMEMODE, ...)
		elseif isstring(h.id) then
			ok, err = xpcall(h.fn, debug.traceback, ...)
		elseif IsValid(h.id) then -- hook.Add with a panel/entity as the name passes it first
			ok, err = xpcall(h.fn, debug.traceback, h.id, ...)
		else
			ok = true
		end
		if not ok then ErrorNoHalt("[RMH TTT] " .. event .. " hook '" .. tostring(h.id) .. "' failed: " .. tostring(err) .. "\n") end
	end
end

-- Settings other addons put in the sandbox spawn menu (Q -> Options/Utilities) with
-- spawnmenu.AddToolMenuOption from a PopulateToolMenu hook. TTT has no spawn menu, so those settings could not
-- be reached at all. Their hooks are run against a stand-in spawnmenu table that only records the options.
local function CollectToolMenu()
	local cats, order = {}, {}
	local record = function(tab, category, class, name, cmd, config, cpanel)
		if not isfunction(cpanel) then return end
		local cat = tostring(category or tab or "Other")
		if not cats[cat] then
			cats[cat] = {name = cat, options = {}}
			order[#order + 1] = cat
		end
		table.insert(cats[cat].options, {class = tostring(class or name or "?"), name = tostring(name or class or cat), fn = cpanel})
	end
	local noop = function() end
	local shim = setmetatable({AddToolMenuOption = record}, {__index = function() return noop end})
	local real = spawnmenu
	spawnmenu = shim
	CallEach("AddToolMenuTabs")
	CallEach("AddToolMenuCategories")
	CallEach("PopulateToolMenu")
	spawnmenu = real
	local list = {}
	for _, cat in ipairs(order) do list[#list + 1] = cats[cat] end
	table.sort(list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
	return list
end

-- server settings in the spawn menu only work for a listen server's host; on a dedicated server they do nothing
local function ServerOnly(opt)
	local n = string.lower(opt.name .. " " .. opt.class)
	return string.find(n, "admin", 1, true) or string.find(n, "server", 1, true)
end
local function CanUseServerSettings()
	if game.SinglePlayer() then return true end
	local lp = LocalPlayer()
	return IsValid(lp) and lp.IsListenServerHost and lp:IsListenServerHost() or false
end

-- a DForm that also understands the sandbox ControlPanel calls (AddControl, ClearControls...)
local function MakeControlPanel(parent, title)
	local form = vgui.Create("DForm", parent)
	form:SetName(title)
	form.ClearControls = function(s) s:Clear() end
	form.AddPanel = function(s, p) s:AddItem(p) end
	form.FillViaFunction = function(s, fn) fn(s) end
	form.ColorPicker = function(s, label, r, g, b, a)
		if label and label ~= "" then s:Help(label) end
		local mixer = vgui.Create("DColorMixer", s)
		mixer:SetTall(S(180))
		mixer:SetAlphaBar(a ~= nil and a ~= "")
		if r then mixer:SetConVarR(r) end
		if g then mixer:SetConVarG(g) end
		if b then mixer:SetConVarB(b) end
		if a and a ~= "" then mixer:SetConVarA(a) end
		s:AddItem(mixer)
		return mixer
	end
	form.KeyBinder = function(s, label1, cvar1, label2, cvar2)
		for _, pair in ipairs({{label1, cvar1}, {label2, cvar2}}) do
			if pair[2] and pair[2] ~= "" then
				local b = vgui.Create("DBinder", s)
				b:SetConVar(pair[2])
				b:SetTall(S(30))
				s:Help(tostring(pair[1] or pair[2]))
				s:AddItem(b)
			end
		end
	end
	form.AddControl = function(s, ctype, data)
		data = istable(data) and table.LowerKeyNames(data) or {}
		local t = string.lower(tostring(ctype or ""))
		local label = tostring(data.label or "")
		if t == "header" then
			if data.description then return s:Help(tostring(data.description)) end
		elseif t == "label" then
			return s:Help(tostring(data.text or label))
		elseif t == "checkbox" or t == "toggle" then
			local cb = s:CheckBox(label, data.command)
			if data.help then s:ControlHelp(tostring(data.help)) end
			return cb
		elseif t == "slider" then
			local dec = tonumber(data.decimals) or ((string.lower(tostring(data.type or "")) == "float") and 2 or 0)
			return s:NumSlider(label, data.command, tonumber(data.min) or 0, tonumber(data.max) or 100, dec)
		elseif t == "textbox" then
			return s:TextEntry(label, data.command)
		elseif t == "button" then
			local b = s:Button(label)
			b.DoClick = function()
				local lp = LocalPlayer()
				if IsValid(lp) and data.command then lp:ConCommand(tostring(data.command)) end
			end
			return b
		elseif t == "color" then
			return s:ColorPicker(label, data.red, data.green, data.blue, data.alpha)
		elseif t == "numpad" then
			return s:KeyBinder(data.label, data.command, data.label2, data.command2)
		elseif t == "combobox" or t == "listbox" then
			if not istable(data.options) then return end
			local combo = s:ComboBox(label)
			local names = table.GetKeys(data.options)
			table.sort(names, function(a, b) return tostring(a) < tostring(b) end)
			for _, name in ipairs(names) do
				local cvars = data.options[name]
				local current = istable(cvars) and next(cvars) ~= nil
				for cv, val in pairs(istable(cvars) and cvars or {}) do
					local c = GetConVar(cv)
					if not c or c:GetString() ~= tostring(val) then current = false end
				end
				combo:AddChoice(tostring(name), cvars, current)
			end
			combo.OnSelect = function(_, _, _, cvars)
				for cv, val in pairs(istable(cvars) and cvars or {}) do RunConsoleCommand(cv, tostring(val)) end
			end
			return combo
		end
		-- prop/material pickers and the like only make sense in sandbox
	end
	return form
end

-- one page per spawn menu category, one form per option; nil when nothing in it can be used here
local function BuildToolPage(parent, cat)
	local scroll = vgui.Create("RMHScroll", parent)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		s:GetCanvas():InvalidateLayout()
	end
	local any = false
	for _, opt in ipairs(cat.options) do
		if not ServerOnly(opt) or CanUseServerSettings() then
			local form = MakeControlPanel(canvas, opt.name)
			form:Dock(TOP)
			form:DockMargin(0, 0, 0, S(8))
			local ok, err = xpcall(opt.fn, debug.traceback, form)
			if not ok then ErrorNoHalt("[RMH TTT] settings panel '" .. opt.class .. "' failed: " .. tostring(err) .. "\n") end
			if istable(form.Items) and #form.Items > 0 then
				any = true
			else
				form:Remove()
			end
		end
	end
	if not any then
		scroll:Remove()
		return nil
	end
	return scroll
end

---------------------------------------------------------------------------
-- the window: a side menu (like the RMH settings) with every page in one place
---------------------------------------------------------------------------
local function CanSee(page)
	if R.Menu and R.Menu.CanSee then return R.Menu.CanSee(page) end
	return not page.admin
end

local function SizeKey()
	local f = GetConVar("rmh_ui_font")
	return tostring(R.Theme.Scale()) .. "|" .. (f and f:GetString() or "")
end

-- pageid: a settings page id (interface, shop, sprint...), "tutorial", "settings" or a tab name.
-- arg is handed to the page's build function (the Sprint page opens that sub tab).
function H.Open(pageid, arg)
	if IsValid(H.Frame) then
		if pageid and arg == nil and H.Frame.SelectPage and H.Frame:SelectPage(pageid) then
			H.Frame:MakePopup()
			return H.Frame
		end
		H.Frame:Remove()
	end
	local C, T = R.Controls, R.Theme
	if R.Menu and R.Menu.RegisterBuiltins then R.Menu.RegisterBuiltins() end

	local frame = vgui.Create("RMHFrame")
	H.Frame = frame
	frame:SetTitle(L("help_title", "Help and Settings"))
	frame:SetSubtitle("RMH Trouble in Terrorist Town  -  F1 opens and closes this window, !rmh opens it too")
	frame:SetIcon("icon16/cog.png")
	frame:SetSizable(true)
	frame:SetMinSize(720, 480)
	frame:SetRemember("help", math.min(ScrW(), S(1000)), math.min(ScrH(), S(700)))

	-- side menu
	local nav = vgui.Create("RMHScroll", frame)
	nav:Dock(LEFT)
	nav:DockMargin(0, 0, S(10), 0)
	nav:SetWide(S(190))
	nav.Paint = function(_, w, h) C.Box(0, 0, w, h, T.Col("bg2"), T.Radius()) end
	nav:GetCanvas():DockPadding(S(6), S(6), S(6), S(6))

	local function Section(text)
		local p = vgui.Create("Panel")
		nav:AddItem(p)
		p:Dock(TOP)
		p:DockMargin(S(4), #nav:GetCanvas():GetChildren() > 1 and S(8) or 0, 0, S(2))
		p:SetTall(S(20))
		p.Paint = function(_, w, h)
			draw.SimpleText(string.upper(text), F(12, 700), 0, h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- pages live in a DPropertySheet with its tab strip hidden, so TTTSettingsTabs addons can still add
	-- tabs (they show up in the side menu) and find the Settings tab by name
	local sheet = vgui.Create("RMHSheet", frame)
	sheet:Dock(FILL)
	sheet:SetTabsHidden(true)
	sheet.rmh_unified = true -- RMH's own TTTSettingsTabs hooks skip it: their pages are in the side menu
	frame.Sheet = sheet

	local items = {}
	local section -- the section new tabs are listed under; nil = another addon's tab
	local addons_listed = false

	local function SyncNav(tab)
		for _, it in ipairs(items) do
			local on = it.sheet.Tab == tab
			if IsValid(it.button) then it.button:SetSelected(on) end
			if on then
				H.lastpage = it.id
				if it.build and not it.built then
					it.built = true
					local holder = it.sheet.Panel
					local ok, err = pcall(it.build, holder, it.arg)
					if not ok then
						ErrorNoHalt("[RMH] settings page '" .. tostring(it.id) .. "' failed: " .. tostring(err) .. "\n")
						holder:Clear()
						local l = vgui.Create("DLabel", holder)
						l:Dock(FILL)
						l:SetContentAlignment(5)
						l:SetWrap(true)
						l:SetText("This page could not be built:\n" .. tostring(err))
						l:SetTextColor(T.Bad)
					end
					holder:InvalidateLayout()
				end
			end
		end
	end

	local function Select(it)
		sheet:SetActiveTab(it.sheet.Tab)
		SyncNav(it.sheet.Tab)
		sheet:InvalidateLayout()
	end

	sheet.OnActiveTabChanged = function(_, _, new) SyncNav(new) end
	sheet.OnSheetAdded = function(_, sh)
		if not section and not addons_listed then
			addons_listed = true
			Section("Addons")
		end
		local it = {sheet = sh, id = sh.rmh_id or sh.Name}
		local b = vgui.Create("RMHButton")
		nav:AddItem(b)
		b:Dock(TOP)
		b:DockMargin(0, 0, 0, S(4))
		b:SetStyle("tab")
		b:SetTall(S(34))
		b:SetContentAlignment(4)
		b:SetText(tostring(sh.Label or sh.Name or "?"))
		if sh.Icon then b:SetIcon(sh.Icon) end
		if sh.Tip and sh.Tip ~= "" then b:SetTooltip(sh.Tip) end
		b.DoClick = function() Select(it) surface.PlaySound("ui/buttonclick.wav") end
		it.button = b
		items[#items + 1] = it
		sh.rmh_item = it
	end

	local function AddPage(id, label, pnl, icon, tip)
		local sh = sheet:AddSheet(label, pnl, icon, false, false, tip)
		if sh then
			sh.rmh_id = id
			if sh.rmh_item then sh.rmh_item.id = id end
		end
		return sh
	end

	-- Trouble in Terrorist Town
	section = "ttt"
	Section("Trouble in Terrorist Town")
	local tut = BuildTutorial(sheet)
	AddPage("tutorial", L("help_tut", "Tutorial"), tut, "icon16/book_open.png", L("help_tut_tip", "How TTT works"))
	local settings = BuildSettings(sheet)
	-- named exactly like TTT does it: addons look the Settings tab up by LANG.GetTranslation("help_settings")
	local setname = LANG and LANG.GetTranslation and LANG.GetTranslation("help_settings") or L("help_settings", "Settings")
	AddPage("settings", setname, settings, "icon16/wrench.png", L("help_settings_tip", "Client-side settings"))

	-- RMH pages (built when first opened)
	local pages, adminpages = {}, {}
	for _, page in ipairs(R.Settings and R.Settings.Sorted() or {}) do
		if isfunction(page.build) and CanSee(page) then
			if page.admin then adminpages[#adminpages + 1] = page else pages[#pages + 1] = page end
		end
	end
	local function AddRMH(page)
		local holder = vgui.Create("Panel", sheet)
		holder.rmh_native = true
		local sh = AddPage(page.id, tostring(page.title or page.id), holder, page.icon, page.title)
		if sh and sh.rmh_item then
			sh.rmh_item.build = page.build
			if page.id == pageid then sh.rmh_item.arg = arg end
		end
	end
	section = "rmh"
	if #pages > 0 then Section("RMH") end
	for _, page in ipairs(pages) do AddRMH(page) end
	if #adminpages > 0 then Section("Server") end
	for _, page in ipairs(adminpages) do AddRMH(page) end
	section = nil

	-- other addons' tabs (Randomat, ...) and their additions to the Settings tab
	local before = {}
	for _, item in ipairs(sheet:GetItems()) do before[item.Panel] = true end
	CallEach("TTTSettingsTabs", sheet)

	-- settings other addons put in the sandbox spawn menu, which TTT doesn't have
	local taken = {}
	for _, item in ipairs(sheet:GetItems()) do taken[string.lower(tostring(item.Name))] = true end
	local ok, cats = pcall(CollectToolMenu)
	if not ok then
		ErrorNoHalt("[RMH TTT] spawn menu settings: " .. tostring(cats) .. "\n")
		cats = {}
	end
	for _, cat in ipairs(cats) do
		if not taken[string.lower(cat.name)] then
			local built, pnl = pcall(BuildToolPage, sheet, cat)
			if not built then
				ErrorNoHalt("[RMH TTT] settings page '" .. cat.name .. "' failed: " .. tostring(pnl) .. "\n")
			elseif IsValid(pnl) then
				AddPage("addon:" .. cat.name, cat.name, pnl, "icon16/plugin.png", cat.name .. " settings")
			end
		end
	end

	for _, item in ipairs(sheet:GetItems()) do
		if not before[item.Panel] then C.Themify(item.Panel) end
	end
	C.Themify(settings)

	function frame:SelectPage(id)
		local low = string.lower(tostring(id))
		for _, it in ipairs(items) do
			if it.id == id or string.lower(tostring(it.sheet.Name)) == low then
				Select(it)
				return true
			end
		end
		return false
	end

	if not (pageid and frame:SelectPage(pageid)) then
		if not (H.lastpage and frame:SelectPage(H.lastpage)) and items[1] then Select(items[1]) end
	end

	-- addons sometimes add controls to their tab after a delay (or when it is first shown): restyle new ones
	frame.Think = function(s)
		local base = vgui.GetControlTable("RMHFrame")
		if base and base.Think then base.Think(s) end
		if (s.nextthemify or 0) > RealTime() then return end
		s.nextthemify = RealTime() + 0.5
		local tab = sheet:GetActiveTab()
		local page = IsValid(tab) and tab:GetPanel()
		if IsValid(page) and page ~= tut then C.Themify(page) end
	end

	-- pages take their sizes when they are built: reopen on a scale or font change
	local key = SizeKey()
	hook.Add("RMHTTT_ThemeChanged", frame, function()
		if SizeKey() == key then return end
		key = SizeKey()
		timer.Simple(0, function()
			if not IsValid(frame) or H.Frame ~= frame then return end
			local cur = H.lastpage
			frame:Remove()
			H.Open(cur)
		end)
	end)

	-- F1 (gm_showhelp) toggles the window closed again
	frame.OnKeyCodePressed = function(s, code)
		if input.LookupKeyBinding(code) == "gm_showhelp" then s:Close() end
	end

	frame:MakePopup()
	return frame
end

---------------------------------------------------------------------------
-- hook into TTT: HELPSCRN:Show and the ttt_helpscreen command (F1 runs it) both open the RMH window
---------------------------------------------------------------------------
local function Fail(why)
	ErrorNoHalt("[RMH TTT] F1 window: " .. tostring(why) .. "\n")
	chat.AddText(Color(255, 120, 120), "[RMH] ", color_white, "The help and settings window could not open (see the console).")
end

function H.Toggle()
	if IsValid(H.Frame) then
		H.Frame:Close() -- F1 while open closes it
		return
	end
	if not Ready() then return Fail("the RMH interface is not loaded yet") end
	local ok, err = pcall(H.Open)
	if not ok then
		if IsValid(H.Frame) then H.Frame:Remove() end
		Fail(err)
	end
end

local function HelpCommand() H.Toggle() end

local function Install()
	if HELPSCRN and not HELPSCRN.RMH_Installed then
		HELPSCRN.RMH_Installed = true
		HELPSCRN.Show = function() H.Toggle() end
	end
	-- the gamemode's command may not go through the global HELPSCRN (forks keep it local): take it over
	local cmds = concommand.GetTable and concommand.GetTable()
	if not (istable(cmds) and cmds["ttt_helpscreen"] == HelpCommand) then concommand.Add("ttt_helpscreen", HelpCommand) end
end

hook.Add("PostGamemodeLoaded", "RMH_HelpScreen", Install)
hook.Add("Initialize", "RMH_HelpScreen", Install)
hook.Add("InitPostEntity", "RMH_HelpScreen", Install)
Install()
