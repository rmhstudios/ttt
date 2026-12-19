if SERVER then
	AddCSLuaFile()
	util.AddNetworkString( "DisguiseDestroyed" )
	util.AddNetworkString( "PD_ChatPrint" ) 
	--resource.AddFile("materials/vgui/ttt/exho_propdisguiser.png")
end


---- TTT Prop Disguiser ----
-- Redone by Exho - based off Jonascone's SWEP 
-- Fixed by Perwex & AlgeeTwice
-- Check TTT2: https://steamcommunity.com/sharedfiles/filedetails/?id=1357204556&searchtext=ttt2
-- V: 12/06/20	

-- Bugs: empty :) (or maybe)

if CLIENT then
	SWEP.PrintName = "Prop Disguiser"
    SWEP.Slot = 7
    SWEP.DrawAmmo = false
    SWEP.DrawCrosshair = true
	
	SWEP.Icon = "vgui/ttt/exho_propdisguiser.png"
 
   SWEP.EquipMenuData = {
      type = "item_weapon",
      desc = "Allows you to disguise yourself as a Prop!\n\nReload key to select a new prop."
   };
end

SWEP.HoldType			= "normal"
SWEP.Base				= "weapon_tttbase"
SWEP.Kind 				= WEAPON_EQUIP2
SWEP.CanBuy 			= { ROLE_TRAITOR }
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true
SWEP.AutoSpawnable 		= false
SWEP.ViewModel          = "models/weapons/c_pistol.mdl"
SWEP.WorldModel         = "models/weapons/w_pistol.mdl"
SWEP.ViewModelFlip		= false
SWEP.UseHands 			= true
------ CONFIGURATION ------
--SWEP.Primary.Delay 		= 30 -- Time limit after undisguising until next disguise
SWEP.Secondary.Delay	= 2 -- The exact opposite of that ^

SWEP.DisguiseProp 		= Model("models/props_c17/oildrum001.mdl") -- Default disguise model
--SWEP.DisguiseTime 		= 10 -- How long, seconds, for the player to be disguised
--SWEP.DisguiseHealth 	= 50 -- Health for the disguised prop to have. Works with about half the models

--SWEP.MaxRadius			= 100 -- Max radius of a chosen prop. If its bigger than the player cannot use it
--SWEP.MinRadius			= 5 -- Min radius of a chosen prop
------ //END CONFIGURATION//------

SWEP.Prop				= nil
SWEP.Disguised			= false
SWEP.AllowDrop          = true

-- Put the Model Names of props that pass the criteria but you dont want anyone to use. Seperate each string WITH a comma
-- Example of a model path would be "models/props_junk/wood_crate001a.mdl" 
SWEP.Blacklist = {

}

local function PD_Msg(txt, ply)
	if SERVER and IsValid(ply) then -- RMH: guard
			net.Start("PD_ChatPrint")
				net.WriteString(txt)
			net.Send(ply)
	end
end

function SWEP:PrimaryAttack()
	local ply = self.Owner
	
	if not self:GetNWBool("PD_WepDisguised") then
		if IsValid(self.Prop) then self.Prop:Remove() end -- Just in case the prop already exists
		ply:SetNWBool("PD_Disguised", true)
		self:PropDisguise() -- The main attraction, disguise
	else
		PD_Msg("You are already disguised.", ply)
		return
	end
end

function SWEP:SecondaryAttack()
	if self:GetNWBool("PD_WepDisguised") then 
		self.Owner:SetNWBool("PD_Disguised", false)
		self:SetNextSecondaryFire(CurTime()+self.Secondary.Delay)
		self:PropUnDisguise() 
	end
end

function SWEP:Reload()
	if self:GetNWBool("PD_WepDisguised") then -- If you are a prop, the trace 'hits' your entity. 
		PD_Msg("You can't choose a new model while disguised, silly", self.Owner) -- RMH: 'ply' was an undefined global (net.Send(nil) error)
		return
	else
		self:ModelHandler()
	end
end

