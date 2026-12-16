local EVENT = {}

EVENT.Title = "Random Drops"
EVENT.Description = "The Loot Goblin leaves random item crates in their wake"
EVENT.id = "randomdrops"
EVENT.Categories = {"entityspawn", "largeimpact"}

CreateConVar("randomat_randomdrops_upper", 15, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The upper limit for the random drop timer", 5, 35)
CreateConVar("randomat_randomdrops_lower", 8, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The lower limit for the random drop timer", 2, 30)

function EVENT:Begin()
    local lower = GetConVar("randomat_randomdrops_lower"):GetInt()
    local upper = GetConVar("randomat_randomdrops_upper"):GetInt()
    if lower > upper then
        upper = lower + 1
    end

	
    timer.Create("RdmtRandomdropsMain", math.random(lower, upper), 0, function()
        for _, ply in ipairs(self:GetAlivePlayers(true)) do
				if ply:GetRole() == ROLE_LOOTGOBLIN  and ply:GetNWBool("LootGoblinActive") then ---make it check if said loot goblin has already activated too!!!
					local pos = ply:GetPos()
					local ang = ply:GetAngles()
					local new_pos = pos - (ang:Forward() * 40)
					local ent = ents.Create("ttt_randomat_randomdropsbox")
					ent:SetPos(new_pos)
					ent:Spawn()
					--maybe play a sound each time this happens as well?
				end
        end
        timer.Adjust("RdmtRandomdropsMain", math.random(lower, upper))
    end)
end

function EVENT:End()
    timer.Remove("RdmtRandomdropsMain")
end

function EVENT:Condition()
    -- Don't allow this if Loot Goblin role is disabled
    if not Randomat:CanRoleSpawn(ROLE_LOOTGOBLIN) then -- RMH: the convar does not exist when the role is missing
        return false
    end

	---AND
    local has_lootgoblin = false
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_LOOTGOBLIN then
            has_lootgoblin = true
        end
    end

    -- Only run this event if we have a living loot goblin in the round already
    return has_lootgoblin
end


function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"upper", "lower"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
            })
        end
    end

    return sliders
end

Randomat:register(EVENT)