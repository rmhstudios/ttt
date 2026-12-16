if SERVER  then

	AddCSLuaFile( "shared.lua" )

	resource.AddFile("materials/models/hevsuit/hevsuit_sheet.vmt")
	resource.AddFile("materials/models/hevsuit/hevsuit_sheet_normal.vtf")
	resource.AddFile("models/weapons/v_kick.dx80.vtx")
	resource.AddFile("models/weapons/v_kick.dx90.vtx")
	resource.AddFile("models/weapons/v_kick.mdl")
	resource.AddFile("models/weapons/v_kick.sw.vtx")
	resource.AddFile("models/weapons/v_kick.vvd")
	resource.AddFile("sound/player/skick/foot_kickbody.wav")
	resource.AddFile("sound/player/skick/foot_kickwall.wav")
	resource.AddFile("sound/player/skick/foot_swing.wav")
	resource.AddFile("sound/player/skick/kick1.wav")
	resource.AddFile("sound/player/skick/kick2.wav")
	resource.AddFile("sound/player/skick/kick3.wav")
	resource.AddFile("sound/player/skick/kick4.wav")
	resource.AddFile("sound/player/skick/kick5.wav")
	resource.AddFile("sound/player/skick/kick6.wav")
	resource.AddFile("sound/player/skick/madness.mp3")
	resource.AddFile("sound/player/skick/sparta.mp3")
	resource.AddFile("materials/vgui/ttt/icon_sparta.png")
end

if CLIENT  then
	SWEP.Category = "Shot846"
	SWEP.DrawAmmo = false
	SWEP.DrawCrosshair = false
	SWEP.PrintName = "Spartan Kick"
	SWEP.Slot = 7

   SWEP.EquipMenuData = {
	type = "item_weapon",
	desc = "Kick them out of their Life!\n\nLimited kicks (rmh_spartankick_uses, default 3)."
   };

   SWEP.Icon = "vgui/ttt/icon_sparta.png"
end

SWEP.Base 		= "weapon_tttbase"
SWEP.PrintName			= "Spartan Kick"
SWEP.Author		= "Converted by Porter"
SWEP.Instructions	= "Spartan Kick!"
SWEP.Purpose		= "THIS IS SPARTAAAAAAA!"

SWEP.ViewModelFOV	= 75
SWEP.ViewModelFlip	= false

SWEP.Spawnable		= true
SWEP.AdminSpawnable	= true

SWEP.NextStrike = 0;
  
SWEP.ViewModel     	= "models/weapons/v_kick.mdl"
SWEP.WorldModel   	= "models/props_lab/huladoll.mdl"
SWEP.Kind 		= WEAPON_EQUIP2
SWEP.CanBuy 		= {ROLE_TRAITOR}
SWEP.AllowDrop 		= false
SWEP.DestroyDoor	= 1

-------------Primary Fire Attributes----------------------------------------
SWEP.Primary.Delay		= 0.4 		--In seconds
SWEP.Primary.Recoil		= 0		--Gun Kick
SWEP.Primary.Damage		= 15		--Damage per Bullet
SWEP.Primary.NumShots		= 1		--Number of shots per one fire
SWEP.Primary.Cone		= 0 		--Bullet Spread
SWEP.Primary.ClipSize		= -1		--Use "-1 if there are no clips"
SWEP.Primary.DefaultClip	= -1		--Number of shots in next clip
SWEP.Primary.Automatic   	= true		--Pistol fire (false) or SMG fire (true)
SWEP.Primary.Ammo         	= "none"	--Ammo Type
 

util.PrecacheSound("player/skick/madness.mp3")
util.PrecacheSound("player/skick/foot_kickwall.wav")
util.PrecacheSound("player/skick/foot_kickbody.wav")
util.PrecacheSound("player/skick/sparta.mp3")
util.PrecacheSound("player/skick/kick1.wav")
util.PrecacheSound("player/skick/kick2.wav")
util.PrecacheSound("player/skick/kick3.wav")
util.PrecacheSound("player/skick/kick4.wav")
util.PrecacheSound("player/skick/kick5.wav")
util.PrecacheSound("player/skick/kick6.wav")

function SWEP:Initialize()

	if( CLIENT ) then
		self:AddHUDHelp("MOUSE1 : Kick Like a Spartan", "MOUSE2 : Play Madness Sound", false)
	end
	if( SERVER ) then
			self:SetWeaponHoldType("normal");
			self.fingerprints = {} -- RMH: per-weapon table (tttbase Initialize is not called)
	end
	self.Hit = { 
	Sound( "player/skick/foot_kickwall.wav" )};
	self.FleshHit = {
  	Sound( "player/skick/kick1.wav" ),
	Sound( "player/skick/kick2.wav" ),
	Sound( "player/skick/kick3.wav" ),
  	Sound( "player/skick/kick4.wav" ),
	Sound( "player/skick/kick5.wav" ),
	Sound( "player/skick/kick6.wav" ) } ;

end

function SWEP:Precache()
end

function SWEP:Deploy()
	self.Weapon:SendWeaponAnim( ACT_VM_IDLE );
	return true;
end

-- RMH balance: kicks are instant kills, so they are limited (rmh_spartankick_uses, 0 = unlimited as originally)
local usesCvar = CreateConVar("rmh_spartankick_uses", "3", {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY},
	"Kicks per Spartan Kick (0 = unlimited)", 0, 100)

