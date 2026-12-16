FPSBoost = FPSBoost or {}

FPSBoost.DontOpen = CreateClientConVar("fpsboost_dontopen", "0", true, false)
FPSBoost.Active = CreateClientConVar("fpsboost_active", "0", true, false)

include("fpsboost/cl_presets.lua")
include("fpsboost/cl_stats.lua")
include("fpsboost/cl_menu.lua")

hook.Add("InitPostEntity", "FPSBoost_Open", function()
    if FPSBoost.DontOpen:GetBool() then return end
    FPSBoost.OpenMenu()
end)

hook.Add("OnPlayerChat", "FPSBoost_Chat", function(ply, text)
    if ply ~= LocalPlayer() then return end
    text = string.lower(tostring(text or ""))
    text = string.match(text, "^%s*(.-)%s*$") or text

    if text == "/fpsboost" or text == "!fpsboost" then
        FPSBoost.OpenMenu()
		return true
	end

    if text == "/fpsrestore" or text == "!fpsrestore" then
        FPSBoost.Restore()
		return true
	end
end)

concommand.Add("fpsboost", function()
    FPSBoost.OpenMenu()
end)

concommand.Add("fpsboost_restore", function()
    FPSBoost.Restore()
end)

print("[FPS Booster] Loaded. Type /fpsboost to open.")
