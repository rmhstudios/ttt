include( 'shared.lua' )


local MIN_EMIT_SPEED = 220 


function ENT:Initialize()

	self.Emitter = ParticleEmitter( self:GetPos(), true )
	self.NextEmit = CurTime()

end


function ENT:Draw()

	self:DrawModel()
	

	local speed = self:GetVelocity():Length()
	if speed <= MIN_EMIT_SPEED then return end
	

	if self.NextEmit > CurTime() then return end
	self.NextEmit = CurTime() + math.Clamp( math.Rand( 70, 110 ) / ( speed - MIN_EMIT_SPEED ), 0.04, 0.4 )
	
	local mypos = self:GetPos()
	mypos.z = mypos.z + 10
	
	self.Emitter:SetPos( mypos )
	
	local size = math.Rand( 3, 5 )
	
end


function ENT:OnRemove()

	--self.Emitter:Finish()

end

