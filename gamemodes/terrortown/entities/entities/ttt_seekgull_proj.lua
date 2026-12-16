AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model( "models/weapons/w_grenade.mdl" )
--this is newv
ENT.WorldMaterial = 'Seekgull/models/items/w_grenadesheet_proj'
--this is new^
ENT.GrenadeLight = Material("sprites/light_glow02_add")
ENT.GrenadeColor = Color(180, 180, 180)
--new thing for grenade sprite

AccessorFunc( ENT, "radius", "Radius", FORCE_NUMBER )
AccessorFunc( ENT, "dmg", "Dmg", FORCE_NUMBER )

function ENT:Initialize()
	--new code for custom skin
	self:SetModel("models/weapons/w_grenade.mdl")
	self:SetSubMaterial(0, self.WorldMaterial)
	   self.Entity:EmitSound( "weapons/slam/throw.wav", SNDLVL_100dB )
	--code for sprite trail
		if SERVER then
		util.SpriteTrail(self, 0, Color(180, 180, 180), false, 25, 1, 4, 1/(15+1)*0.5, "trails/laser.vmt")
	end
	--old sprite trail util.SpriteTrail(self, 0, self.GrenadeColor, false, 1.25, 0, 0.35, 1/1.25 * 0.5, "trails/laser.vmt")
	--
   if not self:GetRadius() then self:SetRadius( 250 ) end
   if not self:GetDmg() then self:SetDmg( 0 ) end

   return self.BaseClass.Initialize( self )

end

function ENT:Draw()
    self:DrawModel()
    render.SetMaterial(self.GrenadeLight)
    render.DrawSprite(self:GetUp() * 4.5 + self:GetPos(), 12.5, 12.5, self.GrenadeColor)
end


function ENT:Explode( tr )
   if SERVER then
      self:SetNoDraw( true )
      self:SetSolid( SOLID_NONE )

      if tr.Fraction ~= 1.0 then
         self:SetPos( tr.HitPos + tr.HitNormal * 0.6 )
      end

      local pos = self:GetPos()

	  
	local effect = EffectData()
			effect:SetOrigin(self:GetPos() + Vector(0,0, 10))
			effect:SetStart(self:GetPos() + Vector(0,0, 10))
			util.Effect("ThumperDust", effect, true, true )
			util.Effect("HunterDamage", effect, true, true )
			local soundNumber2 = math.random(2)
			self.Entity:EmitSound(Sound("npc/barnacle/neck_snap"..soundNumber2..".wav"), SNDLVL_150dB)
	
	local seekgull = ents.Create("ttt_seekgull_bird") 
	local owner = self:GetOwner()
	seekgull:SetPos( self:LocalToWorld(self:OBBCenter()))
	seekgull:SetOwner(owner)
	seekgull:Spawn()	
	self.Entity:Remove()
   end
end

--collision sounds code
function ENT:PhysicsCollide(colData, collider)    
	local seagullBonkScreeches = {
		"ambient/creatures/seagull_pain2.wav",
		"ambient/creatures/seagull_pain3.wav",
	}
    if colData.Speed > 100 then
        local soundNumber = math.random(3)
        local volumeCalc = math.min(1, colData.Speed / 500)
		self:EmitSound(seagullBonkScreeches[math.random(#seagullBonkScreeches)], 75, 100, (volumeCalc/1.5))
        self:EmitSound(Sound("physics/metal/metal_popcan_impact_hard"..soundNumber..".wav"), 75, 100, volumeCalc)
    end
end