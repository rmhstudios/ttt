-- Defib v2 (revision 20170303)

-- This code is copyright (c) 2016-2017 all rights reserved - "Vadim" @ jmwparq@gmail.com
-- (Re)sale of this code and/or products containing part of this code is strictly prohibited
-- Exclusive rights to usage of this product in "Trouble in Terrorist Town" are given to:
-- - The Garry's Mod community

AddCSLuaFile()

local hook = hook
local IsValid = IsValid
local math = math
local net = net
local player = player
local surface = surface
local string = string
local timer = timer
local util = util

SWEP.HoldType = "pistol"
SWEP.LimitedStock = true

if CLIENT then
    SWEP.PrintName = "Patient Confidentiality Defibrillator"
    SWEP.Slot = 7

    SWEP.ViewModelFOV = 54
    SWEP.DrawCrosshair = false
    SWEP.ViewModelFlip = false

    SWEP.EquipMenuData = {
        type = "item_weapon",
        desc = "Revives a dead player."
    }

    SWEP.Icon = "vgui/ttt/icon_meddefib"
end

SWEP.Base = "weapon_tttbase"
SWEP.Category = WEAPON_EQUIP2

SWEP.Primary.Recoil = 0
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 1
SWEP.Primary.Ammo = "none"

SWEP.Secondary.Recoil = 0
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Delay = 1.25

SWEP.AllowDrop = false

-- settings
local maxdist = 64
local success = 100
local mutateok = 0
local mutatemax = 0

local mutate = {
    ["models/props_junk/watermelon01.mdl"] = true,
    ["models/props/cs_italy/orange.mdl"] = true,
    ["models/props/cs_italy/bananna.mdl"] = true,
    ["models/props/cs_italy/bananna_bunch.mdl"] = true
}

local beep = Sound("buttons/button17.wav")
local hum = Sound("items/nvg_on.wav")
local zap = Sound("ambient/energy/zap7.wav")
local revived = Sound("items/smallmedkit1.wav")

SWEP.Kind = WEAPON_EQUIP2

SWEP.UseHands = true
SWEP.ViewModel = "models/weapons/cstrike/c_c4.mdl"
SWEP.WorldModel = "models/weapons/w_c4.mdl"

SWEP.AutoSpawnable = false
SWEP.NoSights = true

local DEFIB_IDLE = 0
local DEFIB_BUSY = 1
local DEFIB_ERROR = 2


if CLIENT then
    function SWEP:Initialize()
        -- RMH: the translated help strings only exist in Custom Roles' language files
        if CR_VERSION then
            self:AddHUDHelp("defibrillator_help_pri", "defibrillator_help_sec", true)
        else
            self:AddHUDHelp("Hold primary fire on a body to revive that player", nil, false)
        end
        return self.BaseClass.Initialize(self)
    end
end

-- RMH: the Paramedic convars only exist in Custom Roles; fall back to CR's defaults elsewhere
local function ParamedicConVarInt(name, default)
    local cv = GetConVar(name)
    return cv and cv:GetInt() or default
end
local function ParamedicConVarBool(name, default)
    local cv = GetConVar(name)
    if not cv then return default end
    return cv:GetBool()
end

function SWEP:SetupDataTables()
    self:NetworkVar("Int", 0, "State")
    self:NetworkVar("Int", 1, "ChargeTime")
    self:NetworkVar("Float", 0, "Begin")
    self:NetworkVar("String", 0, "Message")

    if SERVER then
        self:SetChargeTime(ParamedicConVarInt("ttt_paramedic_defib_time", 8))
    end
end

function SWEP:OnDrop()
    self:Remove()
end

