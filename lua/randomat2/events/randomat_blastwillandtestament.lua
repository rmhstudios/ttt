local EVENT = {}

EVENT.Title = "Blast Will and Testament"
EVENT.Description = "Players drop live grenades if they were carrying one when they died"
EVENT.id = "blastwillandtestament"
EVENT.Categories = {"deathtrigger", "item", "smallimpact"}

function EVENT:Begin()
    hook.Add("DoPlayerDeath", "TTT_BlastWillAndTestament", function(victim)
        if not IsValid(victim) then
            return
        end
        for _, weapon in pairs(victim:GetWeapons()) do --search the dead player's loadout
            local weaponclass = WEPS.GetClass(weapon)
            local weaponinfo = weapons.GetStored(weaponclass)
            if weaponinfo and weaponinfo.Base == "weapon_tttbasegrenade" then --find weapons that use the ttt grenade base
                -- Get the live grenade projectile name from the weapon's class
                -- RMH: the stored SWEP table has no base-class methods; ask the weapon entity
                local grenade_projectile_name = weapon.GetGrenadeName and weapon:GetGrenadeName()
                if not isstring(grenade_projectile_name) then continue end
                -- Spawn live grenade projectile
                local grenade_projectile = ents.Create(grenade_projectile_name)
				
                if IsValid(grenade_projectile) then
					weapon:Remove()
                    local spawn_pos = victim:GetPos() + Vector(0, 0, 5) -- Offset position 5 units higher
                    grenade_projectile:SetPos(spawn_pos)
                    grenade_projectile:SetAngles(victim:GetAngles())
                    grenade_projectile:SetOwner(victim)
					grenade_projectile:SetThrower(victim)
					grenade_projectile:SetCollisionGroup(15)
                    grenade_projectile:Spawn()
					grenade_projectile:PhysWake()
					
					local fusetime = weapon.detonate_timer or weaponinfo.detonate_timer
					if not fusetime then
						fusetime = 5
					end
					grenade_projectile:SetDetonateExact(CurTime() + fusetime)
                end
            end
        end
    end)
end

function EVENT:End()
    hook.Remove("DoPlayerDeath", "TTT_BlastWillAndTestament" )
end

Randomat:register(EVENT)