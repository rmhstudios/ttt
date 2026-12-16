-- Town of Terror - Scoreboard/Round-Report Override (CLIENT)

if not CLIENT then return end

local function ValidAward(a)
	return istable(a) and isstring(a.nick) and isstring(a.text) and isstring(a.title) and isnumber(a.priority)
end

local function ScoreInit_TOT()
	return {deaths = 0, suicides = 0, kills = {}, was_detective = false, bonus = 0, team = "innocent"}
end

local function TeamOf(sid64, team_ids)
	for team, ids in pairs(team_ids) do
		if table.HasValue(ids, sid64) then return team end
	end
	return "innocent"
end

local function ScoreEvent_TOT(e, scores, team_ids, detective_ids)
	if e.id == EVENT_KILL then
		local aid, vid = e.att.sid64, e.vic.sid64

		if scores[vid] == nil then
			scores[vid] = ScoreInit_TOT()
			scores[vid].team = TeamOf(vid, team_ids)
			scores[vid].was_detective = table.HasValue(detective_ids, vid)
		end
		if scores[aid] == nil then
			scores[aid] = ScoreInit_TOT()
			scores[aid].team = TeamOf(aid, team_ids)
			scores[aid].was_detective = table.HasValue(detective_ids, aid)
		end

		scores[vid].deaths = scores[vid].deaths + 1

		if aid == vid then
			scores[vid].suicides = scores[vid].suicides + 1
		elseif aid ~= -1 then
			local vic_team = TeamOf(vid, team_ids)
			scores[aid].kills[vic_team] = (scores[aid].kills[vic_team] or 0) + 1
		end
	elseif e.id == EVENT_BODYFOUND then
		local sid64 = e.sid64
		if scores[sid64] == nil or scores[sid64].team == "traitor" then return end
		scores[sid64].bonus = scores[sid64].bonus + (scores[sid64].was_detective and 3 or 1)
	end
end

local function ScoreEventLog_TOT(events, scores, team_ids, detective_ids)
	for k in pairs(scores) do
		scores[k] = ScoreInit_TOT()
		scores[k].team = TeamOf(k, team_ids)
		scores[k].was_detective = table.HasValue(detective_ids, k)
	end
	for _, e in pairs(events) do
		ScoreEvent_TOT(e, scores, team_ids, detective_ids)
	end
	return scores
end

local function KillsToPoints_TOT(score)
	local scoring = GetTeamScoring(score.team)
	local points = (score.suicides * -1) + score.bonus + (score.deaths == 0 and 1 or 0)

	for team, count in pairs(score.kills) do
		points = points + count * (team == score.team and scoring.teamkill_points or scoring.kill_points)
	end

	return points
end

