-- RMH TTT - "rmh" equipment shop skin for Town of Terror (TOT_RegisterShopSkin).
-- Large resizable card grid that always lists every item the role can buy, with search, categories,
-- favourites, sorting, a details panel and clear "why can't I buy this" states. Buying runs
-- ttt_order_equipment exactly like vanilla. Vanilla's Radar/Disguise/Radio/Transfer tabs and the
-- TTTEquipmentTabs hook (Deathfaker etc.) are kept; every third-party call is isolated with pcall so
-- one broken item or addon can never stop the menu from opening.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin and RMHTTT.Controls) then return end

local R, T, SK, C = RMHTTT, RMHTTT.Theme, RMHTTT.Skin, RMHTTT.Controls
local function S(px) return T.S(px) end

local cv_close = CreateClientConVar("rmh_shop_close_on_buy", "1", true, false, "Close the RMH shop after buying something", 0, 1)
local cv_simple = CreateClientConVar("rmh_shop_simple_icons", "1", true, false, "Use the 'TTT Simplified Shop Icons' pictures where one exists", 0, 1)
local cv_dbl = CreateClientConVar("rmh_shop_doubleclick", "1", true, false, "Double-click an item in the RMH shop to buy it", 0, 1)
local cv_cards = CreateClientConVar("rmh_shop_card_scale", "1", true, false, "Size of the item cards in the RMH shop", 0.6, 1.6)
local cv_locked = CreateClientConVar("rmh_shop_show_locked", "1", true, false, "Show items that are not in this round's random shop (greyed out, at the end)", 0, 1)
-- vanilla's own sort convars (same names/defaults as cl_equip.lua, so players keep their preference)
local cv_sort = CreateClientConVar("ttt_equipment_sorting", "default", true)
local cv_asc = CreateClientConVar("ttt_equipment_ascending", "1", true)
local cv_hide = CreateClientConVar("ttt_equipment_hide_unbuyable", "0", true)

local Shop = R.Shop or {}
R.Shop = Shop

local function L(key, fallback) return SK.Lang(key, fallback) end
local function Try(s) return SK.Try(s) end

---------------------------------------------------------------------------
-- Favourites (client data file)
---------------------------------------------------------------------------
local favs
local function Favs()
	if not favs then favs = SK.ReadJSON("shop_favourites.txt", {}) end
	return favs
end
function Shop.IsFav(id) return Favs()[tostring(id)] == true end
function Shop.ToggleFav(id)
	local f = Favs()
	local k = tostring(id)
	if f[k] then f[k] = nil else f[k] = true end
	SK.WriteJSON("shop_favourites.txt", f)
end
function Shop.ClearFavs() -- used by the RMH settings menu
	favs = {}
	SK.WriteJSON("shop_favourites.txt", favs)
end
function Shop.FavCount() return table.Count(Favs()) end

---------------------------------------------------------------------------
-- Icons (cached)
---------------------------------------------------------------------------
local SIMPLE_DIR = "vgui/ttt/shop-icon-replacements/simplified buy menu icons/"
local simple_cache = {}

