-- Town of Terror - Octagonal Scoreboard Panel (CLIENT) - ported from TTT_Octagonal_HUD's vgui/sb_main.lua, renamed to avoid colliding with vanilla panel classes

if not CLIENT then return end

surface.CreateFont("TOT_Octa_SB_Small", {font = "Slate For Oneplus", size = 20, weight = 400})
surface.CreateFont("TOT_Octa_SB_Large", {font = "Slate For Oneplus", size = 28, weight = 400})
surface.CreateFont("TOT_Octa_SB_Medium", {font = "Slate For Oneplus", size = 18, weight = 555})

local PANEL = {}

local max = math.max
local floor = math.floor
local function UntilMapChange()
	local rounds_left = max(0, GetGlobalInt("ttt_rounds_left", 6))
	local time_left = floor(max(0, ((GetGlobalInt("ttt_time_limit_minutes") or 60) * 60) - CurTime()))

	local h = floor(time_left / 3600)
	time_left = time_left - floor(h * 3600)
	local m = floor(time_left / 60)
	time_left = time_left - floor(m * 60)
	local s = floor(time_left)

	return rounds_left, string.format("%02i:%02i:%02i", h, m, s)
end

function PANEL:Init()
	self.hostdesc = vgui.Create("DLabel", self)
	self.hostdesc:SetText(LANG.GetTranslation("sb_playing"))
	self.hostdesc:SetContentAlignment(9)

	self.hostname = vgui.Create("DLabel", self)
	self.hostname:SetText(GetHostName())
	self.hostname:SetContentAlignment(6)

	self.mapchange = vgui.Create("DLabel", self)
	self.mapchange:SetText("Map changes in 00 rounds or in 00:00:00")
	self.mapchange:SetContentAlignment(9)

	self.mapchange.Think = function(sf)
		local r, t = UntilMapChange()
		sf:SetText(LANG.GetParamTranslation("sb_mapchange", {num = r, time = t}))
		sf:SizeToContents()
	end

	self.ply_frame = vgui.Create("TOT_Octa_PlayerFrame", self)

	self.ply_groups = {}

	local t = vgui.Create("TOT_Octa_ScoreGroup", self.ply_frame:GetCanvas())
	t:SetGroupInfo(LANG.GetTranslation("terrorists"), Color(0, 200, 0, 100), GROUP_TERROR)
	self.ply_groups[GROUP_TERROR] = t

	t = vgui.Create("TOT_Octa_ScoreGroup", self.ply_frame:GetCanvas())
	t:SetGroupInfo(LANG.GetTranslation("spectators"), Color(200, 200, 0, 100), GROUP_SPEC)
	self.ply_groups[GROUP_SPEC] = t

	if DetectiveMode() then
		t = vgui.Create("TOT_Octa_ScoreGroup", self.ply_frame:GetCanvas())
		t:SetGroupInfo(LANG.GetTranslation("sb_mia"), Color(130, 190, 130, 100), GROUP_NOTFOUND)
		self.ply_groups[GROUP_NOTFOUND] = t

		t = vgui.Create("TOT_Octa_ScoreGroup", self.ply_frame:GetCanvas())
		t:SetGroupInfo(LANG.GetTranslation("sb_confirmed"), Color(130, 170, 10, 100), GROUP_FOUND)
		self.ply_groups[GROUP_FOUND] = t
	end

	hook.Call("TTTScoreGroups", nil, self.ply_frame:GetCanvas(), self.ply_groups)

	self.cols = {}
	self:AddColumn(LANG.GetTranslation("sb_ping"), nil, nil, "ping")
	self:AddColumn(LANG.GetTranslation("sb_deaths"), nil, nil, "deaths")
	self:AddColumn(LANG.GetTranslation("sb_score"), nil, nil, "score")

	if KARMA.IsEnabled() then
		self:AddColumn(LANG.GetTranslation("sb_karma"), nil, nil, "karma")
	end

	self.sort_headers = {}
	self:AddFakeColumn(LANG.GetTranslation("sb_sortby"), nil, nil, nil)
	self:AddFakeColumn(LANG.GetTranslation("equip_spec_name"), nil, nil, "name")
	self:AddFakeColumn(LANG.GetTranslation("col_role"), nil, nil, "role")

	hook.Call("TTTScoreboardColumns", nil, self)

	self:UpdateScoreboard()
	self:StartUpdateTimer()
end

