net.Receive("nastysideeffecteventactive", function()

-- Blindness
	hook.Add("HUDPaint", "SideffectBlindPlayer", function()
		local client = LocalPlayer()
		if IsValid(client) and client:Alive() and client:GetNWBool("blindedbyhealing") then
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(0, 0, ScrW(), ScrH())
		end
	end)


end)
	
net.Receive("nastysideeffecteventinactive", function()	
-- Remove blindness at end of round
	for _, v in pairs(player.GetAll()) do 
        v:SetNWBool("blindedbyhealing", false)
    end
	hook.Remove("HUDPaint", "SideffectBlindPlayer")
end)


