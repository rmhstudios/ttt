-- RMH TTT - settings pages.
-- They are shown in the F1 window (cl_help.lua), which is the RMH menu. Open it at a page with:
--   F1   |   rmh_menu [page id]   |   !rmh or /rmh in chat
-- With TTT's own F1 window (rmh_ui_classic_help 1) the pages are also on its "RMH" tab.
--
-- Pages come from RMHTTT.Settings (cl_theme.lua):
--   RMHTTT.Settings.Register(id, {title = "...", icon = "icon16/x.png", order = 10, admin = false,
--       build = function(parent) ... end})
-- Pages are built the first time they are selected (lazily), inside a pcall so a broken page from another
-- addon only shows an error text. Built-in pages: Interface (look & feel, live preview), Shop, and the
-- admin-only Skins page that picks the server's Town of Terror skin per slot.
--
-- NOTE: this file loads before cl_theme.lua / cl_ui_controls.lua (alphabetical include order), so nothing
-- here touches RMHTTT.Theme, RMHTTT.Settings or the RMH controls until Initialize / the menu is opened.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
local Menu = R.Menu or {}
R.Menu = Menu

local function S(px) return R.Theme.S(px) end
local function F(size, weight) return R.Skin and R.Skin.F(size, weight) or R.Theme.Font(size, weight) end

local THEME_DEFAULTS = {
	rmh_ui_preset = "midnight", rmh_ui_accent = "role", rmh_ui_scale = "1", rmh_ui_opacity = "0.88",
	rmh_ui_radius = "6", rmh_ui_blur = "1", rmh_ui_font = "Roboto",
}

local FONTS = {"Roboto", "Tahoma", "Verdana", "Arial", "Trebuchet MS", "Segoe UI", "Coolvetica", "Lucida Console", "Courier New"}

local SKIN_SLOTS = {
	{cvar = "tot_hud", label = "Role HUD", reg = "TOT_HUD_SKINS"},
	{cvar = "tot_shop_skin", label = "Equipment shop", reg = "TOT_SHOP_SKINS"},
	{cvar = "tot_scoreboard_panel", label = "Scoreboard (Tab)", reg = "TOT_SCOREBOARDPANEL_SKINS"},
	{cvar = "tot_scoreboard_skin", label = "Scoreboard row colours", reg = "TOT_SCOREBOARD_SKINS"},
	{cvar = "tot_wepswitch", label = "Weapon switcher", reg = "TOT_WEPSWITCH_SKINS"},
	{cvar = "tot_targetid", label = "Crosshair target info", reg = "TOT_TARGETID_SKINS"},
	{cvar = "tot_spechud", label = "Spectator HUD", reg = "TOT_SPECHUD_SKINS"},
	{cvar = "tot_scoremenu", label = "Round report", reg = "TOT_SCOREMENU_SKINS"},
	{cvar = "tot_pickuphistory", label = "Pickup notifications", reg = "TOT_PICKUPHISTORY_SKINS"},
	{cvar = "tot_radar", label = "Radar", reg = "TOT_RADAR_SKINS"},
	{cvar = "tot_rolefx", label = "Role effects / messages", reg = "TOT_ROLEFX_SKINS"},
}

local function Ready()
	return R.Theme and R.Theme.S and R.Settings and R.Settings.Register and R.Controls and R.Controls.Header and true or false
end

---------------------------------------------------------------------------
-- small page helpers
---------------------------------------------------------------------------
-- a themed scroll panel; children created with it as parent (or SetParent) land in its canvas
-- (DScrollPanel:OnChildAdded), docked TOP they stack and the canvas grows with them
local function PageScroll(parent)
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	scroll:GetCanvas():DockPadding(0, 0, S(10), S(10))
	-- wrapped help labels grow after their first layout; re-measure the canvas now and then
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		s:GetCanvas():InvalidateLayout()
	end
	return scroll
end

local function Add(canvas, pnl, mb)
	pnl:SetParent(canvas)
	pnl:Dock(TOP)
	pnl:DockMargin(0, 0, 0, S(mb or 6))
	return pnl
