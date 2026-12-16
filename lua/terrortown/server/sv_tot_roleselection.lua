-- Town of Terror - Role Selection (SERVER): wraps SelectRoles, runs vanilla traitor/detective first then hands remaining innocents to each custom role

if not SERVER then return end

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
		for steamid, role in pairs(GAMEMODE.LastRole) do
			if role > ROLE_DETECTIVE then
				GAMEMODE.LastRole[steamid] = ROLE_INNOCENT
			end
		end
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
			if type(id) == "number" and GetConVar("ttt_" .. data.name_lower .. "_enabled"):GetBool()
				and player_count >= GetConVar("ttt_" .. data.name_lower .. "_min_players"):GetInt() then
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
		local name_lower = role_data.name_lower

		if not GetConVar("ttt_" .. name_lower .. "_enabled"):GetBool() then continue end
		if random_new_roles_mode == 2 and role_id ~= chosen_single_role then continue end

		-- mode 0 ("Standard") means every enabled role always attempts to spawn, ignoring its own israndom/chance
		if random_new_roles_mode ~= 0 then
			local is_random_mode = GetConVar("ttt_" .. name_lower .. "_israndom"):GetInt()
			if is_random_mode == 2 then continue end
			if is_random_mode == 1 then
				local chance = GetConVar("ttt_" .. name_lower .. "_chance"):GetInt()
				if math.random(1, math.max(1, chance)) ~= 1 then continue end
			end
		end

		if player_count < GetConVar("ttt_" .. name_lower .. "_min_players"):GetInt() then continue end

		local role_max = GetConVar("ttt_" .. name_lower .. "_max"):GetInt()
		local role_pct = GetConVar("ttt_" .. name_lower .. "_pct"):GetFloat()

		local final_count = math.floor(player_count * role_pct)
		if final_count <= 0 and role_max >= 1 then final_count = 1 end
		final_count = math.min(final_count, role_max)

		if final_count <= 0 then continue end

		local innocents = {}
		for _, ply in ipairs(plys) do
			if ply:GetRole() == ROLE_INNOCENT then table.insert(innocents, ply) end
		end

		local assigned_count = 0
		for i = 1, final_count do
			if #innocents == 0 then break end

			local pick = math.random(#innocents)
			local selected = innocents[pick]
			table.remove(innocents, pick)

			selected:SetRole(role_id)
			assigned_count = assigned_count + 1

			if GAMEMODE and GAMEMODE.LastRole then
				GAMEMODE.LastRole[selected:SteamID64()] = role_id
			end

			hook.Call("TTTPlayerRoleAssigned", nil, selected, role_id)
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
