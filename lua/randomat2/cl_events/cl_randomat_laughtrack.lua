net.Receive("LaughTrackRandomatSound", function()
    local deathSound = net.ReadString()

    -- RMH: was played 3 times at once (about +9.5 dB, clipping); once is loud enough
    surface.PlaySound(deathSound)
end)


net.Receive("LaughTrackOutroRandomatSound", function()
local outroSound = net.ReadString()

		hook.Add("TTTEndRound", "OutroRandomatStuff", function(result)
			-- RMH: the outro is music: play it once (it was played 3 times at once) through the RMH sound
			-- helper so it follows the Music volume and rmh_snd_event_music
			if RMHTTT and RMHTTT.Sound and RMHTTT.Sound.PlayMusic then
				RMHTTT.Sound.PlayMusic(outroSound, {id = "randomat_laughtrack_outro", toggle = "rmh_snd_event_music"})
			else
				surface.PlaySound(outroSound)
			end
		end)
	
	
end)


net.Receive("LaughTrackRandomatEnd", function()
	hook.Remove("TTTEndRound", "OutroRandomatStuff")

end)