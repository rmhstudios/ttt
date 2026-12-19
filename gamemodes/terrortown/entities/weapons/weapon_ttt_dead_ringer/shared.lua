////////////////////
//Dead Ringer Swep//
///////Update///////
////by NECROSSIN////
////////////////////
///TTT Convert by///
///////PORTER///////
////////////////////
////TTT Fixed by////
/////GAMEFREAK//////
////////////////////

--Updated: 24 January 2010
--Converted : 01 May 2014
--Fixed : 1 December 2016

----------------------------
--////////////////////////--
--////////////////////////--
----------------------------

--was -- this SWEP uses models, textures and sounds from TF2, so be sure that you have it if you dont want to see an ERROR instead of swep model and etc...
--now -- included models, textures and sounds from TF2, so u don't need to install TeamFortress2...

--------------------------------------------------------------------------
if SERVER then
  resource.AddWorkshop("810154456")
  AddCSLuaFile("shared.lua")
  AddCSLuaFile("gamemodes/terrortown/entities/effects/druncloak.lua")
  util.AddNetworkString("TTT_DeadRingerSound")
  util.AddNetworkString("DRChangeMaterial")
end

--------------------------------------------------------------------------

if ( CLIENT ) then
  SWEP.PrintName = "Dead Ringer"
  SWEP.Slot = 6

  SWEP.EquipMenuData = {
    type = "item_weapon",
    desc = "Fake your death!\nPrimary - turn on.\nSecondary - turn off or drop cloak."
  };

  SWEP.Icon = "vgui/ttt/icon_deadringer"

  SWEP.Author = "NECROSSIN (fixed by Niandra Lades / Converted by Porter / Fixed by Gamefreak)"
  SWEP.DrawAmmo = false
  SWEP.DrawCrosshair = false
  SWEP.ViewModelFOV = 70
  SWEP.ViewModelFlip = false
  SWEP.CSMuzzleFlashes = false
  SWEP.WepSelectIcon = surface.GetTextureID("models/ttt/c_pocket_watch/c_pocket_watch.vtf") -- texture from TF2

  SWEP.IconLetter = "G"

  -- RMH: local + cached texture (was a global calling GetTextureID twice per frame)
  local drbackground
  local drBarColor, drTextColor = Color(255,222,255,255), Color(255,255,255,255) -- RMH perf: were rebuilt every frame
  local function DrawDRHUD()
    --here goes the new HUD
    local client = LocalPlayer()
    if not IsValid(client) then return end
    local status = client:GetNWInt("DRStatus")
    -- RMH: parenthesised; before, Alive/IsTerror/HasWeapon only applied to status 4
    if (status == 1 or status == 3 or status == 4) and client:Alive() and client:IsTerror() and client:HasWeapon("weapon_ttt_dead_ringer") then
      drbackground = drbackground or surface.GetTextureID("vgui/ttt/misc_ammo_area_red")
      local background = drbackground
      local w,h = surface.GetTextureSize(background)
      surface.SetTexture(background)
      surface.SetDrawColor(255,255,255,255)
      surface.DrawTexturedRect(13, ScrH() - h - 240, w * 5, h * 5 )

      local energy = math.max(client:GetNWInt("DRCharge"), 0)
      draw.RoundedBox(2,44, ScrH() - h - 208, (energy / 8) * 77, 15, drBarColor)
      surface.SetDrawColor(255,255,255,255)
      surface.DrawOutlinedRect(44, ScrH() - h - 208, 77, 15)
      draw.DrawText("CLOAK", "DebugFixed",65, ScrH() - h - 190, drTextColor)
    end
  end
  hook.Add("HUDPaint", "drawdrhud", DrawDRHUD)
end
-------------------------------------------------------------------

SWEP.Category = "Spy"

SWEP.Spawnable = false
SWEP.AdminSpawnable = true

SWEP.Purpose = "Fake your death!"

SWEP.Instructions = "Primary - turn on.\nSecondary - turn off or drop cloak."

