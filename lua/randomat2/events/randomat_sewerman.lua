local EVENT = {}
EVENT.Title = "Sewer Man"
EVENT.ExtDescription = "There is a sewer man."
EVENT.id = "sewerman"
EVENT.Categories = {"fun", "rolechange", "smallimpact"}
EVENT.MinPlayers = 3


util.AddNetworkString("SewerManBegin")
util.AddNetworkString("SewerManEnd")
util.AddNetworkString("RdmtSewermanMessage")

local rushConvarValue
local evenTriggered = false

CreateConVar("randomat_sewermanmessage_timer_min", 11, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The minimum time before one of the sewer man's messages is sent", 1, 120)
CreateConVar("randomat_sewermanmessage_timer_max", 28, {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "The maximum time before one of the sewer man's messages is sent", 1, 120)
CreateConVar("randomat_sewerman_damage", 1, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "The amount of health the sewer man will lose each interval that he's not the lowest player", 0, 5)
CreateConVar("randomat_sewerman_healing", 1, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "The amount of health the sewer man will heal each interval he is the lowest player", 0, 25)
CreateConVar("randomat_sewerman_watereffect", 2, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "The amount the sewer man's max health goes up by each interval when he is in water", 0, 5)
CreateConVar("randomat_sewerman_damage_delay", 6, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "The delay before damage to the sewer man for not being the lowest starts", 1, 60)
CreateConVar("randomat_sewerman_damage_interval", 2, {FCVAR_NOTIFY, FCVAR_ARCHIVE}, "How often the sewer man will take damage/healing based on where he is", 1, 60)

local sewermanMessages = {}
table.insert(sewermanMessages, "i am but a lowly sewer man")
table.insert(sewermanMessages, "the sewers are my home")
table.insert(sewermanMessages, "dont judge me")
table.insert(sewermanMessages, "they call me the sewer man...")
table.insert(sewermanMessages, "everyone judges you when you are a sewer man")
table.insert(sewermanMessages, "i long for my sewers")
table.insert(sewermanMessages, "the sewers... how i have missed you")
table.insert(sewermanMessages, "i am ever so tired, sir")
table.insert(sewermanMessages, "i am ever so thirsty, sir")
table.insert(sewermanMessages, "its lonely... being a sewer man...")
table.insert(sewermanMessages, "its sewer time")
table.insert(sewermanMessages, "thank heavens for our precious sewers")
table.insert(sewermanMessages, "anyone seen any good sewers around here")
table.insert(sewermanMessages, "i am ever so tired, sir")
table.insert(sewermanMessages, "ive been so thirsty... one coffee is all i ask")
table.insert(sewermanMessages, "i was born in these sewers... i will die in these sewers...")
table.insert(sewermanMessages, "my sewers! oh my sewers!")
table.insert(sewermanMessages, "i wasn't always a sewer man")
table.insert(sewermanMessages, "my beautiful beautiful sewers")
table.insert(sewermanMessages, "can someone please point me to the sewers")
table.insert(sewermanMessages, "if you need me i'll be in yonder sewer")
table.insert(sewermanMessages, "the sewer! the sewer, oh!")
table.insert(sewermanMessages, "i don't need rest... i only need my sewers")
table.insert(sewermanMessages, "the sewers are where i belong")
table.insert(sewermanMessages, "a life without sewers is no life at all")
table.insert(sewermanMessages, "theyre my sewers! mine!")
table.insert(sewermanMessages, "one drop of coffee is all i ask")
table.insert(sewermanMessages, "youll stay out of my sewers if you know whats good for you")
table.insert(sewermanMessages, "i find myself in need of... you guessed it... sewers")
table.insert(sewermanMessages, "sewers are all i really think about")
table.insert(sewermanMessages, "i guess im just a sewers kind of guy")
table.insert(sewermanMessages, "ever wondered why they call me sewer man?")
table.insert(sewermanMessages, "please point me to the nearest sewer")
table.insert(sewermanMessages, "id like passage to your finest sewer please")
table.insert(sewermanMessages, "sewers?")
table.insert(sewermanMessages, "sewers...")
table.insert(sewermanMessages, "its not that i love sewers... well... i suppose i do")
table.insert(sewermanMessages, "i cant be the only sewer man here surely")
table.insert(sewermanMessages, "i guess i just have a thing for sewers")
table.insert(sewermanMessages, "sewers... sewers...")
table.insert(sewermanMessages, "sewers sewers sewers")
table.insert(sewermanMessages, "im always happy when im in the sewers")
table.insert(sewermanMessages, "i dont recall how i became a sewer man... but its a living...")
table.insert(sewermanMessages, "off i go again... into the sewers...")
table.insert(sewermanMessages, "i dont need sunlight when i have my sewers")
table.insert(sewermanMessages, "im the sewer man")
table.insert(sewermanMessages, "the sewers are where i belong. there's no shame in that.")
table.insert(sewermanMessages, "my parents didn't want a sewer man for a son. too bad.")
table.insert(sewermanMessages, "yep... thats a sewer alright")
table.insert(sewermanMessages, "sewer man by name, sewer man by nature")
table.insert(sewermanMessages, "you guys have to try these sewers")
table.insert(sewermanMessages, "STAY OUT OF MY SEWERS")
table.insert(sewermanMessages, "ive become one with the sewers")
table.insert(sewermanMessages, "get me to the sewers at once")
table.insert(sewermanMessages, "the sewer water heals me... nourishes me...")
table.insert(sewermanMessages, "precious sewer water... my ambrosia!")
table.insert(sewermanMessages, "i can't get enough of these sewers")
table.insert(sewermanMessages, "its never enough")
table.insert(sewermanMessages, "dont get between a man and his sewers")
table.insert(sewermanMessages, "thats not a sewer is it? oh! oh i think it is!")
table.insert(sewermanMessages, "welcome to my sewery abode")
table.insert(sewermanMessages, "if anyone needs me i'll be in the sewers")
table.insert(sewermanMessages, "its like a sewer down here... oh right")
table.insert(sewermanMessages, "heading to the sewer")
table.insert(sewermanMessages, "i need to go deeper into the deep dark sewers")
table.insert(sewermanMessages, "sewers all day sewers all night")
table.insert(sewermanMessages, "no food. no sleep. just sewers.")
table.insert(sewermanMessages, "hanging out in the sewer")
table.insert(sewermanMessages, "im in the sewer right now more or less")
table.insert(sewermanMessages, "i need sewers like a plant needs rain")
table.insert(sewermanMessages, "my sewers, my sewers")
table.insert(sewermanMessages, "let me in the sewers immediately")
table.insert(sewermanMessages, "i can stop whenever i want")
table.insert(sewermanMessages, "dont take me away from my sewers")
table.insert(sewermanMessages, "sewers! i simply must")
table.insert(sewermanMessages, "you guys just have to check out this sewer i found")
table.insert(sewermanMessages, "i could go for a good sewer right about now")
table.insert(sewermanMessages, "mmmmm sewers....")
table.insert(sewermanMessages, "sorry if im breathing heavily... sewers just have that effect on me")
table.insert(sewermanMessages, "sewers do it for me every time")
table.insert(sewermanMessages, "theres nothing wrong with liking sewers")
table.insert(sewermanMessages, "no one knows the sewers like i do")
table.insert(sewermanMessages, "the sewers are like heaven, just in the opposite direction")
table.insert(sewermanMessages, "man oh man these sewers")
table.insert(sewermanMessages, "sewers! theres the rub")
table.insert(sewermanMessages, "without my sewers i am nothing")
table.insert(sewermanMessages, "you cant take my sewers from me")
table.insert(sewermanMessages, "do you guys think im weird")
table.insert(sewermanMessages, "its not healthy for me to be away from my sewers")
table.insert(sewermanMessages, "anyone want to talk sewers with me")
table.insert(sewermanMessages, "whats my favourite sewer?  honestly i could not say")
table.insert(sewermanMessages, "this is probably in my top 10 sewers.  definitely in my top 100")
table.insert(sewermanMessages, "sewer water is good for you")
table.insert(sewermanMessages, "im a moderator on the sewers subreddit")
table.insert(sewermanMessages, "theres a lesson in all of this")
table.insert(sewermanMessages, "i wouldnt call myself a sewer connoisseur... well.. maybe i would")
table.insert(sewermanMessages, "this sewer aint big enough for the both of us")
table.insert(sewermanMessages, "i didnt spend three years at the sewer man academy for nothing")
table.insert(sewermanMessages, "a sewer perchance? oh yes")
table.insert(sewermanMessages, "if youve never lived in a sewer youve never lived")
table.insert(sewermanMessages, "this sewer is all for me. all. for. me.")
table.insert(sewermanMessages, "mana from heaven! a sewer!")
table.insert(sewermanMessages, "thats a nice sewer right there if i do say so myself")
table.insert(sewermanMessages, "i know a fine sewer when i see one")
table.insert(sewermanMessages, "ive never seen a sewer i didnt like")
table.insert(sewermanMessages, "this is a sewer right")
table.insert(sewermanMessages, "i could spend my whole life in the sewers. i mean i have")
table.insert(sewermanMessages, "can i just say something... i feel like you guys really get me...")
table.insert(sewermanMessages, "dont knock it til you try it")
table.insert(sewermanMessages, "you people wouldnt know a good sewer if it was right under your nose")
table.insert(sewermanMessages, "i dont suppose theres any sewer women around here?")
table.insert(sewermanMessages, "they tried to make me stop going in the sewers")
table.insert(sewermanMessages, "if you want me out of the sewers youll have to kill me")
table.insert(sewermanMessages, "i love the sewers")
table.insert(sewermanMessages, "i so love the sewers")
table.insert(sewermanMessages, "sewers... i need in the sewers...")
table.insert(sewermanMessages, "i will stay in the sewers if you dont mind")
table.insert(sewermanMessages, "you can take the man out of the sewer but you cant take the sewer out of the man")
table.insert(sewermanMessages, "im a sewer man like my father and his father before him")
table.insert(sewermanMessages, "its not a crime to be a sewer man")
table.insert(sewermanMessages, "sewers made me who i am today")
table.insert(sewermanMessages, "take me to the sewers... now!!")
table.insert(sewermanMessages, "i cant be away from the sewers for too long")
table.insert(sewermanMessages, "let me at those sewers")
table.insert(sewermanMessages, "my heart longs for the sewers")
table.insert(sewermanMessages, "sewers now and forever")
table.insert(sewermanMessages, "you never forget your first sewer")
table.insert(sewermanMessages, "the sewers are my natural habitat")
table.insert(sewermanMessages, "in the sewers, thats where i belong")
table.insert(sewermanMessages, "greetings from the sewers")
table.insert(sewermanMessages, "id give anything to stay in the sewers forever")
table.insert(sewermanMessages, "take me to the sewers, take me there please")
table.insert(sewermanMessages, "if i could be a sewer i would")
table.insert(sewermanMessages, "sewers are so special")
table.insert(sewermanMessages, "they tried to stop me going in the sewers. didnt work")
table.insert(sewermanMessages, "im back on my bullshit")
table.insert(sewermanMessages, "this isnt a phase. its who i am.")
table.insert(sewermanMessages, "people can be so cruel")
table.insert(sewermanMessages, "back in the saddle and back in the sewer")
table.insert(sewermanMessages, "no one likes sewers more than me")
table.insert(sewermanMessages, "the sewer water revitalises me... makes me whole...")
table.insert(sewermanMessages, "is there any sewer water? ive been ever so thirsty")
table.insert(sewermanMessages, "sewer water is good for you")
table.insert(sewermanMessages, "if anyone has any coffee... please pour it down into the sewer... i thirst for it")
table.insert(sewermanMessages, "the lord gives his strongest sewer men his smelliest sewers")
table.insert(sewermanMessages, "when it comes to sewers, im something of an expert")
table.insert(sewermanMessages, "when i am in a sewer i can feel myself growing stronger")
table.insert(sewermanMessages, "the sewers are my domain. enter at your peril...")
table.insert(sewermanMessages, "coffee... someone pour a humble sewer man a coffee...")
table.insert(sewermanMessages, "enter my sewers and you will know pain")



local function SendSewerManMessage(sewermanMessage,speaker)
    net.Start("RdmtSewermanMessage")
    net.WriteString(sewermanMessage)
	net.WriteString(speaker)
    net.Broadcast()
end

function EVENT:Begin()

    evenTriggered = true
    net.Start("SewerManBegin")
    net.Broadcast()
    -- Fix to bug where the old man is invincible when manually set like below (Also don't want the adrenaline rush anyway for the mud scientist)
    rushConvarValue = GetConVar("ttt_oldman_adrenaline_rush"):GetInt()
    GetConVar("ttt_oldman_adrenaline_rush"):SetInt(0)
    -- Changed name of old man to mud scientist in net message
    local sewerMan = self:GetAlivePlayers(true)[1]
    self:StripRoleWeapons(sewerMan)
    sewerMan:SetRole(ROLE_OLDMAN)
	SendFullStateUpdate()
	
	local sewercolour = Color( 186, 134, 45) 
	sewerMan:SetColor(sewercolour)
	
	local sewerManusername = sewerMan:Nick() -- RMH: was a global
	
	self:SmallNotify(sewerManusername .. " is a sewer man.")
	timer.Simple( 1, function()
      PrintMessage( HUD_PRINTTALK, sewerManusername .. " is a sewer man.")
    end)
	
	timer.Simple(5, function()
        sewerMan:PrintMessage(HUD_PRINTCENTER, "You are a sewer man.\nYou take damage if you aren't the lowest player in the map.\nBeing in water slowly increases your max health.\nSee if you can find a sewer to hide in.")
        sewerMan:PrintMessage(HUD_PRINTTALK, "You are a sewer man.\nYou take damage if you aren't the lowest player in the map.\nBeing in water slowly increases your max health.\nSee if you can find a sewer to hide in.")
    end)
	
	local damage = GetConVar("randomat_sewerman_damage"):GetInt()
	local healing = GetConVar("randomat_sewerman_healing"):GetInt()
	local watereffect = GetConVar("randomat_sewerman_watereffect"):GetInt()
    local delay = GetConVar("randomat_sewerman_damage_delay"):GetInt()
    local interval = GetConVar("randomat_sewerman_damage_interval"):GetInt()
    local adjusted = false
	
	
	--damage timer----------------------------------------------------------------------------------------
    timer.Create("RdmtSewerManDamage", delay, 0, function()
        if not adjusted then
            adjusted = true
            timer.Adjust("RdmtSewerManDamage", interval)
        end

        local lowest_ply = nil
        local lowest_z = math.huge
		
		if sewerMan:WaterLevel() > 0 then --if sewer man is in water, his max health goes up
			sewerMan:SetMaxHealth(sewerMan:GetMaxHealth() + watereffect)
		end
		
        -- Randomize this so if multiple players are at the same Z, it will choose one randomly
		
        for _, ply in ipairs(self:GetAlivePlayers(true)) do
            local pos = ply:GetPos()
            if pos.z < lowest_z then
                lowest_z = pos.z
                lowest_ply = ply
            end
        end
		
			local sewermanislowest = false
			if sewerMan == lowest_ply then
				sewermanislowest = true
			end
			
       		if not sewermanislowest then 
				if sewerMan:Alive() then
					local dmginfo = DamageInfo()
					dmginfo:SetDamage(damage)
					dmginfo:SetAttacker(game.GetWorld())
					dmginfo:SetInflictor(game.GetWorld())
					dmginfo:SetDamageType(DMG_BULLET)
					dmginfo:SetDamageForce(Vector(0, 0, 0))
					sewerMan:TakeDamageInfo(dmginfo)

					sewerMan:PrintMessage(HUD_PRINTCENTER, "SEWER MAN:\nYou're taking damage because you're not lower than everyone else!\nYou must go deeper or kill the others on the same level!")
				end
			elseif sewermanislowest then
				if sewerMan:Alive() then
					sewerMan:SetHealth(math.Clamp(sewerMan:Health() + healing, 1, sewerMan:GetMaxHealth())) --heals sewer man
				end
			end
    end)
	
	
	
	--messagestimer----------------------
	table.Shuffle(sewermanMessages)
	local delay_min = GetConVar("randomat_sewermanmessage_timer_min"):GetInt()
    local delay_max = math.max(delay_min, GetConVar("randomat_sewermanmessage_timer_max"):GetInt())
    local delay = math.random(delay_min, delay_max)
	local speaker = sewerMan:Nick() -- RMH: was a global
    timer.Create("SewermanMessageDelay", delay, 0, function()
        local sewermanMessage = sewermanMessages[math.random(1, #sewermanMessages)]
		if sewerMan:Alive() then
			SendSewerManMessage(sewermanMessage,speaker)
		end
	end)
	
end

function EVENT:End()
	timer.Remove("SewermanMessageDelay")
	timer.Remove("RdmtSewerManDamage")
	
    if not evenTriggered then return end
    evenTriggered = false
    net.Start("SewerManEnd")
    net.Broadcast()
	local smmessage = "MORAL:  There was a sewer man."
	timer.Simple(3, function()
		PrintMessage(HUD_PRINTTALK, smmessage)
        self:SmallNotify(smmessage)
		if rushConvarValue then
			GetConVar("ttt_oldman_adrenaline_rush"):SetInt(rushConvarValue)
		end
    end)
	timer.Simple(2, function()
		if sewerMan:Alive() then
			SendSewerManMessage(sewermanMessage,speaker)
		end
	end)

end


-- Disallow french randomat to trigger at the same time as either event's role renaming may persist between rounds
function EVENT:Condition()
	-- RMH: needs the Custom Roles Old Man (and its convars); has_oldmanalready was a global that, once set,
	-- disabled this event for the rest of the map
	if not Randomat:CanRoleSpawn(ROLE_OLDMAN) or not ConVarExists("ttt_oldman_adrenaline_rush") then return false, "The Old Man role is not available" end
	local has_oldmanalready = false
	 ----check if there is an old man
	for _, v in ipairs(self:GetAlivePlayers()) do
        if v:GetRole() == ROLE_OLDMAN then
            has_oldmanalready = true
        end
    end

    -- don't run this event if there's an old man
    if has_oldmanalready then
		return false
	end
	 

    return ConVarExists("ttt_oldman_enabled") and not Randomat:IsEventActive("french") and not Randomat:IsEventActive("mudscientist") 
end


function EVENT:GetConVars()
    local sliders = {}
    for _, v in ipairs({"timer_min", "timer_max", "healing", "watereffect", "damage", "damage_delay", "damage_interval"}) do
        local name = "randomat_" .. self.id .. "_" .. v
        if ConVarExists(name) then
            local convar = GetConVar(name)
            table.insert(sliders, {
                cmd = v,
                dsc = convar:GetHelpText(),
                min = convar:GetMin(),
                max = convar:GetMax(),
                dcm = 0
            })
        end
    end
    return sliders
end

Randomat:register(EVENT)