-- Town of Terror - Battlefield HUD Skin (CLIENT) - ported from fb_bf4_hud.lua's weapon panel and health/grenade readout, minimap + enemy/friendly blips + kill/death slider bar dropped (that's a radar/scoreboard system, never a skin's job here), no font substitution needed - "purista numbers.ttf" is internally named "BF4 Numbers", matching the original source exactly. Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running so it doesn't look tiny/huge or misaligned on 1080p, 720p, ultrawide, etc.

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

	font_names.Main = "BF4_TOT_Main" .. suffix
	font_names.Secondary = "BF4_TOT_Secondary" .. suffix
	font_names.Mini = "BF4_TOT_Mini" .. suffix
	font_names.Nade = "BF4_TOT_Nade" .. suffix
	font_names.Info = "BF4_TOT_Info" .. suffix

	surface.CreateFont(font_names.Main, {font = "BF4 Numbers", size = math.Round(105 * sy), weight = 200})
	surface.CreateFont(font_names.Secondary, {font = "BF4 Numbers", size = math.Round(55 * sy), weight = 200})
	surface.CreateFont(font_names.Mini, {font = "BF4 Numbers", size = math.Round(22 * sy), weight = 200})
	surface.CreateFont(font_names.Nade, {font = "BF4 Numbers", size = math.Round(40 * sy), weight = 200})
	surface.CreateFont(font_names.Info, {font = "Purista SemiBold TTF", size = math.Round(40 * sy), weight = 200})

	fonts_built_for_h = ScrH()
end

local mat_weapon_back = Material("vgui/tot/skins/battlefield/weapon_hud/weapon_back.png", "noclamp")
local mat_fr_auto = Material("vgui/tot/skins/battlefield/weapon_hud/fr_auto.png", "noclamp")
local mat_fr_single = Material("vgui/tot/skins/battlefield/weapon_hud/fr_single.png", "noclamp")
local mat_reload_back = Material("vgui/tot/skins/battlefield/weapon_hud/reload_back.png", "noclamp")
local mat_reload_icon = Material("vgui/tot/skins/battlefield/weapon_hud/reload_icon.png", "noclamp")

local reload_base_alpha, reload_icon_alpha = 0, 0

TOT_RegisterHUDSkin("battlefield", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local wep = client:GetActiveWeapon()
	if not IsValid(wep) then return end

	-- every child element below is a FRACTION of panel_w/panel_h, not its own offset, so it stays in the same relative spot at any resolution
	local panel_w, panel_h = 277 * SX, 136 * SY
	local panel_x, panel_y = w - panel_w - 35 * SX, h - panel_h - 29 * SY

	-- WEAPON PANEL BACKGROUND (the dark plate everything else sits on)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(mat_weapon_back)
	surface.DrawTexturedRect(panel_x, panel_y, panel_w, panel_h)

	local clip = math.Clamp(wep:Clip1(), 0, 999)
	local reserve = math.Clamp(client:GetAmmoCount(wep:GetPrimaryAmmoType()), 0, 999)
	local clip_max = wep.Primary and wep.Primary.ClipSize or 0

	-- PRIMARY CLIP NUMBER (big, top-right of panel) and RESERVE AMMO NUMBER (smaller, below it)
	draw.SimpleText(clip, font_names.Main, panel_x + panel_w * (1 - 123.5 / 277), panel_y + panel_h * (33 / 136), Color(158, 167, 171, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(reserve, font_names.Secondary, panel_x + panel_w * (1 - 10 / 277), panel_y + panel_h * (25 / 136), Color(158, 167, 171, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local hp = client:Health()
	local maxhp = math.max(client:GetMaxHealth(), 1)
	local hp_color = Color(158, 167, 171, 255)
	if hp < maxhp * 0.39 then
		hp_color = Color(math.Clamp(255 * math.sin(CurTime() * 7), 100, 255), 0, 0, 255)
	elseif hp > maxhp then
		-- OVERHEAL: no dedicated health bar in this skin to outline, so the HP number itself pulses gold
		hp_color = Color(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
	end

	-- HP NUMBER (pulses red when below 39% of max health)
	draw.SimpleText(math.ceil(hp), font_names.Nade, panel_x + panel_w * (250 / 277), panel_y + panel_h * (100 / 136), hp_color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- ARMOR NUMBER
	local armor = client:Armor()
	draw.SimpleText(math.ceil(armor), font_names.Nade, panel_x + panel_w * (80 / 277), panel_y + panel_h * (100 / 136), hp_color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- FIRE MODE ICON (auto/single, center of panel)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(wep.Primary and wep.Primary.Automatic and mat_fr_auto or mat_fr_single)
	surface.DrawTexturedRect(panel_x + panel_w * (169 / 277), panel_y + panel_h * (51 / 136), panel_w * (81 / 277), panel_h * (22 / 136))

	-- RELOAD FLASH: fades the strip above the panel in/out depending on how low the clip is
	if clip_max > 0 and clip <= clip_max / 3 then
		reload_base_alpha = math.Clamp(reload_base_alpha + 40, 0, 255)
		reload_icon_alpha = 255 * math.sin(CurTime() * 5)
	else
		reload_base_alpha = math.Clamp(reload_base_alpha - 40, 0, 255)
		reload_icon_alpha = math.Clamp(reload_icon_alpha - 40, 0, 255)
	end

	local reload_h = panel_h * (39 / 136)
	local reload_y = panel_y - reload_h

	-- RELOAD STRIP BACKGROUND (sits directly above the panel)
	surface.SetDrawColor(255, 255, 255, reload_base_alpha)
	surface.SetMaterial(mat_reload_back)
	surface.DrawTexturedRect(panel_x, reload_y, panel_w, reload_h)

	-- RELOAD ICON (the flashing "RELOAD" graphic on top of the strip)
	surface.SetDrawColor(255, 255, 255, reload_icon_alpha)
	surface.SetMaterial(mat_reload_icon)
	surface.DrawTexturedRect(panel_x, reload_y, panel_w * (167 / 277), panel_h * (42 / 136))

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

	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")

	-- fills the space the minimap used to occupy, anchored to the screen corner like the panel above
	local cluster_x = 120 * SX

	-- SQUARE BACKDROP behind the whole cluster, same footprint the minimap used to have
	surface.SetDrawColor(20, 20, 20, 180)
	surface.DrawRect(19 * SX, h - 227 * SY, 207 * SX, 207 * SY)

	surface.SetDrawColor(ColorAlpha(role_data.color, 210))
	surface.DrawRect(29 * SX, h - 187 * SY, 187 * SX, 157 * SY)

	-- ROLE NAME (role-colored) and ROUND TIMER (white), stacked at the bottom of the cluster
	draw.SimpleText(role_text, font_names.Info, cluster_x, h - 110 * SY, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(time_text, font_names.Info, cluster_x, h - 210 * SY, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
