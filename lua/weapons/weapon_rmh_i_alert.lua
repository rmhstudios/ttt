-- RMH TTT - Veteran's alert tool. MOUSE1 = go on alert (same as the rmh_veteran_alert console command).
-- The alert itself (immunity + reflection) lives in lua/terrortown/roles/rmh_i_veteran.lua.

AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

DEFINE_BASECLASS("weapon_tttbase")

local B2 = RMHTTT.B2

SWEP.HoldType = "slam"

if CLIENT then
	SWEP.PrintName = "Alert"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 60
	SWEP.DrawCrosshair = false
	SWEP.Icon = "vgui/ttt/icon_rmh_i_veteran"
	SWEP.EquipMenuData = {type = "item_weapon", desc = "Go on alert: immune to damage, attackers get hurt instead."}
end

B2.SetupRoleSWEP(SWEP)

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_slam.mdl"
SWEP.WorldModel = "models/weapons/w_slam.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.5
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
	BaseClass.Initialize(self)
	if CLIENT then
		self:AddHUDHelp("MOUSE1: go on alert", "Tip: bind a key to rmh_veteran_alert", false)
	end
end

function SWEP:Deploy()
	-- detonator idle animation, the SLAM's tripmine draw would look like a bomb
	self:SendWeaponAnim(ACT_SLAM_DETONATOR_DRAW)
	return BaseClass.Deploy(self)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if SERVER and B2.Veteran and B2.Veteran.TryAlert(self:GetOwner()) then
		self:SendWeaponAnim(ACT_SLAM_DETONATOR_DETONATE)
	end
end

function SWEP:SecondaryAttack() end
function SWEP:Reload() end
