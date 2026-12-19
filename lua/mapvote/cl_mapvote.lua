-- MapVote client (Lumien's MapVote, based on Willox's "RAM" MapVote) - reskinned for RMH TTT.
-- RMH: the net protocol is unchanged (RAM_MapVoteStart / RAM_MapVoteUpdate / RAM_MapVoteCancel / RTV_Delay,
-- same field order and sizes), and so are the public bits other code may use: MapVote.Panel,
-- MapVote.CurrentMaps, MapVote.Votes, MapVote.EndTime, the "RAM_VoteScreen" control with
-- :SetMaps / :AddVoter / :Flash / :GetMapButton, and the global getMapThumbnail(map).
-- Uses the RMH theme when RMHTTT.Theme is loaded and falls back to built-in colours otherwise.
-- Fixes: a vote for an unknown map id errored every frame; removed voter icons stayed in the voter list (a
-- player could never show up again); the countdown never turned white again and allocated a Color per
-- frame; Flash() timers touched removed panels after a cancelled vote; the close button printed "HI" and
-- the vote could not be reopened (now: "!showvote" in chat or the mapvote_show console command).

surface.CreateFont("RAM_VoteFont", {
    font = "Trebuchet MS",
    size = 19,
    weight = 700,
    antialias = true,
    shadow = true
})

surface.CreateFont("RAM_VoteFontCountdown", {
    font = "Tahoma",
    size = 32,
    weight = 700,
    antialias = true,
    shadow = true
})

surface.CreateFont("RAM_VoteSysButton",
                   {font = "Marlett", size = 13, weight = 0, symbol = true})

MapVote.EndTime = 0
MapVote.Panel = false

---------------------------------------------------------------------------
-- theme access (RMH theme when present, standalone fallback otherwise)
---------------------------------------------------------------------------
local FALLBACK = {
    bg = Color(16, 19, 26, 235), bg2 = Color(24, 28, 38, 245), panel = Color(32, 37, 50, 250),
    line = Color(255, 255, 255, 18), text = Color(236, 240, 245), dim = Color(150, 158, 172),
    accent = Color(86, 156, 255),
}
local COL_BAD = Color(231, 76, 60)
local COL_GOOD = Color(46, 204, 113)
local COL_GOLD = Color(241, 196, 15)
local COL_SHADE = Color(0, 0, 0, 170)
local COL_DIM_SCREEN = Color(0, 0, 0, 150)

local function Theme() return RMHTTT and RMHTTT.Theme and RMHTTT.Theme.Col and RMHTTT.Theme or nil end
local function Col(key)
    local T = Theme()
    if T then return T.Col(key) end
    return FALLBACK[key] or color_white
end
local function Accent()
    local T = Theme()
    if T then return T.Accent() end
    return FALLBACK.accent
end
local function S(px)
    local T = Theme()
    if T and T.S then return T.S(px) end
    return math.Round(px * ScrH() / 1080)
end
local function Radius()
    local T = Theme()
    if T and T.Radius then return T.Radius() end
    return S(6)
end

local fallback_fonts = {}
local function Font(size, weight)
    if RMHTTT and RMHTTT.Skin and RMHTTT.Skin.F then return RMHTTT.Skin.F(size, weight) end
    local key = size .. "_" .. (weight or 500) .. "_" .. ScrH()
    local name = fallback_fonts[key]
    if name then return name end
    name = "RMH_MapVote_" .. key
    surface.CreateFont(name, {font = "Roboto", size = math.max(10, S(size)), weight = weight or 500, antialias = true, extended = true})
    fallback_fonts[key] = name
    return name
end

local function Box(x, y, w, h, col, r)
    r = r or Radius()
    if r > 0 and w >= r * 2 and h >= r * 2 then
        draw.RoundedBox(r, x, y, w, h, col)
    elseif w > 0 and h > 0 then
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        surface.DrawRect(x, y, w, h)
    end
end

local scratch = Color(0, 0, 0, 0)
local function Alpha(col, a)
    scratch.r, scratch.g, scratch.b, scratch.a = col.r, col.g, col.b, a
    return scratch
end

local function TextOn(col)
    return (col.r * 0.299 + col.g * 0.587 + col.b * 0.114) > 160 and color_black or color_white
end