local function sort_header_handler(self_, lbl)
	return function()
		surface.PlaySound("ui/buttonclick.wav")

		local sorting = GetConVar("ttt_scoreboard_sorting")
		local ascending = GetConVar("ttt_scoreboard_ascending")

		if lbl.HeadingIdentifier == sorting:GetString() then
			ascending:SetBool(not ascending:GetBool())
		else
			sorting:SetString(lbl.HeadingIdentifier)
			ascending:SetBool(true)
		end

		for _, scoregroup in pairs(self_.ply_groups) do
			scoregroup:UpdateSortCache()
			scoregroup:InvalidateLayout()
		end

		self_:ApplySchemeSettings()
	end
end

local function column_label_work(self_, table_to_add, label, width, sort_identifier, sort_func)
	local lbl = vgui.Create("DLabel", self_)
	lbl:SetText(label)
	local can_sort = false
	lbl.IsHeading = true
	lbl.Width = width or 50

	if sort_identifier ~= nil then
		can_sort = true
		if _G.sboard_sort[sort_identifier] == nil then
			if sort_func == nil then
				ErrorNoHalt("Sort ID provided without a sorting function, Label = ", label, " ; ID = ", sort_identifier)
				can_sort = false
			else
				_G.sboard_sort[sort_identifier] = sort_func
			end
		end
	end

	if can_sort then
		lbl:SetMouseInputEnabled(true)
		lbl:SetCursor("hand")
		lbl.HeadingIdentifier = sort_identifier
		lbl.DoClick = sort_header_handler(self_, lbl)
	end

	table.insert(table_to_add, lbl)
	return lbl
end

function PANEL:AddColumn(label, _, width, sort_id, sort_func)
	return column_label_work(self, self.cols, label, width, sort_id, sort_func)
end

function PANEL:AddFakeColumn(label, _, width, sort_id, sort_func)
	return column_label_work(self, self.sort_headers, label, width, sort_id, sort_func)
end

function PANEL:StartUpdateTimer()
	if not timer.Exists("TOT_Octa_ScoreboardUpdater") then
		timer.Create("TOT_Octa_ScoreboardUpdater", 0.3, 0, function()
			local pnl = GAMEMODE:GetScoreboardPanel()
			if IsValid(pnl) then
				pnl:UpdateScoreboard()
			end
		end)
	end
end

local colors = {
	bgacc = Color(2, 2, 2, 235),
	bg = Color(30, 30, 30, 235),
	baracc = Color(117, 95, 0, 255),
	bar = Color(220, 180, 0, 255)
}

local y_logo_off = 72

function PANEL:Paint()
	draw.RoundedBox(0, 0, y_logo_off, 10, self:GetTall() - y_logo_off - 30, colors.bgacc)
	draw.RoundedBox(0, 10, y_logo_off, self:GetWide() - 10, self:GetTall() - y_logo_off - 30, colors.bg)

	draw.RoundedBox(0, 0, y_logo_off, 10, 32, colors.baracc)
	draw.RoundedBox(0, 10, y_logo_off, self:GetWide() - 10, 32, colors.bar)
end

function PANEL:PerformLayout()
	local gy = 0
	for i = 1, GROUP_COUNT do
		local group = self.ply_groups[i]
		if IsValid(group) then
			if group:HasRows() then
				group:SetVisible(true)
				group:SetPos(10, gy)
				group:SetSize(self.ply_frame:GetWide() - 10, group:GetTall())
				group:InvalidateLayout()
				gy = gy + group:GetTall() + 5
			else
				group:SetVisible(false)
			end
		end
	end

	self.ply_frame:GetCanvas():SetSize(self.ply_frame:GetCanvas():GetWide(), gy)

	local h = y_logo_off + 110 + self.ply_frame:GetCanvas():GetTall()

	local scrolling = h > ScrH() * 0.95
	self.ply_frame:SetScroll(scrolling)

	h = math.Clamp(h, 110 + y_logo_off, ScrH() * 0.95)

	local w = math.max(ScrW() * 0.6, 640)

	self:SetSize(w, h)
	self:SetPos((ScrW() - w) / 2, math.min(72, (ScrH() - h) / 4))

	self.ply_frame:SetPos(8, y_logo_off + 74)
	self.ply_frame:SetSize(self:GetWide() - 16, self:GetTall() - 109 - y_logo_off - 5)

	self.hostdesc:SizeToContents()
	self.hostdesc:SetPos(w - self.hostdesc:GetWide() - self.hostname:GetWide(), y_logo_off + 5)

	local hw = w - 180 - 8
	self.hostname:SetSize(hw, 32)
	self.hostname:SetPos(w - self.hostname:GetWide() - 8, y_logo_off)

	surface.SetFont("TOT_Octa_SB_Large")
	local hname = self.hostname:GetValue()
	local tw, th = surface.GetTextSize(hname)
	while tw > hw do
		hname = string.sub(hname, 1, -6) .. "..."
		tw, th = surface.GetTextSize(hname)
	end

	self.hostname:SetText(hname)

	self.mapchange:SizeToContents()
	self.mapchange:SetPos(w - self.mapchange:GetWide() - 8, y_logo_off + 35)

	local cy = y_logo_off + 55
	local cx = w - 8 - (scrolling and 16 or 0)
	for k, v in ipairs(self.cols) do
		v:SizeToContents()
		cx = cx - v.Width
		v:SetPos(cx - v:GetWide() / 2, cy)
	end

	local cx2 = 256 + 8
	for k, v in ipairs(self.sort_headers) do
		v:SizeToContents()
		cx2 = cx2 + v.Width
		v:SetPos(cx2 - v:GetWide() / 2, cy)
	end
