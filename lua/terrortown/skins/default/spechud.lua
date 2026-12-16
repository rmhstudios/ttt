-- Town of Terror - Default Spectator HUD Skin (CLIENT) - ported from vanilla cl_hud.lua's local SpecHUDPaint/PunchPaint, which aren't reachable from outside that file. Tuned at 2560x1440 - REF_W/REF_H + SX/SY scale everything to the client's actual resolution

if not CLIENT then return end

local REF_W, REF_H = 2560, 1440

local function GetLang() return LANG.GetUnsafeLanguageTable() end
local function interp(...) return string.Interp(...) end

local bg_main = Color(0, 0, 10, 200)
local bg_noround = Color(100, 100, 100, 200)
local ammo_colors = {background = Color(20, 20, 5, 222), fill = Color(205, 155, 0, 255)}

local Tex_Corner8 = surface.GetTextureID("gui/corner8")
local function RoundedMeter(bs, x, y, w, h, color)
	surface.SetDrawColor(color.r, color.g, color.b, color.a)
	surface.DrawRect(x + bs, y, w - bs * 2, h)
	surface.DrawRect(x, y + bs, bs, h - bs * 2)

	surface.SetTexture(Tex_Corner8)
	surface.DrawTexturedRectRotated(x + bs * 0.5, y + bs * 0.5, bs, bs, 0)
	surface.DrawTexturedRectRotated(x + bs * 0.5, y + h - bs * 0.5, bs, bs, 90)

	if w > 14 then
		surface.DrawRect(x + w - bs, y + bs, bs, h - bs * 2)
		surface.DrawTexturedRectRotated(x + w - bs * 0.5, y + bs * 0.5, bs, bs, 270)
		surface.DrawTexturedRectRotated(x + w - bs * 0.5, y + h - bs * 0.5, bs, bs, 180)
	else
		surface.DrawRect(x + math.max(w - bs, bs), y, bs * 0.5, h)
	end
end

local function PaintBar(x, y, w, h, colors, value)
	draw.RoundedBox(8, x - 1, y - 1, w + 2, h + 2, colors.background)
	local width = w * math.Clamp(value, 0, 1)
	if width > 0 then
		RoundedMeter(8, x, y, width, h, colors.fill)
	end
end

local function ShadowedText(text, font, x, y, color, xalign, yalign)
	draw.SimpleText(text, font, x + 2, y + 2, COLOR_BLACK, xalign, yalign)
	draw.SimpleText(text, font, x, y, color, xalign, yalign)
end

-- PUNCH METER: shown instead of the normal spectator bar while watching someone mid-punch
local function PunchPaint(client, SX, SY)
	local L = GetLang()
	local punch = client:GetNWFloat("specpunches", 0)

	local width, height = 200 * SX, 25 * SY
	local x = ScrW() * 0.5 - width * 0.5
	local y = 5 * SY + height

	PaintBar(x, y, width, height, ammo_colors, punch)

	draw.SimpleText(L.punch_title, "HealthAmmo", ScrW() * 0.5, y, bg_main, TEXT_ALIGN_CENTER)
	draw.SimpleText(L.punch_help, "TabLarge", ScrW() * 0.5, 10 * SY, COLOR_WHITE, TEXT_ALIGN_CENTER)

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

TOT_RegisterSpecHUDSkin("default", function(client)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = GetLang()
	local w, h = ScrW(), ScrH()
	local SX, SY = w / REF_W, h / REF_H -- x-values/widths use SX, y-values/heights use SY

	local margin = 10 * SX
	local x = margin
	local height = 32 * SY
	local width = 250 * SX
	local round_y = h - height - margin

	if w < 1000 then round_y = round_y - 15 * SY end

	local time_x = x + 170 * SX
	local time_y = round_y + 4 * SY

	-- BACKGROUND STRIPS (round state on the left, timer on the right)
	draw.RoundedBox(8, x, round_y, width, height, bg_main)
	draw.RoundedBox(8, x, round_y, time_x - x, height, bg_noround)

	local text = L[roundstate_string[GAMEMODE.round_state]]
	ShadowedText(text, "TraitorState", x + margin, round_y, COLOR_WHITE)

	text = util.SimpleTime(math.max(0, GetGlobalFloat("ttt_round_end", 0) - CurTime()), "%02i:%02i")
	ShadowedText(text, "TimeLeft", time_x + margin, time_y, COLOR_WHITE)

	-- SPECTATE TARGET NAME / PUNCH METER / HELP TEXT, depending on what's being observed
	local tgt = client:GetObserverTarget()
	if IsValid(tgt) and tgt:IsPlayer() then
		ShadowedText(tgt:Nick(), "TimeLeft", w * 0.5, margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		PunchPaint(client, SX, SY)
	else
		ShadowedText(interp(L.spec_help, {usekey = Key("+use", "USE")}), "TabLarge", w * 0.5, margin, COLOR_WHITE, TEXT_ALIGN_CENTER)
	end
end)
