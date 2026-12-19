local EVENT = {}

EVENT.Title = "Can't stop, won't stop."
EVENT.Description = "Causes every player to constantly move forward"
EVENT.id = "cantstop"
EVENT.Categories = {"moderateimpact"}

CreateConVar("randomat_cantstop_disableback", 1, FCVAR_NONE, "Whether the \"s\" key is disabled")

function EVENT:Begin()
    local plys = {}
    for k, v in player.Iterator() do
        plys[k] = v
    end

    -- RMH (performance): each ConCommand is a net message to that player; it was sent every tick (66 a second per
    -- player). Ten times a second keeps everyone moving just the same.
    local cvDisableBack = GetConVar("randomat_cantstop_disableback")
    local nextSend = 0
    self:AddHook("Think", function()
        local now = CurTime()
        if now < nextSend then return end
        nextSend = now + 0.1
        local backwards = Randomat:IsEventActive("opposite")
        for _, v in pairs(plys) do
            if v:Alive() and not v:IsSpec() then
                if backwards then
                    v:ConCommand("+back")
                else
                    v:ConCommand("+forward")
                end
                if cvDisableBack:GetBool() then
                    if backwards then
                        v:ConCommand("-forward")
                    else
                        v:ConCommand("-back")
                    end
                end
            end
        end
    end)
    self:AddHook("PostPlayerDeath", function(v)
        v:ConCommand("-forward")
        v:ConCommand("-back")
    end)
end

function EVENT:End()
    for _, v in player.Iterator() do
        v:ConCommand("-forward")
        v:ConCommand("-back")
    end
end

function EVENT:GetConVars()
    local checks = {}
    for _, v in ipairs({"disableback"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end
    return {}, checks
end

Randomat:register(EVENT)
