-- RMH Sprint : client input
--
-- Works out whether the player wants to sprint and adds SP.SPRINT_BUTTON to
-- the outgoing usercmd. This is done from two hooks (CreateMove and
-- InputMouseApply) because some addons return a value from CreateMove,
-- which skips the remaining CreateMove hooks for that frame (Clientside
-- Hitreg does this while you are shooting). Adding the button twice is
-- harmless.

local SP = RMHSprint

local IN_SPRINT = SP.SPRINT_BUTTON

-- key modes: 1 = Shift (default), 2 = custom key, 3 = double-tap, 4 = use key
local KEY_MODE_CUSTOM    = 2
local KEY_MODE_DOUBLETAP = 3
local KEY_MODE_USE       = 4

---------------------------------------------------------------------------
-- Key helpers
---------------------------------------------------------------------------
local bindCache = {}
local bindCacheTime = 0

-- Key code currently bound to a command such as "+speed" (cached).
local function BoundKey(command)
	local now = RealTime()
	if now - bindCacheTime > 2 then
		bindCache = {}
		bindCacheTime = now
	end

	local code = bindCache[command]
	if code == nil then
		code = false
		local name = input.LookupBinding(command, true)
		if name then
			local c = input.GetKeyCode(name)
			if c and c > 0 then code = c end
		end
		bindCache[command] = code
	end

	return code or nil
end

local function ButtonDown(code)
	if not code or code <= 0 then return false end
	return input.IsButtonDown(code)
end

-- Don't react to keys while typing in chat or a text box.
local function InputBlocked()
	if gui.IsGameUIVisible() then return true end
	if IsValid(vgui.GetKeyboardFocus()) then return true end
	local lp = LocalPlayer()
	if IsValid(lp) and lp:IsTyping() then return true end
	return false
end

---------------------------------------------------------------------------
-- Desire calculation (once per frame)
---------------------------------------------------------------------------
local lastFrame = -1
local desire = false

local toggleOn = false
local lastHeld = false

local dtLastRelease = -10
local dtForwardWasDown = false
local dtActive = false

local function ForwardDown()
	local fwd = BoundKey("+forward") or KEY_W
	if ButtonDown(fwd) then return true end
	local lp = LocalPlayer()
	return IsValid(lp) and lp:KeyDown(IN_FORWARD)
end

local function IsTraitorSide(lp)
	return lp.GetTraitor and lp:GetTraitor() or false
end

local function HeldFromMode(cmd, lp)
	-- Optional separate key for traitors, so traitors can keep Shift for
	-- team voice chat (in TTT, holding +speed talks to your traitor buddies).
	local tkey = SP.ClInt("traitor_key")
	if tkey > 0 and IsTraitorSide(lp) then
		return ButtonDown(tkey)
	end

	local mode = SP.ClInt("key_mode")

	if mode == KEY_MODE_CUSTOM then
		return ButtonDown(SP.ClInt("key"))

	elseif mode == KEY_MODE_DOUBLETAP then
		local fwd = ForwardDown()
		local now = RealTime()
		if fwd and not dtForwardWasDown then
			if now - dtLastRelease <= math.Clamp(SP.ClFloat("doubletap_window"), 0.05, 1) then
				dtActive = true
			end
		elseif not fwd and dtForwardWasDown then
			dtLastRelease = now
			dtActive = false
		end
		dtForwardWasDown = fwd
		return dtActive and fwd

	elseif mode == KEY_MODE_USE then
		if cmd and cmd:KeyDown(IN_USE) then return true end
		return ButtonDown(BoundKey("+use") or KEY_E)
	end

	-- KEY_MODE_SHIFT (default, mode == 1 or anything unknown)
	if cmd and cmd:KeyDown(IN_SPEED) then return true end
	return ButtonDown(BoundKey("+speed") or KEY_LSHIFT)
end

local function ComputeDesire(cmd)
	local lp = LocalPlayer()
	if not IsValid(lp) or not SP.IsActive() or not lp:Alive() then
		toggleOn = false
		lastHeld = false
		return false
	end

	local held = false
	if not InputBlocked() then
		held = HeldFromMode(cmd, lp)
	end

	if not SP.ClBool("toggle") then
		toggleOn = false
		lastHeld = held
		return held
	end

	-- Toggle mode: press once to start, press again (or stop moving, or run
	-- out of stamina) to stop.
	if held and not lastHeld then
		toggleOn = not toggleOn
	end
	lastHeld = held

	if toggleOn then
		local st = SP.GetState(lp)
		local moving = lp:KeyDown(IN_FORWARD) or ForwardDown()
		if SP.GetBool("allow_omni") then
			moving = moving or lp:KeyDown(IN_BACK) or lp:KeyDown(IN_MOVELEFT) or lp:KeyDown(IN_MOVERIGHT)
		end
		if st.exhausted or not moving then
			toggleOn = false
		end
	end

	return toggleOn
end

local function Inject(cmd)
	local frame = FrameNumber()
	if frame ~= lastFrame then
		lastFrame = frame
		desire = ComputeDesire(cmd)
	end

	if desire and not cmd:KeyDown(IN_SPRINT) then
		cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_SPRINT))
	end
end

hook.Add("CreateMove", "RMHSprint_Input", function(cmd)
	Inject(cmd)
	-- no return value: never block other addons
end)

hook.Add("InputMouseApply", "RMHSprint_Input", function(cmd)
	Inject(cmd)
	-- no return value: never block other addons
end)

function SP.ClientWantsSprint()
	return desire
end

---------------------------------------------------------------------------
-- Server corrections
---------------------------------------------------------------------------
net.Receive("RMHSprint_Stamina", function()
	local stamina = net.ReadFloat()
	local exhausted = net.ReadBool()

	local lp = LocalPlayer()
	if not IsValid(lp) then return end

	local st = SP.GetState(lp)
	st.stamina = stamina
	st.exhausted = exhausted
	if stamina >= SP.MAX_STAMINA then
		st.lastSprint = -1000
	end
end)

-- Keep the predicted value close to the server's authoritative value.
hook.Add("Think", "RMHSprint_Reconcile", function()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end

	local st = SP.GetState(lp)
	local sv = lp:GetNW2Float("RMHSprint_Stamina", -1)
	if sv < 0 then return end

	if math.abs(sv - st.stamina) > 10 then
		st.stamina = sv
	end

	local svExhausted = lp:GetNW2Bool("RMHSprint_Exhausted", false)
	if svExhausted and not st.exhausted and st.stamina < SP.GetFloat("min_restart") then
		st.exhausted = true
	end

	-- Not playing (spectator / dead): show what the server says.
	if not lp:Alive() or (lp.IsSpec and lp:IsSpec()) then
		st.stamina = sv
		st.exhausted = svExhausted
		st.sprinting = false
	end
end)
