-- client: both
-- (3.0.9.26, Crewser004 on CurseForge 12-23: "the alerts are too loud and the volume adjustment does not work") a
-- sound below 100 plays on the Dialog channel with Dialog's volume lowered for the moment. With WoW's Dialog sound
-- off it played on Master at full volume, whatever its Volume said: now it goes through Ambience the same way, and
-- only with both off on Master, as before. 100 and no volume: Master; 0: nothing. The channel's own volume comes
-- back after 5 seconds.
local SP = ShamanPower
local cv = { Sound_EnableDialog = "1", Sound_EnableAmbience = "1", Sound_DialogVolume = "0.8", Sound_AmbienceVolume = "0.6" }
local realGet, realSet, realFile, realKit = GetCVar, SetCVar, PlaySoundFile, PlaySound
local played
GetCVar = function(k) if cv[k] ~= nil then return cv[k] end return realGet(k) end
SetCVar = function(k, v) if cv[k] ~= nil then cv[k] = tostring(v) return end return realSet(k, v) end
local function heard(ch)
	played = { ch = ch, dialog = cv.Sound_DialogVolume, ambience = cv.Sound_AmbienceVolume }
	return true
end
PlaySoundFile = function(_, ch) return heard(ch) end
PlaySound = function(_, ch) return heard(ch) end
local file = SP:GetSoundFile("Raid Warning")
local function play(vol)
	played = nil
	SP:PlaySoundWithVolume(file, vol, true)
	return played
end

local p = play(25)
check("Dialog on, 25: on Dialog", p ~= nil and p.ch == "Dialog")
checkEq("Dialog on, 25: Dialog at 25% while it plays", p and p.dialog, "0.25")
__sim.advance(6)
checkEq("Dialog on: Dialog back to the player's own after 5 s", cv.Sound_DialogVolume, "0.8")

cv.Sound_EnableDialog = "0"
p = play(25)
check("Dialog off, 25: not Master at full volume", p ~= nil and p.ch ~= "Master")
check("Dialog off, 25: on Ambience", p ~= nil and p.ch == "Ambience")
checkEq("Dialog off, 25: Ambience at 25% while it plays", p and p.ambience, "0.25")
checkEq("Dialog off: Dialog's volume untouched", cv.Sound_DialogVolume, "0.8")
__sim.advance(6)
checkEq("Dialog off: Ambience back to the player's own after 5 s", cv.Sound_AmbienceVolume, "0.6")

-- two alerts close together: the player's own volume is kept once, and comes back once
p = play(30); play(50)
__sim.advance(6)
checkEq("Dialog off, two alerts: Ambience back to the player's own", cv.Sound_AmbienceVolume, "0.6")

cv.Sound_EnableAmbience = "0"
p = play(25)
check("Dialog and Ambience off: Master, as before", p ~= nil and p.ch == "Master")
checkEq("Dialog and Ambience off: no volume touched", cv.Sound_AmbienceVolume .. "/" .. cv.Sound_DialogVolume, "0.6/0.8")
cv.Sound_EnableDialog, cv.Sound_EnableAmbience = "1", "1"

p = play(100)
check("100: Master, as before", p ~= nil and p.ch == "Master")
p = play(nil)
check("no volume: Master, as before", p ~= nil and p.ch == "Master")
check("0: nothing plays", play(0) == nil)
cv.Sound_EnableDialog = "0"
check("0, Dialog off: nothing plays", play(0) == nil)
cv.Sound_EnableDialog = "1"

-- Dialog switched off while it is still lowered: Dialog comes back first, then Ambience is lowered
play(40)
cv.Sound_EnableDialog = "0"
p = play(30)
checkEq("switched: Dialog back to the player's own", cv.Sound_DialogVolume, "0.8")
check("switched: on Ambience", p ~= nil and p.ch == "Ambience")
__sim.advance(6)
checkEq("switched: Ambience back after 5 s", cv.Sound_AmbienceVolume, "0.6")
checkEq("switched: Dialog still the player's own", cv.Sound_DialogVolume, "0.8")

