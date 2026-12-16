-- RMH TTT - client compatibility for Town of Terror custom roles in vanilla UI code.

RMHTTT = RMHTTT or {}
local R = RMHTTT

-- vanilla's "rolecolour" message style indexes a local {traitor, detective, innocent} colour table by
-- LocalPlayer():GetRole(); any custom role got a nil background and MSTACK errored while drawing
-- ("credit_tr_all" now reaches traitor-team roles, "buy_received" every custom shop role).
R.AfterInit("RMH_RoleColourMsgStyle", function()
	if not (LANG and LANG.Styles and LANG.MsgStyle) then return end
	local original = LANG.Styles.rolecolour
	if not original or original == R.RoleColourStyle then return end

	local cache = {}
	R.RoleColourStyle = function(text)
		local role = IsValid(LocalPlayer()) and LocalPlayer():GetRole()
		local d = role and TOT_ROLES and TOT_ROLES[role]
		if not d then return original(text) end
		local bg = cache[role]
		if not bg then
			local c = d.color or color_white
			bg = Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, 200)
			cache[role] = bg
		end
		MSTACK:AddColoredBgMessage(text, bg)
		print("TTT:   " .. text)
	end

	LANG.Styles.rolecolour = R.RoleColourStyle
	for name, fn in pairs(LANG.MsgStyle) do
		if fn == original then LANG.MsgStyle[name] = R.RoleColourStyle end
	end
end)
