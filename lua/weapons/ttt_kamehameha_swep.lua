-- TTT VALUES
SWEP.PrintName			= "Kamehameha"
SWEP.Author             = "Lord Hamster"
SWEP.Base 				= TTT and "weapon_tttbase" or "weapon_base"
SWEP.Instructions       = "OVER 9000!!!"
SWEP.Kind 				= WEAPON_EQUIP1
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.LimitedStock 		= true
SWEP.InLoadoutFor 		= nil
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.AutoSpawnable = false
SWEP.HoldType = "normal"
SWEP.UseHands = true


--
SWEP.AdminSpawnable		= true
SWEP.ViewModelFlip = false
SWEP.ViewModel			= Model("models/weapons/kamehameha_viewmodel.mdl")
SWEP.WorldModel			= Model("models/weapons/kamehameha_viewmodel.mdl")
SWEP.ShowViewModel = true
SWEP.ShowWorldModel = false
SWEP.FiresUnderwater = true



--
SWEP.Primary.Damage         = 50
SWEP.Primary.ClipSize         	= 50 
SWEP.Primary.DefaultClip    	= 50
SWEP.Primary.Automatic         	= false
SWEP.Primary.Ammo         	= "none"
SWEP.Primary.Force		= 1000
SWEP.Primary.Cone		= 0.0001
SWEP.Primary.Delay = 50
--
SWEP.Weight				= 5
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false
--
SWEP.Slot				= 1
SWEP.SlotPos			= 1
SWEP.DrawAmmo			= false
SWEP.DrawCrosshair		= true

util.PrecacheModel( SWEP.ViewModel )
util.PrecacheModel( SWEP.WorldModel )
--

   SWEP.Icon = "vgui/ttt/icon_kamehameha_ttt" -- RMH: lowercase path
   SWEP.Slot = 6 -- RMH: was 2 (heavy slot); Kind is WEAPON_EQUIP1
   SWEP.Category  = "Other"
SWEP.EquipMenuData = {
      type  = "item_weapon",
      name  = "Kamehameha",
      desc  = "Over 9000. Freezes the Traitor when firing. Watch out for the blast!"
   };


if SERVER then
	-- RMH: paths need the materials/ and sound/ prefixes (workshop 1599710095 is also added in sv_resources)
	resource.AddFile("materials/effect_texture/kamehameha_beam.vmt")
	resource.AddFile("materials/effect_texture/beampact.vmt")
	resource.AddFile("materials/vgui/ttt/icon_kamehameha_ttt.vmt")
	resource.AddFile("sound/weapons/shoot/kamehame.wav")
	resource.AddFile("sound/weapons/shoot/ha.wav")
	resource.AddFile("sound/weapons/explosion/dbzexplosion.wav")
end

function SWEP:IsEquipment() return false end

function SWEP:ShouldDropOnDie()
	return false
end

function SWEP:Initialize()
self.addhp = 0
self.timehp = 0
	self:SetWeaponHoldType( "normal" )
end

function SWEP:DoImpactEffect( trace, damageType )
	local effects = EffectData()
  effects:SetOrigin(trace.HitPos + Vector( math.Rand( -0.5, 0.5 ), math.Rand( -0.5, 0.5 ), math.Rand( -0.5, 0.5 ) ))
  effects:SetScale(0.35)--0.35
  effects:SetRadius(30)
  effects:SetMagnitude(3)
  effects:SetAngles(Angle(0,90,0))	
  util.Effect( "none", effects )
  return true
end
function SWEP:SecondaryAttack()end

function SWEP:Think()	
end

