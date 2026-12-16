if SERVER then
   AddCSLuaFile( "shared.lua" )
   resource.AddFile("materials/vgui/ttt/icon_explosivecorpse.png")
end

SWEP.HoldType = "slam"

----------Basic SWEP Stuff----------
SWEP.Base = "weapon_tttbase"
SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 54
SWEP.ViewModel  = Model("models/weapons/cstrike/c_c4.mdl")
SWEP.WorldModel = Model("models/weapons/w_c4.mdl")
SWEP.NoSights = true

SWEP.DrawCrosshair      = false
SWEP.ViewModelFlip      = false
SWEP.Primary.ClipSize       = 1
SWEP.Primary.DefaultClip    = 1
SWEP.Primary.Automatic      = true
SWEP.Primary.Ammo       = "none"
SWEP.Primary.Delay = 5.0
----------END Basic SWEP Stuff----------


----------TTT Stuff----------
SWEP.Kind = WEAPON_EQUIP
SWEP.CanBuy = { ROLE_TRAITOR }

if CLIENT then
   SWEP.PrintName 	= "Boom Body"
   SWEP.Slot		= 6

   SWEP.EquipMenuData = {
      type  = "Explosive Body",
      name  = "Boom Body",
      desc  = "Spawns an explosive body"
   };

   SWEP.Icon = "vgui/ttt/icon_explosivecorpse.png"
end
----------END TTT Stuff----------

local throwsound = Sound( "Weapon_SLAM.SatchelThrow" ) -- RMH: was global

function SWEP:PrimaryAttack()
	if SERVER then
		if self:CanPrimaryAttack() then
			self:TakePrimaryAmmo(1)
			self:SpawnExplosiveBody()
		end
	end
end

function SWEP:SecondaryAttack()
end

function SWEP:SpawnExplosiveBody()
	-- RMH: ply/corpse/corpse_owner were globals (a global "ply" breaks other addons)
	local corpse_owner = self.Owner
	if not IsValid(corpse_owner) then return end
	local dmg = DamageInfo()
	
	local ply = table.Random(player.GetAll());
	
	dmg:SetAttacker(ply)
	dmg:SetInflictor(ply)
	dmg:SetDamage(10)
	dmg:SetDamageType( DMG_BULLET ) 
	
	local corpse = CORPSE.Create(corpse_owner, ply, dmg)
	if not IsValid(corpse) then return end
    CORPSE.SetCredits(corpse, 0)
    corpse.killer_sample = nil
    corpse.kills = {} -- RMH: don't confirm the buyer's real kills
    self.Weapon:EmitSound(throwsound)
    self.Weapon:SendWeaponAnim(ACT_VM_SECONDARYATTACK)
	
	BoomBodyCorpses = BoomBodyCorpses or {}
	BoomBodyCorpses[corpse] = corpse_owner
   
	corpse_owner:StripWeapon( "weapon_boombody" )
end

function SWEP:Reload()
   return false
end