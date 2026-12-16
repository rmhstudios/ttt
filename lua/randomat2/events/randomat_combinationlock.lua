local EVENT = {}

EVENT.Title = "Combination Lock"
EVENT.Description = "Gives every player THE SAME random pistol and main weapon that they cannot drop"
EVENT.id = "combinationlock"
EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"item", "largeimpact"}
EVENT.SingleUse = false

function EVENT:Begin()


	
    local tbl1 = {}
    local tbl2 = {}
---select two new random ewapons
    for _, wep in RandomPairs(weapons.GetList()) do
        if wep.AutoSpawnable and wep.Kind == WEAPON_HEAVY then
            table.insert(tbl1, wep)
        end

        if wep.AutoSpawnable and wep.Kind == WEAPON_PISTOL then
            table.insert(tbl2, wep)
        end
    end
	
	local rdmwep1 = table.Random(tbl1)
    local rdmwep2 = table.Random(tbl2)

	
	-- strip current weapons --------------------------------------------
    for _, ply in ipairs(self:GetAlivePlayers()) do
        self:HandleWeaponAddAndSelect(ply, function(active_class, active_kind)
            for _, wep in ipairs(ply:GetWeapons()) do
                if wep.Kind == WEAPON_HEAVY or wep.Kind == WEAPON_PISTOL then
                    ply:StripWeapon(wep:GetClass())
                end
            end

            -- Reset FOV to unscope weapons if they were possibly scoped in
            if active_kind == WEAPON_HEAVY or active_kind == WEAPON_PISTOL then
                ply:SetFOV(0, 0.2)
            end
        end)
    end
	
	-- Remove all old weapons from the map --------------------------------
    for _, ent in pairs(ents.GetAll()) do
        if (ent.Kind == WEAPON_HEAVY) and ent.AutoSpawnable then
            ent:Remove()
        end
		if (ent.Kind == WEAPON_PISTOL) and ent.AutoSpawnable then
            ent:Remove()
        end
    end
	
	
	------give new guns
    for _, ply in ipairs(self:GetAlivePlayers()) do
        self:HandleWeaponAddAndSelect(ply, function(active_class, active_kind)

            local wep1 = ply:Give(rdmwep1.ClassName)
            local wep2 = ply:Give(rdmwep2.ClassName)

            wep1.AllowDrop = false
            wep2.AllowDrop = false

        end)
    end	
	
	
	----------spawn more ammo for the two selected guns
	
	local wep1class = WEPS.GetClass(rdmwep1)
	local wep2class = WEPS.GetClass(rdmwep2)
	local wep1ammoent = weapons.GetStored(wep1class).AmmoEnt
	local wep2ammoent = weapons.GetStored(wep2class).AmmoEnt
	
	for _, ply in ipairs(self:GetAlivePlayers()) do
        if ply:Alive() and not ply:IsSpec() then
            if (CLIENT) then return end

            for _ = 1, 12 do
                local ent = ents.Create(wep1ammoent)
                if not IsValid(ent) then return end
                ent:SetPos(ply:GetPos())
                ent:Spawn()
				ent:Spawn()
				local sc = 5
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				ent:Spawn()
                local sc = 150
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				local sc = 250
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()

                local phys = ent:GetPhysicsObject()
                if not IsValid(phys) then ent:Remove() return end
            end
        end
    end
	
	
	for _, ply in ipairs(self:GetAlivePlayers()) do
        if ply:Alive() and not ply:IsSpec() then
            if (CLIENT) then return end

            for _ = 1, 6 do
                local ent = ents.Create(wep2ammoent)
                if not IsValid(ent) then return end
				ent:SetPos(ply:GetPos())
                ent:Spawn()
				ent:Spawn()
				local sc = 5
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				ent:Spawn()
                local sc = 75
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				local sc = 275
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()

                local phys = ent:GetPhysicsObject()
                if not IsValid(phys) then ent:Remove() return end
            end
        end
    end	
	
	 self:AddHook("PlayerSpawn", function(ply) ---give guns to newly spawned players
        timer.Simple(1, function()
            self:HandleWeaponAddAndSelect(ply, function(active_class, active_kind)
				local wep1 = ply:Give(rdmwep1.ClassName)
				local wep2 = ply:Give(rdmwep2.ClassName)
				wep1.AllowDrop = false
				wep2.AllowDrop = false
			end)
			for _ = 1, 12 do
                local ent = ents.Create(wep1ammoent)
                if not IsValid(ent) then return end
                ent:SetPos(ply:GetPos())
                ent:Spawn()
				ent:Spawn()
				local sc = 5
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				ent:Spawn()
                local sc = 150
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()
				local sc = 250
                ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
                ent:Spawn()

                local phys = ent:GetPhysicsObject()
                if not IsValid(phys) then ent:Remove() return end
            end
        end)
    end)
	
	
	
end

Randomat:register(EVENT)