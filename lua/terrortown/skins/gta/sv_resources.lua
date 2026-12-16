-- Town of Terror - GTA Skin Resource Download (SERVER)

if not SERVER then return end

local files, _ = file.Find("materials/vgui/tot/skins/gta/weapons/*.png", "GAME")
for _, f in ipairs(files) do
	resource.AddFile("materials/vgui/tot/skins/gta/weapons/" .. f)
end
