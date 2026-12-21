-- RMH TTT - themed vgui controls. Every control reads RMHTTT.Theme while painting and re-applies fonts and
-- sizes on RMHTTT_ThemeChanged, so a preset/accent/scale change updates open menus live.
--
-- API (all sizes are 1080p pixels, scaled internally with RMHTTT.Theme.S):
--
--   RMHFrame (EditablePanel)          vgui.Create("RMHFrame")
--     :SetTitle(text) :SetSubtitle(text) :ShowCloseButton(bool) :SetDraggable(bool) :SetSizable(bool)
--     :SetMinSize(w, h) :SetDeleteOnClose(bool) :Close() :OnClose() (override)
--     :SetRemember(id, defW, defH)     size/position saved to data/rmhttt/frame_<id>.txt (screen fractions)
--     :GetHeaderHeight()               content goes in children docked inside (DockPadding is set for you)
--     :PaintHeaderExtra(w, h)          override to draw extra things in the header (right of the title)
--     .HeaderRight                     a docked panel inside the header for extra controls (credits etc.)
--   RMHButton (DButton)              :SetText() :SetStyle("normal"|"primary"|"danger"|"ghost"|"tab")
--     :SetSelected(bool) :SetIcon("icon16/x.png") :SetEnabled(bool), DoClick as usual
--   RMHScroll (DScrollPanel)         themed thin scrollbar, smooth wheel scrolling; :GetCanvas() / :AddItem() as usual
--   RMHTextEntry (Panel)             :SetPlaceholder(text) :SetKeyboardFrame(frame) (enables the frame's
--     keyboard only while typing, so a popup that keeps key binds working can still host a text box)
--     :SetIcon(material path); text, focus and OnChange/OnValueChange/OnEnter/OnKeyCode work as on a DTextEntry
--     (.entry is the DTextEntry inside)
--   RMHCheckbox (DButton)            :SetText() :SetChecked(bool) :GetChecked() :SetConVar(name)
--     :OnChange(bool) (override) :SetDescription(text)
--   RMHSlider (Panel)                :SetText() :SetMinMax(min, max) :SetDecimals(n) :SetValue(v)
--     :GetValue() :SetConVar(name) (written on release) :OnValueChanged(v) (override, live while dragging)
--     :SetSuffix(text)
--   RMHCombo (DComboBox)             themed box + themed dropdown; :SetConVar(name) selects the matching data
--     value and writes it on select (string convars)
--   RMHColorPicker (Panel)           :SetColor(col) :GetColor() :OnChange(col) (override) :SetSwatches({...})
--   RMHSheet (DPropertySheet)        themed tabs; AddSheet() keeps the DPropertySheet signature so third
--     party code (TTTEquipmentTabs, TTTSettingsTabs) can add tabs to it
--   RMHTTT.Controls.StyleMenu(dmenu)        themes a DermaMenu (call after adding options, before/after Open)
--   RMHTTT.Controls.Themify(panel)          restyles plain Derma (DForm, DCheckBox, DButton...) inside a panel
--   RMHTTT.Controls.Header(parent, text, sub)   docked section header label
--   RMHTTT.Controls.Help(parent, text)          docked wrapped help text
--   RMHTTT.Controls.Row(parent, height)         docked transparent row panel

RMHTTT = RMHTTT or {}
local R = RMHTTT
local T = R.Theme
local SK = R.Skin
local C = R.Controls or {}
R.Controls = C

local function S(px) return T.S(px) end

-- fonts are looked up through RMHTTT.Skin when it exists (cl_ui_skin loads after this file)
local function F(size, weight)
	if R.Skin and R.Skin.F then return R.Skin.F(size, weight) end
	return T.Font(size, weight)
end

local scratch = Color(0, 0, 0, 0)
local function Mix(a, b, t, alpha)
	scratch.r = a.r + (b.r - a.r) * t
	scratch.g = a.g + (b.g - a.g) * t
	scratch.b = a.b + (b.b - a.b) * t
	scratch.a = alpha or ((a.a or 255) + ((b.a or 255) - (a.a or 255)) * t)
	return scratch
end

local scratch2 = Color(0, 0, 0, 0)
local function WithAlpha(col, a)
	scratch2.r, scratch2.g, scratch2.b, scratch2.a = col.r, col.g, col.b, a
	return scratch2
end

local function Box(x, y, w, h, col, r)
	r = r or T.Radius()
	if r > 0 and w >= r * 2 and h >= r * 2 then
		draw.RoundedBox(r, x, y, w, h, col)
	elseif w > 0 and h > 0 then
		surface.SetDrawColor(col.r, col.g, col.b, col.a)
		surface.DrawRect(x, y, w, h)
	end
end
C.Box = Box

local function ReadableOn(col)
	return T.DarkTextOn(col)
end

local text_dark, text_light = Color(18, 20, 26), Color(255, 255, 255)
local function TextOn(col) return ReadableOn(col) and text_dark or text_light end
C.TextOn = TextOn

-- smooth hover value per panel (no allocations)
local function Anim(pnl, key, target, speed)
	local v = pnl[key] or 0
	v = v + (target - v) * math.min(1, FrameTime() * (speed or 14))
	pnl[key] = v
	return v
end
C.Anim = Anim

local function ThemeHook(pnl)
	hook.Add("RMHTTT_ThemeChanged", pnl, function(self)
		if self.ApplyTheme then self:ApplyTheme() end
	end)
end

