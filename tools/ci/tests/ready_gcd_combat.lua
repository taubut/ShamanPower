-- client: forever
-- regime: secrets
-- (3.0.9.26, Paton on Discord 12-02) Ready Reminders' Show the Global Cooldown in a fight on WoW: Forever: the game
-- hides the cooldown numbers there, so the sweep takes the cast spell's own global cooldown from its spell data, from
-- the moment it starts, as the totem bar's does (ShamanPower.lua TriggerGCDSwipe): 1.5 s for Lightning Bolt from its
-- cast's start (none again when it goes off), 1.0 s for an instant totem. Out of a fight: the game's numbers, and
-- nothing when none runs.
local SP = ShamanPower
local W = __sim.W
local realGet, realBase = C_Spell.GetSpellCooldown, GetSpellBaseCooldown
local fight, gcdStart, gcdLen = false, -100, 1.5
C_Spell.GetSpellCooldown = function()
	local now = GetTime()
	local on = now < gcdStart + gcdLen
	local st, du = on and gcdStart or 0, on and gcdLen or 0
	if fight then st, du = __sim.secret("start"), __sim.secret("duration") end
	return { startTime = st, duration = du, isEnabled = true, isActive = on, isOnGCD = on, modRate = 1 }
end
local SEARING, BOLT = 3599, 403
GetSpellBaseCooldown = function(id) if id == SEARING then return 0, 1000 end return 0, 1500 end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:ReadyReminderSetShow("earthshock", "ready")
SP:UpdateReadyReminders(); __sim.advance(0.3)
local f = SP.readyReminderFrames.earthshock
if not (f and f:IsShown()) then C_Spell.GetSpellCooldown, GetSpellBaseCooldown = realGet, realBase skip("no Earth Shock icon here") end
local opt = SP.options.args.fluffy.args.readyreminders_section.args.showGCD
opt.set(nil, true)

local function len()
	local g = f.gcdSwipe
	if not g then return nil end
	local s, ms = g:GetCooldownTimes()
	g:Clear()
	if not s or s == 0 or not ms or ms == 0 then return nil end
	return ms / 1000
end
local function ev(event, id, gcd)
	if gcd then gcdStart, gcdLen = GetTime(), gcd end
	W.fireEvent(event, "player", "Cast-1", id)
	return len()
end

checkEq("out of a fight: an instant cast, the game's 1.0 s", ev("UNIT_SPELLCAST_SUCCEEDED", SEARING, 1.0), 1.0)
gcdStart = -100
checkEq("out of a fight: none running, nothing drawn", ev("UNIT_SPELLCAST_SUCCEEDED", SEARING), nil)
fight = true
__sim.setCombat(true)
checkEq("in a fight (numbers hidden): Lightning Bolt's cast starts its own 1.5 s", ev("UNIT_SPELLCAST_START", BOLT), 1.5)
checkEq("in a fight: Lightning Bolt going off draws no second sweep", ev("UNIT_SPELLCAST_SUCCEEDED", BOLT), nil)
checkEq("in a fight: an instant totem's own 1.0 s", ev("UNIT_SPELLCAST_SUCCEEDED", SEARING), 1.0)
__sim.setCombat(false)
fight = false

opt.set(nil, false)
C_Spell.GetSpellCooldown, GetSpellBaseCooldown = realGet, realBase
SP:ReadyReminderResetIcon("earthshock"); SP:ReadyReminderSetSpell("earthshock", false)
SP:UpdateReadyReminders()
finish()
