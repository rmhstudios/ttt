-- RMH: renamed from the generic global "corpses" (collision risk); see weapon_boombody
BoomBodyCorpses = BoomBodyCorpses or {}

local function PressedBoomBodyKey( ply, key ) -- RMH: was global
	
	--if SERVER then
		if ( key == IN_USE ) then	
			-- RMH: only living terrorists can set it off (spectators could detonate it)
			if not IsValid(ply) or not ply:IsTerror() or not ply:Alive() then return end
			
			for corpse, corpse_owner in pairs(BoomBodyCorpses) do
				if not corpse:IsValid() then
					BoomBodyCorpses[corpse] = nil -- RMH: prune removed bodies
				elseif ( ply:GetPos():Distance(corpse:GetPos()) <= 110) then
					-- RMH: argument order is (inflictor, attacker); the corpse was the
					-- attacker before, so kills were not credited to the buyer
					local attacker = IsValid(corpse_owner) and corpse_owner or corpse
					BoomBodyCorpses[corpse] = nil
					util.BlastDamage( corpse, attacker, corpse:GetPos(), 190, 300 )
					corpse:Remove()
				end
			end
		
		end
	--end
end

hook.Add("TTTPrepareRound", "RMH_BoomBodyReset", function()
	BoomBodyCorpses = {} -- RMH: never cleared between rounds
end)

hook.Add( "KeyPress", "BoomBodyKeyListener", PressedBoomBodyKey )