-- the player changes the volume while it's lowered: theirs is kept, never overwritten
cv.Sound_EnableDialog = "0"
play(30)
cv.Sound_AmbienceVolume = "0.4"   -- (the player, in WoW's Sound options)
__sim.advance(6)
checkEq("changed by the player while lowered: theirs kept", cv.Sound_AmbienceVolume, "0.4")
play(30)
checkEq("the next alert: lowered again", cv.Sound_AmbienceVolume, "0.3")
__sim.advance(6)
checkEq("then back to the player's new volume", cv.Sound_AmbienceVolume, "0.4")
play(30); play(20)
cv.Sound_AmbienceVolume = "0.9"   -- (changed between two alerts' windows)
play(25)
__sim.advance(6)
checkEq("changed between overlapping alerts: theirs is the one put back", cv.Sound_AmbienceVolume, "0.9")
cv.Sound_AmbienceVolume = "0.6"

-- a /reload or logout while it's lowered: put back at once; the note for the next login stays till then
local g = SP.db.global
play(30)
check("lowered: a note for the next login", type(g.soundLowered) == "table" and g.soundLowered.cvar == "Sound_AmbienceVolume"
	and g.soundLowered.original == "0.6" and g.soundLowered.target == "0.3")
__sim.W.fireEvent("PLAYER_LOGOUT")
checkEq("logout while lowered: Ambience back to the player's own", cv.Sound_AmbienceVolume, "0.6")
__sim.advance(6)
checkEq("the timer after logout changes nothing", cv.Sound_AmbienceVolume, "0.6")
-- the next login: the logout's change was saved, so the note is only cleared
__sim.W.fireEvent("PLAYER_LOGIN")
check("next login: the note cleared", g.soundLowered == nil)
checkEq("next login: the player's own volume untouched", cv.Sound_AmbienceVolume, "0.6")
-- the logout's change wasn't saved (or the game closed): the next login puts it back
g.soundLowered = { cvar = "Sound_AmbienceVolume", original = "0.6", target = "0.3" }
cv.Sound_AmbienceVolume = "0.3"
__sim.W.fireEvent("PLAYER_LOGIN")
checkEq("next login, still lowered: put back", cv.Sound_AmbienceVolume, "0.6")
check("and the note cleared", g.soundLowered == nil)
-- ...unless the player set another volume since
g.soundLowered = { cvar = "Sound_AmbienceVolume", original = "0.6", target = "0.3" }
cv.Sound_AmbienceVolume = "0.5"
__sim.W.fireEvent("PLAYER_LOGIN")
checkEq("next login, the player's own value since: kept", cv.Sound_AmbienceVolume, "0.5")
cv.Sound_AmbienceVolume = "0.6"
-- an alert that ends normally leaves no note
play(30)
__sim.advance(6)
check("put back normally: no note left", g.soundLowered == nil)
-- the same for Dialog
cv.Sound_EnableDialog = "1"
play(30)
__sim.W.fireEvent("PLAYER_LOGOUT")
checkEq("Dialog, logout while lowered: put back", cv.Sound_DialogVolume, "0.8")
__sim.W.fireEvent("PLAYER_LOGIN")
check("Dialog: note cleared at the next login", g.soundLowered == nil)

-- WoW: Forever's built-in sounds (sound kits) with Dialog off: their own volume, on Master, no volume changed
-- (the sim has no C_Sound: the game's, as its API docs give it, stood in for)
if SPCompat.FOREVER then
	local realC = C_Sound
	local kit
	C_Sound = { PlaySound = function(id, ch, _, _, _, vol) kit = { id = id, ch = ch, vol = vol } end }
	cv.Sound_EnableDialog = "0"
	played = nil
	SP:PlaySoundWithVolume(8959, 25, false)
	check("Forever sound kit, Dialog off: Master at its own 25%", kit ~= nil and kit.ch == "Master" and math.abs((kit.vol or 0) - 0.25) < 0.001)
	check("Forever sound kit: not through PlaySound / Ambience", played == nil)
	checkEq("Forever sound kit: no channel volume touched", cv.Sound_AmbienceVolume .. "/" .. cv.Sound_DialogVolume, "0.6/0.8")
	C_Sound = realC
	cv.Sound_EnableDialog = "1"
end

GetCVar, SetCVar, PlaySoundFile, PlaySound = realGet, realSet, realFile, realKit
finish()
