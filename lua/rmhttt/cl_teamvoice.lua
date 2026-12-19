-- RMH TTT - traitor team voice: let go of Shift and the mic turns off, whatever happened in between.
--
-- TTT turns team voice on when a traitor presses +speed (Shift) and off when they release it, but only while
-- they are still an active traitor. When the round ends (or the traitor dies) while Shift is held, the release
-- is ignored and the mic stays open until Shift is pressed and released again. This remembers that +speed
-- started team voice and turns the mic off as soon as Shift is up, even if the player is no longer a traitor.

if not CLIENT then return end

local started = false -- +speed turned team voice on and it hasn't been turned off since

local function BoundKeyDown(bind, fallback)
	local name = input.LookupBinding(bind)
	local code = name and input.GetKeyCode(name) or fallback
	return code and code > 0 and input.IsButtonDown(code) or false
end

local function SpeedHeld(lp)
	if lp.KeyDown and lp:KeyDown(IN_SPEED) then return true end
	return BoundKeyDown("+speed", KEY_LSHIFT)
end

local function StopTeamVoice()
	if VOICE and VOICE.isTeam ~= nil then VOICE.isTeam = false end
	if permissions and permissions.EnableVoiceChat then
		permissions.EnableVoiceChat(false)
	else
		RunConsoleCommand("-voicerecord")
	end
end

hook.Add("PlayerBindPress", "RMH_TeamVoiceRelease", function(ply, bind, pressed)
	if pressed and bind == "+speed" and IsValid(ply) and ply.IsActiveTraitor and ply:IsActiveTraitor() then
		started = true
	end
	-- no return value: TTT's own handler still turns team voice on
end)

hook.Add("Think", "RMH_TeamVoiceRelease", function()
	if not started then return end
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	if SpeedHeld(lp) then return end
	started = false
	-- someone holding their normal voice key keeps talking
	if BoundKeyDown("+voicerecord") then return end
	StopTeamVoice()
end)
