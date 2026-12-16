AddCSLuaFile()
if SERVER then -- RMH: resource.* is server-only (this shared file errored on clients)
   resource.AddFile("materials/vgui/entities/weapon_boogiebomb.vmt")
end



SWEP.HoldType			= "grenade"

if CLIENT then
   SWEP.PrintName	 = "Boogie Bomb"
   SWEP.Slot		 = 7

   SWEP.Icon = "vgui/entities/weapon_boogiebomb"
end

SWEP.Base				= "weapon_tttbasegrenade"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true

SWEP.Kind = WEAPON_NADE

SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 54
SWEP.ViewModel			= "models/weapons/cstrike/c_eq_fraggrenade.mdl"
SWEP.WorldModel			= "models/weapons/w_eq_fraggrenade.mdl"
SWEP.Weight			    = 5
SWEP.Primary.ClipSize      = -1
SWEP.Primary.DefaultClip   = -1
SWEP.AutoSpawnable      = false

SWEP.CanBuy = { ROLE_TRAITOR }

SWEP.LimitedStock = false

SWEP.EquipMenuData = {
   type = "Boogie Bomb",
   desc = "Grenade that makes everyone Boogie"
};

function SWEP:GetGrenadeName()
   return "ttt_boogie_proj"
end