function SWEP:PropDisguise()
	local ply = self.Owner
	local time = GetGlobalInt("ttt_prop_disguiser_time", 20) -- RMH: fallback matches the new default
	if self:GetNWBool("PD_WepDisguised") then print("HOW DID YOU GET THIS FAR??") return end -- Cant be too careful!
	--self.Disguised = true
	self:SetNWBool("PD_TimeOut", false)
	if not IsValid(ply) or not ply:Alive() then print("Player aint valid, yo") return end
	
	if SERVER then
		-- Undisguise after the time limit
		-- RMH: timer name was SteamID-based -> all bots shared one timer ("BOT"); use the entity index.
		timer.Create("PD_DisguiseTime_" .. ply:EntIndex(), time, 1, function() 
			if not IsValid(self) then return end -- RMH: weapon may be gone
			self:SetNWBool("PD_TimeOut", true)
			--self:SetNextPrimaryFire(CurTime()+self.Primary.Delay + 5) -- Small delay after timer going out
			self:PropUnDisguise() 
		end)
		ply:SetNWFloat("PD_TimeLeft", CurTime() + time) -- Clientside timer
		ply:SetNWBool("PD_Disguised", true) -- Shared - player disguised
		self:SetNWBool("PD_WepDisguised", true)
		
		ply:SelectWeapon(self:GetClass())
		self.Prop = ents.Create("prop_physics") -- Create our disguise
		local prop = self.Prop
		prop:SetModel(self.DisguiseProp)
		local ang = ply:GetAngles()
		ang.x = 0 -- The Angles should always be horizontal
		prop:SetAngles(ang)
		prop:SetPos(ply:GetPos() + Vector(0,0, 20))
		prop.fakehp = ply:Health()/2 -- Using our own health value
		prop.hp_constant = ply:Health()/2
		ply:SetHealth(ply:Health()/2) -- This is the prop's health but displayed as their own
		prop.IsADisguise = true -- Identifier for our prop
		prop.TiedPly = ply -- The Master
		prop:SetName(ply:Nick().."'s Disguised Prop") -- Prevent spectator possessing if TTT
		ply.DisguisedProp = prop
		
		prop:Spawn()
	
		local phys = prop:GetPhysicsObject()
		if not IsValid(phys) then return end
		phys:SetVelocity(ply:GetVelocity())
		
		-- Spectate it
		ply:Spectate(OBS_MODE_CHASE)
		ply:SpectateEntity(self.Prop)
		ply:SelectWeapon(self:GetClass())
		self.AllowDrop = false
		ply:DrawViewModel(false)
		ply:DrawWorldModel(false)
		
		PD_Msg("Enabled Prop Disguise!", ply)
	end
end

function SWEP:PropUnDisguise()
	local ply = self.Owner
	local prop = self.Prop
	local cd = GetGlobalInt("ttt_prop_disguiser_cooldown", 20) -- RMH: fallback matches the new default
	
	if IsValid(self.Prop) and IsValid(self.Owner) and self:GetNWBool("PD_WepDisguised") then
		local creditsSave 	= ply:GetCredits()
		local equipNumSave 	= ply:GetEquipmentItems()
		local temphp		= ply:Health() * 2

		prop.IsADisguise = false
		ply:SetNWFloat("PD_TimeLeft", 0)
		ply:SetNWBool("PD_Disguised", false)
		self:SetNWBool("PD_WepDisguised", false)
		
		timer.Remove("PD_DisguiseTime_" .. ply:EntIndex())
		
		-- RMH: ply:Spawn() runs TTT's ResetRoundFlags(), which wiped the player's bought-item list (LimitedStock
		-- items could be bought again), kill list and karma clean-round flag, decoy/radar/disguise state, ...
		-- Save those round flags and put them back after the respawn.
		local saved = {
			bought = ply.bought, kills = ply.kills, decoy = ply.decoy, radar_charge = ply.radar_charge,
			bomb_wire = ply.bomb_wire, mute_team = ply.mute_team, traitor_gvoice = ply.traitor_gvoice,
			disguised = ply:GetNWBool("disguised", false),
			clean = ply.GetCleanRound and ply:GetCleanRound()
		}

		ply:UnSpectate()
		ply:Spawn() -- We have to spawn before editing anything
		self.AllowDrop = true

		ply.bought = saved.bought or ply.bought
		ply.kills = saved.kills or ply.kills
		ply.decoy = saved.decoy
		ply.radar_charge = saved.radar_charge or ply.radar_charge
		ply.bomb_wire = saved.bomb_wire
		ply.mute_team = saved.mute_team or ply.mute_team
		ply.traitor_gvoice = saved.traitor_gvoice or false
		ply:SetNWBool("disguised", saved.disguised)
		if saved.clean ~= nil and ply.SetCleanRound then ply:SetCleanRound(saved.clean) end
		
		ply:SetAngles(prop:GetAngles())
		ply:SetPos(prop:GetPos())
		ply:SetHealth(temphp) -- Clamp health, explanation below
		ply:SetVelocity(prop:GetVelocity())
		ply:DrawViewModel(true)
		ply:DrawWorldModel(true)
		ply:SelectWeapon(self:GetClass())
		prop:Remove() -- Banish our prop
		prop = nil
		
		self:SetNextPrimaryFire(CurTime()+cd)
		local tout = self:GetNWBool("PD_TimeOut", true)
		if tout then
			PD_Msg("Timer ran out and you were undisguised!", ply)
		else
			PD_Msg("Disabled Prop Disguise!", ply)
		end
		PD_Msg("This weapon will cooldown for "..tostring(cd).." seconds", ply)
		ply:SetCredits(creditsSave)
		ply:GiveEquipmentItem(equipNumSave)
	end
