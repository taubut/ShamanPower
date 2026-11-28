-- client: both
-- (3.0.9.20, A120) Windfury Proc's Fight Log and the Windfury Log window (WoW: Forever only). When a fight ends, the
-- game's damage meter (C_DamageMeter, readable once the fight is over: the owner's tests, 11-27) gives Windfury
-- Weapon's (439440) and Windfury Totem's (10610) damage and all of yours; the procs are counted as the alert sees them.
-- Kept per character in ShamanPowerWindfuryLogDB (never in Windfury Proc's settings, so never in a profile or an
-- export). Off by default.
local SP = ShamanPower
local W = __sim.W

if not SPCompat.FOREVER then
	check("Anniversary: no Windfury Log", SP.ToggleWindfuryLog == nil)
	checkEq("Anniversary: the key says it's not in this game", BINDING_NAME_SHAMANPOWER_WINDFURY_LOG,
		"Open Windfury Log (not in this game)")
	finish()
	return
end

local sv = ShamanPowerWindfuryProcDB
local keep = {}
for k, v in pairs(sv) do keep[k] = v end
local page = SP.options.args.fluffy.args.windfuryproc_section
local function setting(key, ...) page.args[key].set(nil, ...) end
local function proc(id) W.fireEvent("SPELL_UPDATE_COOLDOWN", id) end
local function bestUp() return _G.ShamanPowerWindfuryBestFrame ~= nil and ShamanPowerWindfuryBestFrame:IsShown() end

check("its own per-character table", type(ShamanPowerWindfuryLogDB) == "table")
checkEq("the key's name", BINDING_NAME_SHAMANPOWER_WINDFURY_LOG, "Open Windfury Log")
check("Keep A Fight Log: off by default", sv.fightLog == false and page.args.wf_log.get() == false)
check("Show New Best Fight: on by default", sv.fightLogBest == true)
check("Print Each Fight In Chat: off by default", sv.fightLogChat == false)
check("its rows wait for Keep A Fight Log", page.args.wf_log_best.disabled() == true and page.args.wf_log_chat.disabled() == true)

