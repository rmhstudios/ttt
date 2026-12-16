local EVENT = {}
EVENT.Title = "It's called a bulletproof FACE!"
EVENT.Description = "The Detective is immune to bullets"
EVENT.id = "bulletproofface"

EVENT.Categories = {"biased_innocent", "biased", "largeimpact"}



function EVENT:Begin()

    self:AddHook("EntityTakeDamage", function(target, dmginfo)
		if IsPlayer(target) and dmginfo:IsBulletDamage() then
			if Randomat:IsDetectiveLike(target) then
				dmginfo:SetDamage(0)
			end
        end
    end)
	
end


function EVENT:Condition()
	if Randomat:IsEventActive("nobody") then
		return false
	end

    local has_detective = false
    for _, v in ipairs(self:GetAlivePlayers()) do
        -- If there is a detraitor or a promoted impersonator already, don't run this because it makes their jobs too easy
        if Randomat:IsEvilDetectiveLike(v) then
            return false
        elseif Randomat:IsGoodDetectiveLike(v) then
            has_detective = true
        end
    end

    return has_detective
end




Randomat:register(EVENT)