SWEP.ViewModel = "models/ttt/v_models/v_watch_pocket_spy.mdl"
SWEP.WorldModel = "models/ttt/w_models/w_pocket_watch.mdl"

SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Category = "Dead Ringer"
SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = {ROLE_TRAITOR}
SWEP.LimitedStock = true
SWEP.Base = "weapon_tttbase"
SWEP.AllowDrop = true
SWEP.HoldType = "slam"
SWEP.NoSights = true

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Ammo = ""

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo = "none"

-----------------------------------
function SWEP:Initialize()
  self:SetHoldType("slam")
end
-----------------------------------
function SWEP:Deploy()
  self:SendWeaponAnim( ACT_VM_DRAW )
  return self.BaseClass.Deploy(self)
end
-----------------------------------


if SERVER then

  local function DRThink()
    for _, ply in player.Iterator() do
      if ply:IsValid() and !ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 4 then
        if ply:GetNWInt("DRCharge") < 8 then
          ply.drtimer = ply.drtimer or CurTime() + 4
          if CurTime() > ply.drtimer then
            ply.drtimer = CurTime() + 4
            ply:SetNWInt("DRCharge", ply:GetNWInt("DRCharge") + 1)
          end
        elseif ply:GetNWInt("DRCharge") >= 8 then
          ply:SetNWInt("DRStatus", 1)
          net.Start("TTT_DeadRingerSound")
          net.Send(ply)
        end
      elseif ply:IsValid() and ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 3 then
		ply:DrawWorldModel(false)
        -- RMH (performance): next-fire times are networked; pushing them forward on every tick re-sent them every
        -- tick. They are now pushed only when they are about to run out, which blocks firing all the same.
        local block = CurTime() + 0.1
        for k,v in pairs(ply:GetWeapons()) do
					if v:GetNextPrimaryFire() < block then v:SetNextPrimaryFire(CurTime() + 0.2) end
					if v:GetNextSecondaryFire() < block then v:SetNextSecondaryFire(CurTime() + 0.2) end
		end
        if ply:GetNWInt("DRCharge") <= 8 and ply:GetNWInt("DRCharge") > 0 then
          ply.cltimer = ply.cltimer or CurTime() + 2
          if CurTime() > ply.cltimer then
            ply.cltimer = CurTime() + 2
            ply:SetNWInt("DRCharge", ply:GetNWInt("DRCharge") - 1)
          end
        elseif ply:GetNWInt("DRCharge") == 0 then
          ply:DRuncloak()
        end
      end
    end
  end
  hook.Add("Think", "DRThink", DRThink)

  local function DROwnerGetsDamage(ent,dmginfo)
    -- RMH: only living terrorists can fake a death
    if ent:IsPlayer() and ent:IsTerror() and ent:Alive() then
      local ply = ent
      if !ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 1 and ply:HasWeapon("weapon_ttt_dead_ringer") then
        if dmginfo:GetDamage() >= 2 and dmginfo:GetDamage() < ent:Health() then
          ply:DRfakedeath(dmginfo)
        elseif ply:IsOnFire() then
          ply:DRfakedeath(dmginfo)
        end
      end
    end
  end

  local function ResetDR(ply, attacker)
    if ply:IsValid() and ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 3 then
      ply:DRuncloak()
    elseif ply:IsValid() and ply:HasWeapon("weapon_ttt_dead_ringer") then
      ply:SetNWInt("DRStatus",0)
      ply:SetNWInt("DRCharge", 8 )
    end
  end

  local function DRRoundreset()
    for k,v in pairs(player.GetAll()) do
      if v:IsTerror() and v:IsFakeDead() then
		    v:SetNoDraw(false)
        --v:SetColor(255,255,255,255)
        net.Start("DRChangeMaterial")
        net.WriteBool(false)
        net.Send(v)
      end
      -- RMH (performance): only write values that differ (this runs for every player at the round reset)
      if v:GetNWInt("DRStatus") ~= 0 then v:SetNWInt("DRStatus",0) end
      if v:GetNWBool("DRDead") then v:SetNWBool("DRDead",false) end
      if v:GetNWInt("DRCharge") ~= 8 then v:SetNWInt("DRCharge", 8 ) end
    end
  end

  local function DRSpawnReset( ply )
      --ply:SetColor(255,255,255,255)
      -- RMH: a player respawned while fake-dead would otherwise stay NoDraw
      if ply:GetNWBool("DRDead", false) then
        ply:SetNoDraw(false)
        ply:DrawShadow(true)
        ply:AllowFlashlight(true)
      end
      if ply:GetNWInt("DRStatus") ~= 0 then ply:SetNWInt("DRStatus",0) end
      if ply:GetNWBool("DRDead") then ply:SetNWBool("DRDead",false) end
      if ply:GetNWInt("DRCharge") ~= 8 then ply:SetNWInt("DRCharge", 8 ) end
  end

  local function DRUncloakKey( ply, key ) -- RMH: was global
    if ply:IsValid() and ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 3 and key == IN_ATTACK2 then
      ply:DRuncloak()
    end
  end

  hook.Add("KeyPress", "DRUncloaking", DRUncloakKey)
  hook.Add("PlayerSpawn", "DRSpawnReset", DRSpawnReset )
  hook.Add("TTTPrepareRound", "DRRoundreset", DRRoundreset)
  hook.Add("EntityTakeDamage", "DROwnergetsdamage", DROwnerGetsDamage)
  hook.Add("DoPlayerDeath", "DRReset", ResetDR)
