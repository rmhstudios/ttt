local EVENT = {}
EVENT.Title = ""
EVENT.AltTitle = "Party Games"
EVENT.ExtDescription = "Triggers a random minigame"
EVENT.id = "partygames"
EVENT.Categories = {"eventtrigger", "largeimpact", "lame"}
EVENT.MaxRoundCompletePercent = 5
EVENT.SingleUse = true
EVENT.IsEnabled = false -- cannot be triggered organically, only when forced by the Minigames role pack

local playedMinigames = {}

local shootoutBag = {} -- current queue of shootouts to draw from

local function shuffleInPlace(t)
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
end

local function notYetPlayed(minigame)
    for _, value in ipairs(playedMinigames) do
        if value == minigame then
            print("PARTY GAMES: " .. minigame .. " has already been played")
            return false
        end
    end
    print("PARTY GAMES: " .. minigame .. " is PLAYABLE and has not yet been played")
    return true
end

local function buildShootoutList()
    local shootouts = {}

    if Randomat:CanEventRun("battleroyale") then table.insert(shootouts, "battleroyale") end
    if Randomat:CanEventRun("deathmatch") then table.insert(shootouts, "deathmatch") end
    if Randomat:CanEventRun("battleroyale2") then table.insert(shootouts, "battleroyale2") end
    if Randomat:CanEventRun("morality") then table.insert(shootouts, "morality") end

    return shootouts
end

local function buildModifierList()
    local mods = {}

    if Randomat:CanEventRun("western") then table.insert(mods, "western") end
    if Randomat:CanEventRun("doground") then table.insert(mods, "doground") end
    if Randomat:CanEventRun("gungame") then table.insert(mods, "gungame") end
    if Randomat:CanEventRun("gungame2") then table.insert(mods, "gungame2") end
    if Randomat:CanEventRun("gungame3") then table.insert(mods, "gungame3") end
    if Randomat:CanEventRun("grenadegame") then table.insert(mods, "grenadegame") end
    if Randomat:CanEventRun("scoutsonly") then table.insert(mods, "scoutsonly") end
    if Randomat:CanEventRun("randomweapon") then table.insert(mods, "randomweapon") end
    if Randomat:CanEventRun("harpoon") then table.insert(mods, "harpoon") end
    if Randomat:CanEventRun("combinationlock") then table.insert(mods, "combinationlock") end
    if Randomat:CanEventRun("typeracer") then table.insert(mods, "typeracer") end
    if Randomat:CanEventRun("christmascheer") then table.insert(mods, "christmascheer") end
    if Randomat:CanEventRun("boxingday") then table.insert(mods, "boxingday") end
    if Randomat:CanEventRun("narbacularswap") then table.insert(mods, "narbacularswap") end
    if Randomat:CanEventRun("givepieceachance") then table.insert(mods, "givepieceachance") end
    if Randomat:CanEventRun("grave") then table.insert(mods, "grave") end
    if Randomat:CanEventRun("pocket") then table.insert(mods, "pocket") end
    if Randomat:CanEventRun("yeti") then table.insert(mods, "yeti") end
    if Randomat:CanEventRun("avengers") then table.insert(mods, "avengers") end
    if Randomat:CanEventRun("clear") then table.insert(mods, "clear") end
    if Randomat:CanEventRun("faceplant") then table.insert(mods, "faceplant") end
    if Randomat:CanEventRun("holograms") then table.insert(mods, "holograms") end
    if Randomat:CanEventRun("ruinedinediting") then table.insert(mods, "ruinedinediting") end
    if Randomat:CanEventRun("cbfastcache") then table.insert(mods, "cbfastcache") end
    if Randomat:CanEventRun("mathracer") then table.insert(mods, "mathracer") end
    if Randomat:CanEventRun("bees") then table.insert(mods, "bees") end
    if Randomat:CanEventRun("placeseveryone") then table.insert(mods, "placeseveryone") end
    if Randomat:CanEventRun("rocketscience") then table.insert(mods, "rocketscience") end
    if Randomat:CanEventRun("freespirits") then table.insert(mods, "freespirits") end
	if Randomat:CanEventRun("startreactor") then table.insert(mods, "startreactor") end
	if Randomat:CanEventRun("airswimming") then table.insert(mods, "airswimming") end
	if Randomat:CanEventRun("pointandclickadventure") then table.insert(mods, "pointandclickadventure") end
	if Randomat:CanEventRun("slowonthedraw") then table.insert(mods, "slowonthedraw") end
	if Randomat:CanEventRun("pocketarsenal") then table.insert(mods, "pocketarsenal") end
	if Randomat:CanEventRun("wegotarunner") then table.insert(mods, "wegotarunner") end
	if Randomat:CanEventRun("wegotarunner") then table.insert(mods, "wegotarunner") end

    return mods
