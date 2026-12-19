-- RMH TTT - Impostor Knife. Trace/effects logic adapted from Town of Terror's weapon_sk_knife (itself based on
-- vanilla TTT's knife). When the kill is ready (cooldown NWFloat RMH_ImpKnifeCD) a stab from behind or on a
-- wounded target kills instantly and silently; otherwise it is a weak knife. Tuned by ttt_impostor_knife_* convars.
AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

SWEP.HoldType = "knife"

if CLIENT then
	SWEP.PrintName = "Impostor Knife"
	SWEP.Slot = 6
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.DrawCrosshair = false
	SWEP.Icon = "vgui/ttt/icon_knife"
	SWEP.IconLetter = "j"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "Silent knife. When ready, kills instantly from behind or on wounded targets."
	}
end

SWEP.Base = "weapon_tttbase"
SWEP.Kind = RMHTTT.UniqueKind("weapon_rmh_t_impknife") -- RMH: never collides with the DNA scanner or bought gear
SWEP.CanBuy = nil
SWEP.InLoadoutFor = nil
SWEP.WeaponID = AMMO_CROWBAR
SWEP.IsSilent = true
SWEP.AllowDrop = false
SWEP.NoSights = true
SWEP.DeploySpeed = 2

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.WorldModel = "models/weapons/w_knife_t.mdl"

SWEP.Primary.Damage = 20
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Delay = 0.8
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

local KMINS, KMAXS = Vector(-10, -10, -10), Vector(10, 10, 10)

-- RMH perf: cache ConVar objects (CV runs from DrawHUD every frame while aiming at a player); nil is not cached
local cvCache = {}
local function CV(key, def)
	local cv = cvCache[key]
	if not cv then
		cv = GetConVar("ttt_impostor_" .. key)
		cvCache[key] = cv
	end
	return cv and cv:GetFloat() or def
end

-- target is facing away from the attacker
local function IsBehind(attacker, target)
	local fwd = target:EyeAngles():Forward()
	fwd.z = 0
	local to_att = attacker:GetPos() - target:GetPos()
	to_att.z = 0
	if fwd:LengthSqr() < 0.001 or to_att:LengthSqr() < 0.001 then return false end
	fwd:Normalize()
	to_att:Normalize()
	return fwd:Dot(to_att) < -0.3
end

function SWEP:KillReady()
	local owner = self:GetOwner()
	return IsValid(owner) and owner:GetNWFloat("RMH_ImpKnifeCD", 0) <= CurTime()
end

function SWEP:IsInstantKill(target)
	if not self:KillReady() then return false end
	if CV("knife_always", 0) ~= 0 then return true end
	if CV("knife_backstab", 1) ~= 0 and IsBehind(self:GetOwner(), target) then return true end
	local low = CV("knife_lowhp", 40)
	return low > 0 and target:Health() <= low
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	owner:LagCompensation(true)

	local spos = owner:GetShootPos()
	local sdest = spos + owner:GetAimVector() * 70

	local tr = util.TraceHull({start = spos, endpos = sdest, filter = owner, mask = MASK_SHOT_HULL, mins = KMINS, maxs = KMAXS})
	if not IsValid(tr.Entity) then
		tr = util.TraceLine({start = spos, endpos = sdest, filter = owner, mask = MASK_SHOT_HULL})
	end

	local hit = tr.Entity
	if IsValid(hit) then
		-- RMH: c_knife_t has no ACT_VM_HITCENTER (CS:S v_knife_t name). Its slash (ACT_VM_PRIMARYATTACK, 0.8 s) matches this
		-- knife's 0.8 s swing rate; the 1.3-1.5 s stab/stab-miss animations were restarted mid-way by every swing.
		self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
		if (hit:IsPlayer() or hit:GetClass() == "prop_ragdoll") and IsFirstTimePredicted() then
			local edata = EffectData()
			edata:SetStart(spos)
			edata:SetOrigin(tr.HitPos)
			edata:SetNormal(tr.Normal)
			edata:SetEntity(hit)
			util.Effect("BloodImpact", edata)
		end
	else
		self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	end
	owner:SetAnimation(PLAYER_ATTACK1)

	if SERVER and IsValid(hit) and hit:IsPlayer() and hit:Alive() then
		local dmg = DamageInfo()
		dmg:SetAttacker(owner)
		dmg:SetInflictor(self)
		dmg:SetDamagePosition(tr.HitPos)
		dmg:SetDamageType(DMG_SLASH)

		if self:IsInstantKill(hit) then
			-- RMH: cooldown is server authoritative, the client only reads it for the HUD
			owner:SetNWFloat("RMH_ImpKnifeCD", CurTime() + CV("knife_cooldown", 30))
			dmg:SetDamage(math.max(2000, hit:Health() * 4))
			dmg:SetDamageForce(owner:GetAimVector() * 1500)
			hit:TakeDamageInfo(dmg)
		else
			local d = CV("knife_damage", 20)
			if d > 0 then
				dmg:SetDamage(d)
				dmg:SetDamageForce(owner:GetAimVector() * 5)
				hit:DispatchTraceAttack(dmg, spos + owner:GetAimVector() * 3, sdest)
			end
		end
	end

	if IsValid(owner) then owner:LagCompensation(false) end
end

function SWEP:SecondaryAttack() end

function SWEP:OnDrop()
	self:Remove()
end

if CLIENT then
	local hint = {text = "", color = Color(235, 60, 45)}

	function SWEP:DrawHUD()
		local lp = LocalPlayer()
		local tr = lp:GetEyeTrace()
		local ent = tr.Entity
		if TOT_DrawRoleFX and IsValid(ent) and ent:IsPlayer() and tr.HitPos:DistToSqr(lp:GetShootPos()) < 80 * 80 then
			if self:IsInstantKill(ent) then
				hint.text = "INSTANT KILL"
			elseif self:KillReady() then
				hint.text = "Get behind them for an instant kill"
			else
				hint.text = string.format("Kill ready in %d s", math.ceil(lp:GetNWFloat("RMH_ImpKnifeCD", 0) - CurTime()))
			end
			TOT_DrawRoleFX("rmh_hint", hint)
		end
		return self.BaseClass.DrawHUD(self)
	end
end
