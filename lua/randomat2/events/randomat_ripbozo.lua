local EVENT = {}

EVENT.Title = "RIP Bozo"
EVENT.Description = "A Traitor will turn into an active Killer Clown in one minute!"
EVENT.ExtDescription = "Chooses a random Traitor to turn into an active Killer Clown after one minute."
EVENT.id = "ripbozo"
EVENT.Categories = {"biased_innocent", "biased", "largeimpact"}

function EVENT:Begin()
    local clownifytimer = 60

	local x = 0
    local tgt = nil

	
    timer.Create("RandomatTraitorClownify", 1, clownifytimer, function()
        x = x+1
        if clownifytimer >= 45 and x == clownifytimer - 30 then
            self:SmallNotify("30 seconds until a Traitor becomes a Killer Clown!")
        elseif clownifytimer >= 20 and x == clownifytimer - 10 then
            self:SmallNotify("10 seconds remaining until clownification!")
        elseif x == clownifytimer then
		
			for _, ply in ipairs(self:GetAlivePlayers(true)) do
				if Randomat:IsTraitorTeam(ply) then
					if tgt == nil then
						tgt = ply
					end
				end
			end
		
		
		
            local pos = nil
            local target_string = "traitor"
			
            if tgt ==nil then
				for _, v in ipairs(self:GetAlivePlayers()) do
							v:PrintMessage(HUD_PRINTCENTER, "There are no Traitors to clownify...")
							v:PrintMessage(HUD_PRINTTALK, "There are no Traitors to clownify...")
				end
					timer.Simple(2, function()
						for _, v in ipairs(self:GetAlivePlayers()) do
							v:PrintMessage(HUD_PRINTCENTER, "RIP Bozo")
							v:PrintMessage(HUD_PRINTTALK, "RIP Bozo")
						end
					end)
			else
			 ---KILLER CLOWN ATTACK HERE
					tgt:StripRoleWeapons()
					tgt:SetRoleAndBroadcast(ROLE_CLOWN)
    					SendFullStateUpdate()
       					tgt:SetNWBool("KillerClownActive", true)
        				tgt:PrintMessage(HUD_PRINTTALK, "KILL THEM ALL!")
        				tgt:PrintMessage(HUD_PRINTCENTER, "KILL THEM ALL!")
        				tgt:AddCredits(GetConVar("ttt_clown_activation_credits"):GetInt())
					
					for _, v in ipairs(self:GetAlivePlayers()) do
							v:PrintMessage(HUD_PRINTCENTER, "The Traitor has been clownified!")
							v:PrintMessage(HUD_PRINTTALK, "The Traitor has been clownified!")
						end
					
					net.Start("TTT_ClownActivate")
        			net.WriteEntity(tgt)
        			net.Broadcast()
					SendFullStateUpdate()
            end
        end
    end)
end



function EVENT:End()
    timer.Remove("RandomatTraitorClownify")
end

function EVENT:Condition()
    -- RMH: needs the Custom Roles Clown (ROLE_CLOWN is -1 when it does not exist)
    if not Randomat:CanRoleSpawn(ROLE_CLOWN) or not ConVarExists("ttt_clown_activation_credits") then
        return false, "The Clown role is not available"
    end
    for _, v in ipairs(self:GetAlivePlayers()) do
        if Randomat:IsTraitorTeam(v) then
            return true
        end
    end

    return false
end

Randomat:register(EVENT)