end

local function Check(canvas, label, cvar, desc)
	local cb = vgui.Create("RMHCheckbox")
	cb:SetText(label)
	if desc then cb:SetDescription(desc) end
	if cvar then cb:SetConVar(cvar) end
	return Add(canvas, cb)
end

local function Slider(canvas, label, cvar, min, max, dec, suffix)
	local sl = vgui.Create("RMHSlider")
	sl:SetText(label)
	sl:SetMinMax(min, max)
	sl:SetDecimals(dec or 0)
	if suffix then sl:SetSuffix(suffix) end
	sl:SetConVar(cvar)
	return Add(canvas, sl)
end

local function LabeledCombo(canvas, label, w)
	local row = R.Controls.Row(canvas, 34)
	row:SetParent(canvas)
	local lbl = R.Controls.Label(row, label, 15, 500)
	lbl:Dock(LEFT)
	lbl:SetWide(S(w or 170))
	local combo = vgui.Create("RMHCombo", row)
	combo:Dock(FILL)
	return combo, row
end

local function ButtonRow(canvas, buttons)
	local row = R.Controls.Row(canvas, 32)
	for _, b in ipairs(buttons) do
		local btn = vgui.Create("RMHButton", row)
		btn:Dock(LEFT)
		btn:DockMargin(0, 0, S(6), 0)
		btn:SetText(b[1])
		if b.style then btn:SetStyle(b.style) end
		if b.icon then btn:SetIcon(b.icon) end
		surface.SetFont(F(15, 600))
		btn:SetWide(surface.GetTextSize(b[1]) + S(b.icon and 50 or 28))
		btn.DoClick = b[2]
	end
	return row
end

local function ParseRGB(s)
	local r, g, b = string.match(s or "", "^%s*(%d+)%s+(%d+)%s+(%d+)")
	if not r then return nil end
	return Color(math.Clamp(tonumber(r), 0, 255), math.Clamp(tonumber(g), 0, 255), math.Clamp(tonumber(b), 0, 255))
end