end

local function DRFootstepsDisable( ply ) -- RMH: was global
  if ply:Alive() and ply:IsValid() and ply:IsFakeDead() and ply:GetNWInt("DRStatus") == 3 then
    return true
  end
end

hook.Add("PlayerFootstep","DeadRingerFootsteps",DRFootstepsDisable)

-------------------------------------------------------------------------------

-- utility function to test if the player is fakedead
local plymeta = FindMetaTable( "Player" );
function plymeta:IsFakeDead()
  -- RMH: the flag is set with SetNWBool; GetNWInt read the wrong type
  return self:GetNWBool("DRDead", false)
end

-------------------------------------------------------------------------------

function SWEP:PrimaryAttack()
  if not IsValid(self.Owner) then return end -- RMH
  if !self.Owner:IsFakeDead() and self.Owner:GetNWInt("DRStatus") != 1 and self.Owner:GetNWInt("DRStatus") != 4 then
    self.Owner:SetNWInt("DRStatus",1)
    self:EmitSound("buttons/blip1.wav", 100, 100, 1, CHAN_AUTO)
    if self.Owner:GetNWInt("DRCharge") < 8 then
      self.Owner:SetNWInt("DRStatus",4)
    end
  end
end

function SWEP:SecondaryAttack()
  if not IsValid(self.Owner) then return end -- RMH
  if !self.Owner:IsFakeDead() and self.Owner:GetNWInt("DRStatus") != 2 then
    self.Owner:SetNWInt("DRStatus",2)
    self:EmitSound("buttons/blip1.wav", 100, 73, 1, CHAN_AUTO)
  end
end

function SWEP:PreDrop()
  if SERVER then
    local ply = self.Owner
    if IsValid(ply) then
      if ply:IsFakeDead() then
        self.Owner:DRuncloak()
      end
      ply:SetNWInt("DRStatus",0)
    end
  end
end
-------------------------------------------------------------------------------------