if SERVER then

    util.AddNetworkString("TTT_Paramedic_Revived")

    local function validbody(body)
        return CORPSE.GetPlayerNick(body, false) ~= false
    end

    local function bodyply(body)
        local ply

        if body.sid64 then
            ply = player.GetBySteamID64(body.sid64)
        elseif body.sid == "BOT" then
            -- RMH: player.GetByUniqueID is deprecated; fall back to a manual lookup if it is ever removed
            if player.GetByUniqueID then
                ply = player.GetByUniqueID(body.uqid)
            else
                for _, p in player.Iterator() do
                    if p:UniqueID() == body.uqid then ply = p break end
                end
            end
        else
            ply = player.GetBySteamID(body.sid)
        end

        if not IsValid(ply) then return false end

        return ply
    end

    function SWEP:Reset()
        self:SetState(DEFIB_IDLE)
        self:SetBegin(-1)
        self:SetMessage('')
        self.Target = nil
    end

    function SWEP:Error(msg)
        self:SetState(DEFIB_ERROR)
        self:SetBegin(CurTime())
        self:SetMessage(msg)

        local owner = self:GetOwner()
        if IsValid(owner) then owner:EmitSound(beep, 60, 50, 1) end
        self.Target = nil

        timer.Simple(3 * 0.75, function()
            if IsValid(self) then self:Reset() end
        end)
    end

    function SWEP:DoRespawnFailure()
        local phys = IsValid(self.Target) and self.Target:GetPhysicsObjectNum(self.Bone or 0) or nil

        if IsValid(phys) then
            phys:ApplyForceCenter(Vector(0, 0, 4096))
        end

        self:Error("ATTEMPT FAILED TRY AGAIN")
    end

    function SWEP:DoRespawn(body)
        local ply = bodyply(body)
        if not IsPlayer(ply) or (ply:Alive() and not ply:IsSpec()) then
            self:DoRespawnFailure()
            return
        end

        local credits = CORPSE.GetCredits(body, 0) or 0

        net.Start("TTT_Paramedic_Revived")
        net.WriteBool(true)
        net.Send(ply)

        local owner = self:GetOwner()
        hook.Call("TTTPlayerRoleChangedByItem", nil, owner, ply, self)
        local old_role = ply:GetRole()

        ply:SpawnForRound(true)
        ply:SetCredits(credits)
        ply:SetPos(self.Location or body:GetPos())
        ply:SetEyeAngles(Angle(0, body:GetAngles().y, 0))
        -- RMH: CR-only player functions replaced with the Randomat helpers (work on CR, vanilla TTT and Town of
        -- Terror), and role changes go through Randomat:SetRole so non-CR clients/role hooks are synced
        if ParamedicConVarBool("ttt_paramedic_defib_as_innocent", false) then
            if old_role ~= ROLE_INNOCENT then Randomat:SetRole(ply, ROLE_INNOCENT) end
            Randomat:StripRoleWeapons(ply)
        elseif Randomat:IsDetectiveLike(ply) then
            if Randomat:IsInnocentTeam(ply) then
                Randomat:SetRole(ply, ROLE_INNOCENT)
            elseif Randomat:IsTraitorTeam(ply) then
                Randomat:SetRole(ply, ROLE_TRAITOR)
            end
            Randomat:StripRoleWeapons(ply)
        end
        ply:PrintMessage(HUD_PRINTCENTER, "You have been revived!")
        if SetRoleHealth then SetRoleHealth(ply) end

        SafeRemoveEntity(body)

        SendFullStateUpdate()

        if IsValid(owner) then owner:ConCommand("lastinv") end
        self:Reset()
        self:Remove()
    end

    function SWEP:Defib()
        -- RMH: the body can disappear during the charge
        if not IsValid(self.Target) then
            self:Error("INVALID TARGET")
            return
        end
        sound.Play(zap, self.Target:GetPos(), 75, math.random(95, 105), 1)

        if math.random(0, 100) > success then
            self:DoRespawnFailure()
            return
        end
        if not IsFirstTimePredicted() then return end

        self:DoRespawn(self.Target)
    end

    function SWEP:Begin(body, bone)
        local ply = bodyply(body)

        if not ply then self:Error("INVALID TARGET") return end

        self:SetState(DEFIB_BUSY)
        self:SetBegin(CurTime())
        self:SetMessage("DEFIBRILLATING " .. string.upper(ply:Nick()))

        self:GetOwner():EmitSound(hum, 75, math.random(98, 102), 1)

        self.Target = body
        self.Bone = bone
    end

    function SWEP:Think()
        if self:GetState() == DEFIB_BUSY then
            local owner = self:GetOwner()
            if not IsValid(owner) or not IsValid(self.Target) then
                self:Error("DEFIBRILLATION ABORTED")
            elseif self:GetBegin() + self:GetChargeTime() <= CurTime() then
                self:Defib()
            elseif not owner:KeyDown(IN_ATTACK) or owner:GetEyeTrace(MASK_SHOT_HULL).Entity ~= self.Target then
                self:Error("DEFIBRILLATION ABORTED")
            end
        end
    end

    function SWEP:PrimaryAttack()
        if self:GetState() ~= DEFIB_IDLE then return end

        local owner = self:GetOwner()
        local tr = owner:GetEyeTrace(MASK_SHOT_HULL)
        local pos = owner:GetPos()

        if tr.HitPos:Distance(pos) > maxdist then return end
        if GetRoundState() ~= ROUND_ACTIVE then return end

        local ent = tr.Entity
        if IsValid(ent) then
            if ent:GetClass() == "prop_physics" and mutate[ent:GetModel()] and mutateok > 0 then
                self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
                ent:EmitSound(zap, 75, math.random(98, 102))
                ent:SetModelScale(math.min(mutatemax, ent:GetModelScale() + 0.25), 1)
            elseif ent:GetClass() == "prop_ragdoll" and validbody(ent) then
                self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
                self.Location = (FindRespawnLocation and FindRespawnLocation(pos)) or pos

                if self.Location then
                    self:Begin(ent, tr.PhysicsBone)
                else
                    self:Error("INSUFFICIENT ROOM")
                    return
                end
            elseif ent:IsPlayer() and ent:IsActive() and Randomat:IsJesterTeam(ent) and not ent:IsFrozen() then
                self:SetNextPrimaryFire(CurTime() + 0.1)
                ent:EmitSound(zap, 100, math.random(98, 102))
                ent:Freeze(true)
                ent:ScreenFade(SCREENFADE.IN, COLOR_WHITE, 1, 10)
                timer.Simple(10, function()
                    if IsValid(ent) then
                        ent:Freeze(false)
                    end
                end)
            end
        end
    end

    function SWEP:Holster()
        self:Reset()
        return true
    end
