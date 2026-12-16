local EVENT = {}

EVENT.Title = "Blind Carbon Copy"
EVENT.Description = "Whenever anyone buys something from a shop, a random undisclosed player gets one too"
EVENT.id = "blindcarboncopy"
EVENT.Categories = {"item", "biased_innocent", "biased", "smallimpact"}

local function shuffle(tbl)
  for i = #tbl, 2, -1 do
    local j = math.random(i)
    tbl[i], tbl[j] = tbl[j], tbl[i]
  end
  return tbl
end


function EVENT:Begin()
    self:AddHook("TTTOrderedEquipment", function(ply, item, is_item, fromrdmt)
        if fromrdmt then return end

        -- Try to find this item by its ID
        if is_item and GetEquipmentItemById then
            local item_info = GetEquipmentItemById(item)
            -- If we found it and it's marked as "From Randoman" then this is a Randoman buying an event
            -- We can't "give" an event to other players, so just don't try
            if item_info and item_info.randomanItem then
                return
            end
        end

		
		local alivePlys = self:GetAlivePlayers(true)
		alivePlys = shuffle(alivePlys)
		local givenonealready = false
		
        for i, p in ipairs(alivePlys) do
            if p ~= ply  and not givenonealready then
                if is_item then
                    p:GiveEquipmentItem(tonumber(item))
					-- print("gave item to")
					-- print(p)
                else
                    local wep = p:Give(item) -- RMH: item is a class name; WasBought lives on the weapon
					-- print("gave item to")
					-- print(p)
                    if IsValid(wep) and wep.WasBought then
                        wep:WasBought(p)
                    end
                end
				givenonealready = true
                Randomat:CallShopHooks(is_item, item, p)
            end
        end
    end)


end

function EVENT:Condition()
    return not Randomat:IsEventActive("communist")
end



Randomat:register(EVENT)