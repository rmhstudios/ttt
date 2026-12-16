local EVENT = {}
EVENT.Title = "Triple Threat"
EVENT.Description = "Activates THREE other Randomats..."
EVENT.id = "triplerandomat"
EVENT.Categories = {"eventtrigger", "largeimpact"}
EVENT.SingleUse = false

-- local function PickRandomatwOwner
	-- Randomat:TriggerEvent(target_event, self.owner)
-- end

-- local function PickRandomatEvent
	-- Randomat:TriggerRandomEvent(self.owner)
-- end

function EVENT:Begin(target_event)
    if target_event then
	
		timer.Simple(5, function()
		Randomat:TriggerEvent(target_event, self.owner)
		end)
		timer.Simple(10, function()
		Randomat:TriggerEvent(target_event, self.owner)
		end)
		timer.Simple(15, function()
		Randomat:TriggerEvent(target_event, self.owner)
		end)
		
    else
	
		timer.Simple(5, function()
		Randomat:TriggerRandomEvent(self.owner)
		end)
		timer.Simple(10, function()
		Randomat:TriggerRandomEvent(self.owner)
		end)
		timer.Simple(15, function()
		Randomat:TriggerRandomEvent(self.owner)
		end)
		
    end
end

Randomat:register(EVENT)