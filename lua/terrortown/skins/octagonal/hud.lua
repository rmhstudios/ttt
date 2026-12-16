-- Town of Terror - Octagonal HUD Skin (CLIENT) - ported from TTT_Octagonal_HUD's cl_hud.lua, role_data driven instead of TTT2 subroles. Tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size since GMod won't resize an existing font - forces a real new object per resolution
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.TraitorState = "TOT_Octa_TraitorState" .. suffix
	font_names.TimeLeft = "TOT_Octa_TimeLeft" .. suffix
	font_names.HealthAmmo = "TOT_Octa_HealthAmmo" .. suffix
	font_names.HasteMode = "TOT_Octa_HasteMode" .. suffix

	surface.CreateFont(font_names.TraitorState, {font = "Octin Sports RG", size = math.Round(30 * sy), weight = 1000})
	surface.CreateFont(font_names.TimeLeft, {font = "Octin Sports RG", size = math.Round(28 * sy), weight = 800})
	surface.CreateFont(font_names.HealthAmmo, {font = "Octin Sports RG", size = math.Round(28 * sy), weight = 750})
	surface.CreateFont(font_names.HasteMode, {font = "Octin Sports RG", size = math.Round(14 * sy), weight = 250})

	fonts_built_for_h = ScrH()
end

local bg_main = Color(40, 49, 58, 255)
local bg_haste = Color(120, 125, 146)
local bg_noround = Color(100, 100, 100, 200)
local highlight_noround = Color(50, 50, 50, 200)
local highlight_haste = Color(70, 75, 96)
local health_colors = {background = bg_main, fill = Color(200, 50, 50, 250)}
local ammo_colors = {background = bg_main, fill = Color(205, 155, 0, 255)}
local highlight_health = Color(150, 0, 0, 250)
local highlight_ammo = Color(155, 105, 0, 255)

local function Darken(c, mult)
	return Color(c.r * mult, c.g * mult, c.b * mult, c.a)
end

local Tex_Corner8 = surface.GetTextureID("gui/corner8")

local function RoundedMeter(bs, x, y, w, h, color)
	surface.SetDrawColor(color)
	surface.DrawRect(x + bs, y, w - bs * 2, h)
	surface.DrawRect(x, y + bs, bs, h - bs * 2)

	surface.SetTexture(Tex_Corner8)
	surface.DrawTexturedRectRotated(x + bs * 0.5, y + bs * 0.5, bs, bs, 0)
	surface.DrawTexturedRectRotated(x + bs * 0.5, y + h - bs * 0.5, bs, bs, 90)

	if w > 14 then
		surface.DrawRect(x + w - bs, y + bs, bs, h - bs * 2)
		surface.DrawTexturedRectRotated(x + w - bs * 0.5, y + bs * 0.5, bs, bs, 270)
		surface.DrawTexturedRectRotated(x + w - bs * 0.5, y + h - bs * 0.5, bs, bs, 180)
	else
		surface.DrawRect(x + math.max(w - bs, bs), y, bs * 0.5, h)
	end
end

local function PaintBar(x, y, w, h, colors, value)
	draw.RoundedBox(0, x - 1, y - 1, w + 2, h + 2, colors.background)
	local width = w * math.Clamp(value, 0, 1)
	if width > 0 then
		RoundedMeter(0, x, y, width, h, colors.fill)
	end
end

-- PANEL BACKGROUND: the dark octagonal-cut plate everything else sits on, with a role-colored header strip
local function DrawBg(x, y, w, h, round_state, role_data, bgheight, hastewidth, smargin_x, SY)
	local th = bgheight
	local tw = w - hastewidth - smargin_x * 2

	y = y - th + 25 * SY
	h = h + th - 30 * SY

	draw.RoundedBox(0, x, y, w, h, bg_main)

	local col, high = bg_noround, highlight_noround
	if round_state == ROUND_ACTIVE then
		col = role_data.color
		high = Darken(role_data.color, 0.75)
	end

	draw.RoundedBox(0, x + smargin_x, y, tw, th + 1 * SY, col)
	RoundedMeter(0, x, y, smargin_x, th + 1 * SY, high)
end

