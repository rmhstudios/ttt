local EVENT = {}
EVENT.Title = "Vanishing Act"
EVENT.Description = "Players drop a smoke bomb when they die"
EVENT.id = "vanishingact"

EVENT.Categories = {"biased_traitor", "biased", "entityspawn", "deathtrigger", "moderateimpact"}


function EVENT:Begin()
    self:AddHook("PostPlayerDeath", function(ply)
        if not IsPlayer(ply) then return end
        local pos = ply:GetPos()
            local smokegren = ents.Create("tot_smokenade")
            if not IsValid(smokegren) then return end -- RMH: entity class missing
            smokegren:SetPos(pos + Vector(math.random(-100, 100), math.random(-100, 100), 0))
            smokegren:Spawn()
    end)
end

function EVENT:End()
    timer.Remove("smokegrenadetimer")
end



Randomat:register(EVENT)