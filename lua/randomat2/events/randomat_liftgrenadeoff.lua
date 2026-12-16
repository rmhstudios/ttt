local EVENT = {}

CreateConVar(
    "randomat_liftgrenadeoff_liftspeed",
    "1000",
    FCVAR_NONE,
    "Lift Grenade ascent speed during this event",
    251,
    5000
)

EVENT.Title = "Lift (Grenade) Off!"
EVENT.Description = "Lift Grenades launch players much faster than normal"
EVENT.id = "liftgrenadeoff"
EVENT.Categories = {"fun", "smallimpact"}

local originalLiftSpeed = nil

function EVENT:Begin()
    local liftConVar = GetConVar("ttt_liftgrenade_liftspeed")

    if not liftConVar then return end

    originalLiftSpeed = liftConVar:GetFloat()
    liftConVar:SetFloat(GetConVar("randomat_liftgrenadeoff_liftspeed"):GetFloat())
end

function EVENT:End()
    local liftConVar = GetConVar("ttt_liftgrenade_liftspeed")

    if liftConVar and originalLiftSpeed ~= nil then
        liftConVar:SetFloat(originalLiftSpeed)
    end

    originalLiftSpeed = nil
end

-- RMH: the lift speed convar is archived; put it back if the server shuts down or changes map mid-event
hook.Add("ShutDown", "RMH_LiftGrenadeOffRestore", function()
    local liftConVar = GetConVar("ttt_liftgrenade_liftspeed")
    if liftConVar and originalLiftSpeed ~= nil then
        liftConVar:SetFloat(originalLiftSpeed)
    end
end)

function EVENT:Condition()
    return ConVarExists("ttt_liftgrenade_liftspeed")
end

function EVENT:GetConVars()
    local sliders = {}
    local convar = GetConVar("randomat_liftgrenadeoff_liftspeed")

    if convar then
        table.insert(sliders, {
            cmd = "liftspeed",
            dsc = convar:GetHelpText(),
            min = convar:GetMin(),
            max = convar:GetMax(),
            dcm = 0
        })
    end

    return sliders
end

Randomat:register(EVENT)
