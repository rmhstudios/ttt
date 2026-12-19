
AddCSLuaFile()
SWEP.CSMuzzleX = true

--CONVARS
-- RMH: FCVAR_NOTFIY typo (nil) fixed to FCVAR_NOTIFY

CreateConVar("ttt_clutterbomb_maxjunk", "8", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Changes how many junk props will spawn if the event gets triggered.")

CreateConVar("ttt_clutterbomb_maxbarrels", "4", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Changes how many barrels and cones will spawn if the event gets triggered.")

CreateConVar("ttt_clutterbomb_rareevents", "0", {FCVAR_NOTIFY, FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enable to turn on unlikely Clutterbomb spawns such as special shop items and silly props.")

CreateConVar("ttt_clutterbomb_rareevents_numofitemstospawn", "1", {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Controls how many weapons should spawn when the secret condition is rolled.")




if CLIENT then
   SWEP.PrintName = "Clutterbomb"
   SWEP.Slot = 3
   SWEP.Icon = "vgui/ttt/clutterbomb_icon"
   SWEP.IconLetter = "O"
end

SWEP.Base = "weapon_tttbasegrenade"
SWEP.HoldType = "grenade"


SWEP.UseHands = true
SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 72 -- = 72
SWEP.ViewModel = Model( "models/weapons/c_grenade.mdl" )
SWEP.WorldModel = Model( "models/weapons/w_grenade.mdl" )

--new
SWEP.BodyMaterial	 	= 'clutterbomb/clutterbomb_body'
SWEP.PinMaterial	 	= 'clutterbomb/clutterbomb_handle'
SWEP.RimMaterial		= 'clutterbomb/clutterbomb_rim'
SWEP.SealMaterial		= 'clutterbomb/clutterbomb_seal'
SWEP.WorldMaterial 		= 'clutterbomb/models/items/w_grenadesheet'
SWEP.TopMaterial 		= 'clutterbomb/clutterbomb_top'
-- /new

SWEP.Kind = WEAPON_NADE
SWEP.AutoSpawnable = true
SWEP.AllowDrop = true
SWEP.NoSights = true
SWEP.detonate_timer     = 1.25



function SWEP:GetGrenadeName()
   return "ttt_clutterbomb_proj"
end


if CLIENT then
   SWEP.EquipMenuData = {
      type = "Grenade",
	  desc = "Generates an instant obstruction upon detonation.\n\nIt also has a small chance of spawning explosive barrels... or maybe something else!"
   }
   
    function SWEP:Initialize()
		--Removed since it was causing a bit of confusion on what it does
		--corv: I'm a bit averse to removing it all together because people just don't bother to learn what custom items do unless you shove the info in your face. I've rephrased the info though
		self:AddHUDHelp("Throw the Clutterbomb to generate an instant obstruction of junk props...", "...or potentially something else!", false)

      return self.BaseClass.Initialize(self)
   end
end

function SWEP:PreDrawViewModel(vm, ply, wep)
	vm:SetSubMaterial(0, self.TopMaterial)
	vm:SetSubMaterial(1, self.PinMaterial)
	vm:SetSubMaterial(2, self.RimMaterial)
    vm:SetSubMaterial(3, self.BodyMaterial)
	vm:SetSubMaterial(4, self.SealMaterial)
end

function SWEP:ViewModelDrawn(vm)
    if vm:IsValid() then
        vm:SetSubMaterial()
    end
end

function SWEP:DrawWorldModel(flags)
    -- RMH (performance): the override only needs setting once, not on every draw of every floor grenade
    if self.RMH_WorldMatSet ~= self.WorldMaterial then
        self:SetSubMaterial(0, self.WorldMaterial)
        self.RMH_WorldMatSet = self.WorldMaterial
    end
    self:DrawModel(flags)
end

function SWEP:PullPin()
	self.BaseClass.PullPin(self)
	self:SendWeaponAnim(ACT_VM_PULLBACK_HIGH)
end

if CLIENT then
	function SWEP:AddToSettingsMenu(parent)
		local form = vgui.CreateTTT2Form(parent, "header_equipment_additional")

		form:MakeHelp({
			label = "clutterbomb_help_menu"
		})
		
		form:MakeSlider({
			label = "label_clutter_junk_max",
			serverConvar = "ttt_clutterbomb_maxjunk",
			min = 1,
			max = 10,
			decimal = 0
		})
		form:MakeHelp({
			label = "help_clutter_junk_max"
		})
		
		
		form:MakeSlider({
			label = "label_clutter_explo_max",
			serverConvar = "ttt_clutterbomb_maxbarrels",
			min = 1,
			max = 10,
			decimal = 0
		})
		form:MakeHelp({
			label = "help_clutter_explo_max"
		})
		

		form:MakeSlider({
			label = "label_clutter_rare_events",
			serverConvar = "ttt_clutterbomb_rareevents",
			min = 0,
			max = 1,
			decimal = 0
		})
		form:MakeHelp({
			label = "help_clutter_rare_events"
		})
		
		form:MakeSlider({
			label = "label_clutter_rare_events_wepcount",
			serverConvar = "ttt_clutterbomb_rareevents_numofitemstospawn",
			min = 1,
			max = 10,
			decimal = 0
		})
		form:MakeHelp({
			label = "help_clutter_rare_events_wepcount"
		})
		
	end
end

