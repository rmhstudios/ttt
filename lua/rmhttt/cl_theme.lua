-- RMH TTT - client theme: colours, scaled fonts and drawing helpers shared by every RMH UI.
-- Everything is driven by client convars so each player can customise the look:
--   rmh_ui_preset   glass | midnight | slate | crimson | forest | paper   (base palette; glass is frosted glass)
--   rmh_ui_accent   "role" (follow your role colour) | "r g b"
--   rmh_ui_scale    0.6 - 1.6   (multiplies all sizes, on top of resolution scaling)
--   rmh_ui_opacity  0.2 - 1     (panel background opacity)
--   rmh_ui_radius   0 - 16      (corner rounding in px at 1080p)
--   rmh_ui_blur     0/1         (blur the world behind panels)
--   rmh_ui_font     font face used for every RMH font

RMHTTT = RMHTTT or {}
local R = RMHTTT
local T = R.Theme or {}
R.Theme = T

local cv_preset = CreateClientConVar("rmh_ui_preset", "glass", true, false, "RMH UI colour preset")
local cv_accent = CreateClientConVar("rmh_ui_accent", "role", true, false, "RMH UI accent: 'role' or 'r g b'")
local cv_scale = CreateClientConVar("rmh_ui_scale", "1", true, false, "RMH UI size multiplier", 0.6, 1.6)
local cv_opacity = CreateClientConVar("rmh_ui_opacity", "0.88", true, false, "RMH UI panel opacity", 0.2, 1)
local cv_radius = CreateClientConVar("rmh_ui_radius", "6", true, false, "RMH UI corner radius", 0, 16)
local cv_blur = CreateClientConVar("rmh_ui_blur", "1", true, false, "Blur the world behind RMH panels", 0, 1)
local cv_font = CreateClientConVar("rmh_ui_font", "Roboto", true, false, "Font face for RMH UI")

-- glass: frosted glass. bg is a dark tint over the blurred world; bg2/panel are white veils laid on top of it.
-- glass.bg/bg2/panel are alphas at the default 0.88 opacity (scaled with rmh_ui_opacity), radius_mul makes
-- the corner-radius setting rounder, and panels get a light hairline border.
T.Presets = {
	glass = {bg = Color(28, 36, 50), bg2 = Color(255, 255, 255), panel = Color(255, 255, 255), line = Color(255, 255, 255, 70), text = Color(255, 255, 255), dim = Color(214, 222, 234), accent = Color(255, 90, 95),
		solid = {bg = Color(30, 37, 50), bg2 = Color(44, 52, 66), panel = Color(58, 66, 82)}, glass = {bg = 0.6, bg2 = 0.1, panel = 0.14}, radius_mul = 2.5},
	midnight = {bg = Color(16, 19, 26), bg2 = Color(24, 28, 38), panel = Color(32, 37, 50), line = Color(255, 255, 255, 18), text = Color(236, 240, 245), dim = Color(150, 158, 172), accent = Color(86, 156, 255)},
	slate = {bg = Color(30, 33, 38), bg2 = Color(40, 44, 51), panel = Color(50, 55, 63), line = Color(255, 255, 255, 20), text = Color(240, 240, 240), dim = Color(160, 165, 172), accent = Color(0, 188, 212)},
	crimson = {bg = Color(22, 14, 16), bg2 = Color(34, 20, 24), panel = Color(46, 27, 32), line = Color(255, 220, 220, 18), text = Color(246, 236, 236), dim = Color(176, 150, 154), accent = Color(232, 65, 80)},
	forest = {bg = Color(14, 21, 17), bg2 = Color(20, 31, 25), panel = Color(28, 42, 34), line = Color(220, 255, 230, 18), text = Color(234, 244, 236), dim = Color(146, 168, 152), accent = Color(72, 199, 116)},
	paper = {bg = Color(236, 238, 242), bg2 = Color(222, 225, 232), panel = Color(208, 212, 222), line = Color(0, 0, 0, 22), text = Color(28, 32, 40), dim = Color(96, 104, 118), accent = Color(52, 110, 235)},
}
T.PresetOrder = {"glass", "midnight", "slate", "crimson", "forest", "paper"}

-- RMH TTT used to default to midnight. Move players still on it to glass, once; they can pick midnight again.
if not file.Exists("rmhttt/ui_glass_default.txt", "DATA") then
	if cv_preset:GetString() == "midnight" then RunConsoleCommand("rmh_ui_preset", "glass") end
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write("rmhttt/ui_glass_default.txt", "1")
end

