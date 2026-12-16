-- Town of Terror - Octagonal Spectator HUD Skin (CLIENT) - ported from TTT_Octagonal_HUD's local SpecHUDPaint/PunchPaint. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

-- same font scheme as hud.lua, kept independent since these files can't share locals - harmless since CreateFont no-ops on identical params
local font_names = {}
local fonts_built_for_h = nil
local font_slot = 0 -- alternates 0/1 so re-tuning at a new resolution never accumulates more than 2 font objects per name

local function BuildFonts()
	local sy = ScrH() / REF_H
	font_slot = 1 - font_slot
	local suffix = "_" .. font_slot

	font_names.TraitorState = "TOT_Octa_TraitorState" .. suffix
	font_names.TimeLeft = "TOT_Octa_TimeLeft" .. suffix
	font_names.HealthAmmo = "TOT_Octa_HealthAmmo" .. suffix

	surface.CreateFont(font_names.TraitorState, {font = "Octin Sports RG", size = math.Round(30 * sy), weight = 1000})
	surface.CreateFont(font_names.TimeLeft, {font = "Octin Sports RG", size = math.Round(28 * sy), weight = 800})
	surface.CreateFont(font_names.HealthAmmo, {font = "Octin Sports RG", size = math.Round(28 * sy), weight = 750})

	fonts_built_for_h = ScrH()
end

local function GetLang() return LANG.GetUnsafeLanguageTable() end
local function interp(...) return string.Interp(...) end

local bg_main = Color(40, 49, 58, 255)
local bg_noround = Color(100, 100, 100, 200)
local ammo_colors = {background = Color(40, 49, 58, 255), fill = Color(205, 155, 0, 255)}

local function RoundedMeter(bs, x, y, w, h, color)
	surface.SetDrawColor(color)
	surface.DrawRect(x + bs, y, w - bs * 2, h)
	surface.DrawRect(x, y + bs, bs, h - bs * 2)
end

local function PaintBar(x, y, w, h, colors, value)
	draw.RoundedBox(0, x - 1, y - 1, w + 2, h + 2, colors.background)
	local width = w * math.Clamp(value, 0, 1)
	if width > 0 then
		RoundedMeter(0, x, y, width, h, colors.fill)
	end
end

-- PUNCH METER: shown instead of the normal spectator bar while watching someone mid-punch
local function PunchPaint(client, SX, SY)
	local L = GetLang()
	local punch = client:GetNWFloat("specpunches", 0)

	local w, h = 200 * SX, 25 * SY
	local x = ScrW() * 0.5 - w * 0.5
	local y = 15 * SY + h

	PaintBar(x, y, w, h, ammo_colors, punch)

	draw.SimpleText(L.punch_title, font_names.HealthAmmo, ScrW() * 0.5, y, Color(250, 250, 250, 255), TEXT_ALIGN_CENTER)
	draw.SimpleText(L.punch_help, "TabLarge", ScrW() * 0.5, 30 * SY, COLOR_WHITE, TEXT_ALIGN_CENTER)

	local bonus = client:GetNWInt("bonuspunches", 0)
	if bonus ~= 0 then
		local text
		if bonus < 0 then
			text = interp(L.punch_bonus, {num = bonus})
		else
			text = interp(L.punch_malus, {num = bonus})
		end
		draw.SimpleText(text, "TabLarge", ScrW() * 0.5, y * 2, COLOR_WHITE, TEXT_ALIGN_CENTER)
	end
end

TOT_RegisterSpecHUDSkin("octagonal", function(client)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = GetLang()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	if fonts_built_for_h ~= h then BuildFonts() end

	local margin = 30 * SX
	local width = 330 * SX
	local bgheight = 40 * SY

	local x = margin
	local round_y = h - margin - bgheight - 10 * SY
	local time_y = round_y + 4 * SY

	draw.RoundedBox(0, x, round_y, width * 0.5, bgheight, bg_main)
	draw.RoundedBox(0, x, round_y - bgheight, width / 1.2, bgheight, bg_noround)

	local text = L[roundstate_string[GAMEMODE.round_state]]
	draw.SimpleText(text, font_names.TraitorState, x + 10 * SX, round_y - bgheight + 5 * SY, COLOR_WHITE)

	text = util.SimpleTime(math.max(0, GetGlobalFloat("ttt_round_end", 0) - CurTime()), "%02i:%02i")
	draw.SimpleText(text, font_names.TimeLeft, x + width / 8, time_y, COLOR_WHITE)

	local tgt = client:GetObserverTarget()

	if IsValid(tgt) and tgt:IsPlayer() then
		draw.SimpleText(tgt:Nick(), font_names.TimeLeft, w * 0.5, margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		PunchPaint(client, SX, SY)
	else
		draw.SimpleText(interp(L.spec_help, {usekey = Key("+use", "USE")}), "TabLarge", w * 0.5, margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
	end
end)
