if SERVER then
	AddCSLuaFile()
end

SWEP.PrintName			= "Fortnite Building"			  
SWEP.Author				= "TheBroomer"  
SWEP.Instructions			= [[Build just like in Fortnite!
								Farm materials by hitting things
								with your crowbar.]]
local ttt_fortniteMode = 0
local ttt_startResources = 0
local sb_startMaterials = 0
local infiniteResources = 0
local hideHudWhenOnOtherWeapon = CreateConVar("fortnite_hide_hud_on_other_weapons", 0, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Should the HUD be hidden when another weapon is in use")
local oldControls = CreateConVar("fortnite_old_controls", 0, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Should the old controls get used")


local fortntite_buildingSounds = CreateConVar("fortnite_building_sounds", 1, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Should the buildings do the typical Fortnite sounds when they are about to be built")
local ttt_fortnite_buildings_limit = 0

if SERVER then
	concommand.Add( "fortnite_switchModeto", function( ply, cmd, args )
		-- RMH: client-callable: validate the caller, that they own the tool, and the mode (0-3);
		-- previously a nil/garbage mode or a player without the tool caused Lua errors.
		if not IsValid(ply) then return end
		local fortnite_weapon = ply:GetWeapon("weapon_ttt_fortnite_building")
		if not IsValid(fortnite_weapon) then return end
		local mode = math.floor(tonumber(args[1] or "") or -1)
		if mode < 0 or mode > 3 then return end
		--print(args[1])
		fortnite_weapon.Mode = mode
		--ply:GetActiveWeapon():SetNWInt("Fortnite_Mode")
		fortnite_weapon:SetNewMode()
	end )
end
									
if(GAMEMODE_NAME == "terrortown") then
	ttt_fortniteMode = CreateConVar("ttt_fortnite_builder_loadout", 0, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Should the Fortnite Building Tool be avaiable in the loadout for everyone")
	infiniteResources = CreateConVar("ttt_infinite_resources", 0, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Infinite Resources")
	ttt_fortnite_buildings_limit = CreateConVar("ttt_fortnite_buildings_limit", -1, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The amount of buildings, that can be placed over all (-1 for infinite)")
	
	local amount = 0
	if(!ttt_fortniteMode:GetBool()) then
		amount = 100
	end
	ttt_startResources = CreateConVar("ttt_fortnite_start_materials", amount, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The amount of mats you start with.")
	
	SWEP.EquipMenuData = {
		type = "item_weapon", 
		desc = [[Build just like in Fortnite!
				Farm materials by hitting things
				with your crowbar.]]
	}

	SWEP.Slot				= 7
	SWEP.Icon = "vgui/ttt_fortnite_icon.png"

	SWEP.Base				= "weapon_tttbase"

	SWEP.Spawnable = false
	SWEP.Kind = 143
	SWEP.AutoSpawnable = false

	SWEP.LimitedStock = true

	SWEP.CanBuy = {}
	SWEP.InLoadoutFor            = {ROLE_INNOCENT, ROLE_TRAITOR, ROLE_DETECTIVE}

	if(!ttt_fortniteMode:GetBool()) then
		SWEP.CanBuy = { ROLE_TRAITOR, ROLE_DETECTIVE }
		SWEP.InLoadoutFor   = {}
	end

	SWEP.AllowDrop    = false

else
	
	sb_startMaterials = CreateConVar("sb_fortnite_start_materials", 100, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The amount of mats you start with.")
	infiniteResources = CreateConVar("sb_infinite_resources", 1, {FCVAR_SERVER_CAN_EXECUTE, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Infinite Resources")
	
	if CLIENT then
		SWEP.Purpose = "Fortnite like building"
		SWEP.Instructions			= "Build just like in Fortnite! Farm materials by hitting things with your crowbar."
		SWEP.Slot				= 1
		SWEP.SlotPos			= 2
		SWEP.Category = "Fortnite Weapons"
		SWEP.WepSelectIcon = surface.GetTextureID("VGUI/fortnite_builder")
		SWEP.BounceWeaponIcon = true
		SWEP.DrawAmmo = false
		SWEP.DrawCrosshair = false
	end
		
	SWEP.Spawnable = true
	SWEP.Weight = 5
	SWEP.AllowDrop    = true
	
end
SWEP.Wood = 0
SWEP.Bricks = 0
SWEP.Metal = 0

SWEP.DeploySpeed = 0.01
SWEP.Primary.Ammo       = "none" 
--SWEP.Primary.Recoil			= 8
--SWEP.Primary.Damage = 24
--SWEP.Primary.Delay = 0.8
SWEP.Primary.Cone = 0
SWEP.Primary.ClipSize        = -1
SWEP.Primary.DefaultClip     = -1
if(GAMEMODE_NAME == "terrortown" && ttt_fortnite_buildings_limit:GetInt() != -1) then
	--print("limits")
	SWEP.Primary.Ammo       = "Fortnite_Buildings" 
	SWEP.Primary.ClipSize        = ttt_fortnite_buildings_limit:GetInt()
	SWEP.Primary.DefaultClip     = ttt_fortnite_buildings_limit:GetInt()
	SWEP.Primary.ClipMax 		= ttt_fortnite_buildings_limit:GetInt()
end

SWEP.Primary.Automatic = true

SWEP.AutoSpawnable      = false

SWEP.ViewModelFlip  	= false
SWEP.DrawCrosshair 		= false
SWEP.UseHands			= true
SWEP.ViewModelFOV		= 60
SWEP.ViewModel			= "models/weapons/v_fortnite_builder.mdl"
SWEP.WorldModel			= "models/weapons/w_fortnite_builder.mdl"

local function ShadowedText(text, font, x, y, color, xalign, yalign)

   draw.SimpleText(text, font, x+2, y+2, COLOR_BLACK, xalign, yalign)
 
   draw.SimpleText(text, font, x, y, color, xalign, yalign)
end

if CLIENT then
	function draw.OutlinedBoxCopy( x, y, w, h, thickness, clr )
		surface.SetDrawColor( clr )
		for i=0, thickness - 1 do
			surface.DrawOutlinedRect( x + i, y + i, w - i * 2, h - i * 2 )
		end
	end
end

-- RMH perf: HUD icon materials and constant colours, previously rebuilt via Material()/Color() every HUDPaint frame
local hudMatCache = {}
local function HUDMat(path)
	local m = hudMatCache[path]
	if not m then m = Material(path) hudMatCache[path] = m end
	return m
end
local HUD_COL_SEL = Color(88, 88, 110, 170)
local HUD_COL_BG = Color(0, 0, 0, 100)
local HUD_COL_WHITE = Color(255, 255, 255, 255)

local function GetCurrentModel(mode, material)
	if material == FORTNITE_WOOD then
		if mode == FORTNITE_STAIRS then
			return "models/fortnitea31/buildingparts/pbw/wood/wood_stairw.mdl"
		elseif mode == FORTNITE_ROOF then
			return "models/fortnitea31/buildingparts/pbw/wood/wood_roofc.mdl"
		elseif mode == FORTNITE_WALL then
			return "models/fortnitea31/buildingparts/pbw/wood/wood_wall.mdl"
		elseif mode == FORTNITE_FLOOR then
			return "models/fortnitea31/buildingparts/pbw/wood/wood_floor.mdl"
		end
	elseif material == FORTNITE_STONE then
		if mode == FORTNITE_STAIRS then
			return "models/fortnitea31/buildingparts/pbw/brick/brick_stairw.mdl"
		elseif mode == FORTNITE_ROOF then
			return "models/fortnitea31/buildingparts/pbw/brick/brick_roofc.mdl"
		elseif mode == FORTNITE_WALL then
			return "models/fortnitea31/buildingparts/pbw/brick/brick_wall.mdl"
		elseif mode == FORTNITE_FLOOR then
			return "models/fortnitea31/buildingparts/pbw/brick/brick_floor.mdl"
		end
	else
		if mode == FORTNITE_STAIRS then
			return "models/fortnitea31/buildingparts/pbw/metal/metal_stairw.mdl"
		elseif mode == FORTNITE_ROOF then
			return "models/fortnitea31/buildingparts/pbw/metal/metal_roofc.mdl"
		elseif mode == FORTNITE_WALL then
			return "models/fortnitea31/buildingparts/pbw/metal/metal_wall.mdl"
		elseif mode == FORTNITE_FLOOR then
			return "models/fortnitea31/buildingparts/pbw/metal/metal_floor.mdl"
		end
	end
end

function SWEP:ShiftModelAccordingToRotation(ent)
	
	local worldShift = 205
	
	local offsetYaw = self.RotationOffset
	local plyYaw = ent:GetAngles().y
	
	ent:SetAngles(ent:GetAngles() + Angle(0, offsetYaw, 0))
	local forward = ent:GetAngles():Forward()
	local right = ent:GetAngles():Right()
	
	if(plyYaw == 0) then
		if(offsetYaw == 0) then 
		end
		if(offsetYaw == 90) then 
			ent:SetPos(ent:GetPos() + Vector(100, -100, 0))
		end
		if(offsetYaw == -90) then
			ent:SetPos(ent:GetPos() + Vector(100, 100, 0))

		end
		if(offsetYaw == 180) then
			ent:SetPos(ent:GetPos() - worldShift * forward)
		end
	end
	if(plyYaw == 90) then
		if(offsetYaw == 0) then 
		end
		if(offsetYaw == 90) then 
			ent:SetPos(ent:GetPos() + Vector(100, 100, 0))
		end
		if(offsetYaw == -90) then
			ent:SetPos(ent:GetPos() + Vector(-100, 100, 0))

		end
		if(offsetYaw == 180) then
			ent:SetPos(ent:GetPos() - worldShift * forward)
		end
	end
	if(plyYaw == -90) then
		if(offsetYaw == 0) then 
		end
		if(offsetYaw == 90) then 
			ent:SetPos(ent:GetPos() + Vector(-100, -100, 0))
		end
		if(offsetYaw == -90) then
			ent:SetPos(ent:GetPos() + Vector(100, -100, 0))

		end
		if(offsetYaw == 180) then
			ent:SetPos(ent:GetPos() - worldShift * forward)
		end
	end
	if(plyYaw == 180) then
		if(offsetYaw == 0) then 
		end
		if(offsetYaw == 90) then 
			ent:SetPos(ent:GetPos() + Vector(-100, 100, 0))
		end
		if(offsetYaw == -90) then
			ent:SetPos(ent:GetPos() + Vector(-100, -100, 0))

		end
		if(offsetYaw == 180) then
			ent:SetPos(ent:GetPos() - worldShift * forward)
		end
	end
	
	if(self.Mode == FORTNITE_WALL) then
		if(offsetYaw == 0) then 
		end
		if(offsetYaw == 90) then
			ent.posID = ent.posID - forward + right
		end
		if(offsetYaw == -90) then
			ent.posID = ent.posID - forward - right
		end
		if(offsetYaw == 180) then
			ent.posID = ent.posID - 2 * forward
		end
	end
	self:RMH_KeepInFront(ent)
	ent:SetNWVector("posID", ent.posID)
end

-- RMH: the target is snapped to the nearest 205-unit grid line, and floors/stairs/roofs extend from that
-- line back toward the player, so depending on where you stood in a cell the piece started up to ~60 units
-- behind you (~125 looking diagonally). If it reaches behind the player, move it one cell forward. This runs
-- for the server build and for the client preview alike, so the ghost still shows exactly what gets built.
function SWEP:RMH_KeepInFront(ent)
	if self.Mode == FORTNITE_WALL or not ent.posID then return end
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	local facing = Angle(0, owner:EyeAngles().yaw, 0)
	facing:SnapTo("y", 90)
	local f = facing:Forward()
	f = Vector(math.Round(f.x), math.Round(f.y), 0)
	if f:IsZero() then return end
	local mn, mx = ent:GetModelBounds()
	if not mn then return end
	local pp = owner:GetPos()
	local near = math.huge
	for _, x in ipairs({mn.x, mx.x}) do
		for _, y in ipairs({mn.y, mx.y}) do
			near = math.min(near, (ent:LocalToWorld(Vector(x, y, 0)) - pp):Dot(f))
		end
	end
	if near < -16 then -- more than half a player width behind the player's centre
		ent:SetPos(ent:GetPos() + f * 205)
		ent.posID = ent.posID + f * 2
	end
end

function SWEP:ReduceMaterials()
	if infiniteResources:GetBool() then
		return
	end
	
	if(GAMEMODE_NAME == "terrortown" && ttt_fortnite_buildings_limit:GetInt() != -1) then
		self:SetClip1(self:Clip1() - 1)
	end
	
	if(self.Material == FORTNITE_WOOD) then
		self.Wood = self.Wood - 10
	end
	if(self.Material == FORTNITE_STONE) then
		self.Bricks = self.Bricks - 10
	end
	if(self.Material == FORTNITE_METAL) then
		self.Metal = self.Metal - 10
	end
	
	self:SetNWInt("Fortnite_Wood", self.Wood)
	self:SetNWInt("Fortnite_Bricks", self.Bricks)
	self:SetNWInt("Fortnite_Metal", self.Metal)
	
	self:SetNWInt("Fortnite_Material", self.Material)
end

function SWEP:SetNewMode()
	if(game.SinglePlayer()) then
		self:SetNWInt("Fortnite_Mode", self.Mode)
	end
	
	if CLIENT then
		chat.PlaySound()
		self.c_Model:SetModel(GetCurrentModel(self.Mode, self.Material))
		self.c_Model.Mode = self.Mode
	end
end

function SWEP:Initialize()
	self.LastPosID = -1
	self.LastRotation = -1

	self.deployed = false
	self:SetHoldType("duel")
	self.Mode = 0
	self.Material = 0
	
	self:SetSkin(1)
	--self.Owner:GetViewModel():SetSkin(1)
	self.ReloadingTime = 0
	
	self.RotationOffset = 0
	
	self.SelectModels = false
	
	if CLIENT then
		surface.CreateFont("Fortnite_Structure_Font",   {font = "Trebuchet24",
									size = 18,
									weight = 750})
									
		surface.CreateFont("Fortnite_HUD_Font",   {font = "Trebuchet24",
									size = 20,
									weight = 1250})
									
		-- RMH: LocalPlayer() is NULL while joining (weapons in the world initialise then); Think recreates it later
		if IsValid(LocalPlayer()) then
		self.c_Model = ents.CreateClientProp()
		self.c_Model:SetPos( LocalPlayer():GetPos() )
		self.c_Model:SetModel( GetCurrentModel(self.Mode, self.Material))
		self.c_Model.Mode = self.Mode
		
		--self.c_Model:SetParent( self.Ow
		self.c_Model:Spawn()
		self.c_Model:SetNoDraw(true)											
		end
	end
		
	hook.Add("Think", "Fortnite_Building_Hide" .. tostring(self), function()
	if(CLIENT && IsValid(self) && !IsValid(LocalPlayer()) && IsValid(self.c_Model)) then
		self.c_Model:SetNoDraw(true)
	end
	end)
	
	if(GAMEMODE_NAME == "terrortown") then
		self.Wood = ttt_startResources:GetInt()
		self.Bricks = ttt_startResources:GetInt()
		self.Metal = ttt_startResources:GetInt()		
	else
		self.Wood = sb_startMaterials:GetInt()
		self.Bricks = sb_startMaterials:GetInt()
		self.Metal = sb_startMaterials:GetInt()
	end
	
	self:SetNWInt("Fortnite_Wood", self.Wood)
	self:SetNWInt("Fortnite_Bricks", self.Bricks)
	self:SetNWInt("Fortnite_Metal", self.Metal)
	
	hook.Add("KeyPress", "Fortnite_HarvestMaterials" .. tostring(self), function(ply, key)
		
		if(IsValid(ply) &&  IsValid(ply:GetActiveWeapon()) && (ply:GetActiveWeapon():GetClass() == "weapon_zm_improvised" || ply:GetActiveWeapon():GetClass() == "weapon_crowbar") && ply:HasWeapon("weapon_ttt_fortnite_building")  && key == IN_ATTACK) then
			-- RMH: returning true from KeyPress blocked every other KeyPress hook and the gamemode's
			if not IsFirstTimePredicted() then return end
			ply.Fortnite_Harvest = true
			ply.Fortnite_Harvest_LastTime = 0
		end
	end)
	
	hook.Add("KeyRelease", "Fortnite_HarvestMaterials_Release" .. tostring(self), function(ply, key)
		if(IsValid(ply) &&  IsValid(ply:GetActiveWeapon()) && (ply:GetActiveWeapon():GetClass() == "weapon_zm_improvised" || ply:GetActiveWeapon():GetClass() == "weapon_crowbar") && ply:HasWeapon("weapon_ttt_fortnite_building") && key == IN_ATTACK) then
			if not IsFirstTimePredicted() then return end -- RMH: see KeyPress
			ply.Fortnite_Harvest = false
		end
	end)
	
	hook.Add("PlayerPostThink", "Fortnite_HarvestMaterials_Think" .. tostring(self), function(ply)
		if(IsValid(ply) &&  IsValid(ply:GetActiveWeapon()) && (ply:GetActiveWeapon():GetClass() == "weapon_zm_improvised" || ply:GetActiveWeapon():GetClass() == "weapon_crowbar") && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self && ply.Fortnite_Harvest && ply.Fortnite_Harvest_LastTime < CurTime()) then
			ply.Fortnite_Harvest_LastTime = CurTime() + 0.5
			if GAMEMODE_NAME != "terrortown" then
				ply.Fortnite_Harvest_LastTime = CurTime() + 0.4
			end
			
			local spos = ply:GetShootPos()
			local sdest = spos + (ply:GetAimVector() * 70)

			local tr_main = util.TraceLine({start=spos, endpos=sdest, filter=ply, mask=MASK_SHOT_HULL})
			local hitEnt = tr_main.Entity
			local fortnite = ply:GetWeapon("weapon_ttt_fortnite_building")
			--print(fortnite, fortnite.Owner)
			
			if(!IsValid(fortnite)) then return end
			if(IsValid(hitEnt) && hitEnt:GetClass() == "ent_fortnitestructure") then return end
			
			timer.Create("Fortnite_GiveMaterials_Late" .. ply:EntIndex(), 0.07, 1, function()
			if not IsValid(fortnite) then return end -- RMH: tool can be gone 0.07 s later
			if(tr_main.MatType == MAT_WOOD) then
				fortnite.Wood = fortnite.Wood + 5
			elseif(tr_main.MatType == MAT_CONCRETE || tr_main.MatType == MAT_TILE) then
				fortnite.Bricks = fortnite.Bricks + 5
			elseif(tr_main.MatType == MAT_METAL || tr_main.MatType == MAT_VENT || tr_main.MatType == MAT_GRATE) then
				fortnite.Metal = fortnite.Metal + 5
			elseif(tr_main.Hit && tr_main.MatType != MAT_FLESH && tr_main.MatType != MAT_ALIENFLESH && tr_main.MatType != MAT_ANTLION && tr_main.MatType != MAT_BLOODYFLESH) then
				local randMat = util.SharedRandom("Random", 1, 4, CurTime() )
				randMat = math.floor(randMat)
				if(randMat == 1) then 
					fortnite.Wood = fortnite.Wood + 1
				elseif(randMat == 2) then
					fortnite.Bricks = fortnite.Bricks + 1
				else
					fortnite.Metal = fortnite.Metal + 1
				end
			end
			--print(fortnite.Wood, fortnite.Bricks, fortnite.Metal)
			
			fortnite:SetNWInt("Fortnite_Wood", fortnite.Wood)
			fortnite:SetNWInt("Fortnite_Bricks", fortnite.Bricks)
			fortnite:SetNWInt("Fortnite_Metal", fortnite.Metal)
			
			end)
		end
	end)
	
	if game.SinglePlayer() then
		hook.Add("Think", "Fortnite_SinglePlayerUpdateHUD" .. tostring(self), function()
			if CLIENT && IsValid(self) && IsValid(self.Owner) then
				self.Wood =	self:GetNWInt("Fortnite_Wood")
				self.Bricks =	self:GetNWInt("Fortnite_Bricks")
				self.Metal =	self:GetNWInt("Fortnite_Metal")
			end
		end)
	end
	
	hook.Add("HUDPaint", "Fortnite_HUD" .. tostring(self), function()
		-- RMH: guard NULL weapon/player (the active weapon is NULL while dead or between switches)
		if !IsValid(self) || !IsValid(LocalPlayer()) then return end
		if !LocalPlayer():HasWeapon("weapon_ttt_fortnite_building") || LocalPlayer() != self.Owner then return end
		if hideHudWhenOnOtherWeapon:GetBool() && (!IsValid(LocalPlayer():GetActiveWeapon()) || LocalPlayer():GetActiveWeapon():GetClass() !="weapon_ttt_fortnite_building") then return end
		
		if(self.Material == FORTNITE_WOOD) then
			draw.RoundedBox(2, ScrW() - 300, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_SEL )
		elseif(self.Material == FORTNITE_STONE) then
			draw.RoundedBox(2, ScrW() - 200, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_SEL )
		else
			draw.RoundedBox(2, ScrW() - 100, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_SEL )
		end
		
		--draw material colors
		draw.RoundedBox(2, ScrW() - 300, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_BG ) 
		surface.SetMaterial(HUDMat("HUD/wood_logo.png"))
		surface.SetDrawColor(255,255,255,255)
		surface.DrawTexturedRect(ScrW() - 300, ScrH() / 2 - ScrH() / 16, 70, 70 )
		
		draw.RoundedBox(2, ScrW() - 200, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_BG ) 
		surface.SetMaterial(HUDMat("HUD/brick_logo.png"))
		surface.SetDrawColor(255,255,255,255)
		surface.DrawTexturedRect(ScrW() - 200, ScrH() / 2 - ScrH() / 16, 70, 70 )
		
		draw.RoundedBox(2, ScrW() - 100, ScrH() / 2 - ScrH() / 16 - 10, 70, 130, HUD_COL_BG ) 
		surface.SetMaterial(HUDMat("HUD/metal_logo.png"))
		surface.SetDrawColor(255,255,255,255)
		surface.DrawTexturedRect(ScrW() - 100, ScrH() / 2 - ScrH() / 16, 70, 70 )
		
		if(infiniteResources:GetBool()) then
			--draw text
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			local width, height = surface.GetTextSize( "∞" )
			draw.DrawText("∞", "Fortnite_HUD_Font", ScrW() - 300 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
			
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			--local width, height = surface.GetTextSize( tostring(self.Bricks) )
			draw.DrawText("∞", "Fortnite_HUD_Font", ScrW() - 200 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
			
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			--local width, height = surface.GetTextSize( tostring(self.Metal) )
			draw.DrawText("∞", "Fortnite_HUD_Font", ScrW() - 100 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
		else
			--draw text
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			local width, height = surface.GetTextSize( tostring(self.Wood) )
			draw.DrawText(tostring(self.Wood), "Fortnite_HUD_Font", ScrW() - 300 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
			
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			local width, height = surface.GetTextSize( tostring(self.Bricks) )
			draw.DrawText(tostring(self.Bricks), "Fortnite_HUD_Font", ScrW() - 200 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
			
			surface.SetDrawColor(255,255,255,255)
			surface.SetFont( "Fortnite_HUD_Font" )
			local width, height = surface.GetTextSize( tostring(self.Metal) )
			draw.DrawText(tostring(self.Metal), "Fortnite_HUD_Font", ScrW() - 100 + 35 - width / 2, ScrH() / 2 - ScrH() / 16 + 85, HUD_COL_WHITE)
		end
		
		if(!self.SelectModels) then
			--draw building types
			
			surface.SetMaterial(HUDMat("HUD/wall_logo.png"))
			surface.SetDrawColor(255,255,255, 255)
			surface.DrawTexturedRect(ScrW() - 258, ScrH() / 2 - ScrH() / 16 + 159, 54, 54 )
			
			surface.SetMaterial(HUDMat("HUD/floor_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 200, ScrH() / 2 - ScrH() / 16 + 159, 54, 54 )
			
			surface.SetMaterial(HUDMat("HUD/stairs_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 142, ScrH() / 2 - ScrH() / 16 + 159, 54, 54 )
			
			surface.SetMaterial(HUDMat("HUD/roof_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 84, ScrH() / 2 - ScrH() / 16 + 159, 54, 54 )
		
			--draw building type selection
			if(self.Mode == FORTNITE_WALL) then
				draw.OutlinedBoxCopy(ScrW() - 258, ScrH() / 2 - ScrH() / 16 + 159, 54, 54, 2, HUD_COL_WHITE)
			elseif(self.Mode == FORTNITE_FLOOR) then
				draw.OutlinedBoxCopy(ScrW() - 200, ScrH() / 2 - ScrH() / 16 + 159, 54, 54, 2, HUD_COL_WHITE)
			elseif(self.Mode == FORTNITE_STAIRS) then
				draw.OutlinedBoxCopy(ScrW() - 142, ScrH() / 2 - ScrH() / 16 + 159, 54, 54, 2, HUD_COL_WHITE)
			else
				draw.OutlinedBoxCopy(ScrW() - 84, ScrH() / 2 - ScrH() / 16 + 159, 54, 54, 2, HUD_COL_WHITE)
			end
		else
			--draw building types
		
			surface.SetMaterial(HUDMat("HUD/wall_logo.png"))
			surface.SetDrawColor(255,255,255, 255)
			surface.DrawTexturedRect(ScrW() - 346, ScrH() / 2 - ScrH() / 16 + 170, 76, 76 )
			
			surface.SetMaterial(HUDMat("HUD/floor_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 266, ScrH() / 2 - ScrH() / 16 + 170, 76, 76 )
			
			surface.SetMaterial(HUDMat("HUD/stairs_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 186, ScrH() / 2 - ScrH() / 16 + 170, 76, 76 )
			
			surface.SetMaterial(HUDMat("HUD/roof_logo.png"))
			surface.SetDrawColor(255,255,255,255)
			surface.DrawTexturedRect(ScrW() - 106, ScrH() / 2 - ScrH() / 16 + 170, 76, 76 )
			
			--draw building type selection
			if(self.Mode == FORTNITE_WALL) then
				draw.OutlinedBoxCopy(ScrW() - 346, ScrH() / 2 - ScrH() / 16 + 170, 76, 76, 2, HUD_COL_WHITE)
			elseif(self.Mode == FORTNITE_FLOOR) then
				draw.OutlinedBoxCopy(ScrW() - 266, ScrH() / 2 - ScrH() / 16 + 170, 76, 76, 2, HUD_COL_WHITE)
			elseif(self.Mode == FORTNITE_STAIRS) then
				draw.OutlinedBoxCopy(ScrW() - 186, ScrH() / 2 - ScrH() / 16 + 170, 76, 76, 2, HUD_COL_WHITE)
			else
				draw.OutlinedBoxCopy(ScrW() - 106, ScrH() / 2 - ScrH() / 16 + 170, 76, 76, 2, HUD_COL_WHITE)
			end
		end
		
	end)
	
	self.NextSwitch = CurTime()
	self.SelectModels = false
	-- if SERVER then
		-- concommand.Add( "fortnite_switchModeto" .. tostring(self), function( ply, cmd, args )
			-- print("test")
			-- self.Mode = args[1]
		-- end )
	-- end
	
	
	hook.Add( "PlayerBindPress", "fortnite_commands" .. tostring(self), function( ply, bind, pressed )
		if ( ply:InVehicle() || ply != LocalPlayer() || !ply:Alive()) then self.SelectModels = false return end
		
		--print(bind)
		
		if(bind == "fortnite" && pressed && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self) then
			if(!self.SelectModels) then
				self.LastWeapon = ply:GetActiveWeapon()
				input.SelectWeapon(self)
				self.SelectModels = true
			else
				if(IsValid(self.LastWeapon) && self.LastWeapon != self) then
					input.SelectWeapon(self.LastWeapon)
				else
					input.SelectWeapon(ply:GetWeapons()[1])
				end
				self.SelectModels = false
			end
		elseif(bind == "gm_showhelp" && pressed && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self) then
			if(!self.SelectModels) then
				self.LastWeapon = ply:GetActiveWeapon()
				input.SelectWeapon(self)
				
				self.Mode = 0
				self:SetNewMode()
				RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
				
				self.SelectModels = true
			else
				if IsValid(ply:GetWeapons()[1]) then
					input.SelectWeapon(ply:GetWeapons()[1])
				end
				
				self.SelectModels = false
			end
			return true
		elseif(bind == "gm_showteam" && pressed && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self) then
			if(!self.SelectModels) then
				self.LastWeapon = ply:GetActiveWeapon()
				input.SelectWeapon(self)
				
				self.Mode = 1
				self:SetNewMode()
				RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
				
				self.SelectModels = true
			else
				if IsValid(ply:GetWeapons()[2]) then
					input.SelectWeapon(ply:GetWeapons()[2])
				end
				
				self.SelectModels = false
			end
			return true
		elseif(bind == "gm_showspare1" && pressed && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self) then
			if(!self.SelectModels) then
				self.LastWeapon = ply:GetActiveWeapon()
				input.SelectWeapon(self)
				
				self.Mode = 2
				self:SetNewMode()
				RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
				
				self.SelectModels = true
			else
				if IsValid(ply:GetWeapons()[3]) then
					input.SelectWeapon(ply:GetWeapons()[3])
				end
				
				self.SelectModels = false
			end
			return true
		elseif(bind == "gm_showspare2" && pressed && ply:HasWeapon("weapon_ttt_fortnite_building") && ply:GetWeapon("weapon_ttt_fortnite_building") == self) then
			if(!self.SelectModels) then
				self.LastWeapon = ply:GetActiveWeapon()
				input.SelectWeapon(self)
				
				self.Mode = 3
				self:SetNewMode()
				RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
				
				self.SelectModels = true
			else
				if IsValid(ply:GetWeapons()[4]) then
					input.SelectWeapon(ply:GetWeapons()[4])
				end
				
				self.SelectModels = false
			end
			return true
		elseif(!IsValid( ply:GetActiveWeapon() ) || ply:GetActiveWeapon() != self ) then self.SelectModels = false return end
		
		if ( bind == "impulse 100" && pressed ) then
			self.SelectModels = !self.SelectModels
			return true
		end

		if ( !self.SelectModels ) then return end

		if ( bind:StartWith( "slot" ) ) then
			if self.NextSwitch > CurTime() then return true end
			self.Mode = math.Clamp(tonumber(bind:sub( 5 )) - 1, 0, 3)
			self:SetNewMode()
			RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
			self.NextSwitch = CurTime() + 0.05
			return true
		end

		if ( bind == "invprev" && pressed ) then
			if self.NextSwitch > CurTime() then return true end
			self.Mode = (self.Mode - 1) % 4
			RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
			self:SetNewMode()
			self.NextSwitch = CurTime() + 0.05
			return true
		end
		if ( bind == "invnext" && pressed ) then
			if self.NextSwitch > CurTime() then return true end
			self.Mode = (self.Mode + 1) % 4
			RunConsoleCommand( "fortnite_switchModeto", tostring(self.Mode) )
			self:SetNewMode()
			self.NextSwitch = CurTime() + 0.05
			return true
		end
	end )
	
	if game.SinglePlayer() then self:SetNWInt("Fortnite_RotationOffest", self.RotationOffset) end
end

function SWEP:CheckForOtherWallAtPosition(ent)
	for k, v in pairs( ents.FindByClass( "ent_fortnitestructure" ) ) do
		local vPos = v:GetNWVector("posID")
		local vMode = v:GetNWInt("Fortnite_Mode")
		--print(vPos:Distance(ent.posID) < 0.1, vMode, ent.Mode)
		if(v != ent && vMode == ent.Mode) then
		
			if(vPos:Distance(ent.posID) < 0.1) then
				return true
			end
		end
	end
	
	return false
end

function SWEP:CheckForValidNeighbourWalls(ent)
	
	--print(ent:GetAngles())
	
	local forward = ent:GetAngles():Forward() * -2
	local right = ent:GetAngles():Right() * 2
	local up = ent:GetAngles():Up() * 2
	
	--print(forward, right, up)
	local neighbours = {}
	
	for k, v in pairs( ents.FindInSphere(ent:GetPos(),500) ) do
		if(IsValid(v) && v:GetClass() == "ent_fortnitestructure" && v != ent) then
			local vPos = v:GetNWVector("posID")
			local vMode = v:GetNWInt("Fortnite_Mode")
			local vAngle = v:GetAngles()
			vAngle.r = 0
			if(vAngle.y == -180) then vAngle.y = 180 end
			
			if(ent.Mode == FORTNITE_STAIRS) then
				if(vMode == FORTNITE_STAIRS) then
					local sideStairs = vAngle == ent:GetAngles() && ( (ent.posID + right):Distance(vPos) < 0.1 || (ent.posID - right):Distance(vPos) < 0.1)
					local upStairs = vAngle == ent:GetAngles() && (vPos:Distance(ent.posID + forward + up) < 0.1 || vPos:Distance((ent.posID - forward) - up) < 0.1)
					local contraryStairs = (vAngle == ent:GetAngles() - Angle(0, 180, 0) || vAngle == ent:GetAngles() + Angle(0, 180, 0)) && (vPos:Distance(ent.posID + forward) < 0.1  || vPos:Distance(ent.posID - forward) < 0.1 || vPos:Distance(ent.posID + up) < 0.1 || vPos:Distance(ent.posID - up) < 0.1)
					
					--print((ent.posID - forward) - up, vPos, ((ent.posID - forward) - up):Distance(vPos), vAngle, ent:GetAngles(), upStairs)
					if(sideStairs || upStairs || contraryStairs) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_WALL) then
					--local upWall = (ent.posID + forward / 2 + up):Distance(vPos) < 0.1 || (ent.posID - forward / 2 - up):Distance(vPos) < 0.1
					--local downWall = (ent.posID + forward / 2 - up):Distance(vPos) < 0.1 || (ent.posID - forward / 2 + up):Distance(vPos) < 0.1
					-- local front = (vPos + wForward):Distance(ent.posID) < 0.1 || (vPos - wForward):Distance(ent.posID) < 0.1
					-- --local 
					
					local wForward = v:GetAngles():Forward() * -1
					local front = (vPos + wForward):Distance(ent.posID) < 0.1 || (vPos - wForward):Distance(ent.posID) < 0.1
					local stairsHead = (vPos + forward / 2 + up):Distance(ent.posID) < 0.1
					local stairsFoot = (vPos - forward / 2 - up):Distance(ent.posID) < 0.1
					
					if(front || stairsHead || stairsFoot) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_FLOOR || vMode == FORTNITE_ROOF) then
					local stairsHead = (ent.posID + forward + up / 2):Distance(vPos) < 0.1 || (ent.posID + up / 2):Distance(vPos) < 0.1
					local stairsFoot = (ent.posID - forward - up / 2):Distance(vPos) < 0.1 || (ent.posID - up / 2):Distance(vPos) < 0.1 
					
					if(stairsHead || stairsFoot) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
			end
			
			if(ent.Mode == FORTNITE_WALL) then
				if(vMode == FORTNITE_STAIRS) then
					local front = (ent.posID + forward / 2):Distance(vPos) < 0.1 || (ent.posID - forward / 2):Distance(vPos) < 0.1
					local sForward = v:GetAngles():Forward() * -1
					local stairsHead = (vPos + sForward + up):Distance(ent.posID) < 0.1
					local stairsFoot = (vPos - sForward - up):Distance(ent.posID) < 0.1
					--print(sForward, vPos + sForward + up, (ent.posID))
					if(front || stairsHead || stairsFoot) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_WALL) then
					local sideWall = (ent.posID + right):Distance(vPos) < 0.1 || (ent.posID - right):Distance(vPos) < 0.1
					local upWall = (ent.posID + up):Distance(vPos) < 0.1 || (ent.posID - up):Distance(vPos) < 0.1
					local crossWall = (ent.posID + right / 2 + forward / 2):Distance(vPos) < 0.1 || (ent.posID - right / 2 + forward / 2):Distance(vPos) < 0.1 || (ent.posID + right / 2 - forward / 2):Distance(vPos) < 0.1 || (ent.posID - right / 2 - forward / 2):Distance(vPos) < 0.1
					if(sideWall || upWall || crossWall) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_FLOOR || vMode == FORTNITE_ROOF) then
					local sForward = v:GetAngles():Forward() * -1
					local sRight = v:GetAngles():Right() * -1
					
					local topFloor = (vPos + up / 2 + sForward):Distance(ent.posID) < 0.1 || (vPos + up / 2 - sForward):Distance(ent.posID) < 0.1 || (vPos + up / 2 + sRight):Distance(ent.posID) < 0.1 || (vPos + up / 2 - sRight):Distance(ent.posID) < 0.1
					local bottomFloor = (vPos - up / 2 + sForward):Distance(ent.posID) < 0.1 || (vPos - up / 2 - sForward):Distance(ent.posID) < 0.1 || (vPos - up / 2 + sRight):Distance(ent.posID) < 0.1 || (vPos - up / 2 - sRight):Distance(ent.posID) < 0.1
					
					if(topFloor || bottomFloor) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
			end
			
			if(ent.Mode == FORTNITE_FLOOR || ent.Mode == FORTNITE_ROOF) then
				if(vMode == FORTNITE_STAIRS) then
					local sForward = v:GetAngles():Forward() * -2
					local stairsHead = (vPos + sForward + up / 2):Distance(ent.posID) < 0.1 || (vPos + up / 2):Distance(ent.posID) < 0.1
					local stairsFoot = (vPos - sForward - up / 2):Distance(ent.posID) < 0.1 || (vPos - up / 2):Distance(ent.posID) < 0.1 
					
					if(stairsHead || stairsFoot) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_WALL) then
					local sForward = v:GetAngles():Forward() * -1
					local topFloor = (vPos + up / 2 + sForward):Distance(ent.posID) < 0.1 || (vPos + up / 2 - sForward):Distance(ent.posID) < 0.1
					local bottomFloor = (vPos - up / 2 + sForward):Distance(ent.posID) < 0.1 || (vPos - up / 2 - sForward):Distance(ent.posID) < 0.1
					
					if(topFloor || bottomFloor) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
				
				if(vMode == FORTNITE_FLOOR || vMode == FORTNITE_ROOF) then
					local sideFloor = (ent.posID + right):Distance(vPos) < 0.1 || (ent.posID - right):Distance(vPos) < 0.1
					local forwardFloor = (ent.posID + forward):Distance(vPos) < 0.1 || (ent.posID - forward):Distance(vPos) < 0.1
					
					if(sideFloor || forwardFloor) then
						table.Add(neighbours, {v})
						if SERVER then table.Add(v.Neighbours, {ent}) end
					end
				end
			end
		end
	end
	
	if SERVER then ent.Neighbours = table.Copy(neighbours) end
	if(table.Count(neighbours) == 0) then 
		return false
	end
	--PrintTable(ent.Neighbours)
	return true
end

function SWEP:PrimaryAttack()
	if not IsFirstTimePredicted() then return end
	
	if(GAMEMODE_NAME == "terrortown" && ttt_fortnite_buildings_limit:GetInt() != -1 && self:Clip1() <= 0) then return end
	
	timer.Create("Fortnite_CModel" .. self.Owner:Nick(), 0.05, 1, function() 
		if IsValid(self.c_Model) then
			self.c_Model:SetModel(GetCurrentModel(self.Mode, self.Material))
			self.c_Model.Mode = self.Mode
		end
	end)
	
	for i=0,2 do
		if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
			self.Material = (self.Material + 1) % 3
			self:SetNWInt("Fortnite_Material", self.Material)
			self.Owner:GetViewModel():SetSkin(self.Material + 1)
			self:SetSkin(self.Material + 1)
		end
	end
	
	
	if CLIENT then return end
	
	if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
		return
	end

	local tracedata = self.Owner:GetEyeTrace() -- RMH: was a global
	--if (tracedata.HitPos:Distance(self.Owner:GetPos()) > 200 || tracedata.HitNonWorld) then return end
	
	--get the players yaw angle and discretize it
	--(self.Owner:EyeAngles().yaw + 180) % 360
	local eyeAnglesYaw = Angle(0, self.Owner:EyeAngles().yaw + 180, 0)	
	eyeAnglesYaw:SnapTo("y", 90)
	if(eyeAnglesYaw.y == -180) then eyeAnglesYaw.y = 180 end
	if(self.Mode == FORTNITE_ROOF || self.Mode == FORTNITE_FLOOR) then
		--eyeAnglesYaw = Angle(0, 0, 0)
	end
	
	--Get the Hitpos unify it to a radius around  the user and then make it fit to a grid
	local unifiedHitPos = -1
	local targetVec = Vector(self.Owner:GetAimVector().x * 250, self.Owner:GetAimVector().y * 250, self.Owner:GetAimVector().z * 70)
	if(self.Mode == FORTNITE_STAIRS) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec )
	elseif(self.Mode == FORTNITE_WALL) then
		unifiedHitPos = self.Owner:GetPos() + (self.Owner:GetAimVector() * 150)
	elseif(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec) + Vector(0, 0, 40)
	end
	
	--shift the stairs to the right position beforehand and afterwards
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, -100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, 100, 0)
	end
	
	unifiedHitPos = Vector(math.floor(unifiedHitPos.x / 205 + 0.5) * 205, math.floor(unifiedHitPos.y / 205 + 0.5) * 205, math.floor(unifiedHitPos.z / 155 + 0.5) * 155)
	
	local fortnite_woodenstairs = ents.Create("ent_fortnitestructure")
	if ( !IsValid( fortnite_woodenstairs ) ) then return end
	
	--set the position ids on the entity
	fortnite_woodenstairs.posID = Vector((unifiedHitPos.x / 205) * 2, (unifiedHitPos.y / 205) * 2, (unifiedHitPos.z / 155) * 2)
	if(eyeAnglesYaw == Angle(0, 180, 0)) then
		fortnite_woodenstairs.posID = fortnite_woodenstairs.posID + Vector(-2, 0, 0)

	end
	if(self.Mode == FORTNITE_WALL) then
		local forward = eyeAnglesYaw:Forward()
		fortnite_woodenstairs.posID = fortnite_woodenstairs.posID - forward
	end
	if(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		local up = eyeAnglesYaw:Up()
		fortnite_woodenstairs.posID = fortnite_woodenstairs.posID - up
	end
	
	--print(fortnite_woodenstairs.posID)
	
	fortnite_woodenstairs:SetNWVector("posID", fortnite_woodenstairs.posID)

	--shift the stairs back to the right position
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, 100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, -100, 0)
	end
	
	fortnite_woodenstairs:SetModel(GetCurrentModel(self.Mode, self.Material))
	fortnite_woodenstairs.Mode = self.Mode
	fortnite_woodenstairs.Material = self.Material
	--fortnite_woodenstairs:CalculateHealthValues()
	fortnite_woodenstairs:SetNWInt("Fortnite_Mode", self.Mode)
	
	fortnite_woodenstairs:SetAngles(eyeAnglesYaw)
	fortnite_woodenstairs:SetPos( unifiedHitPos )
	
	self:ShiftModelAccordingToRotation(fortnite_woodenstairs)
	
	--check the building colliding with the world with the two main diagonals
	local llb, urb = fortnite_woodenstairs:GetModelBounds()
	llb = fortnite_woodenstairs:LocalToWorld(llb)
	urb = fortnite_woodenstairs:LocalToWorld(urb)

	--change llb and urb to the correct positions
	local t = llb.x
	llb = Vector(urb.x, llb.y, llb.z)
	urb = Vector(t, urb.y , urb.z)
	
	local lrb = Vector(llb.x, urb.y, llb.z)
	local ulb = Vector(urb.x, llb.y, urb.z)
	--adapt positions of llb and urb when turned
	if(fortnite_woodenstairs:GetAngles() == Angle(0, -90 , 0) || fortnite_woodenstairs:GetAngles() == Angle(0, 90, 0)) then
		local t = Vector(llb.x, llb.y, llb.z)
		llb = Vector(urb.x, urb.y, llb.z)
		urb = Vector(t.x, t.y , urb.z)
	end

	local rightUp = (urb - llb):GetNormalized()
	local leftUp = (ulb - lrb):GetNormalized()
	local rightDown = (lrb - ulb):GetNormalized()
	local leftDown = (llb - urb):GetNormalized()
	
	
	local checkTrace = util.TraceLine(	{start = urb + rightUp * 10,  endpos = llb + leftDown * 10, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	local checkTrace2 = util.TraceLine(	{start = ulb + leftUp * 10,  endpos = lrb + rightDown * 10, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	if checkTrace.Hit || checkTrace2.Hit then 
		
		fortnite_woodenstairs.CollideWithGround = true
		fortnite_woodenstairs:Spawn()
		
		self:CheckForValidNeighbourWalls(fortnite_woodenstairs)		
		--print("world")
		
		if self:CheckForOtherWallAtPosition(fortnite_woodenstairs) then 
			fortnite_woodenstairs:Remove()
		else
			self:ReduceMaterials()
			fortnite_woodenstairs:PlaySetSound()
			if(fortntite_buildingSounds:GetBool()) then
				fortnite_woodenstairs:PlayBuildingSounds()
			end
		end
		self:SetNextPrimaryFire(CurTime() + 0.1)
		
		return
	end
	
	if self:CheckForValidNeighbourWalls(fortnite_woodenstairs) then
		--print("neighbour")
		fortnite_woodenstairs.CollideWithGround = false
		
		--print("neighbour")
		fortnite_woodenstairs:Spawn()
		if self:CheckForOtherWallAtPosition(fortnite_woodenstairs) then 
			fortnite_woodenstairs:Remove() 
		else
			self:ReduceMaterials()
			fortnite_woodenstairs:PlaySetSound()
			if(fortntite_buildingSounds:GetBool()) then
				fortnite_woodenstairs:PlayBuildingSounds()
			end
		end
		self:SetNextPrimaryFire(CurTime() + 0.1)
		
		return
	end
	
	fortnite_woodenstairs:Remove()
	
end

function SWEP:SecondaryAttack()
	if not IsFirstTimePredicted() then return end
 	
	if(!oldControls:GetBool()) then
	
		self.Material = (self.Material + 1) % 3
		if SERVER then self:SetNWInt("Fortnite_Material", self.Material) end
		self.Owner:GetViewModel():SetSkin(self.Material + 1)
		self:SetSkin(self.Material + 1)
		
		
		
		if CLIENT then
			chat.PlaySound()
			self.c_Model:SetModel(GetCurrentModel(self.Mode, self.Material))
			self.c_Model.Mode = self.Mode
			
			if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
				self.c_Model:SetMaterial("models/building_wrong", true)
			else 
				self.c_Model:SetMaterial("models/building_correct", true)
			end
		end
	
	else 
		self.Mode = (self.Mode + 1) % 4
		self:SetNewMode()
	end
end

function SWEP:Reload()
	if not IsFirstTimePredicted() then return end
	if self.ReloadingTime > CurTime() then return end
	
	if(!oldControls:GetBool()) then
		self.RotationOffset =  self.RotationOffset	+ 90
		if(self.RotationOffset == 270) then
			self.RotationOffset = -90
		end
		if game.SinglePlayer() then self:SetNWInt("Fortnite_RotationOffest", self.RotationOffset) end
	
	else
		self.Material = (self.Material + 1) % 3
		
		if SERVER then self:SetNWInt("Fortnite_Material", self.Material) end
		self.Owner:GetViewModel():SetSkin(self.Material + 1)
		self:SetSkin(self.Material + 1)
		
		
		
		if CLIENT then
			chat.PlaySound()
			self.c_Model:SetModel(GetCurrentModel(self.Mode, self.Material))
			self.c_Model.Mode = self.Mode
			
			if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
				self.c_Model:SetMaterial("models/building_wrong", true)
			else 
				self.c_Model:SetMaterial("models/building_correct", true)
			end
		end
	
	end
	
	self.ReloadingTime = CurTime() + 0.3
end

function SWEP:Think()
	if(IsValid(self.Owner) && !self.deployed) then
		self:Deploy()
	end
	
	if CLIENT then
		self.Wood =	self:GetNWInt("Fortnite_Wood")
		self.Bricks =	self:GetNWInt("Fortnite_Bricks")
		self.Metal =	self:GetNWInt("Fortnite_Metal")
		self.Material = self:GetNWInt("Fortnite_Material")
		
		if(!IsValid(self.c_Model)) then
			self.c_Model = ents.CreateClientProp()
			self.c_Model:SetPos( LocalPlayer():GetPos() )
			self.c_Model:SetModel( GetCurrentModel(self.Mode, self.Material))
			self.c_Model.Mode = self.Mode
	
			--self.c_Model:SetParent( self.Ow
			self.c_Model:Spawn()
			self.c_Model:SetNoDraw(true)		
		end
		
		if(game.SinglePlayer()) then
			self.Mode = self:GetNWInt("Fortnite_Mode")
			self.RotationOffset = self:GetNWInt("Fortnite_RotationOffest")
			
			if(self.c_Model:GetModel() != GetCurrentModel(self.Mode, self.Material)) then
				self.c_Model:SetModel(GetCurrentModel(self.Mode, self.Material))
			end
			
			if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
				if(self.c_Model:GetMaterial() != "models/building_wrong") then
					self.c_Model:SetMaterial("models/building_wrong", true)
				end
			else 
				if(self.c_Model:GetMaterial() != "models/building_correct") then
					self.c_Model:SetMaterial("models/building_correct", true)
				end
			end
		end
	end
	
end

function SWEP:Deploy()
	self.Owner:GetViewModel():SetSkin(self.Material + 1)
	self:SetSkin(self.Material + 1)
	if CLIENT && IsValid(self.c_Model) then self.c_Model:SetNoDraw(false) end
	
	self.LastOwner = self.Owner
	self.deployed = true
	return true
end

function SWEP:Holster()
	if CLIENT and IsValid(self.c_Model) then self.c_Model:SetNoDraw(true) end -- RMH: guard
	return true
end

function SWEP:OnDrop()
	-- if CLIENT then self.c_Model:SetNoDraw(true) end
	-- self:SetSkin(0)
	
	-- local ent_item = ents.Create("prop_physics")
	
	-- local function Fortnite_PickupItem(ply, entity)
		-- if not IsValid(ply) || not IsValid(entity) || entity != ent_item then return true end
		-- --print("test")
		-- if !ply:CanCarryType(143) then return end
		-- ply:Give("weapon_ttt_fortnite_building")
		-- entity:Remove()
		-- return true
	-- end
	
	-- local function Fortnite_PickupItemRange(ply)
		-- if !ply:CanCarryType(143) then return end
		-- if IsValid(ent_item) && IsValid(ply) && ply:GetPos():Distance(ent_item:GetPos()) < 20 then
			-- ply:Give("weapon_ttt_fortnite_building")
			-- ent_item:Remove()
		-- end
	-- end
	
	-- ent_item:SetModel("models/fortnitea31/weapons/misc/blueprint.mdl")
	-- ent_item:SetPos(self:GetPos() + self.LastOwner:GetAimVector() * 10)
	-- ent_item:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	-- hook.Add("PlayerUse", "Fortnite_PickupItem" .. self.LastOwner:Nick(), Fortnite_PickupItem)
	-- hook.Add("PlayerPostThink", "Fortnite_PickupItemRange" .. self.LastOwner:Nick(), Fortnite_PickupItemRange)
	-- ent_item:Spawn()
	-- local phys = ent_item:GetPhysicsObject()
	-- phys:ApplyForceCenter(self.LastOwner:GetPhysicsObject():GetVelocity() * 200 + self.LastOwner:GetAimVector() * 80000 + Vector(0, 0, 1000))
	-- phys:AddAngleVelocity(self.LastOwner:GetAimVector() * 200)
	-- self:Remove()
	
	self:Remove()
	
	--return true
end

function SWEP:OnRemove()
	hook.Remove("Think", "Fortnite_Building_Hide" .. tostring(self)) -- RMH: this one was never removed
	hook.Remove("HUDPaint", "Fortnite_HUD" .. tostring(self))
	hook.Remove("KeyPress", "Fortnite_HarvestMaterials" .. tostring(self))
	hook.Remove("KeyRelease", "Fortnite_HarvestMaterials_Release" .. tostring(self))
	hook.Remove("PlayerPostThink", "Fortnite_HarvestMaterials_Think" .. tostring(self))
	hook.Remove( "PlayerBindPress", "fortnite_commands" .. tostring(self))
	
	if game.SinglePlayer() then
		hook.Remove("Think", "Fortnite_SinglePlayerUpdateHUD" .. tostring(self))
	end
	
	if CLIENT && IsValid(self.c_Model) then self.c_Model:Remove() end
	return true
end

function SWEP:PreDrawViewModel(vm, wep, ply)
if !IsValid(self.c_Model) then return end

tracedata = self.Owner:GetEyeTrace()
	--if (tracedata.HitPos:Distance(self.Owner:GetPos()) > 200 || tracedata.HitNonWorld) then return end
	
	--get the players yaw angle and discretize it
	local eyeAnglesYaw = Angle(0, self.Owner:EyeAngles().yaw + 180, 0)			
	eyeAnglesYaw:SnapTo("y", 90)
	if(eyeAnglesYaw.y == -180) then eyeAnglesYaw.y = 180 end
	if(self.Mode == FORTNITE_ROOF || self.Mode == FORTNITE_FLOOR) then
		--eyeAnglesYaw = Angle(0, 0, 0)
	end
	
	--Get the Hitpos cunify it to a radius around  the user and then make it fit to a grid
	local unifiedHitPos = -1
	local targetVec = Vector(self.Owner:GetAimVector().x * 250, self.Owner:GetAimVector().y * 250, self.Owner:GetAimVector().z * 70)
	if(self.Mode == FORTNITE_STAIRS) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec )
	elseif(self.Mode == FORTNITE_WALL) then
		unifiedHitPos = self.Owner:GetPos() + (self.Owner:GetAimVector() * 150)
	elseif(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec) + Vector(0, 0, 40)
	end
	
	
	--shift the stairs to the right position beforehand and afterwards
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, -100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, 100, 0)
	end
	
	unifiedHitPos = Vector(math.floor(unifiedHitPos.x / 205 + 0.5) * 205, math.floor(unifiedHitPos.y / 205 + 0.5) * 205, math.floor(unifiedHitPos.z / 155 + 0.5) * 155)
	
	--set the position ids on the entity
	self.c_Model.posID = Vector((unifiedHitPos.x / 205) * 2, (unifiedHitPos.y / 205) * 2, (unifiedHitPos.z / 155) * 2)
	if(eyeAnglesYaw == Angle(0, 180, 0)) then
		self.c_Model.posID = self.c_Model.posID + Vector(-2, 0, 0)
	end
	if(self.Mode == FORTNITE_WALL) then
		local forward = eyeAnglesYaw:Forward()
		self.c_Model.posID = self.c_Model.posID - forward
		--print(self.c_Model.posID)
	end
	if(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		local up = eyeAnglesYaw:Up()
		self.c_Model.posID = self.c_Model.posID - up
	end
	
	
	--shift the stairs back to the right position
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, 100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, -100, 0)
	end

	if CLIENT then self.c_Model:SetNoDraw(false) end
	
	self.c_Model:SetAngles( eyeAnglesYaw )
	self.c_Model:SetPos( unifiedHitPos )
	--print(unifiedHitPos, eyeAnglesYaw)
	
	self:ShiftModelAccordingToRotation(self.c_Model)
	
	self.c_Model:SetMaterial("models/building_correct", true)
	
	if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
		self.c_Model:SetMaterial("models/building_wrong", true)
	end

	
	if self:CheckForOtherWallAtPosition(self.c_Model) then self.c_Model:SetNoDraw(true) end
	
	--check the building colliding with the world with the two main diagonals
	local llb, urb = self.c_Model:GetModelBounds()
	llb = self.c_Model:LocalToWorld(llb)
	urb = self.c_Model:LocalToWorld(urb)

	--change llb and urb to the correct positions
	local t = llb.x
	llb = Vector(urb.x, llb.y, llb.z)
	urb = Vector(t, urb.y , urb.z)
	
	local lrb = Vector(llb.x, urb.y, llb.z)
	local ulb = Vector(urb.x, llb.y, urb.z)
	--adapt positions of llb and urb when turned
	if(self.c_Model:GetAngles() == Angle(0, -90 , 0) || self.c_Model:GetAngles() == Angle(0, 90, 0)) then
		local t = Vector(llb.x, llb.y, llb.z)
		llb = Vector(urb.x, urb.y, llb.z)
		urb = Vector(t.x, t.y , urb.z)
	end
	
	local rightUp = (urb - llb):GetNormalized()
	local leftUp = (ulb - lrb):GetNormalized()
	local rightDown = (lrb - ulb):GetNormalized()
	local leftDown = (llb - urb):GetNormalized()
	
	if(self.LastRotation != eyeAnglesYaw || self.LastPosID != self.c_Model.posID) then
		chat.PlaySound()
		self.LastRotation = eyeAnglesYaw
		self.LastPosID = self.c_Model.posID
	end
	
	
	
	local checkTrace = util.TraceLine(	{start = urb + rightUp * 10,  endpos = llb + leftDown * 10, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	local checkTrace2 = util.TraceLine(	{start = ulb + leftUp * 10,  endpos = lrb + rightDown * 10, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	if checkTrace.Hit || checkTrace2.Hit then 
		--print("world")
		return
	end
	
	
	if self:CheckForValidNeighbourWalls(self.c_Model) then
		--print("neighbour")
		return
	end
	
	self.c_Model:SetMaterial("models/building_wrong", true)
	
	--self.c_Model:SetNoDraw(true)
	
	
end

function SWEP:DrawWorldModel()
self:DrawModel()

if(LocalPlayer() != self.Owner) then return end
if !IsValid(self.c_Model) then return end


tracedata = self.Owner:GetEyeTrace()
	--if (tracedata.HitPos:Distance(self.Owner:GetPos()) > 200 || tracedata.HitNonWorld) then return end
	
	--get the players yaw angle and discretize it
	local eyeAnglesYaw = Angle(0, self.Owner:EyeAngles().yaw + 180, 0)					
	eyeAnglesYaw:SnapTo("y", 90)
	if(eyeAnglesYaw.y == -180) then eyeAnglesYaw.y = 180 end
	if(self.Mode == FORTNITE_ROOF || self.Mode == FORTNITE_FLOOR) then
		--eyeAnglesYaw = Angle(0, 0, 0)
	end
	
	--Get the Hitpos cunify it to a radius around  the user and then make it fit to a grid
	local unifiedHitPos = -1
	local targetVec = Vector(self.Owner:GetAimVector().x * 250, self.Owner:GetAimVector().y * 250, self.Owner:GetAimVector().z * 70)
	if(self.Mode == FORTNITE_STAIRS) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec )
	elseif(self.Mode == FORTNITE_WALL) then
		unifiedHitPos = self.Owner:GetPos() + (self.Owner:GetAimVector() * 150)
	elseif(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		unifiedHitPos = self.Owner:GetPos() + (targetVec) + Vector(0, 0, 40)
	end
	
	
	--shift the stairs to the right position beforehand and afterwards
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, -100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(-100, 100, 0)
	end
	
	unifiedHitPos = Vector(math.floor(unifiedHitPos.x / 205 + 0.5) * 205, math.floor(unifiedHitPos.y / 205 + 0.5) * 205, math.floor(unifiedHitPos.z / 155 + 0.5) * 155)
	
	--set the position ids on the entity
	self.c_Model.posID = Vector((unifiedHitPos.x / 205) * 2, (unifiedHitPos.y / 205) * 2, (unifiedHitPos.z / 155) * 2)
	if(eyeAnglesYaw == Angle(0, 180, 0)) then
		self.c_Model.posID = self.c_Model.posID + Vector(-2, 0, 0)
	end
	if(self.Mode == FORTNITE_WALL) then
		local forward = eyeAnglesYaw:Forward()
		self.c_Model.posID = self.c_Model.posID - forward
		--print(self.c_Model.posID)
	end
	if(self.Mode == FORTNITE_FLOOR || self.Mode == FORTNITE_ROOF) then
		local up = eyeAnglesYaw:Up()
		self.c_Model.posID = self.c_Model.posID - up
	end
	
	
	--shift the stairs back to the right position
	if(eyeAnglesYaw == Angle(0, -90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, 100, 0)
	end
	if(eyeAnglesYaw == Angle(0, 90, 0)) then
		unifiedHitPos = unifiedHitPos + Vector(100, -100, 0)
	end

	if CLIENT then self.c_Model:SetNoDraw(false) end
	
	self.c_Model:SetAngles( eyeAnglesYaw )
	self.c_Model:SetPos( unifiedHitPos )
	--print(unifiedHitPos, eyeAnglesYaw)
	
	self:ShiftModelAccordingToRotation(self.c_Model)
	
	self.c_Model:SetMaterial("models/building_correct", true)
	
	if(self.Material == FORTNITE_WOOD && self.Wood < 10 || self.Material == FORTNITE_STONE && self.Bricks < 10 || self.Material == FORTNITE_METAL && self.Metal < 10) then
		self.c_Model:SetMaterial("models/building_wrong", true)
	end

	
	if self:CheckForOtherWallAtPosition(self.c_Model) then self.c_Model:SetNoDraw(true) end
	
	--check the building colliding with the world with the two main diagonals
	local llb, urb = self.c_Model:GetModelBounds()
	llb = self.c_Model:LocalToWorld(llb)
	urb = self.c_Model:LocalToWorld(urb)

	--change llb and urb to the correct positions
	local t = llb.x
	llb = Vector(urb.x, llb.y, llb.z)
	urb = Vector(t, urb.y , urb.z)
	
	local lrb = Vector(llb.x, urb.y, llb.z)
	local ulb = Vector(urb.x, llb.y, urb.z)
	--adapt positions of llb and urb when turned
	if(self.c_Model:GetAngles() == Angle(0, -90 , 0) || self.c_Model:GetAngles() == Angle(0, 90, 0)) then
		local t = Vector(llb.x, llb.y, llb.z)
		llb = Vector(urb.x, urb.y, llb.z)
		urb = Vector(t.x, t.y , urb.z)
	end
	
	local rightUp = (urb - llb):GetNormalized()
	local leftUp = (ulb - lrb):GetNormalized()
	local rightDown = (lrb - ulb):GetNormalized()
	local leftDown = (llb - urb):GetNormalized()
	
	if(self.LastRotation != eyeAnglesYaw || self.LastPosID != self.c_Model.posID) then
		chat.PlaySound()
		self.LastRotation = eyeAnglesYaw
		self.LastPosID = self.c_Model.posID
	end
	
	
	
	local checkTrace = util.TraceLine(	{start = urb + rightUp * 35,  endpos = llb + leftDown * 35, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	local checkTrace2 = util.TraceLine(	{start = ulb + leftUp * 35,  endpos = lrb + rightDown * 35, filter = function( ent ) if ( ent:IsWorld()) then return true end end })
	if checkTrace.Hit || checkTrace2.Hit then 
		--print("world")
		return
	end
	
	
	if self:CheckForValidNeighbourWalls(self.c_Model) then
		--print("neighbour")
		return
	end
	
	self.c_Model:SetMaterial("models/building_wrong", true)
	
	--self.c_Model:SetNoDraw(true)
	
	
end