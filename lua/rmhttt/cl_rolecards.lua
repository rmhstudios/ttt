-- RMH TTT - role cards (client). The first time you get a role, a card on the left of the screen explains it:
-- whose side you are on, what you can do (with your own key bindings) and how you win. It shows once per role,
-- ever (see sh_rolecards.lua for how that is remembered), and every card can be read again on the F1 menu's
-- "Roles" page or with the console command ttt_role_popup (your current role).
--
-- The card replaces Town of Terror's per-round tutorial window ("OK, I understand" / "Don't remind me again"),
-- which grabbed the mouse at the start of every round. The short round-start text at the bottom of the screen
-- (with your fellow traitors) is unchanged.

local R = RMHTTT
local RC = R.RoleCards
local T = R.Theme

local function S(px) return T.S(px) end
local function F(size, weight)
	if R.Skin and R.Skin.F then return R.Skin.F(size, weight) end
	return T.Font(size, weight)
end

---------------------------------------------------------------------------
-- card text. Keys in {braces} are replaced by the player's own bindings: {use} {menu} {reload} {speed}
-- {duck} {walk} {ping} {team}; MOUSE1/MOUSE2 are written out.
-- team: innocent | traitor | neutral | alone (own team, wins alone)
---------------------------------------------------------------------------
RC.Cards = {
	innocent = {team = "innocent",
		summary = "You don't know who anyone is, and nobody knows you. Some of the people around you are traitors.",
		keys = {
			{"{use}", "Search a body: who it was, how they died, and clues about the killer"},
			{"TAB", "Scoreboard: tag players as friend, suspect or kill"},
			{"{ping}", "Ping a spot or a player for everyone to see"},
		},
		goal = "Kill every traitor and independent killer, or survive until the time runs out."},
	traitor = {team = "traitor",
		summary = "You know who your fellow traitors are (red on the scoreboard). Everyone else thinks you're innocent.",
		keys = {
			{"{menu}", "Traitor shop: spend credits on weapons and gadgets"},
			{"{speed}", "Hold while talking: voice chat only your team hears"},
			{"{team}", "Team chat"},
			{"{walk} + {ping}", "Ping only your team"},
		},
		goal = "Kill everyone who isn't on the traitor team."},
	detective = {team = "innocent",
		summary = "Everyone knows you're the Detective, so the innocents trust you and the traitors hunt you.",
		keys = {
			{"{menu}", "Detective shop: body armour, radar, DNA tools and more"},
			{"{use}", "Search bodies: you see everything, including DNA samples"},
			{"{ping}", "Ping a spot or a player to give orders"},
		},
		goal = "Lead the innocents: find and kill every traitor."},
	survivalist = {team = "innocent",
		summary = "An innocent with survival skills: you have a shop of your own.",
		keys = {{"{menu}", "Survivalist shop: spend your credits on survival gear"}},
		goal = "Help the innocents kill every traitor."},
	phoenix = {team = "innocent",
		summary = "You come back to life once: some seconds after you die, you rise again.",
		keys = {},
		goal = "Help the innocents kill every traitor. Your first death isn't the end."},
	jester = {team = "neutral",
		summary = "You can't deal any damage. You want to be killed, but someone else has to do it.",
		keys = {},
		goal = "Get another player to kill you. Act suspicious, but not too suspicious."},
	serialkiller = {team = "alone",
		summary = "It's you against everyone. Guns do little damage in your hands: rely on your knife and your shop. "
			.. "Hide for too long and smoke gives away where you are.",
		keys = {
			{"MOUSE1", "Knife: stab (you move faster while it's out)"},
			{"{menu}", "Serial Killer shop"},
		},
		goal = "Be the last one standing."},
	infected = {team = "alone",
		summary = "You are fast and tough, and every melee hit spreads the infection.",
		keys = {
			{"MOUSE1", "Claws: hit a player to turn them into one of you"},
			{"{menu}", "Choose your abilities"},
		},
		goal = "Infect or kill everyone who isn't Infected."},
	glitch = {team = "innocent",
		summary = "To the traitors you look exactly like one of them. You don't know who they are, and you can't hear their team chat.",
		keys = {},
		goal = "Play along, find out who the traitors are and expose them."},
	medic = {team = "innocent",
		summary = "Your Medigun heals from a pool that refills while you aren't healing, and it can bring one body back to life per round.",
		keys = {
			{"MOUSE1", "Hold on a player to heal them"},
			{"MOUSE2", "Hold on a body to revive that player (once per round; they keep their role)"},
		},
		goal = "Keep the innocents alive and help them kill every traitor."},
	sheriff = {team = "innocent",
		summary = "Your revolver holds one bullet that kills whoever it hits.",
		keys = {{"MOUSE1", "Shoot. A traitor or killer gives the bullet back, an innocent costs you your life"}},
		goal = "Help the innocents kill every traitor. Be sure before you pull the trigger."},
	veteran = {team = "innocent",
		summary = "A few times per round you can go on alert: you take no damage, and whoever hurts you gets it right back. Nobody can see you're on alert.",
		keys = {
			{"MOUSE1", "Alert tool: go on alert"},
			{"BIND", "bind <key> rmh_veteran_alert to go on alert without switching weapons"},
		},
		goal = "Help the innocents kill every traitor."},
	mercenary = {team = "innocent",
		summary = "Your shop has both traitor and detective equipment, and nobody knows you have one.",
		keys = {{"{menu}", "Shop: traitor and detective items"}},
		goal = "Help the innocents kill every traitor. You earn credits by killing traitors and killers."},
	tracker = {team = "innocent",
		summary = "You see everyone's footprints, a colour per player, for a while after they walk by.",
		keys = {{"MOUSE1", "Tracking dart: mark one player per round and see them through walls for a while"}},
		goal = "Follow the trails, find the traitors and help the innocents kill them."},
	amnesiac = {team = "neutral",
		summary = "You've forgotten who you are.",
		keys = {{"{use}", "Search a body: you take over that player's role, whatever it was, and play on for its team"}},
		goal = "Pick a body, get its role, then win with your new team."},
	arsonist = {team = "alone",
		summary = "You carry a fuel can and you're fireproof. Nobody notices when you douse them.",
		keys = {
			{"MOUSE1", "Hold on a player close by to douse them"},
			{"MOUSE2", "Ignite everyone you've doused, all at once"},
		},
		goal = "Be the last one standing."},
	executioner = {team = "neutral",
		summary = "You have a target (shown on the right of your screen). Convince everyone they're a traitor.",
		keys = {},
		goal = "Get someone else to kill your target. If they die any other way, or by your hand, you become a Jester."},
	swapper = {team = "neutral",
		summary = "You can't deal any damage. Whoever kills you becomes the Swapper, and you come back with their role, weapons and credits.",
		keys = {},
		goal = "Get killed by someone whose role you want."},
	hypnotist = {team = "traitor",
		summary = "A traitor with a shop and a Brain Brush that turns the dead into traitors.",
		keys = {
			{"MOUSE1", "Brain Brush: hold on a body for a few seconds to revive that player as a Traitor (one use)"},
			{"{menu}", "Traitor shop"},
		},
		goal = "Kill everyone who isn't on the traitor team."},
	impostor = {team = "traitor",
		summary = "No shop, but a silent knife and a sabotage tablet.",
		keys = {
			{"MOUSE1", "Knife: instant kill from behind or on wounded players, then it needs to recharge"},
			{"MOUSE1", "Tablet: place a vent where you aim (traitor-only teleporters)"},
			{"MOUSE2", "Tablet: sabotage (lights out or comms jam), once per round"},
			{"{reload}", "Tablet: switch between lights and comms"},
			{"{use}", "On a vent: travel to the next one ({duck} + {use}: the previous one)"},
		},
		goal = "Kill everyone who isn't on the traitor team."},
	vampire = {team = "traitor",
		summary = "A traitor with a shop who feeds on the dead. Go too long without feeding and you start losing health.",
		keys = {
			{"{use}", "Hold on a body to drink it: heals you, takes its credits and makes the body disappear"},
			{"{menu}", "Traitor shop"},
		},
		goal = "Kill everyone who isn't on the traitor team."},
	janitor = {team = "traitor",
		summary = "A traitor with a shop who cleans up: bodies you clean vanish along with their DNA.",
		keys = {
			{"{use}", "Hold on a body to clean it away (a few charges per round)"},
			{"{menu}", "Traitor shop"},
		},
		goal = "Kill everyone who isn't on the traitor team."},
}

