if (SERVER) then
   AddCSLuaFile ("shared.lua")
end

if SERVER then
   resource.AddFile("materials/vgui/ttt/icon_flashbang.png")
   resource.AddWorkshop( "711811322" )
end

if (CLIENT) then


	SWEP.PrintName = "Flashbang"
	SWEP.SlotPos = 2
	SWEP.IconLetter			= "g"
	SWEP.NameOfSWEP			= "weapon_ttt_flashbang" 
	
	SWEP.EquipMenuData = {
	   type = "Grenade",
	   desc = [[
	   Left-Click:
	   Throw flashbang]]
	   
   };

end

SWEP.Primary.NumNades = 3 
SWEP.Grenade = "ttt_thrownflashbang"

local here = true
SWEP.Author = "Converted by Porter reworked by BocciardoLight"

SWEP.Spawnable = false
SWEP.AdminSpawnable = false
SWEP.Base = "weapon_tttbasegrenade"

-- RMH: hands-rigged c_ flashbang (player's own hands, same pull-pin/throw activities)
SWEP.ViewModel			= "models/weapons/cstrike/c_eq_flashbang.mdl"
SWEP.WorldModel			= "models/weapons/w_eq_flashbang.mdl"
SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.AutoSwitchFrom		= true

SWEP.DrawCrosshair		= false

SWEP.IsGrenade = true
SWEP.NoSights = true

SWEP.was_thrown = false

SWEP.Kind = WEAPON_EQUIP2
SWEP.Slot = 7 -- RMH: inherited grenade Slot 3 did not match Kind EQUIP2
SWEP.CanBuy = {ROLE_TRAITOR, ROLE_DETECTIVE} 
SWEP.LimitedStock = false
SWEP.Icon = "vgui/ttt/icon_flashbang.png"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:GetGrenadeName()
   return "ttt_thrownflashbang"
end