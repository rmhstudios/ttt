-- Town of Terror - Payday Spectator HUD Skin (CLIENT) - ported from oldttthudthing's ttthud.lua SpecHUDPaint/PunchPaint. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- font name bakes in the computed size, same scheme as payday/hud.lua - harmless duplicate since CreateFont no-ops on identical params
local font_name = nil
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	font_name = "FC_HUD_20_" .. font_slot
	surface.CreateFont(font_name, {font = "Aero Matics Display Regular", antialias = true, size = math.Round(20 * sy)})
	fonts_built_for_h = ScrH()
end

local col_text_white = Color(255, 255, 255, 200)
local col_back = Color(0, 0, 0, 200)

TOT_RegisterSpecHUDSkin("payday", function(client)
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

	-- ROUND STATE PILL, bottom-left
	local round_text = string.upper(L[roundstate_string[GAMEMODE.round_state]])
	surface.SetFont(font_name)
	local rw = surface.GetTextSize(round_text)
	draw.RoundedBox(2, 20 * SX, h - 44 * SY, rw + 16 * SX, 24 * SY, col_back)
	draw.SimpleText(round_text, font_name, 28 * SX, h - 32 * SY, col_text_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

	local tgt = client:GetObserverTarget()

	if IsValid(tgt) and tgt:IsPlayer() then
		draw.SimpleText(tgt:Nick(), font_name, w * 0.5, 20 * SY, col_text_white, TEXT_ALIGN_CENTER)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		-- PUNCH METER, shown instead of the target name while watching someone mid-punch
		local punch = client:GetNWFloat("specpunches", 0)
		local width, height = 200 * SX, 25 * SY
		local x = w * 0.5 - width * 0.5
		local y = 30 * SY

		draw.RoundedBox(2, x - 1 * SX, y - 1 * SY, width + 2 * SX, height + 2 * SY, col_back)
		if punch > 0 then
			draw.RoundedBox(2, x, y, width * math.Clamp(punch, 0, 1), height, Color(205, 155, 0, 255))
		end

		draw.SimpleText(L.punch_title or "PUNCH-O-METER", font_name, w * 0.5, y + height * 0.5, col_text_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		draw.SimpleText(string.upper(string.Interp(L.spec_help, {usekey = Key("+use", "USE")})), font_name, w * 0.5, 20 * SY, col_text_white, TEXT_ALIGN_CENTER)
	end
end)
