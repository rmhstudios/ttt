-- Town of Terror - Octagonal Radar Skin (CLIENT) - only reskins the scan timer bar, marker rendering is shared/unskinned in cl_tot_radar.lua

if not CLIENT then return end

surface.CreateFont("TOT_Octa_RadarTime", {font = "Slate For Oneplus", size = 18, weight = 1000})

local bg_main = Color(40, 49, 58, 191)
local bg_radar = Color(255, 25, 25, 127)

local margin_x = 30
local bar_length = 300

local text_offset_x = 7

local highlight_empty = Color(26, 35, 38, 127)

local function CalcHighlightColor(color)
	return Color(
		math.Clamp(color.r - 45, 0, 255),
		math.Clamp(color.g - 45, 0, 255),
		math.Clamp(color.b - 45, 0, 255),
		color.a
	)
end

local function DrawBar(x, y, w, h, color, fillamt)
	fillamt = math.Clamp(fillamt, 0, 100)

	surface.SetDrawColor(fillamt == 0 and highlight_empty or CalcHighlightColor(color))
	surface.DrawRect(x, y, 10, h)

	local length = math.ceil((fillamt / 100) * (w - 10))
	surface.SetDrawColor(color)
	surface.DrawRect(x + 10, y, length, h)
end

TOT_RegisterRadarSkin("octagonal", function(self, client)
	if not client then return end
	if not (self.enable and client:IsActiveSpecial()) then return end

	local radar_remaining = math.max(0, self.endtime - CurTime())
	local radar_text = "Time until next scan: " .. util.SimpleTime(radar_remaining, "%02i:%02i")

	-- the octagonal HUD panel (margin 30, maxheight 111, adjusted -15 by its own DrawBg) sits right below - keep a 10px gap above its top edge instead of the other reference mod's unrelated numbers
	local bar_y = ScrH() - 30 - 111 - 15 - 10 - 20

	surface.SetDrawColor(bg_main)
	surface.DrawRect(margin_x, bar_y, bar_length, 20)
	DrawBar(margin_x, bar_y, bar_length, 20, bg_radar, (radar_remaining / self.duration) * 100)
	surface.SetTextColor(255, 255, 255, 255)
	surface.SetFont("TOT_Octa_RadarTime")
	surface.SetTextPos(margin_x + 10 + text_offset_x, bar_y)
	surface.DrawText(radar_text)
end)
