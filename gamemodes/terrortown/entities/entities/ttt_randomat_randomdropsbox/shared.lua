AddCSLuaFile()
ENT.Type = "anim"

function ENT:Initialize()

	local red = Color( 255, 0, 0 )
	local yellow = Color( 255, 255, 0 )
	local green = Color( 0, 255, 0 ) 
	local blue = Color( 0, 120, 255 ) 
	local pink = Color( 255, 0, 255 ) 
	local orange = Color( 255, 136, 0 ) 
	local purple = Color( 150, 0, 255 ) 
	local cyan = Color( 0, 255, 238 ) 

	local colours = {red, yellow, green, blue, pink, orange, purple, cyan}

    self:SetModel("models/items/item_item_crate.mdl")
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetModelScale(1)
    self:SetHealth(250)
	
	local randomColour = colours[math.random(1, #colours)]
	self:SetColor(randomColour)
	
    if SERVER then
        self:PrecacheGibs()
    end

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
    end

    if CLIENT then
        local GetPTranslation = LANG.GetParamTranslation
        LANG.AddToLanguage("english", "rdmt_carepackage_name", "Item Crate")
        LANG.AddToLanguage("english", "rdmt_carepackage_hint", "Press '{usekey}' to receive item")
        self.TargetIDHint = function()
            return {
                name = "rdmt_carepackage_name",
                hint = "rdmt_carepackage_hint",
                fmt  = function(ent, txt)
                    return GetPTranslation(txt, { usekey = Key("+use", "USE") } )
                end
            };
        end
    end
end

function ENT:OnRemove()
end

function ENT:Think()
end

function ENT:OnTakeDamage(dmgInfo)
    self:SetHealth(self:Health() - dmgInfo:GetDamage())
    if self:Health() <= 0 then
        self:GibBreakServer(Vector(1, 1, 1))
        self:Remove()
    end
    return true
end

function ENT:Use(activator, caller)
    -- RMH: only players can open it, and the retry counter is reset so a failed search (it stops after 500
    -- tries) doesn't make every later crate give this player nothing
    if not IsPlayer(activator) or not activator:Alive() or activator:IsSpec() then return end
    activator.packageweptries = 0

    local blocklist = {}
    for blocked_id in string.gmatch(GetConVar("randomat_package_blocklist"):GetString(), "([^,]+)") do
        table.insert(blocklist, blocked_id:Trim())
    end

	if activator:GetRole() == ROLE_LOOTGOBLIN then
        activator:PrintMessage(HUD_PRINTCENTER, "The Loot Goblin can't open their own crates.")
	
	else
		Randomat:GiveRandomShopItem(activator, Randomat:GetShopRoles(), blocklist, false,
			-- gettrackingvar
			function()
				return activator.packageweptries
			end,
			-- settrackingvar
			function(value)
				activator.packageweptries = value
			end,
			-- onitemgiven
			function(isequip, id)
				Randomat:CallShopHooks(isequip, id, activator)
				if SERVER then
					Randomat:LogEvent("[RANDOMAT] " .. activator:Nick() .. " picked up one of the Loot Goblin's crates")
				end
			end)
			
		self:Remove()
	end
end

function ENT:Break()

end