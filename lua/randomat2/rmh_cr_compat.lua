-- RMH: Custom Roles for TTT (CR) compatibility layer for "TTT Randomat 2.0 for Custom Roles for TTT" and
-- "[TTT] Extra Randomats for TTT Custom Roles" on vanilla TTT + Town of Terror (ToT).
--
-- Loaded FIRST by lua/autorun/_randomat_loader.lua in both realms.
-- * It never sets CR_VERSION (other addons use it to detect the real Custom Roles).
-- * When the real Custom Roles (CR_VERSION) or TTT2 is running, every shim below stays inactive and
--   nothing CR already defines is overwritten.
-- * Autorun runs before the gamemode, so ToT/vanilla role ids do not exist yet here. Only the CR role
--   set tables (TRAITOR_ROLES, JESTER_ROLES, ...) are created now. They compute membership on access
--   from TOT_ROLES, so roles that register later are covered. Everything else is installed on
--   PostGamemodeLoaded / Initialize.
-- * Missing CR roles are -1 (the CR convention; Extra Randomats compares against -1).

Randomat = Randomat or {}
local RC = Randomat.RMHCompat or {}
Randomat.RMHCompat = RC

local TEAM_INNOCENT, TEAM_TRAITOR, TEAM_JESTER, TEAM_INDEPENDENT, TEAM_MONSTER, TEAM_DETECTIVE = 0, 1, 2, 3, 4, 5

function RC.IsRealCR() return CR_VERSION ~= nil end

-- true while the shims are in charge (no real CR, no TTT2)
function RC.Enabled()
    return CR_VERSION == nil and TTT2 == nil
end

-- Sprint hooks (TTTSpeedMultiplier, TTTSprintStaminaPost, ...) are called by CR and by the RMH Sprint bridge
function RC.HasSprintHooks()
    if CR_VERSION then return true end
    if RMHSprint == nil or not isfunction(RMHSprint.BridgeCR) or RMHSprint.BridgeCR() ~= true then return false end
    return not isfunction(RMHSprint.IsActive) or RMHSprint.IsActive() == true
end

local function ToTData(role)
    if type(role) ~= "number" or not istable(TOT_ROLES) then return nil end
    return TOT_ROLES[role]
end
RC.ToTData = ToTData

local CR_TEAM_NAMES = {innocent = TEAM_INNOCENT, traitor = TEAM_TRAITOR, jester = TEAM_JESTER, independent = TEAM_INDEPENDENT, monster = TEAM_MONSTER, detective = TEAM_DETECTIVE}

-- CR team (ROLE_TEAM_* value) of a role id, or nil if the role does not exist.
-- ToT role authors may set ROLE.cr_team = "innocent"|"traitor"|"jester"|"independent"|"monster"|"detective",
-- or the flags is_jester_team / is_monster_team / is_detective_like, to override the defaults.
function RC.RoleTeam(role)
    if type(role) ~= "number" or role < 0 then return nil end
    if role == (ROLE_INNOCENT or 0) then return TEAM_INNOCENT end
    if role == (ROLE_TRAITOR or 1) then return TEAM_TRAITOR end
    if role == (ROLE_DETECTIVE or 2) then return TEAM_DETECTIVE end

    local d = ToTData(role)
    if not d then return nil end
    if isstring(d.cr_team) and CR_TEAM_NAMES[d.cr_team] then return CR_TEAM_NAMES[d.cr_team] end
    if d.is_traitor_team then return TEAM_TRAITOR end
    if d.is_innocent_team then
        if d.is_detective_like then return TEAM_DETECTIVE end
        return TEAM_INNOCENT
    end
    local name = d.name_lower
    -- only real jester-style roles; other neutrals that "do not count for the win" (Executioner) stay independent
    if d.is_jester_team or name == "jester" or name == "swapper" then
        return TEAM_JESTER
    end
    if d.is_monster_team or name == "infected" or name == "zombie" then return TEAM_MONSTER end
    return TEAM_INDEPENDENT
end

