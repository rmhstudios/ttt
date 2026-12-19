if SERVER then
   local resources = {
      "materials/vgui/ttt/zapgren_icon.vmt",
      "materials/vgui/ttt/zapgren_icon.vtf",
      "materials/zapgrenade/zap_grenade_body.vmt",
      "materials/zapgrenade/zap_grenade_handle.vmt",
      "materials/zapgrenade/zap_grenade_rim.vmt",
      "materials/zapgrenade/zap_grenade_seal.vmt",
      "materials/zapgrenade/zap_grenade_top.vmt",
      "materials/zapgrenade/models/items/w_grenadesheet.vmt",
      "materials/zapgrenade/models/items/w_grenadesheet.vtf",
      "materials/zapgrenade/models/items/w_grenadesheet_proj.vmt",
      "materials/zapgrenade/models/weapons/v_grenade/blackseal.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/blackseal_normal.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/grenade body.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/grenadebottom.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/grenadetop.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/handle.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/handle_normal.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/rim.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/rim_normal.vtf",
      "materials/zapgrenade/models/weapons/v_grenade/top_normal.vtf"
   }

   for _, resourcePath in ipairs(resources) do
      resource.AddFile(resourcePath)
   end
end

AddCSLuaFile()
SWEP.CSMuzzleX = true

if CLIENT then
   SWEP.PrintName = "Zap Grenade"
   SWEP.Slot = 3
   SWEP.Icon = "vgui/ttt/zapgren_icon"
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
SWEP.BodyMaterial	 	= 'zapgrenade/zap_grenade_body'
SWEP.PinMaterial	 	= 'zapgrenade/zap_grenade_handle'
SWEP.RimMaterial		= 'zapgrenade/zap_grenade_rim'
SWEP.SealMaterial		= 'zapgrenade/zap_grenade_seal'
SWEP.WorldMaterial 		= 'zapgrenade/models/items/w_grenadesheet'
SWEP.TopMaterial 		= 'zapgrenade/zap_grenade_top'
-- /new

SWEP.Kind = WEAPON_NADE
SWEP.AutoSpawnable = true
SWEP.AllowDrop = true
SWEP.NoSights = true
SWEP.detonate_timer     = 5

function SWEP:GetGrenadeName()
   return "ttt_zapgren_proj"
end


