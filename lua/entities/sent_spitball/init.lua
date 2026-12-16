AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
	self:SetModel("models/weapons/W_missile_launch.mdl")
	self:SetMoveType(MOVETYPE_FLY)
	self:SetSolid(SOLID_BBOX)
	self:SetCollisionBounds(Vector(-2, -2, -2), Vector(2, 2, 2))
	self:SetColor(Color(0, 255, 0, 0))
	self:DrawShadow(false)
	self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

	util.SpriteTrail(self.Entity, 0, Color(0, 255, 0, 255), false, 8, 1, 0.15, 25, "trails/plasma.vmt")

	self.Created = CurTime()
	self.FlyVelocity = Vector(0, 0, 0)
	self.HasHit = false
end

function ENT:Think()
	if not self.HasHit and self.FlyVelocity then
		local newpos = self:GetPos() + self.FlyVelocity * FrameTime()
		self:SetPos(newpos)

		local tr = util.TraceLine({start = self:GetPos(), endpos = newpos, filter = {self, self:GetOwner()}})
		if tr.Hit then
			self:OnHit(tr)
		end
	end

	if CurTime() - self.Created > 5 then
		self:Remove()
	end

	self:NextThink(CurTime())
	return true
end

function ENT:OnHit(tr)
	if self.HasHit then return end
	self.HasHit = true

	if IsValid(tr.Entity) then
		local dmg = DamageInfo()
		dmg:SetAttacker(self:GetOwner())
		dmg:SetInflictor(self)
		dmg:SetDamagePosition(tr.HitPos or self:GetPos())
		dmg:SetDamageForce(self.FlyVelocity * 100)

		if tr.Entity:IsPlayer() or tr.Entity:IsNPC() then
			dmg:SetDamage(25)
			dmg:SetDamageType(DMG_BULLET) -- so Infected headshot resistance still applies
		else
			dmg:SetDamage(50)
			dmg:SetDamageType(DMG_DISSOLVE)
		end

		tr.Entity:TakeDamageInfo(dmg)
	end

	local splash = EffectData()
	splash:SetOrigin(tr.HitPos or self:GetPos())
	splash:SetNormal(tr.HitNormal or Vector(0, 0, 1))
	splash:SetScale(3)
	util.Effect("WaterSplash", splash)

	for i = 1, 8 do
		local burst = EffectData()
		burst:SetOrigin(tr.HitPos or self:GetPos())
		burst:SetStart((tr.HitPos or self:GetPos()) + VectorRand() * 20)
		burst:SetScale(2)
		util.Effect("GlassImpact", burst)
	end

	self:EmitSound("player/pl_pain" .. math.random(5, 7) .. ".wav", 70, 80)

	timer.Simple(0.05, function()
		if IsValid(self) then self:Remove() end
	end)
end

function ENT:Touch(ent)
	if self.HasHit or ent == self:GetOwner() then return end

	self:OnHit({Entity = ent, Hit = true, HitPos = self:GetPos(), HitNormal = Vector(0, 0, 1)})
end
