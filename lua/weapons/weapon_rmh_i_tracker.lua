-- RMH TTT - Tracker's Tracking Dart. MOUSE1 on a player marks them (see through walls for a while).
-- A miss doesn't use up the dart. Marking logic: lua/terrortown/roles/rmh_i_tracker.lua (B2.Tracker.Mark).

AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

DEFINE_BASECLASS("weapon_tttbase")

local B2 = RMHTTT.B2

SWEP.HoldType = "pistol"

if CLIENT then
	SWEP.PrintName = "Tracking Dart"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.Icon = "vgui/ttt/icon_rmh_i_tracker"
	SWEP.EquipMenuData = {type = "item_weapon", desc = "Mark a player and see them through walls for a while."}
end

B2.SetupRoleSWEP(SWEP)

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_pistol.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 1
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

local RANGE = 3000

function SWEP:Initialize()
	BaseClass.Initialize(self)
	if CLIENT then
		self:AddHUDHelp("MOUSE1: mark a player (silent)", nil, false)
	end
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	owner:SetAnimation(PLAYER_ATTACK1)
	if CLIENT then
		if IsFirstTimePredicted() then surface.PlaySound("weapons/crossbow/bolt_fly4.wav") end
		return
	end

	owner:LagCompensation(true)
	local tr = util.TraceLine({
		start = owner:GetShootPos(),
		endpos = owner:GetShootPos() + owner:GetAimVector() * RANGE,
		filter = owner, mask = MASK_SHOT,
	})
	owner:LagCompensation(false)

	local ent = tr.Entity
	if IsValid(ent) and ent:IsPlayer() and B2.Tracker and B2.Tracker.MarksLeft(owner) > 0 then
		B2.Tracker.Mark(owner, ent)
	elseif B2.Tracker and B2.Tracker.MarksLeft(owner) <= 0 then
		B2.Notify(owner, Color(0, 170, 170), "You have no darts left this round.")
	end
end

function SWEP:SecondaryAttack() end
function SWEP:Reload() end
