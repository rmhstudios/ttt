-- Town of Terror - Anoldie HUD Skin (CLIENT) - ported from paydayhud's pd2v2.lua, role colors generic instead of hardcoded 0/1/2, ammo shown as plain text instead of per-digit fade (font referenced as "Tenby Five" in the source but only "Aero Matics Display" was actually bundled with it, using that instead). Tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size since GMod won't resize an existing font - duplicated harmlessly across anoldie's other skin files since CreateFont no-ops on identical params
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.F16 = "PD2_16" .. suffix
	font_names.F20 = "PD2_20" .. suffix
	font_names.F24 = "PD2_24" .. suffix

	surface.CreateFont(font_names.F16, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(23 * sy)})
	surface.CreateFont(font_names.F20, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(32.5 * sy)})
	surface.CreateFont(font_names.F24, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(39 * sy)})

	fonts_built_for_h = ScrH()
end

local mat_white = Material("vgui/white")
local col_back = Color(0, 0, 0, 175)
local col_text_white = Color(255, 255, 255, 200)
local col_text_fade = Color(255, 255, 255, 50)

local function CreateBorderedCircle(x, y, size, border, perc, addrot, parts)
	local sin, cos, rad = math.sin, math.cos, math.rad
	parts = parts or 100

	local tbl = {}
	local onerad = rad(360) / parts
	local fixpos = rad(90)
	local ret = false
	local ending = perc * 3.6 * (parts / 360)
	local innersize = size - border
	local i = 0

	if addrot ~= nil then fixpos = fixpos + rad(addrot) end

	while true do
		if not ret then
			table.insert(tbl, {x = x - cos(i * onerad - fixpos) * innersize, y = y + sin(i * onerad - fixpos) * innersize})
			i = i + 1
			if i > ending then
				ret = true
				i = i - 1
			end
		else
			table.insert(tbl, {x = x - cos(i * onerad - fixpos) * size, y = y + sin(i * onerad - fixpos) * size})
			i = i - 1
			if i < 0 then
				table.insert(tbl, {x = x + cos(fixpos) * size, y = y + sin(fixpos) * size})
				break
			end
		end
	end

	return tbl
end

local function DrawPoly(tbl)
	local len = #tbl
	for i = 1, #tbl do
		surface.DrawPoly({tbl[i], tbl[len - (i - 1)], tbl[len - i]})
		surface.DrawPoly({tbl[i], tbl[i + 1], tbl[len - i]})
	end
end

local col_innocent = Color(200, 255, 150, 220)
local col_traitor = Color(255, 100, 100, 220)
local col_detective = Color(100, 200, 255, 220)

local function RoleColor(role, role_data)
	if role_data then return role_data.color end
	if role == ROLE_TRAITOR then return col_traitor end
	if role == ROLE_DETECTIVE then return col_detective end
	return col_innocent
end

local lerp_mid = 0
local mid_mode = 0