local function SimpleIconPath(item)
	local key = tostring(item.id)
	local c = simple_cache[key]
	if c ~= nil then return c or nil end
	local cands = {}
	if not item.is_item then cands[#cands + 1] = key end
	if isstring(item.name) then cands[#cands + 1] = string.lower(item.name) end
	if isstring(item.material) then
		cands[#cands + 1] = string.lower(string.StripExtension(string.GetFileFromFilename(item.material)))
	end
	for _, cand in ipairs(cands) do
		local p = SIMPLE_DIR .. cand .. ".png"
		if file.Exists("materials/" .. p, "GAME") then
			simple_cache[key] = p
			return p
		end
	end
	simple_cache[key] = false
	return nil
end

local function IconFor(item)
	if cv_simple:GetBool() then
		local p = SimpleIconPath(item)
		local m = p and SK.Mat(p)
		if m then return m end
	end
	if isstring(item.material) then return SK.Mat(item.material) end
	return nil
end

---------------------------------------------------------------------------
-- Item list: built fresh every time the shop opens (vanilla caches GetEquipmentForRole forever, so weapons
-- the Shop Editor or Town of Terror add after the first open never showed up, and one weapon whose CanBuy
-- named a role without an EquipmentItems table made the whole vanilla builder error out).
---------------------------------------------------------------------------
local function HasValue(t, v)
	if not istable(t) then return false end
	for _, x in pairs(t) do if x == v then return true end end
	return false
end

local function Cost(...)
	for i = 1, select("#", ...) do
		local c = tonumber((select(i, ...)))
		if c and c >= 1 then return math.floor(c) end
	end
	return 1
end

local function WeaponEntry(v, role)
	if not istable(v) or not istable(v.CanBuy) or not HasValue(v.CanBuy, role) then return nil end
	local id = (WEPS and WEPS.GetClass and WEPS.GetClass(v)) or v.ClassName or v.Classname
	if not isstring(id) or id == "" then return nil end
	local data = istable(v.EquipMenuData) and v.EquipMenuData or {}
	local e = {
		id = id,
		name = v.PrintName or "Unnamed",
		limited = v.LimitedStock,
		kind = v.Kind or WEAPON_NONE,
		slot = (tonumber(v.Slot) or 0) + 1,
		material = v.Icon or "vgui/ttt/icon_id",
		type = "Type not specified",
		model = "models/weapons/w_bugbait.mdl",
		desc = "No description specified.",
	}
	if data.modelicon then e.material = nil end
	for k, val in pairs(data) do
		if istable(val) then e[k] = table.Copy(val) else e[k] = val end
	end
	e.is_item = false
	e.cost = Cost(v.credits, data.credits)
	return e
end

function Shop.BuildItems(role)
	local out, seen = {}, {}
	local defaults = DefaultEquipment and DefaultEquipment[role]

	local items = EquipmentItems and EquipmentItems[role]
	if istable(items) then
		for _, it in pairs(items) do
			local ok, err = pcall(function()
				if istable(it) and tonumber(it.id) and not seen[tonumber(it.id)] then
					seen[tonumber(it.id)] = true
					local e = {}
					for k, val in pairs(it) do e[k] = val end
					e.id = tonumber(it.id)
					e.is_item = true
					e.custom = not HasValue(defaults, e.id)
					e.cost = Cost(it.credits)
					out[#out + 1] = e
				end
			end)
			if not ok then ErrorNoHalt("[RMH Shop] skipped broken equipment item: " .. tostring(err) .. "\n") end
		end
	end

	for _, v in pairs(weapons.GetList()) do
		local ok, e = pcall(WeaponEntry, v, role)
		if ok and e and not seen[e.id] then
			seen[e.id] = true
			e.custom = not HasValue(defaults, e.id)
			out[#out + 1] = e
		elseif not ok then
			ErrorNoHalt("[RMH Shop] skipped broken weapon " .. tostring(istable(v) and v.ClassName) .. ": " .. tostring(e) .. "\n")
		end
	end

	-- Town of Terror map/random shop restrictions (weapons only, same rule as the default skin)
	local name_lower = TOT_ShopRoleNameLower and TOT_ShopRoleNameLower(role)
	local final = {}
	for _, e in ipairs(out) do
		local keep = true
		if not e.is_item then
			if TOT_IsShopWeaponAllowed then
				local ok, allowed = pcall(TOT_IsShopWeaponAllowed, e.id)
				if ok and allowed == false then keep = false end
			end
			if keep and TOT_IsRandomShopAllowedForRole then
				local ok, allowed = pcall(TOT_IsRandomShopAllowedForRole, name_lower, e.id)
				if ok and allowed == false then e.locked = true end
			end
		end
		if keep and not (e.locked and not cv_locked:GetBool()) then
			e.lname = string.lower(Try(e.name))
			final[#final + 1] = e
		end
	end
	return final
end

-- RMH: used by cl_prewarm.lua to load every shop icon in the background after joining, so the first time the
-- shop opens it does not stall on reading (and decoding) dozens of pictures from disk
-- every role that has something to buy
function Shop.PrewarmRoles()
	local roles = {}
	if ROLE_TRAITOR then roles[ROLE_TRAITOR] = true end
	if ROLE_DETECTIVE then roles[ROLE_DETECTIVE] = true end
	if istable(EquipmentItems) then for r in pairs(EquipmentItems) do roles[r] = true end end
	for _, w in ipairs(weapons.GetList()) do
		if istable(w.CanBuy) then
			for _, r in pairs(w.CanBuy) do if isnumber(r) then roles[r] = true end end
		end
	end
	return roles
end

function Shop.PrewarmList()
	local list, seen = {}, {}
	local roles = Shop.PrewarmRoles()
	for r in pairs(roles) do
		local ok, items = pcall(Shop.BuildItems, r)
		if ok and istable(items) then
			for _, it in ipairs(items) do
				local k = tostring(it.id)
				if not seen[k] then
					seen[k] = true
					list[#list + 1] = it
				end
			end
		end
	end
	return list
end

function Shop.PrewarmItem(it)
	IconFor(it)
	if isstring(it.model) and not isstring(it.material) then util.PrecacheModel(it.model) end
end

---------------------------------------------------------------------------
-- Purchase state of an item for the local player
---------------------------------------------------------------------------
local STATE_TEXT = {
	ok = "", owned = "OWNED", slot = "SLOT FULL", stock = "SOLD OUT", credits = "NO CREDITS", locked = "NOT IN ROTATION",
	pending = "ORDERING...",
}

function Shop.State(item, ply, credits)
	if item.locked then return "locked" end
	if item.is_item then
		if ply:HasEquipmentItem(item.id) then return "owned" end
	else
		if ply:HasWeapon(item.id) then return "owned" end
		if ply.CanCarryType and not ply:CanCarryType(item.kind) then return "slot" end
	end
	if item.limited and ply.HasBought and ply:HasBought(tostring(item.id)) then return "stock" end
	if credits < (item.cost or 1) then return "credits" end
	return "ok"
end

---------------------------------------------------------------------------
-- Sorting (strict weak ordering with a stable tie-break; vanilla's "not ret" for descending order could
-- produce an invalid order function and error out)
---------------------------------------------------------------------------
local function IdKey(item) return item.is_item and string.format("%012d", item.id) or item.id end

local SORTS = {
	default = function(a, b)
		if a.is_item ~= b.is_item then return a.is_item end
		if a.is_item then return a.id < b.id end
		if a.lname ~= b.lname then return a.lname < b.lname end
		return IdKey(a) < IdKey(b)
	end,
	name = function(a, b)
		if a.lname ~= b.lname then return a.lname < b.lname end
		return IdKey(a) < IdKey(b)
	end,
	slot = function(a, b)
		local sa, sb = a.is_item and 0 or (a.slot or 0), b.is_item and 0 or (b.slot or 0)
		if sa ~= sb then return sa < sb end
		if a.lname ~= b.lname then return a.lname < b.lname end
		return IdKey(a) < IdKey(b)
	end,
}

local function SortCards(cards)
	local fn = SORTS[cv_sort:GetString()] or SORTS.default
	local asc = cv_asc:GetBool()
	local hide = cv_hide:GetBool()
	table.sort(cards, function(ca, cb)
		local a, b = ca.item, cb.item
		if a.locked ~= b.locked then return not a.locked end
		if hide then
			local oa, ob = ca.state == "ok", cb.state == "ok"
			if oa ~= ob then return oa end
		end
		if asc then return fn(a, b) end
		return fn(b, a)
	end)
end

---------------------------------------------------------------------------
-- Card panel
---------------------------------------------------------------------------
local CARD = {}

function CARD:Init()
	self:SetText("")
	self.state = "ok"
	self.hv = 0
end

function CARD:Setup(shop, item)
	self.shop = shop
	self.item = item
	self.mat = IconFor(item)
	self.cost_text = item.cost .. " cr"
	self.slot_text = item.is_item and "Passive" or ("Slot " .. tostring(item.slot))
	self.name = Try(item.name)
	self:SetTooltip(self.name .. " (" .. Try(item.type) .. ")")
	if not self.mat and not isstring(item.material) and isstring(item.model) then
		local ok = pcall(function()
			self.model = vgui.Create("SpawnIcon", self)
			self.model:SetModel(item.model)
			self.model:SetMouseInputEnabled(false)
		end)
		if not ok and IsValid(self.model) then self.model:Remove() end
	end
end

function CARD:PerformLayout(w, h)
	if IsValid(self.model) then
		local is = math.floor(math.min(w - S(16), h * 0.55))
		self.model:SetSize(is, is)
		self.model:SetPos(math.floor((w - is) / 2), S(8))
	end
end

function CARD:Paint(w, h)
	local hv = C.Anim(self, "hv", self:IsHovered() and 1 or 0)
	local sel = self.shop.selected == self
	local r = T.Radius()
	local panel = T.Col("panel")
	SK.Box(0, 0, w, h, panel, r)
	if hv > 0.01 then SK.Box(0, 0, w, h, SK.Scratch(255, 255, 255, 14 * hv), r) end

	local ok = self.state == "ok"
	local is = math.floor(math.min(w - S(16), h * 0.55))
	local ix, iy = math.floor((w - is) / 2), S(8)
	if not IsValid(self.model) then
		if self.mat then
			surface.SetMaterial(self.mat)
			local a = ok and 255 or 90
			surface.SetDrawColor(255, 255, 255, a)
			surface.DrawTexturedRect(ix, iy, is, is)
		else
			SK.Placeholder(ix, iy, is, is, self.name, self.item.id)
			if not ok then SK.Box(ix, iy, is, is, SK.Scratch(0, 0, 0, 120), math.min(T.Radius(), math.floor(is / 4))) end
		end
	end

	-- name
	local ny = iy + is + S(6)
	draw.SimpleText(SK.Fit(self.name, SK.F(14, 700), w - S(10)), SK.F(14, 700), w / 2, ny, ok and T.Col("text") or T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

	-- footer: cost + slot
	local fh = S(18)
	local fy = h - fh - S(6)
	local credits_ok = self.state ~= "credits"
	local cc = credits_ok and T.Accent() or T.Bad
	surface.SetFont(SK.F(12, 700))
	local cw = surface.GetTextSize(self.cost_text) + S(12)
	SK.Box(S(6), fy, cw, fh, SK.Alpha(cc, 60), math.floor(fh / 2))
	draw.SimpleText(self.cost_text, SK.F(12, 700), S(6) + cw / 2, fy + fh / 2, T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(self.slot_text, SK.F(12, 600), w - S(8), fy + fh / 2, T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- state badge
	if not ok then
		local txt = STATE_TEXT[self.state] or ""
		local bc = self.state == "owned" and T.Good or (self.state == "locked" and T.Col("dim") or T.Bad)
		surface.SetFont(SK.F(11, 800))
		local bw = surface.GetTextSize(txt) + S(10)
		local by = iy + math.floor(is / 2) - S(9)
		SK.Box(math.floor((w - bw) / 2), by, bw, S(18), SK.Alpha(bc, 225), S(4))
		draw.SimpleText(txt, SK.F(11, 800), w / 2, by + S(9), SK.TextOn(bc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	if self.fav then
		local star = SK.Mat("icon16/star.png")
		if star then
			surface.SetMaterial(star)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(w - S(20), S(5), S(14), S(14))
		end
	end

	if sel then
		SK.ROutline(0, 0, w, h, T.Accent(), r, S(2))
	end
	return true
end

function CARD:DoClick()
	local now = SysTime()
	local shop = self.shop
	if cv_dbl:GetBool() and shop.selected == self and self.lastclick and now - self.lastclick < 0.4 and now - self.lastclick > 0.04 then
		self.lastclick = nil
		shop:Buy(self)
		return
	end
	self.lastclick = now
	shop:Select(self)
end

function CARD:DoRightClick()
	local shop = self.shop
	shop:Select(self)
	local m = DermaMenu()
	m:AddOption(self.fav and "Remove from favourites" or "Add to favourites", function()
		if IsValid(self) then shop:ToggleFav(self) end
	end):SetIcon("icon16/star.png")
	if self.state == "ok" then
		m:AddOption("Buy", function() if IsValid(self) then shop:Buy(self) end end):SetIcon("icon16/cart_add.png")
	end
	m:AddSpacer()
	m:AddOption("Copy id: " .. tostring(self.item.id), function() SetClipboardText(tostring(self.item.id)) end):SetIcon("icon16/page_copy.png")
	C.StyleMenu(m)
	m:Open()
end

vgui.Register("RMHShopCard", CARD, "DButton")

-- a plain container class for the equipment page. Its name is deliberately not "DPanel" so addons that
-- poke into vanilla's equipment page layout (ttt_doubleclickbuy.lua) recognise it isn't vanilla and back off.
vgui.Register("RMHShopEquip", {Paint = function() end}, "EditablePanel")

---------------------------------------------------------------------------
-- TTTEquipmentTabs with per-hook isolation (hook.Run would let one broken addon abort the whole shop)
---------------------------------------------------------------------------
local function RunTabsHook(dsheet)
	local tbl = hook.GetTable and hook.GetTable() or nil
	local hooks = istable(tbl) and tbl.TTTEquipmentTabs
	if not istable(hooks) then
		local ok, err = pcall(hook.Run, "TTTEquipmentTabs", dsheet)
		if not ok then ErrorNoHalt("[RMH Shop] TTTEquipmentTabs: " .. tostring(err) .. "\n") end
		return
	end
	for name, fn in pairs(hooks) do
		if isfunction(fn) then
			local ok, res
			if isstring(name) then
				ok, res = pcall(fn, dsheet)
			elseif IsValid(name) then
				ok, res = pcall(fn, name, dsheet)
			else
				ok = true
			end
			if not ok then
				ErrorNoHalt("[RMH Shop] equipment tab hook '" .. tostring(name) .. "' failed: " .. tostring(res) .. "\n")
			elseif res ~= nil then
				return
			end
		end
	end
	if GAMEMODE and isfunction(GAMEMODE.TTTEquipmentTabs) then pcall(GAMEMODE.TTTEquipmentTabs, GAMEMODE, dsheet) end
end

local chat_open = false
hook.Add("StartChat", "RMHShopChat", function() chat_open = true end)
hook.Add("FinishChat", "RMHShopChat", function() chat_open = false end)

---------------------------------------------------------------------------
-- Shop object
---------------------------------------------------------------------------
local ShopMeta = {}
ShopMeta.__index = ShopMeta

local CATEGORIES = {
	{id = "all", label = "All"},
	{id = "weapons", label = "Weapons"},
	{id = "items", label = "Items"},
	{id = "owned", label = "Owned"},
	{id = "favs", label = "Favourites"},
}

function ShopMeta:Matches(card)
	local item = card.item
	local cat = self.category
	if cat == "weapons" and item.is_item then return false end
	if cat == "items" and not item.is_item then return false end
	if cat == "owned" and card.state ~= "owned" then return false end
	if cat == "favs" and not card.fav then return false end
	local q = self.query
	if q and q ~= "" then
		if not string.find(item.lname, q, 1, true) and not string.find(string.lower(tostring(item.id)), q, 1, true) then
			local t = card.ltype
			if not t then
				t = string.lower(Try(item.type))
				card.ltype = t
			end
			if not string.find(t, q, 1, true) then return false end
		end
	end
	return true
end

function ShopMeta:Refilter()
	SortCards(self.cards)
	local visible = 0
	local first
	for _, card in ipairs(self.cards) do
		local show = self:Matches(card)
		card.visible = show
		card:SetVisible(show)
		if show then
			visible = visible + 1
			first = first or card
		end
	end
	self.visible = visible
	if not (IsValid(self.selected) and self.selected.visible) then
		self:Select(first)
	end
	if IsValid(self.grid) then self.grid:InvalidateLayout() end
end

function ShopMeta:UpdateStates()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local credits = ply:GetCredits()
	for _, card in ipairs(self.cards) do
		local ok, st = pcall(Shop.State, card.item, ply, credits)
		card.state = ok and st or "ok"
		card.fav = Shop.IsFav(card.item.id)
	end
	self:UpdateInfo()
end

function ShopMeta:Select(card)
	if card ~= nil and not IsValid(card) then card = nil end
	self.selected = card
	self:UpdateInfo()
	if IsValid(card) and IsValid(self.grid) then
		-- keep keyboard-driven selections in view
		local _, cy = card:GetPos()
		local canvas = self.grid:GetCanvas()
		local _, oy = canvas:GetPos()
		local vh = self.grid:GetTall()
		if cy + oy < 0 or cy + oy + card:GetTall() > vh then
			self.grid:ScrollToChild(card)
		end
	end
end

function ShopMeta:ToggleFav(card)
	Shop.ToggleFav(card.item.id)
	card.fav = Shop.IsFav(card.item.id)
	if self.category == "favs" then self:Refilter() end
	self:UpdateInfo()
end

function ShopMeta:Buy(card)
	card = card or self.selected
	if not IsValid(card) then return end
	if card.state ~= "ok" then
		surface.PlaySound("buttons/button10.wav")
		return
	end
	-- RMH: identical to vanilla: weapon class string, or the numeric id for passive items
	RunConsoleCommand("ttt_order_equipment", tostring(card.item.id))
	self.lastbuy = RealTime()
	if cv_close:GetBool() then
		if IsValid(self.frame) then self.frame:Close() end
	else
		-- the server answers with TTT_Credits/TTT_Equipment/TTT_Bought; states refresh on change
		card.state = "pending"
		self.nextcheck = 0
	end
end

-- cheap change detection; states are only recomputed when something relevant changed
function ShopMeta:CheckChanges()
	local ply = LocalPlayer()
	if not IsValid(ply) then return end
	local cr = ply:GetCredits()
	local eq = ply.equipment_items or 0
	local nb = ply.bought and #ply.bought or 0
	local nw = #ply:GetWeapons()
	-- an order the server refused changes nothing: drop the "ordering" state after a moment
	if self.lastbuy and RealTime() - self.lastbuy > 1.5 then
		self.lastbuy = nil
		self.sig_cr = nil
	end
	if cr ~= self.sig_cr or eq ~= self.sig_eq or nb ~= self.sig_nb or nw ~= self.sig_nw then
		self.sig_cr, self.sig_eq, self.sig_nb, self.sig_nw = cr, eq, nb, nw
		self:UpdateStates()
		if self.category == "owned" or cv_hide:GetBool() then self:Refilter() end
	end
end

---------------------------------------------------------------------------
-- Details panel
---------------------------------------------------------------------------
local REASONS = {
	owned = function(item) return item.is_item and L("equip_carry_own", "You already own this item.") or "You are already carrying this weapon." end,
	slot = function(item) return SK.PT("equip_carry_slot", {slot = item.slot}, "You already carry a weapon in slot " .. tostring(item.slot) .. ".") end,
	stock = function() return L("equip_stock_deny", "This item is no longer in stock.") end,
	credits = function(item) return "You need " .. item.cost .. " credit" .. (item.cost == 1 and "" or "s") .. " to buy this." end,
	locked = function() return "Not available in this round's random shop." end,
	pending = function() return "Ordering..." end,
}

function ShopMeta:BuildInfo(parent)
	local info = vgui.Create("Panel", parent)
	self.info = info
	info.Paint = function(s, w, h) SK.Box(0, 0, w, h, T.Col("bg2"), T.Radius()) end

	local head = vgui.Create("Panel", info)
	head:Dock(TOP)
	head.Paint = function(s, w, h)
		local card = self.selected
		if not IsValid(card) then
			draw.SimpleText(self.visible == 0 and "No items match" or "Select an item", SK.F(16, 600), w / 2, h / 2, T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end
		local item = card.item
		local is = S(84)
		local x, y = S(14), S(14)
		if card.mat then
			surface.SetMaterial(card.mat)
			surface.SetDrawColor(255, 255, 255, 255)
			surface.DrawTexturedRect(x, y, is, is)
		elseif not IsValid(card.model) then
			SK.Placeholder(x, y, is, is, card.name, item.id)
		end
		local tx = x + is + S(12)
		local tw = w - tx - S(12)
		draw.SimpleText(SK.Fit(card.name, SK.F(20, 800), tw), SK.F(20, 800), tx, y + S(2), T.Col("text"))
		draw.SimpleText(SK.Fit(Try(item.type), SK.F(14, 500), tw), SK.F(14, 500), tx, y + S(28), T.Col("dim"))
		-- chips
		local cx = tx
		local cy = y + S(54)
		local function Chip(txt, col)
			surface.SetFont(SK.F(12, 700))
			local cw = surface.GetTextSize(txt) + S(14)
			if cx + cw > w - S(8) then return end
			SK.Box(cx, cy, cw, S(20), SK.Alpha(col, 70), S(10))
			draw.SimpleText(txt, SK.F(12, 700), cx + cw / 2, cy + S(10), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			cx = cx + cw + S(6)
		end
		Chip(card.cost_text, card.state == "credits" and T.Bad or T.Accent())
		Chip(card.slot_text, T.Col("dim"))
		if item.limited then Chip("Limited", T.Warn) end
		if item.custom then Chip("Custom", T.Col("dim")) end
	end

	local status = vgui.Create("Panel", info)
	status:Dock(TOP)
	status:DockMargin(S(14), 0, S(14), S(8))
	status.Paint = function(s, w, h)
		local card = self.selected
		if not IsValid(card) then return end
		local ok = card.state == "ok"
		local col = ok and T.Good or (card.state == "pending" and T.Warn or T.Bad)
		SK.Box(0, 0, w, h, SK.Alpha(col, 40), T.Radius())
		surface.SetDrawColor(col.r, col.g, col.b, 255)
		surface.DrawRect(0, 0, S(3), h)
		local txt
		if ok then
			local ply = LocalPlayer()
			local cr = IsValid(ply) and ply:GetCredits() or 0
			txt = "Available - you have " .. cr .. " credit" .. (cr == 1 and "" or "s")
		else
			local fn = REASONS[card.state]
			txt = fn and fn(card.item) or ""
		end
		draw.SimpleText(SK.Fit(txt, SK.F(14, 600), w - S(20)), SK.F(14, 600), S(12), h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local buttons = vgui.Create("Panel", info)
	buttons:Dock(BOTTOM)
	buttons:DockMargin(S(14), S(8), S(14), S(14))

	local buy = vgui.Create("RMHButton", buttons)
	buy:SetStyle("primary")
	buy:SetFontSize(17, 800)
	buy:Dock(FILL)
	buy.DoClick = function() self:Buy() end
	buy.Think = function(s)
		local card = self.selected
		local ok = IsValid(card) and card.state == "ok"
		s:SetEnabled(ok)
		local txt = ok and ("Buy  -  " .. card.cost_text) or (IsValid(card) and (STATE_TEXT[card.state] or "Buy") or "Buy")
		if s:GetText() ~= txt then s:SetText(txt) end
	end
	self.buybtn = buy

	local fav = vgui.Create("RMHButton", buttons)
	fav:Dock(RIGHT)
	fav:DockMargin(S(8), 0, 0, 0)
	fav:SetText("")
	fav:SetTooltip("Favourite (or right-click a card)")
	fav.PaintOver = function(s, w, h)
		local star = SK.Mat("icon16/star.png")
		if not star then return end
		local card = self.selected
		surface.SetMaterial(star)
		surface.SetDrawColor(255, 255, 255, (IsValid(card) and card.fav) and 255 or 70)
		local is = S(16)
		surface.DrawTexturedRect(math.floor((w - is) / 2), math.floor((h - is) / 2), is, is)
	end
	fav.DoClick = function() if IsValid(self.selected) then self:ToggleFav(self.selected) end end

	local desc = vgui.Create("RMHScroll", info)
	desc:Dock(FILL)
	desc:DockMargin(S(14), 0, S(8), 0)
	local dl = vgui.Create("DLabel", desc)
	dl:Dock(TOP)
	dl:DockMargin(0, 0, S(8), 0)
	dl:SetWrap(true)
	dl:SetAutoStretchVertical(true)
	dl:SetText("")
	dl.UpdateColours = function(s) return s:SetTextStyleColor(T.Col("text")) end
	self.desclabel = dl

	info.ApplyTheme = function()
		head:SetTall(S(112))
		status:SetTall(S(32))
		buttons:SetTall(S(46))
		fav:SetWide(S(46))
		dl:SetFont(SK.F(15, 500))
	end
	info.ApplyTheme()
	hook.Add("RMHTTT_ThemeChanged", info, function(s) s.ApplyTheme() end)
	return info
end

function ShopMeta:UpdateInfo()
	if not IsValid(self.desclabel) then return end
	local card = self.selected
	local txt = ""
	if IsValid(card) then
		txt = Try(card.item.desc or "")
	end
	if self.desctext ~= txt then
		self.desctext = txt
		self.desclabel:SetText(txt)
	end
end

---------------------------------------------------------------------------
-- Grid
---------------------------------------------------------------------------
function ShopMeta:BuildGrid(parent)
	local grid = vgui.Create("RMHScroll", parent)
	self.grid = grid
	grid.Paint = function(s, w, h)
		if (self.visible or 0) == 0 then
			draw.SimpleText(#self.cards == 0 and "This shop has no items" or "No items match your filter", SK.F(16, 600), w / 2, S(60), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	grid.PerformLayout = function(s, w, h)
		local scale = math.Clamp(cv_cards:GetFloat(), 0.6, 1.6)
		local gap = S(8)
		local cw = math.floor(S(124) * scale)
		local ch = math.floor(S(148) * scale)
		local avail = w - S(10) -- always reserve the scrollbar so columns never jump
		local cols = math.max(1, math.floor((avail + gap) / (cw + gap)))
		-- stretch cards to use the full width
		cw = math.floor((avail - gap * (cols - 1)) / cols)
		local i = 0
		for _, card in ipairs(self.cards) do
			if card.visible then
				local col = i % cols
				local row = math.floor(i / cols)
				card:SetSize(cw, ch)
				card:SetPos(col * (cw + gap), row * (ch + gap))
				i = i + 1
			else
				card:SetPos(0, 0)
				card:SetSize(cw, ch)
			end
		end
		self.cols = cols
		s:PerformLayoutInternal()
	end
	return grid
end

-- arrow-key navigation when the frame has keyboard focus (while typing in search)
function ShopMeta:MoveSelection(dx, dy)
	local list = {}
	for _, card in ipairs(self.cards) do if card.visible then list[#list + 1] = card end end
	if #list == 0 then return end
	local idx = 1
	for i, card in ipairs(list) do if card == self.selected then idx = i break end end
	idx = math.Clamp(idx + dx + dy * (self.cols or 1), 1, #list)
	self:Select(list[idx])
end

---------------------------------------------------------------------------
-- Transfer tab, drawn with RMH controls. The gamemode's own CreateTransferMenu is still built (hidden): its
-- list says who may receive credits and its button sends them, so the rules and the console command stay the
-- gamemode's (and any fork's) own.
---------------------------------------------------------------------------
local function FindVanillaTransfer(root)
	local combo, send
	local function walk(p, depth)
		if depth > 10 or not IsValid(p) then return end
		local cls = p.ClassName
		if cls == "DComboBox" and not combo then
			combo = p
			return
		elseif cls == "DButton" and not send then
			send = p
		end
		for _, c in ipairs(p:GetChildren()) do walk(c, depth + 1) end
	end
	walk(root, 0)
	return combo, send
end

local function PlayerFor(data)
	data = tostring(data)
	for _, p in ipairs(player.GetAll()) do
		if tostring(p:SteamID64()) == data or p:SteamID() == data or tostring(p:UserID()) == data then return p end
	end
end

local function TransferHelp()
	local lp = LocalPlayer()
	local ok, txt = pcall(function()
		local role = lp.GetRoleString and lp:GetRoleString() or "team"
		if LANG and LANG.GetRawTranslation and LANG.GetRawTranslation("xfer_help") then
			return LANG.GetParamTranslation("xfer_help", {role = SK.Try(role)})
		end
	end)
	return ok and txt or "You can only send credits to living players on your team."
end

local function BuildTransfer(parent)
	local pnl = vgui.Create("Panel", parent)
	pnl.rmh_native = true
	local vanilla = vgui.Create("Panel", pnl)
	vanilla:SetVisible(false)
	local state = {rows = {}, sig = nil, selected = nil, combo = nil, send = nil, note = nil, note_until = 0}

	-- summary card: credits left and the rule
	local head = vgui.Create("Panel", pnl)
	head:Dock(TOP)
	head:SetTall(S(92))
	head:DockMargin(0, 0, 0, S(12))
	head.Paint = function(s, w, h)
		local r = T.Radius()
		C.Box(0, 0, w, h, T.Col("bg2"), r)
		local acc = T.Accent()
		local cr = LocalPlayer():GetCredits()
		local big = SK.F(40, 800)
		local num = SK.Num(cr)
		local bw = math.max(S(64), SK.TextSize(num, big) + S(28))
		C.Box(S(14), S(14), bw, h - S(28), acc, math.min(r, S(12)))
		draw.SimpleText(num, big, S(14) + bw / 2, h / 2, SK.TextOn(acc), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		local tx = S(14) + bw + S(16)
		draw.SimpleText(cr == 1 and "credit to give" or "credits to give", SK.F(20, 700), tx, h / 2 - S(12), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local help = SK.Fit(TransferHelp(), SK.F(15, 500), w - tx - S(14))
		draw.SimpleText(help, SK.F(15, 500), tx, h / 2 + S(14), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	-- send bar at the bottom
	local bar = vgui.Create("Panel", pnl)
	bar:Dock(BOTTOM)
	bar:SetTall(S(40))
	bar:DockMargin(0, S(12), 0, 0)
	local send = vgui.Create("RMHButton", bar)
	send:Dock(RIGHT)
	send:SetStyle("primary")
	send:SetFontSize(16, 700)
	send:SetIcon("icon16/coins.png")
	bar.Paint = function(s, w, h)
		if state.note and state.note_until > RealTime() then
			draw.SimpleText(state.note, SK.F(15, 700), 0, h / 2, T.Good, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- recipients
	C.Header(pnl, "Send to", "Pick who gets the credit"):SetParent(pnl)
	local list = vgui.Create("RMHScroll", pnl)
	list:Dock(FILL)
	local empty = vgui.Create("Panel", pnl)
	empty:Dock(FILL)
	empty:SetVisible(false)
	empty.Paint = function(s, w, h)
		local r = T.Radius()
		C.Box(0, 0, w, math.min(h, S(110)), T.Col("bg2"), r)
		local msg = LocalPlayer():GetCredits() < 1 and "You have no credits left to give."
			or "Nobody can receive credits from you right now."
		draw.SimpleText(msg, SK.F(17, 700), w / 2, S(42), T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("Only living players on your team can receive them.", SK.F(14, 500), w / 2, S(70), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local function UpdateSend()
		local row = state.selected
		local name = IsValid(row) and row.name or nil
		send:SetText(name and ("Send 1 credit to " .. name) or "Send 1 credit")
		send:SetEnabled(name ~= nil and LocalPlayer():GetCredits() >= 1 and IsValid(state.send))
		send:SetWide(send:GetLabelWidth() + S(40))
	end

	local function Select(row)
		state.selected = row
		UpdateSend()
	end

	local function Rebuild()
		vanilla:Clear()
		state.combo, state.send = nil, nil
		local ok, d = pcall(CreateTransferMenu, vanilla)
		if ok and IsValid(d) then state.combo, state.send = FindVanillaTransfer(d) end
		local choices = {}
		local combo = state.combo
		if IsValid(combo) then
			for id, name in pairs(combo.Choices or {}) do
				choices[#choices + 1] = {id = id, name = tostring(name), data = combo.Data and combo.Data[id]}
			end
			table.sort(choices, function(a, b) return a.id < b.id end)
		end
		local sig = {}
		for _, c in ipairs(choices) do sig[#sig + 1] = c.name .. "=" .. tostring(c.data) end
		sig = table.concat(sig, "|")
		if sig == state.sig then return end
		state.sig = sig

		local keep = IsValid(state.selected) and state.selected.data
		list:GetCanvas():Clear()
		state.rows, state.selected = {}, nil
		for _, c in ipairs(choices) do
			local row = vgui.Create("DButton")
			list:AddItem(row)
			row:Dock(TOP)
			row:DockMargin(0, 0, S(6), S(6))
			row:SetTall(S(52))
			row:SetText("")
			row.id, row.name, row.data = c.id, c.name, c.data
			local ply = PlayerFor(c.data)
			if IsValid(ply) then
				local av = vgui.Create("AvatarImage", row)
				av:SetSize(S(36), S(36))
				av:SetPos(S(10), S(8))
				av:SetPlayer(ply, 64)
				av:SetMouseInputEnabled(false)
			end
			row.Paint = function(s, w, h)
				local r = math.min(T.Radius(), S(12))
				local on = state.selected == s
				local hv = C.Anim(s, "hv", s:IsHovered() and 1 or 0)
				C.Box(0, 0, w, h, T.Col("bg2"), r)
				if on then
					C.Box(0, 0, w, h, SK.Alpha(T.Accent(), 70), r)
					SK.ROutline(0, 0, w, h, T.Accent(), r, 2)
				elseif hv > 0.01 then
					C.Box(0, 0, w, h, SK.Scratch(255, 255, 255, 18 * hv), r)
				end
				draw.SimpleText(s.name, SK.F(17, 700), S(58), h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				-- radio mark on the right
				local d = S(18)
				local cx, cy = w - S(18) - d / 2, h / 2
				C.Box(cx - d / 2, cy - d / 2, d, d, on and T.Accent() or SK.A("text", 60), math.floor(d / 2))
				if on then
					local k = S(8)
					C.Box(cx - k / 2, cy - k / 2, k, k, SK.TextOn(T.Accent()), math.floor(k / 2))
				end
			end
			row.DoClick = function(s)
				Select(s)
				surface.PlaySound("ui/buttonclick.wav")
			end
			row.DoDoubleClick = function(s) Select(s) send:DoClick() end
			state.rows[#state.rows + 1] = row
			if keep ~= nil and tostring(keep) == tostring(c.data) then state.selected = row end
		end
		if not state.selected and #state.rows == 1 then state.selected = state.rows[1] end
		list:SetVisible(#state.rows > 0)
		empty:SetVisible(#state.rows == 0)
		UpdateSend()
	end

	send.DoClick = function()
		local row = state.selected
		if not IsValid(row) or not IsValid(state.combo) or not IsValid(state.send) then return end
		if LocalPlayer():GetCredits() < 1 then return end
		state.combo:ChooseOptionID(row.id)
		state.send:DoClick()
		state.note, state.note_until = "Sent 1 credit to " .. row.name, RealTime() + 4
		surface.PlaySound("ui/buttonclickrelease.wav")
		timer.Simple(0.3, function() if IsValid(pnl) then UpdateSend() end end)
	end

	pnl.Think = function(s)
		if (s.nextcheck or 0) > RealTime() then return end
		s.nextcheck = RealTime() + 1
		Rebuild()
		UpdateSend()
	end
	Rebuild()
	return pnl
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local function RoleTitle(role)
	local name = R.RoleName and R.RoleName(role) or L("equip_title", "Equipment")
	return name .. " Shop"
end

function Shop.Open(ply)
	local self = setmetatable({cards = {}, category = "all", query = ""}, ShopMeta)
	local role = ply:GetRole()

	local frame = vgui.Create("RMHFrame")
	self.frame = frame
	frame:SetTitle(RoleTitle(role))
	frame:SetSubtitle(L("equip_tooltip_main", "Buy equipment with your credits"))
	frame:SetSizable(true)
	frame:SetMinSize(640, 420)
	frame:SetRemember("shop", math.floor(ScrW() * 0.7), math.floor(ScrH() * 0.7))
	frame:SetHeaderRightWidth(190)
	frame.shop = self

	-- credits pill + reset button in the header
	local hr = frame.HeaderRight
	local reset = vgui.Create("RMHButton", hr)
	reset:SetStyle("ghost")
	reset:SetText("")
	reset:Dock(RIGHT)
	reset:SetTooltip("Reset shop size and position")
	reset:SetIcon("icon16/arrow_inout.png")
	reset.DoClick = function()
		frame:ResetGeometry(math.floor(ScrW() * 0.7), math.floor(ScrH() * 0.7))
	end
	reset.ApplyTheme = function(s) s:SetWide(S(30)) end
	reset:ApplyTheme()
	hr.Paint = function(s, w, h)
		local p = LocalPlayer()
		local cr = IsValid(p) and p:GetCredits() or 0
		local txt = cr .. " credit" .. (cr == 1 and "" or "s")
		surface.SetFont(SK.F(15, 800))
		local tw = surface.GetTextSize(txt) + S(24)
		local x = w - S(36) - tw
		local col = cr > 0 and T.Accent() or T.Bad
		SK.Box(x, 0, tw, h, SK.Alpha(col, 70), math.floor(h / 2))
		draw.SimpleText(txt, SK.F(15, 800), x + tw / 2, h / 2, T.Col("text"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local sheet = vgui.Create("RMHSheet", frame)
	sheet:Dock(FILL)
	self.sheet = sheet
	frame:InvalidateLayout(true)
	sheet:InvalidateLayout(true)

	local equip = vgui.Create("RMHShopEquip", sheet)
	equip:SetSize(sheet:GetWide(), math.max(10, sheet:GetTall() - S(40)))

	-- top bar
	local bar = vgui.Create("Panel", equip)
	bar:Dock(TOP)
	bar:DockMargin(0, 0, 0, S(8))

	local search = vgui.Create("RMHTextEntry", bar)
	search:Dock(LEFT)
	search:SetPlaceholder("Search items...  (Enter buys)")
	search:SetIcon("icon16/magnifier.png")
	search:SetKeyboardFrame(frame)
	search:SetUpdateOnType(true)
	search.OnValueChange = function(s, val)
		self.query = string.lower(string.Trim(val or ""))
		self:Refilter()
	end
	search.OnEnter = function()
		self:Buy()
		if IsValid(frame) then frame:SetKeyboardInputEnabled(false) end
	end
	search.OnKeyCode = function(s, code)
		if code == KEY_ESCAPE then
			s:KillFocus()
			frame:SetKeyboardInputEnabled(false)
		elseif code == KEY_DOWN then self:MoveSelection(0, 1)
		elseif code == KEY_UP then self:MoveSelection(0, -1)
		end
	end
	self.search = search

	local catbtns = {}
	for _, cat in ipairs(CATEGORIES) do
		local b = vgui.Create("RMHButton", bar)
		b:SetStyle("tab")
		b:SetText(cat.label)
		b:Dock(LEFT)
		b.DoClick = function()
			self.category = cat.id
			for _, o in ipairs(catbtns) do o:SetSelected(o == b) end
			self:Refilter()
		end
		b:SetSelected(cat.id == self.category)
		catbtns[#catbtns + 1] = b
	end

	local asc = vgui.Create("RMHButton", bar)
	asc:Dock(RIGHT)
	asc:SetText("")
	asc:SetTooltip("Toggle ascending / descending")
	asc.PaintOver = function(s, w, h)
		local c = T.Col("text")
		surface.SetDrawColor(c.r, c.g, c.b, 255)
		local up = cv_asc:GetBool()
		local cx, cy, sz = w / 2, h / 2, S(5)
		for i = 0, sz do
			local y = up and (cy - sz / 2 + i) or (cy + sz / 2 - i)
			surface.DrawLine(cx - i, y, cx + i + 1, y)
		end
	end
	asc.DoClick = function()
		RunConsoleCommand("ttt_equipment_ascending", cv_asc:GetBool() and "0" or "1")
		timer.Simple(0, function() if self.frame and IsValid(self.frame) then self:Refilter() end end)
	end

	local sort = vgui.Create("RMHCombo", bar)
	sort:Dock(RIGHT)
	sort:DockMargin(S(8), 0, S(6), 0)
	local cur = cv_sort:GetString()
	sort:AddChoice("Sort: Default", "default", cur == "default" or not SORTS[cur])
	sort:AddChoice("Sort: Name", "name", cur == "name")
	sort:AddChoice("Sort: Slot", "slot", cur == "slot")
	sort.OnChoose = function(s, idx, val, data)
		RunConsoleCommand("ttt_equipment_sorting", tostring(data))
		timer.Simple(0, function() if self.frame and IsValid(self.frame) then self:Refilter() end end)
	end
	-- keep the RMHCombo convar writer out of it: OnChoose does the write
	sort.convar = nil

	bar.ApplyTheme = function()
		bar:SetTall(S(34))
		search:SetWide(S(250))
		search:DockMargin(0, 0, S(8), 0)
		for _, b in ipairs(catbtns) do
			b:SizeToContentsX(S(26))
			b:DockMargin(0, 0, S(4), 0)
		end
		asc:SetWide(S(34))
		sort:SetWide(S(150))
	end
	bar.ApplyTheme()
	hook.Add("RMHTTT_ThemeChanged", bar, function(s) s.ApplyTheme() end)

	-- body
	local body = vgui.Create("Panel", equip)
	body:Dock(FILL)
	local info = self:BuildInfo(body)
	info:Dock(RIGHT)
	info:DockMargin(S(10), 0, 0, 0)
	local grid = self:BuildGrid(body)
	grid:Dock(FILL)
	body.PerformLayout = function(s, w, h)
		info:SetWide(math.Clamp(math.floor(w * 0.32), S(260), S(440)))
	end

	-- cards (each in its own pcall so one broken item can't stop the rest)
	local items = {}
	local ok, err = pcall(function() items = Shop.BuildItems(role) end)
	if not ok then ErrorNoHalt("[RMH Shop] building the item list failed: " .. tostring(err) .. "\n") end
	for _, item in ipairs(items) do
		local cok, cerr = pcall(function()
			local card = vgui.Create("RMHShopCard")
			grid:AddItem(card)
			card:Setup(self, item)
			self.cards[#self.cards + 1] = card
		end)
		if not cok then ErrorNoHalt("[RMH Shop] item " .. tostring(item.id) .. " could not be shown: " .. tostring(cerr) .. "\n") end
	end

	self:UpdateStates()
	self:Refilter()
	self.sig_cr = ply:GetCredits()
	self.sig_eq = ply.equipment_items or 0
	self.sig_nb = ply.bought and #ply.bought or 0
	self.sig_nw = #ply:GetWeapons()

	local L_tab = L("equip_tabtitle", "Order Equipment")
	sheet:AddSheet(L_tab, equip, "icon16/bomb.png", false, false, L("equip_tooltip_main", "Order equipment"))

	-- vanilla's extra tabs, same conditions as TraitorMenuPopup
	local function SafeTab(name, fn)
		local tok, terr = pcall(fn)
		if not tok then ErrorNoHalt("[RMH Shop] " .. name .. " tab failed: " .. tostring(terr) .. "\n") end
	end
	if EQUIP_RADAR and ply:HasEquipmentItem(EQUIP_RADAR) and RADAR and RADAR.CreateMenu then
		SafeTab("radar", function()
			local d = RADAR.CreateMenu(sheet, frame)
			sheet:AddSheet(L("radar_name", "Radar"), d, "icon16/magnifier.png", false, false, L("equip_tooltip_radar", "Radar control"))
		end)
	end
	if EQUIP_DISGUISE and ply:HasEquipmentItem(EQUIP_DISGUISE) and DISGUISE and DISGUISE.CreateMenu then
		SafeTab("disguise", function()
			local d = DISGUISE.CreateMenu(sheet)
			sheet:AddSheet(L("disg_name", "Disguise"), d, "icon16/user.png", false, false, L("equip_tooltip_disguise", "Disguise control"))
		end)
	end
	if (IsValid(ply.radio) or ply:HasWeapon("weapon_ttt_radio")) and TRADIO and TRADIO.CreateMenu then
		SafeTab("radio", function()
			local d = TRADIO.CreateMenu(sheet)
			sheet:AddSheet(L("radio_name", "Radio"), d, "icon16/transmit.png", false, false, L("equip_tooltip_radio", "Radio control"))
		end)
	end
	if ply:GetCredits() > 0 and CreateTransferMenu then
		SafeTab("transfer", function()
			local d = BuildTransfer(sheet)
			sheet:AddSheet(L("xfer_name", "Transfer"), d, "icon16/group_gear.png", false, false, L("equip_tooltip_xfer", "Transfer credits"))
		end)
	end

	RunTabsHook(sheet)

	-- open/close behaviour
	frame.OnThink = function(s)
		local p = LocalPlayer()
		-- close when the player dies, stops being an active special role, or the round ends
		if not IsValid(p) or not p:Alive() or (p.IsActiveSpecial and not p:IsActiveSpecial()) or (GetRoundState and GetRoundState() ~= ROUND_ACTIVE) then
			s:Close()
			return
		end
		if (self.nextcheck or 0) < RealTime() then
			self.nextcheck = RealTime() + 0.2
			self:CheckChanges()
		end
		-- Enter buys the selected card (the frame normally has no keyboard focus so binds keep working)
		local down = input.IsKeyDown(KEY_ENTER) or input.IsKeyDown(KEY_PAD_ENTER)
		if down and not s.enterdown and not chat_open and vgui.GetKeyboardFocus() == nil and not gui.IsGameUIVisible() then
			local tab = sheet:GetActiveTab()
			if IsValid(tab) and tab:GetPanel() == equip then self:Buy() end
		end
		s.enterdown = down
	end

	frame.OnGeometryChanged = function() if IsValid(grid) then grid:InvalidateLayout() end end
	frame.OnClose = function() self.closed = true end

	hook.Add("RMHTTT_ThemeChanged", frame, function() if IsValid(grid) then grid:InvalidateLayout() end end)

	frame:MakePopup()
	-- RMH: like vanilla, keep the keyboard for the game so the shop key closes the menu again; the search
	-- box grabs the keyboard only while it is being typed in
	frame:SetKeyboardInputEnabled(false)
	frame.enterdown = input.IsKeyDown(KEY_ENTER) or input.IsKeyDown(KEY_PAD_ENTER)

	return frame
end

cvars.AddChangeCallback("rmh_shop_card_scale", function()
	for _, p in ipairs(vgui.GetWorldPanel():GetChildren()) do
		if IsValid(p) and p.shop and IsValid(p.shop.grid) then p.shop.grid:InvalidateLayout() end
	end
end, "RMHShop")

TOT_RegisterShopSkin("rmh", function(ply)
	return Shop.Open(ply)
end)
