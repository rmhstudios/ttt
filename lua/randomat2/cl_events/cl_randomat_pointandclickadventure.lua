-- lua/autorun/client/rdmt_pointandclickadventure_cl.lua
-- CLIENT: listens for the event and freezes view while the NWBool is true

local NET_BEGIN = "PointAndClickAdventureRandomatBegin"
local NET_END   = "PointAndClickAdventureRandomatEnd"

local VIEW_HOOK = "PointAndClickAdventureRandomatViewfreeze"
local freezeAngles

local function ShouldFreeze(ply)
    return IsValid(ply)
        and ply:Alive()
        and not ply:IsSpec()
        and ply:GetNWBool("RdmtPointandClickCannotturnorshoot", false)
end

net.Receive(NET_BEGIN, function()
    hook.Add("InputMouseApply", VIEW_HOOK, function(cmd, x, y, ang)
        local ply = LocalPlayer()
        if not ShouldFreeze(ply) then
            freezeAngles = nil
            return
        end

        if not freezeAngles then
            freezeAngles = Angle(ang.p, ang.y, ang.r)
        end

        cmd:SetViewAngles(freezeAngles)
        return true
    end)
end)

net.Receive(NET_END, function()
    freezeAngles = nil
    hook.Remove("InputMouseApply", VIEW_HOOK)
end)

hook.Add("ShutDown", "PointAndClickAdventureRandomatShutdown", function()
    freezeAngles = nil
    hook.Remove("InputMouseApply", VIEW_HOOK)
end)
