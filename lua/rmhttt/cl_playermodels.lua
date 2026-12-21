-- RMH TTT - player model picker (client): the F1 menu's "Player model" page (also !model or /model in chat).
-- Click a model to wear it; the server saves it for your SteamID. See sh_playermodels.lua and sv_playermodels.lua.

local R = RMHTTT
local PM = R.PlayerModels
local T = R.Theme

local function S(px) return T.S(px) end
local function F(size, weight)
	if R.Skin and R.Skin.F then return R.Skin.F(size, weight) end
	return T.Font(size, weight)
end

PM.Mine = PM.Mine or ""      -- the saved choice ("" = TTT's default)
PM.Waits = PM.Waits or false -- changed while alive in a round: it goes on at the next spawn

-- the server's list of models (sh_playermodels.lua's PM.List returns it once it's here)
net.Receive("RMH_PM_List", function()
	local len = net.ReadUInt(32)
	local rows = util.JSONToTable(util.Decompress(net.ReadData(len)) or "")
	if not istable(rows) then return end
	local list = {}
	for _, r in ipairs(rows) do
		if isstring(r[1]) and isstring(r[3]) then list[#list + 1] = {name = r[1], label = r[2] or r[1], model = r[3]} end
	end
	PM.ServerList = list
	hook.Run("RMH_PlayerModelList")
end)

net.Receive("RMH_PM_Mine", function()
	PM.Mine = PM.Norm(net.ReadString())
	PM.Waits = net.ReadBool()
	hook.Run("RMH_PlayerModelChanged", PM.Mine, PM.Waits)
end)

function PM.Pick(model)
	model = PM.Norm(model)
	net.Start("RMH_PM_Set")
	net.WriteString(model)
	net.SendToServer()
	PM.Mine = model -- shown at once; the server's answer corrects it if it was refused
	hook.Run("RMH_PlayerModelChanged", PM.Mine, PM.Waits)
end

-- a new round: a waiting change has been put on at the spawn
hook.Add("TTTPrepareRound", "RMH_PlayerModels", function() PM.Waits = false end)

hook.Add("OnPlayerChat", "RMH_PlayerModelChat", function(ply, text)
	if ply ~= LocalPlayer() then return end
	local t = string.lower(string.Trim(text or ""))
	if t == "!model" or t == "/model" or t == "!pm" then
		timer.Simple(0, function() if R.Menu and R.Menu.Open then R.Menu.Open("playermodel") end end)
		return true
	end
end)

---------------------------------------------------------------------------
-- F1 > Player model
---------------------------------------------------------------------------
local TILE = 74

-- what "Default" looks like: the model you wear now if it's the round's, else a stock one
local function DefaultModel()
	local lp = LocalPlayer()
	if IsValid(lp) and lp:Alive() and PM.Mine == "" and not PM.IsDetective(lp) then
		local m = PM.Norm(lp:GetModel() or "")
		if string.EndsWith(m, ".mdl") then return m end
	end
	return "models/player/phoenix.mdl"
end

local function BuildPage(parent)
	local root = vgui.Create("Panel", parent)
	root:Dock(FILL)
	local C = R.Controls

	-- preview on the right
	local side = vgui.Create("Panel", root)
	side:Dock(RIGHT)
	side:SetWide(S(250))
	side:DockMargin(S(10), 0, 0, 0)
	side.Paint = function(_, w, h) R.Skin.Box(0, 0, w, h, T.Col("panel"), T.Radius()) end

	local preview = vgui.Create("DModelPanel", side)
	preview:Dock(FILL)
	preview:DockMargin(S(6), S(6), S(6), S(6))
	preview:SetFOV(36)
	preview:SetCamPos(Vector(80, 0, 50))
	preview:SetLookAt(Vector(0, 0, 36))
	preview.LayoutEntity = function(self, ent)
		ent:SetAngles(Angle(0, RealTime() * 30 % 360, 0))
		if self.seqfor ~= ent:GetModel() then
			self.seqfor = ent:GetModel()
			local seq = ent:LookupSequence("idle_all_01")
			if seq and seq >= 0 then ent:ResetSequence(seq) end
		end
		self:RunAnimation()
	end

	local caption = vgui.Create("Panel", side)
	caption:Dock(BOTTOM)
	caption:SetTall(S(70))
	caption.Paint = function(_, w, h)
		local name = PM.Mine == "" and "Default" or PM.Pretty(caption.name or "")
		draw.SimpleText(name, F(18, 800), w / 2, S(14), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		local note
		if not PM.cv_enabled:GetBool() then
			note = "Turned off on this server"
		elseif PM.Waits then
			note = "You'll wear it from your next spawn"
		elseif PM.Mine == "" then
			note = "The round's model, like everyone else"
		else
			note = "Saved for you on this server"
		end
		draw.SimpleText(note, F(12, 500), w / 2, S(36), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		if PM.DetectiveModel() then
			draw.SimpleText("Detectives wear the detective uniform", F(12, 500), w / 2, S(54), T.Col("dim"),
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local function ShowPreview()
		local model, name = DefaultModel(), ""
		for _, e in ipairs(PM.List()) do
			if e.model == PM.Mine then model, name = e.model, e.label break end
		end
		caption.name = name
		preview:SetModel(model)
	end

	-- the grid on the left
	local scroll = vgui.Create("RMHScroll", root)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	C.Header(canvas, "Player model", "What you look like. Saved for you on this server")
	if not PM.cv_enabled:GetBool() then
		C.Help(canvas, "The server owner has turned the model picker off: everyone wears the round's model.")
		ShowPreview()
		return root
	end
	C.Help(canvas, "Click a model to wear it: these are all the player models on this server. " .. (PM.cv_midround:GetBool() and ""
		or "Changed during a round while you're alive, it goes on at your next spawn. ")
		.. "Detectives always wear the detective uniform. Type !model in chat to open this page.")

	local search = vgui.Create("RMHTextEntry", canvas)
	search:Dock(TOP)
	search:DockMargin(0, S(4), 0, S(8))
	search:SetTall(S(30))
	if search.SetPlaceholder then search:SetPlaceholder("Search models") end

	local grid = vgui.Create("DIconLayout", canvas)
	grid:Dock(TOP)
	grid:SetSpaceX(S(6))
	grid:SetSpaceY(S(6))
	grid.tiles = {}

	local function Tile(model, name)
		local t = vgui.Create("DButton", grid)
		t:SetText("")
		t:SetSize(S(TILE), S(TILE) + S(18))
		t.model = model
		t.Paint = function(self, w, h)
			local sel = PM.Mine == self.model
			R.Skin.Box(0, 0, w, h, sel and ColorAlpha(T.Accent(), 70) or T.Col("panel"), T.Radius())
			if sel then R.Skin.ROutline(0, 0, w, h, T.Accent(), T.Radius(), 2)
			elseif self:IsHovered() or (IsValid(self.icon) and self.icon:IsHovered()) then
				R.Skin.ROutline(0, 0, w, h, T.Col("line"), T.Radius(), 1)
			end
			local label = model == "" and "Default" or PM.Pretty(name)
			if self.missing then label = "! " .. label end
			draw.SimpleText(R.Skin.Fit(label, F(11, 600), w - S(6)), F(11, 600), w / 2, h - S(9), T.Col("text"),
				TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		local function Choose()
			if PM.Mine == model then return end
			surface.PlaySound("ui/buttonclick.wav")
			PM.Pick(model)
		end
		t.DoClick = Choose
		if model == "" then
			-- "Default": TTT picks one model per round for everyone
			local lbl = vgui.Create("DLabel", t)
			lbl:SetText("?")
			lbl:SetFont(F(34, 800))
			lbl:SetTextColor(T.Col("dim"))
			lbl:SetContentAlignment(5)
			lbl:SetPos(S(3), S(3))
			lbl:SetSize(S(TILE) - S(6), S(TILE) - S(6))
			lbl:SetMouseInputEnabled(false)
		else
			local icon = vgui.Create("SpawnIcon", t)
			icon:SetPos(S(3), S(3))
			icon:SetSize(S(TILE) - S(6), S(TILE) - S(6))
			icon:SetModel(model)
			-- on the server but not on this PC: the server owner hasn't made players download it
			t.missing = not util.IsValidModel(model)
			icon:SetTooltip(PM.Pretty(name) .. "\n" .. model
				.. (t.missing and "\nNot downloaded on your PC: others may see it, you see an error model" or ""))
			icon.DoClick = Choose
			icon.DoRightClick = Choose -- not the sandbox spawn menu's right-click menu
			icon.OpenMenu = function() end
			icon.PaintOver = function() end -- no spawnmenu selection box
			t.icon = icon
		end
		t.find = string.lower(PM.Pretty(name) .. " " .. name .. " " .. model)
		grid.tiles[#grid.tiles + 1] = t
	end

	-- search: hide the tiles that don't match (the grid lays out visible tiles only)
	local function Filter()
		local q = string.lower(string.Trim(search:GetText() or ""))
		for _, t in ipairs(grid.tiles) do
			t:SetVisible(q == "" or t.model == "" or string.find(t.find, q, 1, true) ~= nil)
		end
		grid:InvalidateLayout()
	end
	search.OnChange = Filter

	local function Fill()
		grid:Clear()
		grid.tiles = {}
		Tile("", "default")
		for _, e in ipairs(PM.List()) do Tile(e.model, e.label or e.name) end
		Filter()
	end
	Fill()
	-- the server's list arrived (or changed) while the page is open
	hook.Add("RMH_PlayerModelList", root, function() Fill() ShowPreview() end)

	-- DIconLayout sets its own height when it lays out: have the scroll canvas follow it
	local base = vgui.GetControlTable("DIconLayout")
	grid.PerformLayout = function(self, w, h)
		local before = self:GetTall()
		base.PerformLayout(self, w, h)
		if self:GetTall() ~= before then canvas:InvalidateLayout() end
	end

	hook.Add("RMH_PlayerModelChanged", root, function() ShowPreview() end)
	ShowPreview()
	return root
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.playermodel then return end
	R.Settings.Register("playermodel", {title = "Player model", icon = "icon16/user_suit.png", order = 12, build = BuildPage})
end
Register()
hook.Add("Initialize", "RMH_PlayerModelPage", Register)
