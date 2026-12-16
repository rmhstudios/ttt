if SERVER then
	AddCSLuaFile()
end

ENT.Base 		= "base_anim"
ENT.Type 		= "anim"
ENT.AutomaticFrameAdvance = true
ENT.Spawnable 		= false
ENT.AdminSpawnable 	= false
ENT.PrintName		= "Fortnite Health Glow"

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:Initialize()
	self:SetHealth(100)
	self.MaxHealth = 100
	self.GlowAlpha = 1
	
--self:SetMoveType(MOVETYPE_NONE)
	--self:SetSolid(SOLID_VPHYSICS)
	self:SetNoDraw(true)
	--self:SetModel("models/fortnitea31/buildingparts/pbw/wood/wood_wall.mdl")
	
		self:SetColor( Color( 255, 255, 255, self.GlowAlpha ) )
	self:SetRenderMode( RENDERMODE_TRANSALPHA )
end

function ENT:Think()
	--print(self:GetNoDraw())
	--print("test")
	self.GlowAlpha = math.max((1 - (self:Health() / self.MaxHealth)) * 80, 1)
end

function ENT:Draw()
	--print(self:GetModel())
	
	render.OverrideDepthEnable( false, false )
	self:SetMaterial("models/building_correct", true)
	self:SetColor( Color( 255, 255, 255, self.GlowAlpha ) )
	self:SetRenderMode( RENDERMODE_TRANSALPHA )
	
	self:DrawModel()
	
end