end

function SWEP:ModelHandler()
	local ply = self.Owner -- Ply is a lot easier to type
	if not IsValid(ply) then return end
	local tr = ply:GetEyeTrace()
	local ent = tr.Entity
	
	-- RMH: the anti-spam flag was one file-level variable shared by every player on the server; per weapon now.
	if (self.PD_NextModelPick or 0) > CurTime() then return end -- To prevent chat spamming of messages
	self.PD_NextModelPick = CurTime() + 1
	
	if not IsValid(ent) then return end -- RMH: trace into the sky gives NULL
	if ent:IsPlayer() or ent:IsNPC() or ent:GetClass() == "prop_ragdoll" or tr.HitWorld or ent:IsWeapon() then
		PD_Msg("That entity is not a prop.", ply)
		return
	elseif IsValid(ent) then -- The PROP is valid
		if string.sub( ent:GetClass(), 1, 5 ) ~= "prop_" then -- The last check
			PD_Msg("That entity is not a valid prop", ply)
			return
		end
		-- This entity IS a prop without a shadow of a doubt.
		for CANT, EVEN in pairs(self.Blacklist) do
			if ent:GetModel() == EVEN then
				print("I LITERALLY CANT EVEN")
				PD_Msg("That model is blacklisted, sorry.", ply)
				return
			end
		end
		
		local mdl = ent:GetModel()
		local rad = ent:BoundingRadius() 
		if rad < GetGlobalInt("ttt_prop_disguiser_min_prop_size", 5) then -- All self explanatory
			PD_Msg("That model is too small!", ply)
			return
		elseif rad > GetGlobalInt("ttt_prop_disguiser_max_prop_size", 100) then
			PD_Msg("That model is too big!", ply)
			return
		else -- If its not a bad prop, choose it.
			self.DisguiseProp = mdl
			PD_Msg("Set Disguise Model to ("..mdl..")!", ply)
		end
	end
end

-- RMH: if the weapon leaves its owner while "disguised" (death drop), reset its state so whoever picks it up
-- can use it (it otherwise stayed stuck in the disguised state forever).
function SWEP:OnDrop()
	if self:GetNWBool("PD_WepDisguised") then
		self:SetNWBool("PD_WepDisguised", false)
		self.AllowDrop = true
		if SERVER and IsValid(self.Prop) then self.Prop:Remove() end
	end
end

-- RMH perf: constant HUD colours (were rebuilt every frame while disguised)
local PD_COL_BG, PD_COL_BAR, PD_COL_TEXT = Color(10,10,10,200), Color(52, 152, 219,200), Color(255,255,255,255)

function SWEP:DrawHUD()
	local ply = self.Owner
	local propped = ply:GetNWBool("PD_Disguised")
	local disguised = self:GetNWBool("PD_WepDisguised")
	local time = GetGlobalInt("ttt_prop_disguiser_time", 20) -- RMH: fallback matches the new default
	
	--print(disguised, propped)
	if disguised and propped then
		local w = ScrW()
		local h = ScrH()
		local x_axis, y_axis, width, height = 800, 98, 320, 54
		draw.RoundedBox(2, x_axis, y_axis, width, height, PD_COL_BG)
	
		local timeleft = ply:GetNWFloat("PD_TimeLeft") - CurTime() -- Subtract (float + Cur) from Cur
		timeleft = math.Round(timeleft or 0, 1) -- Round for simplicity
		timeleft = math.Clamp(timeleft, 0, time) -- Clamp to prevent negatives
		
		local Segments = width / time -- Divide the width into the timer 
		local CountdownBar = timeleft * Segments -- Bar length 
		CountdownBar = math.Clamp(CountdownBar, 3, 320)

		draw.RoundedBox(2, x_axis, y_axis, CountdownBar, height, PD_COL_BAR)
		draw.SimpleText(timeleft, "Trebuchet24", x_axis + 160, y_axis + 27, PD_COL_TEXT, 1, 1)
	end
end

local function DeathHandler(ply, inflictor, att)
	if ply:GetNWBool("PD_Disguised") then
		timer.Remove("PD_DisguiseTime_" .. ply:EntIndex())
		if IsValid(ply.DisguisedProp) then
			ply.DisguisedProp:Remove() -- If the player is disguised, remove their disguise.
		end
		-- RMH: clear the flags, they otherwise stayed set into the next round
		ply:SetNWBool("PD_Disguised", false)
		ply:SetNWFloat("PD_TimeLeft", 0)
	end
