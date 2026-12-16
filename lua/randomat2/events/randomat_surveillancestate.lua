local EVENT = {}

CreateConVar("randomat_surveillancestate_count", 1, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Number of scanners spawned per person", 1, 10)

CreateConVar("randomat_surveillancestate_range", 80, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Distance scanners spawn from the player", 0, 1000)

CreateConVar("randomat_surveillancestate_timer", 15, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "Time between scanner spawns", 1, 600)

EVENT.Title = "Surveillance State"
EVENT.Description = "Spawns annoying scanners around players"
EVENT.id = "surveillancestate"

EVENT.Categories = {"entityspawn", "biased_innocent", "biased", "smallimpact", "fun"}

local function TriggerSurvstate()

	local scannercount = 0
	local playercount = 0
	
	local all_entities = ents.GetAll()
    for _, e in ipairs(all_entities) do
        local entity_class = e:GetClass()
        if string.StartsWith(entity_class, "npc_cscan") then
			scannercount = scannercount + 1
		end
	end

    local plys = {}

    for k, ply in ipairs(player.GetAll()) do
        if not ply:IsSpec() then
            plys[k] = ply
			playercount = playercount + 1
        end
    end
	
	if scannercount < (playercount*2.5) then
		for _, ply in pairs(plys) do
			if ply:Alive() and not ply:IsSpec() then
				if (CLIENT) then return end

				for _ = 1, GetConVar("randomat_surveillancestate_count"):GetInt() do
					local ent = ents.Create("npc_cscanner")
					if not IsValid(ent) then return end
					local sc = GetConVar("randomat_surveillancestate_range"):GetInt()
					ent:SetPos(ply:GetPos() + Vector(math.random(-sc, sc), math.random(-sc, sc), math.random(100, sc)))
					ent:Spawn()
					local phys = ent:GetPhysicsObject()

					if not IsValid(phys) then
						ent:Remove()
						return
					end
				end
			end
		end
	end
end

function EVENT:Begin()
    TriggerSurvstate()
    timer.Create("RdmtScannerSpawnTimer", GetConVar("randomat_surveillancestate_timer"):GetInt(), 0, TriggerSurvstate)
end

function EVENT:End()
    timer.Remove("RdmtScannerSpawnTimer")
end

function EVENT:GetConVars()
    local sliders = {}

    for _, v in ipairs({"count", "range", "timer"}) do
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