---------------------------------------------------------------------------
-- net (protocol unchanged)
---------------------------------------------------------------------------
net.Receive("RAM_MapVoteStart", function()
    MapVote.CurrentMaps = {}
    MapVote.Allow = true
    MapVote.Votes = {}

    local amt = net.ReadUInt(32)

    for i = 1, amt do
        local map = net.ReadString()
        local playCount = net.ReadUInt(32)

        local object = {}
        object["map"] = map
        object["playcount"] = playCount

        MapVote.CurrentMaps[#MapVote.CurrentMaps + 1] = object
    end

    MapVote.EndTime = CurTime() + net.ReadUInt(32)

    if (IsValid(MapVote.Panel)) then MapVote.Panel:Remove() end

    MapVote.Panel = vgui.Create("RAM_VoteScreen")
    MapVote.Panel:SetMaps(MapVote.CurrentMaps)
end)

net.Receive("RAM_MapVoteUpdate", function()
    local update_type = net.ReadUInt(3)

    if (update_type == MapVote.UPDATE_VOTE) then
        local ply = net.ReadEntity()

        if (IsValid(ply)) then
            local map_id = net.ReadUInt(32)
            MapVote.Votes[ply:SteamID()] = map_id

            if (IsValid(MapVote.Panel)) then
                MapVote.Panel:AddVoter(ply)
            end
        end
    elseif (update_type == MapVote.UPDATE_WIN) then
        if (IsValid(MapVote.Panel)) then
            MapVote.Panel:Flash(net.ReadUInt(32))
        end
    end
end)

net.Receive("RAM_MapVoteCancel", function()
    MapVote.Allow = false
    MapVote.EndTime = 0
    if IsValid(MapVote.Panel) then MapVote.Panel:Remove() end
end)

net.Receive("RTV_Delay", function()
    chat.AddText(Color(102, 255, 51), "[RTV]", Color(255, 255, 255),
                 " The vote has been rocked, map vote will begin on round end")
end)

---------------------------------------------------------------------------
-- thumbnails
---------------------------------------------------------------------------
function getMapThumbnail(name)
    if file.Exists("maps/thumb/" .. name .. ".png", "GAME") then
        return "maps/thumb/" .. name .. ".png"
    elseif file.Exists("maps/" .. name .. ".png", "GAME") then
        return "maps/" .. name .. ".png"
    else
        return "maps/thumb/noicon.png"
    end
end

local NOICON = "maps/thumb/noicon.png"
local thumbs = {}
local function Thumb(map)
    local m = thumbs[map]
    if m == nil then
        -- RMH: getMapThumbnail falls back to GMod's "no icon" picture, which exists for every map. That is not
        -- a thumbnail: treat it as missing so the Workshop preview is fetched (and drawn) instead.
        local path = getMapThumbnail(map)
        m = path ~= NOICON and Material(path, "smooth mips") or false
        if not m or m:IsError() then m = false end
        thumbs[map] = m
    end
    return m or nil
end

-- RMH: players only download a map's addon when that map is played, so most vote maps have no local
-- thumbnail. If an addon on the server has the thumbnail, the server sends the file (below). Otherwise it
-- sends the map's Workshop id and the Workshop preview image is fetched (once per map per session; Steam
-- caches the download).
local remote = {}
local CACHE = "rmh_mapthumbs"

-- some Workshop items only give a preview URL (no preview file id): fetch it over HTTP into data/
local function FetchPreviewURL(map, url)
    if not (isstring(url) and string.match(url, "^https?://")) then return end
    http.Fetch(url, function(body)
        if not body or #body < 64 then return end
        local ext
        if string.sub(body, 1, 8) == "\137PNG\r\n\26\n" then
            ext = "png"
        elseif string.sub(body, 1, 3) == "\255\216\255" then
            ext = "jpg"
        else
            return -- gif/webp/html: Material can't load them
        end
        file.CreateDir(CACHE)
        local name = CACHE .. "/" .. string.gsub(map, "[^%w_%-]", "_") .. "." .. ext
        file.Write(name, body)
        local m = Material("../data/" .. name, "smooth mips")
        if m and not m:IsError() then remote[map] = m end
    end)
end

local function FetchRemoteThumb(map, wsid)
    if remote[map] ~= nil or Thumb(map) then return end
    if not (steamworks and steamworks.FileInfo) then return end
    remote[map] = false
    steamworks.FileInfo(wsid, function(info)
        if not info then return end
        local pid = tonumber(info.previewid)
        if pid and pid ~= 0 and steamworks.Download then
            steamworks.Download(info.previewid, true, function(path)
                local m = path and AddonMaterial(path)
                if m and not m:IsError() then
                    remote[map] = m
                else
                    FetchPreviewURL(map, info.previewurl)
                end
            end)
        else
            FetchPreviewURL(map, info.previewurl)
        end
    end)
