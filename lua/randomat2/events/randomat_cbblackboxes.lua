local EVENT = {}
EVENT.Title = "Combo: Black Boxes"
EVENT.Description = "Dispatch and Rigor Mortis"
EVENT.id = "cbblackboxes"
EVENT.Categories = {"eventtrigger", "deathtrigger", "biased_innocent", "biased", "rolechange", "item", "largeimpact"}


function EVENT:Begin()

		local target_event = "dispatch"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "rigormortis"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    return Randomat:CanEventRun("dispatch") and Randomat:CanEventRun("rigormortis")
end

Randomat:register(EVENT)