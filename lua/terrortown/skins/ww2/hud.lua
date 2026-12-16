-- Town of Terror - WW2 HUD Skin (CLIENT) - ported from ww2hud's cl_ww2hud.lua, stamina bar dropped (no underlying mechanic), role text uses role_data.color instead of hardcoded strings. Already resolution-independent by construction - every position is x/y * a fraction of ScrW()/ScrH() directly (not a fixed pixel tuned at one resolution), and font sizes use GMod's own ScreenScale() helper, so no REF_W/REF_H scaling needed here

if not CLIENT then return end

surface.CreateFont("WW2_FontSmall", {font = "JMH Typewriter", size = ScreenScale(9), weight = 500, antialias = true, extended = true, shadow = true})
surface.CreateFont("WW2_FontBig", {font = "JMH Typewriter", size = ScreenScale(11), weight = 500, antialias = true, extended = true, shadow = true})

local grunge_mat = Material("vgui/tot/skins/ww2/ww2_grunge.png")
local health_icon_mat = Material("vgui/tot/skins/ww2/ww2_health.png")
local gradient_mat = Material("gui/gradient")

local smooth = 0
local bar_lerp = 0
local velocity = 20

local function GetClip(wep)
	return IsValid(wep) and (wep:Clip1() or 0) or 0
end

local function GetAmmoType(wep)
	if IsValid(wep) and wep:GetPrimaryAmmoType() then
		return wep:GetPrimaryAmmoType()
	end
	return -1
end

TOT_RegisterHUDSkin("ww2", function(client, role_data)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = LANG.GetUnsafeLanguageTable()

	local x = ScrW()
	local y = ScrH()

	local health = math.Clamp(client:Health() or 0, 0, client:GetMaxHealth())

	bar_lerp = Lerp(FrameTime() * velocity, bar_lerp, health)
	smooth = math.Approach(smooth, health, 50 * FrameTime())

	local red = (1 - smooth / 150) ^ (1 / 2) * 255
	local grn = (smooth / 150) ^ (1 / 2) * 255
	local blu = (smooth / 150) ^ 3 * 255
	local col = Color(red, grn, blu)

	local draw_health = math.Clamp(math.min(bar_lerp / client:GetMaxHealth(), 1), 0, client:GetMaxHealth())

	surface.SetDrawColor(0, 0, 0, 220)
	surface.DrawRect(x * 0.05, y * 0.92, x * 0.23, y * 0.025)

	surface.SetDrawColor(col)
	surface.DrawRect(x * 0.05, y * 0.92, x * 0.23 * draw_health, y * 0.025)

	surface.SetDrawColor(0, 0, 0, 220)
	surface.DrawOutlinedRect(x * 0.05, y * 0.92, x * 0.23, y * 0.025)

	-- OVERHEAL: bar's already full at 100%, so a pulsing gold outline around it shows the extra
	if (client:Health() or 0) > client:GetMaxHealth() then
		surface.SetDrawColor(255, 215, 0, 150 + 105 * math.sin(CurTime() * 6))
		surface.DrawOutlinedRect(x * 0.05 - 2, y * 0.92 - 2, x * 0.23 + 4, y * 0.025 + 4, 2)
	end

	surface.SetMaterial(gradient_mat)
	surface.DrawTexturedRect(0, y * 0.872, x * 0.3, y * 0.129)

	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(grunge_mat)
	surface.DrawTexturedRect(x * 0.05, y * 0.92, x * 0.23, y * 0.025)

	surface.SetDrawColor(242, 232, 201, 255)
	surface.SetMaterial(health_icon_mat)
	surface.DrawTexturedRect(x * 0.01, y * 0.895, x * 0.035, y * 0.06)

	local wep = client:GetActiveWeapon()
	local TryTranslation = LANG.TryTranslation

	draw.DrawText(client:Health() .. " HP", "WW2_FontSmall", x * 0.23, y * 0.92, Color(242, 232, 201, 255), TEXT_ALIGN_LEFT)

	if GetAmmoType(wep) ~= -1 then
		draw.DrawText(tostring(GetClip(wep)) .. " | " .. tostring(client:GetAmmoCount(GetAmmoType(wep))), "WW2_FontSmall", x * 0.23, y * 0.95, Color(242, 232, 201, 255), TEXT_ALIGN_LEFT)
	end

	if IsValid(wep) then
		local printname = TryTranslation(wep:GetPrintName() or wep.PrintName or "...")
		draw.DrawText(printname, "WW2_FontSmall", x * 0.05, y * 0.95, Color(242, 232, 201, 255), TEXT_ALIGN_LEFT)
	end

	local round_state = GAMEMODE.round_state
	local text = L[roundstate_string[round_state]]
	draw.DrawText(text, "WW2_FontBig", x * 0.05, y * 0.89, Color(242, 232, 201, 255), TEXT_ALIGN_LEFT)

	local timeround = util.SimpleTime(math.max(0, GetGlobalFloat("ttt_round_end", 0) - CurTime()), "%02i:%02i")
	draw.DrawText(timeround, "WW2_FontBig", x * 0.14, y * 0.893, Color(242, 232, 201, 255), TEXT_ALIGN_LEFT)

	if round_state == ROUND_ACTIVE then
		draw.DrawText(role_data.name, "WW2_FontBig", x * 0.05, y * 0.87, role_data.color, TEXT_ALIGN_LEFT)
	end

	local is_haste = (HasteMode and HasteMode()) and round_state == ROUND_ACTIVE
	if is_haste then
		draw.DrawText(L.hastemode or "HASTE MODE", "WW2_FontSmall", x * 0.05, y * 0.97, Color(255, 255, 255, 255), TEXT_ALIGN_LEFT)
	end
end)
