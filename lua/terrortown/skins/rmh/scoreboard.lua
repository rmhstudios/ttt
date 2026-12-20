-- RMH TTT - "rmh" scoreboard for Town of Terror: row colour skin (TOT_RegisterScoreboardSkin) and a complete
-- vgui scoreboard (TOT_RegisterScoreboardPanelSkin "RMHScoreboard").
--
-- Keeps everything vanilla's TTTScoreboard offers and stays API compatible with addons that hook it:
--   * groups Terrorists / Missing in action / Confirmed dead / Spectators (+ groups added through the
--     TTTScoreGroups hook and AddScoreGroup/TTTScoreGroup, e.g. Deathfaker)
--   * ping, deaths, score, karma columns + TTTScoreboardColumns (AddColumn/AddFakeColumn on panel and rows)
--   * sortable headers (ttt_scoreboard_sorting / ttt_scoreboard_ascending, global sboard_sort table)
--   * click a row: tag living players (friend/suspect/avoid/kill/missing) or see corpse search results
--   * mute button, right-click volume slider, TTTScoreboardMenu right-click menu (menu.Player) with extra
--     profile/copy/mute entries and ULX commands when ULX is installed and you have access
--   * TTTScoreboardColorForPlayer (name colour) and TTTScoreboardRowColorForPlayer (row tint, ToT roles)
--   * Town of Terror role chips for players whose role you legitimately know, and scrolling for 64+ players
--   * footer buttons under the list: Help & Settings, Shop (when you can buy) and Show map vote (while a vote runs)
--   * Damage log button (dead players and spectators during the round, everyone after it): swaps the player
--     list for RMHTTT.DamageLog's view (cl_damagelog.lua); the choice is kept until you switch back

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin and RMHTTT.Controls) then return end

local R, T, SK, C = RMHTTT, RMHTTT.Theme, RMHTTT.Skin, RMHTTT.Controls
local function S(px) return T.S(px) end
local function L(key, fb) return SK.Lang(key, fb) end

TOT_RegisterScoreboardSkin("rmh", function(ply, role_data)
	return SK.Alpha(role_data.color, 70)
end)

local ROW_H = 34
local HEAD_H = 28
local MUTE_W = 36
local VBAR_W = 10

local function ColW(lbl) return S((lbl and lbl.Width or 50) * 1.1) end

local transparent = Color(0, 0, 0, 0)

local function SafeColor(c)
	if istable(c) and isnumber(c.r) and isnumber(c.g) and isnumber(c.b) then return c end
	return nil
end

local function NameColor(ply)
	local ok, c = pcall(hook.Call, "TTTScoreboardColorForPlayer", GAMEMODE, ply)
	c = ok and SafeColor(c)
	if not c or (c.r == 255 and c.g == 255 and c.b == 255) then return T.Col("text") end
	return c
end

local function RowTint(ply)
	local ok, c = pcall(hook.Call, "TTTScoreboardRowColorForPlayer", GAMEMODE, ply)
	return ok and SafeColor(c) or transparent
end

---------------------------------------------------------------------------
-- tags / search info (opened row)
---------------------------------------------------------------------------
local TAGS = {
	{txt = "sb_tag_friend", color = Color(46, 204, 113)},
	{txt = "sb_tag_susp", color = Color(241, 196, 15)},
	{txt = "sb_tag_avoid", color = Color(255, 150, 0)},
	{txt = "sb_tag_kill", color = Color(231, 76, 60)},
	{txt = "sb_tag_miss", color = Color(130, 190, 130)},
}

