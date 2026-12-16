AddCSLuaFile()

SWEP.Author = "PayPaul"
SWEP.PrintName = "Blue Firework"
SWEP.Instructions = [[Left-Click: for Shooting.
Right-Click: to get a click Noise (I could remove it but I like the click Noise :D).]]

SWEP.ViewModel = "models/weapons/c_crossbow.mdl" -- RMH: was v_crossbow (baked HEV hands) with UseHands, so two pairs of hands showed
SWEP.ViewModelFlip = false
SWEP.UseHands = true
SWEP.WorldModel = "models/weapons/w_pist_deagle.mdl"
-- RMH: was `SWEP.SetHoldType = "pistol"`, which replaced the SetHoldType METHOD with a string, so
-- SWEP:Initialize's self:SetHoldType("pistol") errored for every created weapon.
SWEP.HoldType = "pistol"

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
	if SERVER then self.fingerprints = {} end -- RMH: weapon_tttbase:Initialize is not called (per-instance DNA)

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
	if not IsValid(ply) then return end
	local wep = self

	-- RMH: LagCompensation only exists on the server (this is shared, predicted code)
	if SERVER then ply:LagCompensation(true) end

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
					-- RMH: the timers were named "effect", "effect2" and "timer" -- global names shared by every
					-- shot (and by any other addon using those names), so two hits within a second broke each
					-- other. They also used tr.Entity after it could be gone, and the explosion had no owner,
					-- so the kill counted as a world kill (no karma/credit/score for the traitor).
					local victim = tr.Entity
					local tid = "RMH_BlueFirework_" .. victim:EntIndex() .. "_"
       				timer.Create(tid .. "effect" , 0.25 , 3 , function()
						if not IsValid(victim) then return end
       					victim:EmitSound("launch.mp3", 100) -- RMH: level 511 = heard everywhere on the map
       					effectdata:SetOrigin(victim:GetPos())
       					util.Effect( "HelicopterMegaBomb", effectdata )
       				end)
       				timer.Create(tid .. "effect2" , 1 , 1 , function()
						if not IsValid(victim) then return end
       					util.Effect( "BlueSparks", effectdata )
       					victim:EmitSound( "blast.mp3", 140) -- RMH: was 511 (map-wide)
						victim:EmitSound( "twinkle.mp3", 100) -- RMH: was 511
       				end)
					timer.Create(tid .. "timer" , 1 , 1 , function()
						if not IsValid(victim) then return end
					
    					local explode = ents.Create( "env_explosion" )
							explode:SetPos(victim:GetPos())
							explode:SetOwner(IsValid(ply) and ply or game.GetWorld()) -- RMH: attacker for the kill
							explode:Spawn()
							explode:SetKeyValue( "iMagnitude", "220" )
							explode:Fire( "Explode", 0, 0 )

						victim:SetGravity(1)
    					victim:SetColor(Color(255,255,255,255))
						victim:SetVelocity(Vector(0,0,0))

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

	if SERVER then ply:LagCompensation(false) end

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