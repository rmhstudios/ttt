-- RMH TTT - the F1 "Help and Settings" window in the RMH style. This is the one RMH menu: a side menu with
-- TTT's Tutorial and Settings, every RMH settings page (Interface, Shop, Sound, Sprint, Credits, and the admin
-- pages for admins) and the tabs other addons add. !rmh, rmh_menu and !sprint open this same window.
-- It replaces HELPSCRN:Show and the ttt_helpscreen command from TTT's cl_help.lua and keeps what relies on them:
--   * the same convars on the Tutorial and Settings pages (with TTT's translated labels and tooltips)
--   * hook.Call("TTTSettingsTabs", GAMEMODE, dtabs) with a real (RMHSheet) DPropertySheet whose tab strip is
--     hidden: tabs other addons add (Randomat...) are listed in the side menu under "Addons"
--   * the Settings tab is found by its translated name and keeps :AddItem(panel) (Grenade Trajectories uses it)
--   * every TTTSettingsTabs function runs on its own, protected, so one broken addon can't keep the others out
--   * settings other addons put in the sandbox spawn menu (spawnmenu.AddToolMenuOption from PopulateToolMenu,
--     e.g. Viewmodel Stains, Hit Numbers) get a page under "Addons", since TTT has no spawn menu
-- Tabs other addons build out of plain Derma are restyled with RMHTTT.Controls.Themify.
-- F1 opens it and F1 again closes it; it reopens at the page you had open. TTT's own grey window is gone: if
-- the RMH window ever fails to build, the error is printed and a chat line says so.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT
local H = R.Help or {}
R.Help = H

local function S(px) return R.Theme.S(px) end
local function F(size, weight) return R.Skin and R.Skin.F(size, weight) or R.Theme.Font(size, weight) end
local function L(key, fallback)
	if R.Skin and R.Skin.Lang then return R.Skin.Lang(key, fallback) end
	if LANG and LANG.GetRawTranslation then return LANG.GetRawTranslation(key) or fallback or key end
	return fallback or key
end

local function Ready()
	return R.Theme and R.Theme.S and R.Controls and R.Controls.Header and R.Controls.Themify
		and vgui.GetControlTable("RMHFrame") and true or false
end

---------------------------------------------------------------------------
-- small builders (same look as the RMH settings window)
---------------------------------------------------------------------------
local function Add(canvas, pnl, mb)
	pnl:SetParent(canvas)
	pnl:Dock(TOP)
	pnl:DockMargin(0, 0, 0, S(mb or 6))
	return pnl
end

local function Check(canvas, label, cvar, tip)
	if not GetConVar(cvar) then return end
	local cb = vgui.Create("RMHCheckbox")
	cb:SetText(label)
	if tip and tip ~= "" then
		cb:SetTooltip(tip)
		cb:SetDescription(tip) -- shown under the label, wrapped
	end
	cb:SetConVar(cvar)
	return Add(canvas, cb)
end

local function Slider(canvas, label, cvar, min, max, dec, suffix)
	if not GetConVar(cvar) then return end
	local sl = vgui.Create("RMHSlider")
	sl:SetText(label)
	sl:SetMinMax(min, max)
	sl:SetDecimals(dec or 0)
	if suffix then sl:SetSuffix(suffix) end
	sl:SetConVar(cvar)
	return Add(canvas, sl)
end

-- a tooltip key only when the gamemode has a translation for it
local function Tip(key)
	local s = L(key, "")
	return s ~= key and s or ""
end

---------------------------------------------------------------------------
-- Tutorial tab: six pages drawn with the RMH theme (they were TTT's old pictures)
---------------------------------------------------------------------------
local function RoleColor(which)
	local SK = R.Skin
	local id = ({innocent = ROLE_INNOCENT or 0, traitor = ROLE_TRAITOR or 1, detective = ROLE_DETECTIVE or 2})[which]
	if SK and SK.RoleCol and id then return SK.RoleCol(id) end
	return ({innocent = Color(46, 204, 113), traitor = Color(231, 76, 60), detective = Color(52, 152, 219)})[which]
		or R.Theme.Accent()
end

local TUT = {
	{
		title = "Traitor versus Innocent",
		sub = "What a round of Trouble in Terrorist Town is about",
		cards = {
			{col = "traitor", icon = "icon16/user_red.png", title = "A few players are Traitors",
				text = "At the start of each round a small group is picked at random. Traitors know each other and work together to kill everyone else before the time runs out."},
			{col = "innocent", icon = "icon16/user_green.png", title = "Everyone else is Innocent",
				text = "Innocents don't know who the Traitors are. They win by killing every Traitor, or by staying alive until the round timer runs out."},
			{col = "accent", icon = "icon16/eye.png", title = "Trust no one",
				text = "Traitors are outnumbered, so they need stealth and lies. Innocents have to watch who does what, and decide who to trust."},
		},
	},
	{
		title = "Roles",
		sub = "Your role is shown at the start of the round, in the bottom-left corner",
		cards = {
			{col = "innocent", icon = "icon16/user_green.png", title = "Innocent",
				text = "No shop and no special tools. Look for evidence, stay with people you trust and shoot whoever you're sure is a Traitor."},
			{col = "detective", icon = "icon16/user_suit.png", title = "Detective",
				text = "Known to everyone and on the Innocent side. Detectives get credits and their own shop with tools for finding Traitors."},
			{col = "traitor", icon = "icon16/user_red.png", title = "Traitor",
				text = "Sees the other Traitors, gets credits and a shop full of deadly equipment. Can talk to the team privately."},
			{col = "accent", icon = "icon16/group.png", title = "More roles",
				text = "RMH TTT adds many more roles with their own goals and abilities. When you get one, the start of the round tells you whose side you are on and what you can do."},
		},
	},
	{
		title = "Equipment and credits",
		sub = "Traitors and Detectives buy special gear",
		cards = {
			{col = "accent", icon = "icon16/cart.png", title = "Open the shop with {+menu_context|C}",
				text = "Roles with a shop spend credits on weapons and items there. Each item says what it does and what it costs."},
			{col = "accent", icon = "icon16/coins.png", title = "Credits",
				text = "You start the round with some credits and earn more as it goes on. Traitors can send spare credits to each other in the shop's Transfer tab."},
			{col = "accent", icon = "icon16/gun.png", title = "Weapons lying around",
				text = "Everyone can pick up the guns and ammo spread around the map. Drop the weapon you're holding with {+menu|Q} to make room for another."},
		},
	},
	{
		title = "Bodies and evidence",
		sub = "The dead tell you more than you think",
		cards = {
			{col = "accent", icon = "icon16/magnifier.png", title = "Search bodies with {+use|E}",
				text = "Searching a body shows who it was, which side they were on, how they died and sometimes clues about the killer. It also lets everyone know they died."},
			{col = "detective", icon = "icon16/zoom.png", title = "Detectives dig deeper",
				text = "A Detective's search finds more, and the DNA scanner can follow traces from a body or a weapon back to the person who left them."},
			{col = "traitor", icon = "icon16/exclamation.png", title = "Watch what people do",
				text = "Someone who shoots a confirmed Innocent, hides bodies or acts strangely is worth keeping an eye on. Accuse carefully: shooting Innocents costs you karma."},
		},
	},
	{
		title = "Karma",
		sub = "Play fair or deal less damage",
		cards = {
			{col = "innocent", icon = "icon16/heart.png", title = "Everyone starts at 1000",
				text = "Your karma is shown on the scoreboard. With full karma your weapons do full damage."},
			{col = "traitor", icon = "icon16/heart_delete.png", title = "Hurting your own side costs karma",
				text = "Damaging or killing players on your own team lowers it, and lower karma means you deal less damage next round."},
			{col = "accent", icon = "icon16/arrow_refresh.png", title = "It comes back",
				text = "Karma slowly recovers each round you play clean, so one mistake doesn't ruin your evening."},
		},
	},
	{
		title = "Controls",
		sub = "The keys you need, as they are bound on your game",
		keys = {
			{"+menu_context", "C", "Open the shop (roles with a shop)"},
			{"+use", "E", "Use things, search bodies"},
			{"+menu", "Q", "Drop the weapon you are holding"},
			{"+speed", "SHIFT", "Sprint; as a Traitor also talks to your team"},
			{"+voicerecord", "X", "Voice chat"},
			{"messagemode2", "U", "Team chat"},
			{"+showscores", "TAB", "Scoreboard, karma and roles you know"},
			{"rmh_ping", "MOUSE3", "Ping what you look at (twice: danger; traitors hold ALT: team only)"},
			{"gm_showhelp", "F1", "This help and settings window"},
		},
	},
}

local function KeyName(bind, fallback)
	local k = input.LookupBinding(bind, true)
	-- the ping key is a setting (F1 > Pings), not a bind
	if not k and bind == "rmh_ping" and RMHTTT.Ping and RMHTTT.Ping.KeyName then return RMHTTT.Ping.KeyName() end
	return string.upper(k or fallback or "?")
end

-- "{+use|E}" in a card title becomes the key that is bound to it
local function Keys(text)
	return (string.gsub(text, "{([^|}]+)|([^}]+)}", function(bind, fallback) return KeyName(bind, fallback) end))
end

local function TutCard(parent, card)
	local T, C = R.Theme, R.Controls
	local p = vgui.Create("Panel", parent)
	p:Dock(TOP)
	p:DockMargin(0, 0, 0, S(10))
	p:SetTall(S(80))
	local function Body(w) return C.WrapText(card.text, F(15, 400), w - S(76) - S(16)) end
	local icon = Material(card.icon or "icon16/information.png", "smooth")
	p.PerformLayout = function(s, w)
		if w <= S(120) then return end
		C.FitTall(s, math.max(S(72), S(44) + #Body(w) * C.LineHeight(F(15, 400)) + S(14)))
	end
	p.Paint = function(s, w, h)
		local r = T.Radius()
		local col = card.col == "accent" and T.Accent() or RoleColor(card.col)
		C.Box(0, 0, w, h, T.Col("bg2"), r)
		-- icon tile in the card's colour
		local ts = S(48)
		C.Box(S(14), S(14), ts, ts, col, math.min(r, S(12)))
		if not icon:IsError() then
			local is = S(24)
			surface.SetMaterial(icon)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(S(14) + (ts - is) / 2, S(14) + (ts - is) / 2, is, is)
		end
		local x = S(76)
		draw.SimpleText(Keys(card.title), F(18, 700), x, S(14), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		local bf = F(15, 400)
		local lh = C.LineHeight(bf)
		local tc = T.Col("text")
		for i, line in ipairs(Body(w)) do
			draw.SimpleText(line, bf, x, S(42) + (i - 1) * lh, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end
	end
	return p
end

local function TutKeys(parent, keys)
	local T, C = R.Theme, R.Controls
	for _, k in ipairs(keys) do
		local row = vgui.Create("Panel", parent)
		row:Dock(TOP)
		row:DockMargin(0, 0, 0, S(8))
		row:SetTall(S(46))
		row.Paint = function(s, w, h)
			local r = T.Radius()
			C.Box(0, 0, w, h, T.Col("bg2"), r)
			local name = KeyName(k[1], k[2])
			local kf = F(16, 800)
			surface.SetFont(kf)
			local kw = math.max(S(48), surface.GetTextSize(name) + S(22))
			local acc = T.Accent()
			C.Box(S(8), S(8), kw, h - S(16), acc, math.min(r, S(8)))
			draw.SimpleText(name, kf, S(8) + kw / 2, h / 2, C.TextOn(acc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(k[3], F(16, 600), S(8) + kw + S(14), h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
end

local function BuildTutorial(parent)
	local T, C = R.Theme, R.Controls
	local pnl = vgui.Create("Panel", parent)
	pnl.rmh_native = true
	pnl.page = 1
	local count = #TUT

	local bar = vgui.Create("Panel", pnl)
	bar:Dock(BOTTOM)
	bar:SetTall(S(36))
	bar:DockMargin(0, S(10), 0, 0)

	local prev = vgui.Create("RMHButton", bar)
	prev:Dock(LEFT)
	prev:SetWide(S(130))
	prev:SetText(L("prev", "Previous"))
	prev:SetIcon("icon16/resultset_previous.png")

	local nextb = vgui.Create("RMHButton", bar)
	nextb:Dock(RIGHT)
	nextb:SetWide(S(130))
	nextb:SetStyle("primary")
	nextb:SetText(L("next", "Next"))

	local holder = vgui.Create("Panel", pnl)
	holder:Dock(FILL)
	local pages = {}

	local function Page(i)
		if IsValid(pages[i]) then return pages[i] end
		local data = TUT[i]
		local scroll = vgui.Create("RMHScroll", holder)
		scroll:Dock(FILL)
		local canvas = scroll:GetCanvas()
		canvas:DockPadding(0, 0, S(10), S(6))
		local head = vgui.Create("Panel", canvas)
		head:Dock(TOP)
		head:SetTall(S(64))
		head:DockMargin(0, 0, 0, S(6))
		head.Paint = function(s, w, h)
			draw.SimpleText(data.title, F(26, 800), 0, S(4), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw.SimpleText(data.sub, F(15, 500), 0, S(38), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			local a = T.Accent()
			surface.SetDrawColor(a.r, a.g, a.b, 120)
			surface.DrawRect(0, h - 1, w, 1)
		end
		for _, card in ipairs(data.cards or {}) do TutCard(canvas, card) end
		if data.keys then TutKeys(canvas, data.keys) end
		scroll.OnMouseWheeled = function(s, d)
			if s.VBar and s.VBar.Enabled then return s.VBar:OnMouseWheeled(d) end
		end
		pages[i] = scroll
		return scroll
	end

	local function Go(n)
		pnl.page = math.Clamp(n, 1, count)
		for i, p in pairs(pages) do if IsValid(p) then p:SetVisible(i == pnl.page) end end
		Page(pnl.page):SetVisible(true)
		holder:InvalidateLayout()
		prev:SetEnabled(pnl.page > 1)
		nextb:SetEnabled(pnl.page < count)
	end
	prev.DoClick = function() Go(pnl.page - 1) surface.PlaySound("ui/buttonclick.wav") end
	nextb.DoClick = function() Go(pnl.page + 1) surface.PlaySound("ui/buttonclick.wav") end

	-- page dots, clickable
	local dots = vgui.Create("Panel", bar)
	dots:Dock(FILL)
	dots.Paint = function(s, w, h)
		local d, gap = S(10), S(10)
		local total = count * d + (count - 1) * gap
		local x0 = math.floor((w - total) / 2)
		local mx, my = s:CursorPos()
		s.hot = nil
		for i = 1, count do
			local x = x0 + (i - 1) * (d + gap)
			local y = math.floor(h / 2 - d) - S(2)
			local hot = mx >= x - 3 and mx <= x + d + 3 and my >= 0 and my <= h
			if hot then s.hot = i end
			local col = i == pnl.page and T.Accent() or (hot and T.Col("text") or R.Skin.A("text", 70))
			C.Box(x, y, d, d, col, math.floor(d / 2))
		end
		draw.SimpleText(pnl.page .. " / " .. count, F(13, 700), w / 2, h - S(1), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end
	dots:SetCursor("hand")
	dots.OnMousePressed = function(s)
		if s.hot then Go(s.hot) surface.PlaySound("ui/buttonclick.wav") end
	end

	Go(1)
	return pnl
end

---------------------------------------------------------------------------
-- Settings tab (TTT's own client settings)
---------------------------------------------------------------------------
local function BuildSettings(parent)
	local C = R.Controls
	local scroll = vgui.Create("RMHScroll", parent)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		s:GetCanvas():InvalidateLayout()
	end
	-- DPanelList compatibility: addons (e.g. Grenade Trajectories) add their DForm to this tab with AddItem
	scroll.AddItem = function(s, item)
		if not IsValid(item) then return end
		item:SetParent(canvas)
		item:Dock(TOP)
		item:DockMargin(0, S(8), 0, S(4))
		C.Themify(item)
	end
	scroll.EnableVerticalScrollbar = function() end
	scroll.SetSpacing = function() end

	-- Interface
	C.Header(canvas, L("set_title_gui", "Interface"))
	Check(canvas, L("set_tips", "Show gameplay tips at the bottom of the screen while spectating"), "ttt_tips_enable")
	Slider(canvas, L("set_startpopup", "Start of round info popup duration"), "ttt_startpopup_duration", 0, 60, 0, " s")
	Check(canvas, L("set_minimal_id", "Minimalist Target ID under crosshair (no karma text, hints, etc)"), "ttt_minimal_targetid")
	Check(canvas, L("set_healthlabel", "Show health status label on health bar"), "ttt_health_label")
	Check(canvas, L("set_lowsights", "Lower weapon when using ironsights"), "ttt_ironsights_lowered", Tip("set_lowsights_tip"))
	Check(canvas, L("set_fastsw", "Fast weapon switch"), "ttt_weaponswitcher_fast", Tip("set_fastsw_tip"))
	Check(canvas, L("set_fastsw_menu", "Enable menu with fast weapon switch"), "ttt_weaponswitcher_displayfast", Tip("set_fastswmenu_tip"))
	Check(canvas, L("set_wswitch", "Disable weapon switch menu auto-closing"), "ttt_weaponswitcher_stay", Tip("set_wswitch_tip"))
	Check(canvas, L("set_cues", "Play sound cue when a round begins or ends"), "ttt_cl_soundcues")
	Check(canvas, L("set_msg_cue", "Play sound cue when a message is received"), "ttt_cl_msg_soundcue")
	Check(canvas, L("set_hide_unbuyable", "Hide unbuyable equipment"), "ttt_equipment_hide_unbuyable")

	-- Gameplay
	C.Header(canvas, L("set_title_play", "Gameplay settings"))
	Check(canvas, L("set_avoid_det", "Avoid being selected as Detective"), "ttt_avoid_detective", Tip("set_avoid_det_tip"))
	Check(canvas, L("set_specmode", "Spectate-only mode (always stay spectator)"), "ttt_spectator_mode", Tip("set_specmode_tip"))
	Check(canvas, L("set_mute", "Mute living players when dead"), "ttt_mute_team_check", Tip("set_mute_tip"))

	-- Language
	C.Header(canvas, L("set_title_lang", "Language settings"))
	if GetConVar("ttt_language") then
		local row = C.Row(canvas, 34)
		row:SetParent(canvas)
		local lbl = C.Label(row, L("set_title_lang", "Language"), 15, 500)
		lbl:Dock(LEFT)
		lbl:SetWide(S(170))
		local combo = vgui.Create("RMHCombo", row)
		combo:Dock(FILL)
		combo:AddChoice("Server default", "server default")
		combo:AddChoice("GMod language setting", "auto")
		local names = {}
		for id, name in pairs(LANG and LANG.GetLanguageNames and LANG.GetLanguageNames() or {}) do
			names[#names + 1] = {id = id, name = name}
		end
		table.sort(names, function(a, b) return tostring(a.name) < tostring(b.name) end)
		for _, n in ipairs(names) do combo:AddChoice(n.name, n.id) end
		combo:SetConVar("ttt_language")
		if not combo:GetSelectedID() then combo:SetValue(GetConVar("ttt_language"):GetString()) end
		C.Help(canvas, L("set_lang", "Select language:"))
	end

	-- Crosshair
	C.Header(canvas, L("set_title_cross", "Crosshair settings"))
	Check(canvas, L("set_cross_disable", "Disable crosshair completely"), "ttt_disable_crosshair")
	Check(canvas, L("set_cross_color_enable", "Enable custom crosshair color"), "ttt_crosshair_color_enable")
	if GetConVar("ttt_crosshair_color_r") then
		C.Help(canvas, L("set_cross_color", "Crosshair color"))
		local picker = Add(canvas, vgui.Create("RMHColorPicker"), 10)
		picker:SetColor(Color(GetConVar("ttt_crosshair_color_r"):GetInt(), GetConVar("ttt_crosshair_color_g"):GetInt(), GetConVar("ttt_crosshair_color_b"):GetInt()))
		picker.OnChange = function(_, col)
			RunConsoleCommand("ttt_crosshair_color_r", tostring(col.r))
			RunConsoleCommand("ttt_crosshair_color_g", tostring(col.g))
			RunConsoleCommand("ttt_crosshair_color_b", tostring(col.b))
		end
	end
	Slider(canvas, L("set_hip_cross_opacity", "Crosshair opacity"), "ttt_crosshair_opacity", 0, 1, 1)
	Slider(canvas, L("set_cross_opacity", "Ironsight crosshair opacity"), "ttt_ironsights_crosshair_opacity", 0, 1, 1)
	Slider(canvas, L("set_cross_brightness", "Crosshair brightness"), "ttt_crosshair_brightness", 0, 1, 1)
	Slider(canvas, L("set_cross_size", "Crosshair size"), "ttt_crosshair_size", 0.1, 3, 1)
	Slider(canvas, L("set_cross_thickness", "Crosshair thickness"), "ttt_crosshair_thickness", 1, 10, 0)
	Slider(canvas, L("set_cross_outlinethickness", "Crosshair outline thickness"), "ttt_crosshair_outlinethickness", 0, 4, 0)

	return scroll
end

---------------------------------------------------------------------------
-- other addons' settings
---------------------------------------------------------------------------
-- Run one hook's functions one by one, each protected: hook.Call stops at the first function that errors, so
-- one broken addon used to keep every addon after it out of the window (and could stop it from opening).
local function CallEach(event, ...)
	local fns = {}
	for id, fn in pairs(hook.GetTable()[event] or {}) do
		if isfunction(fn) then fns[#fns + 1] = {id = id, fn = fn} end
	end
	table.sort(fns, function(a, b) return tostring(a.id) < tostring(b.id) end)
	if GAMEMODE and isfunction(GAMEMODE[event]) then table.insert(fns, 1, {id = "GAMEMODE", fn = GAMEMODE[event], gm = true}) end
	for _, h in ipairs(fns) do
		local ok, err
		if h.gm then
			ok, err = xpcall(h.fn, debug.traceback, GAMEMODE, ...)
		elseif isstring(h.id) then
			ok, err = xpcall(h.fn, debug.traceback, ...)
		elseif IsValid(h.id) then -- hook.Add with a panel/entity as the name passes it first
			ok, err = xpcall(h.fn, debug.traceback, h.id, ...)
		else
			ok = true
		end
		if not ok then ErrorNoHalt("[RMH TTT] " .. event .. " hook '" .. tostring(h.id) .. "' failed: " .. tostring(err) .. "\n") end
	end
end

-- Settings other addons put in the sandbox spawn menu (Q -> Options/Utilities) with
-- spawnmenu.AddToolMenuOption from a PopulateToolMenu hook. TTT has no spawn menu, so those settings could not
-- be reached at all. Their hooks are run against a stand-in spawnmenu table that only records the options.
local function CollectToolMenu()
	local cats, order = {}, {}
	local record = function(tab, category, class, name, cmd, config, cpanel)
		if not isfunction(cpanel) then return end
		-- GMod's own Sandbox panels (Utilities > User/Admin: cleanup, undo, physgun, sandbox and player model
		-- settings) need the sandbox spawn menu and only threw errors or stayed empty here
		local info = debug.getinfo(cpanel, "S")
		local src = string.lower(string.gsub(info and info.short_src or "", "\\", "/"))
		if src == "lua/autorun/utilities_menu.lua" or string.find(src, "lua/includes/", 1, true)
			or string.find(src, "gamemodes/sandbox/", 1, true) then return end
		local cat = tostring(category or tab or "Other")
		if not cats[cat] then
			cats[cat] = {name = cat, options = {}}
			order[#order + 1] = cat
		end
		table.insert(cats[cat].options, {class = tostring(class or name or "?"), name = tostring(name or class or cat), fn = cpanel})
	end
	local noop = function() end
	local shim = setmetatable({AddToolMenuOption = record}, {__index = function() return noop end})
	local real = spawnmenu
	spawnmenu = shim
	CallEach("AddToolMenuTabs")
	CallEach("AddToolMenuCategories")
	CallEach("PopulateToolMenu")
	spawnmenu = real
	local list = {}
	for _, cat in ipairs(order) do list[#list + 1] = cats[cat] end
	table.sort(list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
	return list
end

-- server settings in the spawn menu only work for a listen server's host; on a dedicated server they do nothing
local function ServerOnly(opt)
	local n = string.lower(opt.name .. " " .. opt.class)
	return string.find(n, "admin", 1, true) or string.find(n, "server", 1, true)
end
local function CanUseServerSettings()
	if game.SinglePlayer() then return true end
	local lp = LocalPlayer()
	return IsValid(lp) and lp.IsListenServerHost and lp:IsListenServerHost() or false
end

-- a DForm that also understands the sandbox ControlPanel calls (AddControl, ClearControls...)
local function MakeControlPanel(parent, title)
	local form = vgui.Create("DForm", parent)
	form:SetName(title)
	form.ClearControls = function(s) s:Clear() end
	form.AddPanel = function(s, p) s:AddItem(p) end
	form.FillViaFunction = function(s, fn) fn(s) end
	form.ColorPicker = function(s, label, r, g, b, a)
		if label and label ~= "" then s:Help(label) end
		local mixer = vgui.Create("DColorMixer", s)
		mixer:SetTall(S(180))
		mixer:SetAlphaBar(a ~= nil and a ~= "")
		if r then mixer:SetConVarR(r) end
		if g then mixer:SetConVarG(g) end
		if b then mixer:SetConVarB(b) end
		if a and a ~= "" then mixer:SetConVarA(a) end
		s:AddItem(mixer)
		return mixer
	end
	form.KeyBinder = function(s, label1, cvar1, label2, cvar2)
		for _, pair in ipairs({{label1, cvar1}, {label2, cvar2}}) do
			if pair[2] and pair[2] ~= "" then
				local b = vgui.Create("DBinder", s)
				b:SetConVar(pair[2])
				b:SetTall(S(30))
				s:Help(tostring(pair[1] or pair[2]))
				s:AddItem(b)
			end
		end
	end
	form.AddControl = function(s, ctype, data)
		data = istable(data) and table.LowerKeyNames(data) or {}
		local t = string.lower(tostring(ctype or ""))
		local label = tostring(data.label or "")
		if t == "header" then
			if data.description then return s:Help(tostring(data.description)) end
		elseif t == "label" then
			return s:Help(tostring(data.text or label))
		elseif t == "checkbox" or t == "toggle" then
			local cb = s:CheckBox(label, data.command)
			if data.help then s:ControlHelp(tostring(data.help)) end
			return cb
		elseif t == "slider" then
			local dec = tonumber(data.decimals) or ((string.lower(tostring(data.type or "")) == "float") and 2 or 0)
			return s:NumSlider(label, data.command, tonumber(data.min) or 0, tonumber(data.max) or 100, dec)
		elseif t == "textbox" then
			return s:TextEntry(label, data.command)
		elseif t == "button" then
			local b = s:Button(label)
			b.DoClick = function()
				local lp = LocalPlayer()
				if IsValid(lp) and data.command then lp:ConCommand(tostring(data.command)) end
			end
			return b
		elseif t == "color" then
			return s:ColorPicker(label, data.red, data.green, data.blue, data.alpha)
		elseif t == "numpad" then
			return s:KeyBinder(data.label, data.command, data.label2, data.command2)
		elseif t == "combobox" or t == "listbox" then
			if not istable(data.options) then return end
			local combo = s:ComboBox(label)
			local names = table.GetKeys(data.options)
			table.sort(names, function(a, b) return tostring(a) < tostring(b) end)
			for _, name in ipairs(names) do
				local cvars = data.options[name]
				local current = istable(cvars) and next(cvars) ~= nil
				for cv, val in pairs(istable(cvars) and cvars or {}) do
					local c = GetConVar(cv)
					if not c or c:GetString() ~= tostring(val) then current = false end
				end
				combo:AddChoice(tostring(name), cvars, current)
			end
			combo.OnSelect = function(_, _, _, cvars)
				for cv, val in pairs(istable(cvars) and cvars or {}) do RunConsoleCommand(cv, tostring(val)) end
			end
			return combo
		end
		-- prop/material pickers and the like only make sense in sandbox
	end
	return form
end

-- one page per spawn menu category, one form per option; nil when nothing in it can be used here
local function BuildToolPage(parent, cat)
	local scroll = vgui.Create("RMHScroll", parent)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		s:GetCanvas():InvalidateLayout()
	end
	local any = false
	for _, opt in ipairs(cat.options) do
		if not ServerOnly(opt) or CanUseServerSettings() then
			local form = MakeControlPanel(canvas, opt.name)
			form:Dock(TOP)
			form:DockMargin(0, 0, 0, S(8))
			local ok, err = xpcall(opt.fn, debug.traceback, form)
			if not ok then ErrorNoHalt("[RMH TTT] settings panel '" .. opt.class .. "' failed: " .. tostring(err) .. "\n") end
			if istable(form.Items) and #form.Items > 0 then
				any = true
			else
				form:Remove()
			end
		end
	end
	if not any then
		scroll:Remove()
		return nil
	end
	return scroll
end

---------------------------------------------------------------------------
-- the window: a side menu (like the RMH settings) with every page in one place
---------------------------------------------------------------------------
local function CanSee(page)
	if R.Menu and R.Menu.CanSee then return R.Menu.CanSee(page) end
	return not page.admin
end

local function SizeKey()
	local f = GetConVar("rmh_ui_font")
	return tostring(R.Theme.Scale()) .. "|" .. (f and f:GetString() or "")
end

-- pageid: a settings page id (interface, shop, sprint...), "tutorial", "settings" or a tab name.
-- arg is handed to the page's build function (the Sprint page opens that sub tab).
function H.Open(pageid, arg)
	if IsValid(H.Frame) then
		if pageid and arg == nil and H.Frame.SelectPage and H.Frame:SelectPage(pageid) then
			H.Frame:MakePopup()
			return H.Frame
		end
		H.Frame:Remove()
	end
	local C, T = R.Controls, R.Theme
	if R.Menu and R.Menu.RegisterBuiltins then R.Menu.RegisterBuiltins() end

	local frame = vgui.Create("RMHFrame")
	H.Frame = frame
	frame:SetTitle(L("help_title", "Help and Settings"))
	frame:SetSubtitle("RMH Trouble in Terrorist Town  -  F1 opens and closes this window, !rmh opens it too")
	frame:SetIcon("icon16/cog.png")
	frame:SetSizable(true)
	frame:SetMinSize(720, 480)
	frame:SetRemember("help", math.min(ScrW(), S(1000)), math.min(ScrH(), S(700)))

	-- side menu
	local nav = vgui.Create("RMHScroll", frame)
	nav:Dock(LEFT)
	nav:DockMargin(0, 0, S(10), 0)
	nav:SetWide(S(190))
	nav.Paint = function(_, w, h) C.Box(0, 0, w, h, T.Col("bg2"), T.Radius()) end
	nav:GetCanvas():DockPadding(S(6), S(6), S(6), S(6))

	local function Section(text)
		local p = vgui.Create("Panel")
		nav:AddItem(p)
		p:Dock(TOP)
		p:DockMargin(S(4), #nav:GetCanvas():GetChildren() > 1 and S(8) or 0, 0, S(2))
		p:SetTall(S(20))
		p.Paint = function(_, w, h)
			draw.SimpleText(string.upper(text), F(12, 700), 0, h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- pages live in a DPropertySheet with its tab strip hidden, so TTTSettingsTabs addons can still add
	-- tabs (they show up in the side menu) and find the Settings tab by name
	local sheet = vgui.Create("RMHSheet", frame)
	sheet:Dock(FILL)
	sheet:SetTabsHidden(true)
	sheet.rmh_unified = true -- RMH's own TTTSettingsTabs hooks skip it: their pages are in the side menu
	frame.Sheet = sheet

	local items = {}
	local section -- the section new tabs are listed under; nil = another addon's tab
	local addons_listed = false

	local function SyncNav(tab)
		for _, it in ipairs(items) do
			local on = it.sheet.Tab == tab
			if IsValid(it.button) then it.button:SetSelected(on) end
			if on then
				H.lastpage = it.id
				if it.build and not it.built then
					it.built = true
					local holder = it.sheet.Panel
					local ok, err = pcall(it.build, holder, it.arg)
					if not ok then
						ErrorNoHalt("[RMH] settings page '" .. tostring(it.id) .. "' failed: " .. tostring(err) .. "\n")
						holder:Clear()
						local l = vgui.Create("DLabel", holder)
						l:Dock(FILL)
						l:SetContentAlignment(5)
						l:SetWrap(true)
						l:SetText("This page could not be built:\n" .. tostring(err))
						l:SetTextColor(T.Bad)
					end
					holder:InvalidateLayout()
				end
			end
		end
	end

	local function Select(it)
		sheet:SetActiveTab(it.sheet.Tab)
		SyncNav(it.sheet.Tab)
		sheet:InvalidateLayout()
	end

	sheet.OnActiveTabChanged = function(_, _, new) SyncNav(new) end
	sheet.OnSheetAdded = function(_, sh)
		if not section and not addons_listed then
			addons_listed = true
			Section("Addons")
		end
		local it = {sheet = sh, id = sh.rmh_id or sh.Name}
		local b = vgui.Create("RMHButton")
		nav:AddItem(b)
		b:Dock(TOP)
		b:DockMargin(0, 0, 0, S(4))
		b:SetStyle("tab")
		b:SetTall(S(34))
		b:SetContentAlignment(4)
		b:SetText(tostring(sh.Label or sh.Name or "?"))
		if sh.Icon then b:SetIcon(sh.Icon) end
		if sh.Tip and sh.Tip ~= "" then b:SetTooltip(sh.Tip) end
		b.DoClick = function() Select(it) surface.PlaySound("ui/buttonclick.wav") end
		it.button = b
		items[#items + 1] = it
		sh.rmh_item = it
	end

	local function AddPage(id, label, pnl, icon, tip)
		local sh = sheet:AddSheet(label, pnl, icon, false, false, tip)
		if sh then
			sh.rmh_id = id
			if sh.rmh_item then sh.rmh_item.id = id end
		end
		return sh
	end

	-- Trouble in Terrorist Town
	section = "ttt"
	Section("Trouble in Terrorist Town")
	local tut = BuildTutorial(sheet)
	AddPage("tutorial", L("help_tut", "Tutorial"), tut, "icon16/book_open.png", L("help_tut_tip", "How TTT works"))
	local settings = BuildSettings(sheet)
	-- named exactly like TTT does it: addons look the Settings tab up by LANG.GetTranslation("help_settings")
	local setname = LANG and LANG.GetTranslation and LANG.GetTranslation("help_settings") or L("help_settings", "Settings")
	AddPage("settings", setname, settings, "icon16/wrench.png", L("help_settings_tip", "Client-side settings"))

	-- RMH pages (built when first opened)
	local pages, adminpages = {}, {}
	for _, page in ipairs(R.Settings and R.Settings.Sorted() or {}) do
		if isfunction(page.build) and CanSee(page) then
			if page.admin then adminpages[#adminpages + 1] = page else pages[#pages + 1] = page end
		end
	end
	local function AddRMH(page)
		local holder = vgui.Create("Panel", sheet)
		holder.rmh_native = true
		local sh = AddPage(page.id, tostring(page.title or page.id), holder, page.icon, page.title)
		if sh and sh.rmh_item then
			sh.rmh_item.build = page.build
			if page.id == pageid then sh.rmh_item.arg = arg end
		end
	end
	section = "rmh"
	if #pages > 0 then Section("RMH") end
	for _, page in ipairs(pages) do AddRMH(page) end
	if #adminpages > 0 then Section("Server") end
	for _, page in ipairs(adminpages) do AddRMH(page) end
	section = nil

	-- other addons' tabs (Randomat, ...) and their additions to the Settings tab
	local before = {}
	for _, item in ipairs(sheet:GetItems()) do before[item.Panel] = true end
	CallEach("TTTSettingsTabs", sheet)

	-- settings other addons put in the sandbox spawn menu, which TTT doesn't have
	local taken = {}
	for _, item in ipairs(sheet:GetItems()) do taken[string.lower(tostring(item.Name))] = true end
	local ok, cats = pcall(CollectToolMenu)
	if not ok then
		ErrorNoHalt("[RMH TTT] spawn menu settings: " .. tostring(cats) .. "\n")
		cats = {}
	end
	for _, cat in ipairs(cats) do
		if not taken[string.lower(cat.name)] then
			local built, pnl = pcall(BuildToolPage, sheet, cat)
			if not built then
				ErrorNoHalt("[RMH TTT] settings page '" .. cat.name .. "' failed: " .. tostring(pnl) .. "\n")
			elseif IsValid(pnl) then
				AddPage("addon:" .. cat.name, cat.name, pnl, "icon16/plugin.png", cat.name .. " settings")
			end
		end
	end

	for _, item in ipairs(sheet:GetItems()) do
		if not before[item.Panel] then C.Themify(item.Panel) end
	end
	C.Themify(settings)

	function frame:SelectPage(id)
		local low = string.lower(tostring(id))
		for _, it in ipairs(items) do
			if it.id == id or string.lower(tostring(it.sheet.Name)) == low then
				Select(it)
				return true
			end
		end
		return false
	end

	if not (pageid and frame:SelectPage(pageid)) then
		if not (H.lastpage and frame:SelectPage(H.lastpage)) and items[1] then Select(items[1]) end
	end

	-- addons sometimes add controls to their tab after a delay (or when it is first shown): restyle new ones
	frame.Think = function(s)
		local base = vgui.GetControlTable("RMHFrame")
		if base and base.Think then base.Think(s) end
		if (s.nextthemify or 0) > RealTime() then return end
		s.nextthemify = RealTime() + 0.5
		local tab = sheet:GetActiveTab()
		local page = IsValid(tab) and tab:GetPanel()
		if IsValid(page) and page ~= tut then C.Themify(page) end
	end

	-- pages take their sizes when they are built: reopen on a scale or font change
	local key = SizeKey()
	hook.Add("RMHTTT_ThemeChanged", frame, function()
		if SizeKey() == key then return end
		key = SizeKey()
		timer.Simple(0, function()
			if not IsValid(frame) or H.Frame ~= frame then return end
			local cur = H.lastpage
			frame:Remove()
			H.Open(cur)
		end)
	end)

	-- F1 (gm_showhelp) toggles the window closed again
	frame.OnKeyCodePressed = function(s, code)
		if input.LookupKeyBinding(code) == "gm_showhelp" then s:Close() end
	end

	frame:MakePopup()
	return frame
end

---------------------------------------------------------------------------
-- hook into TTT: HELPSCRN:Show and the ttt_helpscreen command (F1 runs it) both open the RMH window
---------------------------------------------------------------------------
local function Fail(why)
	ErrorNoHalt("[RMH TTT] F1 window: " .. tostring(why) .. "\n")
	chat.AddText(Color(255, 120, 120), "[RMH] ", color_white, "The help and settings window could not open (see the console).")
end

function H.Toggle()
	if IsValid(H.Frame) then
		H.Frame:Close() -- F1 while open closes it
		return
	end
	if not Ready() then return Fail("the RMH interface is not loaded yet") end
	local ok, err = pcall(H.Open)
	if not ok then
		if IsValid(H.Frame) then H.Frame:Remove() end
		Fail(err)
	end
end

local function HelpCommand() H.Toggle() end

local function Install()
	if HELPSCRN and not HELPSCRN.RMH_Installed then
		HELPSCRN.RMH_Installed = true
		HELPSCRN.Show = function() H.Toggle() end
	end
	-- the gamemode's command may not go through the global HELPSCRN (forks keep it local): take it over
	local cmds = concommand.GetTable and concommand.GetTable()
	if not (istable(cmds) and cmds["ttt_helpscreen"] == HelpCommand) then concommand.Add("ttt_helpscreen", HelpCommand) end
end

hook.Add("PostGamemodeLoaded", "RMH_HelpScreen", Install)
hook.Add("Initialize", "RMH_HelpScreen", Install)
hook.Add("InitPostEntity", "RMH_HelpScreen", Install)
Install()