-- semantic colours shared by all presets
T.Good = Color(46, 204, 113)
T.Bad = Color(231, 76, 60)
T.Warn = Color(241, 196, 15)
T.Shadow = Color(0, 0, 0, 160)

local cache = {}

local function ParseColor(s)
	local r, g, b = string.match(s or "", "^%s*(%d+)%s+(%d+)%s+(%d+)")
	if not r then return nil end
	return Color(math.Clamp(tonumber(r), 0, 255), math.Clamp(tonumber(g), 0, 255), math.Clamp(tonumber(b), 0, 255))
end

function T.Rebuild()
	local p = T.Presets[cv_preset:GetString()] or T.Presets.glass
	local a = cv_opacity:GetFloat()
	local g = p.glass
	if g then
		local k = a / 0.88
		cache.bg = ColorAlpha(p.bg, math.Clamp(255 * g.bg * k, 20, 255))
		cache.bg2 = ColorAlpha(p.bg2, math.Clamp(255 * g.bg2 * k, 8, 255))
		cache.panel = ColorAlpha(p.panel, math.Clamp(255 * g.panel * k, 10, 255))
	else
		cache.bg = ColorAlpha(p.bg, 255 * a)
		cache.bg2 = ColorAlpha(p.bg2, 255 * math.min(1, a + 0.06))
		cache.panel = ColorAlpha(p.panel, 255 * math.min(1, a + 0.1))
	end
	local solid = p.solid or p
	cache.solid_bg, cache.solid_bg2, cache.solid_panel = solid.bg, solid.bg2, solid.panel
	cache.line, cache.text, cache.dim = p.line, p.text, p.dim
	cache.preset_accent = p.accent
	cache.custom_accent = ParseColor(cv_accent:GetString())
	cache.radius = math.min(24, math.Round(cv_radius:GetInt() * (p.radius_mul or 1)))
	cache.blur = cv_blur:GetBool()
	cache.glass = g ~= nil
	cache.light = (p.bg.r + p.bg.g + p.bg.b) > 380
	T.Generation = (T.Generation or 0) + 1
	hook.Run("RMHTTT_ThemeChanged")
end

for _, cv in ipairs({"rmh_ui_preset", "rmh_ui_accent", "rmh_ui_opacity", "rmh_ui_radius", "rmh_ui_blur"}) do
	cvars.AddChangeCallback(cv, function() T.Rebuild() end, "RMHTheme")
end
T.Rebuild()

-- colour by key: bg, bg2, panel, line, text, dim, accent (+ solid_bg/solid_bg2/solid_panel)
function T.Col(key)
	if key == "accent" then return T.Accent() end
	return cache[key] or color_white
end

function T.IsLight() return cache.light end

-- frosted glass preset: panels are see-through veils with a hairline border
function T.Glass() return cache.glass end

-- accent follows the local player's role colour during a round unless the player picked a fixed colour
function T.Accent()
	if cache.custom_accent then return cache.custom_accent end
	local lp = LocalPlayer()
	if IsValid(lp) and lp.GetRole and GAMEMODE and GAMEMODE.round_state == ROUND_ACTIVE and lp:Alive() and lp:IsTerror() then
		return R.RoleColor(lp:GetRole())
	end
	return cache.preset_accent or Color(86, 156, 255)
end

function T.Radius() return math.max(0, math.Round(cache.radius * T.Scale())) end
function T.Blur() return cache.blur end

-- overall scale = resolution (1080p reference) x user multiplier
function T.Scale()
	return (ScrH() / 1080) * cv_scale:GetFloat()
end

function T.S(px) return math.Round(px * T.Scale()) end

---------------------------------------------------------------------------
-- Fonts: created lazily per (size, weight) and recreated when scale/face/resolution changes.
-- Names include a generation number because GMod cannot resize an existing font.
---------------------------------------------------------------------------
local fonts = {}
local font_gen = 0
local font_key

local function FontKey() return cv_font:GetString() .. "|" .. cv_scale:GetFloat() .. "|" .. ScrH() end

function T.Font(size, weight, extra)
	local key = FontKey()
	if key ~= font_key then
		font_key = key
		font_gen = font_gen + 1
		fonts = {}
	end
	weight = weight or 500
	local id = size .. "_" .. weight .. (extra or "")
	local name = fonts[id]
	if name then return name end
	name = "RMHUI_" .. font_gen .. "_" .. id
	surface.CreateFont(name, {
		font = cv_font:GetString(),
		size = math.max(8, T.S(size)),
		weight = weight,
		antialias = true,
		extended = true,
		italic = extra == "i",
	})
	fonts[id] = name
	return name
