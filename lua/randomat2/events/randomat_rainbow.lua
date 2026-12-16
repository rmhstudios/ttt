local EVENT = {}

EVENT.Title = "Rainbow"
EVENT.Description = "Ooh, pretty colours!"
EVENT.id = "rainbow"
EVENT.Categories = {"fun", "smallimpact"}


function EVENT:Begin()

	local violet = Color( 148, 0, 211 )
	local indigo = Color( 75, 0, 130 )
	local lightblue = Color( 0, 120, 255 ) 
	local deepblue = Color( 0, 0, 255 ) 
	local cyan = Color( 0, 255, 238 ) 
	local green = Color( 0, 255, 0 ) 
	local yellow = Color( 255, 255, 0 )
	local pink = Color( 255, 0, 255 ) 
	local orange = Color( 255, 127, 0 ) 
	local red = Color( 255, 0, 0 ) 
	local crimson = Color( 255, 0, 50	) 
	local chartreuse = Color( 195, 255, 0	) 


	local colours = {violet, indigo, lightblue, deepblue, cyan, green, yellow, pink, orange, red, crimson, chartreuse}

    local all_entities = ents.GetAll()
    for _, e in ipairs(all_entities) do
        local entity_class = e:GetClass()
        if (string.StartsWith(entity_class, "prop_") or string.StartsWith(entity_class, "npc_") or string.StartsWith(entity_class, "weapon_") or string.StartsWith(entity_class, "item_") or string.StartsWith(entity_class, "light_") or string.StartsWith(entity_class, "point_spotlig") or string.StartsWith(entity_class, "func_") or string.StartsWith(entity_class, "env_") or string.StartsWith(entity_class, "ttt_")) and not IsValid(e:GetParent()) then
            local randomColour = colours[math.random(1, #colours)] ---------  func_ is new; see if it works
			e:SetColor(randomColour)
        end
    end
   
   for _, ply in ipairs(self:GetAlivePlayers()) do
		local randomColour = colours[math.random(1, #colours)]
		ply:SetColor(randomColour)
		ply.RMHRdmtRainbow = true
		-- local randomColour = colours[math.random(1, #colours)] 
		-- ply:SetWeaponColor(randomColour) --this spits out errors, god knows why
   end
end   

-- RMH: player colours used to persist into the next round
function EVENT:End()
    for _, ply in player.Iterator() do
        if ply.RMHRdmtRainbow then
            ply:SetColor(COLOR_WHITE)
            ply.RMHRdmtRainbow = nil
        end
    end
end

Randomat:register(EVENT)