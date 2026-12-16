local EVENT = {}

EVENT.Title = "Glitches Get Stitches"
EVENT.Description = "If the Glitch dies, so do all other members of the Innocent team"
EVENT.id = "glitchesgetstitches"
EVENT.MinPlayers = 3
EVENT.Categories = {"biased_traitor", "biased", "deathtrigger", "largeimpact"}

function EVENT:Begin(target)
    -- Update this in case the role names have been changed
    EVENT.Description = "If the " .. Randomat:GetRoleString(ROLE_GLITCH) .. " dies, so do all other members of the " .. Randomat:GetRoleString(ROLE_INNOCENT) .. " team"

	for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_GLITCH then
            target = v
        end
    end
	
    local has_glitchtarget = false
    if not IsValid(target) or not target:Alive() or not (target:GetRole() == ROLE_GLITCH) then
        for _, v in ipairs(self:GetAlivePlayers(true)) do
            if (v:GetRole() == ROLE_INNOCENT) then
                has_glitchtarget = true
                target = v
            end
        end
        if not has_glitchtarget then
            target = self.owner
        end
        Randomat:SetRole(target, ROLE_GLITCH)
        SendFullStateUpdate()
    end
    target:SetHealth(target:GetMaxHealth())

    local announce = GetConVar("randomat_president_announce"):GetBool()
    self:AddHook("PlayerDeath", function(tgt, dmg, ply)
        if IsValid(tgt) and tgt == target then
            if announce then
                self:SmallNotify("The Glitch has been killed!  All Innocents die.")
            end
            for _, v in ipairs(self:GetAlivePlayers()) do
                if Randomat:IsInnocentTeam(v) then
                    v:Kill()
                end
            end
        end
    end)
end

function EVENT:Condition()

    local has_glitch = false
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_GLITCH then
            has_glitch = true
        end
    end

    -- Only run this event if we have at least one live Glitch
    return has_glitch
	
	
end

Randomat:register(EVENT)