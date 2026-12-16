AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
	self:SetModel(self.Model)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:Wake()
	end

	self.Hit = false
end

function ENT:PhysicsCollide(data, physobj)
	if self.Hit then return end
	self.Hit = true

	local hit_ent = data.HitEntity
	self:EmitSound("physics/metal/metal_solid_impact_bullet1.wav")

	local pos = self:GetPos()
	local ang = self:GetAngles()
	local thrower = self:GetThrower()

	timer.Simple(0, function()
		if not IsValid(self) then return end

		if IsValid(hit_ent) and hit_ent:IsPlayer() then
			hit_ent:TakeDamage(65, thrower, self) -- matches weapon_sk_knife's melee damage
		end

		local pickup = ents.Create("ttt_crowbar")
		if IsValid(pickup) then
			pickup:SetPos(pos)
			pickup:SetAngles(ang)
			pickup:Spawn()
		end

		self:Remove()
	end)
end

function ENT:Think() end
