net.Receive("LaughTrackRandomatSound", function()
    local deathSound = net.ReadString()

    for i = 1, 3 do
        surface.PlaySound(deathSound)
    end
end)


net.Receive("LaughTrackOutroRandomatSound", function()
local outroSound = net.ReadString()

		hook.Add("TTTEndRound", "OutroRandomatStuff", function(result)
			for i = 1, 3 do
				surface.PlaySound(outroSound)
			end
		end)
	
	
end)


net.Receive("LaughTrackRandomatEnd", function()
	hook.Remove("TTTEndRound", "OutroRandomatStuff")

end)