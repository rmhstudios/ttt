-- Town of Terror - Score Menu Skin Hook (CLIENT)

if not CLIENT then return end

hook.Add("Initialize", "TOTOverrideScoreMenu", function()
	timer.Simple(0, function()
		if not CLSCORE then return end

		TOT_RegisterScoreMenuSkin("default", CLSCORE.ShowPanel)
		local default_fn = CLSCORE.ShowPanel

		-- RMH: a failing skin used to leave the player without any round report; fall back to vanilla's
		function CLSCORE:ShowPanel()
			local fn = TOT_ActiveScoreMenuSkin()
			if fn == default_fn then return default_fn(self) end
			local ok, err = xpcall(fn, debug.traceback, self)
			if not ok then
				ErrorNoHalt("[ToT] score menu skin failed, using the default one: " .. tostring(err) .. "\n")
				if IsValid(self.Panel) then self.Panel:Remove() end
				self.Panel = nil
				default_fn(self)
			end
		end
	end)
end)
