-- Town of Terror - Player Meta Extensions (SHARED)

local function SetupPlayerMetaExtensions()
	local plymeta = FindMetaTable("Player")
	if not plymeta then return end

	local role_strings = {}
	if ROLE_TRAITOR then role_strings[ROLE_TRAITOR] = "traitor" end
	if ROLE_INNOCENT then role_strings[ROLE_INNOCENT] = "innocent" end
	if ROLE_DETECTIVE then role_strings[ROLE_DETECTIVE] = "detective" end

	for role_id, role_data in pairs(TOT_ROLES) do
		if type(role_id) == "number" then
			role_strings[role_data.id] = role_data.name_lower
		end
	end

	local GetRTranslation = (CLIENT and LANG and LANG.GetRawTranslation) or util.passthrough

	function plymeta:GetRoleString()
		return GetRTranslation(role_strings[self:GetRole()]) or "???"
	end

	function plymeta:GetRoleStringRaw()
		return role_strings[self:GetRole()]
	end

	-- any custom role counts as special, not just traitor/detective
	function plymeta:IsSpecial()
		return self:GetRole() ~= ROLE_INNOCENT
	end

	function plymeta:IsActiveSpecial()
		return self:IsSpecial() and self:IsActive()
	end

	-- RMH: traitor-team custom roles (ROLE.is_traitor_team) ARE traitors for every vanilla/addon check.
	-- Vanilla routes all team logic through GetTraitor/IsTraitor/IsActiveTraitor (win check, traitor chat
	-- and voice, GetTraitorFilter, radar/C4 markers, traitor buttons, C4 disarm/pickup, credit awards,
	-- karma, TellTraitorsAboutTraitors, scoreboard groups, targetid icons), so extending these three is the
	-- one change that covers every call site. ROLE_TRAITOR itself and IsRole(ROLE_TRAITOR) stay strict.
	-- Clients only know a player's role if the server told them, so innocents never see the difference.
	function plymeta:GetTraitor()
		local r = self:GetRole()
		if r == ROLE_TRAITOR then return true end
		local d = r and TOT_ROLES[r]
		return d ~= nil and d.is_traitor_team == true
	end
	plymeta.IsTraitor = plymeta.GetTraitor

	function plymeta:IsActiveTraitor()
		return self:GetTraitor() and self:IsActive()
	end

	-- Custom-Roles style team helpers (Randomat, Stig's fixes and several defibs probe for these)
	function plymeta:IsTraitorTeam() return self:GetTraitor() end

	function plymeta:IsInnocentTeam()
		local r = self:GetRole()
		if r == ROLE_INNOCENT or r == ROLE_DETECTIVE then return true end
		local d = r and TOT_ROLES[r]
		return d ~= nil and d.is_innocent_team == true
	end

	function plymeta:IsJesterTeam()
		local d = TOT_ROLES[self:GetRole() or -1]
		return d ~= nil and (d.is_jester_team == true or d.name_lower == "jester")
	end

	function plymeta:IsIndependentTeam()
		local d = TOT_ROLES[self:GetRole() or -1]
		return d ~= nil and d.is_own_team == true and not d.is_traitor_team and not self:IsJesterTeam() and not d.is_monster_team
	end

	function plymeta:IsMonsterTeam()
		local d = TOT_ROLES[self:GetRole() or -1]
		return d ~= nil and d.is_monster_team == true
	end

	-- Get<Role>() / Is<Role>() / IsActive<Role>() for every registered role
	for role_id, role_data in pairs(TOT_ROLES) do
		if type(role_id) == "number" then
			local func_name = string.gsub(role_data.name, " ", "")

			plymeta["Get" .. func_name] = function(self)
				return self:GetRole() == role_data.id
			end
			plymeta["Is" .. func_name] = plymeta["Get" .. func_name]
			plymeta["IsActive" .. func_name] = function(self)
				return self:GetRole() == role_data.id and self:IsActive()
			end
		end
	end

	function plymeta:SetInfectedPrime(bool)
		self:SetNWBool("InfectedPrime", bool)
	end
	function plymeta:GetInfectedPrime()
		return self:GetNWBool("InfectedPrime", false)
	end

	function plymeta:SetInfectedConverting(bool)
		self:SetNWBool("InfectedConverting", bool)
	end
	function plymeta:GetInfectedConverting()
		return self:GetNWBool("InfectedConverting", false)
	end
end

SetupPlayerMetaExtensions()

-- re-run after Initialize so it picks up roles that finished registering late
hook.Add("Initialize", "TOTPlayerMetaExtensions", function()
	timer.Simple(0, SetupPlayerMetaExtensions)
end)
