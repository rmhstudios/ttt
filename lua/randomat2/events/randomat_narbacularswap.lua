local EVENT = {}

EVENT.Title = "Narbacular Swap"
EVENT.Description = "When you kill a player you trade locations with them"
EVENT.id = "narbacularswap"
EVENT.Categories = {"deathtrigger", "biased_innocent", "biased", "smallimpact"}

local function GetEntityToMove(ply)
    local entity = ply
    if not ply:Alive() or ply:IsSpec() then
        local plyCorpse = ply.server_ragdoll or ply:GetRagdollEntity()
        if IsValid(plyCorpse) then
            entity = plyCorpse
        end
    end
    return entity
end

local function MoveEntity(entity, pos, ang)
    pos = pos + Vector(0, 0, 3)
    if entity:IsPlayer() then
        entity:SetPos(pos)
        entity:SetEyeAngles(ang)
    else
        local objToMove = entity:GetPhysicsObject()
        if IsValid(objToMove) then
            objToMove:EnableMotion(false)
            objToMove:SetPos(pos)
            objToMove:SetAngles(ang)
            objToMove:SetVelocity(Vector(0, 0, 0)) 
            objToMove:SetInertia(Vector(0, 0, 0)) 
            timer.Simple(0.5, function() 
                objToMove:EnableMotion(true)
            end)
        end
    end
end

function EVENT:Begin()
    self:AddHook("PlayerDeath", function(victim, entity, killer)
        if not IsValid(victim) or not IsPlayer(killer) then return end

        local victimEnt = GetEntityToMove(victim)
        local killerEnt = GetEntityToMove(killer)
        if (not killerEnt) and (not victimEnt) then return end

        local victimPos = victimEnt:GetPos()
        local killerPos = killerEnt:GetPos()
        local victimAng = victim:EyeAngles()
        local killerAng = killer:EyeAngles()

        MoveEntity(killerEnt, victimPos, victimAng)
        MoveEntity(victimEnt, killerPos, killerAng)
    end)
end

Randomat:register(EVENT)
