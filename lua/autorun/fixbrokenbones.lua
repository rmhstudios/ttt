AddCSLuaFile()

hook.Add( "TTTPrepareRound", "fixbrokenbones", function()

	if CLIENT and IsValid(LocalPlayer()) then
		local vm = LocalPlayer():GetViewModel()
		if IsValid(vm) then
		if (!vm:GetBoneCount()) then return end
		for i=0, vm:GetBoneCount() do
			vm:ManipulateBoneScale( i, Vector(1, 1, 1) )
			vm:ManipulateBoneAngles( i, Angle(0, 0, 0) )
			vm:ManipulateBonePosition( i, Vector(0, 0, 0) )
		end
		end
	end
end)