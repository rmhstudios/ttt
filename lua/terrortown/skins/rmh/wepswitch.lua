-- RMH TTT - "rmh" weapon switcher (TOT_RegisterWepSwitchSkin). Draws WSWITCH.WeaponCache exactly in the
-- order the switcher selects from, so "Slot Removal for Bought Weapons" (every bought weapon in slot 7 with
-- its own Kind) and number-key cycling through that slot show correctly: weapons sharing a slot are grouped
-- and numbered (7.1, 7.2, ...). Cached names/ammo strings, no per-frame allocations.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local names = setmetatable({}, {__mode = "k"})
local ammo = setmetatable({}, {__mode = "k"})
local labels = {}

local col_empty = Color(235, 70, 60)

local function NameOf(wep)
	local n = names[wep]
	if n then return n end
	local raw = (wep.GetPrintName and wep:GetPrintName()) or wep.PrintName or wep:GetClass()
	n = SK.Try(raw or "...")
	names[wep] = n
	return n
end
hook.Add("TTTLanguageChanged", "RMHWepSwitchNames", function() names = setmetatable({}, {__mode = "k"}) end)

local function AmmoOf(wep)
	local cl1, am1 = wep:Clip1(), wep:Ammo1()
	-- Clip1 is -1 for melee; Ammo1 is false right after a drop (vanilla rule)
	if cl1 == -1 or am1 == false then return nil end
	local c = ammo[wep]
	if not c then c = {} ammo[wep] = c end
	if c.cl ~= cl1 or c.am ~= am1 then
		c.cl, c.am = cl1, am1
		c.text = string.format("%i + %02i", cl1, am1 or 0)
		c.empty = cl1 == 0 and (am1 or 0) == 0
	end
	return c.text, c.empty
end

local function SlotLabel(slot, idx, count)
	local key = slot * 1000 + (count > 1 and idx or 0)
	local s = labels[key]
	if s then return s end
	s = count > 1 and (slot .. "." .. idx) or tostring(slot)
	labels[key] = s
	return s
end

local counts = {}

TOT_RegisterWepSwitchSkin("rmh", function(self, client)
	if not self.Show then return end
	local weps = self.WeaponCache
	local n = #weps
	if n == 0 then return end

	-- validate first; vanilla refreshes the cache when a weapon vanished
	for i = 1, n do
		if not IsValid(weps[i]) then
			self:UpdateWeaponCache()
			return
		end
	end

	for k in pairs(counts) do counts[k] = nil end
	for i = 1, n do
		local s = (tonumber(weps[i].Slot) or 0) + 1
		counts[s] = (counts[s] or 0) + 1
	end

	local m = S(16)
	local w, h, gap = S(310), S(32), S(5)
	local x = ScrW() - w - m
	local y = ScrH() - m - n * (h + gap) + gap
	if y < m then y = m end
	local r = T.Radius()
	local acc = T.Accent()
	local role = client.GetRole and client:GetRole()
	local rc = SK.RoleCol(role)

	local seen_slot, idx = -1, 0
	for i = 1, n do
		local wep = weps[i]
		local slot = (tonumber(wep.Slot) or 0) + 1
		if slot ~= seen_slot then seen_slot, idx = slot, 1 else idx = idx + 1 end
		local sel = self.Selected == i
		local ry = y + (i - 1) * (h + gap)

		if T.Blur() and sel and R.UI then R.UI.BlurRect(x, ry, w, h, 2, r) end
		SK.Box(x, ry, w, h, sel and T.Col("bg") or SK.A("bg", math.floor(T.Col("bg").a * 0.75)), r)
		if sel and T.Glass() then SK.ROutline(x, ry, w, h, T.Col("line"), r) end

		-- slot block
		local sb = h
		local bcol = sel and acc or SK.Alpha(rc, 150)
		SK.BoxEx(x, ry, sb + S(6), h, bcol, r, true, false, true, false)
		local label = SlotLabel(slot, idx, counts[slot])
		draw.SimpleText(label, SK.F(counts[slot] > 1 and 13 or 16, 800), x + (sb + S(6)) / 2, ry + h / 2, SK.TextOn(bcol), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- name
		local tc = sel and T.Col("text") or T.Col("dim")
		local text, empty = AmmoOf(wep)
		local name_w = w - sb - S(24) - (text and S(80) or 0)
		draw.SimpleText(SK.Fit(NameOf(wep), SK.F(16, sel and 700 or 500), name_w), SK.F(16, sel and 700 or 500), x + sb + S(16), ry + h / 2, tc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if text then
			draw.SimpleText(text, SK.F(15, 700), x + w - S(10), ry + h / 2, empty and col_empty or tc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		if sel then
			surface.SetDrawColor(acc.r, acc.g, acc.b, 255)
			surface.DrawRect(x + w - S(3), ry + S(4), S(3), h - S(8))
		end
	end
end)
