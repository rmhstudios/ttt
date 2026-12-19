-- RMH TTT - client performance options (F1 > Performance).
--
-- Multicore rendering: Garry's Mod renders on one CPU core unless a few engine settings are turned on. Most
-- players never find them, and it is the biggest FPS gain there is on a busy TTT map (often +30-60 %). They
-- are turned on when you join (rmh_perf_multicore, on by default). Your own previous values are saved first
-- and put back when you turn the option off. Only the long-standing, widely used settings are touched.
local R = RMHTTT
local cv = CreateClientConVar("rmh_perf_multicore", "1", true, false,
	"Turn on Garry's Mod's multicore rendering settings while you play (0 puts your own values back)", 0, 1)

local SETTINGS = {
	{"gmod_mcore_test", "1"},          -- multicore rendering
	{"mat_queue_mode", "-1"},          -- material system picks its threaded mode (queued on multicore CPUs)
	{"cl_threaded_bone_setup", "1"},   -- bone setup of models on worker threads
	{"r_threaded_particles", "1"},
	{"r_queued_ropes", "1"},
	{"studio_queue_mode", "1"},
}

local function Key(name) return "rmh_perf_prev_" .. name end

local function Apply()
	for _, s in ipairs(SETTINGS) do
		local c = GetConVar(s[1])
		if c then
			if cookie.GetString(Key(s[1])) == nil then cookie.Set(Key(s[1]), c:GetString()) end
			if c:GetString() ~= s[2] then RunConsoleCommand(s[1], s[2]) end
		end
	end
end

local function Restore()
	for _, s in ipairs(SETTINGS) do
		local prev = cookie.GetString(Key(s[1]))
		if prev ~= nil then
			local c = GetConVar(s[1])
			if c and c:GetString() ~= prev then RunConsoleCommand(s[1], prev) end
			cookie.Delete(Key(s[1]))
		end
	end
end

hook.Add("InitPostEntity", "RMH_PerfMulticore", function()
	if cv:GetBool() then R.SafeCall("multicore", Apply) end
end)
cvars.AddChangeCallback("rmh_perf_multicore", function(_, _, new)
	if tonumber(new) == 1 then Apply() else Restore() end
end, "RMH_PerfMulticore")

---------------------------------------------------------------------------
-- Performance page of the F1 / !rmh menu
---------------------------------------------------------------------------
local function S(px) return R.Theme.S(px) end

local function Build(parent)
	local scroll = vgui.Create("RMHScroll", parent)
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	canvas:DockPadding(0, 0, S(10), S(10))
	local function Add(pnl)
		pnl:SetParent(canvas)
		pnl:Dock(TOP)
		pnl:DockMargin(0, 0, 0, S(6))
		return pnl
	end
	R.Controls.Header(canvas, "Performance", "Settings that raise your FPS"):SetParent(canvas)
	local cb = vgui.Create("RMHCheckbox")
	cb:SetText("Multicore rendering")
	cb:SetDescription("Lets Garry's Mod draw on several CPU cores (gmod_mcore_test, mat_queue_mode, threaded bones, "
		.. "particles and ropes). Usually a large FPS gain. Turn it off if you see flickering or crashes; your own "
		.. "values are put back.")
	cb:SetConVar("rmh_perf_multicore")
	Add(cb)
	R.Controls.Help(canvas, "Some changes only take full effect after restarting the game."):SetParent(canvas)
	return scroll
end

local function Register()
	if not (R.Settings and R.Settings.Register) then return end
	if R.Settings.pages and R.Settings.pages.performance then return end
	R.Settings.Register("performance", {title = "Performance", icon = "icon16/lightning.png", order = 40, build = Build})
end
Register()
hook.Add("Initialize", "RMH_PerfPage", Register)

---------------------------------------------------------------------------
-- Client-side model leak fix
---------------------------------------------------------------------------
-- Weapons made with the SWEP Construction Kit (Genji's katana, taser, riot shield, cigarettes, harpoon, M9K base
-- and others) create client-side models for their attachments (VElements / WElements) whenever the weapon
-- entity is created on the client - when it spawns or comes into view - and never remove them. Over a long
-- session thousands pile up; the engine keeps setting them up every frame. They are removed with the weapon now.
-- Only per-weapon copies are touched (SCK copies the tables per weapon), never a table shared with other copies.
local function RemoveElementModels(ent, tbl, stored)
	if not istable(tbl) or (stored and tbl == stored) then return end
	for _, v in pairs(tbl) do
		if istable(v) and IsValid(v.modelEnt) then v.modelEnt:Remove() end
	end
end

hook.Add("EntityRemoved", "RMH_CSModelCleanup", function(ent, fullUpdate)
	if fullUpdate or not ent:IsWeapon() then return end
	local t = ent:GetTable()
	if not t then return end
	local stored = weapons.GetStored(ent:GetClass()) or {}
	RemoveElementModels(ent, t.VElements, stored.VElements)
	RemoveElementModels(ent, t.WElements, stored.WElements)
	-- weapon_sk_crowbar makes one hidden model in Initialize that nothing else uses
	if ent:GetClass() == "weapon_sk_crowbar" and IsValid(t.ModelEntity) then t.ModelEntity:Remove() end
end)
