-- RMH TTT - Jihad Bomb (traitor shop, 1 credit, one per round). A suicide bomb: left click arms it, it counts down
-- with rising beeps and then goes off, killing you and hurting everyone around you.
--
-- Based on Zaratusa's "[TTT/2] Jihad Bomb (Charred Corpse)" (Workshop 254177214, github.com/Zaratusa/ttt-jihad-bomb,
-- GPL-3.0), whose view and world models (by pr0d!gy), arming sound and explosion sound it uses. The Lua is written anew
-- for RMH TTT. Changes:
--   * Counterplay: killing the bomber during the countdown stops it (the original did that too, but a dropped bomb
--     stayed "armed" and blew up in the hands of whoever picked it up). The countdown beeps get faster, so the
--     people around can hear it coming.
--   * The blast is one explosion with normal falloff that walls block (util.BlastDamageInfo): the original added
--     125 damage through walls to everyone within 550 units on top of a 200-damage blast. Now 250 at the centre,
--     falling off to 0 at 400 units (rmh_jihad_damage / rmh_jihad_radius).
--   * Kill credit and the kill feed name the bomb (the original's extra damage had no inflictor).
--   * The bomber's body is found through TTT (ply.server_ragdoll), charred and set alight for 7.5 s. The original
--     searched every ragdoll on the map for one with the same model (it could burn somebody else's body), used one
--     global timer name for every bomb, and removed the body, so nobody could ever identify the bomber. The body
--     now stays, charred, and can be searched.
--   * In its own slot (key 9, like the original), so it never blocks buying another equipment item. The original
--     used WEAPON_ROLE, which the detective's DNA scanner also uses: a detective turned traitor couldn't buy it.
--
-- Convars: rmh_jihad_fuse (2 s), rmh_jihad_damage (250), rmh_jihad_radius (400),
--          rmh_jihad_shout (1: the original's arming sound plays during the countdown; 0 = beeps only),
--          rmh_jihad_sound (empty: a sound file to play instead of it, e.g. one you add to the server yourself),
--          rmh_jihad_char (1: the bomber's body is charred and burns)

AddCSLuaFile()

local R = RMHTTT
local CVar = (R and R.CVar) or function(n, d, h, mn, mx)
	return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}, h, mn, mx)
end
local cv_fuse = CVar("rmh_jihad_fuse", 2, "Seconds between arming the Jihad Bomb and the explosion", 0.5, 6)
local cv_damage = CVar("rmh_jihad_damage", 250, "Jihad Bomb damage at the centre of the blast (falls off to 0 at the radius)", 50, 1000)
local cv_radius = CVar("rmh_jihad_radius", 400, "Jihad Bomb blast radius (walls block it)", 100, 1000)
local cv_char = CVar("rmh_jihad_char", 1, "The Jihad bomber's body is charred and burns for a few seconds", 0, 1)
local cv_shout = CVar("rmh_jihad_shout", 1, "Play the original Jihad Bomb's sound when it is armed (0 = beeps only)", 0, 1)
local cv_sound = CreateConVar("rmh_jihad_sound", "", {FCVAR_ARCHIVE}, "Sound file played instead of the Jihad Bomb's own when it is armed (empty = its own)")

local SND_BOOM = "weapons/jihad_bomb/big_explosion.wav"
local SND_SHOUT = "weapons/jihad_bomb/jihad.wav"
local SND_BEEP = "buttons/blip1.wav"
local SND_ARM = "weapons/c4/c4_plant.wav"
local CHARRED = {"models/humans/charple01.mdl", "models/humans/charple02.mdl", "models/humans/charple03.mdl",
	"models/humans/charple04.mdl"}
local BURN_TIME = 7.5

util.PrecacheSound(SND_BOOM)
util.PrecacheSound(SND_SHOUT)
util.PrecacheSound(SND_BEEP)
util.PrecacheSound(SND_ARM)
for _, m in ipairs(CHARRED) do util.PrecacheModel(m) end

local BaseClass = baseclass.Get("weapon_tttbase")

SWEP.Base = "weapon_tttbase"
SWEP.PrintName = "Jihad Bomb"
SWEP.Author = "RMH Studios (models: pr0d!gy, original addon: Zaratusa)"
SWEP.Instructions = "Mouse1: arm the bomb"
SWEP.Category = "RMH Studios"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true

SWEP.HoldType = "slam"
SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54
SWEP.ViewModel = Model("models/weapons/zaratusa/jihad_bomb/v_jb.mdl")
SWEP.WorldModel = Model("models/weapons/zaratusa/jihad_bomb/w_jb.mdl")

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 1

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

-- a slot kind of its own (RMHTTT.UniqueKind, like the RMH role tools): never blocks another item or the DNA scanner
SWEP.Kind = (RMHTTT and RMHTTT.UniqueKind) and RMHTTT.UniqueKind("weapon_ttt_jihad_bomb") or WEAPON_ROLE
SWEP.CanBuy = {ROLE_TRAITOR}
SWEP.LimitedStock = true
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.NoSights = true
SWEP.AutoSpawnable = false

if CLIENT then
	SWEP.Slot = 8
	SWEP.DrawAmmo = false
	SWEP.Icon = "vgui/ttt/icon_rmh_jihad_bomb.png"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "A bomb strapped to your chest.\n\nLeft click arms it: after a short countdown\n(loud, faster and faster beeping) it explodes,\n"
			.. "killing you and badly hurting everyone\naround you. Walls block the blast.\n\n"
			.. "If you are killed during the countdown,\nthe bomb doesn't go off.\n\nOne use."
	}
end

function SWEP:SetupDataTables()
	BaseClass.SetupDataTables(self) -- weapon_tttbase's ironsights vars (TTT's movement code reads them every tick)
	self:NetworkVar("Float", 0, "ArmedAt")
