-- Town of Terror - WW2 Scoreboard Row Panel (CLIENT) - ported from ww2hud's vgui/sb_row.lua, renamed to avoid colliding with vanilla panel classes, row tint generalized through GetTOTRole for custom roles

if not CLIENT then return end

TOT_WW2_SB_ROW_HEIGHT = 24

local AdminPanelOptions = {
	{Name = "Slay Next Round", Icon = "icon16/cross.png", Command = "ulx slaynr"},
	{Name = "Slay Now", Icon = "icon16/cut_red.png", Command = "ulx slay"},
	{Name = "Kick", Icon = "icon16/door_out.png", Command = "ulx kick"},
	{Name = "Ban", Icon = "icon16/delete.png", Command = "ulx ban"},
	{Name = "Mute", Icon = "icon16/asterisk_yellow.png", Command = "ulx mute"},
	{Name = "Un-Mute", Icon = "icon16/asterisk_yellow.png", Command = "ulx unmute"},
	{Name = "Gag", Icon = "icon16/asterisk_orange.png", Command = "ulx gag"},
	{Name = "Un-Gag", Icon = "icon16/asterisk_orange.png", Command = "ulx ungag"},
	{Name = "GoTo", Icon = "icon16/arrow_right.png", Command = "ulx goto"},
	{Name = "Bring", Icon = "icon16/arrow_left.png", Command = "ulx bring"},
	{Name = "Spectate", Icon = "icon16/zoom.png", Command = "ulx spectate"}
}

local PANEL = {}

function PANEL:Init()
	self.info = nil
	self.open = false

	self.cols = {}
	self:AddColumn(LANG.GetTranslation("sb_ping"), function(ply) return ply:Ping() end)
	self:AddColumn(LANG.GetTranslation("sb_deaths"), function(ply) return ply:Deaths() end)
	self:AddColumn(LANG.GetTranslation("sb_score"), function(ply) return ply:Frags() end)

	if KARMA.IsEnabled() then
		self:AddColumn(LANG.GetTranslation("sb_karma"), function(ply) return math.Round(ply:GetBaseKarma()) end)
	end

	hook.Call("TTTScoreboardColumns", nil, self)

	for _, c in ipairs(self.cols) do
		c:SetMouseInputEnabled(false)
	end

	self.tag = vgui.Create("DLabel", self)
	self.tag:SetText("")
	self.tag:SetMouseInputEnabled(false)

	self.sresult = vgui.Create("DImage", self)
	self.sresult:SetSize(16, 16)
	self.sresult:SetMouseInputEnabled(false)

	self.avatar = vgui.Create("AvatarImage", self)
	self.avatar:SetSize(TOT_WW2_SB_ROW_HEIGHT, TOT_WW2_SB_ROW_HEIGHT)
	self.avatar:SetMouseInputEnabled(false)

	self.nick = vgui.Create("DLabel", self)
	self.nick:SetMouseInputEnabled(false)

	self.voice = vgui.Create("DImageButton", self)
	self.voice:SetSize(16, 16)

	self:SetCursor("hand")
end

function PANEL:AddColumn(label, func, width, _, _)
	local lbl = vgui.Create("DLabel", self)
	lbl.GetPlayerText = func
	lbl.IsHeading = false
	lbl.Width = width or 50

	table.insert(self.cols, lbl)
	return lbl
end

function PANEL:AddFakeColumn() end

local namecolor = {
	default = Color(255, 255, 255, 255),
	admin = Color(220, 180, 0, 255),
	dev = Color(100, 240, 105, 255)
}

local function ColorForPlayer(ply)
	if not IsValid(ply) then return namecolor.default end

	if ply:SteamID() == "STEAM_0:0:1963640" then
		return namecolor.dev
	elseif ply:IsAdmin() and GetGlobalBool("ttt_highlight_admins", true) then
		return namecolor.admin
	end
	return namecolor.default
end

-- RMH perf: this runs for every row on every frame while the scoreboard is open; it allocated a new Color
-- each time. Constants are cached and the role tint reuses one scratch Color (only caller is PANEL:Paint,
-- which hands it straight to surface.SetDrawColor).
local ROW_COL_NONE = Color(0, 0, 0, 0)
local ROW_COL_TRAITOR = Color(255, 0, 0, 30)
local ROW_COL_DETECTIVE = Color(0, 0, 255, 30)
local row_col_role = Color(0, 0, 0, 30)

