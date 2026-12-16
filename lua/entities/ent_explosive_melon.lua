AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false

-- RMH balance: blast was 120 dmg / r150 (lethal only within ~25 units of the impact), so the 1-credit,
-- single-shot launcher rarely killed anyone. Now a reliable single kill with some splash.
local RMH_CVar = (RMHTTT and RMHTTT.CVar) or function(n, d, h, mn, mx) return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED}, h, mn, mx) end
local cv_dmg = RMH_CVar("rmh_melon_damage", 150, "Melon launcher blast damage at the centre (original 120)", 0, 1000)
local cv_radius = RMH_CVar("rmh_melon_radius", 250, "Melon launcher blast radius (original 150)", 0, 1000)

-- RMH: removed Material() of a .mdl path and per-frame vector/angle math whose results were unused
function ENT:Draw()
	self:DrawModel()
end


 
function ENT:Initialize()
 
	self:SetModel( "models/props_junk/watermelon01.mdl" )
	self:PhysicsInit( SOLID_VPHYSICS )      
	self:SetMoveType( MOVETYPE_VPHYSICS )   
	self:SetSolid( SOLID_VPHYSICS )         
 
        local phys = self:GetPhysicsObject()
	-- RMH: server only and owner guard (client Initialize indexed a NULL owner)
	if SERVER and (phys:IsValid()) and IsValid(self:GetOwner()) then
		phys:Wake()
		local velocity = self:GetOwner():GetAimVector()
	velocity = velocity * 100000
	velocity = velocity + ( VectorRand() * 1 ) 
	phys:ApplyForceCenter( velocity )
	end
end

function ENT:PhysicsCollide( data, physobj )
	-- RMH: explode once (several collisions can arrive before Remove takes effect) and outside the
	-- physics callback; attacker falls back to the melon if the shooter left
	if CLIENT or self.RMH_Exploded then return end
	self.RMH_Exploded = true
	timer.Simple(0, function()
	if not IsValid(self) then return end
	local owner = self:GetOwner()
	local ent = ents.Create( "env_explosion" )
	ent:SetPos( self:GetPos() )
	ent:SetOwner( owner )
	ent:SetPhysicsAttacker( self )
	ent:Spawn()
	ent:SetKeyValue( "iMagnitude", "0" )
	ent:Fire( "Explode", 0, 0 )
	
	util.BlastDamage( self, IsValid(owner) and owner or self, self:GetPos(), cv_radius:GetFloat(), cv_dmg:GetFloat() ) -- RMH: was r150 / 120

	self:Remove()
	end)
end
