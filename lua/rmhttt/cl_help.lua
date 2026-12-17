-- RMH TTT - the F1 "Help and Settings" window in the RMH style (same frame, tabs and controls as the shop and
-- the round report). It replaces HELPSCRN:Show from TTT's cl_help.lua and keeps everything that relies on it:
--   * the same convars on the Tutorial and Settings tabs (with TTT's translated labels and tooltips)
--   * hook.Call("TTTSettingsTabs", GAMEMODE, dtabs), so the RMH, Admin, RMH Sprint and Randomat tabs still appear
--   * the Settings tab is found by its translated name and keeps :AddItem(panel) (Grenade Trajectories uses it)
-- Tabs other addons build out of plain Derma are restyled with RMHTTT.Controls.Themify.
-- F1 opens it and F1 again closes it. rmh_ui_classic_help 1 brings back TTT's own window. If building the
-- RMH window fails for any reason, TTT's own window opens instead.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
local H = R.Help or {}
R.Help = H

local cv_classic = CreateClientConVar("rmh_ui_classic_help", "0", true, false, "Use TTT's original F1 window instead of the RMH one", 0, 1)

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
-- the window
---------------------------------------------------------------------------
function H.Open()
	if IsValid(H.Frame) then H.Frame:Remove() end
	local C = R.Controls

	local frame = vgui.Create("RMHFrame")
	H.Frame = frame
	frame:SetTitle(L("help_title", "Help and Settings"))
	frame:SetSubtitle("Trouble in Terrorist Town  -  press F1 again to close")
	frame:SetIcon("icon16/help.png")
	frame:SetSizable(true)
	frame:SetMinSize(640, 460)
	frame:SetRemember("help", math.min(ScrW(), S(960)), math.min(ScrH(), S(680)))

	local sheet = vgui.Create("RMHSheet", frame)
	sheet:Dock(FILL)
	frame.Sheet = sheet

	local tut = BuildTutorial(sheet)
	sheet:AddSheet(L("help_tut", "Tutorial"), tut, "icon16/book_open.png", false, false, L("help_tut_tip", "How TTT works"))

	local settings = BuildSettings(sheet)
	-- named exactly like TTT does it: addons look the Settings tab up by LANG.GetTranslation("help_settings")
	local setname = LANG and LANG.GetTranslation and LANG.GetTranslation("help_settings") or L("help_settings", "Settings")
	sheet:AddSheet(setname, settings, "icon16/wrench.png", false, false, L("help_settings_tip", "Client-side settings"))

	-- other addons' tabs (RMH, Admin, RMH Sprint, Randomat, ...) and their additions to the Settings tab
	local before = {}
	for _, item in ipairs(sheet:GetItems()) do before[item.Panel] = true end
	local ok, err = xpcall(function() hook.Call("TTTSettingsTabs", GAMEMODE, sheet) end, debug.traceback)
	if not ok then ErrorNoHalt("[RMH TTT] TTTSettingsTabs: " .. tostring(err) .. "\n") end
	for _, item in ipairs(sheet:GetItems()) do
		if not before[item.Panel] then C.Themify(item.Panel) end
	end
	C.Themify(settings)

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

	-- F1 (gm_showhelp) toggles the window closed again
	frame.OnKeyCodePressed = function(s, code)
		if input.LookupKeyBinding(code) == "gm_showhelp" then s:Close() end
	end

	frame:MakePopup()
	return frame
end

---------------------------------------------------------------------------
-- hook into TTT
---------------------------------------------------------------------------
local function Install()
	if not HELPSCRN or HELPSCRN.RMH_Installed then return end
	HELPSCRN.RMH_Installed = true
	local classic = HELPSCRN.Show
	HELPSCRN.RMH_ClassicShow = classic

	HELPSCRN.Show = function(self, ...)
		if IsValid(H.Frame) then
			H.Frame:Close() -- F1 while open closes it
			return
		end
		if cv_classic:GetBool() or not Ready() then return classic(self, ...) end
		local ok, err = pcall(H.Open)
		if not ok then
			ErrorNoHalt("[RMH TTT] F1 window failed, using TTT's own: " .. tostring(err) .. "\n")
			if IsValid(H.Frame) then H.Frame:Remove() end
			return classic(self, ...)
		end
	end
end

hook.Add("PostGamemodeLoaded", "RMH_HelpScreen", Install)
hook.Add("Initialize", "RMH_HelpScreen", Install)
Install()
