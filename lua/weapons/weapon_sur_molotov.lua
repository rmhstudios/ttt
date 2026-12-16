AddCSLuaFile()

SWEP.HoldType = "grenade"

if CLIENT then
	SWEP.PrintName = "grenade_fire"
	SWEP.Slot = 3
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.Icon = "vgui/ttt/icon_nades"
	SWEP.IconLetter = "P"
end

SWEP.Base = "weapon_tttbasegrenade"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Kind = WEAPON_NADE
SWEP.CanBuy = {ROLE_SURVIVALIST}
SWEP.WeaponID = AMMO_MOLOTOV

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_eq_flashbang.mdl"
SWEP.WorldModel = "models/weapons/w_eq_flashbang.mdl"

SWEP.Weight = 5
SWEP.AutoSpawnable = false
SWEP.Spawnable = true

function SWEP:GetGrenadeName()
	return "ttt_firegrenade_proj"
end
