local EVENT = {}
EVENT.Title = "Own Supply"
EVENT.Description = "You take no damage from your own explosives"
EVENT.id = "ownsupply"

EVENT.Categories = {"biased_traitor", "biased", "smallimpact"}



function EVENT:Begin()


    self:AddHook("EntityTakeDamage", function(target, dmginfo)
		local isexplosion = dmginfo:IsExplosionDamage()
		local selfdamage = false
		if target == dmginfo:GetAttacker() then
			selfdamage = true
		end
		
        if isexplosion and selfdamage then
			dmginfo:SetDamage(0)
        end
    end)
	
end



Randomat:register(EVENT)