local EVENT = {}
EVENT.Title = "So That's What That Feels Like..."
EVENT.Description = "Turns everyone into explosive barrels"
EVENT.id = "sothatswhatthatfeelslike"
EVENT.Categories = {"modelchange", "fun", "largeimpact", "biased_traitor", "biased"}




function EVENT:Begin()


local mayhemrand = "mayhem"
	
local alivePlys = self:GetAlivePlayers(true)

local barrelhealth = 20

Randomat:SilentTriggerEvent(mayhemrand)

 for _, ply in ipairs(self:GetAlivePlayers()) do
	ply:SetHealth(barrelhealth)
	ply:SetMaxHealth(barrelhealth)
end

 
    local new_traitors = {}

    for _, ply in ipairs(self:GetAlivePlayers()) do
        Randomat:ForceSetPlayermodel(ply, "models/props_c17/oildrum001_explosive.mdl")
        ply.soundPlaying = false

        if Randomat:IsBodyDependentRole(ply) then
            self:StripRoleWeapons(ply)
            local isTraitor = Randomat:SetToBasicRole(ply, "Traitor", true)

            if isTraitor then
                table.insert(new_traitors, ply)
            end
        end
    end
	
	
	timer.Create("RdmtSothatsNotify", 5, 1, function()
                alivePlys[1]:PrintMessage(HUD_PRINTTALK, "It appears you've become an explosive barrel.")
                alivePlys[1]:PrintMessage(HUD_PRINTCENTER, "You've become an explosive barrel.  It was bound to happen eventually...")
            end)

    -- Send message to the traitor team if new traitors joined
    self:NotifyTeamChange(new_traitors, ROLE_TEAM_TRAITOR)
    SendFullStateUpdate()

    -- Player sound when moving
    self:AddHook("Move", function(ply, mv)
        if ply and ply:Alive() then
            if mv:GetVelocity():Length() > 10 and not ply.soundPlaying and ply:IsOnGround() then
                ply:EmitSound("physics\\metal\\metal_box_scrape_rough_loop1.wav", 30)
                ply.soundPlaying = true
            elseif (mv:GetVelocity():Length() < 10 or not ply:IsOnGround()) and ply.soundPlaying then
                ply:StopSound("physics\\metal\\metal_box_scrape_rough_loop1.wav")
                ply.soundPlaying = false
            end
        end
    end)

    -- Stop sound on death
    self:AddHook("DoPlayerDeath", function(ply)
        if ply.soundPlaying then
            ply:StopSound("physics\\metal\\metal_box_scrape_rough_loop1.wav")
            ply.soundPlaying = false -- RMH
        end
    end)

    -- Sets someone's playermodel again when respawning
    self:AddHook("PlayerSpawn", function(ply)
        timer.Simple(1, function()
            Randomat:ForceSetPlayermodel(ply, "models/props_c17/oildrum001_explosive.mdl")
            ply.soundPlaying = false
        end)
    end)
	
	self:AddHook("TTTOnCorpseCreated", function(corpse)
        timer.Simple(0.1, function()
            local pos = corpse:GetPos()
            corpse:Remove()
            end)
    end)




end



-- Checking if someone is a body dependent role and if it isn't at the start of the round, prevent the event from running
function EVENT:Condition()
    local bodyDependentRoleExists = false

    for _, ply in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsBodyDependentRole(ply) then
            bodyDependentRoleExists = true
            break
        end
    end

    return bodyDependentRoleExists and not Randomat:IsEventActive("contagiousmorality") and not Randomat:IsEventActive("partialmayhem") and not Randomat:IsEventActive("petrify")
end


function EVENT:End()


    -- Stop Sound
    for i, ply in ipairs(self:GetPlayers()) do
        ply:StopSound("physics\\metal\\metal_box_scrape_rough_loop1.wav")
        ply.soundPlaying = false -- RMH: left true, the scrape never started again the next time the event ran
    end


    timer.Remove("RdmtSothatsNotify")
	Randomat:ForceResetAllPlayermodels()
end

Randomat:register(EVENT)

