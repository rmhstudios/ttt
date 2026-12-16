local EVENT = {}
EVENT.Title = "Combo: True Final Boss"
EVENT.Description = "Screenwriting 101 & Lost Weekender"
EVENT.id = "cbtruefinalboss"
EVENT.Type = {EVENT_TYPE_RESPAWN}
EVENT.Categories = {"eventtrigger", "rolechange", "fun", "largeimpact"}


function EVENT:Begin()

		local target_event = "screenwriting101"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "lostweekender"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    return Randomat:CanEventRun("screenwriting101") and Randomat:CanEventRun("lostweekender")
end

Randomat:register(EVENT)