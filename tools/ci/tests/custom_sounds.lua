-- client: both
-- (3.0.9.20, LuVaN, Dibul and others on Discord) General > Custom Sounds: the player's own sound files from
-- Interface\AddOns\ShamanPower_MySounds, any number, each under the name they choose (blank: the file's own name).
-- A sound whose file is there goes into every sound list and plays the way the others do; checking a file is never
-- heard (Forever asks the game, C_UIFileAsset.IsKnownFile; elsewhere it's started and stopped at once); a missing
-- file is said and kept out of the lists; a name another sound already has is turned down; Anniversary with all game
-- sound off can't check, so the sound goes in anyway.
-- The folder is pointed at ShamanPower's own Media folder here: real files the sim (and LibSharedMedia's Forever
-- copy, which asks the game whether a file exists) can find.
local SP = ShamanPower
local LSM = LibStub("LibSharedMedia-3.0", true)
if not (SP.AddCustomSound and LSM and SP.db and SP.db.global) then
	check("Custom Sounds is there", false)
	finish() return
end
local FOREVER = SPCompat.FOREVER
local DIR = "Interface\\AddOns\\ShamanPower\\Media\\"
local keep = { list = SP.db.global.customSounds, dir = SP.CUSTOM_SOUND_DIR, play = PlaySoundFile, stop = StopSound, cvar = GetCVar }
SP.db.global.customSounds = {}
SP.CUSTOM_SOUND_DIR = DIR
local function there(path)
	local rest = path:sub(#DIR + 1):gsub("\\", "/")
	return rest == "Sounds/ShamanPower-Thunder.ogg" or rest == "Sounds/ShamanPower-Water-Drop.ogg"
		or rest == "Sounds/ShamanPower-War-Horn.ogg"
end
local started, stopped, nextHandle = 0, 0, 100
PlaySoundFile = function(path)
	if not there(path) then return nil end
	started = started + 1
	nextHandle = nextHandle + 1
	return true, nextHandle
end
StopSound = function() stopped = stopped + 1 end
local soundOff = false
GetCVar = function(k) if k == "Sound_EnableAllSound" then return soundOff and "0" or "1" end return keep.cvar(k) end
local function inList(name) for _, n in ipairs(LSM:List("sound")) do if n == name then return true end end return false end

-- a file that's there, under the name typed
local ok, st = SP:AddCustomSound("Sounds\\ShamanPower-Thunder.ogg", "SPTest Big Thunder")
check("added", ok == true)
checkEq("its file was found", st, "found")
checkEq("in the sound lists under the name typed", LSM:Fetch("sound", "SPTest Big Thunder", true), DIR .. "Sounds\\ShamanPower-Thunder.ogg")
check("it's in every sound list (LibSharedMedia's)", inList("SPTest Big Thunder"))
checkEq("it plays the way the others do", SP:GetSoundFile("SPTest Big Thunder"), DIR .. "Sounds\\ShamanPower-Thunder.ogg")
if FOREVER then
	checkEq("checking it was never heard: Forever asks the game, nothing played", started, 0)
else
	check("checking it was never heard: started and stopped at once", started > 0 and stopped == started)
end

-- typed without .ogg: found; no name typed: the file's own name (no folders, no .ogg)
ok, st = SP:AddCustomSound("Sounds/ShamanPower-Water-Drop", "")
checkEq("no .ogg typed: found", st, "found")
checkEq("no name typed: goes by the file's own name", LSM:Fetch("sound", "ShamanPower-Water-Drop", true), DIR .. "Sounds\\ShamanPower-Water-Drop.ogg")

-- the whole path pasted from Explorer: only the part inside the folder is kept, subfolders and all
checkEq("a whole pasted path: the part inside the folder", SP:CustomSoundFile("C:\\Games\\World of Warcraft\\_forever_\\Interface\\AddOns\\ShamanPower_MySounds\\voices\\yell.ogg"), "voices\\yell.ogg")
checkEq("forward slashes and quotes too", SP:CustomSoundFile("\"D:/WoW/_anniversary_/Interface/AddOns/ShamanPower_MySounds/horn.mp3\""), "horn.mp3")
checkEq("the name it goes by: the file's own", SP:CustomSoundDefaultName("voices\\Air Horn.MP3"), "Air Horn")

-- a file that isn't there: kept on the list, said, out of the sound lists
ok, st = SP:AddCustomSound("sptest_nothere.ogg", "SPTest Missing")
check("a missing file: still on your list", ok == true)
checkEq("said: not found", st, "missing")
check("not in the sound lists", not inList("SPTest Missing"))
ok, st = SP:AddCustomSound("sptest_nothere_either", "SPTest Missing Too")
checkEq("typed without .ogg or .mp3 and not there: said, not found", st, "missing")
check("not in the sound lists either", not inList("SPTest Missing Too"))

-- turned down: a name you already have, one another addon has, nothing typed
local n = #SP:CustomSounds()
ok = SP:AddCustomSound("Sounds\\ShamanPower-War-Horn.ogg", "spTEST big thunder")
check("a name you already have (any case): turned down", ok == false)
ok = SP:AddCustomSound("Sounds\\ShamanPower-War-Horn.ogg", "ShamanPower: Thunder")
check("a name another sound has: turned down", ok == false)
ok = SP:AddCustomSound("   ", "Anything")
check("no file typed: turned down", ok == false)
checkEq("nothing added by those", #SP:CustomSounds(), n)

-- all game sound off
soundOff = true
if FOREVER then
	ok, st = SP:AddCustomSound("Sounds\\ShamanPower-War-Horn.ogg", "SPTest Horn")
	checkEq("game sound off: Forever still checks the file", st, "found")
	ok, st = SP:AddCustomSound("sptest_quiet.ogg", "SPTest Quiet")
	checkEq("game sound off: a missing file still said", st, "missing")
else
	ok, st = SP:AddCustomSound("sptest_quiet.ogg", "SPTest Quiet")
	checkEq("game sound off: can't be checked", st, "unknown")
	check("so it goes in anyway", LSM:Fetch("sound", "SPTest Quiet", true) ~= nil)
end
soundOff = false

-- Remove: off your list
local before = #SP:CustomSounds()
check("removed", SP:RemoveCustomSound(1) == true)
checkEq("one fewer", #SP:CustomSounds(), before - 1)
checkEq("the rest stay", SP:CustomSounds()[1].name, "ShamanPower-Water-Drop")

-- at login: what's on your list goes into the sound lists
SP.db.global.customSounds = { { file = "Sounds\\ShamanPower-War-Horn.ogg", name = "SPTest Login Horn" },
	{ file = "sptest_gone.ogg", name = "SPTest Gone" } }
SP:RegisterCustomSounds()
checkEq("at login: a file that's there goes in", SP.customSoundState["SPTest Login Horn"], "found")
check("and is in the sound lists", inList("SPTest Login Horn"))
checkEq("at login: a missing one is marked", SP.customSoundState["SPTest Gone"], "missing")

-- the page: General > Custom Sounds, a row per sound
local page = SP.options.args.settings.args.settings_customsounds
check("General > Custom Sounds is there", page ~= nil and page.name == "Custom Sounds")
local rows = page and page.args.yours and page.args.yours.args or {}
check("a row per sound, with Play and Remove", rows.s1 and rows.p1 and rows.r1 and rows.s2 and rows.p2 and rows.r2 and not rows.s3)
check("Play is off for a missing file", rows.p2 and rows.p2.disabled() == true)
check("Play is on for a found one", rows.p1 and rows.p1.disabled() == false)

PlaySoundFile, StopSound, GetCVar = keep.play, keep.stop, keep.cvar
SP.db.global.customSounds, SP.CUSTOM_SOUND_DIR = keep.list, keep.dir
finish()