local TEAM_INFO = {
	innocent = {"Innocent team", function() return R.RoleColor(ROLE_INNOCENT or 0) end},
	traitor = {"Traitor team", function() return R.RoleColor(ROLE_TRAITOR or 1) end},
	neutral = {"Neutral", function() return Color(160, 160, 170) end},
	alone = {"On your own", nil},
}

local function RoleByKey(key)
	if key == "innocent" then return ROLE_INNOCENT or 0 end
	if key == "traitor" then return ROLE_TRAITOR or 1 end
	if key == "detective" then return ROLE_DETECTIVE or 2 end
	local d = TOT_ROLES and TOT_ROLES[key]
	return d and d.id or nil
end

local function KeyName(bind, fallback)
	local k = input.LookupBinding(bind, true)
	return string.upper(k or fallback or "?")
end

local function FillKeys(s)
	return (string.gsub(s, "{(%w+)}", function(w)
		if w == "use" then return KeyName("+use", "E") end
		if w == "menu" then return KeyName("+menu_context", "C") end
		if w == "reload" then return KeyName("+reload", "R") end
		if w == "speed" then return KeyName("+speed", "SHIFT") end
		if w == "duck" then return KeyName("+duck", "CTRL") end
		if w == "walk" then return KeyName("+walk", "ALT") end
		if w == "team" then return KeyName("messagemode2", "U") end
		if w == "ping" then return R.Ping and R.Ping.KeyName and R.Ping.KeyName() or "MOUSE3" end
		return "{" .. w .. "}"
	end))
