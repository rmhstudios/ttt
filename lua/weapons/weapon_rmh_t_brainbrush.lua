-- RMH TTT - Brain Brush: the Hypnotist's one-use reviver. Hold primary fire on a dead player's body;
-- they come back as a Traitor. The hold/progress logic is RMHTTT.Roles hold action "rmh_hypnotist_revive"
-- (registered in lua/terrortown/roles/rmh_t_hypnotist.lua); this SWEP only starts it.
AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

SWEP.HoldType = "slam"

if CLIENT then
	SWEP.PrintName = "Brain Brush"
	SWEP.Slot = 7
	SWEP.ViewModelFOV = 54
	SWEP.ViewModelFlip = false
	SWEP.DrawCrosshair = true
	SWEP.Icon = "vgui/ttt/rmh/rmh_t_hypnotist.png"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "Hold primary fire on a dead player's body to revive them as a Traitor. One use."
	}
end

SWEP.Base = "weapon_tttbase"
SWEP.Kind = RMHTTT.UniqueKind("weapon_rmh_t_brainbrush") -- RMH: never collides with the DNA scanner or bought gear
SWEP.CanBuy = nil
SWEP.InLoadoutFor = nil
SWEP.LimitedStock = true
SWEP.AllowDrop = false
SWEP.IsSilent = true
SWEP.NoSights = true

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/c_medkit.mdl"
SWEP.WorldModel = "models/weapons/w_medkit.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.25

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if CLIENT then return end

	local owner = self:GetOwner()
	if not IsValid(owner) or not RMHTTT or not RMHTTT.Roles then return end
	local Roles = RMHTTT.Roles
	if Roles.GetHold(owner) then return end

	local tr = Roles.AimTrace(owner, 90)
	if IsValid(tr.Entity) and tr.Entity.player_ragdoll then
		Roles.StartHold(owner, "rmh_hypnotist_revive", tr.Entity)
	end
end

function SWEP:SecondaryAttack() end

function SWEP:OnDrop()
	self:Remove()
end

if CLIENT then
	local hint = {text = "", color = Color(255, 80, 235)}

	function SWEP:DrawHUD()
		local tr = LocalPlayer():GetEyeTrace()
		local ent = tr.Entity
		if IsValid(ent) and ent:GetClass() == "prop_ragdoll" and tr.HitPos:Distance(LocalPlayer():GetShootPos()) < 90
			and CORPSE and CORPSE.GetPlayerNick(ent, false) and TOT_DrawRoleFX and not (RMHTTT.Roles and RMHTTT.Roles.Hold) then
			hint.text = "Hold LMB to hypnotize " .. CORPSE.GetPlayerNick(ent, "?")
			TOT_DrawRoleFX("rmh_hint", hint)
		end
		return self.BaseClass.DrawHUD(self)
	end
end
