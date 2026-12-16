-- Town of Terror - Payday HUD Skin (CLIENT) - ported from oldttthudthing's ttthud.lua (FC_HUD), role colors generic instead of hardcoded strings, config toggles baked to the source's own defaults (all off). Tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size since GMod won't resize an existing font - duplicated harmlessly across payday's other skin files since CreateFont no-ops on identical params
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.F20 = "FC_HUD_20" .. suffix
	font_names.F30 = "FC_HUD_30" .. suffix
	font_names.F40 = "FC_HUD_40" .. suffix

	surface.CreateFont(font_names.F20, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(20 * sy)})
	surface.CreateFont(font_names.F30, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(30 * sy)})
	surface.CreateFont(font_names.F40, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(40 * sy)})

	fonts_built_for_h = ScrH()
end

local mat_white = Material("vgui/white")
local mat_health = Material("vgui/tot/skins/payday/fc_ttthud_health.png")
local mat_armor = Material("vgui/tot/skins/payday/fc_ttthud_armor.png")

local col_innocent = Color(170, 225, 100, 200)
local col_traitor = Color(205, 60, 40, 200)
local col_detective = Color(115, 180, 200, 200)

local function RoleColor(role, role_data)
	if role_data then return role_data.color end
	if role == ROLE_TRAITOR then return col_traitor end
	if role == ROLE_DETECTIVE then return col_detective end
	return col_innocent
end

local function clamp(v) if v > 1 then return 1 end return v end

local function NiceUV(x, y, w, h, perc)
	local tbl = {}
	table.insert(tbl, {x = x, y = y, u = 0.5, v = 0.5})
	table.insert(tbl, {x = x, y = y - h, u = 0.5, v = 0})

	if perc > 45 then
		table.insert(tbl, {x = x + w, y = y - h, u = 1, v = 0})
	else
		table.insert(tbl, {x = x + perc / 45 * w, y = y - h, u = 0.5 + clamp(perc / 45) / 2, v = 0})
		return tbl
	end

	perc = perc - 45
	if perc > 90 then
		table.insert(tbl, {x = x + w, y = y + h, u = 1, v = 1})
	else
		table.insert(tbl, {x = x + w, y = y - h + perc / 90 * h * 2, u = 1, v = clamp(perc / 90)})
		return tbl
	end

	perc = perc - 90
	if perc > 90 then
		table.insert(tbl, {x = x - w, y = y + h, u = 0, v = 1})
	else
		table.insert(tbl, {x = x + w - perc / 90 * h * 2, y = y + h, u = 1 - clamp(perc / 90), v = 1})
		return tbl
	end

	perc = perc - 90
	if perc > 90 then
		table.insert(tbl, {x = x - w, y = y - h, u = 0, v = 0})
	else
		table.insert(tbl, {x = x - w, y = y + h - perc / 90 * h * 2, u = 0, v = 1 - clamp(perc / 90)})
		return tbl
	end

	perc = perc - 90
	table.insert(tbl, {x = x - w + perc / 45 * w, y = y - h, u = clamp(perc / 45) / 2, v = 0})
	return tbl
end

local function CreateBorderedCircle(x, y, size, border, perc, parts)
	local sin, cos, rad = math.sin, math.cos, math.rad
	parts = parts or 100

	local tbl = {}
	local onerad = rad(360) / parts
	local fixpos = rad(90)
	local ret = false
	local ending = perc * 3.6 * (parts / 360)
	local innersize = size - border
	local i = 0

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

local function DrawCorrectPoly(tbl)
	local len = #tbl
	for i = 1, #tbl do
		surface.DrawPoly({tbl[i], tbl[len - (i - 1)], tbl[len - i]})
		surface.DrawPoly({tbl[i], tbl[i + 1], tbl[len - i]})
	end
end

