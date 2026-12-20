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
-- RMH: the pick is by kind first, with the split ttt_random_weapon uses on unclaimed maps (44% heavy, 28% grenade,
-- 28% pistol), then a random gun of that kind. The old pick was uniform over the whole list, so a big gun pack in
-- the pool (the ~70 M9K floor guns) all but stopped grenades and pistols from spawning.
local poolGroup, poolCache

local function SortByKind(list)
	local pool = {all = {}, heavy = {}, nade = {}, pistol = {}}
	for _, w in ipairs(list) do
		local cls = WEPS.GetClass(w)
		local stored = cls and weapons.GetStored(cls)
		if stored then
			table.insert(pool.all, stored)
			-- anything that isn't a pistol or grenade goes with the heavies, so no gun an admin put in the pool is
			-- left out (ttt_random_weapon skips other kinds)
			local kind = stored.Kind
			if kind == WEAPON_NADE then
				table.insert(pool.nade, stored)
			elseif kind == WEAPON_PISTOL then
				table.insert(pool.pistol, stored)
			else
				table.insert(pool.heavy, stored)
			end
		end
	end
	return pool
end

local defaultPool
local function GetWeaponPool()
	local group = TOT_GetClaimingGroup and TOT_GetClaimingGroup()
	if group and group.weapons and #group.weapons > 0 then
		if poolGroup ~= group then
			local list = {}
			for _, cls in ipairs(group.weapons) do
				local wep = weapons.GetStored(cls)
				if wep then table.insert(list, wep) end
			end
			poolGroup, poolCache = group, SortByKind(list)
		end
		if #poolCache.all > 0 then return poolCache end
	end

	defaultPool = defaultPool or SortByKind(ents.TTT.GetSpawnableSWEPs())
	return defaultPool
end

local function PickWeapon(pool)
	local r = math.random()
	local tbl = (r < 0.44 and pool.heavy) or (r < 0.72 and pool.nade) or pool.pistol
	if #tbl == 0 then
		tbl = (#pool.heavy > 0 and pool.heavy) or (#pool.pistol > 0 and pool.pistol) or (#pool.nade > 0 and pool.nade) or pool.all
	end
	return tbl[math.random(#tbl)]
end

function ENT:Initialize()
	local pool = GetWeaponPool()
	local w = #pool.all > 0 and PickWeapon(pool)
	local ent = w and ents.Create(WEPS.GetClass(w))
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
