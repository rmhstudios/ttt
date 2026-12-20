-- RMH TTT - Grappling Hook (traitor and detective shops, 1 credit, one per round).
--   Click and hold MOUSE1: fire the hook and reel yourself in; at the anchor you hang there until you let go.
--   Click and hold MOUSE2: fire the hook and swing on a rope of fixed length.
--   Let go of the button to drop off. One shot per click (a miss doesn't keep firing while the button is held).
--
-- Inspired by Nesjob's "[TTT] Grapple Hook" (Workshop 837635377); written anew for RMH TTT (its source isn't
-- published). What it does differently:
--   * Smooth: the pull runs in the predicted Move hook on both the client and the server, from networked hook
--     state, so the movement is predicted like walking. Server-only velocity pushes are what make most grapple
--     addons stutter and rubber-band.
--   * Slot 7 (WEAPON_EQUIP1). The original was a WEAPON_HEAVY in slot 3, so it couldn't be bought while carrying
--     a rifle, shotgun or SMG.
--   * Both shops list it (the original said traitor or detective, depending on the other addons installed).
--   * The rope snaps when something solid gets between you and the hook, or when the thing it hooked is removed,
--     instead of pulling you through walls. Players and NPCs can't be hooked; the sky can't either.
--   * No fall damage while you hang on the rope, and for a quarter of a second after letting go near the ground.
--     A long drop after letting go still hurts.
--   * A crosshair marker shows whether what you aim at is in range and can be hooked.
--
-- Convars: rmh_grapple_range (1500), rmh_grapple_speed (800 reel speed), rmh_grapple_cooldown (0.5 s)

AddCSLuaFile()

local R = RMHTTT
local CVar = (R and R.CVar) or function(n, d, h, mn, mx)
	return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}, h, mn, mx)
end
local cv_range = CVar("rmh_grapple_range", 1500, "How far the Grappling Hook reaches", 300, 4000)
local cv_speed = CVar("rmh_grapple_speed", 800, "How fast the Grappling Hook reels you in", 200, 2000)
local cv_cooldown = CVar("rmh_grapple_cooldown", 0.5, "Seconds after letting go before the Grappling Hook can fire again", 0, 5)

local CLASS = "weapon_ttt_grapplehook"
local MODE_REEL, MODE_SWING = 1, 2
local ACCEL = 3000      -- units/s^2 towards the anchor while reeling
local MAX_SPEED = 1400  -- overall speed cap while on the rope
local ARRIVE = 70       -- distance at which reeling stops and you hang

local SND_FIRE = "weapons/crossbow/fire1.wav"
local SND_HIT = "weapons/crossbow/hit1.wav"
local SND_FAIL = "weapons/pistol/pistol_empty.wav"
local SND_RELEASE = "weapons/crossbow/bolt_skewer1.wav"
for _, s in ipairs({SND_FIRE, SND_HIT, SND_FAIL, SND_RELEASE}) do util.PrecacheSound(s) end

local BaseClass = baseclass.Get("weapon_tttbase")

SWEP.Base = "weapon_tttbase"
SWEP.PrintName = "Grappling Hook"
SWEP.Author = "RMH Studios"
SWEP.Instructions = "Hold Mouse1: reel in\nHold Mouse2: swing"
SWEP.Category = "RMH Studios"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true

SWEP.HoldType = "crossbow"
SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54
SWEP.ViewModel = Model("models/weapons/c_crossbow.mdl")
SWEP.WorldModel = Model("models/weapons/w_crossbow.mdl")

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false -- one shot per click; holding the button only keeps you on the rope
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.2

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Kind = WEAPON_EQUIP1
SWEP.CanBuy = {ROLE_TRAITOR, ROLE_DETECTIVE}
SWEP.LimitedStock = true
SWEP.AllowDrop = true
SWEP.IsSilent = true
SWEP.NoSights = true
SWEP.AutoSpawnable = false

