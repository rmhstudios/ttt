local halo = halo

local EntsFindByClass = ents.FindByClass

local EVENT = {}
EVENT.id = "corpsehighlight"

-- RMH: the corpse list is rebuilt at most every 0.5s and the colour is cached, instead of scanning every
-- ragdoll and allocating a table and Color every frame
local HALO_COLOR = Color(0, 255, 0)
local corpses = {}
local next_scan = 0

function EVENT:Begin()
    next_scan = 0
    self:AddHook("PreDrawHalos", function()
        local now = CurTime()
        if now >= next_scan then
            next_scan = now + 0.5
            corpses = {}
            for _, v in ipairs(EntsFindByClass("prop_ragdoll")) do
                if IsValid(CORPSE.GetPlayer(v)) then
                    corpses[#corpses + 1] = v
                end
            end
        end

        if #corpses > 0 then
            halo.Add(corpses, HALO_COLOR, 0, 0, 1, true, true)
        end
    end)
end

function EVENT:End()
    corpses = {}
end

Randomat:register(EVENT)