-- Town of Terror - Fallout HUD Skin (CLIENT) - ported from fallout hud's fhealthmeter.lua/fammometter.lua, positions/sizes/colors matched to the original's DrawTexturedRectRotated calls (center-anchored, plate/tick offsets kept relative to plate center) at 1.4x scale, compass dropped (no TTT equivalent) with the role name taking its old spot below the ticks. Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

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

	font_names.Text = "FO_Text" .. suffix
	font_names.TextBlur = "FO_TextBlur" .. suffix

	surface.CreateFont(font_names.Text, {font = "Impact", size = math.Round(31 * sy), weight = 400})
	surface.CreateFont(font_names.TextBlur, {font = "Impact", size = math.Round(31 * sy), weight = 400, blursize = math.max(1, math.Round(6 * sy))})

	fonts_built_for_h = ScrH()
end

local mat_plate = Material("vgui/tot/skins/fallout/life_hud.vmt")
local mat_ammo_plate = Material("vgui/tot/skins/fallout/ammo.vmt")
local mat_tick = Material("vgui/tot/skins/fallout/tick.vmt")
local mat_armor = Material("vgui/tot/skins/fallout/armor.vmt")

-- base layout values, all tuned at 2560x1440 - scaled per-axis (SX for x/width, SY for y/height) inside the draw callback
local PLATE_W, PLATE_H = 546, 280
local TICK_W, TICK_H, TICK_SPACING = 28, 34, 8.4
local TOTAL_TICKS = 37
local TICK_ROW_OFFSET_Y = -84
local HEALTH_TICK_START_OFFSET_X = -240
local AMMO_TICK_START_OFFSET_X = 112
local ARMOR_OFFSET_X, ARMOR_OFFSET_Y = 88, -87

local function Lighten(color, amt)
	return Color(math.min(255, color.r + amt), math.min(255, color.g + amt), math.min(255, color.b + amt), 255)
end

local function GlowText(text, x, y, color, xalign)
	draw.SimpleText(text, font_names.TextBlur, x, y, color, xalign, TEXT_ALIGN_TOP)
	draw.SimpleText(text, font_names.Text, x, y, color, xalign, TEXT_ALIGN_TOP)
end

TOT_RegisterHUDSkin("fallout", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local plate_w, plate_h = PLATE_W * SX, PLATE_H * SY
	local tick_w, tick_h, tick_spacing = TICK_W * SX, TICK_H * SY, TICK_SPACING * SX

	local plate_tint = Lighten(role_data.color, 40)
	local tick_tint = Lighten(role_data.color, 25)

	-- hcx/hcy = health plate center (bottom-left), acx = ammo plate center (bottom-right, same y as health)
	local hcx, hcy = 430 * SX, h - 55 * SY
	local acx = w - 300 * SX

	-- HEALTH PLATE BACKGROUND
	surface.SetDrawColor(plate_tint)
	surface.SetMaterial(mat_plate)
	surface.DrawTexturedRectRotated(hcx, hcy, plate_w, plate_h, 0)

	local max_hp = client:GetMaxHealth()
	local health = math.Clamp(client:Health(), 0, max_hp) -- capped, just for the tick fill below (only 37 ticks exist)
	local display_health = math.max(0, client:Health()) -- uncapped, for the "HP: X" text - overheal should read as its real value
	local filled = math.floor((health / max_hp) * TOTAL_TICKS)

	local tick_row_y = hcy + TICK_ROW_OFFSET_Y * SY
	local health_tick_start_x = hcx + HEALTH_TICK_START_OFFSET_X * SX

	-- OVERHEAL: all ticks are already lit at max, so they pulse gold instead of their normal tint once health exceeds it
	local overhealed = display_health > max_hp
	local tick_color = tick_tint
	if overhealed then
		tick_color = Color(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
	end

	-- HEALTH TICKS: fill left-to-right based on current HP fraction
	for i = 0, TOTAL_TICKS - 1 do
		if i < filled then
			surface.SetDrawColor(tick_color)
			surface.SetMaterial(mat_tick)
			surface.DrawTexturedRectRotated(health_tick_start_x + i * tick_spacing, tick_row_y, tick_w, tick_h, 0)
		end
	end

	-- ARMOR ICON, only shown while the player actually has armor
	if client:Armor() > 0 then
		surface.SetDrawColor(tick_tint)
		surface.SetMaterial(mat_armor)
		surface.DrawTexturedRectRotated(hcx + ARMOR_OFFSET_X * SX, hcy + ARMOR_OFFSET_Y * SY, tick_w, tick_w, 0)
	end

	-- AMMO PLATE BACKGROUND
	surface.SetDrawColor(plate_tint)
	surface.SetMaterial(mat_ammo_plate)
	surface.DrawTexturedRectRotated(acx, hcy, plate_w, plate_h, 0)

	local weap = client:GetActiveWeapon()
	local ammo_frac = 0
	if IsValid(weap) and weap.Primary then
		local clip = weap:Clip1()
		local maxclip = weap.Primary.ClipSize or 0
		if clip and clip >= 0 and maxclip > 0 then
			ammo_frac = clip / maxclip
		end
	end

	local ammo_filled = math.floor(ammo_frac * TOTAL_TICKS)
	local ammo_tick_start_x = acx + AMMO_TICK_START_OFFSET_X * SX

	-- AMMO TICKS: fill right-to-left based on current clip fraction
	for i = 0, TOTAL_TICKS - 1 do
		if i < ammo_filled then
			surface.SetDrawColor(tick_tint)
			surface.SetMaterial(mat_tick)
			surface.DrawTexturedRectRotated(ammo_tick_start_x - i * tick_spacing, tick_row_y, tick_w, tick_h, 0)
		end
	end

	local round_state = GAMEMODE.round_state
	local role_text
	if round_state == ROUND_ACTIVE then
		role_text = string.upper(role_data.name)
	else
		local roundstate_string = {
			[ROUND_WAIT] = "round_wait",
			[ROUND_PREP] = "round_prep",
			[ROUND_ACTIVE] = "round_active",
			[ROUND_POST] = "round_post"
		}
		role_text = string.upper(L[roundstate_string[round_state]])
	end

	local left_x = hcx - plate_w / 2 + 40 * SX
	local right_x = acx + plate_w / 2 - 180 * SX
	local plate_top_y = hcy - plate_h / 2

	local hp_y = plate_top_y + 8 * SY
	local timer_y = plate_top_y - 30 * SY
	local role_y = tick_row_y + tick_h + 6 * SY

	-- ROUND TIMER, HP TEXT, ROLE NAME - stacked above/on the health plate
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	GlowText(util.SimpleTime(math.max(0, endtime), "%02i:%02i"), left_x, timer_y, role_data.color, TEXT_ALIGN_LEFT)
	GlowText("HP: " .. math.ceil(display_health), left_x, hp_y, role_data.color, TEXT_ALIGN_LEFT)
	GlowText(role_text, left_x, role_y, role_data.color, TEXT_ALIGN_LEFT)

	-- AMMO/ARMOR TEXT, mirrored on the ammo plate side
	local ammo_num = (IsValid(weap) and weap:Clip1() >= 0) and weap:Clip1() or 0
	GlowText("AP: " .. ammo_num .. " Armor: " .. client:Armor(), right_x, hp_y, role_data.color, TEXT_ALIGN_RIGHT)

	local reserve_num = IsValid(weap) and (weap:Ammo1() or 0) or 0
	GlowText(ammo_num .. "/" .. reserve_num, right_x, role_y, role_data.color, TEXT_ALIGN_RIGHT)
end)
