AddCSLuaFile()


SWEP.PrintName		= "Satchel Charge"

SWEP.Kind = WEAPON_NADE
SWEP.AutoSpawnable = true
SWEP.InLoadoutFor = nil
SWEP.CanBuy = nil
SWEP.LimitedStock = false
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.NoSights = true

SWEP.ViewModelFOV	= 64
SWEP.ViewModelFlip	= false
SWEP.ViewModel		= "models/weapons/grenades/c_tnt.mdl"
SWEP.WorldModel		= "models/weapons/grenades/w_tnt_nowick.mdl"

SWEP.Spawnable		= true
SWEP.AdminOnly		= false

SWEP.Primary.ClipSize		= 0
SWEP.Primary.DefaultClip	= 1
SWEP.Primary.Automatic		= true
SWEP.Primary.Ammo			= "Satchel Charges"
SWEP.Primary.Sound = Sound( "weapons/slam/mine_mode.wav" )

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= true
SWEP.Secondary.Ammo			= "None"

SWEP.Weight			= 0
SWEP.AutoSwitchTo	= false
SWEP.AutoSwitchFrom	= false

SWEP.SCPullPin = 0
SWEP.SCReset = 0

if CLIENT then

	SWEP.Slot				= 3
	SWEP.SlotPos			= 1
	SWEP.DrawAmmo			= true
	SWEP.DrawCrosshair		= true
	SWEP.UseHands           = true
	SWEP.SwayScale			= 1
	SWEP.BobScale			= 1

	surface.CreateFont( "SatchelChargeSelectionFont",  { font = "HalfLife2", size = 64 * ScrH() / 480, weight = 0, antialias = true, additive = true }  )

	function SWEP:DrawWeaponSelection( x, y, w, h, alpha )
		
		surface.SetFont( "SatchelChargeSelectionFont" )
		
		local Size1, Size2 = surface.GetTextSize( "o" )
		
		surface.SetTextColor( 255, 255, 255, 255 )
		surface.SetTextPos( x + w / 2 - Size1 / 2, y + h / 2 - Size2 / 2 )
		surface.DrawText( "o" )
		
	end

	function SWEP:PrintWeaponInfo( x, y, alpha )

		return true

	end

end

function SWEP:Initialize()

	self:SetHoldType( "Slam" )
	
	self.SCPullPin = 0
	self.SCReset = 0

end

function SWEP:Deploy()

	local own = self.Owner
	
	self:SendWeaponAnim( ACT_VM_DRAW )
	
	self:SetNextPrimaryFire( CurTime() + 1 )
	self:SetNextSecondaryFire( CurTime() + 1 )
	
	self:SetHoldType( "Slam" )
	
	self.SCPullPin = 0
	self.SCReset = 0
	
	if timer.Exists( "weapon_idle" .. self:EntIndex() ) then timer.Remove( "weapon_idle" .. self:EntIndex() ) end
	
	timer.Create( "weapon_idle" .. self:EntIndex(), 1.1, 1, function()
	
		if self:IsValid() and own:IsValid() and own:GetActiveWeapon() == self then
		
			self:SendWeaponAnim( ACT_VM_IDLE )
		
		end
		
	end )
	
	return true
	
end

function SWEP:Holster()

	self.SCPullPin = 0
	self.SCReset = 0
	
	return true
	
end

function SWEP:PrimaryAttack()

	local own = self.Owner
	
	if own:GetAmmoCount( self.Primary.Ammo ) <= 0 or self.SCPullPin > 0 then return end
	
	if timer.Exists( "weapon_idle" .. self:EntIndex() ) then timer.Remove( "weapon_idle" .. self:EntIndex() ) end

	self.SCPullPin = 1
	self.SCReset = CurTime() + 2

	self:SetHoldType( "duel" )
	
	self:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
	self:EmitSound( self.Primary.Sound )
	
	self:SetNextPrimaryFire( CurTime() + 2 )
	self:SetNextSecondaryFire( CurTime() + 2 )

end

local function PhysCollideCallback( ent, data )
	if data.Speed > 50 then
		ent:EmitSound( "Weapon_C4.PickUp", math.random( 5, 25 ), math.random( 80, 120 ) )
	end
