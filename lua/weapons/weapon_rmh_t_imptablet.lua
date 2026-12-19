-- RMH TTT - Impostor Sabotage Tablet. LMB: place a vent on the floor you aim at (oldest one is replaced past
-- ttt_impostor_vents_max). RMB: trigger the sabotage. R: switch between lights / comms (ttt_impostor_sabotage_mode 3).
-- All logic lives server side in RMHTTT.Roles.Impostor (lua/terrortown/roles/rmh_t_impostor.lua).
AddCSLuaFile()

-- RMH TTT runs only in Trouble in Terrorist Town: in any other gamemode RMHTTT and weapon_tttbase do not exist
if not RMHTTT then return end

SWEP.HoldType = "slam"

if CLIENT then
	SWEP.PrintName = "Sabotage Tablet"
	SWEP.Slot = 7
	SWEP.ViewModelFOV = 60
	SWEP.ViewModelFlip = false
	SWEP.DrawCrosshair = true
	SWEP.Icon = "vgui/ttt/rmh/rmh_t_impostor.png"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "LMB: place a vent. RMB: sabotage. R: switch sabotage."
	}
end

SWEP.Base = "weapon_tttbase"
SWEP.Kind = RMHTTT.UniqueKind("weapon_rmh_t_imptablet") -- RMH: never collides with the DNA scanner or bought gear
SWEP.CanBuy = nil
SWEP.InLoadoutFor = nil
SWEP.AllowDrop = false
SWEP.IsSilent = true
SWEP.NoSights = true

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_c4.mdl"
SWEP.WorldModel = "models/weapons/w_c4.mdl"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 0.5

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 0.75

local function Imp()
	return RMHTTT and RMHTTT.Roles and RMHTTT.Roles.Impostor
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if CLIENT then return end
	local I = Imp()
	if I then I.PlaceVent(self:GetOwner()) end
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
	if CLIENT then return end
	local I = Imp()
	if I then I.TrySabotage(self:GetOwner()) end
end

function SWEP:Reload()
	if CLIENT then return end
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:KeyPressed(IN_RELOAD) then return end
	if (self.rmh_next_reload or 0) > CurTime() then return end
	self.rmh_next_reload = CurTime() + 0.3
	local I = Imp()
	if I then I.CycleMode(owner) end
end

function SWEP:OnDrop()
	self:Remove()
end

if CLIENT then
	local hint = {text = "", color = Color(235, 60, 45)}
	local cvSabMode -- RMH perf: cached lazily (was a GetConVar lookup every DrawHUD frame)

	function SWEP:DrawHUD()
		if TOT_DrawRoleFX then
			cvSabMode = cvSabMode or GetConVar("ttt_impostor_sabotage_mode")
			local cv = cvSabMode
			if cv and cv:GetInt() == 3 then
				hint.text = "LMB place vent   RMB sabotage   R switch"
			else
				hint.text = "LMB place vent   RMB sabotage"
			end
			TOT_DrawRoleFX("rmh_hint", hint)
		end
		return self.BaseClass.DrawHUD(self)
	end
end
