-- RMH TTT - damage log (client): receives the log from the server and draws it.
--
-- RMHTTT.DamageLog.CreateView(parent) makes the list (vgui "RMHDamageLogView") used by the scoreboard's
-- "Damage log" button (skins/rmh/scoreboard.lua) and the round report's "Damage log" tab (skins/rmh/scoremenu.lua).
-- The view asks the server for the log while it is open (every 3 s while a round is running); the server
-- decides what this player may see (sh_damagelog.lua).
--
-- Filters: All / Kills / Me, and click a name to see only what that player did and had done to them.
-- Rows: kills are red, damage between two players of the same team (when both roles are known) is yellow.

local R = RMHTTT
local DL = R.DamageLog
local T = R.Theme

local function S(px) return T.S(px) end
local function F(size, weight)
	if R.Skin and R.Skin.F then return R.Skin.F(size, weight) end
	return T.Font(size, weight)
end

DL.Data = DL.Data or nil
local next_request = 0

function DL.Request(force)
	if not force and RealTime() < next_request then return end
	next_request = RealTime() + 1.1
	net.Start("RMH_DmgLog_Req")
	-- the version we already hold: the server answers only when it has something newer
	local d = DL.Data
	net.WriteString((d and not d.stale and isstring(d.sig)) and d.sig or "")
	net.SendToServer()
end

net.Receive("RMH_DmgLog", function()
	local len = net.ReadUInt(32)
	if not len or len <= 0 or len > 65536 then return end
	local blob = net.ReadData(len)
	local json = blob and util.Decompress(blob)
	local data = json and util.JSONToTable(json)
	if not istable(data) or not istable(data.entries) or not istable(data.players) then return end
	-- unpack the compact rows
	local entries = {}
	for i, e in ipairs(data.entries) do
		entries[i] = {k = e[1], t = e[2], a = e[3], v = e[4], d = e[5], h = e[6], w = e[7], ty = e[8], ar = e[9], vr = e[10]}
	end
	data.entries = entries
	data.received = RealTime()
	DL.Data = data
	hook.Run("RMH_DamageLogUpdated", data)
end)

-- a fresh round: last round's log is kept until the server sends the new one
hook.Add("TTTBeginRound", "RMH_DamageLog", function()
	if DL.Data then DL.Data.stale = true end
end)

---------------------------------------------------------------------------
-- text helpers
---------------------------------------------------------------------------
local TYPE_LABEL = {
	fall = "Fall damage", burn = "Fire", blast = "Explosion", drown = "Drowning", crush = "Crushed",
	bullet = "Gunfire", slash = "Blade", club = "Melee", shock = "Shock", dissolve = "Dissolved", poison = "Poison",
	sonic = "Sonic", acid = "Acid", push = "Pushed", other = "Unknown",
}

local name_cache = {}
local function Pretty(cls)
	local s = string.gsub(cls, "^weapon_", "")
	s = string.gsub(s, "^ttt_", "")
	s = string.gsub(s, "_proj$", "")
	s = string.gsub(s, "_", " ")
	return (string.gsub(s, "^%l", string.upper))
end

function DL.WeaponName(cls)
	if not isstring(cls) or cls == "" then return nil end
	local n = name_cache[cls]
	if n then return n end
	local w = weapons.GetStored(cls)
	if w and isstring(w.PrintName) and w.PrintName ~= "" then
		n = LANG and LANG.TryTranslation and LANG.TryTranslation(w.PrintName) or w.PrintName
	else
		local e = scripted_ents.GetStored(cls)
		local pn = e and e.t and e.t.PrintName
		if isstring(pn) and pn ~= "" then
			n = LANG and LANG.TryTranslation and LANG.TryTranslation(pn) or pn
		else
			n = Pretty(cls)
		end
	end
	name_cache[cls] = n
	return n
end

function DL.CauseText(e)
	local wn = DL.WeaponName(e.w)
	if e.ty == "push" then return wn and ("Pushed (" .. wn .. ")") or "Pushed" end
	if wn then return wn end
	return TYPE_LABEL[e.ty] or e.ty or "?"
end

function DL.TimeText(t)
	t = math.max(0, tonumber(t) or 0)
	return string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
end

local function KnownRole(role) return isnumber(role) and role >= 0 end

local function TeamDamage(e)
	if e.k ~= DL.KIND_DAMAGE or e.a == 0 or e.a == e.v then return false end
	if not (KnownRole(e.ar) and KnownRole(e.vr)) then return false end
	return R.RoleTeam(e.ar) == R.RoleTeam(e.vr)
end

