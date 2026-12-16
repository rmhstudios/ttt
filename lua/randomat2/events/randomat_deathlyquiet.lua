local EVENT = {}

EVENT.Title = "Deathly Quiet"
EVENT.Description = "When you die, no one will hear you scream"
EVENT.ExtDescription = "Disables death screams"
EVENT.id = "deathlyquiet"
EVENT.Categories = {"biased_traitor", "deathtrigger", "biased", "smallimpact"}

util.AddNetworkString("TriggerDeathlyQuiet")
util.AddNetworkString("EndDeathlyQuiet")

local vanilladeathsounds = {
    ".*player/death.*",
    ".*vo/npc/male01/pain*.",
    ".*vo/npc/barney/ba_pain*.",
    ".*vo/npc/barney/ba_ohshit03.*",
    ".*vo/npc/barney/ba_no01.*",
    ".*vo/npc/male01/no02.*",
    ".*hostage/hpain/hpain.*"
}

function EVENT:Begin()

    net.Start("TriggerDeathlyQuiet")
    net.Broadcast()

    self:AddHook("EntityEmitSound", function(data)
        local current_sound = data.SoundName:lower()
        for _, sound_pattern in ipairs(vanilladeathsounds) do
            if string.find(current_sound, sound_pattern) then
                return false
            end
        end
    end)
end

function EVENT:End()
    net.Start("EndDeathlyQuiet")
    net.Broadcast()
end

Randomat:register(EVENT)