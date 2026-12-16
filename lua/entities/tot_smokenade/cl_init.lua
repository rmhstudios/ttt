include("shared.lua")

ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:Draw()
	self.BaseClass.Draw(self)
end

function ENT:DrawTranslucent()
	self.BaseClass.DrawTranslucent(self)
end