end

---------------------------------------------------------------------------
-- Drawing helpers
---------------------------------------------------------------------------
local UI = R.UI or {}
R.UI = UI

local blur_mat = Material("pp/blurscreen")

-- RMH (performance): the blur used to set $blur and Recompute() the shared pp/blurscreen material three times per
-- call, every frame, for every blurred HUD box. One material per blur strength is made once instead (the same
-- shader and settings as pp/blurscreen), so drawing only picks the right one.
local blurMats = {}
local function BlurMat(v)
	v = math.Round(v, 3)
	local m = blurMats[v]
	if not m then
		m = CreateMaterial("rmh_blur_" .. string.gsub(tostring(v), "%.", "_"), "GMODScreenspace", {
			["$basetexture"] = "_rt_FullFrameFB", ["$texturealpha"] = "0", ["$vertexalpha"] = "0", ["$blur"] = tostring(v)})
		blurMats[v] = m
	end
	return m
end

---------------------------------------------------------------------------
-- Rounded-rectangle polygon (clockwise, convex) for surface.DrawPoly, stencil masks and outlines.
-- Vertex tables are reused per vertex count, so building one every frame allocates nothing.
---------------------------------------------------------------------------
local polys = {}
local CORNERS = {
	{1, 1, math.pi}, -- top left: left -> up
	{-1, 1, math.pi * 1.5}, -- top right: up -> right
	{-1, -1, 0}, -- bottom right: right -> down
	{1, -1, math.pi * 0.5}, -- bottom left: down -> left
}

function UI.RoundedPoly(x, y, w, h, r)
	r = math.max(0, math.min(r, math.floor(w / 2), math.floor(h / 2)))
	local seg = r > 0 and math.Clamp(math.ceil(r / 3), 2, 8) or 0
	local count = 4 * (seg + 1)
	local poly = polys[count]
	if not poly then
		poly = {}
		for i = 1, count do poly[i] = {x = 0, y = 0} end
		polys[count] = poly
	end
	local n = 0
	for c = 1, 4 do
		local cd = CORNERS[c]
		local cx = cd[1] == 1 and x + r or x + w - r
		local cy = cd[2] == 1 and y + r or y + h - r
		for i = 0, seg do
			local ang = cd[3] + (seg > 0 and (i / seg) or 0) * (math.pi / 2)
			n = n + 1
			local v = poly[n]
			v.x = cx + math.cos(ang) * r
			v.y = cy + math.sin(ang) * r
		end
	end
	return poly, count
end

-- filled rounded rectangle as one polygon (no seams, so translucent colours stay even)
function UI.RoundedFill(x, y, w, h, r, col)
	local poly = UI.RoundedPoly(x, y, w, h, r)
	draw.NoTexture()
	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	surface.DrawPoly(poly)
end

-- 1px outline of a rounded rectangle
function UI.RoundedOutline(x, y, w, h, r, col)
	if r <= 0 then
		surface.SetDrawColor(col.r, col.g, col.b, col.a)
		surface.DrawOutlinedRect(x, y, w, h, 1)
		return
	end
	-- inset by half a pixel's worth so the line sits on the box's edge, not outside it
	local poly, count = UI.RoundedPoly(x, y, w - 1, h - 1, r)
	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	local prev = poly[count]
	for i = 1, count do
		local v = poly[i]
		surface.DrawLine(prev.x, prev.y, v.x, v.y)
		prev = v
	end
end

-- limit the next draws to a rounded rectangle (stencil); always pair with UI.MaskEnd()
local function MaskBegin(x, y, w, h, r)
	render.ClearStencil()
	render.SetStencilEnable(true)
	render.SetStencilWriteMask(255)
	render.SetStencilTestMask(255)
	render.SetStencilReferenceValue(1)
	render.SetStencilCompareFunction(STENCIL_ALWAYS)
	render.SetStencilPassOperation(STENCIL_REPLACE)
	render.SetStencilFailOperation(STENCIL_KEEP)
	render.SetStencilZFailOperation(STENCIL_KEEP)
	render.OverrideColorWriteEnable(true, false)
	UI.RoundedFill(x, y, w, h, r, color_white)
	render.OverrideColorWriteEnable(false, false)
	render.SetStencilCompareFunction(STENCIL_EQUAL)
	render.SetStencilPassOperation(STENCIL_KEEP)
