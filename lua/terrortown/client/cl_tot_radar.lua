-- Town of Terror - Radar (CLIENT) - marker rendering is unconditional and unskinnable, only extra timer-bar style chrome goes through the skin system

if not CLIENT then return end

local indicator = surface.GetTextureID("effects/select_ring")
local c4warn = surface.GetTextureID("vgui/ttt/icon_c4warn")
local sample_scan = surface.GetTextureID("vgui/ttt/sample_scan")
local det_beacon = surface.GetTextureID("vgui/ttt/det_beacon")
local near_cursor_dist = 180

local function DrawTarget(tgt, size, offset, no_shrink)
	local scrpos = tgt.pos:ToScreen()
	local sz = (IsOffScreen(scrpos) and not no_shrink) and size * 0.5 or size

	scrpos.x = math.Clamp(scrpos.x, sz, ScrW() - sz)
	scrpos.y = math.Clamp(scrpos.y, sz, ScrH() - sz)

	if IsOffScreen(scrpos) then return end

	surface.DrawTexturedRect(scrpos.x - sz, scrpos.y - sz, sz * 2, sz * 2)

	if sz == size then
		local text = math.ceil(LocalPlayer():GetPos():Distance(tgt.pos))
		local w, h = surface.GetTextSize(text)

		surface.SetTextPos(scrpos.x - w * 0.5, scrpos.y + (offset * sz) - h * 0.5)
		surface.DrawText(text)

		if tgt.t then
			text = util.SimpleTime(tgt.t - CurTime(), "%02i:%02i")
			w, h = surface.GetTextSize(text)

			surface.SetTextPos(scrpos.x - w * 0.5, scrpos.y + sz * 0.5)
			surface.DrawText(text)
		elseif tgt.nick then
			text = tgt.nick
			w, h = surface.GetTextSize(text)

			surface.SetTextPos(scrpos.x - w * 0.5, scrpos.y + sz * 0.5)
			surface.DrawText(text)
		end
	end
end

function TOT_DrawRadarTargets(self, client)
	surface.SetFont("HudSelectionText")

	if self.bombs_count ~= 0 and client:IsActiveTraitor() then
		surface.SetTexture(c4warn)
		surface.SetTextColor(200, 55, 55, 220)
		surface.SetDrawColor(255, 255, 255, 200)

		for k, bomb in pairs(self.bombs) do
			DrawTarget(bomb, 24, 0, true)
		end
	end

	if client:IsActiveDetective() and #self.called_corpses then
		surface.SetTexture(det_beacon)
		surface.SetTextColor(255, 255, 255, 240)
		surface.SetDrawColor(255, 255, 255, 230)

		for k, corpse in pairs(self.called_corpses) do
			DrawTarget(corpse, 16, 0.5)
		end
	end

	if self.samples_count ~= 0 then
		surface.SetTexture(sample_scan)
		surface.SetTextColor(200, 50, 50, 255)
		surface.SetDrawColor(255, 255, 255, 240)

		for k, sample in pairs(self.samples) do
			DrawTarget(sample, 16, 0.5, true)
		end
	end

	if (not self.enable) or (not client:IsActiveSpecial()) then return end

	surface.SetTexture(indicator)

	local remaining = math.max(0, self.endtime - CurTime())
	local alpha_base = 50 + 180 * (remaining / self.duration)

	local mpos = Vector(ScrW() * 0.5, ScrH() * 0.5, 0)

	local role, alpha, scrpos, md
	for k, tgt in pairs(self.targets) do
		alpha = alpha_base

		scrpos = tgt.pos:ToScreen()
		if not scrpos.visible then continue end

		md = mpos:Distance(Vector(scrpos.x, scrpos.y, 0))
		if md < near_cursor_dist then
			alpha = math.Clamp(alpha * (md / near_cursor_dist), 40, 230)
		end

		role = tgt.role or ROLE_INNOCENT
		local role_data = GetTOTRole(role)

		if role_data then
			surface.SetDrawColor(role_data.color.r, role_data.color.g, role_data.color.b, alpha)
			surface.SetTextColor(role_data.color.r, role_data.color.g, role_data.color.b, alpha)
		elseif role == ROLE_TRAITOR then
			surface.SetDrawColor(255, 0, 0, alpha)
			surface.SetTextColor(255, 0, 0, alpha)
		elseif role == ROLE_DETECTIVE then
			surface.SetDrawColor(0, 0, 255, alpha)
			surface.SetTextColor(0, 0, 255, alpha)
		elseif role == 3 then
			surface.SetDrawColor(150, 150, 150, alpha)
			surface.SetTextColor(150, 150, 150, alpha)
		else
			surface.SetDrawColor(0, 255, 0, alpha)
			surface.SetTextColor(0, 255, 0, alpha)
		end

		DrawTarget(tgt, 24, 0)
	end
end

hook.Add("Initialize", "TOTOverrideRadar", function()
	timer.Simple(0, function()
		if not RADAR then return end

		-- vanilla itself never showed a scan timer, but the info is functionally useful so every skin gets some version of it, not just the fancy ones
		TOT_RegisterRadarSkin("default", function(self, client)
			if not (self.enable and client:IsActiveSpecial()) then return end

			local remaining = math.max(0, self.endtime - CurTime())
			local text = "Time until next scan: " .. util.SimpleTime(remaining, "%02i:%02i")

			-- default HUD panel (margin 10, height 90, th 30) has its top edge at ScrH()-130 - keep clear above it
			draw.SimpleText(text, "TabLarge", 36, ScrH() - 160, Color(255, 0, 0, 230))
		end)

		function RADAR:Draw(client)
			TOT_DrawRadarTargets(self, client)
			TOT_ActiveRadarSkin()(self, client)
		end
	end)
end)