local INFO_TAGS = {}
function INFO_TAGS:Init()
	self.buttons = {}
	for _, tag in ipairs(TAGS) do
		local b = vgui.Create("DButton", self)
		b:SetText("")
		b.tag = tag
		b.Paint = function(s, w, h)
			local p = self.Player
			local on = IsValid(p) and p.sb_tag ~= nil and p.sb_tag.txt == tag.txt
			local hv = C.Anim(s, "hv", s:IsHovered() and 1 or 0)
			SK.Box(0, 0, w, h, SK.Alpha(tag.color, on and 200 or (40 + 50 * hv)), math.min(T.Radius(), math.floor(h / 2)))
			draw.SimpleText(L(tag.txt, tag.txt), SK.F(14, 700), w / 2, h / 2, on and SK.TextOn(tag.color) or T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = function()
			local p = self.Player
			if not IsValid(p) then return end
			if p.sb_tag and p.sb_tag.txt == tag.txt then p.sb_tag = nil else p.sb_tag = tag end
			self:UpdateTag()
		end
		b.DoRightClick = function()
			local p = self.Player
			if IsValid(p) then p.sb_tag = nil self:UpdateTag() end
		end
		self.buttons[#self.buttons + 1] = b
	end
end
function INFO_TAGS:SetPlayer(ply) self.Player = ply end
function INFO_TAGS:UpdatePlayerData() end
function INFO_TAGS:UpdateTag()
	local row = self:GetParent()
	if IsValid(row) then
		row:UpdatePlayerData()
		row:SetOpen(false)
	end
end
function INFO_TAGS:PerformLayout(w, h)
	self:SetTall(S(36))
	local x = S(44)
	for _, b in ipairs(self.buttons) do
		surface.SetFont(SK.F(14, 700))
		local tw = surface.GetTextSize(L(b.tag.txt, b.tag.txt)) + S(24)
		b:SetSize(tw, S(26))
		b:SetPos(x, S(4))
		x = x + tw + S(6)
	end
end
function INFO_TAGS:Paint() end
vgui.Register("RMHScoreInfoTags", INFO_TAGS, "Panel")

local INFO_SEARCH = {}
function INFO_SEARCH:Init()
	self.icons = {}
end
function INFO_SEARCH:SetPlayer(ply)
	self.Player = ply
	self:UpdatePlayerData()
end
function INFO_SEARCH:UpdatePlayerData()
	local p = self.Player
	if not IsValid(p) then return end
	local raw = p.search_result
	if raw == self.Search then return end
	self.Search = raw
	for _, ic in ipairs(self.icons) do if IsValid(ic) then ic:Remove() end end
	self.icons = {}
	if not raw or not PreprocSearch then return end
	local ok, search = pcall(PreprocSearch, raw)
	if not ok or not istable(search) then return end
	search.nick = nil
	for t, info in SortedPairsByMemberValue(search, "p") do
		if istable(info) and info.img then
			local ic
			if t == "lastid" and IsValid(info.ply) then
				ic = vgui.Create("AvatarImage", self)
				ic:SetPlayer(info.ply, 64)
			else
				ic = vgui.Create("DImage", self)
				ic:SetImage(info.img)
			end
			ic:SetTooltip(info.text)
			ic:SetMouseInputEnabled(true)
			ic.text_icon = info.text_icon
			if info.text_icon then
				ic.PaintOver = function(s, w, h)
					SK.Box(0, h - S(16), w, S(16), SK.Scratch(0, 0, 0, 170), 0)
					draw.SimpleText(tostring(s.text_icon), SK.F(12, 700), w / 2, h - S(8), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end
			end
			self.icons[#self.icons + 1] = ic
		end
	end
	self:InvalidateLayout()
end
function INFO_SEARCH:PerformLayout(w, h)
	self:SetTall(S(70))
	local x = S(44)
	local is = S(56)
	for _, ic in ipairs(self.icons) do
		if IsValid(ic) then
			ic:SetSize(is, is)
			ic:SetPos(x, S(6))
			x = x + is + S(6)
		end
	end
end
function INFO_SEARCH:Paint(w, h)
	if #self.icons == 0 then
		draw.SimpleText(L("sb_info_help", "Search this player's body to see results here."), SK.F(14, 500), S(44), h / 2, T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end
vgui.Register("RMHScoreInfoSearch", INFO_SEARCH, "Panel")

---------------------------------------------------------------------------
-- volume popup
---------------------------------------------------------------------------
local volume_popup
local function CloseVolume() if IsValid(volume_popup) then volume_popup:Remove() end end
hook.Add("ScoreboardHide", "RMHScoreboardVolume", CloseVolume)

local function ShowVolume(ply)
	CloseVolume()
	if not IsValid(ply) then return end
	local f = vgui.Create("EditablePanel")
	volume_popup = f
	f:SetSize(S(300), S(70))
	f:SetPos(math.max(0, gui.MouseX() - f:GetWide() - S(10)), math.min(gui.MouseY(), ScrH() - f:GetTall()))
	f:MakePopup()
	f:SetKeyboardInputEnabled(false)
	f.Paint = function(s, w, h)
		SK.Box(0, 0, w, h, T.Col("solid_bg2"), T.Radius())
	end
	local sl = vgui.Create("RMHSlider", f)
	sl:Dock(FILL)
	sl:DockMargin(S(12), S(8), S(12), S(8))
	sl:SetText(L("sb_playervolume", "Player Volume") .. " - " .. ply:Nick())
	sl:SetMinMax(0, 100)
	sl:SetDecimals(0)
	sl:SetSuffix("%")
	sl:SetValue(math.Round((ply:GetVoiceVolumeScale() or 1) * 100), true)
	sl.OnValueChanged = function(_, v) if IsValid(ply) then ply:SetVoiceVolumeScale(v / 100) end end
	sl.OnReleased = function() timer.Simple(0.3, function() if IsValid(f) and not f:IsHovered() and not f:IsChildHovered() then f:Remove() end end) end
	f.Think = function(s)
		if not s:IsHovered() and not s:IsChildHovered() and (input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT)) and not sl.dragging then
			s.outside = (s.outside or 0) + 1
			if s.outside > 2 then s:Remove() end
		end
	end
	timer.Simple(10, function() if IsValid(f) then f:Remove() end end)
end

---------------------------------------------------------------------------
-- right-click menu extras
---------------------------------------------------------------------------
local function ULXTarget(ply)
	if ply:IsBot() then return "$" .. ply:UserID() end
	return "$" .. ply:SteamID()
end

local ULX_CMDS = {
	{cmd = "slay", label = "Slay", icon = "icon16/cross.png"},
	{cmd = "slap", label = "Slap", icon = "icon16/hand.png"},
	{cmd = "goto", label = "Goto", icon = "icon16/arrow_right.png"},
	{cmd = "bring", label = "Bring", icon = "icon16/arrow_left.png"},
	{cmd = "spectate", label = "Spectate", icon = "icon16/eye.png"},
	{cmd = "mute", label = "Chat mute", icon = "icon16/comment_delete.png"},
	{cmd = "gag", label = "Voice gag", icon = "icon16/sound_mute.png"},
	{cmd = "kick", label = "Kick...", icon = "icon16/door_out.png", confirm = true},
}

local function AddDefaultMenu(menu, ply)
	local lp = LocalPlayer()
	if #menu:GetCanvas():GetChildren() > 0 then menu:AddSpacer() end
	if ply ~= lp then
		menu:AddOption(ply:IsMuted() and "Unmute voice" or "Mute voice", function()
			if IsValid(ply) then ply:SetMuted(not ply:IsMuted()) end
		end):SetIcon(ply:IsMuted() and "icon16/sound.png" or "icon16/sound_mute.png")
		menu:AddOption(L("sb_playervolume", "Player Volume") .. "...", function() ShowVolume(ply) end):SetIcon("icon16/sound_low.png")
	end
	if not ply:IsBot() then
		menu:AddOption("Open Steam profile", function() if IsValid(ply) then ply:ShowProfile() end end):SetIcon("icon16/user.png")
		menu:AddOption("Copy SteamID", function() if IsValid(ply) then SetClipboardText(ply:SteamID()) end end):SetIcon("icon16/page_copy.png")
	end
	menu:AddOption("Copy name", function() if IsValid(ply) then SetClipboardText(ply:Nick()) end end):SetIcon("icon16/textfield.png")

	if ULib and ULib.ucl and ULib.ucl.query and ply ~= lp then
		local sub
		for _, c in ipairs(ULX_CMDS) do
			local ok, allowed = pcall(ULib.ucl.query, lp, "ulx " .. c.cmd)
			if ok and allowed then
				if not sub then
					local parent
					sub, parent = menu:AddSubMenu("Admin (ULX)")
					parent:SetIcon("icon16/shield.png")
				end
				sub:AddOption(c.label, function()
					if not IsValid(ply) then return end
					local target = ULXTarget(ply)
					if c.confirm then
						Derma_Query("Really kick " .. ply:Nick() .. "?", "Kick player", "Kick", function()
							RunConsoleCommand("ulx", c.cmd, target)
						end, "Cancel")
					else
						RunConsoleCommand("ulx", c.cmd, target)
					end
				end):SetIcon(c.icon)
			end
		end
	end
end

---------------------------------------------------------------------------
-- player row
---------------------------------------------------------------------------
local ROW = {}

function ROW:Init()
	self.info = nil
	self.open = false
	self.cols = {}
	self:SetText("")

	self:AddColumn(L("sb_ping", "Ping"), function(ply) return ply:Ping() end)
	self:AddColumn(L("sb_deaths", "Deaths"), function(ply) return ply:Deaths() end)
	self:AddColumn(L("sb_score", "Score"), function(ply) return ply:Frags() end)
	local kc = self:AddColumn(L("sb_karma", "Karma"), function(ply) return math.Round(ply:GetBaseKarma()) end)
	kc.ShouldShow = function() return KARMA and KARMA.IsEnabled and KARMA.IsEnabled() end

	local ok, err = pcall(hook.Call, "TTTScoreboardColumns", nil, self)
	if not ok then ErrorNoHalt("[RMH Scoreboard] TTTScoreboardColumns (row): " .. tostring(err) .. "\n") end

	for _, c in ipairs(self.cols) do c:SetMouseInputEnabled(false) end

	self.avatar = vgui.Create("AvatarImage", self)
	self.avatar:SetMouseInputEnabled(false)

	self.voice = vgui.Create("DButton", self)
	self.voice:SetText("")
	self.voice.Paint = function(s, w, h)
		local p = self.Player
		if not IsValid(p) or p == LocalPlayer() then return end
		local hv = C.Anim(s, "hv", s:IsHovered() and 1 or 0)
		if hv > 0.01 then SK.Box(0, 0, w, h, SK.Scratch(255, 255, 255, 20 * hv), math.min(T.Radius(), 6)) end
		local m = SK.Mat(p:IsMuted() and "icon16/sound_mute.png" or "icon16/sound.png")
		if m then
			surface.SetMaterial(m)
			surface.SetDrawColor(255, 255, 255, p:IsMuted() and 255 or 180)
			local is = S(16)
			surface.DrawTexturedRect(math.floor((w - is) / 2), math.floor((h - is) / 2), is, is)
		end
	end
	self.voice.DoClick = function()
		local p = self.Player
		if IsValid(p) and p ~= LocalPlayer() then p:SetMuted(not p:IsMuted()) end
	end
	self.voice.DoRightClick = function()
		local p = self.Player
		if IsValid(p) and p ~= LocalPlayer() then ShowVolume(p) end
	end

	self:SetCursor("hand")
	self:ApplyTheme()
	hook.Add("RMHTTT_ThemeChanged", self, function(s) s:ApplyTheme() end)
end

function ROW:ApplyTheme()
	for _, c in ipairs(self.cols) do
		c:SetFont(SK.F(15, 600))
	end
	self:InvalidateLayout()
end

function ROW:AddColumn(label, func, width)
	local lbl = vgui.Create("DLabel", self)
	lbl.GetPlayerText = func
	lbl.IsHeading = false
	lbl.Width = width or 50
	lbl:SetText("")
	lbl:SetFont(SK.F(15, 600))
	lbl:SetContentAlignment(5)
	lbl.UpdateColours = function(s) return s:SetTextStyleColor(s.m_rmhcol or T.Col("text")) end
	-- addons may call SetTextColor on the label passed to their column function; keep honouring that
	lbl.SetTextColor = function(s, col) s.m_rmhcol = SafeColor(col) s:InvalidateLayout() end
	table.insert(self.cols, lbl)
	return lbl
end

function ROW:AddFakeColumn() end

function ROW:SetPlayer(ply)
	self.Player = ply
	self.avatar:SetPlayer(ply, 64)

	if not IsValid(self.info) then
		local g = ScoreGroup(ply)
		if g == GROUP_TERROR and ply ~= LocalPlayer() then
			self.info = vgui.Create("RMHScoreInfoTags", self)
			self.info:SetPlayer(ply)
		elseif g == GROUP_FOUND or g == GROUP_NOTFOUND then
			self.info = vgui.Create("RMHScoreInfoSearch", self)
			self.info:SetPlayer(ply)
		end
	else
		self.info:SetPlayer(ply)
	end
	self:UpdatePlayerData()
	self:InvalidateLayout()
end

function ROW:GetPlayer() return self.Player end

function ROW:UpdatePlayerData()
	local ply = self.Player
	if not IsValid(ply) then return end
	for i = 1, #self.cols do
		local c = self.cols[i]
		local ok, txt = pcall(c.GetPlayerText, ply, c)
		c:SetText(ok and tostring(txt == nil and "" or txt) or "?")
	end
	self.nick = ply:Nick()
	self.namecol = NameColor(ply)
	local tag = ply.sb_tag
	if ScoreGroup(ply) ~= GROUP_TERROR then tag = nil end
	self.tag = tag
	self.tint = RowTint(ply)
	local rs = GetRoundState and GetRoundState()
	self.role = (rs == ROUND_ACTIVE or rs == ROUND_POST) and SK.KnownRole(ply) or nil
	if self.role ~= nil and self.role == (ROLE_INNOCENT or 0) and ply:Alive() and ply ~= LocalPlayer() then self.role = nil end
	self.rolename = self.role ~= nil and SK.RoleName(self.role) or nil
	self.searched = ply.search_result ~= nil
	self.dsearched = ply.search_result and (LocalPlayer():IsDetective() or not ply.search_result.show)
	if IsValid(self.info) then self.info:UpdatePlayerData() end
	self:LayoutColumns()
end

function ROW:LayoutColumns()
	local w = self:GetWide()
	local rh = S(ROW_H)
	local cx = w - S(MUTE_W)
	for _, v in ipairs(self.cols) do
		local cw = ColW(v)
		cx = cx - cw
		v:SetSize(cw, rh)
		v:SetPos(cx, 0)
		if v.ShouldShow then
			local ok, show = pcall(v.ShouldShow, v)
			v:SetVisible(not ok or show and true or false)
		end
	end
	self.cols_left = cx
end

function ROW:PerformLayout(w, h)
	local rh = S(ROW_H)
	local as = rh - S(8)
	self.avatar:SetSize(as, as)
	self.avatar:SetPos(S(6), S(4))
	self.voice:SetSize(S(MUTE_W) - S(6), rh - S(6))
	self.voice:SetPos(w - S(MUTE_W) + S(2), S(3))
	self.voice:SetVisible(IsValid(self.Player) and self.Player ~= LocalPlayer())

	if self.open and IsValid(self.info) then
		self.info:SetVisible(true)
		self.info:SetPos(0, rh)
		self.info:SetWide(w)
		self.info:InvalidateLayout(true)
		self:SetTall(rh + self.info:GetTall())
	else
		if IsValid(self.info) then self.info:SetVisible(false) end
		self:SetTall(rh)
	end
	self:LayoutColumns()
end

function ROW:DoClick()
	self:SetOpen(not self.open)
end

function ROW:SetOpen(o)
	surface.PlaySound(self.open and "ui/buttonclickrelease.wav" or "ui/buttonclick.wav")
	self.open = o and IsValid(self.info) or false
	self:InvalidateLayout(true)
	local p = self:GetParent()
	if IsValid(p) then p:InvalidateLayout(true) end
	if IsValid(sboard_panel) then sboard_panel:InvalidateLayout() end
end

function ROW:DoRightClick()
	local ply = self.Player
	if not IsValid(ply) then return end
	local menu = DermaMenu()
	menu.Player = ply
	local ok, close = pcall(hook.Call, "TTTScoreboardMenu", nil, menu)
	if not ok then ErrorNoHalt("[RMH Scoreboard] TTTScoreboardMenu: " .. tostring(close) .. "\n") close = nil end
	if close then menu:Remove() return end
	AddDefaultMenu(menu, ply)
	C.StyleMenu(menu)
	menu:Open()
end

function ROW:Paint(w, h)
	local ply = self.Player
	if not IsValid(ply) then return true end
	local rh = S(ROW_H)
	local r = math.min(T.Radius(), S(6))

	local hv = C.Anim(self, "hv", self:IsHovered() and 1 or 0)
	SK.Box(0, 0, w, h, (self.zebra and SK.A("panel", 150)) or SK.A("panel", 90), r)
	local tint = self.tint
	if tint and tint.a and tint.a > 0 then SK.Box(0, 0, w, h, tint, r) end
	if hv > 0.01 then SK.Box(0, 0, w, rh, SK.Scratch(255, 255, 255, 12 * hv), r) end

	if ply == LocalPlayer() then
		SK.ROutline(0, 0, w, h, SK.Alpha(T.Accent(), 160), r)
	end

	-- role stripe + speaking dot
	if self.role ~= nil then
		local rc = SK.RoleCol(self.role)
		SK.BoxEx(0, 0, S(3), h, rc, r, true, false, true, false)
	end
	if ply:IsSpeaking() then
		local g = T.Good
		SK.Box(S(4), S(2), S(10), S(10), g, S(5))
	end

	-- name, role chip, tag, search icon
	local x = S(6) + (rh - S(8)) + S(10)
	local maxname = (self.cols_left or w) - x - S(160)
	local font = SK.F(16, 700)
	local name = SK.Fit(self.nick or "", font, math.max(S(60), maxname))
	draw.SimpleText(name, font, x, rh / 2, self.namecol or T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	surface.SetFont(font)
	x = x + surface.GetTextSize(name) + S(10)

	if self.rolename then
		local rc = SK.RoleCol(self.role)
		local cf = SK.F(12, 800)
		surface.SetFont(cf)
		local cw = surface.GetTextSize(self.rolename) + S(14)
		SK.Box(x, (rh - S(18)) / 2, cw, S(18), SK.Alpha(rc, 210), S(9))
		draw.SimpleText(self.rolename, cf, x + cw / 2, rh / 2, SK.TextOn(rc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		x = x + cw + S(8)
	end

	if self.searched then
		local m = SK.Mat("icon16/magnifier.png")
		if m then
			surface.SetMaterial(m)
			if self.dsearched then surface.SetDrawColor(200, 200, 255, 255) else surface.SetDrawColor(170, 170, 170, 150) end
			surface.DrawTexturedRect(x, (rh - S(16)) / 2, S(16), S(16))
			x = x + S(22)
		end
	end

	if self.tag then
		local tc = self.tag.color or T.Col("text")
		draw.SimpleText(L(self.tag.txt, self.tag.txt), SK.F(14, 700), (self.cols_left or w) - S(12), rh / 2, tc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	-- column shading
	local cx = w - S(MUTE_W)
	for k, v in ipairs(self.cols) do
		local cw = ColW(v)
		cx = cx - cw
		if k % 2 == 1 then
			surface.SetDrawColor(0, 0, 0, 30)
			surface.DrawRect(cx, 0, cw, rh)
		end
	end
	return true
end

vgui.Register("RMHScorePlayerRow", ROW, "DButton")

---------------------------------------------------------------------------
-- group
---------------------------------------------------------------------------
local GROUP = {}

function GROUP:Init()
	self.name = "Unnamed"
	self.color = T.Col("text")
	self.rows = {}
	self.rowcount = 0
	self.rows_sorted = {}
	self.group = "spec"
end

function GROUP:SetGroupInfo(name, color, group)
	self.name = name
	self.color = color
	self.group = group
	self.label = nil
end

function GROUP:AddPlayerRow(ply)
	if ScoreGroup(ply) == self.group and not self.rows[ply] then
		local row = vgui.Create("RMHScorePlayerRow", self)
		row:SetPlayer(ply)
		self.rows[ply] = row
		self.rowcount = table.Count(self.rows)
		self.label = nil
		self:PerformLayout()
	end
end

function GROUP:HasPlayerRow(ply) return self.rows[ply] ~= nil end
function GROUP:HasRows() return self.rowcount > 0 end

local strlower = string.lower
function GROUP:UpdateSortCache()
	self.rows_sorted = {}
	for _, row in pairs(self.rows) do self.rows_sorted[#self.rows_sorted + 1] = row end
	local sort_mode = GetConVar("ttt_scoreboard_sorting") and GetConVar("ttt_scoreboard_sorting"):GetString() or "name"
	local asc = not GetConVar("ttt_scoreboard_ascending") or GetConVar("ttt_scoreboard_ascending"):GetBool()
	local sort_func = sboard_sort and sboard_sort[sort_mode]
	table.sort(self.rows_sorted, function(ra, rb)
		local a, b = ra:GetPlayer(), rb:GetPlayer()
		if not IsValid(a) then return false end
		if not IsValid(b) then return true end
		local comp = 0
		if sort_func then
			local ok, c = pcall(sort_func, a, b)
			comp = ok and tonumber(c) or 0
		end
		local ret
		if comp ~= 0 then
			ret = comp > 0
		else
			local na, nb = strlower(a:GetName()), strlower(b:GetName())
			if na == nb then return a:EntIndex() < b:EntIndex() end
			ret = na > nb
		end
		if asc then ret = not ret end
		return ret
	end)
end

function GROUP:UpdatePlayerData()
	local remove
	for ply, row in pairs(self.rows) do
		if IsValid(row) and IsValid(ply) and ScoreGroup(ply) == self.group then
			row:UpdatePlayerData()
		else
			remove = remove or {}
			remove[#remove + 1] = ply
		end
	end
	if not remove then return end
	for _, ply in ipairs(remove) do
		local row = self.rows[ply]
		if IsValid(row) then row:Remove() end
		self.rows[ply] = nil
	end
	self.rowcount = table.Count(self.rows)
	self.label = nil
	self:UpdateSortCache()
	self:InvalidateLayout()
end

function GROUP:PerformLayout()
	if self.rowcount < 1 then
		self:SetVisible(false)
		return
	end
	self:UpdateSortCache()
	local y = S(HEAD_H)
	local w = self:GetWide()
	for i, row in ipairs(self.rows_sorted) do
		row.zebra = i % 2 == 0
		row:SetPos(0, y)
		row:SetWide(w)
		row:InvalidateLayout(true)
		y = y + row:GetTall() + S(2)
	end
	self:SetTall(y + S(4))
end

function GROUP:Paint(w, h)
	if not self.label then self.label = tostring(self.name) .. "  (" .. self.rowcount .. ")" end
	local col = SafeColor(self.color) or T.Col("text")
	SK.Box(0, S(4), S(4), S(18), col, S(2))
	draw.SimpleText(self.label, SK.F(16, 800), S(12), S(13), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	surface.SetDrawColor(col.r, col.g, col.b, 60)
	surface.DrawRect(0, S(HEAD_H) - S(4), w, 1)
end

vgui.Register("RMHScoreGroup", GROUP, "Panel")

---------------------------------------------------------------------------
-- main panel
---------------------------------------------------------------------------
local time_limit
local function UntilMapChange()
	time_limit = time_limit or GetConVar("ttt_time_limit_minutes")
	local rounds_left = math.max(0, GetGlobalInt("ttt_rounds_left", 6))
	local time_left = math.floor(math.max(0, ((time_limit and time_limit:GetInt() or 75) * 60) - CurTime()))
	local hh = math.floor(time_left / 3600)
	time_left = time_left - hh * 3600
	local mm = math.floor(time_left / 60)
	local ss = time_left - mm * 60
	return rounds_left, string.format("%02i:%02i:%02i", hh, mm, ss)
end

local PANEL = {}

local function SortHeaderHandler(self_, lbl)
	return function()
		surface.PlaySound("ui/buttonclick.wav")
		local sorting = GetConVar("ttt_scoreboard_sorting")
		local ascending = GetConVar("ttt_scoreboard_ascending")
		if not sorting or not ascending then return end
		if lbl.HeadingIdentifier == sorting:GetString() then
			ascending:SetBool(not ascending:GetBool())
		else
			sorting:SetString(lbl.HeadingIdentifier)
			ascending:SetBool(true)
		end
		for _, g in pairs(self_.ply_groups) do
			if IsValid(g) then
				if g.UpdateSortCache then g:UpdateSortCache() end
				g:InvalidateLayout()
			end
		end
		self_:ApplySchemeSettings()
	end
end

local function ColumnLabelWork(self_, list, label, width, sort_id, sort_func)
	local lbl = vgui.Create("DLabel", self_.headbar)
	lbl:SetText(label or "")
	lbl.IsHeading = true
	lbl.Width = width or 50
	lbl:SetContentAlignment(5)
	local can_sort = false
	if sort_id ~= nil then
		can_sort = true
		if sboard_sort and sboard_sort[sort_id] == nil then
			if sort_func == nil then
				ErrorNoHalt("Sort ID provided without a sorting function, Label = ", tostring(label), " ; ID = ", tostring(sort_id), "\n")
				can_sort = false
			else
				sboard_sort[sort_id] = sort_func
			end
		end
	end
	if can_sort then
		lbl:SetMouseInputEnabled(true)
		lbl:SetCursor("hand")
		lbl.HeadingIdentifier = sort_id
		lbl.DoClick = SortHeaderHandler(self_, lbl)
	end
	lbl.UpdateColours = function(s)
		local sorting = GetConVar("ttt_scoreboard_sorting")
		local active = s.HeadingIdentifier and sorting and sorting:GetString() == s.HeadingIdentifier
		return s:SetTextStyleColor(active and T.Accent() or (s.Hovered and s.HeadingIdentifier and T.Col("text") or T.Col("dim")))
	end
	table.insert(list, lbl)
	return lbl
end

function PANEL:AddColumn(label, _, width, sort_id, sort_func)
	return ColumnLabelWork(self, self.cols, label, width, sort_id, sort_func)
end

function PANEL:AddFakeColumn(label, _, width, sort_id, sort_func)
	return ColumnLabelWork(self, self.sort_headers, label, width, sort_id, sort_func)
end

-- footer buttons: Help & Settings, Shop (when you can buy right now), Show map vote (while a vote runs)
local FOOT_H = 34

local function CanShop()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply.IsActiveSpecial or not ply:IsActiveSpecial() then return false end
	if GetRoundState and GetRoundState() ~= ROUND_ACTIVE then return false end
	local data = GetTOTRole and GetTOTRole(ply:GetRole())
	if data then return data.has_shop and true or false end
	return ply:GetTraitor() or ply:GetDetective()
end

local function CanLog()
	local DL = R.DamageLog
	return DL and DL.CanRead and DL.CreateView and DL.CanRead(LocalPlayer()) or false
end

local function VoteRunning()
	return MapVote and IsValid(MapVote.Panel) and (MapVote.EndTime or 0) > CurTime() or false
end

-- the opened window should not sit under the scoreboard; Tab is usually still held, so hide it ourselves
local function HideBoard()
	if GAMEMODE and GAMEMODE.ScoreboardHide then pcall(GAMEMODE.ScoreboardHide, GAMEMODE) end
end

function PANEL:Init()
	self.headbar = vgui.Create("Panel", self)
	self.headbar.Paint = function() end

	self.ply_frame = vgui.Create("RMHScroll", self)
	self.ply_frame.scroll = self.ply_frame.VBar -- vanilla API: groups/rows read ply_frame.scroll.Enabled
	self.ply_frame.SetScroll = function() end
	self.ply_groups = {}

	self.footer = vgui.Create("Panel", self)
	self.footer.Paint = function() end
	local function FootButton(text, icon, style, click)
		local b = vgui.Create("RMHButton", self.footer)
		b:SetText(text)
		b:SetIcon(icon)
		b:SetStyle(style)
		b:SetFontSize(14, 700)
		b.DoClick = function()
			HideBoard()
			click()
		end
		return b
	end
	self.btn_help = FootButton("Help & Settings", "icon16/cog.png", "normal", function()
		if R.Help and R.Help.Open then
			local ok, err = pcall(R.Help.Open)
			if ok then return end
			ErrorNoHalt("[RMH Scoreboard] help: " .. tostring(err) .. "\n")
		end
		RunConsoleCommand("ttt_helpscreen")
	end)
	self.btn_shop = FootButton("Shop", "icon16/cart.png", "normal", function()
		RunConsoleCommand("ttt_cl_traitorpopup")
	end)
	self.btn_vote = FootButton("Show map vote", "icon16/map.png", "primary", function()
		RunConsoleCommand("mapvote_show")
	end)
	-- damage log toggle: stays on the scoreboard (no HideBoard), it swaps what the board shows
	self.btn_log = vgui.Create("RMHButton", self.footer)
	self.btn_log:SetStyle("normal")
	self.btn_log:SetFontSize(14, 700)
	self.btn_log.DoClick = function()
		surface.PlaySound("ui/buttonclick.wav")
		R.DamageLog.ShowInScoreboard = not R.DamageLog.ShowInScoreboard
		self:UpdateLogMode()
	end
	self.can_shop, self.vote_on, self.can_log = CanShop(), VoteRunning(), CanLog()
	self.btn_shop:SetVisible(self.can_shop)
	self.btn_vote:SetVisible(self.vote_on)
	self.btn_log:SetVisible(self.can_log)
	self:UpdateLogMode()

	local canvas = self.ply_frame:GetCanvas()
	local function Group(name, col, id)
		local g = vgui.Create("RMHScoreGroup", canvas)
		g:SetGroupInfo(name, col, id)
		self.ply_groups[id] = g
	end
	Group(L("terrorists", "Terrorists"), T.Good, GROUP_TERROR)
	Group(L("spectators", "Spectators"), T.Col("dim"), GROUP_SPEC)
	if DetectiveMode() then
		Group(L("sb_mia", "Missing In Action"), T.Warn, GROUP_NOTFOUND)
		Group(L("sb_confirmed", "Confirmed Dead"), T.Bad, GROUP_FOUND)
	end

	local ok, err = pcall(hook.Call, "TTTScoreGroups", nil, canvas, self.ply_groups)
	if not ok then ErrorNoHalt("[RMH Scoreboard] TTTScoreGroups: " .. tostring(err) .. "\n") end

	self.cols = {}
	self:AddColumn(L("sb_ping", "Ping"), nil, nil, "ping")
	self:AddColumn(L("sb_deaths", "Deaths"), nil, nil, "deaths")
	self:AddColumn(L("sb_score", "Score"), nil, nil, "score")
	local kh = self:AddColumn(L("sb_karma", "Karma"), nil, nil, "karma")
	kh.ShouldShow = function() return KARMA and KARMA.IsEnabled and KARMA.IsEnabled() end

	self.sort_headers = {}
	self:AddFakeColumn(L("sb_sortby", "Sort by:"), nil, 70, nil)
	self:AddFakeColumn(L("equip_spec_name", "Name"), nil, 70, "name")
	self:AddFakeColumn(L("col_role", "Role"), nil, 70, "role")

	ok, err = pcall(hook.Call, "TTTScoreboardColumns", nil, self)
	if not ok then ErrorNoHalt("[RMH Scoreboard] TTTScoreboardColumns: " .. tostring(err) .. "\n") end

	self.mapchange_text = ""
	self:ApplySchemeSettings()
	hook.Add("RMHTTT_ThemeChanged", self, function(s)
		s:ApplySchemeSettings()
		s:InvalidateLayout()
		for _, g in pairs(s.ply_groups) do if IsValid(g) then g:InvalidateLayout() end end
	end)

	self:UpdateScoreboard()
	self:StartUpdateTimer()
end

-- show the damage log instead of the player list when it was picked and may be read right now
function PANEL:LogShowing()
	return self.can_log and R.DamageLog and R.DamageLog.ShowInScoreboard or false
end

function PANEL:UpdateLogMode()
	local show = self:LogShowing()
	if show and not IsValid(self.dmglog) then
		self.dmglog = R.DamageLog.CreateView(self)
	end
	if IsValid(self.dmglog) then self.dmglog:SetVisible(show) end
	self.ply_frame:SetVisible(not show)
	self.headbar:SetVisible(not show)
	if IsValid(self.btn_log) then
		self.btn_log:SetText(show and "Players" or "Damage log")
		self.btn_log:SetIcon(show and "icon16/group.png" or "icon16/table.png")
		self.btn_log:SetStyle(show and "primary" or "normal")
	end
	self.log_mode = show
	self:InvalidateLayout()
end

function PANEL:StartUpdateTimer()
	if not timer.Exists("TTTScoreboardUpdater") then
		timer.Create("TTTScoreboardUpdater", 0.3, 0, function()
			local pnl = GAMEMODE:GetScoreboardPanel()
			if IsValid(pnl) then pnl:UpdateScoreboard() end
		end)
	end
end

function PANEL:ApplySchemeSettings()
	for _, v in ipairs(self.cols or {}) do v:SetFont(SK.F(13, 700)) end
	for _, v in ipairs(self.sort_headers or {}) do v:SetFont(SK.F(13, 700)) end
end

local HEADER_H = 84
local COLHEAD_H = 26

function PANEL:Paint(w, h)
	local r = T.Radius()
	local glass = T.Glass()
	if T.Blur() and R.UI then R.UI.BlurPanel(self, glass and 6 or 4, r) end
	SK.Box(0, 0, w, h, T.Col("bg"), r)
	local hh = S(HEADER_H)
	if glass then
		local l = T.Col("line")
		surface.SetDrawColor(l.r, l.g, l.b, l.a)
		surface.DrawRect(S(18), hh - 1, w - S(36), 1)
	else
		SK.BoxEx(0, 0, w, hh, T.Col("bg2"), r, true, true, false, false)
		local a = T.Accent()
		surface.SetDrawColor(a.r, a.g, a.b, 255)
		surface.DrawRect(0, hh - S(2), w, S(2))
	end

	local pad = S(18)
	draw.SimpleText(SK.Fit(GetHostName(), SK.F(24, 800), w * 0.62), SK.F(24, 800), pad, S(28), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(self.subtitle or "", SK.F(14, 500), pad, S(58), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(self.mapchange_text, SK.F(14, 600), w - pad, S(28), T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(self.counts_text or "", SK.F(14, 500), w - pad, S(58), T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local l = T.Col("line")
	SK.ROutline(0, 0, w, h, l, r)
	surface.SetDrawColor(l.r, l.g, l.b, l.a)
	-- separator between the player list and the footer buttons
	if IsValid(self.footer) then
		local fy = self.footer:GetY() - S(5)
		surface.DrawRect(S(14), fy, w - S(28), 1)
	end
	return true
end

function PANEL:Think()
	local shop, vote, log = CanShop(), VoteRunning(), CanLog()
	if shop ~= self.can_shop or vote ~= self.vote_on or log ~= self.can_log then
		self.can_shop, self.vote_on, self.can_log = shop, vote, log
		self.btn_shop:SetVisible(shop)
		self.btn_vote:SetVisible(vote)
		self.btn_log:SetVisible(log)
		self:InvalidateLayout()
	end
	if self:LogShowing() ~= (self.log_mode or false) then self:UpdateLogMode() end

	if (self.nexttext or 0) > RealTime() then return end
	self.nexttext = RealTime() + 1
	local rounds, time = UntilMapChange()
	self.mapchange_text = SK.PT("sb_mapchange", {num = rounds, time = time}, "Map changes in " .. rounds .. " rounds or in " .. time)
	local alive, total = 0, 0
	for _, p in player.Iterator() do
		total = total + 1
		if p:IsTerror() then alive = alive + 1 end
	end
	self.counts_text = total .. " players  -  " .. alive .. " in the round"
	self.subtitle = (L("sb_playing", "You are playing on...")) .. "  " .. game.GetMap()
end

function PANEL:PerformLayout()
	local sw, sh = ScrW(), ScrH()
	local w = math.min(sw - S(40), math.max(math.floor(sw * 0.6), S(760)))
	local pad = S(14)
	local inner = w - pad * 2

	-- groups (fixed order, third-party groups included)
	local gy = 0
	for i = 1, GROUP_COUNT do
		local g = self.ply_groups[i]
		if IsValid(g) then
			if g:HasRows() then
				g:SetVisible(true)
				g:SetPos(0, gy)
				g:SetWide(inner - S(VBAR_W))
				g:InvalidateLayout(true)
				gy = gy + g:GetTall() + S(8)
			else
				g:SetVisible(false)
				-- hidden groups must not stretch the scroll canvas (SizeToChildren counts every child)
				g:SetPos(0, 0)
				g:SetTall(0)
			end
		end
	end

	local top = S(HEADER_H) + S(COLHEAD_H) + S(8)
	local foot = S(FOOT_H) + S(10)
	local h = math.Clamp(top + gy + foot + pad, top + S(120) + foot, math.floor(sh * 0.92))
	-- the damage log gets a fixed, roomy height (the player list sizes to its rows)
	local log_on = self:LogShowing() and IsValid(self.dmglog)
	if log_on then h = math.floor(sh * 0.8) end
	self:SetSize(w, h)
	self:SetPos(math.floor((sw - w) / 2), math.max(S(10), math.min(math.floor(sh * 0.05), math.floor((sh - h) / 4))))

	self.headbar:SetPos(pad, S(HEADER_H) + S(4))
	self.headbar:SetSize(inner, S(COLHEAD_H))
	self.ply_frame:SetPos(pad, top)
	self.ply_frame:SetSize(inner, h - top - foot - pad)
	if log_on then
		local ltop = S(HEADER_H) + S(8)
		self.dmglog:SetPos(pad, ltop)
		self.dmglog:SetSize(inner, h - ltop - foot - pad)
	end

	-- footer under the player list: Help & Shop on the left, the map vote on the right
	local fh = S(FOOT_H)
	self.footer:SetPos(pad, h - pad - fh)
	self.footer:SetSize(inner, fh)
	local bx = 0
	for _, b in ipairs({self.btn_help, self.can_shop and self.btn_shop or false, self.can_log and self.btn_log or false}) do
		if b then
			local bw = b:GetLabelWidth() + S(28)
			b:SetSize(bw, fh)
			b:SetPos(bx, 0)
			bx = bx + bw + S(8)
		end
	end
	if self.vote_on then
		local bw = self.btn_vote:GetLabelWidth() + S(28)
		self.btn_vote:SetSize(bw, fh)
		self.btn_vote:SetPos(inner - bw, 0)
	end

	-- column headers aligned with the rows (rows are inner - VBAR_W wide)
	local cx = inner - S(VBAR_W) - S(MUTE_W)
	for _, v in ipairs(self.cols) do
		local cw = ColW(v)
		cx = cx - cw
		v:SetSize(cw, S(COLHEAD_H))
		v:SetPos(cx, 0)
		if v.ShouldShow then
			local ok, show = pcall(v.ShouldShow, v)
			v:SetVisible(not ok or show and true or false)
		end
	end
	local sx = S(6)
	for _, v in ipairs(self.sort_headers) do
		v:SizeToContents()
		local vw = math.max(v:GetWide() + S(12), ColW(v) * 0.75)
		v:SetSize(vw, S(COLHEAD_H))
		v:SetPos(sx, 0)
		sx = sx + vw
	end
	self.ply_frame:InvalidateLayout()
end

function PANEL:UpdateScoreboard(force)
	if not force and not self:IsVisible() then return end
	local layout = false
	for _, p in player.Iterator() do
		if IsValid(p) then
			local group = ScoreGroup(p)
			local g = self.ply_groups[group]
			if IsValid(g) and not g:HasPlayerRow(p) then
				g:AddPlayerRow(p)
				layout = true
			end
		end
	end
	for _, g in pairs(self.ply_groups) do
		if IsValid(g) then
			g:SetVisible(g:HasRows())
			g:UpdatePlayerData()
		end
	end
	if layout then self:PerformLayout() else self:InvalidateLayout() end
end

vgui.Register("RMHScoreboard", PANEL, "EditablePanel")

-- the panel is created by GAMEMODE:ScoreboardCreate (cl_tot_scoreboardpanel.lua) through the skin registry
TOT_RegisterScoreboardPanelSkin("rmh", "RMHScoreboard")
