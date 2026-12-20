

TYPE_BLUE = 1
TYPE_ORANGE = 2

PORTAL_HEIGHT = 110
PORTAL_WIDTH = 68

local limitPickups = CreateConVar("portal_limitcarry", 0, {FCVAR_ARCHIVE, FCVAR_SERVER_CAN_EXECUTE,FCVAR_REPLICATED}, "Whether to limit the Portalgun to pickup certain props from the Portal game.")

local ballSpeed, useNoBalls
-- RMH: Portal-style "no portals on metal" made the gun fail on a large share of TTT map surfaces (most maps use
-- metal textures freely), which looked like the gun randomly not working. On by default; 0 = the old rule.
local cvMetal = CreateConVar("portal_allow_metal", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED},
	"Allow portals on metal surfaces (1 = yes, 0 = Portal's rule: no portals on metal)", 0, 1)
if ( SERVER ) then
        AddCSLuaFile( "shared.lua" )
        SWEP.Weight                     = 4
        SWEP.AutoSwitchTo               = false
        SWEP.AutoSwitchFrom             = false
		ballSpeed = CreateConVar("portal_projectile_speed", 3500, {FCVAR_NOTIFY,FCVAR_ARCHIVE,FCVAR_REPLICATED,FCVAR_SERVER_CAN_EXECUTE}, "The speed that portal projectiles travel.")
		--useNoBalls = CreateConVar("portal_instant", 0, {FCVAR_NOTIFY,FCVAR_ARCHIVE,FCVAR_REPLICATED,FCVAR_SERVER_CAN_EXECUTE}, "<0|1> Make portals create instantly and don't use the projectile.")
end

if ( CLIENT ) then
        SWEP.WepSelectIcon = surface.GetTextureID("weapons/portalgun_inventory")
        SWEP.PrintName          = "Portal Gun"
        SWEP.Author             = "Bobblehead / Matsilagi  Edited by RustyPrime for TTT"
        SWEP.Contact            = ""
        SWEP.Purpose            = "Shoot Linked Portals"
        SWEP.ViewModelFOV       = "54"
        SWEP.Instructions       = ""
        SWEP.Slot = 3
        SWEP.Slotpos = 1
        SWEP.CSMuzzleFlashes    = false

		game.AddParticles("particles/wip_muzzle.pcf")
		PrecacheParticleSystem("portalgun_muzzleflash_fp") -- RMH: the .pcf names it in lower case (the upper-case name logged "unknown particle system")

        -- function SWEP:DrawWorldModel()
                -- if ( RENDERING_PORTAL or RENDERING_MIRROR or GetViewEntity() != LocalPlayer() ) then
                        -- self.Weapon:DrawModel()
                -- end
        -- end

end

----------------------------Shit Used for TTT-------------------------
SWEP.Base 				= "weapon_tttbase"
SWEP.Kind 				= WEAPON_EQUIP2
SWEP.CanBuy 				= { ROLE_DETECTIVE }
SWEP.Gun      			= ("ttt_weapon_portalgun")
SWEP.InLoadoutFor 			= nil
SWEP.LimitedStock 			= false
SWEP.AllowDrop 				= true
SWEP.IsSilent 				= true
SWEP.NoSights 				= false
SWEP.AutoSpawnable 			= false
SWEP.Icon 				= "VGUI/ttt/portalgun.png"

-----------------------------------------------------------------------


CreateClientConVar("portal_vm",0)

SWEP.HoldType                   = "crossbow"

SWEP.EnableIdle				= false

SWEP.BobScale = 0
SWEP.SwayScale = 0

SWEP.HoldenProp			= false
SWEP.NextAllowedPickup	= 0
SWEP.UseReleased		= true
SWEP.PickupSound		= nil
local pickable 			= {
	'models/props/metal_box.mdl',
	'models/props/futbol.mdl',
	'models/props/sphere.mdl',
	'models/props/metal_box_fx_fizzler.mdl',
	'models/props/turret_01.mdl',
	'models/props/reflection_cube.mdl',
	'npc_turret_floor',
	'npc_manhack',
	'models/props/radio_reference.mdl',
	'models/props/security_camera.mdl',
	'models/props/security_camera_prop_reference.mdl',
	'models/props_bts/bts_chair.mdl',
	'models/props_bts/bts_clipboard.mdl',
	'models/props_underground/underground_weighted_cube.mdl',
	'models/XQM/panel360.mdl',
	'models/props_bts/glados_ball_reference.mdl'
}

