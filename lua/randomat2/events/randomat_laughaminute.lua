local EVENT = {}

CreateConVar("randomat_laughaminute_timer", 60, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "How often (in seconds) a random event will be triggered.", 30, 90)
CreateConVar("randomat_laughaminute_triggerbyotherrandom", 1, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Allow being triggered by other events like Random xN.")

EVENT.Title = "Laugh-a-Minute"
EVENT.Description = "Triggers a 'Fun' type Randomat on an interval"
EVENT.id = "laughaminute"
EVENT.Categories = {"eventtrigger", "moderateimpact"}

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
		local evt = PickCategorisedEvent({"fun", "smallimpact"})
        if evt then Randomat:TriggerEvent(evt.Id, self.owner) end
	end)	
    timer.Create("RandomatLaughaminuteTimer", GetConVar("randomat_laughaminute_timer"):GetInt() , 0, function()
        if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
        local evt = PickCategorisedEvent({"fun"})
        if evt then Randomat:TriggerEvent(evt.Id, self.owner) end
    end)
end

function EVENT:End()
    timer.Remove("RandomatLaughaminuteTimer")
end

function EVENT:Condition()
    -- Don't allow this event to be triggered by other Random-inducing events like Randomn xN
    if not GetConVar("randomat_laughaminute_triggerbyotherrandom"):GetBool() and Randomat:IsEventActive("randomxn") then return false end
    return true
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"timer"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    local checks = {}
    for _, v in ipairs({"triggerbyotherrandom"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end

    return sliders, checks
end

Randomat:register(EVENT)