end


function SWEP:SecondaryAttack()
	return false
end

-- RMH: this weapon is not based on weapon_tttbase, so its reserve ammo stayed with the dropper and a
-- dropped/death-dropped satchel gave 0 ammo (Think then stripped it at once). Carry the ammo along.
function SWEP:PreDrop(death_drop)
	local own = self.Owner
	if SERVER and IsValid(own) then
		local ammo = own:GetAmmoCount(self.Primary.Ammo)
		if ammo > 0 then
			own:RemoveAmmo(ammo, self.Primary.Ammo)
			self.RMH_StoredAmmo = (self.RMH_StoredAmmo or 0) + ammo
		end
	end
end

-- RMH: TTT's GM:DoPlayerDeath calls wep:DampenDrop() on every weapon; weapon_base has none, so dying
-- with a satchel errored there (copied from weapon_tttbase)
function SWEP:DampenDrop()
	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:SetVelocityInstantaneous(Vector(0, 0, -75) + phys:GetVelocity() * 0.001)
		phys:AddAngleVelocity(phys:GetAngleVelocity() * -0.99)
	end
end

function SWEP:Equip(newowner)
	if SERVER and IsValid(newowner) and (self.RMH_StoredAmmo or 0) > 0 then
		newowner:GiveAmmo(self.RMH_StoredAmmo, self.Primary.Ammo, true)
		self.RMH_StoredAmmo = 0
	end
end


function SWEP:Reload()
	return false
end


