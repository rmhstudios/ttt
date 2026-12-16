local EVENT = {}

CreateConVar("randomat_shockittome_timer", 7, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Time between being given new Zap Grenades")

EVENT.Title = "Shock It to Me"
EVENT.Description = "Everyone gets unlimited Zap Grenades"
EVENT.id = "shockittome"

EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"item", "smallimpact"}

local weaponid = "weapon_ttt_zapgren"
local purgeTimer = "RandomatShockItToMePurgeNades"
local giveTimer = "RandomatNewZapGrenTimer"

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

local function GiveZapGrenades(event)
    for _, ply in ipairs(event:GetAlivePlayers()) do
        if not ply:HasWeapon(weaponid) then
            ply:Give(weaponid)
        end
    end
end

function EVENT:Begin()
    RemoveOtherNades()
    GiveZapGrenades(self)

    timer.Simple(0.4, function()
        PrintMessage(HUD_PRINTTALK, "NOTE: All non-Zap Grenade grenades are disabled during Shock It to Me.")
    end)

    timer.Create(purgeTimer, 0.25, 0, function()
        RemoveOtherNades()
    end)

    timer.Create(giveTimer, GetConVar("randomat_shockittome_timer"):GetInt(), 0, function()
        GiveZapGrenades(self)
    end)
end

function EVENT:End()
    timer.Remove(purgeTimer)
    timer.Remove(giveTimer)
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