-- word wrap: lines of text that fit a width (cached per text/font/width). "\n" starts a new line.
local wrapcache, wrapcount = {}, 0
local function WrapText(text, font, width)
	text = tostring(text or "")
	width = math.max(10, math.floor(width))
	local key = font .. "\1" .. width .. "\1" .. text
	local c = wrapcache[key]
	if c then return c end
	surface.SetFont(font)
	local lines = {}
	for para in string.gmatch(text .. "\n", "(.-)\n") do
		local line = ""
		for word in string.gmatch(para, "%S+") do
			local try = line == "" and word or (line .. " " .. word)
			if line == "" or surface.GetTextSize(try) <= width then
				line = try
			else
				lines[#lines + 1] = line
				line = word
			end
		end
		lines[#lines + 1] = line
	end
	if wrapcount > 2000 then wrapcache, wrapcount = {}, 0 end
	wrapcache[key] = lines
	wrapcount = wrapcount + 1
	return lines
end
C.WrapText = WrapText

local function LineHeight(font)
	surface.SetFont(font)
	local _, h = surface.GetTextSize("Ag")
	return h
end
C.LineHeight = LineHeight

-- sets a docked panel's height and has its parent lay out again (only when it really changed)
local function FitTall(pnl, h)
	h = math.ceil(h)
	if pnl:GetTall() == h then return end
	pnl:SetTall(h)
	local par = pnl:GetParent()
	if IsValid(par) then par:InvalidateLayout() end
end
C.FitTall = FitTall

---------------------------------------------------------------------------
-- RMHFrame
---------------------------------------------------------------------------
local FRAME = {}
AccessorFunc(FRAME, "m_bDraggable", "Draggable", FORCE_BOOL)
AccessorFunc(FRAME, "m_bSizable", "Sizable", FORCE_BOOL)
AccessorFunc(FRAME, "m_bDeleteOnClose", "DeleteOnClose", FORCE_BOOL)

function FRAME:Init()
	self:SetDraggable(true)
	self:SetSizable(false)
	self:SetDeleteOnClose(true)
	self.minw, self.minh = 320, 200 -- 1080p px
	self.title = ""
	self.subtitle = nil
	self:SetFocusTopLevel(true)

	self.HeaderRight = vgui.Create("Panel", self)
	self.HeaderRight:SetMouseInputEnabled(true)

	self.btnClose = vgui.Create("DButton", self)
	self.btnClose:SetText("")
	self.btnClose.DoClick = function() self:Close() end
	self.btnClose.Paint = function(s, w, h)
		local hv = Anim(s, "hv", s:IsHovered() and 1 or 0)
		if hv > 0.01 then Box(0, 0, w, h, WithAlpha(T.Bad, 220 * hv)) end
		local c = hv > 0.5 and text_light or T.Col("dim")
		local m = math.floor(h * 0.34)
		surface.SetDrawColor(c.r, c.g, c.b, 255)
		for i = 0, 1 do
			surface.DrawLine(m + i, m, w - m + i, h - m)
			surface.DrawLine(w - m + i, m, m + i, h - m)
		end
	end

	ThemeHook(self)
	self:ApplyTheme()
end

function FRAME:GetHeaderHeight() return S(self.subtitle and 50 or 42) end

function FRAME:ApplyTheme()
	local hh = self:GetHeaderHeight()
	local pad = S(10)
	self:DockPadding(pad, hh + pad, pad, pad)
	self:InvalidateLayout()
end

function FRAME:SetTitle(t) self.title = tostring(t or "") end
function FRAME:GetTitle() return self.title end
function FRAME:SetSubtitle(t) self.subtitle = t self:ApplyTheme() end
function FRAME:ShowCloseButton(b) self.btnClose:SetVisible(b) end
function FRAME:SetMinSize(w, h) self.minw, self.minh = w, h end
function FRAME:SetMinWidth(w) self.minw = w end
function FRAME:SetMinHeight(h) self.minh = h end
function FRAME:SetIcon(path) self.icon = path and Material(path, "smooth") or nil end
function FRAME:SetScreenLock() end -- DFrame compatibility (always locked to the screen)
function FRAME:SetBackgroundBlur() end
function FRAME:IsActive() return self:HasFocus() or vgui.FocusedHasParent(self) end

function FRAME:PerformLayout(w, h)
	local hh = self:GetHeaderHeight()
	local b = S(28)
	self.btnClose:SetSize(b, b)
	self.btnClose:SetPos(w - b - S(8), math.floor((hh - b) / 2))
	local right = self.btnClose:IsVisible() and (w - b - S(16)) or (w - S(8))
	local hw = self.HeaderRight.m_wide or 0
	self.HeaderRight:SetSize(hw, hh - S(12))
	self.HeaderRight:SetPos(right - hw, S(6))
end

-- reserve width (1080p px) for the header-right panel
function FRAME:SetHeaderRightWidth(px)
	self.HeaderRight.m_wide = S(px)
	self:InvalidateLayout()
end

function FRAME:Close()
	if self.closing then return end
	self.closing = true
	self:SaveGeometry()
	self:SetVisible(false)
	self:OnClose()
	if self:GetDeleteOnClose() then
		self:Remove()
	else
		self.closing = false
	end
end

function FRAME:OnClose() end

function FRAME:Paint(w, h)
	local r = T.Radius()
	local glass = T.Glass()
	if T.Blur() and R.UI and R.UI.BlurPanel then R.UI.BlurPanel(self, glass and 6 or 4, r) end
	Box(0, 0, w, h, T.Col("bg"), r)
	local hh = self:GetHeaderHeight()
	if glass then
		-- glass: no header band, just a hairline under the title row
		local l = T.Col("line")
		surface.SetDrawColor(l.r, l.g, l.b, l.a)
		surface.DrawRect(S(14), hh - 1, w - S(28), 1)
	else
		local bg2 = T.Col("bg2")
		if r > 0 then
			draw.RoundedBoxEx(r, 0, 0, w, hh, bg2, true, true, false, false)
		else
			surface.SetDrawColor(bg2.r, bg2.g, bg2.b, bg2.a)
			surface.DrawRect(0, 0, w, hh)
		end
		local acc = T.Accent()
		surface.SetDrawColor(acc.r, acc.g, acc.b, 255)
		surface.DrawRect(0, hh - S(2), w, S(2))
	end

	local x = S(14)
	if self.icon then
		local is = S(20)
		surface.SetMaterial(self.icon)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRect(x, math.floor((hh - is) / 2), is, is)
		x = x + is + S(8)
	end
	if self.subtitle then
		draw.SimpleText(self.title, F(19, 700), x, hh * 0.40, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(self.subtitle, F(13, 500), x, hh * 0.76, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	else
		draw.SimpleText(self.title, F(19, 700), x, hh / 2 - S(1), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	self:PaintHeaderExtra(w, hh)

	local line = T.Col("line")
	if r > 0 and R.UI and R.UI.RoundedOutline then
		R.UI.RoundedOutline(0, 0, w, h, r, line)
	else
		surface.SetDrawColor(line.r, line.g, line.b, line.a)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end
	return true
end

function FRAME:PaintHeaderExtra(w, hh) end

function FRAME:PaintOver(w, h)
	if self:GetSizable() then
		local c = T.Col("dim")
		surface.SetDrawColor(c.r, c.g, c.b, 120)
		for i = 1, 3 do
			local o = i * S(4)
			surface.DrawLine(w - S(3) - o, h - S(3), w - S(3), h - S(3) - o)
		end
	end
end

local function InCorner(self, x, y)
	local w, h = self:GetSize()
	local s = S(14)
	return x >= w - s and y >= h - s
end

function FRAME:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end
	local mx, my = self:CursorPos()
	if self:GetSizable() and InCorner(self, mx, my) then
		self.Sizing = {gui.MouseX() - self:GetWide(), gui.MouseY() - self:GetTall()}
		self:MouseCapture(true)
		return
	end
	if self:GetDraggable() and my <= self:GetHeaderHeight() then
		self.Dragging = {gui.MouseX() - self.x, gui.MouseY() - self.y}
		self:MouseCapture(true)
	end
end

function FRAME:OnMouseReleased()
	local changed = self.Dragging or self.Sizing
	self.Dragging, self.Sizing = nil, nil
	self:MouseCapture(false)
	if changed then
		self:SaveGeometry()
		self:OnGeometryChanged()
	end
end

function FRAME:OnGeometryChanged() end

function FRAME:Think()
	local mx = math.Clamp(gui.MouseX(), 1, ScrW() - 1)
	local my = math.Clamp(gui.MouseY(), 1, ScrH() - 1)
	if self.Dragging then
		local x = math.Clamp(mx - self.Dragging[1], 0, ScrW() - self:GetWide())
		local y = math.Clamp(my - self.Dragging[2], 0, ScrH() - self:GetTall())
		self:SetPos(x, y)
	elseif self.Sizing then
		local w = math.Clamp(mx - self.Sizing[1], S(self.minw), ScrW() - self.x)
		local h = math.Clamp(my - self.Sizing[2], S(self.minh), ScrH() - self.y)
		self:SetSize(w, h)
	end

	local lx, ly = self:CursorPos()
	if self:GetSizable() and (self.Sizing or (self:IsHovered() and InCorner(self, lx, ly))) then
		self:SetCursor("sizenwse")
	elseif self:GetDraggable() and (self.Dragging or (self:IsHovered() and ly <= self:GetHeaderHeight())) then
		self:SetCursor("sizeall")
	else
		self:SetCursor("arrow")
	end
	if self.OnThink then self:OnThink() end
end

-- geometry persistence: fractions of the screen so it survives resolution changes
function FRAME:SetRemember(id, defw, defh)
	self.remember = id
	local g = R.Skin and R.Skin.ReadJSON("frame_" .. id .. ".txt", nil)
	local sw, sh = ScrW(), ScrH()
	local w, h, x, y
	if istable(g) and tonumber(g.w) and tonumber(g.h) then
		w = math.Clamp(math.floor(g.w * sw), S(self.minw), sw)
		h = math.Clamp(math.floor(g.h * sh), S(self.minh), sh)
		x = math.Clamp(math.floor((tonumber(g.x) or 0) * sw), 0, sw - w)
		y = math.Clamp(math.floor((tonumber(g.y) or 0) * sh), 0, sh - h)
	else
		w = math.Clamp(defw or math.floor(sw * 0.6), S(self.minw), sw)
		h = math.Clamp(defh or math.floor(sh * 0.6), S(self.minh), sh)
		x, y = math.floor((sw - w) / 2), math.floor((sh - h) / 2)
	end
	self:SetSize(w, h)
	self:SetPos(x, y)
end

function FRAME:SaveGeometry()
	if not self.remember or not (R.Skin and R.Skin.WriteJSON) then return end
	local sw, sh = ScrW(), ScrH()
	R.Skin.WriteJSON("frame_" .. self.remember .. ".txt", {x = self.x / sw, y = self.y / sh, w = self:GetWide() / sw, h = self:GetTall() / sh})
end

function FRAME:ResetGeometry(defw, defh)
	if self.remember and file.Exists("rmhttt/frame_" .. self.remember .. ".txt", "DATA") then
		file.Delete("rmhttt/frame_" .. self.remember .. ".txt")
	end
	local sw, sh = ScrW(), ScrH()
	self:SetSize(defw, defh)
	self:SetPos(math.floor((sw - defw) / 2), math.floor((sh - defh) / 2))
	self:OnGeometryChanged()
end

vgui.Register("RMHFrame", FRAME, "EditablePanel")

---------------------------------------------------------------------------
-- RMHButton
---------------------------------------------------------------------------
local BTN = {}
local invisible = Color(0, 0, 0, 0)

-- RMH: RMHButton draws its own icon and label (DButton:SetImage placed the icon by its own rules and the
-- label could end up under it). Plain DButtons that Themify restyles keep GMod's text drawing: the
-- self-drawing parts only run when self.rmh_selfdraw is set (RMHButton:Init).
function BTN:Init()
	self.rmh_selfdraw = true
	self.style = "normal"
	self.selected = false
	self.align = 5
	self:SetTall(S(32))
	self:SetCursor("hand")
	ThemeHook(self)
	self:ApplyTheme()
end

function BTN:ApplyTheme()
	self:SetFont(F(self.fontsize or 15, self.fontweight or 600))
	if self.basetall then self:SetTall(S(self.basetall)) end
end

function BTN:SetFontSize(size, weight)
	self.fontsize, self.fontweight = size, weight
	self:ApplyTheme()
end

function BTN:SetStyle(s) self.style = s or "normal" end
function BTN:SetSelected(b) self.selected = b and true or false end
function BTN:GetSelected() return self.selected end
function BTN:SetIcon(path)
	self.iconmat = path and Material(path, "smooth") or nil
	if self.iconmat and self.iconmat:IsError() then self.iconmat = nil end
	if IsValid(self.m_Image) then self.m_Image:Remove() self.m_Image = nil end
end
-- DButton:SetImage still works and ends up as our own icon
function BTN:SetImage(path) self:SetIcon(path) end
function BTN:SetContentAlignment(a) self.align = a or 5 end
function BTN:SetTextInset(x) self.inset = x end
function BTN:SetTextColor(col) self.rmh_textcol = col end
-- text (and icon) width, for callers sizing buttons to fit
function BTN:GetLabelWidth()
	surface.SetFont(self:GetFont() or "DermaDefault")
	local tw = surface.GetTextSize(self:GetLabelText())
	if self.iconmat then tw = tw + S(16) + S(8) end
	return tw
end
function BTN:GetLabelText()
	local t = self:GetText() or ""
	if string.sub(t, 1, 1) == "#" then t = language.GetPhrase(string.sub(t, 2)) end
	return t
end
-- no DButton:PerformLayout: it positions the old DImage icon and overwrites the text inset
function BTN:PerformLayout(w, h)
	self:ApplySchemeSettings()
end

function BTN:BackgroundColor()
	local st = self.style
	if st == "primary" then return T.Accent() end
	if st == "danger" then return T.Bad end
	if st == "success" then return T.Good end
	if st == "tab" then return self.selected and T.Accent() or T.Col("panel") end
	return T.Col("panel")
end

local function ButtonTextColour(self)
	local bg = self:BackgroundColor()
	local col
	-- glass: unselected tabs/ghost buttons sit on a see-through veil over the world, so they use the full text
	-- colour (the dim grey was hard to read on bright maps)
	if self.style == "ghost" then
		col = (self.selected or self.Hovered or T.Glass()) and T.Col("text") or T.Col("dim")
	elseif self.style == "tab" and not self.selected then
		col = (self.Hovered or T.Glass()) and T.Col("text") or T.Col("dim")
	else
		col = TextOn(bg)
		if self.style == "normal" then col = T.Col("text") end
	end
	if not self:IsEnabled() then col = T.Col("dim") end
	return col
end

function BTN:UpdateColours()
	-- RMHButton: GMod's own label stays invisible, Paint draws the text next to the icon
	if self.rmh_selfdraw then return self:SetTextStyleColor(invisible) end
	return self:SetTextStyleColor(ButtonTextColour(self))
end

local function PaintButtonBG(self, w, h)
	local hv = Anim(self, "hv", (self:IsHovered() and self:IsEnabled()) and 1 or 0)
	local dn = self:IsDown() and 1 or 0
	local r = math.min(T.Radius(), math.floor(h / 2))
	local st = self.style

	if st == "ghost" then
		if hv > 0.01 or self.selected then
			Box(0, 0, w, h, WithAlpha(T.Col("text"), (self.selected and 26 or 0) + 18 * hv), r)
		end
		return
	end

	local bg = self:BackgroundColor()
	if not self:IsEnabled() then
		local p = T.Col("panel")
		Box(0, 0, w, h, WithAlpha(p, T.Glass() and p.a * 0.6 or 140), r)
		return
	end
	if st == "normal" or (st == "tab" and not self.selected) then
		if T.Glass() then
			-- glass: panel is a faint white veil. Keep it see-through (forcing it opaque made white buttons
			-- with white text) and let hover/press only thicken the veil.
			Box(0, 0, w, h, WithAlpha(bg, math.min(255, bg.a + 26 * hv + 14 * dn)), r)
		else
			local target = T.IsLight() and color_black or color_white
			Box(0, 0, w, h, Mix(bg, target, 0.08 * hv + 0.05 * dn, 255), r)
		end
		if self.selected then
			local a = T.Accent()
			Box(0, 0, w, h, WithAlpha(a, 60), r)
		end
	else
		local target = color_white
		Box(0, 0, w, h, Mix(bg, target, 0.14 * hv - 0.0 * dn, 255), r)
		if dn > 0 then Box(0, 0, w, h, WithAlpha(color_black, 40), r) end
	end
end

-- icon + label, laid out together: left aligned (4/7/1), centred (5/8/2) or right aligned (6/9/3)
local function PaintButtonLabel(self, w, h)
	local text = self:GetLabelText()
	local font = self:GetFont() or "DermaDefault"
	local icon = self.iconmat
	local is, gap = S(16), S(8)
	surface.SetFont(font)
	local tw = text ~= "" and surface.GetTextSize(text) or 0
	local iconw = icon and (is + (tw > 0 and gap or 0)) or 0
	local a = self.align or 5
	local pad = S(10)
	local x
	if a == 4 or a == 7 or a == 1 then
		x = pad
	elseif a == 6 or a == 9 or a == 3 then
		x = w - pad - iconw - tw
	else
		x = math.floor((w - iconw - tw) / 2)
	end
	if icon then
		surface.SetMaterial(icon)
		surface.SetDrawColor(255, 255, 255, self:IsEnabled() and 255 or 110)
		surface.DrawTexturedRect(x, math.floor((h - is) / 2), is, is)
	end
	local tx = x + iconw
	-- a caller's inset still moves left-aligned text (never back under the icon)
	if self.inset and (a == 4 or a == 7 or a == 1) then tx = math.max(tx, self.inset) end
	if tw > 0 then
		local col = self.rmh_textcol or ButtonTextColour(self)
		-- light text gets a soft shadow so it stays readable whatever shows through a glass button
		if not ReadableOn(col) then
			draw.SimpleText(text, font, tx + 1, math.floor(h / 2) + 1, WithAlpha(color_black, math.min(140, (col.a or 255) * 0.55)), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		draw.SimpleText(text, font, tx, math.floor(h / 2), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

function BTN:Paint(w, h)
	PaintButtonBG(self, w, h)
	if self.rmh_selfdraw then PaintButtonLabel(self, w, h) end
end

vgui.Register("RMHButton", BTN, "DButton")

---------------------------------------------------------------------------
-- RMHScroll
---------------------------------------------------------------------------
local SCROLL = {}

local function StyleVBar(vbar)
	if vbar.SetHideButtons then vbar:SetHideButtons(true) end
	vbar:SetWide(S(8))
	vbar.Paint = function(s, w, h)
		local c = T.Col("line")
		Box(math.floor(w / 2) - S(2), 0, S(4), h, c, S(2))
	end
	vbar.btnGrip.Paint = function(s, w, h)
		local hv = Anim(s, "hv", (s:IsHovered() or s.Depressed) and 1 or 0)
		local c = T.Col("dim")
		local a = T.Accent()
		Box(1, 0, w - 2, h, Mix(c, a, hv, 200 + 55 * hv), math.floor((w - 2) / 2))
	end
	if vbar.btnUp then vbar.btnUp.Paint = function() end end
	if vbar.btnDown then vbar.btnDown.Paint = function() end end
end
C.StyleVBar = StyleVBar

-- Smooth scrolling. Derma's own wheel scroll jumps 50 px per notch in one frame, which reads as choppy however
-- high the frame rate is. Here a notch moves a target, and every frame the list glides part of the way there
-- (frame-rate independent), so it moves at the game's frame rate. Dragging the bar still moves it directly.
local SCROLL_STEP = 90   -- px per wheel notch (scaled)
local SCROLL_SPEED = 16  -- higher = catches up faster

function SCROLL:OnMouseWheeled(d)
	local vb = self.VBar
	if not (IsValid(vb) and vb.Enabled) then self.rmh_target = nil return end -- nothing to scroll: let the parent have the wheel
	local max = vb.CanvasSize or 0
	local from = self.rmh_target or vb:GetScroll()
	local to = math.Clamp(from - d * S(SCROLL_STEP), 0, max)
	-- already at the end: hand the wheel to the parent (a scroll inside a scroll)
	if to == from and (self.rmh_target == nil) then return end
	self.rmh_target = to
	return true
end

function SCROLL:Glide()
	local tgt = self.rmh_target
	if not tgt then return end
	local vb = self.VBar
	if not IsValid(vb) or vb.Dragging or not vb.Enabled then self.rmh_target = nil return end
	tgt = math.Clamp(tgt, 0, vb.CanvasSize or 0)
	local cur = vb:GetScroll()
	local nxt = cur + (tgt - cur) * (1 - math.exp(-SCROLL_SPEED * FrameTime()))
	if math.abs(tgt - nxt) < 0.5 then
		nxt = tgt
		self.rmh_target = nil
	end
	vb:SetScroll(nxt)
end

function SCROLL:Init()
	StyleVBar(self.VBar)
	-- the glide runs from the bar, not from this panel's Think: pages put their own Think on their scroll, which
	-- replaced it and left the wheel doing nothing there
	local think = self.VBar.Think
	self.VBar.Think = function(vb)
		if think then think(vb) end
		self:Glide()
	end
	ThemeHook(self)
end

-- jump (no glide), e.g. when a page resets its list
function SCROLL:ScrollToTop()
	self.rmh_target = nil
	if IsValid(self.VBar) then self.VBar:SetScroll(0) end
end

function SCROLL:ApplyTheme()
	StyleVBar(self.VBar)
	self:InvalidateLayout()
end

function SCROLL:Paint() end

vgui.Register("RMHScroll", SCROLL, "DScrollPanel")

---------------------------------------------------------------------------
-- RMHTextEntry
---------------------------------------------------------------------------
-- The engine draws a text entry's text a fixed 3 px from its left edge and ignores SetTextInset (that only works
-- on labels), so this is a box with the icon and placeholder, and the real DTextEntry sits inside it after the icon.
local ENTRY_TEXT_X = 3

local function EntryInset(s) return s.iconmat and S(30) or S(10) end

-- box, focus line, icon and placeholder; also used for other addons' plain DTextEntry (see Themify)
local function PaintEntryBox(s, w, h)
	local focus = s:HasFocus()
	local fv = Anim(s, "fv", focus and 1 or 0)
	local r = math.min(T.Radius(), math.floor(h / 2))
	Box(0, 0, w, h, T.Col("solid_bg2"), r)
	if fv > 0.01 then
		local line = WithAlpha(T.Accent(), 255 * fv)
		surface.SetDrawColor(line.r, line.g, line.b, line.a)
		surface.DrawRect(r, h - S(2), w - r * 2, S(2))
	end
	if s.iconmat then
		local is = S(16)
		surface.SetMaterial(s.iconmat)
		local d = T.Col("dim")
		surface.SetDrawColor(d.r, d.g, d.b, 255)
		surface.DrawTexturedRect(S(8), math.floor((h - is) / 2), is, is)
	end
	if s:GetText() == "" and not focus and s.placeholder ~= "" then
		draw.SimpleText(s.placeholder, F(15, 500), EntryInset(s), h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

local function PaintEntryText(s)
	s:DrawTextEntryText(T.Col("text"), T.Accent(), T.Col("text"))
end

local function PaintPlainEntry(s, w, h)
	PaintEntryBox(s, w, h)
	PaintEntryText(s)
end

local TE = {}

function TE:Init()
	self.placeholder = ""
	self:SetTall(S(32))
	self:SetCursor("beam")

	local e = vgui.Create("DTextEntry", self)
	e:Dock(FILL)
	e:SetDrawLanguageID(false)
	e:SetPaintBackground(false)
	e.Paint = PaintEntryText
	e.OnMousePressed = function(_, code) self:OnMousePressed(code) end
	e.OnLoseFocus = function(s)
		s:UpdateConvarValue()
		hook.Call("OnTextEntryLoseFocus", nil, s)
		if IsValid(self.kbframe) then self.kbframe:SetKeyboardInputEnabled(false) end
		if self.OnFocusLost then self:OnFocusLost() end
	end
	-- callbacks are set on the box by whoever made it
	e.OnKeyCode = function(_, code) return self:OnKeyCode(code) end
	e.OnChange = function() self:OnChange() end
	e.OnValueChange = function(_, val) self:OnValueChange(val) end
	e.OnEnter = function(_, val) self:OnEnter(val) end
	self.entry = e

	ThemeHook(self)
	self:ApplyTheme()
end

function TE:ApplyTheme()
	self.entry:SetFont(F(15, 500))
	self:DockPadding(EntryInset(self) - ENTRY_TEXT_X, 0, S(10) - ENTRY_TEXT_X, 0)
	self:InvalidateLayout()
end

function TE:SetPlaceholder(t) self.placeholder = t or "" end
function TE:SetIcon(path)
	self.iconmat = path and Material(path, "smooth") or nil
	self:ApplyTheme()
end

function TE:SetKeyboardFrame(frame) self.kbframe = frame end

function TE:GetText() return self.entry:GetText() end
function TE:SetText(t) self.entry:SetText(t) end
function TE:GetValue() return self.entry:GetValue() end
function TE:SetValue(v) self.entry:SetValue(v) end
function TE:SetUpdateOnType(b) self.entry:SetUpdateOnType(b) end
function TE:GetUpdateOnType() return self.entry:GetUpdateOnType() end
function TE:RequestFocus() self.entry:RequestFocus() end
function TE:KillFocus() self.entry:KillFocus() end
function TE:HasFocus() return self.entry:HasFocus() end

function TE:OnChange() end
function TE:OnValueChange(val) end
function TE:OnEnter(val) self:OnValueChange(self:GetText()) end

-- also reached by a click on the icon or the padding
function TE:OnMousePressed(code)
	if IsValid(self.kbframe) then self.kbframe:SetKeyboardInputEnabled(true) end
	self:RequestFocus()
	if code == MOUSE_LEFT then self.entry:OnGetFocus() end
end

function TE:OnKeyCode(code)
	if code == KEY_ESCAPE then
		self:KillFocus()
		if IsValid(self.kbframe) then self.kbframe:SetKeyboardInputEnabled(false) end
	end
end

TE.Paint = PaintEntryBox

vgui.Register("RMHTextEntry", TE, "Panel")

---------------------------------------------------------------------------
-- RMHCheckbox (toggle switch with label)
---------------------------------------------------------------------------
local CB = {}

function CB:Init()
	self.checked = false
	self.label = ""
	self:SetText("")
	self:SetTall(S(30))
	ThemeHook(self)
end

function CB:ApplyTheme()
	if not self.desc then self:SetTall(S(30)) end
	self:InvalidateLayout()
end

-- the description wraps under the label (it used to be one line, cut off when long)
function CB:DescLines(w)
	return WrapText(self.desc, F(13, 400), w - S(38) - S(18))
end

function CB:PerformLayout(w, h)
	if not self.desc or w <= S(60) then return end
	local lines = self:DescLines(w)
	FitTall(self, S(26) + #lines * LineHeight(F(13, 400)) + S(6))
end

local panelmeta = FindMetaTable("Panel")
function CB:SetText(t)
	self.label = tostring(t or "")
	panelmeta.SetText(self, "")
end
function CB:GetText() return self.label end
function CB:SetDescription(t) self.desc = t self:ApplyTheme() end
function CB:SetChecked(b) self.checked = b and true or false end
function CB:GetChecked() return self.checked end
CB.SetValue = CB.SetChecked
CB.GetValue = CB.GetChecked

function CB:SetConVar(name)
	self.convar = name
	local cv = GetConVar(name)
	if cv then self.checked = cv:GetBool() end
end

function CB:DoClick()
	self.checked = not self.checked
	if self.convar then RunConsoleCommand(self.convar, self.checked and "1" or "0") end
	self:OnChange(self.checked)
end

function CB:OnChange(val) end

function CB:Think()
	if self.convar and (self.nextcv or 0) < RealTime() then
		self.nextcv = RealTime() + 0.25
		local cv = GetConVar(self.convar)
		if cv then self.checked = cv:GetBool() end
	end
end

function CB:Paint(w, h)
	local on = Anim(self, "on", self.checked and 1 or 0, 16)
	local hv = Anim(self, "hv", self:IsHovered() and 1 or 0)
	local tw, th = S(38), S(20)
	local tx, ty = w - tw - S(4), math.floor((h - th) / 2)
	if self.desc then ty = S(4) end
	local a = T.Accent()
	local off = T.Col("solid_panel")
	Box(tx, ty, tw, th, Mix(off, a, on, 255), math.floor(th / 2))
	local k = th - S(6)
	local kx = tx + S(3) + (tw - k - S(6)) * on
	Box(kx, ty + S(3), k, k, WithAlpha(color_white, 230 + 25 * hv), math.floor(k / 2))
	local tc = self:IsEnabled() and T.Col("text") or T.Col("dim")
	if self.desc then
		draw.SimpleText(self.label, F(15, 600), S(2), S(14), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local df = F(13, 400)
		local lh = LineHeight(df)
		local dc = T.Col("dim")
		for i, line in ipairs(self:DescLines(w)) do
			draw.SimpleText(line, df, S(2), S(26) + (i - 1) * lh, dc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	else
		draw.SimpleText(self.label, F(15, 500), S(2), h / 2, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	return true
end

vgui.Register("RMHCheckbox", CB, "DButton")

---------------------------------------------------------------------------
-- RMHSlider
---------------------------------------------------------------------------
local SL = {}

function SL:Init()
	self.min, self.max, self.decimals, self.value = 0, 1, 2, 0
	self.label = ""
	self.suffix = ""
	self:SetTall(S(46))
	self:SetMouseInputEnabled(true)
	self:SetCursor("hand")
	ThemeHook(self)
end

function SL:ApplyTheme() self:SetTall(S(46)) end
function SL:SetText(t) self.label = tostring(t or "") end
function SL:SetSuffix(t) self.suffix = t or "" end
function SL:SetMin(v) self.min = v end
function SL:SetMax(v) self.max = v end
function SL:SetMinMax(a, b) self.min, self.max = a, b end
function SL:SetDecimals(d) self.decimals = d end
function SL:GetValue() return self.value end

function SL:Round(v)
	local m = 10 ^ (self.decimals or 0)
	return math.Round(math.Clamp(v, self.min, self.max) * m) / m
end

function SL:SetValue(v, silent)
	v = self:Round(tonumber(v) or self.min)
	if v == self.value then return end
	self.value = v
	if not silent then self:OnValueChanged(v) end
end

function SL:SetConVar(name)
	self.convar = name
	local cv = GetConVar(name)
	if cv then self:SetValue(cv:GetFloat(), true) end
end

function SL:OnValueChanged(v) end

function SL:TrackRect()
	local w, h = self:GetSize()
	return S(2), h - S(14), w - S(4), S(6)
end

function SL:ValueFromCursor()
	local tx, _, tw = self:TrackRect()
	local mx = self:CursorPos()
	local f = math.Clamp((mx - tx) / math.max(1, tw), 0, 1)
	return self.min + (self.max - self.min) * f
end

function SL:OnMousePressed(code)
	if code ~= MOUSE_LEFT or not self:IsEnabled() then return end
	self.dragging = true
	self:MouseCapture(true)
	self:SetValue(self:ValueFromCursor())
end

function SL:OnMouseReleased()
	if not self.dragging then return end
	self.dragging = false
	self:MouseCapture(false)
	if self.convar then RunConsoleCommand(self.convar, tostring(self.value)) end
	if self.OnReleased then self:OnReleased(self.value) end
end

-- no OnMouseWheeled on purpose: the wheel scrolls the page and never changes a setting

function SL:Think()
	if self.dragging then
		self:SetValue(self:ValueFromCursor())
	elseif self.convar and (self.nextcv or 0) < RealTime() then
		self.nextcv = RealTime() + 0.3
		local cv = GetConVar(self.convar)
		if cv then self:SetValue(cv:GetFloat(), true) end
	end
end

function SL:Paint(w, h)
	local tc = self:IsEnabled() and T.Col("text") or T.Col("dim")
	local fmt = self.decimals > 0 and ("%." .. self.decimals .. "f") or "%d"
	local vtext = string.format(fmt, self.value) .. self.suffix
	local vf = F(15, 700)
	surface.SetFont(vf)
	local vw = surface.GetTextSize(vtext)
	-- a long label is shortened instead of running under the value
	local lf = F(15, 500)
	local label = (R.Skin and R.Skin.Fit) and R.Skin.Fit(self.label, lf, math.max(S(40), w - vw - S(16))) or self.label
	draw.SimpleText(label, lf, S(2), S(12), tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(vtext, vf, w - S(2), S(12), T.Accent(), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	local tx, ty, tw, th = self:TrackRect()
	local f = (self.value - self.min) / math.max(1e-6, self.max - self.min)
	Box(tx, ty, tw, th, T.Col("solid_panel"), math.floor(th / 2))
	Box(tx, ty, math.max(th, tw * f), th, T.Accent(), math.floor(th / 2))
	local k = S(14)
	local hv = Anim(self, "hv", (self:IsHovered() or self.dragging) and 1 or 0)
	local kk = k + math.floor(S(3) * hv)
	Box(tx + tw * f - kk / 2, ty + th / 2 - kk / 2, kk, kk, color_white, math.floor(kk / 2))
end

vgui.Register("RMHSlider", SL, "Panel")

---------------------------------------------------------------------------
-- Menus
---------------------------------------------------------------------------
function C.StyleMenu(menu)
	if not IsValid(menu) then return end
	menu.Paint = function(s, w, h)
		Box(0, 0, w, h, T.Col("solid_bg2"), math.min(T.Radius(), 6))
		local l = T.Col("line")
		surface.SetDrawColor(l.r, l.g, l.b, 60)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end
	local canvas = menu.GetCanvas and menu:GetCanvas() or menu
	for _, opt in ipairs(canvas:GetChildren()) do
		if opt.SetTextStyleColor then
			opt:SetFont(F(15, 500))
			opt.UpdateColours = function(s)
				return s:SetTextStyleColor((s.Hovered or s.Highlight) and TextOn(T.Accent()) or T.Col("text"))
			end
			opt.Paint = function(s, w, h)
				if s.Hovered or s.Highlight then Box(S(2), 1, w - S(4), h - 2, T.Accent(), math.min(T.Radius(), 4)) end
			end
			if opt.SubMenu then C.StyleMenu(opt.SubMenu) end
		elseif opt:GetName() == "DPanel" then
			opt.Paint = function(s, w, h)
				local l = T.Col("line")
				surface.SetDrawColor(l.r, l.g, l.b, 120)
				surface.DrawRect(S(6), math.floor(h / 2), w - S(12), 1)
			end
		end
	end
end

---------------------------------------------------------------------------
-- RMHCombo
---------------------------------------------------------------------------
local CO = {}

function CO:Init()
	self:SetTall(S(32))
	ThemeHook(self)
	self:ApplyTheme()
	if IsValid(self.DropButton) then
		self.DropButton.Paint = function(s, w, h)
			local c = T.Col("dim")
			surface.SetDrawColor(c.r, c.g, c.b, 255)
			local cx, cy, sz = w / 2, h / 2, S(4)
			for i = 0, sz do
				surface.DrawLine(cx - sz + i, cy - sz / 2 + i, cx + sz - i, cy - sz / 2 + i)
			end
		end
	end
end

function CO:ApplyTheme()
	self:SetFont(F(15, 500))
	self:SetTextInset(S(10), 0)
end

function CO:UpdateColours()
	return self:SetTextStyleColor(T.Col("text"))
end

function CO:Paint(w, h)
	local hv = Anim(self, "hv", self:IsHovered() and 1 or 0)
	local target = T.IsLight() and color_black or color_white
	Box(0, 0, w, h, Mix(T.Col("solid_bg2"), target, 0.05 * hv, 255), math.min(T.Radius(), math.floor(h / 2)))
end

function CO:OpenMenu(...)
	local base = baseclass.Get("DComboBox")
	base.OpenMenu(self, ...)
	if IsValid(self.Menu) then C.StyleMenu(self.Menu) end
end

function CO:SetConVar(name)
	self.convar = name
	local cv = GetConVar(name)
	if not cv then return end
	local cur = cv:GetString()
	for id, data in pairs(self.Data or {}) do
		if tostring(data) == cur then self:ChooseOptionID(id) break end
	end
end

function CO:OnSelect(idx, val, data)
	if self.convar then RunConsoleCommand(self.convar, tostring(data == nil and val or data)) end
	if self.OnChoose then self:OnChoose(idx, val, data) end
end

vgui.Register("RMHCombo", CO, "DComboBox")

---------------------------------------------------------------------------
-- RMHColorPicker
---------------------------------------------------------------------------
local CP = {}

local DEFAULT_SWATCHES = {
	Color(86, 156, 255), Color(0, 188, 212), Color(72, 199, 116), Color(241, 196, 15), Color(255, 140, 50),
	Color(232, 65, 80), Color(214, 80, 200), Color(150, 110, 255), Color(236, 240, 245), Color(120, 128, 140),
}

function CP:Init()
	self.color = Color(86, 156, 255)
	self:SetTall(S(210))

	self.swatches = vgui.Create("Panel", self)
	self.swatches:Dock(TOP)
	self.swatches:SetTall(S(26))
	self.swatches:DockMargin(0, 0, 0, S(6))

	self.mixer = vgui.Create("DColorMixer", self)
	self.mixer:Dock(FILL)
	self.mixer:SetPalette(false)
	self.mixer:SetAlphaBar(false)
	self.mixer:SetWangs(true)
	self.mixer:SetColor(self.color)
	self.mixer.ValueChanged = function(_, col)
		self.color = Color(col.r, col.g, col.b)
		self.pending = RealTime() + 0.15
	end

	self:SetSwatches(DEFAULT_SWATCHES)
	ThemeHook(self)
end

function CP:ApplyTheme()
	self:SetTall(S(210))
	self.swatches:SetTall(S(26))
	self:SetSwatches(self.swatchlist or DEFAULT_SWATCHES)
end

function CP:SetSwatches(list)
	self.swatchlist = list
	self.swatches:Clear()
	for _, col in ipairs(list) do
		local b = vgui.Create("DButton", self.swatches)
		b:SetText("")
		b:Dock(LEFT)
		b:SetWide(S(26))
		b:DockMargin(0, 0, S(5), 0)
		b.Paint = function(s, w, h)
			local hv = Anim(s, "hv", s:IsHovered() and 1 or 0)
			Box(0, 0, w, h, col, math.floor(h / 2))
			if hv > 0.05 then
				surface.SetDrawColor(255, 255, 255, 200 * hv)
				surface.DrawOutlinedRect(0, 0, w, h, 2)
			end
		end
		b.DoClick = function()
			self:SetColor(col)
			self:OnChange(self.color)
		end
	end
end

function CP:SetColor(col)
	self.color = Color(col.r, col.g, col.b)
	self.mixer:SetColor(self.color)
	self.pending = nil
end

function CP:GetColor() return self.color end
function CP:OnChange(col) end

function CP:Think()
	if self.pending and self.pending < RealTime() then
		self.pending = nil
		self:OnChange(self.color)
	end
end

function CP:Paint() end

vgui.Register("RMHColorPicker", CP, "Panel")

---------------------------------------------------------------------------
-- RMHSheet (themed DPropertySheet that stays API compatible)
---------------------------------------------------------------------------
local SH = {}

local function StyleTab(tab)
	tab.GetTabHeight = function() return S(32) end
	tab.UpdateColours = function(s)
		local active = s:IsActive()
		return s:SetTextStyleColor(active and TextOn(T.Accent()) or (s.Hovered and T.Col("text") or T.Col("dim")))
	end
	tab.Paint = function(s, w, h)
		local active = s:IsActive()
		local hv = Anim(s, "hv", s:IsHovered() and 1 or 0)
		if active then
			Box(0, 0, w, h, T.Accent(), math.min(T.Radius(), 8))
		else
			Box(0, 0, w, h, WithAlpha(T.Col("text"), 10 + 16 * hv), math.min(T.Radius(), 8))
		end
		-- RMH: no `return true` here: on a DTab that also stops GMod drawing the tab's label text
		-- (RMHButton paints the same way and keeps its text)
	end
	tab.PerformLayout = function(s)
		s:ApplySchemeSettings()
		if IsValid(s.Image) then
			local is = S(16)
			s.Image:SetSize(is, is)
			s.Image:SetPos(S(10), math.floor((s:GetTall() - is) / 2))
			s.Image:SetImageColor(s:IsActive() and color_white or Color(255, 255, 255, 170))
		end
	end
	local function applyScheme(s)
		local inset = S(14)
		if IsValid(s.Image) then inset = inset + S(22) end
		local font = F(15, 600)
		if s.m_FontName ~= font then
			s.m_FontName = font
			s:SetFontInternal(font)
		end
		s:SetTextInset(inset, 0)
		s:SetContentAlignment(4)
		local w = s:GetContentSize()
		s:SetSize(w + S(14), s:GetTabHeight())
		DLabel.ApplySchemeSettings(s)
	end
	-- RMH: DLabel:SetFont calls ApplySchemeSettings, so calling SetFont from here recursed
	-- forever (stack overflow). The font is now set directly, with a re-entry guard.
	tab.ApplySchemeSettings = function(s)
		if s.rmh_applying then return end
		s.rmh_applying = true
		local ok, err = pcall(applyScheme, s)
		s.rmh_applying = nil
		if not ok then ErrorNoHalt("[RMH TTT] tab style: " .. tostring(err) .. "\n") end
	end
end

function SH:Init()
	self:SetPadding(S(8))
	self:SetFadeTime(0)
	self.tabScroller:SetOverlap(-S(6))
	self.tabScroller:DockMargin(0, 0, 0, 0)
	ThemeHook(self)
end

function SH:ApplyTheme()
	self:SetPadding(self.tabshidden and 0 or S(8))
	self.tabScroller:SetOverlap(-S(6))
	self:InvalidateLayout()
end

-- RMH: hide the tab strip (a side navigation picks the page instead, see the F1 window). Still a full
-- DPropertySheet for code that adds tabs to it; :OnSheetAdded(sheet) is called for every new tab.
function SH:SetTabsHidden(b)
	self.tabshidden = b and true or false
	self.tabScroller:SetVisible(not self.tabshidden)
	self:ApplyTheme()
end

function SH:AddSheet(label, panel, material, nsx, nsy, tip)
	local base = baseclass.Get("DPropertySheet")
	local sheet = base.AddSheet(self, label, panel, material, nsx, nsy, tip)
	if sheet and IsValid(sheet.Tab) then
		StyleTab(sheet.Tab)
		sheet.Icon, sheet.Tip = material, tip
		if IsValid(sheet.Panel) then sheet.Panel:SetPos(0, self.tabshidden and 0 or (S(32) + S(8))) end
		if self.OnSheetAdded then
			local ok, err = pcall(self.OnSheetAdded, self, sheet)
			if not ok then ErrorNoHalt("[RMH TTT] sheet: " .. tostring(err) .. "\n") end
		end
	end
	return sheet
end

function SH:PerformLayout(w, h)
	local base = baseclass.Get("DPropertySheet")
	base.PerformLayout(self, w, h)
	local tab = self:GetActiveTab()
	if not IsValid(tab) then return end
	local pnl = tab:GetPanel()
	if not IsValid(pnl) then return end
	-- RMH: DPropertySheet hard-codes the page at y=20+padding; our tabs are taller, so place pages below them
	local top = self.tabshidden and 0 or (self.tabScroller:GetTall() + S(8))
	if not pnl.NoStretchX then pnl:SetPos(0, top) pnl:SetWide(self:GetWide()) else pnl:CenterHorizontal() end
	if not pnl.NoStretchY then
		pnl:SetPos(pnl.x, top)
		pnl:SetTall(self:GetTall() - top)
	end
end

function SH:Paint() end

vgui.Register("RMHSheet", SH, "DPropertySheet")

---------------------------------------------------------------------------
-- Small builders for settings pages
---------------------------------------------------------------------------
function C.Header(parent, text, sub)
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:DockMargin(0, S(6), 0, S(6))
	p:SetTall(S(sub and 46 or 30))
	p.Paint = function(s, w, h)
		draw.SimpleText(text, F(18, 700), 0, S(13), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if sub then draw.SimpleText(sub, F(13, 400), 0, S(34), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
		local a = T.Accent()
		surface.SetDrawColor(a.r, a.g, a.b, 90)
		surface.DrawRect(0, h - 1, w, 1)
	end
	return p
end

-- docked help text that wraps itself and grows to fit every line. It was a wrapped DLabel: its height could
-- lag behind its width, and the text, centred vertically, then spilled over the controls above and below.
local HELP = {}
function HELP:Init()
	self.text = ""
	self.fontsize = 14
	self:SetTall(S(18))
	self:SetMouseInputEnabled(false)
	ThemeHook(self)
end
function HELP:ApplyTheme() self:InvalidateLayout() end
function HELP:SetText(t) self.text = tostring(t or "") self:InvalidateLayout() end
function HELP:GetText() return self.text end
function HELP:SetTextColor(col) self.col = col end
function HELP:SetFontSize(size) self.fontsize = size self:InvalidateLayout() end
function HELP:SetFont() end -- DLabel compatibility: the theme font is used
function HELP:SetWrap() end
function HELP:SetAutoStretchVertical() end
function HELP:SetContentAlignment() end
function HELP:PerformLayout(w)
	if w <= 1 then return end
	local font = F(self.fontsize, 400)
	FitTall(self, #WrapText(self.text, font, w) * LineHeight(font) + S(2))
end
function HELP:Paint(w, h)
	local font = F(self.fontsize, 400)
	local lh = LineHeight(font)
	local col = self.col or T.Col("dim")
	for i, line in ipairs(WrapText(self.text, font, w)) do
		draw.SimpleText(line, font, 0, (i - 1) * lh, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end
vgui.Register("RMHHelpText", HELP, "Panel")

function C.Help(parent, text)
	local l = vgui.Create("RMHHelpText", parent)
	l:Dock(TOP)
	l:DockMargin(0, 0, 0, S(6))
	l:SetText(text)
	return l
end

function C.Row(parent, h)
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:SetTall(S(h or 34))
	p:DockMargin(0, 0, 0, S(6))
	return p
end

function C.Label(parent, text, size, weight, col)
	local l = vgui.Create("DLabel", parent)
	l:SetText(text)
	l:SetFont(F(size or 15, weight or 500))
	l.UpdateColours = function(s) return s:SetTextStyleColor(col and col() or T.Col("text")) end
	l:SizeToContents()
	return l
end

---------------------------------------------------------------------------
-- Themify: restyle plain Derma (DForm, DCheckBoxLabel, DNumSlider, DButton...) that other addons put into
-- RMH windows, e.g. the tabs they add to the F1 window through TTTSettingsTabs. Only colours, backgrounds
-- and default fonts change; layout and behaviour stay theirs. Safe to call again on the same panel: panels
-- that were already done are skipped, so it can be re-run to catch children created later.
---------------------------------------------------------------------------
local THEMIFY_SKIP = {DColorMixer = true, DModelPanel = true, DHTML = true, HTML = true, DFrame = true,
	DPropertySheet = true, DListView = true, DTree = true, DImage = true, DImageButton = true, DNumberScratch = true}

-- RMH controls draw themselves; containers (RMHSheet, RMHScroll, RMHFrame) still get their children checked
local RMH_LEAF = {RMHButton = true, RMHCheckbox = true, RMHSlider = true, RMHCombo = true, RMHTextEntry = true,
	RMHColorPicker = true}

local function PanelClass(p)
	local name = p.GetName and p:GetName() or ""
	if string.sub(name, 1, 3) == "RMH" then return name end
	return p.ClassName or name
end

local function Luma(c) return c.r * 0.299 + c.g * 0.587 + c.b * 0.114 end

local function ThemeLabel(l, dim)
	local col = l:GetTextColor()
	-- keep colours an addon chose on purpose (status colours etc.), but not dark text meant for a light skin
	if col and (T.IsLight() or Luma(col) >= 110) then return end
	l.m_colText = nil
	l.UpdateColours = function(s)
		-- not every label has GetWrap (Grenade Trajectories adds one without it)
		local wrap = s.GetWrap and s:GetWrap()
		return s:SetTextStyleColor((dim or wrap) and T.Col("dim") or T.Col("text"))
	end
	local font = l:GetFont()
	if font == "DermaDefault" then
		l:SetFont(F(14, 400))
	elseif font == "DermaDefaultBold" then
		l:SetFont(F(14, 700))
	else
		l:ApplySchemeSettings()
	end
end

local function CheckPaint(s, w, h)
	local on = Anim(s, "rmh_on", s:GetChecked() and 1 or 0, 16)
	local hv = Anim(s, "rmh_hv", s:IsHovered() and 1 or 0)
	local r = math.min(S(4), math.floor(h / 2))
	local off = T.Col("solid_panel")
	local target = T.IsLight() and color_black or color_white
	Box(0, 0, w, h, Mix(Mix(off, target, 0.08 * hv, 255), T.Accent(), on, 255), r)
	if on > 0.5 then
		local c = TextOn(T.Accent())
		surface.SetDrawColor(c.r, c.g, c.b, 255 * on)
		local x1, y1 = math.floor(w * 0.24), math.floor(h * 0.52)
		local x2, y2 = math.floor(w * 0.42), math.floor(h * 0.72)
		local x3, y3 = math.floor(w * 0.78), math.floor(h * 0.30)
		for i = 0, 1 do
			surface.DrawLine(x1, y1 + i, x2, y2 + i)
			surface.DrawLine(x2, y2 + i, x3, y3 + i)
		end
	end
	return true
end

local function SliderPaint(s, w, h)
	local th = S(4)
	local ty = math.floor((h - th) / 2)
	Box(S(4), ty, w - S(8), th, T.Col("solid_panel"), math.floor(th / 2))
	if IsValid(s.Knob) then
		local kx = s.Knob.x + s.Knob:GetWide() / 2
		Box(S(4), ty, math.max(th, kx - S(4)), th, T.Accent(), math.floor(th / 2))
	end
	return true
end

local function KnobPaint(s, w, h)
	local hv = Anim(s, "rmh_hv", (s:IsHovered() or s.Depressed) and 1 or 0)
	local k = math.min(w, h, S(12) + math.floor(S(3) * hv))
	Box(math.floor((w - k) / 2), math.floor((h - k) / 2), k, k, color_white, math.floor(k / 2))
	return true
end

local function FormPaint(s, w, h)
	Box(0, 0, w, h, WithAlpha(T.Col("solid_panel"), 150), T.Radius())
	return true
end

local function HeaderPaint(s, w, h)
	local a = T.Accent()
	surface.SetDrawColor(a.r, a.g, a.b, 90)
	surface.DrawRect(S(8), h - 1, w - S(16), 1)
	-- no `return true`: on a DCategoryHeader (a DButton) that also stops GMod drawing the title text, which left
	-- every section header of other addons' pages blank
end

-- the wheel over a control scrolls the page it is on, it never changes the control's value
local function PassWheel() end
local function NoWheelEdit(p)
	if IsValid(p) and p.OnMouseWheeled then p.OnMouseWheeled = PassWheel end
end
local WHEEL_PASS = {DSlider = true, DNumSlider = true, DNumberWang = true, DComboBox = true}

-- restyles one panel; returns true when its children must be left alone
local function StylePanel(p, cls)
	if WHEEL_PASS[cls] then
		NoWheelEdit(p)
		NoWheelEdit(p.Scratch) -- DNumSlider's drag area over the label (Themify skips it)
	end
	if cls == "DForm" or cls == "DCollapsibleCategory" then
		p.Paint = FormPaint
		if p.SetHeaderHeight then p:SetHeaderHeight(S(26)) end
	elseif cls == "DCategoryHeader" then
		p.Paint = HeaderPaint
		p.m_colText = nil
		p.UpdateColours = function(s) return s:SetTextStyleColor(T.Col("text")) end
		p:SetFont(F(16, 700))
		p:SetTextInset(S(10), 0)
	elseif cls == "DCheckBox" then
		p.Paint = CheckPaint
	elseif cls == "DSlider" then
		p.Paint = SliderPaint
		if IsValid(p.Knob) then p.Knob.Paint = KnobPaint p.Knob.rmh_themed = true end
	elseif cls == "DTextEntry" then
		p.placeholder = p.placeholder or ""
		p.Paint = PaintPlainEntry
		if not p.rmh_bigfont and p:GetFont() == "DermaDefault" then p:SetFont(F(14, 500)) end
	elseif cls == "DComboBox" then
		p.Paint = CO.Paint
		p.UpdateColours = CO.UpdateColours
		p.OpenMenu = CO.OpenMenu
		p.m_colText = nil
		if p:GetFont() == "DermaDefault" then p:SetFont(F(14, 500)) end
		if IsValid(p.DropButton) then
			p.DropButton.rmh_themed = true
			p.DropButton.Paint = function(s, w, h)
				local c = T.Col("dim")
				surface.SetDrawColor(c.r, c.g, c.b, 255)
				local cx, cy, sz = w / 2, h / 2, S(4)
				for i = 0, sz do surface.DrawLine(cx - sz + i, cy - sz / 2 + i, cx + sz - i, cy - sz / 2 + i) end
			end
		end
		p:ApplySchemeSettings()
		return true -- the drop button is the only child
	elseif cls == "DButton" or cls == "DBinder" then
		p.style = p.style or "normal"
		p.Paint = BTN.Paint
		p.BackgroundColor = BTN.BackgroundColor
		p.UpdateColours = BTN.UpdateColours
		p.m_colText = nil
		if p:GetFont() == "DermaDefault" then p:SetFont(F(14, 600)) else p:ApplySchemeSettings() end
	elseif cls == "DNumSlider" then
		-- the typed-number box: a readable font and room for it (it kept DermaDefault, tiny at 1080p+)
		local te = p.TextArea
		if IsValid(te) then
			te:SetWide(math.max(te:GetWide(), S(56)))
			te:SetFont(F(15, 700))
			te.rmh_bigfont = true
		end
	elseif cls == "DLabel" then
		ThemeLabel(p)
	elseif cls == "DPanelList" or cls == "DScrollPanel" or cls == "DCategoryList" then
		p.Paint = function() end
		if IsValid(p.VBar) then StyleVBar(p.VBar) end
	elseif cls == "DPanel" then
		-- only plain DPanels: one with its own Paint already has a look its addon picked
		if not rawget(p:GetTable(), "Paint") then p.Paint = function() end end
	end
end

local function Themify(p, depth)
	depth = depth or 0
	if depth > 24 or not IsValid(p) then return end
	if p.rmh_native then return end
	local cls = PanelClass(p)
	if RMH_LEAF[cls] or THEMIFY_SKIP[cls] then return end

	if not p.rmh_themed and string.sub(cls, 1, 3) ~= "RMH" then
		p.rmh_themed = true
		-- one odd panel from another addon must not stop the rest (or the whole F1 window) from opening
		local ok, stop = pcall(StylePanel, p, cls)
		if not ok then
			ErrorNoHalt("[RMH TTT] could not restyle a " .. tostring(cls) .. ": " .. tostring(stop) .. "\n")
		elseif stop then
			return
		end
	end

	for _, c in ipairs(p:GetChildren()) do Themify(c, depth + 1) end
end
C.Themify = Themify
