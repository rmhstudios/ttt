-- Town of Terror - Payday TargetID Skin (CLIENT) - ported from oldttthudthing's ttthud.lua target ID overlay, role colors generic instead of hardcoded strings. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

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

local mat_white = Material("vgui/white")
local mat_health_small = Material("vgui/tot/skins/payday/fc_ttthud_health_small.png")
local mat_armor_small = Material("vgui/tot/skins/payday/fc_ttthud_armor_small.png")

local col_innocent = Color(170, 225, 100, 200)
local col_traitor = Color(205, 60, 40, 200)
local col_detective = Color(115, 180, 200, 200)
local col_round = Color(200, 200, 200, 200)

local function clamp(v) if v > 1 then return 1 end return v end

local function NiceUV(x, y, w, h, perc)
	local tbl = {}
	table.insert(tbl, {x = x, y = y, u = 0.5, v = 0.5})

	if perc >= 315 then
		table.insert(tbl, {x = x + w - clamp((perc - 315) / 45) * w, y = y - h, u = 1 - clamp((perc - 315) / 45) / 2, v = 0})
	end
	if perc >= 225 then
		table.insert(tbl, {x = x + w, y = y + h - clamp((perc - 225) / 90) * h * 2, u = 1, v = 1 - clamp((perc - 225) / 90)})
	end
	if perc >= 135 then
		table.insert(tbl, {x = x - w + clamp((perc - 135) / 90) * h * 2, y = y + h, u = clamp((perc - 135) / 90), v = 1})
	end
	if perc >= 45 then
		table.insert(tbl, {x = x - w, y = y - h + clamp((perc - 45) / 90) * h * 2, u = 0, v = clamp((perc - 45) / 90)})
	end

	table.insert(tbl, {x = x - clamp(perc / 45) * w, y = y - h, u = 0.5 - clamp(perc / 45) / 2, v = 0})
	table.insert(tbl, {x = x, y = y - h, u = 0.5, v = 0})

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

local minimalist = CreateConVar("ttt_minimal_targetid", "0", FCVAR_ARCHIVE)
local ring_tex = surface.GetTextureID("effects/select_ring")

local ClassHint = {
	prop_ragdoll = {
		name = "corpse",
		hint = "corpse_hint",
		fmt = function(ent, txt) return LANG.GetParamTranslation(txt, {usekey = Key("+use", "USE")}) end
	}
}

local function TargetColor(ent)
	local role_data = GetTOTRole(ent:GetRole())
	if role_data then return role_data.color end
	if LocalPlayer():IsTraitor() and ent:IsTraitor() then return col_traitor end
	if ent:IsDetective() then return col_detective end
	return col_innocent
end

