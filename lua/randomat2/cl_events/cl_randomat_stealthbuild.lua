local function IsPlayerValid(p)
    return IsPlayer(p) and p:Alive() and not p:IsSpec()
end

net.Receive("RdmtStealthBuildBegin", function()
    hook.Add("TTTTargetIDPlayerBlockIcon", "RdmtStealthBuildBlockTargetIcon", function(ply, cli)
        if not IsPlayerValid(cli) or not IsPlayerValid(ply) then return end

        if ply:GetNWBool("RdmtInvisible") then
            return true
        end
    end)

    hook.Add("TTTTargetIDPlayerBlockInfo", "RdmtStealthBuildBlockTargetInfo", function(ply, cli)
        if not IsPlayerValid(cli) or not IsPlayerValid(ply) then return end

        if ply:GetNWBool("RdmtInvisible") then
            return true
        end
    end)
end)

net.Receive("RdmtStealthBuildEnd", function()
    hook.Remove("TTTTargetIDPlayerBlockIcon", "RdmtStealthBuildBlockTargetIcon")
    hook.Remove("TTTTargetIDPlayerBlockInfo", "RdmtStealthBuildBlockTargetInfo")
end)