local BobTime = 0
local BobTimeLast = CurTime()

local SwayAng = nil
local SwayOldAng = Angle()
local SwayDelta = Angle()

--Holy shit more hold types (^_^)  <- That face is fucking gay, why do I use it..

local ActIndex = {}
	ActIndex[ "pistol" ] 		= ACT_HL2MP_IDLE_PISTOL
	ActIndex[ "smg" ] 			= ACT_HL2MP_IDLE_SMG1
	ActIndex[ "grenade" ] 		= ACT_HL2MP_IDLE_GRENADE
	ActIndex[ "ar2" ] 			= ACT_HL2MP_IDLE_AR2
	ActIndex[ "shotgun" ] 		= ACT_HL2MP_IDLE_SHOTGUN
	ActIndex[ "rpg" ]	 		= ACT_HL2MP_IDLE_RPG
	ActIndex[ "physgun" ] 		= ACT_HL2MP_IDLE_PHYSGUN
	ActIndex[ "crossbow" ] 		= ACT_HL2MP_IDLE_CROSSBOW
	ActIndex[ "melee" ] 		= ACT_HL2MP_IDLE_MELEE
	ActIndex[ "slam" ] 			= ACT_HL2MP_IDLE_SLAM
	ActIndex[ "normal" ]		= ACT_HL2MP_IDLE
	ActIndex[ "passive" ]		= ACT_HL2MP_IDLE_PASSIVE
	ActIndex[ "fist" ]			= ACT_HL2MP_IDLE_FIST
	ActIndex[ "knife" ]			= ACT_HL2MP_IDLE_KNIFE


-- /*---------------------------------------------------------
   -- Name: SetWeaponHoldType
   -- Desc: Sets up the translation table, to translate from normal
			-- standing idle pose, to holding weapon pose.
-------------------------------------------------------*/
-- function SWEP:SetWeaponHoldType( t )

	-- local index = ActIndex[ t ]

	-- if (index == nil) then
		-- Msg( "SWEP:SetWeaponHoldType - ActIndex[ \""..t.."\" ] isn't set!\n" )
		-- return
	-- end

	-- self.ActivityTranslate = {}
	-- self.ActivityTranslate [ ACT_HL2MP_IDLE ] 					= index
	-- self.ActivityTranslate [ ACT_HL2MP_WALK ] 					= index+1
	-- self.ActivityTranslate [ ACT_HL2MP_RUN ] 					= index+2
	-- self.ActivityTranslate [ ACT_HL2MP_IDLE_CROUCH ] 			= index+3
	-- self.ActivityTranslate [ ACT_HL2MP_WALK_CROUCH ] 			= index+4
	-- self.ActivityTranslate [ ACT_HL2MP_GESTURE_RANGE_ATTACK ] 	= index+5
	-- self.ActivityTranslate [ ACT_HL2MP_GESTURE_RELOAD ] 		= index+6
	-- self.ActivityTranslate [ ACT_HL2MP_JUMP ] 					= index+7
	-- self.ActivityTranslate [ ACT_RANGE_ATTACK1 ] 				= index+8
	-- -- if SERVER then
		-- -- self:SetupWeaponHoldTypeForAI( t )
	-- -- end

-- end

-- Default hold pos is the pistol
-- SWEP:SetWeaponHoldType( SWEP.HoldType )


SWEP.Category = "Aperture Science"

SWEP.Spawnable                  = true
SWEP.AdminSpawnable             = true

SWEP.ViewModel                  = "models/weapons/portalgun/v_portalgun.mdl"
SWEP.WorldModel                 = "models/weapons/portalgun/w_portalgun_hl2.mdl"

SWEP.ViewModelFlip              = false

SWEP.Drawammo = false
SWEP.DrawCrosshair = true

SWEP.ShootOrange        = Sound( "weapons/portalgun/portalgun_shoot_red1.wav" )
SWEP.ShootBlue        = Sound( "weapons/portalgun/portalgun_shoot_blue1.wav" )
-- SWEP.ShootOrange        = Sound( "Weapon_Portalgun.fire_red" )
-- SWEP.ShootBlue          = Sound( "Weapon_Portalgun.fire_blue" )
SWEP.Delay                      = .5

SWEP.Primary.ClipSize           = -1
SWEP.Primary.DefaultClip        = -1
SWEP.Primary.Automatic          = false
SWEP.Primary.Ammo                       = "none"

