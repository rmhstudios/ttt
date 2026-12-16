-- Town of Terror - Debug Commands (SERVER)

if not SERVER then return end

concommand.Add("ttt_debug_weapons", function(ply, cmd, args)
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin()) then
		ply:ChatPrint("[TOT Debug] You must be an admin to use this command!")
		return
	end

	local msg = "[TOT Debug] Weapon entities on map:\n"
	for _, ent in ipairs(ents.GetAll()) do
		if IsValid(ent) and ent:IsWeapon() then
			local owner = IsValid(ent:GetOwner()) and ent:GetOwner():Nick() or "none"
			msg = msg .. "  " .. ent:GetClass() .. " at " .. tostring(ent:GetPos()) .. " (owner: " .. owner .. ")\n"
		end
	end

	if IsValid(ply) then ply:ChatPrint(msg) end
	print(msg)
end)

concommand.Add("ttt_debug_roundstate", function(ply, cmd, args)
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin()) then
		ply:ChatPrint("[TOT Debug] You must be an admin to use this command!")
		return
	end

	local msg = "[TOT Debug] Round State:\n"
		.. "  GetRoundState(): " .. GetRoundState() .. "\n"
		.. "  GAMEMODE.RespawningWeapons: " .. tostring(GAMEMODE.RespawningWeapons) .. "\n"
		.. "  Round states: WAIT=" .. ROUND_WAIT .. " PREP=" .. ROUND_PREP .. " ACTIVE=" .. ROUND_ACTIVE .. " POST=" .. ROUND_POST .. "\n"

	if IsValid(ply) then ply:ChatPrint(msg) end
	print(msg)
end)

concommand.Add("ttt_debug_spawnweapons", function(ply, cmd, args)
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin()) then
		ply:ChatPrint("[TOT Debug] You must be an admin to use this command!")
		return
	end

	local et = ents.TTT
	if et.CanImportEntities(game.GetMap()) then
		et.ProcessImportScript(game.GetMap())
	else
		et.ReplaceEntities()
		et.PlaceExtraWeapons()
	end

	GAMEMODE.RespawningWeapons = false

	if IsValid(ply) then ply:ChatPrint("[TOT Debug] Manually triggered weapon spawning") end
end)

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

concommand.Add("tot_test_meta_sv", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then
		ply:PrintMessage(HUD_PRINTCONSOLE, "You must be an admin to use this command")
		return
	end

	print("===== Town of Terror Meta Function Test (SERVER) =====")
	for _, v in pairs(player.GetAll()) do
		if IsValid(v) then PrintRoleInfo(v) end
	end
	print("\n=======================================================")
end)

concommand.Add("getallroles_sv", function(ply, cmd, args)
	if IsValid(ply) and not ply:IsAdmin() then
		ply:PrintMessage(HUD_PRINTCONSOLE, "You must be an admin to use this command")
		return
	end

	print("========== ROLE CHECK (SERVER) ==========")
	for _, v in pairs(player.GetAll()) do
		local role_data = GetTOTRole(v:GetRole())
		local role_name = role_data and role_data.name or v:GetRoleString()
		print("Player: " .. v:Nick() .. " | Role ID: " .. v:GetRole() .. " (" .. role_name .. ")")
	end
	print("========== END ROLE CHECK (SERVER) ==========")
end)

hook.Add("Initialize", "DebugSCORETable", function()
	timer.Simple(0, function()
		if not SCORE then
			print("[TOT Debug] SCORE table does not exist!")
			return
		end
	end)
end)

concommand.Add("tot_dump_score", function(ply, cmd, args)
	if IsValid(ply) and not (ply:IsAdmin() or ply:IsSuperAdmin()) then return end
	if not SCORE then
		print("[TOT Debug] SCORE table does not exist!")
		return
	end

	print("[TOT Debug] SCORE.Events: " .. (SCORE.Events and #SCORE.Events or 0) .. " entries")
	for i, event in ipairs(SCORE.Events or {}) do
		print("  Event " .. i .. ": " .. table.ToString(event, "Event" .. i, true))
	end
end)
