
--SpawnMenu--
list.Set( "NPC", "minic_bot", {
	Name = "Mimics",
	Class = "minic_bot",
	Category = "test"
} )

AddCSLuaFile()

ENT.Base 			= "base_nextbot"
ENT.Spawnable		= true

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
"models/props/cs_italy/orange.mdl",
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

local COOLDOWN_TIME = 1
local mymodel = ""
local mymodelmodel = ""

function ENT:Initialize()
	mymodel = table.Random(ents.FindByClass( "prop_*" ))
local	mymodelcount = table.Count(ents.FindByClass( "prop_*" ))
	if math.random( 1, mymodelcount ) > 1 then
	self:SetModel( mymodel:GetModel() )
	self:SetPos(mymodel:GetPos())
	if SERVER then
	mymodel:Remove()
	end
	else
	self:SetModel( mymodelmodel )
	end
	
	
	
	self:SetCollisionGroup(COLLISION_GROUP_WORLD)
	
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

	self.LoseTargetDist	= 700	-- How far the enemy has to be before we lose them
	self.SearchRadius 	= 500	-- How far to search for enemies

end

----------------------------------------------------
-- ENT:Get/SetEnemy()
-- Simple functions used in keeping our enemy saved
----------------------------------------------------
function ENT:SetEnemy( ent )
	self.Enemy = ent
end
function ENT:GetEnemy()
	return self.Enemy
end

----------------------------------------------------
-- ENT:HaveEnemy()
-- Returns true if we have a enemy
----------------------------------------------------
function ENT:HaveEnemy()

	-- If our current enemy is valid

	if ( self:GetEnemy() and IsValid( self:GetEnemy() ) ) then
		-- If the enemy is too far
		if ( self:GetRangeTo( self:GetEnemy():GetPos() ) > self.LoseTargetDist ) then
			-- If the enemy is lost then call FindEnemy() to look for a new one
			-- FindEnemy() will return true if an enemy is found, making this function return true
			return self:FindEnemy()
		-- If the enemy is dead( we have to check if its a player before we use Alive() )
		elseif ( self:GetEnemy():IsPlayer() and !self:GetEnemy():Alive() ) then
			return self:FindEnemy()		-- Return false if the search finds nothing
		end
		-- The enemy is neither too far nor too dead so we can return true
		return true
	else
		-- The enemy isn't valid so lets look for a new one
		return self:FindEnemy()
	end
end

----------------------------------------------------
-- ENT:FindEnemy()
-- Returns true and sets our enemy if we find one
----------------------------------------------------
function ENT:FindEnemy()
	-- Search around us for entities
	-- This can be done any way you want eg. ents.FindInCone() to replicate eyesight
	local _ents = ents.FindInSphere( self:GetPos(), self.SearchRadius )
	-- Here we loop through every entity the above search finds and see if it's the one we want
	for k, v in pairs( _ents ) do
		if ( v:IsPlayer() and v:Alive() ) then
			-- We found one so lets set it as our enemy and return true
			self:SetEnemy( v )
			return true
		end
	end
	-- We found nothing so we will set our enemy as nil ( nothing ) and return false
	self:SetEnemy( nil )
	return false
end

function ENT:OnInjured()
	self:SetModel( "models/mossman.mdl" )
	self:SetCollisionGroup(COLLISION_GROUP_WORLD)
	self:SetColor(Color( 0, 0, 0, 255 ))
	self:StartActivity( ACT_RUN )			-- Set the animation
end

----------------------------------------------------
-- ENT:RunBehaviour()
-- This is where the meat of our AI is
----------------------------------------------------
function ENT:RunBehaviour()
	-- This function is called when the entity is first spawned. It acts as a giant loop that will run as long as the NPC exists
	
	while ( true ) do
		-- Lets use the above mentioned functions to see if we have/can find a enemy
		if ( self:HaveEnemy() ) then
			-- Now that we have an enemy, the code in this block will run
			self.loco:FaceTowards( self:GetPos())
			self:PlaySequenceAndWait( "plant" )		-- Lets make a pose to show we found a enemy
			self:PlaySequenceAndWait( "hunter_angry" )-- Play an animation to show the enemy we are angry
			self:PlaySequenceAndWait( "unplant" )	-- Get out of the pose
			self:StartActivity( ACT_RUN )			-- Set the animation
			self:ChaseEnemy() 						-- The new function like MoveToPos.
			self:PlaySequenceAndWait( "charge_miss_slide" )	-- Lets play a fancy animation when we stop moving
			self:StartActivity( ACT_IDLE )			--We are done so go back to idle
			-- Now once the above function is finished doing what it needs to do, the code will loop back to the start
			-- unless you put stuff after the if statement. Then that will be run before it loops
		else
			-- Since we can't find an enemy, lets wander
			-- Its the same code used in Garry's test bot#
			if self:GetModel() == "models/mossman.mdl" then
			self:StartActivity( ACT_WALK )			-- Walk anmimation
			self.loco:SetDesiredSpeed( 200 )		-- Walk speed
			self:MoveToPos( self:GetPos() + Vector( math.Rand( -1, 1 ), math.Rand( -1, 1 ), 0 ) * 400 ) -- Walk to a random place within about 400 units ( yielding )
			self:SetModel(mymodelmodel)
			self:SetCollisionGroup(COLLISION_GROUP_WORLD)
		for k, v in pairs( player.GetAll() ) do
			if CLIENT then
			if v:GetRole() == ROLE_TRAITOR then
			self:SetColor(Color( 255, 150, 150, 255 ))
			else
			self:SetColor(Color( 255, 255, 255, 255 ))
			end
			end
		end
			self:StartActivity( ACT_IDLE )
			end
		end
		-- At this point in the code the bot has stopped chasing the player or finished walking to a random spot
		-- Using this next function we are going to wait 2 seconds until we go ahead and repeat it
		coroutine.wait( 2 )

	end

