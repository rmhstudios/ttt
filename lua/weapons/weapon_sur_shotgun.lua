AddCSLuaFile()

SWEP.HoldType = "shotgun"

if CLIENT then
	SWEP.PrintName = "shotgun_name"
	SWEP.Slot = 2
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.Icon = "vgui/ttt/icon_shotgun"
	SWEP.IconLetter = "B"
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Kind = WEAPON_HEAVY
SWEP.CanBuy = {ROLE_SURVIVALIST}
SWEP.WeaponID = AMMO_SHOTGUN

SWEP.Primary.Ammo = "Buckshot"
SWEP.Primary.Damage = 11
SWEP.Primary.Cone = 0.085
SWEP.Primary.Delay = 0.8
SWEP.Primary.ClipSize = 8
SWEP.Primary.ClipMax = 24
SWEP.Primary.DefaultClip = 8
SWEP.Primary.Automatic = true
SWEP.Primary.NumShots = 8
SWEP.Primary.Sound = Sound("Weapon_XM1014.Single")
SWEP.Primary.Recoil = 7

SWEP.AutoSpawnable = false
SWEP.Spawnable = true
SWEP.AmmoEnt = "item_box_buckshot_ttt"

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_shot_xm1014.mdl"
SWEP.WorldModel = "models/weapons/w_shot_xm1014.mdl"

SWEP.IronSightsPos = Vector(-6.881, -9.214, 2.66)
SWEP.IronSightsAng = Vector(-0.101, -0.7, -0.201)

SWEP.reloadtimer = 0

function SWEP:SetupDataTables()
	self:NetworkVar("Bool", 0, "Reloading")
	return self.BaseClass.SetupDataTables(self)
end

function SWEP:Reload()
	if self.dt.Reloading then return end
	if not IsFirstTimePredicted() then return end

	if self:Clip1() < self.Primary.ClipSize and self.Owner:GetAmmoCount(self.Primary.Ammo) > 0 then
		self:StartReload()
	end
end

function SWEP:StartReload()
	if self.dt.Reloading then return false end

	self:SetIronsights(false)
	if not IsFirstTimePredicted() then return false end

	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	local ply = self.Owner
	if not ply or ply:GetAmmoCount(self.Primary.Ammo) <= 0 then return false end
	if self:Clip1() >= self.Primary.ClipSize then return false end

	self:SendWeaponAnim(ACT_SHOTGUN_RELOAD_START)
	self.reloadtimer = CurTime() + self:SequenceDuration()
	self.dt.Reloading = true

	return true
end

function SWEP:PerformReload()
	local ply = self.Owner
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	if not ply or ply:GetAmmoCount(self.Primary.Ammo) <= 0 then return end
	if self:Clip1() >= self.Primary.ClipSize then return end

	self.Owner:RemoveAmmo(1, self.Primary.Ammo, false)
	self:SetClip1(self:Clip1() + 1)
	self:SendWeaponAnim(ACT_VM_RELOAD)
	self.reloadtimer = CurTime() + self:SequenceDuration()
end

function SWEP:FinishReload()
	self.dt.Reloading = false
	self:SendWeaponAnim(ACT_SHOTGUN_RELOAD_FINISH)
	self.reloadtimer = CurTime() + self:SequenceDuration()
end

function SWEP:CanPrimaryAttack()
	if self:Clip1() <= 0 then
		self:EmitSound("Weapon_Shotgun.Empty")
		self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
		return false
	end
	return true
end

function SWEP:Think()
	if self.dt.Reloading and IsFirstTimePredicted() then
		if self.Owner:KeyDown(IN_ATTACK) then
			self:FinishReload()
			return
		end

		if self.reloadtimer <= CurTime() then
			if self.Owner:GetAmmoCount(self.Primary.Ammo) <= 0 then
				self:FinishReload()
			elseif self:Clip1() < self.Primary.ClipSize then
				self:PerformReload()
			else
				self:FinishReload()
			end
			return
		end
	end
end

function SWEP:Deploy()
	self.dt.Reloading = false
	self.reloadtimer = 0
	return self.BaseClass.Deploy(self)
end

-- closer = more damage, keeps it a short-range weapon
function SWEP:GetHeadshotMultiplier(victim, dmginfo)
	local att = dmginfo:GetAttacker()
	if not IsValid(att) then return 3 end

	local dist = victim:GetPos():Distance(att:GetPos())
	local d = math.max(0, dist - 140)

	return 1 + math.max(0, (2.1 - 0.002 * (d ^ 1.25)))
end

function SWEP:SecondaryAttack()
	if self.NoSights or (not self.IronSightsPos) or self.dt.Reloading then return end

	self:SetIronsights(not self:GetIronsights())
	self:SetNextSecondaryFire(CurTime() + 0.3)
end
