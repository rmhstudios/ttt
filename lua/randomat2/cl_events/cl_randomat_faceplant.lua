local function BlockTargetID(ent, client, text, color)
    if not IsValid(ent) then return end

    if ent:GetNWBool("RdmtFaceplantRagdoll", false) then
        return false
    end
end

net.Receive("RdmtFaceplantBegin", function()
    hook.Add("TTTTargetIDRagdollName", "RdmtFaceplantTTTTargetIDRagdollName", BlockTargetID)
    hook.Add("TTTTargetIDEntityHintLabel", "RdmtFaceplantTTTTargetIDEntityHintLabel", BlockTargetID)
    hook.Add("TTTTargetIDPlayerHintText", "RdmtFaceplantTTTTargetIDPlayerHintText", BlockTargetID)
end)

net.Receive("RdmtFaceplantEnd", function()
    hook.Remove("TTTTargetIDRagdollName", "RdmtFaceplantTTTTargetIDRagdollName")
    hook.Remove("TTTTargetIDEntityHintLabel", "RdmtFaceplantTTTTargetIDEntityHintLabel")
    hook.Remove("TTTTargetIDPlayerHintText", "RdmtFaceplantTTTTargetIDPlayerHintText")
end)