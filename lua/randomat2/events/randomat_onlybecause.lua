local EVENT = {}

CreateConVar("randomat_onlybecause_blocklist", "", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The comma-separated list of weapon IDs to not give out") -- blocklist of banned items

EVENT.Title = "Only Because You've Been Good..."
EVENT.Description = "Everyone with perfect karma receives a random item!"
EVENT.id = "onlybecause"

EVENT.Categories = {"stats", "item", "eventtrigger", "smallimpact"}

function EVENT:Begin()
  
  
	    -- RMH: was an accidental global, and GiveWep read an undefined "blocklist" instead
	    self.onlybecauseblocklist = {}
	    local onlybecauseblocklist = self.onlybecauseblocklist
    for blocked_id in string.gmatch(GetConVar("randomat_onlybecause_blocklist"):GetString(), "([^,]+)") do --collect blocklist
        table.insert(onlybecauseblocklist, blocked_id:Trim())
    end
  
  
  
    local effectdata = EffectData()
    local BadkarmaPlayers = {}
	local GoodkarmaPlayers = {}
	local damagefactor = 0.5

    for i, ply in ipairs(self:GetAlivePlayers()) do
		damagefactor = ply:GetDamageFactor()
        if damagefactor <= 0.99 then
            table.insert(BadkarmaPlayers, ply)  --table of bad karma players
            timer.Simple(5, function()
                ply:PrintMessage(HUD_PRINTCENTER, "Your karma is not perfect. No item for you.")
			end)
		elseif damagefactor > 0.99 then
			table.insert(GoodkarmaPlayers, ply) -- table of good karma players
			timer.Simple(5, function()
                ply:PrintMessage(HUD_PRINTCENTER, "You've been really good! You get an item!")
			end)
        end
    end

    if table.IsEmpty(GoodkarmaPlayers) then --if no players are recorded as having good karma, the bees randomat is triggered
		if Randomat:CanEventRun("sothatswhatthatfeelslike") then
			timer.Simple(5, function()
				self:SmallNotify("NOBODY has perfect karma? Here's your just desserts!")
				timer.Simple(5, function()
					if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
					Randomat:TriggerEvent("bees")
				end)
			end)
		else
			timer.Simple(5, function()
				self:SmallNotify("NOBODY has perfect karma? I'm very disappointed in you.")
			end)
		end
    else
            
        -- give good karma players their goodies
        
			-- for _, ply in pairs(GoodkarmaPlayers) do
                -- if ply:Alive() and not ply:IsSpec() then
					        -- ply.pocketweptries = 0 ----------check this part where it calls the function to give the item; detecting karma already works
							-- self:GiveWep(ply)
                -- end
            -- end
			
            for _, ply in pairs(GoodkarmaPlayers) do
                if ply:Alive() and not ply:IsSpec() then
							timer.Simple(5, function()
								ply.pocketweptries = 0 ----------check this part where it calls the function to give the item; detecting karma already works
								self:GiveWep(ply)
							end)
                end
            end

    end
end

function EVENT:GiveWep(ply)
    Randomat:GiveRandomShopItem(ply, Randomat:GetShopRoles(), self.onlybecauseblocklist, false,
        -- gettrackingvar
        function()
            return ply.pocketweptries
        end,
        -- settrackingvar
        function(value)
            ply.pocketweptries = value
        end,
        -- onitemgiven
        function(isequip, id)
            Randomat:CallShopHooks(isequip, id, ply)
        end)
end

function EVENT:Condition()
    return GetConVar("ttt_karma"):GetBool() --can only trigger if the server is running the karma system
end

function EVENT:GetConVars()
    local sliders = {}

    for _, v in pairs({"timer"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    return sliders
end

Randomat:register(EVENT)