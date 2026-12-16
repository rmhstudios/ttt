local EVENT = {}

EVENT.Title = "Period of Mourning"
EVENT.Description = "Gives Detectives extra health, but if they get killed then all Innocents must bow their heads in respect"
EVENT.id = "periodofmourning"
EVENT.Categories = {"biased_traitor", "biased", "deathtrigger", "moderateimpact"}

util.AddNetworkString("MourningRandomatTrigger")
util.AddNetworkString("MourningRandomatTriggerOtherdet")

CreateConVar("randomat_periodofmourning_detectivebonushealth", 50, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Extra health gained by the detective", 1, 200)
CreateConVar("randomat_periodofmourning_deathannounce", 1, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Whether to announce when the detective dies")
CreateConVar("randomat_periodofmourning_mourningtime", 8, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Seconds a player must bow their head in respect for", 1, 15)

function EVENT:Begin(target)
    -- Update this in case the role names have been changed
    EVENT.Description = "Gives " .. Randomat:GetRolePluralString(ROLE_DETECTIVE) .. " extra health, but if they get killed then all " .. Randomat:GetRolePluralString(ROLE_INNOCENT) .. " must bow their heads in respect."

    -- Default to the player passed as a paramter, if there is one
    if not target then
        target = self.owner
    end

    local has_detective = false
    if not IsValid(target) or not target:Alive() or not Randomat:IsGoodDetectiveLike(target) then
        for _, v in ipairs(self:GetAlivePlayers(true)) do
            if Randomat:IsGoodDetectiveLike(v) then
                has_detective = true
                target = v
            end
        end
        if not has_detective then
            target = self.owner
        end
        Randomat:SetRole(target, ROLE_DETECTIVE)
        SendFullStateUpdate()
    end
    target:SetMaxHealth(target:GetMaxHealth() + GetConVar("randomat_periodofmourning_detectivebonushealth"):GetInt())
    target:SetHealth(target:GetMaxHealth())

    local announce = GetConVar("randomat_periodofmourning_deathannounce"):GetBool()
    self:AddHook("PlayerDeath", function(tgt, dmg, ply)
        if IsValid(tgt) and tgt == target then
            if announce then
                self:SmallNotify("The Detective has died.  Please bow your heads in respect.")
            end
            for _, v in ipairs(self:GetAlivePlayers()) do
                if Randomat:IsInnocentTeam(v) then
					if not Randomat:IsGoodDetectiveLike(v) then
						net.Start("MourningRandomatTrigger")
						net.WriteInt(GetConVar("randomat_periodofmourning_mourningtime"):GetInt(), 8)
						net.Send(v)
						v:PrintMessage(HUD_PRINTCENTER, "May the Detective rest in peace.")
					end
					if Randomat:IsGoodDetectiveLike(v) then
						net.Start("MourningRandomatTriggerOtherdet")
						net.WriteInt(GetConVar("randomat_periodofmourning_mourningtime"):GetInt(), 8)
						net.Send(v)
						v:EmitSound("randomat/mendozasound.wav")
					end
                end
            end
        end
    end)
end

function EVENT:Condition()
    local has_detective = false
    for _, v in ipairs(self:GetAlivePlayers()) do
        -- If there is a detraitor or a promoted impersonator, don't run this because it makes their jobs too easy
        if Randomat:IsEvilDetectiveLike(v) then
            return false
        elseif Randomat:IsGoodDetectiveLike(v) then
            has_detective = true
        end
    end

    return has_detective
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"detectivebonushealth", "mourningtime"}) do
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
    for _, v in ipairs({"deathannounce"}) do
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