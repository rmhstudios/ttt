AddCSLuaFile()

SWEP.HoldType = "pistol"

if CLIENT then
	SWEP.PrintName = "flare_name"
	SWEP.Slot = 6
	SWEP.ViewModelFOV = 54
	SWEP.ViewModelFlip = false
	SWEP.EquipMenuData = {type = "item_weapon", desc = "flare_desc"}
	SWEP.Icon = "vgui/ttt/icon_flare"
end

SWEP.Base = "weapon_tot_base"
SWEP.Category = "Town of Terror"
SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Primary.Ammo = "AR2AltFire"
SWEP.Primary.Recoil = 4
SWEP.Primary.Damage = 7
SWEP.Primary.Delay = 1.0
SWEP.Primary.Cone = 0.01
SWEP.Primary.ClipSize = 4
SWEP.Primary.Automatic = false
SWEP.Primary.DefaultClip = 4
SWEP.Primary.ClipMax = 4
SWEP.Primary.Sound = Sound("Weapon_USP.SilencedShot")

SWEP.Kind = WEAPON_EQUIP
SWEP.CanBuy = {ROLE_SURVIVALIST}
SWEP.LimitedStock = true
SWEP.WeaponID = AMMO_FLARE

SWEP.Tracer = "AR2Tracer"
SWEP.UseHands = true
SWEP.ViewModel = Model("models/weapons/c_357.mdl")
SWEP.WorldModel = Model("models/weapons/w_357.mdl")

local function RunIgniteTimer(ent, timer_name)
	if IsValid(ent) and ent:IsOnFire() then
		if ent:WaterLevel() > 0 then
			ent:Extinguish()
		elseif CurTime() > ent.burn_destroy then
			ent:SetNotSolid(true)
			ent:Remove()
		else
			return
		end
	end

	timer.Remove(timer_name)
end

local SendScorches

if CLIENT then
	net.Receive("TTT_FlareScorch", function()
		local ent = net.ReadEntity()
		local num = net.ReadUInt(8)
		for i = 1, num do
			util.PaintDown(net.ReadVector(), "FadingScorch", ent)
		end

		if IsValid(ent) then
			util.PaintDown(ent:LocalToWorld(ent:OBBCenter()), "Scorch", ent)
		end
	end)
else
	SendScorches = function(ent, tbl)
		net.Start("TTT_FlareScorch")
		net.WriteEntity(ent)
		net.WriteUInt(#tbl, 8)
		for _, p in pairs(tbl) do
			net.WriteVector(p)
		end
		net.Broadcast()
	end
end

local function ScorchUnderRagdoll(ent)
	if SERVER then
		local postbl = {}
		for i = 0, ent:GetPhysicsObjectCount() - 1 do
			local subphys = ent:GetPhysicsObjectNum(i)
			if IsValid(subphys) then
				local pos = subphys:GetPos()
				util.PaintDown(pos, "FadingScorch", ent)
				table.insert(postbl, pos)
			end
		end

		SendScorches(ent, postbl)
	end

	local mid = ent:LocalToWorld(ent:OBBCenter())
	mid.z = mid.z + 25
	util.PaintDown(mid, "Scorch", ent)
end

function IgniteTarget(att, path, dmginfo)
	local ent = path.Entity
	if not IsValid(ent) then return end

	if CLIENT and IsFirstTimePredicted() then
		if ent:GetClass() == "prop_ragdoll" then
			ScorchUnderRagdoll(ent)
		end
		return
	end

	if SERVER then
		local dur = ent:IsPlayer() and 5 or 10

		if ent:IsPlayer() and not GAMEMODE:AllowPVP() then return end

		ent:Ignite(dur, 100)
		ent.ignite_info = {att = dmginfo:GetAttacker(), infl = dmginfo:GetInflictor()}

		if ent:IsPlayer() then
			timer.Simple(dur + 0.1, function()
				if IsValid(ent) then ent.ignite_info = nil end
			end)
		elseif ent:GetClass() == "prop_ragdoll" then
			ScorchUnderRagdoll(ent)

			local burn_time = 6
			local tname = Format("ragburn_%d_%d", ent:EntIndex(), math.ceil(CurTime()))
			ent.burn_destroy = CurTime() + burn_time

			timer.Create(tname, 0.1, math.ceil(1 + burn_time / 0.1), function()
				RunIgniteTimer(ent, tname)
			end)
		end
	end
end

function SWEP:ShootFlare()
	local cone = self.Primary.Cone
	self.Owner:FireBullets({
		Num = 1,
		Src = self.Owner:GetShootPos(),
		Dir = self.Owner:GetAimVector(),
		Spread = Vector(cone, cone, 0),
		Tracer = 1,
		Force = 2,
		Damage = self.Primary.Damage,
		TracerName = self.Tracer,
		Callback = IgniteTarget
	})
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if not self:CanPrimaryAttack() then return end

	self:EmitSound(self.Primary.Sound)
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	self:ShootFlare()
	self:TakePrimaryAmmo(1)

	if IsValid(self.Owner) then
		self.Owner:SetAnimation(PLAYER_ATTACK1)
		self.Owner:ViewPunch(Angle(math.Rand(-0.2, -0.1) * self.Primary.Recoil, math.Rand(-0.1, 0.1) * self.Primary.Recoil, 0))
	end

	if (game.SinglePlayer() and SERVER) or CLIENT then
		self:SetNWFloat("LastShootTime", CurTime())
	end
end

function SWEP:SecondaryAttack()
end

function SWEP:Reload()
	self:SetIronsights(false)

	if self:GetNetworkedBool("reloading", true) then return end

	if self:Clip1() < self.Primary.ClipSize and self.Owner:GetAmmoCount(self.Primary.Ammo) > 0 then
		self:SetNetworkedBool("reloading", true)
		self:SetVar("reloadtimer", CurTime() + 0.3)
		self:SendWeaponAnim(ACT_VM_RELOAD)
	end
end
