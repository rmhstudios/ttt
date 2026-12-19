-- RMH Sprint : HUD and effects (client)
--
-- RMH: when the RMH TTT interface is loaded (RMHTTT.Theme) and rmh_sprint_cl_hud_rmhtheme is 1 (default),
-- the widget uses the RMH theme (panel colour, accent colour, corner radius, font) and the "above the TTT
-- info panel" position sits above the RMH HUD. Without RMHTTT everything works exactly as before.
-- The widget no longer allocates Colors / tables every frame.

local SP = RMHSprint

local surface = surface
local draw = draw
local math = math
local Color = Color

local MAX = SP.MAX_STAMINA

local cv_theme = CreateClientConVar("rmh_sprint_cl_hud_rmhtheme", "1", true, false, "Use the RMH interface theme for the stamina HUD when RMH TTT is loaded", 0, 1)

local function Theme()
	if not cv_theme:GetBool() then return nil end
	local R = RMHTTT
	return R and R.Theme and R.Theme.Col and R.Theme or nil
end
SP.HudTheme = Theme

---------------------------------------------------------------------------
-- Fonts (created per scale on demand)
---------------------------------------------------------------------------
local fonts = {}
local cv_uifont -- RMH perf: ConVar object cached (Font runs several times per frame); lazy because RMH TTT may create it later
local function Font(kind, scale)
	local size
	if kind == "value" then size = 22
	elseif kind == "label" then size = 14
	else size = 13 end

	size = math.max(8, math.Round(size * scale))
	local face = "Roboto"
	if Theme() then
		cv_uifont = cv_uifont or GetConVar("rmh_ui_font")
		local cv = cv_uifont
		face = cv and cv:GetString() or face
	end
	local key = kind .. size .. face
	local name = fonts[key]
	if not name then
		name = "RMHSprint_" .. kind .. "_" .. size .. "_" .. string.gsub(face, "%W", "")
		surface.CreateFont(name, {
			font = face,
			size = size,
			weight = (kind == "value") and 800 or 600,
			antialias = true,
		})
		fonts[key] = name
	end
	return name
end

---------------------------------------------------------------------------
-- Colours (scratch colours: nothing is allocated while drawing)
---------------------------------------------------------------------------
local LOW_COLOR = Color(230, 60, 50)
local EXHAUSTED_COLOR = Color(170, 40, 40)
local DEFAULT_BASE = Color(70, 150, 255)

local pool = {}
local function C(slot, r, g, b, a)
	local c = pool[slot]
	if not c then
		c = Color(0, 0, 0, 0)
		pool[slot] = c
	end
	c.r, c.g, c.b, c.a = r, g, b, a or 255
	return c
end

local function BarColor(frac, exhausted, base)
	if exhausted then
		local pulse = 0.65 + 0.35 * math.abs(math.sin(RealTime() * 5))
		return C("bar", EXHAUSTED_COLOR.r * pulse + 40, EXHAUSTED_COLOR.g * pulse, EXHAUSTED_COLOR.b * pulse)
	end
	if frac < 0.25 then
		local t = frac / 0.25
		return C("bar", Lerp(t, LOW_COLOR.r, base.r), Lerp(t, LOW_COLOR.g, base.g), Lerp(t, LOW_COLOR.b, base.b), 255)
	end
	return C("bar", base.r, base.g, base.b, 255)
end

local numstr = {}
local function Num(n)
	n = math.floor(n)
	local s = numstr[n]
	if not s then
		s = tostring(n)
		numstr[n] = s
	end
	return s
end

---------------------------------------------------------------------------
-- Widget size / position
---------------------------------------------------------------------------
function SP.GetWidgetSize(style, scale)
	if style == 3 then
		local d = math.Round(44 * scale)
		return d, d
	elseif style == 2 then
		return math.Round(180 * scale), math.Round(14 * scale)
	end
	return math.Round(240 * scale), math.Round(46 * scale)
end

-- Returns the centre point of the widget on screen (always kept on screen).
function SP.GetWidgetCenter(anchor, style, scale)
	local w, h = SP.GetWidgetSize(style, scale)
	local cx, cy = SP.GetRawWidgetCenter(anchor, w, h)
	cx = math.Clamp(cx, w / 2 + 2, ScrW() - w / 2 - 2)
	cy = math.Clamp(cy, h / 2 + 2, ScrH() - h / 2 - 2)
	return cx, cy
