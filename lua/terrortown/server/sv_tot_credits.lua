-- Town of Terror - Credits (SERVER): gives shop-having custom roles their starting credits at round begin

if not SERVER then return end

hook.Add("TTTBeginRound", "TOTGiveCredits", function()
	timer.Simple(0.1, function()
		for _, ply in ipairs(player.GetAll()) do
			if not (IsValid(ply) and ply:Team() == TEAM_TERROR and ply:Alive()) then continue end

			local role_data = GetTOTRole(ply:GetRole())
			if role_data and role_data.has_shop then
				-- RMH: through RMHTTT.CreditAliases so -1 ("as before") on the settings it adds is honoured
				local A = RMHTTT and RMHTTT.CreditAliases
				local n
				if A and A.StartingCredits then
					n = A.StartingCredits(role_data)
				else
					local credits_cvar = GetConVar("ttt_" .. role_data.name_lower .. "_credits_starting")
					n = credits_cvar and credits_cvar:GetInt() or nil
				end
				if n then ply:SetCredits(n) end
			end
		end
	end)
end)
