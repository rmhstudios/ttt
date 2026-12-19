-- RMH TTT - "rmh" role HUD for Town of Terror (TOT_RegisterHUDSkin). Bottom-left panel with role / round
-- state, round timer (haste + overtime aware), credits, health (with overheal), ammo and the passive
-- equipment the player owns. Allocation-free while drawing: fonts, colours and strings are cached.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local cv_label = CreateClientConVar("ttt_health_label", "0", true) -- vanilla: also show the health status word

local ROUNDSTATE = {}
local function RoundStateText(state)
	local s = ROUNDSTATE[state]
	if s then return s end
	local key = ({[ROUND_WAIT or 1] = "round_wait", [ROUND_PREP or 2] = "round_prep", [ROUND_ACTIVE or 3] = "round_active", [ROUND_POST or 4] = "round_post"})[state]
	s = key and SK.Lang(key, key) or ""
	ROUNDSTATE[state] = s
	return s
end
SK.RoundStateText = RoundStateText
SK.TimerText = nil -- set below
hook.Add("TTTLanguageChanged", "RMHHudLang", function() ROUNDSTATE = {} end)

local col_gold = Color(255, 205, 60)
local col_red = Color(235, 70, 60)
local col_ammo = Color(240, 180, 40)
local col_hp = Color(225, 70, 70)
local col_hp_bg = Color(225, 70, 70, 45)
local col_ammo_bg = Color(240, 180, 40, 40)
local col_white = Color(255, 255, 255)

---------------------------------------------------------------------------
-- cached strings
---------------------------------------------------------------------------
local ammo_cache = {clip = -2, inv = -2, text = ""}
local function AmmoText(clip, inv)
	if clip ~= ammo_cache.clip or inv ~= ammo_cache.inv then
		ammo_cache.clip, ammo_cache.inv = clip, inv
		ammo_cache.text = string.format("%i + %02i", clip, inv)
	end
	return ammo_cache.text
end

local credit_cache = {n = -1, text = ""}
local function CreditText(n)
	if n ~= credit_cache.n then
		credit_cache.n = n
		credit_cache.text = n .. (n == 1 and " credit" or " credits")
	end
	return credit_cache.text
end

local over_cache = {n = -1, text = ""}
local function OverText(n)
	if n ~= over_cache.n then
		over_cache.n = n
		over_cache.text = "+" .. n
	end
	return over_cache.text
end

---------------------------------------------------------------------------
-- owned passive equipment (rebuilt only when equipment_items or the role changes)
---------------------------------------------------------------------------
local eq = {bits = -1, role = -1, list = {}}

