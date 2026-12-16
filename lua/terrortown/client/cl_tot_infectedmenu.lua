-- Town of Terror - Infected Ability Menu (CLIENT)

if not CLIENT then return end

local menu_frame = nil

-- fully modular - abilities come from the server's scan of weapons/infected_abilities/*.lua, nothing hardcoded here
local function BuildAbilityTable(server_abilities)
	local abilities = {}

	for _, v in pairs(server_abilities) do
		abilities[v.Name] = {name = v.Title, desc = v.desc, icon = v.material}
	end

	return abilities
end

local function OpenInfectedMenu(abilities)
	local client = LocalPlayer()

	if IsValid(menu_frame) then
		menu_frame:Close()
		return
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(520, 360)
	frame:Center()
	frame:SetTitle("Infected Abilities")
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame.OnClose = function() gui.EnableScreenClicker(false) end
	gui.EnableScreenClicker(true)

	local icons = vgui.Create("DIconLayout", frame)
	icons:SetPos(10, 30)
	icons:SetSize(280, 320)
	icons:SetSpaceY(5)
	icons:SetSpaceX(5)

	local info = vgui.Create("DPanel", frame)
	info:SetPos(300, 30)
	info:SetSize(210, 320)
	info.Paint = function(self, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(45, 45, 45)) end

	local name_label = vgui.Create("DLabel", info)
	name_label:SetPos(10, 10)
	name_label:SetSize(190, 20)
	name_label:SetFont("Trebuchet24")
	name_label:SetTextColor(color_white)

	local desc_label = vgui.Create("DLabel", info)
	desc_label:SetPos(10, 40)
	desc_label:SetSize(190, 150)
	desc_label:SetWrap(true)
	desc_label:SetAutoStretchVertical(true)
	desc_label:SetTextColor(Color(200, 200, 200))

	local current = client:GetNWString("infectedabilitie", "Leap")

	local function ShowInfo(ability)
		name_label:SetText(ability.name)
		desc_label:SetText(ability.desc)
	end

	for name, data in SortedPairs(abilities) do
		local btn = icons:Add("DImageButton")
		btn:SetSize(64, 64)
		btn:SetImage(data.icon)

		btn.PaintOver = function(self, w, h)
			if name == current then
				surface.SetDrawColor(255, 255, 0, 200)
				surface.DrawOutlinedRect(0, 0, w, h, 3)
			end
		end

		btn.DoClick = function()
			current = name
			RunConsoleCommand("ttt_infectedability", name)

			-- sends directly instead of relying only on the change-callback - ttt_infectedability is FCVAR_ARCHIVE, so a repeat value is a silent no-op
			net.Start("infectedabilitieclient")
			net.WriteString(name)
			net.SendToServer()
		end

		btn.OnCursorEntered = function() ShowInfo(data) end

		if name == current then
			ShowInfo(data)
		end
	end

	menu_frame = frame
end

net.Receive("TTTInfectedmenu", function()
	OpenInfectedMenu(BuildAbilityTable(net.ReadTable()))
end)

concommand.Add("ttt_cl_infectedpopup", function()
	net.Start("TTTInfectedmenuServer")
	net.SendToServer()
end)

-- opening the context menu (C) as Infected opens the ability picker instead
hook.Add("OnContextMenuOpen", "TOTInfectedMenuOpen", function()
	local client = LocalPlayer()
	if not IsValid(client) or GetRoundState() ~= ROUND_ACTIVE then return end
	if not client:GetInfected() then return end

	RunConsoleCommand("ttt_cl_infectedpopup")
	return true
end)
