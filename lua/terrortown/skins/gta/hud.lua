-- Town of Terror - GTA HUD Skin (CLIENT) - ported from gta hud's gta_sa_hud_cl.lua health/armor/ammo/weapon-icon stack, wanted stars/money/minimap/breath/drowning dropped as GTA-specific mechanics with no TTT equivalent (radar stays unconditional per the engine, never skinned), Pricedown substituted with Impact since the source font wasn't bundled. Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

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

	font_names.Time = "GTA_TOT_TIME" .. suffix
	font_names.Ammo = "GTA_TOT_AMMO" .. suffix

	surface.CreateFont(font_names.Time, {font = "Impact", size = math.Round(48 * sy), weight = 500, antialias = true})
	surface.CreateFont(font_names.Ammo, {font = "Trebuchet MS", size = math.Round(27 * sy), weight = 700, antialias = true})

	fonts_built_for_h = ScrH()
end

local WeaponIcons = {
	["gmod_camera"] = Material("vgui/tot/skins/gta/weapons/gmod_camera.png"),
	["gmod_tool"] = Material("vgui/tot/skins/gta/weapons/gmod_tool.png"),
	["weapon_ar2"] = Material("vgui/tot/skins/gta/weapons/weapon_ar2.png"),
	["weapon_crossbow"] = Material("vgui/tot/skins/gta/weapons/weapon_crossbow.png"),
	["weapon_crowbar"] = Material("vgui/tot/skins/gta/weapons/weapon_crowbar.png"),
	["weapon_fists"] = Material("vgui/tot/skins/gta/weapons/weapon_fists.png"),
	["weapon_frag"] = Material("vgui/tot/skins/gta/weapons/weapon_frag.png"),
	["weapon_physgun"] = Material("vgui/tot/skins/gta/weapons/weapon_physgun.png"),
	["weapon_physcannon"] = Material("vgui/tot/skins/gta/weapons/weapon_physgun_thin.png"),
	["weapon_pistol"] = Material("vgui/tot/skins/gta/weapons/weapon_pistol.png"),
	["weapon_rpg"] = Material("vgui/tot/skins/gta/weapons/weapon_rpg.png"),
	["weapon_shotgun"] = Material("vgui/tot/skins/gta/weapons/weapon_shotgun.png"), -- pump-action
	["weapon_spaz"] = Material("vgui/tot/skins/gta/weapons/weapon_spaz.png"), -- auto shotgun
	["weapon_bugbait"] = Material("vgui/tot/skins/gta/weapons/weapon_bugbait.png"),
	["weapon_slam"] = Material("vgui/tot/skins/gta/weapons/weapon_slam.png"),
	["weapon_smg1"] = Material("vgui/tot/skins/gta/weapons/weapon_smg1.png"),
	["weapon_stunstick"] = Material("vgui/tot/skins/gta/weapons/weapon_stunstick.png"),
	["weapon_sniper"] = Material("vgui/tot/skins/gta/weapons/weapon_sniper.png"),
	["weapon_medkit"] = Material("vgui/tot/skins/gta/weapons/weapon_medkit.png"),
	["empty"] = Material("vgui/tot/skins/gta/weapons/empty.png")
}

-- vanilla's weapon_zm_shotgun and our weapon_sur_shotgun share AMMO_SHOTGUN, give vanilla the pump sprite so they're not identical
WeaponIcons["weapon_zm_shotgun"] = WeaponIcons["weapon_shotgun"]
WeaponIcons["weapon_zm_rifle"] = WeaponIcons["weapon_sniper"]
WeaponIcons["weapon_zm_sledge"] = WeaponIcons["weapon_ar2"]
WeaponIcons["weapon_ttt_m16"] = WeaponIcons["weapon_ar2"]
WeaponIcons["weapon_zm_mac10"] = WeaponIcons["weapon_smg1"]
WeaponIcons["weapon_zm_pistol"] = WeaponIcons["weapon_pistol"]
WeaponIcons["weapon_zm_revolver"] = WeaponIcons["weapon_pistol"]
WeaponIcons["weapon_ttt_glock"] = WeaponIcons["weapon_pistol"]
WeaponIcons["weapon_ttt_sipistol"] = WeaponIcons["weapon_pistol"]
WeaponIcons["weapon_ttt_stungun"] = WeaponIcons["weapon_smg1"]
WeaponIcons["weapon_zm_carry"] = WeaponIcons["weapon_stunstick"] -- the "Magneto Stick"
WeaponIcons["weapon_ttt_binoculars"] = WeaponIcons["gmod_camera"] -- world model is a placeholder prop, but it's functionally optics
WeaponIcons["weapon_ttt_unarmed"] = WeaponIcons["empty"]
WeaponIcons["weapon_ttt_defuser"] = WeaponIcons["gmod_tool"] -- shares HoldType "slam" with C4 for animation only, it's a tool not an explosive, world model is a defuser kit not a charge

