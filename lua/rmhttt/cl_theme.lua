-- RMH TTT - client theme: colours, scaled fonts and drawing helpers shared by every RMH UI.
-- Everything is driven by client convars so each player can customise the look:
--   rmh_ui_preset   midnight | slate | crimson | forest | paper   (base palette)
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

local cv_preset = CreateClientConVar("rmh_ui_preset", "midnight", true, false, "RMH UI colour preset")
local cv_accent = CreateClientConVar("rmh_ui_accent", "role", true, false, "RMH UI accent: 'role' or 'r g b'")
local cv_scale = CreateClientConVar("rmh_ui_scale", "1", true, false, "RMH UI size multiplier", 0.6, 1.6)
local cv_opacity = CreateClientConVar("rmh_ui_opacity", "0.88", true, false, "RMH UI panel opacity", 0.2, 1)
local cv_radius = CreateClientConVar("rmh_ui_radius", "6", true, false, "RMH UI corner radius", 0, 16)
local cv_blur = CreateClientConVar("rmh_ui_blur", "1", true, false, "Blur the world behind RMH panels", 0, 1)
local cv_font = CreateClientConVar("rmh_ui_font", "Roboto", true, false, "Font face for RMH UI")

T.Presets = {
	midnight = {bg = Color(16, 19, 26), bg2 = Color(24, 28, 38), panel = Color(32, 37, 50), line = Color(255, 255, 255, 18), text = Color(236, 240, 245), dim = Color(150, 158, 172), accent = Color(86, 156, 255)},
	slate = {bg = Color(30, 33, 38), bg2 = Color(40, 44, 51), panel = Color(50, 55, 63), line = Color(255, 255, 255, 20), text = Color(240, 240, 240), dim = Color(160, 165, 172), accent = Color(0, 188, 212)},
	crimson = {bg = Color(22, 14, 16), bg2 = Color(34, 20, 24), panel = Color(46, 27, 32), line = Color(255, 220, 220, 18), text = Color(246, 236, 236), dim = Color(176, 150, 154), accent = Color(232, 65, 80)},
	forest = {bg = Color(14, 21, 17), bg2 = Color(20, 31, 25), panel = Color(28, 42, 34), line = Color(220, 255, 230, 18), text = Color(234, 244, 236), dim = Color(146, 168, 152), accent = Color(72, 199, 116)},
	paper = {bg = Color(236, 238, 242), bg2 = Color(222, 225, 232), panel = Color(208, 212, 222), line = Color(0, 0, 0, 22), text = Color(28, 32, 40), dim = Color(96, 104, 118), accent = Color(52, 110, 235)},
}
T.PresetOrder = {"midnight", "slate", "crimson", "forest", "paper"}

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
	local p = T.Presets[cv_preset:GetString()] or T.Presets.midnight
	local a = cv_opacity:GetFloat()
	cache.bg = ColorAlpha(p.bg, 255 * a)
	cache.bg2 = ColorAlpha(p.bg2, 255 * math.min(1, a + 0.06))
	cache.panel = ColorAlpha(p.panel, 255 * math.min(1, a + 0.1))
	cache.solid_bg, cache.solid_bg2, cache.solid_panel = p.bg, p.bg2, p.panel
	cache.line, cache.text, cache.dim = p.line, p.text, p.dim
	cache.preset_accent = p.accent
	cache.custom_accent = ParseColor(cv_accent:GetString())
	cache.radius = cv_radius:GetInt()
	cache.blur = cv_blur:GetBool()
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

-- blur the screen region behind a rectangle (screen coordinates)
function UI.BlurRect(x, y, w, h, amount)
	if not T.Blur() then return end
	surface.SetDrawColor(255, 255, 255)
	render.SetScissorRect(x, y, x + w, y + h, true)
	for i = 1, 3 do
		surface.SetMaterial(BlurMat((i / 3) * (amount or 4)))
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
	end
	render.SetScissorRect(0, 0, 0, 0, false)
end

-- blur behind a vgui panel (call from Paint)
function UI.BlurPanel(pnl, amount)
	if not T.Blur() then return end
	local x, y = pnl:LocalToScreen(0, 0)
	local w, h = pnl:GetSize()
	surface.SetDrawColor(255, 255, 255)
	for i = 1, 3 do
		surface.SetMaterial(BlurMat((i / 3) * (amount or 5)))
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect(-x, -y, ScrW(), ScrH())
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
	if opts.blur ~= false then UI.BlurRect(x, y, w, h) end
	UI.Box(x, y, w, h, opts.color or T.Col("bg"))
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

function UI.ReadableOn(col)
	return (col.r * 0.299 + col.g * 0.587 + col.b * 0.114) > 160 and Color(20, 20, 24) or Color(255, 255, 255)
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
