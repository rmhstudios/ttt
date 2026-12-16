-- Town of Terror - WW2 Spectator HUD Skin (CLIENT) - matches ww2 hud.lua's typewriter/grunge styling, source addon had no dedicated spectator variant to port. Already resolution-independent by construction, see hud.lua

if not CLIENT then return end

surface.CreateFont("WW2_FontBig", {font = "JMH Typewriter", size = ScreenScale(11), weight = 500, antialias = true, extended = true, shadow = true})
surface.CreateFont("WW2_FontSmall", {font = "JMH Typewriter", size = ScreenScale(9), weight = 500, antialias = true, extended = true, shadow = true})

local grunge_mat = Material("vgui/tot/skins/ww2/ww2_grunge.png")
local col_text = Color(242, 232, 201, 255)

TOT_RegisterSpecHUDSkin("ww2", function(client)
	local roundstate_string = {
		[ROUND_WAIT] = "round_wait",
		[ROUND_PREP] = "round_prep",
		[ROUND_ACTIVE] = "round_active",
		[ROUND_POST] = "round_post"
	}

	local L = LANG.GetUnsafeLanguageTable()
	local x, y = ScrW(), ScrH()

	surface.SetDrawColor(0, 0, 0, 220)
	surface.DrawRect(x * 0.05, y * 0.92, x * 0.23, y * 0.025)
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(grunge_mat)
	surface.DrawTexturedRect(x * 0.05, y * 0.92, x * 0.23, y * 0.025)

	local text = L[roundstate_string[GAMEMODE.round_state]]
	draw.DrawText(text, "WW2_FontBig", x * 0.05, y * 0.89, col_text, TEXT_ALIGN_LEFT)

	local timeround = util.SimpleTime(math.max(0, GetGlobalFloat("ttt_round_end", 0) - CurTime()), "%02i:%02i")
	draw.DrawText(timeround, "WW2_FontBig", x * 0.14, y * 0.893, col_text, TEXT_ALIGN_LEFT)

	local tgt = client:GetObserverTarget()
	if IsValid(tgt) and tgt:IsPlayer() then
		draw.DrawText(tgt:Nick(), "WW2_FontBig", x * 0.05, y * 0.92, col_text, TEXT_ALIGN_LEFT)
	elseif IsValid(tgt) and tgt:GetNWEntity("spec_owner", nil) == client then
		local punch = client:GetNWFloat("specpunches", 0)
		draw.DrawText(L.punch_title or "PUNCH-O-METER", "WW2_FontSmall", x * 0.05, y * 0.95, col_text, TEXT_ALIGN_LEFT)
		surface.SetDrawColor(0, 0, 0, 220)
		surface.DrawRect(x * 0.05, y * 0.97, x * 0.23, y * 0.015)
		surface.SetDrawColor(col_text)
		surface.DrawRect(x * 0.05, y * 0.97, x * 0.23 * punch, y * 0.015)
	else
		draw.DrawText(string.upper(string.Interp(L.spec_help, {usekey = Key("+use", "USE")})), "WW2_FontSmall", x * 0.05, y * 0.95, col_text, TEXT_ALIGN_LEFT)
	end
end)
