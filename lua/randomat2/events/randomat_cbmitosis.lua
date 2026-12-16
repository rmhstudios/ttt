local EVENT = {}
EVENT.Title = "Combo: Mitosis"
EVENT.Description = "So That’s What That Feels Like & Bomberman"
EVENT.id = "cbmitosis"
EVENT.Categories = {"eventtrigger", "modelchange", "fun", "largeimpact"}


function EVENT:Begin()

		local target_event = "sothatswhatthatfeelslike"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "bomberman"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    return Randomat:CanEventRun("sothatswhatthatfeelslike") and Randomat:CanEventRun("bomberman")
end

Randomat:register(EVENT)