end

if CLIENT then
    net.Receive("TTT_Paramedic_Revived", function()
        surface.PlaySound(revived)
    end)

    -- RMH: cached colours (the error colour is mutated in place) and a fallback bar when CR's CRHUD is missing
    local COLOR_PROGRESS = Color(0, 255, 0, 155)
    local COLOR_ERROR = Color(200, 0, 0, 155)
    local COLOR_BAR_BG = Color(0, 0, 0, 160)
    local function PaintProgressBar(x, y, w, col, text, progress)
        if CRHUD and CRHUD.PaintProgressBar then
            CRHUD:PaintProgressBar(x, y, w, col, text, progress)
            return
        end
        local h = 20
        local left = x - w / 2
        surface.SetDrawColor(COLOR_BAR_BG)
        surface.DrawRect(left - 2, y - 2, w + 4, h + 4)
        surface.SetDrawColor(col)
        surface.DrawRect(left, y, w * math.Clamp(progress, 0, 1), h)
        draw.SimpleText(text, "TabLarge", x, y + h / 2, COLOR_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function SWEP:DrawHUD()
        local state = self:GetState()
        self.BaseClass.DrawHUD(self)

        if state == DEFIB_IDLE then return end

        local charge = self:GetChargeTime()
        local time = self:GetBegin() + charge

        local x = ScrW() / 2.0
        local y = ScrH() / 2.0

        y = y + (y / 3)

        local w = 255

        if state == DEFIB_BUSY then
            if time < 0 then return end
            local progress = math.min(1, 1 - ((time - CurTime()) / charge))
            PaintProgressBar(x, y, w, COLOR_PROGRESS, self:GetMessage(), progress)
        elseif state == DEFIB_ERROR then
            COLOR_ERROR.r = 200 + math.sin(CurTime() * 32) * 50
            PaintProgressBar(x, y, w, COLOR_ERROR, self:GetMessage(), 1)
        end
    end

    function SWEP:PrimaryAttack() return false end
end

function SWEP:DryFire() return false end