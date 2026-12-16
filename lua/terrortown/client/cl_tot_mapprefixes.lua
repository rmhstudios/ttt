-- Town of Terror - Map Prefix List (CLIENT): net.Receive lives here once since two files (mapconfig + config) need it and net.Receive only keeps the last registration

if not CLIENT then return end

TOT_MapPrefixes = TOT_MapPrefixes or { "ttt_", "cs_" }

local Listeners = {}

function TOT_OnMapPrefixesUpdated( fn )
	table.insert( Listeners, fn )
end

local function NotifyListeners()
	for _, fn in ipairs( Listeners ) do fn( TOT_MapPrefixes ) end
end

function TOT_RequestMapPrefixes()
	net.Start( "totmapconfig_prefixes_request" )
	net.SendToServer()
end

function TOT_SaveMapPrefixes( prefixes )
	TOT_MapPrefixes = prefixes

	net.Start( "totmapconfig_prefixes_save" )
	net.WriteUInt( #prefixes, 8 )
	for _, prefix in ipairs( prefixes ) do
		net.WriteString( prefix )
	end
	net.SendToServer()

	NotifyListeners()
end

net.Receive( "totmapconfig_prefixes_data", function()
	local count = net.ReadUInt( 8 )
	local prefixes = {}
	for i = 1, count do
		table.insert( prefixes, net.ReadString() )
	end

	TOT_MapPrefixes = prefixes
	NotifyListeners()
end )
