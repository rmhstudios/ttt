if engine.ActiveGamemode() ~= "terrortown" then return end

hook.Add("PreRegisterSWEP", "DNATester_PreRegisterSWEP", function(weap, class)
    if class == "weapon_ttt_wtester" then
	
	    weap.ViewModel = "models/weapons/c_lupa.mdl"
        weap.WorldModel = "models/weapons/w_lupa.mdl"
        if CLIENT then
            weap.ViewModelFOV = 60
            weap.ViewModelFlip = false
            weap.UseHands = true
			weap.HoldType = "slam"

            function weap:DrawWorldModel()
                self.BaseClass.DrawWorldModel(self)
            end
			
			-- local oldPrimaryAttack = weap.PrimaryAttack
			-- function weap:PrimaryAttack()
				-- self:SendWeaponAnim(ACT_VM_HITCENTER)
				-- oldPrimaryAttack(self)
			-- end
        end
    end		
end)