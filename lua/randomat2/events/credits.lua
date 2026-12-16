local EVENT = {}

EVENT.Title = "Infinite Credits for Everyone!"
EVENT.ExtDescription = "Continuously sets each player to have 10 credits, allowing them to buy anything they can hold"
EVENT.id = "credits"
EVENT.Categories = {"moderateimpact"}

function EVENT:Begin()
    -- RMH: was a 0-second timer calling SetCredits (a networked value) for everyone every tick
    timer.Create("GiveCredsTimer", 0.5, 0, function()
        for _, ply in player.Iterator() do
            if ply:GetCredits() ~= 10 then
                ply:SetCredits(10)
            end
        end
    end)
end

function EVENT:End()
    timer.Remove("GiveCredsTimer")
end

Randomat:register(EVENT)