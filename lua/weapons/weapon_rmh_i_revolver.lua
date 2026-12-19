-- RMH TTT - Sheriff's revolver: a few (default one) lethal bullets. Kill rewards/penalties are applied by
-- lua/terrortown/roles/rmh_i_sheriff.lua (DoPlayerDeath), the gun only shoots and disappears when empty.

AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

DEFINE_BASECLASS("weapon_tttbase")

local B2 = RMHTTT.B2
local NL = "sheriff"

SWEP.HoldType = "revolver"

if CLIENT then
	SWEP.PrintName = "Sheriff's Revolver"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.Icon = "vgui/ttt/icon_rmh_i_sheriff"
	SWEP.EquipMenuData = {type = "item_weapon", desc = "One lethal bullet. Shoot evil and get it back, shoot an innocent and die."}
end

B2.SetupRoleSWEP(SWEP)
SWEP.IsSilent = false

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_357.mdl"
SWEP.WorldModel = "models/weapons/w_357.mdl"

SWEP.Primary.Ammo = "none"
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.ClipMax = 1
SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 1
SWEP.Primary.Recoil = 7
SWEP.Primary.Cone = 0.004
SWEP.Primary.Damage = 1000
SWEP.Primary.NumShots = 1
SWEP.Primary.Sound = Sound("Weapon_357.Single")
SWEP.HeadshotMultiplier = 1

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
	BaseClass.Initialize(self)
	if CLIENT then
		self:AddHUDHelp("MOUSE1: shoot (lethal)", nil, false)
	end
end

function SWEP:Equip(newowner)
	BaseClass.Equip(self, newowner)
	if SERVER and not self.rmh_loaded then
		self.rmh_loaded = true
		self:SetClip1(math.max(1, B2.Int(NL, "shots", 1)))
	end
end

function SWEP:PrimaryAttack(worldsnd)
	self.Primary.Damage = B2.Num(NL, "damage", 1000)
	BaseClass.PrimaryAttack(self, worldsnd)

	if SERVER and self:Clip1() <= 0 then
		local owner = self:GetOwner()
		if IsValid(owner) then owner.rmh_sheriff_gun_lost = true end
		timer.Simple(0.6, function()
			if IsValid(self) and self:Clip1() <= 0 then self:Remove() end
		end)
	end
end

function SWEP:SecondaryAttack() end
function SWEP:Reload() end
