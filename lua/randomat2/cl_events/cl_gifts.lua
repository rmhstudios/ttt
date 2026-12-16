-- RMH: colours cached at file scope instead of being allocated every HUDPaint frame
local RMH_BAR_COLORS = {
    border = Color(255, 255, 255), -- COLOR_WHITE is not defined yet when autorun loads this file
    background = Color(17, 115, 135, 222),
    fill = Color(82, 226, 255, 255)
}
local RMH_TITLE_COLOR = Color(0, 0, 10, 200)

local EVENT = {}
EVENT.id = "gifts"

local function RemoveHook()
    hook.Remove("HUDPaint", "RdmtDeadGiftUI")
end

EVENT.End = RemoveHook

Randomat:register(EVENT)

net.Receive("RdmtDeadGiftBegin", function()
    local equip = Randomat:GetWeaponName(net.ReadString())
    hook.Add("HUDPaint", "RdmtDeadGiftUI", function()
        local width, height, margin = 200, 25, 20
        local x = ScrW() / 2 - width / 2
        local y = ScrH() - (margin / 2 + height)

        local progress = Randomat.Client:GetNWInt("RdmtDeadGiftPower", 0)
        local progress_percentage = progress / 100

        local colors = RMH_BAR_COLORS

        Randomat:PaintBar(8, x, y, width, height, colors, progress_percentage)

        draw.SimpleText("GIFT POWER", "HealthAmmo", ScrW() / 2, y,  RMH_TITLE_COLOR, TEXT_ALIGN_CENTER)
        local target = Randomat.Client:GetObserverMode() ~= OBS_MODE_ROAMING and Randomat.Client:GetObserverTarget() or nil
        if IsPlayer(target) then
            draw.SimpleText("Press JUMP to give your target the '" .. equip .. "'", "TabLarge", ScrW() / 2, y - margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Press JUMP to drop your '" .. equip .. "' on the ground", "TabLarge", ScrW() / 2, y - margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
        end
    end)
end)

net.Receive("RdmtDeadGiftEnd", RemoveHook)