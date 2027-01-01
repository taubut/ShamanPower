-- client: both
-- (3.0.9.26, Crewser004 on CurseForge 12-14: Tremor Reminder warned, sound and icon, for dead targets)
-- A fear-caster's corpse is still a unit you can attack, so targeting one (to loot it) brought the reminder and its
-- sound up, and a fear-caster dying while targeted left it up. A dead target never warns now; a live one still does.
local SP = ShamanPower
local W = __sim.W
local sv = ShamanPowerTremorReminderDB
if not (sv and SP.TremorReminderRecheck) then
	check("Tremor Reminder loaded", false)
	finish() return
end
local keep = { enabled = sv.enabled, useDefault = sv.useDefaultList, hide = sv.hideWhenTremorActive, list = sv.fearCasters, sound = sv.playSound }
sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters, sv.playSound = true, true, false, {}, true
local sounds = 0
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() sounds = sounds + 1 end

-- your target: Scarlet Monk (on both clients' default lists, NPC 4540)
local tgt = { exists = false, dead = false }
local real = { UnitExists = UnitExists, UnitCanAttack = UnitCanAttack, UnitName = UnitName, UnitIsDeadOrGhost = UnitIsDeadOrGhost, UnitGUID = UnitGUID }
UnitExists = function(u) if u == "target" then return tgt.exists end return real.UnitExists(u) end
UnitCanAttack = function(a, b) if b == "target" then return tgt.exists end return real.UnitCanAttack(a, b) end
UnitName = function(u) if u == "target" then return tgt.exists and "Scarlet Monk" or nil end return real.UnitName(u) end
UnitIsDeadOrGhost = function(u) if u == "target" then return tgt.exists and tgt.dead end return real.UnitIsDeadOrGhost(u) end
UnitGUID = function(u) if u == "target" then return tgt.exists and "Creature-0-1-2-3-4540-0000000001" or nil end return real.UnitGUID(u) end
local function up() local f = _G.ShamanPowerTremorReminderFrame return f ~= nil and f:IsShown() end
local function target(exists, dead) tgt.exists, tgt.dead = exists, dead; W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.05) end

target(false, false)
sounds = 0
target(true, true)
check("a fear-caster's corpse targeted: no reminder", not up())
checkEq("a fear-caster's corpse targeted: no sound", sounds, 0)

target(false, false)
sounds = 0
target(true, false)
check("a live fear-caster targeted: the reminder, as before", up())
checkEq("a live fear-caster targeted: its sound, as before", sounds, 1)

tgt.dead = true
W.fireEvent("UNIT_HEALTH", "target"); __sim.advance(0.05)
check("it dies while targeted: the reminder goes", not up())
W.fireEvent("PLAYER_TOTEM_UPDATE", 1); __sim.advance(0.05)
check("a totem changes after the kill: it stays down", not up())
checkEq("no second sound for the corpse", sounds, 1)

UnitExists, UnitCanAttack, UnitName, UnitIsDeadOrGhost, UnitGUID = real.UnitExists, real.UnitCanAttack, real.UnitName, real.UnitIsDeadOrGhost, real.UnitGUID
SP.PlaySoundWithVolume = realPlay
sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters, sv.playSound = keep.enabled, keep.useDefault, keep.hide, keep.list, keep.sound
SP:TremorReminderRecheck()
finish()