TOT_RegisterTargetIDSkin("payday", function(self)
	local client = LocalPlayer()
	local L = LANG.GetUnsafeLanguageTable()

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY - circle sizes use SY to stay round

	if fonts_built_for_h ~= h then BuildFonts() end

	local trace = client:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	if not IsValid(ent) or ent.NoTarget then return end

	local target_traitor, target_detective = false, false
	local text, color = nil, COLOR_WHITE

	if IsValid(ent:GetNWEntity("ttt_driver", nil)) then
		ent = ent:GetNWEntity("ttt_driver", nil)
		if ent == client then return end
	end

	local cls = ent:GetClass()
	local minimal = minimalist:GetBool()
	local hint = (not minimal) and (ent.TargetIDHint or ClassHint[cls])

	if ent:IsPlayer() then
		if ent:GetNWBool("disguised", false) then
			if client:IsTraitor() or client:IsSpec() then
				text = ent:Nick() .. L.target_disg
			else
				return
			end
			color = COLOR_RED
		else
			text = ent:Nick()
		end

		if client:IsTraitor() and GAMEMODE.round_state == ROUND_ACTIVE then
			target_traitor = ent:IsTraitor()
		end
		target_detective = ent:IsDetective()
	elseif cls == "prop_ragdoll" then
		if CORPSE.GetPlayerNick(ent, false) == false then return end

		if CORPSE.GetFound(ent, false) or not DetectiveMode() then
			text = CORPSE.GetPlayerNick(ent, "A Terrorist")
		else
			text = L.target_unid
			color = COLOR_YELLOW
		end
	elseif not hint then
		return
	end

	local y = h * 0.5

	-- SELECT-RING ICON, over traitor/detective targets
	if target_traitor or target_detective then
		surface.SetTexture(ring_tex)
		surface.SetDrawColor(target_traitor and Color(255, 0, 0, 200) or Color(0, 0, 255, 220))
		surface.DrawTexturedRect(w * 0.5 - 32 * SY, y - 32 * SY, 64 * SY, 64 * SY)
	end

	y = y + 30 * SY

	-- NAME PILL with a role-colored circular indicator
	if text then
		surface.SetFont(font_name)
		local tw1, th1 = surface.GetTextSize(string.upper(text))
		local width = tw1 + 32 * SX

		surface.SetDrawColor(0, 0, 0, 200)
		surface.SetMaterial(mat_white)
		DrawCorrectPoly(CreateBorderedCircle((w - width) / 2 + 14 * SX, h / 2 + 44 * SY, 10 * SY, 10 * SY, 100, 20))

		surface.SetDrawColor(ent:IsPlayer() and TargetColor(ent) or col_round)
		DrawCorrectPoly(CreateBorderedCircle((w - width) / 2 + 14 * SX, h / 2 + 44 * SY, 8 * SY, 8 * SY, 100, 20))

		draw.RoundedBox(2, (w - width) / 2 + 26 * SX, h / 2 + 34 * SY, tw1 + 4 * SX, th1, Color(0, 0, 0, 200))
		draw.SimpleText(string.upper(text), font_name, (w - width) / 2 + 28 * SX, h / 2 + 44 * SY, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	if minimal then return end

	surface.SetFont(font_name)

	local h_karma, h_hint, h_karma_color, h_hint_color = "", "", Color(255, 255, 255, 200), Color(255, 255, 255, 200)

	if ent:IsPlayer() and KARMA.IsEnabled() then
		local ktext, cl = util.KarmaToString(ent:GetBaseKarma())
		h_karma = L[ktext]
		h_karma_color = cl
	end

	if hint and hint.hint then
		h_hint = hint.fmt and hint.fmt(ent, hint.hint) or (LANG.GetRawTranslation(hint.hint) or hint.hint)
	elseif ent:IsPlayer() and ent.sb_tag then
		h_hint = LANG.GetTranslation(ent.sb_tag.txt) or ""
		h_hint_color = ent.sb_tag.color
	end

	local tw1 = surface.GetTextSize(string.upper(h_karma))
	local tw2 = surface.GetTextSize(string.upper(h_hint))
	local addw, addh = 0, 0

	if ent:IsPlayer() and ent:Alive() then
		addw, addh = 48 * SX, 24 * SY
	end

	-- KARMA / HINT PILL, and (while alive) HP/ARMOR pie icons below the name
	local width = math.max(tw1, tw2) + 4 * SX + addw
	draw.RoundedBox(2, (w - width) / 2, h / 2 + 58 * SY, width, 24 * SY + addh, Color(0, 0, 0, 200))

	if ent:IsPlayer() and ent:Alive() then
		local y1, y2 = h / 2 + 70 * SY, h / 2 + 94 * SY
		if h_karma == "" then y2 = h / 2 + 82 * SY end
		if h_hint == "" then y1 = h / 2 + 82 * SY end

		draw.SimpleText(string.upper(h_karma), font_name, (w - width) / 2 + 48 * SX, y1, h_karma_color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(string.upper(h_hint), font_name, (w - width) / 2 + 48 * SX, y2, h_hint_color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		surface.SetMaterial(mat_health_small)
		surface.SetDrawColor(160, 205, 95, 200)
		surface.DrawPoly(NiceUV((w - width) / 2 + 24 * SX, h / 2 + 82 * SY, 32 * SY, 32 * SY, math.Clamp(ent:Health(), 0, 100) / 100 * 360))

		if ent:Armor() > 0 then
			surface.SetMaterial(mat_armor_small)
			surface.SetDrawColor(255, 255, 255, 200)
			surface.DrawPoly(NiceUV((w - width) / 2 + 24 * SX, h / 2 + 82 * SY, 32 * SY, 32 * SY, math.Clamp(ent:Armor(), 0, 100) / 100 * 360))
		end
	else
		draw.SimpleText(string.upper(h_hint), font_name, w * 0.5, h / 2 + 70 * SY, h_hint_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)
