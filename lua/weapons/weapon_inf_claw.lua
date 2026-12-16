AddCSLuaFile()

DEFINE_BASECLASS("weapon_tot_base")

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminSpawnable = false
SWEP.PrintName = "Claws"
SWEP.Instructions = "Left click to attack. Right click to use your selected ability."

SWEP.HoldType = "fist"
-- RMH: was c_arms_cstrike without UseHands (always the CS:S arms, mirrored by the inherited flip). c_arms
-- is GMod's fists model: no arms of its own, the player's own hands are bone-merged onto it.
SWEP.ViewModel = "models/weapons/c_arms.mdl"
SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54
SWEP.WorldModel = ""

SWEP.Primary.Damage = 65
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 1.4

SWEP.Secondary.ClipSize = 5
SWEP.Secondary.DefaultClip = 5
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 2

SWEP.Slot = 6
SWEP.SlotPos = 6

-- Prime claws never get the reduced friendly-fire damage against other Infected
SWEP.Prime = false

if engine.ActiveGamemode() == "terrortown" then
	SWEP.Kind = WEAPON_EQUIP1
	SWEP.WeaponID = AMMO_KNIFE
	SWEP.AllowDelete = true
	SWEP.AllowDrop = false
end

local SOUND_MISS = Sound("weapons/slam/throw.wav")
local SOUND_HIT = Sound("npc/zombie/claw_strike1.wav") -- RMH: "heavypunch.wav" isn't shipped

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
	self:SetWeaponHoldType(self.HoldType)

	if SERVER then
		self.InfectedAbilities = {}
		local ability_files, _ = file.Find("weapons/infected_abilities/*.lua", "LUA")

		for _, filename in ipairs(ability_files) do
			ABILITY = nil
			local success = pcall(include, "weapons/infected_abilities/" .. filename)

			if success and ABILITY and ABILITY.SecondaryAttack then
				self.InfectedAbilities[string.StripExtension(filename)] = ABILITY.SecondaryAttack
			end
		end

		ABILITY = nil
	end
end

local function OpenableEnt(ent)
	if ent:GetName() == "" then return OPEN_NO end

	local cls = ent:GetClass()
	if cls == "prop_door_rotating" then return OPEN_ROT end
	if cls == "func_door" or cls == "func_door_rotating" then return OPEN_DOOR end
	if cls == "func_button" then return OPEN_BUT end
	if cls == "func_movelinear" then return OPEN_NOTOGGLE end
	return OPEN_NO
end

-- claws can bash doors/buttons open like a crowbar
function SWEP:OpenEnt(hitEnt)
	local unlockCvar = GetConVar("ttt_crowbar_unlocks")
	if not (SERVER and unlockCvar and unlockCvar:GetBool()) then return OPEN_NO end

	local openable = OpenableEnt(hitEnt)

	if openable == OPEN_DOOR or openable == OPEN_ROT then
		hitEnt:Fire("Unlock", nil, 0)
		if openable == OPEN_ROT then
			hitEnt:Fire("OpenAwayFrom", self.Owner, 0)
		end
		hitEnt:Fire("Toggle", nil, 0)
	elseif openable == OPEN_BUT then
		hitEnt:Fire("Unlock", nil, 0)
		hitEnt:Fire("Press", nil, 0)
	elseif openable == OPEN_NOTOGGLE then
		hitEnt:Fire("Open", nil, 0)
	end

	return openable
end

