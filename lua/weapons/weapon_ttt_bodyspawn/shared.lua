-- JayJayJay1's Death Faker

if SERVER then
  AddCSLuaFile( "shared.lua" )
  AddCSLuaFile( "cl_menu.lua" )
  AddCSLuaFile( "hooks.lua" )
  resource.AddFile("materials/vgui/ttt/icon_deathfaker.png")
end

include("hooks.lua")

if CLIENT then

   SWEP.PrintName = "Death Faker"
   SWEP.Slot				= 6

   SWEP.EquipMenuData = {
      type  = "item_weapon",
      name  = "Death Faker",
      desc  = "Spawns a dead body.\n Rightclick to place blood, reload to change weapon, name and role"
   };

   SWEP.Icon = "vgui/ttt/icon_deathfaker.png"
   
	include("cl_menu.lua")
end

SWEP.HoldType = "slam"
SWEP.Base = "weapon_tttbase"

SWEP.Kind = WEAPON_EQUIP
SWEP.CanBuy = {ROLE_TRAITOR} -- only traitors can buy
SWEP.WeaponID = AMMO_BODYSPAWNER

SWEP.UseHands			= true
SWEP.ViewModelFlip		= false
SWEP.ViewModelFOV		= 54
SWEP.ViewModel  = Model("models/weapons/cstrike/c_c4.mdl")
SWEP.WorldModel = Model("models/weapons/w_c4.mdl")

SWEP.DrawCrosshair      = false
SWEP.ViewModelFlip      = false
SWEP.Primary.ClipSize       = -1
SWEP.Primary.DefaultClip    = -1
SWEP.Primary.Automatic      = false
SWEP.Primary.Ammo       = "none"
SWEP.Primary.Delay = 0.1

SWEP.Secondary.ClipSize     = -1
SWEP.Secondary.DefaultClip  = -1
SWEP.Secondary.Automatic    = false
SWEP.Secondary.Ammo     = "none"
SWEP.Secondary.Delay = 0.1

SWEP.NoSights = true

local throwsound = Sound( "Weapon_SLAM.SatchelThrow" )

function SWEP:PrimaryAttack()	
	if SERVER then
		self:BodyDrop()
	end
end

function SWEP:SecondaryAttack()
	if not IsValid(self.Owner) then return end -- RMH
	-- Delay because we're placing blood
	self.Weapon:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
	
	-- Place Blood decal
	local tr = self.Owner:GetEyeTrace()
	local Pos1 = tr.HitPos + tr.HitNormal
	local Pos2 = tr.HitPos - tr.HitNormal
	util.Decal( "Blood", Pos1, Pos2 )

end

function SWEP:BodyDrop()
	local dmg = DamageInfo()
	
	local ply = self.Owner
	if not IsValid(ply) then return end -- RMH
	local dead
	if ply.df_bodyname then
		dead = player.GetByUniqueID( ply.df_bodyname )
	end
	if not IsValid(dead) then dead = nil end -- RMH: GetByUniqueID returns false when not found
	if not dead then
		-- Spawn yourself if you didn't select anybody
		dead = ply
	end
	
	dmg:SetAttacker(ply)
	dmg:SetDamage(10)
	
	if ply.df_weapon == "-1" then
		dmg:SetDamageType( DMG_FALL ) 
    elseif ply.df_weapon == "-2" then
		dmg:SetDamageType( DMG_BLAST ) 
    elseif ply.df_weapon == "-3" then
		dmg:SetDamageType( DMG_CRUSH ) 
    elseif ply.df_weapon == "-4" then
		dmg:SetDamageType( DMG_BURN ) 
    elseif ply.df_weapon == "-5" then
		dmg:SetDamageType( DMG_DROWN ) 
	else
		dmg:SetDamageType( DMG_BULLET ) 
	end
	dead:SetNWBool("FakedDeath", true)
	
	-- We're choosing the player as dead person here to spawn the body at the right position, but we change it later!
	local rag = CORPSE.Create(ply, ply, dmg)
	if not IsValid(rag) then return end -- RMH
	CORPSE.SetCredits(rag, 0)
	CORPSE.SetPlayerNick(rag, dead)
	
	rag.uqid = ply.df_bodyname
	-- RMH: vanilla TTT now finds the body's owner by sid64. CORPSE.Create filled in
	-- the buyer's ids, so finding the fake body marked the buyer as found, not the
	-- impersonated player. It also leaked the buyer's kill list and equipment.
	rag.sid64 = dead:SteamID64()
	rag.sid = dead:SteamID()
	rag.uqid = dead:UniqueID()
	rag.kills = {}
	rag.equipment = EQUIP_NONE
	rag.bomb_wire = nil
	
    if not ply.df_weapon then
		-- M16 if you didn't select anything
		rag.dmgwep = "weapon_ttt_m16"
		rag.was_headshot = ply.df_headshot
	elseif weapons.Get(ply.df_weapon) then
		-- Default Case
		rag.dmgwep = ply.df_weapon
		-- TODO
		rag.was_headshot = ply.df_headshot
	else
		-- Environmental, no weapon
		rag.dmgwep = ""
	end
	
	if ply.df_role then
		rag.was_role = ply.df_role
	else
		--Default is Traitor
		rag.was_role = 1
	end
	rag.killer_sample = nil

	self.Weapon:EmitSound(throwsound)
	self:Remove()
