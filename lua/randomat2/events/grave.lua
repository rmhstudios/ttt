util.AddNetworkString("TTT_Zombified")

local EVENT = {}

EVENT.Title = "RISE FROM YOUR GRAVE"
EVENT.Description = "Causes the dead to rise again as Zombies"
EVENT.id = "grave"
EVENT.Type = {EVENT_TYPE_WEAPON_OVERRIDE, EVENT_TYPE_RESPAWN}
EVENT.Categories = {"deathtrigger", "rolechange", "biased_zombie", "biased", "largeimpact"}

CreateConVar("randomat_grave_health", 30, FCVAR_NONE, "The health that the Zombies respawn with", 10, 100)
CreateConVar("randomat_grave_include_dead", 1, FCVAR_NONE, "Whether to resurrect dead players at the start")

local function ShouldZombify(ply)
    return not ply:Alive() and ply:GetRole() ~= ROLE_ZOMBIE
end

-- RMH: outside Custom Roles ROLE_ZOMBIE is Town of Terror's Infected, whose claws are weapon_inf_claw
local function ZombieClaws()
    if weapons.GetStored("weapon_zom_claws") then return "weapon_zom_claws" end
    return "weapon_inf_claw"
end

local function ZombifyPlayer(ply, skip_missing_corpse)
    ply:SetNWBool("IsZombifying", false)
    if ply.SetInfectedConverting then ply:SetInfectedConverting(false) end

    local body = ply.server_ragdoll or ply:GetRagdollEntity()
    if skip_missing_corpse and not IsValid(body) then return false end

    -- RMH: only Custom Roles clients handle this message
    if CR_VERSION then
        net.Start("TTT_Zombified")
        net.WriteString(ply:Nick())
        net.Broadcast()
    end

    ply:SpawnForRound(true)
    ply:SetCredits(0)
    if CR_VERSION then
        ply:SetRole(ROLE_ZOMBIE)
    else
        Randomat:SetRole(ply, ROLE_ZOMBIE, false) -- RMH: also syncs the role with Town of Terror
    end
    if ply.SetZombiePrime then
        ply:SetZombiePrime(false)
    end
    ply:SetHealth(GetConVar("randomat_grave_health"):GetInt())
    ply:SetMaxHealth(GetConVar("randomat_grave_health"):GetInt())
    ply:StripWeapons()
    local claws = ZombieClaws()
    ply:Give(claws)
    ply:SelectWeapon(claws)
    if IsValid(body) then
        ply:SetEyeAngles(Angle(0, body:GetAngles().y, 0))
        body:Remove()
    end

    return true
end

function EVENT:BeforeEventTrigger(ply, options, ...)
    -- Update this in case the role names have been changed
    self.Description = "Causes the dead to rise again as " .. Randomat:GetRolePluralString(ROLE_ZOMBIE)
end

function EVENT:Begin(filter_class)
    local include_dead = not filter_class and GetConVar("randomat_grave_include_dead"):GetBool()
    if include_dead then
        local zombified = false
        for _, p in ipairs(self:GetDeadPlayers()) do
            if ShouldZombify(p) and not Randomat:IsZombifying(p) then
                zombified = zombified or ZombifyPlayer(p, true)
            end
        end

        -- Don't update everyone if nobody actually changed
        if zombified then
            SendFullStateUpdate()
        end
    end

    self:AddHook("PlayerDeath", function(victim, entity, killer)
        if not IsValid(victim) then return end
        if filter_class and IsValid(killer) and killer:GetClass() ~= filter_class then return end
        if Randomat:IsZombifying(victim) then return end

        if ShouldZombify(victim) then
            victim:SetNWBool("IsZombifying", true)
            -- RMH: Town of Terror's win check counts converting players as alive, so the round does not end
            -- during the conversion delay
            if victim.SetInfectedConverting then victim:SetInfectedConverting(true) end
        end
        timer.Create(victim:SteamID64() .. "RdmtZombieTimer", 0.25, 1, function()
            if not IsValid(victim) then return end
            if ShouldZombify(victim) and GetRoundState() == ROUND_ACTIVE then
                ZombifyPlayer(victim, false)
                SendFullStateUpdate()
            elseif victim.SetInfectedConverting then
                victim:SetInfectedConverting(false)
            end
        end)
    end)

    self:AddHook("TTTStopPlayerRespawning", function(ply)
        if not IsPlayer(ply) then return end
        if ply:Alive() then return end

        if Randomat:IsZombifying(ply) then
            timer.Remove(ply:SteamID64() .. "RdmtZombieTimer")
            ply:SetNWBool("IsZombifying", false)
            if ply.SetInfectedConverting then ply:SetInfectedConverting(false) end
        end
    end)
end

function EVENT:End()
    for _, v in player.Iterator() do
        timer.Remove(v:SteamID64() .. "RdmtZombieTimer")
    end
end

function EVENT:Condition()
    -- Don't do zombies if there is a Mad Scientist because that just makes their job too easy
    if ConVarExists("ttt_madscientist_enabled") then
        for _, p in player.Iterator() do
            if p:GetRole() == ROLE_MADSCIENTIST then
                return false, "A Mad Scientist is alive"
            end
        end
    end
    -- RMH: outside Custom Roles the zombie is Town of Terror's Infected (ROLE_ZOMBIE alias)
    if not CR_VERSION then
        return ROLE_ZOMBIE ~= nil and ROLE_ZOMBIE >= 0, "The Zombie/Infected role does not exist on this server"
    end
    return ConVarExists("ttt_zombie_enabled"), "The Zombie role does not exist on this server"
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"health"}) do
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

    local checks = {}
    for _, v in ipairs({"include_dead"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end
    return sliders, checks
end

Randomat:register(EVENT)