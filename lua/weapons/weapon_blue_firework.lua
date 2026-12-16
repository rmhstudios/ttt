AddCSLuaFile()

SWEP.Author = "PayPaul"
SWEP.PrintName = "Blue Firework"
SWEP.Instructions = [[Left-Click: for Shooting.
Right-Click: to get a click Noise (I could remove it but I like the click Noise :D).]]

SWEP.ViewModel = "models/weapons/v_crossbow.mdl"
SWEP.ViewModelFlip = false
SWEP.UseHands = true
SWEP.WorldModel = "models/weapons/w_pist_deagle.mdl"
SWEP.SetHoldType = "pistol"

SWEP.Weight = 5
SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false

SWEP.Slot = 5
SWEP.SlotPos = 1337

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.Spawnable = true
SWEP.AdminSpawnable = false

SWEP.Primary.ClipSize = 2
SWEP.Primary.DefaultClip = 2
SWEP.Primary.Ammo = "none"
SWEP.Primary.Automatic = false
SWEP.Primary.Recoil = 0
SWEP.Primary.Damage = -1
SWEP.Primary.NumShots = 1
SWEP.Primary.Spread = 0
SWEP.Primary.Cone = 0
SWEP.Primary.Delay = 1

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Automatic = false

SWEP.ShouldDropOnDie = true

local pasterino = SWEP.Primary.ClipSize + SWEP.Primary.DefaultClip + SWEP.Primary.Recoil + SWEP.Primary.Damage + SWEP.Primary.NumShots + SWEP.Primary.Delay + SWEP.SlotPos + SWEP.Slot

local ShootSound = Sound("Weapon_357.single")

function SWEP:Initialize()

	self:SetHoldType("pistol")

end

SWEP.Base = "weapon_base"

// if TTT Setup

if ( GAMEMODE.Name == "Trouble in Terrorist Town" ) then
	SWEP.Base = "weapon_tttbase"
end
SWEP.EquipMenuData = {
	type = "item_weapon",
	desc = [[
	
	Makes the Player you hit to a explosive blue firework. :D
	
	]]
}

SWEP.Icon = "bluefirework/ttt_icon.png"
SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.LimitedStock = true

// Left click

function SWEP:PrimaryAttack()

	if (not self:CanPrimaryAttack() ) then

		return

	end

	local ply = self:GetOwner()

	ply:LagCompensation(true)

	local Bullet = {}
		Bullet.Num = self.Primary.NumShots
		Bullet.Src = ply:GetShootPos()
		Bullet.Dir = ply:GetAimVector()
		Bullet.Spread = Vector(self.Primary.Spread,self.Primary.Spread,0)
		Bullet.Damage = self.Primary.Damage
		Bullet.AmmoType = self.Primary.Ammo
		Bullet.Callback = function( att, tr, dmg )
    		if tr.Entity:IsValid() and tr.Entity:IsPlayer() == true and pasterino == 1347 then

    			tr.Entity:SetGravity(0.000000000000000000000000000000000001)
    			tr.Entity:SetColor(Color(80,80,255,255))
    			tr.Entity:SetVelocity(Vector(0,0,750))

    			self:TakePrimaryAmmo(1)

				local effectdata = EffectData()
					effectdata:SetOrigin(tr.Entity:GetPos())


       			if ( SERVER ) then

       				timer.Create("effect" , 0.25 , 3 , function()
       					tr.Entity:EmitSound("launch.mp3", 511)
       					effectdata:SetOrigin(tr.Entity:GetPos())
       					util.Effect( "HelicopterMegaBomb", effectdata )
       				end)
       				timer.Create("effect2" , 1 , 1 , function()
       					util.Effect( "BlueSparks", effectdata )
       					tr.Entity:EmitSound( "blast.mp3", 511)
						tr.Entity:EmitSound( "twinkle.mp3", 511)
       				end)
					timer.Create("timer" , 1 , 1 , function()
					
    					local explode = ents.Create( "env_explosion" )
							explode:SetPos(tr.Entity:GetPos())
							explode:SetOwner()
							explode:Spawn()
							explode:SetKeyValue( "iMagnitude", "220" )
							explode:Fire( "Explode", 0, 0 )

						tr.Entity:SetGravity(1)
    					tr.Entity:SetColor(Color(255,255,255,255))
						tr.Entity:SetVelocity(Vector(0,0,0))

					end)
   				 end
    		end
end

	self:FireBullets(Bullet)
	self:ShootEffects()

	self:EmitSound(ShootSound)
	self.BaseClass.ShootEffects(self)
	self:TakePrimaryAmmo(1)
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	ply:LagCompensation(false)

end

// Right click

function SWEP:SecondaryAttack()
	
	if (not self:CanSecondaryAttack() ) then

		return

	end

    if ( SERVER ) then

    	return

	end
end