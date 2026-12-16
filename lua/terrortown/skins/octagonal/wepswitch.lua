-- Town of Terror - Octagonal Weapon Switcher Skin (CLIENT) - ported from TTT_Octagonal_HUD's cl_wepswitch.lua, role_data driven instead of hardcoded ROLE_* colors. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font names bake in the computed size since GMod won't resize an existing font - TOT_Octa_TimeLeft duplicates octagonal/hud.lua's harmlessly
local font_name, font_name_weapon = nil, nil
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot
	font_name = "TOT_Octa_WepSwitch" .. suffix
	font_name_weapon = "TOT_Octa_TimeLeft" .. suffix
	surface.CreateFont(font_name, {font = "Octin Sports RG", size = math.Round(18 * sy), weight = 500})
	surface.CreateFont(font_name_weapon, {font = "Octin Sports RG", size = math.Round(28 * sy), weight = 800})
	fonts_built_for_h = ScrH()
end

local col_active = {bg = Color(40, 49, 58, 250), text_empty = Color(200, 20, 20, 255), text = Color(255, 255, 255, 255), shadow = 255}
local col_dark = {bg = Color(40, 49, 58, 200), text_empty = Color(200, 20, 20, 100), text = Color(255, 255, 255, 100), shadow = 100}

local function TipColor(client, dark)
	local role_data = GetTOTRole(client:GetRole())
	local base = (role_data and role_data.color)
		or (client:GetRole() == ROLE_TRAITOR and Color(192, 37, 23, 255))
		or (client:GetRole() == ROLE_DETECTIVE and Color(41, 108, 185, 255))
		or Color(39, 204, 56, 255)

	if not dark then return base end
	return Color(base.r * 0.85, base.g * 0.85, base.b * 0.85, 160)
end

local round = math.Round
local function DrawBarBg(client, x, y, w, h, colors, dark, SX, SY)
	local rx = round(x - 4 * SX)
	local ry = round(y - (h * 0.5) - 4 * SY)
	local rw = round(w + 9 * SX)
	local rh = round(h + 8 * SY)

	local c = TipColor(client, dark)
	surface.SetDrawColor(c.r, c.g, c.b, c.a)
	surface.DrawRect(rx, ry, h - 4 * SX, rh)

	surface.SetDrawColor(colors.bg.r, colors.bg.g, colors.bg.b, colors.bg.a)
	surface.DrawRect(rx + h - 4 * SX, ry, rw - (h - 4 * SX), rh)
end

local function TryTranslation(...) return LANG.TryTranslation(...) end
local function DrawWeapon(x, y, colors, wep, height, margin, SX)
	if not IsValid(wep) then return false end

	local name = TryTranslation(wep:GetPrintName() or wep.PrintName or "...")
	local cl1, am1 = wep:Clip1(), wep:Ammo1()
	local ammo = false

	if cl1 ~= -1 and am1 ~= false then
		ammo = string.format("%i + %02i", cl1, am1)
	end

	-- SLOT NUMBER
	local spec = {text = wep.Slot + 1, font = font_name, pos = {x, y}, yalign = TEXT_ALIGN_CENTER, color = colors.text}
	draw.TextShadow(spec, 0, colors.shadow)

	-- WEAPON NAME
	spec.text = name
	spec.font = font_name_weapon
	spec.pos[1] = x + 10 * SX + height
	draw.Text(spec)

	-- CLIP/RESERVE TEXT, right-aligned, red when the weapon is out of ammo
	if ammo then
		local col = colors.text
		if wep:Clip1() == 0 and wep:Ammo1() == 0 then col = colors.text_empty end

		spec.text = ammo
		spec.pos[1] = ScrW() - margin * 6
		spec.xalign = TEXT_ALIGN_RIGHT
		spec.color = col
		draw.Text(spec)
	end

	return true
end

TOT_RegisterWepSwitchSkin("octagonal", function(self, client)
	if not self.Show then return end

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local margin = 10 * SX
	local width = 300 * SX
	local height = 20 * SY

	local weps = self.WeaponCache
	local x = w - width - margin * 2
	local y = h - (#weps * (height + margin))

	for k, wep in ipairs(weps) do
		local dark = self.Selected ~= k
		local colors = dark and col_dark or col_active

		DrawBarBg(client, x - 30 * SX, y - 15 * SY, width, height, colors, dark, SX, SY)

		if not DrawWeapon(x - 30 * SX, y - 15 * SY, colors, wep, height, margin, SX) then
			self:UpdateWeaponCache()
			return
		end

		y = y + height + margin
	end
end)
