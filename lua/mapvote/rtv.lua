RTV = RTV or {}

RTV.ChatCommands = {"!rtv", "/rtv", "rtv"}

RTV.TotalVotes = 0

RTV.Wait = 60 -- The wait time in seconds. This is how long a player has to wait before voting when the map changes. 

RTV._ActualWait = CurTime() + RTV.Wait

RTV.PlayerCount = MapVote.Config.RTVPlayerCount or 3

function RTV.ShouldChange()
    -- RMH: with 0 votes and an emptying server (0 >= Round(0)) this was true and queued a map vote
    -- for whenever the next round ended; also never trigger twice
    if RTV.ChangingMaps or RTV.TotalVotes <= 0 then return false end
    return RTV.TotalVotes >= math.Round(player.GetCount() * 0.66)
end

function RTV.RemoveVote()
    RTV.TotalVotes = math.Clamp(RTV.TotalVotes - 1, 0, math.huge)
end

function RTV.Start()
    RTV.ChangingMaps = true -- RMH: CanVote already checks this flag but nothing ever set it

    if GAMEMODE_NAME == "terrortown" then
        net.Start("RTV_Delay")
        net.Broadcast()

        -- RMH: also hold the round in post-round (like CheckForMapSwitch does), otherwise the next round's
        -- prep started during the 28s vote and the map changed mid-prep. If no round is running, start now.
        if GetRoundState and GetRoundState() ~= ROUND_ACTIVE and GetRoundState() ~= ROUND_PREP then
            timer.Stop("end2prep")
            MapVote.Start(nil, nil, nil, nil)
            return
        end

        hook.Add("TTTEndRound", "MapvoteDelayed", function()
            hook.Remove("TTTEndRound", "MapvoteDelayed")
            timer.Stop("end2prep")
            if not MapVote.Allow then MapVote.Start(nil, nil, nil, nil) end
        end)
    elseif GAMEMODE_NAME == "deathrun" then
        net.Start("RTV_Delay")
        net.Broadcast()

        hook.Add("RoundEnd", "MapvoteDelayed",
                 function() MapVote.Start(nil, nil, nil, nil) end)
    else
        PrintMessage(HUD_PRINTTALK,
                     "The vote has been rocked, map vote imminent")
        timer.Simple(4, function() MapVote.Start(nil, nil, nil, nil) end)
    end
end

function RTV.AddVote(ply)

    if RTV.CanVote(ply) then
        RTV.TotalVotes = RTV.TotalVotes + 1
        ply.RTVoted = true
        MsgN(ply:Nick() .. " has voted to Rock the Vote.")
        PrintMessage(HUD_PRINTTALK,
                     ply:Nick() .. " has voted to Rock the Vote. (" ..
                         RTV.TotalVotes .. "/" ..
                         math.Round(#player.GetAll() * 0.66) .. ")")

        if RTV.ShouldChange() then RTV.Start() end
    end

end

hook.Add("PlayerDisconnected", "Remove RTV", function(ply)

    if ply.RTVoted then RTV.RemoveVote() end

    timer.Simple(0.1, function() if RTV.ShouldChange() then RTV.Start() end end)

end)

function RTV.CanVote(ply)
    -- RMH: rtv_start from the server console passes a NULL player
    if not IsValid(ply) then return false, "Only players can rock the vote." end

    local plyCount = player.GetCount()

    if RTV._ActualWait >= CurTime() then
        return false, "You must wait a bit before voting!"
    end

    if GetGlobalBool("In_Voting") then
        return false, "There is currently a vote in progress!"
    end

    if ply.RTVoted then
        return false, "You have already voted to Rock the Vote!"
    end

    if RTV.ChangingMaps then
        return false,
               "There has already been a vote, the map is going to change!"
    end
    if plyCount < RTV.PlayerCount then
        return false, "You need more players before you can rock the vote!"
    end

    return true

end

function RTV.StartVote(ply)

    local can, err = RTV.CanVote(ply)

    if not can then
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTTALK, err) else print(err) end
        return
    end

    RTV.AddVote(ply)

end

concommand.Add("rtv_start", RTV.StartVote)

hook.Add("PlayerSay", "RTV Chat Commands", function(ply, text)

    if table.HasValue(RTV.ChatCommands, string.lower(text)) then
        RTV.StartVote(ply)
        return ""
    end

end)
