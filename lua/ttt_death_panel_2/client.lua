local delay_time = 0
local fadein_time = 0.5
local display_time = 5
local fadeout_time = 2.5
local bottom_align = 80

local killmsgs = {
	_hitboxes = {" in the head", " in the face", " in the neck", " in the pelvis", " in the crotch", " in the ass", " in the chest", " in the back", " in the upper arm", " in the forearm", " in the hand", " in the thigh", " in the calf", " in the foot", " in the torso", " in the arm", " in the leg",},
	shot = {"You were shot%s",},
	slash = {"You were stabbed%s",},
	slash_world = {"You were slashed to death%s",},
	proj = {"You caught %s%s from",},
	proj_world = {"You caught %s%s",},
	club = {"You were clubbed to death%s", "You were beaten to death%s", "You were clobbered to death%s", "You were bludgeoned to death%s", "You were walloped to death%s", "You were bashed to death%s",},
	burn = {"You were burnt to a crisp%s", "You were incinerated%s", "You were torched%s", "You were fried%s", "You were roasted%s", "You were toasted%s",},
	boom = {"You were blown up%s",},
	drown = {"You were drowned%s",},
	drown_nocauser = {"You drowned",},
	tele = {"You were telefragged%s",},
	crush = {"You were crushed%s",},
	push = {"You were pushed%s",},
	push_nocauser = {"You were pushed to your death%s",},
	fall = {"You fell after being pushed%s",},
	fall_short = {"You broke your legs after being pushed%s",},
	fall_nocauser = {"You fell to your death",},
	fall_short_nocauser = {"You broke your legs",},
	stomp = {"You were stomped on by a falling", "You were crushed by the weight of", "Your head was landed on by",},
	stomp_world = {"You were stomped on",},
	other = {"You were killed%s",},
	other_nocauser = {"You died",},
}

local causeroverride = {
	_dp2_ebarrel = "explosive barrel",
	_dp2_bed = "bed",
	_dp2_bedframe = "bed frame",
	_dp2_ketpot = "tea kettle",
	_dp2_cookpot = "cooking pot",
	_dp2_banana = "banana",
	_dp2_orange = "orange",
	_dp2_axe = "axe",
	_dp2_tpaper = "toilet paper",
	_dp2_golfdish = "goldfish",
	_dp2_tnt = "TNT",
	_dp2_amp = "Amplifier",
	_dp2_bust = "bust",
	_dp2_clock = "clock",
	_dp2_globe = "globe",
	_dp2_skull = "human skull",
	_dp2_rib = "human rib",
	_dp2_scapula = "human scapula",
	_dp2_spine = "human spine",
	_dp2_bowlb = "bowling ball",
	_dp2_bowlp = "bowling pin",
	_dp2_barrel = "barrel",
	_dp2_crate = "crate",
	_dp2_chair = "chair",
	_dp2_bench = "bench",
	_dp2_table = "table",
	_dp2_desk = "desk",
	_dp2_couch = "couch",
	_dp2_door = "door",
	_dp2_wheel = "wheel",
	_dp2_mwave = "microwave",
	_dp2_dryer = "dryer",
	_dp2_bottle = "bottle",
	_dp2_stool = "stool",
	_dp2_rock = "rock",
	_dp2_bucket = "bucket",
	_dp2_stove = "stove",
	_dp2_toilet = "toilet",
	_dp2_fridge = "fridge",
	_dp2_shelf = "shelf",
	_dp2_doll = "doll",
	_dp2_mug = "coffee mug",
	_dp2_computer = "computer",
	_dp2_monitor = "monitor",
	_dp2_keyboard = "keyboard",
	_dp2_console = "console",
	_dp2_fcab = "filing cabinet",
	_dp2_filebox = "file box",
	_dp2_scase = "suitcase",
	_dp2_radio = "radio",
	_dp2_bicycle = "bicycle",
	_dp2_tcan = "trash can",
	_dp2_turtle = "turtle",
	_dp2_vendmac = "vending machine",
	_dp2_basket = "basket",
	_dp2_cblock = "cinder block",
	_dp2_potplant = "potted plant",
	_dp2_pot = "pot",
	_dp2_paintcan = "paint can",
	_dp2_pizzabox = "box of pizza",
	_dp2_fexting = "fire extinguisher",
	_dp2_pframe = "picture frame",
	_dp2_cbatt = "car battery",
	_dp2_canister = "propane canister",
	_dp2_drawer = "drawer",
	_dp2_dresser = "dresser",
	_dp2_gascan = "gas can",
	_dp2_counter = "counter",
	_dp2_cart = "cart",
	_dp2_barr = "barricade",
	_dp2_buoy = "buoy",
	_dp2_cone = "traffic cone",
	_dp2_tire = "tire",
	_dp2_hook = "hook",
	_dp2_cbox = "cardboard box",
	_dp2_cboard = "clipboard",
	_dp2_binder = "binder",
	_dp2_npaper = "newspaper",
	_dp2_harpoon = "harpoon",
	_dp2_beam = "beam",
	_dp2_tbin = "trash bin",
	_dp2_dumpster = "dumpster",
	_dp2_pallet = "wooden pallet",
	_dp2_kennel = "dog kennel",
	_dp2_magnet = "magnet",
	_dp2_lamp = "lamp",
	_dp2_lamppost = "lamppost",
	_dp2_saw = "sawblade",
	_dp2_radiator = "radiator",
	_dp2_bathtub = "bathtub",
	_dp2_fence = "fence",
	_dp2_mattress = "mattress",
	_dp2_shoe = "shoe",
	_dp2_cactus = "cactus",
	_dp2_wrench = "wrench",
	_dp2_wmelon = "watermelon",
	_dp2_ticblock = "tick-tack-toe block",
	func_breakable = "breakable object",
	player = "fellow terrorist",
}