if CLIENT then
	SWEP.Slot = 6
	SWEP.DrawAmmo = false
	SWEP.DrawCrosshair = true
	SWEP.Icon = "vgui/ttt/icon_rmh_grapplehook.png"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "Hook onto walls, ceilings and props.\n\nHold left click: reel yourself in, then hang\nthere until you let go.\n"
			.. "Hold right click: swing on the rope.\n\nThe rope snaps if something gets in the way.\nNo fall damage while you hang on it."
	}
end

function SWEP:SetupDataTables()
	-- weapon_tttbase's own vars first (ironsights): TTT's movement code, RMH Sprint and the base's Deploy call
	-- GetIronsights() on the active weapon, which errors every tick without them
	BaseClass.SetupDataTables(self)
	self:NetworkVar("Bool", 0, "Hooked")
	self:NetworkVar("Bool", 1, "OnEnt")      -- hooked onto an entity (the anchor moves with it)
	self:NetworkVar("Int", 0, "Mode")
	self:NetworkVar("Float", 0, "RopeLen")
	self:NetworkVar("Vector", 0, "HookPos")  -- world position, or local to HookEnt when OnEnt
	self:NetworkVar("Entity", 0, "HookEnt")
end

function SWEP:Initialize()
	self:SetHooked(false)
	if CLIENT then
		self:AddHUDHelp("Hold MOUSE1: reel yourself in", "Hold MOUSE2: swing on the rope", false)
	end
	return BaseClass.Initialize(self)
end

-- where the hook is, or nil when it isn't hooked (or its entity is gone)
function SWEP:Anchor()
	if not self:GetHooked() then return nil end
	if self:GetOnEnt() then
		local ent = self:GetHookEnt()
		if not IsValid(ent) then return nil end
		return ent:LocalToWorld(self:GetHookPos())
	end
	return self:GetHookPos()
end

local function Hookable(tr)
	if not tr.Hit or tr.HitSky then return false end
	local ent = tr.Entity
	if IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) then return false end
	return true
end

function SWEP:AimTrace()
	local owner = self:GetOwner()
	local start = owner:GetShootPos()
	return util.TraceLine({
		start = start,
		endpos = start + owner:GetAimVector() * cv_range:GetFloat(),
		filter = owner,
		mask = MASK_SOLID,
	})
end

