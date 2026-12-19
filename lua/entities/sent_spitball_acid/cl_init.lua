include("shared.lua")

-- RMH perf: material/colour were rebuilt on every Draw call
local matBloodCore = Material("effects/blood_core")
local spriteColor = Color(115, 155, 0, 255)

function ENT:Draw()
	render.SetMaterial(matBloodCore)
	render.DrawSprite(self:GetPos(), 45, 45, spriteColor)
end
