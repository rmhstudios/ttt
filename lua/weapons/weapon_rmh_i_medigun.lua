-- RMH TTT - Medic's Medigun. Hold MOUSE1 on a player to heal them (pool + recharge), hold MOUSE2 on a body
-- to revive that player. All healing/reviving is decided on the server; the client only draws.

AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

DEFINE_BASECLASS("weapon_tttbase")

local B2 = RMHTTT.B2
local NL = "medic"

SWEP.HoldType = "slam"

if CLIENT then
	SWEP.PrintName = "Medigun"
	SWEP.Slot = 7
	SWEP.ViewModelFlip = false
	SWEP.ViewModelFOV = 54
	SWEP.DrawCrosshair = false
	SWEP.Icon = "vgui/ttt/icon_rmh_i_medic"
	SWEP.EquipMenuData = {type = "item_weapon", desc = "Heals players and revives one body per round."}
end

B2.SetupRoleSWEP(SWEP)

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_medkit.mdl"
SWEP.WorldModel = "models/weapons/w_medkit.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.1
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 0.1

local RECHARGE_DELAY = 2
local TICK = 0.1
local REVIVE_RANGE = 100

function SWEP:SetupDataTables()
	BaseClass.SetupDataTables(self)
	self:NetworkVar("Float", 0, "Pool")
	self:NetworkVar("Float", 1, "PoolTime")
	self:NetworkVar("Float", 2, "ReviveStart")
	self:NetworkVar("Entity", 0, "HealTarget")
	self:NetworkVar("Entity", 1, "ReviveTarget")
	self:NetworkVar("Int", 0, "Revives")
end

function SWEP:Initialize()
	BaseClass.Initialize(self)
	if SERVER then
		self:SetPool(B2.Num(NL, "pool", 150))
		self:SetPoolTime(0)
	end
	if CLIENT then
		self:AddHUDHelp("Hold MOUSE1 on a player to heal them", "Hold MOUSE2 on a body to revive it", false)
	end
end

-- pool recharges RECHARGE_DELAY seconds after the last heal; same formula on both realms
function SWEP:CurrentPool()
	local max = B2.Num(NL, "pool", 150)
	local idle = CurTime() - self:GetPoolTime() - RECHARGE_DELAY
	local p = self:GetPool()
	if idle > 0 then p = p + idle * B2.Num(NL, "recharge", 3) end
	return math.Clamp(p, 0, max)
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
end

function SWEP:Reload() end

