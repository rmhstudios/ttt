-- RMH: colours cached at file scope instead of being allocated every HUDPaint frame
local RMH_BAR_COLORS = {
    border = Color(255, 255, 255), -- COLOR_WHITE is not defined yet when autorun loads this file
    background = Color(17, 115, 135, 222),
    fill = Color(82, 226, 255, 255)
}
local RMH_TITLE_COLOR = Color(0, 0, 10, 200)

local EVENT = {}
EVENT.id = "smoke"

local smokers = {}
local function ClearState()
    smokers = {}
    hook.Remove("HUDPaint", "RdmtSmokeSignalsUI")
    hook.Remove("Think", "RdmtSmokeSignalsThink")
end

EVENT.End = ClearState

Randomat:register(EVENT)

net.Receive("RdmtSmokeSignalsBegin", function()
    smokers = {}
    hook.Add("HUDPaint", "RdmtSmokeSignalsUI", function()
        local width, height, margin = 200, 25, 20
        local x = ScrW() / 2 - width / 2
        local y = ScrH() - (margin / 2 + height)

        local progress = Randomat.Client:GetNWInt("RdmtSmokeSignalsPower", 0)
        local progress_percentage = progress / 100

        local colors = RMH_BAR_COLORS

        Randomat:PaintBar(8, x, y, width, height, colors, progress_percentage)

        draw.SimpleText("SMOKE POWER", "HealthAmmo", ScrW() / 2, y,  RMH_TITLE_COLOR, TEXT_ALIGN_CENTER)
        draw.SimpleText("Press JUMP to envelope your target in smoke (must be spectating a player)", "TabLarge", ScrW() / 2, y - margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
    end)

    hook.Add("Think", "RdmtSmokeSignalsThink", function()
        Randomat:HandlePlayerSmoke(Randomat.Client, function(v)
            return smokers[v:SteamID64()]
        end)
    end)
end)

net.Receive("RdmtSmokeSignalsAdd", function()
    smokers[net.ReadUInt64()] = true
end)

net.Receive("RdmtSmokeSignalsRemove", function()
    smokers[net.ReadUInt64()] = false
end)

net.Receive("RdmtSmokeSignalsEnd", ClearState)