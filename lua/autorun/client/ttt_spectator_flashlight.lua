-- RMH: when the spectator respawned, PlayerPostThink removed the ProjectedTexture but kept the reference and went
-- on to call SetPos/Update on the removed texture (Lua error every frame, for the rest of the map). References are
-- now cleared on removal and validity-checked; the angle/position vector is reused instead of allocated per frame.
local flashlightOn = false
local offset = Vector()

local function RemoveFlashlight(ply)
    if IsValid(ply.SpectatorFlashlight) then
        ply.SpectatorFlashlight:Remove()
    end

    ply.SpectatorFlashlight = nil
    flashlightOn = false
end

local function IsSpectator(ply)
    if not ply:Alive() then return true end
    if ply.IsSpec and ply:IsSpec() then return true end

    return false
end

hook.Add("PlayerBindPress", "SpectatorFlashlight", function(ply, bind, pressed, code)
    if bind ~= "impulse 100" then return end
    if not IsSpectator(ply) then return end

    if flashlightOn then
        RemoveFlashlight(ply)
    else
        RemoveFlashlight(ply)
        ply.SpectatorFlashlight = ProjectedTexture()
        ply.SpectatorFlashlight:SetTexture("effects/flashlight001")
        ply.SpectatorFlashlight:SetFarZ(600)
        ply.SpectatorFlashlight:SetFOV(70)
        flashlightOn = true
    end
end)

hook.Add("PlayerPostThink", "SpectatorFlashlight", function(ply)
    if not ply.SpectatorFlashlight then return end

    if not IsValid(ply.SpectatorFlashlight) or not IsSpectator(ply) then
        RemoveFlashlight(ply)
        return
    end

    offset:Set(ply:GetForward())
    offset:Mul(20)
    offset:Add(ply:GetPos())
    offset.z = offset.z + 15
    ply.SpectatorFlashlight:SetPos(offset)
    ply.SpectatorFlashlight:SetAngles(ply:EyeAngles())
    ply.SpectatorFlashlight:Update()
end)