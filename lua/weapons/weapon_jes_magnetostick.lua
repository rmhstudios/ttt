-- Jester Magneto Stick - like weapon_zm_carry, but can also pin ragdolls to walls and throw small props

AddCSLuaFile()

SWEP.HoldType = "pistol"

if CLIENT then
	SWEP.PrintName = "Jester's Magneto Stick"
	SWEP.Slot = 4 -- same slot as the normal magneto stick
	SWEP.DrawCrosshair = false
	SWEP.ViewModelFlip = false
end

SWEP.Base = "weapon_tttbase"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.AutoSpawnable = false

-- RMH: hands-rigged c_stunstick (same draw/hit/miss activities) instead of v_stunbaton's baked HL2 hands
SWEP.ViewModel = Model("models/weapons/c_stunstick.mdl")
SWEP.UseHands = true
SWEP.WorldModel = Model("models/weapons/w_stunbaton.mdl")

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.1

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 0.1

SWEP.Kind = WEAPON_CARRY
SWEP.AllowDrop = false
SWEP.NoSights = true

SWEP.EntHolding = nil
SWEP.CarryHack = nil
SWEP.Constr = nil
SWEP.PrevOwner = nil

local MAX_PROP_MASS = 32 -- only small props (boxes, small items, not barrels)
local CARRY_WEIGHT_LIMIT = 45 -- standard ragdoll weight limit from weapon_zm_carry
local PIN_RAG_RANGE = 90

local function SetSubPhysMotionEnabled(ent, enable)
	if not IsValid(ent) then return end

	for i = 0, ent:GetPhysicsObjectCount() - 1 do
		local subphys = ent:GetPhysicsObjectNum(i)
		if IsValid(subphys) then
			subphys:EnableMotion(enable)
			if enable then subphys:Wake() end
		end
	end
end

local function KillVelocity(ent)
	ent:SetVelocity(vector_origin)
	SetSubPhysMotionEnabled(ent, false)
	timer.Simple(0, function() SetSubPhysMotionEnabled(ent, true) end)
end

local function PlayerStandsOn(ent)
	for _, ply in player.Iterator() do
		if ply:GetGroundEntity() == ent and ply:IsTerror() then return true end
	end
	return false
end

function SWEP:Reset(keep_velocity)
	if IsValid(self.CarryHack) then self.CarryHack:Remove() end
	if IsValid(self.Constr) then self.Constr:Remove() end

	if IsValid(self.EntHolding) then
		if not self.EntHolding:IsWeapon() then
			if not IsValid(self.PrevOwner) then
				self.EntHolding:SetOwner(nil)
			else
				self.EntHolding:SetOwner(self.PrevOwner)
			end
		end

		local phys = self.EntHolding:GetPhysicsObject()
		if IsValid(phys) then
			phys:ClearGameFlag(FVPHYSICS_PLAYER_HELD)
			phys:AddGameFlag(FVPHYSICS_WAS_THROWN)
			phys:EnableCollisions(true)
			phys:EnableGravity(true)
			phys:EnableDrag(true)
			phys:EnableMotion(true)
		end

		-- ragdolls don't fly off when dropped - props keep velocity so right-click throwing still works
		if (not keep_velocity) and self.EntHolding:GetClass() == "prop_ragdoll" then
			KillVelocity(self.EntHolding)
		end
	end

	self.dt.carried_rag = nil
	self.EntHolding = nil
	self.CarryHack = nil
	self.Constr = nil
end

function SWEP:CheckValidity()
	if (not IsValid(self.EntHolding)) or (not IsValid(self.CarryHack)) or (not IsValid(self.Constr)) then
		if self.EntHolding or self.CarryHack or self.Constr then self:Reset() end
		return false
	end
	return true
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
	self.EntHolding = nil
	self.CarryHack = nil
	self.Constr = nil
	self.PrevOwner = nil
end

function SWEP:PrimaryAttack()
	self:DoAttack(false)
end

function SWEP:SecondaryAttack()
	self:DoAttack(true)
end

function SWEP:GetRange(target)
	if IsValid(target) and target:GetClass() == "prop_ragdoll" then return 75 end
	return 100
end