-- RMH: rewritten for multiplayer, same timings and damage. The old version used the
-- global timers "timerUnFreezePlayer"/"FinalHA"/"Beam" (two users overwrote each other),
-- ran Freeze on the client, errored when the weapon or owner went away mid-beam (and
-- left the owner frozen), could be re-fired during the 3.4 s charge, and credited the
-- blast to the weapon instead of the player.
function SWEP:PrimaryAttack()
	local ply = self.Owner
	if not IsValid(ply) then return end
	if (self.Weapon:Clip1() < 50) or self.RMH_Charging then return end

	self:SetNextPrimaryFire( CurTime() + 6 )
	self.Weapon:SendWeaponAnim( ACT_VM_SECONDARYATTACK )
	if CLIENT then return end

	self.RMH_Charging = true
	-- RMH: the shouts were played to every player as a non-positional UI sound ("play" concommand); they
	-- now come from the shooter, loud enough to carry far. Emitted outside prediction (next tick) so the
	-- shooter hears it too.
	timer.Simple( 0, function()
		if IsValid(ply) then ply:EmitSound( "weapons/shoot/kamehame.wav", 110, 100, 1, CHAN_VOICE ) end
	end )

	local idx = self:EntIndex()
	local beamName = "RMH_KameBeam_" .. idx
	-- stig's TTT Tweaks and Fixes wraps this function (SWEP.OldPrimaryAttack), removes the
	-- global "FinalHA" timer and fires its own beam. Keep that name while the wrapper is
	-- active so the beam can't fire twice.
	local chargeName = self.OldPrimaryAttack and "FinalHA" or ("RMH_KameCharge_" .. idx)

	timer.Create( "RMH_KameUnfreeze_" .. idx, 4.9, 1, function()
		if IsValid(ply) then ply:Freeze(false) end
		if IsValid(self) then self.RMH_Charging = nil end
	end)

	timer.Create( chargeName, 3.4, 1, function()
		if not IsValid(self) or not IsValid(ply) or not ply:Alive() or self.Owner ~= ply then return end
		ply:Freeze(true)
		ply:EmitSound( "weapons/shoot/ha.wav", 110, 100, 1, CHAN_VOICE ) -- RMH: see above
		local tick = 0
		timer.Create( beamName, 0.010, 50, function()
			if not IsValid(self) or not IsValid(ply) or not ply:Alive() then
				timer.Remove(beamName)
				if IsValid(ply) then ply:Freeze(false) end
				return
			end
			--
			local bullet = {}
			bullet.Src 	= ply:GetShootPos()
			bullet.Dir 	= ply:GetAimVector()
			bullet.Spread 	= Vector(0, 0, 0)
			bullet.Num = 1
			bullet.Tracer = 1//2
			bullet.Damage	= 30
			bullet.TracerName = "kamebeam"
			self:TakePrimaryAmmo(1)
			ply:FireBullets(bullet)
			--
			local effects = EffectData()
			local trace = ply:GetEyeTrace()
			--
			effects:SetOrigin(trace.HitPos +
			Vector( math.Rand(-0.5, 0.5),
			math.Rand(-0.5, 0.5),
			math.Rand(-0.5, 0.5 )))
			---
			effects:SetScale(10)
			effects:SetRadius(200)
			effects:SetMagnitude(3.1)
			effects:SetAngles(Angle(0,90,0))
			--
			util.Effect( "beampact", effects )
			util.BlastDamage(self, ply, trace.HitPos, 200, 170)
			-- RMH: was a 4 s explosion at sound level 180 (map-wide) on every one of the 50 ticks (50 copies
			-- stacked in half a second); now every 10th tick at gunfire level
			tick = tick + 1
			if tick % 10 == 1 then sound.Play("weapons/explosion/dbzexplosion.wav", trace.HitPos, 140) end
		end)
	end)
end

function SWEP:OnRemove()
	-- RMH: stop the charge/beam if the weapon goes away (the unfreeze timer still runs)
	if SERVER then
		local idx = self:EntIndex()
		timer.Remove("RMH_KameCharge_" .. idx)
		timer.Remove("RMH_KameBeam_" .. idx)
	end
end
 
function SWEP:Deploy()
self.Weapon:SendWeaponAnim( ACT_VM_DRAW )
return true;
end

function SWEP:Holster()
return true;
end


function SWEP:OnDrop()
	self:Remove()
end