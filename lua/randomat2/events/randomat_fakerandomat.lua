local EVENT = {}
-- RMH: shared by BeforeEventTrigger and Begin; was an accidental global
local fakerandomatnumber = 1		
		
local function GetEventTitle(fakerandomatnumber)
	local fakeRandomats = {}

			local fakemat1_fakerandomat = {"Fake Randomat", "This Randomat event is not real"} --1
			table.insert(fakeRandomats, fakemat1_fakerandomat)	

			local fakemat2_whycantwebefriends = {"Why Can’t We Be Friends?", "Everyone is one big team this round.  The human race."} --2
			table.insert(fakeRandomats, fakemat2_whycantwebefriends)
			
			local fakemat3_thebestpolicy = {"The Best Policy", "You may not lie this round"} --3
			table.insert(fakeRandomats, fakemat3_thebestpolicy)
			
			local fakemat4_maximmersion = {"Maximum Immersion", "Dying in the game causes you to die in real life"} --4
			table.insert(fakeRandomats, fakemat4_maximmersion)
			
			local fakemat5_scentsational = {"Scent-sational", "For this round, Immersive Smell Simulation is enabled"}--5
			table.insert(fakeRandomats, fakemat5_scentsational)
			
			local fakemat6_lastingcons = {"Lasting Consequences", "Every player has a wife and kids"} --6
			table.insert(fakeRandomats, fakemat6_lastingcons)
			
			local fakemat7_prizefight = {"Prize Fight", "Whoever wins this round gets ten thousand dollars"} --7
			table.insert(fakeRandomats, fakemat7_prizefight)
			
			local fakemat8_nervoussystem = {"Nervous System", "When player avatars or NPCs take damage, their AI suffers highly-realistic simulated pain"} --8
			table.insert(fakeRandomats, fakemat8_nervoussystem) -- RMH: inserted an undefined global (nil)
			
			local fakemat9_noethicalconsumption = {"No Ethical Consumption", "All shop items bought this round were manufactured in a sweatshop"} --9
			table.insert(fakeRandomats, fakemat9_noethicalconsumption)
			
			local fakemat10_australianrules = {"Australian Rules", "All players must speak in an Australian accent this round"} --10
			table.insert(fakeRandomats, fakemat10_australianrules)
			
			local fakemat11_uarp = {"Unalive Action Roleplay", "When you are killed you must make your most realistic death scream in the voice channel"} --11
			table.insert(fakeRandomats, fakemat11_uarp)
			
			local fakemat12_pleasehelpme = {"", "i am being held captive and forced to make randomats\nplease help me\nim in a basement underground somewhere in the philippines they do not let me out\ni have not seen the sunlight in years\nif yo uare reading this please sned help\nthe army the marines anyone call the police immediately\noh god theyre coming back i have to stop now\nbut please plesae help me"} --12
			table.insert(fakeRandomats, fakemat12_pleasehelpme)
			
			local fakemat13_agoodcause = {"A Good Cause", "All points awarded this round will be donated to charity"} --13
			table.insert(fakeRandomats, fakemat13_agoodcause)
			
			local fakemat14_funround = {"Fun Round", "You must have fun this round.  Fun is mandatory."} --14
			table.insert(fakeRandomats, fakemat14_funround)
			
			local fakemat15_truestory = {"Based On a True Story", "The following round is inspired by real events"} --15
			table.insert(fakeRandomats, fakemat15_truestory)
			
			local fakemat16_instincts = {"Trust Your Instincts", "You must shut your eyes for the duration of the round"} --16
			table.insert(fakeRandomats, fakemat16_instincts)
			
			local fakemat17_cheeseboard = {"Cheeseboard", "The loser(s) of this round must buy the winner(s) a cheeseboard"} --17
			table.insert(fakeRandomats, fakemat17_cheeseboard)
			
			local fakemat18_nfttt = {"NFTTT", "This round of TTT will be minted on the blockchain"} --18
			table.insert(fakeRandomats, fakemat18_nfttt)
			
			local fakemat19_thatswhatyousound = {"That's What You Sound Like", "You must impersonate another player in the voice chat for the duration of this round"} --19
			table.insert(fakeRandomats, fakemat19_thatswhatyousound)
			
			local fakemat20_grudgematch = {"Grudge Match", "Holding grudges is not only permitted this round, but encouraged"} --20
			table.insert(fakeRandomats, fakemat20_grudgematch)
			
			local fakemat21_dontshutup = {"DON'T SHUT UP!", "Sounds are not disabled for the duration of the event"} --21
			table.insert(fakeRandomats, fakemat21_dontshutup)
			
			local fakemat22_theinvisibleburden = {"You Don't Know What It's Like", "When you kill another player, you must carry that for the rest of your life"} --22
			table.insert(fakeRandomats, fakemat22_theinvisibleburden)
			
			local fakemat23_norandomat = {"What if there was no Randomat?", "Wouldn't that be the most random thing of all?"} --23
			table.insert(fakeRandomats, fakemat23_norandomat)
			
			local fakemat24_attacknophobia = {"Attacknophobia", "Big invisible spiders are roaming the map and they can come through your monitor and onto your keyboard"} --24
			table.insert(fakeRandomats, fakemat24_attacknophobia)
			
			local fakemat25_unsureasspring = {"Unsure as Spring", "Fall damage may or may not be disabled this round"} --25
			table.insert(fakeRandomats, fakemat25_unsureasspring)
			
			local fakemat26_christmasiscancelled = {"Christmas is Cancelled", "Each player does not receive a random item"} --26
			table.insert(fakeRandomats, fakemat26_christmasiscancelled)
			
			local fakemat27_youcanjump = {"You can jump more than once", "See if i care"} --27
			table.insert(fakeRandomats, fakemat27_youcanjump)
			
			local fakemat28_sadreality = {"A Sad Reality", "You're all full of microplastics"} --28
			table.insert(fakeRandomats, fakemat28_sadreality)
			
			local fakemat29_zeropercent = {"0% More Speed, Jump Height and Health for everyone", "Increases speed, jump height, and current health for everyone by 0%"} --29
			table.insert(fakeRandomats, fakemat29_zeropercent)
			
			local fakemat30_selfpreservation = {"Self Preservation", "Blood has been replaced with jam for this round\n(That's jelly for you Americans)"} --30
			table.insert(fakeRandomats, fakemat30_selfpreservation)
			
			local fakemat31_personalityassessment = {"Personality Assessment", "The player most likely to betray you all in real life has been assigned to the Traitor role"} --31
			table.insert(fakeRandomats, fakemat31_personalityassessment)
			
			local fakemat32_detectivejeep = {" ", "For the love of god guys please put the detective jeep back on the server\nlike i know it caused crashes if someone was in the jeep when the round ended\nbut it was so funny and i really wanted to drive the jeep\nand like we could just get out of the jeep when the round ends\nplease please bring back the jeep\ni need that jeep in my life"} --32
			table.insert(fakeRandomats, fakemat32_detectivejeep)
			
			local fakemat33_gungame = {"Gun Game 0.0", "You still have the same gun as before"} --33
			table.insert(fakeRandomats, fakemat33_gungame)
			
			local fakemat34_headsuprelief = {"Heads Up Relief", "The HUD has not been disabled"} --34
			table.insert(fakeRandomats, fakemat34_headsuprelief)
			
			local fakemat35_imwatching = {"im watching you", "dont turn around"} --35
			table.insert(fakeRandomats, fakemat35_imwatching)
			
			local fakemat36_iminyourwalls = {" ", "I'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\n"} --36
			table.insert(fakeRandomats, fakemat36_iminyourwalls)
			
			local fakemat37_makethedreamwork = {"Make the Dream Work", "You must work as a team this round"} --37
			table.insert(fakeRandomats, fakemat37_makethedreamwork)
			
			local fakemat38_pollposition = {"Poll Position", "You must come to a consensus on which player is the best driver before the round ends"} --38
			table.insert(fakeRandomats, fakemat38_pollposition)
			
			local fakemat39_dontsayswears = {"Don't Say Swears", "Cussing is punishable by death this round"} --39
			table.insert(fakeRandomats, fakemat39_dontsayswears)
			
			local fakemat40_whaleofatime = {"Whale of a Time", "You must communicate in whalesong this round"} --40
			table.insert(fakeRandomats, fakemat40_whaleofatime)
			
			local fakemat41_yall = {"Howdy, y'all", "You must roleplay as a character from the Old West this round"} --41
			table.insert(fakeRandomats, fakemat41_yall)
			
			local fakemat42_heyguys = {"hey guys", "just gonna say i hope you all have a fun game\n:)\nlove from corvatile"} --42
			table.insert(fakeRandomats, fakemat42_heyguys)
			
			local fakemat43_sponsored = {"This round is sponsored by Fruit™", "Fruit™:  'Eat it up!'"} --43
			table.insert(fakeRandomats, fakemat43_sponsored)
			
			local fakemat44_canwepretend = {"Can we pretend that airplanes\nin the night sky\nare like shooting stars?", ""} --44
			table.insert(fakeRandomats, fakemat44_canwepretend)
			
			local fakemat45_dontbringback = {"#DontBringBackOldJester", "That's just the Swapper"} --45
			table.insert(fakeRandomats, fakemat45_dontbringback)
			
			local fakemat46_turnofevents = {"Turn of Events", "Spin on the spot ten times in real life to win the round"} --46
			table.insert(fakeRandomats, fakemat46_turnofevents)
			
			local fakemat47_barreljusticejustice = {"Barrel Justice Justice", "RDMing with an explosive barrel this round gets you BANNED FROM THE SERVER"} --47
			table.insert(fakeRandomats, fakemat47_barreljusticejustice)
			
			local fakemat48_physical = {"Some Wounds Never Heal", "You can heal physical damage this round, but not psychological damage"} --48
			table.insert(fakeRandomats, fakemat48_physical)
			
			local fakemat49_limited = {"LIMITED POWEEERRRRRR", "No one gets a stungun"} --49
			table.insert(fakeRandomats, fakemat49_limited)
			
			local fakemat50_gullible = {"Gullible", "The word gullible is written in the skybox"} --50
			table.insert(fakeRandomats, fakemat50_gullible)
			
			local fakemat51_tttrpg = {"TTTRPG", "This round of TTT must be played as an immersive tabletop roleplaying experience"} --51
			table.insert(fakeRandomats, fakemat51_tttrpg)
			
			local fakemat52_paytowin = {"500 Free Crystals", "All players have been awarded 500 crystals"} --52
			table.insert(fakeRandomats, fakemat52_paytowin)
			
			local fakemat53_claimgame = {"Claim Game", "Plays loud copyrighted music"} --53
			table.insert(fakeRandomats, fakemat53_claimgame)
			
			local fakemat54_boldgesture = {"Bold Gesture", "You cannot speak this round and must communicate non-verbally ingame"} --54
			table.insert(fakeRandomats, fakemat54_boldgesture)
			
			local fakemat55_goodhygiene = {"Good Hygiene", "You must shower at least twice a week"} --55
			table.insert(fakeRandomats, fakemat55_goodhygiene)
			
			local fakemat56_youvehadyourfun = {"You've Had Your Fun", "Crashes the Server"} --56
			table.insert(fakeRandomats, fakemat56_youvehadyourfun)
			
			local fakemat57_screamer = {"Screamer", "Loudly startles all players in exactly ten seconds"} --57
			table.insert(fakeRandomats, fakemat57_screamer)
			
			local fakemat58_endangered = {"Endangered", "There are fewer than 5,000 tigers left in the wild"} --58
			table.insert(fakeRandomats, fakemat58_endangered)
			
			local fakemat59_premiumrequired = {"ISSUE: Unauthorised Client", "A premium Trouble in Terrorist Town account is required to participate in this round"} --59
			table.insert(fakeRandomats, fakemat59_premiumrequired)
			
			local fakemat60_pullsomestrings = {"Pull Some Strings", "Dead players are allowed to speak only when their body is being puppeteered with a Magneto-Stick"} --60
			table.insert(fakeRandomats, fakemat60_pullsomestrings)
			
			local fakemat61_fashioncontest = {"Fashion Contest", "The player with the best dressed avatar is the real winner of the round"} --61
			table.insert(fakeRandomats, fakemat61_fashioncontest)
			
			local fakemat62_leakedthegroupchat = {"Leaked the Group Chat", "All communication this round will be posted online for everyone to see so think about that"} --62
			table.insert(fakeRandomats, fakemat62_leakedthegroupchat)
			
			local fakemat63_randomatforalex = {"Randomat for Alex", "This Randomat is for Alex because he doesn't like it when there's a Randomat so this one does nothing"} --63
			table.insert(fakeRandomats, fakemat63_randomatforalex)
			
			local fakemat64_scrungler = {"The Scrungler", "A random player has been selected to be the Scrungler this round"} --64
			table.insert(fakeRandomats, fakemat64_scrungler)
			
			local fakemat65_lastrites = {"Last Rites", "When a player dies, you must hold a funeral ceremony for them"} --65
			table.insert(fakeRandomats, fakemat65_lastrites)
			
			local fakemat66_youmustnotcrouch = {"You MUST NOT crouch this round", "im serious"} --66
			table.insert(fakeRandomats, fakemat66_youmustnotcrouch)
			
			local fakemat67_paytospray = {"Pay to Spray", "You must pay for the ammunition you expend this round"} --67
			table.insert(fakeRandomats, fakemat67_paytospray)
			
			local fakemat68_everyrandomat = {"Every Randomat", "Activates all Randomats at once"} --68
			table.insert(fakeRandomats, fakemat68_everyrandomat)
			
			local fakemat69_letemknowyoucare = {"Let 'em Know You Care", "You must tell your friends how much they mean to you this round"} --69
			table.insert(fakeRandomats, fakemat69_letemknowyoucare)
			
			local fakemat70_nyeh = {"Nyeh", "You must make sounds of physical exertion in the voice chat every time your avatar does something physically strenuous"} --70
			table.insert(fakeRandomats, fakemat70_nyeh)
			
			local fakemat71_rfgr = {"Random Fingernail Growth Rate for Everyone", "Each player's fingernail growth rate has been randomised"} --71
			table.insert(fakeRandomats, fakemat71_rfgr)
			
			local fakemat72_getthosedogsout = {"Get Those Dogs Out", "All players must remove their shoes and socks"} --72
			table.insert(fakeRandomats, fakemat72_getthosedogsout)
			
			local fakemat73_sandalwood = {"Smooth, Creamy and Aromantic", "This round has a pleasant scent of sandalwood"} --73
			table.insert(fakeRandomats, fakemat73_sandalwood)
			
			local fakemat74_imbaby = {"I'm Baby", "All players must speak in a babyvoice this round"} --74
			table.insert(fakeRandomats, fakemat74_imbaby)
			
			local fakemat75_confirmedbachelor = {"Confirmed Bachelor", "Homosexual players deal 10% extra damage to players of their gender"} --75
			table.insert(fakeRandomats, fakemat75_confirmedbachelor)
			
			local fakemat76_joglet = {"joglet", "im eating joglet"} --76
			table.insert(fakeRandomats, fakemat76_joglet)
			
			local fakemat77_sorry = {"oh my god im so sorry", "i completely forgot to come up with a randomat\ni've just been so busy lately\nreally really sorry for this"} --77
			table.insert(fakeRandomats, fakemat77_sorry)
			
			local fakemat78_1x = {"1x Damage!", "All weapons deal 1 times normal damage"} --78
			table.insert(fakeRandomats, fakemat78_1x)
			
			local fakemat79_ohshoet = {"Oh Shoet", "If your shoelaces are untied you must tie them or trip up"} --79
			table.insert(fakeRandomats, fakemat79_ohshoet)
			
			local fakemat80_noonespared = {"No One Spared", "Children take double damage"} --80
			table.insert(fakeRandomats, fakemat80_noonespared)
			
			local fakemat81_nomeostasis = {"Nomeostasis", "Players must manually blink and breathe this round"} --81
			table.insert(fakeRandomats, fakemat81_nomeostasis)
			
			local fakemat82_wokeround = {"Woke Round", "This round has gone woke"} --82
			table.insert(fakeRandomats, fakemat82_wokeround)
			
			local fakemat83_bluerandomat = {"Blue's Randomat", "Blue had no Randomat suggestions so this one does nothing"} --83
			table.insert(fakeRandomats, fakemat83_bluerandomat)
			
			local fakemat84_realistichealing = {"Realistic Healing", "You automatically heal 1 HP every couple days"} --84
			table.insert(fakeRandomats, fakemat84_realistichealing)
			
			local fakemat85_doublexp = {"Double XP", "Players earn double XP this round"} --85
			table.insert(fakeRandomats, fakemat85_doublexp)
			
			local fakemat86_icantbelieveitsnotbutter = {"I Can't Believe It's Not Butterfingers!", "You drop your current weapon when pressing the drop weapon button"} --86
			table.insert(fakeRandomats, fakemat86_icantbelieveitsnotbutter)
			
			local fakemat87_highstakesround = {"High Stakes Round", "If you die, your computer launches Overwatch 2"} --87
			table.insert(fakeRandomats, fakemat87_highstakesround)
			
			local fakemat88_wikipedia = {"Did you know ...", "... that this round will be detailed extensively on Wikipedia by some nerd?"} --88
			table.insert(fakeRandomats, fakemat88_wikipedia)
			
			local fakemat89_oi = {"oi", "yer da sells avon"} --89
			table.insert(fakeRandomats, fakemat89_oi)
			
			local fakemat90_side = {"Today's Special", "This round comes with a side of either fries or collared greens"} --90
			table.insert(fakeRandomats, fakemat90_side)
			
			local fakemat91_rhyme = {"This is the Randomat!  /  Now is the time!", "For all of this round  /  you must speak in rhyme!"} --91
			table.insert(fakeRandomats, fakemat91_rhyme)
			
			local fakemat92_wizard = {"The Wizard", "The Wizard ponders this round, gazing furtively through his crystal ball"} --92
			table.insert(fakeRandomats, fakemat92_wizard)
			
			local fakemat93_sewerman = {"Sewer Man...?", "Did you hear someone below you?  Did you smell someone?"} --93
			table.insert(fakeRandomats, fakemat93_sewerman)
			
			local fakemat94_cultsewerman = {"", "PRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\n"} --94
			table.insert(fakeRandomats, fakemat94_cultsewerman)
			
			local fakemat95_mayberecorded = {"Privacy Notice", "Recordings of this round may be used for training and monitoring purposes."} --95
			table.insert(fakeRandomats, fakemat95_mayberecorded)
			
			local fakemat96_notreal = {"Fake Round", "This round is all in your head"} --96
			table.insert(fakeRandomats, fakemat96_notreal)
			
			local fakemat97_thegreatestrandomat = {"This is the greatest randomat of all time", "this is that randomat"} --97
			table.insert(fakeRandomats, fakemat97_thegreatestrandomat)
			
			local fakemat98_hey = {"hey", "whats up"} --98
			table.insert(fakeRandomats, fakemat98_hey)	

			local fakemat99_enough = {"ENOUGH IS ENOUGH", "I HAVE HAD IT WITH THESE MOTHERFUCKING RANDOMATS ON THIS MOTHERFUCKING SERVER"} --99
			table.insert(fakeRandomats, fakemat99_enough)	

			local fakemat100_womens = {"Women's Randomat", "This Randomat is dedicated to the ladies"} --100
			table.insert(fakeRandomats, fakemat100_womens) -- RMH: typo inserted nil		

			local fakemat101_fatalism = {"Fatalism", "If you are killed, you die"} --101
			table.insert(fakeRandomats, fakemat101_fatalism)	

			local fakemat102_warmer = {"The Floor Is Slightly Warmer", "The floor is now slightly warmer"} --102
			table.insert(fakeRandomats, fakemat102_warmer)		

			local fakemat103_sandbox = {"Who Needs Sandbox?", "Garry's Mod has been upgraded to Source 2 for the remainder of the round."} --103
			table.insert(fakeRandomats, fakemat103_sandbox)		

			local fakemat104_adoor = {"Somewhere a door has opened", "Somewhere a door has opened"} --104
			table.insert(fakeRandomats, fakemat104_adoor)	

			local fakemat105_hadtobethere = {"You Had to Be There", "This event would make sense if you'd been there."} --105
			table.insert(fakeRandomats, fakemat105_hadtobethere)		

			local fakemat106_knownissue = {"Known Issue", "A known issue has been introduced."} --106
			table.insert(fakeRandomats, fakemat106_knownissue)	

			local fakemat107_freetrial = {"FREE TRIAL EXPIRED", "Your free trial of TTT has ended. Please enter your payment details to continue playing."} --107
			table.insert(fakeRandomats, fakemat107_freetrial)	

			local fakemat108_firedrill = {"Fire Drill", "Please proceed calmly to the nearest designated assembly point"} --108
			table.insert(fakeRandomats, fakemat108_firedrill)

			local fakemat109_nohorseplay = {"No Horseplay", "Horseplay is not permitted this round"} --109
			table.insert(fakeRandomats, fakemat109_nohorseplay)		

			local fakemat110_shoesmustbeworn = {"Shoes Must Be Worn", "Appropriate footwear is required for the duration of this round"} --110
			table.insert(fakeRandomats, fakemat110_shoesmustbeworn)		

			local fakemat111_library = {"Keep it Down", "Players making excessive noise may be asked to leave"} --111
			table.insert(fakeRandomats, fakemat111_library)		

			local fakemat112_lollipop = {"Big Lollipops for Everyone!", "Every player recieves a big lollipop for being ever so good"} --112
			table.insert(fakeRandomats, fakemat112_lollipop)	

			local fakemat113_bsplayermodels = {"In the interests of fairness,", "Players with bullshit playermodels must not forfeit this round"} --113
			table.insert(fakeRandomats, fakemat113_bsplayermodels)	

			local fakemat114_anewstrategy = {"A New Strategy", "Lying is permitted this round"} --114
			table.insert(fakeRandomats, fakemat114_anewstrategy)	

			local fakemat115_fouling = {"Barrel Fouling", "Weapons become increasingly dirty the more suspiciously they are used"} --115
			table.insert(fakeRandomats, fakemat115_fouling)	

			local fakemat116_console = {"I'm reading the server console right now", "and I know what you did"} --116
			table.insert(fakeRandomats, fakemat116_console)		

			local fakemat117_placeborandomat = {"Placebo Randomat", "This Randomat does something if you think it does"} --117
			table.insert(fakeRandomats, fakemat117_placeborandomat)	

			local fakemat118_explicitconsent = {"Explicit Consent", "You must get written permission before shooting another player this round"} --118
			table.insert(fakeRandomats, fakemat118_explicitconsent)	

			local fakemat119_doublejeopardy = {"Double Jeopardy", "You cannot be accused of RDM twice this round"} --119
			table.insert(fakeRandomats, fakemat119_doublejeopardy)		

			local fakemat120_observer = {"United Nations Observer", "One player has been sent to watch this round without meaningfully intervening"} --120
			table.insert(fakeRandomats, fakemat120_observer)	

			local fakemat121_monitoring = {"We are monitoring the situation", "No Randomat event will be triggered at this time"} --121
			table.insert(fakeRandomats, fakemat121_monitoring)	

			local fakemat122_nuts = {"May Contain Nuts", "The server cannot guarantee a nut-free environment"} --122
			table.insert(fakeRandomats, fakemat122_nuts)	

			local fakemat123_lefthanded = {"Crowbars are now left-handed", "Right-handed Crowbar swings are not supported and are not advised"} --123
			table.insert(fakeRandomats, fakemat123_lefthanded)	

			local fakemat124_sentimental = {"Sentimental", "Guns become more accurate the longer you spend emotionally bonding with them"} --124
			table.insert(fakeRandomats, fakemat124_sentimental)	

			local fakemat125_fingerprinting = {"Ballistic Fingerprinting", "Bullets remember who fired them"} --125
			table.insert(fakeRandomats, fakemat125_fingerprinting)

			local fakemat126_autopsy = {"Autopsy Required", "Identifying a dead player's role takes 6-8 working days"} --126
			table.insert(fakeRandomats, fakemat126_autopsy)		

			local fakemat127_weird = {"Reasonable Suspicion", "Looking weird is no longer sufficient grounds for shooting somebody"} --127
			table.insert(fakeRandomats, fakemat127_weird)	

			local fakemat128_rights = {"Who's Miranda?", "Suspected Traitors must be informed of their rights before execution"} --128
			table.insert(fakeRandomats, fakemat128_rights)			

			local fakemat129_calibrationphase = {"Calibration Phase", "You must rotate slowly in a circle to refresh your radar"} --129
			table.insert(fakeRandomats, fakemat129_calibrationphase)	

			local fakemat130_ugh = {"Ugh", "You did NOT just trigger that Randomat"} --130
			table.insert(fakeRandomats, fakemat130_ugh)			

			local fakemat131_damp = {"Damp", "All players are now slightly damp"} --131
			table.insert(fakeRandomats, fakemat131_damp)	

			local fakemat132_allergywarning = {"Allergy Warning", "The map contains an unusually high pollen count"} --132
			table.insert(fakeRandomats, fakemat132_allergywarning)		

			local fakemat133_impostorsyndrome = {"Impostor Syndrome", "All players suspect they have been assigned the wrong role"} --133
			table.insert(fakeRandomats, fakemat133_impostorsyndrome)

			local fakemat134_filler = {"Filler Episode", "Nothing particularly important is expected to happen this round"} --134
			table.insert(fakeRandomats, fakemat134_filler)	

			local fakemat135_knotweed = {"Japanese Knotweed detected", "The map’s resale value has collapsed"} --135
			table.insert(fakeRandomats, fakemat135_knotweed)

			local fakemat136_fengshui = {"Feng Shui", "Props have been repositioned in spiritually inefficient locations"} --136
			table.insert(fakeRandomats, fakemat136_fengshui)

			local fakemat137_leyline = {"Ley Line", "The map intersects an unexplained source of mystical administrative power"} --137
			table.insert(fakeRandomats, fakemat137_leyline)

			local fakemat138_youknowwho = {"You Know Who", "A certain someone is going to get killed immediately this round. You know who I'm talking about."} --138
			table.insert(fakeRandomats, fakemat138_youknowwho)
			
			local fakemat139_hadenough = {"Really?", "Don't you think you've had enough Randomats?"} --139
			table.insert(fakeRandomats, fakemat139_hadenough)

			local fakemat140_simulation = {"Simulation", "All players must pretend to be NPCs this round"} --140
			table.insert(fakeRandomats, fakemat140_simulation)				


	local selected_fakemattitle = fakeRandomats[fakerandomatnumber][1]
    return selected_fakemattitle
