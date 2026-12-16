if SERVER then
	AddCSLuaFile()
	resource.AddFile("materials/vgui/ttt/icon_eagleflightgun.png")
end

if CLIENT then
	SWEP.Icon = "vgui/ttt/icon_eagleflightgun.png" -- RMH: lowercase path
	SWEP.PrintName = "Eagleflight Gun"
	SWEP.Slot = 6
	SWEP.EquipMenuData = {
	type = "Weapon",
	desc = "Shoot to fling yourself.\nIf you fall on a player, he will die!\nIf not, press left mousebutton again to explode."
	}
end

SWEP.Base = "weapon_tttbase"
SWEP.HoldType = "pistol"

SWEP.Primary.Automatic = false
SWEP.Primary.ClipSize = 1
SWEP.Primary.ClipMax = 1
SWEP.Primary.DefaultClip = 1

SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 65
SWEP.ViewModel = Model( "models/weapons/cstrike/c_pist_deagle.mdl" )
SWEP.WorldModel = Model( "models/weapons/w_pist_deagle.mdl" )
SWEP.UseHands = true

SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.LimitedStock = false


function SWEP:PrimaryAttack()

	if (GetRoundState() != 3) then return end

	if ( !self:CanPrimaryAttack() ) then return end
	if not IsValid(self.Owner) then return end -- RMH

	if ( CLIENT ) then return end
	-- RMH: server only; on both realms the owner heard the scream twice
	sound.Play( "ambient/creatures/town_child_scream1.wav", self.Owner:GetPos())


	self:TakePrimaryAmmo(1)

	local p = self.Owner

	p:SelectWeapon( "weapon_ttt_unarmed" )
	p:StripWeapon( "ttt_weapon_eagleflightgun" )

	local ragdoll = ents.Create( "prop_ragdoll" )

	ragdoll.vel = p:GetAimVector()*-50

	ragdoll:SetSolid(SOLID_VPHYSICS)
	ragdoll:PhysicsInit( SOLID_VPHYSICS )

	ragdoll:SetPos( p:GetPos() )
	local velocity = p:GetAimVector() * 100000000
	ragdoll:SetAngles( p:GetAngles() )
	ragdoll:SetModel( p:GetModel() )
	ragdoll:Spawn()
	ragdoll:Activate()
	p:SetParent( ragdoll )
	-- RMH: bounded loop with IsValid instead of while-true on a truthy return value
	for j = 1, ragdoll:GetPhysicsObjectCount() - 1 do
		local phys_obj = ragdoll:GetPhysicsObjectNum( j )
		if IsValid(phys_obj) then
			phys_obj:SetVelocity( velocity )
			--phys_obj:EnableGravity(false)
			phys_obj:SetMass(10)
		end
	end
	-- RMH: crush damage when landing on someone is credited to the flyer (vanilla damage owner)
	ragdoll:SetDamageOwner(p)
	p:Spectate( OBS_MODE_CHASE )
	p:SpectateEntity( ragdoll )
	p.ragdoll = ragdoll
--	if ragdoll:DissllowDeleting~=nil then
--		ragdoll:DisallowDeleting( true, function( old, new )
--			if p:IsValid() then p.ragdoll = new end
--		end )
--	end

	ragdoll.hp = p:Health()
	ragdoll.c = p:GetCredits()
	ragdoll.Owner = p
	-- RMH: Spawn() runs ResetRoundFlags, which wiped equipment items, the bought
	-- list (allowing re-buys of limited items), kills, disguise and clean-round karma
	ragdoll.rmh_equip = p:GetEquipmentItems()
	ragdoll.rmh_bought = table.Copy(p.bought or {})
	ragdoll.rmh_kills = table.Copy(p.kills or {})
	ragdoll.rmh_disguised = p:GetNWBool("disguised", false)
	ragdoll.rmh_clean = p.GetCleanRound and p:GetCleanRound()

	ragdoll.explode = function()

		--ragdoll.vel = ragdoll:GetVelocity()--:GetNormalized()

		if not IsValid(ragdoll) or ragdoll.RMH_Done then return end -- RMH
		local p = ragdoll.Owner
		-- RMH: owner gone or dead: just clean up, no explosion and no respawn
		if not IsValid(p) or not p:Alive() or p:IsSpec() then
			ragdoll.unragdoll()
			return
		end
		local pos = ragdoll:GetPos()
		local ent = ents.Create( "env_explosion" )
		ent:SetPos( ragdoll:GetPos() )
		ent:SetOwner( p )
		-- RMH: removed ent:SetPhysicsAttacker(ragdoll) (expects a player; the 0-magnitude explosion does no damage)
		ent:Spawn()
		ent:SetKeyValue( "iMagnitude", "0" )
		ent:Fire( "Explode", 0, 0 )

		p.RMH_EagleBlastImmune = true
		util.BlastDamage( ragdoll, p, ragdoll:GetPos(), 200,200 )
		p.RMH_EagleBlastImmune = nil


		p:SetPos(pos)
		ragdoll:unragdoll()
		--ragdoll:Remove()
		if not IsValid(p) or not p:Alive() then return end -- RMH
		p:SetHealth(ragdoll.hp)
		p:SetCredits(ragdoll.c)
	end


	ragdoll.unragdoll = function()

		if not IsValid(ragdoll) or ragdoll.RMH_Done then return end -- RMH
		ragdoll.RMH_Done = true
		local stepback = ragdoll.vel

		local p = ragdoll.Owner
		-- RMH: never Spawn() (= revive) a player who died or left in flight
		if not IsValid(p) or not p:Alive() or p:IsSpec() then
			if IsValid(p) then p:SetParent() p.ragdoll = nil end
			ragdoll:Remove()
			return
		end
		p:SetParent()
		p.ragdoll = nil
		local pos = ragdoll:GetPos()
		p:Spawn()
		p:SetPos( pos )
		-- RMH: restore what Spawn()/ResetRoundFlags cleared
		if ragdoll.rmh_equip then
			p.equipment_items = ragdoll.rmh_equip
			p:SendEquipment()
		end
		if ragdoll.rmh_bought then
			p.bought = ragdoll.rmh_bought
			p:SendBought()
		end
		if ragdoll.rmh_kills then p.kills = ragdoll.rmh_kills end
		if ragdoll.rmh_disguised then p:SetNWBool("disguised", true) end
		if ragdoll.rmh_clean == false and p.SetCleanRound then p:SetCleanRound(false) end
		local yaw = ragdoll:GetAngles().yaw
		p:SetAngles( Angle( 0, yaw, 0 ) )

		timer.Simple( 0.01, function()
			-- RMH: noStuck became a local in lua/autorun/ttt_eagleflight.lua
			if EagleFlightNoStuck then EagleFlightNoStuck(p,stepback) end
		end )



--		if ragdoll:DisallowDeleting~=nil then ragdoll:DisallowDeleting( false ) end
		ragdoll:Remove()
	end



	table.insert(efrn,ragdoll)

	timer.Simple( 15, function()
		if (IsValid(ragdoll)) then
			ragdoll.explode(ragdoll)
		end
	end )

end
