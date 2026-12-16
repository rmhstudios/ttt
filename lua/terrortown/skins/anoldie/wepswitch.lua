-- Town of Terror - Anoldie Weapon Switcher Skin (CLIENT) - ported from paydayhud's pd2v2.lua WSWITCH:Draw. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font names bake in the computed size, same scheme as anoldie/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.F12 = "PD2_12" .. suffix
	font_names.F16 = "PD2_16" .. suffix

	surface.CreateFont(font_names.F12, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(17 * sy)})
	surface.CreateFont(font_names.F16, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(23 * sy)})

	fonts_built_for_h = ScrH()
end

local col_back = Color(0, 0, 0, 175)
local col_text_black = Color(0, 0, 0, 255)
local col_text_white = Color(255, 255, 255, 200)
local col_text_fade = Color(255, 255, 255, 50)

local function TryTranslation(...) return LANG.TryTranslation(...) end

TOT_RegisterWepSwitchSkin("anoldie", function(self, client)
	if not self.Show then return end

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local weps = self.WeaponCache
	local x = w - 72 * SX
	local y = h - 24 * SY

	for k, wep in pairs(weps) do
		local idx = #weps - (k - 1)
		local v = weps[idx]
		local sel = self.Selected == idx

		-- SLOT NUMBER DOT (highlighted white when this weapon is selected)
		draw.RoundedBox(10, x - 184 * SX, y - 20 * SY, 20 * SX, 20 * SY, col_back)
		if sel then
			draw.RoundedBox(8, x - 182 * SX, y - 18 * SY, 16 * SX, 16 * SY, col_text_white)
		end

		-- NAME STRIP
		surface.SetDrawColor(col_back)
		surface.DrawRect(x - 160 * SX, y - 20 * SY, 160 * SX, 20 * SY)

		draw.SimpleText(v.Slot + 1, font_names.F12, x - 175 * SX, y - 11 * SY, sel and col_text_black or col_text_fade, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(string.upper(TryTranslation(v:GetPrintName() or v.PrintName or "...")), font_names.F16, x - 158 * SX, y - 11 * SY, sel and col_text_white or col_text_fade, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		y = y - 24 * SY
	end
end)
