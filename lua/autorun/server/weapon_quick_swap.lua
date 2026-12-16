-------------------------------------------------------------------------------
//  Addon initialization
//
//  ValsdalV
-------------------------------------------------------------------------------
if engine.ActiveGamemode() != "terrortown" // active in TTT only
then
   return
end

-------------------------------------------------------------------------------
hook.Add( "InitPostEntity", "WQS.QuickSwapInit", function()
-------------------------------------------------------------------------------

local SWEP_BASE = weapons.GetStored( "weapon_base" )

if !istable( SWEP_BASE )
then
   ErrorNoHalt( "Could not find the weapon table of 'weapon_base'.\n" )
   return
end

SWEP_BASE.CanUseKey = true // allow Entity:UseOverride() calls on weapon entities

-------------------------------------------------------------------------------

// Localize global variables
local ipairs = ipairs
local IsValid = IsValid
local CurTime = CurTime
local math_Max = math.max
local LANG_Msg = LANG.Msg
local ACT_GMOD_GESTURE_ITEM_PLACE = ACT_GMOD_GESTURE_ITEM_PLACE

-------------------------------------------------------------------------------
//  Quick-Swap feature implementation
-------------------------------------------------------------------------------
function SWEP_BASE:UseOverride( player )

   // Add a couple seconds of cooldown to limit spam-clicking
   local curTime = CurTime()

   if curTime < ( player.NextWeaponSwapTime || 0 )
   then
      return
   end

   player.NextWeaponSwapTime = 2 + curTime

   // Look for an equipped weapon that shares its slot with this one
   local weaponClass = self:GetClass()
   local dropWeapon = player:GetWeapon( weaponClass ) // quickly fetch a weapon of the same class, if equipped

   if !IsValid( dropWeapon )
   then
      for _, weapon in ipairs( player:GetWeapons() )
      do
         if IsValid( weapon ) && self.Kind == weapon.Kind
         then
            dropWeapon = weapon // found it
            break
         end
      end
   end

   // Somehow trying to swap with itself
   if dropWeapon == self
   then
      return
   end

   // Free slot, pick this up
   if !IsValid( dropWeapon )
   then
      if !player:PickupWeapon( self )
      then
         LANG_Msg( player, "wqs_nopickup" )
      end

      return
   end

   // Is the old weapon droppable?
   if !dropWeapon.AllowDrop
   then
      LANG_Msg( player, "wqs_nodrop" )
      return
   end

   // To save CPU cycles, no empty-space check is performed here to see if there is enough room for the dropped weapon,
   // as it will most likely pass, considering the conditions that lead to this function being called

   // Switch weapons
   player:AnimPerformGesture( ACT_GMOD_GESTURE_ITEM_PLACE )

   local autoSwitch = player:GetActiveWeapon() == dropWeapon // auto-deploy this weapon if it is going to swap with the active one

   // Prepare for the drop, same steps as WEPS.DropNotifiedWeapon()
   if dropWeapon.PreDrop
   then
      dropWeapon:PreDrop( false )
   end

   if autoSwitch
   then
      player:SelectWeapon( "weapon_ttt_unarmed" ) // force-holster the active weapon before dropping it
   end

   // Drop the old weapon, if it was not removed by SWEP:PreDrop()
   if IsValid( dropWeapon )
   then
      // Give back the ammo, while minimizing the amount that is removed from the game
      if dropWeapon.StoredAmmo > 0 && dropWeapon.Primary.Ammo != "none" && dropWeapon.Primary.Ammo == self.Primary.Ammo
      then
         self.StoredAmmo = self.StoredAmmo + dropWeapon.StoredAmmo
         dropWeapon.StoredAmmo = math_Max( self.StoredAmmo - self.Primary.ClipMax, 0 ) // store surplus ammo here, instead of losing it
      end

      dropWeapon.IsDropped = true

      player:DropWeapon( dropWeapon )
      dropWeapon:PhysWake()
      dropWeapon:SetPos( player:EyePos() ) // just to be extra safe against out-of-bounds drops, as the empty-space check is skipped
   end

   // Pick this weapon up
   if player:PickupWeapon( self )
   then
      if autoSwitch
      then
         player:SelectWeapon( weaponClass )
      end

   else
      // Could not pick this up
      LANG_Msg( player, "wqs_nopickup" )
   end
end

-------------------------------------------------------------------------------
end) // InitPostEntity hook