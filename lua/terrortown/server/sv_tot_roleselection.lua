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

-- RMH: per-round caps on special roles. Each role rolls its own chance, so with many roles installed almost every
-- player became special and plain Traitors all but vanished. Caps are per side and scale with the player count.
local capTraitor = CreateConVar("rmh_roles_traitor_special_pct", "0.5", {FCVAR_ARCHIVE, FCVAR_NOTIFY},
	"Max share of the traitors that may get a special traitor role (rounded up, at least 1 when > 0)", 0, 1)
local capInnocent = CreateConVar("rmh_roles_innocent_special_pct", "0.25", {FCVAR_ARCHIVE, FCVAR_NOTIFY},
	"Max share of all players that may get a special innocent-team role (rounded down, at least 1 when > 0)", 0, 1)
local capNeutralPct = CreateConVar("rmh_roles_neutral_pct", "0.1", {FCVAR_ARCHIVE, FCVAR_NOTIFY},
	"Max share of all players that may get a neutral/killer role (rounded down, at least 1 when > 0)", 0, 1)
local capNeutralMax = CreateConVar("rmh_roles_neutral_max", "2", {FCVAR_ARCHIVE, FCVAR_NOTIFY},
	"Hard cap on neutral/killer roles per round", 0, 32)

local function RoleSide(role_data)
	if SelectsFromTraitors(role_data) then return "traitor" end
	if role_data.is_innocent_team then return "innocent" end
	return "neutral"
end

local function SideCaps(player_count, traitor_count)
	local function atLeastOne(n, pct) return pct > 0 and math.max(1, n) or 0 end
	local tp, ip, np = capTraitor:GetFloat(), capInnocent:GetFloat(), capNeutralPct:GetFloat()
	return {
		traitor = atLeastOne(math.ceil(traitor_count * tp), tp),
		innocent = atLeastOne(math.floor(player_count * ip), ip),
		neutral = math.min(capNeutralMax:GetInt(), atLeastOne(math.floor(player_count * np), np)),
	}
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

	local traitor_count = 0
	for _, ply in ipairs(plys) do
		if ply:GetRole() == ROLE_TRAITOR then traitor_count = traitor_count + 1 end
	end
	local caps = SideCaps(player_count, traitor_count)
	local used = {traitor = 0, innocent = 0, neutral = 0}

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

		local side = RoleSide(role_data)
		final_count = math.min(final_count, caps[side] - used[side])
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
			used[side] = used[side] + 1

			if GAMEMODE and GAMEMODE.LastRole then
				GAMEMODE.LastRole[selected:SteamID64()] = role_id
			end

			-- RMH: hook.Run so the gamemode table is passed like every other TTT hook
			hook.Run("TTTPlayerRoleAssigned", selected, role_id)
		end
	end

	-- RMH (performance): no SendFullStateUpdate() here. TTT's BeginRound calls SelectRoles() and then
	-- SendFullStateUpdate() itself, so every round start sent every role list to every player twice in the same tick.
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
