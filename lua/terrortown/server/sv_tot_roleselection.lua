-- Town of Terror - Role Selection (SERVER): wraps SelectRoles, runs vanilla traitor/detective first then hands remaining innocents to each custom role
-- RMH: traitor-team roles (ROLE.is_traitor_team) convert already-picked traitors instead (keeps ttt_traitor_pct
-- balance, like Custom Roles' special traitors); ROLE.select_from = "innocent" opts out.

if not SERVER then return end

-- RMH: a role registered without one of the standard convars used to throw here and abort the whole selection
local function RoleCV(role_data, key, default)
	local cv = GetConVar("ttt_" .. role_data.name_lower .. "_" .. key)
	if cv then return cv end
	return {
		GetBool = function() return tobool(default) end,
		GetInt = function() return tonumber(default) or 0 end,
		GetFloat = function() return tonumber(default) or 0 end,
	}
end

local function SelectsFromTraitors(role_data)
	if role_data.select_from then return role_data.select_from == "traitor" end
	return role_data.is_traitor_team == true
end

local function TOTSelectRoles()
	if GAMEMODE then
		GAMEMODE.AlivePlayers = {}
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:Team() == TEAM_TERROR and ply:Alive() then
				table.insert(GAMEMODE.AlivePlayers, ply)
			end
		end

		GAMEMODE.LastRole = GAMEMODE.LastRole or {}
		-- vanilla SelectRoles only understands innocent/traitor/detective
		-- RMH: a traitor-team role last round counts as "was traitor" so vanilla's repeat-traitor dampening applies
		for steamid, role in pairs(GAMEMODE.LastRole) do
			if role > ROLE_DETECTIVE then
				local d = TOT_ROLES[role]
				GAMEMODE.LastRole[steamid] = (d and d.is_traitor_team) and ROLE_TRAITOR or ROLE_INNOCENT
			end
		end
	end

	-- RMH: players without a LastRole entry fall back to GetRole() inside vanilla; make sure that is 0-2 too
	for _, ply in player.Iterator() do
		local r = ply:GetRole()
		if r and r > ROLE_DETECTIVE then ply:SetRole(ROLE_INNOCENT) end
	end

	if _G.TOT_OriginalSelectRoles then
		local success, err = pcall(_G.TOT_OriginalSelectRoles)
		if not success then
			ErrorNoHalt("[TOT] Error in vanilla SelectRoles: " .. tostring(err) .. "\n")
		end
	end

	local plys = {}
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply:Team() == TEAM_TERROR then
			table.insert(plys, ply)
		end
	end

	local player_count = #plys
	if player_count == 0 then return end

	local random_new_roles_mode = GetConVar("ttt_randomnewroles"):GetInt()

	local chosen_single_role = -1
	if random_new_roles_mode == 2 then
		local eligible_roles = {}
		for id, data in pairs(TOT_ROLES) do
			if type(id) == "number" and RoleCV(data, "enabled", 1):GetBool()
				and player_count >= RoleCV(data, "min_players", 1):GetInt() then
				table.insert(eligible_roles, id)
			end
		end
		if #eligible_roles > 0 then
			chosen_single_role = eligible_roles[math.random(#eligible_roles)]
		end
	end

	local role_ids = {}
	for id, _ in pairs(TOT_ROLES) do
		if type(id) == "number" then table.insert(role_ids, id) end
	end
	table.Shuffle(role_ids)

	for _, role_id in ipairs(role_ids) do
		local role_data = TOT_ROLES[role_id]

		if not RoleCV(role_data, "enabled", 1):GetBool() then continue end
		if random_new_roles_mode == 2 and role_id ~= chosen_single_role then continue end

		-- mode 0 ("Standard") means every enabled role always attempts to spawn, ignoring its own israndom/chance
		if random_new_roles_mode ~= 0 then
			local is_random_mode = RoleCV(role_data, "israndom", 1):GetInt()
			if is_random_mode == 2 then continue end
			if is_random_mode == 1 then
				local chance = RoleCV(role_data, "chance", 1):GetInt()
				if math.random(1, math.max(1, chance)) ~= 1 then continue end
			end
		end

		if player_count < RoleCV(role_data, "min_players", 1):GetInt() then continue end

		local role_max = RoleCV(role_data, "max", 1):GetInt()
		local role_pct = RoleCV(role_data, "pct", 0):GetFloat()

		local final_count = math.floor(player_count * role_pct)
		if final_count <= 0 and role_max >= 1 then final_count = 1 end
		final_count = math.min(final_count, role_max)

		if final_count <= 0 then continue end

		local source_role = SelectsFromTraitors(role_data) and ROLE_TRAITOR or ROLE_INNOCENT
		local candidates = {}
		for _, ply in ipairs(plys) do
			if ply:GetRole() == source_role then table.insert(candidates, ply) end
		end

		for i = 1, final_count do
			if #candidates == 0 then break end

			local pick = math.random(#candidates)
			local selected = candidates[pick]
			table.remove(candidates, pick)

			selected:SetRole(role_id)

			if GAMEMODE and GAMEMODE.LastRole then
				GAMEMODE.LastRole[selected:SteamID64()] = role_id
			end

			-- RMH: hook.Run so the gamemode table is passed like every other TTT hook
			hook.Run("TTTPlayerRoleAssigned", selected, role_id)
		end
	end

	SendFullStateUpdate()
end

local function ApplyTOTOverride()
	if _G.TOT_OriginalSelectRoles == nil and SelectRoles and SelectRoles ~= TOTSelectRoles then
		_G.TOT_OriginalSelectRoles = SelectRoles
	end

	SelectRoles = TOTSelectRoles
	if GAMEMODE then
		GAMEMODE.SelectRoles = TOTSelectRoles
	end
end

hook.Add("Initialize", "TOTApplyRoleSelection", ApplyTOTOverride)
ApplyTOTOverride()
