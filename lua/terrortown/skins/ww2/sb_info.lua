-- Town of Terror - WW2 Scoreboard Info Panels (CLIENT) - ported from ww2hud's vgui/sb_info.lua, renamed to avoid colliding with vanilla panel classes

if not CLIENT then return end

local PANEL = {}

function PANEL:Init()
	self.Player = nil
end

function PANEL:SetPlayer(ply)
	self.Player = ply
	self:UpdatePlayerData()
end

function PANEL:UpdatePlayerData()
end

function PANEL:Paint()
	return true
end

vgui.Register("TOT_WW2_ScorePlayerInfoBase", PANEL, "Panel")

local PANEL = {}

function PANEL:Init()
	self.List = vgui.Create("DPanelSelect", self)
	self.List:EnableHorizontal(true)

	if self.List.VBar then
		self.List.VBar:Remove()
		self.List.VBar = nil
	end

	self.Scroll = vgui.Create("DHorizontalScroller", self.List)

	self.Help = vgui.Create("DLabel", self)
	self.Help:SetText(LANG.GetTranslation("sb_info_help"))
	self.Help:SetFont("TOT_WW2_SB_Medium")
	self.Help:SetVisible(false)
end

function PANEL:PerformLayout()
	self:SetSize(self:GetWide(), 75)

	self.List:SetPos(0, 0)
	self.List:SetSize(self:GetWide(), 70)
	self.List:SetSpacing(1)
	self.List:SetPadding(2)
	self.List:SetPaintBackground(false)

	self.Scroll:StretchToParent(3, 3, 3, 3)

	self.Help:SizeToContents()
	self.Help:SetPos(5, 5)
end

function PANEL:UpdatePlayerData()
	if not IsValid(self.Player) then return end
	if not self.Player.search_result then
		self.Help:SetVisible(true)
		return
	end

	self.Help:SetVisible(false)

	if self.Search == self.Player.search_result then return end

	self.List:Clear(true)
	self.Scroll.Panels = {}

	local search_raw = self.Player.search_result
	local search = PreprocSearch(search_raw)
	search.nick = nil

	for t, info in SortedPairsByMemberValue(search, "p") do
		local ic = nil

		if t == "lastid" then
			ic = vgui.Create("SimpleIconAvatar", self.List)
			ic:SetPlayer(info.ply)
			ic:SetAvatarSize(24)
		elseif t == "dtime" then
			ic = vgui.Create("SimpleIconLabelled", self.List)
			ic:SetIconText(info.text_icon)
		else
			ic = vgui.Create("SimpleIcon", self.List)
		end

		ic:SetIconSize(64)
		ic:SetIcon(info.img)
		ic:SetTooltip(info.text)
		ic.info_type = t

		self.List:AddPanel(ic)
		self.Scroll:AddPanel(ic)
	end

	self.Search = search_raw

	self.List:InvalidateLayout()
	self.Scroll:InvalidateLayout()

	self:PerformLayout()
end

vgui.Register("TOT_WW2_ScorePlayerInfoSearch", PANEL, "TOT_WW2_ScorePlayerInfoBase")

local tags = {
	{txt = "sb_tag_friend", color = Color(0, 255, 0, 255)},
	{txt = "sb_tag_susp", color = Color(200, 200, 0, 255)},
	{txt = "sb_tag_avoid", color = Color(255, 150, 0, 255)},
	{txt = "sb_tag_kill", color = Color(255, 0, 0, 255)},
	{txt = "sb_tag_miss", color = Color(130, 190, 130, 255)}
}

local PANEL = {}

function PANEL:Init()
	self.TagButtons = {}

	for k, tag in ipairs(tags) do
		self.TagButtons[k] = vgui.Create("TOT_WW2_TagButton", self)
		self.TagButtons[k]:SetupTag(tag)
	end
end

function PANEL:SetPlayer(ply)
	self.Player = ply

	for _, btn in pairs(self.TagButtons) do
		btn:SetPlayer(ply)
	end

	self:InvalidateLayout()
end

function PANEL:ApplySchemeSettings()
end

function PANEL:UpdateTag()
	self:GetParent():UpdatePlayerData()
	self:GetParent():SetOpen(false)
end

function PANEL:PerformLayout()
	self:SetSize(self:GetWide(), 30)

	local margin = 10
	local x = 250
	local y = 0

	for k, btn in ipairs(self.TagButtons) do
		btn:SetPos(x, y)
		btn:SetCursor("hand")
		btn:SizeToContents()
		btn:PerformLayout()
		x = x + btn:GetWide() + margin
	end
end

vgui.Register("TOT_WW2_ScorePlayerInfoTags", PANEL, "TOT_WW2_ScorePlayerInfoBase")

local PANEL = {}

function PANEL:Init()
	self.Player = nil

	self:SetText("")
	self:SetMouseInputEnabled(true)
	self:SetKeyboardInputEnabled(false)

	self:SetTall(20)

	self:SetPaintBackgroundEnabled(false)
	self:SetPaintBorderEnabled(false)

	self:SetPaintBackground(false)
	self:SetDrawBorder(false)

	self:SetFont("TOT_WW2_SB_Medium")
	self:SetTextColor(self.Tag and self.Tag.color or Color(255, 255, 255, 255))
end

function PANEL:SetPlayer(ply)
	self.Player = ply
end

function PANEL:SetupTag(tag)
	self.Tag = tag
	self.Color = tag.color
	self.Text = tag.txt

	self:SetTextColor(self.Tag and self.Tag.color or Color(255, 255, 255, 255))
end

function PANEL:PerformLayout()
	self:SetText(self.Tag and LANG.GetTranslation(self.Tag.txt) or "")
	self:SizeToContents()
	self:SetContentAlignment(5)
	self:SetSize(self:GetWide() + 10, self:GetTall() + 3)
end

function PANEL:DoRightClick()
	if IsValid(self.Player) then
		self.Player.sb_tag = nil
		self:GetParent():UpdateTag()
	end
end

function PANEL:DoClick()
	if IsValid(self.Player) then
		if self.Player.sb_tag == self.Tag then
			self.Player.sb_tag = nil
		else
			self.Player.sb_tag = self.Tag
		end

		self:GetParent():UpdateTag()
	end
end

function PANEL:PaintOver()
	if self.Player and self.Player.sb_tag == self.Tag then
		surface.SetDrawColor(255, 200, 0, 255)
		surface.DrawOutlinedRect(0, 0, self:GetWide(), self:GetTall())
	end
end

vgui.Register("TOT_WW2_TagButton", PANEL, "DButton")
