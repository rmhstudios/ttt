include("shared.lua")

-- RMH perf: material/colour were rebuilt on every Draw call
local matBloodCore = Material("effects/blood_core")
local spriteColor = Color(0, 255, 0, 255)

function ENT:Draw()
	render.SetMaterial(matBloodCore)
	render.DrawSprite(self:GetPos(), 30, 30, spriteColor)
end
