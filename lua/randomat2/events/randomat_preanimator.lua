local EVENT = {}

EVENT.Title = "Preanimator"
EVENT.Description = "The Infected can use their zombie claws prior to turning"
EVENT.id = "preanimator"
EVENT.Categories = {"biased_zombie","biased","moderateimpact","item"}

function EVENT:Begin()
   

    for _, v in ipairs(self:GetAlivePlayers(true)) do
        if v:GetRole() == ROLE_INFECTED then
			v:Give("weapon_preanimator_claws") -- changed from weapon_preanimator_claws
            -- RMH: per-player timer (one shared name only told the last Infected)
            timer.Create("RdmtPreanimatorNotify" .. v:EntIndex(), 3, 1, function()
                if not IsValid(v) then return end
                v:PrintMessage(HUD_PRINTTALK, "Attention, Infected:  You can use your claws to infect other players before you turn into a zombie yourself.")
                v:PrintMessage(HUD_PRINTCENTER, "Attention, Infected:  You can use your claws to infect other players before you turn into a zombie yourself.")
            end)
        end
    end
end



function EVENT:End()
    for _, p in player.Iterator() do
        timer.Remove("RdmtPreanimatorNotify" .. p:EntIndex())
    end
end

function EVENT:Condition()
    -- RMH: Town of Terror's Infected already have infecting claws, and only kills with those claws convert
    -- (weapon_preanimator_claws kills would not infect). The event needs the Custom Roles zombie mechanics.
    if not CR_VERSION then return false, "Needs Custom Roles zombie mechanics" end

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