SWEP.Secondary.ClipSize         = -1
SWEP.Secondary.DefaultClip      = -1
SWEP.Secondary.Automatic        = true
SWEP.Secondary.Ammo                     = "none"

SWEP.RunBob = 0.5
SWEP.RunSway = 2.0

SWEP.HasOrangePortal = false
SWEP.HasBluePortal = false

//local PortalGunVM = {}
//PortalGunVM[1] = {vm = "models/weapons/portalgun/v_portalgun.mdl", wm = "models/weapons/portalgun/w_portalgun_hl2.mdl"}
//PortalGunVM[2] = {vm = "models/weapons/portalgun/v_portalgun_def.mdl", wm = "models/weapons/portalgun/w_portalgun_hl2.mdl"}
//PortalGunVM[3] = {vm = "models/weapons/portalgun/v_portalgun_pb.mdl", wm = "models/weapons/portalgun/w_portalgun_hl2.mdl"}
//PortalGunVM[4] = {vm = "models/weapons/portalgun/v_portalgun_f22.mdl", wm = "models/weapons/portalgun/w_portalgun_hl2.mdl"}
//PortalGunVM[5] = {vm = "models/weapons/portalgun/v_portalgun_p1.mdl", wm = "models/weapons/portalgun/w_portalgun_hl2.mdl"}

//local GetCVN = GetConVarNumber

