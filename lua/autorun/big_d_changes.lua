if engine.ActiveGamemode() ~= "terrortown" then return end

hook.Add( "Initialize", "ttt_detective_dna_tweaks", function()

local function GetTester(ply) -- basically a 1:1 copy of GetTester from weapon_ttt_wtester.lua
   if IsValid(ply) then
      local tester = ply:GetWeapon("weapon_ttt_wtester") -- except here we look for the tester in any inventory slot, instead of checking only the active slot
      if IsValid(tester) and tester:GetClass() == "weapon_ttt_wtester" then
         return tester
      end
   end
   return nil
end

if SERVER then

   local function ScanPrint(ply, cmd, args) -- modified version of ScanPrint from weapon_ttt_wtester.lua
      if #args > 1 then return end -- return end on > 1 args, instead of != 1 args, allowing for 0 args

      local tester = GetTester(ply)

      if IsValid(tester) then
         local i
         if #args == 0 then -- if no specific sample index is specified, use a default
            -- if there is a valid last scanned sample, use that, otherwise use the last added sample
            local last = tester:GetLastScanned()
            i = last != -1 and last or #tester.ItemSamples
         elseif #args == 1 then -- vanilla behavior if there was a sample index specified
            i = tonumber(args[1])
         end


         if i then
            tester:PerformScan(i)
         end
      end
   end
   concommand.Remove("ttt_wtester_scan") -- remove original concommand and put in the better one
   concommand.Add("ttt_wtester_scan", ScanPrint)



end

if CLIENT then
   local T = LANG.GetTranslation

   local function GetTesterPanel() -- function to get a reference to the tester gui (if exists)
      for _, v in ipairs( vgui.GetWorldPanel():GetChildren() ) do -- check all of the top-level gui elements
         if (not v.GetTitle) then continue end -- ensure that the gui currently being checked has a GetTitle() function
         if (v:GetTitle() == T("dna_menu_title")) then return v end -- if the title matches the dna tester's title, return it
      end
   end
   hook.Add( "PlayerBindPress", "ttt_detective_dna_tweaks_binds", function( ply, bind, pressed )
      -- RMH: only when actually carrying a scanner (every +walk press of every player was a server command)
      if ( bind == "+walk" ) and pressed and IsValid(GetTester(ply)) then -- bind walk to dna scan
         RunConsoleCommand("ttt_wtester_scan")
      end
   end )


   -- this part is weird since there's no real good way to get in on the action when opening the scan controls, so have to do a roundabout way
   -- ttt_showprints is the server->client communication channel for the scan controls, used to synchronise the available samples and crucially- whether or not to open the menu
   -- now draught, you may be wondering, why would the client, upon right clicking, tell the server to tell the client to open the menu, instead of *just opening the menu*?
   -- idk
   local old_ttt_showprints = net.Receivers['ttt_showprints'] -- store a reference to the original network function
   -- RMH: only wrap when the scanner's receiver exists (a replaced/removed DNA scanner left this nil -> error per message)
   if old_ttt_showprints then
   net.Receivers['ttt_showprints'] = function(self) -- set the network function to our new function
      old_ttt_showprints(self) -- call the original function
      -- at this point since the original function has been called, the controls panel should be open (or not, if sendprints was called for a different reason)
      -- i considered intercepting the bits of the data to determine whether the "should open controls" bit was set
      -- but thats annoying, so just use the earlier GetTesterPanel() function to find it if it exists
      local panel = GetTesterPanel()
      if not IsValid(panel) then return end

      hook.Add( "VGUIMousePressed", "ttt_dtweaks_vgui", function( pnl, keyCode)

         if (not IsValid(panel)) then hook.Remove("VGUIMousePressed", "ttt_dtweaks_vgui"); return end
         if (keyCode != 108) then return end -- 108: right mouse click
         panel:Close()
         hook.Remove("VGUIMousePressed", "ttt_dtweaks_vgui")
      end )
   end
   end -- RMH: if old_ttt_showprints

   local maxcharge = nil
   -- RMH: was a global, and allocated a new table every frame for every player without a scanner
   local function resetMax()
      if maxcharge and maxcharge.max == 0 and maxcharge.increased then return end
      maxcharge = {max = 0, increased = true}
   end
   resetMax()
   local surface = surface
   hook.Add("HUDPaint", "ttt_dtweaks_hud", function(arguments)
      local tester = GetTester(LocalPlayer())
      if not IsValid(tester) then resetMax(); return end
      local charge = tester:GetCharge()
      local ratio = charge / maxcharge.max
      if (charge > maxcharge.max) then
         maxcharge.max = charge
         maxcharge.increased = true 
      else
         maxcharge.increased = false
      end

      surface.SetFont("TabLarge")

      if (ratio != 1) then
         surface.SetTextColor(255, 0, 0, 230)
      else
         surface.SetTextColor(0, 255, 0, 230) -- RMH: `alpha` was an undefined global
      end

      local text
      if (maxcharge.increased) then
         text = "DNA Scanner Charge: ??.??%"
      else
         text = Format("DNA Scanner Charge: %0.2f%%", ratio * 100)
      end
      local w, h = surface.GetTextSize(text)

      surface.SetTextPos(36, ScrH() - 152 - h)
      surface.DrawText(text)
   end)
end

end )