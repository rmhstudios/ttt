local EVENT = {}

CreateConVar("randomat_newliftgrenade_timer", 7, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Time between being given new Lift Grenades")

EVENT.Title = "Fly Casting"
EVENT.Description = "Everyone gets unlimited Lift Grenades"
EVENT.id = "flycasting"

EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"item", "smallimpact"}

local weaponid = "weapon_ttt_liftgren"
local purgeTimer = "RandomatFlyCastingPurgeNades"
local giveTimer = "RandomatNewliftgrenTimer"

local function IsOtherNormalGrenade(wep)
    return IsValid(wep)
        and wep:IsWeapon()
        and wep:GetClass() ~= weaponid
        and wep.Kind == WEAPON_NADE
end

local function RemovePlayerNades()
    for _, ply in player.Iterator() do
        local removed = false

        for _, wep in ipairs(ply:GetWeapons()) do
            if IsOtherNormalGrenade(wep) then
                ply:StripWeapon(wep:GetClass())
                removed = true
            end
        end

        if removed then
            ply:SetFOV(0, 0.2)
        end
    end
end

local function RemoveWorldNades()
    -- RMH: was ents.Iterator() over every entity 4x a second; only weapons can be grenades
    for _, ent in ipairs(ents.FindByClass("weapon_*")) do
        if IsOtherNormalGrenade(ent) and not IsValid(ent:GetOwner()) then
            ent:Remove()
        end
    end
end

local function RemoveOtherNades()
    RemovePlayerNades()
    RemoveWorldNades()
end

function EVENT:Begin()
    self.RMHActive = true
    RemoveOtherNades()

    timer.Create(purgeTimer, 0.25, 0, function()
        RemoveOtherNades()
    end)

    timer.Create(giveTimer, GetConVar("randomat_newliftgrenade_timer"):GetInt(), 0, function()
        for _, ply in ipairs(self:GetAlivePlayers()) do
            if not ply:HasWeapon(weaponid) then
                ply:Give(weaponid)
            end
        end
    end)
end

function EVENT:End()
    timer.Remove(purgeTimer)
    timer.Remove(giveTimer)

    -- RMH: End also runs when the event was never started; only reset gravity after a real run
    if not self.RMHActive then return end
    self.RMHActive = false
    for _, v in ipairs(player.GetAll()) do
        v:SetGravity(1)
    end
end

function EVENT:Condition()
    return weapons.Get(weaponid) ~= nil
end

function EVENT:GetConVars()
    local sliders = {}

    for _, v in ipairs({"timer"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end

    return sliders
end

Randomat:register(EVENT)