TOT_RegisterHUDSkin("octagonal", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY
	local round_state = GAMEMODE.round_state

	if fonts_built_for_h ~= h then BuildFonts() end

	local margin_x, margin_y = 30 * SX, 30 * SY
	local smargin_x, smargin_y = 10 * SX, 10 * SY
	local maxheight = 111 * SY
	local width = 330 * SX
	local hastewidth = 100 * SX
	local bgheight = 40 * SY

	local x = margin_x
	local y = h - margin_y - maxheight

	DrawBg(x, y, width, maxheight, round_state, role_data, bgheight, hastewidth, smargin_x, SY)

	local bar_height = bgheight

	-- HEALTH BAR
	local health = math.max(0, client:Health())
	local health_y = y + margin_y - 4 * SY
	PaintBar(x + smargin_x, health_y, width - smargin_x, bar_height, health_colors, health * 0.01)
	RoundedMeter(0, x, health_y, smargin_x, bar_height, highlight_health)
	draw.SimpleText(tostring(health), font_names.HealthAmmo, x + margin_x - 15 * SX, health_y + 7 * SY, COLOR_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)

	-- OVERHEAL: bar's already full at 100%, a pulsing gold outline around it shows the extra
	if health > client:GetMaxHealth() then
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.DrawOutlinedRect(x + smargin_x - 2 * SX, health_y - 2 * SY, width - smargin_x + 4 * SX, bar_height + 4 * SY, 2)
	end

	-- AMMO BAR, only drawn for weapons that actually have a clip
	local weap = client:GetActiveWeapon()
	if IsValid(weap) and weap.Primary then
		local ammo_clip = weap:Clip1() or 0
		local ammo_max = weap.Primary.ClipSize or 0
		local ammo_inv = weap:Ammo1() or 0

		if ammo_clip ~= -1 then
			local ammo_y = health_y + bar_height + margin_y
			PaintBar(x + smargin_x, ammo_y - margin_y, width - smargin_x, bar_height, ammo_colors, ammo_max > 0 and ammo_clip / ammo_max or 0)
			RoundedMeter(0, x, ammo_y - margin_y, smargin_x, bar_height, highlight_ammo)
			local text = string.format("%i + %02i", ammo_clip, ammo_inv)
			draw.SimpleText(text, font_names.HealthAmmo, x + margin_x - 15 * SX, ammo_y - margin_y + 7 * SY, COLOR_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)
		end
	end

	local traitor_y = y - smargin_y

	-- ROLE NAME / ROUND STATE TEXT, centered in the header strip
	local text
	if round_state == ROUND_ACTIVE then
		text = role_data.name
	else
		local roundstate_string = {
			[ROUND_WAIT] = "round_wait",
			[ROUND_PREP] = "round_prep",
			[ROUND_ACTIVE] = "round_active",
			[ROUND_POST] = "round_post"
		}
		text = L[roundstate_string[round_state]]
	end
	draw.SimpleText(text, font_names.TraitorState, (x + margin_x + width - hastewidth - smargin_x) * 0.5, traitor_y, COLOR_WHITE, TEXT_ALIGN_CENTER)

	-- ROUND TIMER (haste-mode "pill" on the right of the header strip)
	local is_haste = (HasteMode and HasteMode()) and round_state == ROUND_ACTIVE
	local is_traitor = (client.IsActiveTraitor and client:IsActiveTraitor()) or false
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()

	local time_text
	local color = COLOR_WHITE
	local ry = traitor_y + 3 * SY

	if is_haste then
		local hastetime = GetGlobalFloat("ttt_haste_end", 0) - CurTime()
		if hastetime < 0 then
			if (not is_traitor) or (math.ceil(CurTime()) % 7 <= 2) then
				time_text = L.overtime or "OVERTIME"
				ry = ry + 5 * SY
			else
				time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
				color = COLOR_RED
			end
		else
			local t = hastetime
			if is_traitor and math.ceil(CurTime()) % 6 < 2 then
				t = endtime
				color = COLOR_RED
			end
			time_text = util.SimpleTime(math.max(0, t), "%02i:%02i")
		end
	else
		time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	end

	RoundedMeter(0, x + margin_x + width - hastewidth - margin_x, ry - 8 * SY, 100 * SX, 41 * SY, bg_haste)
	RoundedMeter(0, x + margin_x + width - hastewidth - margin_x - smargin_x, ry - 8 * SY, 10 * SX, 41 * SY, highlight_haste)
	draw.SimpleText(time_text, font_names.TimeLeft, x + margin_x + width - hastewidth - smargin_x * 1.5, ry + 5 * SY, color)

	if is_haste then
		draw.SimpleText(L.hastemode or "HASTE MODE", font_names.HasteMode, x + margin_x + width - hastewidth - smargin_x * 1.5, traitor_y - 8 * SY + 5 * SY)
	end
end)
