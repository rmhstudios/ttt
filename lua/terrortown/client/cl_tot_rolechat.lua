-- Town of Terror - Role Chat (CLIENT): sv_tot_rolechat.lua sends every message as 8 bits now, so this always reads 8

if not CLIENT then return end

hook.Add("Initialize", "TOTRoleChatClientOverride", function()
	timer.Simple(0, function()
		net.Receive("TTT_RoleChat", function()
			local role = net.ReadUInt(8)
			local sender = net.ReadPlayer()
			if not IsValid(sender) then return end
			local text = net.ReadString()

			local T = LANG.GetTranslation
			if role == ROLE_TRAITOR then
				chat.AddText(Color(255, 30, 40), Format("(%s) ", string.upper(T("traitor"))),
					Color(255, 200, 20), sender:Nick(), Color(255, 255, 200), ": " .. text)
				return
			end

			local role_data = GetTOTRole(role)
			if not role_data then return end

			chat.AddText(role_data.color or Color(255, 255, 255), Format("(%s) ", string.upper(role_data.name)),
				Color(255, 200, 20), sender:Nick(), Color(255, 255, 200), ": " .. text)
		end)
	end)
end)
