local EVENT = {}

util.AddNetworkString("PaletteSwapRandomatHideNames")
util.AddNetworkString("PaletteSwapRandomatEnd")
EVENT.Title = "Palette Swap"
EVENT.Description = "Players are only distinguishable by colour"
EVENT.id = "paletteswap"
EVENT.Categories = {"modelchange", "largeimpact", "biased_traitor", "biased"}


function EVENT:Begin()

		local potentialModels = {"models/player/kleiner.mdl", "models/player/odessa.mdl", "models/player/mossman.mdl", "models/player/Group02/male_04.mdl", "models/player/eli.mdl", "models/player/breen.mdl", "models/player/Group01/female_04.mdl", "models/player/Group01/male_06.mdl", "models/player/Group01/female_01.mdl", "models/player/alyx.mdl", "models/player/gman_high.mdl", "models/player/mossman_arctic.mdl", "models/player/magnusson.mdl"}
		local chosenModel = potentialModels[math.random(1, #potentialModels)]

        -- Gives everyone a random colour
        local playerColoursSet = {}

        local red = { --1
			model = chosenModel,
            playerColor = Color(255, 0, 0):ToVector(),
			colourname = "red"
        }
        table.insert(playerColoursSet, red)
		
		local green = { --2
            model = chosenModel,
            playerColor = Color(0, 255, 0):ToVector(),
			colourname = "green"
        }
        table.insert(playerColoursSet, green)
		
		local pink = { --3
			model = chosenModel,
            playerColor = Color(255, 94, 177):ToVector(),
			colourname = "pink"
        }
        table.insert(playerColoursSet, pink)
		
		local yellow = { --4
			model = chosenModel,
            playerColor = Color( 255, 255, 0):ToVector(),
			colourname = "yellow"
        }
        table.insert(playerColoursSet, yellow)
		
		local blue = { --5	
            model = chosenModel,
            playerColor = Color( 0, 120, 255):ToVector(),
			colourname = "blue"
        }
        table.insert(playerColoursSet, blue)
		
		local cyan = { --6
			model = chosenModel,
            playerColor = Color( 0, 255, 238):ToVector(),
			colourname = "cyan"
        }
        table.insert(playerColoursSet, cyan)
		
		local orange = { --7
			model = chosenModel,
            playerColor = Color( 255, 127, 0 ):ToVector(),
			colourname = "orange"
        }
        table.insert(playerColoursSet, orange)
		
		local violet = { --8
			model = chosenModel,
            playerColor = Color( 148, 0, 211 ):ToVector(),
			colourname = "violet"
        }
        table.insert(playerColoursSet, violet)
		
		local peach = { --9
			model = chosenModel,
            playerColor = Color( 255, 204, 153 ):ToVector(),
			colourname = "peach"
        }
        table.insert(playerColoursSet, peach)
		
		local chartreuse = { --10
			model = chosenModel,
            playerColor = Color( 195, 255, 0 ):ToVector(),
			colourname = "chartreuse"
        }
        table.insert(playerColoursSet, chartreuse)
		
		local brown = { --11
			model = chosenModel,
            playerColor = Color( 153, 51, 0 ):ToVector(),
			colourname = "brown"
        }
        table.insert(playerColoursSet, brown)
		
		local olive = { --12
			model = chosenModel,
            playerColor = Color( 186, 184, 108 ):ToVector(),
			colourname = "olive"
        }
        table.insert(playerColoursSet, olive)
		
		local beige = { --13
			model = chosenModel,
            playerColor = Color( 172, 134, 53):ToVector(),
			colourname = "beige"
        }
        table.insert(playerColoursSet, beige)
		
		local lavender = { --14
			model = chosenModel,
            playerColor = Color( 153, 153, 255):ToVector(),
			colourname = "lavender"
        }
        table.insert(playerColoursSet, lavender)
		
		local maroon = { --15
			model = chosenModel,
            playerColor = Color(140, 17, 42):ToVector(),
			colourname = "maroon"
        }
        table.insert(playerColoursSet, crimson)
		
		local navy = { --16
			model = chosenModel,
            playerColor = Color( 0, 0, 255 ):ToVector(),
			colourname = "navy"
        }
        table.insert(playerColoursSet, navy)
		
		local teal = { --16
			model = chosenModel,
            playerColor = Color( 22, 94, 94 ):ToVector(),
			colourname = "teal"
        }
        table.insert(playerColoursSet, teal)
		
		local white = { --17
			model = chosenModel,
            playerColor = Color( 255, 255, 255 ):ToVector(),
			colourname = "white"
        }
        table.insert(playerColoursSet, white)
		
		local indigo = { --18
			model = chosenModel,
            playerColor = Color( 63, 26, 89  ):ToVector(),
			colourname = "indigo"
        }
        table.insert(playerColoursSet, indigo)
		
		local aquamarine = { --19
			model = chosenModel,
            playerColor = Color( 204, 255, 255  ):ToVector(),
			colourname = "aquamarine"
        }
        table.insert(playerColoursSet, aquamarine)
		
		local black = { --20
			model = chosenModel,
            playerColor = Color( 0, 0, 0 ):ToVector(),
			colourname = "black"
        }
        table.insert(playerColoursSet, black)

		
       -- Randomly assign unique playermodels to everyone
        local remainingColours = {}
        local chosenPlayermodels = {}
        table.Add(remainingColours, playerColoursSet)

        for _, ply in ipairs(self:GetAlivePlayers()) do
            -- But if all playermodels have been used, reset the pool of playermodels
            if table.IsEmpty(remainingColours) then
                table.Add(remainingColours, playerColoursSet)
            end

            local modelData = table.Random(remainingColours)
            Randomat:ForceSetPlayermodel(ply, modelData)
            -- Remove the selected model from the pool
            table.RemoveByValue(remainingColours, modelData)
            -- Keep track of who got what model so it can be set when they respawn
            chosenPlayermodels[ply] = modelData
        end

        -- Sets someone's playermodel again when respawning,
        -- if they weren't in the round when the event triggered, set their chosen model to a random one
        self:AddHook("PlayerSpawn", function(ply)
            if not chosenPlayermodels[ply] then
                chosenPlayermodels[ply] = table.Random(playerColoursSet)
            end

            timer.Simple(1, function()
                Randomat:ForceSetPlayermodel(ply, chosenPlayermodels[ply])
            end)
        end)
		
		timer.Simple(2, function()
		PrintMessage( HUD_PRINTTALK, "This must really suck for colourblind players.")
		end)
		net.Start("PaletteSwapRandomatHideNames") --hide names when you mouse over players
        net.Broadcast()
end   

function EVENT:End()
    Randomat:ForceResetAllPlayermodels()
    net.Start("PaletteSwapRandomatEnd")
    net.Broadcast()

end

Randomat:register(EVENT)