function SWEP:Think()

	local own = self.Owner
	if not IsValid(own) then return end -- RMH

	local h = self.SCPullPin
	
	if own:GetAmmoCount( self.Primary.Ammo ) <= 0 and SERVER then
	
		own:StripWeapon( self:GetClass() )
		
		return
		
	end
	
	if h > 0 then
	
		self:SetNextPrimaryFire( CurTime() + 0.11 )
		self:SetNextSecondaryFire( CurTime() + 0.11 )
		
		if h == 1 and self.SCReset < CurTime() and self.SCReset > 0 and !own:KeyDown( IN_ATTACK ) then
			
			self:SendWeaponAnim( ACT_VM_DRAW )
			own:RemoveAmmo( 1, self.Primary.Ammo )
			own:SetAnimation( PLAYER_ATTACK1 )
			
			self.SCPullPin = 2
			self.SCReset = CurTime() + 0.5
			
			self.Weapon:EmitSound( "npc/turret_floor/click1.wav", 65, math.random( 100, 105 ) )
			
			if SERVER then
			
				local tr = util.TraceLine( {
				
					start = own:GetShootPos(),
					endpos = own:GetShootPos() + own:GetAimVector() * 75,
					filter = own,
					mask = MASK_SHOT_HULL
					
				} )
				
				local g = ents.Create( "prop_physics" )
				g:SetPos( own:GetShootPos() + own:EyeAngles():Forward()*10 - own:EyeAngles():Up()*2 )
				g:SetAngles( own:EyeAngles() - Angle( 90, 0, 0 ) )
				g:SetOwner( own )
				g:SetModel( self.WorldModel )
				g:SetNoDraw( true )
				g:SetRenderMode( RENDERMODE_NONE )
				g:Spawn()
				g:SetMaxHealth( 20 )
				g:SetHealth( g:GetMaxHealth() )
				g:SetNWBool( "TTTSatchelCharge", true )
				g:AddCallback( "PhysicsCollide", PhysCollideCallback ) -- Add Callback for sounds
				g:GetPhysicsObject():AddGameFlag( FVPHYSICS_NO_IMPACT_DMG )
				g:GetPhysicsObject():AddGameFlag( FVPHYSICS_NO_NPC_IMPACT_DMG )
				g:GetPhysicsObject():AddGameFlag( FVPHYSICS_NO_PLAYER_PICKUP )
				g:SetPhysicsAttacker( own )
				g:CallOnRemove( "SatchelChargeGetExplode", function( g )
					-- RMH: no explosion when removed by the round's map cleanup
					if g.RMH_NoExplode then return end
				
					local explo = ents.Create( "env_explosion" )
					explo:SetPos( g:GetPos() )
					explo:SetKeyValue( "iMagnitude", "500" )
					explo:SetKeyValue( "iRadiusOverride", "400" )
					explo:SetKeyValue( "DamageForce", "50000" )
					explo:SetKeyValue( "spawnflags", 256 + 4096 )
					explo:Fire( "Explode" )
					explo:SetNWBool( "TTTSatchelCharge", true )
					explo:SetNWBool( "TTTSatchelChargeExplode", true )
					explo:Spawn()
					explo:SetOwner( g.Owner )
					
					local ar2ex = ents.Create( "env_ar2explosion" )
					ar2ex:SetPos( g:GetPos() )
					ar2ex:SetOwner( g.Owner )
					ar2ex:Spawn()
					ar2ex:Fire( "Explode" )
			
					
					timer.Create( "SatchelChargeEmitSound" .. explo:EntIndex(), 0.05, 1, function()
					
						if explo:IsValid() then
					
							explo:EmitSound( "explode_" .. math.random( 1, 5 ) )
						
						end
						
					end )
				
					g:StopSound( "Weapon_FlareGun.Burn" )
				
				end )
				
				g.scgt = ents.Create( "prop_dynamic" )
				g.scgt:SetPos( g:GetPos() )
				g.scgt:SetAngles( g:GetAngles() )
				g.scgt:SetModel( "models/weapons/grenades/w_tnt.mdl" )
				g.scgt:SetOwner( g )
				g.scgt:SetParent( g )
				g.scgt:SetNotSolid( true )
				g.scgt:Spawn()
				g.scgt:SetSequence( "w_tnt_wick" )
				g.scgt:SetPlaybackRate( 1 )
				
				g.scwi = ents.Create( "env_flare" )
				g.scwi:SetPos( g.scgt:GetAttachment( g.scgt:LookupAttachment( "wick" ) ).Pos )
				g.scwi:SetAngles( g.scgt:GetAttachment( g.scgt:LookupAttachment( "wick" ) ).Ang )
				g.scwi:SetOwner( g )
				g.scwi:SetParent( g.scgt, 1 )
				g.scwi:SetNotSolid( true )
				g.scwi:SetKeyValue( "Scale", 1 )
				g.scwi:SetKeyValue( "SpawnFlags", 2 + 4 )
				g.scwi:SetModelScale( g.scwi:GetModelScale()*0.01 )
				g.scwi:Spawn()
			
				timer.Create( "SatchelChargeThink" .. g:EntIndex(), 0.05, 400, function()
				
					if g:IsValid() then
					
						if g.scgt and g.scgt:IsValid() then
							
							if g:WaterLevel() > 1 then
							
								if g.scwi and g.scwi:IsValid() then
									g.scwi:Input("Die") -----should make the flare fizzle out, test it
									--g.scwi:Remove()
									
								end
							
								timer.Remove( "TTTSatchelChargeTimer" .. g:EntIndex() )

								g.scgt:SetPlaybackRate( 0 )
								
								g:SetNWBool( "SatchelChargeWontExplode", true )
								
								g:StopSound( "Weapon_FlareGun.Burn" )
								
								constraint.RemoveAll( g )
							
							end
						
						else
						
							timer.Remove( "TTTSatchelChargeTimer" .. g:EntIndex() )
							
							g:Remove()
						
						end
					
					else
					
						timer.Remove( "SatchelChargeSpark" .. g:EntIndex() )
					
					end
					
				end )
				
				timer.Create( "TTTSatchelChargeTimer" .. g:EntIndex(), 20, 1, function()
				
					if g:IsValid() then
						
						g:Remove()
					
					end
					
				
				end )
				
				if tr.Hit then
				
					if tr.Entity and tr.Entity:IsValid() then
					
						if !tr.Entity:IsNPC() and !tr.Entity:IsPlayer() then
						
							g:SetPos( tr.HitPos + tr.HitNormal )
							g:SetAngles( ( tr.HitNormal ):Angle() - Angle( 90, 0, 0 ) )
							constraint.Weld( g, tr.Entity, 0, 0, 0, true, false )
							
							g:EmitSound( "npc/roller/blade_cut.wav", 65, math.random( 100, 105 ) )
						
						else
						
							g:GetPhysicsObject():SetVelocity( own:EyeAngles():Forward()*100 + own:EyeAngles():Up()*50 )
						
						end
					
					else
					
						g:SetPos( tr.HitPos + tr.HitNormal )
						g:SetAngles( ( tr.HitNormal ):Angle() - Angle( 90, 0, 0 ) )
						constraint.Weld( g, Entity( 0 ), 0, 0, 0, true, false )

						g:EmitSound( "npc/roller/blade_cut.wav", 65, math.random( 90, 95 ) )
						
					end
					
				else
				
					g:GetPhysicsObject():SetVelocity( own:EyeAngles():Forward()*100 + own:EyeAngles():Up()*50 )
				
				end
				
				g:EmitSound( "Weapon_FlareGun.Burn" )
			
			end
			
			self:SetNextPrimaryFire( CurTime() + self:SequenceDuration() )
			self:SetNextSecondaryFire( CurTime() + self:SequenceDuration() )
			
			return
			
		end
		
		if h == 2 and self.SCReset < CurTime() then

			if SERVER then self:SetHoldType( "Slam" ) end
			
			self.SCPullPin = 0
			self.SCReset = 0
			
			if timer.Exists( "weapon_idle" .. self:EntIndex() ) then timer.Remove( "weapon_idle" .. self:EntIndex() ) end
			
			timer.Create( "weapon_idle" .. self:EntIndex(), 0.1, 1, function()
			
				if self:IsValid() and own:IsValid() and own:GetActiveWeapon() == self then
				
					self:SendWeaponAnim( ACT_VM_IDLE )
				
				end
				
			end )
			
			self:SetNextPrimaryFire( CurTime() + 0.25 )
			self:SetNextSecondaryFire( CurTime() + 0.25 )
			
		end
	
	end