TOT_RegisterHUDSkin("anoldie", function(client, role_data)
	local role = client:GetRole()
	local role_col = RoleColor(role, role_data)
	local role_name = role_data and role_data.name or (role == ROLE_TRAITOR and "TRAITOR") or (role == ROLE_DETECTIVE and "DETECTIVE") or "INNOCENT"

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY - circle sizes use SY to stay round

	if fonts_built_for_h ~= h then BuildFonts() end

	local left_x, left_y = 72 * SX, h - 120 * SY

	-- ROLE INDICATOR DOT + NAME PILL
	draw.RoundedBox(10, left_x, left_y, 20 * SX, 20 * SY, col_back)
	draw.RoundedBox(8, left_x + 2 * SX, left_y + 2 * SY, 16 * SX, 16 * SY, role_col)

	surface.SetFont(font_names.F16)
	local tw = surface.GetTextSize(role_name)

	surface.SetDrawColor(col_back)
	surface.DrawRect(left_x + 24 * SX, left_y, tw + 4 * SX, 20 * SY)

	draw.SimpleText(role_name, font_names.F16, left_x + 26 * SX + tw / 2, left_y + 9 * SY, role_col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- HEALTH PIE, square backdrop with a circular fill
	surface.SetDrawColor(col_back)
	surface.DrawRect(left_x, left_y + 24 * SY, 72 * SX, 72 * SY)

	-- OVERHEAL: CreateBorderedCircle treats perc as 0-100 and would wrap/double-fill past max, so cap it and show extra as a gold ring behind the fill
	local health = client:Health()
	local max_hp = client:GetMaxHealth()
	local fill_pct = math.min(health / max_hp, 1) * 100
	if health > max_hp then
		local glow = CreateBorderedCircle(left_x + 36 * SX, left_y + 60 * SY, 35 * SY, 8 * SY, 100, 0, 64)
		surface.SetMaterial(mat_white)
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		DrawPoly(glow)
	end

	local tab = CreateBorderedCircle(left_x + 36 * SX, left_y + 60 * SY, 32 * SY, 8 * SY, fill_pct, 0, 64)
	surface.SetMaterial(mat_white)
	surface.SetDrawColor(col_innocent)
	DrawPoly(tab)

	draw.SimpleText(health, font_names.F20, left_x + 36 * SX, left_y + 60 * SY, col_text_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- AMMO PANEL (clip/reserve numbers, disguise toggle text)
	local wep = client:GetActiveWeapon()
	if IsValid(wep) then
		local clip = wep:Clip1()

		surface.SetDrawColor(col_back)
		surface.DrawRect(left_x + 76 * SX, left_y + 24 * SY, 108 * SX, 34 * SY)

		if clip ~= -1 then
			local tot = client:GetAmmoCount(wep:GetPrimaryAmmoType())
			draw.SimpleText(string.format("%03d", clip), font_names.F24, left_x + 105 * SX, left_y + 40 * SY, col_text_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(string.format("%03d", tot), font_names.F20, left_x + 158 * SX, left_y + 43 * SY, col_text_fade, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if client:HasEquipmentItem(EQUIP_DISGUISE) then
			if client:GetNWBool("disguised", false) then
				draw.SimpleText("DISGUISE ON", font_names.F16, left_x + 79 * SX, left_y + 62 * SY, col_text_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			else
				draw.SimpleText("DISGUISE OFF", font_names.F16, left_x + 79 * SX, left_y + 62 * SY, col_text_fade, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			end
		end
	end

	local round_state = GAMEMODE.round_state
	local is_haste = (HasteMode and HasteMode()) and round_state == ROUND_ACTIVE
	local is_traitor = (client.IsActiveTraitor and client:IsActiveTraitor()) or false
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()

	local clock = ""
	local tcol = col_text_white

	mid_mode = 0

	if is_haste then
		local hastetime = GetGlobalFloat("ttt_haste_end", 0) - CurTime()
		if hastetime < 0 then
			mid_mode = 1
			clock = "OVERTIME"
			if is_traitor then
				clock = clock .. " " .. util.SimpleTime(math.max(0, endtime), "%02i:%02i")
			end
		else
			local t = hastetime
			if is_traitor and math.ceil(CurTime()) % 6 < 2 then
				t = endtime
				tcol = Color(255, 100, 100, 200)
			end
			clock = util.SimpleTime(math.max(0, t), "%02i:%02i")
		end
	else
		clock = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	end

	if mid_mode == 0 and lerp_mid > 0 then
		lerp_mid = math.Clamp(lerp_mid - FrameTime() * 0.75, 0, 1)
	elseif mid_mode == 1 and lerp_mid < 1 then
		lerp_mid = math.Clamp(lerp_mid + FrameTime() * 0.75, 0, 1)
	end

	-- ROUND TIMER PILL, top-center - widens to fit "OVERTIME hh:mm" and flashes yellow during overtime
	local mid_x, mid_y = w / 2, 24 * SY

	surface.SetFont(font_names.F20)
	local cw = surface.GetTextSize(clock)
	local boxw = math.Clamp(cw + 20 * SX, 24 * SX, 300 * SX)

	surface.SetDrawColor(col_back)
	surface.DrawRect(mid_x - boxw / 2, mid_y, boxw, 41 * SY)

	local col = lerp_mid > 0.5 and Color(255, 255, 0, 200) or col_text_white
	draw.SimpleText(clock, font_names.F20, mid_x, mid_y + 20 * SY, lerp_mid > 0.5 and col or tcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
