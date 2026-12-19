-- RMH TTT - "rmh" spectator HUD (TOT_RegisterSpecHUDSkin): round state + timer, the spectated player's name,
-- health and (when known) role, the prop-possession punch-o-meter, and the vanilla spectator help line.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local col_hp = Color(225, 70, 70)
local col_hp_bg = Color(225, 70, 70, 45)
local col_punch = Color(240, 180, 40)
local col_punch_bg = Color(240, 180, 40, 45)

local help_cache = {key = nil, text = ""}
local function HelpText()
	local usekey = input.LookupBinding("+use") or "E"
	if help_cache.key ~= usekey then
		help_cache.key = usekey
		help_cache.text = SK.PT("spec_help", {usekey = string.upper(usekey)}, "Click to spectate players, or press " .. string.upper(usekey) .. " on a physics object to possess it.")
	end
	return help_cache.text
end

local bonus_cache = {n = nil, text = ""}
local function BonusText(bonus)
	if bonus_cache.n ~= bonus then
		bonus_cache.n = bonus
		local key = bonus < 0 and "punch_bonus" or "punch_malus"
		bonus_cache.text = SK.PT(key, {num = bonus}, tostring(bonus))
	end
	return bonus_cache.text
end

local function TopCard(cx, y, w, h)
	SK.Panel(cx - w / 2, y, w, h, T.Col("bg"), T.Radius())
end

TOT_RegisterSpecHUDSkin("rmh", function(client)
	local sw, sh = ScrW(), ScrH()
	local m = S(16)
	local r = T.Radius()

	-- round state + timer (bottom left)
	local w, h = S(260), S(40)
	local x, y = m, sh - m - h
	if sw < 1000 then y = y - S(15) end
	SK.Panel(x, y, w, h, T.Col("bg"), r)
	local state = GAMEMODE.round_state
	local stext = SK.RoundStateText and SK.RoundStateText(state) or ""
	local stx = x + S(16)
	if T.Glass() then
		-- glass: an accent dot instead of a strip, which would poke out of the round corners
		SK.Box(x + S(14), y + h / 2 - S(4), S(8), S(8), T.Accent(), S(4))
		stx = x + S(30)
	else
		SK.BoxEx(x, y, S(6), h, T.Accent(), r, true, false, true, false)
	end
	SK.Text(stext, SK.F(19, 800), stx, y + h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	local ttext = SK.SimpleTime(GetGlobalFloat("ttt_round_end", 0) - CurTime())
	SK.Text(ttext, SK.F(19, 700), x + w - S(14), y + h / 2, T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local L = SK.Layout
	L.hud_top, L.hud_left, L.hud_w, L.hud_frame = y, x, w, FrameNumber()

	-- top centre
	local cx = sw / 2
	local tgt = client:GetObserverTarget()
	if IsValid(tgt) and tgt:IsPlayer() then
		local cw, ch = S(320), S(62)
		TopCard(cx, m, cw, ch)
		local role = SK.KnownRole(tgt)
		local rc = role and SK.RoleCol(role) or T.Accent()
		if T.Glass() then
			SK.Box(cx - cw / 2 + r, m + S(1), cw - r * 2, S(3), rc, 0)
		else
			SK.BoxEx(cx - cw / 2, m, cw, S(4), rc, r, true, true, false, false)
		end
		local name = SK.Fit(tgt:Nick(), SK.F(19, 800), cw - S(110))
		SK.Text(name, SK.F(19, 800), cx - cw / 2 + S(14), m + S(22), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if role then
			draw.SimpleText(SK.RoleName(role), SK.F(14, 700), cx + cw / 2 - S(14), m + S(22), rc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		local hp, maxhp = math.max(0, tgt:Health()), math.max(1, tgt:GetMaxHealth())
		SK.Bar(cx - cw / 2 + S(14), m + S(38), cw - S(28), S(12), hp / maxhp, col_hp, col_hp_bg)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		-- punch-o-meter while possessing a prop
		local cw, ch = S(320), S(78)
		TopCard(cx, m, cw, ch)
		draw.SimpleText(SK.Lang("punch_title", "PUNCH-O-METER"), SK.F(15, 800), cx, m + S(14), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		SK.Bar(cx - cw / 2 + S(14), m + S(28), cw - S(28), S(14), client:GetNWFloat("specpunches", 0), col_punch, col_punch_bg)
		draw.SimpleText(SK.Fit(SK.Lang("punch_help", "Movement keys or jump: punch object. Crouch: leave object."), SK.F(12, 500), cw - S(20)), SK.F(12, 500), cx, m + S(54), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		local bonus = client:GetNWInt("bonuspunches", 0)
		if bonus ~= 0 then
			SK.Text(BonusText(bonus), SK.F(13, 600), cx, m + ch + S(12), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		local txt = HelpText()
		local f = SK.F(14, 600)
		surface.SetFont(f)
		local tw = surface.GetTextSize(txt) + S(28)
		TopCard(cx, m, tw, S(32))
		draw.SimpleText(txt, f, cx, m + S(16), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)
