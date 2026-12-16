AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
	util.PrecacheSound("weapons/ar2/npc_ar2_altfire.wav")
	util.PrecacheSound("weapons/ar2/ar2_altfire.wav")
	util.PrecacheSound("weapons/grenade/tick1.wav")

	self:SetModel("models/weapons/w_eq_flashbang_thrown.mdl")
	self:SetMaterial("smokenade/smokenade")
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)

	local phys = self:GetPhysicsObject()
	if not IsValid(phys) then return end
	phys:Wake()

	local function Smoke()
		if not IsValid(self) then return end

		self:EmitSound("weapons/ar2/npc_ar2_altfire.wav", 72, 100)
		self:EmitSound("weapons/ar2/ar2_altfire.wav", 72, 100)

		local shake = ents.Create("env_physexplosion")
		shake:SetKeyValue("radius", 512)
		shake:SetKeyValue("magnitude", 64)
		shake:SetKeyValue("spawnflags", "3")
		shake:SetOwner(self:GetThrower())
		shake:SetPos(self:GetPos())
		shake:Fire("Explode", "", 0)
		shake:Fire("kill", "", 2)

		local fear = ents.Create("ai_sound")
		fear:SetKeyValue("soundtype", 8)
		fear:SetKeyValue("volume", 312)
		fear:SetKeyValue("duration", 5)
		fear:SetOwner(self:GetThrower())
		fear:SetPos(self:GetPos())
		fear:Fire("EmitAISound", "", 0.82)
		fear:Fire("kill", "", 6)

		local smoke_pos = self:GetPos()

		-- three smoke puffs, matching the original's layered effect
		for i = 1, 3 do
			local sfx = EffectData()
			sfx:SetOrigin(smoke_pos)
			util.Effect("effect_smokenade_smoke", sfx)
		end

		util.ScreenShake(smoke_pos, 32, 210, 1, 1024)

		self:Remove()
	end

	local function Tick()
		if IsValid(self) then
			self:EmitSound("weapons/grenade/tick1.wav", 62, 100)
		end
	end

	timer.Simple(1.42, Tick)
	timer.Simple(1.72, Smoke)
end

function ENT:PhysicsCollide(data, physobj)
	if data.Speed > 132 and data.DeltaTime > 0.21 then
		local new_velocity = physobj:GetVelocity():GetNormal()
		local last_speed = math.max(new_velocity:Length(), math.max(data.OurOldVelocity:Length(), data.Speed))
		physobj:SetVelocity(new_velocity * last_speed * 0.62)

		self:EmitSound("physics/metal/weapon_impact_soft" .. math.random(1, 2) .. ".wav", 52, 100)
	end
end
