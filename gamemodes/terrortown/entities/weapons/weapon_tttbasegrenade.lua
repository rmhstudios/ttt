-- common code for all types of grenade

-- RMH: MERGED BASE GRENADE. Two workshop addons in this pack both replace weapon_tttbasegrenade:
--   * 2036561862 "TTT Base Grenade Update" (karatewalrus animation-timing fix + toss sound)
--     -> gamemodes/terrortown/entities/weapons/weapon_tttbasegrenade.lua
--   * 2926866690 "Grenade Indicators for TTT" (fuse bar while cooking)
--     -> lua/weapons/weapon_tttbasegrenade.lua
-- Which of the two registers last depends on the engine's weapon load order, so one addon's
-- feature was silently lost. Both files now contain THIS SAME merged code, so the result is
-- identical whichever loads last. If you edit one, copy it over the other.
-- Grenade Trajectories (lua/autorun/grenade_trajectories.lua) patches PostDrawViewModel /
-- GetViewModelPosition onto this table after load; nothing here defines those, so it stays compatible.

AddCSLuaFile()

DEFINE_BASECLASS "weapon_tttbase"

SWEP.HoldReady             = "grenade"
SWEP.HoldNormal            = "slam"

if CLIENT then
   SWEP.PrintName          = "Incendiary grenade"
   SWEP.Instructions       = "Burn."
   SWEP.Slot               = 3

   SWEP.ViewModelFlip      = false -- RMH: c_ default model below (right-handed)
   SWEP.ViewModelFOV       = 54
   SWEP.DrawCrosshair      = false

   SWEP.Icon               = "vgui/ttt/icon_nades"
end

SWEP.Base                  = "weapon_tttbase"

