local EVENT = {}

CreateConVar("randomat_varietyshow_timer", 30, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "How often (in seconds) a random event will be triggered.", 15, 90)

EVENT.Title = "Variety Show"
EVENT.Description = "Triggers a new Randomat on an interval while ceasing all previous ones"
EVENT.id = "varietyshow"
EVENT.Categories = {"eventtrigger", "moderateimpact"}

local function IsEventNotSecret(event)
    return not event.StartSecret
end


local function GetEventsWithoutCategory(category, active)
    if not category or #category == 0 then return {} end
    local tbl
    if not active then
        tbl = Randomat.Events
    else
        tbl = Randomat.ActiveEvents
    end

    local events = {}
    local lower_cat = category:lower()
    for _, e in ipairs(tbl) do--changed from pairs to ipairs
        if type(e.Categories) == "table" and not table.HasValue(e.Categories, lower_cat) then
            table.insert(events, e)
        end
    end
    return events
end


local function PickUnCategorisedEvent(category)
    -- Find all events without the specific category and shuffle them
    local events = GetEventsWithoutCategory(category)
    table.Shuffle(events)

    -- Pick the first event that is not secret, can run, and is not already running
    for _, event in ipairs(events) do
        if IsEventNotSecret(event) and Randomat:CanEventRun(event) and not Randomat:IsEventActive(event) then
            return event
        end
    end

    -- If none were found, just pick a random non-secret one
    return Randomat:GetRandomEvent(true, IsEventNotSecret)
end

-- function Randomat:EndActiveEvents()
    -- if Randomat.ActiveEvents ~= {} then
        -- for _, evt in pairs(Randomat.ActiveEvents) do
            -- EndEvent(evt)
        -- end

        -- Randomat.ActiveEvents = {}
    -- end
-- end

local function EndEvent(evt)
    evt:CleanUpHooks()

    local function End()
        evt:End()
    end
    local function Catch(err)
        ErrorNoHalt("WARNING: Randomat event '" .. evt.Id .. "' caused an error when it was being Ended. Please report to the addon developer with the following error:\n", err, "\n")
    end
    xpcall(End, Catch)

    net.Start("RdmtEventEnd")
    net.WriteString(evt.Id)
    net.Broadcast()
end

-- RMH: ended events through Randomat:EndActiveEvent so they also leave Randomat.ActiveEvents (the local copy
-- left them in the list, so the next cycle called End on them again); timers check the round is still running
-- and that an event was actually found.
local function NextShow(owner)
	if GetRoundState() ~= ROUND_ACTIVE then return end
	local ids = {}
	for _, evt in pairs(Randomat.ActiveEvents) do
		if istable(evt) and evt.Id and evt.Id ~= "varietyshow" then ids[#ids + 1] = evt.Id end
	end
	for _, id in ipairs(ids) do Randomat:EndActiveEvent(id, true) end
	local chosenevent = PickUnCategorisedEvent("eventtrigger")
	if chosenevent and chosenevent.Id then
		Randomat:TriggerEvent(chosenevent.Id, IsValid(owner) and owner or nil)
	end
end

function EVENT:Begin()
	--triggers one randomat as soon as the Variety Show text disappears
	timer.Create("RandomatVarietyshowFirst", 5, 1, function() NextShow(self.owner) end)
	--for the rest of the round, we trigger a new randomat on the convar-defined interval
	timer.Create("RandomatVarietyshowTimer", GetConVar("randomat_varietyshow_timer"):GetInt(), 0, function()
		if GetRoundState() ~= ROUND_ACTIVE then return end
		PrintMessage(HUD_PRINTTALK, "Previous event ceased - time for the next one!")
		NextShow(self.owner)
	end)
end

function EVENT:End()
    timer.Remove("RandomatVarietyshowFirst")
    timer.Remove("RandomatVarietyshowTimer")
end

function EVENT:Condition()
    -- Don't allow this event to be triggered by other Random-inducing events like Randomn xN
    if Randomat:IsEventActive("randomxn") then return false end
	if Randomat:IsEventActive("intensifies") then return false end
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

    return sliders, checks
end

Randomat:register(EVENT)