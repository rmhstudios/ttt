CreateClientConVar( "roundalert_sound", "sound/common/warning.wav", true, false, "This affects the sound played when spawned while minimized." )

net.Receive( "Annoying Beep", function( len, pl )
	if system.HasFocus() then return end
	-- RMH: optional (Sound page of the !rmh menu)
	local cv = GetConVar( "rmh_snd_roundalert" )
	if cv and not cv:GetBool() then return end
	system.FlashWindow() -- RMH: was sent by the server as SendLua
	
	sound.PlayFile( GetConVar( "roundalert_sound" ):GetString(), "", function( alert ) if ( IsValid( alert ) ) then alert:Play() end end )
end )