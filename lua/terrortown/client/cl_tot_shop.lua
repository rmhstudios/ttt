-- Town of Terror - Equipment Shop (CLIENT)

if not CLIENT then return end

local function ShopEligible(ply)
	local role_data = GetTOTRole(ply:GetRole())
	if role_data then return role_data.has_shop end
	return ply:GetTraitor() or ply:GetDetective()
end

local eqframe = nil

local function TOTShopPopup()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:IsActiveSpecial() or not ShopEligible(ply) then return end

	if eqframe and IsValid(eqframe) then eqframe:Close() end

	-- RMH: a skin that errors (or a broken item inside it) used to leave the player with no shop at all for
	-- the rest of the round; report the error and fall back to the default skin instead
	local build = TOT_ActiveShopSkin()
	if not build then return end

	local ok, frame = xpcall(build, debug.traceback, ply)
	if ok then
		eqframe = frame
		return
	end

	ErrorNoHalt("[Town of Terror] shop skin failed, falling back to the default shop: " .. tostring(frame) .. "\n")
	local fallback = TOT_SHOP_SKINS and TOT_SHOP_SKINS.default
	if fallback and fallback ~= build then
		local ok2, frame2 = xpcall(fallback, debug.traceback, ply)
		if ok2 then
			eqframe = frame2
		else
			ErrorNoHalt("[Town of Terror] default shop failed too: " .. tostring(frame2) .. "\n")
		end
	end
end
concommand.Add("tot_shop", TOTShopPopup)

concommand.Add("tot_shop_close", function()
	if IsValid(eqframe) then eqframe:Close() end
end)

hook.Add("Initialize", "TOTOverrideShopOpen", function()
	timer.Simple(0, function()
		-- vanilla's own concommand, unbound from any key but still directly callable/bindable
		concommand.Remove("ttt_cl_traitorpopup")
		concommand.Add("ttt_cl_traitorpopup", TOTShopPopup)
		concommand.Remove("ttt_cl_traitorpopup_close")
		concommand.Add("ttt_cl_traitorpopup_close", function()
			if IsValid(eqframe) then eqframe:Close() end
		end)

		function GAMEMODE:OnContextMenuOpen()
			local r = GetRoundState()

			if r == ROUND_ACTIVE and not ShopEligible(LocalPlayer()) then
				return
			elseif r == ROUND_POST or r == ROUND_PREP then
				CLSCORE:Toggle()
				return
			end

			if IsValid(eqframe) then
				eqframe:Close()
			else
				RunConsoleCommand("tot_shop")
			end
		end
	end)
end)
