-- RMH TTT - "rmh" pickup notifications (TOT_RegisterPickupHistorySkin). Same data and timing as vanilla
-- GM:HUDDrawPickupHistory (entries come from HUDWeaponPickedUp / HUDAmmoPickedUp / HUDItemPickedUp), drawn as
-- themed slide-in cards on the right. Text sizes are measured once per entry, not every frame.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local col = Color(0, 0, 0, 0)
local col_text = Color(255, 255, 255, 255)
local col_bg = Color(0, 0, 0, 0)
local col_line = Color(0, 0, 0, 0)

TOT_RegisterPickupHistorySkin("rmh", function(self)
	if not self.PickupHistory then return end

	local font = SK.F(15, 700)
	local gen = SK.Gen
	local entry_h = S(30)
	local gap = S(6)
	local now = CurTime()
	local bgc = T.Col("bg")
	local r = math.min(T.Radius(), S(6))

	local wide = self.PickupHistoryWide or S(260)
	local x = ScrW() - wide - S(16)
	local y = self.PickupHistoryTop or ScrH() / 2
	local tall, maxw = 0, S(160)

	for k, v in pairs(self.PickupHistory) do
		if v.time < now then
			-- measure once per entry (and again after a theme/scale change)
			if v.rmh_gen ~= gen or v.rmh_amount ~= v.amount then
				v.rmh_gen, v.rmh_amount = gen, v.amount
				surface.SetFont(font)
				v.rmh_w = surface.GetTextSize(v.name or "")
				v.rmh_aw = v.amount and surface.GetTextSize(v.amount) or 0
			end

			if v.y == nil then v.y = y end
			v.y = (v.y * 5 + y) / 6

			local delta = ((v.time + v.holdtime) - now) / v.holdtime
			local alpha = 255
			if delta > (1 - v.fadein) then
				alpha = math.Clamp((1.0 - delta) * (255 / v.fadein), 0, 255)
			elseif delta < v.fadeout then
				alpha = math.Clamp(delta * (255 / v.fadeout), 0, 255)
			end

			v.x = x + wide - (wide * (alpha / 255))
			local ry = math.Round(v.y - entry_h / 2)
			local rx = math.Round(v.x)

			col_bg.r, col_bg.g, col_bg.b, col_bg.a = bgc.r, bgc.g, bgc.b, math.min(bgc.a, alpha)
			SK.Box(rx, ry, wide, entry_h, col_bg, r)
			local vc = v.color or T.Accent()
			col.r, col.g, col.b, col.a = vc.r, vc.g, vc.b, alpha
			local nx = rx + S(14)
			if T.Glass() then
				-- glass: a dot instead of an edge strip, and the hairline border faded with the entry
				SK.Box(rx + S(11), ry + entry_h / 2 - S(3), S(6), S(6), col, S(3))
				nx = rx + S(24)
				local l = T.Col("line")
				col_line.r, col_line.g, col_line.b, col_line.a = l.r, l.g, l.b, l.a * alpha / 255
				SK.ROutline(rx, ry, wide, entry_h, col_line, r)
			else
				SK.BoxEx(rx, ry, S(5), entry_h, col, r, true, false, true, false)
			end

			col_text.a = alpha
			draw.SimpleText(v.name or "", font, nx, ry + entry_h / 2, col_text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if v.amount then
				draw.SimpleText(v.amount, font, rx + wide - S(10), ry + entry_h / 2, col_text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end

			y = y + entry_h + gap
			tall = tall + entry_h + gap
			maxw = math.max(maxw, v.rmh_w + v.rmh_aw + S(44))

			if alpha == 0 then self.PickupHistory[k] = nil end
		end
	end

	self.PickupHistoryTop = ((self.PickupHistoryTop or y) * 5 + (ScrH() * 0.75 - tall) / 2) / 6
	self.PickupHistoryWide = ((self.PickupHistoryWide or maxw) * 5 + maxw) / 6
end)