-- every existing role id (vanilla + ToT), sorted
function RC.AllRoles()
    local list = {ROLE_INNOCENT or 0, ROLE_TRAITOR or 1, ROLE_DETECTIVE or 2}
    if istable(TOT_ROLES) then
        for id, _ in pairs(TOT_ROLES) do
            if type(id) == "number" and id > 2 then list[#list + 1] = id end
        end
    end
    table.sort(list)
    return list
end

function RC.MaxRole()
    local max = 2
    if istable(TOT_ROLES) then
        for id, _ in pairs(TOT_ROLES) do
            if type(id) == "number" and id > max then max = id end
        end
    end
    return max
end

---------------------------------------------------------------------------
-- CR role set tables. Installed now (autorun) as globals so other addons that index them at runtime
-- (e.g. JESTER_ROLES[role]) work. Membership is computed on access, and real keys are filled on
-- refresh so pairs()/ipairs() also work. The real CR assigns its own tables during gamemode load,
-- which replaces these.
---------------------------------------------------------------------------
local SET_TESTS = {
    TRAITOR_ROLES = function(r, t) return t == TEAM_TRAITOR end,
    INNOCENT_ROLES = function(r, t) return t == TEAM_INNOCENT or t == TEAM_DETECTIVE end,
    DETECTIVE_ROLES = function(r, t) return t == TEAM_DETECTIVE end,
    JESTER_ROLES = function(r, t) return t == TEAM_JESTER end,
    INDEPENDENT_ROLES = function(r, t) return t == TEAM_INDEPENDENT end,
    MONSTER_ROLES = function(r, t) return t == TEAM_MONSTER end,
    DEFAULT_ROLES = function(r, t) return r == (ROLE_INNOCENT or 0) or r == (ROLE_TRAITOR or 1) or r == (ROLE_DETECTIVE or 2) end,
    SHOP_ROLES = function(r, t)
        if r == (ROLE_TRAITOR or 1) or r == (ROLE_DETECTIVE or 2) then return true end
        local d = ToTData(r)
        return d ~= nil and d.has_shop == true
    end,
    DELAYED_SHOP_ROLES = function() return false end
}

RC.Sets = RC.Sets or {}
for name, test in pairs(SET_TESTS) do
    local proxy = RC.Sets[name] or {}
    RC.Sets[name] = proxy
    setmetatable(proxy, {
        __index = function(_, k)
            if type(k) ~= "number" or not RC.Enabled() then return nil end
            return test(k, RC.RoleTeam(k)) or nil
        end
    })
    if _G[name] == nil then _G[name] = proxy end
end

-- proxy tables for per-role strings / colours (late roles resolve through __index)
local function VanillaName(role)
    if role == (ROLE_INNOCENT or 0) then return "Innocent" end
    if role == (ROLE_TRAITOR or 1) then return "Traitor" end
    if role == (ROLE_DETECTIVE or 2) then return "Detective" end
end

function RC.RoleName(role)
    local d = ToTData(role)
    if d and d.name then return d.name end
    return VanillaName(role)
end

local function Plural(name)
    if not name then return nil end
    local low = string.lower(name)
    if string.match(low, "[^aeiou]y$") then return string.sub(name, 1, -2) .. "ies" end
    if string.match(low, "[sxz]$") or string.match(low, "[cs]h$") then return name .. "es" end
    return name .. "s"
end

local function Article(word)
    if string.match(string.lower(word), "^[aeiou]") then return "an " .. word end
    return "a " .. word
end

local STRING_TABLES = {
    ROLE_STRINGS = function(r) return RC.RoleName(r) end,
    ROLE_STRINGS_RAW = function(r)
        local d = ToTData(r)
        if d and d.name_lower then return d.name_lower end
        local n = VanillaName(r)
        return n and string.lower(n) or nil
    end,
    ROLE_STRINGS_PLURAL = function(r) return Plural(RC.RoleName(r)) end,
    ROLE_STRINGS_EXT = function(r)
        local n = RC.RoleName(r)
        return n and Article(string.lower(n)) or nil
    end,
    ROLE_STRINGS_SHORT = function(r)
        local d = ToTData(r)
        local raw = d and d.name_lower or (VanillaName(r) and string.lower(VanillaName(r)))
        return raw and string.sub(raw, 1, 3) or nil
    end,
    ROLE_COLORS = function(r)
        if not RC.RoleName(r) then return nil end
        if RMHTTT and isfunction(RMHTTT.RoleColor) then return RMHTTT.RoleColor(r) end
        local d = ToTData(r)
        return d and d.color or nil
    end
}

RC.Strings = RC.Strings or {}
for name, fn in pairs(STRING_TABLES) do
    local proxy = RC.Strings[name] or {}
    RC.Strings[name] = proxy
    setmetatable(proxy, {
        __index = function(_, k)
            if type(k) ~= "number" or not RC.Enabled() then return nil end
            return fn(k)
        end
    })
end

local function RefreshTable(tbl, fill)
    for k, _ in pairs(tbl) do rawset(tbl, k, nil) end
    for _, r in ipairs(RC.AllRoles()) do
        local v = fill(r)
        if v ~= nil then rawset(tbl, r, v) end
    end
end

-- rebuild the raw contents of every set/string table we own (globals replaced by someone else are left alone)
function RC.Refresh()
    if not RC.Enabled() then return end
    for name, proxy in pairs(RC.Sets) do
        if _G[name] == proxy then
            local test = SET_TESTS[name]
            RefreshTable(proxy, function(r) return test(r, RC.RoleTeam(r)) or nil end)
        end
    end
    for name, proxy in pairs(RC.Strings) do
        if _G[name] == proxy then RefreshTable(proxy, STRING_TABLES[name]) end
    end
    ROLE_MAX = RC.MaxRole()
end

---------------------------------------------------------------------------
-- Role id globals for CR roles that do not exist here (-1) and the historic Randomat aliases.
---------------------------------------------------------------------------
RC.CR_ROLE_NAMES = {
    -- every CR role id Randomat / Extra Randomats reference (ToT/RMH role globals are never touched here)
    "ASSASSIN", "BARRELMIMIC", "BEGGAR", "BODYSNATCHER", "BOXER", "CANNIBAL", "CLOWN", "CUPID", "DEPUTY",
    "DETECTOCLOWN", "DETRAITOR", "DOCTOR", "DRUNK", "FAKER", "GLITCH", "GUESSER", "HERMIT", "HYPNOTIST",
    "IMPERSONATOR", "INFORMANT", "JESTER", "KILLER", "LOOTGOBLIN", "MADSCIENTIST", "MERCENARY", "MINDGOBLIN",
    "OLDMAN", "PALADIN", "PARASITE", "PHANTOM", "QUACK", "RANDOMAN", "REVENGER", "SAPPER", "SPONGE", "SWAPPER",
    "TRICKSTER", "VAMPIRE", "VETERAN", "WHEELBOY", "ZOMBIE"
}

function RC.ApplyRoleGlobals()
    if RC.Enabled() then
        Randomat.MISSING_ROLE = -1
        -- the same aliases Randomat always used, now only for roles that ToT/RMH does not provide itself
        if ROLE_KILLER == nil and ROLE_SERIALKILLER then ROLE_KILLER = ROLE_SERIALKILLER end
        if ROLE_PHANTOM == nil and ROLE_PHOENIX then ROLE_PHANTOM = ROLE_PHOENIX end
        if ROLE_ZOMBIE == nil and ROLE_INFECTED then ROLE_ZOMBIE = ROLE_INFECTED end
        if ROLE_MERCENARY == nil and ROLE_SURVIVALIST then ROLE_MERCENARY = ROLE_SURVIVALIST end
    end
    local missing = Randomat.MISSING_ROLE or -1
    for _, n in ipairs(RC.CR_ROLE_NAMES) do
        local g = "ROLE_" .. n
        if _G[g] == nil then _G[g] = missing end
    end
end

-- true if the role id refers to a role that exists on this server
function RC.RoleExists(role)
    return RC.RoleName(role) ~= nil
end

-- roles whose mechanics need corpses (CR body-dependent roles and their ToT/RMH counterparts).
-- ToT role files can set ROLE.body_dependent = true/false to override.
RC.BODY_DEPENDENT = {bodysnatcher = true, phantom = true, parasite = true, madscientist = true, hypnotist = true,
    paramedic = true, amnesiac = true, janitor = true, medic = true, necromancer = true}

function RC.IsBodyDependentRole(role)
    if role == nil then return false end
    for _, n in ipairs({"BODYSNATCHER", "PHANTOM", "PARASITE", "MADSCIENTIST", "HYPNOTIST", "PARAMEDIC"}) do
        local r = _G["ROLE_" .. n]
        -- ROLE_PHANTOM is aliased to ToT's Phoenix outside CR, which does not need its body
        if r and r >= 0 and r == role and (CR_VERSION or n ~= "PHANTOM") then return true end
    end
    local d = ToTData(role)
    if not d then return false end
    if d.body_dependent ~= nil then return d.body_dependent == true end
    return RC.BODY_DEPENDENT[d.name_lower] == true
end

---------------------------------------------------------------------------
-- Role weapons that must go when a player's role changes
---------------------------------------------------------------------------
RC.ROLE_WEAPONS = {
    -- CR
    "weapon_hyp_brainwash", "weapon_vam_fangs", "weapon_zom_claws", "weapon_kil_knife", "weapon_kil_crowbar",
    "weapon_ttt_wtester",
    -- ToT
    "weapon_sk_knife", "weapon_jes_magnetostick", "weapon_inf_claw", "weapon_inf_primeclaw"
}

-- true if cls is a role weapon (CR/ToT list, RMH weapon_rmh_[itn]_ prefix, or the role's own role_weapons)
function RC.IsRoleWeapon(cls, role)
    if not isstring(cls) then return false end
    for _, c in ipairs(RC.ROLE_WEAPONS) do
        if c == cls then return true end
    end
    if string.match(cls, "^weapon_rmh_[itn]_") then return true end
    local d = role and ToTData(role)
    if d and istable(d.role_weapons) then
        for _, c in ipairs(d.role_weapons) do
            if c == cls then return true end
        end
    end
    return false
end

function RC.StripRoleWeapons(ply)
    if not IsValid(ply) then return end
    for _, cls in ipairs(RC.ROLE_WEAPONS) do
        if ply:HasWeapon(cls) then ply:StripWeapon(cls) end
    end
    -- RMH role weapons (weapon_rmh_i_*, weapon_rmh_t_*, weapon_rmh_n_*)
    for _, wep in ipairs(ply:GetWeapons()) do
        local cls = IsValid(wep) and wep:GetClass() or ""
        if string.match(cls, "^weapon_rmh_[itn]_") then ply:StripWeapon(cls) end
    end
    -- ToT role files may list their own role weapons
    local d = ToTData(ply:GetRole())
    if d and istable(d.role_weapons) then
        for _, cls in ipairs(d.role_weapons) do
            if isstring(cls) and ply:HasWeapon(cls) then ply:StripWeapon(cls) end
        end
    end
end

---------------------------------------------------------------------------
-- Global functions and constants (installed once the gamemode exists)
---------------------------------------------------------------------------
local function DefineIfMissing(tbl, key, value)
    if tbl[key] == nil then tbl[key] = value end
end

local function InstallGlobals()
    DefineIfMissing(_G, "ROLE_TEAM_INNOCENT", TEAM_INNOCENT)
    DefineIfMissing(_G, "ROLE_TEAM_TRAITOR", TEAM_TRAITOR)
    DefineIfMissing(_G, "ROLE_TEAM_JESTER", TEAM_JESTER)
    DefineIfMissing(_G, "ROLE_TEAM_INDEPENDENT", TEAM_INDEPENDENT)
    DefineIfMissing(_G, "ROLE_TEAM_MONSTER", TEAM_MONSTER)
    DefineIfMissing(_G, "ROLE_TEAM_DETECTIVE", TEAM_DETECTIVE)

    for name, proxy in pairs(RC.Strings) do
        DefineIfMissing(_G, name, proxy)
    end

    DefineIfMissing(_G, "GetTeamRoles", function(role_table, excludes)
        local roles = {}
        if not istable(role_table) then return roles end
        for _, r in ipairs(RC.AllRoles()) do
            if role_table[r] and not (istable(excludes) and excludes[r]) then
                roles[#roles + 1] = r
            end
        end
        return roles
    end)

    DefineIfMissing(_G, "GetRoleTeamName", function(role_team)
        if role_team == TEAM_TRAITOR then return "Traitor" end
        if role_team == TEAM_MONSTER then return "Monster" end
        if role_team == TEAM_JESTER then return "Jester" end
        if role_team == TEAM_INDEPENDENT then return "Independent" end
        if role_team == TEAM_DETECTIVE then return "Detective" end
        return "Innocent"
    end)

    -- registered ToT roles can spawn unless their "enabled" convar says otherwise
    DefineIfMissing(util, "CanRoleSpawn", function(role)
        if not RC.RoleExists(role) then return false end
        if role == (ROLE_INNOCENT or 0) or role == (ROLE_TRAITOR or 1) or role == (ROLE_DETECTIVE or 2) then return true end
        local d = ToTData(role)
        local cv = d and d.name_lower and GetConVar("ttt_" .. d.name_lower .. "_enabled")
        if cv then return cv:GetBool() end
        return true
    end)

    DefineIfMissing(_G, "FindRespawnLocation", function(pos) return pos end)

    -- player.* helpers from CR
    DefineIfMissing(player, "GetRoleTeam", function(role, detectives_are_innocent)
        local t = RC.RoleTeam(role)
        if t == TEAM_DETECTIVE and detectives_are_innocent then return TEAM_INNOCENT end
        return t
    end)
    DefineIfMissing(player, "IsRoleLiving", function(role)
        for _, p in player.Iterator() do
            if p:IsTerror() and p:Alive() and p:GetRole() == role then return true end
        end
        return false
    end)
    DefineIfMissing(player, "GetLivingRole", function(role)
        for _, p in player.Iterator() do
            if p:IsTerror() and p:Alive() and p:GetRole() == role then return p end
        end
        return nil
    end)
    DefineIfMissing(player, "GetTeamPlayers", function(role_table, evil_detective_only, alive_only, ignore_func)
        local list = {}
        if not istable(role_table) then return list end
        for _, p in player.Iterator() do
            if role_table[p:GetRole()] and (not alive_only or (p:IsTerror() and p:Alive())) and not (isfunction(ignore_func) and ignore_func(p)) then
                list[#list + 1] = p
            end
        end
        return list
    end)
    -- CR passes a ROLE_TEAM_* value; a role set table is accepted too
    DefineIfMissing(player, "ExecuteAgainstTeamPlayers", function(role_team, detectives_are_innocent, alive_only, callback)
        if not isfunction(callback) then return end
        for _, p in player.Iterator() do
            local member
            if istable(role_team) then
                member = role_team[p:GetRole()] == true
            else
                member = player.GetRoleTeam(p:GetRole(), detectives_are_innocent) == role_team
            end
            if member and (not alive_only or (p:IsTerror() and p:Alive())) then
                callback(p)
            end
        end
    end)
    DefineIfMissing(player, "AreTeamsLiving", function()
        local traitor, innocent, indep, monster, jester = false, false, false, false, false
        for _, p in player.Iterator() do
            if p:IsTerror() and p:Alive() then
                local t = RC.RoleTeam(p:GetRole())
                if t == TEAM_TRAITOR then traitor = true
                elseif t == TEAM_INNOCENT or t == TEAM_DETECTIVE then innocent = true
                elseif t == TEAM_INDEPENDENT then indep = true
                elseif t == TEAM_MONSTER then monster = true
                elseif t == TEAM_JESTER then jester = true end
            end
        end
        return traitor, innocent, indep, monster, jester
    end)

    if SERVER then
        local function RoleHP(ply, key)
            local d = IsValid(ply) and ToTData(ply:GetRole())
            return (d and tonumber(d[key])) or 100
        end
        DefineIfMissing(_G, "SetRoleMaxHealth", function(ply)
            if IsValid(ply) then ply:SetMaxHealth(RoleHP(ply, "max_health")) end
        end)
        DefineIfMissing(_G, "SetRoleStartingHealth", function(ply)
            if IsValid(ply) then ply:SetHealth(RoleHP(ply, "starting_health")) end
        end)
        DefineIfMissing(_G, "SetRoleHealth", function(ply)
            SetRoleMaxHealth(ply)
            SetRoleStartingHealth(ply)
        end)
    end
end

---------------------------------------------------------------------------
-- Player meta functions (only those nobody else defined; ToT already provides the team helpers)
---------------------------------------------------------------------------
local function InstallPlayerMeta()
    local plymeta = FindMetaTable("Player")
    if not plymeta then return end
    local function Def(name, fn) if plymeta[name] == nil then plymeta[name] = fn end end

    Def("GetRoleTeam", function(self, detectives_are_innocent)
        return player.GetRoleTeam(self:GetRole(), detectives_are_innocent)
    end)
    Def("IsInnocentTeam", function(self) return INNOCENT_ROLES[self:GetRole()] == true end)
    Def("IsTraitorTeam", function(self) return TRAITOR_ROLES[self:GetRole()] == true or (self.GetTraitor and self:GetTraitor()) or false end)
    Def("IsJesterTeam", function(self) return JESTER_ROLES[self:GetRole()] == true end)
    Def("IsIndependentTeam", function(self) return INDEPENDENT_ROLES[self:GetRole()] == true end)
    Def("IsMonsterTeam", function(self) return MONSTER_ROLES[self:GetRole()] == true end)
    Def("IsDetectiveTeam", function(self) return DETECTIVE_ROLES[self:GetRole()] == true end)
    Def("IsDetectiveLike", function(self) return DETECTIVE_ROLES[self:GetRole()] == true end)
    Def("IsActiveDetectiveLike", function(self) return self:IsActive() and self:IsDetectiveLike() end)
    Def("IsDetectiveLikePromotable", function() return false end)
    Def("IsShopRole", function(self) return SHOP_ROLES[self:GetRole()] == true end)
    Def("CanUseShop", function(self) return self:IsShopRole() end)
    Def("IsActiveShopRole", function(self) return self:IsActive() and self:IsShopRole() end)
    Def("ShouldActLikeJester", function(self) return self:IsJesterTeam() end)
    Def("ShouldHideJesters", function(self) return not self:IsTraitorTeam() end)
    Def("IsSameTeam", function(self, target)
        if not IsValid(target) or not target:IsPlayer() then return false end
        local r1, r2 = self:GetRole(), target:GetRole()
        if r1 == r2 then return true end
        local t1, t2 = player.GetRoleTeam(r1, true), player.GetRoleTeam(r2, true)
        return t1 ~= nil and t1 == t2 and t1 ~= TEAM_INDEPENDENT and t1 ~= TEAM_JESTER
    end)
    Def("IsRoleActive", function() return false end)
    Def("IsCustom", function(self) return self:GetRole() > 2 end)
    Def("CanLootCredits", function(self, active_only)
        if active_only and not self:IsActive() then return false end
        return self:IsShopRole()
    end)
    Def("IsRespawning", function(self)
        return (self.GetPhoenixRespawning and self:GetPhoenixRespawning()) or (self.GetJesterRespawning and self:GetJesterRespawning()) or false
    end)
    Def("StopRespawning", function() end)
    Def("QueueMessage", function(self, _, message)
        if not isstring(message) then return end
        if SERVER then
            self:PrintMessage(HUD_PRINTTALK, message)
        elseif self == LocalPlayer() then
            chat.AddText(message)
        end
    end)
    Def("HandleDetectiveLikePromotion", function() end)
    Def("MoveRoleState", function() end)
    Def("BeginRoleChecks", function() end)
    Def("StripRoleWeapons", function(self) RC.StripRoleWeapons(self) end)
    if SERVER then
        Def("SetRoleAndBroadcast", function(self, role)
            if Randomat.SetRole then Randomat:SetRole(self, role) else self:SetRole(role) end
        end)
    end
    -- CR zombie == ToT Infected
    Def("IsZombifying", function(self) return self.GetInfectedConverting and self:GetInfectedConverting() or false end)
    Def("IsZombiePrime", function(self) return self.GetInfectedPrime and self:GetInfectedPrime() or false end)
    Def("SetZombiePrime", function(self, b) if self.SetInfectedPrime then self:SetInfectedPrime(b) end end)
    Def("IsZombieAlly", function(self) return RC.RoleTeam(self:GetRole()) == TEAM_MONSTER end)

    -- Is<Role>() / IsActive<Role>() for CR role names, resolved at call time (false for missing roles)
    for _, n in ipairs(RC.CR_ROLE_NAMES) do
        local fname = string.upper(string.sub(n, 1, 1)) .. string.lower(string.sub(n, 2))
        local g = "ROLE_" .. n
        Def("Is" .. fname, function(self)
            local r = _G[g]
            return r ~= nil and r >= 0 and self:GetRole() == r
        end)
        Def("IsActive" .. fname, function(self)
            local r = _G[g]
            return r ~= nil and r >= 0 and self:GetRole() == r and self:IsActive()
        end)
    end
    Def("IsInnocent", function(self) return self:GetRole() == ROLE_INNOCENT end)
    Def("IsActiveInnocent", function(self) return self:GetRole() == ROLE_INNOCENT and self:IsActive() end)
end

local function Install()
    if not RC.Enabled() then return end
    RC.ApplyRoleGlobals()
    InstallGlobals()
    InstallPlayerMeta()
    RC.Refresh()
    RC.Installed = true
end
RC.Install = Install

hook.Add("PostGamemodeLoaded", "RMH_RdmtCRCompat", function()
    if not RC.Enabled() then
        -- RMH: real CR (or TTT2) is running: leave everything to it
        return
    end
    Install()
end)

hook.Add("Initialize", "RMH_RdmtCRCompat", function()
    if not RC.Enabled() then return end
    -- ToT re-runs its player meta setup with timer.Simple(0); install after it so its versions win
    timer.Simple(0.1, Install)
end)

hook.Add("TTTPrepareRound", "RMH_RdmtCRCompat", function()
    if RC.Installed then RC.Refresh() end
end)

-- lua refresh
if GAMEMODE then Install() end
