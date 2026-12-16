-- Town of Terror - Borderlands HUD Skin (CLIENT) - 1:1 port of bl_hud_cond/bl_hud_ammo's exact positions, atlas offsets and cam.PushModelMatrix rotation trick from the verified-working source, changed only where TTT actually requires it: ammo generalized off Clip1/ClipSize instead of the source's hardcoded HL2 weapon-classname table, compass strip + NPC/weapon/vehicle blips dropped (that's a minimap/radar system, never a skin's job here), kill/death sliders and crouch icon dropped (no TTT equivalent), IrisUPC substituted with Arial Black since that font wasn't bundled. Everything below was tuned at 2560x1440 - REF_W/REF_H and the SX/SY scale factors convert every position/size to whatever resolution the client is actually running. Most positions here already use w/34-style divisors inherited from the original source, which are already resolution-safe by construction (they scale automatically with live ScrW()/ScrH()) - only the small flat pixel nudges added on top of those need explicit SX/SY

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size since GMod won't resize an existing font - forces a real new object per resolution
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.Big = "BL_Big" .. suffix
	font_names.Small = "BL_Small" .. suffix
	font_names.Role = "BL_Role" .. suffix
	font_names.Timer = "BL_Timer" .. suffix
	font_names.Weapon = "BL_Weapon" .. suffix

	surface.CreateFont(font_names.Big, {font = "Arial Black", size = math.Round(35 * sy), antialias = true})
	surface.CreateFont(font_names.Small, {font = "Arial Black", size = math.Round(20 * sy), antialias = true})
	surface.CreateFont(font_names.Role, {font = "Arial Black", size = math.Round(26 * sy), antialias = true})
	surface.CreateFont(font_names.Timer, {font = "Arial Black", size = math.Round(35 * sy), antialias = true})
	surface.CreateFont(font_names.Weapon, {font = "Arial Black", size = math.Round(45 * sy), antialias = true})

	fonts_built_for_h = ScrH()
end

local mat_bars = Material("vgui/tot/skins/borderlands/hud_bars.vmt")
local mat_bars_bg = Material("vgui/tot/skins/borderlands/hud_bars_bg.vmt")
local mat_bars_bg2 = Material("vgui/tot/skins/borderlands/hud_bars_bg2.vmt")
local mat_icons = Material("vgui/tot/skins/borderlands/hud_icons.vmt")
local mat_alert = Material("vgui/tot/skins/borderlands/icon_alert.vmt")

local function DrawPartialRotated(mat, x, y, w, h, partx, party, partw, parth, texw, texh, rot)
	local matrix = Matrix()
	matrix:Rotate(Angle(0, -rot, 0))
	cam.PushModelMatrix(matrix)

	surface.SetMaterial(mat)
	local u0, v0 = partx / texw, party / texh
	local u1, v1 = u0 + partw / texw, v0 + parth / texh

	surface.DrawPoly({
		{x = x, y = y, u = u0, v = v0},
		{x = x + w, y = y, u = u1, v = v0},
		{x = x + w, y = y + h, u = u1, v = v1},
		{x = x, y = y + h, u = u0, v = v1}
	})

	cam.PopModelMatrix()
end

local function DrawTextRotated(text, font, x, y, color, rot, xalign)
	local matrix = Matrix()
	matrix:Rotate(Angle(0, rot, 0))
	cam.PushModelMatrix(matrix)
	draw.SimpleTextOutlined(text, font, x, y, color, xalign or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 2, COLOR_BLACK)
	cam.PopModelMatrix()
end

-- same transform DrawPartialRotated(..., rot) ends up applying, for plain shape draws that need to line up with it
local function PushPartialRotation(rot)
	local matrix = Matrix()
	matrix:Rotate(Angle(0, -rot, 0))
	cam.PushModelMatrix(matrix)
end