if CLIENT then
   local ZAP_CONFIG_CONVARS = {
      "ttt_zapgren_shock_damage",
      "ttt_zapgren_destroy_traps",
      "ttt_zapgren_destroy_c4",
      "ttt_zapgren_destroy_explosive_props",
      "ttt_zapgren_destroy_npcs",
      "ttt_zapgren_destroy_supercop"
   }

   local ZAP_CONFIG_DEFAULTS = {
      ttt_zapgren_shock_damage = true,
      ttt_zapgren_destroy_traps = true,
      ttt_zapgren_destroy_c4 = false,
      ttt_zapgren_destroy_explosive_props = true,
      ttt_zapgren_destroy_npcs = true,
      ttt_zapgren_destroy_supercop = false
   }

   local function GetZapConfigBool(name)
      local cv = GetConVar(name)
      if cv then
         return cv:GetBool()
      end

      return ZAP_CONFIG_DEFAULTS[name] == true
   end

   local function JoinTargetList(items)
      if #items == 0 then
         return nil
      elseif #items == 1 then
         return items[1]
      elseif #items == 2 then
         return items[1] .. " and " .. items[2]
      end

      return table.concat(items, ", ", 1, #items - 1) .. " and " .. items[#items]
   end

   local function BuildZapGrenadeText()
      local doesShockDamage = GetZapConfigBool("ttt_zapgren_shock_damage")
      local primary

      if doesShockDamage then
         primary = "Throw at players to shock them for 5 damage and make them drop their weapon. It detonates on impact."
      else
         primary = "Throw at players to shock them and make them drop their weapon. It detonates on impact."
      end

      local targets = {}

      local destroysNPCs = GetZapConfigBool("ttt_zapgren_destroy_npcs")
      local destroysSupercop = GetZapConfigBool("ttt_zapgren_destroy_supercop")

      if destroysNPCs and destroysSupercop then
         targets[#targets + 1] = "NPCs (including Supercop)"
      elseif destroysNPCs then
         targets[#targets + 1] = "NPCs"
      end

      if GetZapConfigBool("ttt_zapgren_destroy_explosive_props") then
         targets[#targets + 1] = "explosive props"
      end

      if GetZapConfigBool("ttt_zapgren_destroy_traps") then
         targets[#targets + 1] = "traps"
      end

      if GetZapConfigBool("ttt_zapgren_destroy_c4") then
         targets[#targets + 1] = "C4"
      end

      local targetText = JoinTargetList(targets)
      local secondary = targetText and ("Can safely disintegrate " .. targetText .. ".") or nil

      local desc
      if doesShockDamage then
         desc = "An electrical impact grenade that shocks and disarms players, dealing 5 points of shock damage."
      else
         desc = "An electrical impact grenade that shocks and disarms players."
      end

      if targetText then
         desc = desc .. "\n\nIt can safely disintegrate " .. targetText .. "."
      end

      desc = desc .. "\n\nCareful! It can still detonate in your hand if you cook it too long!"

      return primary, secondary, desc
   end

   local primaryHelp, secondaryHelp, equipDescription = BuildZapGrenadeText()

   SWEP.EquipMenuData = {
      type = "Grenade",
      desc = equipDescription
   }

   function SWEP:RefreshZapGrenadeHelp()
      local primary, secondary = BuildZapGrenadeText()
      self:AddHUDHelp(primary, secondary, false)
   end

   function SWEP:Initialize()
      self:RefreshZapGrenadeHelp()
      return self.BaseClass.Initialize(self)
   end

   local zapSWEP = SWEP

   local function RefreshAllZapGrenadeText()
      local _, _, desc = BuildZapGrenadeText()

      if zapSWEP.EquipMenuData then
         zapSWEP.EquipMenuData.desc = desc
      end

      if weapons.GetStored then
         local stored = weapons.GetStored("weapon_ttt_zapgren")
         if stored and stored.EquipMenuData then
            stored.EquipMenuData.desc = desc
         end
      end

      for _, wep in ipairs(ents.FindByClass("weapon_ttt_zapgren")) do
         if IsValid(wep) then
            if wep.EquipMenuData then
               wep.EquipMenuData.desc = desc
            end

            if wep.RefreshZapGrenadeHelp then
               wep:RefreshZapGrenadeHelp()
            end
         end
      end
   end

   for _, convarName in ipairs(ZAP_CONFIG_CONVARS) do
      cvars.AddChangeCallback(convarName, function()
         timer.Simple(0, RefreshAllZapGrenadeText)
      end, "ZapGrenadeDynamicText_" .. convarName)
   end

   timer.Simple(0, RefreshAllZapGrenadeText)
end

hook.Add( "PreRender", "ZapGren_DynamicLight", function()
		-- RMH (performance): tracked list instead of a full entity scan every frame
		for k, v in pairs( RMH_EntsByClass and RMH_EntsByClass( "weapon_ttt_zapgren" ) or ents.FindByClass( "weapon_ttt_zapgren" ) ) do
				
				if((!IsValid(v.Owner) or v.Owner:GetActiveWeapon() == v) and IsValid(v)) then
					local dlight = DynamicLight( v:EntIndex() )
					if ( dlight ) then
						dlight.pos = v:GetPos()
						dlight.r = 173
						dlight.g = 255
						dlight.b = 236
						dlight.brightness = 2
						dlight.Decay = 256
						dlight.Size = 64
						dlight.DieTime = CurTime() + 0.1
						dlight.Style = 6
					end
				end
		end
	end )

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
