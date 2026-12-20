-- RMH TTT - Randomat event: Katana Only. Every gun and grenade is taken away and everyone gets Genji's Katana
-- (genji_melee: fast slashes, faster movement while it's out, right-click dash). Roles are kept: role tools
-- (Medigun, Sheriff's revolver, Impostor knife, Serial Killer knife, Infected claws ...), the magneto-stick and
-- holstered hands stay. Only passive items can be bought while it lasts; guns on the floor can't be picked up.
-- When the event ends the katanas handed out are taken back (they use the slot-7 equipment slot, which would otherwise stay
-- blocked for the rest of the round) and everyone gets the crowbar back.

local EVENT = {}

local WEAPON = "genji_melee"

local titles = {
	"Katana Only",
	"Ryūjin no ken wo kurae!",
	"Blade Runners",
	"Bring a Sword to a Gunfight",
}

EVENT.Title = titles[1]
EVENT.Description = "Everyone's weapons are replaced with Genji's Katana"
EVENT.ExtDescription = "Every gun and grenade is taken away and everyone gets Genji's Katana. Role tools stay. "
	.. "Only passive items can be bought."
EVENT.id = "katanaonly"
EVENT.Type = EVENT_TYPE_WEAPON_OVERRIDE
EVENT.Categories = {"item", "largeimpact"}

local KEEP = {
	[WEAPON] = true,
	weapon_ttt_unarmed = true,
	weapon_zm_carry = true,
	weapon_ttt_wtester = true, -- the detective's DNA scanner isn't a weapon
}

local function Allowed(cls, ply)
	if KEEP[cls] then return true end
	local RC = Randomat.RMHCompat
	return RC and RC.IsRoleWeapon and RC.IsRoleWeapon(cls, IsValid(ply) and ply:GetRole() or nil) or false
end

local function Setup(ply)
	if not (IsValid(ply) and ply:Alive()) or (ply.IsSpec and ply:IsSpec()) then return end
	for _, wep in ipairs(ply:GetWeapons()) do
		local cls = WEPS.GetClass(wep)
		if not Allowed(cls, ply) then ply:StripWeapon(cls) end
	end
	ply:SetFOV(0, 0.2) -- unscope
	if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
	ply:SelectWeapon(WEAPON)
end

function EVENT:BeforeEventTrigger()
	self.Title = titles[math.random(#titles)]
end

local bought = {} -- players who already had a katana before the event keep it afterwards

function EVENT:Begin()
	bought = {}
	for _, ply in ipairs(self:GetAlivePlayers()) do
		if ply:HasWeapon(WEAPON) then bought[ply] = true end
		Setup(ply)
	end

	-- anything handed out later (events, role swaps, revives) is cleaned up within a second
	timer.Create("RMH_KatanaOnly", 1, 0, function()
		for _, ply in ipairs(self:GetAlivePlayers()) do
			for _, wep in ipairs(ply:GetWeapons()) do
				local cls = WEPS.GetClass(wep)
				if not Allowed(cls, ply) then ply:StripWeapon(cls) end
			end
			if not ply:HasWeapon(WEAPON) then ply:Give(WEAPON) end
		end
	end)

	self:AddHook("PlayerCanPickupWeapon", function(ply, wep)
		if not IsValid(wep) then return end
		if not Allowed(WEPS.GetClass(wep), ply) then return false end
	end)

	self:AddHook("TTTCanOrderEquipment", function(ply, id, is_item)
		if not IsValid(ply) or is_item then return end
		ply:ChatPrint("You can only buy passive items during '" .. Randomat:GetEventTitle(EVENT) .. "'!\nYour purchase has been refunded.")
		return false
	end)

	self:AddHook("PlayerSpawn", function(ply)
		timer.Simple(0.5, function()
			if GetRoundState and GetRoundState() ~= ROUND_ACTIVE then return end
			Setup(ply)
		end)
	end)
end

function EVENT:End()
	timer.Remove("RMH_KatanaOnly")
	for _, ply in ipairs(self:GetAlivePlayers()) do
		if not bought[ply] then ply:StripWeapon(WEAPON) end
		if not ply:HasWeapon("weapon_zm_improvised") then ply:Give("weapon_zm_improvised") end
		if not ply:HasWeapon("weapon_zm_carry") then ply:Give("weapon_zm_carry") end
		if not ply:HasWeapon("weapon_ttt_unarmed") then ply:Give("weapon_ttt_unarmed") end
	end
end

function EVENT:Condition()
	return util.WeaponForClass(WEAPON) ~= nil, "The weapon '" .. WEAPON .. "' does not exist on this server"
end

Randomat:register(EVENT)