end

-- Get next shootout from the bag, refilling+reshuffling when empty
local function nextShootoutFromBag()
    if #shootoutBag == 0 then
        shootoutBag = buildShootoutList()
        if #shootoutBag == 0 then return nil end
        shuffleInPlace(shootoutBag)
        print("Party Games: Shootout bag refilled and shuffled.")
    end

    -- Pop from end for O(1)
    local chosen = shootoutBag[#shootoutBag]
    shootoutBag[#shootoutBag] = nil
    return chosen
end

function EVENT:Begin()
    -- unique minigames
    local minigameRandomats = {}

    if Randomat:CanEventRun("murder") and notYetPlayed("murder") then table.insert(minigameRandomats, "murder") end
    if Randomat:CanEventRun("prophunt") and notYetPlayed("prophunt") then table.insert(minigameRandomats, "prophunt") end

    local horrorEnabled = GetConVar("ttt_randomat_horror") and GetConVar("ttt_randomat_horror"):GetBool()
    if horrorEnabled and notYetPlayed("horror") then
        table.insert(minigameRandomats, "horror")
    end

    if Randomat:CanEventRun("jesters") and notYetPlayed("jesters") then table.insert(minigameRandomats, "jesters") end

    local teambuildingEnabled = GetConVar("ttt_randomat_teambuilding") and GetConVar("ttt_randomat_teambuilding"):GetBool()
    if teambuildingEnabled and notYetPlayed("teambuilding") then
        table.insert(minigameRandomats, "teambuilding")
    end

    local yjmmle = GetConVar("ttt_randomat_youjustmademylist") and GetConVar("ttt_randomat_youjustmademylist"):GetBool()
    if yjmmle and notYetPlayed("youjustmademylist") then
        table.insert(minigameRandomats, "youjustmademylist")
    end

    if Randomat:CanEventRun("amongus") and notYetPlayed("amongus") then table.insert(minigameRandomats, "amongus") end

    local alivePlys = self:GetAlivePlayers(true)
    if Randomat:CanEventRun("poker") and (#alivePlys < 8) and notYetPlayed("poker") then
        table.insert(minigameRandomats, "poker")
    end

    if Randomat:CanEventRun("realgungame") and notYetPlayed("realgungame") then table.insert(minigameRandomats, "realgungame") end
    if Randomat:CanEventRun("tf2") and notYetPlayed("tf2") then table.insert(minigameRandomats, "tf2") end
    if Randomat:CanEventRun("infected") and notYetPlayed("infected") then table.insert(minigameRandomats, "infected") end
	if Randomat:CanEventRun("baitshark") and notYetPlayed("baitshark") then table.insert(minigameRandomats, "baitshark") end

    -- If there are minigames left, do one
    if #minigameRandomats > 0 then
        local chosenMinigame = minigameRandomats[math.random(#minigameRandomats)]
        table.insert(playedMinigames, chosenMinigame)
        Randomat:TriggerEvent(chosenMinigame, self.owner)
        return
    end

    -- Otherwise do a shootout from the rotating bag, plus a random modifier (if any)
    print("Party Games: There are no mini games left to play! Time for a shootout.")

    local chosenShootout = nextShootoutFromBag()
    if not chosenShootout then
        print("Party Games: No shootouts are currently runnable either. Nothing to trigger.")
        return
    end

    Randomat:TriggerEvent(chosenShootout, self.owner)

    local pvpModifiers = buildModifierList()
    if #pvpModifiers > 0 then
        local chosenModifier = pvpModifiers[math.random(#pvpModifiers)]
        timer.Simple(5, function()
            if Randomat and chosenModifier and GetRoundState() == ROUND_ACTIVE then -- RMH: round may have ended
                Randomat:TriggerEvent(chosenModifier, self.owner)
            end
        end)
    else
        print("Party Games: No PVP modifiers runnable, skipping modifier.")
    end
end

function EVENT:Condition()
    -- Don't allow this event to be triggered by other Random-inducing events like Randomn xN
    if not GetConVar("randomat_partygames_triggerbyotherrandom"):GetBool() and Randomat:IsEventActive("randomxn") then return false end
    return true
end

function EVENT:GetConVars()
    local checks = {}
    for _, v in ipairs({"triggerbyotherrandom"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(checks, {
                cmd = v,
                dsc = convar:GetHelpText()
            })
        end
    end
    return checks
end

Randomat:register(EVENT)
