-- RMH TTT - pings (client): the ping key, the markers on screen and the F1 > Pings page.
--
--   rmh_ping_key    109 (middle mouse)   key that pings; any key or mouse button (F1 > Pings to change it)
--   rmh_ping_sound  1                    sound when a ping appears
--   rmh_ping_show   1                    show other players' pings (0 hides them; yours still go out)
--   rmh_ping                             console command, bindable: bind g rmh_ping
--
-- Press once: a ping on what you look at (spot, player, body, item). Twice quickly: a red danger ping.
-- Traitor team: hold Walk (ALT) while pinging to ping only your team.

local R = RMHTTT
local P = R.Ping
local T = R.Theme

local function S(px) return T.S(px) end
local function F(size, weight)
	if R.Skin and R.Skin.F then return R.Skin.F(size, weight) end
	return T.Font(size, weight)
end

local cv_key = CreateClientConVar("rmh_ping_key", tostring(MOUSE_MIDDLE or 109), true, false, "Key that pings (button code; F1 > Pings)")
local cv_sound = CreateClientConVar("rmh_ping_sound", "1", true, false, "Play a sound when a ping appears", 0, 1)
local cv_show = CreateClientConVar("rmh_ping_show", "1", true, false, "Show other players' pings", 0, 1)

function P.KeyName()
	local code = cv_key:GetInt()
	if code <= 0 then return "unbound" end
	local name = input.GetKeyName(code)
	return name and string.upper(name) or "?"
end

---------------------------------------------------------------------------
-- sending
---------------------------------------------------------------------------
local last_press = 0

function P.Ping()
	if not P.cv_enabled:GetBool() then return end
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local now = RealTime()
	local danger = now - last_press < 0.35
	last_press = danger and 0 or now -- a third press starts a new ping
	net.Start("RMH_Ping")
	net.WriteBool(lp:KeyDown(IN_WALK))
	net.WriteBool(danger)
	net.SendToServer()
end

concommand.Add("rmh_ping", function() P.Ping() end)

local was_down = false
hook.Add("Think", "RMH_PingKey", function()
	local code = cv_key:GetInt()
	if code <= 0 then return end
	local down = input.IsButtonDown(code)
	if down and not was_down then
		-- not while typing or with a menu/cursor up
		local lp = LocalPlayer()
		if not (gui.IsGameUIVisible() or vgui.CursorVisible() or (IsValid(lp) and lp:IsTyping())) then
			P.Ping()
		end
	end
	was_down = down
end)

---------------------------------------------------------------------------
-- receiving
---------------------------------------------------------------------------
local pings = {}   -- list of {id, owner, name, kind, pos, label, team, danger, dead, born}
local PER_PLAYER = 3

local function Remove(i) table.remove(pings, i) end

