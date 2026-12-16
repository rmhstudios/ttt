net.Receive("PaletteSwapRandomatHideNames", function()
    hook.Add("TTTTargetIDPlayerName", "PaletteSwapRandomatHideNames", function(ply, client, text, clr) return false, clr end)
end)

net.Receive("PaletteSwapRandomatEnd", function()
    hook.Remove("TTTTargetIDPlayerName", "PaletteSwapRandomatHideNames")
end)