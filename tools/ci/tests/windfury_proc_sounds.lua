-- client: both
-- (3.0.9.26, a CurseForge comment 12-25: "Separate Windfury proc sounds for the weapon imbue and the totem") Windfury
-- Proc > Sound: Windfury Totem Sound, right under Alert Sound, the sound for a Windfury Totem proc. It starts as Alert
-- Sound's own sound, so nothing changes until a player picks another; Sound Volume sets both. A sound plays at most
-- once a second, as before; two different sounds each keep their own second, so a weapon and a totem proc together
-- play both. WoW: Forever only (the module and its page exist only there).
local SP = ShamanPower

if not SPCompat.FOREVER then
	check("Anniversary: no Windfury Proc module", SP.WindfuryProcLoaded == nil)
	check("Anniversary: no page, so no Windfury Totem Sound", SP.options.args.fluffy.args.windfuryproc_section == nil)
	finish()
	return
end

local W = __sim.W
local sv = ShamanPowerWindfuryProcDB
check("the module is loaded", SP.WindfuryProcLoaded == true and type(sv) == "table")
if type(sv) ~= "table" then finish() return end
local keep = {}
for k, v in pairs(sv) do keep[k] = v end
local page = SP.options.args.fluffy.args.windfuryproc_section
local args = page.args
local function setting(key, ...) args[key].set(nil, ...) end

-- the row: right under Alert Sound, before Sound Volume, the same kind of sound list
local row = args.wf_sound_totem
check("Windfury Totem Sound is on the page", row ~= nil)
if not row then finish() return end
checkEq("its name", row.name, "Windfury Totem Sound")
check("right under Alert Sound, above Sound Volume", row.order > args.wf_sound.order and row.order < args.wf_sound_volume.order)
local between = false
for k, a in pairs(args) do
	if k ~= "wf_sound_totem" and type(a) == "table" and type(a.order) == "number" and a.order > args.wf_sound.order and a.order < row.order then between = true end
end
check("nothing between Alert Sound and it", not between)
check("the same sound picker as Alert Sound (Custom Sounds included)", row.dialogControl == args.wf_sound.dialogControl and row.values == args.wf_sound.values)
check("off to start: no sound of its own saved", sv.soundTotemName == nil)
checkEq("it shows Alert Sound's sound to start", row.get(), args.wf_sound.get())

-- what plays
local plays = {}
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function(_, file, vol) plays[#plays + 1] = { file = file, vol = vol } end
local function proc(id) W.fireEvent("SPELL_UPDATE_COOLDOWN", id) end
local function heard(fn) plays = {} fn() return plays end
local ALERT, OTHER = "Raid Warning", "ShamanPower: Thunder"
setting("wf_enabled", true)
setting("wf_sound", ALERT)

local p = heard(function() proc(439440) end)
check("a weapon proc: Alert Sound", #p == 1 and p[1].file == SP:GetSoundFile(ALERT))
__sim.advance(1.2)
p = heard(function() proc(10610) end)
check("a totem proc, nothing picked: Alert Sound, as before", #p == 1 and p[1].file == SP:GetSoundFile(ALERT))
__sim.advance(1.2)
p = heard(function() proc(439440); proc(10610) end)
checkEq("weapon and totem together, one sound for both: one sound a second, as before", #p, 1)
__sim.advance(2)

-- a sound of its own
setting("wf_sound_totem", OTHER)
checkEq("picked: saved", sv.soundTotemName, OTHER)
checkEq("picked: the row shows it", row.get(), OTHER)
checkEq("Alert Sound unchanged", sv.soundName, ALERT)
p = heard(function() proc(10610) end)
check("a totem proc: Windfury Totem Sound", #p == 1 and p[1].file == SP:GetSoundFile(OTHER))
__sim.advance(1.2)
p = heard(function() proc(439440) end)
check("a weapon proc: still Alert Sound", #p == 1 and p[1].file == SP:GetSoundFile(ALERT))
__sim.advance(2)
p = heard(function() proc(439440); proc(10610) end)
check("weapon and totem together, two sounds: both play", #p == 2 and p[1].file == SP:GetSoundFile(ALERT) and p[2].file == SP:GetSoundFile(OTHER))
p = heard(function() proc(10608); proc(10610) end)
checkEq("the totem reported again within a second: no second sound", #p, 0)
__sim.advance(2)
setting("wf_sound_volume", 40)
p = heard(function() proc(439440); proc(10610) end)
check("Sound Volume sets both", #p == 2 and p[1].vol == 40 and p[2].vol == 40)
__sim.advance(2)
setting("wf_sound_volume", 100)

-- Alert Sound changed: Windfury Totem Sound keeps its own
setting("wf_sound", "ShamanPower: Earth Thud")
checkEq("Alert Sound changed: Windfury Totem Sound keeps its own", row.get(), OTHER)
-- picking Alert Sound's own sound: it follows Alert Sound again
setting("wf_sound_totem", "ShamanPower: Earth Thud")
check("picked Alert Sound's own: nothing of its own saved", sv.soundTotemName == nil)
setting("wf_sound", ALERT)
checkEq("then it follows Alert Sound", row.get(), ALERT)

-- grayed out with Play Sound off or Windfury Totem Procs off
check("on: it can be changed", row.disabled() == false)
setting("wf_play_sound", false)
check("Play Sound off: grayed out", row.disabled() == true)
setting("wf_play_sound", true)
setting("wf_totem", false)
check("Windfury Totem Procs off: grayed out", row.disabled() == true)
setting("wf_totem", true)

-- Play Sound off: no sound for either
setting("wf_sound_totem", OTHER)
setting("wf_play_sound", false)
p = heard(function() proc(439440); proc(10610) end)
checkEq("Play Sound off: silent", #p, 0)
setting("wf_play_sound", true)
__sim.advance(2)

-- Test Windfury Proc: a weapon proc, Alert Sound
p = heard(function() args.wf_test.func() end)
check("Test Windfury Proc: Alert Sound, as before", #p == 1 and p[1].file == SP:GetSoundFile(ALERT))
__sim.advance(2)

-- the page still draws with it
local okOpen, err = pcall(ShamanPowerConfig.Open, ShamanPowerConfig, { "fluffy", "windfuryproc_section" })
__sim.advance(0.3)
check("the page opens", okOpen, tostring(err))
if ShamanPowerConfigUIFrame then ShamanPowerConfigUIFrame:Hide() end

-- put back
SP.PlaySoundWithVolume = realPlay
wipe(sv); for k, v in pairs(keep) do sv[k] = v end
SP:UpdateWindfuryProcAppearance()
finish()
