local EVENT = {}

EVENT.Title = "Noisemaker"
EVENT.Description = "Gives the Jester a Traitor Radio"
EVENT.id = "noisemaker"
EVENT.Categories = {"item","fun"}
EVENT.StartSecret = true

function EVENT:Begin()
   

    for _, v in ipairs(self:GetAlivePlayers(true)) do
			if v:GetRole() == ROLE_JESTER then
				v:Give("weapon_ttt_radio") 
				v:SetNWBool("HasShopAccess", true)
				timer.Create("RdmtNoisemakerNotify", 3, 1, function()
					v:PrintMessage(HUD_PRINTTALK, "Attention, Jester:  You got a free Traitor Radio!")
					v:PrintMessage(HUD_PRINTCENTER, "Attention, Jester:  You got a free Traitor Radio!")
				end)
				timer.Simple( 3, function()
					timer.Create("RdmtNoisemakerNotify2", 3, 1, function()
						v:PrintMessage(HUD_PRINTTALK, "Find the radio tab in your shop menu to play sounds from it.")
						v:PrintMessage(HUD_PRINTCENTER, "Find the radio tab in your shop menu to play sounds from it.")
					end)
				end)	
			end
    end
end



function EVENT:End()
    timer.Remove("RdmtNoisemakerNotify")
	timer.Remove("RdmtNoisemakerNotify2")
end

function EVENT:Condition()

    local jestercount = 0
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_JESTER then
            jestercount = (jestercount + 1)
        end
    end

    if jestercount == 1 then -- only trigger if there's just 1 jester
		return true
	else
		return false
	end
	
	
end

Randomat:register(EVENT)