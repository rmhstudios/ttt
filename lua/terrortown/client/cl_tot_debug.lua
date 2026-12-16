-- Town of Terror - Debug Commands (CLIENT)

if not CLIENT then return end

local function PrintRoleInfo(v)
	print("\n--- Player: " .. v:Nick() .. " ---")
	print("GetRole(): " .. v:GetRole())
	print("GetRoleString(): " .. v:GetRoleString())
	print("GetRoleStringRaw(): " .. (v:GetRoleStringRaw() or "nil"))
	print("IsSpecial(): " .. tostring(v:IsSpecial()))
	print("IsTraitor(): " .. tostring(v:IsTraitor()))
	print("IsDetective(): " .. tostring(v:IsDetective()))
	print("IsInnocent(): " .. tostring(v:GetRole() == ROLE_INNOCENT))

	for role_id, role_data in pairs(TOT_ROLES) do
		if type(role_id) == "number" then
			local get_func = v["Get" .. role_data.name]
			if get_func then
				print("Get" .. role_data.name .. "(): " .. tostring(get_func(v)))
			end
		end
	end
end

concommand.Add("tot_test_meta", function()
	local ply = LocalPlayer()
	if IsValid(ply) and not ply:IsAdmin() then return end

	print("===== Town of Terror Meta Function Test =====")
	for _, v in pairs(player.GetAll()) do
		if IsValid(v) then PrintRoleInfo(v) end
	end
	print("\n==============================================")
end)

concommand.Add("getallroles", function()
	local ply = LocalPlayer()
	if IsValid(ply) and not ply:IsAdmin() then return end

	print("========== ROLE CHECK (CLIENT) ==========")
	for _, v in pairs(player.GetAll()) do
		local role_data = GetTOTRole(v:GetRole())
		local role_name = role_data and role_data.name or v:GetRoleString()
		print("Player: " .. v:Nick() .. " | Role ID: " .. v:GetRole() .. " (" .. role_name .. ")")
	end
	print("========== END ROLE CHECK (CLIENT) ==========")
end)
