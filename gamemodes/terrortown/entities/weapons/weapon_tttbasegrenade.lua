-- common code for all types of grenade

AddCSLuaFile()

DEFINE_BASECLASS "weapon_tttbase"

SWEP.HoldReady             = "grenade"
SWEP.HoldNormal            = "slam"

if CLIENT then
   SWEP.PrintName          = "Incendiary grenade"
   SWEP.Instructions       = "Burn."
   SWEP.Slot               = 3

   SWEP.ViewModelFlip      = true
   SWEP.DrawCrosshair      = false

   SWEP.Icon               = "vgui/ttt/icon_nades"
end

SWEP.Base                  = "weapon_tttbase"

SWEP.ViewModel             = "models/weapons/v_eq_flashbang.mdl"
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

function SWEP:PullPin()
   if self:GetPin() then return end

   local ply = self:GetOwner()
   if not IsValid(ply) then return end

   self:SendWeaponAnim(ACT_VM_PULLPIN)
   
   --karatewalrus animation fix
   --added the following line to get the time plus the animation time, afterwhich further actions can be taken
	self.IdleTimer = self.Owner:GetViewModel():SequenceDuration() + CurTime()
   
	
   if self.SetHoldType then
      self:SetHoldType(self.HoldReady)
   end

   self:SetPin(true)

   self:SetDetTime(CurTime() + self.detonate_timer)
end


function SWEP:Think()
   BaseClass.Think(self)
   local ply = self:GetOwner()
   if not IsValid(ply) then return end

   -- pin pulled and attack loose = throw
   if self:GetPin() then
      -- we will throw now
	  
	  --karatewalrus animation fix
      --added these two lines to fix waiting for pin pull animation to be finished
	  --this function will not do anything until that's the case so that all further stuff happening takes place
	  --from the same spot. Otherwise times on releasing the grenade vary depending on how long you hold down
	  --the attack key.
	  
	  if ( self.IdleTimer != nil ) then 
		 	if ( self.IdleTimer > CurTime() ) then return end
			
		if not ply:KeyDown(IN_ATTACK) then
	  
	     
		 
		 
		 
		 
			self:StartThrow()
              
			self:SetPin(false) --pin status is reset so that the grenade will now throw
			self:SendWeaponAnim(ACT_VM_THROW) -- viewmodel animation
            self.IdleTimer2 = self.Owner:GetViewModel():SequenceDuration() + CurTime()
			--self.NextAnimation = CurTime() + 75
			if SERVER then
				self:GetOwner():SetAnimation( PLAYER_ATTACK1 ) --3rd Person Animation
				--self.IdleTimer3 = self.Owner:GetViewModel():SequenceDuration() + CurTime()
				--IdleTimer2 records the 1st person animation and it ends first so no point in keeping track of this 
				--one too as when IdleTimer2 ends both animations end and the grenade is spawned and thrown. 
			end
		end -- ALSO I ADDED THIS END - karatewalrus
      else
         -- still cooking it, see if our time is up
         if SERVER and self:GetDetTime() < CurTime() then
            self:BlowInFace()
         end
      end
   elseif self:GetThrowTime() > 0 and self:GetThrowTime() < CurTime() then
		if ( self.IdleTimer2 != nil ) then 
		 	if ( (self.IdleTimer2 - .35) > CurTime() ) then return end
				--above averaged the two remaining animation frames together and then subtracted .35 seconds from that
				--IdleTimer2 represents 1st person and IdleTimer3 represents third person
				--The two animations are not at the same speed. 3rd person is much slower. So lining the grenade up
				--on 1st person makes the third person animation look wonky. But I figured it's better to look good in 
				--1st person. If there was a way to speed up third person animations then they could line up perfectly.
				 
				local toss = Sound(ttt_grenade_toss_sound:GetString())
				local pos = self:GetPos()
				sound.Play(toss, pos, 100, 100)
				self:Throw() -- if this doesn't happen there is no throw
		end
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
   self:SetThrowTime(CurTime() - 0) -- the number is how many more seconds after release mouse1 that 
									-- the grenade will appear
end

function SWEP:Throw()
   if CLIENT then
      self:SetThrowTime(0)
   elseif SERVER then
      local ply = self:GetOwner()
      if not IsValid(ply) then return end

      if self.was_thrown then return end
      --if ( self.IdleTimer2 != nil ) then --karatewalrus stuff
		--  if ( self.IdleTimer2 > CurTime() ) then return end --karatewalrus stuff
	  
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
	  --end --my stuff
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
   self:SetThrowTime(0)
   self:SetPin(false)

   self.was_thrown = false
end

function SWEP:OnRemove()
	
	if CLIENT and IsValid(self:GetOwner()) and self:GetOwner() == LocalPlayer() and self:GetOwner():Alive() then
	  RunConsoleCommand("use", "weapon_ttt_unarmed")
	end

end
