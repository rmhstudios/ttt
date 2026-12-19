AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim" -- RMH: explicit base

ENT.NextUse = 0
function ENT:Initialize()


	
	self:SetModel("models/props_c17/suitcase_passenger_physics.mdl")
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetSolid(SOLID_BBOX)
	self:SetCollisionGroup(COLLISION_GROUP_NONE)
	  

		if SERVER then
			self.Entity:NextThink(CurTime() + 1.5)
		end



end


-- RMH: colours cached instead of allocated every frame
local RMH_BoxCol = Color(10, 90, 140, 100)
local RMH_TextCol = Color(255, 255, 255, 255)
local RMH_LabelOff = Vector(0, 0, 20) -- RMH perf: constant offset hoisted out of Draw (only read)

function ENT:Draw() 
	if IsValid(self) then
	self:DrawModel()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local pos = self:GetPos() + RMH_LabelOff
	local ang = Angle(0, lp:GetAngles().y - 90, 90)
	surface.SetFont("Default")
	local width = surface.GetTextSize("What could be in here?") + 120
	
	cam.Start3D2D(pos, ang, 0.3)
	
	draw.RoundedBox( 5, -width / 2 , -5, width, 15, RMH_BoxCol )
	draw.SimpleText("Press [E] to receive your Item!", "ChatFont", 0, -5, RMH_TextCol, TEXT_ALIGN_CENTER)
	cam.End3D2D()
end
end
	


function ENT:Use(ply)

	if (self.NextUse < CurTime()) then
		local t_weapons = {}
		local value = 0

	
		for _, v in pairs( weapons.GetList() ) do
  
			-- RMH: most weapons have no CanBuy table (table.HasValue(nil) errored on every use)
			if istable( v.CanBuy ) and table.HasValue( v.CanBuy, ROLE_TRAITOR ) then
				table.insert( t_weapons, v.ClassName )
				value = value + 1
			end
		end
		if value == 0 then return end
		local weapon = math.random(1,value) -- RMH: was a global



		if not IsFirstTimePredicted() then return end
			self.NextUse = CurTime() + 2


			local effect = EffectData()
			effect:SetOrigin(self:GetPos() + Vector(0,0, 10))
			effect:SetStart(self:GetPos() + Vector(0,0, 10))
		
			util.Effect("cball_explode", effect, true, true )


			self:SpawnWeapon(t_weapons[weapon])
			sound.Play( "ambient/levels/labs/electric_explosion3.wav", self:GetPos())

			self:Remove()
	end
end

function ENT:SpawnWeapon(wp)
	if SERVER then
		local ply = self.Owner
		local suitcase = ents.Create(wp)
		if not IsValid(suitcase) then return end -- RMH
			
				
				suitcase:SetPos(self:GetPos())
				suitcase:Spawn()
				
				local phys = suitcase:GetPhysicsObject()
				
					if IsValid(phys) then
						
						phys:SetMass(200)
					end 
					self.ENT = suitcase
				
			end
		
	end

	
