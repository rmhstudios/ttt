AddCSLuaFile()

SWEP.HoldType = "melee"

if CLIENT then
	SWEP.PrintName = "sk_crowbar_name"
	SWEP.Slot = 6
	SWEP.ViewModelFOV = 86
	SWEP.ViewModelFlip = false
	SWEP.EquipMenuData = {type = "item_weapon", desc = "sk_crowbar_desc"}
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.HeadshotMultiplier = 10

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_crowbar.mdl"
SWEP.WorldModel = "models/weapons/w_crowbar.mdl"

SWEP.Primary.Damage = 46
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Delay = 0.5
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 1

SWEP.IsGrenade = false

SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = {ROLE_SERIALKILLER}
SWEP.LimitedStock = false -- only buyable once
SWEP.WeaponID = AMMO_KNIFE
SWEP.NoSights = true
SWEP.IsSilent = true
SWEP.AllowDelete = true -- never removed for weapon reduction
SWEP.AllowDrop = true

SWEP.Weight = 5
SWEP.AutoSpawnable = false
SWEP.DeploySpeed = 2

local sound_single = Sound("Weapon_Crowbar.Single")

if SERVER then
	CreateConVar("ttt_crowbar_unlocks", "1", FCVAR_ARCHIVE)
	CreateConVar("ttt_crowbar_pushforce", "395", FCVAR_NOTIFY)
end

function SWEP:Initialize()
	if self.BaseClass and self.BaseClass.Initialize then
		self.BaseClass.Initialize(self)
	end

	self:SetHoldType("melee")
	self.CanFire = true
	self:SetDeploySpeed(self.DeploySpeed)
	self.was_thrown = false

	if CLIENT then
		self.ModelEntity = ClientsideModel(self.WorldModel)
		self.ModelEntity:SetNoDraw(true)
	end
end

function SWEP:Deploy()
	if self.BaseClass and self.BaseClass.Deploy then
		self.BaseClass.Deploy(self)
	end

	self:SetHoldType("melee")
	self.CanFire = true

	return true
end

-- only open things that have a name (and are therefore likely meant to open) and are the right class
local function OpenableEnt(ent)
	local cls = ent:GetClass()
	if ent:GetName() == "" then
		return OPEN_NO
	elseif cls == "prop_door_rotating" then
		return OPEN_ROT
	elseif cls == "func_door" or cls == "func_door_rotating" then
		return OPEN_DOOR
	elseif cls == "func_button" then
		return OPEN_BUT
	elseif cls == "func_movelinear" then
		return OPEN_NOTOGGLE
	else
		return OPEN_NO
	end
end

local function CrowbarCanUnlock(t)
	return not GAMEMODE.crowbar_unlocks or GAMEMODE.crowbar_unlocks[t]
end

-- will open door AND return what it did
function SWEP:OpenEnt(hitEnt)
	if SERVER and GetConVar("ttt_crowbar_unlocks"):GetBool() then
		local openable = OpenableEnt(hitEnt)

		if openable == OPEN_DOOR or openable == OPEN_ROT then
			local unlock = CrowbarCanUnlock(openable)
			if unlock then
				hitEnt:Fire("Unlock", nil, 0)
			end

			if unlock or hitEnt:HasSpawnFlags(256) then
				if openable == OPEN_ROT then
					hitEnt:Fire("OpenAwayFrom", self:GetOwner(), 0)
				end
				hitEnt:Fire("Toggle", nil, 0)
			else
				return OPEN_NO
			end
		elseif openable == OPEN_BUT then
			if CrowbarCanUnlock(openable) then
				hitEnt:Fire("Unlock", nil, 0)
				hitEnt:Fire("Press", nil, 0)
			else
				return OPEN_NO
			end
		elseif openable == OPEN_NOTOGGLE then
			if CrowbarCanUnlock(openable) then
				hitEnt:Fire("Open", nil, 0)
			else
				return OPEN_NO
			end
		end
		return openable
	else
		return OPEN_NO
	end
end

