
if SERVER then
   AddCSLuaFile( "shared.lua" )
   resource.AddFile("materials/vgui/ttt/icon_brainparasite.png")
end

SWEP.HoldType			= "pistol"

   SWEP.PrintName = "Brain Parasite Gun"
if CLIENT then
   SWEP.Slot = 6

   SWEP.EquipMenuData = {
      type = "item_weapon",
      desc = 
[[Causes victim to shoot randomly
then die from a heart attack
20 seconds later]]
   };

   SWEP.Icon = "vgui/ttt/icon_brainparasite.png"
end

SWEP.Cat = "Dart Guns"

SWEP.Base = "weapon_tttbase"
SWEP.Primary.Recoil	= 1.35
SWEP.Primary.Damage = 28
SWEP.Primary.Delay = 0.38
SWEP.Primary.Cone = 0.001
SWEP.Primary.ClipSize = 1
SWEP.Primary.Automatic = true
SWEP.Primary.DefaultClip = 1
SWEP.Primary.ClipMax = 1
SWEP.Primary.Ammo = "Dart"

SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = {ROLE_TRAITOR} -- only traitors can buy
SWEP.WeaponID = AMMO_DART
SWEP.LimitedStock = true

SWEP.AmmoEnt = "item_ammo_dart_ttt"

SWEP.IsSilent = true

