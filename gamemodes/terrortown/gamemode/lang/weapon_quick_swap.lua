-------------------------------------------------------------------------------
//  Translation file
//
//  ValsdalV
-------------------------------------------------------------------------------

// Fetch language tables, initialize them if this file is loaded first
local ENG = LANG.CreateLanguage( "English", "en" )
local ITA = LANG.CreateLanguage( "Italiano", "it" )

-------------------------------------------------------------------------------
//  Chat messages style
-------------------------------------------------------------------------------
LANG.SetStyle( "wqs_nodrop", "chat_warn" )
LANG.SetStyle( "wqs_nopickup", "chat_warn" )

-------------------------------------------------------------------------------
//  Translation strings
-------------------------------------------------------------------------------

// Can't drop the equipped weapon
ENG.wqs_nodrop = "The weapon you are carrying can't be dropped!"
ITA.wqs_nodrop = "L'arma che stai trasportando non può essere gettata!"

// Generic failure message
ENG.wqs_nopickup = "You can't pick up this weapon!"
ITA.wqs_nopickup = "Non puoi raccogliere quest'arma!"