TOT_RegisterHUDSkin("borderlands", function(client, role_data)
	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local PlyH = client:Health()
	local PlyA = client:Armor()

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

	-- ARMOR/SHIELD BAR: background only draws in the unfilled remainder (scissored) so the fill can be genuinely translucent
	local armor_bar_x, armor_bar_y, armor_bar_w, armor_bar_h = w / 34, h / 1.2, w / 6.848, h / 33
	local armor_frac = math.Clamp(PlyA / 100, 0, 1)
	local armor_fill_end = armor_bar_x + armor_bar_w * armor_frac

	render.SetScissorRect(armor_fill_end, armor_bar_y - 10 * SY, armor_bar_x + armor_bar_w + 10 * SX, armor_bar_y + armor_bar_h + 10 * SY, true)
	surface.SetDrawColor(role_data.color, 150)
	DrawPartialRotated(mat_bars_bg, armor_bar_x, armor_bar_y, armor_bar_w, armor_bar_h, 512, 0, 512, 64, 512, 128, 4)
	render.SetScissorRect(0, 0, 0, 0, false)

	surface.SetDrawColor(ColorAlpha(role_data.color, 255))
	DrawPartialRotated(mat_bars, armor_bar_x, armor_bar_y, armor_bar_w, armor_bar_h, -math.Clamp(PlyA * 5.12, 0, 512) - 512, 0, 512, 64, 1024, 128, 4)

	-- HEALTH BAR (red fill over a faint white backing)
	surface.SetDrawColor(255, 255, 255, 90)
	DrawPartialRotated(mat_bars_bg, w / 34, h / 1.154, w / 4.64, h / 25.7, 512, 0, 512, 64, 512, 128, 4)

	surface.SetDrawColor(220, 20, 20, 255)
	DrawPartialRotated(mat_bars, w / 34, h / 1.154, w / 4.64, h / 25.7, -math.Clamp(PlyH * 5.12, 0, 512) - 512, 0, 512, 64, 1024, 128, 4)

	-- OVERHEAL: bar's already maxed out visually, so a pulsing gold outline is the only way to show it
	if PlyH > client:GetMaxHealth() then
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.DrawOutlinedRect(w / 34 - 2 * SX, h / 1.154 - 2 * SY, w / 4.64 + 4 * SX, h / 25.7 + 4 * SY, 2)
	end

	-- HEALTH/ARMOR ICONS (small glyphs to the left of the health and armor bars)
	surface.SetDrawColor(225, 255, 255, 255)
	DrawPartialRotated(mat_icons, w / 126, h / 1.2, w / 48, h / 30, 384, 0, 64, 64, 512, 256, 4)

	surface.SetDrawColor(225, 255, 255, 255)
	DrawPartialRotated(mat_icons, w / 126, h / 1.152, w / 48, h / 30, 320, 64, 64, 64, 512, 256, 4)

	-- LOW HEALTH ALERT ICON, only shown at 20 HP or below
	if PlyH <= 20 then
		surface.SetDrawColor(220, 20, 20, 255)
		surface.SetMaterial(mat_alert)
		surface.DrawTexturedRectRotated(w / 7.897, h / 1.274, w / 25.6, h / 16, 4.5)
	end

	local health_y = h / 1.154 + (h / 25.7) / 2
	local armor_y = h / 1.2 + (h / 33) / 2

	-- HP NUMBER, ARMOR NUMBER, ROLE NAME - all rotated to match the slanted bars
	DrawTextRotated(tostring(math.ceil(PlyH)), font_names.Big, w / 34 + 10 * SX, health_y, Color(190, 195, 190, 255), -4)
	DrawTextRotated(tostring(math.ceil(PlyA)), font_names.Big, w / 34 + 10 * SX, armor_y, Color(190, 195, 190, 255), -4)
	DrawTextRotated(role_text, font_names.Role, w / 34 + 68 * SX, armor_y, role_data.color, -4)

	-- AMMO BAR (bottom-right)
	local ammo_x, ammo_y, ammo_w, ammo_h = w / 1.333, h / 1.314, w / 4.64, h / 25.7
	local ammo_center_y = ammo_y + ammo_h / 2

	local wep = client:GetActiveWeapon()
	if IsValid(wep) then
		-- WEAPON NAME, above the ammo bar
		DrawTextRotated(string.upper(LANG.TryTranslation(wep:GetPrintName() or "")), font_names.Weapon, ammo_x + ammo_w - 10 * SX, ammo_y - 30 * SY, COLOR_WHITE, 4, TEXT_ALIGN_RIGHT)

		local clip_max = wep.Primary and wep.Primary.ClipSize or 0
		local clip = wep:Clip1()

		if clip_max > 0 and clip >= 0 then
			local reserve = client:GetAmmoCount(wep:GetPrimaryAmmoType())

			surface.SetDrawColor(255, 255, 255, 90)
			DrawPartialRotated(mat_bars_bg, ammo_x, ammo_y, ammo_w, ammo_h, 512, 64, 512, 64, 512, 128, -4)

			surface.SetDrawColor(225, 255, 255, 255)
			DrawPartialRotated(mat_bars, ammo_x, ammo_y, ammo_w, ammo_h, math.Clamp(clip * (512 / clip_max), 0, 512), 64, 512, 64, 1024, 128, -4)

			-- CLIP/RESERVE TEXT
			local ammo_text = clip .. "/" .. reserve
			DrawTextRotated(ammo_text, font_names.Big, ammo_x + ammo_w - 10 * SX, ammo_center_y, Color(190, 195, 190, 255), 4, TEXT_ALIGN_RIGHT)

			-- bullet icon: hud_icons.vtf row 3, slot 1 (64px grid)
			surface.SetDrawColor(225, 255, 255, 255)
			DrawPartialRotated(mat_icons, ammo_x + ammo_w, ammo_center_y - 22 * SY, w / 48, h / 30, 0, 128, 64, 64, 512, 256, -4)
		end
	end

	-- ROUND TIMER (top-left)
	local endtime = GetGlobalFloat("ttt_round_end", 0) - CurTime()
	local time_text = util.SimpleTime(math.max(0, endtime), "%02i:%02i")
	DrawTextRotated(time_text, font_names.Timer, w / 126, h / 1.2 - 30 * SY, COLOR_WHITE, -4)
end)
