-- RMH TTT - Heimlich Maneuver (traitor shop, 1 credit, one per round, one use). Like every traitor-shop weapon
-- it can also come out of the detective's T-Suitcase.
--
-- Grab a player from behind: the two of you are posed together as ragdolls while you give them the Heimlich
-- maneuver, and when it ends they explode. If you are killed first, they live.
--
-- Changes from the first version (weapon_heimlich):
--   * No god mode. The first version turned both players into spectators (Spectate), so nothing could hurt either
--     of them for 20 s. Both players now stay alive and in the round: bullets, knives, explosions and fire that
--     hit a ragdoll hurt the player it stands for, with TTT's normal hit-group, armour and karma scaling.
--     Either of them can die during the maneuver, which then ends for both.
--   * TTT-safe. The first version stripped every weapon (bought items were lost), called Spawn() (which in TTT
--     resets the loadout and round flags) and gave the weapon back. Players now keep everything: they holster
--     to their hands, can't move, shoot or switch weapons, and get their weapon back afterwards.
--   * The maneuver starts on the server with a lag-compensated trace. The first version ran it from a console
--     command any client could send, with no range check.
--   * Smooth animation. The attacker's hips were kicked by a velocity spike every 0.3 s (and launched at
--     100000 u/s on the first frame), which made the ragdolls jerk. A spring now drives the hips along a
--     smooth inward-and-upward thrust every tick. The pose is turned to face the way the attacker grabbed
--     (it always faced the map's +X axis), bones are found by name (so player models whose
--     physics bones are in another order still pose), and the ragdolls only appear after they settle.
--     The view is a smooth third-person camera you can turn with the mouse, instead of the spectator chase cam.
--   * Smooth sound. Voice lines played every 1.5 s whatever their length, so they overlapped and cut each
--     other off. Each line now waits for the last one to finish, never repeats twice in a row and plays on the
--     voice channel; the body thuds land on the thrusts. Every sound is precached, and missing files
--     ("noo.wav", "bot/pain4" without .wav) are fixed or dropped.
--   * Global state (InProgress, timer names from math.random(1337)) replaced by one table per maneuver and
--     one Think hook that only runs while a maneuver is in progress.
--
--   * One use, like a gun with one bullet: the first version gave the weapon back after every maneuver.
--   * A traitor weapon: the victim explodes at the end (the first version halved their health), a kill credited
--     to you. The blast also hurts everyone else nearby: up to 50 damage, less with distance, out to 200 units,
--     and not through walls. You, holding the victim, are spared.
--
-- Convars: rmh_heimlich_time (15 s, first version 20), rmh_heimlich_blast_damage (50),
--          rmh_heimlich_blast_radius (200)

AddCSLuaFile()

local R = RMHTTT
local CVar = (R and R.CVar) or function(n, d, h, mn, mx)
	return CreateConVar(n, tostring(d), {FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY}, h, mn, mx)
end
local cv_time = CVar("rmh_heimlich_time", 15, "Seconds a Heimlich Maneuver lasts before the victim explodes", 3, 30)
local cv_blast_dmg = CVar("rmh_heimlich_blast_damage", 50,
	"Damage the Heimlich explosion does to others at its centre (falls off to 0 at the radius; 0 = only the victim)", 0, 200)
local cv_blast_radius = CVar("rmh_heimlich_blast_radius", 200, "Radius of the Heimlich explosion's damage to others", 0, 600)

