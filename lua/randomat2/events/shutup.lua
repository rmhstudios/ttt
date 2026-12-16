local EVENT = {}

EVENT.Title = {
    { text = "SHUT " },
    { text = "UP", bold = true, underline = true },
    { text = "!" }
}
EVENT.Description = "Disables all sounds for the duration of the event"
EVENT.id = "shutup"
EVENT.Categories = {"moderateimpact"}

function EVENT:Begin()
    -- Wait a second before implementing this
    -- RMH: was a ConCommand to every player on every server tick (and the delayed AddHook outlived the event
    -- when it ended within a second). The fade holds for 1 s, so refreshing it twice a second is enough.
    timer.Create("RMH_RdmtShutUp", 0.5, 0, function()
        for _, v in player.Iterator() do
            v:ConCommand("soundfade 100 1")
        end
    end)
end

function EVENT:End()
    timer.Remove("RMH_RdmtShutUp")
end

Randomat:register(EVENT)