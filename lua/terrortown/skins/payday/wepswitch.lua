-- Town of Terror - Payday Weapon Switcher Skin (CLIENT) - ported from oldttthudthing's ttthud.lua WSWITCH:Draw. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size, same scheme as payday/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_name = nil
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	font_name = "FC_HUD_30_" .. font_slot
	surface.CreateFont(font_name, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(30 * sy)})
	fonts_built_for_h = ScrH()
end

local col_active = {bg = Color(0, 0, 0, 250), text_empty = Color(200, 20, 20, 255), text_empty_2 = Color(200, 200, 20, 255), text = Color(255, 255, 255, 255)}
local col_dark = {bg = Color(0, 0, 0, 200), text_empty = Color(200, 20, 20, 100), text_empty_2 = Color(200, 200, 20, 100), text = Color(255, 255, 255, 100)}

local function DrawBarBg(x, y, w, h, col, SX, SY)
	draw.RoundedBoxEx(2, x + 20 * SX, y - 15 * SY, w - 20 * SX, 30 * SY, col.bg, false, true, false, true)
	draw.RoundedBoxEx(2, x, y - 15 * SY, 20 * SX, 30 * SY, Color(255, 255, 255, 200), true, false, true, false)
end

local function TryTranslation(...) return LANG.TryTranslation(...) end

local function DrawWeapon(x, y, c, wep, height, margin, SX)
	if not IsValid(wep) then return false end

	local name = TryTranslation(wep:GetPrintName() or wep.PrintName or "...")

	-- SLOT NUMBER and WEAPON NAME
	draw.SimpleText(wep.Slot + 1, font_name, x + 10 * SX, y, Color(0, 0, 0, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(string.upper(name), font_name, x + 10 * SX + height, y, c.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local clip, max, inv = wep:Clip1() or 0, (wep.Primary and wep.Primary.ClipSize) or 0, wep:Ammo1() or 0

	-- CLIP/RESERVE TEXT, right-aligned, colored red/yellow when low or empty
	if clip ~= -1 then
		local col1, col2 = c.text, c.text
		if clip == 0 then col1 = c.text_empty
		elseif max > 0 and clip / max <= 0.25 then col1 = c.text_empty_2 end
		if inv == 0 then col2 = c.text_empty end

		local clip_s = clip < 10 and ("0" .. clip) or tostring(clip)
		local inv_s = inv < 10 and ("0" .. inv) or tostring(inv)

		local w = draw.SimpleText(inv_s, font_name, ScrW() - margin * 3, y, col2, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		local w2 = draw.SimpleText("+", font_name, ScrW() - margin * 3 - w - 4 * SX, y, c.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText(clip_s, font_name, ScrW() - margin * 3 - w - w2 - 8 * SX, y, col1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	return true
end

TOT_RegisterWepSwitchSkin("payday", function(self, client)
	if not self.Show then return end

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local margin = 10 * SX
	local width = 350 * SX
	local height = 22 * SY

	local weps = self.WeaponCache
	local x = w - width - margin * 2
	local y = h - (#weps * (height + margin))

	for k, wep in pairs(weps) do
		local col = self.Selected == k and col_active or col_dark

		DrawBarBg(x, y, width, height, col, SX, SY)
		if not DrawWeapon(x, y, col, wep, height, margin, SX) then
			self:UpdateWeaponCache()
			return
		end

		y = y + height + margin
	end
end)