end

function SWEP:Initialize()
	self:SetArmedAt(0)
	return BaseClass.Initialize(self)
end

function SWEP:IsArmed() return self:GetArmedAt() > 0 end

-- the arming sound plays from the bomber; stop it when the bomb is defused (bomber killed, dropped)
function SWEP:StopShout()
	local src, snd = self.shout_src, self.shout_snd
	self.shout_src, self.shout_snd = nil, nil
	if IsValid(src) and snd then src:StopSound(snd) end
end

function SWEP:Disarm()
	self:SetArmedAt(0)
	self.AllowDrop = true
	self.next_beep = nil
	if SERVER then self:StopShout() end
end

function SWEP:PrimaryAttack()
	if self:IsArmed() then return end
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	self:SetNextPrimaryFire(CurTime() + 10)
	self:SetArmedAt(CurTime())
	self.AllowDrop = false
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	owner:SetAnimation(PLAYER_ATTACK1)

	if IsFirstTimePredicted() then
		local ed = EffectData()
		ed:SetOrigin(owner:GetShootPos() + owner:GetAimVector() * 20)
		ed:SetMagnitude(4)
		ed:SetScale(1)
		ed:SetRadius(8)
		util.Effect("Sparks", ed)
	end

	if SERVER then
		owner:EmitSound(SND_ARM, 75, 100)
		local custom = cv_sound:GetString()
		local shout = (custom ~= "" and not string.find(custom, "..", 1, true)) and custom
			or (cv_shout:GetBool() and SND_SHOUT) or nil
		if shout then
			owner:EmitSound(shout, 100, 100)
			self.shout_src, self.shout_snd = owner, shout
		end
		self.next_beep = CurTime()
	end
end

function SWEP:SecondaryAttack() end
function SWEP:Reload() end

-- can't put it away or drop it while it counts down
function SWEP:Holster() return not self:IsArmed() end

function SWEP:Think()
	if not SERVER or not self:IsArmed() or self.exploded then return end
	local owner = self:GetOwner()
	if not (IsValid(owner) and owner:Alive()) then self:Disarm() return end

	local fuse = cv_fuse:GetFloat()
	local t = CurTime() - self:GetArmedAt()
	if t >= fuse then
		self:Explode()
		return
	end
	-- beeps: every 0.45 s at the start down to every 0.08 s at the end, rising in pitch
	if self.next_beep and CurTime() >= self.next_beep then
		local frac = math.Clamp(t / fuse, 0, 1)
		owner:EmitSound(SND_BEEP, 85, 100 + frac * 60)
		self.next_beep = CurTime() + Lerp(frac, 0.45, 0.08)
	end
end

