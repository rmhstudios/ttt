local EVENT = {}

CreateConVar("randomat_youraisemeup_distance", 75, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The distance between players at which spawning the Lift Grenade will be triggered", 25, 1000)
CreateConVar("randomat_youraisemeup_interval", 20, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The number of seconds between Lift Grenade detonations", 1, 600)

EVENT.Title = "You Raise Me Up"
EVENT.Description = "Drops a Lift Grenade on players who stand near each other"
EVENT.id = "youraisemeup"
EVENT.Categories = {"fun", "smallimpact"}

local playerlastbombtime = {}
local playermoveloc = {}

local function ClearPlayerData(sid)
    if playerlastbombtime[sid] ~= nil then
        playerlastbombtime[sid] = nil
    end
    if playermoveloc[sid] ~= nil then
        playermoveloc[sid] = nil
    end
end

function EVENT:Begin()
    self.RMHActive = true
    self:AddHook("FinishMove", function(ply, mv)
        if ply:Alive() and not ply:IsSpec() then
            playermoveloc[ply:SteamID64()] = ply:GetPos()
        else
            -- RMH: forget dead players' last position (standing where someone died triggered grenades)
            playermoveloc[ply:SteamID64()] = nil
        end
    end)

    local plys = {}
    for _, v in ipairs(player.GetAll()) do
        plys[v:SteamID64()] = v
    end

    local interval = GetConVar("randomat_youraisemeup_interval"):GetInt()
    local distance = GetConVar("randomat_youraisemeup_distance"):GetInt()
    self:AddHook("Think", function()
        for _, v in pairs(plys) do
            local playersid = v:SteamID64()
			if v:IsValid() then
				if v:Alive() and not v:IsSpec() then
					local playerloc = v:GetPos()
					local closesid = nil
					-- Check if this player is within the configurable distance of any other player
					for sid, loc in pairs(playermoveloc) do
						if sid ~= playersid and math.abs(playerloc:Distance(loc)) < distance then
							closesid = sid
							break
						end
					end

					-- If they are, mark the current time for both players
					if closesid ~= nil and (playerlastbombtime[playersid] == nil or (CurTime() - playerlastbombtime[playersid]) > interval) then
						playerlastbombtime[playersid] = CurTime()
						playerlastbombtime[closesid] = CurTime()

						local ent = ents.Create("ttt_liftgren_proj")
						if not IsValid(ent) then return end
						ent:SetPos((playerloc + playermoveloc[closesid]) / 2)
						ent:Spawn()
						ent:SetThrower(v)
						ent:SetDetonateExact(CurTime())

						local phys = ent:GetPhysicsObject()
						if not IsValid(phys) then ent:Remove() return end
					end
				end
            else
                if plys[playersid] ~= nil then
                    plys[playersid] = nil
                end
                ClearPlayerData(playersid)
            end
        end
    end)

    self:AddHook("PlayerSpawn", function(ply)
        local sid = ply:SteamID64()
        -- RMH: keep tracking respawned players (they were dropped from the event for good)
        plys[sid] = ply
        ClearPlayerData(sid)
    end)
end

function EVENT:End()
    -- RMH: End also runs when the event never started; only reset gravity after a real run
    local was_active = self.RMHActive
    self.RMHActive = false
    for _, v in ipairs(player.GetAll()) do
        ClearPlayerData(v:SteamID64())
		if was_active then v:SetGravity(1) end
    end
end

function EVENT:Condition()

  -- Don't run this if there is a Vampire because they won't be able to use their fangs
    for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_VAMPIRE then
            return false
        end
    end

    if weapons.Get("weapon_ttt_liftgren") then
			return true
		else
			return false
	end  
end

function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"interval", "distance"}) do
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