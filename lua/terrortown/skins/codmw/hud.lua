-- Town of Terror - CoD:MW HUD Skin (CLIENT) - ported from codmw hud's HUDPaint: gradient-poly health/armor triangles, tick-mark ammo bar (falls back to a solid bar past 50 rounds), and the decorative compass arcs, DarkRP money line dropped (not applicable here), viewpunch-on-damage from component3codhud.lua skipped (a gameplay/feel change, not a HUD visual, and no other skin touches player control feel). Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size since GMod won't resize an existing font - forces a real new object per resolution
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.Stat = "MW_TOT_Stat" .. suffix
	font_names.Weapon = "MW_TOT_Weapon" .. suffix
	font_names.Timer = "MW_TOT_Timer" .. suffix

	surface.CreateFont(font_names.Stat, {font = "bankgothic md bt medium", size = math.Round(38 * sy), weight = 400})
	surface.CreateFont(font_names.Weapon, {font = "bankgothic md bt medium", size = math.Round(40 * sy), weight = 400})
	surface.CreateFont(font_names.Timer, {font = "bankgothic md bt medium", size = math.Round(32 * sy), weight = 400})

	fonts_built_for_h = ScrH()
end

local mat_gradient = Material("gui/gradient")

-- rx/ry scale independently so the arc stays a true circle instead of warping on ultrawide/non-16:9
local function DrawArc(cx, cy, rx, ry, start_deg, end_deg)
	local segment_dist = 360 / (2 * math.pi * rx / 2)
	for a = start_deg, end_deg - segment_dist, segment_dist do
		local x1, y1 = cx + math.cos(math.rad(a)) * rx, cy - math.sin(math.rad(a)) * ry
		local x2, y2 = cx + math.cos(math.rad(a + segment_dist)) * rx, cy - math.sin(math.rad(a + segment_dist)) * ry
		surface.DrawLine(x1, y1, x2, y2)
		surface.DrawLine(x1 + 1, y1, x2, y2 + 1)
		surface.DrawLine(x1 + 2, y1, x2, y2 + 2)
	end
end

