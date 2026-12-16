//adds HUDPaint hook
hook.Add("HUDPaint","bluefireworkammo",function()
	//tests if active weapon and player is valid
	if LocalPlayer():GetActiveWeapon():IsValid() and LocalPlayer():IsValid() then
		//test active weapon for class "weapon_blue_firework"
		if LocalPlayer():GetActiveWeapon():GetClass() == "weapon_blue_firework" then
			//when clip is over one then it paints a icon
			if LocalPlayer():GetActiveWeapon():Clip1() > 1 then
				surface.SetDrawColor(255,255,255)
				surface.SetMaterial( Material(  "bluefirework/ammo.png" ) )
				surface.DrawTexturedRect(ScrW()*0.88,ScrH()*0.84,ScrW()/19.2,ScrH()/6.75)
			end
			// when clip is over zero then it paints a icon
			if LocalPlayer():GetActiveWeapon():Clip1() > 0 then
				surface.SetDrawColor(255,255,255)
				surface.SetMaterial( Material(  "bluefirework/ammo.png" ) )
				surface.DrawTexturedRect(ScrW()*0.93,ScrH()*0.84,ScrW()/19.2,ScrH()/6.75)
			end
		end
	end
end)