-- dropped (or the bomber died) before it went off: it is safe again for whoever picks it up
function SWEP:PreDrop(death_drop)
	if not self.exploded then self:Disarm() end
	return BaseClass.PreDrop and BaseClass.PreDrop(self, death_drop)
end

function SWEP:OnDrop()
	if not self.exploded then self:Disarm() end
end

function SWEP:Equip(newowner)
	if not self.exploded then self:Disarm() end
	return BaseClass.Equip and BaseClass.Equip(self, newowner)
end

function SWEP:ShouldDropOnDie() return not self.exploded end

local function BurnBody(ply)
	local rag = ply.server_ragdoll
	if not IsValid(rag) then return end
	util.Decal("Scorch", rag:GetPos() + Vector(0, 0, 25), rag:GetPos() - Vector(0, 0, 60), rag)
	rag:Ignite(BURN_TIME, 0)
	-- out of the water, out of the fire
	local tname = "RMH_JihadBurn_" .. rag:EntIndex()
	timer.Create(tname, 0.25, math.ceil(BURN_TIME / 0.25) + 1, function()
		if not IsValid(rag) then timer.Remove(tname) return end
		if rag:WaterLevel() > 0 and rag:IsOnFire() then rag:Extinguish() end
	end)
end

function SWEP:Explode()
	if self.exploded then return end
	self.exploded = true
	self.AllowDrop = false
	self.shout_src, self.shout_snd = nil, nil -- it went off: let the sound finish
	local owner = self:GetOwner()
	if not IsValid(owner) then self:Remove() return end

	local pos = owner:GetPos() + Vector(0, 0, 40)
	if cv_char:GetBool() then owner:SetModel(CHARRED[math.random(#CHARRED)]) end

	local dmg = DamageInfo()
	dmg:SetDamage(cv_damage:GetFloat())
	dmg:SetAttacker(owner)
	dmg:SetInflictor(self)
	dmg:SetDamageType(DMG_BLAST)
	util.BlastDamageInfo(dmg, pos, cv_radius:GetFloat())

	-- the bomber always dies (body armour, Veteran alert, high health ...)
	if owner:Alive() then
		local self_dmg = DamageInfo()
		self_dmg:SetDamage(owner:Health() + 10000)
		self_dmg:SetAttacker(owner)
		self_dmg:SetInflictor(self)
		self_dmg:SetDamageType(DMG_BLAST)
		owner:TakeDamageInfo(self_dmg)
		if owner:Alive() then owner:Kill() end
	end

	local ed = EffectData()
	ed:SetOrigin(pos)
	ed:SetStart(pos)
	ed:SetScale(1)
	ed:SetRadius(cv_radius:GetFloat())
	ed:SetMagnitude(cv_damage:GetFloat())
	util.Effect("Explosion", ed, true, true)
	util.Effect("HelicopterMegaBomb", ed, true, true)
	util.ScreenShake(pos, 20, 150, 1.5, cv_radius:GetFloat() * 2.5)
	sound.Play(SND_BOOM, pos, 140, math.random(95, 110), 1)
	util.Decal("Scorch", pos, pos - Vector(0, 0, 120), owner)

	if cv_char:GetBool() then
		timer.Simple(0, function() if IsValid(owner) then BurnBody(owner) end end)
	end
	timer.Simple(0, function() if IsValid(self) then self:Remove() end end)
end

if CLIENT then
	local COL_RED, COL_AMBER, COL_SHADOW = Color(255, 60, 50), Color(255, 200, 60), Color(0, 0, 0, 200)

	function SWEP:DrawHUD()
		if not self:IsArmed() then
			return BaseClass.DrawHUD and BaseClass.DrawHUD(self)
		end
		local left = math.max(0, cv_fuse:GetFloat() - (CurTime() - self:GetArmedAt()))
		local x, y = ScrW() / 2, ScrH() / 2 + 60
		local blink = math.floor(CurTime() * 8) % 2 == 0
		draw.SimpleTextOutlined("ARMED", "DermaLarge", x, y, blink and COL_RED or COL_AMBER,
			TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, COL_SHADOW)
		draw.SimpleTextOutlined(string.format("%.1f", left), "DermaDefaultBold", x, y + 28, color_white,
			TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, COL_SHADOW)
	end
end
