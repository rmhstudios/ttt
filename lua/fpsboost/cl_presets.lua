FPSBoost = FPSBoost or {}

FPSBoost.Presets = {
    { name = "Low", color = Color(231, 76, 60) },
    { name = "Medium", color = Color(241, 196, 15) },
    { name = "High", color = Color(0, 155, 255) },
    { name = "Ultra", color = Color(155, 89, 182) },
}

FPSBoost.Features = {
    {
        label = "Queued materials",
        cvars = { "mat_queue_mode" },
        values = { "2", "2", "2", "2" },
    },
    {
        label = "Threaded rendering",
        cvars = { "r_queued_ropes", "cl_threaded_bone_setup", "r_threaded_particles" },
        values = { "1", "1", "1", "1" },
    },
    {
        label = "Rope antialiasing",
        cvars = { "rope_smooth" },
        values = { "0", "1", "1", "1" },
    },
    {
        label = "3D sky",
        cvars = { "r_3dsky" },
        values = { "0", "1", "1", "1" },
    },
    {
        label = "Detail props",
        cvars = { "r_drawdetailprops" },
        values = { "0", "1", "1", "1" },
    },
    {
        label = "Bloom",
        cvars = { "pp_bloom" },
        values = { "0", "0", "0", "0" },
    },
    {
        label = "Bokeh and DOF",
        cvars = { "pp_bokeh", "pp_dof" },
        values = { "0", "0", "0", "0" },
    },
}

local SNAPSHOT_PATH = "fpsboost/snapshot.json"

FPSBoost.ConVars = {}

local function RememberConVar(name)
    if FPSBoost.ConVars[name] then return end
    local cv = GetConVar(name)
    if cv then
        FPSBoost.ConVars[name] = cv
    end
end

RememberConVar("gmod_mcore_test")

for _, feature in ipairs(FPSBoost.Features) do
    feature.binary = true
    for presetIndex = 1, 4 do
        local value = feature.values[presetIndex]
        if value ~= "0" and value ~= "1" then
            feature.binary = false
        end
    end
    for _, name in ipairs(feature.cvars) do
        RememberConVar(name)
    end
end

function FPSBoost.FeatureText(feature, presetIndex)
    local value = feature.values[presetIndex]
    if feature.binary then
        if value == "1" then return "On" end
        return "Off"
    end
    return value
end

function FPSBoost.VisibleFeatures()
    local visible = {}
    for _, feature in ipairs(FPSBoost.Features) do
        for _, name in ipairs(feature.cvars) do
            if FPSBoost.ConVars[name] then
                visible[#visible + 1] = feature
                break
            end
        end
    end
    return visible
end

local function LoadSnapshot()
    if FPSBoost.Snapshot then return end
    if not file.Exists(SNAPSHOT_PATH, "DATA") then return end
    local parsed = util.JSONToTable(file.Read(SNAPSHOT_PATH, "DATA") or "")
    if istable(parsed) and next(parsed) ~= nil then
        FPSBoost.Snapshot = parsed
    end
end

local function CaptureSnapshot()
    if FPSBoost.Snapshot then return end
    LoadSnapshot()
    if FPSBoost.Snapshot then return end

    local snap = {}
    for name, cv in pairs(FPSBoost.ConVars) do
        snap[name] = cv:GetString()
    end

    FPSBoost.Snapshot = snap
    file.CreateDir("fpsboost")
    file.Write(SNAPSHOT_PATH, util.TableToJSON(snap, false))
end

local BLOCKED = {
    mat_picmip = true,
    r_rootlod = true,
    r_shadowrendertotexture = true,
    r_waterforceexpensive = true,
}

local function WriteManaged(name, value)
    if BLOCKED[name] then return end
    if not FPSBoost.ConVars[name] then
        RememberConVar(name)
    end
    if not FPSBoost.ConVars[name] then return end
    RunConsoleCommand(name, value)
end

function FPSBoost.Apply(presetIndex)
    local preset = FPSBoost.Presets[presetIndex]
    if not preset then return end

    CaptureSnapshot()

    for _, feature in ipairs(FPSBoost.Features) do
        local value = feature.values[presetIndex]
        for _, name in ipairs(feature.cvars) do
            WriteManaged(name, value)
        end
    end

    RunConsoleCommand("fpsboost_active", tostring(presetIndex))
    FPSBoost.Status = "Applied " .. preset.name .. " Preset"
    FPSBoost.StatusAt = CurTime()
    print("[FPS Booster] Applied " .. preset.name .. " Preset")
end

function FPSBoost.Restore()
    LoadSnapshot()
    if not FPSBoost.Snapshot then
        FPSBoost.Status = "No saved settings to restore"
        FPSBoost.StatusAt = nil
        print("[FPS Booster] No saved settings to restore")
        return false
    end

    for name, value in pairs(FPSBoost.Snapshot) do
        WriteManaged(name, tostring(value))
    end

    RunConsoleCommand("fpsboost_active", "0")
    if FPSBoost.SyncMcoreCheckbox then
        FPSBoost.SyncMcoreCheckbox(FPSBoost.Snapshot["gmod_mcore_test"])
    end
    FPSBoost.Status = "Restored previous settings"
    FPSBoost.StatusAt = nil
    print("[FPS Booster] Restored previous settings")
    return true
end

function FPSBoost.SetMcore(enabled)
    if not FPSBoost.ConVars["gmod_mcore_test"] then return end
    CaptureSnapshot()
    WriteManaged("gmod_mcore_test", enabled and "1" or "0")
end

LoadSnapshot()
