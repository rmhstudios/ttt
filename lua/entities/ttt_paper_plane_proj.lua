AddCSLuaFile()
if SERVER then -- RMH: resource.* is server-only
resource.AddFile( "models/props/c_paperplane/c_paperplane.mdl" )
resource.AddFile("materials/models/props/c_paperplane/c_paperplane_tex.vmt")
end

ENT.Type = "anim"

local shouldBeDestroyable = CreateConVar( "ttt_paper_plane_destroyable", 1 , {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_LUA_SERVER}, "Should the paper plane be destoyable?" )
local paperPlaneHealth = CreateConVar( "ttt_paper_plane_health", 200 , {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_LUA_SERVER}, "How much health should the paper plane have?" )
local renderHealthbar = CreateConVar( "ttt_paper_plane_render_healthbar", 0 , {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_LUA_SERVER}, "Should the paper plane render a healthbar?" )
local targetJester = CreateConVar( "ttt_paper_plane_target_jester", 0 , {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_LUA_SERVER}, "Should the paper plane target jesters for custom roles?" )

AccessorFunc(ENT, "thrower", "Thrower")

function ENT:Initialize()
	self:SetModel("models/props/c_paperplane/c_paperplane.mdl" )
	self:PhysicsInit( SOLID_VPHYSICS )
	self:SetSolid( SOLID_VPHYSICS )
	self:SetMoveType( MOVETYPE_VPHYSICS )
	self:SetHealth(paperPlaneHealth:GetInt())
	if SERVER then
		util.SpriteTrail(self, 0, Color(255,0,0), false, 25, 1, 4, 1/(15+1)*0.5, "trails/laser.vmt")
	end

	local phys = self:GetPhysicsObject()
	if phys:IsValid() then
		phys:EnableGravity(false)
	end
end

function ENT:Think()
	self:SearchPlayer()
	self:NextThink( CurTime() )
	return true
end

-- RMH: Town of Terror aware target filter (vanilla branch compared exact role ids, so a traitor's plane
-- chased other traitor-team roles and never distinguished Jester etc.)
local function RMH_IsPlaneTarget(thrower, v)
	if RMHTTT and RMHTTT.IsTraitorTeam and RMHTTT.RoleTeam then
		if ROLE_JESTER and v:GetRole() == ROLE_JESTER and not targetJester:GetBool() then return false end
		if RMHTTT.IsTraitorTeam(thrower) then return not RMHTTT.IsTraitorTeam(v) end
		return RMHTTT.RoleTeam(v:GetRole()) ~= RMHTTT.RoleTeam(thrower:GetRole())
	end
	return v:GetRole() ~= thrower:GetRole()
end

function ENT:SearchPlayer()
	if SERVER then
		local thrower = self:GetThrower()
		-- RMH: thrower left the server -> nothing to attribute or compare teams with
		if not IsValid(thrower) then return end

		-- RMH: this ran ents.FindInSphere(5000) every single tick. Re-scan for the closest target 4x per
		-- second and keep steering towards the cached target every tick (same homing behaviour).
		local closestPlayer = self.RMH_Target
		if (self.RMH_NextScan or 0) <= CurTime() or not (IsValid(closestPlayer) and closestPlayer:Alive() and not closestPlayer:IsSpec()) then
		self.RMH_NextScan = CurTime() + 0.25
		local pos = self:GetPos();
		local sphere = ents.FindInSphere(pos, 5000)
		local playersInSphere = {}

		for key, v in pairs(sphere) do
			if TTT2 then
				if v:IsPlayer() and v:Alive() and not v:IsSpec() and v:GetTeam() ~= thrower:GetTeam() then
					table.insert(playersInSphere, v)
				end
			elseif CR_VERSION then
				if v:IsPlayer() and v:Alive() and not v:IsSpec() and not v:IsSameTeam(thrower) and not (not targetJester:GetBool() and v:IsJesterTeam()) then
					table.insert(playersInSphere, v)
				end
			else
				if v:IsPlayer() and v ~= thrower and v:Alive() and not v:IsSpec() and RMH_IsPlaneTarget(thrower, v) then
					table.insert(playersInSphere, v)
				end
			end
		end

		closestPlayer = self:GetClosestPlayer(self, playersInSphere)
		self.RMH_Target = closestPlayer
		end

		if (closestPlayer ~= nil) then
			local tracedata = {};
				tracedata.start = closestPlayer:GetShootPos();
				tracedata.endpos = self:GetPos();
				tracedata.filter = { self, closestPlayer };
				local tr = util.TraceLine(tracedata)
				if tr.HitPos == tracedata.endpos then
					local phys = self:GetPhysicsObject()
					if IsValid(phys) then -- RMH: guard
					phys:ApplyForceCenter((self:GetPos() - closestPlayer:GetShootPos())*-200 )
					phys:SetAngles((self:GetPos() - closestPlayer:GetShootPos()):Angle())
					end
				end
		end
	end