if SERVER then
	local function CanHeal(owner, tgt, range)
		if not B2.IsAliveTerror(tgt) or tgt == owner then return false end
		local from = owner:GetShootPos()
		local to = tgt:WorldSpaceCenter()
		if from:DistToSqr(to) > range * range then return false end
		local tr = util.TraceLine({start = from, endpos = to, filter = {owner, tgt}, mask = MASK_SHOT_HULL})
		return not tr.Hit
	end

	function SWEP:AcquireTarget(owner, range)
		local tr = util.TraceHull({
			start = owner:GetShootPos(),
			endpos = owner:GetShootPos() + owner:GetAimVector() * range,
			filter = owner, mask = MASK_SHOT_HULL,
			mins = Vector(-6, -6, -6), maxs = Vector(6, 6, 6),
		})
		local ent = tr.Entity
		if IsValid(ent) and ent:IsPlayer() and CanHeal(owner, ent, range) then return ent end
		return nil
	end

	function SWEP:StopHeal()
		if IsValid(self:GetHealTarget()) then self:SetHealTarget(NULL) end
		self.heal_carry = 0
	end

	function SWEP:StopRevive()
		if IsValid(self:GetReviveTarget()) then self:SetReviveTarget(NULL) end
	end

	function SWEP:ThinkHeal(owner, now)
		local range = B2.Num(NL, "range", 300)
		local tgt = self:GetHealTarget()
		if not (IsValid(tgt) and CanHeal(owner, tgt, range)) then
			tgt = self:AcquireTarget(owner, range)
			self:SetHealTarget(tgt or NULL)
			self.heal_carry = 0
		end
		if not IsValid(tgt) or now < (self.next_heal or 0) then return end
		self.next_heal = now + TICK

		local need = tgt:GetMaxHealth() - tgt:Health()
		if need <= 0 then return end
		local pool = self:CurrentPool()
		if pool < 1 then return end

		local amount = math.min(B2.Num(NL, "heal_rate", 12) * TICK + (self.heal_carry or 0), pool, need)
		local whole = math.floor(amount)
		self.heal_carry = amount - whole
		if whole >= 1 then
			tgt:SetHealth(math.min(tgt:GetMaxHealth(), tgt:Health() + whole))
			if now > (self.next_heal_sound or 0) then
				self.next_heal_sound = now + 1.2
				tgt:EmitSound("items/medshot4.wav", 60, 110, 0.5)
			end
		end
		-- consume the whole amount (incl. carried fraction) so the pool can't be farmed through rounding
		self:SetPool(pool - amount)
		self:SetPoolTime(now)
	end

	function SWEP:CanRevive(owner, rag, notify)
		local function deny(msg)
			if notify and CurTime() > (self.next_deny or 0) then
				self.next_deny = CurTime() + 1.5
				B2.Notify(owner, B2.RoleColor(owner:GetRole()), msg)
			end
			return false
		end
		if not B2.RoundActive() then return false end
		if B2.Medic.RevivesLeft(owner) <= 0 then return deny("You have no revives left.") end
		if rag:IsOnFire() then return deny("The body is burning!") end
		local ply = B2.CorpseOwner(rag)
		if not IsValid(ply) then return deny("This player has left the server.") end
		if ply:Alive() then return deny("This player is already alive.") end
		if ply:GetNWBool("rmh_respawning", false) or (ply.GetPhoenixRespawning and ply:GetPhoenixRespawning())
			or (ply.GetJesterRespawning and ply:GetJesterRespawning()) or (ply.GetInfectedConverting and ply:GetInfectedConverting()) then
			return deny("This body is already coming back to life.")
		end
		if ply:IsSpec() and ply:GetForceSpec() then return deny("This player is spectating.") end
		if not B2.Bool(NL, "revive_traitors", true) and (B2.IsTraitorTeamRole(ply:GetRole()) or B2.IsKillerRole(ply:GetRole())) then
			return deny("The defibrillator refuses: this heart is too dark to restart.")
		end
		return true
	end

	function SWEP:ThinkRevive(owner, now)
		local rag = self:GetReviveTarget()
		local looking = B2.TraceCorpse(owner, REVIVE_RANGE)
		if looking ~= rag then
			if IsValid(looking) and self:CanRevive(owner, looking, true) then
				self:SetReviveTarget(looking)
				self:SetReviveStart(now)
				owner:EmitSound("items/suitchargeok1.wav", 55, 100, 0.4)
			else
				self:StopRevive()
			end
			return
		end
		if not IsValid(rag) then return end
		if now - self:GetReviveStart() < B2.Num(NL, "revive_time", 4) then return end

		self:StopRevive()
		if not self:CanRevive(owner, rag, true) then return end
		local target = B2.CorpseOwner(rag)
		local pos = rag:GetPos()
		if B2.Revive(target, rag, {health = B2.Int(NL, "revive_health", 50), reviver = owner}) then
			B2.Medic.UseRevive(owner)
			self:SetRevives(B2.Medic.RevivesLeft(owner))
			sound.Play("ambient/energy/zap1.wav", pos, 75, 100, 0.8)
			B2.Notify(owner, B2.RoleColor(owner:GetRole()), "You revived " .. target:Nick() .. "!", true, 4)
			B2.Notify(target, B2.RoleColor(owner:GetRole()), "You were revived by a Medic!", true, 5)
		else
			B2.Notify(owner, B2.RoleColor(owner:GetRole()), "The revive failed.")
		end
	end

	function SWEP:Think()
		BaseClass.Think(self)
		local owner = self:GetOwner()
		if not (IsValid(owner) and owner:Alive() and owner:GetActiveWeapon() == self) then
			self:StopHeal()
			self:StopRevive()
			return
		end
		local now = CurTime()

		local left = B2.Medic.RevivesLeft(owner)
		if self:GetRevives() ~= left then self:SetRevives(left) end

		if owner:KeyDown(IN_ATTACK2) then
			self:StopHeal()
			self:ThinkRevive(owner, now)
		elseif owner:KeyDown(IN_ATTACK) then
			self:StopRevive()
			self:ThinkHeal(owner, now)
		else
			self:StopHeal()
			self:StopRevive()
		end
	end

	function SWEP:Equip(newowner)
		BaseClass.Equip(self, newowner)
		self:SetRevives(B2.Medic.RevivesLeft(newowner))
	end

	function SWEP:Holster()
		self:StopHeal()
		self:StopRevive()
		return true
	end
end

if CLIENT then
	local revive_col = Color(255, 140, 160)

	function SWEP:DrawHUD()
		BaseClass.DrawHUD(self)
		local rag = self:GetReviveTarget()
		if IsValid(rag) then
			local total = math.max(0.1, B2.Num(NL, "revive_time", 4))
			local elapsed = CurTime() - self:GetReviveStart()
			B2.DrawHoldProgress(elapsed / total, "Reviving...", revive_col, math.max(0, total - elapsed))
			return
		end
		local tgt = self:GetHealTarget()
		if IsValid(tgt) then
			local need = math.max(0, tgt:GetMaxHealth() - tgt:Health())
			B2.DrawHoldProgress(tgt:Health() / math.max(1, tgt:GetMaxHealth()), "Healing " .. tgt:Nick(), RMHTTT.Theme.Good,
				need / math.max(1, B2.Num(NL, "heal_rate", 12)))
		end
	end

	local beam_mat = Material("sprites/physbeam")
	local beam_col = Color(255, 150, 170, 255)
	local CLASS = "weapon_rmh_i_medigun"

	hook.Add("PostDrawTranslucentRenderables", "RMH_B2_MedigunBeam", function(depth, sky)
		if depth or sky then return end
		-- RMH perf: no medigun on the client -> nothing to draw; skip the every-frame loop over all players
		local meds = RMH_EntsByClass and RMH_EntsByClass(CLASS)
		if meds and #meds == 0 then return end
		local lp = LocalPlayer()
		for _, p in player.Iterator() do
			if p:Alive() then
				local w = p:GetActiveWeapon()
				if IsValid(w) and w:GetClass() == CLASS and w.GetHealTarget then
					local t = w:GetHealTarget()
					if IsValid(t) and t:Alive() then
						local start
						if p == lp and not lp:ShouldDrawLocalPlayer() then
							start = lp:EyePos() + lp:GetAimVector() * 24 - lp:EyeAngles():Up() * 8 + lp:EyeAngles():Right() * 6
						else
							start = p:GetShootPos() - Vector(0, 0, 14) + p:GetAimVector() * 16
						end
						local scroll = CurTime() * -3
						render.SetMaterial(beam_mat)
						render.DrawBeam(start, t:WorldSpaceCenter(), 6, scroll, scroll + 1, beam_col)
					end
				end
			end
		end
	end)
end
