AddCSLuaFile()
-- RMH: resource is a server-only library; calling it at file scope errored on every client, so the katana
-- never registered client-side (missing from the shop, no viewmodel). Content comes from the workshop item.
if SERVER then
	resource.AddFile("sound/weapons/genji/genjidraw.wav")
	resource.AddFile("sound/weapons/katana/katana_swing_miss.wav")
	-- RMH: katana_impact_world1.wav isn't in the pack (the hit uses an HL2 knife sound instead)
end

-- RMH: move speed while the katana is out was a hardcoded 1.75x; now configurable (RMH balance default 1.3x)
local cv_speed = CreateConVar("rmh_katana_speed", "1.3", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Move speed multiplier while holding Genji's Katana", 1, 2)
-- RMH: right-click dash (Swift Strike): a short burst forward that cuts the players it passes through
local cv_dash_cd = CreateConVar("rmh_katana_dash_cooldown", "6", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Seconds for Genji's Katana dash to recharge", 1, 60)
local cv_dash_dist = CreateConVar("rmh_katana_dash_distance", "380", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How far Genji's Katana dash goes (0 = no dash)", 0, 1000)
local cv_dash_dmg = CreateConVar("rmh_katana_dash_damage", "25", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Damage the katana dash does to each player it passes through", 0, 200)
local DASH_SPEED = 1600

SWEP.PrintName = "Genji's Katana"
SWEP.Author = "Rising Darkness"
SWEP.Instructions = "You know the drill!"
SWEP.Category = "Overwatch"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.AdminOnly = false
SWEP.Base = "weapon_tttbase"
SWEP.Kind = WEAPON_EQUIP1
SWEP.AutoSpawnable = false
SWEP.AmmoEnt = ""
SWEP.InLoadoutFor = nil
SWEP.AllowDrop = true
SWEP.IsSilent = false
SWEP.NoSights = false
SWEP.CanBuy = { ROLE_TRAITOR }
SWEP.Icon = "entities/genji_melee"
SWEP.EquipMenuData = {
    type = "Weapon",
    desc = [[Ryūjin no ken wo kurae!]],
}
SWEP.ViewModelFOV = 70
SWEP.ViewModelFlip = false
SWEP.ViewModel = "models/weapons/melee/v_katana.mdl"
SWEP.WorldModel = "models/weapons/w_crowbar.mdl"
SWEP.ShowViewModel = true
SWEP.ShowWorldModel = false
SWEP.ViewModelBoneMods = {
    ["ValveBiped.base"] = {
        scale = Vector(0.009, 0.009, 0.009),
        pos = Vector(0, -0.86, -0.005),
        angle = Angle(0, 0, 0),
    },
    ["ValveBiped.Bip01_L_UpperArm"] = {
        scale = Vector(1, 1, 1),
        pos = Vector(-1.859, -1.543, -2.842),
        angle = Angle(0, 0, 0),
    },
    ["ValveBiped.Bip01_L_Hand"] = {
        scale = Vector(1, 1, 1),
        pos = Vector(-0.389, 0, 0),
        angle = Angle(-8.622, -51.949, 0),
    },
}
SWEP.Slot = 7
SWEP.UseHands = true
SWEP.HoldType = "melee2"
SWEP.FiresUnderwater = true
SWEP.DrawCrosshair = true
SWEP.DrawAmmo = true
SWEP.ReloadSound = Sound("weapons/pistol_reload_scout.wav")
SWEP.CSMuzzleFlashes = true
SWEP.Primary.Sound = Sound("weapons/doom_sniper_smg.wav")
SWEP.Primary.Damage = 10
SWEP.Primary.TakeAmmo = 1
SWEP.Primary.ClipSize = -1
SWEP.Primary.Ammo = "no"
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Spread = 0
SWEP.Primary.NumberofShots = 1
SWEP.Primary.Automatic = true
SWEP.Primary.Recoil = 0
SWEP.Primary.Delay = 0.6
SWEP.Primary.Force = 5
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
SWEP.WElements = {
    ["sword"] = {
        type = "Model",
        model = "models/weapons/melee/w_katana.mdl",
        bone = "ValveBiped.Bip01_R_Hand",
        rel = "",
        pos = Vector(3.719, 1.939, -1.162),
        angle = Angle(180, 180, 0),
        size = Vector(1.016, 1.016, 1.016),
        color = Color(255, 255, 255, 255),
        surpresslightning = false,
        material = "",
        skin = 0,
        bodygroup = {},
    },
}

function SWEP:Initialize()
    self:SetHoldType("melee2")
    if CLIENT then
        self.VElements = table.FullCopy(self.VElements)
        self.WElements = table.FullCopy(self.WElements)
        self.ViewModelBoneMods = table.FullCopy(self.ViewModelBoneMods)
        self:CreateModels(self.VElements)
        self:CreateModels(self.WElements)
        if IsValid(self.Owner) then
            local vm = self.Owner:GetViewModel()
            if IsValid(vm) then
                self:ResetBonePositions(vm)
                if self.ShowViewModel == nil or self.ShowViewModel then
                    vm:SetColor(Color(255, 255, 255, 255))
                else
                    vm:SetColor(Color(255, 255, 255, 1))
                    vm:SetMaterial("Debug/hsv")
                end
            end
        end
    end
end

function SWEP:Deploy()
    self:SendWeaponAnim(ACT_VM_DRAW)
    if IsValid(self.Owner) then
        self.Owner:EmitSound("weapons/genji/genjidraw.wav")
    end
    return true
end

-- RMH: hit registration. The slash used to run from a timer 0.2 s after the click, outside lag compensation,
-- with one thin 14x14x7 hull trace that only reached above eye level: against a moving target (or with any
-- ping) it missed things the player clearly hit. The slash now runs from Think, inside the player's command
-- with lag compensation on, and sweeps a few traces across the blade's arc (line + wider hull).
local SLASH_DELAY = 0.15 -- matches the swing animation
local SLASH_RANGE = 95
local SLASH_HULL = Vector(10, 10, 10)
local SLASH_YAWS = {0, -14, 14, -28, 28}

function SWEP:PrimaryAttack()
    if not IsValid(self) or not IsValid(self.Owner) then
        return
    end
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:EmitSound("weapons/katana/katana_swing_miss.wav")
    self:SendWeaponAnim(ACT_VM_HITCENTER)
    -- RMH: removed SendWeaponAnim(ACT_VM_MISSCENTER) here; v_katana has no such activity, the swing is the
    -- HITCENTER above (two variants, picked at random by the engine)
    self.Owner:SetAnimation(PLAYER_ATTACK1)
    if SERVER then self.SlashAt = CurTime() + SLASH_DELAY end
end

function SWEP:Think()
    if self.BaseClass and self.BaseClass.Think then self.BaseClass.Think(self) end -- weapon_tttbase
    if SERVER and self:GetDashing() and IsValid(self:GetOwner()) then
        self:DashCut(self:GetOwner())
    elseif self.DashFrom then
        self.DashFrom = nil
    end
    if SERVER and self.SlashAt and CurTime() >= self.SlashAt then
        self.SlashAt = nil
        self:Slash()
    end
end

-- first thing the blade meets along one direction: a line trace, then a wider hull for near misses
local function SlashTrace(owner, pos, dir)
    local tr = util.TraceLine({start = pos, endpos = pos + dir * SLASH_RANGE, filter = owner, mask = MASK_SHOT_HULL})
    if IsValid(tr.Entity) then return tr end
    local hull = util.TraceHull({start = pos, endpos = pos + dir * SLASH_RANGE, filter = owner, mask = MASK_SHOT_HULL,
        mins = -SLASH_HULL, maxs = SLASH_HULL})
    if IsValid(hull.Entity) then return hull end
    return tr
end

function SWEP:Slash()
    if not IsValid(self) or not IsValid(self.Owner) then
        return
    end
    local owner = self.Owner
    if not owner:Alive() or owner:GetActiveWeapon() ~= self then return end
    local damagedice = math.Rand(6, 10)
    local pain = self.Primary.Damage * damagedice
    if SERVER then
        owner:LagCompensation(true)
        local pos = owner:GetShootPos()
        local aim = owner:EyeAngles()
        local best, world
        for _, yaw in ipairs(SLASH_YAWS) do
            local ang = Angle(aim.p, aim.y + yaw, 0)
            local tr = SlashTrace(owner, pos, ang:Forward())
            local e = tr.Entity
            if IsValid(e) and (e:IsPlayer() or e:IsNPC()) then
                best = tr
                break
            end
            if not best and IsValid(e) then best = tr end
            if not world and tr.Hit then world = tr end
        end
        owner:LagCompensation(false)

        local slashtrace = best
        local targ = slashtrace and slashtrace.Entity
        if IsValid(targ) then
            local paininfo = DamageInfo()
            paininfo:SetDamage(pain)
            paininfo:SetDamageType(DMG_SLASH)
            paininfo:SetAttacker(owner)
            paininfo:SetInflictor(self)
            paininfo:SetDamagePosition(slashtrace.HitPos)
            paininfo:SetDamageForce(slashtrace.Normal * math.random(1000, 20000))
            if targ:IsPlayer() or targ:IsNPC() then
                owner:EmitSound("weapons/knife/knife_hit1.wav") -- RMH: katana_impact_world1.wav isn't shipped
                if targ:IsPlayer() then
                    targ:ViewPunch(Angle(-10, -20, 0))
                end
                local blood = targ:GetBloodColor()
                if blood and blood >= 0 then
                    local fleshimpact = EffectData()
                    fleshimpact:SetEntity(self)
                    fleshimpact:SetOrigin(slashtrace.HitPos)
                    fleshimpact:SetNormal(-slashtrace.Normal)
                    fleshimpact:SetColor(blood)
                    util.Effect("BloodImpact", fleshimpact)
                end
            end
            targ:DispatchTraceAttack(paininfo, slashtrace, slashtrace.Normal)
        elseif world then
            util.Decal("ManhackCut", world.HitPos + world.HitNormal, world.HitPos - world.HitNormal)
        end
    end
end
---------------------------------------------------------------------------
-- RMH: dash. Predicted on both realms: the weapon's networked vars say when the dash runs, the Move hook below
-- pushes the player, and the server cuts everyone the dash passes through (once each).
---------------------------------------------------------------------------
function SWEP:SetupDataTables()
    if self.BaseClass and self.BaseClass.SetupDataTables then self.BaseClass.SetupDataTables(self) end -- tttbase ironsights
    self:NetworkVar("Bool", 0, "Dashing")
    self:NetworkVar("Float", 0, "DashEnd")
    self:NetworkVar("Float", 1, "DashReady")
    self:NetworkVar("Vector", 0, "DashDir")
end

function SWEP:SecondaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:Alive() then return end
    local dist = cv_dash_dist:GetFloat()
    if dist <= 0 or CurTime() < self:GetDashReady() or self:GetDashing() then return end

    local dir = owner:GetAimVector()
    dir.z = math.Clamp(dir.z, -0.25, 0.35) -- along the ground or a little up, never a dive into fall damage
    dir:Normalize()
    self:SetDashDir(dir)
    self:SetDashing(true)
    self:SetDashEnd(CurTime() + dist / DASH_SPEED)
    self:SetDashReady(CurTime() + cv_dash_cd:GetFloat())
    self:SetNextSecondaryFire(CurTime() + 0.3)
    self.DashHit = {}

    self:SendWeaponAnim(ACT_VM_HITCENTER)
    owner:SetAnimation(PLAYER_ATTACK1)
    if IsFirstTimePredicted() then
        self:EmitSound("weapons/katana/katana_swing_miss.wav", 75, 135)
        if CLIENT then owner:ViewPunch(Angle(-2, 0, 0)) end
    end
end

-- the dash cuts every player the body passes through, once per dash
function SWEP:DashCut(owner)
    local cut = cv_dash_dmg:GetFloat()
    if cut <= 0 then return end
    local hit = self.DashHit or {}
    self.DashHit = hit
    local pos = owner:GetPos()
    local dir = self:GetDashDir()
    local grow = Vector(10, 10, 0)
    local found = {}
    owner:LagCompensation(true)
    util.TraceHull({
        start = self.DashFrom or pos, endpos = pos + dir * 32,
        mins = owner:OBBMins() - grow, maxs = owner:OBBMaxs() + grow,
        mask = MASK_SHOT_HULL, ignoreworld = true,
        filter = function(ent)
            if ent ~= owner and (ent:IsPlayer() or ent:IsNPC()) and not hit[ent] then found[#found + 1] = ent end
            return false -- look through everyone, not just the first
        end,
    })
    owner:LagCompensation(false)
    self.DashFrom = pos
    for _, ent in ipairs(found) do
        if IsValid(ent) and (not ent:IsPlayer() or ent:Alive()) then
            hit[ent] = true
            local dmg = DamageInfo()
            dmg:SetDamage(cut)
            dmg:SetDamageType(DMG_SLASH)
            dmg:SetAttacker(owner)
            dmg:SetInflictor(self)
            dmg:SetDamagePosition(ent:WorldSpaceCenter())
            dmg:SetDamageForce(dir * 8000)
            ent:TakeDamageInfo(dmg)
            ent:EmitSound("weapons/knife/knife_hit1.wav")
            if ent:IsPlayer() then ent:ViewPunch(Angle(-8, 12, 0)) end
        end
    end
end

-- a dash can't be cut short by switching weapons (it would leave the player flying at dash speed)
function SWEP:Reload() end
function SWEP:Holster()
    if self:GetDashing() and IsValid(self:GetOwner()) and self:GetOwner():Alive() then return false end
    if CLIENT and IsValid(self.Owner) then
        local vm = self.Owner:GetViewModel()
        if IsValid(vm) then
            self:ResetBonePositions(vm)
        end
    end
    return true
end

function SWEP:OnRemove()
    -- RMH: only switch away if the katana was actually in our hands (it switched weapons on every round reset)
    if CLIENT and IsValid(self.Owner) and self.Owner == LocalPlayer() and self.Owner:Alive()
        and self.Owner:GetActiveWeapon() == self then
        RunConsoleCommand("lastinv")
    end
end

if CLIENT then
    SWEP.vRenderOrder = nil
    function SWEP:ViewModelDrawn()
        local vm = self.Owner:GetViewModel()
        if not IsValid(vm) then
            return
        end
        if not self.VElements then
            return
        end
        self:UpdateBonePositions(vm)
        if not self.vRenderOrder then
            -- we build a render order because sprites need to be drawn after models
            self.vRenderOrder = {}
            for k, v in pairs(self.VElements) do
                if v.type == "Model" then
                    table.insert(self.vRenderOrder, 1, k)
                elseif v.type == "Sprite" or v.type == "Quad" then
                    table.insert(self.vRenderOrder, k)
                end
            end
        end
        for k, name in ipairs(self.vRenderOrder) do
            local v = self.VElements[name]
            if not v then
                self.vRenderOrder = nil
                break
            end
            if v.hide then
                continue
            end
            local model = v.modelEnt
            local sprite = v.spriteMaterial
            if not v.bone then
                continue
            end
            local pos, ang = self:GetBoneOrientation(self.VElements, v, vm)
            if not pos then
                continue
            end
            if v.type == "Model" and IsValid(model) then
                model:SetPos(
                    pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
                )
                ang:RotateAroundAxis(ang:Up(), v.angle.y)
                ang:RotateAroundAxis(ang:Right(), v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)
                model:SetAngles(ang)
                --model:SetModelScale(v.size)
                local matrix = Matrix()
                matrix:Scale(v.size)
                model:EnableMatrix("RenderMultiply", matrix)
                if v.material == "" then
                    model:SetMaterial("")
                elseif model:GetMaterial() ~= v.material then
                    model:SetMaterial(v.material)
                end
                if v.skin and v.skin ~= model:GetSkin() then
                    model:SetSkin(v.skin)
                end
                if v.bodygroup then
                    for k, v in pairs(v.bodygroup) do
                        if model:GetBodygroup(k) ~= v then
                            model:SetBodygroup(k, v)
                        end
                    end
                end
                if v.surpresslightning then
                    render.SuppressEngineLighting(true)
                end
                render.SetColorModulation(v.color.r / 255, v.color.g / 255, v.color.b / 255)
                render.SetBlend(v.color.a / 255)
                model:DrawModel()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
                if v.surpresslightning then
                    render.SuppressEngineLighting(false)
                end
            elseif v.type == "Sprite" and sprite then
                local drawpos = pos
                    + ang:Forward() * v.pos.x
                    + ang:Right() * v.pos.y
                    + ang:Up() * v.pos.z
                render.SetMaterial(sprite)
                render.DrawSprite(drawpos, v.size.x, v.size.y, v.color)
            elseif v.type == "Quad" and v.draw_func then
                local drawpos = pos
                    + ang:Forward() * v.pos.x
                    + ang:Right() * v.pos.y
                    + ang:Up() * v.pos.z
                ang:RotateAroundAxis(ang:Up(), v.angle.y)
                ang:RotateAroundAxis(ang:Right(), v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)
                cam.Start3D2D(drawpos, ang, v.size)
                v.draw_func(self)
                cam.End3D2D()
            end
        end
    end
    SWEP.wRenderOrder = nil
    function SWEP:DrawWorldModel()
        if self.ShowWorldModel == nil or self.ShowWorldModel then
            self:DrawModel()
        end
        if not self.WElements then
            return
        end
        if not self.wRenderOrder then
            self.wRenderOrder = {}
            for k, v in pairs(self.WElements) do
                if v.type == "Model" then
                    table.insert(self.wRenderOrder, 1, k)
                elseif v.type == "Sprite" or v.type == "Quad" then
                    table.insert(self.wRenderOrder, k)
                end
            end
        end
        local bone_ent -- RMH: was an accidental global
        if IsValid(self.Owner) then
            bone_ent = self.Owner
        else
            -- when the weapon is dropped
            bone_ent = self
        end
        for k, name in pairs(self.wRenderOrder) do
            local v = self.WElements[name]
            if not v then
                self.wRenderOrder = nil
                break
            end
            if v.hide then
                continue
            end
            local pos, ang
            if v.bone then
                pos, ang = self:GetBoneOrientation(self.WElements, v, bone_ent)
            else
                pos, ang =
                    self:GetBoneOrientation(self.WElements, v, bone_ent, "ValveBiped.Bip01_R_Hand")
            end
            if not pos then
                continue
            end
            local model = v.modelEnt
            local sprite = v.spriteMaterial
            if v.type == "Model" and IsValid(model) then
                model:SetPos(
                    pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
                )
                ang:RotateAroundAxis(ang:Up(), v.angle.y)
                ang:RotateAroundAxis(ang:Right(), v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)
                model:SetAngles(ang)
                --model:SetModelScale(v.size)
                local matrix = Matrix()
                matrix:Scale(v.size)
                model:EnableMatrix("RenderMultiply", matrix)
                if v.material == "" then
                    model:SetMaterial("")
                elseif model:GetMaterial() ~= v.material then
                    model:SetMaterial(v.material)
                end
                if v.skin and v.skin ~= model:GetSkin() then
                    model:SetSkin(v.skin)
                end
                if v.bodygroup then
                    for k, v in pairs(v.bodygroup) do
                        if model:GetBodygroup(k) ~= v then
                            model:SetBodygroup(k, v)
                        end
                    end
                end
                if v.surpresslightning then
                    render.SuppressEngineLighting(true)
                end
                render.SetColorModulation(v.color.r / 255, v.color.g / 255, v.color.b / 255)
                render.SetBlend(v.color.a / 255)
                model:DrawModel()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
                if v.surpresslightning then
                    render.SuppressEngineLighting(false)
                end
            elseif v.type == "Sprite" and sprite then
                local drawpos = pos
                    + ang:Forward() * v.pos.x
                    + ang:Right() * v.pos.y
                    + ang:Up() * v.pos.z
                render.SetMaterial(sprite)
                render.DrawSprite(drawpos, v.size.x, v.size.y, v.color)
            elseif v.type == "Quad" and v.draw_func then
                local drawpos = pos
                    + ang:Forward() * v.pos.x
                    + ang:Right() * v.pos.y
                    + ang:Up() * v.pos.z
                ang:RotateAroundAxis(ang:Up(), v.angle.y)
                ang:RotateAroundAxis(ang:Right(), v.angle.p)
                ang:RotateAroundAxis(ang:Forward(), v.angle.r)
                cam.Start3D2D(drawpos, ang, v.size)
                v.draw_func(self)
                cam.End3D2D()
            end
        end
    end
    function SWEP:GetBoneOrientation(basetab, tab, ent, bone_override)
        local bone, pos, ang
        if tab.rel and tab.rel ~= "" then
            local v = basetab[tab.rel]
            if not v then
                return
            end
            -- Technically, if there exists an element with the same name as a bone
            -- you can get in an infinite loop. Let's just hope nobody's that stupid.
            pos, ang = self:GetBoneOrientation(basetab, v, ent)
            if not pos then
                return
            end
            pos = pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
            ang:RotateAroundAxis(ang:Up(), v.angle.y)
            ang:RotateAroundAxis(ang:Right(), v.angle.p)
            ang:RotateAroundAxis(ang:Forward(), v.angle.r)
        else
            bone = ent:LookupBone(bone_override or tab.bone)
            if not bone then
                return
            end
            pos, ang = Vector(0, 0, 0), Angle(0, 0, 0)
            local m = ent:GetBoneMatrix(bone)
            if m then
                pos, ang = m:GetTranslation(), m:GetAngles()
            end
            if
                IsValid(self.Owner)
                and self.Owner:IsPlayer()
                and ent == self.Owner:GetViewModel()
                and self.ViewModelFlip
            then
                ang.r = -ang.r -- Fixes mirrored models
            end
        end
        return pos, ang
    end
    function SWEP:CreateModels(tab)
        if not tab then
            return
        end
        -- Create the clientside models here because Garry says we can't do it in the render hook
        for k, v in pairs(tab) do
            if
                v.type == "Model"
                and v.model
                and v.model ~= ""
                and (not IsValid(v.modelEnt) or v.createdModel ~= v.model)
                and string.find(v.model, ".mdl")
                and file.Exists(v.model, "GAME")
            then
                v.modelEnt = ClientsideModel(v.model, RENDER_GROUP_VIEW_MODEL_OPAQUE)
                if IsValid(v.modelEnt) then
                    v.modelEnt:SetPos(self:GetPos())
                    v.modelEnt:SetAngles(self:GetAngles())
                    v.modelEnt:SetParent(self)
                    v.modelEnt:SetNoDraw(true)
                    v.createdModel = v.model
                else
                    v.modelEnt = nil
                end
            elseif
                v.type == "Sprite"
                and v.sprite
                and v.sprite ~= ""
                and (not v.spriteMaterial or v.createdSprite ~= v.sprite)
                and file.Exists("materials/" .. v.sprite .. ".vmt", "GAME")
            then
                local name = v.sprite .. "-"
                local params = { ["$basetexture"] = v.sprite }
                -- make sure we create a unique name based on the selected options
                local tocheck = { "nocull", "additive", "vertexalpha", "vertexcolor", "ignorez" }
                for i, j in pairs(tocheck) do
                    if v[j] then
                        params["$" .. j] = 1
                        name = name .. "1"
                    else
                        name = name .. "0"
                    end
                end
                v.createdSprite = v.sprite
                v.spriteMaterial = CreateMaterial(name, "UnlitGeneric", params)
            end
        end
    end
    local allbones
    local hasGarryFixedBoneScalingYet = false
    function SWEP:UpdateBonePositions(vm)
        if self.ViewModelBoneMods then
            if not vm:GetBoneCount() then
                return
            end
            -- !! WORKAROUND !!
            local loopthrough = self.ViewModelBoneMods
            if not hasGarryFixedBoneScalingYet then
                allbones = {}
                for i = 0, vm:GetBoneCount() - 1 do
                    local bonename = vm:GetBoneName(i)
                    if self.ViewModelBoneMods[bonename] then
                        allbones[bonename] = self.ViewModelBoneMods[bonename]
                    else
                        allbones[bonename] = {
                            scale = Vector(1, 1, 1),
                            pos = Vector(0, 0, 0),
                            angle = Angle(0, 0, 0),
                        }
                    end
                end
                loopthrough = allbones
            end
            -- !! ----------- !!
            for k, v in pairs(loopthrough) do
                local bone = vm:LookupBone(k)
                if not bone then
                    continue
                end
                -- !! WORKAROUND !!
                local s = Vector(v.scale.x, v.scale.y, v.scale.z)
                local p = Vector(v.pos.x, v.pos.y, v.pos.z)
                local ms = Vector(1, 1, 1)
                if not hasGarryFixedBoneScalingYet then
                    local cur = vm:GetBoneParent(bone)
                    while cur >= 0 do
                        local pscale = loopthrough[vm:GetBoneName(cur)].scale
                        ms = ms * pscale
                        cur = vm:GetBoneParent(cur)
                    end
                end
                s = s * ms
                -- !! ----------- !!
                if vm:GetManipulateBoneScale(bone) ~= s then
                    vm:ManipulateBoneScale(bone, s)
                end
                if vm:GetManipulateBoneAngles(bone) ~= v.angle then
                    vm:ManipulateBoneAngles(bone, v.angle)
                end
                if vm:GetManipulateBonePosition(bone) ~= p then
                    vm:ManipulateBonePosition(bone, p)
                end
            end
        else
            self:ResetBonePositions(vm)
        end
    end
    function SWEP:ResetBonePositions(vm)
        if not vm:GetBoneCount() then
            return
        end
        for i = 0, vm:GetBoneCount() - 1 do
            vm:ManipulateBoneScale(i, Vector(1, 1, 1))
            vm:ManipulateBoneAngles(i, Angle(0, 0, 0))
            vm:ManipulateBonePosition(i, Vector(0, 0, 0))
        end
    end
    --	Global utility code
    -- Fully copies the table, meaning all tables inside this table are copied too and so on (normal table.Copy copies only their reference).
    -- Does not copy entities of course, only copies their reference.
    -- WARNING: do not use on tables that contain themselves somewhere down the line or you'll get an infinite loop
    function table.FullCopy(tab)
        if not tab then
            return nil
        end
        local res = {}
        for k, v in pairs(tab) do
            if type(v) == "table" then
                res[k] = table.FullCopy(v) -- recursion ho!
            elseif type(v) == "Vector" then
                res[k] = Vector(v.x, v.y, v.z)
            elseif type(v) == "Angle" then
                res[k] = Angle(v.p, v.y, v.r)
            else
                res[k] = v
            end
        end
        return res
    end
end
local function DashingKatana(ply)
    local wep = ply:GetActiveWeapon()
    if IsValid(wep) and wep:GetClass() == "genji_melee" and wep.GetDashing and wep:GetDashing() then return wep end
end

hook.Add("TTTPlayerSpeedModifier", "genjikatanaspeed", function(ply)
    local wep = ply:GetActiveWeapon()
    if IsValid(wep) and wep:GetClass() == "genji_melee" and not ply.RandomatSuperSpeed then
        return cv_speed:GetFloat()
    end
end)

-- RMH: the dash itself, in the predicted movement (no rubber-banding): dash speed along the dash direction until
-- it ends, then most of that speed is dropped so nobody keeps flying
hook.Add("Move", "RMH_KatanaDash", function(ply, mv)
    local wep = DashingKatana(ply)
    if not wep then return end
    if CurTime() < wep:GetDashEnd() and ply:Alive() then
        mv:SetVelocity(wep:GetDashDir() * DASH_SPEED)
        -- walking clamps speed to the max speed: raise it for the dash (TTT's GM:Move scales it after this hook)
        mv:SetMaxSpeed(DASH_SPEED * 1.2)
        mv:SetMaxClientSpeed(DASH_SPEED * 1.2)
    else
        wep:SetDashing(false)
        local v = mv:GetVelocity()
        mv:SetVelocity(Vector(v.x * 0.3, v.y * 0.3, math.min(v.z, 0) * 0.3))
    end
end)

-- RMH: recharge bar under the crosshair: shown while the dash recharges, flashes when it is ready again
if CLIENT then
    local function Accent()
        local T = RMHTTT and RMHTTT.Theme
        local ok, c = pcall(function() return T and T.Accent and T.Accent() end)
        return ok and c or Color(120, 200, 255)
    end

    local COL_RECHARGE = Color(200, 200, 200)

    function SWEP:DrawHUD()
        if self.BaseClass and self.BaseClass.DrawHUD then self.BaseClass.DrawHUD(self) end -- tttbase crosshair
        if cv_dash_dist:GetFloat() <= 0 then return end
        local cd = math.max(cv_dash_cd:GetFloat(), 0.1)
        local left = self:GetDashReady() - CurTime()
        local frac = math.Clamp(1 - left / cd, 0, 1)
        local alpha
        if left > 0 then
            alpha = 1
        else
            alpha = math.Clamp(1 - (-left - 0.5) / 0.4, 0, 1) -- stays 0.5 s once full, then fades out
        end
        if alpha <= 0 then return end

        local scale = math.max(ScrH() / 1080, 0.6)
        local w, h = math.floor(64 * scale), math.max(math.floor(5 * scale), 3)
        local x, y = math.floor(ScrW() / 2 - w / 2), math.floor(ScrH() / 2 + 26 * scale)
        surface.SetDrawColor(0, 0, 0, 170 * alpha)
        surface.DrawRect(x - 1, y - 1, w + 2, h + 2)
        local c = left > 0 and COL_RECHARGE or Accent() -- RMH perf: cached colour (read-only here)
        surface.SetDrawColor(c.r, c.g, c.b, 235 * alpha)
        surface.DrawRect(x, y, math.floor(w * frac), h)
    end
end
