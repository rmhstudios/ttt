local EVENT = {}
EVENT.Title = "Combo: Life Alert"
EVENT.Description = "No One Can Die From My Sight & Dead Men Tell ALL Tales & Patient Confidentiality"
EVENT.id = "cblifealert"
EVENT.Categories = {"eventtrigger", "fun", "deathtrigger", "biased_innocent", "biased", "item", "largeimpact"}


function EVENT:Begin()

		local target_event = "corpsehighlight"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "deadchat"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "patientconfidentiality"
		timer.Simple(16, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
end

function EVENT:Condition()
    return Randomat:CanEventRun("corpsehighlight") and Randomat:CanEventRun("deadchat") and Randomat:CanEventRun("patientconfidentiality")
end

Randomat:register(EVENT)