local deathsounds = {
  Sound("player/death1.wav"),
  Sound("player/death2.wav"),
  Sound("player/death3.wav"),
  Sound("player/death4.wav"),
  Sound("player/death5.wav"),
  Sound("player/death6.wav"),
  Sound("vo/npc/male01/pain07.wav"),
  Sound("vo/npc/male01/pain08.wav"),
  Sound("vo/npc/male01/pain09.wav"),
  Sound("vo/npc/male01/pain04.wav"),
  Sound("vo/npc/Barney/ba_pain06.wav"),
  Sound("vo/npc/Barney/ba_pain07.wav"),
  Sound("vo/npc/Barney/ba_pain09.wav"),
  Sound("vo/npc/Barney/ba_ohshit03.wav"), --heh
  Sound("vo/npc/Barney/ba_no01.wav"),
  Sound("vo/npc/male01/no02.wav")
  -- RMH: removed the CS:S hostage pain sounds (hostage/hpain/hpain1-6.wav): they are not in the mounted
  -- CS:S content, so 6 of the 21 picks played nothing
};

-- Mostly code from TTT itself, to keep the bodies similar.
if SERVER then
  function plymeta:DRfakedeath(dmginfo)
    net.Start("DRChangeMaterial")
    net.WriteBool(true)
    net.Send(self)
    self:SetNWBool("DRDead", true)
    self:SetNWInt("DRStatus", 3)
    self:SetBloodColor(DONT_BLEED)
    --self:SetColor(Color(0,0,0,0))
    --self:SetMaterial( "models/effects/vol_light001" )
    --self:SetRenderMode( RENDERMODE_TRANSALPHA )
    self:DrawShadow( false )
    self:Flashlight( false )
    self:AllowFlashlight(false)
    self:SetFOV(0, 0.2)
    self:SetNoDraw(true)
    local ownerwep = self:GetActiveWeapon()
    -- RMH: IsValid + method check; unarmed players have a NULL active weapon
    if IsValid(ownerwep) and ownerwep.SetIronsights then
      ownerwep:SetIronsights(false)
    end

    DamageLog("DeadRinger: " .. self:Nick() .. " has faked his death.")

    ---------------------------
    --------"corpse"-------
    ---------------------------
    -- this is the time to make our corpse

    -- create the ragdoll
    local rag = ents.Create("prop_ragdoll")

    rag:SetPos(self:GetPos())
    rag:SetModel(self:GetModel())
    rag:SetAngles(self:GetAngles())
    rag:SetColor(self:GetColor())
    rag:SetOwner(self)

    rag:Spawn(self)
    rag:Activate(self)

    -- nonsolid to players, but can be picked up and shot
    local rag_collide = GetConVar("ttt_ragdoll_collide") -- RMH: nil-safe
    rag:SetCollisionGroup(rag_collide and rag_collide:GetBool() and COLLISION_GROUP_WEAPON or COLLISION_GROUP_DEBRIS_TRIGGER)
    timer.Simple( 1, function() if IsValid( rag ) then rag:CollisionRulesChanged() end end )

    -- flag this ragdoll as being a player's
    rag.player_ragdoll = true

    rag.sid = self:SteamID()
    -- RMH: vanilla TTT looks the owner up by sid64; without it searching the
    -- fake body never set body_found, so the scoreboard never showed the faker as dead
    rag.sid64 = self:SteamID64()

    rag.uqid = self:UniqueID()

    -- network data
    CORPSE.SetPlayerNick(rag, self)
    CORPSE.SetFound(rag, false)

    -- if someone searches this body they can find info on the victim and the
    -- death circumstances
    rag.equipment = self:GetEquipmentItems()
    rag.was_role = ROLE_INNOCENT
    rag.bomb_wire = false
    rag.dmgtype = dmginfo:GetDamageType()

    local wep = util.WeaponFromDamage(dmginfo)
    rag.dmgwep = IsValid(wep) and wep:GetClass() or ""

    rag.was_headshot = self.was_headshot and dmginfo:IsBulletDamage()
    if !self.was_headshot then
      sound.Play(table.Random(deathsounds), self:GetPos(), 90, 100)
    end
    rag.time = CurTime()
    rag.kills = table.Copy(self.kills or {}) -- RMH: table.Copy(nil) errors

    rag.killer_sample = nil

    -- position the bones
    local num = rag:GetPhysicsObjectCount() - 1
    local v = self:GetVelocity()

    -- bullets have a lot of force, which feels better when shooting props,
    -- but makes bodies fly, so dampen that here
    if dmginfo:IsDamageType(DMG_BULLET) or dmginfo:IsDamageType(DMG_SLASH) then
      v = v / 5
    end

    for i = 0, num do
      local bone = rag:GetPhysicsObjectNum(i)

      if IsValid(bone) then
        local bp, ba = self:GetBonePosition(rag:TranslatePhysBoneToBone(i))
        if bp and ba then
          bone:SetPos(bp)
          bone:SetAngles(ba)
        end
        bone:SetVelocity(v)
      end
    end
  end

  -- here goes the uncloak function
  function plymeta:DRuncloak()
    net.Start("DRChangeMaterial")
    net.WriteBool(false)
    net.Send(self)
    self:SetNWBool("body_found", false)
    self:SetNWBool("DRDead",false)
    self:SetNWInt("DRStatus",4)
    self:DrawShadow( true )
    self:SetBloodColor(BLOOD_COLOR_RED)
    --self:SetRenderMode( RENDERMODE_NORMAL )
    --self:Fire( "alpha", 255, 0 )
    --self:SetColor(Color(255,255,255,255))
    self:SetNWInt("DRCharge", 0)
    self:AllowFlashlight(true)
    self:SetNoDraw(false)

    self:DrawWorldModel(true)

    self:EmitSound(Sound( "ttt/spy_uncloak_feigndeath.wav" ))
    DamageLog("DeadRinger: " .. self:Nick() .. " has uncloaked himself.")

    local effectdata = EffectData()
    effectdata:SetOrigin( self:GetPos() )
    util.Effect( "druncloak", effectdata, true ,true )

    -- RMH: FindByClass instead of ents.GetAll; only remove the fake body
    -- (the old sid/uqid match could delete this player's real corpse from a previous life)
    for _, rag in ipairs(ents.FindByClass("prop_ragdoll")) do
      if rag:GetOwner() == self and rag.player_ragdoll then
        rag:Remove()
      end
    end
  end
end
if (CLIENT) then
  local function DRHidePlayer(ply) -- RMH: was global
    if ply:IsFakeDead() then
      if ply:GetNWBool("body_found", false) then
        return GROUP_FOUND
      else
        local client = LocalPlayer()
        -- RMH: ToT traitor-team roles also see fake-dead players as missing
        if client:IsSpec() or client:IsActiveTraitor() or (client:IsActive() and RMHTTT and RMHTTT.IsTraitorTeam and RMHTTT.IsTraitorTeam(client)) or (client.IsActiveEvil and client:IsActiveEvil()) or ((GAMEMODE.round_state != ROUND_ACTIVE) and client:IsTerror()) then
          return GROUP_NOTFOUND
        else
          return GROUP_TERROR
        end
      end
    end
  end
  hook.Add("TTTScoreGroup", "DRScoreBoard", DRHidePlayer)

  net.Receive("TTT_DeadRingerSound" , function()
      surface.PlaySound("ttt/recharged.wav")
    end )

  net.Receive("DRChangeMaterial",function()
      local enabled = net.ReadBool()
      local client = LocalPlayer()
      local vm = IsValid(client) and client:GetViewModel() -- RMH: guard
      if not IsValid(vm) then return end
      if enabled then
        vm:SetMaterial( "models/props_c17/fisheyelens")
      else
        vm:SetMaterial("") -- RMH: a model path is not a material; "" restores the default
      end
    end)

    -- making the targetid invisible.
  /*function DROverrideTargetID()

    local trace = LocalPlayer():GetEyeTrace(MASK_SHOT)
    local ent = trace.Entity
    if IsValid(ent) and IsPlayer(ent) and ent:IsFakeDead() then return false end

  end
  hook.Add("HUDDrawTargetID", "DRoverride", DROverrideTargetID)*/
end
