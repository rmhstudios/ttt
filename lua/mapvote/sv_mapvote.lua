util.AddNetworkString("RAM_MapVoteStart")
util.AddNetworkString("RAM_MapVoteUpdate")
util.AddNetworkString("RAM_MapVoteCancel")
util.AddNetworkString("RTV_Delay")
util.AddNetworkString("RMH_MapVoteThumbs")

-- RMH: map -> Workshop id of the mounted addon that holds it. Players only download a map's addon when
-- that map is played, so they usually lack the thumbnails of the other maps in the vote. Clients fetch
-- the Workshop preview image instead. Maps installed by hand can be listed in mapvote/config.txt as
-- "MapWorkshopIDs": {"ttt_mymap": "123456789"}.
local map_wsid
local function MapWorkshopIDs()
    if map_wsid then return map_wsid end
    map_wsid = {}
    for _, a in ipairs(engine.GetAddons() or {}) do
        if a.mounted ~= false and a.wsid and a.title and a.title ~= "" then
            for _, f in ipairs(file.Find("maps/*.bsp", a.title) or {}) do
                local m = string.lower(string.StripExtension(f))
                if not map_wsid[m] then map_wsid[m] = tostring(a.wsid) end
            end
        end
    end
    return map_wsid
end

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

            if is_expression then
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
        local id = extra[vote_maps[i]] or extra[m] or ids[m]
        if id and tonumber(id) then send[#send + 1] = {vote_maps[i], tostring(id)} end
    end
    net.Start("RMH_MapVoteThumbs")
    net.WriteUInt(#send, 16)
    for _, v in ipairs(send) do
        net.WriteString(v[1])
        net.WriteString(v[2])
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
