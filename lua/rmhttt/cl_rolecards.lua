-- RMH TTT - role cards (client): the F1 menu's "Roles" page. Every role has a card: whose side it is on, what it
-- can do (with your own key bindings) and how it wins. Your current role is pinned on top with an outline in its
-- colour, and a search box finds roles by name, team or anything on their card. ttt_role_popup opens the page.
--
-- Nothing pops up during the round: Town of Terror's per-round tutorial window ("OK, I understand" / "Don't
-- remind me again") stays off. The short round-start text at the bottom of the screen (with your fellow traitors)
-- is unchanged.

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
-- drawing a card. Returns the height; draws only when draw is true.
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

	-- an optional status line, then the role's name with the team pill on the right
	if opts.label then
		if draw_it then draw.SimpleText(opts.label, f_small, cx, cy + S(8), dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
		cy = cy + S(20)
	end
	local lh_name = R.Controls.LineHeight(f_name)
	local team = TEAM_INFO[card.team] or TEAM_INFO.neutral
	local tname, tcolf = team[1], team[2]
	local tcol = tcolf and tcolf() or rcol
	if draw_it then
		surface.SetFont(f_small)
		local tw = surface.GetTextSize(tname) + S(16)
		local ty = cy + math.floor((lh_name - S(18)) / 2)
		R.Skin.Box(x + w - pad - tw, ty, tw, S(18), ColorAlpha(tcol, 60), S(9))
		draw.SimpleText(tname, f_small, x + w - pad - tw / 2, ty + S(9), text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		local name = role and R.RoleName(role) or key
		draw.SimpleText(name, f_name, cx, cy, rcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
	cy = cy + lh_name + S(4)

	for _, l in ipairs(Lines(card.summary or "", f_body, inner)) do
		if draw_it then draw.SimpleText(l, f_body, cx, cy, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP) end
		cy = cy + lh_body
	end

	if card.keys and #card.keys > 0 then
		cy = cy + S(10)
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
-- your role: the one you have in the round being played. It is read only while you are alive (the client can
-- read "innocent" for a moment when a round starts, and a spectator who joined mid-round has no real role), is
-- kept after you die and is cleared when the next round gets ready.
---------------------------------------------------------------------------
local mine

timer.Create("RMH_RoleCardsMine", 0.5, 0, function()
	local state = GetRoundState and GetRoundState()
	local key = mine
	if state ~= ROUND_ACTIVE and state ~= ROUND_POST then
		key = nil
	else
		local lp = LocalPlayer()
		if IsValid(lp) and lp:Alive() and lp.IsTerror and lp:IsTerror() then
			local k = RC.Key(lp:GetRole())
			if k and RC.GetCard(k) then key = k end
		end
	end
	if key ~= mine then
		mine = key
		hook.Run("RMH_RoleCardsMine", mine)
	end
end)

function RC.Mine() return mine end

-- older versions remembered which cards had popped up: that list isn't used any more
if file.Exists("rmhttt/rolecards_seen.json", "DATA") then file.Delete("rmhttt/rolecards_seen.json") end

---------------------------------------------------------------------------
-- F1 > Roles: your role on top, a search box, every role's card
---------------------------------------------------------------------------
local function AllRoleKeys()
	local list = {}
	local function Add(key, role)
		local card = RC.GetCard(key)
		if not card then return end
		local d = TOT_ROLES and TOT_ROLES[role]
		local cv = d and GetConVar("ttt_" .. d.name_lower .. "_enabled")
		local order = ({innocent = 1, traitor = 2, neutral = 3, alone = 4})[card.team] or 5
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

-- everything the search box looks through: name, team and the whole card (with your own key bindings)
local function SearchText(info)
	local card = RC.GetCard(info.key) or {}
	local team = TEAM_INFO[card.team] or TEAM_INFO.neutral
	local parts = {info.name, info.key, card.team or "", team[1], card.summary or "", card.goal or ""}
	for _, k in ipairs(card.keys or {}) do
		parts[#parts + 1] = FillKeys(k[1])
		parts[#parts + 1] = FillKeys(k[2])
	end
	if info.off then parts[#parts + 1] = "off disabled" end
	return string.lower(table.concat(parts, " "))
end

-- every word typed has to appear somewhere ("traitor shop", "revive body")
local function Matches(text, words)
	for _, w in ipairs(words) do
		if not string.find(text, w, 1, true) then return false end
	end
	return true
end

local CARD = {}
function CARD:SetRole(info) self.info = info self:InvalidateLayout() end
-- the line above the name, only when there is something to say: the role is off on this server
function CARD:Label() return self.info.off and self.info.key ~= mine and "OFF ON THIS SERVER" or nil end
function CARD:PerformLayout(w)
	if w <= 1 or not self.info then return end
	R.Controls.FitTall(self, RC.Layout(self.info.key, w, false, 0, 0, {label = self:Label()}))
end
function CARD:Paint(w, h)
	local info = self.info
	if not info then return end
	local yours = info.key == mine
	local rcol = R.RoleColor(info.role)
	-- a role the server has turned off is drawn faded
	if info.off and not yours then surface.SetAlphaMultiplier(0.6) end
	R.Skin.Box(0, 0, w, h, T.Col("panel"), T.Radius())
	if yours then R.Skin.Box(0, 0, w, h, ColorAlpha(rcol, 26), T.Radius()) end
	RC.Layout(info.key, w, true, 0, 0, {label = self:Label()})
	surface.SetAlphaMultiplier(1)
	if yours then R.Skin.ROutline(0, 0, w, h, rcol, T.Radius(), math.max(2, S(2))) end
end
vgui.Register("RMHRoleCardPanel", CARD, "Panel")

local function BuildRoles(parent)
	local C = R.Controls
	local root = vgui.Create("Panel", parent)
	root:Dock(FILL)

	-- title and search box stay at the top while the list scrolls
	local top = vgui.Create("Panel", root)
	top:Dock(TOP)
	top:DockPadding(0, 0, S(10), 0)
	local header = C.Header(top, "Roles")
	local search = vgui.Create("RMHTextEntry", top)
	search:Dock(TOP)
	search:DockMargin(0, S(2), 0, S(10))
	search:SetTall(S(34))
	search:SetIcon("icon16/magnifier.png")
	search:SetPlaceholder("Search roles: a name, a team or what it can do")
	top:SetTall(header:GetTall() + S(12) + S(34) + S(12))

	local scroll = vgui.Create("RMHScroll", root)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))

	local function Label(text)
		local p = vgui.Create("Panel", canvas)
		p:Dock(TOP)
		p:DockMargin(S(2), S(2), 0, S(6))
		p:SetTall(S(18))
		p:SetMouseInputEnabled(false)
		p.text = text
		p.Paint = function(s, w, h)
			draw.SimpleText(s.text, F(12, 700), 0, h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if s.right then
				draw.SimpleText(s.right, F(12, 600), w, h / 2, T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end
		return p
	end

	local mine_label = Label("YOUR ROLE")
	local mine_card = vgui.Create("RMHRoleCardPanel", canvas)
	mine_card:Dock(TOP)
	mine_card:DockMargin(0, 0, 0, S(16))

	local all_label = Label("ALL ROLES")
	local cards, by_key = {}, {}
	for _, info in ipairs(AllRoleKeys()) do
		local p = vgui.Create("RMHRoleCardPanel", canvas)
		p:Dock(TOP)
		p:DockMargin(0, 0, 0, S(8))
		p:SetRole(info)
		p.find = SearchText(info)
		cards[#cards + 1] = p
		by_key[info.key] = info
	end

	local empty = vgui.Create("Panel", canvas)
	empty:Dock(TOP)
	empty:DockMargin(0, S(10), 0, 0)
	empty:SetTall(S(90))
	empty:SetMouseInputEnabled(false)
	empty.Paint = function(s, w, h)
		R.Skin.Box(0, 0, w, h, T.Col("panel"), T.Radius())
		draw.SimpleText("No role matches \"" .. (s.query or "") .. "\"", F(16, 700), w / 2, h / 2 - S(10),
			T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("Try a team (traitor, innocent, neutral) or an ability (shop, revive, knife)", F(13, 500),
			w / 2, h / 2 + S(12), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local function Refresh()
		if not IsValid(root) then return end
		local q = string.lower(string.Trim(search:GetText() or ""))
		local words = {}
		for w in string.gmatch(q, "%S+") do words[#words + 1] = w end

		-- your role is pinned on top while the search box is empty; searching lists it with the others
		local pinned = #words == 0 and mine and by_key[mine] or nil
		mine_label:SetVisible(pinned ~= nil)
		mine_card:SetVisible(pinned ~= nil)
		if pinned and mine_card.info ~= pinned then mine_card:SetRole(pinned) end

		local n = 0
		for _, p in ipairs(cards) do
			local show
			if #words == 0 then show = not (pinned and p.info.key == pinned.key)
			else show = Matches(p.find, words) end
			p:SetVisible(show)
			if show then n = n + 1 end
		end
		all_label.text = #words == 0 and "ALL ROLES" or "RESULTS"
		all_label.right = #words > 0 and (n == 1 and "1 role" or n .. " roles") or nil
		all_label:SetVisible(n > 0 and (pinned ~= nil or #words > 0))
		empty.query = q
		empty:SetVisible(n == 0)
		canvas:InvalidateLayout()
	end

	search.OnChange = function()
		Refresh()
		scroll:ScrollToTop()
	end
	-- your role changed (round started, you were converted, next round getting ready)
	hook.Add("RMH_RoleCardsMine", root, function()
		for _, p in ipairs(cards) do p:InvalidateLayout() end -- the "off on this server" line comes and goes
		Refresh()
	end)

	Refresh()
	return root
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.roles then return end
	R.Settings.Register("roles", {title = "Roles", icon = "icon16/vcard.png", order = 15, build = BuildRoles})
end
Register()
hook.Add("Initialize", "RMH_RoleCardsPage", Register)
