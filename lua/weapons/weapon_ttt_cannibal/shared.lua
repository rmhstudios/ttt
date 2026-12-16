if SERVER then
AddCSLuaFile( "shared.lua" )
resource.AddFile("materials/vgui/ttt/ttt_cannibalism.vmt")
resource.AddFile("materials/vgui/ttt/ttt_cannibalism.vtf")
end

if CLIENT then
SWEP.PrintName = "Cannibalism"
SWEP.Slot      = 7 -- add 1 to get the slot number key

-- RMH: c_ model (right-handed, player hands) -> no flip, vanilla TTT's FOV for it
SWEP.ViewModelFOV  = 54
SWEP.ViewModelFlip = false
end

-- RMH balance: eating a body healed 30 HP (6 x 5) for 1 credit and 3 s frozen in plain sight; now 50 by default
local RMH_CVar = (RMHTTT and RMHTTT.CVar) or function(n, d, h, mn, mx) return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED}, h, mn, mx) end
local cv_heal = RMH_CVar("rmh_cannibal_heal", 50, "HP healed by eating a body with Cannibalism, over 3 s (original 30; can go above max HP)", 0, 200)

-- Always derive from weapon_tttbase.
SWEP.Base				= "weapon_tttbase"

--- Standard GMod values

SWEP.HoldType			= "knife" -- RMH: was "melee" (crowbar pose) for a knife

SWEP.Primary.Delay       = 10
SWEP.Primary.Recoil      = 0
SWEP.Primary.Automatic   = false
SWEP.Primary.Damage      = 0
SWEP.Primary.Cone        = 0.025
SWEP.Primary.Ammo        = ""
SWEP.Primary.ClipSize    = 1
SWEP.Primary.ClipMax     = 1
SWEP.Primary.DefaultClip = 1

SWEP.IronSightsPos = Vector( 6.05, -5, 2.4 )
SWEP.IronSightsAng = Vector( 2.2, -0.1, 0 )

-- RMH: hands-rigged c_knife_t; it also has the ACT_VM_PRIMARYATTACK slash this weapon plays
-- (the CS:S v_knife_t only has HITCENTER/MISSCENTER, so the attack never animated)
SWEP.ViewModel  = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.UseHands   = true
SWEP.WorldModel = "models/weapons/w_knife_t.mdl"

function SWEP:ShouldDropOnDie()
	self:Remove()
end

function SWEP:OnDrop()
self:Remove()
end

function SWEP:PrimaryAttack()
	if not self:CanPrimaryAttack() then return end
	if not IsValid(self.Owner) then return end -- RMH

	self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
	
	local tracedata = {}
	tracedata.start = self.Owner:GetShootPos()
	tracedata.endpos = self.Owner:GetShootPos() + (self.Owner:GetAimVector() * 100)
	tracedata.filter = self.Owner
	tracedata.mins = Vector(1,1,1) * -10
	tracedata.maxs = Vector(1,1,1) * 10
	tracedata.mask = MASK_SHOT_HULL
	local tr = util.TraceHull( tracedata )

	local ply = self.Owner
	local corpse = tr.Entity

		-- RMH: the eating logic ran in both realms (client tried to Freeze, set health and Remove() server
		-- entities) and the timers dereferenced self.Owner / the corpse without checking they still exist.
		if SERVER and IsValid(corpse) then
		if corpse.player_ragdoll then

		timer.Simple(0.1, function() 
    if not IsValid(ply) then return end
    ply:Freeze(true) 
    ply:SetColor(Color(255,0,0,255))
		end)
          self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
					
          -- RMH: total heal from rmh_cannibal_heal, spread over the same 6 ticks (was a fixed +5 per tick)
          local total, tick = cv_heal:GetInt(), 0
          timer.Create("GivePlyHealth_"..ply:EntIndex(),0.5,6,function()
            tick = tick + 1
            local amount = math.floor(total * tick / 6) - math.floor(total * (tick - 1) / 6)
            if IsValid(ply) and ply:Alive() then ply:SetHealth(ply:Health()+amount) end
          end)
					
					timer.Simple(3.1, function() 
					if IsValid(ply) then
					ply:Freeze(false)
					ply:SetColor(Color(255,255,255,255))
					end
          if IsValid(corpse) then corpse:Remove() end
          if IsValid(self) then self:Remove() end
					end )
				
					
				end
		end
					self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
					self.Owner:SetAnimation(PLAYER_ATTACK1) -- RMH: third-person attack
				
end

--- TTT config values

-- Kind specifies the category this weapon is in. Players can only carry one of
-- each. Can be: WEAPON_... MELEE, PISTOL, HEAVY, NADE, CARRY, EQUIP1, EQUIP2 or ROLE.
-- Matching SWEP.Slot values: 0      1       2     3      4      6       7        8
SWEP.Kind = WEAPON_EQUIP2

-- If AutoSpawnable is true and SWEP.Kind is not WEAPON_EQUIP1/2, then this gun can
-- be spawned as a random weapon. Of course this AK is special equipment so it won't,
-- but for the sake of example this is explicitly set to false anyway.
SWEP.AutoSpawnable = false

-- The AmmoEnt is the ammo entity that can be picked up when carrying this gun.
SWEP.AmmoEnt = ""

-- CanBuy is a table of ROLE_* entries like ROLE_TRAITOR and ROLE_DETECTIVE. If
-- a role is in this table, those players can buy this.
SWEP.CanBuy = {ROLE_TRAITOR}

-- InLoadoutFor is a table of ROLE_* entries that specifies which roles should
-- receive this weapon as soon as the round starts. In this case, none.
SWEP.InLoadoutFor = nil

-- If LimitedStock is true, you can only buy one per round.
SWEP.LimitedStock = true

-- If AllowDrop is false, players can't manually drop the gun with Q
SWEP.AllowDrop = true

-- If IsSilent is true, victims will not scream upon death.
SWEP.IsSilent = false

-- If NoSights is true, the weapon won't have ironsights
SWEP.NoSights = true

-- Equipment menu information is only needed on the client
if CLIENT then
-- Path to the icon material
SWEP.Icon = "vgui/ttt/ttt_cannibalism"

-- Text shown in the equip menu
SWEP.EquipMenuData = {
	type = "Weapon",
	desc = "CANNIBALISM! GET RID OF EVIDENCE AND GAIN HEALTH!"
};
end