end

-- RMH: true when the RMH HUD drew in the last frames (its position is then known). Doesn't depend on the
-- widget's own theme option: that only changes the widget's colours.
local function RMHHudLayout()
	local SK = RMHTTT and RMHTTT.Skin
	local L = SK and SK.Layout
	if L and L.hud_top and L.hud_frame and L.hud_frame >= FrameNumber() - 2 then return L end
	return nil
end

-- RMH: anchor 5 puts stamina inside the RMH HUD (lua/terrortown/skins/rmh/hud.lua draws it as a row). The
-- floating widget is then only drawn where that HUD is not (another HUD skin, spectating): above it, like 1.
SP.ANCHOR_RMHHUD = 5

-- The RMH HUD draws the row with the same options as the widget: style (bar, slim bar, ring around the health
-- ring), size, opacity, colour (RMH accent, or the custom colour with the theme option off), number, label and
-- fade-out (SP.HudFade, updated by the HUD hook below).
function SP.HudIntegrated()
	return SP.IsActive() and SP.ClBool("hud") and SP.ClInt("hud_anchor") == SP.ANCHOR_RMHHUD
		and not SP.HudEditorOpen and hook.Run("HUDShouldDraw", "RMHSprintStamina") ~= false
end
SP.HudFade = 1

-- the stamina bar colour (accent, red when low, pulsing when exhausted); a reused Color, don't keep it
function SP.StaminaColor(frac, exhausted, base) return BarColor(frac, exhausted, base or DEFAULT_BASE) end

-- players still on the old default (above the health panel) move to the built-in row, once
hook.Add("InitPostEntity", "RMHSprint_HudIntegrated", function()
	if file.Exists("rmhttt/sprint_hud_builtin.txt", "DATA") then return end
	local cv = GetConVar("rmh_sprint_cl_hud_anchor")
	if cv and cv:GetInt() == 1 then RunConsoleCommand("rmh_sprint_cl_hud_anchor", tostring(SP.ANCHOR_RMHHUD)) end
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write("rmhttt/sprint_hud_builtin.txt", "1")
end)

function SP.GetRawWidgetCenter(anchor, w, h)
	local sw, sh = ScrW(), ScrH()

	if anchor == 1 or anchor == SP.ANCHOR_RMHHUD then
		-- RMH: above the RMH HUD when it is drawn
		local L = RMHHudLayout()
		if L then
			local left = (L.hud_left and L.hud_left > 0) and L.hud_left or 10
			local hw = (L.hud_w and L.hud_w > 0) and L.hud_w or 250
			return left + hw / 2, L.hud_top - 8 - h / 2
		end
		-- Above vanilla TTT's player info panel (250x90 at 10px margin).
		return 10 + 125, sh - 10 - 90 - 10 - h / 2
	elseif anchor == 2 then
		return sw / 2, sh - 24 - h / 2
	elseif anchor == 3 then
		return sw - 24 - w / 2, sh - 24 - h / 2
	elseif anchor == 4 then
		return sw / 2, sh / 2 + 48 + h / 2
	end

	-- Custom
	return math.Clamp(SP.ClFloat("hud_x"), 0, 1) * sw, math.Clamp(SP.ClFloat("hud_y"), 0, 1) * sh
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local quad = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}

local function Arc(cx, cy, radius, thickness, from, to, c)
	if c.a <= 0 then return end
	local segs = 48
	surface.SetDrawColor(c.r, c.g, c.b, c.a)
	local steps = math.max(1, math.ceil(segs * (to - from)))
	local ro, ri = radius, radius - thickness
	for i = 0, steps - 1 do
		local a1 = math.rad(-90 + 360 * (from + (to - from) * i / steps))
		local a2 = math.rad(-90 + 360 * (from + (to - from) * (i + 1) / steps))
		local c1, s1, c2, s2 = math.cos(a1), math.sin(a1), math.cos(a2), math.sin(a2)
		quad[1].x, quad[1].y = cx + c1 * ro, cy + s1 * ro
		quad[2].x, quad[2].y = cx + c2 * ro, cy + s2 * ro
		quad[3].x, quad[3].y = cx + c2 * ri, cy + s2 * ri
		quad[4].x, quad[4].y = cx + c1 * ri, cy + s1 * ri
		surface.DrawPoly(quad)
	end
