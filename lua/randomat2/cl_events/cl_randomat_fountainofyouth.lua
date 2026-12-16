net.Receive("RdmtFountainofyouthMessage", function()
    local imbabySpeaker = net.ReadString()
    chat.AddText( Color( 112, 50, 0 ), imbabySpeaker, ": ", Color( 255, 255, 255 ), ": I'M BABY")
end)

