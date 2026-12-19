-- RMH TTT - Randomat event: everyone gets a Heimlich Maneuver (weapon_ttt_heimlich).
-- Every living player, whatever their role, gets one single-use Heimlich Maneuver. Grab someone from behind,
-- hold on for 10 seconds (rmh_heimlich_time) and they explode, unless somebody shoots you off them first.
-- Players who respawn while the event runs get one too. A player whose slot 8 (WEAPON_EQUIP2) is already taken
-- by another item can't carry a second one, so they are told instead.

local EVENT = {}

local WEAPON = "weapon_ttt_heimlich"

local titles = {
	"Is There a Doctor in the House?",
	"Heimlich for Everyone!",
	"Everybody's Choking!",
	"First Aid Training Day",
}

EVENT.Title = titles[1]
EVENT.Description = "Everyone gets a Heimlich Maneuver"
EVENT.ExtDescription = "Every living player gets a one-use Heimlich Maneuver. Grab someone from behind and hold "
	.. "on for 10 seconds: they explode, unless someone shoots you off them first."
EVENT.id = "heimlich"
EVENT.Categories = {"item", "largeimpact"}

function EVENT:BeforeEventTrigger()
	self.Title = titles[math.random(#titles)]
end

local function GiveHeimlich(ply)
	if not (IsValid(ply) and ply:Alive()) then return end
	if ply.IsSpec and ply:IsSpec() then return end
	if ply:HasWeapon(WEAPON) then return end
	local stored = weapons.GetStored(WEAPON)
	if stored and ply.CanCarryWeapon and not ply:CanCarryWeapon(stored) then
		ply:ChatPrint("Your slot 8 is already taken, so you didn't get a Heimlich Maneuver.")
		return
	end
	ply:Give(WEAPON)
end

function EVENT:Begin()
	for _, ply in ipairs(self:GetAlivePlayers()) do
		GiveHeimlich(ply)
	end

	-- respawned players (Phoenix, Infected, other events) get one as well, once their loadout is in
	self:AddHook("PlayerSpawn", function(ply)
		timer.Simple(0.5, function()
			if GetRoundState and GetRoundState() ~= ROUND_ACTIVE then return end -- not into the next round
			GiveHeimlich(ply)
		end)
	end)
end

function EVENT:End()
end

function EVENT:Condition()
	return util.WeaponForClass(WEAPON) ~= nil, "The weapon '" .. WEAPON .. "' does not exist on this server"
end

Randomat:register(EVENT)
