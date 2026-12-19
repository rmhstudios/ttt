-- RMH TTT - background warm-up, so menus open without a hitch the first time.
-- The first open of the shop (and of the F1 window, scoreboard, round report) used to stall: every font the
-- menu uses was created on the spot (surface.CreateFont) and every shop icon was read and decoded from disk the
-- moment it was first drawn. A few seconds after joining, this does that work in small steps (about 2 ms per
-- frame, so it never shows as a hitch of its own): it creates the RMH fonts and loads every shop icon of every
-- role into the caches the menus already use. Fonts are warmed again after a font or scale change.
-- rmh_ui_prewarm 0 turns it off.

if not CLIENT then return end

RMHTTT = RMHTTT or {}
local R = RMHTTT

local cv = CreateClientConVar("rmh_ui_prewarm", "1", true, false, "Load menu fonts and shop icons in the background after joining", 0, 1)

local BUDGET = 0.002 -- seconds of work per frame
local SIZES = {10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 22, 24, 26, 28, 32}
local WEIGHTS = {400, 500, 600, 700, 800}

local queue, head = {}, 1

local function Push(fn) queue[#queue + 1] = fn end

local function Font(size, weight)
	if R.Skin and R.Skin.F then R.Skin.F(size, weight) elseif R.Theme and R.Theme.Font then R.Theme.Font(size, weight) end
end

local function QueueFonts()
	for _, w in ipairs(WEIGHTS) do
		for _, s in ipairs(SIZES) do
			Push(function() Font(s, w) end)
		end
	end
end

local function QueueShop()
	Push(function()
		local Shop = R.Shop
		if not (Shop and Shop.PrewarmItem) then return end
		-- RMH (performance): one step per role. Building every role's item list in a single step (~20 shop roles
		-- x every SWEP) took long enough to show as a hitch two seconds into every prep phase.
		if Shop.PrewarmRoles and Shop.BuildItems then
			local ok, roles = pcall(Shop.PrewarmRoles)
			if not ok or not istable(roles) then return end
			local seen = {}
			for r in pairs(roles) do
				Push(function()
					local ok2, items = pcall(Shop.BuildItems, r)
					if not ok2 or not istable(items) then return end
					for _, it in ipairs(items) do
						local k = tostring(it.id)
						if not seen[k] then
							seen[k] = true
							Push(function() Shop.PrewarmItem(it) end)
						end
					end
				end)
			end
			return
		end
		if not Shop.PrewarmList then return end
		local ok, list = pcall(Shop.PrewarmList)
		if not ok or not istable(list) then return end
		for _, it in ipairs(list) do
			Push(function() Shop.PrewarmItem(it) end)
		end
	end)
	-- the material behind the role HUD / scoreboard icons and the generic placeholder
	Push(function() if R.Skin and R.Skin.Mat then R.Skin.Mat("vgui/ttt/icon_id") end end)
end

local function Run()
	if head > #queue then
		queue, head = {}, 1
		hook.Remove("Think", "RMH_Prewarm")
		return
	end
	local stop = SysTime() + BUDGET
	repeat
		local fn = queue[head] -- (not set to nil: # of a table with leading holes is undefined)
		head = head + 1
		local ok, err = pcall(fn)
		if not ok then ErrorNoHalt("[RMH] prewarm: " .. tostring(err) .. "\n") end
	until head > #queue or SysTime() > stop
end

local function Start()
	if not cv:GetBool() then return end
	hook.Add("Think", "RMH_Prewarm", Run)
end

hook.Add("InitPostEntity", "RMH_Prewarm", function()
	timer.Simple(4, function()
		QueueFonts()
		QueueShop()
		Start()
	end)
end)

-- a new font face / scale / resolution makes new fonts: warm those too
local lastkey
hook.Add("RMHTTT_ThemeChanged", "RMH_Prewarm", function()
	local f = GetConVar("rmh_ui_font")
	local key = (f and f:GetString() or "") .. "|" .. tostring(R.Theme and R.Theme.Scale and R.Theme.Scale() or 1) .. "|" .. ScrH()
	if key == lastkey then return end
	local first = lastkey == nil
	lastkey = key
	if first then return end
	timer.Create("RMH_PrewarmFonts", 1, 1, function()
		QueueFonts()
		Start()
	end)
end)

-- weapons the Shop Editor / Town of Terror add or change during the map show up when a round starts
hook.Add("TTTPrepareRound", "RMH_Prewarm", function()
	timer.Simple(2, function()
		QueueShop()
		Start()
	end)
end)