function SWEP:SetupDataTables()
	local base = weapons.GetStored("weapon_tttbase")
	if base and base.SetupDataTables then base.SetupDataTables(self) end -- ironsights vars
	self:NetworkVar("Int", 0, "RMHKicksUsed")
end

function SWEP:RMHKicksLeft()
	local max = usesCvar:GetInt()
	if max <= 0 then return math.huge end
	return max - self:GetRMHKicksUsed()
end

function SWEP:PrimaryAttack()

	 if( CurTime() < self.NextStrike ) then return; end
	 if self:RMHKicksLeft() <= 0 then return end -- RMH
	 if SERVER then self:SetRMHKicksUsed(self:GetRMHKicksUsed() + 1) end -- RMH
	 self.Weapon:EmitSound("player/skick/sparta.mp3")
	 self.NextStrike = ( CurTime() + 3.5 );
	 -- RMH: timers were global ("timer1".."timer6": every kicker cancelled the others) and indexed the
	 -- weapon/owner without validity checks. Now per weapon, created once (not on client re-prediction)
	 -- and skipped when the weapon or its owner is gone/dead.
	 if SERVER or IsFirstTimePredicted() then
		local id = self:EntIndex()
		local function ok() return IsValid(self) and IsValid(self.Owner) and self.Owner:Alive() end
		timer.Create("RMH_SpartanKick_anim_" .. id, 1.80, 1, function() if ok() then self.AttackAnim(self) end end)
		timer.Create("RMH_SpartanKick_idle_" .. id, 2.40, 1, function() if ok() then self.Weapon:SendWeaponAnim( ACT_VM_IDLE ) end end)
		timer.Create("RMH_SpartanKick_kick_" .. id, 2.0, 1,  function() if ok() then self.ShootBullets (self) end end)
	 end
	 if IsValid(self.Owner) then self.Owner:SetAnimation( PLAYER_ATTACK1 ); end

end	

-- RMH: cancel pending kicks when the weapon goes away
function SWEP:OnRemove()
	local id = self:EntIndex()
	timer.Remove("RMH_SpartanKick_anim_" .. id)
	timer.Remove("RMH_SpartanKick_idle_" .. id)
	timer.Remove("RMH_SpartanKick_kick_" .. id)
end

function SWEP:ShootBullets()

	self.Weapon:EmitSound("player/skick/foot_swing.wav");
 	local trace = self.Owner:GetEyeTrace();
	if trace.HitPos:Distance(self.Owner:GetShootPos()) <= 130 then
		if( trace.Entity:IsPlayer() or trace.Entity:IsNPC() or trace.Entity:GetClass()=="prop_ragdoll" ) then	
			self.Owner:EmitSound( self.FleshHit[math.random(1,#self.FleshHit)] );
		else
			self.Owner:EmitSound( self.Hit[math.random(1,#self.Hit)] );
		end
				local bullet = {} -- RMH: was a global
				bullet.Num    = 5
				bullet.Src    = self.Owner:GetShootPos()
				bullet.Dir    = self.Owner:GetAimVector()
				bullet.Spread = Vector(0.04, 0.04, 0.04)
				bullet.Tracer = 0
				bullet.Force  = 450
				bullet.Damage = 1000000
			self.Owner:FireBullets(bullet)
	end
	
	local trace = self.Owner:GetEyeTrace();
	if trace.HitPos:Distance(self.Owner:GetShootPos()) <= 130 then
		if trace.Entity:GetClass() == "prop_door_rotating" and (SERVER) then
			trace.Entity:Fire("open", "", 0.001)
			trace.Entity:Fire("unlock", "", 0.001)

			local pos = trace.Entity:GetPos()
			local ang = trace.Entity:GetAngles()
			local model = trace.Entity:GetModel()
			local skin = trace.Entity:GetSkin()

			local smoke = EffectData()
				smoke:SetOrigin(pos)
				util.Effect("effect_smokedoor", smoke)

			local door = trace.Entity
			door:SetNotSolid(true)
			door:SetNoDraw(true)

			-- RMH: validity guards (map cleanup / round restart)
			local function ResetDoor(door, fakedoor)
				if IsValid(door) then
					door:SetNotSolid(false)
					door:SetNoDraw(false)
				end
				if IsValid(fakedoor) then fakedoor:Remove() end
			end

			local norm = (pos - self.Owner:GetPos())
			norm:Normalize()
			local push = 1000 * norm
			local ent = ents.Create("prop_physics")

			ent:SetPos(pos)
			ent:SetAngles(Angle(10, 50, 0))
			ent:SetModel(model)

			if(skin) then
				ent:SetSkin(skin)
			end

			ent:Spawn()

			-- RMH: per-door timer names (a second kicked door used to leave the first one invisible forever)
			timer.Simple(.01, function() if IsValid(ent) and IsValid(ent:GetPhysicsObject()) then ent:GetPhysicsObject():SetVelocity(push) end end)
			timer.Create("RMH_SpartanKick_door_" .. door:EntIndex(), 25, 1, function() ResetDoor( door, ent ) end )
	end

end

end

function SWEP:SecondaryAttack()

if( CurTime() < self.NextStrike ) then return; end
	self.Weapon:EmitSound("player/skick/madness.mp3")
	self.NextStrike = ( CurTime() + 2.9 );
end

function SWEP:AttackAnim()
	self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
end 
