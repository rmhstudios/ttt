-- Town of Terror - Default Role Effects Skin (CLIENT) - Hivemind welcome, SK evil timer/warning, Phoenix respawn text
-- RMH: plus the shared RMH role UI (progress bar, toasts, role status panel, sabotage banners), drawn with
-- RMHTTT.UI / RMHTTT.Theme so it follows each player's rmh_ui_* settings. Other skins can override any of
-- these effect ids; anything they don't handle falls back to this file.

if not CLIENT then return end

local function RMHDraw(effect_id, data)
	local R = RMHTTT
	if not (R and R.UI and R.Theme) then return false end
	local UI, T = R.UI, R.Theme
	local S = T.S

	if effect_id == "rmh_progress" then
		local w, h = S(340), S(16)
		local x, y = math.floor(ScrW() / 2 - w / 2), math.floor(ScrH() / 2 + S(70))
		local col = data.color or T.Accent()
		local pad = S(10)
		local label_font = T.Font(17, 700)
		UI.Panel(x - pad, y - S(30), w + pad * 2, h + S(30) + pad, {accent = col})
		UI.Text(data.label or "", label_font, x + S(4), y - S(15), T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		UI.Text(string.format("%.1fs", data.time_left or 0), T.Font(15, 500), x + w, y - S(15), T.Col("dim"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		UI.Bar(x, y, w, h, data.frac or 0, col)
		return true
	end

	if effect_id == "rmh_toast" then
		local font = T.Font(18, 600)
		local tw, th = UI.TextSize(data.text or "", font)
		local pad = S(14)
		local w, h = tw + pad * 2 + S(6), th + S(16)
		local x = math.floor(ScrW() / 2 - w / 2)
		local y = S(96) + (data.index or 0) * (h + S(8))
		local age, dur = data.age or 0, data.dur or 4
		local a = math.min(1, age / 0.15, (dur - age) / 0.4)
		if a <= 0 then return true end
		surface.SetAlphaMultiplier(a)
		UI.Panel(x, y, w, h, {accent = data.color or T.Accent(), blur = false})
		UI.Text(data.text or "", font, x + pad + S(6), y + h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		surface.SetAlphaMultiplier(1)
		return true
	end

	if effect_id == "rmh_role_status" then
		local lines = data.lines or {}
		local title_font, label_font, value_font = T.Font(18, 800), T.Font(15, 500), T.Font(15, 700)
		local w = S(230)
		local row = S(26)
		local h = S(36) + #lines * row + S(6)
		local x = S(16)
		local y = math.floor(ScrH() * 0.5 - h / 2)
		local col = data.color or T.Accent()
		UI.Panel(x, y, w, h, {accent = col})
		UI.Text(data.title or "", title_font, x + S(16), y + S(18), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local ly = y + S(36)
		for _, ln in ipairs(lines) do
			UI.Text(ln.label or "", label_font, x + S(16), ly + S(8), T.Col("dim"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			UI.Text(ln.value or "", value_font, x + w - S(12), ly + S(8), ln.col or T.Col("text"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			if ln.frac then
				UI.Bar(x + S(16), ly + S(17), w - S(28), S(4), ln.frac, ln.col or col)
			end
			ly = ly + row
		end
		return true
	end

	if effect_id == "rmh_hint" then
		local font = T.Font(16, 600)
		local tw, th = UI.TextSize(data.text or "", font)
		local w, h = tw + S(24), th + S(10)
		local x, y = math.floor(ScrW() / 2 - w / 2), math.floor(ScrH() / 2 + S(36))
		UI.Panel(x, y, w, h, {accent = data.color or T.Accent(), blur = false})
		UI.Text(data.text or "", font, x + S(14), y + h / 2, T.Col("text"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		return true
	end

	if effect_id == "rmh_sabotage_banner" then
		local font = T.Font(22, 800)
		local sub = T.Font(15, 500)
		local text = data.title or "SABOTAGE"
		local tw = UI.TextSize(text, font)
		local w, h = math.max(tw + S(60), S(300)), S(62)
		local x, y = math.floor(ScrW() / 2 - w / 2), S(28)
		local pulse = 0.6 + 0.4 * math.abs(math.sin(CurTime() * 3))
		local col = data.color or T.Bad
		UI.Panel(x, y, w, h, {accent = col})
		surface.SetAlphaMultiplier(pulse)
		UI.Text(text, font, x + w / 2, y + S(22), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		surface.SetAlphaMultiplier(1)
		UI.Text(data.sub or "", sub, x + w / 2, y + S(46), T.Col("dim"), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return true
	end

	return false
end

TOT_RegisterRoleFXSkin("default", function(effect_id, data)
	if string.sub(effect_id, 1, 4) == "rmh_" then return RMHDraw(effect_id, data) end

	if effect_id == "infected_hivemind" then
		local pulse = math.abs(math.sin(CurTime() * 3)) * 50 + 205
		draw.SimpleTextOutlined("WELCOME TO THE HIVEMIND", "Trebuchet24", ScrW() / 2, ScrH() / 2 - 100,
			Color(0, pulse, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
		return true
	end

	if effect_id == "sk_evil_timer" then
		local minutes = math.floor(data.time_left / 60)
		local seconds = math.floor(data.time_left % 60)
		local text = string.format("Evil Hidden: %02d:%02d", minutes, seconds)
		draw.SimpleTextOutlined(text, data.font, 20, 100, Color(220, 60, 220, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, 3, Color(0, 0, 0, 255))
		return true
	end

	if effect_id == "sk_evil_warning" then
		local pulse = math.abs(math.sin(CurTime() * 3)) * 50 + 205
		draw.SimpleTextOutlined("YOUR EVIL IS SHOWING!", data.font, ScrW() / 2, ScrH() / 2, Color(pulse, 0, 0, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, 255))
		return true
	end

	if effect_id == "jester_kill_announce" then
		draw.SimpleTextOutlined(data.text, "Trebuchet24", ScrW() / 2, ScrH() * 0.3, Color(255, 0, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
		return true
	end

	if effect_id == "phoenix_respawn" then
		local time_left = math.ceil(data.time_left)
		draw.SimpleTextOutlined("Don't panic, you aren't actually dead", "Trebuchet24", ScrW() / 2, ScrH() / 2 - 50, Color(0, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
		draw.SimpleTextOutlined("Respawning in " .. time_left .. " seconds...", "Trebuchet18", ScrW() / 2, ScrH() / 2 - 20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0))
		return true
	end
end)