local RANGE = 90           -- eye to target (the first version allowed 75 units between the two players' feet)
local SETTLE = 0.12        -- seconds the ragdolls settle, hidden, before they replace the players
local THRUST_HZ = 2        -- thrusts per second
local THRUST_AMP = 7       -- units the hips travel per thrust
local THRUST_GAIN = 16     -- spring stiffness of the hip drive (1/s)

local SND_START = "vo/novaprospekt/al_holdon.wav"
local SND_TAUNT = "bot/where_are_you_hiding.wav"

-- the victim's voice lines (Counter-Strike: Source and Half-Life 2 sounds; TTT needs CS:S mounted)
local SND_VOICE = {
	"player/crit_death1.wav", "player/crit_death2.wav", "player/crit_death3.wav", "player/crit_death4.wav",
	"player/crit_death5.wav",
	"bot/come_to_papa.wav", "bot/im_pinned_down.wav", "bot/oh_man.wav", "bot/yesss.wav",
	"bot/pain4.wav", "bot/pain5.wav", "bot/pain8.wav", "bot/pain9.wav", "bot/pain10.wav",
	"bot/stop_it.wav", "bot/help.wav", "bot/i_could_use_some_help.wav", "bot/i_could_use_some_help_over_here.wav",
	"bot/they_got_me_pinned_down_here.wav", "bot/this_is_my_house.wav", "bot/need_help.wav",
	"bot/i_am_dangerous.wav", "bot/yikes.wav", "bot/whos_the_man.wav", "bot/hang_on_im_coming.wav",
	"hostage/hpain/hpain1.wav", "hostage/hpain/hpain2.wav", "hostage/hpain/hpain3.wav",
	"hostage/hpain/hpain4.wav", "hostage/hpain/hpain5.wav", "hostage/hpain/hpain6.wav",
	"vo/k_lab/al_youcoming.wav", "vo/k_lab/kl_ahhhh.wav",
}
-- body thuds on the thrusts
local SND_THUD = {
	"physics/body/body_medium_break2.wav", "physics/body/body_medium_break3.wav",
	"physics/body/body_medium_break4.wav", "physics/body/body_medium_impact_hard1.wav",
	"physics/body/body_medium_impact_hard2.wav", "physics/body/body_medium_impact_hard3.wav",
	"physics/body/body_medium_impact_hard4.wav", "physics/body/body_medium_impact_hard5.wav",
	"physics/body/body_medium_impact_hard6.wav",
}
-- the end: the victim explodes (the "Explosion" effect plays its own blast sound)
local SND_END = {"physics/body/body_medium_break2.wav", "physics/body/body_medium_break3.wav",
	"physics/body/body_medium_break4.wav"}

-- Precache everything on both realms, so the first maneuver of the map doesn't stall while the sounds load
util.PrecacheSound(SND_START)
util.PrecacheSound(SND_TAUNT)
for _, list in ipairs({SND_VOICE, SND_THUD, SND_END}) do
	for _, s in ipairs(list) do util.PrecacheSound(s) end
end

---------------------------------------------------------------------------------------------------------------
-- SWEP
---------------------------------------------------------------------------------------------------------------
local BaseClass = baseclass.Get("weapon_tttbase")

SWEP.Base = "weapon_tttbase"
SWEP.PrintName = "Heimlich Maneuver"
SWEP.Author = "RMH Studios"
SWEP.Purpose = "Save a player from choking!"
SWEP.Instructions = "Mouse1: perform the maneuver\nMouse2: taunt"
SWEP.Category = "RMH Studios"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true

SWEP.HoldType = "normal"
-- c_arms is GMod's fists model: the player's own hands are bone-merged onto it
SWEP.ViewModel = "models/weapons/c_arms.mdl"
SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54
SWEP.WorldModel = ""

-- one maneuver, shown as one round in the ammo HUD
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Delay = 1
SWEP.Primary.Damage = 0

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Delay = 3

SWEP.Kind = WEAPON_EQUIP2
SWEP.CanBuy = {ROLE_TRAITOR}
SWEP.LimitedStock = true
SWEP.AllowDrop = false
SWEP.NoSights = true
SWEP.DrawCrosshair = false

if CLIENT then
	SWEP.Slot = 7
	SWEP.DrawAmmo = true
	SWEP.Icon = "vgui/ttt/icon_rmh_heimlich.png"
	SWEP.EquipMenuData = {
		type = "item_weapon",
		desc = "Grab someone from behind and give them the\nHeimlich maneuver. You are both stuck for 15 s,\n"
			.. "then they explode, hurting anyone nearby\n(not you).\n\nNeither of you is protected: anyone can shoot\n"
			.. "either of you while it lasts. If you die first,\nthey live.\n\nOne use."
	}
end

function SWEP:Initialize()
	if BaseClass and BaseClass.Initialize then BaseClass.Initialize(self) end
	self:SetHoldType(self.HoldType)
	if CLIENT and self.AddHUDHelp then
		self:AddHUDHelp("MOUSE1: grab the player in front of you", "MOUSE2: taunt", false)
	end
end

-- c_arms sequences are played by name; its idles have no ACT_VM_IDLE (same handling as GMod's weapon_fists)
function SWEP:RMH_PlaySequence(name)
	local owner = self:GetOwner()
	local vm = IsValid(owner) and owner:GetViewModel()
	if not IsValid(vm) then return end
	local seq = vm:LookupSequence(name)
	if not seq or seq < 0 then return end
	vm:SendViewModelMatchingSequence(seq)
	self.RMH_NextIdle = CurTime() + vm:SequenceDuration() / math.max(vm:GetPlaybackRate(), 0.01)
end

function SWEP:Deploy()
	self:RMH_PlaySequence("fists_draw")
	return true
end

function SWEP:Holster()
	self.RMH_NextIdle = nil
	return true
end

function SWEP:Think()
	if BaseClass and BaseClass.Think then BaseClass.Think(self) end
	if self.RMH_NextIdle and CurTime() > self.RMH_NextIdle then
		self:RMH_PlaySequence("fists_idle_0" .. math.random(1, 2))
	end
end

function SWEP:Reload() end
function SWEP:DrawWorldModel() end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	if CLIENT or self:Clip1() <= 0 then return end

	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local start = owner:GetShootPos()
	owner:LagCompensation(true)
	local tr = util.TraceHull({
		start = start,
		endpos = start + owner:GetAimVector() * RANGE,
		filter = owner,
		mins = Vector(-6, -6, -6),
		maxs = Vector(6, 6, 6),
		mask = MASK_SHOT_HULL,
	})
	owner:LagCompensation(false)

	local victim = tr.Entity
	if not (IsValid(victim) and victim:IsPlayer()) then return end
	if self.RMH_Heimlich_Start and self.RMH_Heimlich_Start(owner, victim, self) then
		self:TakePrimaryAmmo(1) -- spent: the weapon is removed when the maneuver ends
	end
end

function SWEP:SecondaryAttack()
	self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
	if SERVER and IsValid(self:GetOwner()) then
		self:GetOwner():EmitSound(SND_TAUNT, 75, 100, 1, CHAN_VOICE)
	end
end

---------------------------------------------------------------------------------------------------------------
-- Shared: lock the players' input while they are in a maneuver (both realms, so client prediction agrees)
---------------------------------------------------------------------------------------------------------------
local NW_BUSY, NW_RAG, NW_END, NW_LEN, NW_VICTIM = "RMH_HeimBusy", "RMH_HeimRag", "RMH_HeimEnd", "RMH_HeimLen", "RMH_HeimVictim"

local function Busy(ply)
	if SERVER then return ply.RMH_Heimlich ~= nil end
	return ply:GetNW2Bool(NW_BUSY, false)
end

-- movement, attacks and +use off; the mouse still turns the camera
hook.Add("StartCommand", "RMH_Heimlich", function(ply, cmd)
	if Busy(ply) then
		cmd:ClearMovement()
		cmd:ClearButtons()
	end
end)

hook.Add("PlayerSwitchWeapon", "RMH_Heimlich", function(ply)
	if Busy(ply) then return true end
end)

---------------------------------------------------------------------------------------------------------------
-- Client: third-person camera on your ragdoll, hidden view model, progress bar
---------------------------------------------------------------------------------------------------------------
if CLIENT then
	local camPos
	local VIEW = {}
	local CAM_DIST = 95
	local CAM_HULL_MIN, CAM_HULL_MAX = Vector(-5, -5, -5), Vector(5, 5, 5)
	local UP = Vector(0, 0, 14)
	local camTrace = {mask = MASK_SOLID_BRUSHONLY, mins = CAM_HULL_MIN, maxs = CAM_HULL_MAX}

	hook.Add("CalcView", "RMH_Heimlich", function(ply, origin, angles, fov)
		local rag = ply:GetNW2Entity(NW_RAG)
		if not IsValid(rag) then
			camPos = nil
			return
		end
		local center = rag:GetPos() + UP
		camTrace.start = center
		camTrace.endpos = center - angles:Forward() * CAM_DIST
		local tr = util.TraceHull(camTrace)
		local target = tr.HitPos
		-- frame-rate independent smoothing: starts from your eyes, so the camera glides out instead of cutting
		if not camPos then camPos = origin end
		camPos = LerpVector(1 - math.exp(-FrameTime() * 14), camPos, target)
		VIEW.origin = camPos
		VIEW.angles = angles
		VIEW.fov = fov
		VIEW.drawviewer = false
		return VIEW
	end)

	local function Hidden()
		local lp = LocalPlayer()
		return IsValid(lp) and lp:GetNW2Bool(NW_BUSY, false)
	end
	hook.Add("PreDrawViewModel", "RMH_Heimlich", function() if Hidden() then return true end end)
	hook.Add("PreDrawPlayerHands", "RMH_Heimlich", function() if Hidden() then return true end end)

	local COL_BG = Color(0, 0, 0, 170)
	local COL_BAR = Color(255, 214, 64, 255)
	local COL_TEXT = Color(255, 255, 255, 235)
	local COL_OUTLINE = Color(0, 0, 0, 220)
	hook.Add("HUDPaint", "RMH_Heimlich", function()
		local lp = LocalPlayer()
		if not (IsValid(lp) and IsValid(lp:GetNW2Entity(NW_RAG))) then return end
		local len = math.max(lp:GetNW2Float(NW_LEN, 1), 0.1)
		local frac = math.Clamp(1 - (lp:GetNW2Float(NW_END, 0) - CurTime()) / len, 0, 1)
		local sw, sh = ScrW(), ScrH()
		local w, h = math.floor(sw * 0.22), 8
		local x, y = math.floor((sw - w) * 0.5), math.floor(sh * 0.8)
		local text = lp:GetNW2Bool(NW_VICTIM, false) and "You're getting the Heimlich maneuver!" or "Heimlich maneuver"
		draw.SimpleTextOutlined(text, "TargetID", sw * 0.5, y - 6, COL_TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, COL_OUTLINE)
		surface.SetDrawColor(COL_BG)
		surface.DrawRect(x, y, w, h)
		surface.SetDrawColor(COL_BAR)
		surface.DrawRect(x + 1, y + 1, math.floor((w - 2) * frac), h - 2)
	end)
	return
end

---------------------------------------------------------------------------------------------------------------
-- Server
---------------------------------------------------------------------------------------------------------------

-- drop sounds the server can't find (wrong path, or a game that isn't mounted), once
local function Existing(list)
	local out = {}
	for _, s in ipairs(list) do
		if file.Exists("sound/" .. s, "GAME") then out[#out + 1] = s end
	end
	return out
end
SND_VOICE = Existing(SND_VOICE)
SND_THUD = Existing(SND_THUD)
SND_END = Existing(SND_END)

-- The first version's pose, recorded on a standard HL2 ragdoll: physics bones 1-14 in that model's order (the pelvis,
-- bone 0, was left free). Offsets are from a point on the floor, with both bodies facing +X; the attacker
-- kneels behind the victim. Bones are looked up by name, so other player models pose as well.
local BONES = {
	"ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_L_UpperArm",
	"ValveBiped.Bip01_L_Forearm", "ValveBiped.Bip01_L_Hand", "ValveBiped.Bip01_R_Forearm",
	"ValveBiped.Bip01_R_Hand", "ValveBiped.Bip01_R_Thigh", "ValveBiped.Bip01_R_Calf",
	"ValveBiped.Bip01_Head1", "ValveBiped.Bip01_L_Thigh", "ValveBiped.Bip01_L_Calf",
	"ValveBiped.Bip01_L_Foot", "ValveBiped.Bip01_R_Foot",
}
local PELVIS = "ValveBiped.Bip01_Pelvis"

local VICTIM_POS = {
	Vector(4.1165, 0.3381, 24.5459), Vector(10.8860, -6.7129, 17.7129), Vector(14.3247, 6.6111, 24.6621),
	Vector(10.5620, 11.8638, 14.9170), Vector(14.1567, 11.9358, 4.0127), Vector(8.0779, -10.6984, 7.0859),
	Vector(17.0836, -6.5664, 1.2852), Vector(-6.3666, -3.5223, 22.1143), Vector(-5.1081, -3.3053, 4.3047),
	Vector(18.3282, -0.2075, 18.6533), Vector(-7.3578, 4.1404, 22.0518), Vector(-6.7325, 3.0445, 4.2422),
	Vector(-23.1137, 2.7198, 6.4023), Vector(-21.1979, -3.1515, 6.3906),
}
local VICTIM_ANG = {
	Angle(13.7630, -7.1267, 297.4454), Angle(65.3546, -125.1701, 116.0220), Angle(56.4517, 125.6168, 68.9999),
	Angle(71.7508, 1.1475, 309.2306), Angle(10.0816, 20.9528, 89.1505), Angle(30.3484, 24.6465, 257.7607),
	Angle(-31.0681, 5.5771, 100.9586), Angle(85.5680, -10.0623, 259.7281), Angle(-11.0496, 179.2879, 92.0282),
	Angle(36.8838, -10.7137, 95.3837), Angle(87.3605, -50.0387, 219.5774), Angle(-7.4636, -178.8634, 90.8541),
	Angle(20.3280, 175.3116, 84.2396), Angle(20.6983, -177.0922, 94.6324),
}
local ATTACKER_POS = {
	Vector(-0.6573, 0.3772, 30.7627), Vector(9.2245, -3.9486, 35.9648), Vector(6.1198, 10.1768, 30.6553),
	Vector(8.9209, 12.1305, 20.0088), Vector(11.7811, 14.1341, 9.0713), Vector(10.6439, -13.2281, 29.0010),
	Vector(15.7825, -6.8010, 20.9951), Vector(-9.7853, -4.5966, 24.3857), Vector(-11.3734, -7.4108, 6.8203),
	Vector(13.5040, 4.9802, 34.6709), Vector(-11.5175, 2.9997, 25.9482), Vector(-14.4341, 11.5786, 10.5371),
	Vector(-30.8812, 10.9396, 9.0635), Vector(-26.7144, -13.0746, 9.1992),
}
local ATTACKER_ANG = {
	Angle(-23.9092, 21.9165, 247.4781), Angle(36.4700, -81.4877, 121.6118), Angle(72.3251, 35.1009, 310.2249),
	Angle(72.2924, 35.0123, 310.0763), Angle(53.6829, 77.8132, 63.4554), Angle(44.2185, 51.3565, 233.8620),
	Angle(18.6464, 13.9878, 129.4261), Angle(79.8752, -120.9754, 128.9569), Angle(-8.2741, -159.7363, 95.7879),
	Angle(4.1484, 25.9585, 65.9606), Angle(59.8345, 108.7074, 10.8020), Angle(5.1143, -177.7751, 61.3385),
	Angle(46.2665, 113.9200, 15.2132), Angle(49.3107, -157.7391, 96.9051),
}
-- attacker bones held in place (head, hands, feet, right upper arm); the rest hang from them and move
local ATTACKER_FROZEN = {[2] = true, [5] = true, [7] = true, [10] = true, [13] = true, [14] = true}
-- where the free pelvis starts: between the hips, so nothing snaps on the first tick
local VICTIM_PELVIS = Vector(-6.9, 0.3, 24)
local ATTACKER_PELVIS = Vector(-10.7, -0.8, 27)
-- the thrust: in under the ribs and up (the pose faces +X)
local THRUST_DIR = Vector(0.8, 0, 0.6):GetNormalized()

-- per model: physics bone of each pose bone, the pelvis, and the hit group of every physics bone
local ModelCache = {}

local function HitGroupFor(name)
	name = string.lower(name or "")
	if string.find(name, "head", 1, true) or string.find(name, "neck", 1, true) then return HITGROUP_HEAD end
	local left = string.find(name, "_l_", 1, true) ~= nil
	if string.find(name, "arm", 1, true) or string.find(name, "hand", 1, true) or string.find(name, "clavicle", 1, true) then
		return left and HITGROUP_LEFTARM or HITGROUP_RIGHTARM
	end
	if string.find(name, "thigh", 1, true) or string.find(name, "calf", 1, true) or string.find(name, "foot", 1, true) then
		return left and HITGROUP_LEFTLEG or HITGROUP_RIGHTLEG
	end
	if string.find(name, "pelvis", 1, true) then return HITGROUP_STOMACH end
	return HITGROUP_CHEST
end

local function ModelInfo(rag)
	local mdl = rag:GetModel() or ""
	local info = ModelCache[mdl]
	if info then return info end
	local count = rag:GetPhysicsObjectCount()
	local map, used = {}, {}
	local function phys(name)
		local b = rag:LookupBone(name)
		if not b then return nil end
		local p = rag:TranslateBoneToPhysBone(b)
		if p and p >= 0 and p < count and rag:TranslatePhysBoneToBone(p) == b then return p end
		return nil
	end
	local pelvis = phys(PELVIS) or 0
	used[pelvis] = true
	for i, name in ipairs(BONES) do
		local p = phys(name)
		-- unnamed bones: fall back to the first version's numbering when the model has as many physics bones
		if not p and count >= 15 then p = i end
		if p and not used[p] then
			map[i] = p
			used[p] = true
		end
	end
	local groups = {}
	for p = 0, count - 1 do
		groups[p] = HitGroupFor(rag:GetBoneName(rag:TranslatePhysBoneToBone(p)))
	end
	info = {map = map, pelvis = pelvis, groups = groups, count = count, posed = table.Count(map)}
	ModelCache[mdl] = info
	return info
end

local Active = {}              -- maneuver -> true
local RagOwner = {}            -- ragdoll -> player it stands for
local THINK = "RMH_Heimlich_Think"
local Think                    -- defined below

local function FloorBelow(pos, filter)
	local tr = util.TraceLine({
		start = pos + Vector(0, 0, 32),
		endpos = pos - Vector(0, 0, 96),
		filter = filter,
		mask = MASK_PLAYERSOLID_BRUSHONLY,
	})
	if tr.Hit and not tr.StartSolid then return tr.HitPos end
	return pos
end

-- free spot for a player at pos (their own start position, unless someone walked into it)
local function FreeSpot(ply, pos)
	local mins, maxs = ply:GetHull()
	local function free(p)
		local tr = util.TraceHull({start = p, endpos = p, mins = mins, maxs = maxs, filter = ply, mask = MASK_PLAYERSOLID})
		return not tr.Hit
	end
	if free(pos) then return pos end
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local p = pos + Vector(math.cos(a) * 36, math.sin(a) * 36, 4)
		if free(p) then return p end
	end
	return pos
end

local function CopyLook(rag, ply)
	rag:SetModel(ply:GetModel())
	rag:SetSkin(ply:GetSkin() or 0)
	for _, bg in ipairs(ply:GetBodyGroups() or {}) do
		rag:SetBodygroup(bg.id, ply:GetBodygroup(bg.id))
	end
	rag:SetColor(ply:GetColor())
	rag:SetMaterial(ply:GetMaterial())
end

local function MakeRagdoll(ply, base, yaw, poses, angs, pelvisPos, frozen)
	local rag = ents.Create("prop_ragdoll")
	if not IsValid(rag) then return nil end
	CopyLook(rag, ply)
	rag:SetPos(base)
	rag:SetAngles(yaw)
	-- players walk through it, bullets, knives and explosions still hit it
	rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	-- the two ragdolls overlap (arms around the waist), so they must never collide with each other
	rag:SetCustomCollisionCheck(true)
	rag:Spawn()
	rag:Activate()
	if rag:GetPhysicsObjectCount() < 2 then
		rag:Remove()
		return nil
	end
	rag:SetNoDraw(true)
	rag.CanPickup = false -- TTT's magneto-stick
	rag.RMH_HeimlichRag = true

	local info = ModelInfo(rag)
	for i, p in pairs(info.map) do
		local phys = rag:GetPhysicsObjectNum(p)
		if IsValid(phys) then
			local pos, ang = LocalToWorld(poses[i], angs[i], base, yaw)
			phys:SetPos(pos)
			phys:SetAngles(ang)
			phys:SetVelocity(vector_origin)
			phys:EnableMotion(not frozen[i])
		end
	end
	local pelvis = rag:GetPhysicsObjectNum(info.pelvis)
	if IsValid(pelvis) then
		pelvis:SetPos((LocalToWorld(pelvisPos, angle_zero, base, yaw)))
		pelvis:SetVelocity(vector_origin)
		pelvis:EnableMotion(true)
		pelvis:Wake()
	end
	return rag, info
end

local ALL_FROZEN = {}
for i = 1, #BONES do ALL_FROZEN[i] = true end

local function CanTake(ply)
	return IsValid(ply) and ply:IsPlayer() and ply:Alive() and (not ply.IsTerror or ply:IsTerror())
		and ply.RMH_Heimlich == nil and not IsValid(ply.tazeragdoll) and not IsValid(ply.RMH_GravRagdoll)
		and not ply:InVehicle() and not IsValid(ply:GetParent())
end

local function Lock(ply, len, isVictim)
	local wep = ply:GetActiveWeapon()
	-- (not the Heimlich itself: it is spent and removed at the end, so you go back to your hands)
	ply.RMH_HeimPrevWep = IsValid(wep) and wep:GetClass() ~= "weapon_ttt_heimlich" and wep:GetClass() or nil
	if ply:HasWeapon("weapon_ttt_unarmed") then ply:SelectWeapon("weapon_ttt_unarmed") end
	if ply:FlashlightIsOn() then ply:Flashlight(false) end
	ply:SetNW2Bool(NW_BUSY, true)
	ply:SetNW2Bool(NW_VICTIM, isVictim)
	ply:SetNW2Float(NW_LEN, len)
end

-- the ragdolls have settled: they replace the players
local function Show(m)
	m.shown = true
	for _, side in ipairs({{m.attacker, m.ragA}, {m.victim, m.ragV}}) do
		local ply, rag = side[1], side[2]
		rag:SetNoDraw(false)
		ply:SetNoDraw(true)
		ply:DrawShadow(false)
		ply:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE) -- traces pass through to the ragdoll
		ply:SetLocalVelocity(vector_origin)
		ply:SetParent(rag)                               -- keeps the player (and their PVS) with the body
		ply:SetNW2Entity(NW_RAG, rag)
		ply:SetNW2Float(NW_END, m.finish)
	end
	m.nextVoice = CurTime() + 0.35
	m.ragA:EmitSound(SND_START, 75, 100, 1, CHAN_VOICE)
end

local function Release(ply, pos, alive)
	if not IsValid(ply) then return end
	ply.RMH_Heimlich = nil
	ply:SetParent(NULL)
	ply:SetNoDraw(false)
	ply:DrawShadow(true)
	ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
	ply:SetNW2Bool(NW_BUSY, false)
	ply:SetNW2Bool(NW_VICTIM, false)
	ply:SetNW2Entity(NW_RAG, NULL)
	if pos then ply:SetPos(alive and FreeSpot(ply, pos) or pos) end
	ply:SetLocalVelocity(vector_origin)
	local prev = ply.RMH_HeimPrevWep
	ply.RMH_HeimPrevWep = nil
	if alive and prev and ply:HasWeapon(prev) then ply:SelectWeapon(prev) end
end

local function RemoveRag(rag, lastVoice)
	if not IsValid(rag) then return end
	RagOwner[rag] = nil
	if lastVoice then rag:StopSound(lastVoice) end
	rag:Remove()
end

-- The explosion's damage to everyone else in range: up to rmh_heimlich_blast_damage at the centre, falling off
-- linearly to 0 at rmh_heimlich_blast_radius, blocked by walls. The attacker (who was holding the victim) is
-- spared; the victim already died from their own blast. Bodies of other maneuvers in range pass it on to their
-- players through the damage hook below. Props get pushed and broken as by any blast.
local splashTrace = {mask = MASK_SOLID_BRUSHONLY}
local function Splash(pos, attacker, victim, wep)
	local maxDmg, radius = cv_blast_dmg:GetFloat(), cv_blast_radius:GetFloat()
	if maxDmg <= 0 or radius <= 0 then return end
	local world = game.GetWorld()
	local att = IsValid(attacker) and attacker or world
	local infl = IsValid(wep) and wep or att
	for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
		if ent ~= attacker and ent ~= victim and IsValid(ent) and not (ent:IsPlayer() and not ent:Alive()) then
			local target = ent:WorldSpaceCenter()
			splashTrace.start = pos
			splashTrace.endpos = target
			if not util.TraceLine(splashTrace).Hit then
				local dist = pos:Distance(target)
				local dmg = maxDmg * (1 - dist / radius)
				if dmg >= 1 then
					local dir = target - pos
					dir:Normalize()
					local info = DamageInfo()
					info:SetDamage(dmg)
					info:SetDamageType(DMG_BLAST)
					info:SetAttacker(att)
					info:SetInflictor(infl)
					info:SetDamagePosition(pos)
					info:SetDamageForce(dir * dmg * 300)
					ent:TakeDamageInfo(info)
				end
			end
		end
	end
end

-- reason: "done" (ran its full time) or anything else (someone died, left, the round restarted...)
local function Finish(m, reason)
	if m.ending then return end
	m.ending = true
	Active[m] = nil
	if not next(Active) then hook.Remove("Think", THINK) end

	local a, v = m.attacker, m.victim
	local aAlive = IsValid(a) and a:Alive()
	local vAlive = IsValid(v) and v:Alive()
	local explode = reason == "done" and vAlive
	-- where the victim's body is: they die there, not back where they stood
	local blastPos = IsValid(m.ragV) and m.ragV:WorldSpaceCenter() or m.base + Vector(0, 0, 20)
	RemoveRag(m.ragA)
	RemoveRag(m.ragV, m.lastVoice)

	Release(a, aAlive and m.posA or m.base, aAlive)
	Release(v, explode and m.base or (vAlive and m.posV or m.base), vAlive and not explode)

	-- the maneuver ran its full time: the victim explodes. Damage from the attacker (TTT's kill credit, karma and
	-- damage log see it), to the victim only, so the traitor kneeling next to them is never caught in it.
	if explode then
		local ed = EffectData()
		ed:SetOrigin(blastPos)
		ed:SetMagnitude(1)
		ed:SetScale(1)
		util.Effect("Explosion", ed, true, true)
		ed:SetNormal(vector_up)
		for _ = 1, 4 do
			ed:SetOrigin(blastPos + VectorRand() * 12)
			util.Effect("BloodImpact", ed, true, true)
		end
		util.Decal("Blood", blastPos, blastPos - Vector(0, 0, 96), v)
		util.ScreenShake(blastPos, 6, 6, 0.6, 450)
		if #SND_END > 0 then sound.Play(SND_END[math.random(#SND_END)], blastPos, 80, 100, 1) end

		local info = DamageInfo()
		info:SetDamage(math.max(v:Health(), 1) + v:Armor() + 1000)
		info:SetDamageType(DMG_BLAST)
		info:SetAttacker(IsValid(a) and a or game.GetWorld())
		info:SetInflictor(IsValid(m.wep) and m.wep or (IsValid(a) and a or game.GetWorld()))
		info:SetDamagePosition(blastPos)
		-- throws the body up and away from the attacker
		info:SetDamageForce((m.dir * 0.6 + vector_up) * 60000)
		v:TakeDamageInfo(info)
		-- a damage hook (another addon, a role ability) blocked it: the maneuver still ends in a death
		if v:Alive() then v:Kill() end

		Splash(blastPos, a, v, m.wep)
	end

	-- single use: the weapon goes (you're back on whatever you held before; if that was this, your hands)
	if IsValid(m.wep) then m.wep:Remove() end
end

function Think()
	local now = CurTime()
	for m in pairs(Active) do
		local a, v = m.attacker, m.victim
		if not (IsValid(a) and IsValid(v) and a:Alive() and v:Alive() and IsValid(m.ragA) and IsValid(m.ragV)) then
			Finish(m, "broken")
		elseif now >= m.finish then
			Finish(m, "done")
		else
			if not m.shown and now >= m.start + SETTLE then Show(m) end

			-- the thrust: a spring pulls the attacker's hips along a smooth in-and-up curve every tick (the
			-- first version kicked them with a velocity spike every 0.3 s)
			local phys = m.drive
			if m.shown and IsValid(phys) then
				if not m.rest then
					m.rest = phys:GetPos()
					m.t0 = now
				end
				local t = now - m.t0
				local w = 2 * math.pi * THRUST_HZ
				local target = m.rest + m.dir * (THRUST_AMP * (0.5 - 0.5 * math.cos(w * t)))
				local vel = (target - phys:GetPos()) * THRUST_GAIN + m.dir * (THRUST_AMP * 0.5 * w * math.sin(w * t))
				phys:SetVelocity(vel)
				phys:AddAngleVelocity(phys:GetAngleVelocity() * -0.3) -- damp the wobble
				phys:Wake()

				-- a thud on some of the thrusts, as the hips reach the victim
				local cycle = math.floor(t * THRUST_HZ + 0.5)
				if cycle ~= m.cycle then
					m.cycle = cycle
					if cycle > 0 and #SND_THUD > 0 and math.random(3) == 1 then
						m.ragV:EmitSound(SND_THUD[math.random(#SND_THUD)], 70, math.random(95, 108), 0.8, CHAN_BODY)
					end
				end
			end

			-- voice lines one after another: the next starts when the last has finished
			if m.shown and now >= m.nextVoice and #SND_VOICE > 0 then
				local s
				for _ = 1, 4 do
					s = SND_VOICE[math.random(#SND_VOICE)]
					if s ~= m.lastVoice then break end
				end
				m.ragV:EmitSound(s, 80, 100, 1, CHAN_VOICE)
				m.lastVoice = s
				local d = SoundDuration(s)
				if not d or d <= 0 or d > 6 then d = 1.5 end
				m.nextVoice = now + d + math.Rand(0.2, 0.5)
			end
		end
	end
end

-- weapon_ttt_heimlich calls this from PrimaryAttack; returns true when the maneuver started
function SWEP.RMH_Heimlich_Start(attacker, victim, wep)
	if attacker == victim or not CanTake(attacker) or not CanTake(victim) then return false end

	local posA, posV = attacker:GetPos(), victim:GetPos()
	local fwd = posV - posA
	fwd.z = 0
	if fwd:LengthSqr() < 1 then fwd = attacker:GetAimVector() fwd.z = 0 end
	fwd:Normalize()
	local yaw = Angle(0, fwd:Angle().y, 0)
	-- the victim's chest stays about where they stood; the attacker kneels in behind them
	local base = FloorBelow(posV - fwd * 5, {attacker, victim})

	local ragV, infoV = MakeRagdoll(victim, base, yaw, VICTIM_POS, VICTIM_ANG, VICTIM_PELVIS, ALL_FROZEN)
	if not ragV then return false end
	local ragA, infoA = MakeRagdoll(attacker, base, yaw, ATTACKER_POS, ATTACKER_ANG, ATTACKER_PELVIS, ATTACKER_FROZEN)
	if not ragA then
		ragV:Remove()
		return false
	end
	ragA.RMH_HeimPartner = ragV
	ragV.RMH_HeimPartner = ragA
	ragA:CollisionRulesChanged()
	ragV:CollisionRulesChanged()

	local len = cv_time:GetFloat()
	local now = CurTime()
	local m = {
		attacker = attacker, victim = victim, wep = wep,
		ragA = ragA, ragV = ragV, infoA = infoA, infoV = infoV,
		posA = posA, posV = posV, base = base,
		start = now, finish = now + SETTLE + len,
		drive = ragA:GetPhysicsObjectNum(infoA.pelvis),
		dir = LocalToWorld(THRUST_DIR, angle_zero, vector_origin, yaw),
		nextVoice = math.huge,
	}
	-- holster first: once marked, PlayerSwitchWeapon blocks every switch
	Lock(attacker, len, false)
	Lock(victim, len, true)
	RagOwner[ragA] = attacker
	RagOwner[ragV] = victim
	attacker.RMH_Heimlich = m
	victim.RMH_Heimlich = m

	if not next(Active) then hook.Add("Think", THINK, Think) end
	Active[m] = true
	return true
end

-- End every maneuver a player is in (no damage to the victim)
local function Abort(ply, reason)
	local m = IsValid(ply) and ply.RMH_Heimlich
	if m then Finish(m, reason) end
end

---------------------------------------------------------------------------------------------------------------
-- Damage: no god mode. What hits a ragdoll hurts the player it stands for.
---------------------------------------------------------------------------------------------------------------
local function NearestHitGroup(rag, info, pos)
	local best, bestD = HITGROUP_CHEST, math.huge
	for p = 0, info.count - 1 do
		local phys = rag:GetPhysicsObjectNum(p)
		if IsValid(phys) then
			local d = phys:GetPos():DistToSqr(pos)
			if d < bestD then
				bestD = d
				best = info.groups[p] or HITGROUP_CHEST
			end
		end
	end
	return best
end

hook.Add("EntityTakeDamage", "RMH_Heimlich", function(ent, dmginfo)
	-- the hidden player: everything reaches them through their ragdoll instead (else blasts would hit twice)
	if ent:IsPlayer() then
		local m = ent.RMH_Heimlich
		if m and m.shown and not ent.RMH_HeimForward and not dmginfo:IsDamageType(DMG_DROWN) then
			return true
		end
		return
	end

	local ply = RagOwner[ent]
	if not ply then return end
	if not (IsValid(ply) and ply:Alive()) then return true end
	local attacker = dmginfo:GetAttacker()
	-- the world and physics knocks (the ragdolls touching the floor or each other) don't count; a prop thrown
	-- by a player does
	if attacker == game.GetWorld() or attacker == ent or attacker == ent.RMH_HeimPartner then return true end
	if dmginfo:IsDamageType(DMG_CRUSH) and not (IsValid(attacker) and attacker:IsPlayer()) then return true end

	local fwd = DamageInfo()
	fwd:SetDamage(dmginfo:GetDamage())
	fwd:SetDamageType(dmginfo:GetDamageType())
	fwd:SetAttacker(attacker)
	fwd:SetInflictor(dmginfo:GetInflictor())
	fwd:SetDamageForce(dmginfo:GetDamageForce())
	fwd:SetDamagePosition(dmginfo:GetDamagePosition())
	fwd:SetMaxDamage(dmginfo:GetMaxDamage())
	if fwd:IsBulletDamage() then
		-- same scaling as a direct hit: headshot multiplier, limb damage, body armour, karma
		local m = ply.RMH_Heimlich
		local info = m and (ent == m.ragA and m.infoA or m.infoV)
		local group = info and NearestHitGroup(ent, info, dmginfo:GetDamagePosition()) or HITGROUP_CHEST
		if ply.SetLastHitGroup then ply:SetLastHitGroup(group) end
		hook.Run("ScalePlayerDamage", ply, group, fwd)
	end

	ply.RMH_HeimForward = true
	ply:TakeDamageInfo(fwd)
	ply.RMH_HeimForward = nil
	return true -- the ragdoll itself takes nothing
end)

-- the two ragdolls of a maneuver never collide with each other (they overlap by design)
hook.Add("ShouldCollide", "RMH_Heimlich", function(a, b)
	if a.RMH_HeimPartner == b then return false end
end)

---------------------------------------------------------------------------------------------------------------
-- Ending early: death, leaving, respawns, round restarts, removed ragdolls
---------------------------------------------------------------------------------------------------------------
hook.Add("DoPlayerDeath", "RMH_Heimlich", function(ply) Abort(ply, "death") end)
hook.Add("PlayerSpawn", "RMH_Heimlich", function(ply) Abort(ply, "spawn") end)
hook.Add("PlayerDisconnected", "RMH_Heimlich", function(ply) Abort(ply, "left") end)
hook.Add("PlayerSilentDeath", "RMH_Heimlich", function(ply) Abort(ply, "death") end)

local function AbortAll()
	for m in pairs(Active) do Finish(m, "round") end
end
hook.Add("PreCleanupMap", "RMH_Heimlich", AbortAll)
hook.Add("TTTPrepareRound", "RMH_Heimlich", AbortAll)

hook.Add("EntityRemoved", "RMH_Heimlich", function(ent)
	local ply = RagOwner[ent]
	if ply then
		RagOwner[ent] = nil
		Abort(ply, "removed")
	end
end)

-- no killbind escape (as in the first version), and no picking up weapons while hidden
hook.Add("CanPlayerSuicide", "RMH_Heimlich", function(ply)
	if ply.RMH_Heimlich then return false end
end)
hook.Add("PlayerCanPickupWeapon", "RMH_Heimlich", function(ply)
	if ply.RMH_Heimlich then return false end
end)
hook.Add("PlayerUse", "RMH_Heimlich", function(ply)
	if ply.RMH_Heimlich then return false end
end)
