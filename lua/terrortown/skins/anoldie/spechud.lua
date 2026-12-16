-- Town of Terror - Anoldie Spectator HUD Skin (CLIENT) - ported from paydayhud's pd2v2.lua !alive branch. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font names bake in the computed size, same scheme as anoldie/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.F16 = "PD2_16" .. suffix
	font_names.F20 = "PD2_20" .. suffix

	surface.CreateFont(font_names.F16, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(23 * sy)})
	surface.CreateFont(font_names.F20, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(32.5 * sy)})

	fonts_built_for_h = ScrH()
end

local col_back = Color(0, 0, 0, 175)
local col_text_white = Color(255, 255, 255, 200)

TOT_RegisterSpecHUDSkin("anoldie", function(client)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = LANG.GetUnsafeLanguageTable()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local left_x, mid_y = 72 * SX, 24 * SY

	-- ROUND STATE PILL, bottom-left
	local round_text = string.upper(L[roundstate_string[GAMEMODE.round_state]])
	surface.SetFont(font_names.F16)
	local rw = surface.GetTextSize(round_text)

	surface.SetDrawColor(col_back)
	surface.DrawRect(left_x, h - 44 * SY, rw + 8 * SX, 20 * SY)
	draw.SimpleText(round_text, font_names.F16, left_x + 4 * SX, h - 34 * SY, col_text_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local tgt = client:GetObserverTarget()

	if IsValid(tgt) and tgt:IsPlayer() then
		-- SPECTATE TARGET NAME PILL, top-left
		surface.SetFont(font_names.F20)
		local tw = surface.GetTextSize(tgt:Name())
		local boxw = tw + 20 * SX

		surface.SetDrawColor(col_back)
		surface.DrawRect(left_x, mid_y, boxw, 41 * SY)
		draw.SimpleText(tgt:Name(), font_names.F20, left_x + boxw / 2, mid_y + 20 * SY, col_text_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		-- PUNCH METER: scissored fill bar with "PUNCH" text drawn twice (black on the filled side, white on the empty side)
		local punches = client:GetNWFloat("specpunches", 0)
		local boxw = 100 * SX
		local boxw2 = boxw * punches

		surface.SetDrawColor(col_back)
		surface.DrawRect(left_x, mid_y, boxw, 41 * SY)

		render.SetScissorRect(left_x, mid_y, left_x + boxw2, mid_y + 41 * SY, true)
		surface.SetDrawColor(col_text_white)
		surface.DrawRect(left_x, mid_y + 10 * SY, boxw, 21 * SY)
		draw.SimpleText("PUNCH", font_names.F20, left_x + boxw / 2, mid_y + 20 * SY, Color(0, 0, 0, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		render.SetScissorRect(left_x, mid_y, left_x + boxw2, mid_y + 41 * SY, false)

		render.SetScissorRect(left_x + boxw2, mid_y, left_x + boxw, mid_y + 41 * SY, true)
		draw.SimpleText("PUNCH", font_names.F20, left_x + boxw / 2, mid_y + 20 * SY, col_text_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		render.SetScissorRect(left_x + boxw2, mid_y, left_x + boxw, mid_y + 41 * SY, false)
	end
end)