TOT_RegisterHUDSkin("payday", function(client, role_data)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY - circle sizes use SY to stay round
	local y = h
	local role = client:GetRole()

	if fonts_built_for_h ~= h then BuildFonts() end

	-- HEALTH CIRCLE BACKDROP (bottom-left square panel)
	surface.SetMaterial(mat_white)
	draw.RoundedBox(2, 20 * SX, y - 114 * SY, 94 * SX, 94 * SY, Color(0, 0, 0, 200))

	local health = client:Health()

	-- OVERHEAL: pie's already a full circle at 100%, so a gold ring drawn just behind it peeks out as a border
	if health > client:GetMaxHealth() then
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.SetMaterial(mat_health)
		surface.DrawPoly(NiceUV(67 * SX, y - 67 * SY, 70 * SY, 70 * SY, 360))
	end

	-- HEALTH PIE (red/green/innocent-traitor tinted wedge) and optional ARMOR RING overlay
	surface.SetDrawColor(255, 0, 0, 200)
	surface.SetMaterial(mat_health)
	local parts = NiceUV(67 * SX, y - 67 * SY, 64 * SY, 64 * SY, math.Clamp(health, 0, 100) / 100 * 360)
	if health >= 25 then
		surface.SetDrawColor(col_innocent)
	else
		surface.SetDrawColor(col_traitor)
	end
	surface.DrawPoly(parts)

	if client:HasEquipment(EQUIP_ARMOR) then
		local aparts = NiceUV(67 * SX, y - 67 * SY, 64 * SY, 64 * SY, 360)
		surface.SetMaterial(mat_armor)
		surface.SetDrawColor(255, 255, 255, 200)
		surface.DrawPoly(aparts)
	end

	-- HP NUMBER, centered in the pie
	draw.SimpleText(health, font_names.F40, 67 * SX, y - 67 * SY, Color(255, 255, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- TIMER PILL, to the right of the health circle
	draw.RoundedBoxEx(2, 118 * SX, y - 114 * SY, 20 * SX, 30 * SY, Color(255, 255, 255, 200), true, false, true, false)
	draw.RoundedBoxEx(2, 138 * SX, y - 114 * SY, 120 * SX, 30 * SY, Color(0, 0, 0, 200), false, true, false, true)

	local round_state = GAMEMODE.round_state
	local is_haste = (HasteMode and HasteMode()) and round_state == ROUND_ACTIVE
	local is_traitor = (client.IsActiveTraitor and client:IsActiveTraitor()) or false

	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local text, color = nil, Color(255, 255, 255, 200)

	if is_haste then
		local hastetime = GetGlobalFloat("ttt_haste_end", 0) - CurTime()
		if hastetime < 0 then
			if (not is_traitor) or (math.ceil(CurTime()) % 7 <= 2) then
				text = L.overtime or "OVERTIME"
			else
				text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
				color = Color(255, 0, 0, 200)
			end
		else
			local t = hastetime
			if is_traitor and math.ceil(CurTime()) % 6 < 2 then
				t = endtime
				color = Color(255, 0, 0, 200)
			end
			text = util.SimpleTime(math.max(0, t), "%02i:%02i")
		end
	else
		text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	end

	draw.SimpleText(text, font_names.F30, 198 * SX, y - 99 * SY, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- CREDITS PILL, below the timer pill
	local y2 = 0
	draw.RoundedBoxEx(2, 138 * SX, y - 82 * SY + y2, 120 * SX, 30 * SY, Color(0, 0, 0, 200), false, true, false, true)
	draw.RoundedBoxEx(2, 118 * SX, y - 82 * SY + y2, 20 * SX, 30 * SY, Color(255, 255, 255, 200), true, false, true, false)
	draw.SimpleText("$", font_names.F20, 128 * SX, y - 67 * SY + y2, Color(0, 0, 0, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(client:GetCredits() .. " CREDITS", font_names.F30, 198 * SX, y - 67 * SY + y2, Color(255, 255, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	y2 = 32 * SY

	-- AMMO PILL, below the credits pill (only for weapons that actually have a clip)
	local wep = client:GetActiveWeapon()
	if IsValid(wep) and wep.Primary then
		local clip = wep:Clip1() or 0
		if clip ~= -1 then
			local max = wep.Primary.ClipSize or 0
			local inv = wep:Ammo1() or 0

			draw.RoundedBoxEx(2, 138 * SX, y - 82 * SY + y2, 120 * SX, 30 * SY, Color(0, 0, 0, 200), false, true, false, true)

			local col1, col2 = Color(255, 255, 255, 200), Color(255, 255, 255, 200)
			if clip == 0 then col1 = Color(200, 20, 20, 200)
			elseif max > 0 and clip / max <= 0.25 then col1 = Color(200, 200, 20, 200) end
			if inv == 0 then col2 = Color(200, 20, 20, 200) end

			local clip_s = clip < 10 and ("0" .. clip) or tostring(clip)
			local inv_s = inv < 10 and ("0" .. inv) or tostring(inv)

			draw.SimpleText("+", font_names.F30, 198 * SX, y - 67 * SY + y2, Color(255, 255, 255, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(clip_s, font_names.F30, 190 * SX, y - 67 * SY + y2, col1, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText(inv_s, font_names.F30, 208 * SX, y - 67 * SY + y2, col2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			draw.RoundedBoxEx(2, 118 * SX, y - 82 * SY + y2, 20 * SX, 30 * SY, Color(255, 255, 255, 200), true, false, true, false)
		end
	end

	y = y - 130 * SY

	-- ROLE NAME PILL with a circular role-colored indicator (top-left, above the health/timer stack)
	local t = L[roundstate_string[round_state]]
	local col = Color(200, 200, 200, 200)

	if round_state == ROUND_ACTIVE and client:Alive() and client:Team() ~= TEAM_SPECTATOR then
		t = role_data and role_data.name or L[client:GetRoleStringRaw()]
		col = RoleColor(role, role_data)
	end

	surface.SetDrawColor(0, 0, 0, 200)
	surface.SetMaterial(mat_white)
	local ring = CreateBorderedCircle(30 * SX, y, 10 * SY, 10 * SY, 100, 20)
	DrawCorrectPoly(ring)

	surface.SetDrawColor(col)
	local ring2 = CreateBorderedCircle(30 * SX, y, 8 * SY, 8 * SY, 100, 20)
	DrawCorrectPoly(ring2)

	surface.SetFont(font_names.F20)
	local tw = surface.GetTextSize(string.upper(t))

	draw.RoundedBox(2, 48 * SX, y - 10 * SY, tw + 8 * SX, 20 * SY, Color(0, 0, 0, 200))
	draw.SimpleText(string.upper(t), font_names.F20, 52 * SX, y, Color(255, 255, 255, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)
