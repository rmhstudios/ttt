-- RMH Sprint : HUD and effects (client)

local SP = RMHSprint

local surface = surface
local draw = draw
local math = math
local Color = Color

local MAX = SP.MAX_STAMINA

---------------------------------------------------------------------------
-- Fonts (created per scale on demand)
---------------------------------------------------------------------------
local fonts = {}
local function Font(kind, scale)
	local size
	if kind == "value" then size = 22
	elseif kind == "label" then size = 14
	else size = 13 end

	size = math.max(8, math.Round(size * scale))
	local name = "RMHSprint_" .. kind .. "_" .. size
	if not fonts[name] then
		surface.CreateFont(name, {
			font = "Roboto",
			size = size,
			weight = (kind == "value") and 800 or 600,
			antialias = true,
		})
		fonts[name] = true
	end
	return name
end

---------------------------------------------------------------------------
-- Colours
---------------------------------------------------------------------------
local LOW_COLOR = Color(230, 60, 50)
local EXHAUSTED_COLOR = Color(170, 40, 40)

local function Lerp3(t, a, b)
	return Color(
		Lerp(t, a.r, b.r),
		Lerp(t, a.g, b.g),
		Lerp(t, a.b, b.b),
		Lerp(t, a.a or 255, b.a or 255)
	)
end

local function BarColor(frac, exhausted, base)
	if exhausted then
		local pulse = 0.65 + 0.35 * math.abs(math.sin(RealTime() * 5))
		return Color(EXHAUSTED_COLOR.r * pulse + 40, EXHAUSTED_COLOR.g * pulse, EXHAUSTED_COLOR.b * pulse)
	end
	if frac < 0.25 then
		return Lerp3(frac / 0.25, LOW_COLOR, base)
	end
	return base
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

function SP.GetRawWidgetCenter(anchor, w, h)
	local sw, sh = ScrW(), ScrH()

	if anchor == 1 then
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
local function DrawRing(cx, cy, radius, thickness, frac, col, bgcol)
	local segs = 48
	draw.NoTexture()

	local function arc(from, to, c)
		surface.SetDrawColor(c)
		local steps = math.max(1, math.ceil(segs * (to - from)))
		for i = 0, steps - 1 do
			local a1 = math.rad(-90 + 360 * (from + (to - from) * i / steps))
			local a2 = math.rad(-90 + 360 * (from + (to - from) * (i + 1) / steps))
			local ro, ri = radius, radius - thickness
			surface.DrawPoly({
				{ x = cx + math.cos(a1) * ro, y = cy + math.sin(a1) * ro },
				{ x = cx + math.cos(a2) * ro, y = cy + math.sin(a2) * ro },
				{ x = cx + math.cos(a2) * ri, y = cy + math.sin(a2) * ri },
				{ x = cx + math.cos(a1) * ri, y = cy + math.sin(a1) * ri },
			})
		end
	end

	arc(0, 1, bgcol)
	if frac > 0 then arc(0, frac, col) end
end

-- opts: style, scale, alpha (0-255), color, text (bool), label (bool)
function SP.DrawWidget(cx, cy, stamina, sprinting, exhausted, opts)
	local style = opts.style or 1
	local scale = opts.scale or 1
	local alpha = math.Clamp(opts.alpha or 230, 0, 255)
	if alpha <= 1 then return end

	local frac = math.Clamp(stamina / MAX, 0, 1)
	local base = opts.color or Color(70, 150, 255)
	local col = BarColor(frac, exhausted, base)
	col.a = alpha

	local w, h = SP.GetWidgetSize(style, scale)
	local x, y = math.Round(cx - w / 2), math.Round(cy - h / 2)
	local a = alpha / 255

	if style == 3 then
		local r = w / 2
		draw.RoundedBox(math.floor(r), x, y, w, h, Color(0, 0, 0, 150 * a))
		DrawRing(cx, cy, r - 3 * scale, math.max(3, 5 * scale), frac, col, Color(255, 255, 255, 30 * a))
		if opts.text ~= false then
			draw.SimpleText(math.floor(stamina), Font("small", scale), cx, cy, Color(255, 255, 255, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		if sprinting then
			-- thin outer glow while sprinting
			DrawRing(cx, cy, r, math.max(1, 1.5 * scale), 1, Color(col.r, col.g, col.b, 120 * a), Color(0, 0, 0, 0))
		end
		return
	end

	if style == 2 then
		local bh = math.max(4, math.Round(6 * scale))
		local by = y + h - bh
		draw.RoundedBox(math.floor(bh / 2), x, by, w, bh, Color(0, 0, 0, 170 * a))
		if frac > 0 then
			draw.RoundedBox(math.floor(bh / 2), x, by, math.max(bh, w * frac), bh, col)
		end
		if opts.text ~= false then
			draw.SimpleText(math.floor(stamina), Font("small", scale), x + w, by - 2, Color(255, 255, 255, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
		end
		if opts.label ~= false then
			draw.SimpleText(exhausted and "EXHAUSTED" or "STAMINA", Font("small", scale), x, by - 2, Color(255, 255, 255, 200 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end
		return
	end

	-- Classic: dark rounded panel like the TTT HUD with a filled bar.
	local pad = math.Round(6 * scale)
	draw.RoundedBox(8, x, y, w, h, Color(0, 0, 0, 200 * a))

	local labelH = 0
	if opts.label ~= false then
		labelH = math.Round(14 * scale)
		draw.SimpleText(exhausted and "EXHAUSTED" or (sprinting and "SPRINTING" or "STAMINA"),
			Font("label", scale), x + pad + 2, y + pad - 2, Color(255, 255, 255, 220 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	local bx, by = x + pad, y + pad + labelH
	local bw, bh = w - pad * 2, h - pad * 2 - labelH
	local dark = Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, alpha)
	draw.RoundedBox(6, bx, by, bw, bh, dark)
	if frac > 0 then
		draw.RoundedBox(6, bx, by, math.max(12, bw * frac), bh, col)
	end

	if opts.text ~= false then
		local font = Font("value", scale * math.min(1, bh / (22 * scale)))
		draw.SimpleText(math.floor(stamina), font, bx + bw - 6 + 1, by + bh / 2 + 1, Color(0, 0, 0, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(math.floor(stamina), font, bx + bw - 6, by + bh / 2, Color(255, 255, 255, alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
end

function SP.GetHudOptions()
	return {
		style = SP.ClInt("hud_style"),
		scale = math.Clamp(SP.ClFloat("hud_scale"), 0.5, 3),
		alpha = SP.ClInt("hud_alpha"),
		color = Color(SP.ClInt("hud_r"), SP.ClInt("hud_g"), SP.ClInt("hud_b")),
		text  = SP.ClBool("hud_text"),
		label = SP.ClBool("hud_label"),
	}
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
	if fade <= 0.01 then return end

	local opts = SP.GetHudOptions()
	opts.alpha = opts.alpha * fade

	local cx, cy = SP.GetWidgetCenter(SP.ClInt("hud_anchor"), opts.style, opts.scale)
	SP.DrawWidget(cx, cy, stamina, sprinting, exhausted, opts)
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
