local EVENT = {}

EVENT.Title = "One Day From Retirement"
EVENT.Description = "A random Innocent becomes a Detective... with 1 HP"
EVENT.id = "onedayfromretirement"
EVENT.Categories = {"rolechange", "moderateimpact"}

function EVENT:Begin()
    -- Update this in case the role names have been changed
    EVENT.Description = "A random " .. Randomat:GetRoleString(ROLE_INNOCENT):lower() .. " becomes a " .. Randomat:GetRoleString(ROLE_DETECTIVE):lower() .. "... with 1 HP"

    for _, v in ipairs(self:GetAlivePlayers(true)) do
        if v:GetRole() == ROLE_INNOCENT then
            Randomat:SetRole(v, ROLE_DETECTIVE)
			local retiree_health = 1
			v:SetHealth(retiree_health)
            v:SetMaxHealth(retiree_health)
			v:SetCredits(10)
            timer.Create("RdmtRetirementNotify", 3, 1, function()
                v:PrintMessage(HUD_PRINTTALK, "It's your last day on the force. Buy some shop items and solve the murder case!")
                v:PrintMessage(HUD_PRINTCENTER, "It's your last day on the force. Buy some shop items and solve the murder case!")
            end)
            SendFullStateUpdate()
            return
        end
    end
end

function EVENT:End()
    timer.Remove("RdmtRetirementNotify")
end

function EVENT:Condition()

    local has_inno = false
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_INNOCENT then
            has_inno = true
        end
    end

    -- Only run this event if we have Innocents
    return has_inno
	
	
end

Randomat:register(EVENT)