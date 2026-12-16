local originalName
local originalNameExt
local originalNamePlural
local smokedist
local smokeminsize
local smokemaxsize

net.Receive("SewerManBegin", function()

    -- Re-naming the Old Man to the "Sewer Man"
    originalName = ROLE_STRINGS[ROLE_OLDMAN]
    originalNameExt = ROLE_STRINGS_EXT[ROLE_OLDMAN]
    originalNamePlural = ROLE_STRINGS_PLURAL[ROLE_OLDMAN]
    ROLE_STRINGS[ROLE_OLDMAN] = "Sewer Man"
    ROLE_STRINGS_EXT[ROLE_OLDMAN] = "a sewer man"
    ROLE_STRINGS_PLURAL[ROLE_OLDMAN] = "sewer men"
	
end)

net.Receive("RdmtSewermanMessage", function()
    local sewermanMessage = net.ReadString()
    local speaker = net.ReadString()
    chat.AddText( Color( 0, 202, 0 ), speaker, ": ", Color( 255, 255, 255 ), sewermanMessage)
end)

net.Receive("SewerManEnd", function()
    -- Resets the names of roles
    if originalName then
        ROLE_STRINGS[ROLE_OLDMAN] = originalName
        ROLE_STRINGS_EXT[ROLE_OLDMAN] = originalNameExt
        ROLE_STRINGS_PLURAL[ROLE_OLDMAN] = originalNamePlural
    end
end)