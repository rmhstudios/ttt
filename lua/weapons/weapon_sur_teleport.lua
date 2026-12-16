AddCSLuaFile()

SWEP.HoldType = "normal"

if CLIENT then
	SWEP.PrintName = "tele_name"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 10
	SWEP.DrawCrosshair = false
	SWEP.CSMuzzleFlashes = false
	SWEP.EquipMenuData = {type = "item_weapon", desc = "tele_desc"}
	SWEP.Icon = "vgui/ttt/icon_tport"
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.ViewModel = "models/weapons/v_crowbar.mdl"
SWEP.WorldModel = "models/weapons/w_slam.mdl"

SWEP.Primary.ClipSize = 16
SWEP.Primary.DefaultClip = 16
SWEP.Primary.ClipMax = 16
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "GaussEnergy"
SWEP.Primary.Delay = 0.5

SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 1.0

SWEP.Kind = WEAPON_EQUIP2
SWEP.CanBuy = {ROLE_SURVIVALIST}
SWEP.WeaponID = AMMO_TELEPORT
SWEP.AllowDrop = true
SWEP.NoSights = true

local delay_beamup = 1
local delay_beamdown = 1

local ttt_telefrags = CreateConVar("ttt_teleport_telefrags", "0")

function SWEP:SetTeleportMark(pos, ang)
	self.teleport = {pos = pos, ang = ang}
end

function SWEP:GetTeleportMark() return self.teleport end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

	if self:Clip1() <= 0 then
		self:DryFire(self.SetNextSecondaryFire)
		return
	end

	-- don't allow starting a teleport during post-round, it'd land after the restart
	if GetRoundState() == ROUND_POST then return end

	if SERVER then
		self:TeleportRecall()
	elseif IsFirstTimePredicted() then -- RMH: predicted code; played again on every re-prediction
		surface.PlaySound("buttons/combine_button7.wav")
	end
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)

	if SERVER then
		self:TeleportStore()
	elseif IsFirstTimePredicted() then -- RMH
		surface.PlaySound("ui/buttonrollover.wav")
	end
end

local zap = Sound("ambient/levels/labs/electric_explosion4.wav")
local unzap = Sound("ambient/levels/labs/electric_explosion2.wav")

local function Telefrag(victim, attacker, weapon)
	if not IsValid(victim) then return end

	local dmginfo = DamageInfo()
	dmginfo:SetDamage(5000)
	dmginfo:SetDamageType(DMG_SONIC)
	dmginfo:SetAttacker(attacker)
	dmginfo:SetInflictor(weapon)
	dmginfo:SetDamageForce(Vector(0, 0, 10))
	dmginfo:SetDamagePosition(attacker:GetPos())

	victim:TakeDamageInfo(dmginfo)
end

local function ShouldCollide(ent)
	local g = ent:GetCollisionGroup()
	return g ~= COLLISION_GROUP_WEAPON and g ~= COLLISION_GROUP_DEBRIS
		and g ~= COLLISION_GROUP_DEBRIS_TRIGGER and g ~= COLLISION_GROUP_INTERACTIVE_DEBRIS
end

local function TeleportPlayer(ply, teleport)
	local oldpos = ply:GetPos()
	local pos, ang = teleport.pos, teleport.ang

	util.PaintDown(pos + Vector(0, 0, 25), "GlassBreak", ply)

	ply:SetPos(pos)
	ply:SetEyeAngles(ang)

	timer.Simple(delay_beamdown, function()
		if IsValid(ply) then ply:Freeze(false) end
	end)

	sound.Play(zap, oldpos, 65, 100)
	sound.Play(unzap, pos, 55, 100)

	util.PaintDown(oldpos + Vector(0, 0, 25), "GlassBreak", ply)
end

-- true+nil = blocked by world/prop, false+list = blocked by these players
local function CanTeleportToPos(ply, pos)
	local tr = nil
	local tres = {start = pos, endpos = pos, mask = MASK_PLAYERSOLID, filter = player.GetAll()}
	local collide = false

	repeat
		tr = util.TraceEntity(tres, ply)

		if tr.HitWorld then
			collide = true
		elseif IsValid(tr.Entity) then
			if ShouldCollide(tr.Entity) then
				collide = true
			else
				table.insert(tres.filter, tr.Entity)
			end
		end
	until (not tr.Hit) or collide

	if collide then
		return true, nil
	end

	local blockers = ents.FindInBox(pos + Vector(-16, -16, 0), pos + Vector(16, 16, 64))
	local blocking_plys = {}

	for _, block in pairs(blockers) do
		if IsValid(block) and block:IsPlayer() and block ~= ply and block:IsTerror() and block:Alive() then
			table.insert(blocking_plys, block)
		end
	end

	return false, blocking_plys
