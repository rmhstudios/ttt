local EVENT = {}
EVENT.Title = "Clown College"
EVENT.Description = "Killed players have a 50/50 chance to come back as a Swapper or a Clown"
EVENT.id = "clowncollege"
EVENT.MinPlayers = 4

EVENT.Type = {EVENT_TYPE_RESPAWN}

EVENT.Categories = {"rolechange", "deathtrigger", "largeimpact"}

util.AddNetworkString("ClownCollegeRandomatActivate")

CreateConVar("randomat_clowncollege_health", 50, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The health that the Swappers/Clowns respawn with", 1, 200)

CreateConVar("randomat_clowncollege_include_dead", 1, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Whether to resurrect dead players when the event triggers")

local Futureclowns = {}
local Alreadydiedonce = {}

------------------------------------------------------------------------------------------------

local function clowntablecontains(set, key)
	return set[key] ~= nil
end	

local function SwapperfyPlayer(ply, skip_missing_corpse, pos) --when respawning a player as a pink role
    local body = ply.server_ragdoll or ply:GetRagdollEntity()
	
	
	local playerhaslreadydied = clowntablecontains(Alreadydiedonce, ply:Nick())
	if not playerhaslreadydied then --checks if player has been through this function before and already been put on the table for players who have died 
		
		if skip_missing_corpse and not IsValid(body) then return false end --cannot respawn them if they have no body to respawn from
		
		timer.Simple(3, function() --players respawn after 3 seconds
			ply:SpawnForRound(true) 
			ply:SetCredits(0)
			Alreadydiedonce[ply:Nick()] = true --marks player as having died so this can't be repeated
			--determine if the respawner should be a clown or a swapper
			local playerisafutureclown = clowntablecontains(Futureclowns, ply:Nick())----------------------------------------------------------------------------
				if playerisafutureclown then --if player name is in the futureclowns list assigned at the start of the randomat...
						ply:SetRole(ROLE_CLOWN) --..they respawn as clown..
					else						--otherwise
						ply:SetRole(ROLE_SWAPPER)--they respawn as swapper
				end
		--
		if pos then
			ply:SetPos(pos)
		end

		ply:SetHealth(GetConVar("randomat_clowncollege_health"):GetInt())
		ply:SetMaxHealth(GetConVar("randomat_clowncollege_health"):GetInt())

		if IsValid(body) then
			ply:SetEyeAngles(Angle(0, body:GetAngles().y, 0))
			body:Remove()
		end
		SendFullStateUpdate()
		end)
	end
	
    return true
end




function EVENT:Begin(filter_class)

    local include_dead = not filter_class and GetConVar("randomat_clowncollege_include_dead"):GetBool()

	   -- Randomly for all alive players, assign future clown-dom or swapper-dom, 50/50
    for i, ply in pairs(self:GetAlivePlayers(true)) do
        if (i % 2) == 0 then
            Futureclowns[ply:Nick()] = true  --table of players who will respawn as clowns when they die (anyone not on this list becomes a swapper)
        end
    end
	
	
    if include_dead then --turns players already dead when randomat starts into pink roles too
        local swapperfied = false

        for _, p in ipairs(self:GetDeadPlayers()) do
            swapperfied = swapperfied or SwapperfyPlayer(p, true)
        end

        -- Don't update everyone if nobody actually changed
        if swapperfied then
            SendFullStateUpdate()
        end
    end

    self:AddHook("PlayerDeath", function(victim, entity, killer) --ondeath
        if not IsValid(victim) then return end --assuming they were killed by another player
        local pos = victim:GetPos()

        timer.Create(victim:SteamID64() .. "RdmtSwapperclownTimer", 0.25, 1, function() 
            if not filter_class or (IsValid(killer) and killer:GetClass() == filter_class) then
                SwapperfyPlayer(victim, false, pos) ---mark them as respawning as a pink role (see function above)
                self:StripRoleWeapons(victim)
                SendFullStateUpdate()
            end
        end)
    end)
	
	self:AddHook("PostPlayerDeath", function()
        net.Start("ClownCollegeRandomatActivate")
        net.Broadcast()
    end)
	
end

function EVENT:End()
    for _, v in ipairs(player.GetAll()) do
        timer.Remove(v:SteamID64() .. "RdmtSwapperclownTimer")
    end
end

function EVENT:Condition()
    return ConVarExists("ttt_swapper_enabled") and ConVarExists("ttt_clown_enabled")
end

function EVENT:GetConVars()
    local sliders = {}

    for _, v in ipairs({"health"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    local checks = {}

    for _, v in ipairs({"include_dead"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end

    return sliders, checks
end

Randomat:register(EVENT)