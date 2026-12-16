if engine.ActiveGamemode() ~= "terrortown" then return end
local sprayKeyName = "T"
local contextKeyName = "C"
local sprayBinding = input.LookupBinding("impulse 201", true)

if sprayBinding then
    sprayKeyName = string.upper(sprayBinding)
end

local contextBinding = input.LookupBinding("+menu_context", true)

if contextBinding then
    contextKeyName = string.upper(contextBinding)
end

hook.Add("PlayerBindPress", "TTTSpectateOnlyModeAlert", function(ply, bind, _, button)
    local cv = GetConVar("ttt_spectator_mode")
    if IsValid(ply) and cv and ply:IsSpec() and cv:GetBool() then
        if bind == "impulse 201" or (not sprayBinding and button == KEY_T) then
            RunConsoleCommand("ttt_spectator_mode", "0")
            chat.AddText("Spectate-only mode off, you may respawn next round")
        elseif bind == "+menu_context" or (not contextBinding and button == KEY_C) then
            hook.Remove("HUDPaint", "TTTSpectateOnlyModeAlert")
            hook.Remove("PlayerBindPress", "TTTSpectateOnlyModeAlert")
        end
    end
end)

local client
local spectateCvar
-- RMH: built once instead of concatenated every frame; spectateCvar nil-guarded (cvar is created by TTT's cl_init)
local alertText = "Spectate-only mode enabled\nPress '" .. sprayKeyName .. "' to enable respawning, press '" .. contextKeyName .. "' to dismiss"
local height, margin = 50, 20
local width = 530

hook.Add("HUDPaint", "TTTSpectateOnlyModeAlert", function()
    if not client or not client:IsValid() then
        client = LocalPlayer()
    end

    if not spectateCvar then
        spectateCvar = GetConVar("ttt_spectator_mode")
    end

    if not spectateCvar or not IsValid(client) then return end

    if client:IsSpec() and spectateCvar:GetBool() then
        draw.RoundedBox(8, ScrW() / 2 - width / 2, ScrH() - (margin / 2 + height), width, height, COLOR_WHITE)
        draw.DrawText(alertText, "HealthAmmo", ScrW() / 2, ScrH() - (margin / 2 + height), COLOR_BLACK, TEXT_ALIGN_CENTER)
    end
end)