if SERVER then
	AddCSLuaFile()
end

ENT.Base 		= "base_anim"
ENT.Type 		= "anim"
ENT.AutomaticFrameAdvance = true
ENT.Spawnable 		= false
ENT.AdminSpawnable 	= false
ENT.PrintName		= "Fortnite Building"

ENT.RenderGroup = RENDERGROUP_NORMAL

local collided = false
local ent = self

entityCount = entityCount or 0 -- RMH: keep the counter on Lua refresh (global kept for compatibility)

local fortnite_lowRes = CreateConVar("fortnite_low_res_textures", 0, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Should low resolution textures be used for a better performance")

function ENT:Initialize()
	
	entityCount = (entityCount + 1) % 10000
	
	
	self.EntityCount = entityCount
	-- if CLIENT then 
		-- self.VisualizeModel = false
		-- timer.Create("Fortnite_Initialization_Timer" .. tostring(entityCount), 0.1, 1, function()
			-- self.VisualizeModel = true
		-- end)
		-- entityCount = (entityCount + 1) % 10000
	--self:SetMaterial("models/building_correct", true)
	
	self:SetHealth(20)
	
	self:CalculateHealthValues()
	
	self.HealthGained = 0
	self.MaxHealthGain = self:GetMaxHealth() - self:Health()
	
	self.MaterialChanged = false
	
	if SERVER then
	timer.Create("Fortnite_Initialization_Timer" .. tostring(entityCount), 1.0 / self.HealthReg, self.MaxHealthGain, function()
			--print("test")
			if(!IsValid(self)) then return end
			-- if(self:Health() > 22) then
				-- self:SetMaterial(nil, true)
			-- end
			
			self.HealthGained = self.HealthGained + 1
			self:SetHealth(self:Health() + 1)
			--print(self:Health())
			
	end)
	end
	--print(entityCount)
	
	self.HealthGlowModelSet = false
	
	self:PhysicsInit( SOLID_VPHYSICS ) -- RMH: result went into the global 'test'
	local phys = self:GetPhysicsObject()
	-- RMH: phys can be invalid (notably clientside) -> "Tried to use a NULL physics object"
	if ( IsValid( phys ) ) then 
		phys:SetMass( 0.5 ) 
		phys:EnableGravity(false)
		phys:EnableMotion(false)
	end
	
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	
	if CLIENT then return end
	
	self.HealthGlow = ents.Create("ent_fortnitestructure_healthglow")
	--self:SetNWEntity("HealthGlow", self.HealthGlow)
	
	 self.HealthGlow:SetHealth(self:Health())
	 self.HealthGlow.MaxHealth = self:GetMaxHealth()
	 self.HealthGlow:Spawn()
	 
	 self:SetNWEntity("HealthGlow", self.HealthGlow)
end

function ENT:ChangeMaterialToLowRes()
	if !fortnite_lowRes:GetBool() then return end
	
	local material = self.Material
	local mode = self.Mode
--print(self.HealthReg)

	if material == FORTNITE_WOOD then
		self:SetMaterial("models/low_res/wood/t_pbw_w1_d", true)
		return
	elseif material == FORTNITE_STONE then
		if mode == FORTNITE_STAIRS ||  mode == FORTNITE_FLOOR then
			self:SetMaterial("models/low_res/brick/brick1_floor_d", true)
			return
		else
			self:SetMaterial("models/low_res/brick/brick1_d", true)
			return
		end
	else
		self:SetMaterial("models/low_res/metal/t_metal_l1", true)
		return
	end
end

function ENT:CalculateHealthValues()
local material = self.Material
local mode = self.Mode
--print(self.HealthReg)

	if material == FORTNITE_WOOD then
		if mode == FORTNITE_STAIRS then
			self.HealthReg = 26
			self:SetHealth(95)
			if SERVER then self:SetMaxHealth(190) end
			return
		elseif mode == FORTNITE_ROOF then
			self.HealthReg = 26
			self:SetHealth(95)
			if SERVER then self:SetMaxHealth(190) end
			return
		elseif mode == FORTNITE_WALL then
			self:SetHealth(100)
			if SERVER then self:SetMaxHealth(200) end
			self.HealthReg = 28
			return
		elseif mode == FORTNITE_FLOOR then
			self:SetHealth(95)
			if SERVER then self:SetMaxHealth(190) end
			self.HealthReg = 26
			return
		end
	elseif material == FORTNITE_STONE then
		if mode == FORTNITE_STAIRS then
			self:SetHealth(84)
			if SERVER then self:SetMaxHealth(280) end
			self.HealthReg = 28
			return
		elseif mode == FORTNITE_ROOF then
			self:SetHealth(84)
			if SERVER then self:SetMaxHealth(280) end
			self.HealthReg = 28
			return
		elseif mode == FORTNITE_WALL then
			self:SetHealth(90)
			if SERVER then self:SetMaxHealth(300) end
			self.HealthReg = 30
			return
		elseif mode == FORTNITE_FLOOR then
			self:SetHealth(84)
			if SERVER then self:SetMaxHealth(280) end
			self.HealthReg = 28
			return
		end
	else
		if mode == FORTNITE_STAIRS then
			self:SetHealth(74)
			if SERVER then self:SetMaxHealth(370) end
			self.HealthReg = 28
			return
		elseif mode == FORTNITE_ROOF then
			self:SetHealth(74)
			if SERVER then self:SetMaxHealth(370) end
			self.HealthReg = 28
			return
		elseif mode == FORTNITE_WALL then
			self:SetHealth(80)
			if SERVER then self:SetMaxHealth(400) end
			self.HealthReg = 30
			return
		elseif mode == FORTNITE_FLOOR then
			self:SetHealth(74)
			if SERVER then self:SetMaxHealth(370) end
			self.HealthReg = 28
			return
		end
	end
end

function ENT:PlaySetSound()
	local material = self.Material
	if(material == FORTNITE_WOOD) then
		self:EmitSound("physics/plaster/ceiling_tile_impact_hard1.wav",80, 100, 1.0) -- RMH: was level 150 (map-wide)
	elseif(material == FORTNITE_STONE) then
		self:EmitSound("physics/plaster/ceiling_tile_impact_hard1.wav",80, 100, 1.0) -- RMH: was level 150 (map-wide)
	elseif(material == FORTNITE_METAL) then
		self:EmitSound("physics/plaster/ceiling_tile_impact_hard1.wav",80, 100, 1.0) -- RMH: was level 150 (map-wide)
	end
end

function ENT:PlayBuildingSounds()
	local material = self.Material
	if(material == FORTNITE_WOOD) then
		self:EmitSound("fortnite/wood.wav",75, 100, 0.3)
	elseif(material == FORTNITE_STONE) then
		self:EmitSound("fortnite/bricks.wav",75, 100, 0.3)
	elseif(material == FORTNITE_METAL) then
		self:EmitSound("fortnite/metal.wav",75, 100, 0.3)
	end
end

function ENT:ConnectedToGround()
	if(self.CollideWithGround) then return true end
	--print("not on Ground")
	for k, v in pairs( ents.FindByClass( "ent_fortnitestructure" ) ) do
		v.visited = false
	end
	
	local checkEnts = table.Copy(self.Neighbours)
	
	--PrintTable(checkEnts)
	
	while(#checkEnts > 0 ) do -- RMH (performance): # instead of table.Count (a full count) on every loop
		local currentEnt = table.remove(checkEnts, 1)
		
		--PrintTable(checkEnts)
		
		if IsValid(currentEnt) && !currentEnt.visited then
			if currentEnt.CollideWithGround then return true end
			table.Add(checkEnts, currentEnt.Neighbours)
			currentEnt.visited = true
		end
	end
	
	return false
end

function ENT:OnRemove()
	if CLIENT || !IsValid(self.HealthGlow) then return end
	self.HealthGlow:Remove()
end

	
function ENT:Think()
	--PrintTable(self.Neighbours)
	
	--if SERVER then print(self) PrintTable(self.Neighbours) end
	-- -- if(SERVER && !self:ConnectedToGround()) then 
		-- -- print("not connected to ground")
		-- -- self:Remove()
	
	-- -- end
	
	if !self.MaterialChanged && self.Material != nil && self.Mode != nil then
		self:ChangeMaterialToLowRes()
		self.MaterialChanged = true
	end
	
	--print(self:GetModel())
	--print(self:GetNWEntity("HealthGlow"))
	if CLIENT then self.HealthGlow = self:GetNWEntity("HealthGlow") end
	
	if(!IsValid(self.HealthGlow)) then return end
	
	if(!self.HealthGlowModelSet && self:GetModel() != nil && SERVER) then
		self.HealthGlowModelSet = true
		self.HealthGlow:SetModel(self:GetModel())
		self.HealthGlow:SetNoDraw(false)
	end
	
	--self.HealthGlow:SetModel(self:GetModel())
	-- RMH (performance): the glow used to be moved, re-parented and given health on every think of every piece
	-- (server and client). Once parented it follows the piece by itself; health is copied when it changes.
	if self.HealthGlow:GetParent() ~= self then
		self.HealthGlow:SetPos(self:GetPos())
		self.HealthGlow:SetAngles(self:GetAngles())
		self.HealthGlow:SetParent(self)
		self.HealthGlow:SetMoveType( MOVETYPE_NONE )
	end
	if self.HealthGlow:Health() ~= self:Health() then self.HealthGlow:SetHealth(self:Health()) end
	  self.HealthGlow.MaxHealth = self:GetMaxHealth()
	--self.HealthGlow:SetGlowAlpha()
	--print(self:Health())
	--self:SetMaterial("models/building_wrong", true)
	--self:SetColor( Color( 255, 255, 255, 2 ) )
	--self:SetRenderMode( RENDERMODE_TRANSALPHA )

end

function ENT:OnTakeDamage(damage)
 if damage:GetDamage() <= 0 then return end
 if(damage:GetDamageType() == DMG_CLUB) then
	self:SetHealth(self:Health() - 1.5 * damage:GetDamage())
 elseif(damage:GetDamageType() == DMG_BLAST) then
	self:SetHealth(self:Health() - 2.0 * damage:GetDamage())
 else
	self:SetHealth(self:Health() - 1.2 * damage:GetDamage())
 end
 
 if(self:Health() <= 0 && SERVER) then
	
	local neighbours = self.Neighbours
	local selfEntityCount = self.EntityCount
	-- for k, v in pairs(neighbours) do
		-- if(IsValid(v) && !v:ConnectedToGround()) then
			-- v:TakeDamage(1000, damage:GetAttacker(), damage:GetInflictor())
		-- end
	-- end
	--print(self.EntityCount)
	-- RMH: the CTakeDamageInfo object must not be used after this callback returns (the engine reuses it);
	-- capture the attacker now so collapse damage is credited to whoever broke the structure.
	local attacker = damage:GetAttacker()
	neighbours = neighbours or {}
	timer.Create("Fortnite_Destroy_Timer" .. tostring(selfEntityCount), 0.08, 4, function()
		--print(entityCount)
		for k, v in pairs(neighbours) do
			if(IsValid(v) && !v:ConnectedToGround()) then
				v:TakeDamage(v:GetMaxHealth() / 4, IsValid(attacker) and attacker or game.GetWorld(), nil)
			end
		end
	end)
	self:Remove()
 end
end


function ENT:Draw()
	render.OverrideDepthEnable( true, true )
	local glowAlpha = (((self:Health() / self:GetMaxHealth())) * 55) + 200
	--print(glowAlpha)
	--render.OverrideDepthEnable( true, true )
	--self:SetMaterial(nil, true)
	self:SetColor( Color( 255, 255, 255, glowAlpha ) )
	self:SetRenderMode( RENDERMODE_TRANSALPHA )
	
	self:DrawModel()
	
	--if not IsValid(self.Owner) || LocalPlayer() == self.Owner then return end
	--if not IsValid(self.Owner) then return end
	
	if LocalPlayer():GetEyeTrace().Entity != self then render.OverrideDepthEnable( false, false ) return end
	
	local vectorBetweenPlayerAndProp = (LocalPlayer():GetPos() - self:GetPos()):GetNormalized()
	local pos = self:GetPos() + Vector(0, 0, 100)
	
	if(self:GetAngles() == Angle(0, 0, 0)) then
		pos = pos + Vector(80, 0, 0)
	end
	if(self:GetAngles() == Angle(0, 90, 0)) then
		pos = pos + Vector(0, 80, 0)
	end
	if(self:GetAngles() == Angle(0, 180, 0)) then
		pos = pos + Vector(-80, 0, 0)
	end
	if(self:GetAngles() == Angle(0, 270, 0) || self:GetAngles() == Angle(0, -90, 0)) then
		pos = pos + Vector(0, -80, 0)
	end
	
	local llb, urb = self:GetModelBounds()
	llb = self:LocalToWorld(llb)
	urb = self:LocalToWorld(urb)
	
	--change llb and urb to the correct positions
	local t = llb.x
	llb = Vector(urb.x, llb.y, llb.z)
	urb = Vector(t, urb.y , urb.z)
	
	local lrb = Vector(llb.x, urb.y, llb.z)
	local ulb = Vector(urb.x, llb.y, urb.z)
	--adapt positions of llb and urb when turned
	if(self:GetAngles() == Angle(0, -90 , 0) || self:GetAngles() == Angle(0, 90, 0)) then
		local t = Vector(llb.x, llb.y, llb.z)
		llb = Vector(urb.x, urb.y, llb.z)
		urb = Vector(t.x, t.y , urb.z)
	end
	
	local lowerMiddle = (llb + lrb) / 2.0
	local upperMiddle = (ulb + urb) / 2.0
	local leftMiddle = (llb + ulb) / 2.0
	local rightMiddle = (lrb + urb) / 2.0
	local middle = (lowerMiddle + upperMiddle) / 2.0
	
	pos = (middle)
	
	--local pos = self:GetPos() + Vector(0, 0, 100) + vectorBetweenPlayerAndProp * 200
	--local ang = self:GetAngles()
	local ang = Angle(0, LocalPlayer():GetAngles().y - 90, 120 - LocalPlayer():GetAngles().p)
	surface.SetFont("Fortnite_Structure_Font")
	local width = 200 / 1.5
	
	render.OverrideDepthEnable( false, false )
	cam.Start3D2D(pos, ang, 0.3)
		cam.IgnoreZ( true )
		draw.RoundedBox( 5, -width / 2, -5, 100 * 2 / 1.5, 15, Color(181, 27, 19, 220) )
		draw.RoundedBox( 5, -width / 2 , -5, (self:Health() / self:GetMaxHealth()) * 200 / 1.5, 15, Color(26, 182, 19, 220) )
		draw.SimpleText( tostring(self:Health()) .. " / " .. tostring(self:GetMaxHealth()), "Fortnite_Structure_Font", 0, -7, Color(255,255,255,255), TEXT_ALIGN_CENTER)
	cam.End3D2D()
	
	render.OverrideDepthEnable( true, true )
	render.OverrideColorWriteEnable( true, false)
	cam.Start3D2D(pos, ang, 0.3)
		draw.RoundedBox( 5, -width / 2, -5, 100 * 2 / 1.5, 15, Color(0, 0, 0, 255) )
		--render.OverrideColorWriteEnable( true, true)
		render.OverrideColorWriteEnable( false, false)
		render.OverrideDepthEnable( false, false )
	cam.End3D2D()
	
	cam.Start3D()
	cam.End3D()
end