local function RowColorForPlayer(ply)
	if not IsValid(ply) then return ROW_COL_NONE end

	local role_data = GetTOTRole(ply:GetRole())
	if role_data then
		row_col_role.r, row_col_role.g, row_col_role.b, row_col_role.a = role_data.color.r, role_data.color.g, role_data.color.b, 30
		return row_col_role
	end

	if ply:IsTraitor() then return ROW_COL_TRAITOR end
	if ply:IsDetective() then return ROW_COL_DETECTIVE end
	return ROW_COL_NONE
end

function PANEL:Paint(width, height)
	if not IsValid(self.Player) then return end

	surface.SetDrawColor(RowColorForPlayer(self.Player))
	surface.DrawRect(0, 0, width, TOT_WW2_SB_ROW_HEIGHT)

	if self.Player == LocalPlayer() then
		surface.SetDrawColor(200, 200, 200, math.Clamp(math.sin(RealTime() * 2) * 50, 0, 100))
		surface.DrawRect(0, 0, width, TOT_WW2_SB_ROW_HEIGHT)
	end

	return true
end

function PANEL:SetPlayer(ply)
	self.Player = ply
	self.avatar:SetPlayer(ply)

	if not self.info then
		local g = ScoreGroup(ply)
		if g == GROUP_TERROR and ply ~= LocalPlayer() then
			self.info = vgui.Create("TOT_WW2_ScorePlayerInfoTags", self)
			self.info:SetPlayer(ply)
			self:InvalidateLayout()
		elseif g == GROUP_FOUND or g == GROUP_NOTFOUND then
			self.info = vgui.Create("TOT_WW2_ScorePlayerInfoSearch", self)
			self.info:SetPlayer(ply)
			self:InvalidateLayout()
		end
	else
		self.info:SetPlayer(ply)
		self:InvalidateLayout()
	end

	self.voice.DoClick = function()
		if IsValid(ply) and ply ~= LocalPlayer() then
			ply:SetMuted(not ply:IsMuted())
		end
	end

	self:UpdatePlayerData()
end

function PANEL:GetPlayer() return self.Player end

function PANEL:UpdatePlayerData()
	if not IsValid(self.Player) then return end

	local ply = self.Player
	for i = 1, #self.cols do
		self.cols[i]:SetText(self.cols[i].GetPlayerText(ply, self.cols[i]))
	end

	self.nick:SetText(ply:Nick())
	self.nick:SizeToContents()
	self.nick:SetTextColor(ColorForPlayer(ply))

	local ptag = ply.sb_tag
	if ScoreGroup(ply) ~= GROUP_TERROR then
		ptag = nil
	end

	self.tag:SetText(ptag and LANG.GetTranslation(ptag.txt) or "")
	self.tag:SetTextColor(ptag and ptag.color or Color(255, 255, 255, 255))

	self.sresult:SetVisible(ply.search_result ~= nil)

	if ply.search_result and (LocalPlayer():IsDetective() or (not ply.search_result.show)) then
		self.sresult:SetImageColor(Color(200, 200, 255))
	end

	self:LayoutColumns()

	if self.info then
		self.info:UpdatePlayerData()
	end

	if self.Player ~= LocalPlayer() then
		local muted = self.Player:IsMuted()
		self.voice:SetImage(muted and "icon16/sound_mute.png" or "icon16/sound.png")
	else
		self.voice:Hide()
	end
end

function PANEL:ApplySchemeSettings()
	for k, v in pairs(self.cols) do
		v:SetFont("TOT_WW2_SB_Medium")
		v:SetTextColor(Color(255, 255, 255, 255))
	end

	self.nick:SetFont("TOT_WW2_SB_Medium")
	self.nick:SetTextColor(ColorForPlayer(self.Player))

	local ptag = self.Player and self.Player.sb_tag
	self.tag:SetTextColor(ptag and ptag.color or Color(255, 255, 255, 255))
	self.tag:SetFont("TOT_WW2_SB_Medium")

	self.sresult:SetImage("icon16/magnifier.png")
	self.sresult:SetImageColor(Color(170, 170, 170, 150))