end

function PANEL:ApplySchemeSettings()
	self.hostdesc:SetFont("TOT_Octa_SB_Small")
	self.hostname:SetFont("TOT_Octa_SB_Large")
	self.mapchange:SetFont("TOT_Octa_SB_Medium")

	self.hostdesc:SetTextColor(COLOR_BLACK)
	self.hostname:SetTextColor(COLOR_BLACK)
	self.mapchange:SetTextColor(COLOR_WHITE)

	local sorting = GetConVar("ttt_scoreboard_sorting"):GetString()

	local highlight_color = Color(175, 175, 175, 255)
	local default_color = COLOR_WHITE

	for k, v in pairs(self.cols) do
		v:SetFont("TOT_Octa_SB_Medium")
		v:SetTextColor(sorting == v.HeadingIdentifier and highlight_color or default_color)
	end

	for k, v in pairs(self.sort_headers) do
		v:SetFont("TOT_Octa_SB_Medium")
		v:SetTextColor(sorting == v.HeadingIdentifier and highlight_color or default_color)
	end
end

function PANEL:UpdateScoreboard(force)
	if not force and not self:IsVisible() then return end

	local layout = false

	for k, p in pairs(player.GetAll()) do
		if IsValid(p) then
			local group = ScoreGroup(p)
			if self.ply_groups[group] and not self.ply_groups[group]:HasPlayerRow(p) then
				self.ply_groups[group]:AddPlayerRow(p)
				layout = true
			end
		end
	end

	for k, group in pairs(self.ply_groups) do
		if IsValid(group) then
			group:SetVisible(group:HasRows())
			group:UpdatePlayerData()
		end
	end

	if layout then
		self:PerformLayout()
	else
		self:InvalidateLayout()
	end
end

vgui.Register("TOT_Octa_Scoreboard", PANEL, "Panel")

local PANEL = {}

function PANEL:Init()
	self.pnlCanvas = vgui.Create("Panel", self)
	self.YOffset = 0

	self.scroll = vgui.Create("DVScrollBar", self)
end

function PANEL:GetCanvas() return self.pnlCanvas end

function PANEL:OnMouseWheeled(dlta)
	self.scroll:AddScroll(dlta * -2)
	self:InvalidateLayout()
end

function PANEL:SetScroll(st)
	self.scroll:SetEnabled(st)
end

function PANEL:PerformLayout()
	self.pnlCanvas:SetVisible(self:IsVisible())

	self.scroll:SetPos(self:GetWide() - 16, 0)
	self.scroll:SetSize(16, self:GetTall())

	local was_on = self.scroll.Enabled
	self.scroll:SetUp(self:GetTall(), self.pnlCanvas:GetTall())
	self.scroll:SetEnabled(was_on)

	self.YOffset = self.scroll:GetOffset()

	self.pnlCanvas:SetPos(0, self.YOffset)
	self.pnlCanvas:SetSize(self:GetWide() - (self.scroll.Enabled and 16 or 0), self.pnlCanvas:GetTall())
end

vgui.Register("TOT_Octa_PlayerFrame", PANEL, "Panel")

TOT_RegisterScoreboardPanelSkin("octagonal", "TOT_Octa_Scoreboard")
