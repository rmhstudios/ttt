AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model("models/weapons/w_grenade.mdl")
ENT.WorldMaterial = "liftgrenade/lift_grenade_w"
ENT.GrenadeLight = Material("sprites/light_glow02_add")
ENT.GrenadeColor = Color(0, 255, 0)

AccessorFunc(ENT, "radius", "Radius", FORCE_NUMBER)

local ZERO_GRAVITY = 0.0001
local SAFE_DESCENT_SPEED = 120
local SAFE_DESCENT_ACCELERATION = 300
local LIFT_NWBOOL = "TTTLiftGrenadeLevitating"

if SERVER then
    CreateConVar(
        "ttt_liftgrenade_liftduration",
        "4.5",
        FCVAR_ARCHIVE,
        "How long players, NPCs and props are lifted by the Lift Grenade",
        0.5,
        10
    )

    CreateConVar(
        "ttt_liftgrenade_liftspeed",
        "251",
        FCVAR_ARCHIVE,
        "How much upward velocity each Lift Grenade hit adds",
        0,
        2000
    )

    CreateConVar(
        "ttt_liftgrenade_safedescent",
        "1",
        FCVAR_ARCHIVE,
        "Whether levitated players are gently lowered after the lift effect expires",
        0,
        1
    )

    _G.TTTLiftGrenadeStates = _G.TTTLiftGrenadeStates or {}
    local liftStates = _G.TTTLiftGrenadeStates

    local function SetPlayerVisualState(ent, state)
        if IsValid(ent) and ent:IsPlayer() then
            ent:SetNWBool(LIFT_NWBOOL, state)
        end
    end

    local function RestoreLiftState(ent)
        local state = liftStates[ent]

        if not state then
            SetPlayerVisualState(ent, false)
            return
        end

        if IsValid(ent) then
            if state.kind == "player" or state.kind == "npc" then
                ent:SetGravity(state.originalGravity or 1)
                SetPlayerVisualState(ent, false)
            elseif state.kind == "physics" then
                local phys = ent:GetPhysicsObject()

                if IsValid(phys) then
                    phys:EnableGravity(state.originalGravityEnabled ~= false)
                end
            end
        end

        liftStates[ent] = nil
    end

    local function ApplyActorLift(ent, duration, liftSpeed)
        local state = liftStates[ent]

        if not state or (state.kind ~= "player" and state.kind ~= "npc") then
            state = {
                kind = ent:IsPlayer() and "player" or "npc",
                originalGravity = ent:GetGravity(),
                expires = 0,
                phase = "lifting"
            }
            liftStates[ent] = state
        end

        state.expires = math.max(state.expires or 0, CurTime() + duration)
        state.phase = "lifting"
        ent:SetGravity(ZERO_GRAVITY)

        if ent:IsPlayer() then
            ent:SetVelocity(Vector(0, 0, liftSpeed))
            SetPlayerVisualState(ent, true)
        else
            local vel = ent:GetVelocity()
            ent:SetLocalVelocity(Vector(vel.x, vel.y, vel.z + liftSpeed))
        end
    end

    local function ApplyPhysicsLift(ent, duration, liftSpeed)
        local phys = ent:GetPhysicsObject()

        if not IsValid(phys) then
            return
        end

        local state = liftStates[ent]

        if not state or state.kind ~= "physics" then
            state = {
                kind = "physics",
                originalGravityEnabled = phys:IsGravityEnabled(),
                expires = 0
            }
            liftStates[ent] = state
        end

        state.expires = math.max(state.expires or 0, CurTime() + duration)
        phys:EnableGravity(false)
        phys:SetVelocity(phys:GetVelocity() + Vector(0, 0, liftSpeed))
        phys:Wake()
    end

    hook.Add("Think", "LiftGrenProj_StateThink", function()
        local now = CurTime()
        local frameTime = FrameTime()

        for ent, state in pairs(liftStates) do
            if not IsValid(ent) then
                liftStates[ent] = nil
            elseif state.kind == "player" then
                if not ent:Alive() or ent:InVehicle() or ent:GetMoveType() == MOVETYPE_NOCLIP then
                    RestoreLiftState(ent)
                elseif state.phase == "lifting" then
                    if now >= state.expires then
                        if GetConVar("ttt_liftgrenade_safedescent"):GetBool() then
                            state.phase = "descending"
                            ent:SetGravity(ZERO_GRAVITY)
                            SetPlayerVisualState(ent, false)
                        else
                            RestoreLiftState(ent)
                        end
                    end
                elseif state.phase == "descending" then
                    if ent:IsOnGround() then
                        RestoreLiftState(ent)
                    else
                        ent:SetGravity(ZERO_GRAVITY)

                        local vel = ent:GetVelocity()
                        local desiredZ = math.Approach(
                            vel.z,
                            -SAFE_DESCENT_SPEED,
                            SAFE_DESCENT_ACCELERATION * frameTime
                        )

                        ent:SetVelocity(Vector(0, 0, desiredZ - vel.z))
                    end
                end
            elseif state.kind == "npc" then
                if now >= state.expires then
                    RestoreLiftState(ent)
                end
            elseif state.kind == "physics" then
                if now >= state.expires then
                    RestoreLiftState(ent)
                end
            else
                liftStates[ent] = nil
            end
        end
    end)

    hook.Add("PlayerDeath", "LiftGrenProj_PlayerDeathCleanup", function(ply)
        RestoreLiftState(ply)
    end)

    hook.Add("PlayerSpawn", "LiftGrenProj_PlayerSpawnCleanup", function(ply)
        RestoreLiftState(ply)
        ply:SetNWBool(LIFT_NWBOOL, false)
    end)

    hook.Add("PlayerDisconnected", "LiftGrenProj_PlayerDisconnectCleanup", function(ply)
        liftStates[ply] = nil
    end)

    hook.Add("EntityRemoved", "LiftGrenProj_EntityRemovedCleanup", function(ent)
        liftStates[ent] = nil
    end)

    local function ClearAllLiftStates()
        local entities = {}

        for ent in pairs(liftStates) do
            entities[#entities + 1] = ent
        end

        for _, ent in ipairs(entities) do
            RestoreLiftState(ent)
        end

        for _, ply in ipairs(player.GetAll()) do
            ply:SetNWBool(LIFT_NWBOOL, false)
        end
    end

    hook.Add("TTTPrepareRound", "LiftGrenProj_PrepareRoundCleanup", ClearAllLiftStates)
    hook.Add("TTTEndRound", "LiftGrenProj_EndRoundCleanup", ClearAllLiftStates)
    hook.Add("PostCleanupMap", "LiftGrenProj_MapCleanup", ClearAllLiftStates)

    function ENT:ApplyLift(ent, duration, liftSpeed)
        if not IsValid(ent) or ent == self then
            return
        end

        if ent:IsPlayer() then
            if ent:Alive() then
                ApplyActorLift(ent, duration, liftSpeed)
            end
        elseif ent:IsNPC() then
            ApplyActorLift(ent, duration, liftSpeed)
        else
            ApplyPhysicsLift(ent, duration, liftSpeed)
        end
    end
end

function ENT:Initialize()
    self:SetModel(self.Model)
    self:SetSubMaterial(0, self.WorldMaterial)
    self:EmitSound("weapons/slam/throw.wav", SNDLVL_100dB)

    if SERVER then
        util.SpriteTrail(
            self,
            0,
            Color(45, 255, 0),
            false,
            25,
            1,
            4,
            1 / (15 + 1) * 0.5,
            "trails/laser.vmt"
        )
    end

    if not self:GetRadius() then
        self:SetRadius(300)
    end

    return self.BaseClass.Initialize(self)
end

if CLIENT then
    function ENT:Draw()
        self:DrawModel()
        render.SetMaterial(self.GrenadeLight)
        render.DrawSprite(self:GetUp() * 4.5 + self:GetPos(), 12.5, 12.5, self.GrenadeColor)
    end

    hook.Add("PreRender", "LiftGrenProj_DynamicLight", function()
        -- RMH (performance): tracked list instead of a full entity scan every frame
        for _, ent in ipairs(RMH_EntsByClass and RMH_EntsByClass("ttt_liftgren_proj") or ents.FindByClass("ttt_liftgren_proj")) do
            if IsValid(ent) then
                local dlight = DynamicLight(ent:EntIndex())

                if dlight then
                    dlight.pos = ent:GetPos()
                    dlight.r = 0
                    dlight.g = 255
                    dlight.b = 0
                    dlight.brightness = 3
                    dlight.Decay = 258
                    dlight.Size = 90
                    dlight.DieTime = CurTime() + 0.1
                    dlight.Style = 0
                end
            end
        end
    end)

    local function FinishLiftEmitter(ply)
        if ply.LiftGrenadeEmitter then
            ply.LiftGrenadeEmitter:Finish()
            ply.LiftGrenadeEmitter = nil
        end

        ply.LiftGrenadeNextPart = nil
    end

    hook.Add("Think", "LiftGrenProj_PlayerWisps", function()
        local client = LocalPlayer()

        if not IsValid(client) then
            return
        end

        local clientPos = client:GetPos()
        local now = CurTime()

        for _, ply in player.Iterator() do -- RMH: no per-frame table allocation
            local active =
                ply ~= client and
                ply:Alive() and
                ply:GetNWBool(LIFT_NWBOOL, false) and
                ply:GetPos():DistToSqr(clientPos) <= 9000000

            if active then
                if not ply.LiftGrenadeEmitter then
                    ply.LiftGrenadeEmitter = ParticleEmitter(ply:GetPos())
                end

                if now >= (ply.LiftGrenadeNextPart or 0) then
                    ply.LiftGrenadeNextPart = now + math.Rand(0.08, 0.12)

                    local offset = Vector(
                        math.Rand(-10, 10),
                        math.Rand(-10, 10),
                        math.Rand(10, 60)
                    )

                    local particle = ply.LiftGrenadeEmitter:Add(
                        "liftgrenade/lift_wisp",
                        ply:LocalToWorld(offset)
                    )

                    if particle then
                        local size = math.Rand(2, 4)

                        particle:SetDieTime(math.Rand(0.3, 0.6))
                        particle:SetStartAlpha(math.Rand(150, 220))
                        particle:SetEndAlpha(0)
                        particle:SetStartSize(size)
                        particle:SetEndSize(size + 1)
                        particle:SetColor(0, 255, 0)
                        particle:SetVelocity(Vector(
                            math.Rand(-8, 8),
                            math.Rand(-8, 8),
                            math.Rand(25, 45)
                        ))
                    end
                end
            else
                FinishLiftEmitter(ply)
            end
        end
    end)

    hook.Add("EntityRemoved", "LiftGrenProj_WispEntityRemoved", function(ent)
        if ent.LiftGrenadeEmitter then
            ent.LiftGrenadeEmitter:Finish()
            ent.LiftGrenadeEmitter = nil
        end
    end)

    hook.Add("ShutDown", "LiftGrenProj_WispShutdown", function()
        for _, ply in ipairs(player.GetAll()) do
            FinishLiftEmitter(ply)
        end
    end)
end

function ENT:Explode(tr)
    if not SERVER then
        return
    end

    self:SetNoDraw(true)
    self:SetSolid(SOLID_NONE)

    tr = tr or {
        Fraction = 1
    }

    if tr.Fraction ~= 1 then
        self:SetPos(tr.HitPos + tr.HitNormal * 0.6)
    end

    local pos = self:GetPos()
    local radius = self:GetRadius() or 180
    local liftDuration = GetConVar("ttt_liftgrenade_liftduration"):GetFloat()
    local liftSpeed = GetConVar("ttt_liftgrenade_liftspeed"):GetFloat()

    for _, ent in ipairs(ents.FindInSphere(pos, radius)) do
        if IsValid(ent) and ent ~= self then
            self:ApplyLift(ent, liftDuration, liftSpeed)
        end
    end

    self:EmitSound("ambient/machines/thumper_hit.wav", SNDLVL_180dB)
    self:EmitSound("npc/vort/health_charge.wav", SNDLVL_140dB)

    local effectData = EffectData()
    effectData:SetOrigin(pos)
    util.Effect("VortDispel", effectData)

    self:Remove()
end

function ENT:PhysicsCollide(colData, collider)
    if colData.Speed > 300 then
        local soundNumber = math.random(3)
        local volumeCalc = math.min(1, colData.Speed / 500)

        self:EmitSound(
            Sound("physics/metal/metal_grenade_impact_hard" .. soundNumber .. ".wav"),
            75,
            100,
            volumeCalc
        )
    end
end
