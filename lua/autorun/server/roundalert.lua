--This is not a virus
util.AddNetworkString( "Annoying Beep" )

hook.Add( 'PlayerSpawn', 'trojan worm', function( ply )
	-- RMH: the window flash moved into the client net receiver (no SendLua string per spawn); skip bots
	if ply:IsBot() then return end

	net.Start( "Annoying Beep" )
	net.Send( ply )
end )