local EVENT = {}
EVENT.Title = "Two Eggs, Scrambled"
EVENT.Description = "One Detective and one Traitor;  Everyone else is a Swapper"
EVENT.id = "twoeggsscrambled"
EVENT.MaxRoundCompletePercent = 10
EVENT.Categories = {"gamemode","rolechange", "largeimpact"}




local function RoleMessage(ply, message)
    ply:PrintMessage(HUD_PRINTCENTER, message)
    ply:PrintMessage(HUD_PRINTTALK, message)

    timer.Create("RdmtTwoeggsscrambledTimer" .. ply:EntIndex(), 2, 2, function()
        ply:PrintMessage(HUD_PRINTCENTER, message)
    end)
end



function EVENT:Begin()

local alivePlys = self:GetAlivePlayers(true)

	for i, ply in ipairs(alivePlys) do
			if i > 2 then
				self:StripRoleWeapons(alivePlys[i])
				Randomat:SetRole(alivePlys[i], ROLE_SWAPPER)
				alivePlys [i]:SetCredits(0)
				alivePlys [i]:SetHealth(100)
				alivePlys [i]:SetMaxHealth(100)
				
				message2 = "You are a Swapper.  Swap with one of the other roles to have a chance at winning."
					timer.Simple(5, function()
						RoleMessage(alivePlys[i], message2)
					end)
			end
	end
	
--detective	
self:StripRoleWeapons(alivePlys[1])
Randomat:SetRole(alivePlys [1], ROLE_DETECTIVE)
SendFullStateUpdate()
alivePlys [1]:SetHealth(200)
alivePlys [1]:SetMaxHealth(200)
alivePlys [1]:SetCredits(0)
message1 = "You are the Detective.  Kill the Traitor without killing any Swappers."

--traitor	
self:StripRoleWeapons(alivePlys[2])
Randomat:SetRole(alivePlys [2], ROLE_TRAITOR)
SendFullStateUpdate()
alivePlys [2]:SetHealth(100)
alivePlys [2]:SetMaxHealth(100)
alivePlys [2]:SetCredits(0)
message3 = "You are the Traitor.  Kill the Detective without killing any Swappers."




timer.Simple(5, function()
  RoleMessage(alivePlys [1], message1)
  RoleMessage(alivePlys [2], message3)  
end)


SendFullStateUpdate()
end



function EVENT:End()
    timer.Remove("RdmtTwoeggsscrambledTimer")
end

function EVENT:Condition()
    return ConVarExists("ttt_swapper_enabled") ---only enabled if the swapper is
end

Randomat:register(EVENT)