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
        playerhealth[v:SteamID64() or v:GetName()] = v:Health()
    end

    -- RMH: per-player blind timers (one shared timer name left earlier players blind forever), no nil compare
    -- for untracked players, no per-tick table allocation, and the blind state is cleared in End
    self:AddHook("Think", function()
        for _, v in player.Iterator() do
            if not v:Alive() or v:IsSpec() then continue end
            local playername = v:SteamID64() or v:GetName()
            local hp = v:Health()
            if playerhealth[playername] ~= nil and hp > playerhealth[playername] then
				v:PrintMessage(HUD_PRINTCENTER, "What was in that stuff?  Healing has blinded you for " .. duration .. " seconds.")
				v:SetNWBool("blindedbyhealing", true)
					net.Start("nastysideeffecteventactive")
					net.Broadcast()

				timer.Create("NastysideeffectBlindTimer" .. v:EntIndex(), duration, 1, function()
					if not IsValid(v) then return end
					v:SetNWBool("blindedbyhealing", false)
						net.Start("nastysideeffecteventactive")
						net.Broadcast()
				end)
            end
            playerhealth[playername] = hp
        end
    end)
end

function EVENT:End()
    for _, v in player.Iterator() do
        timer.Remove("NastysideeffectBlindTimer" .. v:EntIndex())
        if v:GetNWBool("blindedbyhealing", false) then v:SetNWBool("blindedbyhealing", false) end
    end
    table.Empty(playerhealth)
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
