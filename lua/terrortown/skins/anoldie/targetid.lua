-- Town of Terror - Anoldie TargetID Skin (CLIENT) - ported from paydayhud's pd2v2.lua GAMEMODE:HUDDrawTargetID. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution. DrawPropSpecLabels projects world positions to screen space itself, so it needs no scaling

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size, same scheme as anoldie/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_name = nil
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	font_name = "PD2_16_" .. font_slot
	surface.CreateFont(font_name, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(23 * sy)})
	fonts_built_for_h = ScrH()
end

local col_back = Color(0, 0, 0, 175)
local col_text_white = Color(255, 255, 255, 200)

local minimalist = CreateConVar("ttt_minimal_targetid", "0", FCVAR_ARCHIVE)
local magnifier_mat = Material("icon16/magnifier.png")
local ring_tex = surface.GetTextureID("effects/select_ring")
local rag_color = Color(200, 200, 200, 255)

local function DrawPropSpecLabels(client)
	if (not client:IsSpec()) and (GetRoundState() ~= ROUND_POST) then return end

	surface.SetFont("TabLarge")

	for _, ply in pairs(player.GetAll()) do
		local scrpos
		if ply:IsSpec() then
			surface.SetTextColor(220, 200, 0, 120)
			local tgt = ply:GetObserverTarget()
			scrpos = (IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == ply) and tgt:GetPos():ToScreen() or nil
		else
			local _, healthcolor = util.HealthToString(ply:Health())
			surface.SetTextColor(healthcolor)
			scrpos = ply:EyePos()
			scrpos.z = scrpos.z + 20
			scrpos = scrpos:ToScreen()
		end

		if scrpos and not IsOffScreen(scrpos) then
			local text = ply:Nick()
			local w = surface.GetTextSize(text)
			surface.SetTextPos(scrpos.x - w / 2, scrpos.y)
			surface.DrawText(text)
		end
	end
end

local ClassHint = {
	prop_ragdoll = {
		name = "corpse",
		hint = "corpse_hint",
		fmt = function(ent, txt) return LANG.GetParamTranslation(txt, {usekey = Key("+use", "USE")}) end
	}
}

TOT_RegisterTargetIDSkin("anoldie", function(self)
	local client = LocalPlayer()
	local L = LANG.GetUnsafeLanguageTable()

	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY - circle sizes use SY to stay round

	if fonts_built_for_h ~= h then BuildFonts() end

	DrawPropSpecLabels(client)

	local trace = client:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	if not IsValid(ent) or ent.NoTarget then return end

	local target_traitor, target_detective, target_corpse = false, false, false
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
			client.last_id = nil
			if client:IsTraitor() or client:IsSpec() then
				text = ent:Nick() .. L.target_disg
			else
				return
			end
			color = COLOR_RED
		else
			text = ent:Nick()
			client.last_id = ent
		end

		if minimal then _, color = util.HealthToString(ent:Health()) end

		if client:IsTraitor() and GAMEMODE.round_state == ROUND_ACTIVE then
			target_traitor = ent:IsTraitor()
		end
		target_detective = ent:IsDetective()
	elseif cls == "prop_ragdoll" then
		if CORPSE.GetPlayerNick(ent, false) == false then return end
		target_corpse = true

		if CORPSE.GetFound(ent, false) or not DetectiveMode() then
			text = CORPSE.GetPlayerNick(ent, "A Terrorist")
		else
			text = L.target_unid
			color = COLOR_YELLOW
		end
	elseif not hint then
		return
	end

	local x_orig = w * 0.5
	local x = x_orig
	local y = h * 0.5

	-- SELECT-RING ICON, over traitor/detective targets
	if target_traitor or target_detective then
		surface.SetTexture(ring_tex)
		surface.SetDrawColor(target_traitor and Color(255, 0, 0, 200) or Color(0, 0, 255, 220))
		surface.DrawTexturedRect(x - 32 * SY, y - 32 * SY, 64 * SY, 64 * SY)
	end

	y = y + 30 * SY

	-- NAME PILL with a health/role-colored indicator dot
	if text then
		text = string.upper(text)
		surface.SetFont(font_name)
		local tw, th = surface.GetTextSize(text)
		tw = tw + 10 * SX

		if ent.search_result and client:IsDetective() then tw = tw + 16 * SX end

		local cl = rag_color
		if ent:IsPlayer() then _, cl = util.HealthToString(ent:Health()) end

		draw.RoundedBox(10, x - tw / 2 - 10 * SX, y, 20 * SX, 20 * SY, col_back)
		draw.RoundedBox(8, x - tw / 2 - 8 * SX, y + 2 * SY, 16 * SX, 16 * SY, cl)

		surface.SetDrawColor(col_back)
		surface.DrawRect(x - tw / 2 + 14 * SX, y, tw - 5 * SX, 20 * SY)

		draw.SimpleText(text, font_name, x - tw / 2 + 16 * SX, y + 9 * SY, col_text_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local tw2 = surface.GetTextSize(text)
		x = x - tw2 / 2

		-- DETECTIVE SEARCH-RESULT MAGNIFIER ICON
		if ent.search_result and client:IsDetective() then
			surface.SetMaterial(magnifier_mat)
			surface.SetDrawColor(200, 200, 255, 255)
			surface.DrawTexturedRect(x + tw2 + 6 * SX, y + 2 * SY, 16 * SX, 16 * SY)
		end

		y = y - 4 * SY
	end

	if minimal then return end

	surface.SetFont(font_name)

	-- KARMA LABEL
	if ent:IsPlayer() and KARMA.IsEnabled() then
		local ktext, cl = util.KarmaToString(ent:GetBaseKarma())
		ktext = string.upper(L[ktext])
		local tw, th = surface.GetTextSize(ktext)
		y = y + th + 5 * SY
		x = x_orig - tw / 2

		surface.SetDrawColor(col_back)
		surface.DrawRect(x - 1 * SX, y, tw + 4 * SX, 20 * SY)
		draw.SimpleText(ktext, font_name, x, y - 2 * SY, cl)
	end

	-- HINT LABEL (corpse hint, use-key prompt, etc)
	if hint and hint.hint then
		local htext = hint.fmt and hint.fmt(ent, hint.hint) or (LANG.GetRawTranslation(hint.hint) or hint.hint)
		htext = string.upper(htext)

		local tw, th = surface.GetTextSize(htext)
		x = x_orig - tw / 2
		y = y + th + 5 * SY

		surface.SetDrawColor(col_back)
		surface.DrawRect(x - 1 * SX, y, tw + 4 * SX, 20 * SY)
		draw.SimpleText(htext, font_name, x + 1 * SX, y - 2 * SY, COLOR_LGRAY)
	end

	-- SCOREBOARD TAG LABEL (or corpse credits hint for active traitors)
	local tag_text, tag_col
	if ent.sb_tag and ent.sb_tag.txt ~= nil then
		tag_text = L[ent.sb_tag.txt]
		tag_col = ent.sb_tag.color
	elseif target_corpse and client:IsActiveTraitor() and CORPSE.GetCredits(ent, 0) > 0 then
		tag_text = L.target_credits
		tag_col = COLOR_YELLOW
	end

	if tag_text then
		local tw, th = surface.GetTextSize(tag_text)
		x = x_orig - tw / 2
		y = y + th + 1 * SY

		surface.SetDrawColor(col_back)
		surface.DrawRect(x - 1 * SX, y, tw + 4 * SX, 20 * SY)
		draw.SimpleText(tag_text, font_name, x + 1 * SX, y - 2 * SY, tag_col)
	end
end)
