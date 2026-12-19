local EVENT = {}
EVENT.id = "oursecret"

local function RemoveHook()
    hook.Remove("PreDrawHalos", "RdmtOurSecretHighlight")
end

EVENT.End = RemoveHook

Randomat:register(EVENT)

net.Receive("RdmtOurSecretHaloStart", function()
    local target = net.ReadPlayer()
    local targets = {target} -- RMH perf: built once instead of a new table every frame

    hook.Add("PreDrawHalos", "RdmtOurSecretHighlight", function()
        if not IsValid(target) or not target:Alive() or target:IsSpec() then return end
        local color = Randomat:GetRoleColor(target:GetRole())

        halo.Add(targets, color, 2, 2, 1, true, false)
    end)
end)

net.Receive("RdmtOurSecretHaloEnd", RemoveHook)