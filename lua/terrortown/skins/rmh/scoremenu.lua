-- RMH TTT - "rmh" end-of-round report (TOT_RegisterScoreMenuSkin). Replaces only the window; every number
-- comes from CLSCORE exactly as vanilla/Town of Terror compute it:
--   * win banner from CLSCORE.WinTypes (vanilla, ToT role win ids, stalemate addon), incl. ToT's "bees win"
--   * highlights: every award AWARDS produces (ToT's cl_tot_awards replaces the table), seeded like vanilla
--     so all clients see the same picks
--   * events: CLSCORE:TextForEvent / IconForEvent / TimeForEvent (ToT's cl_tot_scoring_override hooks those)
--   * scores: ToT team scoring (GetTeamScoring + ScoreTeamBonus per team), vanilla KillsToPoints fallback
--   * damage log tab: RMHTTT.DamageLog's view (cl_damagelog.lua)
--   * every Town of Terror role: own-team roles come from the score's team, traitor/detective from the
--     round data, and the exact role when your client legitimately knows it (yourself, found bodies,
--     publicly known roles)
-- The frame is kept around after closing (CLSCORE:Toggle / ttt_cl_traitorpopup reopen it), like vanilla.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin and RMHTTT.Controls) then return end
if not TOT_RegisterScoreMenuSkin then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local function S(px) return T.S(px) end
local function L(key, fb) return SK.Lang(key, fb) end

local skull_mat = Material("HUD/killicons/default")
local medal_paths = {"icon16/award_star_gold_1.png", "icon16/award_star_silver_1.png", "icon16/award_star_bronze_1.png"}
local bees_title = {Text = "hilite_win_bees", BoxColor = Color(230, 200, 30), TextColor = Color(0, 0, 0)}
local white = Color(255, 255, 255)

---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------
-- word wrap into `out` (reused table)
local function Wrap(text, font, maxw, out)
	out = out or {}
	for i = #out, 1, -1 do out[i] = nil end
	surface.SetFont(font)
	text = tostring(text or "")
	for para in string.gmatch(text .. "\n", "(.-)\n") do
		local line = ""
		for word in string.gmatch(para, "%S+") do
			local test = (line == "") and word or (line .. " " .. word)
			if line == "" or surface.GetTextSize(test) <= maxw then
				line = test
			else
				out[#out + 1] = line
				line = word
			end
		end
		out[#out + 1] = line
	end
	return out
end

local function LineHeight(font)
	surface.SetFont(font)
	local _, h = surface.GetTextSize("Ag")
	return h
end

local function FindPlayer(sid64)
	if not sid64 then return nil end
	if player.GetBySteamID64 then
		local p = player.GetBySteamID64(sid64)
		if IsValid(p) then return p end
	end
	for _, p in player.Iterator() do
		if p:SteamID64() == sid64 then return p end
	end
	return nil
end

local function TraitorCount(self)
	local ids = (istable(self.TeamIDs) and self.TeamIDs.traitor) or self.TraitorIDs or {}
	return table.Count(ids)
end

local function RoleForWin(win)
	if not (TOT_ROLES and win) then return nil end
	for id, rd in pairs(TOT_ROLES) do
		if isnumber(id) and istable(rd) and rd.win_id == win then return rd end
	end
	return nil
end

-- title table, start, end, wintype (same rules as vanilla ShowPanel + ToT BuildHilitePanel)
local function ResolveTitle(self)
	local wt = self.WinTypes or {}
	local default = wt.Default or {Text = "hilite_win_innocent"}
	local title, win = default, nil
	local starttime = self.StartTime or 0
	local endtime = starttime
	local events = self.Events or {}
	for i = #events, 1, -1 do
		local e = events[i]
		if e.id == EVENT_FINISH then
			endtime = e.t or starttime
			win = e.win
			title = wt[e.win] or default -- RMH: vanilla indexed nil for unknown win ids and errored
			break
		end
	end
	if WIN_TRAITOR and title == wt[WIN_TRAITOR] and (TraitorCount(self) == 0 or GetGlobalBool("TOT_BeesWin", false)) then
		bees_title.BackgroundColor = title.BackgroundColor
		title = bees_title
	end
	return title, starttime, endtime, win
end

local function TitleText(title, win)
	local key = title.Text
	if isstring(key) and LANG and LANG.GetRawTranslation and LANG.GetRawTranslation(key) then
		return LANG.GetRawTranslation(key)
	end
	local rd = RoleForWin(win)
	if rd and rd.name then return string.upper(rd.name) .. " WINS!" end
	return SK.Try(key or "hilite_win_innocent")
end

-- role id for a score entry: the exact role if the client knows it and it matches the scored team,
-- otherwise the best the round data allows (traitor / detective / own-team role / innocent)
local function ResolveRole(sid64, team, was_det)
	local ply = FindPlayer(sid64)
	if IsValid(ply) then
		local known = SK.KnownRole(ply)
		if known ~= nil and R.RoleTeam and R.RoleTeam(known) == team then
			local is_det = known == ROLE_DETECTIVE
			if team ~= "innocent" or is_det == (was_det and true or false) then return known end
		end
	end
	if team == "traitor" then return ROLE_TRAITOR end
	if team == "innocent" then return was_det and ROLE_DETECTIVE or ROLE_INNOCENT end
	local rd = GetTOTRole and GetTOTRole(team)
	if rd and rd.id then return rd.id end
	return nil
end

local function SumKills(kills)
	local n = 0
	if istable(kills) then
		for _, c in pairs(kills) do n = n + (tonumber(c) or 0) end
	end
	return n
end

local function OwnPoints(s, team, tot)
	if tot and GetTeamScoring then
		local scoring = GetTeamScoring(team) or {kill_points = 5, teamkill_points = -8}
		local pts = ((s.suicides or 0) * -1) + (s.bonus or 0) + (((s.deaths or 0) == 0) and 1 or 0)
		for kteam, count in pairs(s.kills or {}) do
			pts = pts + (tonumber(count) or 0) * (kteam == team and (scoring.teamkill_points or -8) or (scoring.kill_points or 5))
		end
		return pts
	end
	if KillsToPoints then return KillsToPoints(s, s.was_traitor) end
	return 0
end

local function MakeRow(self, sid64, s, bonus, tot)
	local team = s.team or (s.was_traitor and "traitor" or "innocent")
	local kills, tk
	if tot then
		local total = SumKills(s.kills)
		tk = tonumber(s.kills and s.kills[team]) or 0
		kills = total - tk
	else
		kills, tk = s.innos or 0, s.traitors or 0
	end
	local own = OwnPoints(s, team, tot)
	local tb
	if tot then tb = tonumber(bonus[team]) or 0
	else tb = (s.was_traitor and bonus.traitors or bonus.innos) or 0 end

	local role = ResolveRole(sid64, team, s.was_detective)
	local rolename, rolecol
	if role ~= nil then
		rolename, rolecol = SK.RoleName(role), SK.RoleCol(role)
	else
		rolename = string.upper(string.sub(team, 1, 1)) .. string.sub(team, 2)
		rolecol = SK.Tint(team)
	end

	local name = tostring((self.Players and self.Players[sid64]) or "?")
	local row = {
		sid = sid64, name = name, lname = string.lower(name), role = role, rolename = rolename, rolecol = rolecol,
		team = team, dead = (s.deaths or 0) > 0, kills = kills, tk = tk, points = own, bonus = tb, total = own + tb,
	}
	local lp = LocalPlayer()
	row.isme = IsValid(lp) and lp:SteamID64() == sid64
	row.s_kills, row.s_tk, row.s_points, row.s_bonus, row.s_total = tostring(kills), tostring(tk), tostring(own), tostring(tb), tostring(own + tb)
	return row
end

local function BuildRows(self)
	local scores = self.Scores or {}
	local tot = false
	for _, s in pairs(scores) do
		if istable(s) and s.team then tot = true break end
	end

	local wintype = WIN_NONE or 1
	local events = self.Events or {}
	for i = #events, 1, -1 do
		if events[i].id == EVENT_FINISH then wintype = events[i].win break end
	end

	local bonus = {}
	if ScoreTeamBonus then
		local ok, b = pcall(ScoreTeamBonus, scores, wintype)
		if ok and istable(b) then bonus = b end
	end

	local rows = {}
	for id, s in pairs(scores) do
		if id ~= -1 and id ~= "-1" and istable(s) then
			local ok, row = pcall(MakeRow, self, id, s, bonus, tot)
			if ok and row then
				rows[#rows + 1] = row
			elseif not ok then
				ErrorNoHalt("[RMH] round report: bad score entry for " .. tostring(id) .. ": " .. tostring(row) .. "\n")
			end
		end
	end
	return rows, tot
end

local function BuildEvents(self)
	local list = {}
	local events = self.Events or {}
	for i = 1, #events do
		local e = events[i]
		local ok, err = pcall(function()
			local txt = self:TextForEvent(e)
			if not txt then return end
			local icon, tip = self:IconForEvent(e)
			if isstring(icon) then icon = SK.Mat(icon) end
			if icon and (type(icon) ~= "IMaterial" or icon:IsError()) then icon = nil end
			txt = tostring(txt)
			list[#list + 1] = {time = tostring(self:TimeForEvent(e) or ""), icon = icon, tip = tip and tostring(tip) or nil, text = txt, lower = string.lower(txt), kill = e.id == EVENT_KILL}
		end)
		if not ok then ErrorNoHalt("[RMH] round report: event " .. tostring(e and e.id) .. " failed to display: " .. tostring(err) .. "\n") end
	end
	return list
end

local function BuildAwards(self, starttime, endtime)
	if not istable(AWARDS) then return {} end
	-- same seed on every client (vanilla), so everybody sees the same random picks
	math.randomseed(starttime + endtime)
	local choices = {}
	for _, afn in pairs(AWARDS) do
		if isfunction(afn) then
			local ok, a = pcall(afn, self.Events, self.Scores, self.Players, self.TeamIDs or self.TraitorIDs, self.DetectiveIDs)
			if ok and istable(a) and isstring(a.nick) and isstring(a.text) and isstring(a.title) and isnumber(a.priority) then
				choices[#choices + 1] = a
			end
		end
	end
	table.SortByMember(choices, "priority")
	return choices
end

---------------------------------------------------------------------------
-- event row
---------------------------------------------------------------------------
local EVROW = {}
function EVROW:Init()
	self.lines = {}
	self:SetMouseInputEnabled(true)
end

function EVROW:SetEntry(e, idx)
	self.entry = e
	self.idx = idx
	if e.tip then self:SetTooltip(e.tip) end
end

function EVROW:PerformLayout(w, h)
	if w < S(80) then return end
	if self.lw == w and self.gen == SK.Gen then return end
	self.lw, self.gen = w, SK.Gen
	local font = SK.F(15, 500)
	Wrap(self.entry.text, font, w - S(92), self.lines)
	self.lh = LineHeight(font)
	local nh = math.max(S(28), #self.lines * self.lh + S(10))
	if nh ~= h then
		self:SetTall(nh)
		local p = self:GetParent()
		if IsValid(p) then p:InvalidateLayout() end -- the scroll canvas re-measures its height
	end
end

function EVROW:Paint(w, h)
	if self.gen ~= SK.Gen then self:InvalidateLayout() end
	local e = self.entry
	if self.idx % 2 == 0 then SK.Box(0, 0, w, h, SK.A("panel", 90), 0) end
	if self:IsHovered() then SK.Box(0, 0, w, h, SK.A("panel", 200), 0) end
	if e.kill then
		local a = T.Accent()
		surface.SetDrawColor(a.r, a.g, a.b, 160)
		surface.DrawRect(0, 0, S(2), h)
	end
	draw.SimpleText(e.time, SK.F(14, 700), S(10), S(5), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	if e.icon then
		local is = S(16)
		surface.SetMaterial(e.icon)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRect(S(62), S(6), is, is)
	end
	local lh = self.lh or S(16)
	local col = T.Col("text")
	local font = SK.F(15, 500)
	for i = 1, #self.lines do
		draw.SimpleText(self.lines[i], font, S(86), S(5) + (i - 1) * lh, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end
vgui.Register("RMHReportEventRow", EVROW, "Panel")

---------------------------------------------------------------------------
-- award card
---------------------------------------------------------------------------
local AWARD = {}
function AWARD:Init()
	self.lines = {}
	self:SetMouseInputEnabled(false)
end

function AWARD:SetAward(a, rank, nickcol)
	self.award = a
	self.title = string.upper(SK.Try(a.title))
	self.nick = a.nick
	self.text = SK.Try(a.text)
	self.nickcol = nickcol
	self.medal = SK.Mat(medal_paths[rank] or "icon16/star.png")
end

-- height needed for width w
function AWARD:Measure(w)
	local font = SK.F(14, 500)
	Wrap(self.text, font, w - S(56), self.lines)
	self.lh = LineHeight(font)
	return S(52) + #self.lines * self.lh + S(8)
end

function AWARD:Paint(w, h)
	SK.Box(0, 0, w, h, T.Col("panel"), T.Radius())
	local a = T.Accent()
	SK.Box(0, 0, S(3), h, a, 0)
	if self.medal then
		local is = S(24)
		surface.SetMaterial(self.medal)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRect(S(14), S(12), is, is)
	end
	local x = S(48)
	draw.SimpleText(self.title, SK.F(13, 800), x, S(10), a, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw.SimpleText(self.nick, SK.F(17, 700), x, S(26), self.nickcol or T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	local lh = self.lh or S(16)
	local font = SK.F(14, 500)
	local col = T.Col("dim")
	for i = 1, #self.lines do
		draw.SimpleText(self.lines[i], font, x, S(50) + (i - 1) * lh, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end
vgui.Register("RMHReportAward", AWARD, "Panel")

---------------------------------------------------------------------------
-- score table
---------------------------------------------------------------------------
local function ScoreColumns(tot)
	return {
		{id = "dead", label = "", w = 30},
		{id = "lname", label = L("col_player", "Player"), flex = true, left = true},
		{id = "rolename", label = L("col_role", "Role"), w = 150, left = true},
		{id = "kills", label = tot and "Kills" or L("col_kills1", "Innocent kills"), w = tot and 70 or 110, text = "s_kills"},
		{id = "tk", label = tot and "Team kills" or L("col_kills2", "Traitor kills"), w = tot and 90 or 100, text = "s_tk"},
		{id = "points", label = L("col_points", "Points"), w = 70, text = "s_points"},
		{id = "bonus", label = L("col_team", "Team bonus"), w = 100, text = "s_bonus"},
		{id = "total", label = L("col_total", "Total points"), w = 100, text = "s_total"},
	}
end

local SCROW = {}
function SCROW:Init() self:SetMouseInputEnabled(true) end

function SCROW:Paint(w, h)
	local r, tbl = self.row, self.tbl
	if not (r and tbl and tbl.colx[#tbl.cols]) then return end -- not laid out yet
	if self.idx % 2 == 0 then SK.Box(0, 0, w, h, SK.A("panel", 90), 0) end
	if self:IsHovered() then SK.Box(0, 0, w, h, SK.A("panel", 200), 0) end
	SK.Box(0, 0, S(4), h, r.rolecol, 0)
	if r.isme then
		local a = T.Accent()
		surface.SetDrawColor(a.r, a.g, a.b, 200)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end

	local cy = h / 2
	local textcol = r.dead and T.Col("dim") or T.Col("text")
	for i, col in ipairs(tbl.cols) do
		local x, cw = tbl.colx[i], tbl.colw[i]
		if col.id == "dead" then
			if r.dead then
				local is = S(18)
				surface.SetMaterial(skull_mat)
				surface.SetDrawColor(255, 255, 255, 220)
				surface.DrawTexturedRect(x + (cw - is) / 2, cy - is / 2, is, is)
			else
				local d = S(8)
				SK.Box(x + (cw - d) / 2, cy - d / 2, d, d, T.Good, math.floor(d / 2))
			end
		elseif col.id == "lname" then
			draw.SimpleText(SK.Fit(r.name, SK.F(15, 600), cw - S(10)), SK.F(15, 600), x + S(6), cy, textcol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		elseif col.id == "rolename" then
			local font = SK.F(13, 700)
			local txt = SK.Fit(r.rolename, font, cw - S(22))
			local tw = SK.TextSize(txt, font) + S(16)
			local ch = S(20)
			SK.Box(x + S(4), cy - ch / 2, tw, ch, SK.Alpha(r.rolecol, 200), math.floor(ch / 2))
			draw.SimpleText(txt, font, x + S(4) + tw / 2, cy, SK.TextOn(r.rolecol), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			local bold = col.id == "total"
			draw.SimpleText(r[col.text] or "", SK.F(15, bold and 800 or 500), x + cw / 2, cy, bold and T.Col("text") or textcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end
vgui.Register("RMHReportScoreRow", SCROW, "Panel")

local function BuildScoreTable(parent, rows, tot)
	local tbl = vgui.Create("Panel", parent)
	tbl:Dock(FILL)
	tbl.cols = ScoreColumns(tot)
	tbl.colx, tbl.colw = {}, {}
	tbl.sort, tbl.desc = "total", true
	tbl.rows = rows

	local head = vgui.Create("Panel", tbl)
	head:Dock(TOP)
	head:SetMouseInputEnabled(true)
	head:SetCursor("hand")
	head.Paint = function(s, w, h)
		SK.Box(0, 0, w, h, T.Col("bg2"), 0)
		if not tbl.colx[#tbl.cols] then return end
		for i, col in ipairs(tbl.cols) do
			if col.label ~= "" then
				local x, cw = tbl.colx[i], tbl.colw[i]
				local active = tbl.sort == col.id
				local c = active and T.Accent() or T.Col("dim")
				local font = SK.F(13, 700)
				local txt = SK.Fit(col.label, font, cw - S(14))
				if col.left then
					draw.SimpleText(txt, font, x + S(6), h / 2, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				else
					draw.SimpleText(txt, font, x + cw / 2, h / 2, c, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end
				if active then
					draw.SimpleText(tbl.desc and "v" or "^", SK.F(11, 800), x + cw - S(6), h / 2, c, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
				end
			end
		end
	end

	local list = vgui.Create("RMHScroll", tbl)
	list:Dock(FILL)
	list.Paint = function(s, w, h)
		if #rows == 0 then
			draw.SimpleText("No scores recorded this round", SK.F(16, 600), w / 2, S(40), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local panels = {}
	for _, r in ipairs(rows) do
		local p = vgui.Create("RMHReportScoreRow")
		p.row, p.tbl = r, tbl
		p:SetTooltip(r.name .. "  -  " .. r.rolename)
		list:AddItem(p)
		p:Dock(TOP)
		panels[#panels + 1] = p
	end

	local function Resort()
		local key, desc = tbl.sort, tbl.desc
		table.sort(panels, function(a, b)
			local va, vb = a.row[key], b.row[key]
			if key == "dead" then va, vb = va and 1 or 0, vb and 1 or 0 end
			if va == vb then return a.row.lname < b.row.lname end
			if desc then return va > vb end
			return va < vb
		end)
		for i, p in ipairs(panels) do
			p.idx = i
			p:SetZPos(i)
		end
		list:InvalidateLayout()
	end

	head.OnMousePressed = function(s, code)
		if code ~= MOUSE_LEFT or not tbl.colx[#tbl.cols] then return end
		local mx = s:CursorPos()
		for i, col in ipairs(tbl.cols) do
			if mx >= tbl.colx[i] and mx < tbl.colx[i] + tbl.colw[i] then
				if tbl.sort == col.id then
					tbl.desc = not tbl.desc
				else
					tbl.sort = col.id
					tbl.desc = not (col.left) -- names/roles A-Z first, numbers high first
				end
				Resort()
				return
			end
		end
	end

	tbl.PerformLayout = function(s, w, h)
		head:SetTall(S(30))
		local rh = S(34)
		for _, p in ipairs(panels) do p:SetTall(rh) end
		local avail = w - S(10) -- scrollbar
		local fixed = 0
		for _, col in ipairs(s.cols) do
			if not col.flex then fixed = fixed + S(col.w) end
		end
		local flex = math.max(S(120), avail - fixed)
		local x = 0
		for i, col in ipairs(s.cols) do
			local cw = col.flex and flex or S(col.w)
			s.colx[i], s.colw[i] = x, cw
			x = x + cw
		end
	end

	Resort()
	return tbl
end

---------------------------------------------------------------------------
-- the window
---------------------------------------------------------------------------
local function DefaultSize()
	return math.floor(math.Clamp(ScrW() * 0.56, math.min(ScrW(), S(820)), ScrW())), math.floor(math.Clamp(ScrH() * 0.7, math.min(ScrH(), S(560)), ScrH()))
end

local function BuildBanner(frame, self, title, win, starttime, endtime, rows)
	local banner = vgui.Create("Panel", frame)
	banner:Dock(TOP)
	banner:DockMargin(0, 0, 0, S(8))

	local wintext = TitleText(title, win)
	local numply = table.Count(self.Players or {})
	local numtr = TraitorCount(self)
	local partic = SK.PT(numtr == 1 and "hilite_players2" or "hilite_players1", {numplayers = numply, numtraitors = numtr}, numply .. " players took part")
	local dur = SK.PT("hilite_duration", {time = util.SimpleTime(math.max(0, endtime - starttime), "%02i:%02i")}, "Duration: " .. util.SimpleTime(math.max(0, endtime - starttime), "%02i:%02i"))

	-- role summary chips ("2x Traitor", "1x Jester", ...), ordered by count
	local counts, order = {}, {}
	for _, r in ipairs(rows) do
		local c = counts[r.rolename]
		if not c then
			c = {name = r.rolename, col = r.rolecol, n = 0}
			counts[r.rolename] = c
			order[#order + 1] = c
		end
		c.n = c.n + 1
	end
	table.sort(order, function(a, b) if a.n == b.n then return a.name < b.name end return a.n > b.n end)
	for _, c in ipairs(order) do c.text = c.n .. "x " .. c.name end

	local boxcol = title.BoxColor or T.Accent()
	local txtcol = title.TextColor or white

	banner.PerformLayout = function(s) s:SetTall(S(118)) end
	banner.Paint = function(s, w, h)
		local r = T.Radius()
		SK.Box(0, 0, w, h, T.Col("bg2"), r)
		SK.Box(0, 0, w, S(64), boxcol, r)
		if r > 0 then SK.Box(0, S(64) - r, w, r, boxcol, 0) end
		draw.SimpleText(SK.Fit(wintext, SK.F(38, 900), w - S(24)), SK.F(38, 900), w / 2, S(32), txtcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local y = S(64) + S(12)
		draw.SimpleText(partic, SK.F(14, 600), S(14), y, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText(dur, SK.F(14, 600), w - S(14), y, T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local cy = y + S(20)
		local x = S(14)
		local font = SK.F(12, 700)
		local ch = S(18)
		for _, c in ipairs(order) do
			local tw = SK.TextSize(c.text, font) + S(14)
			if x + tw > w - S(14) then break end
			SK.Box(x, cy, tw, ch, SK.Alpha(c.col, 210), math.floor(ch / 2))
			draw.SimpleText(c.text, font, x + tw / 2, cy + ch / 2, SK.TextOn(c.col), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			x = x + tw + S(6)
		end
	end
	return banner
end

local function BuildHighlights(sheet, self, starttime, endtime, rows)
	local awards = BuildAwards(self, starttime, endtime)
	local nickcol = {}
	for _, r in ipairs(rows) do nickcol[r.name] = r.rolecol end

	local scroll = vgui.Create("RMHScroll", sheet)
	scroll.cards = {}
	for i, a in ipairs(awards) do
		local card = vgui.Create("RMHReportAward")
		card:SetAward(a, i, nickcol[a.nick])
		scroll:AddItem(card)
		scroll.cards[#scroll.cards + 1] = card
	end
	scroll.Paint = function(s, w, h)
		if #s.cards == 0 then
			draw.SimpleText("No highlights this round", SK.F(16, 600), w / 2, S(40), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	scroll.PerformLayout = function(s, w, h)
		local gap = S(8)
		local avail = w - S(10)
		local cols = avail >= S(620) and 2 or 1
		local cw = math.floor((avail - gap * (cols - 1)) / cols)
		local y, rowh = 0, 0
		for i, card in ipairs(s.cards) do
			local col = (i - 1) % cols
			if col == 0 and i > 1 then
				y = y + rowh + gap
				rowh = 0
			end
			local ch = card:Measure(cw)
			card:SetSize(cw, ch)
			card:SetPos(col * (cw + gap), y)
			rowh = math.max(rowh, ch)
		end
		-- equalise heights within a row
		for i = 1, #s.cards, cols do
			local mh = 0
			for j = i, math.min(i + cols - 1, #s.cards) do mh = math.max(mh, s.cards[j]:GetTall()) end
			for j = i, math.min(i + cols - 1, #s.cards) do s.cards[j]:SetTall(mh) end
		end
		s:PerformLayoutInternal()
	end
	return scroll
end

local function BuildEventTab(sheet, frame, self)
	local entries = BuildEvents(self)
	local pnl = vgui.Create("Panel", sheet)

	local bar = vgui.Create("Panel", pnl)
	bar:Dock(TOP)
	bar:DockMargin(0, 0, 0, S(6))

	local search = vgui.Create("RMHTextEntry", bar)
	search:Dock(LEFT)
	search:SetPlaceholder("Filter events...")
	search:SetIcon("icon16/magnifier.png")
	search:SetKeyboardFrame(frame)
	search:SetUpdateOnType(true)

	local onlykills = vgui.Create("RMHButton", bar)
	onlykills:Dock(LEFT)
	onlykills:DockMargin(S(6), 0, 0, 0)
	onlykills:SetStyle("tab")
	onlykills:SetText("Kills only")

	local list = vgui.Create("RMHScroll", pnl)
	list:Dock(FILL)
	local rows = {}
	for i, e in ipairs(entries) do
		local row = vgui.Create("RMHReportEventRow")
		row:SetEntry(e, i)
		row:SetTall(S(28))
		list:AddItem(row)
		row:Dock(TOP)
		rows[#rows + 1] = row
	end

	local visible = #rows
	local function Refilter()
		local q = string.lower(string.Trim(search:GetValue() or ""))
		local kills = onlykills:GetSelected()
		visible = 0
		for _, row in ipairs(rows) do
			local e = row.entry
			local show = (not kills or e.kill) and (q == "" or string.find(e.lower, q, 1, true) ~= nil)
			row:SetVisible(show)
			if show then
				visible = visible + 1
				row.idx = visible
			end
		end
		list:InvalidateLayout()
		list:GetCanvas():InvalidateLayout()
	end
	search.OnValueChange = function() Refilter() end
	onlykills.DoClick = function(s)
		s:SetSelected(not s:GetSelected())
		Refilter()
	end

	list.Paint = function(s, w, h)
		if visible == 0 then
			draw.SimpleText(#rows == 0 and "No events recorded" or "No events match your filter", SK.F(16, 600), w / 2, S(40), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	bar.PerformLayout = function(s, w, h)
		s:SetTall(S(32))
		search:SetWide(math.min(S(320), math.floor(w * 0.6)))
		onlykills:SetWide(S(100))
	end
	return pnl
end

local function ShowReport(self)
	if IsValid(self.Panel) then
		self.Panel:Remove() -- RMH: remove right away; vanilla's next-tick ClearPanel would leave two windows for a tick
		self.Panel = nil
	end

	local title, starttime, endtime, win = ResolveTitle(self)
	local rows, tot = BuildRows(self)

	local frame = vgui.Create("RMHFrame")
	self.Panel = frame
	frame:SetTitle(L("report_title", "Round report"))
	frame:SetSubtitle(game.GetMap())
	frame:SetSizable(true)
	frame:SetMinSize(620, 440)
	local dw, dh = DefaultSize()
	frame:SetRemember("report", dw, dh)
	frame:SetDeleteOnClose(false) -- keep it so CLSCORE:Toggle can reopen it (vanilla behaviour)
	frame:SetHeaderRightWidth(40)

	local reset = vgui.Create("RMHButton", frame.HeaderRight)
	reset:SetStyle("ghost")
	reset:SetText("")
	reset:Dock(RIGHT)
	reset:SetIcon("icon16/arrow_inout.png")
	reset:SetTooltip("Reset window size and position")
	reset.DoClick = function()
		local w, h = DefaultSize()
		frame:ResetGeometry(w, h)
	end
	reset.ApplyTheme = function(s) s:SetWide(S(30)) end
	reset:ApplyTheme()

	-- any key closes (vanilla util.BasicKeyHandler, F5 still takes a screenshot) unless typing in a text box
	frame.OnKeyCodePressed = function(s, kc)
		local focus = vgui.GetKeyboardFocus()
		if IsValid(focus) and focus:GetClassName() == "TextEntry" then return end
		if util.BasicKeyHandler then util.BasicKeyHandler(s, kc) else s:Close() end
	end

	BuildBanner(frame, self, title, win, starttime, endtime, rows)

	-- footer
	local foot = vgui.Create("Panel", frame)
	foot:Dock(BOTTOM)
	foot:DockMargin(0, S(8), 0, 0)
	local save = vgui.Create("RMHButton", foot)
	save:Dock(LEFT)
	save:SetText("Save log") -- RMH: TTT's "report_save" phrase is "Log .txt", which read as "Save Log .txt"
	save:SetTooltip(L("report_save_tip", "Saves the Event Log to a text file"))
	save:SetIcon("icon16/disk.png")
	save.DoClick = function() RunConsoleCommand("ttt_save_events") end
	local close = vgui.Create("RMHButton", foot)
	close:Dock(RIGHT)
	close:SetStyle("primary")
	close:SetText(L("close", "Close"))
	close.DoClick = function() frame:Close() end
	foot.PerformLayout = function(s, w, h)
		s:SetTall(S(32))
		save:SetWide(S(130))
		close:SetWide(S(120))
	end

	local sheet = vgui.Create("RMHSheet", frame)
	sheet:Dock(FILL)

	local function SafeTab(label, icon, tip, builder)
		local ok, pnl = pcall(builder)
		if not ok then
			ErrorNoHalt("[RMH] round report tab '" .. label .. "' failed: " .. tostring(pnl) .. "\n")
			pnl = vgui.Create("DLabel", sheet)
			pnl:SetText("This tab could not be built (see console)")
			pnl:SetContentAlignment(5)
			pnl:SetTextColor(T.Col("dim"))
		end
		sheet:AddSheet(label, pnl, icon, false, false, tip)
	end

	SafeTab(L("report_tab_hilite", "Highlights"), "icon16/star.png", L("report_tab_hilite_tip", "Round highlights"), function()
		return BuildHighlights(sheet, self, starttime, endtime, rows)
	end)
	SafeTab(L("report_tab_events", "Events"), "icon16/application_view_detail.png", L("report_tab_events_tip", "Log of the events that happened this round"), function()
		return BuildEventTab(sheet, frame, self)
	end)
	SafeTab(L("report_tab_scores", "Scores"), "icon16/user.png", L("report_tab_scores_tip", "Points scored by each player in this round alone"), function()
		local holder = vgui.Create("Panel", sheet)
		BuildScoreTable(holder, rows, tot)
		return holder
	end)
	-- RMH: damage log of the round (cl_damagelog.lua); the server sends it to everyone when the round ends
	if R.DamageLog and R.DamageLog.CreateView and R.DamageLog.cv_enabled:GetBool() then
		SafeTab("Damage log", "icon16/table.png", "Every hit and kill of this round, with roles", function()
			local holder = vgui.Create("Panel", sheet)
			holder:DockPadding(S(10), S(10), S(10), S(10))
			local view = R.DamageLog.CreateView(holder)
			view:Dock(FILL)
			return holder
		end)
	end

	frame:MakePopup()
	-- MakePopup grabs the keyboard; like vanilla we only want the mouse so movement keys keep working
	frame:SetKeyboardInputEnabled(false)
end

TOT_RegisterScoreMenuSkin("rmh", function(self)
	ShowReport(self)
end)
