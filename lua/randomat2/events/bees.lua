local EVENT = {}

CreateConVar("randomat_bees_count", 4, FCVAR_NONE, "The number of bees spawned per player", 1, 10)

EVENT.Title = "NOT THE BEES!"
EVENT.Description = "Spawns hostile bees randomly around players"
EVENT.id = "bees"
EVENT.Categories = {"entityspawn", "moderateimpact"}

function EVENT:Begin(color, count)
    if not count then
        count = GetConVar("randomat_bees_count"):GetInt()
    end

    local x = 0
    local plys = {}
    for _, v in ipairs(self:GetAlivePlayers()) do
        x = x+1
        table.insert(plys, v)
    end

    timer.Create("randomatbees", 0.1, count*x, function()
        -- RMH: the old "while dead, pick again" loop froze the server once every listed player was dead
        local alive = {}
        for _, p in ipairs(plys) do
            if IsValid(p) and p:Alive() and not p:IsSpec() then table.insert(alive, p) end
        end
        if #alive == 0 then return end
        Randomat:SpawnBee(alive[math.random(#alive)], color)
    end)
end

function EVENT:End()
    timer.Remove("randomatbees")
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"count"}) do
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
    return sliders
end

Randomat:register(EVENT)