AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
	self:SetModel("models/weapons/W_missile_launch.mdl")
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetColor(Color(255, 255, 0, 0))
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetGravity(0.2)
	self:SetSolid(SOLID_VPHYSICS)
	self:DrawShadow(false)
	self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

	util.SpriteTrail(self.Entity, 0, Color(215, 255, 0, 255), false, 25, 1, 0.3, 45, "trails/plasma.vmt")

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then phys:Wake() end

	self.Sprayed = false
	self.Created = CurTime()
end

function ENT:Think()
	if not self.Sprayed then return end

	for _, v in ipairs(ents.FindInSphere(self:GetPos(), 135)) do
		if IsValid(v) and (v:IsPlayer() or v:IsNPC()) and v:Alive() then
			local dmg = DamageInfo()
			dmg:SetAttacker(self:GetOwner())
			dmg:SetInflictor(self)
			dmg:SetDamage(2)
			v:TakeDamageInfo(dmg)
		end
	end
end

function ENT:Explode()
	if self.Sprayed then return end
	self.Sprayed = true

	ParticleEffect("spit_blast_acid", self:GetPos(), Angle(0, 0, 0), nil)
	self:EmitSound("alien/acid_hit.wav", 100, 100) -- RMH: "ns_sounds/bilebombfire.wav" isn't shipped

	timer.Simple(3, function()
		if IsValid(self) then self:Remove() end
	end)
end

function ENT:PhysicsCollide(data, physobj)
	-- RMH: SetMoveType/SetSolid change collision rules, which inside a physics callback can crash the server;
	-- done on the next tick instead, once (it ran on every collision)
	if self.Sprayed or self.RMH_Collided then return end
	self.RMH_Collided = true
	timer.Simple(0, function()
		if not IsValid(self) then return end
		self:Explode()
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_NONE)
	end)
end
