local EVENT = {}

EVENT.Title = "Preanimator"
EVENT.Description = "The Infected can use their zombie claws prior to turning"
EVENT.id = "preanimator"
EVENT.Categories = {"biased_zombie","biased","moderateimpact","item"}

function EVENT:Begin()
   

    for _, v in ipairs(self:GetAlivePlayers(true)) do
        if v:GetRole() == ROLE_INFECTED then
			v:Give("weapon_preanimator_claws") -- changed from weapon_preanimator_claws
            timer.Create("RdmtPreanimatorNotify", 3, 1, function()
                v:PrintMessage(HUD_PRINTTALK, "Attention, Infected:  You can use your claws to infect other players before you turn into a zombie yourself.")
                v:PrintMessage(HUD_PRINTCENTER, "Attention, Infected:  You can use your claws to infect other players before you turn into a zombie yourself.")
            end)
        end
    end
end



function EVENT:End()
    timer.Remove("RdmtPreanimatorNotify")
end

function EVENT:Condition()

    local has_infected = false
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_INFECTED then
            has_infected = true
        end
    end

    -- Only run this event if we have at least one Infected who is still alive
    return has_infected
	
	
end

Randomat:register(EVENT)