end

local function MaskEnd()
	render.SetStencilEnable(false)
end
UI.MaskBegin, UI.MaskEnd = MaskBegin, MaskEnd

-- blur the screen region behind a rectangle (screen coordinates). With a radius the blur is clipped to the
-- rounded shape, so it doesn't show square corners around a rounded panel.
function UI.BlurRect(x, y, w, h, amount, r)
	if not T.Blur() then return end
	r = r or 0
	if r > 0 then MaskBegin(x, y, w, h, r) else render.SetScissorRect(x, y, x + w, y + h, true) end
	surface.SetDrawColor(255, 255, 255)
	for i = 1, 3 do
		surface.SetMaterial(BlurMat((i / 3) * (amount or 4)))
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
	end
	if r > 0 then MaskEnd() else render.SetScissorRect(0, 0, 0, 0, false) end
end

-- blur behind a vgui panel (call from Paint); r clips it to the panel's rounded corners
function UI.BlurPanel(pnl, amount, r)
	if not T.Blur() then return end
	local x, y = pnl:LocalToScreen(0, 0)
	local w, h = pnl:GetSize()
	r = r or 0
	if r > 0 then MaskBegin(0, 0, w, h, r) end
	surface.SetDrawColor(255, 255, 255)
	for i = 1, 3 do
		surface.SetMaterial(BlurMat((i / 3) * (amount or 5)))
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(-x, -y, ScrW(), ScrH())
	end
	if r > 0 then MaskEnd() end
end

-- a HUD panel in the current theme (screen space): blur, background and, for glass, a hairline border
function UI.Glass(x, y, w, h, col, r, blur)
	r = r or T.Radius()
	if blur ~= false then UI.BlurRect(x, y, w, h, blur or 3, r) end
	UI.Box(x, y, w, h, col or T.Col("bg"), r)
	if cache.glass then UI.RoundedOutline(x, y, w, h, r, cache.line) end
end

---------------------------------------------------------------------------
-- Rings (health ring of the glass HUD): quads around a circle, clockwise from 12 o'clock. The quads of a
-- ring are built once per position/size; drawing a fraction draws whole quads plus one partial quad.
---------------------------------------------------------------------------
local rings = {}
local partial = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

local function RingQuads(id, cx, cy, r, th)
	local q = rings[id]
	if q and q.cx == cx and q.cy == cy and q.r == r and q.th == th then return q end
	q = {cx = cx, cy = cy, r = r, th = th}
	local segs = math.Clamp(math.floor(r * 0.9), 24, 96)
	local ri = r - th
	for i = 1, segs do
		local a0 = (i - 1) / segs * math.pi * 2 - math.pi / 2
		local a1 = i / segs * math.pi * 2 - math.pi / 2
		local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
		q[i] = {
			{x = cx + c0 * r, y = cy + s0 * r},
			{x = cx + c1 * r, y = cy + s1 * r},
			{x = cx + c1 * ri, y = cy + s1 * ri},
			{x = cx + c0 * ri, y = cy + s0 * ri},
		}
	end
	q.n = segs
	rings[id] = q
	return q
end

-- draws the part of a ring from fraction f0 to f1 (0..1, clockwise from the top)
function UI.Ring(id, cx, cy, r, th, f0, f1, col)
	f0, f1 = math.Clamp(f0 or 0, 0, 1), math.Clamp(f1 or 1, 0, 1)
	if f1 <= f0 then return end
	local q = RingQuads(id, cx, cy, r, th)
	local n = q.n
	draw.NoTexture()
	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	local i0, i1 = math.floor(f0 * n) + 1, math.ceil(f1 * n)
	local ri = r - th
	for i = i0, i1 do
		local s, e = (i - 1) / n, i / n
		if s >= f0 and e <= f1 then
			surface.DrawPoly(q[i])
		else
			-- partial quad at either end
			local a0 = math.max(s, f0) * math.pi * 2 - math.pi / 2
			local a1 = math.min(e, f1) * math.pi * 2 - math.pi / 2
			local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
			partial[1].x, partial[1].y = cx + c0 * r, cy + s0 * r
			partial[2].x, partial[2].y = cx + c1 * r, cy + s1 * r
			partial[3].x, partial[3].y = cx + c1 * ri, cy + s1 * ri
			partial[4].x, partial[4].y = cx + c0 * ri, cy + s0 * ri
			surface.DrawPoly(partial)
		end
	end
end