-- classnames don't reliably describe the weapon (weapon_sur_phammer is a ranged gun, not melee), so match by ammo type first, HoldType as fallback
local AMMO_ICONS = {
	pistol = "weapon_pistol",
	smg1 = "weapon_smg1",
	buckshot = "weapon_shotgun",
	["357"] = "weapon_pistol",
	ar2altfire = "weapon_frag",
	xbowbolt = "weapon_crossbow",
	ar2 = "weapon_ar2"
}

local HOLDTYPE_ICONS = {
	fist = "weapon_fists",
	melee = "weapon_crowbar",
	melee2 = "weapon_crowbar",
	knife = "weapon_fists",
	pistol = "weapon_pistol",
	revolver = "weapon_pistol",
	smg = "weapon_smg1",
	smg1 = "weapon_smg1",
	smg2 = "weapon_smg1",
	ar2 = "weapon_ar2",
	shotgun = "weapon_shotgun",
	grenade = "weapon_frag",
	crossbow = "weapon_crossbow",
	physgun = "weapon_physgun",
	slam = "weapon_slam",
	camera = "gmod_camera",
	normal = "gmod_tool"
}

-- WEAPON_*/AMMO_* aren't defined yet when this file loads, so these tables are built lazily on first draw
local KIND_ICONS, WEAPONID_ICONS

local function BuildKindLookups()
	KIND_ICONS = {
		[WEAPON_MELEE] = "weapon_crowbar",
		[WEAPON_PISTOL] = "weapon_pistol",
		[WEAPON_NADE] = "weapon_frag",
		[WEAPON_CARRY] = "gmod_tool"
	}

	WEAPONID_ICONS = {
		[AMMO_DEAGLE] = "weapon_pistol",
		[AMMO_PISTOL] = "weapon_pistol",
		[AMMO_MAC10] = "weapon_smg1",
		[AMMO_RIFLE] = "weapon_sniper",
		[AMMO_SHOTGUN] = "weapon_spaz",
		[AMMO_CROWBAR] = "weapon_crowbar",
		[AMMO_SIPISTOL] = "weapon_pistol",
		[AMMO_C4] = "weapon_slam",
		[AMMO_FLARE] = "weapon_pistol",
		[AMMO_KNIFE] = "weapon_fists",
		[AMMO_M249] = "weapon_ar2",
		[AMMO_M16] = "weapon_ar2",
		[AMMO_DISCOMB] = "weapon_frag",
		[AMMO_POLTER] = "weapon_physgun",
		[AMMO_TELEPORT] = "gmod_tool",
		[AMMO_RADIO] = "gmod_tool",
		[AMMO_DEFUSER] = "gmod_tool",
		[AMMO_WTESTER] = "gmod_tool",
		[AMMO_BEACON] = "gmod_tool",
		[AMMO_HEALTHSTATION] = "weapon_medkit",
		[AMMO_MOLOTOV] = "weapon_frag",
		[AMMO_SMOKE] = "weapon_frag",
		[AMMO_BINOCULARS] = "gmod_camera",
		[AMMO_PUSH] = "weapon_physgun",
		[AMMO_STUN] = "weapon_smg1",
		[AMMO_CSE] = "gmod_tool",
		[AMMO_DECOY] = "gmod_tool",
		[AMMO_GLOCK] = "weapon_pistol"
	}
end

