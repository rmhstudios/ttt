-- Town of Terror - Octagonal Pickup History Skin (CLIENT) - ported from TTT_Octagonal_HUD's cl_hudpickup.lua, flattens vanilla's corner bevel to 0. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

TOT_RegisterPickupHistorySkin("octagonal", function(self)
	if not self.PickupHistory then return end

	local SX, SY = ScrW() / REF_W, ScrH() / REF_H -- x-values/widths use SX, y-values/heights use SY

	local x, y = ScrW() - self.PickupHistoryWide - 20 * SX, self.PickupHistoryTop
	local tall = 0
	local wide = 0

	for k, v in pairs(self.PickupHistory) do
		if v.time < CurTime() then
			if v.y == nil then v.y = y end
			v.y = (v.y * 5 + y) / 6

			local delta = (v.time + v.holdtime) - CurTime()
			delta = delta / v.holdtime

			local alpha = 255
			local colordelta = math.Clamp(delta, 0.6, 0.7)

			if delta > (1 - v.fadein) then
				alpha = math.Clamp((1.0 - delta) * (255 / v.fadein), 0, 255)
			elseif delta < v.fadeout then
				alpha = math.Clamp(delta * (255 / v.fadeout), 0, 255)
			end

			v.x = x + self.PickupHistoryWide - (self.PickupHistoryWide * (alpha / 255))

			local rx, ry, rw, rh = math.Round(v.x - 4 * SX), math.Round(v.y - (v.height * 0.5) - 4 * SY), math.Round(self.PickupHistoryWide + 9 * SX), math.Round(v.height + 8 * SY)

			-- COLOR CHIP (left edge) and DARK BACKING (rest of the row)
			surface.SetDrawColor(v.color.r, v.color.g, v.color.b, alpha)
			surface.DrawRect(rx, ry, v.height - 4 * SX, rh)

			surface.SetDrawColor(20 * colordelta, 20 * colordelta, 20 * colordelta, math.Clamp(alpha, 0, 200))
			surface.DrawRect(rx + v.height - 4 * SX, ry, rw - (v.height - 4 * SX), rh)

			-- ITEM NAME and AMOUNT (right-aligned)
			draw.SimpleText(v.name, v.font, v.x + 2 * SX + v.height + 8 * SX, v.y - (v.height * 0.5) + 2 * SY, Color(0, 0, 0, alpha * 0.75))
			draw.SimpleText(v.name, v.font, v.x + v.height + 8 * SX, v.y - (v.height * 0.5), Color(255, 255, 255, alpha))

			if v.amount then
				draw.SimpleText(v.amount, v.font, v.x + self.PickupHistoryWide + 2 * SX, v.y - (v.height * 0.5) + 2 * SY, Color(0, 0, 0, alpha * 0.75), TEXT_ALIGN_RIGHT)
				draw.SimpleText(v.amount, v.font, v.x + self.PickupHistoryWide, v.y - (v.height * 0.5), Color(255, 255, 255, alpha), TEXT_ALIGN_RIGHT)
			end

			y = y + (v.height + 16 * SY)
			tall = tall + v.height + 18 * SY
			wide = math.Max(wide, v.width + v.height + 24 * SX)

			if alpha == 0 then self.PickupHistory[k] = nil end
		end
	end

	self.PickupHistoryTop = (self.PickupHistoryTop * 5 + (ScrH() * 0.75 - tall) * 0.5) / 6
	self.PickupHistoryWide = (self.PickupHistoryWide * 5 + wide) / 6
end)
