-- All non-weapon fixes for various mods on the workshop
-- Weapon fixes reside in stig_ttt_weapon_fixes.lua
if engine.ActiveGamemode() ~= "terrortown" then return end

-- Fixes spectators being visible at the start of the round
-- RMH (performance): runs 6 times per prep phase; players already in the right state are skipped instead of being
-- written again (each write is networked, and Fire("alpha") queues an entity input every time).
local SPEC_MAT = "models/effects/vol_light001"
local function FixVisibleSpectators()
    for _, ply in player.Iterator() do
        if ply:IsSpec() then
            if ply:GetNoDraw() and ply:GetMaterial() == SPEC_MAT and ply:GetRenderMode() == RENDERMODE_TRANSALPHA
                and ply:GetColor().a == 0 then continue end
            ply:SetNoDraw(true)
            ply:SetRenderMode(RENDERMODE_TRANSALPHA)
            ply:SetMaterial(SPEC_MAT)

            if SERVER then
                ply:Fire("alpha", 0, 0)
            end
        else
            if not ply:GetNoDraw() and ply:GetMaterial() == "" and ply:GetRenderMode() == RENDERMODE_NORMAL
                and ply:GetColor().a == 255 then continue end
            ply:SetNoDraw(false)
            ply:DrawShadow(true)
            ply:SetMaterial("")
            ply:SetRenderMode(RENDERMODE_NORMAL)

            if SERVER then
                ply:Fire("alpha", 255, 0)
            end
        end
    end
end

-- Fix the weapon quick swap mod erroring when trying to swap a weapon without a SWEP.Primary.ClipMax set
local function FixWeaponQuickSwap()
    -- RMH: weapon_quick_swap.lua now guards ClipMax/StoredAmmo itself; this stays as a harmless second layer.
    -- Fixed: it assigned the GLOBAL `SWEP` (clobbering the weapon-registration global) and indexed a
    -- possibly-nil hook table; also made idempotent.
    local ipe = hook.GetTable()["InitPostEntity"]
    if not (ipe and ipe["WQS.QuickSwapInit"]) then return end
    local SWEP = weapons.GetStored("weapon_base")
    if not (SWEP and SWEP.UseOverride) or SWEP.OldUseOverride then return end
    SWEP.OldUseOverride = SWEP.UseOverride

    function SWEP:UseOverride(...)
        if istable(self.Primary) and not self.Primary.ClipMax then
            self.Primary.ClipMax = -1
        end

        return self:OldUseOverride(...)
    end
end

local firstRound = true

hook.Add("TTTPrepareRound", "StigTTTFixes", function()
    FixVisibleSpectators()
    timer.Simple(0.1, FixVisibleSpectators)

    timer.Create("StigTTTFixesVisibleSpectators", 1, 4, function()
        FixVisibleSpectators()
    end)

    if firstRound then
        FixWeaponQuickSwap()
        firstRound = false
    end
end)

-- Fixes an error with the prone mod, when using a playermodel without a head bone
if CLIENT then
    hook.Add("InitPostEntity", "StigTTTFixes", function()
        local calcViewHooks = hook.GetTable()["CalcView"]
        if not calcViewHooks then return end
        local oldCalcView = calcViewHooks["prone.ViewTransitions"] -- RMH: was a leaked global
        if not oldCalcView then return end

        hook.Add("CalcView", "prone.ViewTransitions", function(ply, ...)
            if not ply:LookupBone("ValveBiped.Bip01_Head1") then return end

            return oldCalcView(ply, ...)
        end)
    end)
end