end

local function DamageHandler( ent, dmginfo ) -- Entity Take Damage
	-- Damage method copied from my Destructible Doors and Door Locker addons
	if ent.IsADisguise and SERVER and IsValid(ent.TiedPly) then
		local ply = ent.TiedPly
		
		local dbug_mdl = ent:GetModel()
		local h = ent.fakehp 
		local dmg = dmginfo:GetDamage()
		ent.fakehp = h - (dmg) -- Artificially take damage for the prop
		ent.hp_constant = ent:Health() -- Make sure this stays updated
		if ent.fakehp <= 0 then 
			net.Start("DisguiseDestroyed")
			net.Send(ply) -- Tell the client to draw our fancy messages
			
			-- RMH: ply:Kill() counted as a suicide, so whoever destroyed the disguise got no kill
			-- (karma, credits and score never saw the attacker). Kill with a damage info carrying the attacker.
			local att = dmginfo:GetAttacker()
			if IsValid(att) and att ~= ply then
				local kill = DamageInfo()
				kill:SetDamage(math.max(ply:Health(), 1) * 100 + 1000)
				kill:SetAttacker(att)
				kill:SetInflictor(IsValid(dmginfo:GetInflictor()) and dmginfo:GetInflictor() or att)
				kill:SetDamageType(DMG_GENERIC)
				kill:SetDamagePosition(ent:GetPos())
				ply:TakeDamageInfo(kill)
			end
			if ply:Alive() then ply:Kill() end -- Kill the player
			
				local effectdata = EffectData() -- EFFECTS!
			effectdata:SetOrigin( ent:GetPos() + ent:OBBCenter() )
			effectdata:SetMagnitude( 5 )
			effectdata:SetScale( 2 )
			effectdata:SetRadius( 5 )
			util.Effect( "Sparks", effectdata )
			ent:Remove() -- Remove the disguise
		else
			-- Sometimes the Prop's defined Health is lower than what it should be, so it gets destroyed early. 
			-- This is a fix for it
			timer.Simple(0.5, function() -- Wait a little bit
				if not IsValid(ply) then return end -- RMH: player may have left
				if not IsValid(ent) and ply:GetNWBool("PD_Disguised") and ply:Alive() then 
					-- Player is disguised but the disguise doesnt exist anymore
					print("[Prop Disguise Debug]")
					print(ply:Nick().." used wonky prop ("..dbug_mdl..") and was automatically killed!")
					print("Recommended you add this prop to the blacklist")
					ply:Kill() -- Kill the player
					net.Start("DisguiseDestroyed")
					net.Send(ply)
				end
			end)
		end
	end
end


local function RoundEndHandler()
	for i, v in player.Iterator() do
    		if v:GetNWBool("PD_Disguised") then
			timer.Remove("PD_DisguiseTime_" .. v:EntIndex())
			-- RMH: properly undisguise (un-spectate) players who are still disguised at round end instead
			-- of leaving them as a camera with the prop deleted
			local wep = v:GetWeapon("weapon_ttt_prop_disguiser")
			if IsValid(wep) and wep:GetNWBool("PD_WepDisguised") and IsValid(wep.Prop) then
				wep:PropUnDisguise()
			end
			if IsValid(v.DisguisedProp) then
				v.DisguisedProp:Remove() -- If the player is disguised, remove their disguise.
			end
			v:SetNWBool("PD_Disguised", false)
			v:SetNWFloat("PD_TimeLeft", 0)
		end
	end
end

hook.Add("EntityTakeDamage","CauseGodModeIsOP", DamageHandler)
hook.Add("PlayerDeath","EntDestroyeronDeath", DeathHandler)
hook.Add("TTTEndRound","EntDestroyeronRoundEnd", RoundEndHandler)
hook.Add("TTTPrepareRound","EntDestroyeronRoundPrep", RoundEndHandler)

if CLIENT then
	local white = Color( 255, 255, 255 )
	local PropDisguiseCol = Color(52, 152, 219)
	
	net.Receive( "DisguiseDestroyed", function( len, ply ) -- Recieve the message
		chat.AddText( PropDisguiseCol, "Prop Disguiser: ", white, 
		"Your disguise was destroyed and you were ",  Color( 170, 0, 0 ), "KILLED",white,"!!")
	end)
	
	net.Receive( "PD_ChatPrint", function( len, ply ) -- Recieve the message
		local txt = net.ReadString()
		chat.AddText( PropDisguiseCol, "Prop Disguiser: ", white, txt)
	end)
end