-- RMH: "time" and "current" were accidental globals
local time = 0
local current

net.Receive("MourningRandomatTrigger", function()
    local bowTime = net.ReadInt(8)
    time = CurTime()

    hook.Add("Think", "RandomatBowThink", function()
        if (CurTime() - time) < bowTime then
            current = LocalPlayer():EyeAngles()
            current.p = 90
            LocalPlayer():SetEyeAngles(current)
        else
            hook.Remove("Think", "RandomatBowThink")
        end
    end)

    LocalPlayer():SetNextClientThink(CurTime()) -- Set the next think to run as soon as possible, i.e. the next frame.

    return true -- Apply NextThink call
end)

net.Receive("MourningRandomatTriggerOtherdet", function()
    local bowTime2 = net.ReadInt(8)
    time = CurTime()

    hook.Add("Think", "RandomatWailThink", function()
        if (CurTime() - time) < bowTime2 then
            current = LocalPlayer():EyeAngles()
            current.p = -90
            LocalPlayer():SetEyeAngles(current)
        else
            hook.Remove("Think", "RandomatWailThink")
        end
    end)

    LocalPlayer():SetNextClientThink(CurTime()) -- Set the next think to run as soon as possible, i.e. the next frame.

    return true -- Apply NextThink call
end)