end

----------------------------------------------------
-- ENT:ChaseEnemy()
-- Works similarly to Garry's MoveToPos function
-- except it will constantly follow the
-- position of the enemy until there no longer
-- is one.
----------------------------------------------------
function ENT:ChaseEnemy( options )

	local options = options or {}

	local path = Path( "Follow" )
	path:SetMinLookAheadDistance( options.lookahead or 300 )
	path:SetGoalTolerance( options.tolerance or 20 )
	path:Compute( self, self:GetEnemy():GetPos() )		-- Compute the path towards the enemies position

	if ( !path:IsValid() ) then return "failed" end

	while ( path:IsValid() and self:HaveEnemy() ) do

		if ( path:GetAge() > 0.1 ) then					-- Since we are following the player we have to constantly remake the path
			path:Compute( self, self:GetEnemy():GetPos() )-- Compute the path towards the enemy's position again
		end
		path:Update( self )								-- This function moves the bot along the path

		if ( options.draw ) then path:Draw() end
		-- If we're stuck, then call the HandleStuck function and abandon
		if ( self.loco:IsStuck() ) then
			self:HandleStuck()
			return "stuck"
		end

		coroutine.yield()

	end

	return "ok"

end

function ENT:HasVictimLOS()

	self.Victim = self:GetEnemy()
    
    local tr = util.TraceLine(
        {
            start     = self:GetPos(),
        endpos     = self.Victim:LocalToWorld( self.Victim:OBBCenter() ),
            filter     = { self, self.Kinfe },
            mask     = CONTENTS_SOLID, CONTENTS_OPAQUE, CONTENTS_MOVEABLE
        } )
    
    if tr.Fraction > 0.98 then return true end
    
    return false
    
end

function ENT:CanVictimSeeUs()

	self.Victim = self:GetEnemy()

    local ViewEnt = self.Victim:GetViewEntity()

    if ViewEnt == self.Victim and not self:HasVictimLOS() then return false end

    local fov = self.Victim:GetFOV()
    local Disp = self:GetPos() - ViewEnt:GetPos()
    local Dist = Disp:Length()
    
    local MaxCos = math.abs( math.cos( math.acos( Dist / math.sqrt( Dist * Dist + self.Width * self.Width ) ) + fov * ( math.pi / 180 ) ) )
    Disp:Normalize()
    
    if Disp:Dot( ViewEnt:EyeAngles():Forward() ) > MaxCos then
        return true
    end
    
    return false
   
    
end

function ENT:Think()

mymodelmodel = table.Random(modeltable)
-- RMH (performance): the loop body is client-only, so the server no longer walks every player on every think
if CLIENT and gmod.GetGamemode().Name == "Trouble in Terrorist Town" then
		for k, v in pairs( player.GetAll() ) do
			if CLIENT then
			if v:GetRole() == ROLE_TRAITOR and !self:GetModel() == "models/mossman.mdl" then
			self:SetColor(Color( 255, 150, 150, 255 ))
			elseif v:GetRole() == ROLE_TRAITOR and self:GetModel() == "models/mossman.mdl" then
			self:SetColor(Color( 0, 0, 0, 255 ))
			elseif !self:GetModel() == "models/mossman.mdl" then
			self:SetColor(Color( 255, 255, 255, 255 ))
			end
			end
		end
end

if ( self:GetEnemy() and IsValid( self:GetEnemy() ) ) then 
			if (self:GetRangeTo(self:GetEnemy()) < 10) then
				if self:GetEnemy():IsPlayer() then
				    self:StartActivity( ACT_HL2MP_SIT_PISTOL )
				    self:GetEnemy():TakeDamage( 5 )
					self:GetEnemy():ViewPunch(Angle( 30, 0, 0 )) 
					self:NextThink( CurTime() + COOLDOWN_TIME )
				end
end
end	
	
self.Victim = self:GetEnemy()

    if not IsValid( self.Victim ) or not self.Victim:Alive() then return end

    -- OHSHI.. he sees us!
	if self:GetModel() == "models/mossman.mdl" then
	        self.loco:SetDesiredSpeed( 450 )		-- Set the speed that we will be moving at. Don't worry, the animation will speed up/slow down to match
			self.loco:SetAcceleration( 900 )			-- We are going to run at the enemy quickly, so we want to accelerate really fast
	else
    if self:CanVictimSeeUs() then
        
        -- Pretend like nothing happened
        	self.loco:SetDesiredSpeed( 0 )		-- Set the speed that we will be moving at. Don't worry, the animation will speed up/slow down to match
			self.loco:SetAcceleration( 0 )			-- We are going to run at the enemy quickly, so we want to accelerate really fast

    else
        
        	self.loco:SetDesiredSpeed( 250 )		-- Set the speed that we will be moving at. Don't worry, the animation will speed up/slow down to match
			self.loco:SetAcceleration( 500 )			-- We are going to run at the enemy quickly, so we want to accelerate really fast

    end
    end
    return true
    
end