---------------------------------------------------------------------------
-- the list (paints only the rows in view, so a long round costs nothing)
---------------------------------------------------------------------------
local ROW_H = 26
local skull = Material("HUD/killicons/default")

local LIST = {}

function LIST:Init()
	self.rows = {}
	self.hits = {} -- clickable name areas of the rows on screen: {x, y, w, h, player index}
	self:SetMouseInputEnabled(true)
	self:SetCursor("arrow")
end

function LIST:SetRows(rows)
	self.rows = rows
	self:SetTall(math.max(1, #rows) * S(ROW_H))
end

function LIST:PlayerName(i)
	local d = DL.Data
	local p = d and d.players and d.players[i]
	return p and p.n or nil
end

-- name + role at x; returns the width used. Hidden roles show the name only.
function LIST:DrawWho(i, role, x, y, h, maxw, hits)
	local name = self:PlayerName(i)
	local font = F(14, 600)
	if not name then
		draw.SimpleText("World", font, x, y + h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		return
	end
	local col = KnownRole(role) and R.RoleColor(role) or T.Col("text")
	local shown = R.Skin and R.Skin.Fit and R.Skin.Fit(name, font, maxw * 0.62) or name
	surface.SetFont(font)
	local nw = surface.GetTextSize(shown)
	local hovered = self.hover_player == i
	draw.SimpleText(shown, font, x, y + h / 2, hovered and T.Accent() or col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	if hovered then
		surface.SetDrawColor(T.Accent())
		surface.DrawRect(x, y + h / 2 + S(8), nw, 1)
	end
	hits[#hits + 1] = {x, y, nw, h, i}
	if KnownRole(role) then
		local rn = R.RoleName(role)
		local rf = F(12, 500)
		local rx = x + nw + S(6)
		local rmax = maxw - nw - S(6)
		if rmax > S(30) then
			rn = R.Skin and R.Skin.Fit and R.Skin.Fit(rn, rf, rmax) or rn
			draw.SimpleText(rn, rf, rx, y + h / 2, ColorAlpha(col, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end
end

function LIST:Paint(w, h)
	local rows = self.rows
	local rh = S(ROW_H)
	-- visible range from the scroll offset of the RMHScroll this list lives in
	local scroll = self.scroll
	local top, view = 0, h
	if IsValid(scroll) then
		top = scroll:GetVBar():GetScroll()
		view = scroll:GetTall()
	end
	local first = math.max(1, math.floor(top / rh) + 1)
	local last = math.min(#rows, math.ceil((top + view) / rh) + 1)

	local hits = {}
	self.hits = hits
	local pad = S(8)
	local tw = S(50)
	local dw = S(84)
	local cw = math.Clamp(math.floor(w * 0.28), S(110), S(220))
	local flex = w - pad * 2 - tw - dw - cw - S(30)
	local whow = math.floor(flex / 2)
	local line = T.Col("line")

	for r = first, last do
		local e = rows[r]
		local y = (r - 1) * rh
		if e.k == DL.KIND_KILL then
			surface.SetDrawColor(T.Bad.r, T.Bad.g, T.Bad.b, 38)
			surface.DrawRect(0, y, w, rh)
		elseif TeamDamage(e) then
			surface.SetDrawColor(T.Warn.r, T.Warn.g, T.Warn.b, 30)
			surface.DrawRect(0, y, w, rh)
		elseif r % 2 == 0 then
			surface.SetDrawColor(line.r, line.g, line.b, math.min(line.a, 14))
			surface.DrawRect(0, y, w, rh)
		end

		local x = pad
		draw.SimpleText(DL.TimeText(e.t), F(13, 500), x, y + rh / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		x = x + tw

		if e.k == DL.KIND_KILL and e.a == 0 then
			-- died to the world (or a death nobody caused)
			self:DrawWho(e.v, e.vr, x, y, rh, whow, hits)
			draw.SimpleText("died", F(13, 700), x + whow + S(15), y + rh / 2, T.Bad, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			self:DrawWho(e.a, e.ar, x, y, rh, whow, hits)
			local mx = x + whow + S(15)
			if e.k == DL.KIND_KILL then
				surface.SetMaterial(skull)
				surface.SetDrawColor(255, 255, 255, 230)
				local s = S(16)
				surface.DrawTexturedRect(mx - s / 2, y + (rh - s) / 2, s, s)
			else
				draw.SimpleText(">", F(14, 800), mx, y + rh / 2, T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			self:DrawWho(e.v, e.vr, x + whow + S(30), y, rh, whow, hits)
		end
		x = pad + tw + flex + S(30)

		if e.k == DL.KIND_KILL then
			draw.SimpleText(e.a == e.v and "SUICIDE" or "KILL", F(13, 800), x, y + rh / 2, T.Bad, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			local txt = tostring(e.d) .. (e.h > 1 and ("  x" .. e.h) or "")
			draw.SimpleText(txt, F(14, 700), x, y + rh / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			if TeamDamage(e) then
				surface.SetFont(F(14, 700))
				local tx = surface.GetTextSize(txt)
				draw.SimpleText("TEAM", F(11, 800), x + tx + S(6), y + rh / 2, T.Warn, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end
		x = x + dw

		local cause = DL.CauseText(e)
		if R.Skin and R.Skin.Fit then cause = R.Skin.Fit(cause, F(13, 500), cw) end
		draw.SimpleText(cause, F(13, 500), x, y + rh / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

function LIST:HitAt(mx, my)
	for _, hbox in ipairs(self.hits or {}) do
		if mx >= hbox[1] and mx <= hbox[1] + hbox[3] and my >= hbox[2] and my <= hbox[2] + hbox[4] then
			return hbox[5]
		end
	end
	return nil
end

function LIST:Think()
	if not self:IsHovered() then
		self.hover_player = nil
		return
	end
	local mx, my = self:CursorPos()
	local i = self:HitAt(mx, my)
	if i ~= self.hover_player then
		self.hover_player = i
		self:SetCursor(i and "hand" or "arrow")
	end
end

function LIST:OnMousePressed(code)
	if code ~= MOUSE_LEFT then return end
	local mx, my = self:CursorPos()
	local i = self:HitAt(mx, my)
	if i and self.OnPickPlayer then
		surface.PlaySound("ui/buttonclick.wav")
		self:OnPickPlayer(i)
	end
end

function LIST:OnMouseWheeled(delta)
	if IsValid(self.scroll) then return self.scroll:OnMouseWheeled(delta) end
end

vgui.Register("RMHDamageLogList", LIST, "Panel")

---------------------------------------------------------------------------
-- the view: filter bar + header + list + empty states
---------------------------------------------------------------------------
local VIEW = {}
local BAR_H = 30
local HEAD_H = 22

function VIEW:Init()
	self.filter = "all"
	self.player_filter = nil

	self.bar = vgui.Create("Panel", self)
	self.bar.Paint = function() end
	self.buttons = {}
	local function Btn(id, text, icon)
		local b = vgui.Create("RMHButton", self.bar)
		b:SetText(text)
		b:SetIcon(icon)
		b:SetStyle("tab")
		b:SetFontSize(13, 700)
		b.DoClick = function()
			surface.PlaySound("ui/buttonclick.wav")
			self.filter = id
			self:Rebuild()
		end
		b.filter_id = id
		self.buttons[#self.buttons + 1] = b
		return b
	end
	Btn("all", "All", "icon16/application_view_list.png")
	Btn("kills", "Kills", "icon16/cross.png")
	Btn("me", "Me", "icon16/user.png")

	self.who = vgui.Create("RMHButton", self.bar)
	self.who:SetStyle("primary")
	self.who:SetFontSize(13, 700)
	self.who:SetIcon("icon16/cancel.png")
	self.who:SetVisible(false)
	self.who.DoClick = function()
		surface.PlaySound("ui/buttonclickrelease.wav")
		self.player_filter = nil
		self:Rebuild()
	end

	self.scroll = vgui.Create("RMHScroll", self)
	self.list = vgui.Create("RMHDamageLogList", self.scroll)
	self.scroll:AddItem(self.list)
	self.list.scroll = self.scroll
	self.list.OnPickPlayer = function(_, i)
		self.player_filter = (self.player_filter ~= i) and i or nil
		self:Rebuild()
	end

	hook.Add("RMH_DamageLogUpdated", self, function(s) s:Rebuild() end)
	hook.Add("RMHTTT_ThemeChanged", self, function(s) s:InvalidateLayout() s:Rebuild() end)
	self.next_poll = 0
	self:Rebuild()
end

function VIEW:MyIndex()
	local d = DL.Data
	local lp = LocalPlayer()
	if not (d and IsValid(lp)) then return nil end
	local sid = lp:SteamID64() or ""
	for i, p in ipairs(d.players) do
		if p.s == sid and (sid ~= "" or p.n == lp:Nick()) then return i end
	end
	return nil
end

function VIEW:Rebuild()
	local d = DL.Data
	local rows = {}
	local me = self:MyIndex()
	if d and not d.stale then
		for _, e in ipairs(d.entries) do
			local ok = true
			if self.filter == "kills" then ok = e.k == DL.KIND_KILL
			elseif self.filter == "me" then ok = me ~= nil and (e.a == me or e.v == me) end
			if ok and self.player_filter then ok = e.a == self.player_filter or e.v == self.player_filter end
			if ok then rows[#rows + 1] = e end
		end
	end
	self.list:SetRows(rows)
	for _, b in ipairs(self.buttons) do b:SetSelected(b.filter_id == self.filter) end
	local pname = self.player_filter and self.list:PlayerName(self.player_filter)
	self.who:SetVisible(pname ~= nil)
	if pname then self.who:SetText("Only " .. pname) end
	self:InvalidateLayout()
end

function VIEW:StatusText()
	local d = DL.Data
	if not DL.cv_enabled:GetBool() then return "The damage log is turned off on this server" end
	if not d or d.stale then return "" end
	local parts = {}
	if d.live then parts[#parts + 1] = "Round in progress" end
	if GetRoundState and GetRoundState() == ROUND_PREP then parts[#parts + 1] = "Last round" end
	if d.hidden then parts[#parts + 1] = "roles hidden until the round ends" end
	if d.truncated then parts[#parts + 1] = "oldest entries left out" end
	parts[#parts + 1] = #d.entries .. (#d.entries == 1 and " entry" or " entries")
	return table.concat(parts, "  -  ")
end

function VIEW:Think()
	if not self:IsVisible() then return end
	if not DL.CanRead(LocalPlayer()) then return end
	local d = DL.Data
	local active = GetRoundState and GetRoundState() == ROUND_ACTIVE
	if RealTime() >= self.next_poll and (active or not d or d.stale or not d.final) then
		self.next_poll = RealTime() + 3
		DL.Request()
	end
end

function VIEW:PerformLayout(w, h)
	local bh = S(BAR_H)
	self.bar:SetPos(0, 0)
	self.bar:SetSize(w, bh)
	local x = 0
	for _, b in ipairs(self.buttons) do
		local bw = b:GetLabelWidth() + S(24)
		b:SetSize(bw, bh)
		b:SetPos(x, 0)
		x = x + bw + S(6)
	end
	if self.who:IsVisible() then
		local bw = math.min(self.who:GetLabelWidth() + S(24), w - x - S(10))
		self.who:SetSize(bw, bh)
		self.who:SetPos(x + S(10), 0)
	end
	local top = bh + S(6) + S(HEAD_H)
	self.scroll:SetPos(0, top)
	self.scroll:SetSize(w, math.max(S(40), h - top))
	self.list:SetWide(w - S(12))
end

function VIEW:Paint(w, h)
	local bh = S(BAR_H)
	draw.SimpleText(self:StatusText(), F(12, 500), w - S(4), bh / 2, T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- column headings, matching LIST:Paint
	local y = bh + S(6)
	local lw = w - S(12)
	local pad = S(8)
	local tw, dw = S(50), S(84)
	local cw = math.Clamp(math.floor(lw * 0.28), S(110), S(220))
	local flex = lw - pad * 2 - tw - dw - cw - S(30)
	local whow = math.floor(flex / 2)
	local f, c = F(12, 700), T.Col("dim")
	local hy = y + S(HEAD_H) / 2
	draw.SimpleText("TIME", f, pad, hy, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("ATTACKER", f, pad + tw, hy, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("VICTIM", f, pad + tw + whow + S(30), hy, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("DAMAGE", f, pad + tw + flex + S(30), hy, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText("WEAPON / CAUSE", f, pad + tw + flex + S(30) + dw, hy, c, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	local l = T.Col("line")
	surface.SetDrawColor(l.r, l.g, l.b, l.a)
	surface.DrawRect(0, y + S(HEAD_H) - 1, w, 1)

	-- empty states
	if #self.list.rows == 0 then
		local msg
		local d = DL.Data
		if not DL.cv_enabled:GetBool() then
			msg = "The damage log is turned off on this server."
		elseif not DL.CanRead(LocalPlayer()) then
			msg = DL.cv_dead:GetInt() >= 1
				and "The damage log opens to dead players and spectators during the round, and to everyone once it ends."
				or "The damage log opens once the round ends."
		elseif not d or d.stale then
			msg = "Loading the damage log..."
		elseif #d.entries == 0 then
			msg = "No damage yet this round."
		else
			msg = "Nothing matches this filter."
		end
		draw.SimpleText(msg, F(14, 500), w / 2, y + S(HEAD_H) + S(40), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

vgui.Register("RMHDamageLogView", VIEW, "Panel")

function DL.CreateView(parent)
	return vgui.Create("RMHDamageLogView", parent)
end

-- the scoreboard remembers whether the log or the player list was showing
DL.ShowInScoreboard = DL.ShowInScoreboard or false