end

-- RMH: the thumbnail file from an addon on the server, sent in pieces and kept in data/rmh_mapthumbs/ (named
-- by its CRC, so a changed picture is fetched again and an unchanged one is never sent twice)
local function SafeName(map) return (string.gsub(map, "[^%w_%-]", "_")) end
local function CacheName(map, crc, ext)
    if ext ~= "png" and ext ~= "jpg" then ext = "png" end
    return CACHE .. "/" .. SafeName(map) .. "_" .. SafeName(crc) .. "." .. ext
end
local function LoadCached(map, crc, ext)
    local name = CacheName(map, crc, ext)
    if not file.Exists(name, "DATA") then return false end
    local m = Material("../data/" .. name, "smooth mips")
    if not m or m:IsError() then return false end
    remote[map] = m
    return true
end

local incoming = {}
net.Receive("RMH_MapThumbData", function()
    local map, crc, ext = net.ReadString(), net.ReadString(), net.ReadString()
    local size, pos, len = net.ReadUInt(32), net.ReadUInt(32), net.ReadUInt(16)
    local piece = net.ReadData(len)
    local job = incoming[map]
    if pos == 1 or not job or job.crc ~= crc then
        job = {crc = crc, parts = {}, got = 0}
        incoming[map] = job
    end
    job.parts[#job.parts + 1] = piece
    job.got = job.got + #piece
    if job.got < size then return end
    incoming[map] = nil
    local data = table.concat(job.parts)
    if #data ~= size or util.CRC(data) ~= crc then return end
    file.CreateDir(CACHE)
    file.Write(CacheName(map, crc, ext), data)
    LoadCached(map, crc, ext)
end)

net.Receive("RMH_MapVoteThumbs", function()
    local n = net.ReadUInt(16)
    local want = {}
    for _ = 1, n do
        local map, wsid, crc, ext = net.ReadString(), net.ReadString(), net.ReadString(), net.ReadString()
        if not Thumb(map) and not remote[map] then
            if crc ~= "" then
                -- the server has the real thumbnail: use the cached copy or ask for it
                if not LoadCached(map, crc, ext) then want[#want + 1] = map end
            elseif wsid ~= "" then
                FetchRemoteThumb(map, wsid)
            end
        end
    end
    if #want > 0 then
        net.Start("RMH_MapThumbReq")
        net.WriteUInt(math.min(#want, 32), 8)
        for i = 1, math.min(#want, 32) do net.WriteString(want[i]) end
        net.SendToServer()
    end
end)

local function SendVote(id)
    net.Start("RAM_MapVoteUpdate")
    net.WriteUInt(MapVote.UPDATE_VOTE, 3)
    net.WriteUInt(id, 32)
    net.SendToServer()
end

local function MyVote()
    local lp = LocalPlayer()
    return IsValid(lp) and MapVote.Votes[lp:SteamID()] or nil
end

---------------------------------------------------------------------------
-- map tile
---------------------------------------------------------------------------
local TILE = {}

function TILE:Init()
    self:SetText("")
    self:SetCursor("hand")
    self.NumVotes = 0
    self.flash = 0
    self.winner = false
    self.avatars = {}
end

function TILE:SetMap(id, map, plays)
    self.ID = id
    self.map = map
    self.plays = tonumber(plays) or 0
    self.playtext = self.plays == 0 and "new" or ("played " .. self.plays .. "x")
    self.mat = Thumb(map)
    self.initials = string.upper(string.sub(map or "?", 1, 2))
    self.votetext = "0"
end

function TILE:DoClick()
    if not MapVote.Allow or self.ID == nil then return end
    SendVote(self.ID)
end

function TILE:Paint(w, h)
    local r = Radius()
    local hv = self:IsHovered() and 1 or 0
    local mine = MyVote() == self.ID
    Box(0, 0, w, h, Col("panel"), r)

    -- thumbnail (square, top)
    local pad = S(6)
    local iw = w - pad * 2
    local ih = h - S(62) - pad
    if not self.mat and remote[self.map] then self.mat = remote[self.map] end -- RMH: Workshop preview arrived
    if self.mat then
        surface.SetMaterial(self.mat)
        surface.SetDrawColor(255, 255, 255, 230 + 25 * hv)
        surface.DrawTexturedRect(pad, pad, iw, ih)
    else
        Box(pad, pad, iw, ih, Col("bg2"), math.min(r, 4))
        draw.SimpleText(self.initials or "?", Font(42, 800), w / 2, pad + ih / 2, Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    if hv > 0 then Box(pad, pad, iw, ih, Alpha(color_white, 18), 0) end

    -- play count badge
    local font = Font(12, 700)
    surface.SetFont(font)
    local tw = surface.GetTextSize(self.playtext) + S(12)
    Box(pad + S(4), pad + S(4), tw, S(18), COL_SHADE, S(9))
    draw.SimpleText(self.playtext, font, pad + S(4) + tw / 2, pad + S(13), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    -- vote count badge
    if self.NumVotes > 0 then
        local vt = self.votetext
        local vw = math.max(S(24), surface.GetTextSize(vt) + S(12))
        local a = Accent()
        Box(w - pad - S(4) - vw, pad + S(4), vw, S(18), a, S(9))
        draw.SimpleText(vt, font, w - pad - S(4) - vw / 2, pad + S(13), TextOn(a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    -- name
    draw.SimpleText(self.map or "", Font(16, 700), w / 2, h - S(46), Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    -- outlines: own vote, winner flash
    local outline
    if self.winner then
        outline = COL_GOLD
    elseif self.flash > RealTime() then
        outline = (math.floor(RealTime() * 5) % 2 == 0) and COL_GOLD or nil
    elseif mine then
        outline = Accent()
    elseif hv > 0 then
        outline = Col("dim")
    end
    if outline then
        surface.SetDrawColor(outline.r, outline.g, outline.b, 255)
        surface.DrawOutlinedRect(0, 0, w, h, S(2))
    end
    if self.winner then
        local bw = S(90)
        Box((w - bw) / 2, pad + ih - S(30), bw, S(24), COL_GOLD, S(12))
        draw.SimpleText("WINNER", Font(13, 800), w / 2, pad + ih - S(18), color_black, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

-- voter avatars along the bottom of the tile
function TILE:PerformLayout(w, h)
    local size = S(22)
    local gap = S(3)
    local per = math.max(1, math.floor((w - S(12) + gap) / (size + gap)))
    local n = #self.avatars
    for i, av in ipairs(self.avatars) do
        if IsValid(av) then
            if i > per then
                av:SetVisible(false)
            else
                av:SetVisible(true)
                av:SetSize(size, size)
                local total = math.min(n, per)
                local x0 = math.floor((w - (total * (size + gap) - gap)) / 2)
                av:SetPos(x0 + (i - 1) * (size + gap), h - size - S(6))
            end
        end
    end
end

vgui.Register("RMH_MapVoteTile", TILE, "DButton")

---------------------------------------------------------------------------
-- vote screen (class name kept: RAM_VoteScreen)
---------------------------------------------------------------------------
local PANEL = {}

function PANEL:Init()
    self.startTime = SysTime()
    self:SetPos(0, 0)
    self:SetSize(ScrW(), ScrH())
    self:SetPaintBackgroundEnabled(false)

    self.Canvas = vgui.Create("Panel", self)
    self.Canvas.Paint = function(s, w, h) self:PaintCard(w, h) end

    self.closeButton = vgui.Create("DButton", self.Canvas)
    self.closeButton:SetText("")
    self.closeButton:SetTooltip("Hide the map vote (type !showvote in chat to bring it back)")
    self.closeButton.Paint = function(s, w, h)
        local hv = s:IsHovered()
        if hv then Box(0, 0, w, h, COL_BAD, math.min(Radius(), S(6))) end
        local c = hv and color_white or Col("dim")
        local m = math.floor(h * 0.34)
        surface.SetDrawColor(c.r, c.g, c.b, 255)
        for i = 0, 1 do
            surface.DrawLine(m + i, m, w - m + i, h - m)
            surface.DrawLine(w - m + i, m, m + i, h - m)
        end
        return true
    end
    self.closeButton.DoClick = function()
        self:SetVisible(false)
    end

    self.mapList = vgui.Create("DScrollPanel", self.Canvas)
    local vbar = self.mapList:GetVBar()
    if RMHTTT and RMHTTT.Controls and RMHTTT.Controls.StyleVBar then
        RMHTTT.Controls.StyleVBar(vbar)
    else
        vbar:SetWide(8)
    end
    self.mapList.PerformLayout = function(s, w, h)
        self:LayoutTiles(w)
        s:PerformLayoutInternal()
    end

    self.tiles = {}
    self.Voters = {}  -- player -> AvatarImage
    self.nextSync = 0
    self.lastSecond = -1
    self.countText = ""

    self:MakePopup()
    self:SetKeyboardInputEnabled(false)
end

function PANEL:PerformLayout(w, h)
    self:SetPos(0, 0)
    if w ~= ScrW() or h ~= ScrH() then self:SetSize(ScrW(), ScrH()) return end

    local cw = math.min(ScrW() - S(40), math.max(S(700), math.floor(ScrW() * 0.72)))
    local ch = math.min(ScrH() - S(40), math.floor(ScrH() * 0.84))
    self.Canvas:SetSize(cw, ch)
    self.Canvas:SetPos(math.floor((w - cw) / 2), math.floor((h - ch) / 2))

    local hh = S(64)
    self.headerH = hh
    local b = S(30)
    self.closeButton:SetSize(b, b)
    self.closeButton:SetPos(cw - b - S(12), math.floor((hh - b) / 2))

    local pad = S(14)
    self.mapList:SetPos(pad, hh + pad)
    self.mapList:SetSize(cw - pad * 2, ch - hh - pad * 2)
end

function PANEL:LayoutTiles(w)
    local gap = S(10)
    local avail = w - S(12)
    local tw = S(196)
    local cols = math.max(1, math.floor((avail + gap) / (tw + gap)))
    tw = math.floor((avail - gap * (cols - 1)) / cols)
    local th = tw + S(62)
    for i, tile in ipairs(self.tiles) do
        local c = (i - 1) % cols
        local r = math.floor((i - 1) / cols)
        tile:SetSize(tw, th)
        tile:SetPos(c * (tw + gap), r * (th + gap))
    end
end

function PANEL:PaintCard(w, h)
    local r = Radius()
    Box(0, 0, w, h, Col("bg"), r)
    local hh = self.headerH or S(64)
    if r > 0 then
        draw.RoundedBoxEx(r, 0, 0, w, hh, Col("bg2"), true, true, false, false)
    else
        Box(0, 0, w, hh, Col("bg2"), 0)
    end
    local a = Accent()
    surface.SetDrawColor(a.r, a.g, a.b, 255)
    surface.DrawRect(0, hh - S(2), w, S(2))

    draw.SimpleText("Vote for the next map", Font(22, 800), S(18), hh * 0.38, Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(self.subText or "", Font(14, 500), S(18), hh * 0.72, Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    -- countdown pill
    local left = math.max(0, math.ceil(MapVote.EndTime - CurTime()))
    if left ~= self.lastSecond then
        self.lastSecond = left
        self.countText = left .. " s"
    end
    local font = Font(20, 800)
    surface.SetFont(font)
    local tw = surface.GetTextSize(self.countText) + S(28)
    local px = w - S(56) - tw
    local col = left < 10 and COL_BAD or a
    Box(px, math.floor((hh - S(34)) / 2), tw, S(34), col, S(17))
    draw.SimpleText(self.countText, font, px + tw / 2, hh / 2, TextOn(col), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    -- RMH: vanilla kept the countdown red forever and allocated a Color per frame
end

function PANEL:Paint(w, h)
    Derma_DrawBackgroundBlur(self, self.startTime)
    surface.SetDrawColor(COL_DIM_SCREEN.r, COL_DIM_SCREEN.g, COL_DIM_SCREEN.b, COL_DIM_SCREEN.a)
    surface.DrawRect(0, 0, w, h)
    return true
end

function PANEL:SetMaps(maps)
    for _, t in ipairs(self.tiles) do if IsValid(t) then t:Remove() end end
    self.tiles = {}

    local transCounter = 0
    for k, v in RandomPairs(maps) do
        local tile = vgui.Create("RMH_MapVoteTile")
        self.mapList:AddItem(tile)
        tile:SetMap(k, v["map"], v["playcount"])
        tile:SetAlpha(0)
        tile:AlphaTo(255, 0.5, transCounter / 40)
        transCounter = transCounter + 1
        self.tiles[#self.tiles + 1] = tile
    end
    self.mapList:InvalidateLayout()
end

function PANEL:GetMapButton(id)
    for _, v in ipairs(self.tiles) do
        if IsValid(v) and v.ID == id then return v end
    end
    return false
end

-- kept for compatibility; avatars are synced from MapVote.Votes in Think
function PANEL:AddVoter(voter)
    self.nextSync = 0
end

function PANEL:SyncVoters()
    for _, tile in ipairs(self.tiles) do
        tile.NumVotes = 0
        for i = #tile.avatars, 1, -1 do tile.avatars[i] = nil end
    end

    -- RMH: drop icons of players that left or whose vote is gone (vanilla left them in its list forever)
    for ply, av in pairs(self.Voters) do
        local vote = IsValid(ply) and MapVote.Votes[ply:SteamID()]
        local tile = vote and self:GetMapButton(vote)
        if not tile then
            if IsValid(av) then av:Remove() end
            self.Voters[ply] = nil
        end
    end

    for _, ply in player.Iterator() do
        local vote = MapVote.Votes[ply:SteamID()]
        -- RMH: a vote for an id that has no tile used to index `false` and error every frame
        local tile = vote and self:GetMapButton(vote)
        if tile then
            local av = self.Voters[ply]
            if not IsValid(av) then
                av = vgui.Create("AvatarImage")
                av:SetPlayer(ply, 32)
                av:SetMouseInputEnabled(false)
                self.Voters[ply] = av
            end
            if av:GetParent() ~= tile then av:SetParent(tile) end
            tile.NumVotes = tile.NumVotes + 1
            tile.avatars[#tile.avatars + 1] = av
        end
    end

    for _, tile in ipairs(self.tiles) do
        tile.votetext = tostring(tile.NumVotes)
        tile:InvalidateLayout()
    end
    self:UpdateSubText()
end

function PANEL:UpdateSubText()
    local mine = MyVote()
    local sub = "Click a map to vote. You can change your vote until the time runs out."
    if mine and MapVote.CurrentMaps[mine] then sub = "Your vote: " .. tostring(MapVote.CurrentMaps[mine].map) .. "   (click another map to change it)" end
    if self.winnerName then sub = "Next map: " .. self.winnerName end
    self.subText = sub
end

function PANEL:Think()
    if self.nextSync < RealTime() then
        self.nextSync = RealTime() + 0.25
        self:SyncVoters()
    end
end

function PANEL:Flash(id)
    self:SetVisible(true)

    local bar = self:GetMapButton(id)
    if not IsValid(bar) then return end

    bar.flash = RealTime() + 1
    self.winnerName = bar.map
    self:UpdateSubText()
    self.mapList:ScrollToChild(bar)

    -- RMH: the timers check the panel still exists (a cancelled vote removed it and these errored)
    for i = 0, 2 do
        timer.Simple(i * 0.4, function()
            if IsValid(bar) then surface.PlaySound("hl1/fvox/blip.wav") end
        end)
    end
    timer.Simple(1.0, function()
        if IsValid(bar) then bar.winner = true end
    end)
end

derma.DefineControl("RAM_VoteScreen", "", PANEL, "DPanel")

---------------------------------------------------------------------------
-- reopening a hidden vote
---------------------------------------------------------------------------
local function ShowVote()
    if IsValid(MapVote.Panel) then
        MapVote.Panel:SetVisible(true)
        MapVote.Panel:MakePopup()
        MapVote.Panel:SetKeyboardInputEnabled(false)
    end
end

concommand.Add("mapvote_show", ShowVote, nil, "Show the map vote again after hiding it")

hook.Add("OnPlayerChat", "RMH_MapVoteShow", function(ply, text)
    if ply ~= LocalPlayer() then return end
    local t = string.lower(string.Trim(text or ""))
    if t == "!showvote" or t == "/showvote" then
        ShowVote()
        return true
    end
end)

local hint_text = "Map vote hidden  -  type !showvote to reopen it"
hook.Add("HUDPaint", "RMH_MapVoteHint", function()
    local p = MapVote.Panel
    if not IsValid(p) or p:IsVisible() or MapVote.EndTime <= CurTime() then return end
    local font = Font(15, 700)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(hint_text)
    local w, h = tw + S(28), th + S(14)
    local x, y = math.floor((ScrW() - w) / 2), S(18)
    Box(x, y, w, h, Col("bg2"), math.floor(h / 2))
    local a = Accent()
    surface.SetDrawColor(a.r, a.g, a.b, 255)
    surface.DrawOutlinedRect(x, y, w, h, 1)
    draw.SimpleText(hint_text, font, x + w / 2, y + h / 2, Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
