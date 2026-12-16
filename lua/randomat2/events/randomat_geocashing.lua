local EVENT = {}

CreateConVar("randomat_geocashing_entid", "ent_credit_printer", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "ID of the credit printer entity to spawn")


EVENT.Title = "Geocashing"
EVENT.Description = "Spawns a Credit Printer somewhere on the map"
EVENT.id = "geocashing"
EVENT.SingleUse = false
EVENT.Categories = {"entityspawn", "item", "smallimpact"}

local function SpawnPrinter(tries)
    -- RMH: give up instead of recursing forever when the entity never gets physics
    tries = tries or 0
    if tries > 10 then return end
    local all_entities = ents.GetAll()
    local spawns = {}
    for _, e in ipairs(all_entities) do
        local entity_class = e:GetClass()
        if (string.StartsWith(entity_class, "weapon_") or string.StartsWith(entity_class, "item_")) and not IsValid(e:GetParent()) then
            table.insert(spawns, e)
        end
    end
	local random_spawn = table.Random(spawns)
    if not IsValid(random_spawn) then return end -- RMH: no weapon/item spawns on this map
    local pos = random_spawn:GetPos()
	
	
	local entname = GetConVar("randomat_geocashing_entid"):GetString()
    local ent = ents.Create(entname)
    if not IsValid(ent) then return end -- RMH: unknown entity class
    ent:SetPos(pos)
    ent:Spawn()
	local phys = ent:GetPhysicsObject()
    if not IsValid(phys) then
		ent:Remove()
		SpawnPrinter(tries + 1)
	end
end

function EVENT:Begin()
    SpawnPrinter()
end

function EVENT:Condition()
    return weapons.Get(GetConVar("randomat_geocashing_entid"):GetString()) ~= nil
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