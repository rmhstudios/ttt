-- Town of Terror - Fallout TargetID Skin (CLIENT) - ported from fallout hud's fohud.lua enemy health bar, health shown as the same coarse healthy/hurt/wounded/badwound/death tier util.HealthToString already buckets into (rough idea, not exact HP), tick color follows that tier's color, corpses/hints fall back to vanilla's own handling. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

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

	font_names.Target = "FO_Target" .. suffix
	font_names.TargetBlur = "FO_TargetBlur" .. suffix

	surface.CreateFont(font_names.Target, {font = "Impact", size = math.Round(26 * sy), weight = 400})
	surface.CreateFont(font_names.TargetBlur, {font = "Impact", size = math.Round(26 * sy), weight = 400, blursize = math.max(1, math.Round(4 * sy))})

	fonts_built_for_h = ScrH()
end

local mat_tick = Material("vgui/tot/skins/fallout/tick.vmt")
local mat_enemy_plate = Material("vgui/tot/skins/fallout/enemy_health.vmt")

local HEALTH_TIER_FRAC = {
	hp_healthy = 1,
	hp_hurt = 0.75,
	hp_wounded = 0.5,
	hp_badwnd = 0.25,
	hp_death = 0.1
}

local function GlowText(text, x, y, color)
	draw.SimpleText(text, font_names.TargetBlur, x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	draw.SimpleText(text, font_names.Target, x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end

local function DrawHealthBar(cx, y, frac, color, SX, SY)
	local num_ticks = 20
	local tick_w, tick_h, spacing = 28 * SX, 34 * SY, 9 * SX

	-- enemy_health.vmt's visible art sits up and left of the texture's own center, so the plate draws lower/righter to compensate
	local plate_x = cx + 55 * SX
	local plate_y = y + 32 * SY

	local span = (num_ticks - 1) * spacing
	local start_x = cx - span / 2

	surface.SetDrawColor(color)
	surface.SetMaterial(mat_enemy_plate)
	surface.DrawTexturedRectRotated(plate_x, plate_y, 410 * SX, 90 * SY, 0)

	local filled = math.floor(math.Clamp(frac, 0, 1) * num_ticks)

	for i = 0, num_ticks - 1 do
		if i < filled then
			surface.SetDrawColor(color)
			surface.SetMaterial(mat_tick)
			surface.DrawTexturedRectRotated(start_x + i * spacing, y, tick_w, tick_h, 0)
		end
	end
end

local function TargetColor(ent)
	local role_data = GetTOTRole(ent:GetRole())
	if role_data then return role_data.color end

	local client = LocalPlayer()
	if client:IsTraitor() and ent:IsTraitor() then return Color(180, 50, 40, 255) end
	if ent:IsDetective() then return Color(50, 60, 180, 255) end
	return Color(55, 170, 50, 255)
end

TOT_RegisterTargetIDSkin("fallout", function(self)
	local client = LocalPlayer()
	local L = LANG.GetUnsafeLanguageTable()

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H

	if fonts_built_for_h ~= h then BuildFonts() end

	local trace = client:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	if not IsValid(ent) or ent.NoTarget then return end

	if IsValid(ent:GetNWEntity("ttt_driver", nil)) then
		ent = ent:GetNWEntity("ttt_driver", nil)
		if ent == client then return end
	end

	if not ent:IsPlayer() then
		if TOT_TARGETID_SKINS.default then TOT_TARGETID_SKINS.default(self) end
		return
	end

	local name = ent:Nick()
	local name_color = TargetColor(ent)
	if ent:GetNWBool("disguised", false) then
		if client:IsTraitor() or client:IsSpec() then
			name = name .. L.target_disg
			name_color = COLOR_RED
		else
			return
		end
	end

	local cx = w / 2
	local bar_y = h * 0.5 + 90 * SY
	local name_y = bar_y + 22 * SY

	if ent:Alive() then
		local tier, tier_color = util.HealthToString(ent:Health(), ent:GetMaxHealth())
		DrawHealthBar(cx, bar_y, HEALTH_TIER_FRAC[tier] or 0.5, tier_color, SX, SY)
	else
		name_y = bar_y
	end

	local karma_y = name_y + 26 * SY

	GlowText(string.upper(name), cx, name_y, name_color)

	if KARMA.IsEnabled() then
		local ktext, kcolor = util.KarmaToString(ent:GetBaseKarma())
		GlowText(string.upper(L[ktext]), cx, karma_y, kcolor)
	end
end)
