local EVENT = {}
EVENT.Title = "Hopper Dropper"
EVENT.Description = "Players spawn a hopper mine trap on death"
EVENT.id = "hopperdropper"

EVENT.Categories = {"entityspawn", "biased", "biased_traitor", "deathtrigger", "smallimpact"}

function EVENT:Begin()
    -- Spawn hopper mine on player dying
    self:AddHook("PostPlayerDeath", function(ply)
        if not IsPlayer(ply) then return end
        local pos = ply:GetPos()
        -- spawn mine
		local hoppermine = ents.Create( "combine_mine" )
		hoppermine:SetPos(pos + Vector(0,0,-20))
		hoppermine:Spawn()


    end)

    -- Reduce damage inflicted by combine mine
    self:AddHook("ScalePlayerDamage", function(ply, hitgroup, dmg)
        local attacker = dmg:GetAttacker()
        if not IsValid(attacker) or attacker:GetClass() ~= "combine_mine" then return end
        dmg:ScaleDamage(0.75)
    end)
end


Randomat:register(EVENT)