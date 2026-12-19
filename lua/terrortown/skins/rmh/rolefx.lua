-- RMH TTT - "rmh" role effects (TOT_RegisterRoleFXSkin). Restyles the known Town of Terror role messages as
-- themed banners. Unknown effect ids return nil so TOT_DrawRoleFX falls back to the default skin, which means
-- new effects added by other code keep working without changes here.

if not CLIENT then return end
if not (RMHTTT and RMHTTT.Theme and RMHTTT.Skin) then return end

local R, T, SK = RMHTTT, RMHTTT.Theme, RMHTTT.Skin
local S = T.S

local col = Color(0, 0, 0, 255)
local col_white = Color(255, 255, 255)

local sk_cache = {sec = -1, text = ""}
local phx_cache = {sec = -1, text = ""}

local function Banner(cx, cy, title, sub, accent, pulse)
	local ft, fs = SK.F(26, 900), SK.F(15, 600)
	surface.SetFont(ft)
	local tw, th = surface.GetTextSize(title)
	local sw, sh = 0, 0
	if sub then
		surface.SetFont(fs)
		sw, sh = surface.GetTextSize(sub)
	end
	local w = math.max(tw, sw) + S(48)
	local h = th + (sub and (sh + S(4)) or 0) + S(20)
	local x, y = cx - w / 2, cy - h / 2
	local r = T.Radius()
	SK.Panel(x, y, w, h, T.Col("bg"), r)
	local a = pulse and (180 + 75 * math.abs(math.sin(CurTime() * 3))) or 255
	col.r, col.g, col.b, col.a = accent.r, accent.g, accent.b, a
	if T.Glass() then
		-- inset so the bar stays inside the round corners
		SK.Box(x + r, y + h - S(5), w - r * 2, S(3), col, 0)
	else
		SK.Box(x, y + h - S(4), w, S(4), col, 0)
	end
	SK.Text(title, ft, cx, y + S(10), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	if sub then SK.Text(sub, fs, cx, y + S(14) + th, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP) end
end

local col_inf = Color(120, 220, 80)
local col_sk = Color(214, 80, 214)
local col_skw = Color(235, 60, 60)
local col_jes = Color(255, 80, 255)
local col_phx = Color(90, 210, 255)

TOT_RegisterRoleFXSkin("rmh", function(effect_id, data)
	data = data or {}
	if effect_id == "infected_hivemind" then
		Banner(ScrW() / 2, ScrH() / 2 - S(110), "WELCOME TO THE HIVEMIND", nil, col_inf, true)
		return true
	elseif effect_id == "sk_evil_timer" and data.time_left then
		local sec = math.max(0, math.floor(data.time_left))
		if sec ~= sk_cache.sec then
			sk_cache.sec = sec
			sk_cache.text = string.format("Evil hidden for %02d:%02d", math.floor(sec / 60), sec % 60)
		end
		-- sits above the rmh HUD so it never covers other HUD elements
		local w, h = S(240), S(30)
		local x, y = S(16), SK.HudTop() - h - S(76)
		SK.Box(x, y, w, h, T.Col("bg"), T.Radius())
		SK.BoxEx(x, y, S(5), h, col_sk, T.Radius(), true, false, true, false)
		draw.SimpleText(sk_cache.text, SK.F(15, 700), x + S(14), y + h / 2, col_sk, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		return true
	elseif effect_id == "sk_evil_warning" then
		Banner(ScrW() / 2, ScrH() / 2, "YOUR EVIL IS SHOWING!", nil, col_skw, true)
		return true
	elseif effect_id == "jester_kill_announce" and data.text then
		Banner(ScrW() / 2, ScrH() * 0.3, tostring(data.text), nil, col_jes, false)
		return true
	elseif effect_id == "phoenix_respawn" and data.time_left then
		local sec = math.max(0, math.ceil(data.time_left))
		if sec ~= phx_cache.sec then
			phx_cache.sec = sec
			phx_cache.text = "Respawning in " .. sec .. (sec == 1 and " second..." or " seconds...")
		end
		Banner(ScrW() / 2, ScrH() / 2 - S(50), "Don't panic, you aren't actually dead", phx_cache.text, col_phx, false)
		return true
	end
	return nil
end)