-- the game's damage meter, as the owner's tests read it after a fight
local meter = { spells = {}, yours = 0 }
local realDM = _G.C_DamageMeter
-- (the game's enums: Current = 1, DamageDone = 0; read as the module reads them)
local CURRENT = Enum and Enum.DamageMeterSessionType and Enum.DamageMeterSessionType.Current or 1
local DONE = Enum and Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0
_G.C_DamageMeter = { GetCombatSessionSourceFromType = function(session, kind, guid)
	if session ~= CURRENT or kind ~= DONE or guid ~= UnitGUID("player") then return nil end
	local spells = {}
	for id, amount in pairs(meter.spells) do spells[#spells + 1] = { spellID = id, totalAmount = amount } end
	return { combatSpells = spells, totalAmount = meter.yours, maxAmount = 0 }
end }
-- the enemy and the zone
local realExists, realCan, realName, realZone = UnitExists, UnitCanAttack, UnitName, GetRealZoneText
local target
UnitExists = function(u) if u == "target" then return target ~= nil end return realExists(u) end
UnitCanAttack = function(_, u) return u == "target" and target ~= nil end
UnitName = function(u) if u == "target" then return target end return realName(u) end
GetRealZoneText = function() return "Stranglethorn Vale" end
local prints = {}
local realPrint = SP.Print
SP.Print = function(_, msg) prints[#prints + 1] = msg end
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() end

SP:ResetWindfuryLog()
local L = ShamanPowerWindfuryLogDB

-- one fight: procs ("w", "t" or seconds to wait) while it goes, then the meter's numbers when it ends
local function fightWith(name, weapon, totem, yours, steps)
	target = name
	__sim.setCombat(true)
	for _, s in ipairs(steps or {}) do
		if s == "w" then proc(439440) elseif s == "t" then proc(10610) else __sim.advance(s) end
	end
	meter.spells = { [6603] = yours - weapon - totem }
	if weapon > 0 then meter.spells[439440] = weapon end
	if totem > 0 then meter.spells[10610] = totem end
	meter.yours = yours
	__sim.setCombat(false)
	__sim.advance(0.1)
end

-- off: nothing kept
setting("wf_enabled", true)
fightWith("Kurzen Jungle Fighter", 589, 0, 1035, { "w", 2, "w" })
checkEq("Keep A Fight Log off: nothing kept", L.fights, nil)

setting("wf_log", true)
check("Keep A Fight Log turns it on", sv.fightLog == true)
check("then its rows can be changed", page.args.wf_log_best.disabled() == false)

-- the owner's fight (11-27): Windfury Weapon 589, melee 446
fightWith("Kurzen Jungle Fighter", 589, 0, 1035, { "w", 2, "w", 2, "w", 2, "w" })
checkEq("a fight is kept", L.fights, 1)
if not L.recent then finish() return end
local e = L.recent[1]
check("its entry", e ~= nil)
checkEq("Windfury Weapon's damage", e and e.w, 589)
checkEq("its procs", e and e.pw, 4)
checkEq("share of your damage (589 of 1,035)", e and e.share, 57)
checkEq("named by the enemy", e and e.name, "Kurzen Jungle Fighter")
checkEq("with the zone", e and e.zone, "Stranglethorn Vale")
check("no boss tag", e and e.boss == nil)
check("the first fight: no NEW BEST FIGHT! (nothing to beat)", not bestUp())
checkEq("no chat line (off)", #prints, 0)

-- a proc reported twice counts once; a totem proc within 1.5 seconds of a weapon proc is a Double Windfury
fightWith("Jungle Stalker", 300, 200, 1000, { "w", "w", 0.5, "t", 2, "t", 0.5, "t", 3, "w" })
e = L.recent[1]
checkEq("reported twice: one proc", e and e.pw, 2)
checkEq("totem procs", e and e.pt, 3)
checkEq("one Double Windfury (a totem proc half a second after a weapon proc)", e and e.d, 1)
checkEq("Windfury Totem's damage", e and e.tt, 200)
checkEq("the Top 10: highest first", L.top[1] and L.top[1].w, 589)
checkEq("Recent: newest first", L.recent[1].name, "Jungle Stalker")
check("not a new best: no NEW BEST FIGHT!", not bestUp())

-- a boss (its name from ENCOUNTER_START, which can come before combat), a new best, a chat line
setting("wf_log_chat", true)
W.fireEvent("ENCOUNTER_START", 1234, "Herod", 1, 5)
fightWith("Scarlet Myrmidon", 2184, 1228, 8979, { "w", 0.3, "t" })
W.fireEvent("ENCOUNTER_END", 1234, "Herod", 1, 5, 1)
e = L.recent[1]
checkEq("a boss: named by the encounter", e and e.name, "Herod")
check("with its boss tag", e and e.boss == true)
checkEq("share (3,412 of 8,979)", e and e.share, 38)
local best = _G.ShamanPowerWindfuryBestFrame
check("beats the best: NEW BEST FIGHT!", bestUp())
checkEq("its words", best and best.big:GetText(), "NEW BEST FIGHT!")
local small = best and best.small:GetText() or ""
check("with the fight's damage and name", small:find("3412 Windfury damage", 1, true) ~= nil and small:find("Herod", 1, true) ~= nil, small)
__sim.advance(3.1)
check("gone after 3 seconds", not bestUp())
checkEq("a chat line (Print Each Fight In Chat)", prints[#prints], "Windfury 3412 (2 procs, 38% of your damage)")
checkEq("Windfury Weapon's best", L.bestW and L.bestW.w, 2184)
checkEq("Windfury Totem's best", L.bestT and L.bestT.tt, 1228)
checkEq("totals: fights", L.fights, 3)
checkEq("totals: Windfury Weapon procs", L.procsW, 7)
checkEq("totals: Double Windfury", L.doubles, 2)
checkEq("totals: your damage", L.yours, 1035 + 1000 + 8979)
setting("wf_log_best", false)
fightWith("Scarlet Champion", 4000, 0, 9000, { "w" })
check("Show New Best Fight off: a new best, no NEW BEST FIGHT!", not bestUp() and L.top[1].w == 4000)
setting("wf_log_best", true)
setting("wf_log_chat", false)

-- a fight with no Windfury damage isn't kept; the meter a moment late; a number the game hides
local n = L.fights
fightWith("Bloodscalp Warrior", 0, 0, 500, {})
checkEq("no Windfury damage: not kept", L.fights, n)
target = "Jungle Stalker"
__sim.setCombat(true); proc(439440)
meter.spells = { [6603] = 400 }; meter.yours = 400
__sim.setCombat(false)
checkEq("procs but no Windfury damage in the meter yet: not kept yet", L.fights, n)
meter.spells = { [6603] = 400, [439440] = 150 }; meter.yours = 550
__sim.advance(1.1)
checkEq("a second later: kept", L.fights, n + 1)
__sim.setCombat(true); proc(439440)
meter.spells = { [439440] = 100 }; meter.yours = __sim.secret("total")
__sim.setCombat(false)
__sim.advance(1.2)
checkEq("a number the game hides: nothing kept, nothing guessed", L.fights, n + 1)

-- how much it keeps
for i = 1, 18 do fightWith("Kurzen Medicine Man", 100 + i, 0, 1000, { "w" }) end
checkEq("the Top 10 keeps 10", #L.top, 10)
checkEq("#1 stays the best", L.top[1].name, "Scarlet Champion")
checkEq("Recent keeps the last 20", #L.recent, 20)
checkEq("Recent: the newest first", L.recent[1].w, 118)
local sorted = true
for i = 2, #L.top do if L.top[i - 1].w + L.top[i - 1].tt < L.top[i].w + L.top[i].tt then sorted = false end end
check("the Top 10 in order", sorted)
check("the fights never go in Windfury Proc's settings (the profile and exports)", rawget(sv, "top") == nil and rawget(sv, "recent") == nil)

-- the window
SP:ToggleWindfuryLog()
local win = _G.ShamanPowerWindfuryLogFrame
check("Open Windfury Log: the window", win ~= nil and win:IsShown())
local esc = false
for _, name in ipairs(UISpecialFrames) do if name == "ShamanPowerWindfuryLogFrame" then esc = true end end
check("Escape closes it", esc)
checkEq("Top 10: #1 is the best fight", win.rows[1].name:GetText(), "Scarlet Champion")
checkEq("its Windfury damage", win.rows[1].v[1]:GetText(), "4000")
checkEq("Herod at #2 with its boss tag", win.rows[2].name:GetText(), "Herod")
check("(the tag)", win.rows[2].boss:IsShown())
checkEq("the Windfury Weapon card: its best", win.cards[1].best:GetText(), "4000")
checkEq("the Windfury Totem card: its best", win.cards[2].best:GetText(), "1228")
check("ten rows", win.rows[10]:IsShown())
win.recBtn:Click()
checkEq("Recent: the newest first", win.rows[1].v[1]:GetText(), "118")
check("Recent holds 20: the bar showing where you are", win.thumb:IsShown())
W.runScript(win, "OnMouseWheel", -1)
checkEq("the wheel moves the list", win.rows[1].v[1]:GetText(), "117")
W.runScript(win, "OnMouseWheel", 20)
checkEq("and back to the top", win.rows[1].v[1]:GetText(), "118")
win.topBtn:Click()
check("Top 10 again: no bar (it all fits)", not win.thumb:IsShown())
SP:ToggleWindfuryLog()
check("the key again: it closes", not win:IsShown())

-- Keep A Fight Log off: nothing more kept
setting("wf_log", false)
n = L.fights
fightWith("Jungle Stalker", 300, 0, 1000, { "w" })
checkEq("turned off: nothing kept", L.fights, n)

-- Reset Windfury Log
SP:ResetWindfuryLog()
checkEq("Reset Windfury Log: every fight gone", L.fights, nil)
SP:ToggleWindfuryLog(true)
check("the window says so", win.empty:IsShown() and not win.rows[1]:IsShown())
win:Hide()

-- the settings page draws with its Fight Log band
local ok, err = pcall(ShamanPowerConfig.Open, ShamanPowerConfig, { "fluffy", "windfuryproc_section" })
__sim.advance(0.3)
check("the page opens", ok, tostring(err))
if ShamanPowerConfigUIFrame then ShamanPowerConfigUIFrame:Hide() end

-- put back
_G.C_DamageMeter = realDM
UnitExists, UnitCanAttack, UnitName, GetRealZoneText = realExists, realCan, realName, realZone
SP.Print = realPrint
SP.PlaySoundWithVolume = realPlay
SP:ResetWindfuryLog()
wipe(sv); for k, v in pairs(keep) do sv[k] = v end
SP:UpdateWindfuryProcAppearance()
finish()
