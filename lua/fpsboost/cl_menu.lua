FPSBoost = FPSBoost or {}

local COL_BG = Color(18, 22, 28)
local COL_GRAPH = Color(12, 15, 20)
local COL_BTN = Color(28, 33, 40)
local COL_BTN_HOVER = Color(36, 42, 50)
local COL_BTN_DOWN = Color(22, 26, 32)
local COL_WHITE = Color(255, 255, 255)
local COL_BODY = Color(210, 214, 218)
local COL_STATUS = Color(210, 214, 218, 255)
local COL_DIM = Color(148, 156, 164)
local COL_IDLE = Color(160, 168, 176)
local COL_GRID = Color(255, 255, 255, 22)
local COL_SUCCESS = Color(39, 174, 96)
local COL_WARNING = Color(243, 156, 18)
local COL_DANGER = Color(231, 76, 60)
local COL_BLUE = Color(0, 155, 255)
local COL_ON = Color(46, 204, 113)
local COL_OFF = Color(231, 76, 60)
local COL_GRIP = Color(80, 88, 96)

local PAD = 16
local MENU_W = 520
local OPTION_H = 22
local OPTION_GAP = 6

local suppressMcore = false

surface.CreateFont("FPSBoost_Title", {
    font = "Roboto",
    size = 20,
    weight = 700,
    antialias = true,
})

surface.CreateFont("FPSBoost_Number", {
    font = "Roboto",
    size = 32,
    weight = 700,
    antialias = true,
})

surface.CreateFont("FPSBoost_Body", {
    font = "Roboto",
    size = 15,
    weight = 500,
    antialias = true,
})

surface.CreateFont("FPSBoost_Small", {
    font = "Roboto",
    size = 12,
    weight = 500,
    antialias = true,
})

local function FpsColor(fps)
    if fps < 30 then return COL_DANGER end
    if fps < 60 then return COL_WARNING end
    return COL_SUCCESS
end

local function RatingText(fps)
    if fps >= 144 then return "Exceptional" end
    if fps >= 90 then return "Excellent" end
    if fps >= 60 then return "Great" end
    if fps >= 30 then return "Playable" end
    return "Upgrade needed"
end

local function TextWidth(font, text)
    surface.SetFont(font)
    local w = surface.GetTextSize(text)
    return w
end

local function ThickLine(x1, y1, x2, y2, half)
    local dx = x2 - x1
    local dy = y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len <= 0 then return end
    local nx = -dy / len * half
    local ny = dx / len * half
    surface.DrawPoly({
        { x = x1 + nx, y = y1 + ny },
        { x = x2 + nx, y = y2 + ny },
        { x = x2 - nx, y = y2 - ny },
        { x = x1 - nx, y = y1 - ny },
    })
end

