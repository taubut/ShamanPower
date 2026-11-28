-- client: forever
-- (3.0.9.20, Drupyz on Discord: no Tremor reminder for the fear mobs in Krol'dok Stronghold and the Drowned City)
-- Inside dungeons Forever hides enemy names, so Tremor Reminder comes up at the pull of a boss fight on its list.
-- The fights that fear or charm there (from the client's own encounter and spell data): Min'loth the Serpent (Fear),
-- Nar'gurk (Convert, a charm), War Handler Ashka (her wolves' Frightening Howl). The other bosses there don't, so
-- their fights leave it down; the fight's end takes it down; Use Default Mob List off, or the boss taken off the
-- list, and it stays down.
local SP = ShamanPower
local W = __sim.W
local sv = ShamanPowerTremorReminderDB
if not (sv and SP.TremorReminderRecheck) then
	check("Tremor Reminder loaded", false)
	finish() return
end
local keep = { enabled = sv.enabled, useDefault = sv.useDefaultList, hide = sv.hideWhenTremorActive, list = sv.fearCasters }
sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters = true, true, false, {}
local function frame() return _G.ShamanPowerTremorReminderFrame end
local function up() local f = frame() return f ~= nil and f:IsShown() end
local function pull(id) W.fireEvent("ENCOUNTER_START", id, "boss", 1, 5); __sim.advance(0.05) end
local function over(id) W.fireEvent("ENCOUNTER_END", id, "boss", 1, 5, 1); __sim.advance(0.05) end

for _, b in ipairs({ { 3479, "Min'loth the Serpent (the Drowned City)" }, { 3449, "Nar'gurk (Krol'dok Stronghold)" },
	{ 3453, "War Handler Ashka (Krol'dok Stronghold)" } }) do
	over(b[1])
	check("before the pull: down (" .. b[2] .. ")", not up())
	pull(b[1])
	check("the pull of " .. b[2] .. ": Tremor Reminder up", up())
	over(b[1])
	check("the fight's end: down again (" .. b[2] .. ")", not up())
end

-- fights there that don't fear, charm or sleep
for _, id in ipairs({ 3474, 3475, 3476, 3478, 3511, 3450, 3451, 3452 }) do
	pull(id)
	check("a fight that doesn't fear (" .. id .. "): stays down", not up())
	over(id)
end

-- the boss taken off the list, or the default list off: stays down
sv.fearCasters["Nar'gurk"] = false
pull(3449)
check("Nar'gurk taken off the list: stays down", not up())
over(3449)
sv.fearCasters = {}
sv.useDefaultList = false
pull(3479)
check("Use Default Mob List off: stays down", not up())
over(3479)

sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters = keep.enabled, keep.useDefault, keep.hide, keep.list
SP:TremorReminderRecheck()
finish()