function SWEP:AllowPickup(target)
	local phys = target:GetPhysicsObject()
	local ply = self:GetOwner()
	if not IsValid(phys) or not IsValid(ply) then return false, nil end

	local target_class = target:GetClass()
	local mass = phys:GetMass()
	local model = target:GetModel()

	if phys:HasGameFlag(FVPHYSICS_NO_PLAYER_PICKUP) then return false, nil end
	if PlayerStandsOn(target) then return false, nil end
	if target.CanPickup == false then return false, nil end

	if model and string.find(model:lower(), "explosive") then
		return false, "explosive"
	end

	if target_class == "prop_ragdoll" then
		return mass < CARRY_WEIGHT_LIMIT, nil
	end

	if target_class == "prop_physics" or target_class == "prop_physics_multiplayer" then
		local allowed = mass < MAX_PROP_MASS
		return allowed, (allowed and nil or "heavy")
	end

	return false, nil
end

function SWEP:DoAttack(pickup)
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)

	if IsValid(self.EntHolding) then
		self:SendWeaponAnim(ACT_VM_MISSCENTER)

		local is_ragdoll = self.EntHolding:GetClass() == "prop_ragdoll"
		local is_prop = self.EntHolding:GetClass() == "prop_physics" or self.EntHolding:GetClass() == "prop_physics_multiplayer"

		-- left click while holding a ragdoll: try to pin it to a wall
		if (not pickup) and is_ragdoll then
			self:PinRagdoll()
		end

		-- right click while holding a prop: throw it
		if pickup and is_prop then
			self:ThrowProp()
			self:SetNextSecondaryFire(CurTime() + 0.3)
			return
		end

		self:Drop()
		self:SetNextSecondaryFire(CurTime() + 0.3)
		return
	end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local trace = ply:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	if not IsValid(ent) then return end

	local phys = ent:GetPhysicsObject()
	if not IsValid(phys) then return end
	if not phys:IsMoveable() then return end
	if phys:HasGameFlag(FVPHYSICS_PLAYER_HELD) then return end

	if CLIENT then return end

	local distance = (ply:EyePos() - trace.HitPos):Length()
	local range = self:GetRange(ent)

	if distance < range then
		local allowed, reason = self:AllowPickup(ent)
		if allowed then
			self:Pickup()
			self:SendWeaponAnim(ACT_VM_HITCENTER)

			-- slower refire so it doesn't immediately drop what was just picked up
			local delay = (ent:GetClass() == "prop_ragdoll") and 0.8 or 0.5
			self:SetNextSecondaryFire(CurTime() + delay)
		elseif reason == "explosive" then
			ply:ChatPrint("[Jester Magneto Stick] You cannot pick up explosive barrels!")
		elseif reason == "heavy" then
			ply:ChatPrint("[Jester Magneto Stick] This object is too heavy! Only small props allowed.")
		end
	end
end

function SWEP:Pickup()
	if CLIENT then return end
	if IsValid(self.EntHolding) then return end

	local ply = self:GetOwner()
	local trace = ply:GetEyeTrace(MASK_SHOT)
	local ent = trace.Entity
	self.EntHolding = ent
	local entphys = ent:GetPhysicsObject()

	if not (IsValid(ent) and IsValid(entphys)) then return end

	self.CarryHack = ents.Create("prop_physics")
	if not IsValid(self.CarryHack) then return end

	self.CarryHack:SetPos(self.EntHolding:GetPos())
	self.CarryHack:SetModel("models/weapons/w_bugbait.mdl")
	self.CarryHack:SetColor(Color(50, 250, 50, 240))
	self.CarryHack:SetNoDraw(true)
	self.CarryHack:DrawShadow(false)
	self.CarryHack:SetHealth(999)
	self.CarryHack:SetOwner(ply)
	self.CarryHack:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	self.CarryHack:SetSolid(SOLID_NONE)
	self.CarryHack:SetAngles(self:GetOwner():GetAngles())
	self.CarryHack:Spawn()

	-- weapons should never have their owner changed this way
	if not self.EntHolding:IsWeapon() then
		self.PrevOwner = self.EntHolding:GetOwner()
		self.EntHolding:SetOwner(ply)
	end

	local phys = self.CarryHack:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetMass(200)
		phys:SetDamping(0, 1000)
		phys:EnableGravity(false)
		phys:EnableCollisions(false)
		phys:EnableMotion(false)
		phys:AddGameFlag(FVPHYSICS_PLAYER_HELD)
	end

	entphys:AddGameFlag(FVPHYSICS_PLAYER_HELD)
	local bone = math.Clamp(trace.PhysicsBone, 0, 1)
	local max_force = 0

	if ent:GetClass() == "prop_ragdoll" then
		self.dt.carried_rag = ent
		bone = trace.PhysicsBone
	else
		self.dt.carried_rag = nil
	end

	self.Constr = constraint.Weld(self.CarryHack, self.EntHolding, 0, bone, max_force, true)