function SWEP:PrimaryAttack()
	self.Weapon:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if not IsValid(self:GetOwner()) then return end

	if self:GetOwner().LagCompensation then
		self:GetOwner():LagCompensation(true)
	end

	local spos = self:GetOwner():GetShootPos()
	local sdest = spos + (self:GetOwner():GetAimVector() * 70)

	local tr_main = util.TraceLine({start = spos, endpos = sdest, filter = self:GetOwner(), mask = MASK_SHOT_HULL})
	local hitEnt = tr_main.Entity

	self.Weapon:EmitSound(sound_single)

	if IsValid(hitEnt) or tr_main.HitWorld then
		self.Weapon:SendWeaponAnim(ACT_VM_HITCENTER)

		if not (CLIENT and (not IsFirstTimePredicted())) then
			local edata = EffectData()
			edata:SetStart(spos)
			edata:SetOrigin(tr_main.HitPos)
			edata:SetNormal(tr_main.Normal)
			edata:SetSurfaceProp(tr_main.SurfaceProps)
			edata:SetHitBox(tr_main.HitBox)
			edata:SetEntity(hitEnt)

			if hitEnt:IsPlayer() or hitEnt:GetClass() == "prop_ragdoll" then
				util.Effect("BloodImpact", edata)

				-- disable lagcomp since FireBullets does its own, then fire a 0-damage bullet just to make blood decals work
				self:GetOwner():LagCompensation(false)
				self:GetOwner():FireBullets({Num = 1, Src = spos, Dir = self:GetOwner():GetAimVector(), Spread = Vector(0, 0, 0), Tracer = 0, Force = 1, Damage = 0})
			else
				util.Effect("Impact", edata)
			end
		end
	else
		self.Weapon:SendWeaponAnim(ACT_VM_MISSCENTER)
	end

	if SERVER then
		-- second trace that sees nodraw stuff like func_button
		local tr_all = util.TraceLine({start = spos, endpos = sdest, filter = self:GetOwner()})

		self:GetOwner():SetAnimation(PLAYER_ATTACK1)

		if hitEnt and hitEnt:IsValid() then
			if self:OpenEnt(hitEnt) == OPEN_NO and tr_all.Entity and tr_all.Entity:IsValid() then
				self:OpenEnt(tr_all.Entity)
			end

			local dmg = DamageInfo()
			dmg:SetDamage(self.Primary.Damage)
			dmg:SetAttacker(self:GetOwner())
			dmg:SetInflictor(self.Weapon)
			dmg:SetDamageForce(self:GetOwner():GetAimVector() * 1500)
			dmg:SetDamagePosition(self:GetOwner():GetPos())
			dmg:SetDamageType(DMG_CLUB)

			hitEnt:DispatchTraceAttack(dmg, spos + (self:GetOwner():GetAimVector() * 3), sdest)
		elseif tr_all.Entity and tr_all.Entity:IsValid() then
			self:OpenEnt(tr_all.Entity)
		end
	end

	if self:GetOwner().LagCompensation then
		self:GetOwner():LagCompensation(false)
	end
end

function SWEP:Throw()
	if not SERVER then return end

	local ply = self:GetOwner()
	if not IsValid(ply) then return end

	local ang = ply:EyeAngles()
	local src = ply:GetShootPos() + (ang:Forward() * 16) + (ang:Right() * 8)

	local ent = ents.Create("ttt_sk_crowbar")
	if not IsValid(ent) then return end

	ent:SetPos(src)
	ent:SetAngles(ang)
	ent:Spawn()

	ent:SetOwner(ply)
	ent:SetThrower(ply)

	local phys = ent:GetPhysicsObject()
	if IsValid(phys) then
		local vel = ang:Forward() * 1250 + ply:GetVelocity()
		phys:SetVelocity(vel)
		phys:AddAngleVelocity(Vector(0, 500, 0))
		phys:Wake()
	end

	self:Remove()
end

function SWEP:SecondaryAttack()
	if not IsFirstTimePredicted() then return end

	if self.CanFire then
		self:SetNextSecondaryFire(CurTime() + 1)
		self.CanFire = false

		self.Weapon:SendWeaponAnim(ACT_VM_HITCENTER)
		self.Weapon:EmitSound(sound_single)

		if SERVER and IsValid(self:GetOwner()) then
			self:GetOwner():SetAnimation(PLAYER_ATTACK1)
		end

		timer.Simple(0.05, function()
			if IsValid(self) and IsValid(self:GetOwner()) then
				self:Throw()
			end
		end)
	end
end
