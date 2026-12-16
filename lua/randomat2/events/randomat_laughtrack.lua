local EVENT = {}
EVENT.Title = "Laugh Track"
EVENT.Description = "Everyone hears canned laughter when someone dies"
EVENT.id = "laughtrack"

EVENT.Categories = {"fun", "deathtrigger", "smallimpact"}


util.AddNetworkString("LaughTrackRandomatSound")
util.AddNetworkString("LaughTrackOutroRandomatSound")
util.AddNetworkString("LaughTrackRandomatEnd")


function EVENT:Begin()
    -- Plays a randoman canned laughter sound whenever someone dies
    local laughtrackSounds = {"randomat/laughtrack01.wav", "randomat/laughtrack02.wav", "randomat/laughtrack03.wav", "randomat/laughtrack04.wav", "randomat/laughtrack05.wav", "randomat/laughtrack06.wav", "randomat/laughtrack07.wav", "randomat/laughtrack08.wav", "randomat/laughtrack09.wav"}
    self:AddHook("DoPlayerDeath", function(ply, attacker, dmginfo)
        local deathSound =laughtrackSounds[math.random(1, #laughtrackSounds)]
        net.Start("LaughTrackRandomatSound")
        net.WriteString(deathSound)
        net.Broadcast()
    end)

	
	local outroSound = "randomat/laughtrackoutro.wav" -- RMH: was an accidental global
    net.Start("LaughTrackOutroRandomatSound")
    net.WriteString(outroSound)
    net.Broadcast()
end

function EVENT:End()
net.Start("LaughTrackRandomatEnd")
net.Broadcast()
end




Randomat:register(EVENT)