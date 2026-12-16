-- Town of Terror - dummy ent that spawns a random TTT ammo item and removes itself

ENT.Type = "point"
ENT.Base = "base_point"

-- picks from the map's group's curated ammo list if it's in one, else falls back to the default full pool
local function GetAmmoPool()
	local group = TOT_GetClaimingGroup and TOT_GetClaimingGroup()
	if group and group.ammo and #group.ammo > 0 then
		return group.ammo
	end

	return ents.TTT.GetSpawnableAmmo()
end

function ENT:Initialize()
	local ammos = GetAmmoPool()

	if ammos then
		local cls = ammos[math.random(#ammos)]
		local ent = ents.Create(cls)
		if IsValid(ent) then
			ent:SetPos(self:GetPos())
			ent:SetAngles(self:GetAngles())
			ent:Spawn()
			ent:PhysWake()
		end

		self:Remove()
	end
end
