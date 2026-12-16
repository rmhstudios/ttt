local EVENT = {}
EVENT.Title = "Pat Down"
EVENT.Description = "Hitting someone with the crowbar causes them to drop all of their weapons"
EVENT.id = "patdown"

EVENT.Categories = {"biased_innocent", "biased", "moderateimpact"}

EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE

function EVENT:Begin()

	self:AddHook("EntityTakeDamage", function(target, dmginfo)
		if target:IsPlayer() and target:Alive() then
			local attacker = dmginfo:GetAttacker()
			if attacker:IsPlayer() then
				local attackersweapon = attacker:GetActiveWeapon():GetClass()
				if attackersweapon == "weapon_zm_improvised" then
					for k, v in pairs( target:GetWeapons() ) do 
						if not WEPS.GetClass(v) == "weapon_ttt_unarmed" then
							if not (v.Kind == WEAPON_ROLE or v.Kind == WEAPON_CARRY) then
								target:DropWeapon( v )
								if target:HasWeapon("weapon_ttt_unarmed") then
									target:SelectWeapon("weapon_ttt_unarmed")
								end
							end
						end
					end
				end
			end
		end
    end)
end


Randomat:register(EVENT)