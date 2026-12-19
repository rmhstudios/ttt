AddCSLuaFile( 'cl_init.lua' )
AddCSLuaFile( 'shared.lua' )
include( 'shared.lua' )




local MAX_HEALTH = 60
local EXPLODE_DAMAGE = 40 
local EXPLODE_RADIUS = 140 
local EXPLODE_DAMAGE2 = 90 
local EXPLODE_RADIUS2 = 360
local JUMP_VERT_SPEED = 220 
local JUMP_HORIZ_SPEED = 400 
local WADDLE_SPEED = 300 
local TARGET_RADIUS = 600 
local ATTACK_DIST = 150 
local ANGER_STARTATTACK = 15
local ANGER_MAX = 255 
local ANGER_RATE = 1 

local sndTabAttack = 
{
	"chicken/attack1.wav",
	"chicken/attack2.wav"
}

local sndTabIdle = 
{
	"chicken/idle1.wav",
	"chicken/idle2.wav",
	"chicken/idle3.wav"
}

local sndTabPain = 
{
	"chicken/pain1.wav",
	"chicken/pain2.wav",
	"chicken/pain3.wav" 
}

local sndAngry = "chicken/alert.wav"
local sndDeath = "chicken/death.wav"
local sndCharge = "chicken/charge.wav"

modeltable = 
{
"models/props_c17/oildrum001.mdl",
"models/props_c17/oildrum001_explosive.mdl",
"models/props_junk/PlasticCrate01a.mdl",
"models/props_c17/FurnitureDrawer002a.mdl",
"models/props_junk/PopCan01a.mdl",
"models/Gibs/HGIBS.mdl",
"models/props_junk/watermelon01.mdl",
"models/props_lab/huladoll.mdl",
"models/props_junk/garbage_coffeemug001a.mdl",
"models/props_junk/garbage_plasticbottle001a.mdl",
"models/props_junk/garbage_glassbottle003a.mdl",
"models/props_c17/doll01.mdl",
"models/Items/BoxBuckshot.mdl",
"models/Items/BoxMRounds.mdl",
"models/Items/BoxSRounds.mdl",
"models/props_junk/plasticbucket001a.mdl",
"models/props_junk/wood_crate001a.mdl",
"models/props_c17/FurnitureDrawer001a.mdl",
"models/props_c17/FurnitureDresser001a.mdl",
"models/props_vehicles/tire001c_car.mdl",
"models/props_junk/metal_paintcan001a.mdl",
"models/props_junk/terracotta01.mdl",
"models/props_lab/cactus.mdl",
"models/props_lab/jar01a.mdl",
"models/props_vehicles/carparts_tire01a.mdl",
"models/props_junk/TrafficCone001a.mdl",
"models/props_junk/TrashBin01a.mdl",
"models/props_junk/Shoe001a.mdl",
"models/props_junk/MetalBucket01a.mdl"
}

-- RMH: was the CS:S de_tides vending turtle, a purple checkerboard for players without CS:S mounted.
-- The HL2 skull ships with every copy of Garry's Mod.
local MIMIC_REVEAL_MODEL = "models/Gibs/HGIBS.mdl"

local COOLDOWN_TIME = 1
local mymodel = ""
local mymodelmodel = ""

-- RMH: these were global functions (generic names, clobbered by/clobbering other addons)
local HasVictimLOS, CanVictimSeeUs

