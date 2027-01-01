-- client: both
-- (3.0.9.26, ballaler on CurseForge 12-16 and Joonetic on Discord 12-12: no Tremor reminder for the gargoyles in
-- Stratholme) Rockwing Screecher (NPC 10409, Terrifying Howl 8715, a fear) is on both clients' default lists: by name,
-- and by NPC ID for other client languages. It was already on WoW: Forever's (where it only works where names show:
-- inside Stratholme the game hides them); TBC Anniversary gets it now.
local SP = ShamanPower
local W = __sim.W
local sv = ShamanPowerTremorReminderDB
if not (sv and SP.TremorReminderRecheck) then
	check("Tremor Reminder loaded", false)
	finish() return
end
local keep = { enabled = sv.enabled, useDefault = sv.useDefaultList, hide = sv.hideWhenTremorActive, list = sv.fearCasters }
sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters = true, true, false, {}
local tgt = { exists = false, name = nil, npc = "10409" }
local real = { UnitExists = UnitExists, UnitCanAttack = UnitCanAttack, UnitName = UnitName, UnitGUID = UnitGUID,
	UnitIsDeadOrGhost = UnitIsDeadOrGhost }
UnitExists = function(u) if u == "target" then return tgt.exists end return real.UnitExists(u) end
UnitCanAttack = function(a, b) if b == "target" then return tgt.exists end return real.UnitCanAttack(a, b) end
UnitName = function(u) if u == "target" then return tgt.exists and tgt.name or nil end return real.UnitName(u) end
UnitGUID = function(u) if u == "target" then return tgt.exists and ("Creature-0-1-2-3-" .. tgt.npc .. "-0000000001") or nil end return real.UnitGUID(u) end
UnitIsDeadOrGhost = function(u) if u == "target" then return false end return real.UnitIsDeadOrGhost(u) end
local function up() local f = _G.ShamanPowerTremorReminderFrame return f ~= nil and f:IsShown() end
local function target(name, npc) tgt.exists, tgt.name, tgt.npc = name ~= nil, name, npc or "10409"; W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.05) end

target(nil)
target("Rockwing Screecher")
check("Rockwing Screecher targeted: the reminder", up())
target(nil)
target("Felsenschwingenkreischer")
check("the same NPC in another client language: the reminder (by NPC ID)", up())
target(nil)
target("Rockwing Gargoyle", "10408")
check("a mob that isn't on the list: no reminder", not up())
target(nil)
sv.fearCasters["Rockwing Screecher"] = false
target("Rockwing Screecher")
check("taken off the list: no reminder", not up())
target(nil)
sv.fearCasters = {}
sv.useDefaultList = false
target("Rockwing Screecher")
check("the built-in list off: no reminder", not up())

UnitExists, UnitCanAttack, UnitName, UnitGUID, UnitIsDeadOrGhost = real.UnitExists, real.UnitCanAttack, real.UnitName, real.UnitGUID, real.UnitIsDeadOrGhost
sv.enabled, sv.useDefaultList, sv.hideWhenTremorActive, sv.fearCasters = keep.enabled, keep.useDefault, keep.hide, keep.list
SP:TremorReminderRecheck()
finish()
