include("shared.lua")

function ENT:Draw()
	render.SetMaterial(Material("effects/blood_core"))
	render.DrawSprite(self:GetPos(), 30, 30, Color(0, 255, 0, 255))
end
