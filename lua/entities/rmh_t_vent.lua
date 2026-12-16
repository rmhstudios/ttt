-- RMH TTT - Impostor vent marker. Placed with the Sabotage Tablet; traitor-team players standing on one and
-- pressing USE travel to the next vent (see lua/terrortown/roles/rmh_t_impostor.lua).
-- Only networked to traitor-team players (SetPreventTransmit) and only drawn for them.
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Vent"
ENT.Spawnable = false
ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "VentIndex")
	self:NetworkVar("Entity", 0, "Placer")
end

function ENT:Initialize()
	self:SetModel("models/hunter/plates/plate075x075.mdl")
	self:SetMaterial("phoenix_storms/metalfloor_2-3")
	self:DrawShadow(false)
	if SERVER then
		self:SetSolid(SOLID_NONE)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
		self:SetTrigger(false)
	end
end

-- never let the map cleanup "weapon reduction" or the magneto stick touch it
ENT.CanPickup = false
function ENT:CanTool() return false end
function ENT:PhysgunPickup() return false end

if SERVER then
	function ENT:UpdateTransmitState()
		return TRANSMIT_PVS
	end
	return
end

local glow = Material("sprites/light_glow02_add")
local col_glow = Color(255, 70, 70, 160)
local col_text = Color(255, 210, 210)

function ENT:Draw()
	local lp = LocalPlayer()
	if not (IsValid(lp) and lp:GetTraitor()) then return end
	self:DrawModel()
end

function ENT:DrawTranslucent()
	local lp = LocalPlayer()
	if not (IsValid(lp) and lp:GetTraitor()) then return end

	local pos = self:GetPos() + self:GetUp() * 2
	render.SetMaterial(glow)
	render.DrawSprite(pos, 48, 48, col_glow)

	if lp:GetPos():DistToSqr(pos) < 250000 then
		local ang = self:GetAngles()
		cam.Start3D2D(pos + self:GetUp() * 0.5, ang, 0.12)
			draw.SimpleTextOutlined("VENT " .. self:GetVentIndex(), "DermaLarge", 0, -18, col_text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
			draw.SimpleTextOutlined("stand here + E", "DermaDefaultBold", 0, 14, col_text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
		cam.End3D2D()
	end
end
