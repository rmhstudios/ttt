-- Town of Terror - dummy ent that spawns a random TTT weapon and removes itself

ENT.Type = "point"
ENT.Base = "base_point"

ENT.AutoAmmo = 0

function ENT:KeyValue(key, value)
	if key == "auto_ammo" then
		self.AutoAmmo = tonumber(value)
	end
end

-- falls back to the default full pool if there's no group or its list is empty
-- RMH (performance): every tot_random_weapon on the map rebuilt this pool when it spawned; the group's list is
-- fixed for the map, so the pool is built once per group table.
local poolGroup, poolCache
local function GetWeaponPool()
	local group = TOT_GetClaimingGroup and TOT_GetClaimingGroup()
	if group and group.weapons and #group.weapons > 0 then
		if poolGroup ~= group then
			poolGroup, poolCache = group, {}
			for _, cls in ipairs(group.weapons) do
				local wep = weapons.GetStored(cls)
				if wep then table.insert(poolCache, wep) end
			end
		end
		if #poolCache > 0 then return poolCache end
	end

	return ents.TTT.GetSpawnableSWEPs()
end

function ENT:Initialize()
	local weps = GetWeaponPool()
	if weps then
		local w = weps[math.random(#weps)]
		local ent = ents.Create(WEPS.GetClass(w))
		if IsValid(ent) then
			local pos = self:GetPos()
			ent:SetPos(pos)
			ent:SetAngles(self:GetAngles())
			ent:Spawn()
			ent:PhysWake()

			if ent.AmmoEnt and self.AutoAmmo > 0 then
				for i = 1, self.AutoAmmo do
					local ammo = ents.Create(ent.AmmoEnt)
					if IsValid(ammo) then
						pos.z = pos.z + 3
						ammo:SetPos(pos)
						ammo:SetAngles(VectorRand():Angle())
						ammo:Spawn()
						ammo:PhysWake()
					end
				end
			end
		end

		self:Remove()
	end
end
