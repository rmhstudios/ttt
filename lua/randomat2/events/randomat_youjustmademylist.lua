local EVENT = {}
EVENT.Title = "You Just Made My List"
EVENT.Description = "One powerful Assassin versus a team of Innocents"
EVENT.id = "youjustmademylist"
EVENT.MaxRoundCompletePercent = 10
EVENT.Categories = {"gamemode","rolechange", "largeimpact"}


local function RoleMessage(ply, message)
    ply:PrintMessage(HUD_PRINTCENTER, message)
    ply:PrintMessage(HUD_PRINTTALK, message)

    timer.Create("RdmtYoujustmademylistTimer" .. ply:EntIndex(), 2, 2, function()
        ply:PrintMessage(HUD_PRINTCENTER, message)
    end)
end

function EVENT:Begin()
local alivePlys = self:GetAlivePlayers(true)

	for i, ply in ipairs(alivePlys) do
		self:StripRoleWeapons(alivePlys[i])
		Randomat:SetRole(alivePlys[i], ROLE_INNOCENT)
		alivePlys [i]:SetCredits(0)
		alivePlys [i]:SetHealth(100)
		alivePlys [i]:SetMaxHealth(100)
		
		local message2 = "You are an Innocent.  Find and kill the Assassin."
			timer.Simple(5, function()
				RoleMessage(alivePlys[i], message2)
			end)
	end
	
	
self:StripRoleWeapons(alivePlys[1])
Randomat:SetRole(alivePlys [1], ROLE_ASSASSIN)
SendFullStateUpdate()
local assassin_health = ((#alivePlys - 1) * 125) -- assassin gets the total of 125 hp for every enemy he has to kill
local assassin_creds = (#alivePlys - 1) --assassin gets as many credits as he has enemies
alivePlys [1]:SetHealth(assassin_health)
alivePlys [1]:SetMaxHealth(assassin_health)
alivePlys [1]:SetCredits(assassin_creds)

local message1 = "You are the Assassin.  Eliminate all of the Innocents."
timer.Simple(3, function()
	alivePlys [1].pocketweptries = 0 ----------check this part where it calls the function to give the item
	self:GiveWep(alivePlys [1])
	alivePlys [1].pocketweptries = 0 
	self:GiveWep(alivePlys [1])
end)
timer.Simple(5, function()
  RoleMessage(alivePlys [1], message1)
end)


SendFullStateUpdate()
end

function EVENT:GiveWep(v)
    Randomat:GiveRandomShopItem(v, {ROLE_TRAITOR}, nil, false, -- RMH: "blocklist" was an undefined global
        -- gettrackingvar
        function()
            return v.pocketweptries
        end,
        -- settrackingvar
        function(value)
            v.pocketweptries = value
        end,
        -- onitemgiven
        function(isequip, id)
            Randomat:CallShopHooks(isequip, id, v)
        end)
end

function EVENT:End()
    -- RMH: the timers are per player
    for _, p in player.Iterator() do
        timer.Remove("RdmtYoujustmademylistTimer" .. p:EntIndex())
    end
end

function EVENT:Condition()
    return ConVarExists("ttt_assassin_enabled") ---only enabled if the assassin is
end

Randomat:register(EVENT)