end

function SWEP:Drop()
	self:Reset()
end

function SWEP:ThrowProp()
	if not IsValid(self.EntHolding) then return end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	if self.EntHolding:GetClass() ~= "prop_physics" and self.EntHolding:GetClass() ~= "prop_physics_multiplayer" then
		self:Drop()
		return
	end

	local phys = self.EntHolding:GetPhysicsObject()
	if not IsValid(phys) then
		self:Drop()
		return
	end

	if IsValid(self.CarryHack) then self.CarryHack:Remove() end
	if IsValid(self.Constr) then self.Constr:Remove() end

	phys:ClearGameFlag(FVPHYSICS_PLAYER_HELD)
	phys:AddGameFlag(FVPHYSICS_WAS_THROWN)
	phys:EnableCollisions(true)
	phys:EnableGravity(true)
	phys:EnableDrag(true)
	phys:EnableMotion(true)

	local throwvel = ply:GetAimVector() * 500 + ply:GetVelocity()
	phys:SetVelocity(throwvel)
	phys:Wake()

	-- Jester stays owner so damage from the thrown prop is still blocked (see ROLE.EntityTakeDamage)
	self.dt.carried_rag = nil
	self.EntHolding = nil
	self.CarryHack = nil
	self.Constr = nil
end

local CONSTRAINT_TYPE = "Rope"
local function RagdollPinnedTakeDamage(rag, dmginfo)
	if not IsValid(dmginfo:GetAttacker()) then return end

	constraint.RemoveConstraints(rag, CONSTRAINT_TYPE)
	rag:PhysWake()
	rag:SetHealth(0)
	rag.is_pinned = false
end

function SWEP:PinRagdoll()
	local rag = self.EntHolding
	local ply = self:GetOwner()
	if not IsValid(ply) or not IsValid(rag) then return end

	local tr = util.TraceLine({
		start = ply:EyePos(),
		endpos = ply:EyePos() + (ply:GetAimVector() * PIN_RAG_RANGE),
		filter = {ply, self, rag, self.CarryHack},
		mask = MASK_SOLID
	})

	if tr.HitWorld and (not tr.HitSky) then
		local bone = self.Constr.Bone2

		-- only allow one rope per bone
		for _, c in pairs(constraint.FindConstraints(rag, CONSTRAINT_TYPE)) do
			if c.Bone1 == bone then c.Constraint:Remove() end
		end

		local bonephys = rag:GetPhysicsObjectNum(bone)
		if not IsValid(bonephys) then return end

		local bonepos = bonephys:GetPos()
		local attachpos = tr.HitPos
		local length = (bonepos - attachpos):Length() * 0.9
		bonepos = bonephys:WorldToLocal(bonepos)

		constraint.Rope(rag, tr.Entity, bone, 0, bonepos, attachpos, length, length * 0.1, 6000, 1, "cable/rope", false)

		rag.is_pinned = true
		rag.OnPinnedDamage = RagdollPinnedTakeDamage
		rag:SetHealth(999999) -- lets EntityTakeDamage still run for the pinned ragdoll

		self:Reset(true)
	end
end

if SERVER then
	local ent_diff_time = CurTime()
	local stand_time = 0

	function SWEP:Think()
		self.BaseClass.Think(self)
		if not self:CheckValidity() then return end

		-- drop if it's ended up too far away
		if CurTime() > ent_diff_time then
			local ent_diff = self:GetPos() - self.EntHolding:GetPos()
			if ent_diff:Dot(ent_diff) > 40000 then
				self:Reset()
				return
			end
			ent_diff_time = CurTime() + 1
		end

		-- drop if someone's standing on it
		if CurTime() > stand_time then
			if PlayerStandsOn(self.EntHolding) then
				self:Reset()
				return
			end
			stand_time = CurTime() + 0.1
		end

		self.CarryHack:SetPos(self:GetOwner():EyePos() + self:GetOwner():GetAimVector() * 70)
		self.CarryHack:SetAngles(self:GetOwner():GetAngles())
		self.EntHolding:PhysWake()
	end
end

function SWEP:OnDrop()
	if SERVER and IsValid(self.EntHolding) then self:Reset() end
end

function SWEP:Holster()
	if SERVER and IsValid(self.EntHolding) then self:Reset() end
	return true
end

function SWEP:OnRemove()
	if SERVER and IsValid(self.EntHolding) then self:Reset() end
end
