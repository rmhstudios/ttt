AddCSLuaFile()

SWEP.HoldType = "knife"

if CLIENT then
	SWEP.PrintName = "knife_name"
	SWEP.Slot = 0
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.DrawCrosshair = false
	SWEP.EquipMenuData = {type = "item_weapon", desc = "knife_desc"}
	SWEP.Icon = "vgui/ttt/icon_knife"
	SWEP.IconLetter = "j"
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.WorldModel = "models/weapons/w_knife_t.mdl"

SWEP.Primary.Damage = 65
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Delay = 0.8
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 12

SWEP.Kind = WEAPON_MELEE
SWEP.WeaponID = AMMO_CROWBAR
SWEP.IsSilent = true
SWEP.AllowDelete = true -- never removed for weapon reduction
SWEP.AllowDrop = false

SWEP.DeploySpeed = 2 -- pull out faster than standard guns

function SWEP:PrimaryAttack()
	self.Weapon:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if not IsValid(self:GetOwner()) then return end

	self:GetOwner():LagCompensation(true)

	local spos = self:GetOwner():GetShootPos()
	local sdest = spos + (self:GetOwner():GetAimVector() * 70)

	local kmins = Vector(1, 1, 1) * -10
	local kmaxs = Vector(1, 1, 1) * 10

	local tr = util.TraceHull({start = spos, endpos = sdest, filter = self:GetOwner(), mask = MASK_SHOT_HULL, mins = kmins, maxs = kmaxs})

	-- hull might hit environment stuff that a plain line trace does not hit
	if not IsValid(tr.Entity) then
		tr = util.TraceLine({start = spos, endpos = sdest, filter = self:GetOwner(), mask = MASK_SHOT_HULL})
	end

	local hitEnt = tr.Entity

	if IsValid(hitEnt) then
		-- RMH: c_knife_t has no ACT_VM_HITCENTER (CS:S v_knife_t name). Its slash (ACT_VM_PRIMARYATTACK, 0.8 s) matches this
		-- knife's 0.8 s swing rate; the 1.3-1.5 s stab/stab-miss animations were restarted mid-way by every swing.
		-- (the old HITCENTER played nothing, hence the MISSCENTER override that was here for player hits)
		self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

		local edata = EffectData()
		edata:SetStart(spos)
		edata:SetOrigin(tr.HitPos)
		edata:SetNormal(tr.Normal)
		edata:SetEntity(hitEnt)

		if hitEnt:IsPlayer() or hitEnt:GetClass() == "prop_ragdoll" then
			util.Effect("BloodImpact", edata)
		end
	else
		self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	end

	if SERVER then
		self:GetOwner():SetAnimation(PLAYER_ATTACK1)
	end

	if SERVER and tr.Hit and tr.HitNonWorld and IsValid(hitEnt) then
		if hitEnt:IsPlayer() then
			-- near-death gets an outright kill to dodge rounding-error non-kills from other damage scaling
			if hitEnt:Health() < (self.Primary.Damage + 10) then
				self:StabKill(tr, spos, sdest)
			else
				local dmg = DamageInfo()
				dmg:SetDamage(self.Primary.Damage)
				dmg:SetAttacker(self:GetOwner())
				dmg:SetInflictor(self.Weapon or self)
				dmg:SetDamageForce(self:GetOwner():GetAimVector() * 5)
				dmg:SetDamagePosition(self:GetOwner():GetPos())
				dmg:SetDamageType(DMG_SLASH)

				hitEnt:DispatchTraceAttack(dmg, spos + (self:GetOwner():GetAimVector() * 3), sdest)
			end
		end
	end

	if IsValid(self:GetOwner()) then
		self:GetOwner():LagCompensation(false)
	end
end

function SWEP:StabKill(tr, spos, sdest)
	local target = tr.Entity

	local dmg = DamageInfo()
	dmg:SetDamage(2000)
	dmg:SetAttacker(self:GetOwner())
	dmg:SetInflictor(self.Weapon or self)
	dmg:SetDamageForce(self:GetOwner():GetAimVector())
	dmg:SetDamagePosition(self:GetOwner():GetPos())
	dmg:SetDamageType(DMG_SLASH)

	-- hull trace's hitpos is unreliable, so re-trace along the swing for a nicer stuck-knife position
	local retr = util.TraceLine({start = spos, endpos = sdest, filter = self:GetOwner(), mask = MASK_SHOT_HULL})

	if retr.Entity ~= target then
		local center = target:LocalToWorld(target:OBBCenter())
		retr = util.TraceLine({start = spos, endpos = center, filter = self:GetOwner(), mask = MASK_SHOT_HULL})
	end

	local bone = retr.PhysicsBone
	local pos = retr.HitPos
	local norm = tr.Normal
	local ang = Angle(-28, 0, 0) + norm:Angle()
	ang:RotateAroundAxis(ang:Right(), -90)
	pos = pos - (ang:Forward() * 7)

	local ignore = self:GetOwner()

	target.effect_fn = function(rag)
		-- we might find a better location once the ragdoll exists
		local rtr = util.TraceLine({start = pos, endpos = pos + norm * 40, filter = ignore, mask = MASK_SHOT_HULL})

		if IsValid(rtr.Entity) and rtr.Entity == rag then
			bone = rtr.PhysicsBone
			pos = rtr.HitPos
			ang = Angle(-28, 0, 0) + rtr.Normal:Angle()
			ang:RotateAroundAxis(ang:Right(), -90)
			pos = pos - (ang:Forward() * 10)
		end

		local knife = ents.Create("prop_physics")
		knife:SetModel("models/weapons/w_knife_t.mdl")
		knife:SetPos(pos)
		knife:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
		knife:SetAngles(ang)
		knife.CanPickup = false

		knife:Spawn()

		local phys = knife:GetPhysicsObject()
		if IsValid(phys) then
			phys:EnableCollisions(false)
		end

		constraint.Weld(rag, knife, bone, 0, 0, true)

		-- need to close over knife to keep a valid reference to it
		rag:CallOnRemove("ttt_knife_cleanup", function() SafeRemoveEntity(knife) end)
	end

	-- spos/sdest appear to be used purely for effects/forces
	target:DispatchTraceAttack(dmg, spos + (self:GetOwner():GetAimVector() * 3), sdest)
end

-- overridden since the base class's CanSecondaryAttack treats Clip2()==-1 (unlimited) as empty and blocks every throw after the first
function SWEP:CanSecondaryAttack()
	return true
end

function SWEP:SecondaryAttack()
	self.Weapon:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
	if not IsFirstTimePredicted() then return end
	if self.Owner:KeyDown(IN_SPEED) then return end
	self:SetNextPrimaryFire(CurTime() + 1)
	if CLIENT then return end

	local smoke = ents.Create("tot_smokenade")
	smoke:SetPos(self.Owner:GetShootPos() + self.Owner:GetAimVector() * 20)
	smoke:Spawn()
	smoke:Activate()
	smoke:SetThrower(self.Owner)
	smoke:GetPhysicsObject():SetVelocity(self.Owner:GetVelocity() + self.Owner:GetAimVector() * 300)
	sound.Play("ambient/fire/ignite.wav", self:GetPos(), 65, math.random(90, 110)) -- RMH: "snd_jack_hmcd_match.wav" isn't shipped
	sound.Play("weapons/slam/throw.wav", self:GetPos(), 65, math.random(90, 110))
end

function SWEP:OnDrop()
	self:Remove()
end
