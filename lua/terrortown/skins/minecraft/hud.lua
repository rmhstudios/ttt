-- Town of Terror - Minecraft HUD Skin (CLIENT) - ported from the minecraft hud addon's sandbox mchud_cl_init.lua, item icons swapped for text since TTT SWEPs have no spawnicons, xp bar always full and role-colored instead of tracking ammo. Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- overheal heart textures, cycled per 100 overheal - real recolored art, since tinting heartfull.png (near-pure red) just multiplies back out to red
local OVERHEAL_HEART_FULL = {
	Material("vgui/tot/skins/minecraft/heartfull_gold.png"),
	Material("vgui/tot/skins/minecraft/heartfull_diamond.png"),
	Material("vgui/tot/skins/minecraft/heartfull_emerald.png"),
	Material("vgui/tot/skins/minecraft/heartfull_amethyst.png"),
	Material("vgui/tot/skins/minecraft/heartfull_lapis.png")
}
local OVERHEAL_HEART_HALF = {
	Material("vgui/tot/skins/minecraft/hearthalf_gold.png"),
	Material("vgui/tot/skins/minecraft/hearthalf_diamond.png"),
	Material("vgui/tot/skins/minecraft/hearthalf_emerald.png"),
	Material("vgui/tot/skins/minecraft/hearthalf_amethyst.png"),
	Material("vgui/tot/skins/minecraft/hearthalf_lapis.png")
}

-- font name bakes in the computed size since GMod won't resize an existing font - forces a real new object per resolution
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.Small = "MCHUD_10" .. suffix
	font_names.Big = "MCHUD_18" .. suffix

	surface.CreateFont(font_names.Small, {font = "Minecraftia", size = math.Round(13 * sy), weight = 500, antialias = false})
	surface.CreateFont(font_names.Big, {font = "Minecraftia", size = math.Round(24 * sy), weight = 500, antialias = false})

	fonts_built_for_h = ScrH()
end

local mat_heart_full = Material("vgui/tot/skins/minecraft/heartfull.png")
local mat_heart_half = Material("vgui/tot/skins/minecraft/hearthalf.png")
local mat_heart_empty = Material("vgui/tot/skins/minecraft/heartempty.png")
local mat_armor_full = Material("vgui/tot/skins/minecraft/armorfull.png")
local mat_armor_half = Material("vgui/tot/skins/minecraft/armorhalf.png")
local mat_armor_empty = Material("vgui/tot/skins/minecraft/armorempty.png")
local mat_square = Material("vgui/tot/skins/minecraft/square.png")
local mat_selection = Material("vgui/tot/skins/minecraft/selection.png")
local mat_outline = Material("vgui/tot/skins/minecraft/outline.png")
local mat_xpbar = Material("vgui/tot/skins/minecraft/xpbarbw.png")
local mat_xpbarfill = Material("vgui/tot/skins/minecraft/xpbarfillbw.png")

local icon_mat_cache = {}
local function GetWeaponIcon(wep)
	local path = wep.Icon
	if not path or path == "" then return nil end

	local mat = icon_mat_cache[path]
	if mat == nil then
		mat = Material(path)
		icon_mat_cache[path] = mat
	end

	if not mat or mat:IsError() then return nil end
	return mat
end

-- draws a row of 10 pip icons, with an optional single pip nudged down for the low-health shake effect
local function DrawPips(mat_full, mat_half, mat_empty, x, y, w, h, pitch, value, max, shake_index, shake_offset)
	for i = 0, 9 do
		local py = y
		if i == shake_index then py = py + shake_offset end
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(mat_empty)
		surface.DrawTexturedRect(x + pitch * i, py, w, h)
	end

	local dec = (value / max) * 10

	if dec % 1 >= 0.5 then
		local i = math.floor(dec)
		local py = y
		if i == shake_index then py = py + shake_offset end
		surface.SetMaterial(mat_half)
		surface.DrawTexturedRect(x + pitch * i, py, w, h)
	end

	if math.floor(dec) > 0 then
		surface.SetMaterial(mat_full)
		for i = 0, math.Clamp(math.floor(dec) - 1, 0, 9) do
			local py = y
			if i == shake_index then py = py + shake_offset end
			surface.DrawTexturedRect(x + pitch * i, py, w, h)
		end
	end
end