net.Receive("RMH_PingShow", function()
	local p = {
		id = net.ReadUInt(16), owner = net.ReadEntity(), kind = net.ReadUInt(3), pos = net.ReadVector(),
		label = net.ReadString(), cls = net.ReadString(), team = net.ReadBool(), danger = net.ReadBool(),
		dead = net.ReadBool(), born = RealTime(),
	}
	local lp = LocalPlayer()
	if not cv_show:GetBool() and p.owner ~= lp then return end
	p.name = IsValid(p.owner) and p.owner:Nick() or "?"

	-- the danger version replaces the ping it came from; a player's oldest ping goes past PER_PLAYER
	local mine = 0
	for i = #pings, 1, -1 do
		local q = pings[i]
		if q.id == p.id and q.owner == p.owner then
			Remove(i)
		elseif q.owner == p.owner then
			mine = mine + 1
			if mine >= PER_PLAYER then Remove(i) end
		end
	end
	if p.kind == P.KIND_ITEM and p.cls ~= "" then
		local w = weapons.GetStored(p.cls)
		local name = w and w.PrintName
		if not name then
			local e = scripted_ents.GetStored(p.cls)
			name = e and e.t and e.t.PrintName
		end
		p.label = (isstring(name) and name ~= "") and (LANG and LANG.TryTranslation(name) or name) or "Item"
	end
	pings[#pings + 1] = p

	if cv_sound:GetBool() then
		surface.PlaySound(p.danger and "buttons/button17.wav" or "buttons/blip1.wav")
	end
end)

hook.Add("TTTPrepareRound", "RMH_Ping", function() pings = {} end)
hook.Add("TTTBeginRound", "RMH_Ping", function() pings = {} end)

---------------------------------------------------------------------------
-- drawing
---------------------------------------------------------------------------
local KIND_COLOR = {
	[0] = Color(255, 255, 255), -- spot
	[1] = Color(255, 205, 60),  -- player
	[2] = Color(190, 150, 255), -- body
	[3] = Color(90, 210, 255),  -- item
}
local DANGER = Color(235, 70, 60)
local SHADOW = Color(0, 0, 0, 180)
local SUB = Color(230, 230, 230)
local KIND_TEXT = {[0] = "Look here", [1] = "Player", [2] = "Body", [3] = "Item"}

local function Title(p)
	if p.kind == P.KIND_SPOT then return p.danger and "Danger!" or "Look here" end
	if p.kind == P.KIND_PLAYER then return p.danger and ("Watch " .. p.label .. "!") or p.label end
	return p.label ~= "" and p.label or KIND_TEXT[p.kind]
end

local function DrawMarker(x, y, r, col, danger, pulse)
	-- outer ring + filled centre; a danger ping is a diamond
	draw.NoTexture()
	if pulse > 0 then
		surface.DrawCircle(x, y, r + pulse * S(18), col.r, col.g, col.b, 255 * (1 - pulse))
	end
	if danger then
		local d = r * 1.15
		surface.SetDrawColor(0, 0, 0, 150)
		surface.DrawPoly({{x = x, y = y - d - 2}, {x = x + d + 2, y = y}, {x = x, y = y + d + 2}, {x = x - d - 2, y = y}})
		surface.SetDrawColor(col.r, col.g, col.b, 255)
		surface.DrawPoly({{x = x, y = y - d}, {x = x + d, y = y}, {x = x, y = y + d}, {x = x - d, y = y}})
		draw.SimpleText("!", F(16, 900), x, y, color_black, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		surface.DrawCircle(x, y, r + 1, 0, 0, 0, 150)
		surface.DrawCircle(x, y, r, col.r, col.g, col.b, 255)
		surface.DrawCircle(x, y, r - 1, col.r, col.g, col.b, 255)
		R.Skin.Box(x - r * 0.45, y - r * 0.45, r * 0.9, r * 0.9, col, r * 0.45)
	end
end

local function Edge(sx, sy, margin)
	-- clamp a point to the screen's edge along the line from the centre
	local cx, cy = ScrW() / 2, ScrH() / 2
	local dx, dy = sx - cx, sy - cy
	local hw, hh = cx - margin, cy - margin
	local k = math.min(hw / math.max(math.abs(dx), 0.001), hh / math.max(math.abs(dy), 0.001))
	if k >= 1 then return sx, sy, false end
	return cx + dx * k, cy + dy * k, true
end

hook.Add("HUDPaint", "RMH_Pings", function()
	if #pings == 0 then return end
	local life = P.cv_duration:GetFloat()
	local now = RealTime()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local eye = lp:EyePos()
	local fwd = lp:EyeAngles():Forward()
	local r = S(9)

	for i = #pings, 1, -1 do
		local p = pings[i]
		local age = now - p.born
		if age > life then
			Remove(i)
		else
			local alpha = math.min(1, age / 0.15, (life - age) / 0.8)
			local col = p.danger and DANGER or KIND_COLOR[p.kind] or color_white
			local scr = p.pos:ToScreen()
			local behind = fwd:Dot(p.pos - eye) < 0
			local sx, sy = scr.x, scr.y
			if behind then
				-- behind you: mirror the projected point and push it far out, so it sticks to the right edge
				local cx, cy = ScrW() / 2, ScrH() / 2
				local dx, dy = (ScrW() - sx) - cx, (ScrH() - sy) - cy
				if math.abs(dx) + math.abs(dy) < 1 then dy = 1 end
				sx, sy = cx + dx * 1000, cy + dy * 1000
			end
			local ex, ey, clamped = Edge(sx, sy, S(40))
			clamped = clamped or behind

			surface.SetAlphaMultiplier(alpha)
			local pulse = age < 0.6 and age / 0.6 or 0
			DrawMarker(ex, ey, r, col, p.danger, pulse)

			if clamped then
				-- arrow towards the ping
				local ang = math.atan2(ey - ScrH() / 2, ex - ScrW() / 2)
				local ax, ay = ex + math.cos(ang) * (r + S(8)), ey + math.sin(ang) * (r + S(8))
				local s = S(7)
				surface.SetDrawColor(col.r, col.g, col.b, 255)
				draw.NoTexture()
				surface.DrawPoly({
					{x = ax + math.cos(ang) * s, y = ay + math.sin(ang) * s},
					{x = ax + math.cos(ang + 2.3) * s, y = ay + math.sin(ang + 2.3) * s},
					{x = ax + math.cos(ang - 2.3) * s, y = ay + math.sin(ang - 2.3) * s},
				})
			else
				local dist = math.Round(eye:Distance(p.pos) * 0.01905)
				local title = Title(p)
				local sub = p.name .. "  " .. dist .. " m"
				if p.team then sub = "TEAM  " .. sub end
				if p.dead then sub = "DEAD  " .. sub end
				local ty = ey - r - S(4)
				draw.SimpleTextOutlined(title, F(15, 700), ex, ty - S(14), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, SHADOW)
				local subcol = p.team and R.RoleColor(ROLE_TRAITOR or 1) or SUB
				draw.SimpleTextOutlined(sub, F(12, 600), ex, ty, subcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, SHADOW)
			end
			surface.SetAlphaMultiplier(1)
		end
	end
end)

---------------------------------------------------------------------------
-- F1 > Pings
---------------------------------------------------------------------------
local function BuildPage(parent)
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	local C = R.Controls

	C.Header(canvas, "Pings", "Mark a spot, a player, a body or an item for others")
	C.Help(canvas, "Press your ping key while looking at something. Press it twice quickly for a red danger ping. "
		.. "Traitors: hold Walk (" .. string.upper(input.LookupBinding("+walk", true) or "ALT") .. ") while pinging to ping only "
		.. "your team. When you are dead, only other dead players and spectators see your pings.")

	local row = C.Row(canvas, 34)
	local lbl = C.Label(row, "Ping key", 15, 600)
	lbl:Dock(LEFT)
	lbl:SetWide(S(160))
	local binder = vgui.Create("DBinder", row)
	binder:Dock(LEFT)
	binder:SetWide(S(180))
	binder:SetValue(cv_key:GetInt())
	binder.OnChange = function(_, code) RunConsoleCommand("rmh_ping_key", tostring(code)) end
	if C.Themify then C.Themify(row) end
	C.Help(canvas, "Click the box, then press a key or mouse button (Escape clears it). You can also bind any key to "
		.. "the rmh_ping command.")

	for _, opt in ipairs({
		{"Ping sound", "rmh_ping_sound", "A short beep when a ping appears"},
		{"Show other players' pings", "rmh_ping_show", "Turn off to hide everyone else's pings"},
	}) do
		local cb = vgui.Create("RMHCheckbox", canvas)
		cb:Dock(TOP)
		cb:DockMargin(0, 0, 0, S(6))
		cb:SetText(opt[1])
		cb:SetDescription(opt[3])
		cb:SetConVar(opt[2])
	end
	return scroll
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.pings then return end
	R.Settings.Register("pings", {title = "Pings", icon = "icon16/flag_red.png", order = 25, build = BuildPage})
end
Register()
hook.Add("Initialize", "RMH_PingPage", Register)