-- RMH: default to the hands-rigged c_ flashbang (player's own hands), like vanilla TTT's grenades do.
-- Grenades that set a v_ model with baked hands must set UseHands = false / ViewModelFlip = true themselves.
SWEP.ViewModel             = "models/weapons/cstrike/c_eq_flashbang.mdl"
SWEP.UseHands              = true
SWEP.WorldModel            = "models/weapons/w_eq_flashbang.mdl"

SWEP.Weight                = 5
SWEP.AutoSwitchFrom        = true
SWEP.NoSights              = true

SWEP.Primary.ClipSize      = -1
SWEP.Primary.DefaultClip   = -1
SWEP.Primary.Automatic     = false
SWEP.Primary.Delay         = 1.0
SWEP.Primary.Ammo          = "none"

SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = false
SWEP.Secondary.Ammo        = "none"

SWEP.Kind                  = WEAPON_NADE
SWEP.IsGrenade             = true

SWEP.was_thrown            = false
SWEP.detonate_timer        = 5
SWEP.DeploySpeed           = 1.5

AccessorFunc(SWEP, "det_time", "DetTime")
AccessorFunc(SWEP, "pull_time", "PullTime") -- Grenade Indicators

-- RMH: Base Grenade Update's default (0 = grenades may be thrown during prep) is kept; vanilla is 1.
CreateConVar("ttt_no_nade_throw_during_prep", "0")
local ttt_grenade_toss_sound = CreateConVar("ttt_grenade_toss_sound", "normaltoss.wav") --other config is retrotoss.wav

function SWEP:SetupDataTables()
   self:NetworkVar("Bool", 0, "Pin")
   self:NetworkVar("Int", 0, "ThrowTime")
end

function SWEP:PrimaryAttack()
   self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

   if GetRoundState() == ROUND_PREP and GetConVar("ttt_no_nade_throw_during_prep"):GetBool() then
      return
   end

   self:PullPin()
end

function SWEP:SecondaryAttack()
end

if CLIENT then
   -- RMH: Grenade Indicators fuse bar. Colours are cached (no per-frame Color allocation) and follow
   -- the owner's role colour (RMH core knows ToT roles) instead of the vanilla-only `ply.role == 1/2` check.
   local bar_col, bar_fill = Color(0, 255, 0, 255), Color(0, 255, 0, 180)

   function SWEP:DrawHUDBackground()
      if not self:GetPin() then return end

      local owner = self:GetOwner()
      if not IsValid(owner) then return end

      local pull, det = self:GetPullTime(), self:GetDetTime()
      if not (pull and det) or det <= pull then return end

      local x = ScrW() / 2.0
      local y = ScrH() / 2.0
      y = y + (y / 2)

      local w, h = 200, 20

      local col = RMHTTT and RMHTTT.RoleColor and RMHTTT.RoleColor(owner:GetRole())
      if col then
         bar_col.r, bar_col.g, bar_col.b = col.r, col.g, col.b
         bar_fill.r, bar_fill.g, bar_fill.b = col.r, col.g, col.b
      end

      surface.SetDrawColor(bar_col)
      surface.DrawOutlinedRect(x - w / 2, y - h, w, h)

      surface.SetDrawColor(bar_fill)
      local pct = math.Clamp((CurTime() - pull) / (det - pull), 0, 1)
      surface.DrawRect(x - w / 2, y - h, w * (1 - pct), h)
   end
end

function SWEP:PullPin()
   if self:GetPin() then return end

   local ply = self:GetOwner()
   if not IsValid(ply) then return end

   self:SendWeaponAnim(ACT_VM_PULLPIN)

   --karatewalrus animation fix
   --added the following line to get the time plus the animation time, afterwhich further actions can be taken
   local vm = ply:GetViewModel()
   self.IdleTimer = (IsValid(vm) and vm:SequenceDuration() or 0) + CurTime()

   if self.SetHoldType then
      self:SetHoldType(self.HoldReady)
   end

   self:SetPin(true)

   self:SetPullTime(CurTime())
   self:SetDetTime(CurTime() + self.detonate_timer)
end


function SWEP:Think()
   BaseClass.Think(self)
   local ply = self:GetOwner()
   if not IsValid(ply) then return end

   -- pin pulled and attack loose = throw
   if self:GetPin() then
      --karatewalrus animation fix: wait for the pin pull animation to finish so the release always
      --happens from the same spot, no matter how long attack is held.
      -- RMH: the original nested the cook-off check in the `else` of `IdleTimer ~= nil`, and IdleTimer is
      -- always set by PullPin, so a held grenade never blew up in the thrower's face (it could be held
      -- forever, blocking weapon switching). The fuse check now runs whenever the button is still held.
      if self.IdleTimer and self.IdleTimer > CurTime() then return end

      if not ply:KeyDown(IN_ATTACK) then
         -- we will throw now
         self:StartThrow()

         self:SetPin(false) --pin status is reset so that the grenade will now throw
         self:SendWeaponAnim(ACT_VM_THROW) -- viewmodel animation

         local vm = ply:GetViewModel()
         self.IdleTimer2 = (IsValid(vm) and vm:SequenceDuration() or 0) + CurTime()

         if SERVER then
            ply:SetAnimation( PLAYER_ATTACK1 ) --3rd Person Animation
         end
      elseif SERVER and self:GetDetTime() < CurTime() then
         -- still cooking it, and our time is up
         self:BlowInFace()
      end
   elseif self:GetThrowTime() > 0 and self:GetThrowTime() < CurTime() then
      --IdleTimer2 is the 1st person throw animation; release .35s before it ends so the grenade
      --leaves the hand in sync with the viewmodel (karatewalrus)
      if self.IdleTimer2 and (self.IdleTimer2 - .35) > CurTime() then return end

      -- RMH: server only - Think is predicted, so playing it clientside too made the thrower hear it
      -- several times. sound.Play on the server reaches everyone, including the thrower.
      if SERVER and not self.was_thrown then
         sound.Play(Sound(ttt_grenade_toss_sound:GetString()), self:GetPos(), 100, 100)
      end

      self:Throw() -- if this doesn't happen there is no throw
   end
end


function SWEP:BlowInFace()
   local ply = self:GetOwner()
   if not IsValid(ply) then return end

   if self.was_thrown then return end

   self.was_thrown = true

   -- drop the grenade so it can immediately explode

   local ang = ply:GetAngles()
   local src = ply:GetPos() + (ply:Crouching() and ply:GetViewOffsetDucked() or ply:GetViewOffset())
   src = src + (ang:Right() * 10)

   self:CreateGrenade(src, Angle(0,0,0), Vector(0,0,1), Vector(0,0,1), ply)

   self:SetThrowTime(0)
   self:Remove()