---------------------------------------------------------------------------
-- Interface page (+ live preview)
---------------------------------------------------------------------------
-- every registered role (vanilla + Town of Terror + RMH roles), built once when the preview first paints
local PREVIEW_ROLES
local function PreviewRoles()
	if PREVIEW_ROLES then return PREVIEW_ROLES end
	local list = {ROLE_INNOCENT or 0, ROLE_TRAITOR or 1, ROLE_DETECTIVE or 2}
	local extra = {}
	for id in pairs(TOT_ROLES or {}) do
		if isnumber(id) and id > 2 then extra[#extra + 1] = id end
	end
	table.sort(extra)
	for _, id in ipairs(extra) do list[#list + 1] = id end
	PREVIEW_ROLES = list
	return list
end

local function DrawPreview(s, w, h)
	local T, SK = R.Theme, R.Skin
	local r = T.Radius()
	R.Controls.Box(0, 0, w, h, T.Col("bg"), r)
	local pad = S(12)
	local a = T.Accent()
	draw.SimpleText("Preview", F(13, 700), pad, pad, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	-- mock role HUD
	local y = pad + S(24)
	local cw = w - pad * 2
	R.Controls.Box(pad, y, cw, S(118), T.Col("bg2"), r)
	R.Controls.Box(pad, y, cw, S(34), a, r)
	if r > 0 then R.Controls.Box(pad, y + S(34) - r, cw, r, a, 0) end
	local on = R.Controls.TextOn(a)
	draw.SimpleText("TRAITOR", F(18, 800), pad + S(10), y + S(17), on, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("04:32", F(16, 700), pad + cw - S(10), y + S(17), on, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	local by = y + S(46)
	if SK and SK.Bar then
		SK.Bar(pad + S(10), by, cw - S(20), S(18), 0.72, T.Good, T.Col("panel"))
		SK.Bar(pad + S(10), by + S(26), cw - S(20), S(18), 0.4, T.Warn, T.Col("panel"))
	end
	draw.SimpleText("72 / 100", F(13, 700), pad + S(16), by + S(9), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("12 + 24", F(13, 700), pad + S(16), by + S(35), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	-- mock card / text
	y = y + S(130)
	R.Controls.Box(pad, y, cw, S(96), T.Col("panel"), r)
	draw.SimpleText("Equipment card", F(16, 700), pad + S(10), y + S(10), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText("Secondary text looks like this", F(13, 500), pad + S(10), y + S(32), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	local bw, bh = S(96), S(28)
	R.Controls.Box(pad + S(10), y + S(56), bw, bh, a, math.min(r, bh / 2))
	draw.SimpleText("BUY", F(14, 800), pad + S(10) + bw / 2, y + S(56) + bh / 2, on, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	R.Controls.Box(pad + S(16) + bw, y + S(56), bw, bh, T.Col("bg2"), math.min(r, bh / 2))
	draw.SimpleText("Cancel", F(14, 600), pad + S(16) + bw * 1.5, y + S(56) + bh / 2, T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- role colour chips
	y = y + S(108)
	local x = pad
	local font = F(12, 700)
	for _, role in ipairs(PreviewRoles()) do
		local name = R.RoleName and R.RoleName(role) or "?"
		if name ~= "Unknown" then
			local col = R.RoleColor and R.RoleColor(role) or a
			surface.SetFont(font)
			local tw = surface.GetTextSize(name) + S(14)
			if x + tw > w - pad then
				x = pad
				y = y + S(24)
			end
			if y + S(20) > h - pad then break end
			R.Controls.Box(x, y, tw, S(20), col, S(10))
			draw.SimpleText(name, font, x + tw / 2, y + S(10), R.Controls.TextOn(col), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			x = x + tw + S(6)
		end
	end
end

local function BuildInterface(parent)
	local T = R.Theme
	local preview = vgui.Create("Panel", parent)
	preview:Dock(RIGHT)
	preview:DockMargin(S(10), 0, 0, 0)
	preview.Paint = DrawPreview
	parent.PerformLayout = function(s, pw)
		-- the preview only fits next to the settings in the full window (not in the small F1 tab)
		preview:SetVisible(pw >= S(600))
		preview:SetWide(math.Clamp(math.floor(pw * 0.38), S(200), S(320)))
	end

	local canvas = PageScroll(parent)

	local h1 = R.Controls.Header(canvas, "Colours", "Base palette and accent colour")
	h1:SetParent(canvas)

	local preset = LabeledCombo(canvas, "Colour preset")
	local cur = GetConVar("rmh_ui_preset") and GetConVar("rmh_ui_preset"):GetString() or "midnight"
	for _, id in ipairs(T.PresetOrder or {}) do
		preset:AddChoice(string.upper(string.sub(id, 1, 1)) .. string.sub(id, 2), id, id == cur)
	end
	preset:SetConVar("rmh_ui_preset")

	local accent_cv = GetConVar("rmh_ui_accent")
	local follow = Check(canvas, "Follow my role colour", nil, "During a round the accent colour is your role's colour")
	follow:SetChecked(not accent_cv or accent_cv:GetString() == "role")

	local picker = vgui.Create("RMHColorPicker")
	Add(canvas, picker, 10)
	picker:SetColor(ParseRGB(accent_cv and accent_cv:GetString()) or T.Accent())
	picker.OnChange = function(_, col)
		RunConsoleCommand("rmh_ui_accent", string.format("%d %d %d", col.r, col.g, col.b))
		follow:SetChecked(false)
	end
	follow.OnChange = function(_, val)
		if val then
			RunConsoleCommand("rmh_ui_accent", "role")
		else
			local c = picker:GetColor()
			RunConsoleCommand("rmh_ui_accent", string.format("%d %d %d", c.r, c.g, c.b))
		end
	end

	R.Controls.Header(canvas, "Look", "Size, transparency and shape"):SetParent(canvas)
	Slider(canvas, "Interface scale", "rmh_ui_scale", 0.6, 1.6, 2, "x")
	Slider(canvas, "Panel opacity", "rmh_ui_opacity", 0.2, 1, 2)
	Slider(canvas, "Corner radius", "rmh_ui_radius", 0, 16, 0, " px")
	Check(canvas, "Blur behind panels", "rmh_ui_blur", "Blurs the world behind menus (costs a little performance)")

	local font = LabeledCombo(canvas, "Font")
	local curfont = GetConVar("rmh_ui_font") and GetConVar("rmh_ui_font"):GetString() or "Roboto"
	local found = false
	for _, f in ipairs(FONTS) do
		font:AddChoice(f, f, f == curfont)
		if f == curfont then found = true end
	end
	if not found then font:AddChoice(curfont, curfont, true) end
	font:AddChoice("Custom...", "__custom")
	font.OnSelect = function(s, idx, val, data)
		if data == "__custom" then
			Derma_StringRequest("RMH font", "Name of an installed font (as it appears in Windows' font list):", curfont, function(txt)
				txt = string.Trim(txt or "")
				if txt ~= "" and not string.find(txt, "[;\"\n]") then RunConsoleCommand("rmh_ui_font", txt) end
			end)
			return
		end
		RunConsoleCommand("rmh_ui_font", tostring(data))
	end

	R.Controls.Header(canvas, "Other"):SetParent(canvas)
	ButtonRow(canvas, {
		{"Reset interface to defaults", function()
			for cv, val in pairs(THEME_DEFAULTS) do RunConsoleCommand(cv, val) end
			follow:SetChecked(true)
		end, style = "danger", icon = "icon16/arrow_undo.png"},
	})
	R.Controls.Help(canvas, "These settings are in the F1 window. !rmh or /rmh in chat and the rmh_menu console command open it here. Hold Shift and scroll over a slider for fine steps.")
	return canvas
end

---------------------------------------------------------------------------
-- Shop page
---------------------------------------------------------------------------
local function BuildShop(parent)
	local canvas = PageScroll(parent)
	R.Controls.Header(canvas, "Equipment shop", "How the RMH shop behaves"):SetParent(canvas)

	if GetConVar("rmh_shop_close_on_buy") then Check(canvas, "Close the shop after buying", "rmh_shop_close_on_buy") end
	if GetConVar("rmh_shop_doubleclick") then Check(canvas, "Double-click an item to buy it", "rmh_shop_doubleclick") end
	if GetConVar("rmh_shop_show_locked") then Check(canvas, "Show items locked by the random shop", "rmh_shop_show_locked", "Greyed out at the end of the list") end
	if GetConVar("ttt_equipment_hide_unbuyable") then Check(canvas, "Hide items I cannot buy right now", "ttt_equipment_hide_unbuyable") end
	if GetConVar("rmh_shop_simple_icons") then Check(canvas, "Use simplified shop icons", "rmh_shop_simple_icons", "Uses 'TTT Simplified Shop Icons' pictures where one exists") end
	if GetConVar("rmh_shop_card_scale") then Slider(canvas, "Item card size", "rmh_shop_card_scale", 0.6, 1.6, 2, "x") end

	if GetConVar("ttt_equipment_sorting") then
		local sort = LabeledCombo(canvas, "Sort items by")
		local cur = GetConVar("ttt_equipment_sorting"):GetString()
		sort:AddChoice("Default (shop order)", "default", cur == "default")
		sort:AddChoice("Name", "name", cur == "name")
		sort:AddChoice("Slot", "slot", cur == "slot")
		sort:SetConVar("ttt_equipment_sorting")
	end
	if GetConVar("ttt_equipment_ascending") then Check(canvas, "Ascending order", "ttt_equipment_ascending") end

	if GetConVar("rmh_cl_buy_autoswitch") then
		local sw = LabeledCombo(canvas, "Switch to bought weapons")
		local cur = GetConVar("rmh_cl_buy_autoswitch"):GetString()
		sw:AddChoice("Server default", "-1", cur == "-1")
		sw:AddChoice("Never", "0", cur == "0")
		sw:AddChoice("Always", "1", cur == "1")
		sw:SetConVar("rmh_cl_buy_autoswitch")
	end

	R.Controls.Header(canvas, "Reset"):SetParent(canvas)
	ButtonRow(canvas, {
		{"Reset shop window size", function()
			if file.Exists("rmhttt/frame_shop.txt", "DATA") then file.Delete("rmhttt/frame_shop.txt") end
			chat.AddText(Color(150, 200, 255), "[RMH] ", color_white, "The shop opens at its default size next time.")
		end, icon = "icon16/arrow_inout.png"},
		{"Clear favourites", function()
			Derma_Query("Remove all favourite shop items?", "RMH shop", "Clear", function()
				if R.Shop and R.Shop.ClearFavs then R.Shop.ClearFavs()
				elseif file.Exists("rmhttt/shop_favourites.txt", "DATA") then file.Delete("rmhttt/shop_favourites.txt") end
			end, "Cancel")
		end, style = "danger", icon = "icon16/star.png"},
	})
	R.Controls.Help(canvas, "Right-click an item in the shop to add it to your favourites. Enter buys the selected item; the arrow keys move the selection while the search box has focus.")
	return canvas
end

---------------------------------------------------------------------------
-- Skins page (admin)
---------------------------------------------------------------------------
local function RegistryNames(regname)
	local names = {}
	local reg = _G[regname]
	if istable(reg) then
		for name in pairs(reg) do
			if isstring(name) then names[#names + 1] = name end
		end
	end
	if not table.HasValue(names, "default") then names[#names + 1] = "default" end
	table.sort(names, function(a, b)
		if a == "rmh" then return true elseif b == "rmh" then return false end
		if a == "default" then return true elseif b == "default" then return false end
		return a < b
	end)
	return names
end

local function BuildSkins(parent)
	local canvas = PageScroll(parent)
	R.Controls.Header(canvas, "Town of Terror skins", "Server-wide: changes the look for every player"):SetParent(canvas)
	R.Controls.Help(canvas, "Each part of the interface can use a different skin pack. A slot set to a skin that does not draw that part falls back to 'default'. Changes apply within a few seconds; open menus (shop, scoreboard) pick them up the next time they open.")

	local combos = {}
	for _, slot in ipairs(SKIN_SLOTS) do
		local combo = LabeledCombo(canvas, slot.label, 200)
		local cur = GetGlobalString(slot.cvar, TOT_DEFAULT_SKIN or "default")
		local names = RegistryNames(slot.reg)
		local has = false
		for _, n in ipairs(names) do
			combo:AddChoice(n == "rmh" and "rmh (RMH modern)" or n, n, n == cur)
			if n == cur then has = true end
		end
		if not has then combo:AddChoice(cur .. " (not installed, uses default)", cur, true) end
		combo.OnChoose = function(_, _, _, data)
			if data and R.SetServerCVar then R.SetServerCVar(slot.cvar, data) end
		end
		combos[slot.cvar] = combo
	end

	R.Controls.Header(canvas, "All slots"):SetParent(canvas)
	local function SetAll(name)
		for _, slot in ipairs(SKIN_SLOTS) do
			if R.SetServerCVar then R.SetServerCVar(slot.cvar, name) end
			local c = combos[slot.cvar]
			if IsValid(c) then
				for id, data in pairs(c.Data or {}) do
					if data == name then c:ChooseOptionID(id) break end
				end
			end
		end
	end
	ButtonRow(canvas, {
		{"Use RMH everywhere", function() SetAll("rmh") end, style = "primary", icon = "icon16/color_wheel.png"},
		{"Use Town of Terror default", function() SetAll("default") end, icon = "icon16/arrow_undo.png"},
	})
	R.Controls.Help(canvas, "Console equivalent: tot_hud, tot_shop_skin, tot_scoreboard_panel, tot_scoreboard_skin, tot_wepswitch, tot_targetid, tot_spechud, tot_scoremenu, tot_pickuphistory, tot_radar, tot_rolefx (server convars). tot_listskins lists the installed skins.")
	return canvas
end

---------------------------------------------------------------------------
-- built-in page registration (deferred: cl_theme.lua defines RMHTTT.Settings after this file loads)
---------------------------------------------------------------------------
local function RegisterBuiltins()
	if not (R.Settings and R.Settings.Register) then return false end
	local pages = R.Settings.pages or {}
	if not pages.interface then
		R.Settings.Register("interface", {title = "Interface", icon = "icon16/palette.png", order = 10, build = function(p) return BuildInterface(p) end})
	end
	if not pages.shop then
		R.Settings.Register("shop", {title = "Shop", icon = "icon16/cart.png", order = 20, build = function(p) return BuildShop(p) end})
	end
	if not pages.skins then
		R.Settings.Register("skins", {title = "Skins", icon = "icon16/server.png", order = 900, admin = true, build = function(p) return BuildSkins(p) end})
	end
	return true
end
Menu.RegisterBuiltins = RegisterBuiltins

hook.Add("Initialize", "RMH_MenuPages", function() RegisterBuiltins() end)

---------------------------------------------------------------------------
-- menu body (shared by the window and the F1 tab)
---------------------------------------------------------------------------
local function CanSee(page)
	if not page.admin then return true end
	local lp = LocalPlayer()
	return IsValid(lp) and R.CanConfigure and R.CanConfigure(lp) or false
end
Menu.CanSee = CanSee

local function BuildBody(parent, startpage, navw)
	RegisterBuiltins()
	local body = {pages = {}, buttons = {}}

	local nav = vgui.Create("RMHScroll", parent)
	nav:Dock(LEFT)
	nav:DockMargin(0, 0, S(10), 0)
	nav:SetWide(S(navw or 190))
	nav.Paint = function(s, w, h)
		R.Controls.Box(0, 0, w, h, R.Theme.Col("bg2"), R.Theme.Radius())
	end
	nav:GetCanvas():DockPadding(S(6), S(6), S(6), S(6))

	local content = vgui.Create("Panel", parent)
	content:Dock(FILL)
	body.content = content

	function body:Select(id)
		local page = R.Settings.pages[id]
		if not page then return end
		self.current = id
		for pid, b in pairs(self.buttons) do
			if IsValid(b) then b:SetSelected(pid == id) end
		end
		for pid, pnl in pairs(self.pages) do
			if IsValid(pnl) then pnl:SetVisible(pid == id) end
		end
		if not IsValid(self.pages[id]) then
			local holder = vgui.Create("Panel", content)
			holder:Dock(FILL)
			local ok, err = pcall(page.build, holder)
			if not ok then
				ErrorNoHalt("[RMH] settings page '" .. tostring(id) .. "' failed: " .. tostring(err) .. "\n")
				holder:Clear()
				local l = vgui.Create("DLabel", holder)
				l:Dock(FILL)
				l:SetContentAlignment(5)
				l:SetWrap(true)
				l:SetText("This page could not be built:\n" .. tostring(err))
				l:SetTextColor(R.Theme.Bad)
			end
			self.pages[id] = holder
		end
		content:InvalidateLayout()
	end

	-- rebuild built pages when the scale/font changes (sizes are applied when a page is built)
	local lastkey
	local function SizeKey()
		local f = GetConVar("rmh_ui_font")
		return tostring(R.Theme.Scale()) .. "|" .. (f and f:GetString() or "")
	end
	lastkey = SizeKey()
	hook.Add("RMHTTT_ThemeChanged", content, function()
		local k = SizeKey()
		if k == lastkey then return end
		lastkey = k
		timer.Simple(0, function()
			if not IsValid(content) then return end
			for pid, pnl in pairs(body.pages) do
				if IsValid(pnl) then pnl:Remove() end
				body.pages[pid] = nil
			end
			nav:SetWide(S(navw or 190))
			for _, b in pairs(body.buttons) do
				if IsValid(b) then b:SetTall(S(34)) b:SetTextInset(S(32), 0) end
			end
			if body.current then body:Select(body.current) end
		end)
	end)

	local first
	for _, page in ipairs(R.Settings.Sorted()) do
		if CanSee(page) and isfunction(page.build) then
			local b = vgui.Create("RMHButton")
			nav:AddItem(b)
			b:Dock(TOP)
			b:DockMargin(0, 0, 0, S(4))
			b:SetStyle("tab")
			b:SetTall(S(34))
			b:SetText(tostring(page.title or page.id))
			if page.icon then b:SetIcon(page.icon) end
			b:SetContentAlignment(4)
			b:SetTextInset(S(32), 0)
			local id = page.id
			b.DoClick = function() body:Select(id) end
			body.buttons[id] = b
			first = first or id
		end
	end

	if startpage and body.buttons[startpage] then
		body:Select(startpage)
	elseif first then
		body:Select(first)
	end
	return body
end
Menu.BuildBody = BuildBody

---------------------------------------------------------------------------
-- open: the F1 window at a page (the pages are its side menu)
---------------------------------------------------------------------------
function Menu.Open(page, arg)
	if not Ready() or not (R.Help and R.Help.Open) then
		chat.AddText(Color(255, 120, 120), "[RMH] ", color_white, "The RMH interface is not loaded yet.")
		return
	end
	local ok, frame = pcall(R.Help.Open, page or "interface", arg)
	if not ok then
		ErrorNoHalt("[RMH] menu failed: " .. tostring(frame) .. "\n")
		return
	end
	Menu.Frame = frame
	return frame
end

concommand.Add("rmh_menu", function(_, _, args)
	Menu.Open(args and args[1])
end, function(cmd)
	local out = {}
	if R.Settings and R.Settings.pages then
		for id in pairs(R.Settings.pages) do out[#out + 1] = cmd .. " " .. id end
	end
	table.sort(out)
	return out
end, "Open the RMH settings menu (optionally at a page id)")

hook.Add("OnPlayerChat", "RMH_MenuChat", function(ply, text)
	if ply ~= LocalPlayer() then return end
	local t = string.lower(string.Trim(text or ""))
	if t == "!rmh" or t == "/rmh" then
		timer.Simple(0, function() Menu.Open() end) -- after the chatbox has closed
		return true
	end
end)

---------------------------------------------------------------------------
-- TTT F1 settings tab
---------------------------------------------------------------------------
-- only for TTT's own window (rmh_ui_classic_help 1): the RMH F1 window lists the pages in its side menu
hook.Add("TTTSettingsTabs", "RMH_SettingsTab", function(dtabs)
	if not Ready() or dtabs.rmh_unified then return end
	local ok, err = pcall(function()
		local holder = vgui.Create("DPanel", dtabs)
		holder:SetPaintBackground(false)
		holder:StretchToParent(0, 0, dtabs:GetPadding() * 2, 0)
		-- a solid backing: the RMH colours are made for a dark window, TTT's grey one made them hard to read
		holder.Paint = function(_, w, h) R.Controls.Box(0, 0, w, h, R.Theme.Col("solid_bg"), R.Theme.Radius()) end
		holder:DockPadding(6, 6, 6, 6)
		holder.rmh_native = true

		local top = vgui.Create("RMHButton", holder)
		top:Dock(TOP)
		top:DockMargin(0, 0, 0, 6)
		top:SetStyle("primary")
		top:SetText("Open the RMH window  (or type !rmh in chat)")
		top.DoClick = function()
			-- close TTT's help window (the top-level panel holding the tabs), then open ours
			local p = dtabs
			local world = vgui.GetWorldPanel()
			while IsValid(p:GetParent()) and p:GetParent() ~= world do p = p:GetParent() end
			if IsValid(p) and p ~= world then
				if p.Close then p:Close() else p:Remove() end
			end
			Menu.Open()
		end

		local inner = vgui.Create("Panel", holder)
		inner:Dock(FILL)
		BuildBody(inner, nil, 150)

		dtabs:AddSheet("RMH", holder, "icon16/palette.png", false, false, "RMH interface settings")
	end)
	if not ok then ErrorNoHalt("[RMH] F1 settings tab failed: " .. tostring(err) .. "\n") end
end)
