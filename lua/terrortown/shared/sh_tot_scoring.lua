-- Town of Terror - Scoring Team Helper (SHARED)

local VANILLA_SCORING = {
	traitor = {kill_points = 1, teamkill_points = -16},
	innocent = {kill_points = 5, teamkill_points = -8}
}

function GetScoringTeam(ply)
	if ply:GetTraitor() then return "traitor" end

	local role_data = GetTOTRole(ply:GetRole())
	if role_data and role_data.is_own_team then return role_data.name_lower end

	return "innocent"
end

function GetTeamScoring(team_name)
	if VANILLA_SCORING[team_name] then return VANILLA_SCORING[team_name] end

	local role_data = GetTOTRole(team_name)
	if role_data and role_data.scoring then return role_data.scoring end

	return {kill_points = 5, teamkill_points = -8}
end

function GetActiveScoringTeams()
	local teams = {"traitor", "innocent"}
	for role_id, role_data in pairs(TOT_ROLES) do
		if type(role_id) == "number" and role_data.is_own_team then
			table.insert(teams, role_data.name_lower)
		end
	end
	return teams
end

hook.Add("Initialize", "TOTOverrideScoreTeamBonus", function()
	timer.Simple(0, function()
		function ScoreTeamBonus(scores, wintype)
			local alive, dead = {}, {}
			for _, sc in pairs(scores) do
				local group = (sc.deaths == 0) and alive or dead
				group[sc.team] = (group[sc.team] or 0) + 1
			end

			local bonus = {}
			for _, team in ipairs(GetActiveScoringTeams()) do
				bonus[team] = (alive[team] or 0) * 1
			end

			bonus.traitor = (alive.traitor or 0) * 1 + math.ceil((dead.innocent or 0) * 0.5)
			if wintype == WIN_TIMELIMIT then
				bonus.traitor = math.floor((alive.innocent or 0) * -0.5) + math.ceil((dead.innocent or 0) * 0.5)
			end

			return bonus
		end
	end)
end)