local function DrawGraph(x, y, w, h, stats)
    local gutter = 32
    local plotX = x + gutter
    local plotW = w - gutter
    surface.SetDrawColor(COL_GRAPH)
    surface.DrawRect(plotX, y, plotW, h)

    local series = stats.history
    if #series < 2 then
        draw.SimpleText("Collecting data...", "FPSBoost_Body", plotX + plotW / 2, y + h / 2, COL_DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    local inset = 8
    local plotY = y + inset
    local plotH = h - inset * 2
    local low = stats.graphLow or 0
    local high = stats.graphHigh or 60
    local span = math.max(high - low, 1)
    local spacing = plotW / math.max(#series - 1, 1)

    local marks = {
        { value = high, y = plotY },
        { value = low, y = plotY + plotH },
    }
    for _, mark in ipairs(marks) do
        surface.SetDrawColor(COL_GRID)
        surface.DrawLine(plotX, mark.y, plotX + plotW, mark.y)
        draw.SimpleText(mark.value, "FPSBoost_Small", plotX - 8, mark.y, COL_DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    surface.SetDrawColor(FpsColor(stats.current))
    for i = 1, #series - 1 do
        local fps1 = math.Clamp(series[i], low, high)
        local fps2 = math.Clamp(series[i + 1], low, high)
        local x1 = plotX + (i - 1) * spacing
        local y1 = plotY + plotH - ((fps1 - low) / span) * plotH
        local x2 = plotX + i * spacing
        local y2 = plotY + plotH - ((fps2 - low) / span) * plotH
        surface.DrawLine(x1, y1, x2, y2)
        surface.DrawLine(x1, y1 + 1, x2, y2 + 1)
    end
end

local function MakeTextButton(parent, text, right, y, h, onClick, isActive, fill)
    local tw = TextWidth("FPSBoost_Body", text)
    local side = fill and 8 or 4
    local btnW = tw + side * 2
    local btn = vgui.Create("DButton", parent)
    btn:SetText("")
    btn:SetPaintBackground(false)
    btn:SetSize(btnW, h)
    btn:SetPos(right - btnW, y)
    btn.Paint = function(self, w, h)
        if fill then
            draw.RoundedBox(4, 0, 0, w, h, fill)
        end
        local col = COL_IDLE
        if fill or self:IsHovered() or (isActive and isActive()) then
            col = COL_WHITE
        end
        local tx = fill and w / 2 or w - 4
        local align = fill and TEXT_ALIGN_CENTER or TEXT_ALIGN_RIGHT
        draw.SimpleText(text, "FPSBoost_Body", tx, h / 2, col, align, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = onClick
    return btn
end

local function CloseGuide()
    if IsValid(FPSBoost.Guide) then
        FPSBoost.Guide:Remove()
    end
    FPSBoost.Guide = nil
end

local function OpenGuide(anchor)
    CloseGuide()
    if not IsValid(anchor) then return end

    local rows = FPSBoost.VisibleFeatures()
    local guideW, guideH = 560, 440
    local guide = vgui.Create("DFrame")
    FPSBoost.Guide = guide
    guide:SetTitle("")
    guide:ShowCloseButton(false)
    guide:SetDraggable(true)
    guide:SetSizable(false)
    guide:SetDeleteOnClose(true)
    guide:SetSize(guideW, guideH)

    local ax, ay = anchor:LocalToScreen(0, 0)
    local px = math.max(8, ax - guideW - 14)
    local py = math.max(8, ay)
    guide:SetPos(px, py)
    guide:MakePopup()
    guide:MoveToFront()

    if IsValid(guide.lblTitle) then
        guide.lblTitle:SetVisible(false)
    end

    guide.OnRemove = function()
        if FPSBoost.Guide == guide then
            FPSBoost.Guide = nil
        end
    end

    guide.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, COL_BG)
        draw.SimpleText("Preset Guide", "FPSBoost_Title", PAD, 28, COL_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    MakeTextButton(guide, "Close", guideW - PAD, 16, 24, function()
        surface.PlaySound("buttons/button15.wav")
        guide:Close()
    end, nil, COL_DANGER)

    local scroll = vgui.Create("DScrollPanel", guide)
    scroll:SetPos(PAD, 48)
    scroll:SetSize(guideW - PAD * 2, guideH - 64)

    local bar = scroll:GetVBar()
    bar:SetWide(4)
    bar.Paint = function() end
    if IsValid(bar.btnUp) then
        bar.btnUp:SetVisible(false)
        bar.btnUp.Paint = function() end
    end
    if IsValid(bar.btnDown) then
        bar.btnDown:SetVisible(false)
        bar.btnDown.Paint = function() end
    end
    if IsValid(bar.btnGrip) then
        bar.btnGrip.Paint = function(_, w, h)
            surface.SetDrawColor(COL_GRIP)
            surface.DrawRect(0, 0, w, h)
        end
    end

    local contentH = 22 + #rows * 22
    local canvas = vgui.Create("DPanel", scroll)
    canvas:SetPaintBackground(false)
    canvas:Dock(TOP)
    canvas:SetTall(math.max(contentH, scroll:GetTall()))
    canvas.Rows = rows
    canvas.Paint = function(self, w, h)
        local labelW = 168
        local colW = math.floor((w - labelW) / 4)
        for i, preset in ipairs(FPSBoost.Presets) do
            local hx = labelW + (i - 1) * colW
            draw.SimpleText(preset.name, "FPSBoost_Small", hx + colW / 2, 0, preset.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end

        for r, feature in ipairs(self.Rows) do
            local ry = 22 + (r - 1) * 22
            draw.SimpleText(feature.label, "FPSBoost_Small", 0, ry, COL_DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            for i = 1, 4 do
                local text = FPSBoost.FeatureText(feature, i)
                local col = COL_WHITE
                if text == "On" then col = COL_ON end
                if text == "Off" then col = COL_OFF end
                local hx = labelW + (i - 1) * colW
                draw.SimpleText(text, "FPSBoost_Small", hx + colW / 2, ry, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end
        end
    end
end

local function DrawCheckMark()
    draw.NoTexture()
    surface.SetDrawColor(COL_BG)
    ThickLine(3.5, 8, 6.5, 11.5, 1.15)
    ThickLine(6.2, 11.2, 12.6, 4.4, 1.15)
end

local function StyleCheck(box)
    box:SetPaintBackground(false)
    box.Paint = function(self, w, h)
        if self:GetChecked() then
            surface.SetDrawColor(COL_WHITE)
            surface.DrawRect(0, 0, w, h)
            DrawCheckMark()
            return
        end
        surface.SetDrawColor(COL_BTN)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(COL_IDLE)
        surface.DrawOutlinedRect(0, 0, w, h)
    end
end

local function AddOption(parent, x, y, text, checked, onChange)
    local box = vgui.Create("DCheckBox", parent)
    box:SetPos(x, y + 3)
    box:SetSize(16, 16)
    StyleCheck(box)
    box:SetChecked(checked)
    box.OnChange = onChange

    local label = vgui.Create("DLabel", parent)
    label:SetFont("FPSBoost_Body")
    label:SetText(text)
    label:SetTextColor(COL_BODY)
    label:SizeToContents()
    label:SetPos(x + 24, y + math.floor((OPTION_H - label:GetTall()) / 2))
    label:SetMouseInputEnabled(true)
    label.OnMousePressed = function()
        box:Toggle()
    end
    return box
end

function FPSBoost.SyncMcoreCheckbox(forced)
    local box = FPSBoost.McoreBox
    local cv = FPSBoost.ConVars["gmod_mcore_test"]
    if not IsValid(box) then return end
    local enabled = false
    if forced ~= nil then
        enabled = tonumber(forced) ~= 0
    elseif cv then
        enabled = cv:GetInt() ~= 0
    end
    suppressMcore = true
    box:SetChecked(enabled)
    suppressMcore = false
end

function FPSBoost.OpenMenu()
    FPSBoost.Status = nil
    FPSBoost.StatusAt = nil
    if IsValid(FPSBoost.Frame) then
        FPSBoost.Frame:Remove()
    end

    local hasMcore = FPSBoost.ConVars["gmod_mcore_test"] ~= nil
    local optionCount = hasMcore and 2 or 1
    local footerH = optionCount * OPTION_H + (optionCount - 1) * OPTION_GAP

    local numberY = 48
    local graphY = numberY + 42
    local graphH = 88
    local presetLabelY = graphY + graphH + 6
    local presetY = presetLabelY + 22
    local presetH = 32
    local footerY = presetY + presetH + 10
    local menuH = footerY + footerH + PAD

    local frame = vgui.Create("DFrame")
    FPSBoost.Frame = frame
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetDraggable(true)
    frame:SetSizable(false)
    frame:SetDeleteOnClose(true)
    frame:SetSize(MENU_W, menuH)
    frame:Center()
    frame:MakePopup()

    if IsValid(frame.lblTitle) then
        frame.lblTitle:SetVisible(false)
    end

    frame.OnRemove = function(self)
        if FPSBoost.Frame == self then
            FPSBoost.Frame = nil
        end
        CloseGuide()
        FPSBoost.McoreBox = nil
    end

    frame.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, COL_BG)
        draw.SimpleText("FPS Booster", "FPSBoost_Title", PAD, 28, COL_WHITE, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local stats = FPSBoost.GetStats()
        local fpsCol = FpsColor(stats.current)
        local number = tostring(stats.current)
        local numberBottom = numberY + 32
        surface.SetFont("FPSBoost_Number")
        local _, numberH = surface.GetTextSize(number)
        draw.SimpleText(number, "FPSBoost_Number", PAD, numberBottom, fpsCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        local numberW = TextWidth("FPSBoost_Number", number)
        draw.SimpleText(RatingText(stats.current), "FPSBoost_Body", PAD + numberW + 12, numberBottom - numberH / 2, fpsCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local presetLine = "Presets"
        local presetCol = COL_DIM
        local status = FPSBoost.Status
        if status and status ~= "" then
            local alpha = 255
            if FPSBoost.StatusAt then
                local age = CurTime() - FPSBoost.StatusAt
                if age >= 3 then
                    alpha = math.floor((1 - math.Clamp((age - 3) / 0.5, 0, 1)) * 255)
                end
            end
            if alpha > 0 then
                presetLine = status
                COL_STATUS.a = alpha
                presetCol = COL_STATUS
            end
        end
        draw.SimpleText(presetLine, "FPSBoost_Body", PAD, presetLabelY + 9, presetCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        DrawGraph(PAD, graphY, w - PAD * 2, graphH, stats)
    end

    MakeTextButton(frame, "Close", MENU_W - PAD, 16, 24, function()
        surface.PlaySound("buttons/button15.wav")
        frame:Close()
    end, nil, COL_DANGER)

    MakeTextButton(frame, "Guide", MENU_W - PAD, presetLabelY - 2, 22, function()
        surface.PlaySound("buttons/button14.wav")
        if IsValid(FPSBoost.Guide) then
            CloseGuide()
            return
        end
        OpenGuide(frame)
    end, function()
        return IsValid(FPSBoost.Guide)
    end)

    local gap = 8
    local btnW = math.floor((MENU_W - PAD * 2 - gap * 3) / 4)
    for i, preset in ipairs(FPSBoost.Presets) do
        local btn = vgui.Create("DButton", frame)
        btn:SetText("")
        btn:SetPaintBackground(false)
        btn:SetSize(btnW, presetH)
        btn:SetPos(PAD + (btnW + gap) * (i - 1), presetY)
        btn.Paint = function(self, w, h)
            local selected = FPSBoost.Active:GetInt() == i
            local fill = COL_BTN
            if self:IsDown() then
                fill = COL_BTN_DOWN
            elseif self:IsHovered() and not selected then
                fill = COL_BTN_HOVER
            end
            draw.RoundedBox(4, 0, 0, w, h, fill)
            local nameCol = selected and preset.color or COL_WHITE
            draw.SimpleText(preset.name, "FPSBoost_Body", w / 2, h / 2, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = function()
            surface.PlaySound("buttons/button14.wav")
            FPSBoost.Apply(i)
        end
    end

    AddOption(frame, PAD, footerY, "Don't show this menu on startup", FPSBoost.DontOpen:GetBool(), function(_, val)
        surface.PlaySound("buttons/button17.wav")
        RunConsoleCommand("fpsboost_dontopen", val and "1" or "0")
    end)

    if hasMcore then
        local mcore = AddOption(
            frame,
            PAD,
            footerY + OPTION_H + OPTION_GAP,
            "Experimental multicore",
            FPSBoost.ConVars["gmod_mcore_test"]:GetInt() ~= 0,
            function() end
        )
        FPSBoost.McoreBox = mcore
        mcore.OnChange = function(_, val)
            if suppressMcore then return end
            surface.PlaySound("buttons/button17.wav")
            FPSBoost.SetMcore(val)
        end
    end

    MakeTextButton(frame, "Restore", MENU_W - PAD, footerY + math.floor((footerH - OPTION_H) / 2), OPTION_H, function()
        if FPSBoost.Restore() then
            surface.PlaySound("buttons/button15.wav")
        else
            surface.PlaySound("buttons/button10.wav")
        end
    end, nil, COL_BLUE)
end
