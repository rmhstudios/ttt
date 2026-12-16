---- Dummy ent that just spawns a random TTT weapon and kills itself
--Edited for Item Spawn Ratio Mod

-- RMH: fixes to the Spawn Ratio version (ratios unchanged: 44% heavy, 28% grenade, 28% pistol):
--  * the pistol/heavy/nade pools were appended to on EVERY entity Initialize, growing without bound over a map
--    (thousands of duplicate entries); they are now built once
--  * `tbl` was a leaked global
--  * an empty category (e.g. no autospawnable grenades) did ents.Create(nil) -> error; falls back to any
--    non-empty category, then to the whole spawnable list
--  * ammo boxes no longer shift the weapon's own position vector
-- Interplay: on maps claimed by a Town of Terror map-config group, sv_tot_random_weapons.lua spawns
-- tot_random_weapon (the group's curated pool) instead of this entity, so these ratios only apply to
-- unclaimed maps.

ENT.Type = "point"
ENT.Base = "base_point"

ENT.AutoAmmo = 0

local pistol, heavy, nade, all

function ENT:KeyValue(key, value)
   if key == "auto_ammo" then
      self.AutoAmmo = tonumber(value) or 0
   end
end

local function BuildPools()
   pistol, heavy, nade, all = {}, {}, {}, {}

   -- sort all weapons into their respective type tables
   for _, w in ipairs(ents.TTT.GetSpawnableSWEPs()) do
      local wepclassname = WEPS.GetClass(w)
      local stored = wepclassname and weapons.GetStored(wepclassname)
      local kind = stored and stored.Kind or w.Kind

      if wepclassname then
         table.insert(all, wepclassname)

         if kind == WEAPON_PISTOL then
            table.insert(pistol, wepclassname)
         elseif kind == WEAPON_HEAVY then
            table.insert(heavy, wepclassname)
         elseif kind == WEAPON_NADE then
            table.insert(nade, wepclassname)
         end
      end
   end
end

function ENT:Initialize()
   if not pistol or #all == 0 then
      BuildPools()
   end

   local r = math.random()

   -- choose which weapon type table to spawn from
   local tbl = pistol

   if r < 0.72 then
      tbl = nade
   end

   if r < 0.44 then
      tbl = heavy
   end

   if #tbl == 0 then
      tbl = (#heavy > 0 and heavy) or (#pistol > 0 and pistol) or (#nade > 0 and nade) or all
   end

   -- choose a random weapons from this table
   local classname = tbl[math.random(#tbl)]

   --the rest is the same
   if classname then
      local ent = ents.Create(classname)
      if IsValid(ent) then
         local pos = self:GetPos()
         ent:SetPos(pos)
         ent:SetAngles(self:GetAngles())
         ent:Spawn()
         ent:PhysWake()

         if ent.AmmoEnt and self.AutoAmmo > 0 then
            local apos = Vector(pos)
            for i=1, self.AutoAmmo do
               local ammo = ents.Create(ent.AmmoEnt)
               if IsValid(ammo) then
                  apos.z = apos.z + 3 -- shift every box up a bit
                  ammo:SetPos(apos)
                  ammo:SetAngles(VectorRand():Angle())
                  ammo:Spawn()
                  ammo:PhysWake()
               end
            end
         end
      end
   end

   self:Remove()
end