local function GetWeaponIcon(wep)
	if not IsValid(wep) then return WeaponIcons.empty end

	local class = wep:GetClass()
	if WeaponIcons[class] then return WeaponIcons[class] end

	if not KIND_ICONS then BuildKindLookups() end

	local weaponid_icon_key = WEAPONID_ICONS[wep.WeaponID]
	if weaponid_icon_key then return WeaponIcons[weaponid_icon_key] end

	local kind_icon_key = KIND_ICONS[wep.Kind]
	if kind_icon_key then return WeaponIcons[kind_icon_key] end

	local ammo_id = wep:GetPrimaryAmmoType()
	local ammo_name = ammo_id >= 0 and game.GetAmmoName(ammo_id) or nil
	local ammo_icon_key = ammo_name and AMMO_ICONS[string.lower(ammo_name)]
	if ammo_icon_key then return WeaponIcons[ammo_icon_key] end

	local hold_type = wep.GetHoldType and wep:GetHoldType() or wep.HoldType
	local hold_icon_key = HOLDTYPE_ICONS[hold_type or ""]
	if hold_icon_key then return WeaponIcons[hold_icon_key] end

	return WeaponIcons.empty
end

-- border is scaled by SY so the outline stays a consistent stroke width relative to the bar height
local function DrawOutlinedBar(x, y, w, h, frac, color, bg_color, border)
	draw.RoundedBox(2, x - border, y - border, w + border * 2, h + border * 2, Color(0, 0, 0, 255))
	draw.RoundedBox(2, x, y, w, h, bg_color)
	draw.RoundedBox(2, x, y, w * math.Clamp(frac, 0, 1), h, color)
end

TOT_RegisterHUDSkin("gta", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local y_off = 170 * SY -- pushes the whole stack down clear of vanilla's round-report/MSTACK popups, which render across the top of the screen

	local wep = client:GetActiveWeapon()
	local icon = GetWeaponIcon(wep)

	-- WEAPON ICON (top-right stack)
	surface.SetMaterial(icon)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawTexturedRect(w - 330 * SX, 30 * SY + y_off, 96 * SX, 120 * SY)

	if IsValid(wep) then
		local clip = wep:Clip1()
		local reserve = client:GetAmmoCount(wep:GetPrimaryAmmoType())

		local ammo_text
		if clip >= 0 then
			ammo_text = clip .. "/" .. reserve
		elseif reserve > 0 then
			ammo_text = tostring(reserve)
		end

		-- AMMO TEXT, under the weapon icon
		if ammo_text then
			draw.SimpleTextOutlined(ammo_text, font_names.Ammo, w - 285 * SX, 140 * SY + y_off, Color(164, 182, 217), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, COLOR_BLACK)
		end
	end

	local health_bar_w, armor_bar_w, bar_h = 234 * SX, 147 * SX, 15 * SY
	local health_x, health_y = w - 213 * SX, 153 * SY + y_off
	local armor_x, armor_y = w - 160 * SX, 63 * SY + y_off

	-- HEALTH BAR
	local hp = client:Health()
	local maxhp = math.max(client:GetMaxHealth(), 1)
	DrawOutlinedBar(health_x - health_bar_w / 2, health_y, health_bar_w, bar_h, hp / maxhp, Color(200, 50, 50, 255), Color(40, 20, 20, 220), 2 * SY)

	-- OVERHEAL: bar's already full at 100%, a pulsing gold outline shows the extra since this skin has no HP number
	if hp > maxhp then
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.DrawOutlinedRect(health_x - health_bar_w / 2 - 4 * SY, health_y - 4 * SY, health_bar_w + 8 * SY, bar_h + 8 * SY, 2)
	end

	-- ARMOR BAR (only drawn once the player actually has armor)
	local armor = client:Armor()
	if armor >= 1 then
		DrawOutlinedBar(armor_x - armor_bar_w / 2, armor_y, armor_bar_w, bar_h, armor / 100, Color(227, 226, 224, 255), Color(60, 65, 65, 220), 2 * SY)
	end

	-- BREATH BAR (kept as a cosmetic always-full strip, GTA's drowning mechanic has no TTT equivalent)
	local breath_bar_w = 147 * SX
	local breath_x, breath_y = w - 160 * SX, 87 * SY + y_off
	DrawOutlinedBar(breath_x - breath_bar_w / 2, breath_y, breath_bar_w, bar_h, 1, role_data.color, Color(20, 20, 40, 220), 2 * SY)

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

	-- ROLE NAME, below the bars
	draw.SimpleTextOutlined(role_text, font_names.Time, w - 210 * SX, 195 * SY + y_off, role_data.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, COLOR_BLACK)

	-- ROUND TIMER, above the weapon icon
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	draw.SimpleTextOutlined(time_text, font_names.Time, w - 282 * SX, y_off - 10 * SY, COLOR_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, COLOR_BLACK)
end)