end

function ENT:GetClosestPlayer(entity, players)
	local pos = entity:GetPos()
	local closestPlayer = players[1]
	for k, v in pairs(players) do
		if (pos:Distance(v:GetPos()) < pos:Distance(closestPlayer:GetPos())) then
			closestPlayer = v
		end
	end
	return closestPlayer
end

function ENT:Touch( entity )
	if self.RMH_Exploded then return end -- RMH: Touch can fire several times before Remove() takes effect
	if entity:IsPlayer() and entity ~= self:GetThrower() then
		self.RMH_Exploded = true
		local pos = self:GetPos()
		-- RMH: the inflictor weapon entity was created and never removed (one leaked entity per explosion)
		local inflictor = ents.Create("weapon_ttt_paper_plane")
		local dmgInfo = DamageInfo()
		local thrower = self:GetThrower()

		dmgInfo:SetDamageType(DMG_BLAST)
		dmgInfo:SetAttacker(IsValid(thrower) and thrower or self)
		dmgInfo:SetInflictor(IsValid(inflictor) and inflictor or self)
		dmgInfo:SetDamage(200)

		util.BlastDamageInfo( dmgInfo, pos, 150 )
		if IsValid(inflictor) then inflictor:Remove() end

		local effect = EffectData()
		effect:SetOrigin(pos)
		effect:SetStart(pos)

		util.Effect("Explosion", effect, true, true)
		self:Remove()
	end
end

function ENT:OnTakeDamage(damage)
	if shouldBeDestroyable:GetBool() then
	 local dmg = self:Health() - damage:GetDamage()
	 self:SetHealth(dmg)

		if (self:Health() <= 0) then
			local pos = self:GetPos()
			local effect = EffectData()

			effect:SetStart(pos)
			effect:SetOrigin(pos)
			util.Effect("cball_explode", effect, true, true)
			self:Remove()
		end
	end
end

-- RMH perf: health bar colours were new Color objects on every frame for every plane
local RMH_BarBgCol, RMH_BarFgCol, RMH_BarTextCol = Color(255, 0, 0, 20), Color(0, 255, 0, 120), Color(255,255,255,255)

function ENT:Draw()
	if IsValid(self) then
		self:DrawModel()
		if renderHealthbar:GetBool() then
			local pos = self:GetPos() + Vector(0, 0, 20)
			local ang = Angle(0, LocalPlayer():GetAngles().y - 90, 90)
			surface.SetFont("Default")
			local width = 200 / 1.5

			cam.Start3D2D(pos, ang, 0.3)
				draw.RoundedBox( 5, -width / 2, -5, 200 / 1.5, 15, RMH_BarBgCol )
				draw.RoundedBox( 5, -width / 2 , -5, (self:Health() / paperPlaneHealth:GetInt() * 200) / 1.5, 15, RMH_BarFgCol )
				draw.SimpleText("Paper Plane", "ChatFont", 0, -5, RMH_BarTextCol, TEXT_ALIGN_CENTER)
			cam.End3D2D()
		end
	end
end

function OnHitThrower( victim, attacker )
	if (attacker:GetDamageType() == DMG_CRUSH) then
		if IsValid(attacker:GetInflictor()) and attacker:GetInflictor():GetClass() == "ttt_paper_plane_proj" then -- RMH: guard NULL
			if (victim == attacker:GetInflictor():GetThrower()) then
				attacker:ScaleDamage( 0 )
			end
		end
	end
end
hook.Add( "EntityTakeDamage", "OnHitThrower", OnHitThrower )
