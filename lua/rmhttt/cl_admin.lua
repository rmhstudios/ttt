-- RMH TTT - "Admin" page: server settings (round, karma, credits, roles, gameplay, weapon tuning) and round
-- actions, for players allowed to configure the server (superadmin, or the RMHTTT.Configure CAMI privilege).
-- Shown as an admin-only page in the F1 window's side menu (also opened by !rmh); with TTT's own F1 window
-- (rmh_ui_classic_help 1) as its own "Admin" tab there.
-- The list of settings and their current values come from the server (sh_admin.lua).

if not CLIENT then return end

local R = RMHTTT
local A = R.Admin or {}
R.Admin = A

local function S(px) return R.Theme.S(px) end

local function CanUse()
	local lp = LocalPlayer()
	return IsValid(lp) and R.CanConfigure and R.CanConfigure(lp) or false
end

local function Fmt(v, d)
	v = tonumber(v) or 0
	if (d or 0) == 0 then return tostring(math.Round(v)) end
	return string.format("%." .. d .. "f", v)
end

-- a slider's changes reach the server once it stops moving
local function Debounced(cvar, value)
	timer.Create("RMHAdmin_" .. cvar, 0.35, 1, function()
		if R.SetServerCVar then R.SetServerCVar(cvar, value) end
	end)
end