end

local function DrawRing(cx, cy, radius, thickness, frac, col, bgcol)
	draw.NoTexture()
	Arc(cx, cy, radius, thickness, 0, 1, bgcol)
	if frac > 0 then Arc(cx, cy, radius, thickness, 0, frac, col) end
end

-- opts: style, scale, alpha (0-255), color, text (bool), label (bool), theme (RMH theme table or nil)
function SP.DrawWidget(cx, cy, stamina, sprinting, exhausted, opts)
	local style = opts.style or 1
	local scale = opts.scale or 1
	local alpha = math.Clamp(opts.alpha or 230, 0, 255)
	if alpha <= 1 then return end

	local frac = math.Clamp(stamina / MAX, 0, 1)
	local base = opts.color or DEFAULT_BASE
	local col = BarColor(frac, exhausted, base)
	col.a = alpha

	local T = opts.theme
	local w, h = SP.GetWidgetSize(style, scale)
	local x, y = math.Round(cx - w / 2), math.Round(cy - h / 2)
	local a = alpha / 255

	-- panel / text colours: RMH theme or the original dark style
	local bg, txt
	if T then
		local b, t = T.Col("bg"), T.Col("text")
		bg = C("bg", b.r, b.g, b.b, (b.a or 255) * a)
		txt = C("txt", t.r, t.g, t.b, 255 * a)
	else
		bg = C("bg", 0, 0, 0, 200 * a)
		txt = C("txt", 255, 255, 255, alpha)
	end

	if style == 3 then
		local r = w / 2
		draw.RoundedBox(math.floor(r), x, y, w, h, T and bg or C("bg3", 0, 0, 0, 150 * a))
		DrawRing(cx, cy, r - 3 * scale, math.max(3, 5 * scale), frac, col, C("ringbg", 255, 255, 255, 30 * a))
		if opts.text ~= false then
			draw.SimpleText(Num(stamina), Font("small", scale), cx, cy, txt, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		if sprinting then
			-- thin outer glow while sprinting
			DrawRing(cx, cy, r, math.max(1, 1.5 * scale), 1, C("glow", col.r, col.g, col.b, 120 * a), C("none", 0, 0, 0, 0))
		end
		return
	end

	if style == 2 then
		local bh = math.max(4, math.Round(6 * scale))
		local by = y + h - bh
		draw.RoundedBox(math.floor(bh / 2), x, by, w, bh, T and bg or C("bg2", 0, 0, 0, 170 * a))
		if frac > 0 then
			draw.RoundedBox(math.floor(bh / 2), x, by, math.max(bh, w * frac), bh, col)
		end
		if opts.text ~= false then
			draw.SimpleText(Num(stamina), Font("small", scale), x + w, by - 2, txt, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
		end
		if opts.label ~= false then
			draw.SimpleText(exhausted and "EXHAUSTED" or "STAMINA", Font("small", scale), x, by - 2, C("lbl", txt.r, txt.g, txt.b, 200 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end
		return
	end

	-- RMH theme: drawn like the bars of the RMH HUD. The label sits on a panel; without the label there is
	-- only the bar itself (track + fill in one shape, no panel around it, no extra accent line).
	if T then
		local pad = math.Round(6 * scale)
		local radius = math.min(T.Radius(), math.floor(h / 2))
		local bx, by, bw, bh
		if opts.label ~= false then
			draw.RoundedBox(radius, x, y, w, h, bg)
			local labelH = math.Round(14 * scale)
			draw.SimpleText(exhausted and "EXHAUSTED" or (sprinting and "SPRINTING" or "STAMINA"),
				Font("label", scale), x + pad + 2, y + pad - 2, C("lbl", txt.r, txt.g, txt.b, 220 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			bx, by, bw, bh = x + pad, y + pad + labelH, w - pad * 2, h - pad * 2 - labelH
		else
			bh = math.Round(24 * scale)
			bx, by, bw = x, math.Round(cy - bh / 2), w
		end
		local br = math.min(T.Radius(), math.floor(bh / 2))
		local tr = opts.label ~= false and T.Col("panel") or T.Col("bg")
		draw.RoundedBox(br, bx, by, bw, bh, C("dark", tr.r, tr.g, tr.b, (tr.a or 255) * a))
		if frac > 0 then
			draw.RoundedBox(br, bx, by, math.max(math.min(bw, br * 2), math.floor(bw * frac)), bh, col)
		end
		if opts.text ~= false then
			local font = Font("value", scale * math.min(1, bh / (22 * scale)))
			local s = Num(stamina)
			draw.SimpleText(s, font, bx + bw - 6 + 1, by + bh / 2 + 1, C("shadow", 0, 0, 0, 160 * a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText(s, font, bx + bw - 6, by + bh / 2, C("white", 255, 255, 255, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		return
	end

	-- Classic: dark rounded panel like the TTT HUD with a filled bar.
	local pad = math.Round(6 * scale)
	local radius = 8
	draw.RoundedBox(radius, x, y, w, h, bg)

	local labelH = 0
	if opts.label ~= false then
		labelH = math.Round(14 * scale)
		draw.SimpleText(exhausted and "EXHAUSTED" or (sprinting and "SPRINTING" or "STAMINA"),
			Font("label", scale), x + pad + 2, y + pad - 2, C("lbl", txt.r, txt.g, txt.b, 220 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	local bx, by = x + pad, y + pad + labelH
	local bw, bh = w - pad * 2, h - pad * 2 - labelH
	local br = 6
	draw.RoundedBox(br, bx, by, bw, bh, C("dark", col.r * 0.3, col.g * 0.3, col.b * 0.3, alpha))
	if frac > 0 then
		draw.RoundedBox(br, bx, by, math.max(12, bw * frac), bh, col)
	end

	if opts.text ~= false then
		local font = Font("value", scale * math.min(1, bh / (22 * scale)))
		local s = Num(stamina)
		draw.SimpleText(s, font, bx + bw - 6 + 1, by + bh / 2 + 1, C("shadow", 0, 0, 0, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(s, font, bx + bw - 6, by + bh / 2, C("white", 255, 255, 255, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

-- RMH: returns a reused table (callers may change fields for one draw; everything is reset each call)
local hud_opts = {color = Color(70, 150, 255)}
function SP.GetHudOptions()
	local o = hud_opts
	o.style = SP.ClInt("hud_style")
	o.scale = math.Clamp(SP.ClFloat("hud_scale"), 0.5, 3)
	o.alpha = SP.ClInt("hud_alpha")
	o.text = SP.ClBool("hud_text")
	o.label = SP.ClBool("hud_label")
	o.theme = Theme()
	local c = o.color
	if o.theme then
		local acc = o.theme.Accent()
		c.r, c.g, c.b, c.a = acc.r, acc.g, acc.b, 255
	else
		c.r, c.g, c.b, c.a = SP.ClInt("hud_r"), SP.ClInt("hud_g"), SP.ClInt("hud_b"), 255
	end
	return o
end

---------------------------------------------------------------------------
-- HUD hook
---------------------------------------------------------------------------
local fade = 1
local lastActiveTime = 0

-- Whose stamina to show: yourself, or the player you spectate in first person.
local function HudTarget()
	local lp = LocalPlayer()
	if not IsValid(lp) then return nil end

	if lp:Alive() and not (lp.IsSpec and lp:IsSpec()) then
		return lp, true
	end

	local target = lp:GetObserverTarget()
	if lp:GetObserverMode() == OBS_MODE_IN_EYE and IsValid(target) and target:IsPlayer() and target:Alive() then
		return target, false
	end

	return nil
end

hook.Add("HUDPaint", "RMHSprint_HUD", function()
	if not SP.IsActive() or not SP.ClBool("hud") then return end
	if SP.HudEditorOpen then return end
	if hook.Run("HUDShouldDraw", "RMHSprintStamina") == false then return end

	local target, isLocal = HudTarget()
	if not target then return end

	local stamina, sprinting, exhausted
	if isLocal then
		local st = SP.GetState(target)
		stamina, sprinting, exhausted = st.stamina, st.sprinting, st.exhausted
	else
		stamina = target:GetNW2Float("RMHSprint_Stamina", MAX)
		sprinting = target:GetNW2Bool("RMHSprint_Sprinting", false)
		exhausted = target:GetNW2Bool("RMHSprint_Exhausted", false)
	end

	-- Fade out when full and idle (optional).
	local now = RealTime()
	if stamina < MAX - 0.01 or sprinting or exhausted or not SP.ClBool("hud_autohide") then
		lastActiveTime = now
	end
	local target_fade = (now - lastActiveTime > 2) and 0 or 1
	fade = math.Approach(fade, target_fade, FrameTime() * (target_fade > fade and 6 or 2))
	SP.HudFade = fade

	local anchor = SP.ClInt("hud_anchor")
	if anchor == SP.ANCHOR_RMHHUD then
		-- the RMH HUD draws the stamina row itself (also while it is faded out)
		local L = RMHHudLayout()
		if L and L.stamina_frame and L.stamina_frame >= FrameNumber() - 2 then return end
	end
	if fade <= 0.01 then return end

	local opts = SP.GetHudOptions()
	opts.alpha = opts.alpha * fade
	local cx, cy = SP.GetWidgetCenter(anchor, opts.style, opts.scale)
	SP.DrawWidget(cx, cy, stamina, sprinting, exhausted, opts)

	-- RMH: tell other RMH HUD elements (radar bar) that this space above the HUD is taken
	if (anchor == 1 or anchor == SP.ANCHOR_RMHHUD) and RMHHudLayout() then
		local L = RMHTTT.Skin.Layout
		local _, h = SP.GetWidgetSize(opts.style, opts.scale)
		L.sprint_h, L.sprint_frame = h + 8, FrameNumber()
	end
end)

---------------------------------------------------------------------------
-- Screen effects
---------------------------------------------------------------------------
local gradU = Material("gui/gradient_up")
local gradD = Material("gui/gradient_down")
local gradL = Material("vgui/gradient-l")
local gradR = Material("vgui/gradient-r")

local vignette = 0

hook.Add("HUDPaintBackground", "RMHSprint_Vignette", function()
	if not SP.IsActive() or not SP.ClBool("fx_vignette") then vignette = 0 return end

	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:Alive() or (lp.IsSpec and lp:IsSpec()) then vignette = 0 return end

	local st = SP.GetState(lp)
	local goal = 0
	if st.sprinting then goal = 0.55 end
	if st.exhausted then goal = 0.8 end
	vignette = math.Approach(vignette, goal, FrameTime() * 2.5)
	if vignette <= 0.01 then return end

	local sw, sh = ScrW(), ScrH()
	local size = math.Round(math.min(sw, sh) * 0.22)
	local a = 140 * vignette
	if st.exhausted then
		surface.SetDrawColor(60, 0, 0, a)
	else
		surface.SetDrawColor(0, 0, 0, a)
	end

	surface.SetMaterial(gradD) surface.DrawTexturedRect(0, 0, sw, size)
	surface.SetMaterial(gradU) surface.DrawTexturedRect(0, sh - size, sw, size)
	surface.SetMaterial(gradL) surface.DrawTexturedRect(0, 0, size, sh)
	surface.SetMaterial(gradR) surface.DrawTexturedRect(sw - size, 0, size, sh)
end)

-- Heavy breathing (local only) while exhausted / low on stamina.
local breath
local breathVolume = 0

local function StopBreath()
	if breath then breath:Stop() end
	breath = nil
	breathVolume = 0
end

hook.Add("Think", "RMHSprint_Breath", function()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end

	local alive = lp:Alive() and not (lp.IsSpec and lp:IsSpec())
	if not SP.IsActive() or not SP.ClBool("fx_breath") or not alive then
		if breath then StopBreath() end
		return
	end

	local st = SP.GetState(lp)
	local goal = 0
	if st.exhausted then
		goal = 1
	elseif st.stamina < 30 and RealTime() - (st.lastSprintReal or 0) < 4 then
		goal = 0.5 * (1 - st.stamina / 30)
	end
	if st.sprinting then st.lastSprintReal = RealTime() end

	goal = goal * math.Clamp(SP.ClFloat("fx_volume"), 0, 1)
	breathVolume = math.Approach(breathVolume, goal, FrameTime() * 0.8)

	if breathVolume > 0.01 then
		if not breath then
			breath = CreateSound(lp, "player/breathe1.wav")
			if breath then
				breath:PlayEx(0, 100)
			end
		end
		if breath then breath:ChangeVolume(breathVolume, 0) end
	elseif breath then
		StopBreath()
	end
end)

hook.Add("ShutDown", "RMHSprint_Breath", StopBreath)
