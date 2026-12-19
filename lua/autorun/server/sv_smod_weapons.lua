//----------------------------------
//----Some 'restrict' script--------
//-----------Made by Schnul44----
//------------Updated BY GHXX
//----------------------------------
//---Part of the SMOD Weapons Pack--
//----------------------------------

smod = smod or {};

smod.Info =
{
	Name = "Banana Bomb",
	Author = "GHXX, Schnul44",
	Version = 1.0,
	Description = "Adds a Banana Bomb"
}

smod.Weapons =
{
	
	"weapon_banana",
	
}

smod.Resources = string.Explode("\n",file.Read("smod_resource_manifest.txt") or "") or {};

for _,File in pairs(smod.Resources) do

	string.Replace(File,"\\","/");

	if file.Exists("../",File) then

		resource.AddFile(File);

	end

end

CreateConVar("smod_adminonly","0",{FCVAR_NOTIFY , FCVAR_ARCHIVE}); --CreateConVar("smod_adminonly","0",FCVAR_NOTIFY | FCVAR_ARCHIVE);

-- RMH (performance): both hooks below did nothing useful at a high cost.
--  * smod.RestrictPickup ran on every PlayerCanPickupWeapon call (every tick for every weapon a player
--    touches), with a GetConVarNumber and a table.HasValue, and its only action was commented out. It is kept as
--    a function (other code may call it) but no longer hooked.
--  * smod.Think polled the convar every tick to chat an empty string to everyone when it changed; a change
--    callback does the same.
function smod.RestrictPickup(Player,Weapon)
end

function smod.Think()
end

cvars.AddChangeCallback("smod_adminonly", function(_, old, new)
	if tonumber(old) == tonumber(new) then return end
	for _,Player in player.Iterator() do
		Player:ChatPrint("");
	end
end, "smod.AdminOnlyNotify")