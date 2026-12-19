function TTTSatchelChargeMakeOwner( target, dmginfo )
	
	if !target:IsValid() or !SERVER then return end
	
	local inf = dmginfo:GetInflictor()
	
	if inf:IsValid() and inf:GetNWBool( "TTTSatchelCharge" ) then
	
		local o = inf.Owner
		
		if inf:GetNWBool( "TTTSatchelChargeExplode" ) then
		
			if timer.Exists( "TTTSatchelChargeTimer" .. target:EntIndex() ) or target:GetNWBool( "SatchelChargeWontExplode" ) then
			
				timer.Remove( "TTTSatchelChargeTimer" .. target:EntIndex() )
				
				target:Remove()
				
			end
		
		end
		
		if o and o:IsValid() then
		
			dmginfo:SetAttacker( o )
			
		end
	
	end
	
end

hook.Add( "EntityTakeDamage", "Satchel Charge owner set", TTTSatchelChargeMakeOwner )

-- function SatchelChargeDisarm( ply, ent )

	-- if timer.Exists( "TTTSatchelChargeTimer" .. ent:EntIndex() ) and ent.scgt and ent.scgt:IsValid() and ent:Health() > 0 then

		-- ent.scgt:SetPlaybackRate( 0 )
		-- timer.Remove( "SatchelChargeSpark" .. ent:EntIndex() )
		-- timer.Remove( "TTTSatchelChargeTimer" .. ent:EntIndex() )
		
		-- ent:SetNWBool( "SatchelChargeWontExplode", true )
		
		-- constraint.RemoveAll( ent )
		
		-- ent:StopSound( "Weapon_FlareGun.Burn" )
		
		-- ent:EmitSound( "Streetwar.d3_c17_10b_mine_mode" )
	
		-- if ent.scwi and ent.scwi:IsValid() then
		
			-- ent.scwi:Remove()
			
		-- end

	-- end

-- end

-- hook.Add( "PlayerUse", "Disarm Satchel Charge", SatchelChargeDisarm )

function SatchelChargeDestructible( target, dmginfo )
	
	if !target:IsValid() or !SERVER then return end
	
	if target:GetNWBool( "SatchelChargeWontExplode" ) or timer.Exists( "TTTSatchelChargeTimer" .. target:EntIndex() ) then
	
		local dt = dmginfo:GetDamageType()
		
		if !( dmginfo:IsExplosionDamage() or dmginfo:IsBulletDamage() or dt == DMG_BURN or dt == DMG_CRUSH ) then return end
	
		target:SetHealth( target:Health() - dmginfo:GetDamage() )
		
		if target:Health() <= 0 then
		
			target:Remove()
			
			target:StopSound( "Weapon_FlareGun.Burn" )
			
		end
	
	end
	
end

hook.Add( "EntityTakeDamage", "SatchelCharge Destructible", SatchelChargeDestructible )


function SatchelChargeCantPickUp( ply, ent )

	if ent:GetNWBool( "TTTSatchelCharge" ) then
	
		return false
		
	end
	
end

hook.Add( "AllowPlayerPickup", "SatchelCharge_CantPickUp", SatchelChargeCantPickUp )

-- RMH: lit satchels exploded inside game.CleanUpMap (CallOnRemove) at round restart; disarm them first
if SERVER then
	local function Disarm()
		for _, ent in ipairs( ents.FindByClass( "prop_physics" ) ) do
			if ent:GetNWBool( "TTTSatchelCharge" ) then
				ent.RMH_NoExplode = true
				timer.Remove( "TTTSatchelChargeTimer" .. ent:EntIndex() )
				timer.Remove( "SatchelChargeThink" .. ent:EntIndex() )
				ent:StopSound( "Weapon_FlareGun.Burn" )
			end
		end
	end
	hook.Add( "PreCleanupMap", "RMH_SatchelCharge_NoCleanupExplode", Disarm )
	-- the same on a map change: removing every entity at shutdown would otherwise spawn explosions mid-shutdown
	hook.Add( "ShutDown", "RMH_SatchelCharge_NoCleanupExplode", Disarm )
end

game.AddAmmoType( {
	name = "Satchel Charges",
	dmgtype = DMG_BLAST,
	tracer = TRACER_NONE,
	plydmg = 0,
	npcdmg = 0,
	force = 0,
	minsplash = 0,
	maxsplash = 0
} )


if CLIENT then

	language.Add( "ttt_satchelcharge_ammo", "Satchel Charges" )

end