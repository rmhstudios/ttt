-- RMH TTT - "rmh" crosshair target ID (TOT_RegisterTargetIDSkin, full mode). Reproduces every vanilla
-- HUDDrawTargetID behaviour (disguised players only shown to traitors/spectators, minimalist mode, traitor and
-- detective rings, corpses incl. unidentified bodies and detective search icon, entity key hints, karma,
-- scoreboard tags, "credits on body" for traitors, spectator prop labels) in a themed card, and adds the
-- Town of Terror role colour whenever the local player legitimately knows the target's role.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local minimalist = CreateConVar("ttt_minimal_targetid", "0", FCVAR_ARCHIVE)
local ring_tex = surface.GetTextureID("effects/select_ring")
local magnifier = Material("icon16/magnifier.png")

local MAX_TRACE_LENGTH = math.sqrt(3) * 2 * 16384
local col_red = Color(235, 70, 60)
local col_yellow = Color(240, 200, 40)
local col_blue = Color(60, 130, 235)
local col_rag = Color(200, 200, 200)
local col_spec = Color(220, 200, 0, 120)

local corpse_hint = {
	name = "corpse",
	hint = "corpse_hint",
	fmt = function(ent, txt)
		return SK.PT(txt, {usekey = string.upper(input.LookupBinding("+use") or "E"), walkkey = string.upper(input.LookupBinding("+walk") or "ALT")}, txt)
	end
}

local function ClassHints()
	if GAMEMODE and GAMEMODE.GetClassHints then
		local ok, tbl = pcall(GAMEMODE.GetClassHints, GAMEMODE)
		if ok and istable(tbl) then return tbl end
	end
	return {prop_ragdoll = corpse_hint}
end

local function IsTraitorView(client)
	return client:IsTraitor() or (R.IsTraitorTeam and R.IsTraitorTeam(client))
end

---------------------------------------------------------------------------
-- spectator labels (vanilla DrawPropSpecLabels)
---------------------------------------------------------------------------
local function DrawPropSpecLabels(client)
	if not client:IsSpec() and GetRoundState() ~= ROUND_POST then return end
	local font = SK.F(14, 600)
	surface.SetFont(font)
	for _, ply in player.Iterator() do
		local scrpos
		if ply:IsSpec() then
			surface.SetTextColor(col_spec.r, col_spec.g, col_spec.b, col_spec.a)
			local tgt = ply:GetObserverTarget()
			if IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == ply then
				scrpos = tgt:GetPos():ToScreen()
			end
		else
			local _, hc = util.HealthToString(ply:Health(), ply:GetMaxHealth())
			surface.SetTextColor(hc.r, hc.g, hc.b, hc.a or 255)
			local p = ply:EyePos()
			p.z = p.z + 20
			scrpos = p:ToScreen()
		end
		if scrpos and not IsOffScreen(scrpos) then
			local text = ply:Nick()
			local tw = surface.GetTextSize(text)
			surface.SetTextPos(scrpos.x - tw / 2, scrpos.y)
			surface.DrawText(text)
		end
	end
end

---------------------------------------------------------------------------
-- card drawing
---------------------------------------------------------------------------
local lines_text, lines_col, lines_font = {}, {}, {}
local nlines = 0
local function AddLine(text, col, font)
	nlines = nlines + 1
	lines_text[nlines], lines_col[nlines], lines_font[nlines] = text, col, font
end

