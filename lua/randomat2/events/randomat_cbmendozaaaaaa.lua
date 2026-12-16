local EVENT = {}
EVENT.Title = "Combo: Mendozaaaaaa"
EVENT.Description = "One Day From Retirement & Period of Mourning"
EVENT.id = "cbMendozaaaaaa"
EVENT.Categories = {"eventtrigger", "biased_innocent", "biased", "rolechange", "largeimpact"}


function EVENT:Begin()

		local target_event = "onedayfromretirement"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "periodofmourning"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    return Randomat:CanEventRun("onedayfromretirement") and Randomat:CanEventRun("periodofmourning") -- RMH: checked the wrong event (bulletproofface)
end

Randomat:register(EVENT)