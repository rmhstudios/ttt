local EVENT = {}
EVENT.Title = "[SCENE MISSING]"
EVENT.Description = " "
EVENT.ExtDescription = "Cuts to black for a few seconds, then everyone has been teleported to a different random location"
EVENT.id = "scenemissing"

EVENT.Categories = {"smallimpact"}

EVENT.SingleUse = false

function EVENT:Begin()
    local allspawnsofmap = {}

    table.Add(allspawnsofmap, ents.FindByClass("info_player_start"))
    table.Add(allspawnsofmap, ents.FindByClass("info_player_deathmatch"))
    table.Add(allspawnsofmap, ents.FindByClass("info_player_combine"))
    table.Add(allspawnsofmap, ents.FindByClass("info_player_rebel"))

    -- CS Maps
    table.Add(allspawnsofmap, ents.FindByClass("info_player_counterterrorist"))
    table.Add(allspawnsofmap, ents.FindByClass("info_player_terrorist"))

    -- DOD Maps
    table.Add(allspawnsofmap, ents.FindByClass("info_player_axis"))
    table.Add(allspawnsofmap, ents.FindByClass("info_player_allies"))

    -- (Old) GMod Maps
    table.Add(allspawnsofmap, ents.FindByClass("gmod_player_start"))

    for _, c in pairs(player.GetAll()) do
        if c:Alive() and c:IsInWorld() then
            c:ScreenFade(SCREENFADE.OUT, Color(0, 0, 0), 0.1, 4)
            timer.Simple(3, function() 
                print("Number of spawns found: " .. #allspawnsofmap)
                if #allspawnsofmap > 0 then
                    local selectedspawn = allspawnsofmap[math.random(1, #allspawnsofmap)]
                    local warplocation = selectedspawn:GetPos()
                    c:SetPos(warplocation)
                    table.RemoveByValue(allspawnsofmap, selectedspawn)
                    print("Removed a spawn from the list")
                end 
            end)
        end
    end

    -- Empty the table after all players have been teleported
    timer.Simple(4, function()
        table.Empty(allspawnsofmap)
    end)

    local weird_messages = {
        "Well... back to it.", "Do you often have blackouts?", "That was weird.", "I haven't got a clue how we got here.",
        -- Add more messages as needed...
    }
    
    local random_message = weird_messages[math.random(1, #weird_messages)]
    timer.Simple(4.1, function()
        PrintMessage(HUD_PRINTTALK, random_message)
    end)
end

Randomat:register(EVENT)