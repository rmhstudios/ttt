local EVENT = {}
EVENT.Title = "Combo: Fast Cache"
EVENT.Description = "It’s hunting season! & Random Drops"
EVENT.id = "cbfastcache"
EVENT.Categories = {"eventtrigger", "entityspawn", "rolechange", "fun", "largeimpact"}
EVENT.MinPlayers = 3


function EVENT:Begin()

		local target_event = "huntingseason"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
		local target_event = "randomdrops"
		timer.Simple(10.5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:TriggerEvent(target_event, self.owner)
		end)
		
end

function EVENT:Condition()
    if not Randomat:CanRoleSpawn(ROLE_LOOTGOBLIN) then -- RMH: the convar does not exist when the role is missing
        return false
    end

    return Randomat:CanEventRun("huntingseason")
end

Randomat:register(EVENT)