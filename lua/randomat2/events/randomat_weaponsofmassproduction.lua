local EVENT = {}

EVENT.Title = "Weapons of Mass Production"
EVENT.Description = "All shop items have unlimited stock"
EVENT.id = "weaponsofmassproduction"
EVENT.Categories = {"item", "biased_traitor", "biased", "smallimpact"}

function EVENT:Begin()
    -- Wait a second before implementing this
    timer.Simple(1, function()
        self:AddHook("Think", function()
            for _, v in player.Iterator() do
                v:ResetBought()
            end
        end)
    end)
end

Randomat:register(EVENT)