end

function PANEL:LayoutColumns()
	local cx = self:GetWide()
	for k, v in ipairs(self.cols) do
		v:SizeToContents()
		cx = cx - v.Width
		v:SetPos(cx - v:GetWide() / 2 - 10, (TOT_WW2_SB_ROW_HEIGHT - v:GetTall()) / 2)
	end

	self.tag:SizeToContents()
	cx = cx - 90
	self.tag:SetPos(cx - self.tag:GetWide() / 2, (TOT_WW2_SB_ROW_HEIGHT - self.tag:GetTall()) / 2)

	self.sresult:SetPos(cx - 8, (TOT_WW2_SB_ROW_HEIGHT - 16) / 2)
end

function PANEL:PerformLayout()
	self.avatar:SetPos(0, 0)
	self.avatar:SetSize(TOT_WW2_SB_ROW_HEIGHT, TOT_WW2_SB_ROW_HEIGHT)

	local fw = sboard_panel.ply_frame:GetWide()
	self:SetWide(sboard_panel.ply_frame.scroll.Enabled and fw - 16 or fw)

	if not self.open then
		self:SetSize(self:GetWide(), TOT_WW2_SB_ROW_HEIGHT)

		if self.info then self.info:SetVisible(false) end
	elseif self.info then
		self:SetSize(self:GetWide(), 100 + TOT_WW2_SB_ROW_HEIGHT)

		self.info:SetVisible(true)
		self.info:SetPos(5, TOT_WW2_SB_ROW_HEIGHT + 5)
		self.info:SetSize(self:GetWide(), 100)
		self.info:PerformLayout()

		self:SetSize(self:GetWide(), TOT_WW2_SB_ROW_HEIGHT + self.info:GetTall())
	end

	self.nick:SizeToContents()
	self.nick:SetPos(TOT_WW2_SB_ROW_HEIGHT + 10, (TOT_WW2_SB_ROW_HEIGHT - self.nick:GetTall()) / 2)

	self:LayoutColumns()

	self.voice:SetVisible(not self.open)
	self.voice:SetSize(16, 16)
	self.voice:DockMargin(4, 4, 14, 4)
	self.voice:Dock(RIGHT)
end

function PANEL:DoClick(x, y)
	self:SetOpen(not self.open)

	local menu = DermaMenu()
	local CopyNick = menu:AddOption("Copy Name", function() SetClipboardText(self.Player:Name()) end)
	CopyNick:SetImage("icon16/user_edit.png")
	local CopySteamID = menu:AddOption("Copy SteamID", function() SetClipboardText(self.Player:SteamID()) end)
	CopySteamID:SetImage("icon16/tag_blue.png")
	menu:AddSpacer()
	local OpenProfile = menu:AddOption("Open Profile", function() gui.OpenURL("https://steamcommunity.com/profiles/" .. self.Player:SteamID64()) end)
	OpenProfile:SetImage("icon16/world.png")
	menu:AddSpacer()
	local Admin, AdminMenuOpt = menu:AddSubMenu("Admin", function() end)
	AdminMenuOpt:SetImage("icon16/shield.png")
	for k, v in pairs(AdminPanelOptions) do
		local AdminOption = Admin:AddOption(v.Name, function()
			LocalPlayer():ConCommand(v.Command .. " " .. self.Player:Name())
		end):SetImage(v.Icon)
		if v.Name == "Ban" then menu:AddSpacer() end
	end
	menu:Open()
end

function PANEL:SetOpen(o)
	if self.open then
		surface.PlaySound("ui/buttonclickrelease.wav")
	else
		surface.PlaySound("ui/buttonclick.wav")
	end

	self.open = o

	self:PerformLayout()
	self:GetParent():PerformLayout()
	sboard_panel:PerformLayout()
end

function PANEL:DoRightClick()
	local menu = DermaMenu()
	menu.Player = self:GetPlayer()

	local close = hook.Call("TTTScoreboardMenu", nil, menu)
	if close then menu:Remove() return end

	menu:Open()
end

vgui.Register("TOT_WW2_ScorePlayerRow", PANEL, "DButton")
