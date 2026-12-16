local EVENT = {}

EVENT.Title = "Hotfix"
EVENT.Description = "The Glitch receives a random Traitor item to assist their cover"
EVENT.id = "hotfix"
EVENT.Categories = {"item", "biased_innocent", "biased", "smallimpact"}
EVENT.StartSecret = true

function EVENT:Begin()
   

    for _, v in ipairs(self:GetAlivePlayers(true)) do
        if v:GetRole() == ROLE_GLITCH then
            timer.Create("RdmtHotfixNotify", 3, 1, function()
                v:PrintMessage(HUD_PRINTTALK, "Attention, Glitch:  You have received a random Traitor shop item to help you blend in.")
                v:PrintMessage(HUD_PRINTCENTER, "Attention, Glitch:  You have received a random Traitor shop item to help you blend in.")
            end)
			timer.Simple(5, function()
								v.pocketweptries = 0 ----------check this part where it calls the function to give the item; detecting karma already works
								self:GiveWep(v)
							end)
        end
    end
end

function EVENT:GiveWep(v)
    Randomat:GiveRandomShopItem(v, {ROLE_TRAITOR}, nil, false, -- RMH: "blocklist" was an undefined global
        -- gettrackingvar
        function()
            return v.pocketweptries
        end,
        -- settrackingvar
        function(value)
            v.pocketweptries = value
        end,
        -- onitemgiven
        function(isequip, id)
            Randomat:CallShopHooks(isequip, id, v)
        end)
end

function EVENT:End()
    timer.Remove("RdmtHotfixNotify")
end

function EVENT:Condition()

    local has_glitch = false
    
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_GLITCH then
            has_glitch = true
        end
    end

    -- Only run this event if we have at least one Glitch
    return has_glitch
	
	
end

Randomat:register(EVENT)