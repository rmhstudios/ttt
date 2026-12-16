-- Town of Terror - Default HUD Skin (CLIENT). Tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running. Fonts ("HealthAmmo", "TraitorState", etc) are the base gamemode's own vanilla fonts, not created by this addon, so their size is left untouched here

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

TOT_RegisterHUDSkin("default", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	local margin = 10 * SX
	local width = 250 * SX
	local height = 90 * SY
	local x = margin
	local y = h - margin - height

	local th = 30 * SY
	local tw = 170 * SX
	local bg_y = y - th
	local bg_height = height + th

	-- BACKGROUND PANEL and HEADER STRIP (role-colored once the round is active, grey before then)
	local round_state = GAMEMODE.round_state
	local header_color = round_state == ROUND_ACTIVE and role_data.color or Color(100, 100, 100, 255)

	draw.RoundedBox(8, x, bg_y, width, bg_height, Color(0, 0, 10, 200))
	draw.RoundedBox(8, x, bg_y, tw, th, ColorAlpha(header_color, 200))

	local bar_height = 25 * SY
	local bar_width = width - (margin * 2)

	-- HEALTH BAR
	local health = math.max(0, client:Health())
	local health_y = y + margin

	draw.RoundedBox(8, x + margin - 1 * SX, health_y - 1 * SY, bar_width + 2 * SX, bar_height + 2 * SY, Color(100, 25, 25, 222))
	local health_width = bar_width * math.Clamp(health / client:GetMaxHealth(), 0, 1)
	if health_width > 0 then
		draw.RoundedBox(8, x + margin, health_y, health_width, bar_height, Color(200, 50, 50, 250))
	end

	-- OVERHEAL: bar's already full at 100%, so a pulsing gold outline around it is the only room left to show it
	if health > client:GetMaxHealth() then
		local pulse = 150 + 105 * math.sin(CurTime() * 6)
		surface.SetDrawColor(255, 215, 0, pulse)
		surface.DrawOutlinedRect(x + margin - 2 * SX, health_y - 2 * SY, bar_width + 4 * SX, bar_height + 4 * SY, 2)
	end

	draw.SimpleText(tostring(health), "HealthAmmo", bar_width + 2 * SX, health_y + 2 * SY, COLOR_BLACK, TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)
	draw.SimpleText(tostring(health), "HealthAmmo", bar_width, health_y, COLOR_WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)

	-- AMMO BAR, only drawn for weapons that actually have a clip
	local weap = client:GetActiveWeapon()
	if IsValid(weap) and weap.Primary then
		local ammo_clip = weap:Clip1() or 0
		local ammo_max = weap.Primary.ClipSize or 0
		local ammo_inv = weap:Ammo1() or 0

		if ammo_clip ~= -1 then
			local ammo_y = health_y + bar_height + margin

			draw.RoundedBox(8, x + margin - 1 * SX, ammo_y - 1 * SY, bar_width + 2 * SX, bar_height + 2 * SY, Color(20, 20, 5, 222))
			local ammo_width = bar_width * math.Clamp(ammo_clip / ammo_max, 0, 1)
			if ammo_width > 0 then
				draw.RoundedBox(8, x + margin, ammo_y, ammo_width, bar_height, Color(205, 155, 0, 255))
			end

			local text = string.format("%i + %02i", ammo_clip, ammo_inv)
			draw.SimpleText(text, "HealthAmmo", bar_width + 2 * SX, ammo_y + 2 * SY, COLOR_BLACK, TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)
			draw.SimpleText(text, "HealthAmmo", bar_width, ammo_y, COLOR_WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)
		end
	end

	local traitor_y = bg_y

	-- ROLE NAME / ROUND STATE TEXT, in the header strip
	local text
	if round_state == ROUND_ACTIVE then
		text = role_data.name
	else
		local roundstate_string = {
			[ROUND_WAIT] = "round_wait",
			[ROUND_PREP] = "round_prep",
			[ROUND_ACTIVE] = "round_active",
			[ROUND_POST] = "round_post"
		}
		text = L[roundstate_string[round_state]]
	end

	draw.SimpleText(text, "TraitorState", x + margin + 73 * SX + 2 * SX, traitor_y + 2 * SY, COLOR_BLACK, TEXT_ALIGN_CENTER)
	draw.SimpleText(text, "TraitorState", x + margin + 73 * SX, traitor_y, COLOR_WHITE, TEXT_ALIGN_CENTER)

	-- ROUND TIMER, next to the role text - swaps to haste-mode/overtime display when active
	local is_haste = (HasteMode and HasteMode()) and round_state == ROUND_ACTIVE
	local is_traitor = (client.IsActiveTraitor and client:IsActiveTraitor()) or false
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()

	local time_text
	local font = "TimeLeft"
	local color = COLOR_WHITE
	local rx = x + margin + 170 * SX
	local ry = traitor_y + 3 * SY

	if is_haste then
		local hastetime = GetGlobalFloat("ttt_haste_end", 0) - CurTime()
		if hastetime < 0 then
			if (not is_traitor) or (math.ceil(CurTime()) % 7 <= 2) then
				time_text = L.overtime or "OVERTIME"
				font = "Trebuchet18"
				ry = ry + 5 * SY
				rx = rx - 3 * SX
			else
				time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
				color = COLOR_RED
			end
		else
			local t = hastetime
			if is_traitor and math.ceil(CurTime()) % 6 < 2 then
				t = endtime
				color = COLOR_RED
			end
			time_text = util.SimpleTime(math.max(0, t), "%02i:%02i")
		end
	else
		time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	end

	draw.SimpleText(time_text, font, rx + 2 * SX, ry + 2 * SY, COLOR_BLACK)
	draw.SimpleText(time_text, font, rx, ry, color)

	if is_haste then
		draw.SimpleText(L.hastemode or "HASTE MODE", "TabLarge", x + margin + 165 * SX, traitor_y - 8 * SY)
	end
end)
