ENT.Type 			= "anim"
ENT.PrintName		= ""
ENT.Author			= ""
ENT.Contact			= ""
ENT.Purpose			= ""
ENT.Instructions		= ""
ENT.Spawnable			= false
ENT.AdminOnly = true 
ENT.DoNotDuplicate = true 
ENT.DisableDuplicator = true

if SERVER then

AddCSLuaFile("shared.lua")

/*---------------------------------------------------------
   Name: ENT:Initialize()
---------------------------------------------------------*/
function ENT:Initialize()
	
	self:SetModel("models/props_junk/harpoon002a.mdl")
	self:PhysicsInit(SOLID_VPHYSICS)
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
	self.Entity:SetSolid(SOLID_VPHYSICS)
	local phys = self.Entity:GetPhysicsObject()
	--self.NextThink = CurTime() +  1

	if (phys:IsValid()) then
		phys:Wake()
		phys:SetMass(10)
	end
	
	self.InFlight = true

	util.PrecacheSound("physics/metal/metal_grenade_impact_hard3.wav")
	util.PrecacheSound("physics/metal/metal_grenade_impact_hard2.wav")
	util.PrecacheSound("physics/metal/metal_grenade_impact_hard1.wav")
	util.PrecacheSound("physics/flesh/flesh_impact_bullet1.wav")
	util.PrecacheSound("physics/flesh/flesh_impact_bullet2.wav")
	util.PrecacheSound("physics/flesh/flesh_impact_bullet3.wav")

	self.Hit = { 
	Sound("physics/metal/metal_grenade_impact_hard1.wav"),
	Sound("physics/metal/metal_grenade_impact_hard2.wav"),
	Sound("physics/metal/metal_grenade_impact_hard3.wav")};

	self.FleshHit = { 
	Sound("physics/flesh/flesh_impact_bullet1.wav"),
	Sound("physics/flesh/flesh_impact_bullet2.wav"),
	Sound("physics/flesh/flesh_impact_bullet3.wav")}

	self:GetPhysicsObject():SetMass(2)	

	self.Entity:SetUseType(SIMPLE_USE)
	self.CanTool = false
end

/*---------------------------------------------------------
   Name: ENT:Think()
---------------------------------------------------------*/
function ENT:Think()
	
	if not IsValid(self) then return end
	if not IsValid(self.Entity) then return end
	
	self.lifetime = self.lifetime or CurTime() + 20

	if CurTime() > self.lifetime then
		self:Remove()
	end
	
	if self.InFlight and self.Entity:GetAngles().pitch <= 55 then
		self.Entity:GetPhysicsObject():AddAngleVelocity(Vector(0, 10, 0))
	end
	
end

/*---------------------------------------------------------
   Name: ENT:Disable()
---------------------------------------------------------*/
function ENT:Disable()

	self.PhysicsCollide = function() end
	self.lifetime = CurTime() + 30
	self.InFlight = false
	-- RMH: changing collision rules inside a PhysicsCollide callback can crash the server; defer one tick.
	timer.Simple(0, function()
		if IsValid(self) then self:SetCollisionGroup(COLLISION_GROUP_WEAPON) end
	end)
end

/*---------------------------------------------------------
   Name: ENT:PhysicsCollided()
---------------------------------------------------------*/
function ENT:PhysicsCollide(data, phys)
	
	local damager
	if  IsValid(self.Owner) then
		damager = self.Owner
		else
		damager = self.Entity
		return
	end
	
	local pain = (data.Speed/4) -- RMH: was a global
	
	if (gmod.GetGamemode().Name == "Murderthon 9000") or GetConVar("DebugM9K"):GetBool() then
		pain = 900
	end
	
	local Ent = data.HitEntity
	if !(Ent:IsValid() or Ent:IsWorld()) then return end

	if Ent:IsWorld() and self.InFlight then
	
			if data.Speed > 500 then
				self:EmitSound(Sound("weapons/blades/impact.mp3"))
				-- RMH: deferred out of the physics callback (SetPos/EnableMotion inside it is unsafe)
				local stickpos = data.HitPos - data.HitNormal * 10
				timer.Simple(0, function()
					if not IsValid(self) then return end
					self:SetPos(stickpos)
					local ph = self:GetPhysicsObject()
					if IsValid(ph) then ph:EnableMotion(false) end
				end)
			else
				self:EmitSound(self.Hit[math.random(1, #self.Hit)])
			end

			self:Disable()
			
	elseif Ent.Health then
		if not(Ent:IsPlayer() or Ent:IsNPC() or Ent:GetClass() == "prop_ragdoll") then 
			util.Decal("ManhackCut", data.HitPos + data.HitNormal, data.HitPos - data.HitNormal)
			self:EmitSound(self.Hit[math.random(1, #self.Hit)])
			self:Disable()
		end

		if (Ent:IsPlayer() or Ent:IsNPC() or Ent:GetClass() == "prop_ragdoll") then 
			local effectdata = EffectData()
			effectdata:SetStart(data.HitPos)
			effectdata:SetOrigin(data.HitPos)
			effectdata:SetScale(1)
			util.Effect("BloodImpact", effectdata)

			self:EmitSound(self.FleshHit[math.random(1,#self.FleshHit)])
			self:Disable()
			-- RMH: deferred out of the physics callback. Damage that kills a player makes TTT build the corpse here
			-- (ents.Create + collision changes), and the engine warned "Changing collision rules within a callback
			-- is likely to cause crashes!" 57 times in a fuzz run.
			local vel = data.OurOldVelocity / 4
			timer.Simple(0, function()
				if IsValid(phys) then phys:SetVelocity(vel) end
				if IsValid(Ent) and IsValid(self) then Ent:TakeDamage(pain, IsValid(damager) and damager or self, self) end
			end)
			
		end
	end

	-- RMH: was the undefined global 'NUL' (nil). SetOwner changes collision rules: not inside the callback.
	timer.Simple(0, function() if IsValid(self) then self:SetOwner(NULL) end end)
end

/*---------------------------------------------------------
   Name: ENT:Use()
---------------------------------------------------------*/
function ENT:Use(activator, caller) 
	
	if ((gmod.GetGamemode().Name) == "Murderthon 9000") or (GetConVar("DebugM9K"):GetBool()) then
		if (activator:IsPlayer()) then
			if activator:GetWeapon("m9k_harpoon") == NULL 
			&& activator:GetWeapon("m9k_machete") == NULL then
				activator:Give("m9k_harpoon")
				self.Entity:Remove()
			else return 
			end
		end
	elseif (activator:IsPlayer()) then
		-- RMH: "m9k_harpoon" does not exist in this pack (TTT class is ttt_m9k_harpoon), so pressing E just
		-- deleted the harpoon and spammed "unknown entity type". In TTT the harpoon is a single-use traitor
		-- weapon, so the stuck harpoon is simply left in place (no free re-use / no ammo refill).
		if engine.ActiveGamemode() ~= "terrortown" then
			if activator:GetWeapon("m9k_harpoon") == NULL then
				activator:Give("m9k_harpoon")
				self.Entity:Remove()
			else
				activator:GiveAmmo(1, "Harpoon")
				self.Entity:Remove()
			end
		end
	end
end

end

if CLIENT then

function ENT:Draw()

	self.Entity:DrawModel()
end

end