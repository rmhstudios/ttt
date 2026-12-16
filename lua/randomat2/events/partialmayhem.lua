local EVENT = {}

EVENT.Title = "Partial Mayhem"
EVENT.Description = "Causes players to explode when killed by teammates"
EVENT.id = "partialmayhem"
EVENT.Categories = {"deathtrigger", "biased_traitor", "biased", "moderateimpact"}

function EVENT:Begin()
    self:AddHook("PlayerDeath", function(tgt, src, ply)
        if not IsPlayer(ply) or not tgt:IsSameTeam(ply) then return end

        timer.Create("RdmtPartialMayhemDelay" .. tgt:Nick(), 0.1, 1, function()
            if not IsValid(tgt) then return end -- RMH
            local explode = ents.Create("env_explosion")
            explode:SetPos(tgt:GetPos())
            explode:SetOwner(ply)
            explode:Spawn()
            explode:SetKeyValue("iMagnitude", "150")
            explode:Fire("Explode", 0,0)
            explode:EmitSound("ambient/explosions/explode_4.wav", 140, 100) -- RMH: was level 400 / pitch 400 (map-wide, squeaky)
            timer.Remove("RdmtPartialMayhemDelay" .. tgt:Nick())
        end)
    end)
end

function EVENT:End()
    for _, p in player.Iterator() do
        timer.Remove("RdmtPartialMayhemDelay" .. p:Nick())
    end
end

function EVENT:Condition()
    -- Required for IsSameTeam function (RMH: provided by rmh_cr_compat.lua outside CR)
    local plymeta = FindMetaTable("Player")
    if not plymeta.IsSameTeam then return false, "IsSameTeam is not available" end

    -- 'Contagious Morality' + this event causes rocket propelled corpses because
    -- the player that is killed keeps exploding as they change role over and over
    -- RMH: these checks were inverted (the event could only run while the conflicting events were active)
    if Randomat:IsEventActive("contagiousmorality") then
        return false, "Conflicting event found: contagiousmorality"
    elseif Randomat:IsEventActive("mayhem") then
        return false, "Conflicting event found: mayhem"
    end
    return true
end

Randomat:register(EVENT)