-- RMH: hands-rigged c_pist_usp (player's own hands) instead of the flipped CS:S v_ model with baked CS hands;
-- ironsight offset/FOV from vanilla TTT's silenced pistol, which uses the same model
SWEP.ViewModel			= "models/weapons/cstrike/c_pist_usp.mdl"
SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 54
SWEP.WorldModel			= "models/weapons/w_pist_usp_silencer.mdl"

SWEP.Primary.Sound = Sound( "weapons/usp/usp1.wav" )
SWEP.Primary.SoundLevel = 50
SWEP.Primary.Delay = 1

SWEP.IronSightsPos = Vector( -5.91, -4, 2.84 )
SWEP.IronSightsAng = Vector(-0.5, 0, 0)

SWEP.PrimaryAnim = ACT_VM_PRIMARYATTACK_SILENCED
SWEP.ReloadAnim = ACT_VM_RELOAD_SILENCED

SWEP.MuzzleEffect			= "rg_muzzle_silenced" -- This is an extra muzzleflash effect
-- Available muzzle effects: rg_muzzle_grenade, rg_muzzle_highcal, rg_muzzle_hmg, rg_muzzle_pistol, rg_muzzle_rifle, rg_muzzle_silenced, none

SWEP.ShellEffect			= "none" -- This is a shell ejection effect
-- Available shell eject effects: rg_shelleject, rg_shelleject_rifle, rg_shelleject_shotgun, none

local str = 'ambient/voices/cough'
local sou = {Sound(str..'1'..'.wav'),Sound(str..'2'..'.wav'),Sound(str..'3'..'.wav'),Sound(str..'4'..'.wav')}

function SWEP:Deploy()
   self.Weapon:SendWeaponAnim(ACT_VM_DRAW_SILENCED)
   return true
end

local function DoPoison(attacker,ply)
	if IsValid(ply) and ply:Alive() and ply.infected and IsValid(attacker) then
		local pos = ply:GetPos()
		local ang = ply:GetAngles()
		local dmg = DamageInfo()
		dmg:SetDamage(420)
		dmg:SetAttacker(attacker)
		local ent = ents.Create('weapon_ttt_brain')
		dmg:SetInflictor(ent)
		dmg:SetDamageType(DMG_GENERIC)
		--ply.noRag = true
		ply:TakeDamageInfo(dmg)
		ent:Remove()
	end
end

-- RMH: clear the infection when the victim dies or the round restarts. ply.infected was never reset, so
-- the 20 s kill timer / forced +attack carried over into the next round and killed the respawned player.
local function ClearInfection(ply)
	if not IsValid(ply) then return end
	if ply.infected then
		ply.infected = nil
		ply:SetNWBool('infected', false)
		ply:ConCommand("-attack")
	end
	timer.Remove("RMH_BrainParasite_" .. ply:EntIndex())
end

if SERVER then
	hook.Add("PostPlayerDeath", "RMH_BrainParasiteClear", ClearInfection)
	hook.Add("TTTPrepareRound", "RMH_BrainParasiteClear", function()
		for _, ply in player.Iterator() do ClearInfection(ply) end
	end)
end

function SWEP:PrimaryAttack(worldsnd)
	if not self:CanPrimaryAttack() then return end
	if not IsValid(self.Owner) then return end -- RMH
	if SERVER and self.Owner:GetNWBool('disguised',false) == true and string.len(self.Owner:GetNWString('disgas','')) > 0 then self.Owner:ConCommand('ttt_set_disguise 0') end
	if SERVER and _rdm then
		local stid = self.Owner:SteamID()
		if not _rdm.shotsFired[stid] then _rdm.shotsFired[stid] = {} end
		table.insert(_rdm.shotsFired[stid],CurTime())
	end
	if SERVER and ShootLog then ShootLog(Format("WEAPON:\t %s [%s] shot a %s", self.Owner:Nick(), self.Owner:GetRoleString(), self.Weapon:GetClass())) end
	self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
	self:TakePrimaryAmmo(1)
   --sound.Play(self.Primary.Sound, self.Weapon:GetPos(), self.Primary.SoundLevel)
   -- RMH: was ACT_VM_IDLE, which is the silencer-less idle on this model (the silencer vanished on every shot,
   -- no recoil animation) and no third-person shot
   self.Weapon:SendWeaponAnim(self.PrimaryAnim)
   self.Owner:SetAnimation(PLAYER_ATTACK1)

   local cone = self.Primary.Cone or 0.1
   local num = 1

   local bullet = {}
   bullet.Num    = num
   bullet.Src    = self.Owner:GetShootPos()
   bullet.Dir    = self.Owner:GetAimVector()
   bullet.Spread = Vector( cone, cone, 0 )
   bullet.Tracer = 1
   bullet.Force  = 0
   bullet.Damage = 1
   bullet.TracerName = "Tracer"

   local owner = self.Owner
   bullet.Callback = function(att, tr, dmginfo)
		local ply = tr.Entity
		if SERVER and IsValid(ply) and (ply:IsPlayer() or ply:IsNPC()) then
			ply.infected = true
			ply:SetNWBool('infected',true)
			local attacker = self.Owner
			if ply:IsNPC() then timer.Simple(20,function() if IsValid(ply) then ply:Remove() end end)
			else
				timer.Simple(20,function() DoPoison(attacker,ply) end)
				-- RMH: timer named per victim (was per weapon: a second victim cancelled the first one's)
				timer.Create("RMH_BrainParasite_" .. ply:EntIndex(),0.5,19,function()
					if IsValid(ply) and ply.infected and ply:Alive() then
						ply:ConCommand("+attack")
						timer.Simple(0.25,function() if IsValid(ply) then ply:ConCommand("-attack") end end)
					end
				end)
				DamageLog(Format("POISON:\t %s [%s] brain parasited %s [%s]", self.Owner:Nick(), self.Owner:GetRoleString(), ply:Nick(), ply:GetRoleString()))
			end
		end
	end
   self.Owner:FireBullets( bullet )
	local owner = self.Owner
    if not IsValid(owner) or owner:IsNPC() or (not owner.ViewPunch) then return end
    owner:ViewPunch( Angle( math.Rand(-0.2,-0.1) * self.Primary.Recoil, math.Rand(-0.1,0.1) *self.Primary.Recoil, 0 ) )
end
-- We were bought as special equipment, and we have an extra to give
function SWEP:WasBought(buyer)
   if IsValid(buyer) then -- probably already self.Owner
      buyer:GiveAmmo( 1, "Dart" )
   end
end
