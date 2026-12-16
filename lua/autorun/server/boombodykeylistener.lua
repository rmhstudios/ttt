corpses = {}

function PressedBoomBodyKey( ply, key )
	
	--if SERVER then
		if ( key == IN_USE ) then	
			
			for corpse, corpse_owner in pairs(corpses) do
				if ( corpse:IsValid() and ply:IsValid() ) then
					if ( ply:GetPos():Distance(corpse:GetPos()) <= 110) then
						util.BlastDamage( corpse_owner, corpse, corpse:GetPos(), 190, 300 )
						corpses[corpse] = nil
						corpse:Remove()
					end
				end
			end
		
		end
	--end
end

hook.Add( "KeyPress", "BoomBodyKeyListener", PressedBoomBodyKey )