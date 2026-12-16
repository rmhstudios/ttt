local EVENT = {}
EVENT.Title = "Combo: Fast Cache"
EVENT.Description = "It’s hunting season! & Random Drops"
EVENT.id = "cbfastcache"
EVENT.Categories = {"eventtrigger", "entityspawn", "rolechange", "fun", "largeimpact"}
EVENT.MinPlayers = 3


function EVENT:Begin()

		local target_event = "huntingseason"
		timer.Simple(5, function()
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "randomdrops"
		timer.Simple(10.5, function()
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    if ROLE_LOOTGOBLIN == -1 or not GetConVar("ttt_lootgoblin_enabled"):GetBool() then
        return false
    end

    return Randomat:CanEventRun("huntingseason")
end

Randomat:register(EVENT)