function SWEP:Initialize()

		self:SetDeploySpeed( 1 )

	if CLIENT then
		self.Weapon:SetNetworkedInt("LastPortal",0,true)
		self:SetWeaponHoldType( self.HoldType )


		-- Create a new table for every weapon instance
		self.VElements = table.FullCopy( VElements )
		self.WElements = table.FullCopy( WElements )

		-- init view model bone build function
		if IsValid(self.Owner) then
			local vm = self.Owner:GetViewModel()
			if IsValid(vm) then
				self:ResetBonePositions(vm)

				-- Init viewmodel visibility
				if (self.ShowViewModel == nil or self.ShowViewModel) then
					vm:SetColor(Color(255,255,255,255))
				else
					-- we set the alpha to 1 instead of 0 because else ViewModelDrawn stops being called
					vm:SetColor(Color(255,255,255,1))
					-- ^ stopped working in GMod 13 because you have to do Entity:SetRenderMode(1) for translucency to kick in
					-- however for some reason the view model resets to render mode 0 every frame so we just apply a debug material to prevent it from drawing
					vm:SetMaterial("Debug/hsv")
				end
			end
		end


	else

		self.Weapon:SetNetworkedInt("LastPortal",0,true)
        self:SetWeaponHoldType( self.HoldType )
		-- RMH: per-instance DNA fingerprints (weapon_tttbase:Initialize is not called here,
		-- otherwise every portal gun shares weapon_tttbase's class-level fingerprints table).
		self.fingerprints = {}

	end
end

if SERVER then
	util.AddNetworkString( 'PORTALGUN_PICKUP_PROP' )

	-- RMH: the class is ttt_weapon_portalgun (was 'weapon_portalgun', so this never matched).
	hook.Add( 'AllowPlayerPickup', 'PortalPickup', function( ply, ent )
		if IsValid( ply:GetActiveWeapon() ) and IsValid( ent ) and ply:GetActiveWeapon():GetClass() == 'ttt_weapon_portalgun' then --and (table.HasValue( pickable, ent:GetModel() ) or table.HasValue( pickable, ent:GetClass() )) then
			return false
		end
	end )
end

-- RMH: this ran for EVERY player every tick and wrote fields onto whatever weapon they held
-- (or onto NULL for spectators/dead players with no active weapon -> Lua errors). Only touch
-- portal guns, skip players without a valid weapon.
hook.Add("Think", "Portalgun Holding Item", function()
	for _, v in player.Iterator() do
		local wep = v:GetActiveWeapon()
		if IsValid( wep ) and wep:GetClass() == "ttt_weapon_portalgun" then
			if v:KeyDown(IN_USE) then
				if wep.NextAllowedPickup and wep.NextAllowedPickup < CurTime() then
					if wep.UseReleased then
						wep.UseReleased = false
						if IsValid( wep.HoldenProp ) then
							wep:OnDroppedProp()
						end
					end
				end
			else
				wep.UseReleased = true
			end
		end
	end
end)

function SWEP:Think()

	-- -- HOLDING FUNC

	if SERVER then
		if IsValid(self.HoldenProp) and (!self.HoldenProp:IsPlayerHolding() or self.HoldenProp.Holder != self.Owner) then
			self:OnDroppedProp()
		elseif self.HoldenProp and not IsValid(self.HoldenProp) then
			self:OnDroppedProp()
		end
		if self.Owner:KeyDown( IN_USE ) and self.UseReleased then
			self.UseReleased = false
			if self.NextAllowedPickup < CurTime() and !IsValid(self.HoldenProp) then

				local ply = self.Owner
				self.NextAllowedPickup = CurTime() + 0.4
				local tr = util.TraceLine( {
					start = ply:EyePos(),
					endpos = ply:EyePos() + ply:GetForward() * 150,
					filter = ply
				} )

				--PICKUP FUNC
				if IsValid( tr.Entity ) then
					if tr.Entity.isClone then tr.Entity = tr.Entity.daddyEnt end
					local entsize = ( tr.Entity:OBBMaxs() - tr.Entity:OBBMins() ):Length() / 2
					if entsize > 45 then return end
					if !IsValid( self.HoldenProp ) and tr.Entity:GetMoveType() != 2 then
						if !self:PickupProp( tr.Entity ) then
							self:EmitSound( 'weapons/physcannon/physcannon_dryfire.wav' ) -- RMH: Portal 2 sound isn't shipped
							self:SendWeaponAnim( ACT_VM_DRYFIRE )
						end
					end
				end

				--PICKUP THROUGH PORTAL FUNC
				--TODO

			end
		end
	end

	//local curVM = GetConVarNumber("portal_vm")

	//if curVM != self.CurVM then
		//local getModelTab = PortalGunVM[curVM]
		//self.Owner:GetViewModel():SetModel(getModelTab.vm)
		//self.WorldModel = getModelTab.wm
	//end


	//self.CurVM = curVM

	if CLIENT and self.EnableIdle then return end
	if self.idledelay and CurTime() > self.idledelay then
		self.idledelay = nil
		self:SendWeaponAnim(ACT_VM_IDLE)
	end

end

function SWEP:PickupProp( ent )
	if !limitPickups:GetBool() or ( table.HasValue( pickable, ent:GetModel() ) or table.HasValue( pickable, ent:GetClass() ) )then
		if self.Owner:GetGroundEntity() == ent then return false end

		--Take it from other players.
		-- RMH: the holder may have switched away from the portal gun; only call OnDroppedProp on a portal gun.
		if ent:IsPlayerHolding() and ent.Holder and ent.Holder:IsValid() then
			local hw = ent.Holder:GetActiveWeapon()
			if IsValid( hw ) and hw.OnDroppedProp then hw:OnDroppedProp() end
		end

		self.HoldenProp = ent
		ent.Holder = self.Owner

		--Rotate it first
		local angOffset = hook.Call("GetPreferredCarryAngles",GAMEMODE,ent)
		if angOffset then
			ent:SetAngles(self.Owner:EyeAngles() + angOffset)
		end

		--Pick it up.
		self.Owner:PickupObject(ent)

		-- RMH: v_portalgun has no ACT_VM_DEPLOY; its pick-up animation is ACT_VM_PICKUP (released with ACT_VM_RELEASE)
		self:SendWeaponAnim( ACT_VM_PICKUP )

		if SERVER then
			net.Start( 'PORTALGUN_PICKUP_PROP' )
				net.WriteEntity( self )
				net.WriteEntity( ent )
			net.Send( self.Owner )
		end
		return true
	end
	return false
end

function SWEP:OnDroppedProp()
	if not self.HoldenProp then return end
	-- RMH: owner can be gone (weapon dropped / owner died); HoldenProp can be NULL.
	local owner = self:GetOwner()
	if IsValid( owner ) then self:SendWeaponAnim(ACT_VM_RELEASE) end
	if SERVER and IsValid( owner ) then
		owner:DropObject()
	end
	if IsValid( self.HoldenProp ) then self.HoldenProp.Holder = nil end
	self.HoldenProp = nil
	if SERVER and IsValid( owner ) then
		net.Start( 'PORTALGUN_PICKUP_PROP' )
			net.WriteEntity( self )
			net.WriteEntity( NULL )
		net.Send( self.Owner )
	end
end

function SWEP:GetViewModelPosition( pos, ang )

        self.SwayScale  = self.RunSway
        self.BobScale   = self.RunBob

        return pos, ang
end

local function VectorAngle( vec1, vec2 ) -- Returns the angle between two vectors

        local costheta = vec1:Dot( vec2 ) / ( vec1:Length() *  vec2:Length() )
        local theta = math.acos( costheta )

        return math.deg( theta )

end

function SWEP:MakeTrace( start, off, normAng )
        local trace = {}
        trace.start = start
        trace.endpos = start + off
        trace.filter = { self.Owner }
        trace.mask = MASK_SOLID_BRUSHONLY

        local tr = util.TraceLine( trace )

        if !tr.Hit then

                local trace = {}
                local newpos = start + off
                trace.start = newpos
                trace.endpos = newpos + normAng:Forward() * -2
                trace.filter = { self.Owner }
                trace.mask = MASK_SOLID_BRUSHONLY
                local tr2 = util.TraceLine( trace )

                if !tr2.Hit then

                        local trace = {}
                        trace.start = start + off + normAng:Forward() * -2
                        trace.endpos = start + normAng:Forward() * -2
                        trace.filter = { self.Owner }
                        trace.mask = MASK_SOLID_BRUSHONLY
                        local tr3 = util.TraceLine( trace )

                        if tr3.Hit then

                                tr.Hit = true
                                tr.Fraction = 1 - tr3.Fraction

                        end

                end

        end

        return tr
end

function SWEP:IsPosionValid( pos, normal, minwallhits, dosecondcheck )

        local owner = self.Owner

        local noPortal = false
        local normAng = normal:Angle()
        local BetterPos = pos

        local elevationangle = VectorAngle( vector_up, normal )

        if elevationangle <= 15 or ( elevationangle >= 175 and elevationangle <= 185 )  then --If the degree of elevation is less than 15 degrees, use the players yaw to place the portal

                normAng.y = owner:EyeAngles().y + 180

        end

        local VHits = 0
        local HHits = 0

        local tr = self:MakeTrace( pos, normAng:Up() * -PORTAL_HEIGHT * 0.5, normAng )

        if tr.Hit then

                local length = tr.Fraction * -PORTAL_HEIGHT * 0.5
                BetterPos = BetterPos + normAng:Up() * ( length + ( PORTAL_HEIGHT * 0.5 ) )
                VHits = VHits + 1

        end

        local tr = self:MakeTrace( pos, normAng:Up() * PORTAL_HEIGHT * 0.5, normAng )

        if tr.Hit then

                local length = tr.Fraction * PORTAL_HEIGHT * 0.5
                BetterPos = BetterPos + normAng:Up() * ( length - ( PORTAL_HEIGHT * 0.5 ) )
                VHits = VHits + 1

        end

        local tr = self:MakeTrace( pos, normAng:Right() * -PORTAL_WIDTH * 0.5, normAng )

        if tr.Hit then

                local length = tr.Fraction * -PORTAL_WIDTH * 0.5
                BetterPos = BetterPos + normAng:Right() * ( length + ( PORTAL_WIDTH * 0.5 ) )
                HHits = HHits + 1

        end

        local tr = self:MakeTrace( pos, normAng:Right() * PORTAL_WIDTH * 0.5, normAng )

        if tr.Hit then

                local length = tr.Fraction * PORTAL_WIDTH * 0.5
                BetterPos = BetterPos + normAng:Right() * ( length - ( PORTAL_WIDTH * 0.5 ) )
                HHits = HHits + 1

        end

        if dosecondcheck then

                return self:IsPosionValid( BetterPos, normal, 2, false )

        elseif ( HHits >= minwallhits or VHits >= minwallhits ) then

                return false, false

        else

                return BetterPos, normAng

        end


end

function SWEP:ShootBall(type,startpos,endpos,dir)
	local ball = ents.Create("projectile_portal_ball")
	local origin = startpos -Vector(0,0,10) +self.Owner:GetRight()*8 -- +dir*100

	ball:SetPos(origin)
	ball:SetAngles(dir:Angle())
	ball:SetEffects(type)
	ball:SetGun(self)
	ball:Spawn()
	ball:Activate()
	ball:SetOwner(self.Owner)

	local speed = ballSpeed:GetInt()
	local phy = ball:GetPhysicsObject()
	-- RMH: set the speed directly; a force gave a speed that depended on the ball's mass, so it didn't arrive when
	-- the portal timer (distance / speed) expected
	if phy:IsValid() then phy:SetVelocity((endpos-origin):GetNormal() * speed) end

	return ball
end

function SWEP:ShootPortal( type )

	local weapon = self.Weapon
	local owner = self.Owner

	weapon:SetNextPrimaryFire( CurTime() + self.Delay )
	weapon:SetNextSecondaryFire( CurTime() + self.Delay )

	local OrangePortalEnt = owner:GetNWEntity( "Portal:Orange", nil )
	local BluePortalEnt = owner:GetNWEntity( "Portal:Blue", nil )

	local EntToUse = type == TYPE_BLUE and BluePortalEnt or OrangePortalEnt
	local OtherEnt = type == TYPE_BLUE and OrangePortalEnt or BluePortalEnt

	local tr = {}
	tr.start = owner:GetShootPos()
	tr.endpos = owner:GetShootPos() + ( owner:GetAimVector() * 2048 * 1000 )

	-- RMH: the shot used to stop on any player, weapon, ragdoll, body or other non-prop entity in the way
	-- (MASK_SHOT, only props and turrets filtered), and then no portal was made. Only the world and brush
	-- entities (doors, func_brush) stop the shot now; portals still only go on the world. This also replaces
	-- two ents.FindByClass calls per shot.
	tr.filter = function( e )
		return e:IsWorld() or ( e:GetSolid() == SOLID_BSP and e:GetClass() != "prop_portal" )
	end

	tr.mask = MASK_SOLID_BRUSHONLY

	local trace = util.TraceLine( tr )

	if IsFirstTimePredicted() and owner:IsValid() then --Predict that motha' fucka'

		if SERVER then
			--shoot a ball.
			local ball = self:ShootBall(type,tr.start,tr.endpos,trace.Normal)

			if ( trace.Hit and trace.HitWorld ) then

				local validpos, validnormang = self:IsPosionValid( trace.HitPos, trace.HitNormal, 2, true )

				local surfaceOK = trace.MatType != MAT_GLASS and ( cvMetal:GetBool() or trace.MatType != MAT_METAL )
				-- RMH: a new portal right on top of your other portal made players bounce between them forever
				if surfaceOK and validpos and IsValid( OtherEnt ) and OtherEnt:GetPos():DistToSqr( validpos ) < 72 * 72 then
					surfaceOK = false
				end
				if !trace.HitNoDraw and !trace.HitSky and surfaceOK and validpos and validnormang then
					  --Wait until our ball lands, if it's enabled.
					  local hitDelay = ((trace.Fraction * 2048 * 1000)-100)/ballSpeed:GetInt()

					  self:SetNextPrimaryFire(math.max(CurTime()+hitDelay+.2, CurTime() + self.Delay))
					  self:SetNextSecondaryFire(math.max(CurTime()+hitDelay+.2, CurTime() + self.Delay))

					  timer.Simple( hitDelay - .05, function()
							-- RMH: the portal used to be made only if the projectile still existed at this moment. The
							-- projectile removes itself when it touches anything (the wall a moment early, or another
							-- portal on the way), so shots often did nothing. The portal is now made either way.
							if IsValid( ball ) then ball:Remove() end
							do
								-- RMH: the shooter may have disconnected or died in the meantime.
								if not IsValid( owner ) or not owner:Alive() then return end

								local OrangePortalEnt = owner:GetNWEntity( "Portal:Orange", nil )
								local BluePortalEnt = owner:GetNWEntity( "Portal:Blue", nil )

								local EntToUse = type == TYPE_BLUE and BluePortalEnt or OrangePortalEnt
								local OtherEnt = type == TYPE_BLUE and OrangePortalEnt or BluePortalEnt
								if !IsValid( EntToUse ) then

										local Portal = ents.Create( "prop_portal" )
										Portal.PortalOwner = owner -- RMH: lets prop_portal pair only this owner's portals
										Portal:SetPos( validpos )
										Portal:SetAngles( validnormang )
										Portal:Spawn()
										Portal:Activate()
										Portal:SetMoveType( MOVETYPE_NONE )
										Portal:SetActivatedState(true)
										Portal:SetType( type )
										Portal:SuccessEffect()

										if type == TYPE_BLUE then

												owner:SetNWEntity( "Portal:Blue", Portal )
												Portal:SetNetworkedBool("blue",true,true)

										else

												owner:SetNWEntity( "Portal:Orange", Portal )
												Portal:SetNetworkedBool("blue",false,true)

										end

										EntToUse = Portal

										if IsValid( OtherEnt ) then

												EntToUse:LinkPortals( OtherEnt )

										end

								else

										EntToUse:MoveToNewPos( validpos, validnormang )
										EntToUse:SuccessEffect()

								end
							end
						end )
				else

						local ang = trace.HitNormal:Angle()

						ang:RotateAroundAxis( ang:Right(), -90 )
						ang:RotateAroundAxis( ang:Forward(), 0 )
						ang:RotateAroundAxis( ang:Up(), 90 )
						self:PortalFail()
						
				end


			else
				self:PortalFail() -- RMH: sky, a door or nothing in range
			end

		end
	end

end

-- RMH: tell the shooter the portal couldn't be placed (the shot used to just do nothing, which looked like a bug)
function SWEP:PortalFail()
	if not IsValid( self.Owner ) then return end
	timer.Simple( 0.12, function()
		if IsValid( self ) then self:EmitSound( "weapons/physcannon/physcannon_dryfire.wav", 60, 110, .6 ) end
	end )
end

function SWEP:SecondaryAttack()
        self:ShootPortal( TYPE_ORANGE )
		self.Weapon:SetNetworkedInt("LastPortal",2)
		self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
		self.Weapon:EmitSound( self.ShootOrange, 70, 100, .7, CHAN_WEAPON )
		self.Owner:SetAnimation(PLAYER_ATTACK1)
		self:IdleStuff()

end

function SWEP:PrimaryAttack()

        self:ShootPortal( TYPE_BLUE )
		self.Weapon:SetNetworkedInt("LastPortal",1)
		self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
		self.Weapon:EmitSound( self.ShootBlue, 70, 100, .7, CHAN_WEAPON )
		self.Owner:SetAnimation(PLAYER_ATTACK1)
		self:IdleStuff()

end

function SWEP:CleanPortals()

        local blueportal = self.Owner:GetNWEntity( "Portal:Blue" )
        local orangeportal = self.Owner:GetNWEntity( "Portal:Orange" )
        local cleaned = false

        for k,v in ipairs( ents.FindByClass( "prop_portal" ) ) do

                if v == blueportal or v == orangeportal and v.CleanMeUp then

                        if SERVER then
                            v:CleanMeUp()
                        end

                        cleaned = true

                end

        end

        if cleaned then

            self.Weapon:SendWeaponAnim( ACT_VM_FIZZLE )
			self.Weapon:SetNetworkedInt("LastPortal",0)
			self.Weapon:EmitSound( "weapons/portalgun/portal_fizzle"..math.random(1,2)..".wav", 45, 100, .5, CHAN_WEAPON )
			self:IdleStuff()

		end

end

function SWEP:Reload()

        self:CleanPortals()
		self:IdleStuff()
        return

end

function SWEP:Deploy()

		-- RMH: removed SetDeploySpeed( self.Weapon:SequenceDuration() ) - that used a world-model sequence length as a
		-- playback-rate multiplier (Initialize already sets 1). v_portalgun has no ACT_VM_DEPLOY, its draw is ACT_VM_DRAW.
        self.Weapon:SendWeaponAnim( ACT_VM_DRAW )
		self:CheckExisting()
		self:IdleStuff()
        return true

end

function SWEP:OnRestore()
	self.Weapon:SendWeaponAnim( ACT_VM_DRAW ) -- RMH: was ACT_VM_DEPLOY (not in v_portalgun)
end

/*---------------------------------------------------------
 --  Name: IdleStuff
 --  Desc: Helpers for the Idle function.
---------------------------------------------------------*/
function SWEP:IdleStuff()
	if self.EnableIdle then return end
	-- RMH: time the idle from the viewmodel's sequence, not the weapon entity's (world model) sequence
	local vm = IsValid(self.Owner) and self.Owner:GetViewModel()
	self.idledelay = CurTime() + (IsValid(vm) and vm:SequenceDuration() or self:SequenceDuration())
end

function SWEP:CheckExisting()
	if blueportal != nil && blueportal != nil then return end
	for _,v in pairs(ents.FindByClass("prop_portal")) do
		local own = v.Ownr
		if v != nil && own == self.Owner then
			if v.type == TYPE_BLUE && self.blueportal == nil then
				self.blueportal = v
			elseif v.type == TYPE_ORANGE && self.orangeportal == nil then
				self.orangeportal = v
			end
		end
	end
end
