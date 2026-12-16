AddCSLuaFile()

--------------------Models--------------------
-- RMH: hands-rigged c_rpg (same animations as v_rpg) so the viewmodel shows the player's own hands
SWEP.ViewModel = "models/weapons/c_rpg.mdl"
SWEP.UseHands = true
SWEP.WorldModel = "models/weapons/w_rocket_launcher.mdl"
--------------------END Models--------------------


--------------------Basic Information--------------------
SWEP.PrintName = "Melon launcher"
SWEP.Author = "derchecker07"
--------------------END Basic Information--------------------


--------------------SWEP Information--------------------
SWEP.Base = "weapon_tttbase"
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 55
SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 6
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = false
SWEP.HoldType = "rpg"
--------------------END SWEP Information--------------------


--------------------Primary Fire Attributes--------------------
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Recoil = 1.5 
SWEP.Primary.Damage = 78
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.ClipMax = 1
--------------------END Primary Fire Attributes--------------------


--------------------TTT Stuff--------------------
SWEP.EquipMenuData = {
	type = "Weapon",
	desc = "Shoots an explosive melon\n to kill many innocents\n at the same place."
};

SWEP.Icon = "melon/ttt_derchecker07_melonlauncher_icon.png"
SWEP.Kind = WEAPON_EQUIP2
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.LimitedStock = true

function SWEP:IsEquipment() return false end
--------------------END TTT Stuff--------------------


--------------------Methods--------------------
function SWEP:Initialize()
	self.BaseClass.Initialize(self) -- RMH: TTT base init (per-weapon fingerprints table, hold type)
	util.PrecacheSound("weapons/melon_launcher/launch.wav")
	util.PrecacheSound("weapons/clipempty_pistol.wav")
end


function SWEP:PrimaryAttack()

	if self:CanPrimaryAttack() then
		self:TakePrimaryAmmo(1)
		self.Weapon:SetNextPrimaryFire( CurTime() + 0)	
		self:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
		if IsValid(self.Owner) then self.Owner:SetAnimation( PLAYER_ATTACK1 ) end -- RMH: third-person fire animation

		if (SERVER) and IsValid(self.Owner) then -- RMH: owner guard
			self:EmitSound("weapons/melon_launcher/launch.wav")
			local ang = self.Owner:EyeAngles() 
			local ent = ents.Create( "ent_explosive_melon" )
			if ( IsValid( ent ) ) then
				ent:SetPos( self.Owner:GetShootPos() + ang:Forward() * 50 + ang:Right() * 1 - ang:Up() * 1 )
				ent:SetAngles( ang )
				ent:SetOwner( self.Owner )
				ent:Spawn()
				ent:Activate()
			end  
		end
	else
		self:EmitSound("weapons/clipempty_pistol.wav")
	end
		
 end
 
 
function SWEP:SecondaryAttack()
end

SWEP.AllowDrop = true

function SWEP:ShouldDropOnDie()
   return false
end
--------------------END Methods--------------------