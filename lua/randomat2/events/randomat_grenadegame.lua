local EVENT = {}

EVENT.Title = "Grenade Game"
EVENT.Description = "Gives players random grenades that would normally be found throughout the map"
EVENT.id = "grenadegame"
EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"item", "largeimpact"}

CreateConVar("randomat_grenadegame_timer", 4, {FCVAR_ARCHIVE,FCVAR_NOTIFY}, "Time between weapon changes", 0.5, 10)

function EVENT:Begin()

    local weps = {}
	
	--remove all map weapons
    for _, ent in ents.Iterator() do
        if ent.Base == "weapon_tttbase" and ent.AutoSpawnable then
            ent:Remove()
        end
		local entity_class = ent:GetClass()
		if (string.StartsWith(entity_class, "item_ammo")) or (string.StartsWith(entity_class, "item_box")) then
            ent:Remove()
        end
    end
	
	--remove all player weapons
	for _, v in player.Iterator() do
		for _, wep in ipairs(v:GetWeapons()) do
					if wep.Kind == WEAPON_HEAVY or wep.Kind == WEAPON_PISTOL then
						v:StripWeapon(wep.ClassName)
						v:SetFOV(0, 0.2)
					end
		end
    end        

	--make a list of nades
		
	for _, wep in ipairs(weapons.GetList()) do
		local weaponclass = WEPS.GetClass(wep)
        local weaponinfo = weapons.GetStored(weaponclass)
        if wep.AutoSpawnable and (wep.Kind == WEAPON_NADE) then
			print("nade slot found")
			if weaponinfo and weaponinfo.Base == "weapon_tttbasegrenade" then
				print("it's ttt_basegrenade too")
				table.insert(weps, wep)
			end
        end
    end
	
	
--old version that worked but spawned non-grenades that happen to use the grenade slot:
    -- for _, wep in ipairs(weapons.GetList()) do
        -- if wep.AutoSpawnable and (wep.Kind == WEAPON_NADE) then
            -- table.insert(weps, wep)
        -- end
    -- end
	
    timer.Create("RdmtNewGrenade", GetConVar("randomat_grenadegame_timer"):GetInt(), 0, function()
	--strip any guns acquired surreptiously
	for _, v in player.Iterator() do
		for _, wep in ipairs(v:GetWeapons()) do
            if wep.Kind == WEAPON_HEAVY or wep.Kind == WEAPON_PISTOL then
                v:StripWeapon(wep.ClassName)
				v:SetFOV(0, 0.2)
            end		
		end	
	end
	--give a new undroppable grenade
        for _, v in player.Iterator() do
            local wepGiven = weps[math.random(#weps)]
            v:Give(wepGiven.ClassName)
			self:HandleWeaponAddAndSelect(v, function(active_class, active_kind)
				local newnade = v:Give(wepGiven.ClassName)
				newnade.AllowDrop = false
			end)
        end
    end)
end

function EVENT:End()
    timer.Remove("RdmtNewGrenade")
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"timer"}) do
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