function UI.Box(x, y, w, h, col, radius)
	radius = radius or T.Radius()
	if radius > 0 then
		draw.RoundedBox(radius, x, y, w, h, col)
	else
		surface.SetDrawColor(col.r, col.g, col.b, col.a)
		surface.DrawRect(x, y, w, h)
	end
end

-- standard themed HUD panel (screen space): optional blur, background, hairline border
function UI.Panel(x, y, w, h, opts)
	opts = opts or {}
	local blur
	if opts.blur == false then blur = false end
	UI.Glass(x, y, w, h, opts.color or T.Col("bg"), T.Radius(), blur)
	if opts.accent then
		local r = T.Radius()
		local c = opts.accent == true and T.Accent() or opts.accent
		UI.Box(x, y, math.max(T.S(4), r), h, c, r > 0 and r or 0)
	end
end

function UI.Text(text, font, x, y, col, ax, ay, shadow)
	if shadow ~= false then
		draw.SimpleText(text, font, x + 1, y + 1, T.Shadow, ax, ay)
	end
	return draw.SimpleText(text, font, x, y, col or T.Col("text"), ax, ay)
end

-- progress bar with optional left/right labels
function UI.Bar(x, y, w, h, frac, col, opts)
	opts = opts or {}
	local r = math.min(T.Radius(), math.floor(h / 2))
	UI.Box(x, y, w, h, opts.bg or ColorAlpha(col, 45), r)
	frac = math.Clamp(frac or 0, 0, 1)
	if frac > 0 then
		UI.Box(x, y, math.max(r * 2, w * frac), h, col, r)
	end
	local font = opts.font or T.Font(math.max(12, math.floor(h / T.Scale() * 0.72)), 700)
	if opts.left then UI.Text(opts.left, font, x + T.S(8), y + h / 2, opts.textcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
	if opts.right then UI.Text(opts.right, font, x + w - T.S(8), y + h / 2, opts.textcol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
end

-- text width/height for a font
function UI.TextSize(text, font)
	surface.SetFont(font)
	return surface.GetTextSize(text)
end

-- smooth value helper: UI.Lerp("key", target, speed) remembers the previous value per key
local lerps = {}
function UI.Lerp(key, target, speed)
	local cur = lerps[key]
	if not cur then lerps[key] = target return target end
	cur = Lerp(math.min(1, FrameTime() * (speed or 10)), cur, target)
	lerps[key] = cur
	return cur
end

-- colour helpers
function UI.Mix(a, b, t)
	return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b), Lerp(t, a.a or 255, b.a or 255))
end

-- true when dark text reads better than white on this colour: compares the WCAG contrast ratio of both
-- (a plain brightness cut-off put white text on mid greens, reds and yellows). Cached per RGB.
local darkbest = {}
local function Lin(c)
	c = c / 255
	return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end
function T.DarkTextOn(col)
	local key = math.floor(col.r) * 65536 + math.floor(col.g) * 256 + math.floor(col.b)
	local v = darkbest[key]
	if v ~= nil then return v end
	local L = 0.2126 * Lin(col.r) + 0.7152 * Lin(col.g) + 0.0722 * Lin(col.b)
	-- dark text (~0.008 luminance) vs white: contrast (L + 0.05) / 0.058 against 1.05 / (L + 0.05)
	v = (L + 0.05) / 0.058 > 1.05 / (L + 0.05)
	darkbest[key] = v
	return v
end

local ui_dark, ui_light = Color(20, 20, 24), Color(255, 255, 255)
function UI.ReadableOn(col)
	return T.DarkTextOn(col) and ui_dark or ui_light
end

hook.Add("OnScreenSizeChanged", "RMHTheme", function() T.Rebuild() end)

---------------------------------------------------------------------------
-- Settings page registry, used by the RMH menu (cl_menu.lua).
--   RMHTTT.Settings.Register(id, {title = "...", icon = "icon16/x.png", order = 10,
--       admin = false, build = function(parent) ... end})
-- build() receives an empty docked panel to fill. Admin pages are only listed for players
-- with RMHTTT.Configure; change server convars with RMHTTT.SetServerCVar(name, value).
---------------------------------------------------------------------------
R.Settings = R.Settings or {pages = {}}

function R.Settings.Register(id, page)
	page.id = id
	page.order = page.order or 100
	R.Settings.pages[id] = page
end

function R.Settings.Sorted()
	local list = {}
	for _, p in pairs(R.Settings.pages) do list[#list + 1] = p end
	table.sort(list, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.title < b.title
	end)
	return list
end