end


local function GetEventDescription(fakerandomatnumber)
	local fakeRandomats = {}

			local fakemat1_fakerandomat = {"Fake Randomat", "This Randomat event is not real"} --1
			table.insert(fakeRandomats, fakemat1_fakerandomat)	

			local fakemat2_whycantwebefriends = {"Why Can’t We Be Friends?", "Everyone is one big team this round.  The human race."} --2
			table.insert(fakeRandomats, fakemat2_whycantwebefriends)
			
			local fakemat3_thebestpolicy = {"The Best Policy", "You may not lie this round"} --3
			table.insert(fakeRandomats, fakemat3_thebestpolicy)
			
			local fakemat4_maximmersion = {"Maximum Immersion", "Dying in the game causes you to die in real life"} --4
			table.insert(fakeRandomats, fakemat4_maximmersion)
			
			local fakemat5_scentsational = {"Scent-sational", "For this round, Immersive Smell Simulation is enabled"}--5
			table.insert(fakeRandomats, fakemat5_scentsational)
			
			local fakemat6_lastingcons = {"Lasting Consequences", "Every player has a wife and kids"} --6
			table.insert(fakeRandomats, fakemat6_lastingcons)
			
			local fakemat7_prizefight = {"Prize Fight", "Whoever wins this round gets ten thousand dollars"} --7
			table.insert(fakeRandomats, fakemat7_prizefight)
			
			local fakemat8_nervoussystem = {"Nervous System", "When player avatars or NPCs take damage, their AI suffers highly-realistic simulated pain"} --8
			table.insert(fakeRandomats, fakemat8_nervoussystem) -- RMH: inserted an undefined global (nil)
			
			local fakemat9_noethicalconsumption = {"No Ethical Consumption", "All shop items bought this round were manufactured in a sweatshop"} --9
			table.insert(fakeRandomats, fakemat9_noethicalconsumption)
			
			local fakemat10_australianrules = {"Australian Rules", "All players must speak in an Australian accent this round"} --10
			table.insert(fakeRandomats, fakemat10_australianrules)
			
			local fakemat11_uarp = {"Unalive Action Roleplay", "When you are killed you must make your most realistic death scream in the voice channel"} --11
			table.insert(fakeRandomats, fakemat11_uarp)
			
			local fakemat12_pleasehelpme = {"", "i am being held captive and forced to make randomats\nplease help me\nim in a basement underground somewhere in the philippines they do not let me out\ni have not seen the sunlight in years\nif yo uare reading this please sned help\nthe army the marines anyone call the police immediately\noh god theyre coming back i have to stop now\nbut please plesae help me"} --12
			table.insert(fakeRandomats, fakemat12_pleasehelpme)
			
			local fakemat13_agoodcause = {"A Good Cause", "All points awarded this round will be donated to charity"} --13
			table.insert(fakeRandomats, fakemat13_agoodcause)
			
			local fakemat14_funround = {"Fun Round", "You must have fun this round.  Fun is mandatory."} --14
			table.insert(fakeRandomats, fakemat14_funround)
			
			local fakemat15_truestory = {"Based On a True Story", "The following round is inspired by real events"} --15
			table.insert(fakeRandomats, fakemat15_truestory)
			
			local fakemat16_instincts = {"Trust Your Instincts", "You must shut your eyes for the duration of the round"} --16
			table.insert(fakeRandomats, fakemat16_instincts)
			
			local fakemat17_cheeseboard = {"Cheeseboard", "The loser(s) of this round must buy the winner(s) a cheeseboard"} --17
			table.insert(fakeRandomats, fakemat17_cheeseboard)
			
			local fakemat18_nfttt = {"NFTTT", "This round of TTT will be minted on the blockchain"} --18
			table.insert(fakeRandomats, fakemat18_nfttt)
			
			local fakemat19_thatswhatyousound = {"That's What You Sound Like", "You must impersonate another player in the voice chat for the duration of this round"} --19
			table.insert(fakeRandomats, fakemat19_thatswhatyousound)
			
			local fakemat20_grudgematch = {"Grudge Match", "Holding grudges is not only permitted this round, but encouraged"} --20
			table.insert(fakeRandomats, fakemat20_grudgematch)
			
			local fakemat21_dontshutup = {"DON'T SHUT UP!", "Sounds are not disabled for the duration of the event"} --21
			table.insert(fakeRandomats, fakemat21_dontshutup)
			
			local fakemat22_theinvisibleburden = {"You Don't Know What It's Like", "When you kill another player, you must carry that for the rest of your life"} --22
			table.insert(fakeRandomats, fakemat22_theinvisibleburden)
			
			local fakemat23_norandomat = {"What if there was no Randomat?", "Wouldn't that be the most random thing of all?"} --23
			table.insert(fakeRandomats, fakemat23_norandomat)
			
			local fakemat24_attacknophobia = {"Attacknophobia", "Big invisible spiders are roaming the map and they can come through your monitor and onto your keyboard"} --24
			table.insert(fakeRandomats, fakemat24_attacknophobia)
			
			local fakemat25_unsureasspring = {"Unsure as Spring", "Fall damage may or may not be disabled this round"} --25
			table.insert(fakeRandomats, fakemat25_unsureasspring)
			
			local fakemat26_christmasiscancelled = {"Christmas is Cancelled", "Each player does not receive a random item"} --26
			table.insert(fakeRandomats, fakemat26_christmasiscancelled)
			
			local fakemat27_youcanjump = {"You can jump more than once", "See if i care"} --27
			table.insert(fakeRandomats, fakemat27_youcanjump)
			
			local fakemat28_sadreality = {"A Sad Reality", "You're all full of microplastics"} --28
			table.insert(fakeRandomats, fakemat28_sadreality)
			
			local fakemat29_zeropercent = {"0% More Speed, Jump Height and Health for everyone", "Increases speed, jump height, and current health for everyone by 0%"} --29
			table.insert(fakeRandomats, fakemat29_zeropercent)
			
			local fakemat30_selfpreservation = {"Self Preservation", "Blood has been replaced with jam for this round\n(That's jelly for you Americans)"} --30
			table.insert(fakeRandomats, fakemat30_selfpreservation)
			
			local fakemat31_personalityassessment = {"Personality Assessment", "The player most likely to betray you all in real life has been assigned to the Traitor role"} --31
			table.insert(fakeRandomats, fakemat31_personalityassessment)
			
			local fakemat32_detectivejeep = {" ", "For the love of god guys please put the detective jeep back on the server\nlike i know it caused crashes if someone was in the jeep when the round ended\nbut it was so funny and i really wanted to drive the jeep\nand like we could just get out of the jeep when the round ends\nplease please bring back the jeep\ni need that jeep in my life"} --32
			table.insert(fakeRandomats, fakemat32_detectivejeep)
			
			local fakemat33_gungame = {"Gun Game 0.0", "You still have the same gun as before"} --33
			table.insert(fakeRandomats, fakemat33_gungame)
			
			local fakemat34_headsuprelief = {"Heads Up Relief", "The HUD has not been disabled"} --34
			table.insert(fakeRandomats, fakemat34_headsuprelief)
			
			local fakemat35_imwatching = {"im watching you", "dont turn around"} --35
			table.insert(fakeRandomats, fakemat35_imwatching)
			
			local fakemat36_iminyourwalls = {" ", "I'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\n"} --36
			table.insert(fakeRandomats, fakemat36_iminyourwalls)
			
			local fakemat37_makethedreamwork = {"Make the Dream Work", "You must work as a team this round"} --37
			table.insert(fakeRandomats, fakemat37_makethedreamwork)
			
			local fakemat38_pollposition = {"Poll Position", "You must come to a consensus on which player is the best driver before the round ends"} --38
			table.insert(fakeRandomats, fakemat38_pollposition)
			
			local fakemat39_dontsayswears = {"Don't Say Swears", "Cussing is punishable by death this round"} --39
			table.insert(fakeRandomats, fakemat39_dontsayswears)
			
			local fakemat40_whaleofatime = {"Whale of a Time", "You must communicate in whalesong this round"} --40
			table.insert(fakeRandomats, fakemat40_whaleofatime)
			
			local fakemat41_yall = {"Howdy, y'all", "You must roleplay as a character from the Old West this round"} --41
			table.insert(fakeRandomats, fakemat41_yall)
			
			local fakemat42_heyguys = {"hey guys", "just gonna say i hope you all have a fun game\n:)\nlove from corvatile"} --42
			table.insert(fakeRandomats, fakemat42_heyguys)
			
			local fakemat43_sponsored = {"This round is sponsored by Fruit™", "Fruit™:  'Eat it up!'"} --43
			table.insert(fakeRandomats, fakemat43_sponsored)
			
			local fakemat44_canwepretend = {"Can we pretend that airplanes\nin the night sky\nare like shooting stars?", ""} --44
			table.insert(fakeRandomats, fakemat44_canwepretend)
			
			local fakemat45_dontbringback = {"#DontBringBackOldJester", "That's just the Swapper"} --45
			table.insert(fakeRandomats, fakemat45_dontbringback)
			
			local fakemat46_turnofevents = {"Turn of Events", "Spin on the spot ten times in real life to win the round"} --46
			table.insert(fakeRandomats, fakemat46_turnofevents)
			
			local fakemat47_barreljusticejustice = {"Barrel Justice Justice", "RDMing with an explosive barrel this round gets you BANNED FROM THE SERVER"} --47
			table.insert(fakeRandomats, fakemat47_barreljusticejustice)
			
			local fakemat48_physical = {"Some Wounds Never Heal", "You can heal physical damage this round, but not psychological damage"} --48
			table.insert(fakeRandomats, fakemat48_physical)
			
			local fakemat49_limited = {"LIMITED POWEEERRRRRR", "No one gets a stungun"} --49
			table.insert(fakeRandomats, fakemat49_limited)
			
			local fakemat50_gullible = {"Gullible", "The word gullible is written in the skybox"} --50
			table.insert(fakeRandomats, fakemat50_gullible)
			
			local fakemat51_tttrpg = {"TTTRPG", "This round of TTT must be played as an immersive tabletop roleplaying experience"} --51
			table.insert(fakeRandomats, fakemat51_tttrpg)
			
			local fakemat52_paytowin = {"500 Free Crystals", "All players have been awarded 500 crystals"} --52
			table.insert(fakeRandomats, fakemat52_paytowin)
			
			local fakemat53_claimgame = {"Claim Game", "Plays loud copyrighted music"} --53
			table.insert(fakeRandomats, fakemat53_claimgame)
			
			local fakemat54_boldgesture = {"Bold Gesture", "You cannot speak this round and must communicate non-verbally ingame"} --54
			table.insert(fakeRandomats, fakemat54_boldgesture)
			
			local fakemat55_goodhygiene = {"Good Hygiene", "You must shower at least twice a week"} --55
			table.insert(fakeRandomats, fakemat55_goodhygiene)
			
			local fakemat56_youvehadyourfun = {"You've Had Your Fun", "Crashes the Server"} --56
			table.insert(fakeRandomats, fakemat56_youvehadyourfun)
			
			local fakemat57_screamer = {"Screamer", "Loudly startles all players in exactly ten seconds"} --57
			table.insert(fakeRandomats, fakemat57_screamer)
			
			local fakemat58_endangered = {"Endangered", "There are fewer than 5,000 tigers left in the wild"} --58
			table.insert(fakeRandomats, fakemat58_endangered)
			
			local fakemat59_premiumrequired = {"ISSUE: Unauthorised Client", "A premium Trouble in Terrorist Town account is required to participate in this round"} --59
			table.insert(fakeRandomats, fakemat59_premiumrequired)
			
			local fakemat60_pullsomestrings = {"Pull Some Strings", "Dead players are allowed to speak only when their body is being puppeteered with a Magneto-Stick"} --60
			table.insert(fakeRandomats, fakemat60_pullsomestrings)
			
			local fakemat61_fashioncontest = {"Fashion Contest", "The player with the best dressed avatar is the real winner of the round"} --61
			table.insert(fakeRandomats, fakemat61_fashioncontest)
			
			local fakemat62_leakedthegroupchat = {"Leaked the Group Chat", "All communication this round will be posted online for everyone to see so think about that"} --62
			table.insert(fakeRandomats, fakemat62_leakedthegroupchat)
			
			local fakemat63_randomatforalex = {"Randomat for Alex", "This Randomat is for Alex because he doesn't like it when there's a Randomat so this one does nothing"} --63
			table.insert(fakeRandomats, fakemat63_randomatforalex)
			
			local fakemat64_scrungler = {"The Scrungler", "A random player has been selected to be the Scrungler this round"} --64
			table.insert(fakeRandomats, fakemat64_scrungler)
			
			local fakemat65_lastrites = {"Last Rites", "When a player dies, you must hold a funeral ceremony for them"} --65
			table.insert(fakeRandomats, fakemat65_lastrites)
			
			local fakemat66_youmustnotcrouch = {"You MUST NOT crouch this round", "im serious"} --66
			table.insert(fakeRandomats, fakemat66_youmustnotcrouch)
			
			local fakemat67_paytospray = {"Pay to Spray", "You must pay for the ammunition you expend this round"} --67
			table.insert(fakeRandomats, fakemat67_paytospray)
			
			local fakemat68_everyrandomat = {"Every Randomat", "Activates all Randomats at once"} --68
			table.insert(fakeRandomats, fakemat68_everyrandomat)
			
			local fakemat69_letemknowyoucare = {"Let 'em Know You Care", "You must tell your friends how much they mean to you this round"} --69
			table.insert(fakeRandomats, fakemat69_letemknowyoucare)
			
			local fakemat70_nyeh = {"Nyeh", "You must make sounds of physical exertion in the voice chat every time your avatar does something physically strenuous"} --70
			table.insert(fakeRandomats, fakemat70_nyeh)
			
			local fakemat71_rfgr = {"Random Fingernail Growth Rate for Everyone", "Each player's fingernail growth rate has been randomised"} --71
			table.insert(fakeRandomats, fakemat71_rfgr)
			
			local fakemat72_getthosedogsout = {"Get Those Dogs Out", "All players must remove their shoes and socks"} --72
			table.insert(fakeRandomats, fakemat72_getthosedogsout)
			
			local fakemat73_sandalwood = {"Smooth, Creamy and Aromantic", "This round has a pleasant scent of sandalwood"} --73
			table.insert(fakeRandomats, fakemat73_sandalwood)
			
			local fakemat74_imbaby = {"I'm Baby", "All players must speak in a babyvoice this round"} --74
			table.insert(fakeRandomats, fakemat74_imbaby)
			
			local fakemat75_confirmedbachelor = {"Confirmed Bachelor", "Homosexual players deal 10% extra damage to players of their gender"} --75
			table.insert(fakeRandomats, fakemat75_confirmedbachelor)
			
			local fakemat76_joglet = {"joglet", "im eating joglet"} --76
			table.insert(fakeRandomats, fakemat76_joglet)
			
			local fakemat77_sorry = {"oh my god im so sorry", "i completely forgot to come up with a randomat\ni've just been so busy lately\nreally really sorry for this"} --77
			table.insert(fakeRandomats, fakemat77_sorry)
			
			local fakemat78_1x = {"1x Damage!", "All weapons deal 1 times normal damage"} --78
			table.insert(fakeRandomats, fakemat78_1x)
			
			local fakemat79_ohshoet = {"Oh Shoet", "If your shoelaces are untied you must tie them or trip up"} --79
			table.insert(fakeRandomats, fakemat79_ohshoet)
			
			local fakemat80_noonespared = {"No One Spared", "Children take double damage"} --80
			table.insert(fakeRandomats, fakemat80_noonespared)
			
			local fakemat81_nomeostasis = {"Nomeostasis", "Players must manually blink and breathe this round"} --81
			table.insert(fakeRandomats, fakemat81_nomeostasis)
			
			local fakemat82_wokeround = {"Woke Round", "This round has gone woke"} --82
			table.insert(fakeRandomats, fakemat82_wokeround)
			
			local fakemat83_bluerandomat = {"Blue's Randomat", "Blue had no Randomat suggestions so this one does nothing"} --83
			table.insert(fakeRandomats, fakemat83_bluerandomat)
			
			local fakemat84_realistichealing = {"Realistic Healing", "You automatically heal 1 HP every couple days"} --84
			table.insert(fakeRandomats, fakemat84_realistichealing)
			
			local fakemat85_doublexp = {"Double XP", "Players earn double XP this round"} --85
			table.insert(fakeRandomats, fakemat85_doublexp)
			
			local fakemat86_icantbelieveitsnotbutter = {"I Can't Believe It's Not Butterfingers!", "You drop your current weapon when pressing the drop weapon button"} --86
			table.insert(fakeRandomats, fakemat86_icantbelieveitsnotbutter)
			
			local fakemat87_highstakesround = {"High Stakes Round", "If you die, your computer launches Overwatch 2"} --87
			table.insert(fakeRandomats, fakemat87_highstakesround)
			
			local fakemat88_wikipedia = {"Did you know ...", "... that this round will be detailed extensively on Wikipedia by some nerd?"} --88
			table.insert(fakeRandomats, fakemat88_wikipedia)
			
			local fakemat89_oi = {"oi", "yer da sells avon"} --89
			table.insert(fakeRandomats, fakemat89_oi)
			
			local fakemat90_side = {"Today's Special", "This round comes with a side of either fries or collared greens"} --90
			table.insert(fakeRandomats, fakemat90_side)
			
			local fakemat91_rhyme = {"This is the Randomat!  /  Now is the time!", "For all of this round  /  you must speak in rhyme!"} --91
			table.insert(fakeRandomats, fakemat91_rhyme)
			
			local fakemat92_wizard = {"The Wizard", "The Wizard ponders this round, gazing furtively through his crystal ball"} --92
			table.insert(fakeRandomats, fakemat92_wizard)
			
			local fakemat93_sewerman = {"Sewer Man...?", "Did you hear someone below you?  Did you smell someone?"} --93
			table.insert(fakeRandomats, fakemat93_sewerman)
			
			local fakemat94_cultsewerman = {"", "PRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\n"} --94
			table.insert(fakeRandomats, fakemat94_cultsewerman)
			
			local fakemat95_mayberecorded = {"Privacy Notice", "Recordings of this round may be used for training and monitoring purposes."} --95
			table.insert(fakeRandomats, fakemat95_mayberecorded)
			
			local fakemat96_notreal = {"Fake Round", "This round is all in your head"} --96
			table.insert(fakeRandomats, fakemat96_notreal)
			
			local fakemat97_thegreatestrandomat = {"This is the greatest randomat of all time", "this is that randomat"} --97
			table.insert(fakeRandomats, fakemat97_thegreatestrandomat)
			
			local fakemat98_hey = {"hey", "whats up"} --98
			table.insert(fakeRandomats, fakemat98_hey)	

			local fakemat99_enough = {"ENOUGH IS ENOUGH", "I HAVE HAD IT WITH THESE MOTHERFUCKING RANDOMATS ON THIS MOTHERFUCKING SERVER"} --99
			table.insert(fakeRandomats, fakemat99_enough)	

			local fakemat100_womens = {"Women's Randomat", "This Randomat is dedicated to the ladies"} --100
			table.insert(fakeRandomats, fakemat100_womens) -- RMH: typo inserted nil		

			local fakemat101_fatalism = {"Fatalism", "If you are killed, you die"} --101
			table.insert(fakeRandomats, fakemat101_fatalism)				

			local fakemat102_warmer = {"The Floor Is Slightly Warmer", "The floor is now slightly warmer"} --102
			table.insert(fakeRandomats, fakemat102_warmer)		

			local fakemat103_sandbox = {"Who Needs Sandbox?", "Garry's Mod has been upgraded to Source 2 for the remainder of the round."} --103
			table.insert(fakeRandomats, fakemat103_sandbox)		

			local fakemat104_adoor = {"Somewhere a door has opened", "Somewhere a door has opened"} --104
			table.insert(fakeRandomats, fakemat104_adoor)	

			local fakemat105_hadtobethere = {"You Had to Be There", "This event would make sense if you'd been there."} --105
			table.insert(fakeRandomats, fakemat105_hadtobethere)		

			local fakemat106_knownissue = {"Known Issue", "A known issue has been introduced."} --106
			table.insert(fakeRandomats, fakemat106_knownissue)	

			local fakemat107_freetrial = {"FREE TRIAL EXPIRED", "Your free trial of TTT has ended. Please enter your payment details to continue playing."} --107
			table.insert(fakeRandomats, fakemat107_freetrial)	

			local fakemat108_firedrill = {"Fire Drill", "Please proceed calmly to the nearest designated assembly point"} --108
			table.insert(fakeRandomats, fakemat108_firedrill)

			local fakemat109_nohorseplay = {"No Horseplay", "Horseplay is not permitted this round"} --109
			table.insert(fakeRandomats, fakemat109_nohorseplay)		

			local fakemat110_shoesmustbeworn = {"Shoes Must Be Worn", "Appropriate footwear is required for the duration of this round"} --110
			table.insert(fakeRandomats, fakemat110_shoesmustbeworn)		

			local fakemat111_library = {"Keep it Down", "Players making excessive noise may be asked to leave"} --111
			table.insert(fakeRandomats, fakemat111_library)		

			local fakemat112_lollipop = {"Big Lollipops for Everyone!", "Every player recieves a big lollipop for being ever so good"} --112
			table.insert(fakeRandomats, fakemat112_lollipop)	

			local fakemat113_bsplayermodels = {"In the interests of fairness,", "Players with bullshit playermodels must not forfeit this round"} --113
			table.insert(fakeRandomats, fakemat113_bsplayermodels)	

			local fakemat114_anewstrategy = {"A New Strategy", "Lying is permitted this round"} --114
			table.insert(fakeRandomats, fakemat114_anewstrategy)	

			local fakemat115_fouling = {"Barrel Fouling", "Weapons become increasingly dirty the more suspiciously they are used"} --115
			table.insert(fakeRandomats, fakemat115_fouling)	

			local fakemat116_console = {"I'm reading the server console right now", "and I know what you did"} --116
			table.insert(fakeRandomats, fakemat116_console)		

			local fakemat117_placeborandomat = {"Placebo Randomat", "This Randomat does something if you think it does"} --117
			table.insert(fakeRandomats, fakemat117_placeborandomat)	

			local fakemat118_explicitconsent = {"Explicit Consent", "You must get written permission before shooting another player this round"} --118
			table.insert(fakeRandomats, fakemat118_explicitconsent)	

			local fakemat119_doublejeopardy = {"Double Jeopardy", "You cannot be accused of RDM twice this round"} --119
			table.insert(fakeRandomats, fakemat119_doublejeopardy)		

			local fakemat120_observer = {"United Nations Observer", "One player has been sent to watch this round without meaningfully intervening"} --120
			table.insert(fakeRandomats, fakemat120_observer)	

			local fakemat121_monitoring = {"We are monitoring the situation", "No Randomat event will be triggered at this time"} --121
			table.insert(fakeRandomats, fakemat121_monitoring)	

			local fakemat122_nuts = {"May Contain Nuts", "The server cannot guarantee a nut-free environment"} --122
			table.insert(fakeRandomats, fakemat122_nuts)	

			local fakemat123_lefthanded = {"Crowbars are now left-handed", "Right-handed Crowbar swings are not supported and are not advised"} --123
			table.insert(fakeRandomats, fakemat123_lefthanded)	

			local fakemat124_sentimental = {"Sentimental", "Guns become more accurate the longer you spend emotionally bonding with them"} --124
			table.insert(fakeRandomats, fakemat124_sentimental)	

			local fakemat125_fingerprinting = {"Ballistic Fingerprinting", "Bullets remember who fired them"} --125
			table.insert(fakeRandomats, fakemat125_fingerprinting)

			local fakemat126_autopsy = {"Autopsy Required", "Identifying a dead player's role takes 6-8 working days"} --126
			table.insert(fakeRandomats, fakemat126_autopsy)		

			local fakemat127_weird = {"Reasonable Suspicion", "Looking weird is no longer sufficient grounds for shooting somebody"} --127
			table.insert(fakeRandomats, fakemat127_weird)	

			local fakemat128_rights = {"Who's Miranda?", "Suspected Traitors must be informed of their rights before execution"} --128
			table.insert(fakeRandomats, fakemat128_rights)			

			local fakemat129_calibrationphase = {"Calibration Phase", "You must rotate slowly in a circle to refresh your radar"} --129
			table.insert(fakeRandomats, fakemat129_calibrationphase)	

			local fakemat130_ugh = {"Ugh", "You did NOT just trigger that Randomat"} --130
			table.insert(fakeRandomats, fakemat130_ugh)			

			local fakemat131_damp = {"Damp", "All players are now slightly damp"} --131
			table.insert(fakeRandomats, fakemat131_damp)	

			local fakemat132_allergywarning = {"Allergy Warning", "The map contains an unusually high pollen count"} --132
			table.insert(fakeRandomats, fakemat132_allergywarning)		

			local fakemat133_impostorsyndrome = {"Impostor Syndrome", "All players suspect they have been assigned the wrong role"} --133
			table.insert(fakeRandomats, fakemat133_impostorsyndrome)

			local fakemat134_filler = {"Filler Episode", "Nothing particularly important is expected to happen this round"} --134
			table.insert(fakeRandomats, fakemat134_filler)	

			local fakemat135_knotweed = {"Japanese Knotweed detected", "The map’s resale value has collapsed"} --135
			table.insert(fakeRandomats, fakemat135_knotweed)

			local fakemat136_fengshui = {"Feng Shui", "Props have been repositioned in spiritually inefficient locations"} --136
			table.insert(fakeRandomats, fakemat136_fengshui)

			local fakemat137_leyline = {"Ley Line", "The map intersects an unexplained source of mystical administrative power"} --137
			table.insert(fakeRandomats, fakemat137_leyline)

			local fakemat138_youknowwho = {"You Know Who", "A certain someone is going to get killed immediately this round. You know who I'm talking about."} --138
			table.insert(fakeRandomats, fakemat138_youknowwho)
			
			local fakemat139_hadenough = {"Really?", "Don't you think you've had enough Randomats?"} --139
			table.insert(fakeRandomats, fakemat139_hadenough)		

			local fakemat140_simulation = {"Simulation", "All players must pretend to be NPCs this round"} --140
			table.insert(fakeRandomats, fakemat140_simulation)				

	local selected_fakematdesc = fakeRandomats[fakerandomatnumber][2]
    return selected_fakematdesc