end

-- a card for any role, including roles added later by other addons (built from their round-start text)
function RC.GetCard(key)
	local card = RC.Cards[key]
	if card then return card end
	local d = TOT_ROLES and TOT_ROLES[key]
	if not d then return nil end
	local text = LANG and LANG.TryTranslation and LANG.TryTranslation("info_popup_" .. key) or ""
	if text == "info_popup_" .. key then text = "" end
	text = string.gsub(text, "{%w+}", "")
	local team = d.is_traitor_team and "traitor" or d.is_innocent_team and "innocent" or d.is_own_team and "alone" or "neutral"
	card = {team = team, summary = string.Trim(text), keys = {}, goal = nil}
	RC.Cards[key] = card
	return card
end

---------------------------------------------------------------------------
-- drawing (shared by the HUD card and the F1 page). Returns the height; draws only when draw is true.
---------------------------------------------------------------------------
local function Lines(text, font, w) return R.Controls.WrapText(FillKeys(text), font, w) end

function RC.Layout(key, w, draw_it, x, y, opts)
	opts = opts or {}
	local card = RC.GetCard(key)
	if not card then return 0 end
	local role = RoleByKey(key)
	local rcol = role and R.RoleColor(role) or T.Accent()
	local pad = S(16)
	local inner = w - pad * 2 - S(4)
	local cx = x + pad + S(4)
	local cy = y + pad

	local f_small, f_name, f_body, f_key = F(12, 700), F(30, 800), F(15, 500), F(12, 800)
	local lh_body = R.Controls.LineHeight(f_body)
	local text, dim = T.Col("text"), T.Col("dim")

	-- top line: label on the left, team pill on the right
	local label = opts.label or "NEW ROLE"
	local team = TEAM_INFO[card.team] or TEAM_INFO.neutral
	local tname, tcolf = team[1], team[2]
	local tcol = tcolf and tcolf() or rcol
	if draw_it then
		draw.SimpleText(label, f_small, cx, cy + S(8), dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetFont(f_small)
		local tw = surface.GetTextSize(tname) + S(16)
		R.Skin.Box(x + w - pad - tw, cy, tw, S(18), ColorAlpha(tcol, 60), S(9))
		draw.SimpleText(tname, f_small, x + w - pad - tw / 2, cy + S(9), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	cy = cy + S(24)

	if draw_it then
		local name = role and R.RoleName(role) or key
		draw.SimpleText(name, f_name, cx, cy, rcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
	cy = cy + R.Controls.LineHeight(f_name) + S(4)

	for _, l in ipairs(Lines(card.summary or "", f_body, inner)) do
		if draw_it then draw.SimpleText(l, f_body, cx, cy, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
		cy = cy + lh_body
	end

	if card.keys and #card.keys > 0 then
		cy = cy + S(10)
		if draw_it then draw.SimpleText("WHAT YOU CAN DO", f_small, cx, cy, dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
		cy = cy + S(18)
		for _, k in ipairs(card.keys) do
			local kname = FillKeys(k[1])
			surface.SetFont(f_key)
			local kw = math.max(S(30), surface.GetTextSize(kname) + S(12))
			local tx = cx + kw + S(10)
			local lines = Lines(k[2], F(14, 500), inner - kw - S(10))
			local rowh = math.max(S(20), #lines * R.Controls.LineHeight(F(14, 500)))
			if draw_it then
				R.Skin.Box(cx, cy, kw, S(20), ColorAlpha(rcol, 70), S(4))
				draw.SimpleText(kname, f_key, cx + kw / 2, cy + S(10), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				for i, l in ipairs(lines) do
					draw.SimpleText(l, F(14, 500), tx, cy + S(2) + (i - 1) * R.Controls.LineHeight(F(14, 500)), text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				end
			end
			cy = cy + rowh + S(6)
		end
	end

	if card.goal then
		cy = cy + S(8)
		if draw_it then draw.SimpleText("HOW YOU WIN", f_small, cx, cy, dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
		cy = cy + S(18)
		for _, l in ipairs(Lines(card.goal, f_body, inner)) do
			if draw_it then draw.SimpleText(l, f_body, cx, cy, rcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
			cy = cy + lh_body
		end
	end

	if opts.footer then
		cy = cy + S(10)
		if draw_it then draw.SimpleText(opts.footer, F(12, 500), cx, cy, dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
		cy = cy + S(16)
	end

	local h = cy - y + pad
	if draw_it then
		-- role colour stripe down the left edge, inside the card's rounded corners
		R.Skin.Clip(x, y, w, h, T.Radius(), function()
			surface.SetDrawColor(rcol.r, rcol.g, rcol.b, rcol.a)
			surface.DrawRect(x, y, S(4), h)
		end)
	end
	return h
end

---------------------------------------------------------------------------
-- seen roles: server list + local file, merged
---------------------------------------------------------------------------
local FILE = "rmhttt/rolecards_seen.json"
local seen = {}
local server_ready = false
local ready_deadline = math.huge

local function LoadLocal()
	local t = file.Exists(FILE, "DATA") and util.JSONToTable(file.Read(FILE, "DATA") or "") or nil
	if istable(t) then
		for k, v in pairs(t) do
			if v and RC.ValidKey(k) then seen[k] = true end
		end
	end
end

local function SaveLocal()
	if not file.IsDir("rmhttt", "DATA") then file.CreateDir("rmhttt") end
	file.Write(FILE, util.TableToJSON(seen))
end

LoadLocal()

function RC.HasSeen(key) return seen[key] == true end

local function MarkSeen(key)
	if seen[key] then return end
	seen[key] = true
	SaveLocal()
	net.Start("RMH_RoleCards_Mark")
	net.WriteString(key)
	net.SendToServer()
end

net.Receive("RMH_RoleCards_Seen", function()
	local n = net.ReadUInt(8)
	local changed = false
	local on_server = {}
	for _ = 1, n do
		local k = net.ReadString()
		if RC.ValidKey(k) then
			on_server[k] = true
			if not seen[k] then
				seen[k] = true
				changed = true
			end
		end
	end
	-- roles only this PC knows about go to the server too, so a new PC won't show them again either
	for k in pairs(seen) do
		if not on_server[k] then
			net.Start("RMH_RoleCards_Mark")
			net.WriteString(k)
			net.SendToServer()
		end
	end
	if changed then SaveLocal() end
	server_ready = true
end)

local function Hello()
	net.Start("RMH_RoleCards_Hello")
	net.SendToServer()
end

hook.Add("InitPostEntity", "RMH_RoleCards", function()
	ready_deadline = RealTime() + 25 -- if the server never answers, go by this PC's list alone
	timer.Simple(2, Hello)
	timer.Simple(12, function() if not server_ready then Hello() end end)
end)

---------------------------------------------------------------------------
-- the HUD card
---------------------------------------------------------------------------
local showing -- {key, start, duration}

local function Duration(key)
	local card = RC.GetCard(key)
	local words = 0
	local function Count(s) for _ in string.gmatch(s or "", "%S+") do words = words + 1 end end
	if card then
		Count(card.summary)
		Count(card.goal)
		for _, k in ipairs(card.keys or {}) do Count(k[2]) end
	end
	return math.Clamp(9 + words * 0.2, 12, 26)
end

function RC.Show(key, label)
	if not RC.GetCard(key) then return false end
	showing = {key = key, start = RealTime(), duration = Duration(key), label = label}
	surface.PlaySound("buttons/button17.wav")
	return true
end

function RC.Hide() showing = nil end

function RC.ShowCurrent()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local key = RC.Key(lp:GetRole())
	if key then RC.Show(key, "YOUR ROLE") end
end

-- cl_tot_popup.lua asks this before opening Town of Terror's tutorial window
function RC.HandlesTutorial()
	return RC.cv_enabled:GetBool()
end

concommand.Add("rmh_rolecard_hide", RC.Hide)

hook.Add("HUDPaint", "RMH_RoleCards", function()
	if not showing then return end
	local t = RealTime() - showing.start
	if t > showing.duration then showing = nil return end
	local fade = math.min(1, t / 0.25, (showing.duration - t) / 0.6)
	local w = math.min(S(440), ScrW() * 0.4)
	-- measured once per card and width (the theme's scale or the screen size can change while it shows)
	if showing.w ~= w then
		showing.w = w
		showing.h = RC.Layout(showing.key, w, false, 0, 0, {footer = "Read it again any time: F1 > Roles"})
	end
	local h = showing.h
	local x = S(24) - (1 - fade) * S(40)
	local y = math.floor((ScrH() - h) / 2 - S(30))

	surface.SetAlphaMultiplier(fade)
	R.Skin.Panel(x, y, w, h, T.Col("bg"), T.Radius(), fade > 0.95 and nil or false)
	RC.Layout(showing.key, w, true, x, y, {label = showing.label, footer = "Read it again any time: F1 > Roles"})
	-- time left
	local a = T.Accent()
	local frac = 1 - t / showing.duration
	R.Skin.Clip(x, y, w, h, T.Radius(), function()
		surface.SetDrawColor(a.r, a.g, a.b, 200)
		surface.DrawRect(x + S(4), y + h - S(3), (w - S(4)) * frac, S(3))
	end)
	surface.SetAlphaMultiplier(1)
end)

-- first time in a round with a role: show its card. The role has to stay the same for a second (the round's
-- role messages can arrive a moment after the round starts, and the client briefly reads "innocent").
local cand, cand_since, last_state, round_began = nil, 0, nil, 0
timer.Create("RMH_RoleCards", 0.5, 0, function()
	local state = GetRoundState and GetRoundState()
	if state ~= last_state then
		if state == ROUND_ACTIVE then round_began = RealTime() end
		last_state = state
	end
	if not RC.cv_enabled:GetBool() then return end
	if not server_ready and RealTime() < ready_deadline then return end
	if state ~= ROUND_ACTIVE then cand = nil return end
	local lp = LocalPlayer()
	if not (IsValid(lp) and lp:Alive() and lp:IsTerror()) then cand = nil return end
	local key = RC.Key(lp:GetRole())
	if not key or seen[key] or not RC.GetCard(key) then cand = nil return end
	if cand ~= key then
		cand, cand_since = key, RealTime()
		return
	end
	if RealTime() - cand_since < 1 or RealTime() - round_began < 2 then return end
	cand = nil
	RC.Show(key)
	MarkSeen(key)
end)

---------------------------------------------------------------------------
-- F1 > Roles: every role's card
---------------------------------------------------------------------------
local function AllRoleKeys()
	local list = {}
	local function Add(key, role)
		if not RC.GetCard(key) then return end
		local d = TOT_ROLES and TOT_ROLES[role]
		local cv = d and GetConVar("ttt_" .. d.name_lower .. "_enabled")
		local team = RC.GetCard(key).team
		local order = ({innocent = 1, traitor = 2, neutral = 3, alone = 4})[team] or 5
		list[#list + 1] = {key = key, role = role, order = order, off = cv ~= nil and not cv:GetBool(),
			name = R.RoleName(role)}
	end
	Add("innocent", ROLE_INNOCENT or 0)
	Add("detective", ROLE_DETECTIVE or 2)
	Add("traitor", ROLE_TRAITOR or 1)
	for id, d in pairs(TOT_ROLES or {}) do
		if isnumber(id) and istable(d) and isstring(d.name_lower) then Add(d.name_lower, id) end
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		if a.role <= 2 or b.role <= 2 then return a.role < b.role end
		return a.name < b.name
	end)
	return list
end

local CARD = {}
function CARD:SetRole(info) self.info = info self:InvalidateLayout() end
function CARD:PerformLayout(w)
	if w <= 1 or not self.info then return end
	R.Controls.FitTall(self, RC.Layout(self.info.key, w, false, 0, 0, {footer = ""}))
end
function CARD:Paint(w, h)
	if not self.info then return end
	R.Skin.Box(0, 0, w, h, T.Col("panel"), T.Radius())
	local label = self.info.off and "OFF ON THIS SERVER" or (seen[self.info.key] and "ROLE" or "NOT PLAYED YET")
	RC.Layout(self.info.key, w, true, 0, 0, {label = label, footer = ""})
end
vgui.Register("RMHRoleCardPanel", CARD, "Panel")

local function BuildRoles(parent)
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	R.Controls.Header(canvas, "Roles", "What every role does, its keys and how it wins")
	R.Controls.Help(canvas, "The first time you get a role, its card shows up on the left of your screen. "
		.. "Type ttt_role_popup in the console to see your current role's card.")
	for _, info in ipairs(AllRoleKeys()) do
		local p = vgui.Create("RMHRoleCardPanel", canvas)
		p:Dock(TOP)
		p:DockMargin(0, 0, 0, S(8))
		p:SetRole(info)
	end
	return scroll
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.roles then return end
	R.Settings.Register("roles", {title = "Roles", icon = "icon16/vcard.png", order = 15, build = BuildRoles})
end
Register()
hook.Add("Initialize", "RMH_RoleCardsPage", Register)