local function OwnedEquipment(client)
	local bits = client.equipment_items or 0
	local role = client:GetRole()
	if bits == eq.bits and role == eq.role then return eq.list end
	eq.bits, eq.role = bits, role
	local list, seen = {}, {}
	if bits ~= 0 and istable(EquipmentItems) then
		for _, items in pairs(EquipmentItems) do
			if istable(items) then
				for _, it in pairs(items) do
					local id = istable(it) and tonumber(it.id)
					if id and not seen[id] and util.BitSet(bits, id) then
						seen[id] = true
						list[#list + 1] = {mat = SK.Mat(it.material), name = SK.Try(it.name or "?"), id = id}
					end
				end
			end
		end
		table.sort(list, function(a, b) return a.id < b.id end)
	end
	eq.list = list
	return list
end

local function HasShop(client)
	if client:GetTraitor() or client:GetDetective() then return true end
	local data = GetTOTRole and GetTOTRole(client:GetRole())
	return data and data.has_shop or false
end

---------------------------------------------------------------------------
-- timer text, same rules as vanilla (haste mode, traitors see the real end time blinking)
---------------------------------------------------------------------------
local function TimerText(client, state)
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local is_haste = HasteMode and HasteMode() and state == ROUND_ACTIVE
	if not is_haste then return SK.SimpleTime(endtime), T.Col("text"), false end

	local is_traitor = client.IsActiveTraitor and client:IsActiveTraitor()
	local hastetime = GetGlobalFloat("ttt_haste_end", 0) - CurTime()
	if hastetime < 0 then
		if not is_traitor or (math.ceil(CurTime()) % 7 <= 2) then
			return SK.Lang("overtime", "OVERTIME"), T.Warn, true
		end
		return SK.SimpleTime(endtime), col_red, true
	end
	if is_traitor and math.ceil(CurTime()) % 6 < 2 then
		return SK.SimpleTime(endtime), col_red, true
	end
	return SK.SimpleTime(hastetime), T.Col("text"), true
end

SK.TimerText = TimerText

---------------------------------------------------------------------------
-- RMH Sprint stamina, when it is shown inside this HUD (rmh_sprint_cl_hud_anchor 5, the default)
---------------------------------------------------------------------------
local function Stamina(client)
	local SP = RMHSprint
	if not (SP and SP.HudIntegrated and SP.GetState and SP.GetHudOptions and SP.HudIntegrated()) then return nil end
	local st = SP.GetState(client)
	if not st then return nil end
	-- claimed even while faded out, so the floating widget never draws in its place
	SK.Layout.stamina_frame = FrameNumber()
	local fade = math.Clamp(SP.HudFade or 1, 0, 1)
	if fade <= 0.01 then return nil end
	local frac = math.Clamp((st.stamina or 0) / (SP.MAX_STAMINA or 100), 0, 1)
	return frac, st.sprinting, st.exhausted, st.stamina or 0, SP.GetHudOptions(), fade
end

local STAMINA_TXT = {normal = "STAMINA", sprint = "SPRINTING", tired = "EXHAUSTED"}
local STYLE_SLIM, STYLE_RING = 2, 3

local stam_fill = Color(0, 0, 0, 0)
local stam_track = Color(0, 0, 0, 0)
local stam_bg = Color(0, 0, 0, 0)
local stam_txt = Color(255, 255, 255, 255)

-- colours for one frame of the stamina display: the option's colour (RMH accent, or the custom colour), its
-- opacity and the fade-out multiply into every part
local function StaminaColours(frac, exhausted, o, a)
	local c = RMHSprint.StaminaColor(frac, exhausted, o.color)
	stam_fill.r, stam_fill.g, stam_fill.b, stam_fill.a = c.r, c.g, c.b, 255 * a
	local bg = T.Col("bg")
	stam_bg.r, stam_bg.g, stam_bg.b, stam_bg.a = bg.r, bg.g, bg.b, bg.a * a
	stam_txt.a = 255 * a
	return stam_fill, stam_bg, stam_txt
end

local function StaminaLabel(sprinting, exhausted)
	return exhausted and STAMINA_TXT.tired or (sprinting and STAMINA_TXT.sprint or STAMINA_TXT.normal)
end

-- height of the stamina row for a style and size (the ring style takes no row in the glass layout)
local function StaminaRowH(o, glass)
	local sc = math.Clamp(o.scale or 1, 0.5, 3)
	if o.style == STYLE_RING and glass then return 0 end
	if o.style == STYLE_SLIM or o.style == STYLE_RING then
		local bar = math.Clamp(math.floor(S(6) * sc), S(3), S(14))
		local textline = (o.text or o.label) and math.max(S(13), math.floor(S(14) * math.min(sc, 1.6))) or 0
		return (glass and S(6) * 2 or 0) + textline + bar
	end
	return math.Clamp(math.floor((glass and S(20) or S(16)) * sc), S(12), S(48))
end

-- with "fade out when full" the row's space closes as it fades, so the HUD does not keep an empty gap
local function StaminaSlot(h, gap, fade)
	if h <= 0 then return 0 end
	local t = fade * fade * (3 - 2 * fade)
	return math.floor((h + gap) * t + 0.5)
end


-- the stamina bar in its row: style 1 a bar with label and number on it, style 2 (and 3 where there is no
-- ring) a slim bar with label and number above it. Panel (glass) or a track (classic) behind it.
local function DrawStaminaRow(x, y, w, h, frac, sprinting, exhausted, value, o, fade, glass)
	local a = math.Clamp((o.alpha or 255) / 255, 0, 1) * fade
	local fill, bg, txt = StaminaColours(frac, exhausted, o, a)
	local sc = math.Clamp(o.scale or 1, 0.5, 3)
	local label = o.label and StaminaLabel(sprinting, exhausted)
	local num = o.text and SK.Num(math.floor(value + 0.5))

	if o.style == STYLE_SLIM or o.style == STYLE_RING then
		local inset = glass and S(6) or 0
		if glass then SK.Panel(x, y, w, h, bg, math.min(T.Radius(), math.floor(h / 2)), fade >= 1 and nil or false) end
		local bx, bw = x + inset + (glass and S(4) or 0), w - (inset + (glass and S(4) or 0)) * 2
		local bh = math.Clamp(math.floor(S(6) * sc), S(3), S(14))
		local by = y + h - inset - bh
		if label or num then
			local f = SK.F(math.Clamp(math.floor(11 * math.min(sc, 1.6)), 10, 18), 800)
			local ty = y + inset + (by - y - inset) / 2 - S(1)
			if label then SK.Text(label, f, bx, ty, txt, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
			if num then SK.Text(num, f, bx + bw, ty, txt, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
		end
		stam_track.r, stam_track.g, stam_track.b, stam_track.a = 255, 255, 255, 45 * a
		SK.Bar(bx, by, bw, bh, frac, fill, glass and stam_track or SK.Alpha(SK.A("solid_panel", 200), 200 * a))
		return
	end

	local half = math.floor(h / 2)
	if glass then SK.Panel(x, y, w, h, bg, half, fade >= 1 and nil or false) end
	local inset = glass and math.max(S(2), math.floor(S(3) * math.min(sc, 1.5))) or 0
	local bx, by, bw, bh = x + inset, y + inset, w - inset * 2, h - inset * 2
	local br = math.floor(bh / 2)
	if not glass then
		local tr = SK.A("solid_panel", 200)
		stam_track.r, stam_track.g, stam_track.b, stam_track.a = tr.r, tr.g, tr.b, tr.a * a
		SK.Box(bx, by, bw, bh, stam_track, br)
	end
	if frac > 0 then SK.Box(bx, by, math.max(bh, math.floor(bw * frac)), bh, fill, br) end
	if (label or num) and bh >= S(10) then
		local f = SK.F(math.Clamp(math.floor(bh * 0.62 / T.Scale()), 9, 22), 800)
		local pad = math.max(S(6), br)
		if label then SK.Text(label, f, bx + pad, by + bh / 2, txt, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
		if num then SK.Text(num, f, bx + bw - pad, by + bh / 2, txt, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
	end
end

-- ring style in the glass layout: a second ring inside the health ring
local function DrawStaminaRing(rx, ry, r, frac, exhausted, o, fade)
	local a = math.Clamp((o.alpha or 255) / 255, 0, 1) * fade
	local fill = StaminaColours(frac, exhausted, o, a)
	local th = math.Clamp(math.floor(S(4) * math.Clamp(o.scale or 1, 0.5, 3)), S(2), S(9))
	stam_track.r, stam_track.g, stam_track.b, stam_track.a = 255, 255, 255, 35 * a
	R.UI.Ring("rmh_hud_stam", rx, ry, r, th, 0, 1, stam_track)
	R.UI.Ring("rmh_hud_stam", rx, ry, r, th, 0, frac, fill)
end

-- draws the row clipped to its (closing) slot
local function DrawStaminaSlot(x, y, w, h, slot, gap, ...)
	local clip = slot < h + gap
	if clip then render.SetScissorRect(x - 2, y - 2, x + w + 2, y + math.max(0, slot - gap), true) end
	DrawStaminaRow(x, y, w, h, ...)
	if clip then render.SetScissorRect(0, 0, 0, 0, false) end
end

---------------------------------------------------------------------------
-- glass layout (rmh_ui_preset glass): a health ring tile, then a column with role, timer and credits pills,
-- an ammo tile, the stamina bar and chips for owned equipment. Same data and rules as the classic layout below.
---------------------------------------------------------------------------
local col_ring_bg = Color(255, 255, 255, 55)
local col_ring_low = Color(255, 110, 100)
local col_bar_bg = Color(255, 255, 255, 55)

local wepname = {wep = nil, text = ""}
local function WeaponName(wep)
	if wepname.wep ~= wep then
		wepname.wep = wep
		local n = wep.GetPrintName and wep:GetPrintName() or wep.PrintName or ""
		wepname.text = SK.Try(n)
	end
	return wepname.text
end

local inv_cache = {n = -1, text = ""}
local function InvText(n)
	if n ~= inv_cache.n then
		inv_cache.n = n
		inv_cache.text = "/ " .. n
	end
	return inv_cache.text
end

local function DrawGlass(client, role_data)
	local state = GAMEMODE.round_state
	local active = state == ROUND_ACTIVE
	local r = T.Radius()
	local m = S(16)
	local gap = S(10)
	local tile = S(124)
	local colw = S(236)
	local pill_h = S(34)
	local ammo_h = S(56)
	local chip_h = S(26)

	local wep = client:GetActiveWeapon()
	local clip, clipmax, inv = -1, 0, 0
	if IsValid(wep) and wep.Primary then
		clip = wep:Clip1() or -1
		clipmax = wep.Primary.ClipSize or 0
		inv = wep:Ammo1() or 0
	end
	local has_ammo = clip ~= -1

	local items = OwnedEquipment(client)
	local credits = (active and HasShop(client)) and client:GetCredits() or 0
	local has_chips = #items > 0
	local stam, sprinting, exhausted, stamval, sopts, sfade = Stamina(client)
	local stam_h = stam and StaminaRowH(sopts, true) or 0
	local stam_slot = stam and StaminaSlot(stam_h, gap, sfade) or 0

	local colh = pill_h + (has_ammo and (gap + ammo_h) or 0) + stam_slot + (has_chips and (gap + chip_h) or 0)
	local h = math.max(tile, colh)
	local bottom = ScrH() - m
	local x = m
	local cx0 = x + tile + gap

	local L = SK.Layout
	L.hud_top, L.hud_left, L.hud_w, L.hud_frame = bottom - h, x, tile + gap + colw, FrameNumber()

	-- health tile with ring
	local ty = bottom - tile
	SK.Panel(x, ty, tile, tile, T.Col("bg"), r)
	local hp = math.max(0, client:Health())
	local maxhp = math.max(1, client:GetMaxHealth())
	local rx, ry = x + tile / 2, ty + tile / 2
	local rr, rt = S(50), S(8)
	local frac = hp / maxhp
	R.UI.Ring("rmh_hud_hp", rx, ry, rr, rt, 0, 1, col_ring_bg)
	R.UI.Ring("rmh_hud_hp", rx, ry, rr, rt, 0, math.min(1, frac), frac < 0.25 and col_ring_low or col_white)
	-- the number sits in the middle of the ring; a second line only for overheal or the optional status word
	local sub, subcol
	if hp > maxhp then
		R.UI.Ring("rmh_hud_hp", rx, ry, rr, rt, 0, math.Clamp((hp - maxhp) / maxhp, 0, 1), col_gold)
		sub, subcol = OverText(hp - maxhp), col_gold
	elseif cv_label:GetBool() then
		sub, subcol = SK.HealthStatus(hp, maxhp), T.Col("dim")
	end
	-- RMH Sprint ring style: stamina as a second ring inside the health ring
	if stam and stam_h == 0 then DrawStaminaRing(rx, ry, rr - rt - S(4), stam, exhausted, sopts, sfade) end
	if sub then
		SK.Text(SK.Num(hp), SK.F(34, 800), rx, ry - S(6), col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		SK.Text(sub, SK.F(12, 700), rx, ry + S(18), subcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		SK.Text(SK.Num(hp), SK.F(34, 800), rx, ry, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- role (or round state) pill + timer pill
	local cy = bottom - colh
	local half = math.floor(pill_h / 2)
	local title = active and SK.RoleName(role_data.id) or RoundStateText(state)
	local tfont = SK.F(16, 700)
	local pw = SK.TextSize(title, tfont) + S(28)
	if active then
		local rcol = SK.RoleCol(role_data.id)
		SK.Box(cx0, cy, pw, pill_h, SK.Alpha(rcol, 240), half)
		draw.SimpleText(title, tfont, cx0 + pw / 2, cy + half, SK.TextOn(rcol), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		SK.Panel(cx0, cy, pw, pill_h, T.Col("bg"), half)
		SK.Text(title, tfont, cx0 + pw / 2, cy + half, T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local ttext, tc, haste = TimerText(client, state)
	local tf = SK.F(16, 700)
	local hw = 0
	local hastetxt
	if haste then
		hastetxt = SK.Lang("hastemode", "HASTE MODE")
		hw = SK.TextSize(hastetxt, SK.F(11, 800)) + S(8)
	end
	local tw = math.max(S(70), SK.TextSize(ttext, tf) + S(28) + hw)
	local tx = cx0 + pw + S(8)
	SK.Panel(tx, cy, tw, pill_h, T.Col("bg"), half)
	if haste then
		draw.SimpleText(hastetxt, SK.F(11, 800), tx + S(14), cy + half, T.Warn, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		SK.Text(ttext, tf, tx + tw - S(14), cy + half, tc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	else
		SK.Text(ttext, tf, tx + tw / 2, cy + half, tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	-- credits pill (accent colour) right of the timer
	if credits > 0 then
		local ct = CreditText(credits)
		local cf = SK.F(15, 700)
		local cw = SK.TextSize(ct, cf) + S(26)
		local crx = tx + tw + S(8)
		local acc = T.Accent()
		SK.Box(crx, cy, cw, pill_h, acc, half)
		draw.SimpleText(ct, cf, crx + cw / 2, cy + half, SK.TextOn(acc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	cy = cy + pill_h + gap

	-- ammo tile
	if has_ammo then
		local pad = S(14)
		SK.Panel(cx0, cy, colw, ammo_h, T.Col("bg"), r)
		local right = cx0 + colw - pad
		local ly = cy + S(20)
		local invt = InvText(inv)
		local invf = SK.F(14, 600)
		local iw = SK.TextSize(invt, invf)
		SK.Text(invt, invf, right, ly + S(2), T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		local empty = clip == 0 and inv == 0
		local clipf = SK.F(24, 800)
		local ctext = SK.Num(clip)
		SK.Text(ctext, clipf, right - iw - S(5), ly, empty and col_red or col_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		local used = iw + S(5) + SK.TextSize(ctext, clipf) + S(10)
		SK.Text(SK.Fit(WeaponName(wep), SK.F(13, 600), colw - pad * 2 - used), SK.F(13, 600), cx0 + pad, ly + S(2), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		SK.Bar(cx0 + pad, cy + ammo_h - S(16), colw - pad * 2, S(6), clipmax > 0 and clip / clipmax or 0, col_white, col_bar_bg)
		cy = cy + ammo_h + gap
	end

	-- stamina (RMH Sprint) under the weapon card
	if stam_slot > 0 then
		DrawStaminaSlot(cx0, cy, colw, stam_h, stam_slot, gap, stam, sprinting, exhausted, stamval, sopts, sfade, true)
		cy = cy + stam_slot
	end

	-- chips: owned passive equipment
	if has_chips then
		local cx = cx0
		local maxx = cx0 + colw
		local cf = SK.F(13, 700)
		local chalf = math.floor(chip_h / 2)
		-- named chips when they all fit, otherwise icon-only chips (initials for items without an icon)
		local is = S(16)
		local named = true
		local total = cx
		for i = 1, #items do
			local it = items[i]
			total = total + SK.TextSize(SK.Fit(it.name, cf, S(96)), cf) + S(28) + (it.mat and (is + S(5)) or 0)
			if total > maxx + S(6) then named = false break end
		end
		for i = 1, #items do
			local it = items[i]
			local name = named and SK.Fit(it.name, cf, S(96)) or nil
			local cw = named and (SK.TextSize(name, cf) + S(22) + (it.mat and (is + S(5)) or 0)) or chip_h
			if cx + cw > maxx then break end
			SK.Panel(cx, cy, cw, chip_h, T.Col("bg"), chalf, false)
			local nx = named and cx + S(11) or cx + (chip_h - is) / 2
			if it.mat then
				surface.SetMaterial(it.mat)
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawTexturedRect(nx, cy + (chip_h - is) / 2, is, is)
				nx = nx + is + S(5)
			elseif not named then
				SK.Placeholder(nx, cy + (chip_h - is) / 2, is, is, it.name, it.id)
			end
			if named then SK.Text(name, cf, nx, cy + chalf, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
			cx = cx + cw + S(6)
		end
	end
end

---------------------------------------------------------------------------
-- draw
---------------------------------------------------------------------------
TOT_RegisterHUDSkin("rmh", function(client, role_data)
	if not hook.Call("HUDShouldDraw", GAMEMODE, "TTTInfoPanel") then return end

	if T.Glass() and R.UI and R.UI.Ring then return DrawGlass(client, role_data) end

	local state = GAMEMODE.round_state
	local active = state == ROUND_ACTIVE
	local rcol = active and SK.RoleCol(role_data.id) or T.Col("dim")
	local r = T.Radius()

	local m = S(16)
	local w = S(320)
	local pad = S(12)
	local head_h = S(38)
	local hp_h = S(24)
	local ammo_h = S(16)

	local wep = client:GetActiveWeapon()
	local clip, clipmax, inv = -1, 0, 0
	if IsValid(wep) and wep.Primary then
		clip = wep:Clip1() or -1
		clipmax = wep.Primary.ClipSize or 0
		inv = wep:Ammo1() or 0
	end
	local has_ammo = clip ~= -1

	local stam, sprinting, exhausted, stamval, sopts, sfade = Stamina(client)
	local stam_h = stam and StaminaRowH(sopts, false) or 0
	local stam_slot = stam and StaminaSlot(stam_h, pad, sfade) or 0
	local h = head_h + pad + hp_h + pad + (has_ammo and (ammo_h + S(18) + pad) or 0) + stam_slot
	local x = m
	local y = ScrH() - m - h

	-- passive equipment row above the panel
	local items = OwnedEquipment(client)
	local top = y
	if #items > 0 then
		local is = S(34)
		local ix = x
		local iy = y - is - S(8)
		for i = 1, #items do
			local it = items[i]
			SK.Box(ix, iy, is, is, T.Col("bg"), math.min(r, S(6)))
			if it.mat then
				surface.SetMaterial(it.mat)
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawTexturedRect(ix + S(2), iy + S(2), is - S(4), is - S(4))
			else
				SK.Placeholder(ix + S(2), iy + S(2), is - S(4), is - S(4), it.name, it.id)
			end
			ix = ix + is + S(6)
			if ix + is > x + w then break end
		end
		top = iy
	end

	local L = SK.Layout
	L.hud_top, L.hud_left, L.hud_w, L.hud_frame = top, x, w, FrameNumber()

	-- background
	if T.Blur() and R.UI then R.UI.BlurRect(x, y, w, h, 3) end
	SK.Box(x, y, w, h, T.Col("bg"), r)

	-- header: role block + timer
	local hcol = SK.Alpha(rcol, active and 235 or 120)
	SK.BoxEx(x, y, w, head_h, hcol, r, true, true, false, false)
	local tcol = active and SK.TextOn(rcol) or T.Col("text")
	local title = active and SK.RoleName(role_data.id) or RoundStateText(state)
	SK.Text(title, SK.F(21, 800), x + pad, y + head_h / 2, tcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, true)

	-- timer in a dark chip so red/overtime text stays readable on any role colour
	local ttext, tc, haste = TimerText(client, state)
	local tfont = SK.F(haste and 15 or 19, 800)
	surface.SetFont(tfont)
	local tw = math.max(S(64), surface.GetTextSize(ttext) + S(16))
	local chip_h = head_h - S(10)
	local tx = x + w - S(5) - tw
	SK.Box(tx, y + S(5), tw, chip_h, SK.A("solid_bg", 210), math.min(r, math.floor(chip_h / 2)))
	draw.SimpleText(ttext, tfont, tx + tw / 2, y + head_h / 2 + (haste and S(5) or 0), tc, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	if haste then
		draw.SimpleText(SK.Lang("hastemode", "HASTE MODE"), SK.F(10, 800), tx + tw / 2, y + S(12), T.Warn, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- credits chip (shop roles only)
	local cy = y + head_h + pad
	if active and HasShop(client) then
		local cr = client:GetCredits()
		if cr > 0 then
			local ct = CreditText(cr)
			local cf = SK.F(13, 800)
			surface.SetFont(cf)
			local cw = surface.GetTextSize(ct) + S(16)
			local chx = x + w - pad - cw
			local chy = y - S(26)
			if #items > 0 then chy = top - S(26) end
			SK.Box(chx, chy, cw, S(20), T.Accent(), S(10))
			draw.SimpleText(ct, cf, chx + cw / 2, chy + S(10), SK.TextOn(T.Accent()), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	-- health
	local hp = math.max(0, client:Health())
	local maxhp = math.max(1, client:GetMaxHealth())
	local bw = w - pad * 2
	SK.Bar(x + pad, cy, bw, hp_h, hp / maxhp, col_hp, col_hp_bg)
	if hp > maxhp then
		-- overheal: gold overlay for the part above max, pulsing outline
		local over = math.Clamp((hp - maxhp) / maxhp, 0, 1)
		SK.Box(x + pad, cy, math.max(S(4), bw * over), hp_h, SK.Alpha(col_gold, 200), math.min(r, math.floor(hp_h / 2)))
		local pulse = 150 + 105 * math.sin(CurTime() * 6)
		surface.SetDrawColor(col_gold.r, col_gold.g, col_gold.b, pulse)
		surface.DrawOutlinedRect(x + pad - S(2), cy - S(2), bw + S(4), hp_h + S(4), S(2))
		SK.Text(OverText(hp - maxhp), SK.F(13, 800), x + pad + S(8), cy + hp_h / 2, col_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	elseif cv_label:GetBool() then
		local st = SK.HealthStatus(hp, maxhp)
		SK.Text(st, SK.F(13, 600), x + pad + S(8), cy + hp_h / 2, col_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
	SK.Text(SK.Num(hp), SK.F(18, 800), x + pad + bw - S(8), cy + hp_h / 2, col_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- ammo
	if has_ammo then
		local ay = cy + hp_h + pad
		draw.SimpleText(SK.Lang("hud_ammo", "AMMO"), SK.F(12, 700), x + pad, ay + S(6), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local atxt = AmmoText(clip, inv)
		local empty = clip == 0 and inv == 0
		SK.Text(atxt, SK.F(16, 800), x + pad + bw, ay + S(6), empty and col_red or T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		local frac = clipmax > 0 and clip / clipmax or 0
		SK.Bar(x + pad, ay + S(16), bw, ammo_h - S(6), frac, col_ammo, col_ammo_bg)
	end

	-- stamina (RMH Sprint) at the bottom of the panel
	if stam_slot > 0 then
		DrawStaminaSlot(x + pad, y + h - stam_slot, bw, stam_h, stam_slot, pad, stam, sprinting, exhausted, stamval, sopts, sfade, false)
	end
end)
