-- RMH TTT - Arsonist's Fuel Can. Hold MOUSE1 on a nearby player to douse them silently, MOUSE2 to ignite
-- everyone doused. Dousing progress is tracked on the server; the client only draws the progress bar.

AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

DEFINE_BASECLASS("weapon_tttbase")

local B2 = RMHTTT.B2
local NL = "arsonist"

SWEP.HoldType = "slam"

if CLIENT then
	SWEP.PrintName = "Fuel Can"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.DrawCrosshair = false
	SWEP.Icon = "vgui/ttt/icon_rmh_n_arsonist"
	SWEP.EquipMenuData = {type = "item_weapon", desc = "Douse players silently, then ignite them all at once."}
end

B2.SetupRoleSWEP(SWEP)

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_bugbait.mdl"
SWEP.WorldModel = "models/weapons/w_bugbait.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.1
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 1

function SWEP:SetupDataTables()
	BaseClass.SetupDataTables(self)
	self:NetworkVar("Float", 0, "DouseStart")
	self:NetworkVar("Entity", 0, "DouseTarget")
end

function SWEP:Initialize()
	BaseClass.Initialize(self)
	if CLIENT then
		self:AddHUDHelp("Hold MOUSE1 on a player to douse them", "MOUSE2: ignite everyone doused", false)
	end
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
	if SERVER and B2.Arsonist then
		B2.Arsonist.Ignite(self:GetOwner())
	end
end

function SWEP:Reload() end

if SERVER then
	function SWEP:StopDouse()
		if IsValid(self:GetDouseTarget()) then self:SetDouseTarget(NULL) end
	end

	function SWEP:TraceTarget(owner)
		local range = B2.Num(NL, "douse_range", 100)
		owner:LagCompensation(true)
		local tr = util.TraceHull({
			start = owner:GetShootPos(),
			endpos = owner:GetShootPos() + owner:GetAimVector() * range,
			filter = owner, mask = MASK_SHOT_HULL,
			mins = Vector(-4, -4, -4), maxs = Vector(4, 4, 4),
		})
		owner:LagCompensation(false)
		local ent = tr.Entity
		if IsValid(ent) and ent:IsPlayer() and B2.IsAliveTerror(ent) and not B2.Arsonist.IsDoused(owner, ent) then return ent end
		return nil
	end

	function SWEP:Think()
		BaseClass.Think(self)
		local owner = self:GetOwner()
		if not (IsValid(owner) and owner:Alive() and owner:GetActiveWeapon() == self and owner:KeyDown(IN_ATTACK) and B2.RoundActive()) then
			self:StopDouse()
			return
		end
		local now = CurTime()
		if now < (self.next_trace or 0) then return end
		self.next_trace = now + 0.05

		local tgt = self:TraceTarget(owner)
		local cur = self:GetDouseTarget()
		if not IsValid(cur) then cur = nil end
		if tgt ~= cur then
			self:SetDouseTarget(tgt or NULL)
			self:SetDouseStart(now)
			return
		end
		if IsValid(tgt) and now - self:GetDouseStart() >= B2.Num(NL, "douse_time", 2) then
			self:StopDouse()
			B2.Arsonist.Douse(owner, tgt)
		end
	end

	function SWEP:Holster()
		self:StopDouse()
		return true
	end
end

if CLIENT then
	local douse_col = Color(255, 140, 20)

	function SWEP:DrawHUD()
		BaseClass.DrawHUD(self)
		local tgt = self:GetDouseTarget()
		if IsValid(tgt) then
			local total = math.max(0.1, B2.Num(NL, "douse_time", 2))
			local elapsed = CurTime() - self:GetDouseStart()
			B2.DrawHoldProgress(elapsed / total, "Dousing " .. tgt:Nick(), douse_col, math.max(0, total - elapsed))
		end
	end
end
