TYPE_BLUE = 1
TYPE_ORANGE = 2

ENT.Type = "anim";

ENT.PrintName = "Portal";
ENT.Author = "Fernando5567";
ENT.Contact = "";
ENT.Purpose = "un portal?";
ENT.Instructions = "Spawn portals. Look through portals.";

ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:UpdateTransmitState() return TRANSMIT_ALWAYS end

-- RMH (performance): every live prop_portal, kept up to date from entity creation/removal. The portal code used
-- ents.FindByClass("prop_portal") (a walk over every entity) in per-frame render hooks, in SetupPlayerVisibility
-- for every player every tick, and for every bullet fired. PortalIterate() walks this set instead.
PORTAL_ENTS = PORTAL_ENTS or {}
for _, e in ipairs(ents.FindByClass("prop_portal")) do PORTAL_ENTS[e] = true end
hook.Add("OnEntityCreated", "RMH_PortalRegistry", function(ent)
	if ent:GetClass() == "prop_portal" then PORTAL_ENTS[ent] = true end
end)
hook.Add("EntityRemoved", "RMH_PortalRegistry", function(ent)
	if PORTAL_ENTS[ent] then PORTAL_ENTS[ent] = nil end
end)
local function PortalNext(_, last)
	local e = next(PORTAL_ENTS, last)
	while e ~= nil and not IsValid(e) do
		local nx = next(PORTAL_ENTS, e)
		PORTAL_ENTS[e] = nil -- clearing a visited key during traversal is allowed in Lua
		e = nx
	end
	return e
end
function PortalIterate()
	return PortalNext, nil, nil
end

-- RMH: a free spot for a player's hull near pos, pushed out along fwd (the portal's facing) when pos is inside a wall
-- or prop. Used when a player leaves a portal, so they don't end up stuck or snapped somewhere odd.
local function UnstickFilter(e)
	if e:GetClass() == "prop_portal" or e:GetModel() == "models/blackops/portal_sides.mdl" then return false end
	return not e:IsPlayer()
end
local UNSTICK_STEPS = {{0, 0}, {8, 0}, {16, 0}, {24, 0}, {0, 16}, {16, 16}, {32, 0}, {32, 18}, {48, 0}, {48, 36}}
function PortalFreeSpot(ply, pos, fwd)
	local tr = {mins = ply:OBBMins(), maxs = ply:OBBMaxs(), mask = MASK_PLAYERSOLID, filter = UnstickFilter}
	local flat = Vector(fwd.x, fwd.y, 0)
	if flat:LengthSqr() < 0.01 then flat = Vector(0, 0, 0) else flat:Normalize() end
	for _, st in ipairs(UNSTICK_STEPS) do
		local p = pos + flat * st[1]
		p.z = p.z + st[2]
		tr.start, tr.endpos = p, p
		if not util.TraceHull(tr).StartSolid then return p end
	end
	return pos
end

ENT.Spawnable			= false
ENT.AdminSpawnable		= false


-- RMH: eye height above the feet. This was a hard-coded 64, so a crouching player (eyes at 28) came out of a
-- portal 36 units too low, inside the floor. Also right for shrunk (Minifier) players.
local function EyeHeight(ply)
	local h = ply:EyePos().z - ply:GetPos().z
	if h <= 0 or h > 128 then h = 64 end
	return h
end

local Plymeta = FindMetaTable("Player")
function Plymeta:SetHeadPos(v)
	v.z = v.z - EyeHeight(self)
	self:SetPos(v)
end
function Plymeta:GetHeadPos(v)
	local r = self:GetPos(v)
	r.z = r.z+64
	return self:EyePos()
end

local function IsBehind( posA, posB, normal )

	local Vec1 = ( posB - posA ):GetNormalized()

	return ( normal:Dot( Vec1 ) < 0 )

end


--Mahalis code..
function ENT:TransformOffset(v,a1,a2)
	return (v:Dot(a1:Right()) * a2:Right() + v:Dot(a1:Up()) * (-a2:Up()) + v:Dot(a1:Forward()) * a2:Forward())
end

function ENT:GetPortalAngleOffsets(portal,ent)
	-- RMH: a player's GetAngles has no pitch, so going through a portal snapped your view level; use where they look
	local angles = ent:IsPlayer() and ent:EyeAngles() or ent:GetAngles()
	
	local normal = self:GetForward()
	local forward = angles:Forward()
	local up = angles:Up()
	
	// reflect forward
	local dot = forward:DotProduct( normal )
	forward = forward + ( -2 * dot ) * normal
	
	// reflect up		
	local dot = up:DotProduct( normal )
	up = up + ( -2 * dot ) * normal
	
	// convert to angles
	angles = math.VectorAngles( forward, up );
	
	local LocalAngles = self:WorldToLocalAngles( angles );
	
	// repair
	LocalAngles.y = -LocalAngles.y;
	LocalAngles.r = -LocalAngles.r;
	
	return portal:LocalToWorldAngles( LocalAngles )
end

function ENT:GetPortalPosOffsets(portal,ent)
	local pos
	if ent:IsPlayer() then 
		pos = ent:GetHeadPos() 
	else 
		pos = ent:GetPos()
	end
	local offset = self:WorldToLocal(pos)
	offset.x = -offset.x;
	offset.y = -offset.y;
	
	local output = portal:LocalToWorld( offset )
	if ent:IsPlayer() and SERVER then
		return output + portal:GetFloorOffset(output, ent) -- RMH: the exit portal's floor (was the entry portal's)
	else
		return output
	end
