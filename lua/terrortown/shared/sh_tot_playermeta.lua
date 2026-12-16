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
