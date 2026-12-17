-- client: both
-- (3.0.9.24, Jodahllia2 on CurseForge: "an audio alert when there is something to purge") Target Tracker > Purge >
-- When You Can Purge > Play Sound, off to start, with Sound and Volume as a Ready Reminder has them. At most one
-- sound in 2 seconds. WoW: Forever: the game fills the purge button and nothing is read, so the sound comes from a
-- blank animation of ours that the game plays each time it puts a buff in the button (AddAuraAssignedAnimation),
-- silent while that button's container is off screen (a friendly target's buffs fill it too).
local SP = ShamanPower
if not (SP.TT_Set and SP.TT_Get and SP.TT_Purge) then skip("no Target Tracker here") end
local P = SP.TT_Purge

-- the settings
checkEq("Play Sound: off to start", SP:TT_Get("purge", "sound"), false)
checkEq("its sound to start", SP:TT_Get("purge", "soundName"), "Raid Warning")
checkEq("its volume to start", SP:TT_Get("purge", "soundVolume"), 100)
SP:TT_Set("purge", "soundVolume", 150)
checkEq("Volume past 100: 100", SP:TT_Get("purge", "soundVolume"), 100)
SP:TT_Set("purge", "soundVolume", -4)
checkEq("Volume below 0: 0", SP:TT_Get("purge", "soundVolume"), 0)
SP:TT_Set("purge", "soundVolume", 60)
SP:TT_Set("purge", "soundName", "")
checkEq("an empty sound name is not kept", SP:TT_Get("purge", "soundName"), "Raid Warning")
SP:TT_Set("purge", "soundName", "Alarm Clock Warning 2")
checkEq("a sound picked", SP:TT_Get("purge", "soundName"), "Alarm Clock Warning 2")
checkEq("the debuffs have no Play Sound", SP:TT_Get("fs", "sound"), nil)

-- what plays, and how loud
local plays = {}
local play = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function(_, file, vol) plays[#plays + 1] = { file = file, vol = vol } end
local wanted = SP.TT_Get("purge", "shown")

__sim.advance(3)
P.Sound()
checkEq("off: no sound", #plays, 0)
SP:TT_Set("purge", "sound", true)
P.Sound()
checkEq("on: a sound", #plays, 1)
check("at its volume", plays[1] and plays[1].vol == 60)
P.Sound()
checkEq("again at once: not twice", #plays, 1)
__sim.advance(2.1)
P.Sound()
checkEq("2 seconds on: again", #plays, 2)

-- the game's button: our blank animation, played by the game when it puts a buff in the button
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(10, 10)
box:SetPoint("CENTER")
local button = CreateFrame("Frame", nil, box)
button:SetAllPoints(box)
local given
button.AddAuraAssignedAnimation = function(_, ag) given = ag end
P.Hook(button)
check("the button got an animation", given ~= nil)
if given then
	__sim.advance(2.1)
	local n = #plays
	given:Play()
	checkEq("played: no sound yet (a moment later)", #plays, n)
	__sim.advance(0.2)
	checkEq("a moment later: the sound", #plays, n + 1)
	__sim.advance(2.1)
	box:Hide()
	given:Stop(); given:Play(); __sim.advance(0.2)
	checkEq("its container off screen: silent", #plays, n + 1)
	box:Show()
	SP:TT_Set("purge", "sound", false)
	__sim.advance(2.1)
	given:Stop(); given:Play(); __sim.advance(0.2)
	checkEq("Play Sound off: silent", #plays, n + 1)
	check("the animation keeps the button as it was", button:GetAlpha() == 1)
end
box:Hide()

SP.PlaySoundWithVolume = play
SP:TT_Set("purge", "sound", nil)
SP:TT_Set("purge", "soundName", nil)
SP:TT_Set("purge", "soundVolume", nil)
finish()