end

function SWEP:CustomAmmoDisplay()

	self.AmmoDisplay = self.AmmoDisplay or {}
	self.AmmoDisplay.Draw = true
	self.AmmoDisplay.PrimaryClip = self.Owner:GetAmmoCount( self.Primary.Ammo )

	return self.AmmoDisplay

end

if CLIENT then

	-- RMH: created lazily (ClientsideModel at file load can fail / be cleaned up, then every draw errored)
	local WorldModel
	-- RMH perf: constant hand offsets (were a new Vector/Angle on every draw); LocalToWorld does not modify them
	local WM_OFFSET_VEC, WM_OFFSET_ANG = Vector( 2, -4, 2 ), Angle( -90, 0, 0 )

	function SWEP:DrawWorldModel()
	
		local own = self.Owner

		if not IsValid( WorldModel ) then
			WorldModel = ClientsideModel( "models/weapons/grenades/w_tnt_nowick.mdl" )
			if not IsValid( WorldModel ) then self:DrawModel() return end
			WorldModel:SetSkin( 1 )
			WorldModel:SetNoDraw( true )
		end
		
		if ( self.FixWorldModel ) then
		
			self:DoFixWorldModel()
			
		end

		if ( IsValid( own ) ) then
		
			-- RMH: fall back to the plain model when the owner's model has no right-hand bone (it drew nothing)
			local boneid = own:LookupBone( "ValveBiped.Bip01_R_Hand" )
			local matrix = boneid and own:GetBoneMatrix( boneid )
			if !matrix then self:DrawModel() return end

			local offsetVec = WM_OFFSET_VEC
			local offsetAng = WM_OFFSET_ANG

			local newPos, newAng = LocalToWorld( offsetVec, offsetAng, matrix:GetTranslation(), matrix:GetAngles() )

			-- RMH: `if not att == nil` was always false, so the position was never set; the one shared model was
			-- also parented to whichever owner drew last. Place it on the hand bone each draw instead.
			WorldModel:SetPos( newPos )
			WorldModel:SetAngles( newAng )
			WorldModel:SetupBones()
			
			WorldModel:DrawModel()
			
		else

			self:DrawModel()
			
		end
		
	end
	
end