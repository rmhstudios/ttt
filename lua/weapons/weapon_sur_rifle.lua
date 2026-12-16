AddCSLuaFile()

SWEP.HoldType = "ar2"

if CLIENT then
	SWEP.PrintName = "rifle_name"
	SWEP.Slot = 2
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.Icon = "vgui/ttt/icon_scout"
	SWEP.IconLetter = "n"
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Kind = WEAPON_HEAVY
SWEP.CanBuy = {ROLE_SURVIVALIST}
SWEP.WeaponID = AMMO_RIFLE

SWEP.Primary.Delay = 1.5
SWEP.Primary.Recoil = 7
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "357"
SWEP.Primary.Damage = 50
SWEP.Primary.Cone = 0.005
SWEP.Primary.ClipSize = 10
SWEP.Primary.ClipMax = 20
SWEP.Primary.DefaultClip = 10
SWEP.Primary.Sound = Sound("Weapon_Scout.Single")

SWEP.Secondary.Sound = Sound("Default.Zoom")

SWEP.HeadshotMultiplier = 4

SWEP.AutoSpawnable = false
SWEP.Spawnable = true
SWEP.AmmoEnt = "item_ammo_357_ttt"

SWEP.UseHands = true
SWEP.ViewModel = Model("models/weapons/cstrike/c_snip_scout.mdl")
SWEP.WorldModel = Model("models/weapons/w_snip_scout.mdl")

SWEP.IronSightsPos = Vector(5, -15, -2)
SWEP.IronSightsAng = Vector(2.6, 1.37, 3.5)

function SWEP:SetZoom(state)
	if CLIENT then return end

	if IsValid(self.Owner) and self.Owner:IsPlayer() then
		if state then
			self.Owner:SetFOV(20, 0.3)
		else
			self.Owner:SetFOV(0, 0.2)
		end
	end
end

function SWEP:PrimaryAttack(worldsnd)
	self.BaseClass.PrimaryAttack(self.Weapon, worldsnd)
	self:SetNextSecondaryFire(CurTime() + 0.1)
end

function SWEP:SecondaryAttack()
	if not self.IronSightsPos then return end
	if self:GetNextSecondaryFire() > CurTime() then return end

	local bIronsights = not self:GetIronsights()
	self:SetIronsights(bIronsights)

	if SERVER then
		self:SetZoom(bIronsights)
	else
		self:EmitSound(self.Secondary.Sound)
	end

	self:SetNextSecondaryFire(CurTime() + 0.3)
end

function SWEP:PreDrop()
	self:SetZoom(false)
	self:SetIronsights(false)
	return self.BaseClass.PreDrop(self)
end

function SWEP:Reload()
	if self:Clip1() == self.Primary.ClipSize or self.Owner:GetAmmoCount(self.Primary.Ammo) <= 0 then return end
	self:DefaultReload(ACT_VM_RELOAD)
	self:SetIronsights(false)
	self:SetZoom(false)
end

function SWEP:Holster()
	self:SetIronsights(false)
	self:SetZoom(false)
	return true
end

if CLIENT then
	local scope = surface.GetTextureID("sprites/scope")

	function SWEP:DrawHUD()
		if not self:GetIronsights() then
			return self.BaseClass.DrawHUD(self)
		end

		surface.SetDrawColor(0, 0, 0, 255)

		local scrW, scrH = ScrW(), ScrH()
		local x, y = scrW / 2.0, scrH / 2.0
		local scope_size = scrH

		local gap, length = 80, scope_size
		surface.DrawLine(x - length, y, x - gap, y)
		surface.DrawLine(x + length, y, x + gap, y)
		surface.DrawLine(x, y - length, x, y - gap)
		surface.DrawLine(x, y + length, x, y + gap)

		gap, length = 0, 50
		surface.DrawLine(x - length, y, x - gap, y)
		surface.DrawLine(x + length, y, x + gap, y)
		surface.DrawLine(x, y - length, x, y - gap)
		surface.DrawLine(x, y + length, x, y + gap)

		local sh = scope_size / 2
		local w = (x - sh) + 2
		surface.DrawRect(0, 0, w, scope_size)
		surface.DrawRect(x + sh - 2, 0, w, scope_size)

		surface.DrawLine(0, 0, scrW, 0)
		surface.DrawLine(0, scrH - 1, scrW, scrH - 1)

		surface.SetDrawColor(255, 0, 0, 255)
		surface.DrawLine(x, y, x + 1, y + 1)

		surface.SetTexture(scope)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawTexturedRectRotated(x, y, scope_size, scope_size, 0)
	end

	function SWEP:AdjustMouseSensitivity()
		return (self:GetIronsights() and 0.2) or nil
	end
end
