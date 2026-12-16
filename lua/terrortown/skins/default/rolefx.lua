-- Town of Terror - Default Role Effects Skin (CLIENT) - Hivemind welcome, SK evil timer/warning, Phoenix respawn text

if not CLIENT then return end

TOT_RegisterRoleFXSkin("default", function(effect_id, data)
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