TOT_RegisterHUDSkin("codmw", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local ypos = h - 75 * SY

	local hp = client:Health()
	local maxhp = math.max(client:GetMaxHealth(), 1)
	local HP_WEDGE_LEN = 200 * SX -- white health wedge's max pixel length at full HP
	local hp_len = math.min((hp / maxhp) * HP_WEDGE_LEN, HP_WEDGE_LEN)

	local armor = client:Armor()
	local armor_len = (armor / 100) * 140 * SX -- blue armor wedge's max pixel length at 100 armor

	-- HEALTH WEDGE (white slanted bar)
	surface.SetMaterial(mat_gradient)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.DrawPoly({
		{x = 188 * SX, y = ypos, u = 0.1, v = 0},
		{x = hp_len + 190 * SX, y = ypos, u = 0, v = 0},
		{x = hp_len + 190 * SX, y = ypos + 13 * SY, u = 0, v = 0},
		{x = 190 * SX, y = ypos + 13 * SY, u = 0.5, v = 0.5}
	})

	-- OVERHEAL: white wedge is already maxed at 100% HP, so the extra continues as its own capped gold wedge
	if hp > maxhp then
		local overheal_len = math.min(((hp - maxhp) / maxhp) * HP_WEDGE_LEN, HP_WEDGE_LEN)
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.DrawPoly({
			{x = hp_len + 190 * SX, y = ypos, u = 0.1, v = 0},
			{x = hp_len + overheal_len + 190 * SX, y = ypos, u = 0, v = 0},
			{x = hp_len + overheal_len + 190 * SX, y = ypos + 13 * SY, u = 0, v = 0},
			{x = hp_len + 190 * SX, y = ypos + 13 * SY, u = 0.5, v = 0.5}
		})
	end

	-- ARMOR WEDGE (blue slanted bar, sits just below the health wedge)
	surface.SetDrawColor(80, 150, 255, 255)
	surface.DrawPoly({
		{x = 190 * SX, y = ypos + 19 * SY, u = 0.2, v = 0},
		{x = armor_len + 210 * SX, y = ypos + 19 * SY, u = 0, v = 0},
		{x = armor_len + 204 * SX, y = ypos + 32 * SY, u = 0, v = 0},
		{x = 190 * SX, y = ypos + 32 * SY, u = 0.5, v = 0.5}
	})

	-- LONG HORIZONTAL DIVIDER LINE under the health/armor wedges
	local linelegthl = w - 580 * SX
	local linelegthr = w - 50 * SX
	surface.SetDrawColor(200, 200, 200, 255)
	surface.DrawLine(linelegthl, ypos + 18 * SY, linelegthr, ypos + 18 * SY)
	surface.DrawLine(linelegthl, ypos + 19 * SY, linelegthr, ypos + 19 * SY)
	surface.DrawLine(linelegthl, ypos + 20 * SY, linelegthr, ypos + 20 * SY)

	-- HP NUMBER (white) and ARMOR NUMBER (light blue)
	draw.SimpleText(math.ceil(hp), font_names.Stat, 225 * SX, h - 95 * SY, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(math.ceil(armor), font_names.Stat, 225 * SX, h - 50 * SY, Color(180, 200, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	local round_state = GAMEMODE.round_state
	local role_text
	if round_state == ROUND_ACTIVE then
		role_text = string.upper(role_data.name)
	else
		local roundstate_string = {
			[ROUND_WAIT] = "round_wait",
			[ROUND_PREP] = "round_prep",
			[ROUND_ACTIVE] = "round_active",
			[ROUND_POST] = "round_post"
		}
		role_text = string.upper(L[roundstate_string[round_state]])
	end

	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")

	-- ROUND TIMER (white, top) and ROLE NAME (role-colored, above the timer)
	draw.SimpleText(time_text, font_names.Timer, 120 * SX, h - 170 * SY, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(role_text, font_names.Timer, 120 * SX, h - 200 * SY, role_data.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- DECORATIVE ARC in the bottom-left corner (cx, cy, radius, start angle, end angle) - purely visual, no gameplay info
	surface.SetDrawColor(200, 200, 200, 255)
	DrawArc(71 * SX, h - 40 * SY, 120 * SX, 120 * SY, 0, 130)

	local wep = client:GetActiveWeapon()
	if not IsValid(wep) then return end

	local clip = wep:Clip1()
	local clip2 = wep:Clip2()
	local reserve = client:GetAmmoCount(wep:GetPrimaryAmmoType())
	local reserve2 = client:GetAmmoCount(wep:GetSecondaryAmmoType())

	-- WEAPON NAME, right-aligned above everything else in this section
	local middleofline = linelegthr + linelegthl
	draw.SimpleText(string.upper(LANG.TryTranslation(wep:GetPrintName() or "")), font_names.Weapon, middleofline / 2, h - 110 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if clip >= 0 then
		-- PRIMARY CLIP / RESERVE numbers, sit just above the tick bar
		draw.SimpleText(reserve, font_names.Weapon, w - 125 * SX, h - 93 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)
		draw.SimpleText(clip, font_names.Weapon, w - 155 * SX, h - 93 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)
		draw.SimpleText("/", font_names.Weapon, w - 140 * SX, h - 74 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local max_clip = wep:GetMaxClip1()
		if clip <= 50 and max_clip <= 50 then
			-- TICK BAR: one line per bullet in the clip (only used when clip is 50 rounds or fewer)
			for i = 1, clip do
				local x = w - 220 * SX - i * 7 * SX
				surface.DrawLine(x, ypos - 8 * SY, x, ypos + 15 * SY)
				surface.DrawLine(x - 1, ypos - 8 * SY, x - 1, ypos + 15 * SY)
				surface.DrawLine(x - 2, ypos - 8 * SY, x - 2, ypos + 15 * SY)
			end
		elseif max_clip > 0 then
			-- SOLID FALLBACK BAR: used instead of ticks when the clip is bigger than 50 rounds
			local bar_len = clip * 280 * SX / max_clip
			surface.DrawRect(w - 250 * SX - bar_len, ypos - 8 * SY, bar_len, 20 * SY)
		end
	end

	-- SECONDARY CLIP / RESERVE numbers, only shown for weapons that actually define a second clip
	if clip2 >= 0 and wep.Secondary and (wep.Secondary.ClipSize or 0) > 0 then
		draw.SimpleText(clip2, font_names.Weapon, w - 155 * SX, h - 60 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_RIGHT)
		draw.SimpleText(reserve2, font_names.Weapon, w - 125 * SX, h - 60 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_LEFT)
		draw.SimpleText("/", font_names.Weapon, w - 140 * SX, h - 40 * SY, Color(200, 200, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)
