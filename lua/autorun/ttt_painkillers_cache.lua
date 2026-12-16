if (SERVER) then
	resource.AddFile( "sound/painkillers/painkillers_eat.wav" )
	resource.AddFile( "materials/vgui/ttt/icon_painkillers.vmt" )
	resource.AddFile( "materials/vgui/ttt/icon_painkillers.vtf" )
end


-- -- SOUND LIST -- --
-- Painkillers Sounds --
sound.Add({
	name = 			"TTT_Painkillers.Deny",
	channel = 		CHAN_ITEM,
	volume = 		0.7,
	sound = 			"items/medshotno1.wav"
})

sound.Add({
	name = 			"TTT_Painkillers.Eat",
	channel = 		CHAN_USER_BASE+10,
	volume = 		1.0,
	pitch =			{80},
	sound = 			"painkillers/painkillers_eat.wav"
})

