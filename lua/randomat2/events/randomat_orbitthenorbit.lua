local EVENT = {}

CreateConVar("randomat_orbitthenorbit_weaponid", "ttt_no_scope_awp", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "ID of the weapon to give")

EVENT.Title = "Orbit then Orbit"
EVENT.ExtDescription = "Gives everyone 360 No Scope AWPs with Realistic Recoil enabled"
EVENT.Description = "These guns have a kick that's out of this world"
EVENT.id = "orbitthenorbit"

EVENT.Type = {EVENT_TYPE_WEAPON_OVERRIDE}

EVENT.Categories = {"item", "rolechange", "fun", "largeimpact", "eventtrigger"}


function EVENT:HandleRoleWeapons(ply)

    local updated = false
    local changing_teams = Randomat:IsMonsterTeam(ply) or Randomat:IsIndependentTeam(ply)

    -- Convert all bad guys to traitors so we don't have to worry about fighting with special weapon replacement logic
    if (Randomat:IsTraitorTeam(ply) and ply:GetRole() ~= ROLE_TRAITOR) or changing_teams then
        Randomat:SetRole(ply, ROLE_TRAITOR)
        updated = true
    elseif Randomat:IsJesterTeam(ply) then
        Randomat:SetRole(ply, ROLE_INNOCENT)
        updated = true
    end

    -- Remove role weapons from anyone on the traitor team now
    if Randomat:IsTraitorTeam(ply) then
        self:StripRoleWeapons(ply)
    end

    return updated, changing_teams
end

function EVENT:Begin()
	local target_event = "recoil"
		timer.Simple(5, function()
			if GetRoundState() ~= ROUND_ACTIVE then return end -- RMH: do not start events after the round ended
			Randomat:SilentTriggerEvent(target_event, self.owner)
	end)

    -- Convert all bad guys to traitors so we don't have to worry about fighting with special weapon replacement logic
    local new_traitors = {}

    for _, v in ipairs(self:GetAlivePlayers()) do
        local _, new_traitor = self:HandleRoleWeapons(v)

        if new_traitor then
            table.insert(new_traitors, v)
        end
    end

    SendFullStateUpdate()
    self:NotifyTeamChange(new_traitors, ROLE_TEAM_TRAITOR)
    table.Empty(new_traitors)

    timer.Create("OrbitthenorbitRoleChangeTimer", 1, 0, function()
        local updated = false

        for _, ply in ipairs(self:GetAlivePlayers()) do
            -- Workaround the case where people can respawn as Zombies while this is running
            updated = updated or self:HandleRoleWeapons(ply)
        end

        -- If anyone's role changed, send the update
        if updated then
            SendFullStateUpdate()
        end
    end)

    -- Continually gives everyone AWPs
    self:AddHook("Think", function()
        local updated = false

        for i, ply in pairs(self:GetAlivePlayers()) do
            local activeWeapon = ply:GetActiveWeapon()

            if #ply:GetWeapons() ~= 1 or (IsValid(activeWeapon) and activeWeapon:GetClass() ~= GetConVar("randomat_orbitthenorbit_weaponid"):GetString()) then
                ply:StripWeapons()
                ply:SetFOV(0, 0.2)
                

                local givenAWP = ply:Give(GetConVar("randomat_orbitthenorbit_weaponid"):GetString())

                if givenAWP then
                    givenAWP.AllowDrop = false
                end
            end

            if IsValid(activeWeapon) and activeWeapon:GetClass() == GetConVar("randomat_orbitthenorbit_weaponid"):GetString() then
                activeWeapon:SetClip1(activeWeapon.Primary.ClipSize)
            end

            -- Workaround the case where people can respawn as Zombies while this is running
            local updatedPly, new_traitor = self:HandleRoleWeapons(ply) -- RMH: were globals
            updated = updated or updatedPly

            if new_traitor then
                table.insert(new_traitors, ply)
            end
        end

        -- If anyone's role changed, send the update
        -- If anyone became a traitor, notify all other traitors
        if updated then
            SendFullStateUpdate()
            self:NotifyTeamChange(new_traitors, ROLE_TEAM_TRAITOR)
            table.Empty(new_traitors)
        end
    end)


    -- Only allows players to pick up AWPs
    self:AddHook("PlayerCanPickupWeapon", function(ply, wep)
        return IsValid(wep) and WEPS.GetClass(wep) == GetConVar("randomat_orbitthenorbit_weaponid"):GetString()
    end)

    -- Prevents players from buying non-passive items
    self:AddHook("TTTCanOrderEquipment", function(ply, id, is_item)
        if not IsValid(ply) then return end

        if not is_item then
            ply:PrintMessage(HUD_PRINTCENTER, "Passive items only!")
            ply:ChatPrint("You can only buy passive items during '" .. Randomat:GetEventTitle(EVENT) .. "'\nYour purchase has been refunded.")

            return false
        end
    end)
end

function EVENT:End()
    timer.Remove("OrbitthenorbitRoleChangeTimer")

    for i, ent in ipairs(ents.FindByClass(GetConVar("randomat_orbitthenorbit_weaponid"):GetString())) do
        ent:Remove()
    end

    
    for i, ply in ipairs(self:GetAlivePlayers()) do
        ply:Give("weapon_zm_improvised")
        ply:Give("weapon_zm_carry")
        ply:Give("weapon_ttt_unarmed")
     end
    
end

function EVENT:Condition()
    return weapons.Get(GetConVar("randomat_orbitthenorbit_weaponid"):GetString()) ~= nil
end

function EVENT:GetConVars()
    local checks = {}

    for _, v in ipairs({"strip"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end

    local textboxes = {}

    for _, v in ipairs({"weaponid"}) do
        local name = "randomat_" .. self.id .. "_" .. v

        if ConVarExists(name) then
            local convar = GetConVar(name)

            table.insert(textboxes, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end

    return sliders, checks, textboxes
end

Randomat:register(EVENT)