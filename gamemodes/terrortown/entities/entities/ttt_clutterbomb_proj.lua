AddCSLuaFile()

-- By Corvatile
-- Fixed by Spanospy and (GWG)goatwithagun

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model( "models/weapons/w_grenade.mdl" )
--this is newv
ENT.WorldMaterial = 'clutterbomb/models/items/w_grenadesheet_proj'
--this is new^
ENT.GrenadeLight = Material("sprites/light_glow02_add")
ENT.GrenadeColor = Color(255, 111, 0)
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
		util.SpriteTrail(self, 0, Color(255, 111, 0), false, 25, 1, 4, 1/(15+1)*0.5, "trails/laser.vmt")
	end

   if not self:GetRadius() then self:SetRadius( 250 ) end
   if not self:GetDmg() then self:SetDmg( 0 ) end

   return self.BaseClass.Initialize( self )

end

function ENT:Draw()
    self:DrawModel()
    render.SetMaterial(self.GrenadeLight)
    render.DrawSprite(self:GetUp() * 4.5 + self:GetPos(), 12.5, 12.5, self.GrenadeColor)
end

hook.Add( "PreRender", "ClutterbombProj_DynamicLight", function()
		-- RMH (performance): tracked list instead of a full entity scan every frame
		for k, v in pairs( RMH_EntsByClass and RMH_EntsByClass( "ttt_clutterbomb_proj" ) or ents.FindByClass( "ttt_clutterbomb_proj" ) ) do
			local dlight = DynamicLight( v:EntIndex() )
			if ( dlight ) then
				dlight.pos = v:GetPos()
				dlight.r = 255
				dlight.g = 111
				dlight.b = 0
				dlight.brightness = 4
				dlight.Decay = 258
				dlight.Size = 258
				dlight.DieTime = CurTime() + 0.1
				dlight.Style = 4
			end
				
		end
end )


local proplist = {
   "models/props_wasteland/barricade001a.mdl",
   "models/props_wasteland/barricade002a.mdl",
   "models/props_wasteland/barricade001a.mdl",
   "models/props_wasteland/barricade002a.mdl",
   "models/props_junk/wood_crate002a.mdl",
   "models/props_junk/wood_pallet001a.mdl", 
   "models/props_junk/trafficcone001a.mdl",
   "models/props_junk/trafficcone001a.mdl"
}

local proplistsplodey = {
   "models/props_c17/oildrum001_explosive.mdl",
   "models/props_c17/oildrum001_explosive.mdl",
   "models/props_junk/trafficcone001a.mdl"
}

local proplistsilly = {
   "models/zombie/classic_legs.mdl",
   "models/props_wasteland/prison_toilet01.mdl",
   "models/props_lab/cactus.mdl",
   "models/props_junk/watermelon01.mdl",
   "models/props_junk/shoe001a.mdl",
   "models/props_junk/shovel01a.mdl",
   "models/props_junk/bicycle01a.mdl",
   "models/props_c17/doll01.mdl"
}

local vectors = {-1, 1}

local function DropSpecialWeapon(wep, source_pos)
    local pos = source_pos + Vector(0, 0, 25)
    local ent = ents.Create(wep)
    if not IsValid(ent) then return end -- RMH: invalid class guard
    ent:SetPos(pos)
    ent:Spawn()

    local phys = ent:GetPhysicsObject()
    if phys:IsValid() then phys:ApplyForceCenter(Vector(math.Rand(-100, 100), math.Rand(-100, 100), 300) * phys:GetMass()) end
end




