-- client: both
-- (3.0.9.26, Paton on Discord general 12-02: "Is it possible to the ready reminder to have the global cooldown ?") Ready
-- Reminders' Show the Global Cooldown (the page's, off to start): while a cast holds the global cooldown, the totem
-- bar's short sweep on every ready icon whose spell waits on it. A spell with a cast time starts it when the cast
-- starts (UNIT_SPELLCAST_START), an instant one when it goes off (SUCCEEDED); when the game says none is running,
-- nothing is drawn (no made-up 1.5 s); none on an icon drawing its own cooldown, none on a spell off the global
-- cooldown; switched off, the sweeps go.
local SP = ShamanPower
local W = __sim.W
local args = SP.options and SP.options.args.fluffy.args.readyreminders_section and SP.options.args.fluffy.args.readyreminders_section.args
check("the page has Show the Global Cooldown", args and args.showGCD and args.showGCD.name == "Show the Global Cooldown")
check("it sits with the page's other switches (after Dark Icons)", args and args.showGCD and args.darkIcons and args.showGCD.order > args.darkIcons.order)
check("off to start", ShamanPower_ReadyReminders.showGCD ~= true)

local realBase = GetSpellBaseCooldown
local NS, BOLT, SHOCK = 16188, 403, 8042
GetSpellBaseCooldown = function(id) if id == NS then return 0, 0 end return 0, 1500 end
local function gcdRunning(len)
	__sim.A.cooldowns[331] = { GetTime(), len }
	__sim.A.cooldowns["Healing Wave"] = { GetTime(), len }
end
local function gcdOver()
	__sim.A.cooldowns[331], __sim.A.cooldowns["Healing Wave"] = nil, nil
end
local function started(id) W.fireEvent("UNIT_SPELLCAST_START", "player", "Cast-1", id) end
local function cast(id) W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", id) end
local function sweepOf(f)
	local g = f and f.gcdSwipe
	if not g then return nil end
	local s, ms = g:GetCooldownTimes()
	if not s or s == 0 or not ms or ms == 0 then return nil end
	return ms / 1000
end
local function clear(f) if f and f.gcdSwipe then f.gcdSwipe:Clear() end end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:ReadyReminderSetShow("earthshock", "ready")
SP:ReadyReminderSetSpell("ns", true)
SP:ReadyReminderSetShow("ns", "ready")
SP:UpdateReadyReminders(); __sim.advance(0.3)
local f = SP.readyReminderFrames.earthshock
local nsF = SP.readyReminderFrames.ns
if not (f and f:IsShown()) then GetSpellBaseCooldown = realBase skip("Earth Shock's icon not on screen here") end

-- off: nothing
gcdRunning(1.5)
cast(SHOCK)
started(BOLT)
checkEq("off: no sweep", sweepOf(f), nil)

-- on (the sweep frames it makes are watched for their look)
local swipeColors = {}
local realCreate = CreateFrame
CreateFrame = function(kind, ...)
	local fr = realCreate(kind, ...)
	if kind == "Cooldown" then
		local set = fr.SetSwipeColor
		fr.SetSwipeColor = function(self, r, g, b, a) swipeColors[self] = { r, g, b, a }; return set(self, r, g, b, a) end
	end
	return fr
end
args.showGCD.set(nil, true)
check("switched on", ShamanPower_ReadyReminders.showGCD == true)

-- an instant cast: the global cooldown it started
gcdRunning(1.5)
cast(SHOCK)
local len = sweepOf(f)
CreateFrame = realCreate
check("an instant cast: a ready icon sweeps the global cooldown", len ~= nil and math.abs(len - 1.5) < 0.05, len)
if nsF and nsF:IsShown() then
	checkEq("a spell off the global cooldown (Nature's Swiftness): no sweep on its icon", sweepOf(nsF), nil)
end
local g = f.gcdSwipe
local sc = g and swipeColors[g]
check("the totem bar's sweep: black at 60%", sc ~= nil and sc[1] == 0 and sc[2] == 0 and sc[3] == 0 and math.abs(sc[4] - 0.6) < 0.01)
clear(f)

-- a cast with a cast time: the global cooldown starts with the cast
gcdRunning(1.5)
started(BOLT)
len = sweepOf(f)
check("a cast with a cast time: the sweep comes when the cast starts", len ~= nil and math.abs(len - 1.5) < 0.05, len)
clear(f)
-- ... and when it goes off 2 s later, the global cooldown is long over: no second, made-up sweep
gcdOver()
cast(BOLT)
checkEq("the same cast going off after the global cooldown: no new sweep", sweepOf(f), nil)
-- a cast with a cast time whose start we never heard (it went off on its own): the game says none runs: nothing
cast(BOLT)
checkEq("a cast going off with no global cooldown running: nothing drawn", sweepOf(f), nil)
-- an instant cast off the global cooldown starts none
cast(NS)
checkEq("a cast off the global cooldown: no sweep", sweepOf(f), nil)

-- an icon drawing its own cooldown keeps it
SP:ReadyReminderSetShow("earthshock", "always")
__sim.A.cooldowns[8042] = { GetTime(), 6 }
__sim.A.cooldowns["Earth Shock"] = { GetTime(), 6 }
W.fireEvent("SPELL_UPDATE_COOLDOWN")
SP:UpdateReadyReminders(); __sim.advance(0.3); SP:UpdateReadyReminders()
-- (WoW: Forever draws it from the game's duration object, which the sim has none of: shown by hand there)
if not f.cooldown:IsShown() then f.cooldown:Show() end
clear(f)
gcdRunning(1.5)
cast(SHOCK)
checkEq("its own cooldown drawn: no global cooldown sweep over it", sweepOf(f), nil)
f.cooldown:Hide()
__sim.A.cooldowns[8042], __sim.A.cooldowns["Earth Shock"] = nil, nil
W.fireEvent("SPELL_UPDATE_COOLDOWN")
SP:ReadyReminderSetShow("earthshock", "ready")
SP:UpdateReadyReminders(); __sim.advance(0.3)

-- off again: the sweep goes, and a cast's start is no longer heard
gcdRunning(1.5)
cast(SHOCK)
check("on again: sweeping", sweepOf(f) ~= nil)
args.showGCD.set(nil, false)
checkEq("switched off: the sweep goes", sweepOf(f), nil)
started(BOLT)
checkEq("switched off: a cast's start draws nothing", sweepOf(f), nil)

gcdOver()
GetSpellBaseCooldown = realBase
SP:ReadyReminderResetIcon("earthshock"); SP:ReadyReminderSetSpell("earthshock", false)
SP:ReadyReminderResetIcon("ns"); SP:ReadyReminderSetSpell("ns", false)
SP:UpdateReadyReminders()
finish()
