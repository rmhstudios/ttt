-- Town of Terror - Scoring (SERVER)

if not SERVER then return end

hook.Add("Initialize", "TOTOverrideSCORE", function()
	timer.Simple(0, function()
		if not SCORE then return end

		local function TeamIDs()
			local team_ids, detective_ids = {}, {}
			for _, ply in player.Iterator() do
				local team = GetScoringTeam(ply)
				team_ids[team] = team_ids[team] or {}
				table.insert(team_ids[team], ply:SteamID64())
				if ply:GetDetective() then table.insert(detective_ids, ply:SteamID64()) end
			end
			return team_ids, detective_ids
		end

		local function TeamOf(sid64, team_ids)
			for team, ids in pairs(team_ids) do
				if table.HasValue(ids, sid64) then return team end
			end
			return "innocent"
		end

		function SCORE:HandleSelection()
			local team_ids, detective_ids = TeamIDs()
			-- RMH: exact role per player (list, not a sid64-keyed map: JSONToTable turns numeric string keys into
			-- numbers). Innocent-side custom roles are scored as "innocent", so awards need this to find them.
			local roles = {}
			for _, ply in player.Iterator() do
				if ply:IsTerror() then roles[#roles + 1] = {s = ply:SteamID64(), r = ply:GetRole()} end
			end
			self:AddEvent({id = EVENT_SELECTED, team_ids = team_ids, detective_ids = detective_ids, roles = roles})
		end

		local function ScoreInit_TOT()
			return {deaths = 0, suicides = 0, points = 0, was_detective = false, bonus = 0, team = "innocent"}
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
					scores[vid].points = scores[vid].points - 1
				elseif aid ~= -1 then
					-- points use the role each player actually held at this kill, not whatever role they end the round as
					local att_team = e.att.team or scores[aid].team
					local vic_team = e.vic.team or TeamOf(vid, team_ids)
					local scoring = GetTeamScoring(att_team)
					scores[aid].points = scores[aid].points + (vic_team == att_team and scoring.teamkill_points or scoring.kill_points)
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
			return score.points + score.bonus + (score.deaths == 0 and 1 or 0)
		end

		function SCORE:ApplyEventLogScores(wintype)
			local scores = {}
			local team_ids, detective_ids = TeamIDs()

			for _, ply in player.Iterator() do
				scores[ply:SteamID64()] = {}
			end

			local scored_log = ScoreEventLog_TOT(self.Events, scores, team_ids, detective_ids)

			for sid64, s in pairs(scored_log) do
				local ply = player.GetBySteamID64(sid64)
				if ply and ply:ShouldScore() then
					ply:AddFrags(KillsToPoints_TOT(s))
				end
			end

			local bonus = ScoreTeamBonus(scored_log, wintype)
			for sid64, s in pairs(scored_log) do
				local ply = player.GetBySteamID64(sid64)
				if ply and ply:ShouldScore() then
					ply:AddFrags(bonus[s.team] or 0)
				end
			end

			for _, e in ipairs(self.Events) do
				if e.id == EVENT_KILL then
					local victim = player.GetBySteamID64(e.vic.sid64)
					if IsValid(victim) and victim:ShouldScore() then
						victim:AddDeaths(1)
					end
				end
			end
		end

		local function CopyDmg(dmg)
			local wep = util.WeaponFromDamage(dmg)
			local g, n

			if wep then
				g = WepToEnum(wep) or wep:GetClass()
			else
				local infl = dmg:GetInflictor()
				if IsValid(infl) and infl.ScoreName then
					n = infl.ScoreName
				end
			end

			return {t = dmg:GetDamageType(), a = dmg:GetDamage(), h = false, g = g, n = n}
		end

		function SCORE:HandleKill(victim, attacker, dmginfo)
			local e = {
				id = EVENT_KILL,
				att = {ni = "", sid64 = -1},
				vic = {ni = victim:Nick(), sid64 = victim:SteamID64(), team = GetScoringTeam(victim)},
				dmg = CopyDmg(dmginfo)
			}

			if IsValid(attacker) and attacker:IsPlayer() then
				e.att.ni = attacker:Nick()
				e.att.sid64 = attacker:SteamID64()
				e.att.team = GetScoringTeam(attacker)
			end

			-- RMH: vanilla's round-report event list (and damage-log style addons) read .tr; without it every
			-- kill showed the "team kill" icon
			e.vic.tr = e.vic.team == "traitor"
			e.att.tr = e.att.team == "traitor"
			-- RMH: real role ids for consumers that want more than the team
			e.vic.r = victim:GetRole()
			if e.att.sid64 ~= -1 then e.att.r = attacker:GetRole() end

			self:AddEvent(e)
		end

		-- re-fires EVENT_SELECTED on role change so awards see current team membership, not round-start's
		hook.Add("TTTPlayerRoleChanged", "TOT_RescoreOnRoleChange", function()
			SCORE:HandleSelection()
		end)

		if not KARMA then return end

		local function WasAvoidable(attacker, victim, dmginfo)
			local infl = dmginfo:GetInflictor()
			return attacker:IsTraitor() and victim:IsTraitor() and IsValid(infl) and infl.Avoidable
		end

		function KARMA.Hurt(attacker, victim, dmginfo)
			if not KARMA.IsEnabled() then return end -- TTT itself keeps counting while karma is off
			if not IsValid(attacker) or not IsValid(victim) or attacker == victim then return end
			if not attacker:IsPlayer() or not victim:IsPlayer() then return end

			local hurt_amount = math.min(victim:Health(), dmginfo:GetDamage())

			if GetScoringTeam(attacker) == GetScoringTeam(victim) then
				if WasAvoidable(attacker, victim, dmginfo) then return end
				KARMA.GivePenalty(attacker, KARMA.GetHurtPenalty(victim:GetLiveKarma(), hurt_amount), victim)
				attacker:SetCleanRound(false)
			else
				KARMA.GiveReward(attacker, KARMA.GetHurtReward(hurt_amount))
			end
		end

		function KARMA.Killed(attacker, victim, dmginfo)
			if not KARMA.IsEnabled() then return end
			if not IsValid(attacker) or not IsValid(victim) or attacker == victim then return end
			if not attacker:IsPlayer() or not victim:IsPlayer() then return end

			if GetScoringTeam(attacker) == GetScoringTeam(victim) then
				if WasAvoidable(attacker, victim, dmginfo) then return end
				KARMA.GivePenalty(attacker, KARMA.GetKillPenalty(victim:GetLiveKarma()), victim)
				attacker:SetCleanRound(false)
			else
				KARMA.GiveReward(attacker, KARMA.GetKillReward())
			end
		end
	end)
end)