function ENT:Initialize()
	-- RMH: was table.Random(ents.FindByClass("prop_*")), which also picked (and deleted!) doors
	-- (prop_door_rotating), player corpses (prop_ragdoll) and static map props (prop_dynamic), could
	-- pick the same prop twice in one burst, errored with math.random(1, 0) on prop-less maps, and
	-- otherwise fell back to SetModel("") (an invisible broken entity at the map origin).
	-- Only physics props are mimicked now; with none left the mimic removes itself.
	local candidates = {}
	for _, p in ipairs( ents.FindByClass( "prop_physics*" ) ) do
		if IsValid( p ) and not p.RMH_Mimicked and not IsValid( p:GetParent() ) then
			local mdl = p:GetModel()
			if mdl and mdl ~= "" then candidates[ #candidates + 1 ] = p end
		end
	end
	mymodel = candidates[ math.random( 1, math.max( 1, #candidates ) ) ]
	if not IsValid( mymodel ) then
		self.RMH_NoProp = true
		SafeRemoveEntityDelayed( self, 0 )
		return
	end
	mymodel.RMH_Mimicked = true

	self:SetModel( mymodel:GetModel() )
	self:SetPos(mymodel:GetPos())
	self:SetAngles(mymodel:GetAngles()) -- RMH: keep the disguise's orientation
	self:SetSkin(mymodel:GetSkin() or 0)

	mymodel:Remove()
	
	

	local mins = Vector( -12.103863, -3.433716, -7.947687 )
	local maxs = Vector( 15.005346, 23.696777, 6.427474 )
	
	self:PhysicsInit( SOLID_VPHYSICS )
	
	self:SetCollisionGroup(COLLISION_GROUP_INTERACTIVE)
	
	self.Width = self:BoundingRadius() * 0.5

	self:SetHealth(55)

		for k, v in pairs( player.GetAll() ) do
			if CLIENT then
			if v:GetRole() == ROLE_TRAITOR then
			self:SetColor(Color( 255, 150, 150, 255 ))
			else
			self:SetColor(Color( 255, 255, 255, 255 ))
			end
			end
		end

	self.LoseTargetDist	= 500	-- How far the enemy has to be before we lose them
	self.SearchRadius 	= 500	-- How far to search for enemies


	self:SetSolid( SOLID_VPHYSICS )
	self:SetMoveType( MOVETYPE_VPHYSICS )
	
	self.Phys = self:GetPhysicsObject()
	if self.Phys:IsValid() then 
		self.Phys:SetMass( 8 )
		self.Phys:Wake()
	end
	

	self.CurHealth = MAX_HEALTH
	
	self.reprotime = CurTime() + math.random(30,75)
	

	self.Attacking = self.Attacking or false
	

	self.Attacker = self.Attacker or NULL
	

	self.Dieing = self.Dieing or false
	

	self.IsChicken = true
	

	self.Anger = self.Anger or 0
	

	self.Target = self.Target or NULL
	self.TargetHasPhysics = self.TargetHasPhysics or false
	self.TargetPhys = self.TargetPhys or NULL
	

	self.Waddling = self.Waddling or false
	self.InitialWaddlePhase = math.Rand( 0, 2 * math.pi )
	self.LastAngleChange = self.LastAngleChange or 0
	self.NextEmitIdle = self.NextEmitIdle or CurTime()
	

	self.NextJump = self.NextJump or CurTime()
	

	self.CurrentMoveFunction = self.TrackTarget
	

	self:StartMotionController()
	


end

function ENT:SetEnemy( ent )
	self.Enemy = ent
end
function ENT:GetEnemy()
	return self.Enemy
end

function ENT:Think()

	self:NextThink( CurTime() + 0.2 )

	if self.RMH_NoProp then return end -- RMH: being removed (no prop to mimic)
	if not IsValid( self.Phys ) then return true end -- RMH: everything below needs physics

	if not IsValid( self.Attacker ) then
		self:SetAttacker( self )
	end

	
	-- RMH: FindTarget (an ents.FindInSphere) was re-run up to 4 times per think; reuse this result
	local target = self:FindTarget()

if target == NULL then
if self:GetModel() == MIMIC_REVEAL_MODEL then
self:SetModel(table.Random(modeltable))
self:SetColor(Color( 255, 255, 255, 255 ))
end
end
	
//	if ( self:GetRangeTo( self:GetEnemy():GetPos() ) > self.LoseTargetDist ) then
	
//	end
	
//	print(CanVictimSeeUs(self:FindTarget(), self))
	
	if self.Waddling then
	
		if IsValid(target) and target:IsPlayer() then -- RMH: target can be NULL
			if target:IsValid() and not target:IsSpec() and not target:GetNWBool("stealthed", false) then 
 			
				if CanVictimSeeUs(target, self) == false then
				
			
				self.Anger = self.Anger + ANGER_RATE
					
				if self.Anger >= ANGER_STARTATTACK then 
					
					self:StopWaddling()
					self:SetTarget( target )
					
					return true
						
				end
			end
		else
	
			if self.Anger > 0 then 
				self.Anger = self.Anger - ANGER_RATE
				if self.Anger < 0 then self.Anger = 0 end				
			end
				
		end
		
	
		if self:GetAngles():Up():Dot( Vector( 0, 0, -1) ) >= 0 and self:OnSomething() then
	
			self.Phys:AddVelocity( Vector( 0, 0, 100 ) )
		
	
		end
	

		if CurTime() > self.NextEmitIdle then
		
			self.NextEmitIdle = CurTime() + 3
		
		

		end
		
		return true
		
	end
	end

//			print(CanVictimSeeUs(self:FindTarget(), self))	
	if not self:CanSeeTarget() then

	if CanVictimSeeUs(target, self) then
		self:StartWaddling()
		return true
	end
		
	end
	
	
	if CurTime() > self.NextJump then
	if IsValid(target) and target:IsPlayer() then
				if CanVictimSeeUs(target, self) == false then		
		self.Attacking = false
		
		if not self:OnSomething() then
			self.NextJump = CurTime() + 0.6
			return true
		end
		
		self:JumpAtTarget()
		self.NextJump = CurTime() + 1.5
		
		end
	end
	end
		
	return true

end



function ENT:PhysicsCollide( data, phys )

	if data.Speed < 30 then return end
	
	
	if data.Speed > 900 then
		-- RMH: deferred out of the physics callback: the chicken can die from this (explosion damage, ents.Create)
		local amount, hit = 0.2 * ( data.Speed - 900 ), data.HitEntity
		timer.Simple(0, function()
			if IsValid(self) then self:TakeDamage(amount, IsValid(hit) and hit or game.GetWorld(), IsValid(hit) and hit or game.GetWorld()) end
		end)
	end

	
	if self.Attacking and not ( data.HitEntity:IsWorld() or data.HitEntity.IsChicken ) then
	
		local dmg = 5
		if data.HitEntity:IsPlayer() then
		if data.HitEntity:GetRole() == ROLE_DETECTIVE then
		dmg = 10
		end
			local hitwep = data.HitEntity:GetActiveWeapon() -- RMH: can be NULL
			if IsValid(hitwep) and hitwep:GetClass() == "weapon_ttt_riot" then
				dmg = 5
			end
		end
		
		local dmginfo = DamageInfo()
        dmginfo:SetDamage(dmg)
        dmginfo:SetAttacker(self.Attacker)
        dmginfo:SetInflictor(self)
        dmginfo:SetDamageType(DMG_CLUB)
        dmginfo:SetDamageForce(self:GetPos() - data.HitEntity:GetPos())
        dmginfo:SetDamagePosition(data.HitEntity:GetPos())
		
		if self.IsPoisoned and isfunction(TakePoisonDamage) then -- RMH: global from another addon
			if data.HitEntity:IsPlayer() then
				TakePoisonDamage(data.HitEntity, self.Attacker, self)
			end
		end

		-- RMH: deferred out of the physics callback: a kill here builds the corpse inside it (crash risk)
		local victim = data.HitEntity
		timer.Simple(0, function()
			if IsValid(victim) then
				if not IsValid(dmginfo:GetInflictor()) then dmginfo:SetInflictor(game.GetWorld()) end
				if not IsValid(dmginfo:GetAttacker()) then dmginfo:SetAttacker(game.GetWorld()) end
				victim:TakeDamageInfo(dmginfo)
			end
		end)
		self.Attacking = false
	end

end



function ENT:OnTakeDamage( dmginfo )
	self.Anger = self.Anger + 25
	
	if IsValid(dmginfo:GetAttacker()) and dmginfo:GetAttacker():IsPlayer() and IsValid(dmginfo:GetAttacker():GetActiveWeapon()) and dmginfo:GetAttacker():GetActiveWeapon():GetClass() == "weapon_ttt_poisondart" then
		self.IsPoisoned = true
	else
		self.IsPoisoned = false
	end
	
if self:GetModel() == "models/props_c17/oildrum001_explosive.mdl" then
	local explode = ents.Create( "env_explosion" ) -- creates the explosion
	explode:SetPos( self:GetPos() ) -- this creates the explosion where you were looking
	-- RMH: credit the barrel blast to whoever shot it (self.Owner is always NULL here)
	local boomOwner = dmginfo:GetAttacker()
	if not IsValid( boomOwner ) or not boomOwner:IsPlayer() then boomOwner = self.Attacker end
	if IsValid( boomOwner ) then explode:SetOwner( boomOwner ) end
	explode:Spawn() -- this actually spawns the explosion
	explode:SetKeyValue( "iMagnitude", "50" ) -- the magnitude
	explode:Fire( "Explode", 0, 0 )
	explode:EmitSound( "weapon_AWP.Single", 400, 400 )
end
	
	self:TakePhysicsDamage( dmginfo )
	
    self:SetModel( MIMIC_REVEAL_MODEL )
	self:SetColor(Color( 0, 0, 0, 255 ))
	
	if self.Dieing then return end
	
	self.CurHealth = self.CurHealth - dmginfo:GetDamage()
	if self.CurHealth <= 0 then

		self.Dieing = true
		if dmginfo:GetAttacker():IsWorld() then
			self:DoDeath()
		else
			timer.Simple( math.Rand( 0.05, 0.1 ), function() if IsValid( self ) then self:DoDeath() end end ) -- RMH: IsValid
		end
		
		return
		
	end
	

	

	local dmgpos = dmginfo:GetDamagePosition()
	if dmgpos == Vector( 0, 0, 0 ) then 
		dmgpos = self:GetPos()
		dmgpos.z = dmgpos.z + 10
	end

end


function ENT:FindTarget()

	local target = NULL
	local shortest = TARGET_RADIUS
	local mypos = self:GetPos()


	for _,ent in pairs( ents.FindInSphere( mypos , TARGET_RADIUS ) ) do
	
		if ( ent:IsPlayer() and ent:Alive() and !ent:IsActiveTraitor()) then 
		
			local dist = ent:GetPos():Distance( mypos )
		
			if dist < shortest then
			
				shortest = dist
				target = ent
			
			end
	
		end
	
	end

	return target

end



function ENT:SetTarget( ent )

	self.Target = ent
	self.TargetIsPlayer = self.Target:IsPlayer()
	
	local phys = self.Target:GetPhysicsObject()
	if phys:IsValid() then
		self.TargetHasPhysics = true
		self.TargetPhys = phys
	end
	
	self.CurrentMoveFunction = self.TrackTarget
	

	if ent:IsNPC() then
		ent:AddEntityRelationship( self, D_HT, 99 ) 
	end

end



function ENT:CanSeeTarget()

	if not self.Target:IsValid() then return false end
	if self.TargetIsPlayer and not self.Target:Alive() then return false end
	if self.Target:Health() <= 0 then return false end
	
	if self:GetPos():Distance( self.Target:GetPos() ) > TARGET_RADIUS then return false end
	if not self:Visible( self.Target ) then return false end
	
	return true
	
end



function ENT:OnSomething()

	local start = self:GetPos() + Vector( 0, 0, 20 )
	local endpos = Vector( start.x, start.y, start.z - 30 )

	local tr = util.TraceLine( 
	{
		start = start,
		endpos = endpos,
		filter = self,
		mask = bit.bor(MASK_SOLID, MASK_WATER)
	})
	
	return tr.Hit

end


function ENT:StartWaddling()

	self.Waddling = true

	self.CurrentMoveFunction = self.TrackTarget

end


function ENT:StopWaddling()

	self.Waddling = false

end


function ENT:SetAttacker( plr )

	self.Attacker = plr

end



function ENT:DoDeath()

	local mypos = self:GetPos()
local button = ents.Create( "prop_physics_multiplayer" )
if ( !IsValid( button ) ) then return end // Check whether we successfully made an entity, if not - bail
button:SetModel(MIMIC_REVEAL_MODEL)
button:SetPos(self:GetPos())
button:Spawn()
	

	self:Remove()

end

function ENT:DoDeath2()

	if not self:IsValid() then return end 
	local mypos = self:GetPos()
local button = ents.Create( "prop_dynamic" )
if ( !IsValid( button ) ) then return end // Check whether we successfully made an entity, if not - bail
button:SetModel(MIMIC_REVEAL_MODEL)
button:SetPos(self:GetPos())
button:Spawn()

	self:Remove()

end



function ENT:PhysicsSimulate( phys, dt )

	phys:Wake()

	return self:CurrentMoveFunction( phys, dt )

end



function ENT:JumpAtTarget()

if not IsValid( self.Target ) or not IsValid( self.Phys ) then -- RMH: was == NULL (removed targets errored)
else
	local vel
	if self.TargetHasPhysics then
		vel = self.TargetPhys:GetVelocity()
	else
		vel = self.Target:GetVelocity()
	end
	
	local mypos = self:GetPos()
	local targpos = self.Target:EyePos()
	local disp = targpos - mypos
	if disp:LengthSqr() < 1 then return end -- RMH: right on the target: 0/0 gives a NaN velocity (physics crash)
	

	local proj = vel - ( disp:Dot( vel ) / disp:Dot( disp ) ) * disp
	

	local dest = targpos + proj * 0.6
	local dist = mypos:Distance( dest )
	if dist < 1 then return end -- RMH: same, divide by zero
	

	vel = ( dest - mypos ) * ( JUMP_HORIZ_SPEED / dist )
	vel.z = 250
	if vel.z < 20 then vel.z = 20 end
	
	if type(vel) != "userdata" then
	    self.Phys:AddVelocity( vel )
    end
	
	//local ang = Vector( ( math.random( 0, 1 ) * 2 - 1 ) * math.Rand( 300, 600 ), math.Rand( -600, 200 ), ( math.random( 0, 1 ) * 2 - 1 ) * math.Rand( 200, 300 ) )
	local ang = Vector( 0, 0, 5)
	if type(ang) == "Vector" then
	    self.Phys:AddAngleVelocity(ang)
	end
	

	local angerratio = ( self.Anger - ANGER_STARTATTACK ) / ( ANGER_MAX - ANGER_STARTATTACK )
	local vol = 100 + 50 * angerratio
	local pitch = 100 + 20 * angerratio

	if dist < ATTACK_DIST then -- Attack!
	
		self.Attacking = true
	
	else
	
		self.Attacking = true
		
	end
end
end


function ENT:Waddle( phys, dt )

	if not self:OnSomething() then return SIM_NOTHING end

	local TargetAng = self:GetAngles()
	local DeltaAng = math.Rand( -50, 50 ) * dt + self.LastAngleChange
	self.LastAngleChange = DeltaAng
	
	TargetAng.p = 0
	TargetAng.y = TargetAng.y + 30 * math.sin( 0.6 * CurTime() ) + DeltaAng 
	TargetAng.r = 60 * math.sin( 10 * CurTime() + self.InitialWaddlePhase ) 


	phys:ComputeShadowControl(
	{
		secondstoarrive		= 1,
		angle				= TargetAng,
		maxangular			= 400,
		maxangulardamp		= 60,
		dampfactor			= 0.8,
		deltatime			= dt
	})
	
	local linear = self:GetAngles():Forward() * WADDLE_SPEED - phys:GetVelocity()
	linear.z = linear.z + 250 
	
	return Vector( 0, 0, 0 ), linear, SIM_GLOBAL_ACCELERATION

end

HasVictimLOS = function(TargetAng, selfang)
    
    local tr = util.TraceLine(
        {
            start     = selfang:GetPos(),
        endpos     = TargetAng:LocalToWorld( TargetAng:OBBCenter() ),
            filter     = { selfang },
            mask     = CONTENTS_SOLID, CONTENTS_OPAQUE, CONTENTS_MOVEABLE
        } )
    
    if tr.Fraction > 0.98 then return true end
    
    return false
    
end

CanVictimSeeUs = function(TargetAng, selfang)
if selfang:GetModel() ~= MIMIC_REVEAL_MODEL then
if IsValid(TargetAng) then
    local ViewEnt = TargetAng:GetViewEntity()
	
    if ViewEnt == TargetAng and not HasVictimLOS(TargetAng, selfang) then return false end

    local fov = TargetAng:GetFOV()
    local Disp = selfang:GetPos() - ViewEnt:GetPos()
    local Dist = Disp:Length()
    
    local MaxCos = math.abs( math.cos( math.acos( Dist / math.sqrt( Dist * Dist + selfang.Width * selfang.Width ) ) + fov * ( math.pi / 180 ) ) )
    Disp:Normalize()
    
    if Disp:Dot( ViewEnt:EyeAngles():Forward() ) > MaxCos then
        return true
    end
end  
end 
selfang:StartWaddling()
    return false
   
    
end

function ENT:TrackTarget( phys, dt )

	local TargetAng

	if self.Target:IsValid() then
	
		local targpos = self.Target:GetPos()
		local mypos = phys:GetPos()
	
		TargetAng = ( targpos - mypos ):Angle()
		
	else
		
		TargetAng = phys:GetAngles()
		TargetAng.p = 0
		TargetAng.r = 0
		
	end

	phys:ComputeShadowControl(
	{
		secondstoarrive		= 1,
		angle				= TargetAng,
		maxangular			= 150,
		maxangulardamp		= 80,
		dampfactor			= 0.8,
		deltatime			= dt
	})

	return SIM_NOTHING

end