-- (not named Fire: that is the engine's Entity:Fire, the map input system)
function SWEP:FireHook(mode)
	if self:GetHooked() then return end
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	self:SetNextPrimaryFire(CurTime() + 0.3)
	self:SetNextSecondaryFire(CurTime() + 0.3)

	local tr = self:AimTrace()
	if not Hookable(tr) then
		if IsFirstTimePredicted() then self:EmitSound(SND_FAIL, 60, 100) end
		return
	end

	local ent = tr.Entity
	local on_ent = IsValid(ent) and not ent:IsWorld()
	self:SetOnEnt(on_ent)
	self:SetHookEnt(on_ent and ent or NULL)
	self:SetHookPos(on_ent and ent:WorldToLocal(tr.HitPos) or tr.HitPos)
	self:SetRopeLen(math.max(ARRIVE, (owner:GetPos() + Vector(0, 0, 36)):Distance(tr.HitPos)))
	self:SetMode(mode)
	self:SetHooked(true)
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	owner:SetAnimation(PLAYER_ATTACK1)
	if IsFirstTimePredicted() then self:EmitSound(SND_FIRE, 65, 120) end
	if SERVER then sound.Play(SND_HIT, tr.HitPos, 65, 100, 0.8) end
end

function SWEP:Release(no_sound)
	if not self:GetHooked() then return end
	self:SetHooked(false)
	self:SetOnEnt(false)
	self:SetHookEnt(NULL)
	local cd = CurTime() + cv_cooldown:GetFloat()
	self:SetNextPrimaryFire(cd)
	self:SetNextSecondaryFire(cd)
	local owner = self:GetOwner()
	if IsValid(owner) then owner.rmh_grapple_safe = CurTime() + 0.25 end
	if not no_sound and IsFirstTimePredicted() then self:EmitSound(SND_RELEASE, 55, 130) end
end

function SWEP:PrimaryAttack() self:FireHook(MODE_REEL) end
function SWEP:SecondaryAttack() self:FireHook(MODE_SWING) end
function SWEP:Reload() end

function SWEP:Think()
	if not self:GetHooked() then return end
	local owner = self:GetOwner()
	if not (IsValid(owner) and owner:Alive()) then self:Release(true) return end

	local key = self:GetMode() == MODE_SWING and IN_ATTACK2 or IN_ATTACK
	if not owner:KeyDown(key) then self:Release() return end

	local anchor = self:Anchor()
	if not anchor then self:Release() return end

	-- snap when something solid (world or a closed door) is between you and the hook, or it got too far away
	local eye = owner:EyePos()
	if eye:DistToSqr(anchor) > (cv_range:GetFloat() * 1.3) ^ 2 then self:Release() return end
	local tr = util.TraceLine({start = eye, endpos = anchor, mask = MASK_SOLID_BRUSHONLY})
	if tr.Hit and tr.HitPos:DistToSqr(anchor) > 40 * 40 then self:Release() return end
end

function SWEP:Holster()
	self:Release(true)
	return true
end

function SWEP:OnDrop() self:Release(true) end
function SWEP:OwnerChanged() self:Release(true) end
function SWEP:OnRemove() if self.GetHooked and self:GetHooked() then self:Release(true) end end

function SWEP:PreDrop(death_drop)
	self:Release(true)
	return BaseClass.PreDrop and BaseClass.PreDrop(self, death_drop)
end

---------------------------------------------------------------------------
-- movement (predicted: runs on the client for you and on the server for everyone)
---------------------------------------------------------------------------
local cv_gravity = GetConVar("sv_gravity")

local function ActiveGrapple(ply)
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep:GetClass() == CLASS and wep.GetHooked and wep:GetHooked() then return wep end
	return nil
end

hook.Add("Move", "RMH_GrappleHook", function(ply, mv)
	local wep = ActiveGrapple(ply)
	if not wep then return end
	local anchor = wep:Anchor()
	if not anchor then return end

	local pos = mv:GetOrigin() + Vector(0, 0, 36)
	local to = anchor - pos
	local dist = to:Length()
	if dist < 1 then return end
	local dir = to / dist
	local dt = FrameTime()
	local vel = mv:GetVelocity()
	local grav = cv_gravity:GetFloat() * (ply:GetGravity() ~= 0 and ply:GetGravity() or 1)

	if wep:GetMode() == MODE_REEL then
		if dist > ARRIVE then
			local along = vel:Dot(dir)
			local side = (vel - dir * along) * math.max(0, 1 - 5 * dt) -- damp sideways drift
			along = math.Approach(along, cv_speed:GetFloat(), ACCEL * dt)
			vel = dir * along + side
		else
			-- arrived: hang on the hook
			vel = vel * math.max(0, 1 - 12 * dt) + dir * dist * 4
		end
		vel.z = vel.z + grav * dt -- the rope holds you up against gravity
		if ply:OnGround() and dir.z > -0.3 then
			ply:SetGroundEntity(NULL)
			vel.z = math.max(vel.z, 160) -- above the step-up threshold, so the ground lets go of you
		end
	else
		-- swing: a rope of fixed length; slack when you're closer than that
		local len = wep:GetRopeLen()
		if dist > len then
			local radial = vel:Dot(dir)
			if radial < 0 then vel = vel - dir * radial radial = 0 end -- no moving away from the anchor
			-- and a pull that takes up the overshoot within a few ticks (the rope is stiff, not springy)
			local want = math.min((dist - len) * 8, 600)
			if radial < want then vel = vel + dir * (want - radial) end
			if ply:OnGround() and dir.z > 0.2 then
				ply:SetGroundEntity(NULL)
				vel.z = math.max(vel.z, 160)
			end
		end
	end

	if vel:LengthSqr() > MAX_SPEED * MAX_SPEED then vel = vel:GetNormalized() * MAX_SPEED end
	mv:SetVelocity(vel)
end)

-- no fall damage while on the rope (and just after letting go): returning true skips TTT's fall damage
hook.Add("OnPlayerHitGround", "RMH_GrappleHook", function(ply)
	if ActiveGrapple(ply) or (ply.rmh_grapple_safe or 0) > CurTime() then return true end
end)

---------------------------------------------------------------------------
-- drawing: the rope and the hook, for everyone; a range marker on your crosshair
---------------------------------------------------------------------------
if CLIENT then
	local rope = Material("cable/rope")
	local hook_mdl

	local function HookModel()
		if IsValid(hook_mdl) then return hook_mdl end
		hook_mdl = ClientsideModel("models/props_junk/meathook001a.mdl", RENDERGROUP_OPAQUE)
		if IsValid(hook_mdl) then
			hook_mdl:SetNoDraw(true)
			hook_mdl:SetModelScale(0.35, 0)
		end
		return hook_mdl
	end

	local function RopeStart(ply)
		if ply == LocalPlayer() and not ply:ShouldDrawLocalPlayer() then
			local ang = ply:EyeAngles()
			return ply:EyePos() + ang:Forward() * 14 + ang:Right() * 7 - ang:Up() * 7
		end
		local bone = ply:LookupBone("ValveBiped.Bip01_R_Hand")
		if bone then
			local p = ply:GetBonePosition(bone)
			if p then return p end
		end
		return ply:GetPos() + Vector(0, 0, 48)
	end

	hook.Add("PostDrawTranslucentRenderables", "RMH_GrappleHook", function(depth, skybox)
		if depth or skybox then return end
		for _, ply in player.Iterator() do
			if ply:Alive() and not ply:IsDormant() then
				local wep = ActiveGrapple(ply)
				local anchor = wep and wep:Anchor()
				if anchor then
					local start = RopeStart(ply)
					render.SetMaterial(rope)
					-- a slight sag when the rope is slack (swinging closer than its length)
					local len = wep:GetRopeLen()
					local dist = start:Distance(anchor)
					local sag = (wep:GetMode() == MODE_SWING and dist < len) and math.min((len - dist) * 0.5, 120) or 0
					local segs = sag > 1 and 8 or 1
					render.StartBeam(segs + 1)
					for i = 0, segs do
						local t = i / segs
						local p = LerpVector(t, start, anchor)
						p.z = p.z - math.sin(t * math.pi) * sag
						render.AddBeam(p, 1.6, t * dist / 32, color_white)
					end
					render.EndBeam()

					local mdl = HookModel()
					if IsValid(mdl) then
						local ang = (anchor - start):Angle()
						ang:RotateAroundAxis(ang:Right(), 90)
						mdl:SetPos(anchor)
						mdl:SetAngles(ang)
						mdl:SetupBones()
						mdl:DrawModel()
					end
				end
			end
		end
	end)

	local COL_OK, COL_NO = Color(80, 220, 120, 220), Color(230, 80, 70, 160)

	function SWEP:DrawHUD()
		BaseClass.DrawHUD(self)
		if self:GetHooked() then return end
		local owner = self:GetOwner()
		if not IsValid(owner) then return end
		local ok = Hookable(self:AimTrace())
		local x, y = ScrW() / 2, ScrH() / 2
		local col = ok and COL_OK or COL_NO
		surface.DrawCircle(x, y, 14, col.r, col.g, col.b, col.a)
		if not ok then
			surface.SetDrawColor(col.r, col.g, col.b, col.a)
			surface.DrawLine(x - 8, y - 8, x + 8, y + 8)
		end
	end
end
