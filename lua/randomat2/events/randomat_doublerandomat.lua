local EVENT = {}
EVENT.Title = "Prepare for trouble!  And make it double!"
EVENT.Description = "Activates TWO other Randomats..."
EVENT.id = "doublerandomat"
EVENT.Categories = {"eventtrigger", "largeimpact"}
EVENT.SingleUse = false


function EVENT:Begin(target_event)


    if target_event then
	
		timer.Simple(5, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerEvent(target_event, self.owner)
		end)
		timer.Simple(10, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerEvent(target_event, self.owner)
		end)
		
    else
        
		timer.Simple(5., function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerRandomEvent(self.owner)
		end)
		timer.Simple(10, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
		Randomat:TriggerRandomEvent(self.owner)
		end)
		
    end
end

Randomat:register(EVENT)