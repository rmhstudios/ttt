local EVENT = {}

EVENT.Title = "Creature Feature"
EVENT.ExtDescription = "Innocents versus random Monsters!"
EVENT.id = "creaturefeature"
EVENT.Categories = {"gamemode", "rolechange", "biased_zombie", "biased", "largeimpact", }


function EVENT:Begin(duration)

    -- Update  in case the CVar or role names have been changed
    EVENT.Description = "All " .. Randomat:GetRoleTeamName(ROLE_TEAM_TRAITOR)  .. " and " .. Randomat:GetRoleTeamName(ROLE_TEAM_JESTER) .. " players have become random Monsters!"

	local monster_roles = GetTeamRoles(MONSTER_ROLES)

	local enabled_monster_roles = {}
	for _, r in ipairs(monster_roles) do
		local rolestring = ROLE_STRINGS_RAW[r]
		-- RMH: CanRoleSpawn also works when the role has no "enabled" convar
		if DEFAULT_ROLES[r] or Randomat:CanRoleSpawn(r) then
			table.insert(enabled_monster_roles, r)
		end
	end

	if #enabled_monster_roles > 0 then ---if there are monster roles available then
		for _, v in ipairs(self:GetAlivePlayers()) do
			if Randomat:IsTraitorTeam(v) or Randomat:IsJesterTeam(v) then --- every living traitor/jester player
				local newrole = enabled_monster_roles[math.random(1, #enabled_monster_roles)] --become a random monster from the enabled monsters pool
				self:StripRoleWeapons(v)
				Randomat:SetRole(v, newrole)
				hook.Run("PlayerLoadout", v)
				SendFullStateUpdate()
			end
		end
	end
	SendFullStateUpdate()
end


function EVENT:Condition()
local hasinnocents = 0
local haspotentialmonsters = 0

   for _, v in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsInnocentTeam(v) or Randomat:IsDetectiveTeam(v) then -- RMH: typo IsDetectveTeam
            hasinnocents = (hasinnocents + 1)
        end
    end

    for _, v in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsTraitorTeam(v) or Randomat:IsJesterTeam(v)  then
            haspotentialmonsters = (haspotentialmonsters + 1)
        end
    end
	
	local cond_monster_roles = GetTeamRoles(MONSTER_ROLES)
	local cond_enabled_monster_roles = {}
	for _, r in ipairs(cond_monster_roles) do
		local rolestring = ROLE_STRINGS_RAW[r]
		if DEFAULT_ROLES[r] or Randomat:CanRoleSpawn(r) then -- RMH
			table.insert(cond_enabled_monster_roles, r)
		end
	end

	if #cond_enabled_monster_roles == 0 then -----cannot activate if server has no monster roles enabled
		return false
	end

    if (hasinnocents > 0) and (haspotentialmonsters > 0) then ----must have players who can become monsters and some players left to fight them
		return true
	else
		return false
	end
end

Randomat:register(EVENT)