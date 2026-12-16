local EVENT = {}

EVENT.Title = "Smorgasbord"
EVENT.Description = "A random Innocent becomes a Randoman with enough credits to buy whatever Randomats they want"
EVENT.id = "smorgasbord"
EVENT.Categories = {"rolechange", "moderateimpact", "eventtrigger"}

function EVENT:Begin()
    
    for _, v in ipairs(self:GetAlivePlayers(true)) do
        if v:GetRole() == ROLE_INNOCENT then
            Randomat:SetRole(v, ROLE_RANDOMAN)
			v:SetCredits(17)
            timer.Create("RdmtSmorgasbordNotify", 3, 1, function()
                v:PrintMessage(HUD_PRINTTALK, "You're a Randoman with lots of credits now!  Buy whichever Randomats you like.")
                v:PrintMessage(HUD_PRINTCENTER, "You're a Randoman with lots of credits now!  Buy whichever Randomats you like.")
            end)
            SendFullStateUpdate()
            return
        end
    end
end

function EVENT:End()
    timer.Remove("RdmtSmorgasbordNotify")
end

function EVENT:Condition()
	local has_inno = false
    local has_randoman = false

    -- Don't allow this if Randoman role is disabled
    if not Randomat:CanRoleSpawn(ROLE_RANDOMAN) then -- RMH: the convar does not exist when the role is missing
        return false
	end	
		
	for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_RANDOMAN then
            has_randoman = true
        elseif v:GetRole() == ROLE_INNOCENT then
            has_inno = true
        end
    end

    -- Only run this event if we have Innocents and we don't already have a Randoman
    return has_inno and not has_randoman

end

Randomat:register(EVENT)