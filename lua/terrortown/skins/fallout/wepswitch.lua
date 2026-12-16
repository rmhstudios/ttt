-- Town of Terror - Fallout Weapon Switcher Skin (CLIENT) - copy of vanilla cl_wepswitch.lua's WSWITCH:Draw, shifted up so it clears the ammo plate instead of overlapping it. Tuned at 2560x1440 like hud.lua - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440
local margin = 10
local width = 300
local height = 20
local PLATE_H = 280 -- matches hud.lua's PLATE_H, needed to find the ammo plate's top edge

-- ROLE_* aren't defined yet when this file loads, so the tip tables are built lazily on first draw
local col_active, col_dark

local function BuildColors()
	col_active = {
		tip = {
			[ROLE_INNOCENT] = Color(55, 170, 50, 255),
			[ROLE_TRAITOR] = Color(180, 50, 40, 255),
			[ROLE_DETECTIVE] = Color(50, 60, 180, 255)
		},
		bg = Color(20, 20, 20, 250),
		text_empty = Color(200, 20, 20, 255),
		text = Color(255, 255, 255, 255),
		shadow = 255
	}

	col_dark = {
		tip = {
			[ROLE_INNOCENT] = Color(60, 160, 50, 155),
			[ROLE_TRAITOR] = Color(160, 50, 60, 155),
			[ROLE_DETECTIVE] = Color(50, 60, 160, 155)
		},
		bg = Color(20, 20, 20, 200),
		text_empty = Color(200, 20, 20, 100),
		text = Color(255, 255, 255, 100),
		shadow = 100
	}
end

TOT_RegisterWepSwitchSkin("fallout", function(self, client)
	if not self.Show then return end
	if not col_active then BuildColors() end

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H

	local scaled_margin, scaled_width, scaled_height = margin * SX, width * SX, height * SY

	local weps = self.WeaponCache
	local x = w - scaled_width - scaled_margin * 2

	local plate_top_y = (h - 55 * SY) - (PLATE_H * SY) / 2
	local list_bottom = plate_top_y - 20 * SY
	local y = list_bottom - (#weps * (scaled_height + scaled_margin))

	for k, wep in pairs(weps) do
		local col = self.Selected == k and col_active or col_dark

		self:DrawBarBg(x, y, scaled_width, scaled_height, col)
		if not self:DrawWeapon(x, y, col, wep) then
			self:UpdateWeaponCache()
			return
		end

		y = y + scaled_height + scaled_margin
	end
end)