function ENT:Explode( tr )
	if SERVER then
		self:SetNoDraw( true )
		self:SetSolid( SOLID_NONE )

		if tr.Fraction ~= 1.0 then
			self:SetPos( tr.HitPos + tr.HitNormal * 0.6 )
		end

		local pos = self:GetPos()

		
		local soundNumber = math.random(2)
		  
		local effect = EffectData()
		
		effect:SetOrigin(self:GetPos() + Vector(0,0, 10))
		effect:SetStart(self:GetPos() + Vector(0,0, 10))
		--Sent the part that creates the effect and the play sound thing to the chance functions, just so I can add new particles depending of the chance gotten

		local maxjunk = GetConVar("ttt_clutterbomb_maxjunk"):GetInt()
		local maxexplo = GetConVar("ttt_clutterbomb_maxbarrels"):GetInt()
		
		-- RMH: GetBool() was compared with '== 1' below (never true), so rare events could never happen
		local rareevents = GetConVar("ttt_clutterbomb_rareevents"):GetBool() and 1 or 0
		-- RMH: was declared only inside the 51-58 branch; the 59-60 fallback used it as nil ('for' limit error)
		local numofcones = math.random(2, 4)
		
		
		local chance = math.random(1, 60)

		if chance < 50 then -- normal spawn
		
			util.Effect("ThumperDust", effect, true, true )
			util.Effect("HunterDamage", effect, true, true )
			self.Entity:EmitSound(Sound("physics/wood/wood_furniture_break"..soundNumber..".wav"), SNDLVL_150dB)
			util.ScreenShake( pos, 40, 70, 0.5, 250 )
		
			for i=1, maxjunk do
				local prop = ents.Create("prop_physics")       
				prop:SetModel(table.Random(proplist))
				prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) ) 
				prop:Spawn()
				
				local phys = prop:GetPhysicsObject()
				-- RMH: skip instead of aborting Explode (a 'return' here left the grenade unremoved)
				if IsValid(phys) then
				phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
				phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
				end
				
			end
		end
		
		
		--New ifstate if you're unlucky enough to roll a 50 </3 
			
		 if chance == 50 then
			if rareevents == 1 then --spawns silly prop
				util.Effect("cball_explode", effect, true, true )
				self.Entity:EmitSound("bwomp.wav", 100) -- RMH: was 150 (map-wide)
				local sillyprop = ents.Create("prop_physics")       
					sillyprop:SetModel(table.Random(proplistsilly))
					sillyprop:SetPos( self:LocalToWorld(self:OBBCenter()) )
					sillyprop:Spawn()
			else -- if rare events is disabled then just spawn normal junk
				util.Effect("ThumperDust", effect, true, true )
				util.Effect("HunterDamage", effect, true, true )
				self.Entity:EmitSound(Sound("physics/wood/wood_furniture_break"..soundNumber..".wav"), SNDLVL_150dB)
				util.ScreenShake( pos, 40, 70, 0.5, 250 )
		
				for i=1, maxjunk do
					local prop = ents.Create("prop_physics")       
					prop:SetModel(table.Random(proplist))
					prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) ) 
					prop:Spawn()
				
					local phys = prop:GetPhysicsObject()
					if IsValid(phys) then -- RMH: skip instead of aborting Explode
					phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
					phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
					end	
				end
			end
		 end
		
		if (chance < 59) and (chance > 50) then---spawns exploding barrels
		
			util.Effect("ThumperDust", effect, true, true )
			util.Effect("HunterDamage", effect, true, true )
			util.ScreenShake( pos, 40, 70, 0.5, 250 )
			 
			self.Entity:EmitSound( "ambient/alarms/klaxon1.wav", SNDLVL_180dB, 100, 1 ) -- RMH: volume is 0-1
			self.Entity:EmitSound(Sound("physics/wood/wood_furniture_break"..soundNumber..".wav"), SNDLVL_150dB)
			
			
			for i=1, maxexplo do
				
				local prop = ents.Create("prop_physics")       
				prop:SetModel("models/props_c17/oildrum001_explosive.mdl")
				prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) )
				prop:Spawn()
				
				local phys = prop:GetPhysicsObject()
				-- RMH: skip instead of aborting Explode (a 'return' here left the grenade unremoved)
				if IsValid(phys) then
				phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
				phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
				end
			end			
			
			for i=1, numofcones do
				
				local prop = ents.Create("prop_physics")       
				prop:SetModel("models/props_junk/trafficcone001a.mdl")
				prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) )
				prop:Spawn()
				
				local phys = prop:GetPhysicsObject()
				-- RMH: skip instead of aborting Explode (a 'return' here left the grenade unremoved)
				if IsValid(phys) then
				phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
				phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
				end
			end	
			
		end
		
		if (chance > 58)  then
			
			if rareevents == 1 then --spawns rare shop items!!!!!!
			
				util.Effect("GunshipImpact", effect, true, true )
				util.Effect("ThumperDust", effect, true, true )
				util.Effect("HunterDamage", effect, true, true )
				self.Entity:EmitSound("yaaay.wav", 100) -- RMH: was 150 (map-wide)
				--Again, code from the jester, but this time it actually does something
				--Thanks to Spanospy for helping me out with this, really appreciate it
				
				--spawn items:
				----------------------------------------------------------------------------------------------------------
				
				--Nerfed the max item spawns from 6 to 2 by default
				
				local maxweapons = GetConVar("ttt_clutterbomb_rareevents_numofitemstospawn"):GetInt()
				
				-- RMH: one uniquely named timer per grenade (was a shared global name created
				-- maxweapons times, so concurrent clutterbombs cancelled each other); empty loot table guarded
				local clutterbombSpecialWeaponTable = {}
				timer.Create("RMH_ClutterbombDrop_" .. self:EntIndex() .. "_" .. CurTime(), 0.05, maxweapons, function()
					if #clutterbombSpecialWeaponTable == 0 then -- Rebuild the loot table if we run out
						for _, v in ipairs(weapons.GetList()) do
							if v and not v.AutoSpawnable and v.CanBuy and #v.CanBuy > 0 and v.AllowDrop then
								table.insert(clutterbombSpecialWeaponTable, WEPS.GetClass(v))
							end
						end
					end
					if #clutterbombSpecialWeaponTable == 0 then return end
					local idx = math.random(1, #clutterbombSpecialWeaponTable)
					local wep = clutterbombSpecialWeaponTable[idx]
					table.remove(clutterbombSpecialWeaponTable, idx)

					DropSpecialWeapon(wep, pos)
				end)
			else	----if rare events is turned off, spawn barrels
				for i=1, maxexplo do
				
					local prop = ents.Create("prop_physics")       
					prop:SetModel("models/props_c17/oildrum001_explosive.mdl")
					prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) )
					prop:Spawn()
					
					local phys = prop:GetPhysicsObject()
					if IsValid(phys) then -- RMH: skip instead of aborting Explode
					phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
					phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
					end
				end			
			
				for i=1, numofcones do
				
					local prop = ents.Create("prop_physics")       
					prop:SetModel("models/props_junk/trafficcone001a.mdl")
					prop:SetPos( self:LocalToWorld(self:OBBCenter()) + Vector(math.random(-35,35), math.random(-35,35), math.random(25,50)) )
					prop:Spawn()
					
					local phys = prop:GetPhysicsObject()
					if IsValid(phys) then -- RMH: skip instead of aborting Explode
					phys:AddAngleVelocity(VectorRand() * phys:GetMass() * 0.5)
					phys:ApplyForceCenter(( Vector( table.Random(vectors), table.Random(vectors), 0) * 0.5) * phys:GetMass() * 0.5)
					end
				end	
			end	
		end
		
		self.Entity:Remove()
	end
end


--collision sounds code
function ENT:PhysicsCollide(colData, collider)    
    if colData.Speed > 300 then
        local soundNumber = math.random(5)
        local volumeCalc = math.min(1, colData.Speed / 500)
        self:EmitSound(Sound("physics/wood/wood_crate_impact_hard"..soundNumber..".wav"), 75, 100, volumeCalc)
    end
end