local indefwords = {
	a = true,
	an = true,
	the = true,
	another = true,
	some = true,
	something = true,
	somebody = true,
	someone = true,
	no = true,
	nothing = true,
	nobody = true,
	none = true,
	any = true,
	anything = true,
	anybody = true,
	anyone = true,
	every = true,
	everything = true,
	everyone = true,
	what = true,
	whatever = true,
	who = true,
	whoever = true,
	whom = true,
	whomever = true,
	each = true,
	either = true,
	both = true,
	several = true,
	various = true,
}

local consonantsound = {
	ewe = true,
	oaxaca = true,
	one = true,
	once = true,
	onceler = true,
	oncest = true,
	onesie = true,
	ouija = true,
}

local vowelsound = {
	["11"] = true,
	heir = true,
	heirdom = true,
	heirless = true,
	heirloom = true,
	heirress = true,
	honest = true,
	honestly = true,
	honesty = true,
	honor = true,
	honorable = true,
	honorably = true,
	honorary = true,
	honour = true,
	honourable = true,
	honourably = true,
	hour = true,
	hourglass = true,
	hourly = true,
	yttrium = true,
}

do -- dumb workaround since you can't get these strings with language.GetPhrase
	local f = file.Open("resource/language/npc-ents_english.txt", "rb", "GAME")

	if not f then
		goto done
	end

	local lshift = bit.lshift
	local bufsize = 2 ^ 12 - 2
	local buf = {}
	local parts = {}
	local str

	local b1, b2 = f:ReadByte(), f:ReadByte()
	local be

	if b1 == 0xFF and b2 == 0xFE then -- utf-16 le bom
		be = false
	elseif b1 == 0xFE and b2 == 0xFF then -- utf-16 be bom
		be = true
	elseif b1 == 0xEF and b2 == 0xBB and f:ReadByte() == 0xBF then -- utf-8 bom
		str = f:Read()
		goto isutf8
	elseif b1 == 0x22 and b2 == 0 then -- utf-16 le
		f:Seek(0)
		be = false
	elseif b1 == 0 and b2 == 0x22 then -- utf-16 be
		f:Seek(0)
		be = true
	elseif b1 == 0x22 and b2 ~= 0 then -- utf-8
		f:Seek(0)
		str = f:Read()
		goto isutf8
	else
		f:Close()
		goto done
	end

	while f:Tell() < f:Size() do
		-- workaround for a bug introduced in Sep 18 update for dev/x86-64 branch
		local bufsize_clamped = math.min(bufsize, f:Size() - f:Tell())

		local bytes = {f:Read(bufsize_clamped):byte(1, bufsize_clamped)}

		local n, pos, endpos = 0, 1, #bytes

		local c1, c2, c, h
		while pos < endpos do
			c1, c2 = bytes[pos + 1], bytes[pos]
			pos = pos + 2

			if be then
				c1, c2 = c2, c1
			end
			c = lshift(c1, 8) + c2

			if c > 0xD7FF and c < 0xE000 then
				h = lshift(c - 0xD800, 10)

				c1, c2 = bytes[pos + 1], bytes[pos]
				pos = pos + 2

				if be then
					c1, c2 = c2, c1
				end
				c = lshift(c1, 8) + c2

				c = c + h - 0x2400
			end

			n = n + 1
			buf[n] = c
		end

		if n > 0 then
			parts[#parts + 1] = utf8.char(unpack(buf, 1, n))
		end
	end

	str = table.concat(parts)

	::isutf8::

	local kv = util.KeyValuesToTable(str)

	if kv and kv.tokens then
		kv = kv.tokens
	else
		f:Close()
		goto done
	end

	local overrides = causeroverride
	local getphrase = language.GetPhrase

	for k, v in pairs(kv) do
		if not overrides[k] and getphrase(k) == k then
			overrides[k] = v
		end
	end

	f:Close()
	::done::
end

timer.Simple(0, function()
	if _G.DP2_CAUSEROVERRIDE then
		for k, v in pairs(_G.DP2_CAUSEROVERRIDE) do
			causeroverride[k] = v
		end
	end
end)

-- RMH: everything below is the reskinned panel (RMH theme when RMHTTT is loaded, standalone otherwise).
-- Same net message, timing, slide/fade animation and stacking as the original TTT Death Panel 2.
-- Fixes: killers with a Town of Terror role (ids 3+) made the panel error (role name lookup returned nil)
-- or showed "Spectator" (ToT's role 3 collided with the panel's spectator marker); the detective-team bool
-- was read even when the server did not send it; an unknown weapon enum passed a number to GetPhrase.

local function definefonts()
	local fontdata = {
		font = "Bebas Neue",
		extended = true,
		size = 28,
	}

	surface.CreateFont("dp2_BebasNeue_28", fontdata)
	fontdata.size = 48
	surface.CreateFont("dp2_BebasNeue_48", fontdata)
	fontdata.size = 80
	surface.CreateFont("dp2_BebasNeue_80", fontdata)
	fontdata.font = system.IsLinux() and "DejaVu Sans" or system.IsOSX() and "Helvetica" or "Tahoma"
	fontdata.size = 16
	surface.CreateFont("dp2_Tahoma_16", fontdata)
end

local FALLBACK = {
	bg = Color(0, 0, 10, 215), bg2 = Color(0, 0, 10, 235), panel = Color(30, 30, 40, 235),
	text = Color(240, 232, 224), dim = Color(170, 165, 160), accent = Color(224, 180, 16),
}
local YELLOW = Color(224, 180, 16)
local SPEC_COL = Color(136, 152, 16)

local function RMH() return RMHTTT and RMHTTT.Theme and RMHTTT.Theme.Col and RMHTTT.Skin and RMHTTT.Skin.F and RMHTTT or nil end
local function Col(key)
	local R = RMH()
	if R then return R.Theme.Col(key) end
	return FALLBACK[key] or color_white
end
local function S(px)
	local R = RMH()
	if R then return R.Theme.S(px) end
	return px
end
local function Radius()
	local R = RMH()
	if R then return R.Theme.Radius() end
	return 0
end

-- font by role: "cause", "cause_big", "nick", "role", "small"
local function Font(kind)
	local R = RMH()
	if R then
		local F = R.Skin.F
		if kind == "cause" then return F(20, 700) end
		if kind == "cause_big" then return F(30, 800) end
		if kind == "nick" then return F(30, 800) end
		if kind == "role" then return F(26, 900) end
		return F(15, 600)
	end
	if definefonts then
		definefonts()
		definefonts = nil
	end
	if kind == "cause" then return "dp2_BebasNeue_28" end
	if kind == "cause_big" or kind == "nick" then return "dp2_BebasNeue_48" end
	if kind == "role" then return "dp2_BebasNeue_48" end
	return "dp2_Tahoma_16"
end

local function Box(x, y, w, h, col, r)
	if r > 0 and w >= r * 2 and h >= r * 2 then
		draw.RoundedBox(r, x, y, w, h, col)
	else
		surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
		surface.DrawRect(x, y, w, h)
	end
end

local function TextSize(font, text)
	surface.SetFont(font)
	return surface.GetTextSize(text)
end

local function TextOn(col)
	return (col.r * 0.299 + col.g * 0.587 + col.b * 0.114) > 160 and color_black or color_white
end

-- role id as the server sends it is GetRole() + 1 (0 = no / hidden role)
local function RoleInfo(role, detectiveTeam, spectator)
	if spectator then return "Spectator", SPEC_COL end
	local id = role - 1

	-- RMH: Town of Terror / RMH roles first (this pack); Randomat's Custom Roles shim may define CR_VERSION
	-- without CR's role tables, so the CR branch below is only used when those tables really exist
	local R = RMHTTT
	if TOT_ROLES and R and R.RoleName then
		local name = R.RoleName(id)
		if name and name ~= "Unknown" then
			return name, (R.RoleColor and R.RoleColor(id)) or YELLOW
		end
	end

	if CR_VERSION and istable(ROLE_STRINGS) then
		local function In(t) return istable(t) and t[id] end
		local function Simple(t) return istable(t) and t["simple"] or nil end
		local col
		if detectiveTeam then
			col = Simple(COLOR_DETECTIVE)
		elseif In(INNOCENT_ROLES) then
			col = Simple(COLOR_INNOCENT)
		elseif In(TRAITOR_ROLES) then
			col = Simple(COLOR_TRAITOR)
		elseif In(JESTER_ROLES) then
			col = Simple(COLOR_JESTER)
		elseif In(INDEPENDENT_ROLES) then
			col = Simple(COLOR_INDEPENDENT)
		elseif In(MONSTER_ROLES) then
			col = Simple(COLOR_MONSTER)
		end
		return ROLE_STRINGS[id] or "A mysterious person", col or YELLOW
	end

	-- RMH: RMH helpers without ToT loaded (vanilla three roles)
	if R and R.RoleName then
		local name = R.RoleName(id)
		if name and name ~= "Unknown" then
			return name, (R.RoleColor and R.RoleColor(id)) or YELLOW
		end
	end
	local rd = TOT_ROLES and TOT_ROLES[id]
	if rd and rd.name then return rd.name, rd.color or YELLOW end

	local vanilla = ({"innocent", "traitor", "detective"})[role]
	if vanilla then
		return LANG.TryTranslation(vanilla), ({Color(32, 180, 16), Color(192, 40, 32), Color(16, 96, 192)})[role]
	end
	return "A mysterious person", YELLOW
end

local panel_existing

local function removepanel(_, pnl)
	if IsValid(pnl) then
		pnl:Remove()

		if pnl == panel_existing then
			panel_existing = nil
		end
	end
end

local function DeathPanel(ply, role, hits, totaldmg, cause, causer, killstreak, hitbox, detectiveTeam)
	local spectator = false

	if role > 0 and IsValid(ply) and ply:IsPlayer() then
		if DetectiveMode() and ScoreGroup(ply) == GROUP_SPEC then
			spectator = true -- RMH: was `role = 4`, which is a real role id in Town of Terror
		end
	else
		role = 0
		ply = Entity(0)
	end

	local causestr = role == 0 and (killmsgs[cause .. "_world"] or not causer and killmsgs[cause .. "_nocauser"]) or killmsgs[cause]
	causestr = causestr or killmsgs.other -- RMH: guard unknown causes
	causestr = causestr[math.random(#causestr)]
	local art

	if causer then
		local causerl = causer and causer:lower()
		local firstword = causerl and causerl:match("^%S+")
		art = not firstword and "a " or indefwords[firstword] and "" or consonantsound[firstword] and "a " or vowelsound[firstword] and "an " or causer:find("^[FHLMNRSX][^AEIOU%l]") and "an " or causer:find("^[U]%L") and "a " or causer:find("^[Ee]u") and "a " or causer:find("^[Uu][bcfklrstv][aeiou]") and "a " or causer:find("^[Uu]ni[^mn]") and "a " or causerl:find("^[aeiou]") and "an " or "a "
	end

	if cause:sub(1, 4) == "proj" then
		causestr = causestr:format(art or "a ", causer or "projectile")
	else
		causestr = causestr:format((hitbox and killmsgs._hitboxes[hitbox] or "") .. (causer and (" %s %s%s"):format(role > 0 and "with" or "by", art, causer) or "") .. (role > 0 and " by" or ""))
	end

	local rolename, rolecol
	if role > 0 then rolename, rolecol = RoleInfo(role, detectiveTeam, spectator) end
	local accent = rolecol or (RMH() and RMHTTT.Theme.Accent()) or YELLOW

	local pad = S(12)
	local f_cause = Font(role > 0 and "cause" or "cause_big")
	local f_nick, f_role, f_small = Font("nick"), Font("role"), Font("small")

	local cw, ch = TextSize(f_cause, causestr)
	local width = cw + pad * 2 + S(4)
	local height = pad + ch + pad

	local nick, nw, nh, rw, rh, av_s
	if role > 0 then
		nick = ply:Nick()
		nw, nh = TextSize(f_nick, nick)
		rw, rh = TextSize(f_role, rolename)
		av_s = math.max(S(72), nh + rh + S(8))
		width = math.max(width, S(4) + pad + av_s + pad + math.max(nw, rw + S(20)) + pad)
		height = height + av_s + pad
	end

	local drawhits = GetGlobalBool("ttt_death_panel_damage_taken") and hits > 0
	local hitparts, hitw, hith
	if drawhits then
		hitparts = {"Damage taken: ", tostring(totaldmg), " in ", tostring(hits), hits == 1 and " hit" or " hits"}
		hitw = 0
		for _, p in ipairs(hitparts) do
			local w, h = TextSize(f_small, p)
			hitw = hitw + w
			hith = h
		end
		width = math.max(width, S(4) + pad + hitw + pad)
		height = height + hith + pad
	end

	local panel = vgui.Create("Panel")
	panel:SetMouseInputEnabled(false)
	panel:SetKeyboardInputEnabled(false)

	local top_h = pad + ch + pad
	panel.Paint = function(s, w, h)
		local r = Radius()
		Box(0, 0, w, h, Col("bg"), r)
		Box(0, 0, S(4), h, accent, 0)
		local x0 = S(4) + pad
		draw.SimpleText(causestr, f_cause, x0, pad, Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local y = top_h
		if role > 0 then
			local tx = x0 + av_s + pad
			draw.SimpleText(nick, f_nick, tx, y, YELLOW, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			local chip_h = rh + S(4)
			local chip_y = y + av_s - chip_h
			Box(tx, chip_y, rw + S(20), chip_h, rolecol, math.floor(chip_h / 2))
			draw.SimpleText(rolename, f_role, tx + S(10), chip_y + chip_h / 2, TextOn(rolecol), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			y = y + av_s + pad
		end
		if drawhits then
			local bg2 = Col("bg2")
			surface.SetDrawColor(bg2.r, bg2.g, bg2.b, bg2.a or 255)
			surface.DrawRect(S(4), y - pad / 2, w - S(4), h - y + pad / 2)
			local x = x0
			for i, p in ipairs(hitparts) do
				local c = (i == 2 or i == 4) and accent or Col("text")
				draw.SimpleText(p, f_small, x, y, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				x = x + TextSize(f_small, p)
			end
		end
	end

	if role > 0 then
		local av = vgui.Create("AvatarImage", panel)
		av:SetPos(S(4) + pad, top_h)
		av:SetSize(av_s, av_s)
		av:SetPlayer(ply, 184)
	end

	local bottom_off = S(bottom_align)
	panel:SetSize(width, height)
	panel:CenterHorizontal()
	panel:AlignBottom(bottom_off)
	local x, y = panel:GetPos()
	panel:AlignBottom(-height)
	panel:MoveTo(x, y, fadein_time, delay_time, 0.3)
	panel:AlphaTo(0, fadeout_time, delay_time + fadein_time + display_time, removepanel)
	local pnl_ex = panel_existing
	panel_existing = panel

	-- not sure why this would happen in a normal game, but just in case
	if IsValid(pnl_ex) then
		panel.panel_existing = pnl_ex
		local to_y = y

		while IsValid(pnl_ex) do
			local ex = pnl_ex:GetPos()
			local _, eh = pnl_ex:GetSize()
			pnl_ex:Stop()
			pnl_ex:AlphaTo(0, fadeout_time, 0, removepanel)
			pnl_ex:MoveTo(ex, to_y - eh - pad, fadein_time * 1.1, delay_time, 0.3)
			pnl_ex = pnl_ex.panel_existing
			to_y = to_y - eh - pad
		end
	end
end

local cause2str = {"other", "push", "fall", "fall_short", "shot", "drown", "boom", "burn", "proj", "club", "slash", "tele", "stomp", "crush",}

net.Receive("ttt_death_panel", function()
	local idx = net.ReadUInt(math.max(1, math.ceil(math.log(game.MaxPlayers()) / math.log(2)))) + 1
	local role = net.ReadUInt(8)
	local hits = net.ReadUInt(8)
	local totaldmg = net.ReadUInt(16)
	local cause = cause2str[net.ReadUInt(4) + 1] or "other"
	local hitbox

	if cause == "shot" then
		hitbox = net.ReadUInt(5)
	end

	local causer = net.ReadBool() and net.ReadUInt(8) or net.ReadString()
	local killstreak = role > 0 and net.ReadUInt(8) or 0
	-- RMH: the server only writes this bool when role > 0
	local detectiveTeam = role > 0 and net.ReadBool() or false

	if causer == 0 or causer == "" then
		causer = nil
	elseif causeroverride[causer] then
		local override = causeroverride[causer]
		causer = override ~= "" and override or nil
	else
		local wname

		if isnumber(causer) then
			wname = EnumToWep and EnumToWep(causer)
		elseif isstring(causer) then
			local wep = util.WeaponForClass(causer)
			wname = wep and wep.PrintName
		end

		local name = tostring(wname or causer) -- RMH: GetPhrase needs a string (unknown enums were numbers)
		local trans = LANG.TryTranslation(name)
		causer = trans ~= name and trans or language.GetPhrase(name)
	end

	local ok, err = pcall(DeathPanel, Entity(role > 0 and idx or 0), role, hits, totaldmg, cause, causer, killstreak, hitbox, detectiveTeam)
	if not ok then ErrorNoHalt("[Death Panel] " .. tostring(err) .. "\n") end
end)
