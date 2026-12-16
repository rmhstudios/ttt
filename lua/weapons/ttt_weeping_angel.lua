if SERVER then
	AddCSLuaFile()
	resource.AddFile("materials/vgui/ttt/icon_angel2.png")
end

if CLIENT then
	SWEP.Icon = "vgui/ttt/icon_angel2.png"
	SWEP.PrintName          = "Weeping Angel"
	-- RMH: c_ (hands-rigged, right-handed) model; weapon_tttbase's flip/FOV defaults are for CS:S v_ models
	-- and drew this one mirrored into the left hand. Same values as the vanilla TTT Five-seven (whose
	-- iron-sight X offset this weapon already uses).
	SWEP.ViewModelFlip      = false
	SWEP.ViewModelFOV       = 54
	SWEP.Slot               = 6
	SWEP.SlotPos 						= 6
	SWEP.EquipMenuData = {
		type = "Weapon",
		desc = "Spawn a Weeping Angel that follows\nthe target you shot."
	};
end
game.AddAmmoType( {
	name = "Angel",
	dmgtype = DMG_GENERIC,
	tracer = 0,
	plydmg = 0,
	npcdmg = 0,
	force = 0,
	minsplash = 0,
	maxsplash = 0
} )

SWEP.Base                  = "weapon_tttbase"

SWEP.HoldType              = "pistol"
SWEP.Kind                  = WEAPON_PISTOL

SWEP.Primary.Recoil        = 3
SWEP.Primary.Damage        = 0
SWEP.Primary.Delay         = 1
SWEP.Primary.Cone          = 0.01
SWEP.Primary.Automatic     = false
SWEP.Primary.ClipSize      = 1
SWEP.Primary.ClipMax       = 2
SWEP.Primary.DefaultClip   = 1
SWEP.Primary.Ammo          = "Angel"
SWEP.AmmoEnt               = nil -- RMH: was "none" (TTT would try ents.Create("none"))

SWEP.UseHands              = true

SWEP.ViewModel             = "models/weapons/cstrike/c_pist_fiveseven.mdl"
SWEP.WorldModel            = "models/weapons/w_pist_fiveseven.mdl"


-- SWEP.ViewModel 						 = Model( "models/weapons/cstrike/c_pist_deagle.mdl" )
-- SWEP.WorldModel            = Model( "models/weapons/w_pist_deagle.mdl" )

SWEP.Kind                  = WEAPON_EQUIP1
SWEP.CanBuy                = {ROLE_TRAITOR}

SWEP.LimitedStock          = true
SWEP.AllowDrop             = true

SWEP.IronSightsPos         = Vector(-5.95, -1, 4.799)
SWEP.IronSightsAng         = Vector(0, 0, 0)


function SWEP:SetZoom(state)
   if not (IsValid(self:GetOwner()) and self:GetOwner():IsPlayer()) then return end
   if state then
      self:GetOwner():SetFOV(25, 0.2)
   else
      self:GetOwner():SetFOV(0, 0.1)
   end
end

function SWEP:SecondaryAttack()
   if not self.IronSightsPos then return end
   if self:GetNextSecondaryFire() > CurTime() then return end

   local bIronsights = not self:GetIronsights()

   self:SetIronsights( bIronsights )

   self:SetZoom( bIronsights )

   self:SetNextSecondaryFire( CurTime() + 0.3 )
end

function SWEP:PrimaryAttack()
  local p = self.Owner -- RMH: was a global
	if not IsValid(p) then return end
	if self:Clip1() <= 0 then return end
	self:SetNextPrimaryFire( CurTime() + self.Primary.Delay ) -- RMH: Primary.Delay was never applied
	local Bullet = {}

	self:SendWeaponAnim(self.PrimaryAnim)
	self.Owner:MuzzleFlash()
	self.Owner:SetAnimation( PLAYER_ATTACK1 )

	Bullet.Dmgtype = "DMG_GENERIC"
	Bullet.Num = 1 -- RMH: was the undefined globals num/cone (= 1 bullet, no spread)
	Bullet.Spread = Vector( 0, 0, 0 )
	Bullet.Tracer = 0
	Bullet.Force	= 0
	Bullet.Damage = 3
	Bullet.Src = p:GetShootPos()
	Bullet.Dir = p:GetAimVector()
	Bullet.TracerName = "TRACER_NONE"
	Bullet.Callback = function(atk, tr, dmg)
	local tgt = tr.Entity

 	if SERVER and IsValid(tgt) and tgt:IsPlayer() and tgt:Alive() then

		sound.Play("vo/npc/male01/behindyou01.wav", tgt:GetPos())
		tgt:PrintMessage(HUD_PRINTTALK,"Don't blink")

		local ent = ents.Create( "weepingangel" )
		if not IsValid(ent) then return end -- RMH
		ent:SetPos(tgt:GetAimVector())
		ent:Spawn()
		ent:Activate()
		ent:SetVictim( tgt )
		-- RMH: credit the angel's kill to the shooter (was a world kill)
		if ent.SetAngelAttacker then ent:SetAngelAttacker( atk ) end
		ent:DropToFloor()
		-- RMH: removed "return ent" (bullet callbacks must return nil or a {damage=,effects=} table)
		end
	end
	self:TakePrimaryAmmo( 1 )
	p:FireBullets( Bullet )
end

function SWEP:Holster()
   self:SetIronsights(false)
   self:SetZoom(false)
   return true
end

function SWEP:PreDrop()
   self:SetZoom(false)
   self:SetIronsights(false)
   return self.BaseClass.PreDrop(self)
end

function SWEP:Reload()
    self.Weapon:DefaultReload( ACT_VM_RELOAD );
    self:SetIronsights( false )
    self:SetZoom(false)
end

function SWEP:WasBought(buyer)
   if IsValid(buyer) then -- probably already self.Owner
      buyer:GiveAmmo( 1, "Angel", true )
   end
end