hook.Add("Initialize", "TOTOverrideAwardGeneration", function()
	timer.Simple(0, function()
		if not CLSCORE then return end

		-- RMH: round-report event list. Kill icons compared e.att.tr/e.vic.tr, which ToT's kill events never
		-- set (every kill showed as a team kill); compare teams instead. Custom win ids had no finish text.
		local disp = CLSCORE.EventDisplay
		if disp and EVENT_KILL and disp[EVENT_KILL] then
			local smile_icon = Material("icon16/emoticon_smile.png")
			local wrong_icon = Material("icon16/cross.png")
			local right_icon = Material("icon16/tick.png")
			local shield_icon = Material("icon16/shield.png")
			local T = LANG.GetTranslation

			disp[EVENT_KILL].icon = function(e)
				if e.att.sid64 == e.vic.sid64 or e.att.sid64 == -1 then
					return smile_icon, T("ev_suicide")
				end
				local at = e.att.team or (e.att.tr and "traitor" or "innocent")
				local vt = e.vic.team or (e.vic.tr and "traitor" or "innocent")
				if at == vt then return wrong_icon, T("ev_teamkill") end
				if at == "traitor" then return right_icon, T("ev_t_killed_i") end
				if vt == "traitor" then return shield_icon, T("ev_i_killed_t") end
				return right_icon, "Killed an opponent"
			end
		end

		if disp and EVENT_FINISH and disp[EVENT_FINISH] then
			local old_text = disp[EVENT_FINISH].text
			disp[EVENT_FINISH].text = function(e)
				local txt = old_text and old_text(e)
				if txt then return txt end
				for id, rd in pairs(TOT_ROLES) do
					if type(id) == "number" and rd.win_id and rd.win_id == e.win then
						return LANG.GetRawTranslation("win_" .. rd.name_lower) or ("The " .. rd.name .. " won!")
					end
				end
			end
		end

		function CLSCORE:Reset()
			self.Events = {}
			self.TeamIDs = {}
			self.DetectiveIDs = {}
			self.Scores = {}
			self.Players = {}
			self.RoundStarted = 0
			self:ClearPanel()
		end

		function CLSCORE:BuildScorePanel(dpanel)
			local w, h = dpanel:GetSize()

			local dlist = vgui.Create("DListView", dpanel)
			dlist:SetPos(0, 0)
			dlist:SetSize(w, h)
			dlist:SetSortable(true)
			dlist:SetMultiSelect(false)

			for _, name in ipairs(self.ScorePanelNames) do
				if isstring(name) then
					if name == "" then
						dlist:AddColumn(""):SetFixedWidth(18)
					else
						dlist:AddColumn(LANG.GetTranslation(name))
					end
				end
			end

			local wintype = WIN_NONE
			for i = #self.Events, 1, -1 do
				if self.Events[i].id == EVENT_FINISH then
					wintype = self.Events[i].win
					break
				end
			end

			local scores, nicks = self.Scores, self.Players
			local bonus = ScoreTeamBonus(scores, wintype)

			for id, s in pairs(scores) do
				if id == -1 then continue end

				local role = ""
				if s.team ~= "innocent" and s.team ~= "traitor" then
					role = LANG.GetTranslation(s.team)
				elseif s.team == "traitor" then
					role = LANG.GetTranslation("traitor")
				elseif s.was_detective then
					role = LANG.GetTranslation("detective")
				end

				local surv = ""
				if s.deaths > 0 then
					surv = vgui.Create("ColoredBox", dlist)
					surv:SetColor(self.ScorePanelColor)
					surv:SetBorder(false)
					surv:SetSize(18, 18)

					local skull = vgui.Create("DImage", surv)
					skull:SetMaterial(Material("HUD/killicons/default"))
					skull:SetTooltip("Dead")
					skull:SetKeepAspect(true)
					skull:SetSize(18, 18)
				end

				local total_kills = 0
				for _, count in pairs(s.kills) do total_kills = total_kills + count end
				local team_kills = s.kills[s.team] or 0

				local points_own = KillsToPoints_TOT(s)
				local points_team = bonus[s.team] or 0
				local l = dlist:AddLine(surv, nicks[id], role, total_kills - team_kills, team_kills, points_own, points_team, points_own + points_team)

				for _, col in pairs(l.Columns) do
					col:SetContentAlignment(5)
				end

				local surv_col = l.Columns[1]
				if surv_col then
					surv_col.Value = TypeID(surv_col.Value) == TYPE_PANEL and "1" or "0"
				end
			end

			dlist:SortByColumn(6)
		end

		function CLSCORE:Init(events)
			local starttime = 0
			local team_ids, detective_ids
			local scores, nicks = {}, {}

			-- scans the whole log so a mid-round role change's later EVENT_SELECTED wins over round-start's
			for i = 1, #events do
				local e = events[i]
				if e.id == EVENT_GAME then
					if e.state == ROUND_ACTIVE then
						starttime = e.t
					end
				elseif e.id == EVENT_SELECTED then
					team_ids, detective_ids = e.team_ids, e.detective_ids
				elseif e.id == EVENT_SPAWN then
					scores[e.sid64] = ScoreInit()
					nicks[e.sid64] = e.ni
				end
			end

			team_ids, detective_ids = team_ids or {}, detective_ids or {}

			self.Players = nicks
			self.Scores = ScoreEventLog_TOT(events, scores, team_ids, detective_ids)
			self.TeamIDs = team_ids
			self.DetectiveIDs = detective_ids
			self.StartTime = starttime
			self.Events = events
		end

		function CLSCORE:BuildHilitePanel(dpanel, title, starttime, endtime)
			local w, h = dpanel:GetSize()
			local numply = table.Count(self.Players)
			local numtr = table.Count(self.TeamIDs.traitor or {})

			-- traitor win with no living traitor to credit means nobody survived - show it as BEES WIN
			-- RMH: the server now says so (TOT_BeesWin); the traitor count alone missed rounds where everyone died
			if title == self.WinTypes[WIN_TRAITOR] and (numtr == 0 or GetGlobalBool("TOT_BeesWin", false)) then
				title = {Text = "hilite_win_bees", BoxColor = Color(230, 200, 30), TextColor = COLOR_BLACK, BackgroundColor = title.BackgroundColor}
			end

			local bg = vgui.Create("ColoredBox", dpanel)
			bg:SetColor(title.BackgroundColor or self.WinTypes.Default.BackgroundColor)
			bg:SetSize(w, h)
			bg:SetPos(0, 0)

			local winlbl = vgui.Create("DLabel", dpanel)
			winlbl:SetFont("WinHuge")
			winlbl:SetText(LANG.GetTranslation(title.Text or self.WinTypes.Default.Text))
			winlbl:SetTextColor(title.TextColor or self.WinTypes.Default.TextColor)
			winlbl:SizeToContents()
			local xwin, ywin = (w - winlbl:GetWide()) / 2, 30
			winlbl:SetPos(xwin, ywin)

			bg.PaintOver = function()
				draw.RoundedBox(8, xwin - 15, ywin - 5, winlbl:GetWide() + 30, winlbl:GetTall() + 10, title.BoxColor or self.WinTypes.Default.BoxColor)
			end

			local ysubwin = ywin + winlbl:GetTall()

			local partlbl = vgui.Create("DLabel", dpanel)
			partlbl:SetText(LANG.GetParamTranslation(numtr == 1 and "hilite_players2" or "hilite_players1", {numplayers = numply, numtraitors = numtr}))
			partlbl:SizeToContents()
			partlbl:SetPos(xwin, ysubwin + 8)

			local timelbl = vgui.Create("DLabel", dpanel)
			timelbl:SetText(LANG.GetParamTranslation("hilite_duration", {time = util.SimpleTime(endtime - starttime, "%02i:%02i")}))
			timelbl:SizeToContents()
			timelbl:SetPos(xwin + winlbl:GetWide() - timelbl:GetWide(), ysubwin + 8)

			local wa, ha = math.Round(w * 0.9), h - ysubwin - 60
			local awardp = vgui.Create("DScrollPanel", dpanel)
			awardp:SetSize(wa, ha)
			awardp:SetPos((w - wa) / 2, ysubwin + 40)

			math.randomseed(starttime + endtime)

			local award_choices = {}
			for _, afn in pairs(AWARDS) do
				local a = afn(self.Events, self.Scores, self.Players, self.TeamIDs)
				if ValidAward(a) then table.insert(award_choices, a) end
			end

			table.SortByMember(award_choices, "priority")

			for i, a in ipairs(award_choices) do
				self:AddAward((i - 1) * 42, wa - 20, a, awardp)
			end
		end
	end)
end)
