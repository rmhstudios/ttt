-- RMH TTT: optional RMH theme styling for Randomat's client UIs (notifications and event vote/choice frames).
-- Everything here is a no-op unless the RMH core theme (RMHTTT.Theme / RMHTTT.UI, lua/rmhttt/cl_theme.lua)
-- is loaded, so Randomat keeps its stock look on servers without it. Behaviour (sizes, input, timings) is
-- unchanged; only painting, colours and font faces follow the player's rmh_ui_* settings.
-- Paint functions read cached theme colours only: no per-frame Color/table/Material allocations.

if SERVER then return end

Randomat = Randomat or {}

local RT = Randomat.RMHTheme or {}
Randomat.RMHTheme = RT

local draw = draw
local surface = surface

local FALLBACK_FONT = "Roboto"
local FRAME_HEADER_H = 24 -- DFrame's built-in title bar height

function RT.Active()
    local R = RMHTTT
    return R ~= nil and R.Theme ~= nil and R.UI ~= nil and R.Theme.Col ~= nil and R.Theme.Radius ~= nil and R.UI.Box ~= nil
end

-- The font face players picked for the RMH UI (rmh_ui_font), or Randomat's stock "Roboto"
function RT.FontFace()
    if not RT.Active() then return FALLBACK_FONT end
    local cv = GetConVar("rmh_ui_font")
    local face = cv and cv:GetString() or ""
    if face == "" then return FALLBACK_FONT end
    return face
end

-- Fixed-size (unscaled, so it always fits DFrame's 24px title bar) title font, recreated when the face changes
local title_font_face
local title_font_gen = 0
local title_font_name
local function TitleFont()
    local face = RT.FontFace()
    if face ~= title_font_face then
        title_font_face = face
        title_font_gen = title_font_gen + 1
        title_font_name = "RMH_RdmtFrameTitle_" .. title_font_gen
        surface.CreateFont(title_font_name, {
            font = face,
            size = 16,
            weight = 600,
            antialias = true,
            extended = true
        })
    end
    return title_font_name
end

-- Themed notification background: panel colour, rounded corners and a left accent bar in the message colour
function RT.PaintMessage(pnl, w, h, accent)
    local T, UI = RMHTTT.Theme, RMHTTT.UI
    local r = T.Radius()
    UI.Box(0, 0, w, h, T.Col("bg"), r)
    local col = accent or T.Accent()
    local bar = math.max(2, math.min(4, math.floor(h / 10)))
    surface.SetDrawColor(col.r, col.g, col.b, 255)
    surface.DrawRect(0, r > 0 and math.min(r, h / 4) or 0, bar, r > 0 and (h - 2 * math.min(r, h / 4)) or h)
end

local function PaintFrame(self, w, h)
    if not RT.Active() then return end
    local T, UI = RMHTTT.Theme, RMHTTT.UI
    if T.Blur and T.Blur() and UI.BlurPanel then UI.BlurPanel(self, 4) end

    local r = T.Radius()
    UI.Box(0, 0, w, h, T.Col("bg"), r)

    local header = math.min(FRAME_HEADER_H, h)
    local bg2 = T.Col("bg2")
    if r > 0 then
        draw.RoundedBoxEx(r, 0, 0, w, header, bg2, true, true, false, false)
    else
        surface.SetDrawColor(bg2.r, bg2.g, bg2.b, bg2.a)
        surface.DrawRect(0, 0, w, header)
    end

    local acc = T.Accent()
    surface.SetDrawColor(acc.r, acc.g, acc.b, 255)
    surface.DrawRect(0, header - 2, w, 2)
end

local function ApplyFrameTitle(frame)
    if not IsValid(frame) or not RT.Active() then return end
    local lbl = frame.lblTitle
    if not IsValid(lbl) then return end
    lbl:SetFont(TitleFont())
    lbl:SetTextColor(RMHTTT.Theme.Col("text"))
end

-- Restyle a Randomat DFrame (vote/choice windows). Safe to call on any DFrame; no-op without the RMH theme.
function RT.StyleFrame(frame)
    if not IsValid(frame) or not RT.Active() then return frame end
    frame.Paint = PaintFrame
    ApplyFrameTitle(frame)
    -- The panel is the hook identifier, so the hook goes away with the frame
    hook.Add("RMHTTT_ThemeChanged", frame, ApplyFrameTitle)
    return frame
end

function Randomat:RMHStyleFrame(frame)
    return RT.StyleFrame(frame)
end
