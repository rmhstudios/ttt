-- Town of Terror - Payday Pickup History Skin (CLIENT) - ported from oldttthudthing's ttthud.lua GAMEMODE:HUDDrawPickupHistory. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size, same scheme as payday/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_name = nil
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	font_name = "FC_HUD_20_" .. font_slot
	surface.CreateFont(font_name, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(20 * sy)})
	fonts_built_for_h = ScrH()
end

TOT_RegisterPickupHistorySkin("payday", function(self)
	if not self.PickupHistory then return end

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local x, y = w - self.PickupHistoryWide - 20 * SX, self.PickupHistoryTop
	local tall = 0
	local wide = 0

	for k, v in pairs(self.PickupHistory) do
		if v.time < CurTime() then
			if v.y == nil then v.y = y end
			v.x = x
			v.y = (v.y * 5 + y) / 6

			local delta = math.Clamp(((v.time + v.holdtime) - CurTime()) / v.holdtime, 0, 1)

			local fw2 = 0
			surface.SetFont(font_name)
			local fw = surface.GetTextSize(v.name)
			if v.amount then
				fw2 = surface.GetTextSize(" [" .. v.amount .. "]")
				fw = fw + fw2
			end

			local clampw = 0
			if delta >= 0.85 then
				clampw = 0
			elseif delta > 0.8 then
				clampw = fw * (1 - ((delta - 0.8) * 20))
			elseif delta > 0.2 then
				clampw = fw
			elseif delta > 0.15 then
				clampw = fw * ((delta - 0.15) * 20)
			end

			local al = 1
			if delta > 0.9 then al = 1 - ((delta - 0.9) * 10)
			elseif delta < 0.1 then al = delta * 10 end

			local boxw = math.max(clampw, 0)

			-- ROW BACKGROUND
			draw.RoundedBox(0, w - 40 * SX - boxw, v.y - 18 * SY, boxw + 20 * SX, 24 * SY, Color(0, 0, 0, 200 * al))

			-- CORNER BRACKET DECORATIONS (left and right edges of the row)
			draw.RoundedBox(0, w - 40 * SX - boxw, v.y - 18 * SY, 6 * SX, 2 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 40 * SX - boxw, v.y - 16 * SY, 2 * SX, 4 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 40 * SX - boxw, v.y + 4 * SY, 6 * SX, 2 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 40 * SX - boxw, v.y, 2 * SX, 4 * SY, Color(255, 255, 255, 200 * al))

			draw.RoundedBox(0, w - 26 * SX, v.y - 18 * SY, 6 * SX, 2 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 22 * SX, v.y - 16 * SY, 2 * SX, 4 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 26 * SX, v.y + 4 * SY, 6 * SX, 2 * SY, Color(255, 255, 255, 200 * al))
			draw.RoundedBox(0, w - 22 * SX, v.y, 2 * SX, 4 * SY, Color(255, 255, 255, 200 * al))

			-- ITEM NAME / AMOUNT TEXT, scissored to the row's animated width
			render.SetScissorRect(w - 40 * SX - boxw + 10 * SX, v.y - 18 * SY, w - 30 * SX, v.y + 6 * SY, true)
			draw.SimpleText(v.name, font_name, w - 30 * SX - fw2, v.y - (v.height / 2), Color(255, 255, 255, 200 * al), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			if v.amount then
				draw.SimpleText(" [" .. v.amount .. "]", font_name, w - 30 * SX, v.y - (v.height / 2), Color(255, 255, 255, 200 * al), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
			render.SetScissorRect(w - 40 * SX - boxw, v.y - 18 * SY, boxw, 24 * SY, false)

			y = y + (v.height + 16 * SY)
			tall = tall + v.height + 18 * SY
			wide = math.max(wide, v.width + v.height + 24 * SX)

			if delta == 0 then self.PickupHistory[k] = nil end
		end
	end

	self.PickupHistoryTop = (self.PickupHistoryTop * 5 + (h * 0.75 - tall) / 2) / 6
	self.PickupHistoryWide = (self.PickupHistoryWide * 5 + wide) / 6
end)
