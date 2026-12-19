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
-- TTT's base Reload calls self:GetOwner():GetAmmoCount(), which errors when the weapon is reloaded with no player
-- holding it (an NPC, a dropped weapon reloaded by an addon): seen 3 times in a fuzz run. Every TTT gun that doesn't
-- override Reload inherits this.
local function GuardBaseReload(swep)
	local orig = swep.Reload
	if not isfunction(orig) or swep.RMH_ReloadGuard then return end
	swep.RMH_ReloadGuard = true
	swep.Reload = function(self, ...)
		local owner = self:GetOwner()
		if not IsValid(owner) or not owner:IsPlayer() then return end
		return orig(self, ...)
	end
end

hook.Add("PreRegisterSWEP", "RMHTTT_WeaponFix", function(swep, class)
	FixSWEP(swep)
	if class == "weapon_tttbase" and istable(swep) then GuardBaseReload(swep) end
end)

-- and anything already registered / modified by other addons' Initialize code
-- TTT calls these on every weapon a player carries without checking they exist (death drop, equipment checks).
-- Weapons not derived from weapon_tttbase (some gun packs, Randomat/role tools) crashed DoPlayerDeath.
local TTT_STUBS = {
	DampenDrop = function(self)
		local phys = IsValid(self) and self:GetPhysicsObject()
		if IsValid(phys) then phys:SetVelocityInstantaneous(Vector(0, 0, -75) + phys:GetVelocity() * 0.001) end
	end,
	IsEquipment = function(self)
		return WEPS and WEPS.IsEquipment and WEPS.IsEquipment(self) or false
	end,
}

R.AfterInit("weaponfix", function()
	local stubbed = 0
	for _, w in ipairs(weapons.GetList()) do
		local stored = weapons.GetStored(w.ClassName)
		FixSWEP(stored)
		local full = weapons.Get(w.ClassName) -- resolved through its base classes
		if full and stored then
			for name, fn in pairs(TTT_STUBS) do
				if not isfunction(full[name]) then stored[name] = fn stubbed = stubbed + 1 end
			end
		end
	end
	if stubbed > 0 then R.Log("added %d missing TTT weapon methods (DampenDrop/IsEquipment) to non-TTT weapons", stubbed) end
end, 0.6)
