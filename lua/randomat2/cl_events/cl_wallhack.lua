local halo = halo

local PlayerIterator = player.Iterator

local HALO_COLOR = Color(0, 255, 0)

local EVENT = {}
EVENT.id = "wallhack"

local function IsTargetHighlighted(ply, target)
    return ply.IsTargetHighlighted and ply:IsTargetHighlighted(target)
end

function EVENT:Begin()
    self:AddHook("PreDrawHalos", function()
        -- RMH: halo.Add keeps a reference to the table for this frame, so a fresh table is needed, but the
        -- colour is cached and the list is packed (no holes) so halo rendering never skips entries
        local alivePlys = {}
        for _, v in PlayerIterator() do
            if v:Alive() and not v:IsSpec() and not IsTargetHighlighted(Randomat.Client, v) then
                alivePlys[#alivePlys + 1] = v
            end
        end

        halo.Add(alivePlys, HALO_COLOR, 0, 0, 1, true, true)
    end)
end

Randomat:register(EVENT)