-- non-Prime claws barely scratch other Infected so they can't be used to grief the hive
function SWEP:GetClawDamage(hitEnt)
	local base = GetConVar("ttt_infected_OpInfected"):GetBool() and 999 or self.Primary.Damage

	if not self.Prime and IsValid(hitEnt) and hitEnt:IsPlayer() and hitEnt:GetRole() == ROLE_INFECTED then
		return 20
	end

	return base
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)

	if not IsValid(self.Owner) then return end

	local anim = "fists_right"
	self:RMH_PlaySequence(anim)
	self.Owner:ViewPunch(Angle(4, 4, 0))
	self.Owner:SetAnimation(PLAYER_ATTACK1)

	self.Owner:LagCompensation(true)

	local spos = self.Owner:GetShootPos()
	local sdest = spos + self.Owner:GetAimVector() * 70
	local kmins, kmaxs = Vector(-10, -10, -10), Vector(10, 10, 10)

	local tr = util.TraceHull({start = spos, endpos = sdest, filter = self.Owner, mask = MASK_SHOT_HULL, mins = kmins, maxs = kmaxs})
	local hitEnt = tr.Entity

	if SERVER and tr.Hit and tr.HitNonWorld and IsValid(hitEnt) then
		self.Weapon:EmitSound(SOUND_HIT)

		if hitEnt:IsPlayer() or hitEnt:GetClass() == "prop_ragdoll" then
			local edata = EffectData()
			edata:SetStart(spos)
			edata:SetOrigin(tr.HitPos)
			edata:SetNormal(tr.Normal)
			edata:SetEntity(hitEnt)
			util.Effect("BloodImpact", edata)
		end

		if hitEnt:IsPlayer() then
			local dmg = DamageInfo()
			dmg:SetDamage(self:GetClawDamage(hitEnt))
			dmg:SetAttacker(self.Owner)
			dmg:SetInflictor(self.Weapon)
			dmg:SetDamageForce(self.Owner:GetAimVector() * 5)
			dmg:SetDamagePosition(self.Owner:GetPos())
			dmg:SetDamageType(DMG_SLASH)

			hitEnt:DispatchTraceAttack(dmg, spos + self.Owner:GetAimVector() * 3, sdest)
		end
	else
		self.Weapon:EmitSound(SOUND_MISS)
		-- RMH: removed SendWeaponAnim(ACT_VM_HITCENTER/MISSCENTER): c_arms has no such activities

		if SERVER and IsValid(hitEnt) then
			self:OpenEnt(hitEnt)
		end
	end

	self.Owner:LagCompensation(false)
end

function SWEP:SecondaryAttack()
	if not IsValid(self.Owner) then return end

	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	self:RMH_PlaySequence("fists_right")
	self.Owner:ViewPunch(Angle(4, 4, 0))
	self.Owner:SetAnimation(PLAYER_ATTACK1)

	if not SERVER then return end

	self.Owner:LagCompensation(true)

	local selected_ability = self.Owner:GetNWString("infectedabilitie", "Leap")
	local ability_fn = self.InfectedAbilities and self.InfectedAbilities[selected_ability]

	if ability_fn then
		-- RMH: removed SendWeaponAnim(ACT_VM_PRIMARYATTACK) (not in c_arms; the fists_right swing above plays)
		local success, err = pcall(ability_fn, self)
		if not success then
			ErrorNoHalt("[TOT] Ability Error (" .. selected_ability .. "): " .. tostring(err) .. "\n")
		end
	elseif self.Owner:IsOnGround() then
		-- fallback leap if no ability is selected/loaded
		local vel = self.Owner:GetAimVector() * 650
		vel.z = math.abs(vel.z) + 268
		self.Owner:SetVelocity(vel)
		self.Owner:EmitSound("npc/fast_zombie/fz_scream1.wav", 100, 100)
	end

	self.Owner:LagCompensation(false)
end

-- RMH: c_arms sequences are played by name; its idles have no ACT_VM_IDLE, so nothing returned the arms
-- to idle after a swing/draw (they froze on the last frame). Same idle handling as GMod's weapon_fists.
function SWEP:RMH_PlaySequence(name)
	local owner = self.Owner
	local vm = IsValid(owner) and owner:GetViewModel()
	if not IsValid(vm) then return end
	vm:SendViewModelMatchingSequence(vm:LookupSequence(name))
	self.RMH_NextIdle = CurTime() + vm:SequenceDuration() / math.max(vm:GetPlaybackRate(), 0.01)
end

function SWEP:Think()
	BaseClass.Think(self)

	if self.RMH_NextIdle and CurTime() > self.RMH_NextIdle then
		self:RMH_PlaySequence("fists_idle_0" .. math.random(1, 2))
	end
end

function SWEP:Deploy()
	if not IsValid(self.Owner) then return true end
	self:RMH_PlaySequence("fists_draw")
	return true
end

function SWEP:Holster()
	self.RMH_NextIdle = nil
	return true
end

function SWEP:OnDrop()
	self:Remove()
end