end

function SWEP:Reload()
	if CLIENT then
		RunConsoleCommand("ttt_cl_traitorpopup")
	end
end

function SWEP:OnRemove()
   if CLIENT and IsValid(self.Owner) and self.Owner == LocalPlayer() and self.Owner:Alive() then
      RunConsoleCommand("lastinv")
   end
end

-- Serverside Commands
if SERVER then
	-- RMH: concommand handlers were globals (SelectWeapon/SelectPlayer/... clash
	-- easily) and errored when run from the server console. Allowed for active
	-- traitor-team players or anyone holding the Death Faker.
	local function CanUseDF(ply)
		if not IsValid(ply) or not ply:IsActive() then return false end
		if ply:HasWeapon("weapon_ttt_bodyspawn") then return true end
		if RMHTTT and RMHTTT.IsTraitorTeam then return RMHTTT.IsTraitorTeam(ply) end
		return ply:IsActiveTraitor()
	end

	local function ChangeBloodMode(ply, cmd, args)
		if #args != 1 then return end
		
		if not CanUseDF(ply) then return end
		
		if (args[1] == "0") then
			ply.bloodmode = false -- RMH: removed debug prints
		else
			ply.bloodmode = true
		end
	end
	concommand.Add("ttt_df_bloodmode", ChangeBloodMode)
	
	local function SelectHeadshot(ply, cmd, args)
		if #args != 1 then return end
		
		if not CanUseDF(ply) then return end
		
		if (args[1] == "0") then
			ply.df_headshot = false
		else
			ply.df_headshot = true
		end
	end
	concommand.Add("ttt_df_headshot", SelectHeadshot)
	
	local function SelectWeapon(ply, cmd, args)
		if #args != 1 then return end
		
		if not CanUseDF(ply) then return end
		
		ply.df_weapon = args[1]
	end
	concommand.Add("ttt_df_select_weapon", SelectWeapon)
	
	local function SelectRole(ply, cmd, args)
		if #args != 1 then return end
		
		if not CanUseDF(ply) then return end
		-- RMH: store a valid vanilla role number (the search sends the role in 2 bits;
		-- the raw string never matched ROLE_TRAITOR)
		local role = tonumber(args[1])
		if role ~= ROLE_INNOCENT and role ~= ROLE_TRAITOR and role ~= ROLE_DETECTIVE then return end
		ply.df_role = role
	end
	concommand.Add("ttt_df_select_role", SelectRole)
	
	local function SelectPlayer(ply, cmd, args)
		if #args != 1 then return end
		
		if not CanUseDF(ply) then return end
		
		ply.df_bodyname = args[1]
	end
	concommand.Add("ttt_df_select_player", SelectPlayer)
end