end

function ENT:PlayerWithinBounds(ent,predicting)
	local offset = Vector(0,0,0)
	if predicting then offset = ent:GetVelocity()*FrameTime() end
	
	-- RMH: floor portals sit 20 units above the floor. This used to SetPos the portal down and back up on every
	-- call (every tick a player touched it), which made the trigger re-run its touches and players pop in and
	-- out of floor portals. The same maths is now done with the lowered origin, without moving the entity.
	local pOrg = self:GetPos()
	if self:OnFloor() then
		pOrg = pOrg - Vector(0,0,20)
	end
	local pAng = self:GetAngles()
	
	local plyPos = WorldToLocal(ent:GetPos()+offset, angle_zero, pOrg, pAng)
	local headPos = WorldToLocal(ent:GetHeadPos()+offset, angle_zero, pOrg, pAng)
	local frontDist
	if self:IsHorizontal() then
		local OBBPos = util.ClosestPointInOBB(pOrg,ent:OBBMins(),ent:OBBMaxs(),ent:GetPos()+offset,false)
		frontDist = OBBPos:PlaneDistance(pOrg,self:GetForward())
	else
		frontDist = math.min((ent:GetPos()+offset):PlaneDistance(pOrg,self:GetForward()), (ent:GetHeadPos()+offset):PlaneDistance(pOrg,self:GetForward()))
	end
	
	if frontDist > 17 then 
		return false 
	end
	if self:IsHorizontal() then
	--[[Check if the player is actually within the bounds of the portal.
		Player's feet and head must be in the portal to enter.
		portal dimensions: 64 wide, 104 tall]]
		
		//must be in the portal.
		
		
		if headPos.z > 52 then return false end
		-- print("Head is in Z.")
		if (ent:OnGround() and plyPos.z+ent:GetStepSize() or plyPos.z) < -52 then return false end
		-- print("Feet are in Z.")
		if plyPos.y > 17 then return false end
		-- print("Left is in x")
		if plyPos.y < -17 then return false end
		-- print("Right is in x")
	else
		//must be in the portal.
		
		if plyPos.z > 44 then return false end
		if plyPos.z < -44 then return false end
		if plyPos.y > 20 then return false end
		if plyPos.y < -20 then return false end
	end
	return true
end

function ENT:SetType( int )
	self:SetNWInt("Potal:PortalType",int)
	self.PortalType = int
	
	if self.Activated == true then
		if SERVER then
			self:SetUpEffects(int)
		end
	end
end

function ENT:IsLinked()
	return self:GetNWBool("Potal:Linked", false)
end

function ENT:GetOther()
	return self:GetNWEntity("Potal:Other",NULL)
end

function ENT:SetUpEffects(int)

	local ang = self:GetAngles()
	ang:RotateAroundAxis(ang:Right(),-90)
	ang:RotateAroundAxis(ang:Forward(),0)
	ang:RotateAroundAxis(ang:Up(),90)
	
	local pos = self:GetPos()
	if self:OnFloor() then pos.z = pos.z - 20 end
	
end


--Returns best point to offset the player to prevent stucks.
function ENT:GetFloorOffset(pos1, ply)
	local offset = Vector(0,0,0)
	local pos = Vector(0,0,0)
	pos:Set(pos1) --stupid pointers...
	
	pos.z = pos.z - (IsValid(ply) and EyeHeight(ply) or 64) -- RMH: real eye height (was 64)
	pos = self:WorldToLocal(pos)
	pos.x = pos.x+30
	for i=0,54 do
		local openspace = util.IsInWorld(self:LocalToWorld(pos+Vector(0,0,i)))
		if openspace then
			-- print("Found no floor at -"..i)
			-- umsg.Start("DebugOverlay_Cross")
				-- umsg.Vector(self:LocalToWorld(pos+offset))
				-- umsg.Bool(true)
			-- umsg.End()
			offset.z = i
			break
		else
			-- print("Found a floor at -"..i)
			-- umsg.Start("DebugOverlay_Cross")
				-- umsg.Vector(self:LocalToWorld(pos+offset))
				-- umsg.Bool(false)
			-- umsg.End()
		end
	end
	return offset
end

function ENT:IsHorizontal()
	local p = math.Round(self:GetAngles().p)
	return p == 0
end
function ENT:OnFloor()
	local p = math.Round(self:GetAngles().p)
	return p == 270 or p == -90
end
function ENT:OnRoof()
	local p = math.Round(self:GetAngles().p)
	return p >= 90 and p <= 180
end

local function PlayerPickup( ply, ent )	
	if ent:GetClass() == "prop_portal" or ent:GetModel() == "models/blackops/portal_sides.mdl" then
		-- print("No Pickup.")
		return false
	end
end
hook.Add( "PhysgunPickup", "NoPickupPortals", PlayerPickup )
hook.Add( "GravGunPickupAllowed", "NoPickupPortals", PlayerPickup )
hook.Add( "GravGunPunt", "NoPickupPortals", PlayerPickup )