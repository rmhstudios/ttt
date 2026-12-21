-- RMH TTT - shared helpers for the "rmh" Town of Terror skin (lua/terrortown/skins/rmh/*) and RMH menus.
-- Everything here is allocation-free on the hot path: fonts, colours and materials are cached and only
-- rebuilt when the theme changes (RMHTTT_ThemeChanged) or the resolution changes.
--
--   local SK = RMHTTT.Skin
--   SK.F(size, weight)          cached RMH font name (rebuilt on scale/font/resolution change)
--   SK.C(key)                   theme colour (same keys as RMHTTT.Theme.Col)
--   SK.A(key, alpha)            cached alpha variant of a theme colour, e.g. SK.A("text", 120)
--   SK.Alpha(col, a)            cached alpha variant of any (persistent) Color object
--   SK.Mat(path)                cached Material(), nil if missing/error
--   SK.RoleCol(role)            role colour, never allocates
--   SK.Lang(key, fallback)      safe translation lookup
--   SK.SimpleTime(sec)          "mm:ss", cached per second
--   SK.Placeholder(x,y,w,h,txt) generated icon (initials on a tinted tile)
--   SK.Layout                   shared screen layout of rmh HUD elements (hud_top, hud_left, hud_w)

RMHTTT = RMHTTT or {}
local R = RMHTTT
local SK = R.Skin or {}
R.Skin = SK

local T = R.Theme

-- RMH: cl_theme only rebuilds on preset/accent/opacity/radius/blur. Scale and font face also change every
-- size, so rebuild (and fire RMHTTT_ThemeChanged) for those too, otherwise cached layouts go stale.
for _, cv in ipairs({"rmh_ui_scale", "rmh_ui_font"}) do
	cvars.AddChangeCallback(cv, function() if R.Theme and R.Theme.Rebuild then R.Theme.Rebuild() end end, "RMHThemeUI")
end

---------------------------------------------------------------------------
-- Fonts
---------------------------------------------------------------------------
local fontcache = {}
SK.Gen = 0

local function Invalidate()
	fontcache = {}
	SK.alphacache = {}
	SK.Gen = SK.Gen + 1
end
SK.alphacache = {}
hook.Add("RMHTTT_ThemeChanged", "RMHSkinCache", Invalidate)
hook.Add("OnScreenSizeChanged", "RMHSkinCache", Invalidate)

function SK.F(size, weight)
	weight = weight or 500
	local row = fontcache[weight]
	if not row then row = {} fontcache[weight] = row end
	local f = row[size]
	if f then return f end
	f = R.Theme.Font(size, weight)
	row[size] = f
	return f
end

---------------------------------------------------------------------------
-- Colours
---------------------------------------------------------------------------
function SK.C(key) return R.Theme.Col(key) end

-- alpha variants keyed by the source colour object; cleared on theme change
function SK.Alpha(col, a)
	a = math.floor(a)
	local byCol = SK.alphacache[col]
	if not byCol then byCol = {} SK.alphacache[col] = byCol end
	local c = byCol[a]
	if c then return c end
	c = Color(col.r, col.g, col.b, a)
	byCol[a] = c
	return c
end

-- With the glass preset bg/bg2/panel are see-through veils (panel is white): an alpha written for the solid
-- presets (e.g. SK.A("panel", 150)) would paint a nearly opaque white box under white text, so for those keys
-- the alpha is scaled by how see-through the veil is.
local VEIL = {bg = true, bg2 = true, panel = true}
function SK.A(key, a)
	local col = R.Theme.Col(key)
	if VEIL[key] and R.Theme.Glass() then a = a * col.a / 255 end
	return SK.Alpha(col, a)
end

-- reusable scratch colour for one-off draws (never store it)
local scratch = Color(0, 0, 0, 0)
function SK.Scratch(r, g, b, a)
	scratch.r, scratch.g, scratch.b, scratch.a = r, g, b, a or 255
	return scratch
end

-- mixes two colours into a scratch colour (no allocation)
local mixc = Color(0, 0, 0, 0)
function SK.Mix(a, b, t)
	mixc.r = a.r + (b.r - a.r) * t
	mixc.g = a.g + (b.g - a.g) * t
	mixc.b = a.b + (b.b - a.b) * t
	mixc.a = (a.a or 255) + ((b.a or 255) - (a.a or 255)) * t
	return mixc
end

local grey = Color(150, 150, 150)
local vanilla = {[0] = Color(46, 204, 113), [1] = Color(231, 76, 60), [2] = Color(52, 152, 219)}
function SK.RoleCol(role)
	if role == nil then return grey end
	local data = TOT_ROLES and TOT_ROLES[role]
	if data and data.color then return data.color end
	return vanilla[role] or grey
end

function SK.RoleName(role)
	if R.RoleName then return R.RoleName(role) end
	return "Unknown"
end

-- readable text colour on top of a background colour (cached black/white)
local dark_text, light_text = Color(20, 22, 28), Color(255, 255, 255)
function SK.TextOn(col)
	return T.DarkTextOn(col) and dark_text or light_text
end

---------------------------------------------------------------------------
-- Materials
---------------------------------------------------------------------------
local matcache = {}
local MISSING = false

function SK.Mat(path, params)
	if not isstring(path) or path == "" then return nil end
	local m = matcache[path]
	if m ~= nil then return m or nil end
	local ok, mat = pcall(Material, path, params or (string.EndsWith(string.lower(path), ".png") and "smooth mips" or nil))
	if ok and mat and not mat:IsError() then
		matcache[path] = mat
		return mat
	end
	matcache[path] = MISSING
	return nil
end

---------------------------------------------------------------------------
-- Language
---------------------------------------------------------------------------
function SK.Lang(key, fallback)
	if not key then return fallback or "" end
	if LANG and LANG.GetRawTranslation then
		local s = LANG.GetRawTranslation(key)
		if s then return s end
	end
	return fallback or key
end

-- translate a value that may or may not be a language key (vanilla SafeTranslate)
function SK.Try(s)
	if not isstring(s) then return tostring(s or "") end
	if LANG and LANG.TryTranslation then return LANG.TryTranslation(s) end
	return s
end

function SK.PT(key, params, fallback)
	if LANG and LANG.GetParamTranslation and LANG.GetRawTranslation and LANG.GetRawTranslation(key) then
		return LANG.GetParamTranslation(key, params)
	end
	return fallback or key
end

---------------------------------------------------------------------------
-- Cached time text (one string per whole second instead of one per frame)
---------------------------------------------------------------------------
local timecache = {}
local timecount = 0
function SK.SimpleTime(sec)
	sec = math.max(0, math.floor(sec))
	local s = timecache[sec]
	if s then return s end
	if timecount > 4000 then timecache = {} timecount = 0 end
	s = string.format("%02i:%02i", math.floor(sec / 60), sec % 60)
	timecache[sec] = s
	timecount = timecount + 1
	return s
end

local numcache = {}
function SK.Num(n)
	n = math.floor(n or 0)
	local s = numcache[n]
	if s then return s end
	s = tostring(n)
	if n > -2000 and n < 20000 then numcache[n] = s end
	return s
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
function SK.Box(x, y, w, h, col, r)
	r = r or T.Radius()
	if r > 0 and w >= 2 * r and h >= 2 * r then -- >= so a pill (r = h / 2) stays round
		draw.RoundedBox(r, x, y, w, h, col)
	elseif w > 0 and h > 0 then
		surface.SetDrawColor(col.r, col.g, col.b, col.a)
		surface.DrawRect(x, y, w, h)
	end
end

function SK.BoxEx(x, y, w, h, col, r, tl, tr, bl, br)
	r = r or T.Radius()
	if r > 0 and w >= 2 * r and h >= 2 * r then
		draw.RoundedBoxEx(r, x, y, w, h, col, tl, tr, bl, br)
	elseif w > 0 and h > 0 then
		surface.SetDrawColor(col.r, col.g, col.b, col.a)
		surface.DrawRect(x, y, w, h)
	end
end

-- draws fn() clipped to the rounded box (x, y, w, h, r): for stripes and bars along a rounded panel's edge, which
-- would otherwise poke out past its corners. Works in screen space and in a panel's Paint.
function SK.Clip(x, y, w, h, r, fn)
	r = r or T.Radius()
	if r <= 0 or not (R.UI and R.UI.MaskBegin) then return fn() end
	R.UI.MaskBegin(x, y, w, h, r)
	fn()
	R.UI.MaskEnd()
end

-- themed HUD panel (screen space): blur clipped to the rounded shape, background and, with the glass preset,
-- a hairline border. blur: nil = default strength, false = none, number = strength.
function SK.Panel(x, y, w, h, col, r, blur)
	r = r or T.Radius()
	col = col or T.Col("bg")
	if R.UI and R.UI.Glass then return R.UI.Glass(x, y, w, h, col, r, blur) end
	SK.Box(x, y, w, h, col, r)
end

-- outline that follows the theme's rounded corners (th = thickness in px, drawn inwards)
function SK.ROutline(x, y, w, h, col, r, th)
	r = r or T.Radius()
	th = th or 1
	if r <= 0 or not (R.UI and R.UI.RoundedOutline) then return SK.Outline(x, y, w, h, col, th) end
	for i = 0, th - 1 do
		R.UI.RoundedOutline(x + i, y + i, w - i * 2, h - i * 2, math.max(0, r - i), col)
	end
end

function SK.Outline(x, y, w, h, col, th)
	surface.SetDrawColor(col.r, col.g, col.b, col.a)
	surface.DrawOutlinedRect(x, y, w, h, th or 1)
end

local shadow = Color(0, 0, 0, 170)
function SK.Text(text, font, x, y, col, ax, ay, noshadow)
	if not noshadow then
		shadow.a = math.min(170, (col.a or 255) * 0.66)
		draw.SimpleText(text, font, x + 1, y + 1, shadow, ax, ay)
	end
	return draw.SimpleText(text, font, x, y, col, ax, ay)
end

function SK.TextSize(text, font)
	surface.SetFont(font)
	return surface.GetTextSize(text)
end

-- fits text into a width, adding "..." (result cached per text/font/width)
local fitcache = {}
local fitcount = 0
function SK.Fit(text, font, maxw)
	text = tostring(text or "")
	local key = text .. "\1" .. font .. "\1" .. maxw
	local c = fitcache[key]
	if c then return c end
	surface.SetFont(font)
	local w = surface.GetTextSize(text)
	local out = text
	if w > maxw then
		local len = #text
		while len > 1 do
			len = len - 1
			out = string.sub(text, 1, len) .. "..."
			if surface.GetTextSize(out) <= maxw then break end
		end
	end
	if fitcount > 3000 then fitcache = {} fitcount = 0 end
	fitcache[key] = out
	fitcount = fitcount + 1
	return out
end

-- horizontal progress bar (theme radius, optional background colour)
function SK.Bar(x, y, w, h, frac, col, bg)
	local r = math.min(T.Radius(), math.floor(h / 2))
	SK.Box(x, y, w, h, bg or SK.Alpha(col, 50), r)
	frac = math.Clamp(frac or 0, 0, 1)
	if frac > 0 then
		local fw = math.max(math.min(w, r * 2), math.floor(w * frac))
		SK.Box(x, y, fw, h, col, r)
	end
end

-- deterministic tint from a string (placeholder icons)
local tintcache = {}
function SK.Tint(seed)
	seed = tostring(seed or "?")
	local c = tintcache[seed]
	if c then return c end
	local hsh = 0
	for i = 1, #seed do hsh = (hsh * 31 + string.byte(seed, i)) % 360 end
	c = HSVToColor(hsh, 0.45, 0.62)
	c = Color(c.r, c.g, c.b, 255) -- HSVToColor's result has no Color metatable in older builds
	tintcache[seed] = c
	return c
end

local initialcache = {}
function SK.Initials(name)
	name = tostring(name or "?")
	local c = initialcache[name]
	if c then return c end
	local words = {}
	for w in string.gmatch(name, "[%w]+") do words[#words + 1] = w end
	if #words >= 2 then
		c = string.upper(string.sub(words[1], 1, 1) .. string.sub(words[2], 1, 1))
	elseif #words == 1 then
		c = string.upper(string.sub(words[1], 1, 2))
	else
		c = "?"
	end
	initialcache[name] = c
	return c
end

function SK.Placeholder(x, y, w, h, name, seed)
	local col = SK.Tint(seed or name)
	SK.Box(x, y, w, h, col, math.min(T.Radius(), math.floor(w / 4)))
	local size = math.max(10, math.floor(h / T.Scale() * 0.38))
	draw.SimpleText(SK.Initials(name), SK.F(size, 800), x + w / 2, y + h / 2, SK.TextOn(col), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

---------------------------------------------------------------------------
-- Layout shared between rmh HUD elements (updated by the HUD every frame it draws)
---------------------------------------------------------------------------
SK.Layout = SK.Layout or {hud_top = nil, hud_left = 0, hud_w = 0, hud_frame = -1}

function SK.HudTop()
	local L = SK.Layout
	if L.hud_top and L.hud_frame >= FrameNumber() - 2 then return L.hud_top end
	return ScrH() - T.S(150)
end

---------------------------------------------------------------------------
-- Health helpers (vanilla util.HealthToString returns language keys)
---------------------------------------------------------------------------
function SK.HealthStatus(hp, max)
	if util.HealthToString then
		local key, col = util.HealthToString(hp, max)
		return SK.Lang(key, key), col
	end
	return tostring(hp), color_white
end

function SK.KarmaStatus(karma)
	if util.KarmaToString then
		local key, col = util.KarmaToString(karma)
		return SK.Lang(key, key), col
	end
	return tostring(math.Round(karma or 0)), color_white
end

---------------------------------------------------------------------------
-- Which role the local player may legitimately see for another player. The server only networks roles a
-- player is allowed to know (team mates, detectives, confirmed bodies), so a non-innocent client-side role
-- is "known". Innocent is only shown when it is certain (confirmed body or the local player themself).
---------------------------------------------------------------------------
function SK.KnownRole(ply)
	if not IsValid(ply) or not ply.GetRole then return nil end
	local role = ply:GetRole()
	if ply == LocalPlayer() then return role end
	if role ~= nil and role ~= (ROLE_INNOCENT or 0) then return role end
	if ply:GetNWBool("body_found", false) then return role end
	return nil
end

---------------------------------------------------------------------------
-- Data files (JSON under data/rmhttt/)
---------------------------------------------------------------------------
function SK.ReadJSON(name, default)
	local path = "rmhttt/" .. name
	if not file.Exists(path, "DATA") then return default end
	local ok, tbl = pcall(util.JSONToTable, file.Read(path, "DATA") or "")
	if ok and istable(tbl) then return tbl end
	return default
end

function SK.WriteJSON(name, tbl)
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write("rmhttt/" .. name, util.TableToJSON(tbl or {}))
end
