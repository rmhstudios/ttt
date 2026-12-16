local EVENT = {}

EVENT.Title = "Weapons of Mass Production"
EVENT.Description = "All shop items have unlimited stock"
EVENT.id = "weaponsofmassproduction"
EVENT.Categories = {"item", "biased_traitor", "biased", "smallimpact"}

function EVENT:Begin()
    -- Wait a second before implementing this
    -- RMH: was ResetBought() for every player on every server tick. Reset once, then after each purchase
    -- (after TTT_BoughtItem has been sent) and tell the client so its shop shows the item as buyable again.
    for _, v in player.Iterator() do
        v:ResetBought()
        v:SendBought()
    end
    self:AddHook("TTTOrderedEquipment", function(ply)
        timer.Simple(0.6, function()
            if not IsValid(ply) or not Randomat:IsEventActive("weaponsofmassproduction") then return end
            ply:ResetBought()
            ply:SendBought()
        end)
    end)
end

Randomat:register(EVENT)