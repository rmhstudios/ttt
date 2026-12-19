local speedCvar = CreateConVar("ttt_seekgull_speed", "3", {FCVAR_NOTIFY, FCVAR_REPLICATED}, "Speed the Seekgull travels (units/tick)", 0.1, 5)
local healthCvar = CreateConVar("ttt_seekgull_hp", "5", {FCVAR_NOTIFY, FCVAR_REPLICATED}, "Number of HP the Seekgull has (set to 0 to make it unkillable)", 0, 200)

if SERVER then
	AddCSLuaFile()
end

ENT.Base = "base_anim"
ENT.Type = "anim"
ENT.PrintName = "Seekgull"
ENT.Pos = Vector(0, 0, 0)
ENT.FurthestPlayerDist = nil
ENT.FurthestPlayer = nil
ENT.DistancePerTick = 2
ENT.SecondsPerTick = 0.01


if CLIENT then
	ENT.AutomaticFrameAdvance = true -- NEEDED TO MAKE IT ANIMATE
end

function ENT:PlaySpawnSounds()
	-- RMH: server only (the client copy doubled every sound) and a per-entity timer name
	-- (the shared "SeagullSoundsLoop" timer was overwritten by every new seekgull)
	if CLIENT then return end
	local tname = "RMH_SeagullSoundsLoop_" .. self:EntIndex()
	local seagullSquawks = {
		"ambient/creatures/seagull_idle1.wav",
		"ambient/creatures/seagull_idle2.wav",
		"ambient/creatures/seagull_idle3.wav",
	}
	local flappingSounds = {
		"ambient/animal/bird_flapping_1.wav",
		"ambient/animal/bird_flapping_2.wav",
		"ambient/animal/bird_flapping_3.wav",
	}
	-- RMH: volumes above 1 (2.5, 2, 3.5, 1.5) are clamped to 1 by the engine; written as 1
	self:EmitSound(seagullSquawks[math.random(#seagullSquawks)], 75, 100, 1)
	self:EmitSound(flappingSounds[math.random(#flappingSounds)], 75, 100, 1)
	local loopCount = 0
	timer.Create(tname, 2.5, 0, function()
		if IsValid(self) and not self:GetNWBool("HitTarget", false) then -- stop making sounds once seagull has hit target but wait for trails to dissipate
			local loopCount = loopCount + 1
			self:EmitSound(flappingSounds[math.random(#flappingSounds)], 75, 100, 1)
			if math.random(4) == 1 then
				self:EmitSound(seagullSquawks[math.random(#seagullSquawks)], 75, 100, 0.75)
			end
		else
			timer.Remove(tname)
		end
	end)
end

function ENT:PlayCrashSounds()
	local seagullCrashScreeches = {
		"ambient/creatures/seagull_pain1.wav",
		"ambient/creatures/seagull_pain2.wav",
		"ambient/creatures/seagull_pain3.wav",
	}
	local impactSounds = {
		"physics/flesh/flesh_strider_impact_bullet1.wav",
		"physics/flesh/flesh_strider_impact_bullet2.wav",
		"physics/flesh/flesh_strider_impact_bullet3.wav",
	}
	self:EmitSound(seagullCrashScreeches[math.random(#seagullCrashScreeches)], 75, 100, 1) -- RMH: was 3.5
	self:EmitSound(impactSounds[math.random(#impactSounds)], 75, 100, 1) -- RMH: was 1.5
end

function ENT:Initialize()
	self.DistancePerTick = speedCvar:GetFloat()
	self:SetModel("models/seagull.mdl")
	-- Make it traceable but still ghost through walls
	self:PhysicsInitBox(Vector(-30, -30, -30), Vector(30, 30, 30))
	self:SetMoveType(MOVETYPE_NOCLIP)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:EnableGravity(false)
		phys:EnableMotion(false)
	end
	local birdHealth = healthCvar:GetFloat()
	if birdHealth > 0 then
		self.MaxHealth = birdHealth
		self.CurrentHealth = birdHealth
	end
	self:PlaySpawnSounds()
	timer.Simple(0.1, function()
		if IsValid(self) then
			self:ResetSequence("Fly")
			self:SetPlaybackRate(1)
		end
	end)
	if SERVER then
		util.SpriteTrail(self, 0, Color(255, 225, 225), true, 10, 0.5, 10, 2, "trails/smoke")
	end
	self:SetNWBool("HitTarget", false)
	self:AcquireTarget()
end

hook.Add("PreRender", "Seekgull_DynamicLight", function()
	-- RMH (performance): tracked list instead of a full entity scan every frame
	for _, v in ipairs(RMH_EntsByClass and RMH_EntsByClass("ttt_seekgull_bird") or ents.FindByClass("ttt_seekgull_bird")) do
		-- Skip if invalid or if it has hit its target
		if not IsValid(v) or v:GetNWBool("HitTarget", false) then
			continue
		end

		local dlight = DynamicLight(v:EntIndex())
		if dlight then
			dlight.pos = v:GetPos()
			dlight.r = 255
			dlight.g = 255
			dlight.b = 255
			dlight.brightness = 1
			dlight.Decay = 200
			dlight.Size = 200
			dlight.DieTime = CurTime() + 0.1
		end
	end
end)

function ENT:UpdateAnimation()
    self:FrameAdvance(FrameTime())
end

function ENT:OnTakeDamage(dmginfo)
	if not IsValid(self) then return end
	local birdHealth = healthCvar:GetFloat()
	if birdHealth <= 0 then
		dmginfo:SetDamage(0) --takes no damage, cvar makes it invincible
		return
	end
	if self:GetNWBool("HitTarget", false) then return end
	if not self.CurrentHealth then return end
	self.CurrentHealth = self.CurrentHealth - dmginfo:GetDamage()
	self:EmitSound("ambient/creatures/seagull_pain" .. math.random(1,3) .. ".wav", 75, 100, 1)
	if self.CurrentHealth <= 0 then
		self:OnKilled(dmginfo)
	end
end

function ENT:OnKilled(dmginfo)
    self:PlayCrashSounds()
    -- Spawn dead ragdoll version
    local deadSeagull = ents.Create("prop_ragdoll")
    deadSeagull:SetModel("models/seagull.mdl")
    deadSeagull:SetPos(self:GetPos())
    deadSeagull:SetAngles(self:GetAngles())
    deadSeagull:Spawn()
    deadSeagull:SetCollisionGroup(COLLISION_GROUP_WORLD)
    local phys = deadSeagull:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetVelocity(VectorRand() * 200)
    end
    self:SetNWBool("HitTarget", true)
    self:SetNoDraw(true)
    self:SetRenderMode(RENDERMODE_NONE)

    timer.Simple(8, function()
        if IsValid(self) then self:Remove() end
    end)
end

function ENT:AcquireTarget()
	self.FurthestPlayer = nil
	self.FurthestPlayerDist = nil
	
	self.PosStart = self:GetPos()

	for _, ply in player.Iterator() do
		-- Don't chase dead players
		if ply:Alive() and not (ply == self.Owner) and not ply:IsSpec() then
			local plyDist = self.PosStart:Distance(ply:GetPos())

			if not self.FurthestPlayerDist or self.FurthestPlayerDist < plyDist then
				self.FurthestPlayerDist = plyDist
				self.FurthestPlayer = ply
			end
		end
	end
end



function ENT:Think()
	self:UpdateAnimation()
	
	self.Pos = self:GetPos()

	-- Don't chase anything if there is no furthest player, or they are dead
	if SERVER then
		if IsValid(self.FurthestPlayer) and self.FurthestPlayer:Alive() and not self.FurthestPlayer:IsSpec() then
			if IsValid(self) and not self:GetNWBool("HitTarget", false) then
				local distToTarget = self.Pos:Distance(self.FurthestPlayer:GetPos())
				if distToTarget < 60 then --was 60
					-- Collide with close enough players
					local dmg = DamageInfo()
					dmg:SetDamage(1)
					dmg:SetDamageType(DMG_CLUB)
					dmg:SetInflictor(self)
					dmg:SetAttacker(IsValid(self.Owner) and self.Owner or self) -- RMH: NULL owner is truthy
					self.FurthestPlayer:TakeDamageInfo(dmg)
					self:PlayCrashSounds()
					local deadSeagull = ents.Create( "prop_ragdoll" ) 
					deadSeagull:SetModel("models/seagull.mdl")
					local spawnDeadSeagullPos = self:GetPos() -- RMH: was a global
					deadSeagull:SetPos(spawnDeadSeagullPos)
					deadSeagull:SetAngles(self:GetAngles())
					self:SetNoDraw(true)
					self:SetRenderMode(RENDERMODE_NONE)
					deadSeagull:Spawn()
					deadSeagull:SetCollisionGroup(COLLISION_GROUP_WORLD)
					local phys = deadSeagull:GetPhysicsObject()
					if ( !IsValid( phys ) ) then deadSeagull:Remove() return end
					-- self:Remove() removing the entity deletes the sprite trail!
					self:SetNWBool("HitTarget", true)
					timer.Simple(11, function()
						if IsValid(self) then
							self:Remove() -- wait until the trail has dissipated, then remove the entity 
						end
					end)	
				else
					-- Else chase players down
					local targetPos = self.FurthestPlayer:GetPos() + Vector(0, 0, 52) --target 52 units above nearest player to target their upper body, rather than flying to their origin (at their feet)
					local direction = (targetPos - self:GetPos()):Angle()
					self:SetAngles(direction)
					local forward = self:GetForward()
					-- forward:Rotate(Angle(0, 90, 0))
					self.Pos:Add(forward * self.DistancePerTick)
					self:SetPos(self.Pos)
				end
			end
		else -- original target no longer valid, change to someone else:
			self.FurthestPlayer = nil
			self.FurthestPlayerDist = nil
			for _, ply in player.Iterator() do			
				if ply:Alive() and not (ply == self.Owner) and not ply:IsSpec() then
					local plyDist = self.PosStart:Distance(ply:GetPos()) -- PostStart has to be separate because you are still measuring furthest player from the point grenade detonated, not from the point it changed target
					if not self.FurthestPlayerDist or self.FurthestPlayerDist < plyDist then
						self.FurthestPlayerDist = plyDist
						self.FurthestPlayer = ply
					end
				end
			end
		end
	end

	local nextThink = CurTime() + self.SecondsPerTick


	if SERVER then
		self:NextThink(nextThink)
	else
		self:SetNextClientThink(nextThink)
	end

	return true
end