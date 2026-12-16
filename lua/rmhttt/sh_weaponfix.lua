-- RMH TTT - generic weapon safety net, applied to every registered SWEP (including weapons added later
-- by the server owner), in both realms so prediction stays consistent.
--  * AmmoEnt = "none" makes TTT call ents.Create("none") for every spawned copy (console spam, no ammo box)
--  * AutoSwitchTo = true on TTT weapons pulls the gun out on pickup/Give; vanilla TTT weapons never do that
--  * CanBuy tables containing nil holes / non-numbers break vanilla's table.HasValue role checks

local R = RMHTTT

local cv_autoswitch = R.CVar("rmh_fix_autoswitch", 1, "Stop TTT weapons from auto-switching to themselves when picked up or given", 0, 1)

local function FixSWEP(swep)
	if not istable(swep) then return end

	if swep.AmmoEnt == "none" or swep.AmmoEnt == "" then
		swep.AmmoEnt = nil
	end

	-- only TTT weapons (they have a Kind); sandbox-only SWEPs are left alone
	if swep.Kind and swep.AutoSwitchTo and cv_autoswitch:GetBool() then
		swep.AutoSwitchTo = false
	end

	if istable(swep.CanBuy) then
		local clean, dirty = {}, false
		for k, v in pairs(swep.CanBuy) do
			if isnumber(v) then
				clean[#clean + 1] = v
			else
				dirty = true
			end
			if not isnumber(k) then dirty = true end
		end
		if dirty or #clean ~= #swep.CanBuy then swep.CanBuy = clean end
	end
end

-- weapons registered after this file loads (everything in lua/weapons + gamemode weapons)
hook.Add("PreRegisterSWEP", "RMHTTT_WeaponFix", function(swep)
	FixSWEP(swep)
end)

-- and anything already registered / modified by other addons' Initialize code
R.AfterInit("weaponfix", function()
	for _, w in ipairs(weapons.GetList()) do
		FixSWEP(weapons.GetStored(w.ClassName))
	end
end, 0.6)
