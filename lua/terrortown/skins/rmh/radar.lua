-- RMH TTT - "rmh" radar chrome (TOT_RegisterRadarSkin). Marker rendering stays in cl_tot_radar.lua; this
-- draws the "next scan" countdown as a small themed bar right above the rmh HUD panel.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local col_radar = Color(235, 70, 60)
local col_radar_bg = Color(235, 70, 60, 50)
local label = "Next radar scan"

TOT_RegisterRadarSkin("rmh", function(self, client)
	if not client or not (self.enable and client:IsActiveSpecial()) then return end
	local remaining = math.max(0, (self.endtime or 0) - CurTime())
	local dur = math.max(1, self.duration or 30)

	local w, h = S(220), S(34)
	local x = SK.Layout.hud_left or S(16)
	if x <= 0 then x = S(16) end
	local y = SK.HudTop() - h - S(34)
	-- RMH Sprint's stamina widget may sit right above the HUD; stack on top of it
	local L = SK.Layout
	if L.sprint_frame and L.sprint_frame >= FrameNumber() - 2 and L.sprint_h then y = y - L.sprint_h end

	if T.Blur() and R.UI then R.UI.BlurRect(x, y, w, h, 3) end
	SK.Box(x, y, w, h, T.Col("bg"), T.Radius())
	draw.SimpleText(label, SK.F(13, 700), x + S(10), y + S(11), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(SK.SimpleTime(remaining), SK.F(13, 800), x + w - S(10), y + S(11), col_radar, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	SK.Bar(x + S(10), y + S(22), w - S(20), S(6), remaining / dur, col_radar, col_radar_bg)
end)
