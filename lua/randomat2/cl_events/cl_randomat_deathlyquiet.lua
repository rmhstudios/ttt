local hooked = false

local vanilladeathsounds = {
    ".*player/death.*",
    ".*vo/npc/male01/pain*.",
    ".*vo/npc/barney/ba_pain*.",
    ".*vo/npc/barney/ba_ohshit03.*",
    ".*vo/npc/barney/ba_no01.*",
    ".*vo/npc/male01/no02.*",
    ".*hostage/hpain/hpain.*"
}

net.Receive("TriggerDeathlyQuiet", function()

    -- This event can be called multiple times but we only want to add the hook once
    if not hooked then
        hook.Add("EntityEmitSound", "DeathlyQuietOverrideHook", function(data)
            local current_sound = data.SoundName:lower()
			for _, sound_pattern in ipairs(vanilladeathsounds) do
				if string.find(current_sound, sound_pattern) then
					return false
				end
			end
        end)

        hooked = true
    end


end)

net.Receive("EndDeathlyQuiet", function()
    hook.Remove("EntityEmitSound", "DeathlyQuietOverrideHook")
    hooked = false
end)