local EVENT = {}
EVENT.Title = "Combo: Magic Wand"
EVENT.Description = "Pat Down & Stealth Build"
EVENT.id = "cbmagicwand"
EVENT.Categories = {"eventtrigger", "biased_innocent", "biased", "fun", "largeimpact"}


function EVENT:Begin()

		local target_event = "patdown"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "stealthbuild"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    return Randomat:CanEventRun("patdown") and Randomat:CanEventRun("stealthbuild")
end

Randomat:register(EVENT)