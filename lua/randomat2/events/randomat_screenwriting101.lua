local EVENT = {}
EVENT.Title = "Screenwriting 101"
EVENT.Description = "Waits until there are only two non-Jester players left, then triggers a Randomat for maximum drama"
EVENT.id = "screenwriting101"

EVENT.MaxRoundCompletePercent = 70


EVENT.Categories = {"eventtrigger", "largeimpact"}


local eventTriggered = false
local triggerTimeforscreenwriting101 = false
local dramaannounced = false

function EVENT:Begin()
    local screenwriting101TriggerOnce = false
    local triggerDelay = 1
    triggerTimeforscreenwriting101 = false
    eventTriggered = true

	
    self:AddHook("Think", function() --runs a check every tick for if the variable saying it's extra randomat time has changed yet
        if triggerTimeforscreenwriting101 then --only triggers if the condition for only 2 non-jester players alive is met
            if screenwriting101TriggerOnce == false then 
               screenwriting101TriggerOnce = true --so the extra randomat can only be triggered once
			   --timer.Simple(5., function()
				if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
				Randomat:TriggerRandomEvent(self.owner)
			   --end)     --removed timer delay before new randomat is triggered because it's built into the end of the checkforwin function already
            end
        end
    end)

    local messageDelay = 4

	
	
	
	-----------------------------------------------------------------------------------------------------------------------------------------------------
    self:AddHook("PlayerDeath", function(victim, entity, killer) --runs a check every time anyone dies
        local alivePlayers = self:GetAlivePlayers() --counts number of live players
		local jesterPlayers = 0
		local nonJesterPlayers = 0
		

        for _, ply in ipairs(self:GetAlivePlayers()) do
            if Randomat:IsJesterTeam(ply) then
                jesterPlayers = jesterPlayers + 1 ---counts number of jesters
            end
        end
         
		local nonjesterPlayers = (#alivePlayers - jesterPlayers)
		
		if nonjesterPlayers < 3 then --if only two players not including jesters left then we start the extra randomat
			if not dramaannounced then
				dramaannounced = true
				Randomat:Notify("We're at the finale!", messageDelay)
				Randomat:SmallNotify("Time for a Randomat for maximum drama!", messageDelay)
					timer.Create("TimeruntildramaticRandomat", messageDelay, 2, function()
						triggerDelay = 4
						triggerTimeforscreenwriting101 = true --waits four seconds for the message to disappear first
					end)
			end
        end
    end)
	
end


------------------------------------------------------------------------------------------
function EVENT:End()
    triggerTimeforscreenwriting101 = false
	dramaannounced = false
	if eventTriggered then
        eventTriggered = false
        timer.Remove("TimeruntildramaticRandomat")
    end
end

Randomat:register(EVENT)