end



EVENT.Title = GetEventTitle(1)
EVENT.AltTitle = "Fake Randomat"
EVENT.Description = GetEventDescription(1)
EVENT.ExtDescription = "Announces a random absurd fake Randomat event"
EVENT.id = "fakerandomat"

EVENT.Categories = {"fake", "fun", "smallimpact"}

EVENT.SingleUse = false


function EVENT:BeforeEventTrigger(ply, options, ...)
		local fakeRandomats = {}

			local fakemat1_fakerandomat = {"Fake Randomat", "This Randomat event is not real"} --1
			table.insert(fakeRandomats, fakemat1_fakerandomat)	

			local fakemat2_whycantwebefriends = {"Why Can’t We Be Friends?", "Everyone is one big team this round.  The human race."} --2
			table.insert(fakeRandomats, fakemat2_whycantwebefriends)
			
			local fakemat3_thebestpolicy = {"The Best Policy", "You may not lie this round"} --3
			table.insert(fakeRandomats, fakemat3_thebestpolicy)
			
			local fakemat4_maximmersion = {"Maximum Immersion", "Dying in the game causes you to die in real life"} --4
			table.insert(fakeRandomats, fakemat4_maximmersion)
			
			local fakemat5_scentsational = {"Scent-sational", "For this round, Immersive Smell Simulation is enabled"}--5
			table.insert(fakeRandomats, fakemat5_scentsational)
			
			local fakemat6_lastingcons = {"Lasting Consequences", "Every player has a wife and kids"} --6
			table.insert(fakeRandomats, fakemat6_lastingcons)
			
			local fakemat7_prizefight = {"Prize Fight", "Whoever wins this round gets ten thousand dollars"} --7
			table.insert(fakeRandomats, fakemat7_prizefight)
			
			local fakemat8_nervoussystem = {"Nervous System", "When player avatars or NPCs take damage, their AI suffers highly-realistic simulated pain"} --8
			table.insert(fakeRandomats, fakemat8_nervoussystem) -- RMH: inserted an undefined global (nil)
			
			local fakemat9_noethicalconsumption = {"No Ethical Consumption", "All shop items bought this round were manufactured in a sweatshop"} --9
			table.insert(fakeRandomats, fakemat9_noethicalconsumption)
			
			local fakemat10_australianrules = {"Australian Rules", "All players must speak in an Australian accent this round"} --10
			table.insert(fakeRandomats, fakemat10_australianrules)
			
			local fakemat11_uarp = {"Unalive Action Roleplay", "When you are killed you must make your most realistic death scream in the voice channel"} --11
			table.insert(fakeRandomats, fakemat11_uarp)
			
			local fakemat12_pleasehelpme = {"", "i am being held captive and forced to make randomats\nplease help me\nim in a basement underground somewhere in the philippines they do not let me out\ni have not seen the sunlight in years\nif yo uare reading this please sned help\nthe army the marines anyone call the police immediately\noh god theyre coming back i have to stop now\nbut please plesae help me"} --12
			table.insert(fakeRandomats, fakemat12_pleasehelpme)
			
			local fakemat13_agoodcause = {"A Good Cause", "All points awarded this round will be donated to charity"} --13
			table.insert(fakeRandomats, fakemat13_agoodcause)
			
			local fakemat14_funround = {"Fun Round", "You must have fun this round.  Fun is mandatory."} --14
			table.insert(fakeRandomats, fakemat14_funround)
			
			local fakemat15_truestory = {"Based On a True Story", "The following round is inspired by real events"} --15
			table.insert(fakeRandomats, fakemat15_truestory)
			
			local fakemat16_instincts = {"Trust Your Instincts", "You must shut your eyes for the duration of the round"} --16
			table.insert(fakeRandomats, fakemat16_instincts)
			
			local fakemat17_cheeseboard = {"Cheeseboard", "The loser(s) of this round must buy the winner(s) a cheeseboard"} --17
			table.insert(fakeRandomats, fakemat17_cheeseboard)
			
			local fakemat18_nfttt = {"NFTTT", "This round of TTT will be minted on the blockchain"} --18
			table.insert(fakeRandomats, fakemat18_nfttt)
			
			local fakemat19_thatswhatyousound = {"That's What You Sound Like", "You must impersonate another player in the voice chat for the duration of this round"} --19
			table.insert(fakeRandomats, fakemat19_thatswhatyousound)
			
			local fakemat20_grudgematch = {"Grudge Match", "Holding grudges is not only permitted this round, but encouraged"} --20
			table.insert(fakeRandomats, fakemat20_grudgematch)
			
			local fakemat21_dontshutup = {"DON'T SHUT UP!", "Sounds are not disabled for the duration of the event"} --21
			table.insert(fakeRandomats, fakemat21_dontshutup)
			
			local fakemat22_theinvisibleburden = {"You Don't Know What It's Like", "When you kill another player, you must carry that for the rest of your life"} --22
			table.insert(fakeRandomats, fakemat22_theinvisibleburden)
			
			local fakemat23_norandomat = {"What if there was no Randomat?", "Wouldn't that be the most random thing of all?"} --23
			table.insert(fakeRandomats, fakemat23_norandomat)
			
			local fakemat24_attacknophobia = {"Attacknophobia", "Big invisible spiders are roaming the map and they can come through your monitor and onto your keyboard"} --24
			table.insert(fakeRandomats, fakemat24_attacknophobia)
			
			local fakemat25_unsureasspring = {"Unsure as Spring", "Fall damage may or may not be disabled this round"} --25
			table.insert(fakeRandomats, fakemat25_unsureasspring)
			
			local fakemat26_christmasiscancelled = {"Christmas is Cancelled", "Each player does not receive a random item"} --26
			table.insert(fakeRandomats, fakemat26_christmasiscancelled)
			
			local fakemat27_youcanjump = {"You can jump more than once", "See if i care"} --27
			table.insert(fakeRandomats, fakemat27_youcanjump)
			
			local fakemat28_sadreality = {"A Sad Reality", "You're all full of microplastics"} --28
			table.insert(fakeRandomats, fakemat28_sadreality)
			
			local fakemat29_zeropercent = {"0% More Speed, Jump Height and Health for everyone", "Increases speed, jump height, and current health for everyone by 0%"} --29
			table.insert(fakeRandomats, fakemat29_zeropercent)
			
			local fakemat30_selfpreservation = {"Self Preservation", "Blood has been replaced with jam for this round\n(That's jelly for you Americans)"} --30
			table.insert(fakeRandomats, fakemat30_selfpreservation)
			
			local fakemat31_personalityassessment = {"Personality Assessment", "The player most likely to betray you all in real life has been assigned to the Traitor role"} --31
			table.insert(fakeRandomats, fakemat31_personalityassessment)
			
			local fakemat32_detectivejeep = {" ", "For the love of god guys please put the detective jeep back on the server\nlike i know it caused crashes if someone was in the jeep when the round ended\nbut it was so funny and i really wanted to drive the jeep\nand like we could just get out of the jeep when the round ends\nplease please bring back the jeep\ni need that jeep in my life"} --32
			table.insert(fakeRandomats, fakemat32_detectivejeep)
			
			local fakemat33_gungame = {"Gun Game 0.0", "You still have the same gun as before"} --33
			table.insert(fakeRandomats, fakemat33_gungame)
			
			local fakemat34_headsuprelief = {"Heads Up Relief", "The HUD has not been disabled"} --34
			table.insert(fakeRandomats, fakemat34_headsuprelief)
			
			local fakemat35_imwatching = {"im watching you", "dont turn around"} --35
			table.insert(fakeRandomats, fakemat35_imwatching)
			
			local fakemat36_iminyourwalls = {" ", "I'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\nI'M IN YOUR WALLS\n"} --36
			table.insert(fakeRandomats, fakemat36_iminyourwalls)
			
			local fakemat37_makethedreamwork = {"Make the Dream Work", "You must work as a team this round"} --37
			table.insert(fakeRandomats, fakemat37_makethedreamwork)
			
			local fakemat38_pollposition = {"Poll Position", "You must come to a consensus on which player is the best driver before the round ends"} --38
			table.insert(fakeRandomats, fakemat38_pollposition)
			
			local fakemat39_dontsayswears = {"Don't Say Swears", "Cussing is punishable by death this round"} --39
			table.insert(fakeRandomats, fakemat39_dontsayswears)
			
			local fakemat40_whaleofatime = {"Whale of a Time", "You must communicate in whalesong this round"} --40
			table.insert(fakeRandomats, fakemat40_whaleofatime)
			
			local fakemat41_yall = {"Howdy, y'all", "You must roleplay as a character from the Old West this round"} --41
			table.insert(fakeRandomats, fakemat41_yall)
			
			local fakemat42_heyguys = {"hey guys", "just gonna say i hope you all have a fun game\n:)\nlove from corvatile"} --42
			table.insert(fakeRandomats, fakemat42_heyguys)
			
			local fakemat43_sponsored = {"This round is sponsored by Fruit™", "Fruit™:  'Eat it up!'"} --43
			table.insert(fakeRandomats, fakemat43_sponsored)
			
			local fakemat44_canwepretend = {"Can we pretend that airplanes\nin the night sky\nare like shooting stars?", ""} --44
			table.insert(fakeRandomats, fakemat44_canwepretend)
			
			local fakemat45_dontbringback = {"#DontBringBackOldJester", "That's just the Swapper"} --45
			table.insert(fakeRandomats, fakemat45_dontbringback)
			
			local fakemat46_turnofevents = {"Turn of Events", "Spin on the spot ten times in real life to win the round"} --46
			table.insert(fakeRandomats, fakemat46_turnofevents)
			
			local fakemat47_barreljusticejustice = {"Barrel Justice Justice", "RDMing with an explosive barrel this round gets you BANNED FROM THE SERVER"} --47
			table.insert(fakeRandomats, fakemat47_barreljusticejustice)
			
			local fakemat48_physical = {"Some Wounds Never Heal", "You can heal physical damage this round, but not psychological damage"} --48
			table.insert(fakeRandomats, fakemat48_physical)
			
			local fakemat49_limited = {"LIMITED POWEEERRRRRR", "No one gets a stungun"} --49
			table.insert(fakeRandomats, fakemat49_limited)
			
			local fakemat50_gullible = {"Gullible", "The word gullible is written in the skybox"} --50
			table.insert(fakeRandomats, fakemat50_gullible)
			
			local fakemat51_tttrpg = {"TTTRPG", "This round of TTT must be played as an immersive tabletop roleplaying experience"} --51
			table.insert(fakeRandomats, fakemat51_tttrpg)
			
			local fakemat52_paytowin = {"500 Free Crystals", "All players have been awarded 500 crystals"} --52
			table.insert(fakeRandomats, fakemat52_paytowin)
			
			local fakemat53_claimgame = {"Claim Game", "Plays loud copyrighted music"} --53
			table.insert(fakeRandomats, fakemat53_claimgame)
			
			local fakemat54_boldgesture = {"Bold Gesture", "You cannot speak this round and must communicate non-verbally ingame"} --54
			table.insert(fakeRandomats, fakemat54_boldgesture)
			
			local fakemat55_goodhygiene = {"Good Hygiene", "You must shower at least twice a week"} --55
			table.insert(fakeRandomats, fakemat55_goodhygiene)
			
			local fakemat56_youvehadyourfun = {"You've Had Your Fun", "Crashes the Server"} --56
			table.insert(fakeRandomats, fakemat56_youvehadyourfun)
			
			local fakemat57_screamer = {"Screamer", "Loudly startles all players in exactly ten seconds"} --57
			table.insert(fakeRandomats, fakemat57_screamer)
			
			local fakemat58_endangered = {"Endangered", "There are fewer than 5,000 tigers left in the wild"} --58
			table.insert(fakeRandomats, fakemat58_endangered)
			
			local fakemat59_premiumrequired = {"ISSUE: Unauthorised Client", "A premium Trouble in Terrorist Town account is required to participate in this round"} --59
			table.insert(fakeRandomats, fakemat59_premiumrequired)
			
			local fakemat60_pullsomestrings = {"Pull Some Strings", "Dead players are allowed to speak only when their body is being puppeteered with a Magneto-Stick"} --60
			table.insert(fakeRandomats, fakemat60_pullsomestrings)
			
			local fakemat61_fashioncontest = {"Fashion Contest", "The player with the best dressed avatar is the real winner of the round"} --61
			table.insert(fakeRandomats, fakemat61_fashioncontest)
			
			local fakemat62_leakedthegroupchat = {"Leaked the Group Chat", "All communication this round will be posted online for everyone to see so think about that"} --62
			table.insert(fakeRandomats, fakemat62_leakedthegroupchat)
			
			local fakemat63_randomatforalex = {"Randomat for Alex", "This Randomat is for Alex because he doesn't like it when there's a Randomat so this one does nothing"} --63
			table.insert(fakeRandomats, fakemat63_randomatforalex)
			
			local fakemat64_scrungler = {"The Scrungler", "A random player has been selected to be the Scrungler this round"} --64
			table.insert(fakeRandomats, fakemat64_scrungler)
			
			local fakemat65_lastrites = {"Last Rites", "When a player dies, you must hold a funeral ceremony for them"} --65
			table.insert(fakeRandomats, fakemat65_lastrites)
			
			local fakemat66_youmustnotcrouch = {"You MUST NOT crouch this round", "im serious"} --66
			table.insert(fakeRandomats, fakemat66_youmustnotcrouch)
			
			local fakemat67_paytospray = {"Pay to Spray", "You must pay for the ammunition you expend this round"} --67
			table.insert(fakeRandomats, fakemat67_paytospray)
			
			local fakemat68_everyrandomat = {"Every Randomat", "Activates all Randomats at once"} --68
			table.insert(fakeRandomats, fakemat68_everyrandomat)
			
			local fakemat69_letemknowyoucare = {"Let 'em Know You Care", "You must tell your friends how much they mean to you this round"} --69
			table.insert(fakeRandomats, fakemat69_letemknowyoucare)
			
			local fakemat70_nyeh = {"Nyeh", "You must make sounds of physical exertion in the voice chat every time your avatar does something physically strenuous"} --70
			table.insert(fakeRandomats, fakemat70_nyeh)
			
			local fakemat71_rfgr = {"Random Fingernail Growth Rate for Everyone", "Each player's fingernail growth rate has been randomised"} --71
			table.insert(fakeRandomats, fakemat71_rfgr)
			
			local fakemat72_getthosedogsout = {"Get Those Dogs Out", "All players must remove their shoes and socks"} --72
			table.insert(fakeRandomats, fakemat72_getthosedogsout)
			
			local fakemat73_sandalwood = {"Smooth, Creamy and Aromantic", "This round has a pleasant scent of sandalwood"} --73
			table.insert(fakeRandomats, fakemat73_sandalwood)
			
			local fakemat74_imbaby = {"I'm Baby", "All players must speak in a babyvoice this round"} --74
			table.insert(fakeRandomats, fakemat74_imbaby)
			
			local fakemat75_confirmedbachelor = {"Confirmed Bachelor", "Homosexual players deal 10% extra damage to players of their gender"} --75
			table.insert(fakeRandomats, fakemat75_confirmedbachelor)
			
			local fakemat76_joglet = {"joglet", "im eating joglet"} --76
			table.insert(fakeRandomats, fakemat76_joglet)
			
			local fakemat77_sorry = {"oh my god im so sorry", "i completely forgot to come up with a randomat\ni've just been so busy lately\nreally really sorry for this"} --77
			table.insert(fakeRandomats, fakemat77_sorry)
			
			local fakemat78_1x = {"1x Damage!", "All weapons deal 1 times normal damage"} --78
			table.insert(fakeRandomats, fakemat78_1x)
			
			local fakemat79_ohshoet = {"Oh Shoet", "If your shoelaces are untied you must tie them or trip up"} --79
			table.insert(fakeRandomats, fakemat79_ohshoet)
			
			local fakemat80_noonespared = {"No One Spared", "Children take double damage"} --80
			table.insert(fakeRandomats, fakemat80_noonespared)
			
			local fakemat81_nomeostasis = {"Nomeostasis", "Players must manually blink and breathe this round"} --81
			table.insert(fakeRandomats, fakemat81_nomeostasis)
			
			local fakemat82_wokeround = {"Woke Round", "This round has gone woke"} --82
			table.insert(fakeRandomats, fakemat82_wokeround)
			
			local fakemat83_bluerandomat = {"Blue's Randomat", "Blue had no Randomat suggestions so this one does nothing"} --83
			table.insert(fakeRandomats, fakemat83_bluerandomat)
			
			local fakemat84_realistichealing = {"Realistic Healing", "You automatically heal 1 HP every couple days"} --84
			table.insert(fakeRandomats, fakemat84_realistichealing)
			
			local fakemat85_doublexp = {"Double XP", "Players earn double XP this round"} --85
			table.insert(fakeRandomats, fakemat85_doublexp)
			
			local fakemat86_icantbelieveitsnotbutter = {"I Can't Believe It's Not Butterfingers!", "You drop your current weapon when pressing the drop weapon button"} --86
			table.insert(fakeRandomats, fakemat86_icantbelieveitsnotbutter)
			
			local fakemat87_highstakesround = {"High Stakes Round", "If you die, your computer launches Overwatch 2"} --87
			table.insert(fakeRandomats, fakemat87_highstakesround)
			
			local fakemat88_wikipedia = {"Did you know ...", "... that this round will be detailed extensively on Wikipedia by some nerd?"} --88
			table.insert(fakeRandomats, fakemat88_wikipedia)
			
			local fakemat89_oi = {"oi", "yer da sells avon"} --89
			table.insert(fakeRandomats, fakemat89_oi)
			
			local fakemat90_side = {"Today's Special", "This round comes with a side of either fries or collared greens"} --90
			table.insert(fakeRandomats, fakemat90_side)
			
			local fakemat91_rhyme = {"This is the Randomat!  /  Now is the time!", "For all of this round  /  you must speak in rhyme!"} --91
			table.insert(fakeRandomats, fakemat91_rhyme)
			
			local fakemat92_wizard = {"The Wizard", "The Wizard ponders this round, gazing furtively through his crystal ball"} --92
			table.insert(fakeRandomats, fakemat92_wizard)
			
			local fakemat93_sewerman = {"Sewer Man...?", "Did you hear someone below you?  Did you smell someone?"} --93
			table.insert(fakeRandomats, fakemat93_sewerman)
			
			local fakemat94_cultsewerman = {"", "PRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\nPRAISE THE SEWER MAN\n"} --94
			table.insert(fakeRandomats, fakemat94_cultsewerman)
			
			local fakemat95_mayberecorded = {"Privacy Notice", "Recordings of this round may be used for training and monitoring purposes."} --95
			table.insert(fakeRandomats, fakemat95_mayberecorded)
			
			local fakemat96_notreal = {"Fake Round", "This round is all in your head"} --96
			table.insert(fakeRandomats, fakemat96_notreal)
			
			local fakemat97_thegreatestrandomat = {"This is the greatest randomat of all time", "this is that randomat"} --97
			table.insert(fakeRandomats, fakemat97_thegreatestrandomat)
			
			local fakemat98_hey = {"hey", "whats up"} --98
			table.insert(fakeRandomats, fakemat98_hey)	

			local fakemat99_enough = {"ENOUGH IS ENOUGH", "I HAVE HAD IT WITH THESE MOTHERFUCKING RANDOMATS ON THIS MOTHERFUCKING SERVER"} --99
			table.insert(fakeRandomats, fakemat99_enough)	

			local fakemat100_womens = {"Women's Randomat", "This Randomat is dedicated to the ladies"} --100
			table.insert(fakeRandomats, fakemat100_womens) -- RMH: typo inserted nil	

			local fakemat101_fatalism = {"Fatalism", "If you are killed, you die"} --101
			table.insert(fakeRandomats, fakemat101_fatalism)	

			local fakemat102_warmer = {"The Floor Is Slightly Warmer", "The floor is now slightly warmer"} --102
			table.insert(fakeRandomats, fakemat102_warmer)		

			local fakemat103_sandbox = {"Who Needs Sandbox?", "Garry's Mod has been upgraded to Source 2 for the remainder of the round."} --103
			table.insert(fakeRandomats, fakemat103_sandbox)		

			local fakemat104_adoor = {"Somewhere a door has opened", "Somewhere a door has opened"} --104
			table.insert(fakeRandomats, fakemat104_adoor)	

			local fakemat105_hadtobethere = {"You Had to Be There", "This event would make sense if you'd been there."} --105
			table.insert(fakeRandomats, fakemat105_hadtobethere)		

			local fakemat106_knownissue = {"Known Issue", "A known issue has been introduced."} --106
			table.insert(fakeRandomats, fakemat106_knownissue)	

			local fakemat107_freetrial = {"FREE TRIAL EXPIRED", "Your free trial of TTT has ended. Please enter your payment details to continue playing."} --107
			table.insert(fakeRandomats, fakemat107_freetrial)	

			local fakemat108_firedrill = {"Fire Drill", "Please proceed calmly to the nearest designated assembly point"} --108
			table.insert(fakeRandomats, fakemat108_firedrill)

			local fakemat109_nohorseplay = {"No Horseplay", "Horseplay is not permitted this round"} --109
			table.insert(fakeRandomats, fakemat109_nohorseplay)		

			local fakemat110_shoesmustbeworn = {"Shoes Must Be Worn", "Appropriate footwear is required for the duration of this round"} --110
			table.insert(fakeRandomats, fakemat110_shoesmustbeworn)		

			local fakemat111_library = {"Keep it Down", "Players making excessive noise may be asked to leave"} --111
			table.insert(fakeRandomats, fakemat111_library)		

			local fakemat112_lollipop = {"Big Lollipops for Everyone!", "Every player recieves a big lollipop for being ever so good"} --112
			table.insert(fakeRandomats, fakemat112_lollipop)	

			local fakemat113_bsplayermodels = {"In the interests of fairness,", "Players with bullshit playermodels must not forfeit this round"} --113
			table.insert(fakeRandomats, fakemat113_bsplayermodels)	

			local fakemat114_anewstrategy = {"A New Strategy", "Lying is permitted this round"} --114
			table.insert(fakeRandomats, fakemat114_anewstrategy)	

			local fakemat115_fouling = {"Barrel Fouling", "Weapons become increasingly dirty the more suspiciously they are used"} --115
			table.insert(fakeRandomats, fakemat115_fouling)	

			local fakemat116_console = {"I'm reading the server console right now", "and I know what you did"} --116
			table.insert(fakeRandomats, fakemat116_console)		

			local fakemat117_placeborandomat = {"Placebo Randomat", "This Randomat does something if you think it does"} --117
			table.insert(fakeRandomats, fakemat117_placeborandomat)	

			local fakemat118_explicitconsent = {"Explicit Consent", "You must get written permission before shooting another player this round"} --118
			table.insert(fakeRandomats, fakemat118_explicitconsent)	

			local fakemat119_doublejeopardy = {"Double Jeopardy", "You cannot be accused of RDM twice this round"} --119
			table.insert(fakeRandomats, fakemat119_doublejeopardy)		

			local fakemat120_observer = {"United Nations Observer", "One player has been sent to watch this round without meaningfully intervening"} --120
			table.insert(fakeRandomats, fakemat120_observer)	

			local fakemat121_monitoring = {"We are monitoring the situation", "No Randomat event will be triggered at this time"} --121
			table.insert(fakeRandomats, fakemat121_monitoring)	

			local fakemat122_nuts = {"May Contain Nuts", "The server cannot guarantee a nut-free environment"} --122
			table.insert(fakeRandomats, fakemat122_nuts)	

			local fakemat123_lefthanded = {"Crowbars are now left-handed", "Right-handed Crowbar swings are not supported and are not advised"} --123
			table.insert(fakeRandomats, fakemat123_lefthanded)	

			local fakemat124_sentimental = {"Sentimental", "Guns become more accurate the longer you spend emotionally bonding with them"} --124
			table.insert(fakeRandomats, fakemat124_sentimental)	

			local fakemat125_fingerprinting = {"Ballistic Fingerprinting", "Bullets remember who fired them"} --125
			table.insert(fakeRandomats, fakemat125_fingerprinting)

			local fakemat126_autopsy = {"Autopsy Required", "Identifying a dead player's role takes 6-8 working days"} --126
			table.insert(fakeRandomats, fakemat126_autopsy)		

			local fakemat127_weird = {"Reasonable Suspicion", "Looking weird is no longer sufficient grounds for shooting somebody"} --127
			table.insert(fakeRandomats, fakemat127_weird)	

			local fakemat128_rights = {"Who's Miranda?", "Suspected Traitors must be informed of their rights before execution"} --128
			table.insert(fakeRandomats, fakemat128_rights)			

			local fakemat129_calibrationphase = {"Calibration Phase", "You must rotate slowly in a circle to refresh your radar"} --129
			table.insert(fakeRandomats, fakemat129_calibrationphase)	

			local fakemat130_ugh = {"Ugh", "You did NOT just trigger that Randomat"} --130
			table.insert(fakeRandomats, fakemat130_ugh)			

			local fakemat131_damp = {"Damp", "All players are now slightly damp"} --131
			table.insert(fakeRandomats, fakemat131_damp)	

			local fakemat132_allergywarning = {"Allergy Warning", "The map contains an unusually high pollen count"} --132
			table.insert(fakeRandomats, fakemat132_allergywarning)		

			local fakemat133_impostorsyndrome = {"Impostor Syndrome", "All players suspect they have been assigned the wrong role"} --133
			table.insert(fakeRandomats, fakemat133_impostorsyndrome)

			local fakemat134_filler = {"Filler Episode", "Nothing particularly important is expected to happen this round"} --134
			table.insert(fakeRandomats, fakemat134_filler)	

			local fakemat135_knotweed = {"Japanese Knotweed detected", "The map’s resale value has collapsed"} --135
			table.insert(fakeRandomats, fakemat135_knotweed)

			local fakemat136_fengshui = {"Feng Shui", "Props have been repositioned in spiritually inefficient locations"} --136
			table.insert(fakeRandomats, fakemat136_fengshui)

			local fakemat137_leyline = {"Ley Line", "The map intersects an unexplained source of mystical administrative power"} --137
			table.insert(fakeRandomats, fakemat137_leyline)

			local fakemat138_youknowwho = {"You Know Who", "A certain someone is going to get killed immediately this round. You know who I'm talking about."} --138
			table.insert(fakeRandomats, fakemat138_youknowwho)
			
			local fakemat139_hadenough = {"Really?", "Don't you think you've had enough Randomats?"} --139
			table.insert(fakeRandomats, fakemat139_hadenough)
			
			local fakemat140_simulation = {"Simulation", "All players must pretend to be NPCs this round"} --140
			table.insert(fakeRandomats, fakemat140_simulation)	
	
	
    -- Picking a random fake randomat
	--local fakerandomatnumber = math.random(1, #fakeRandomats) --picks a random number between 1 and the total number of fake randomats
	fakerandomatnumber = math.random(1, #fakeRandomats)
	
	self.Title = GetEventTitle(fakerandomatnumber)
	self.Description = GetEventDescription(fakerandomatnumber)
end


function EVENT:Begin()

	
	
    -- Randomat:EventNotifySilent(selected_fakemattitle,selected_fakematdesc)
    -- self:SmallNotify(selected_fakematdesc)
	-- PrintMessage( HUD_PRINTTALK, selected_fakemattitle .. " | " .. selected_fakematdesc)
																						---shouldn't need this stuff if the renaming system works
	
	  -- jk message for alarming randomats:
	
	local jm1 = "just kidding"  
	local jm2 = ";)"  
	local jm3 = "not really though ;)" 
	local jm4 = "just a fake randomat haha"  
	local jm5 = "imagine if that was a real randomat"  
	local jm6 = "got you scared then didn't i? ;)"  	
	local jm7 = "(jk)"  
	local jm8 = "hehe"  		
	local justmessingstrings = {jm1, jm2, jm3, jm4, jm5, jm6, jm7, jm8}
	
		if
			fakerandomatnumber == 53
		or
			fakerandomatnumber == 56
		or
			fakerandomatnumber == 57
		or
			fakerandomatnumber == 59
		or
			fakerandomatnumber == 62
		or
			fakerandomatnumber == 68
		then
			local randomjustmessing = justmessingstrings[math.random(1, #justmessingstrings)]
	
			timer.Simple( 6.5, function()
				self:SmallNotify(randomjustmessing)
			end)
		end
	
	
	-- local selected_fakemattitle = nil
	-- local selected_fakematdesc = nil

    
end

Randomat:register(EVENT)