TOT_RegisterHUDSkin("minecraft", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	-- HOTBAR: the row of 9 item slots along the bottom-center of the screen
	local slot_size_x, slot_size_y = 60 * SX, 60 * SY
	local slot_pitch = 63 * SX
	local num_slots = 9
	local hotbar_w = num_slots * slot_pitch - 3 * SX
	local hotbar_x = w / 2 - hotbar_w / 2
	local hotbar_y = h - 72 * SY

	-- heart/armor pip rows sit stacked directly above the hotbar
	local heart_size_x, heart_size_y = 27 * SX, 27 * SY
	local heart_pitch = 22 * SX
	local hearts_y = hotbar_y - 56 * SY
	local armor_y = hearts_y - 27 * SY
	local xpbar_y = hotbar_y - 27 * SY
	local xpbar_h = 19 * SY

	local max_hp = client:GetMaxHealth()
	local health = math.max(0, client:Health())

	local shake_index, shake_offset = -1, 0
	if client:Alive() and health <= max_hp * 0.2 then
		shake_index = math.random(0, 9)
		shake_offset = math.cos(CurTime() * 25) * math.random(2, 2.5) * SY
	end

	-- HOTBAR OUTLINE (the frame around the whole slot row)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(mat_outline)
	surface.DrawTexturedRect(hotbar_x - 5 * SX, hotbar_y - 5 * SY, hotbar_w + 10 * SX, slot_size_y + 10 * SY)

	-- ARMOR PIPS (top row) and HEALTH PIPS (bottom row, shakes when critically low)
	local armor = client:Armor()
	DrawPips(mat_armor_full, mat_armor_half, mat_armor_empty, hotbar_x, armor_y, heart_size_x, heart_size_y, heart_pitch, armor, 100, -1, 0)
	DrawPips(mat_heart_full, mat_heart_half, mat_heart_empty, hotbar_x, hearts_y, heart_size_x, heart_size_y, heart_pitch, health, max_hp, shake_index, shake_offset)

	-- OVERHEAL: redraws the same 10 slots on top, each heart = flat 10 HP, wrapping past 100 upgrades slots to the next tier color (e.g. 130 overheal = 3 diamond + 7 gold)
	local overheal = health - max_hp
	if overheal > 0 then
		local total_units = overheal / 10 -- each heart slot = 10 HP, same scale the base row uses at a 100 max
		local full_laps = math.floor(total_units / 10)
		local remainder = total_units - full_laps * 10
		local current_tier = math.min(full_laps, #OVERHEAL_HEART_FULL - 1)
		local base_tier = math.min(full_laps - 1, #OVERHEAL_HEART_FULL - 1)

		surface.SetDrawColor(255, 255, 255, 255)

		-- slots already fully covered by the previous complete lap, not yet re-touched by the current one
		if base_tier >= 0 then
			surface.SetMaterial(OVERHEAL_HEART_FULL[base_tier + 1])
			for i = 0, 9 do
				local py = hearts_y
				if i == shake_index then py = py + shake_offset end
				surface.DrawTexturedRect(hotbar_x + heart_pitch * i, py, heart_size_x, heart_size_y)
			end
		end

		-- current (possibly partial) lap, drawn on top starting from slot 0 again
		surface.SetMaterial(OVERHEAL_HEART_FULL[current_tier + 1])
		if math.floor(remainder) > 0 then
			for i = 0, math.Clamp(math.floor(remainder) - 1, 0, 9) do
				local py = hearts_y
				if i == shake_index then py = py + shake_offset end
				surface.DrawTexturedRect(hotbar_x + heart_pitch * i, py, heart_size_x, heart_size_y)
			end
		end

		if remainder % 1 >= 0.5 and math.floor(remainder) <= 9 then
			local i = math.floor(remainder)
			local py = hearts_y
			if i == shake_index then py = py + shake_offset end
			surface.SetMaterial(OVERHEAL_HEART_HALF[current_tier + 1])
			surface.DrawTexturedRect(hotbar_x + heart_pitch * i, py, heart_size_x, heart_size_y)
		end

		surface.SetDrawColor(255, 255, 255, 255)
	end

	-- XP BAR: always drawn full and tinted with the player's role color (no ammo/xp equivalent in TTT)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(mat_xpbar)
	surface.DrawTexturedRect(hotbar_x, xpbar_y, hotbar_w, xpbar_h)

	surface.SetDrawColor(role_data.color)
	surface.SetMaterial(mat_xpbarfill)
	surface.DrawTexturedRect(hotbar_x + 3 * SX, xpbar_y + 3 * SY, hotbar_w - 6 * SX, xpbar_h - 6 * SY)

	local round_state = GAMEMODE.round_state
	local role_text
	if round_state == ROUND_ACTIVE then
		role_text = string.upper(role_data.name)
	else
		local roundstate_string = {
			[ROUND_WAIT] = "round_wait",
			[ROUND_PREP] = "round_prep",
			[ROUND_ACTIVE] = "round_active",
			[ROUND_POST] = "round_post"
		}
		role_text = string.upper(L[roundstate_string[round_state]])
	end

	-- ROLE NAME, drop-shadowed, sits to the right of the heart row
	local role_x = hotbar_x + hotbar_w
	local role_y = hearts_y + heart_size_y / 2
	draw.SimpleText(role_text, font_names.Big, role_x + 2 * SX, role_y + 2 * SY, COLOR_BLACK, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(role_text, font_names.Big, role_x, role_y, role_data.color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- ROUND TIMER, directly above the role name
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	local timer_y = role_y - 26 * SY
	draw.SimpleText(time_text, font_names.Big, role_x + 2 * SX, timer_y + 2 * SY, COLOR_BLACK, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(time_text, font_names.Big, role_x, timer_y, COLOR_WHITE, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local active = client:GetActiveWeapon()
	if WSWITCH and WSWITCH.Show and WSWITCH.WeaponCache and WSWITCH.Selected then
		local switch_wep = WSWITCH.WeaponCache[WSWITCH.Selected]
		if IsValid(switch_wep) then active = switch_wep end
	end

	local weps_by_slot = {}
	for _, wep in ipairs(client:GetWeapons()) do
		local slot = math.Clamp(wep:GetSlot() or 0, 0, num_slots - 1)
		weps_by_slot[slot] = weps_by_slot[slot] or wep
	end

	-- HOTBAR SLOTS: one box per inventory slot - weapon icon (or name if no spawnicon), ammo fill bar, selection highlight
	for i = 0, num_slots - 1 do
		local sx = hotbar_x + i * slot_pitch

		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(mat_square)
		surface.DrawTexturedRect(sx, hotbar_y, slot_size_x, slot_size_y)

		local wep = weps_by_slot[i]
		if IsValid(wep) then
			local icon = GetWeaponIcon(wep)
			if icon then
				surface.SetDrawColor(255, 255, 255, 255)
				surface.SetMaterial(icon)
				surface.DrawTexturedRect(sx + 6 * SX, hotbar_y + 6 * SY, slot_size_x - 12 * SX, slot_size_y - 12 * SY)
			else
				local name = LANG.TryTranslation(wep:GetPrintName() or wep.PrintName or "")
				draw.SimpleText(string.upper(name), font_names.Small, sx + slot_size_x / 2, hotbar_y + slot_size_y / 2, COLOR_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			-- CLIP FILL BAR: thin strip along the bottom of the slot, green->red by remaining ammo fraction
			if wep.Primary and wep:Clip1() and wep:Clip1() >= 0 and (wep.Primary.ClipSize or 0) > 0 then
				local frac = math.Clamp(wep:Clip1() / wep.Primary.ClipSize, 0, 1)
				surface.SetDrawColor(0, 0, 0, 200)
				surface.DrawRect(sx + 6 * SX, hotbar_y + slot_size_y - 11 * SY, slot_size_x - 12 * SX, 5 * SY)
				surface.SetDrawColor(HSVToColor(120 * frac, 1, 1))
				surface.DrawRect(sx + 6 * SX, hotbar_y + slot_size_y - 11 * SY, (slot_size_x - 12 * SX) * frac, 5 * SY)
			end

			-- SELECTION HIGHLIGHT: drawn around whichever slot holds the currently-held/switching-to weapon
			if wep == active then
				surface.SetDrawColor(255, 255, 255, 255)
				surface.SetMaterial(mat_selection)
				surface.DrawTexturedRect(sx - 3 * SX, hotbar_y - 3 * SY, slot_size_x + 6 * SX, slot_size_y + 6 * SY)
			end
		end
	end
end)