local function BuildItem(canvas, it, rows)
	local pnl
	if it.t == "b" then
		pnl = vgui.Create("RMHCheckbox")
		pnl:SetText(it.l)
		pnl:SetChecked(tonumber(it.v) ~= nil and tonumber(it.v) ~= 0)
		if it.def then
			pnl:SetDescription(it.c .. "  (default " .. ((tonumber(it.def) or 0) ~= 0 and "on" or "off") .. ")")
		end
		pnl.OnChange = function(_, val)
			it.v = val and "1" or "0"
			if R.SetServerCVar then R.SetServerCVar(it.c, it.v) end
		end
	else
		local d = it.t == "f" and (it.d or 2) or 0
		local v = tonumber(it.v) or 0
		local mn, mx = tonumber(it.mn) or 0, tonumber(it.mx) or 100
		mn, mx = math.min(mn, v), math.max(mx, v) -- never clamp a value someone set by console
		pnl = vgui.Create("RMHSlider")
		pnl:SetMinMax(mn, mx)
		pnl:SetDecimals(d)
		pnl:SetValue(v, true)
		local function Label(val)
			local def = tonumber(it.def)
			local changed = def and math.abs((tonumber(val) or 0) - def) > 1e-6
			return it.l .. (changed and ("   (default " .. Fmt(def, d) .. ")") or "")
		end
		pnl:SetText(Label(v))
		pnl.OnValueChanged = function(s, val)
			it.v = Fmt(val, d)
			s:SetText(Label(val))
			Debounced(it.c, it.v)
		end
	end
	pnl:SetParent(canvas)
	pnl:Dock(TOP)
	pnl:DockMargin(0, 0, 0, S(6))
	pnl:SetTooltip(it.c)
	rows[#rows + 1] = {pnl = pnl, text = string.lower(it.l .. " " .. it.c)}
	return pnl
end

local function ActionButton(row, text, icon, style, fn)
	local b = vgui.Create("RMHButton", row)
	b:Dock(LEFT)
	b:DockMargin(0, 0, S(6), 0)
	b:SetText(text)
	if icon then b:SetIcon(icon) end
	if style then b:SetStyle(style) end
	surface.SetFont(R.Skin and R.Skin.F(15, 600) or R.Theme.Font(15, 600))
	b:SetWide(surface.GetTextSize(text) + S(icon and 50 or 28))
	b.DoClick = fn
	return b
end

local function Confirm(text, fn)
	Derma_Query(text, "RMH Admin", "Yes", fn, "Cancel", function() end)
end

function A.BuildPage(parent)
	local C = R.Controls
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	scroll.Think = function(s)
		if (s.nextmeasure or 0) > RealTime() then return end
		s.nextmeasure = RealTime() + 0.5
		canvas:InvalidateLayout()
	end

	if not CanUse() then
		C.Header(canvas, "Admin", "Server settings"):SetParent(canvas)
		C.Help(canvas, "Only server admins can use this page."):SetParent(canvas)
		return scroll
	end

	C.Header(canvas, "Round actions", "Affects every player right away"):SetParent(canvas)
	local actions = C.Row(canvas, 32)
	actions:SetParent(canvas)
	ActionButton(actions, "Restart round", "icon16/arrow_refresh.png", "primary", function()
		Confirm("Restart the round for everyone?", function() A.Action("restart") end)
	end)
	ActionButton(actions, "Start map vote", "icon16/map.png", nil, function()
		Confirm("Start a map vote now?", function() A.Action("mapvote") end)
	end)
	ActionButton(actions, "Reload map", "icon16/world.png", nil, function()
		Confirm("Reload the current map? Everyone reconnects.", function() A.Action("reloadmap") end)
	end)

	C.Header(canvas, "Server settings", "Saved on the server and applied right away; some take effect next round"):SetParent(canvas)
	local bar = C.Row(canvas, 32)
	bar:SetParent(canvas)
	local search = vgui.Create("RMHTextEntry", bar)
	search:Dock(FILL)
	search:SetPlaceholder("Filter settings (e.g. karma, credits, jester)...")
	search:SetIcon("icon16/magnifier.png")
	search:SetUpdateOnType(true)
	local refresh = vgui.Create("RMHButton", bar)
	refresh:Dock(RIGHT)
	refresh:DockMargin(S(6), 0, 0, 0)
	refresh:SetText("Reload values")
	refresh:SetIcon("icon16/arrow_rotate_clockwise.png")
	refresh:SetWide(S(130))
	refresh.DoClick = function() A.Request() end

	local body = vgui.Create("Panel", canvas)
	body:Dock(TOP)
	body:SetTall(S(40))
	local loading = true
	body.Paint = function(s, w, h)
		if loading then
			draw.SimpleText("Loading the server's settings...", R.Skin and R.Skin.F(15, 600) or R.Theme.Font(15, 600), w / 2, h / 2, R.Theme.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local rows, headers = {}, {}
	local function Filter()
		local q = string.lower(string.Trim(search:GetValue() or ""))
		local any = {}
		for _, r in ipairs(rows) do
			local show = q == "" or string.find(r.text, q, 1, true) ~= nil or (r.section and string.find(r.section, q, 1, true) ~= nil)
			if IsValid(r.pnl) then r.pnl:SetVisible(show) end
			if show then any[r.section] = true end
		end
		for sec, h in pairs(headers) do
			if IsValid(h) then h:SetVisible(any[sec] == true) end
		end
		body:InvalidateLayout()
	end
	search.OnValueChange = function() Filter() end

	local function Build(data)
		if not IsValid(body) then return end
		body:Clear()
		loading = false
		rows, headers = {}, {}
		for _, sec in ipairs(data) do
			local h = C.Header(body, sec.title)
			h:SetParent(body)
			local key = string.lower(sec.title)
			headers[key] = h
			for _, it in ipairs(sec.items or {}) do
				local before = #rows
				BuildItem(body, it, rows)
				for i = before + 1, #rows do rows[i].section = key end
			end
		end
		C.Help(body, "Hover a setting to see its console name. Values outside a slider's range set by console are kept. Every change is written to the server log."):SetParent(body)
		-- height = the visible rows (docked TOP) and their margins
		body.PerformLayout = function(s)
			local h = 0
			for _, c in ipairs(s:GetChildren()) do
				if c:IsVisible() then
					local _, t, _, b = c:GetDockMargin()
					h = h + c:GetTall() + t + b
				end
			end
			if s:GetTall() ~= h then s:SetTall(h) end
		end
		body:InvalidateLayout(true)
		Filter()
	end

	hook.Add("RMHTTT_AdminData", body, function(_, data) Build(data) end)
	if A.Data then Build(A.Data) end
	A.Request()
	return scroll
end

-- page in the RMH menu (admin-only pages are hidden from everyone else)
local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages.admin then return end
	R.Settings.Register("admin", {title = "Admin", icon = "icon16/shield.png", order = 890, admin = true, build = function(p) return A.BuildPage(p) end})
end
Register()
hook.Add("Initialize", "RMH_AdminPage", Register)

-- its own tab in TTT's F1 window
-- only for TTT's own window (rmh_ui_classic_help 1): the RMH F1 window lists the Admin page in its side menu
hook.Add("TTTSettingsTabs", "RMH_AdminTab", function(dtabs)
	if dtabs.rmh_unified then return end
	if not CanUse() or not (R.Controls and R.Controls.Header and R.Theme and R.Theme.S) then return end
	local ok, err = pcall(function()
		local holder = vgui.Create("DPanel", dtabs)
		holder:SetPaintBackground(false)
		holder:StretchToParent(0, 0, dtabs:GetPadding() * 2, 0)
		-- a solid backing: the RMH colours are made for a dark window, TTT's grey one made them hard to read
		holder.Paint = function(_, w, h) R.Controls.Box(0, 0, w, h, R.Theme.Col("solid_bg"), R.Theme.Radius()) end
		holder:DockPadding(6, 6, 6, 6)
		holder.rmh_native = true
		A.BuildPage(holder)
		dtabs:AddSheet("Admin", holder, "icon16/shield.png", false, false, "Server settings and round actions (admins only)")
	end)
	if not ok then ErrorNoHalt("[RMH] F1 admin tab failed: " .. tostring(err) .. "\n") end
end)
