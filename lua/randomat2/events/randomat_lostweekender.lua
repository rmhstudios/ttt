local EVENT = {}
EVENT.Title = "Lost Weekender"
EVENT.Description = "When there are only two non-Jester players left, a dead player is respawned as a Drunk"
EVENT.id = "lostweekender"

EVENT.MinPlayers = 4

EVENT.Type = {EVENT_TYPE_RESPAWN}
EVENT.Categories = {"deathtrigger", "rolechange", "moderateimpact"}

local function SpawnLostweekender(ply) --respawn the lost weekender
    ply:SetRole(ROLE_DRUNK) --spawn the lost weekender
    ply:SpawnForRound(true) 
    Randomat:StripRoleWeapons(ply, true) -- RMH: works with CR and the compatibility shim
    ply:SetCredits(0)    
    local body = ply.server_ragdoll or ply:GetRagdollEntity()
    if IsValid(body) then
        body:Remove() -- remove old body
    end

    SendFullStateUpdate()

    timer.Simple(4, function()
        if not IsValid(ply) then return end -- RMH
        ply:PrintMessage(HUD_PRINTCENTER, "You are the Lost Weekender.\nYou've returned at the last minute VERY drunk.")
        ply:PrintMessage(HUD_PRINTTALK, "You are the Lost Weekender.\nYou've returned at the last minute VERY drunk.")
    end)
end

function EVENT:Begin()
    self:AddHook("PostPlayerDeath", function(victim) --runs a check every time anyone dies
        timer.Simple(0.25, function()
            -- RMH: the event may have ended (round over) in the meantime
            if not Randomat:IsEventActive("lostweekender") or GetRoundState() ~= ROUND_ACTIVE then return end
            local alivePlayers = self:GetAlivePlayers() --counts number of live players
            local jesterPlayers = 0

            for _, ply in ipairs(alivePlayers) do
                if Randomat:IsJesterTeam(ply) then
                    jesterPlayers = jesterPlayers + 1 ---counts number of jesters
                end
            end

            local nonjesterPlayers = (#alivePlayers - jesterPlayers)
            if nonjesterPlayers < 3 then --if only two players not including jesters left then we spawn the lost weekender
                ----pick lost weekender:
                 -- If someone bought a randomat and triggered this event and they are dead when the lost weekender is picked, they get to be the lost weekender
                local lostweekender = nil
                if IsValid(self.owner) and not self.owner:Alive() then -- RMH: the owner may have left
                    lostweekender = self.owner
                -- else, a random dead player is chosen
                else
                    lostweekender = Randomat:GetPlayers(true, false, true)[1]
                end

                if IsPlayer(lostweekender) then
                    Randomat:Notify("Who's this that's stumbled in?")
                    Randomat:SmallNotify("A drunk " .. lostweekender:Nick() .. " has appeared!")
                    SpawnLostweekender(lostweekender)
                    self:RemoveHook("PostPlayerDeath")
                end
            end
        end)
    end)
end

-- RMH: needs the Custom Roles Drunk role (ROLE_DRUNK is -1 when it does not exist)
function EVENT:Condition()
    return Randomat:CanRoleSpawn(ROLE_DRUNK), "The Drunk role is not available"
end

Randomat:register(EVENT)