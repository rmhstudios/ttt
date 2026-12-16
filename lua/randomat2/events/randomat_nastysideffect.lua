local EVENT = {}

util.AddNetworkString("nastysideeffecteventactive")
util.AddNetworkString("nastysideeffecteventinactive")

EVENT.Title = "Nasty Side Effect"
EVENT.Description = "Anything that heals you also blinds you for a moment"
EVENT.id = "nastysideeffect"
EVENT.Categories = {"biased_traitor", "biased", "moderateimpact"}

CreateConVar("randomat_nastysideeffect_blindtime", "6", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Time in seconds to blind the player when they heal", 1, 15)

local playerhealth = {}

function EVENT:Begin()
	local duration = GetConVar("randomat_nastysideeffect_blindtime"):GetInt()

    for _, v in ipairs(self:GetAlivePlayers()) do
        playerhealth[v:GetName()] = v:Health()
    end

    self:AddHook("Think", function()
        for _, v in ipairs(self:GetAlivePlayers()) do
            local playername = v:GetName()
            if v:Health() > playerhealth[playername] then
				----blind the player
				v:PrintMessage(HUD_PRINTCENTER, "What was in that stuff?  Healing has blinded you for " .. duration .. " seconds.")
				v:SetNWBool("blindedbyhealing", true)
					net.Start("nastysideeffecteventactive")
					net.Broadcast()
				----then unblind	
				timer.Create("NastysideeffectBlindTimer", duration, 1, function()
					v:SetNWBool("blindedbyhealing", false)
						net.Start("nastysideeffecteventactive")
						net.Broadcast()
				end)
				--------------------			
            end
            playerhealth[playername] = v:Health()
            
        end
    end)
end

function EVENT:End()
    net.Start("nastysideeffecteventinactive")
	net.Broadcast()
end

function EVENT:Condition()

    local has_paladin = false
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_PALADIN then
            has_paladin = true
        end
    end

    -- Only run this event if we have no paladin because the passive heal blinding you is annoying
    return not has_paladin
	
	
end

Randomat:register(EVENT)
