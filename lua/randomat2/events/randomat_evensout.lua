local EVENT = {}
EVENT.Title = "Evens Out"
EVENT.Description = "Triggers one Innocent-biased Randomat and one Traitor-biased Randomat"
EVENT.id = "evensout"
EVENT.Categories = {"eventtrigger", "largeimpact"}
EVENT.SingleUse = false

local function IsEventNotSecret(event)
    return not event.StartSecret
end

local function PickCategorisedEvent(categories)
    -- Find all events with the target categories and shuffle them
    local events = Randomat:GetEventsByCategories(categories)
    table.Shuffle(events)

    -- Pick the first event that is not secret, can run, and is not already running
    for _, event in ipairs(events) do
        if IsEventNotSecret(event) and Randomat:CanEventRun(event) and not Randomat:IsEventActive(event.Id) then -- RMH: takes an id, not the event table
            return event
        end
    end

    -- If none were found, just pick a random non-secret one
    -- RMH: GetRandomEvent errors when nothing can run; return nil instead
    local ok, evt = pcall(Randomat.GetRandomEvent, Randomat, true, IsEventNotSecret)
    return ok and evt or nil
end

function EVENT:Begin()
    timer.Simple(5, function()
        if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
        local evt = PickCategorisedEvent({"biased_innocent"})
        if evt then Randomat:TriggerEvent(evt.Id, self.owner) end
    end)

    timer.Simple(10, function()
        if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
        local evt = PickCategorisedEvent({"biased_traitor"})
        if evt then Randomat:TriggerEvent(evt.Id, self.owner) end
    end)
end

Randomat:register(EVENT)