local function DrawCard(cx, y, title, title_col, accent, icon)
	local fmain = SK.F(18, 800)
	surface.SetFont(fmain)
	local w, th = surface.GetTextSize(title)
	if icon then w = w + S(22) end
	local h = th
	for i = 1, nlines do
		surface.SetFont(lines_font[i])
		local lw, lh = surface.GetTextSize(lines_text[i])
		if lw > w then w = lw end
		h = h + lh + S(2)
	end
	local pad = S(10)
	local glass = T.Glass()
	-- glass: a role-colour dot left of the name instead of a strip down the card's edge
	local dot = (glass and accent) and S(14) or 0
	w = w + pad * 2 + S(4) + dot
	h = h + pad * 2 - S(2)
	local x = cx - w / 2
	if glass then
		SK.Panel(x, y, w, h, T.Col("bg"), T.Radius(), 2)
	else
		SK.Box(x, y, w, h, SK.A("solid_bg", math.floor(170 + 60 * T.Col("bg").a / 255)), T.Radius())
	end
	if accent and not glass then
		SK.BoxEx(x, y, S(4), h, accent, T.Radius(), true, false, true, false)
	end
	local ty = y + pad
	local tx = cx + (icon and -S(11) or 0) + dot / 2
	if dot > 0 then
		local tw = SK.TextSize(title, fmain)
		SK.Box(tx - tw / 2 - S(14), ty + th / 2 - S(4), S(8), S(8), accent, S(4))
	end
	SK.Text(title, fmain, tx, ty, title_col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	if icon then
		local tw = SK.TextSize(title, fmain)
		surface.SetMaterial(icon)
		surface.SetDrawColor(200, 200, 255, 255)
		surface.DrawTexturedRect(tx + tw / 2 + S(6), ty + (th - S(16)) / 2, S(16), S(16))
	end
	ty = ty + th + S(2)
	for i = 1, nlines do
		local _, lh = SK.TextSize(lines_text[i], lines_font[i])
		SK.Text(lines_text[i], lines_font[i], cx, ty, lines_col[i], TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		ty = ty + lh + S(2)
	end
end

TOT_RegisterTargetIDSkin("rmh", function()
	local client = LocalPlayer()
	if not IsValid(client) then return end

	if hook.Call("HUDShouldDraw", GAMEMODE, "TTTPropSpec") then DrawPropSpecLabels(client) end

	local startpos = client:EyePos()
	local endpos = client:GetAimVector()
	endpos:Mul(MAX_TRACE_LENGTH)
	endpos:Add(startpos)
	local trace = util.TraceLine({
		start = startpos,
		endpos = endpos,
		mask = MASK_SHOT,
		filter = client:GetObserverMode() == OBS_MODE_IN_EYE and {client, client:GetObserverTarget()} or client
	})
	local ent = trace.Entity
	if not IsValid(ent) or ent.NoTarget then return end

	if IsValid(ent:GetNWEntity("ttt_driver", nil)) then
		ent = ent:GetNWEntity("ttt_driver", nil)
		if ent == client then return end
	end

	local cls = ent:GetClass()
	local minimal = minimalist:GetBool()
	local hint = (not minimal) and (ent.TargetIDHint or ClassHints()[cls])
	local text, color = nil, T.Col("text")
	local target_traitor, target_detective, target_corpse = false, false, false
	local accent
	local is_player = ent:IsPlayer()

	if is_player then
		if ent:GetNWBool("disguised", false) then
			client.last_id = nil
			if IsTraitorView(client) or client:IsSpec() then
				text = ent:Nick() .. SK.Lang("target_disg", " (DISGUISED)")
			else
				return
			end
			color = col_red
		else
			text = ent:Nick()
			client.last_id = ent
		end
		if minimal then
			local _, hc = util.HealthToString(ent:Health(), ent:GetMaxHealth())
			color = hc
		end
		if client:IsTraitor() and GetRoundState() == ROUND_ACTIVE then
			target_traitor = ent:IsTraitor()
		end
		target_detective = GetRoundState() > ROUND_PREP and ent:IsDetective() or false
		local role = SK.KnownRole(ent)
		if role ~= nil and GetRoundState() > ROUND_PREP and not ent:GetNWBool("disguised", false) then
			accent = SK.RoleCol(role)
		end
	elseif cls == "prop_ragdoll" then
		if not CORPSE or CORPSE.GetPlayerNick(ent, false) == false then return end
		target_corpse = true
		if CORPSE.GetFound(ent, false) or not DetectiveMode() then
			text = CORPSE.GetPlayerNick(ent, "A Terrorist")
			local sr = ent.search_result
			if istable(sr) and sr.role then accent = SK.RoleCol(sr.role) end
		else
			text = SK.Lang("target_unid", "Unidentified body")
			color = col_yellow
		end
	elseif not hint then
		return
	end

	local cx, cy = ScrW() / 2, ScrH() / 2

	-- ring around traitors (seen by traitors) / detectives / known special roles
	if target_traitor or target_detective or (accent and is_player) then
		surface.SetTexture(ring_tex)
		local rc = target_traitor and col_red or (target_detective and col_blue or accent)
		surface.SetDrawColor(rc.r, rc.g, rc.b, 210)
		local rs = S(32)
		surface.DrawTexturedRect(cx - rs, cy - rs, rs * 2, rs * 2)
	end

	nlines = 0
	local y = cy + S(34)

	if minimal then
		if text then DrawCard(cx, y, text, color, accent) end
		return
	end

	local small, smaller = SK.F(15, 700), SK.F(13, 600)

	if is_player then
		local st, hc = SK.HealthStatus(ent:Health(), ent:GetMaxHealth())
		AddLine(st, hc, small)
		if KARMA and KARMA.IsEnabled and KARMA.IsEnabled() then
			local kt, kc = SK.KarmaStatus(ent:GetBaseKarma())
			AddLine(kt, kc, smaller)
		end
	elseif hint then
		AddLine(SK.Lang(hint.name, hint.name), col_rag, small)
	end

	if hint and hint.hint then
		local ht
		if hint.fmt then
			local ok, res = pcall(hint.fmt, ent, hint.hint)
			ht = ok and res or nil
		else
			ht = SK.Lang(hint.hint, hint.hint)
		end
		if isstring(ht) then AddLine(ht, T.Col("dim"), smaller) end
	end

	if target_traitor then
		AddLine(SK.Lang("target_traitor", "FELLOW TRAITOR"), col_red, smaller)
	elseif target_detective then
		AddLine(SK.Lang("target_detective", "DETECTIVE"), col_blue, smaller)
	elseif is_player and accent and ent ~= client then
		local role = SK.KnownRole(ent)
		if role and role ~= (ROLE_INNOCENT or 0) then AddLine(string.upper(SK.RoleName(role)), accent, smaller) end
	elseif ent.sb_tag and ent.sb_tag.txt ~= nil then
		AddLine(SK.Lang(ent.sb_tag.txt, ent.sb_tag.txt), ent.sb_tag.color or T.Col("text"), smaller)
	elseif target_corpse and client:IsActiveTraitor() and CORPSE.GetCredits(ent, 0) > 0 then
		AddLine(SK.Lang("target_credits", "Search to receive unspent credits"), col_yellow, smaller)
	end
	-- vanilla shows the scoreboard tag in the same slot; keep it when a role line took the slot
	if is_player and accent and not target_traitor and not target_detective and ent.sb_tag and ent.sb_tag.txt ~= nil then
		AddLine(SK.Lang(ent.sb_tag.txt, ent.sb_tag.txt), ent.sb_tag.color or T.Col("text"), smaller)
	end

	if text then
		local icon = (ent.search_result and client:IsDetective()) and magnifier or nil
		DrawCard(cx, y, text, color, accent, icon)
	elseif nlines > 0 then
		-- hint-only entities: first line becomes the title
		local title, tcol = lines_text[1], lines_col[1]
		for i = 1, nlines - 1 do
			lines_text[i], lines_col[i], lines_font[i] = lines_text[i + 1], lines_col[i + 1], lines_font[i + 1]
		end
		nlines = nlines - 1
		DrawCard(cx, y, title, tcol, nil)
	end
end, {full = true})