end

function SWEP:StartThrow()
   -- karatewalrus: no extra delay after releasing mouse1, the animation timer above handles it
   self:SetThrowTime(CurTime())
end

function SWEP:Throw()
   if CLIENT then
      self:SetThrowTime(0)
   elseif SERVER then
      local ply = self:GetOwner()
      if not IsValid(ply) then return end

      if self.was_thrown then return end

      self.was_thrown = true

      local ang = ply:EyeAngles()
      local src = ply:GetPos() + (ply:Crouching() and ply:GetViewOffsetDucked() or ply:GetViewOffset())+ (ang:Forward() * 8) + (ang:Right() * 10)
      local target = ply:GetEyeTraceNoCursor().HitPos
      local tang = (target-src):Angle() -- A target angle to actually throw the grenade to the crosshair instead of fowards
      -- Makes the grenade go upgwards
      if tang.p < 90 then
         tang.p = -10 + tang.p * ((90 + 10) / 90)
      else
         tang.p = 360 - tang.p
         tang.p = -10 + tang.p * -((90 + 10) / 90)
      end
      tang.p=math.Clamp(tang.p,-90,90) -- Makes the grenade not go backwards :/
      local vel = math.min(800, (90 - tang.p) * 6)
      local thr = tang:Forward() * vel + ply:GetVelocity()
      self:CreateGrenade(src, Angle(0,0,0), thr, Vector(600, math.random(-1200, 1200), 0), ply)

      self:SetThrowTime(0)
      self:Remove()
   end
end

-- subclasses must override with their own grenade ent
function SWEP:GetGrenadeName()
   ErrorNoHalt("SWEP BASEGRENADE ERROR: GetGrenadeName not overridden! This is probably wrong!\n")
   return "ttt_firegrenade_proj"
end


function SWEP:CreateGrenade(src, ang, vel, angimp, ply)
   local gren = ents.Create(self:GetGrenadeName())
   if not IsValid(gren) then return end

   gren:SetPos(src)
   gren:SetAngles(ang)

   --   gren:SetVelocity(vel)
   gren:SetOwner(ply)
   gren:SetThrower(ply)

   gren:SetGravity(0.4)
   gren:SetFriction(0.2)
   gren:SetElasticity(0.45)

   gren:Spawn()

   gren:PhysWake()

   local phys = gren:GetPhysicsObject()
   if IsValid(phys) then
      phys:SetVelocity(vel)
      phys:AddAngleVelocity(angimp)
   end

   -- This has to happen AFTER Spawn() calls gren's Initialize()
   gren:SetDetonateExact(self:GetDetTime())

   return gren
end

function SWEP:PreDrop()
   -- if owner dies or drops us while the pin has been pulled, create the armed
   -- grenade anyway
   if self:GetPin() then
      self:BlowInFace()
   end
end

function SWEP:Deploy()

   if self.SetHoldType then
      self:SetHoldType(self.HoldNormal)
   end

   self:SetThrowTime(0)
   self:SetPin(false)
   return true
end

function SWEP:Holster()
   if self:GetPin() then
      return false -- no switching after pulling pin
   end

   self:SetThrowTime(0)
   self:SetPin(false)
   return true
end

function SWEP:Reload()
   return false
end

function SWEP:Initialize()
   if self.SetHoldType then
      self:SetHoldType(self.HoldNormal)
   end

   self:SetDeploySpeed(self.DeploySpeed)

   self:SetDetTime(0)
   self:SetPullTime(0)
   self:SetThrowTime(0)
   self:SetPin(false)

   self.was_thrown = false
end

function SWEP:OnRemove()
   if CLIENT and IsValid(self:GetOwner()) and self:GetOwner() == LocalPlayer() and self:GetOwner():Alive() then
      RunConsoleCommand("use", "weapon_ttt_unarmed")
   end
end