end

local function DoTeleport(ply, teleport, weapon)
	if IsValid(ply) and ply:IsTerror() and teleport then
		local fail = false
		local block_world, block_plys = CanTeleportToPos(ply, teleport.pos)

		if block_world then
			fail = true
		elseif block_plys and #block_plys > 0 then
			if ttt_telefrags:GetBool() then
				for _, p in pairs(block_plys) do
					Telefrag(p, ply, weapon)
				end
			else
				fail = true
			end
		end

		if not fail then
			TeleportPlayer(ply, teleport)
		else
			ply:Freeze(false)
			LANG.Msg(ply, "tele_failed")
		end
	elseif IsValid(ply) then
		ply:Freeze(false)
		LANG.Msg(ply, "tele_failed")
	end
end

local function StartTeleport(ply, teleport, weapon)
	if not IsValid(ply) or not ply:IsTerror() or not teleport then return end

	teleport.ang = ply:EyeAngles()
	timer.Simple(delay_beamup, function() DoTeleport(ply, teleport, weapon) end)

	local ang = ply:GetAngles()

	local edata_up = EffectData()
	edata_up:SetOrigin(ply:GetPos())
	edata_up:SetAngles(Angle(0, ang.y, ang.r))
	edata_up:SetEntity(ply)
	edata_up:SetMagnitude(delay_beamup)
	edata_up:SetRadius(delay_beamdown)
	util.Effect("teleport_beamup", edata_up)

	local edata_dn = EffectData()
	edata_dn:SetOrigin(teleport.pos)
	edata_dn:SetAngles(Angle(0, ang.y, ang.r))
	edata_dn:SetEntity(ply)
	edata_dn:SetMagnitude(delay_beamup)
	edata_dn:SetRadius(delay_beamdown)
	util.Effect("teleport_beamdown", edata_dn)
end

function SWEP:TeleportRecall()
	local ply = self.Owner
	if not (IsValid(ply) and ply:IsTerror()) then return end

	local mark = self:GetTeleportMark()
	if not mark then
		LANG.Msg(ply, "tele_no_mark")
		return
	end

	local g = ply:GetGroundEntity()
	if g ~= game.GetWorld() and not IsValid(g) then
		LANG.Msg(ply, "tele_no_ground")
		return
	end

	if ply:Crouching() then
		LANG.Msg(ply, "tele_no_crouch")
		return
	end

	ply:Freeze(true)
	self:TakePrimaryAmmo(1)

	timer.Simple(0.2, function() StartTeleport(ply, mark, self) end)
end

local function CanStoreTeleportPos(ply, pos)
	local g = ply:GetGroundEntity()
	if g ~= game.GetWorld() or (IsValid(g) and g:GetMoveType() ~= MOVETYPE_NONE) then
		return false, "tele_no_mark_ground"
	elseif ply:Crouching() then
		return false, "tele_no_mark_crouch"
	end

	return true, nil
end

function SWEP:TeleportStore()
	local ply = self.Owner
	if not (IsValid(ply) and ply:IsTerror()) then return end

	local allow, msg = CanStoreTeleportPos(ply, self:GetPos())
	if not allow then
		LANG.Msg(ply, msg)
		return
	end

	self:SetTeleportMark(ply:GetPos(), ply:EyeAngles())
	LANG.Msg(ply, "tele_marked")
end

function SWEP:Reload()
	return false
end

if CLIENT then
	function SWEP:Initialize()
		self:AddHUDHelp("tele_help_pri", "tele_help_sec", true)
		return self.BaseClass.Initialize(self)
	end
end

function SWEP:Deploy()
	if SERVER and IsValid(self.Owner) then
		self.Owner:DrawViewModel(false)
	end
	return true
end

function SWEP:ShootEffects() end
