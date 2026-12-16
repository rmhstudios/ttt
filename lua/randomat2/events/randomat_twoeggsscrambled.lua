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
        if not IsValid(ply) then return end -- RMH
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
				
				local message2 = "You are a Swapper.  Swap with one of the other roles to have a chance at winning."
					timer.Simple(5, function()
						if IsValid(alivePlys[i]) then RoleMessage(alivePlys[i], message2) end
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
local message1 = "You are the Detective.  Kill the Traitor without killing any Swappers."

--traitor	
self:StripRoleWeapons(alivePlys[2])
Randomat:SetRole(alivePlys [2], ROLE_TRAITOR)
SendFullStateUpdate()
alivePlys [2]:SetHealth(100)
alivePlys [2]:SetMaxHealth(100)
alivePlys [2]:SetCredits(0)
local message3 = "You are the Traitor.  Kill the Detective without killing any Swappers."




timer.Simple(5, function()
  if IsValid(alivePlys [1]) then RoleMessage(alivePlys [1], message1) end
  if IsValid(alivePlys [2]) then RoleMessage(alivePlys [2], message3) end  
end)


SendFullStateUpdate()
end



function EVENT:End()
    -- RMH: the timers are per player
    for _, p in player.Iterator() do
        timer.Remove("RdmtTwoeggsscrambledTimer" .. p:EntIndex())
    end
end

function EVENT:Condition()
    -- RMH: needs a Detective, a Traitor and at least one Swapper; works with the RMH Swapper
    if #self:GetAlivePlayers() < 3 then return false, "Not enough players alive" end
    return ConVarExists("ttt_swapper_enabled") and Randomat:CanRoleSpawn(ROLE_SWAPPER) ---only enabled if the swapper is
end

Randomat:register(EVENT)