if SERVER then
	AddCSLuaFile()
	resource.AddFile("materials/vgui/ttt/icon_traitorfier2.png")
	resource.AddFile("sound/uhh.wav")
end

if CLIENT then
  SWEP.Icon = "vgui/ttt/icon_traitorfier2.png" -- RMH: lower-case path (case-sensitive filesystems)
	SWEP.PrintName = "Traitorfier"
	SWEP.Slot = 6
	SWEP.SlotPos = 6
	SWEP.EquipMenuData = {
	type = "Utility",
	desc = "Use the blood of a Traitor and \nturn those pesky Innocents into Traitors!"
	}
end

SWEP.Base = "weapon_tttbase"
SWEP.HoldType = "knife"

SWEP.DrawCrosshair = false
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 0.5

SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 65
SWEP.ViewModel = Model( "models/weapons/cstrike/c_knife_t.mdl" )
SWEP.WorldModel = Model( "models/weapons/w_knife_t.mdl" )
SWEP.UseHands = true

SWEP.Kind = WEAPON_EQUIP2
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.LimitedStock = true

SWEP.IsSilent = true
SWEP.DeploySpeed = 4
SWEP.FiresUnderwater = true
SWEP.AllowDrop = true

-- RMH: "is this player a traitor?" - traitor-team custom roles count too (was GetRole() == ROLE_TRAITOR)
local function IsTraitorSide(ply)
	if not IsValid(ply) then return false end
	if RMHTTT and RMHTTT.IsTraitorTeam then return RMHTTT.IsTraitorTeam(ply) end
	return ply.GetTraitor and ply:GetTraitor() or false
end

-- RMH: deal the 20 "side effect" damage / finishing blow as the traitor, so the kill is credited to
-- them (the old Kill() call counted as a suicide: no karma, no killer on the corpse).
local function HurtAsAttacker(tgt, p, amount)
	local dmg = DamageInfo()
	dmg:SetDamage(amount)
	dmg:SetAttacker(p)
	dmg:SetInflictor(p)
	dmg:SetDamageType(DMG_SLASH)
	tgt:TakeDamageInfo(dmg)
end

local TraitorChanger -- RMH: was a global function; defined below

function SWEP:PrimaryAttack() --Leftclick
	if ( SERVER ) then
		local p = self.Owner
		if not IsTraitorSide(p) then return end -- RMH
		local tgt = p:GetEyeTrace().Entity -- RMH: tgt/dis were globals
		if not IsValid(tgt) then return end -- RMH: world / nothing
		if (!tgt:IsPlayer() && !tgt:IsRagdoll()) then return end --Didn't look at a Player
			local dis = p:GetPos():Distance(tgt:GetPos())
			if (dis > 100) then return end

				if (self.activated) then
					if !tgt:IsPlayer() then return end
					if not tgt:Alive() then return end -- RMH
					TraitorChanger(tgt,p)
					else
					if ( tgt:IsRagdoll() && tgt.was_role == ROLE_TRAITOR) then
						p:PrintMessage( HUD_PRINTCENTER, "You took a sample of traitor blood, wait 5s to use it..." )
						timer.Simple(5,function()
							if not IsValid(self) then return end -- RMH: weapon may be gone (round restart/strip)
							self.activated = true
							if IsValid(p) then p:PrintMessage( HUD_PRINTCENTER, "You can now use the blood sample..." ) end
						end)
			 		end
				end
	end
end

function SWEP:SecondaryAttack() --Rightclick
	if ( CLIENT ) then return end
	local p = self.Owner
	if not IsValid(p) then return end -- RMH
	local h = p:Health()

	if not IsTraitorSide(p) then return end -- RMH
	if self.activated == true then return end
	if (h <= 65) then return
		else
		p:SetHealth(h-65)
			if math.random(1, 5) == 5 then
				sound.Play("uhh.wav", p:GetPos())
				else
				sound.Play("vo/npc/male01/pain02.wav", p:GetPos())
			end
			p:PrintMessage( HUD_PRINTCENTER, "You took a sample of your traitor blood, wait 30s to use it..." )
			timer.Simple(35,function()
			if not IsValid(self) then return end -- RMH: weapon may be gone (round restart/strip)
			if IsValid(p) then p:PrintMessage( HUD_PRINTCENTER, "You can now use the blood sample..." ) end
			self.activated = true
			end)
	end
end


TraitorChanger = function(tgt,p) --Fucntion to change a !Traitor to a Traitor
		if math.random(1, 10) > 7 then
			p:StripWeapon("ttt_weapon_traitorfier")
			if tgt:Health() <= 20 then
				HurtAsAttacker(tgt, p, 10000) -- RMH: was tgt:Kill() (big value: TTT scales damage by karma)
				else
				tgt:SetHealth(tgt:Health()-20)
				p:PrintMessage( HUD_PRINTCENTER, "It didn't work..." )
				sound.Play("vo/npc/male01/pain02.wav", tgt:GetPos())
			end
			else
			if tgt:GetRole() != ROLE_TRAITOR then
				tgt:SetRole(ROLE_TRAITOR)
				SendFullStateUpdate()
				p:StripWeapon("ttt_weapon_traitorfier")
				if tgt:Health() <= 20 then
					HurtAsAttacker(tgt, p, 10000) -- RMH: was tgt:Kill() (big value: TTT scales damage by karma)
					else
					p:PrintMessage( HUD_PRINTCENTER, "IT WORKED" )
					tgt:SetHealth(tgt:Health()-20)
					tgt:PrintMessage( HUD_PRINTCENTER, "YOU ARE NOW A TRAITOR" )
					sound.Play( "vo/ravenholm/madlaugh04.wav", tgt:GetPos())
				end
			end
		end
end

--If init isn't loading{

if (SERVER) then

  hook.Add("TTTOrderedEquipment","TraitorfierOrder",function(ply,equipment,is_item) --only Traitor can buy
      -- RMH: was `is_item == ttt_weapon_traitorfier` (an undefined global, i.e. nil == nil), which was
      -- true for EVERY weapon purchase, so every non-traitor buyer got a free credit back per weapon.
      if not is_item and equipment == "ttt_weapon_traitorfier" then
        if not IsTraitorSide(ply) then
          ply:StripWeapon("ttt_weapon_traitorfier")
          ply:SetCredits(ply:GetCredits()+1)
          SendFullStateUpdate()
        end
      end
  end)

  hook.Add("DoPlayerDeath","TraitorfierCreateKnifeOnDeath",function(ply) --Drop prop knife on death
    if IsValid(ply:GetWeapon("ttt_weapon_traitorfier")) then
      -- RMH: create the prop only when needed (it used to ents.Create() an unspawned, never-removed
      -- prop_physics on every single death)
      local knife = ents.Create( "prop_physics" )
      if ( !IsValid( knife ) ) then return end
        knife:SetModel( "models/weapons/w_knife_t.mdl" )
        knife.CanPickup = false
        knife:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        knife:SetPos(ply:GetPos() + Vector(0, 0, 5))
        knife:Spawn()
    end
  end)

  hook.Add("DoPlayerDeath","TraitorfierDeath",function(ply) --Strip Traitorfier on death
  ply:StripWeapon("ttt_weapon_traitorfier") end)

end
--}
