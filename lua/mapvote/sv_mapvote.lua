util.AddNetworkString("RAM_MapVoteStart")
util.AddNetworkString("RAM_MapVoteUpdate")
util.AddNetworkString("RAM_MapVoteCancel")
util.AddNetworkString("RTV_Delay")
util.AddNetworkString("RMH_MapVoteThumbs")
util.AddNetworkString("RMH_MapThumbReq")
util.AddNetworkString("RMH_MapThumbData")

-- RMH: map -> Workshop id of the mounted addon that holds it. Players only download a map's addon when
-- that map is played, so they usually lack the thumbnails of the other maps in the vote. If any addon on the
-- server has the thumbnail image, the server sends that file; otherwise clients fetch the Workshop preview. Maps installed by hand can be listed in mapvote/config.txt as
-- "MapWorkshopIDs": {"ttt_mymap": "123456789"}.
--
-- RMH: also the set of maps that come from Workshop addons tagged "map" (map packs such as "TTT Map Pack 1"
-- hold cs_, de_ and xmas_ maps that the "ttt_" prefix filter hid from the vote), and how many maps each
-- addon holds (a pack's preview picture is the pack's, so its maps get no Workshop preview).
-- RMH: a map can be in several mounted addons (a map pack and the map's own addon): map_wsid prefers the addon
-- that holds that map alone, whose Workshop picture is the map's.
local map_wsid, map_from_mapaddon, addon_mapcount
local function MapWorkshopIDs()
    if map_wsid then return map_wsid end
    local holders = {}
    map_wsid, map_from_mapaddon, addon_mapcount = {}, {}, {}
    for _, a in ipairs(engine.GetAddons() or {}) do
        if a.mounted ~= false and a.wsid and a.title and a.title ~= "" then
            local tags = "," .. string.lower(string.gsub(tostring(a.tags or ""), "%s", "")) .. ","
            local ismap = string.find(tags, ",map,", 1, true) ~= nil
            local id = tostring(a.wsid)
            local n = 0
            for _, f in ipairs(file.Find("maps/*.bsp", a.title) or {}) do
                local m = string.lower(string.StripExtension(f))
                n = n + 1
                holders[m] = holders[m] or {}
                table.insert(holders[m], id)
                if ismap then map_from_mapaddon[m] = true end
            end
            addon_mapcount[id] = (addon_mapcount[id] or 0) + n
        end
    end
    for m, ids in pairs(holders) do
        local best = ids[1]
        for _, id in ipairs(ids) do
            if (addon_mapcount[id] or 0) < (addon_mapcount[best] or 0) then best = id end
        end
        map_wsid[m] = best
    end
    return map_wsid
end

-- RMH: a thumbnail image somewhere on the server: any mounted addon (map packs, other map addons, a map vote
-- addon's icons) or the server's own garrysmod folder. Players who don't have the map get it from the server.
local THUMB_MAX = 1024 * 1024 -- RMH: was 2 MB; a thumbnail that big would hold a player's channel for many seconds
local THUMB_PATHS = {"maps/thumb/%s.png", "maps/%s.png", "maps/thumb/%s.jpg", "maps/%s.jpg",
    "materials/mapvote/%s.png", "materials/mapvote/%s.jpg", "materials/maps/%s.png", "materials/maps/thumb/%s.png"}
local thumb_files = {}
local function ServerThumb(map)
    local m = string.lower(map)
    local t = thumb_files[m]
    if t ~= nil then return t or nil end
    thumb_files[m] = false
    for _, pat in ipairs(THUMB_PATHS) do
        local path = string.format(pat, m)
        if file.Exists(path, "GAME") then
            local f = file.Open(path, "rb", "GAME")
            if f then
                local size = f:Size()
                local data = size > 0 and size <= THUMB_MAX and f:Read(size) or nil
                f:Close()
                if data and #data == size then
                    t = {data = data, crc = util.CRC(data), ext = string.GetExtensionFromFilename(path)}
                    thumb_files[m] = t
                    return t
                end
            end
        end
    end
    return nil
end

-- requested thumbnails go out in pieces, paced to about half of each player's own rate setting, so the vote
-- doesn't fill the reliable channel and delay game state (the old pace was a 24 KB piece every tick)
local THUMB_CHUNK = 16000
local function ThumbRate(ply)
    local rate = tonumber(ply:GetInfo("rate")) or 0
    if rate <= 0 then rate = 80000 end
    return math.Clamp(rate * 0.5, 20000, 128000)
end
local thumb_queue = {} -- ply -> list of {map, t, pos}
net.Receive("RMH_MapThumbReq", function(_, ply)
    if not (MapVote.Allow and istable(MapVote.CurrentMaps)) then return end
    local allowed = {}
    for _, m in ipairs(MapVote.CurrentMaps) do allowed[string.lower(m)] = m end
    ply.rmh_thumbs_sent = ply.rmh_thumbs_sent or {}
    local q = thumb_queue[ply] or {}
    local n = math.min(net.ReadUInt(8), 32)
    for _ = 1, n do
        local name = allowed[string.lower(net.ReadString())]
        local t = name and ServerThumb(name)
        if t and not ply.rmh_thumbs_sent[name] then
            ply.rmh_thumbs_sent[name] = true
            q[#q + 1] = {map = name, t = t, pos = 1}
        end
    end
    if #q > 0 then thumb_queue[ply] = q end
end)

hook.Add("Think", "RMH_MapThumbSend", function()
    if next(thumb_queue) == nil then return end
    local now = RealTime()
    for ply, q in pairs(thumb_queue) do
        if not IsValid(ply) or #q == 0 then
            thumb_queue[ply] = nil
        elseif (ply.rmh_thumb_next or 0) <= now then
            local job = q[1]
            local data = job.t.data
            local piece = string.sub(data, job.pos, job.pos + THUMB_CHUNK - 1)
            net.Start("RMH_MapThumbData")
            net.WriteString(job.map)
            net.WriteString(job.t.crc)
            net.WriteString(job.t.ext)
            net.WriteUInt(#data, 32)
            net.WriteUInt(job.pos, 32)
            net.WriteUInt(#piece, 16)
            net.WriteData(piece, #piece)
            net.Send(ply)
            ply.rmh_thumb_next = now + #piece / ThumbRate(ply)
            job.pos = job.pos + #piece
            if job.pos > #data then table.remove(q, 1) end
        end
    end
end)

-- true for a map that is in a mounted Workshop addon tagged "map" (the server's collection)
local function FromMapAddon(mapname)
    if MapVote.Config.IncludeWorkshopMaps == false then return false end
    local ok = pcall(MapWorkshopIDs)
    return ok and map_from_mapaddon and map_from_mapaddon[string.lower(mapname)] or false
end

-- RMH: the map packs in the collection (TTT Map Pack 1/2/3) hold no thumbnails, and a pack's Workshop picture
-- shows the pack. These are the maps' own Workshop items (each checked to contain that map, or for a few the
-- same map under an older/newer name), used only for their preview picture. mapvote/config.txt
-- "MapWorkshopIDs" still wins over this list.
MapVote.ThumbWorkshopIDs = MapVote.ThumbWorkshopIDs or {
    cs_cia = "489960270",
    cs_drugbust = "510837069",
    de_doomhouse = "1741757017",
    de_haunts = "238000636",
    de_livehouse = "3047554334",
    de_nightfever = "295512589",
    de_nipperhouse = "1409454933",
    de_panicroom_s = "108917789",
    de_thematrix_11 = "1481313152",
    de_westwood = "751088810",
    ttt_arctic_complex_b3 = "489548403",
    ttt_fallout = "284868129",
    ttt_juveniledetention_v1 = "449319939",
    ttt_lost_temple_v2 = "106527577",
    ttt_nippers_opus = "221142757",
    ttt_onesmallshamble_b2 = "104797349",
    ttt_residentevil2_se = "229003350",
    ttt_siege = "1396161478",
    ttt_slumcity_b2 = "3286244504",
    ttt_urban_ruins_b1 = "106545993",
    xmas_nipperhouse = "492960269",
}

MapVote.Continued = false

net.Receive("RAM_MapVoteUpdate", function(len, ply)
    if (MapVote.Allow) then
        -- RMH: every vote is re-broadcast to all players, so rate-limit it per player
        if IsValid(ply) and (ply.RMH_NextMapVote or 0) > RealTime() then return end
        if IsValid(ply) then ply.RMH_NextMapVote = RealTime() + 0.2 end

        if (IsValid(ply)) then
            local update_type = net.ReadUInt(3)

            if (update_type == MapVote.UPDATE_VOTE) then
                local map_id = net.ReadUInt(32)

                if (MapVote.CurrentMaps[map_id]) then
                    MapVote.Votes[ply:SteamID()] = map_id

                    net.Start("RAM_MapVoteUpdate")
                    net.WriteUInt(MapVote.UPDATE_VOTE, 3)
                    net.WriteEntity(ply)
                    net.WriteUInt(map_id, 32)
                    net.Broadcast()
                end
            end
        end
    end
end)

if file.Exists("mapvote/recentmaps.txt", "DATA") then
    recentmaps = util.JSONToTable(file.Read("mapvote/recentmaps.txt", "DATA"))
else
    recentmaps = {}
end

if file.Exists("mapvote/playcount.txt", "DATA") then 
    playCount = util.JSONToTable(file.Read("mapvote/playcount.txt", "DATA"))
else
    playCount = {}
end

-- RMH: a corrupt JSON file returned nil here and every later MapVote.Config.X access errored
recentmaps = istable(recentmaps) and recentmaps or {}
playCount = istable(playCount) and playCount or {}

if file.Exists("mapvote/config.txt", "DATA") then
    MapVote.Config = util.JSONToTable(file.Read("mapvote/config.txt", "DATA") or "") or {}
else
    MapVote.Config = {}
end

function CoolDownDoStuff()
    local cooldownnum = MapVote.Config.MapsBeforeRevote or 3 -- RMH: was a leaked global

    -- RMH: `== cooldownnum` never shrank the list after MapsBeforeRevote was lowered
    while #recentmaps > 0 and #recentmaps >= cooldownnum do table.remove(recentmaps) end

    local curmap = game.GetMap():lower() .. ".bsp"

    if not table.HasValue(recentmaps, curmap) then
        table.insert(recentmaps, 1, curmap)
    end

    if playCount[curmap] == nil then
        playCount[curmap] = 1
    else 
        playCount[curmap] = playCount[curmap] + 1
    end

    file.Write("mapvote/recentmaps.txt", util.TableToJSON(recentmaps))
    file.Write("mapvote/playcount.txt", util.TableToJSON(playCount))
end

function MapVote.Start(length, current, limit, prefix, callback)
    current = current or MapVote.Config.AllowCurrentMap or false
    length = length or MapVote.Config.TimeLimit or 28
    limit = limit or MapVote.Config.MapLimit or 24
    -- RMH: cooldown / autoGamemode were leaked globals
    local cooldown = MapVote.Config.EnableCooldown or MapVote.Config.EnableCooldown ==
                   nil and true
    prefix = prefix or MapVote.Config.MapPrefixes
    local autoGamemode = MapVote.Config.AutoGamemode or
                       MapVote.Config.AutoGamemode == nil and true

    local is_expression = false

    if not prefix then
        local info = file.Read(GAMEMODE.Folder .. "/" .. GAMEMODE.FolderName ..
                                   ".txt", "GAME")

        if (info) then
            local info = util.KeyValuesToTable(info)
            prefix = info.maps
        else
            error("MapVote Prefix can not be loaded from gamemode")
        end

        is_expression = true
    else
        if prefix and type(prefix) ~= "table" then prefix = {prefix} end
    end

    local maps = file.Find("maps/*.bsp", "GAME")

    local vote_maps = {}
    local play_counts = {}

    local amt = 0

    for k, map in RandomPairs(maps) do
        local mapstr = map:sub(1, -5):lower()
        local plays = playCount[map]

        if (plays == nil) then 
            plays = 0
        end

        if (not ((not current and game.GetMap():lower() .. ".bsp" == map) or
            (cooldown and table.HasValue(recentmaps, map)))) then

            if FromMapAddon(mapstr) then
                -- RMH: maps from the server's Workshop map addons / map packs, whatever their prefix
                vote_maps[#vote_maps + 1] = map:sub(1, -5)
                play_counts[#play_counts + 1] = plays
                amt = amt + 1
            elseif is_expression then
                if (string.find(map, prefix)) then -- This might work (from gamemode.txt)
                    vote_maps[#vote_maps + 1] = map:sub(1, -5)
                    play_counts[#play_counts + 1] = plays
                    amt = amt + 1
                end
            else
                for k, v in pairs(prefix) do
                    if string.find(map, "^" .. v) then
                        vote_maps[#vote_maps + 1] = map:sub(1, -5)
                        play_counts[#play_counts + 1] = plays
                        amt = amt + 1
                        break
                    end
                end
            end

            if (limit and amt >= limit) then break end
        end
    end

    net.Start("RAM_MapVoteStart")
    net.WriteUInt(#vote_maps, 32)

    for i = 1, #vote_maps do 
        net.WriteString(vote_maps[i]) 
        net.WriteUInt(play_counts[i], 32)
    end

    net.WriteUInt(length, 32)
    net.Broadcast()

    -- RMH: Workshop ids so clients can show a preview for maps they have not downloaded
    local ok, ids = pcall(MapWorkshopIDs)
    ids = ok and ids or {}
    local extra = istable(MapVote.Config.MapWorkshopIDs) and MapVote.Config.MapWorkshopIDs or {}
    local send = {}
    for i = 1, #vote_maps do
        local m = string.lower(vote_maps[i])
        local id = extra[vote_maps[i]] or extra[m]
        -- a map pack's preview shows the pack, not the map: leave those maps to their local thumbnail
        if not id and ids[m] and (addon_mapcount and addon_mapcount[ids[m]] or 0) <= 1 then id = ids[m] end
        if not id then id = MapVote.ThumbWorkshopIDs[m] end
        local okf, t = pcall(ServerThumb, vote_maps[i])
        t = okf and t or nil
        send[#send + 1] = {vote_maps[i], id and tonumber(id) and tostring(id) or "", t and t.crc or "", t and t.ext or ""}
    end
    for _, p in player.Iterator() do p.rmh_thumbs_sent = nil end
    net.Start("RMH_MapVoteThumbs")
    net.WriteUInt(#send, 16)
    for _, v in ipairs(send) do
        net.WriteString(v[1])
        net.WriteString(v[2])
        net.WriteString(v[3]) -- CRC of the server's own thumbnail file ("" = none)
        net.WriteString(v[4])
    end
    net.Broadcast()

    MapVote.Allow = true
    MapVote.CurrentMaps = vote_maps
    MapVote.Votes = {}

    timer.Create("RAM_MapVote", length, 1, function()
        MapVote.Allow = false
        local map_results = {}

        for k, v in pairs(MapVote.Votes) do
            if (not map_results[v]) then map_results[v] = 0 end

            for k2, v2 in pairs(player.GetAll()) do
                if (v2:SteamID() == k) then
                    map_results[v] = map_results[v] + 1
                end
            end

        end

        CoolDownDoStuff()

        local winner = table.GetWinningKey(map_results) or 1

        local map = MapVote.CurrentMaps[winner]

        -- RMH: no candidate maps (every map on cooldown / prefix matched nothing) used to error on
        -- string.match(nil) and leave the server stuck after end2prep was stopped. Fall back to the
        -- mapcycle's next map, or the current map.
        if not map then
            map = game.GetMapNext and game.GetMapNext() or ""
            if map == "" then map = game.GetMap() end
            winner = 0
        end

        net.Start("RAM_MapVoteUpdate")
        net.WriteUInt(MapVote.UPDATE_WIN, 3)

        net.WriteUInt(winner, 32)
        net.Broadcast()

        local gamemode = nil

        if (autoGamemode) then
            -- check if map matches a gamemode's map pattern
            for k, gm in pairs(engine.GetGamemodes()) do
                -- ignore empty patterns
                if (gm.maps and gm.maps ~= "") then
                    -- patterns are separated by "|"
                    for k2, pattern in pairs(string.Split(gm.maps, "|")) do
                        if (string.match(map, pattern)) then
                            gamemode = gm.name
                            break
                        end
                    end
                end
            end
        end

        timer.Simple(4, function()
            if (hook.Run("MapVoteChange", map) ~= false) then
                if (callback) then
                    callback(map)
                else
                    -- if map requires another gamemode then switch to it
                    if (gamemode and gamemode ~= engine.ActiveGamemode()) then
                        RunConsoleCommand("gamemode", gamemode)
                    end
                    RunConsoleCommand("changelevel", map)
                end
            end
        end)
    end)
end

hook.Add("Shutdown", "RemoveRecentMaps", function()
    if file.Exists("mapvote/recentmaps.txt", "DATA") then
        file.Delete("mapvote/recentmaps.txt")
    end
end)

function MapVote.Cancel()
    if MapVote.Allow then
        MapVote.Allow = false

        net.Start("RAM_MapVoteCancel")
        net.Broadcast()

        timer.Remove("RAM_MapVote")
        if RTV then RTV.ChangingMaps = false end -- RMH: allow a new RTV after a cancel

        -- RMH: TTT stops "end2prep" when a vote starts; after a cancelled vote nothing restarted it and the
        -- server sat in post-round forever.
        if GAMEMODE_NAME == "terrortown" and GetRoundState and GetRoundState() == ROUND_POST and PrepareRound then
            timer.Create("end2prep", 5, 1, PrepareRound)
        end
    end
end
