-- client: both
-- (3.0.9.24, Darth Whispers on Discord: "add elemental devastation like we have improved stormstrike with ready
-- reminders") Elemental Devastation (buff 30165, 10 s, from the Elemental talent 30160) as a Ready Reminder that shows
-- while the buff is on you, as Clearcasting does. WoW: Forever only, off to start, after every older spell (no
-- default spot taken from anything else).
local SP = ShamanPower
local W = __sim.W
local e, rowAfter
for _, x in ipairs(SP.ReadyReminderSpells or {}) do
	if x.key == "elementaldevastation" then e = x
	elseif e and not (x.besideShield or x.proc or x.shield or x.custom or x.races or x.combo or x.totem) then rowAfter = x.key end   -- (3.0.9.26: the totems' row is their own)
end
check("Elemental Devastation is in the catalog", e ~= nil and e.proc ~= nil)
check("after every older spell: nothing after it joins the spells' row", rowAfter == nil, tostring(rowAfter))
checkEq("its buff", e and e.proc.buff, 30165)
check("off to start", e and e.def == false)
if not SPCompat.FOREVER then
	check("Anniversary: not usable (WoW: Forever only)", not SP.ReadyReminderUsable(e))
	finish()
end
check("usable on Forever", SP.ReadyReminderUsable(e))

local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 30160 then return true end return KN(id) end
W.fireEvent("SPELLS_CHANGED")
check("learned with the talent", SP.ReadyReminderKnown(e))
local up = false
local get = C_UnitAuras.GetPlayerAuraBySpellID
C_UnitAuras.GetPlayerAuraBySpellID = function(id)
	if id == 30165 then return up and { spellId = 30165, applications = 0, expirationTime = GetTime() + 10, duration = 10 } or nil end
	return get and get(id)
end
local function pass() W.fireEvent("UNIT_AURA", "player", {}); SP:UpdateReadyReminders(); __sim.advance(0.3) end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("elementaldevastation", true)
pass()
local f = SP.readyReminderFrames.elementaldevastation
check("its reminder frame is made", f ~= nil)
check("no buff, out of a fight: hidden", f and not f:IsShown())
check("the game's parts built", f and SP.ReadyProcs.Diag(f):find("built=true", 1, true) ~= nil)
up = true; pass()
check("the buff on you: shown", f and f:IsShown())
up = false; pass()
check("gone: hidden", f and not f:IsShown())
__sim.setCombat(true); pass()
check("in a fight: on screen (the game draws the buff)", f and f:IsShown())
__sim.setCombat(false); pass()
check("after the fight, no buff: hidden again", f and not f:IsShown())

-- its right-click menu is the Clearcasting kind (When It Procs, no cooldown rows)
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and (ns.CustomRows.readyIcons or ns.CustomRows.readySpells)
if row and row.def and row.def.menu then
	local items = row.def.menu({ key = "elementaldevastation", name = e.name, entry = e }) or {}
	local texts = {}
	for _, it in ipairs(items) do if it.text then texts[it.text] = true end end
	check("its menu has When It Procs", texts["When It Procs"] == true)
end

C_UnitAuras.GetPlayerAuraBySpellID = get
SPCompat.KnowsSpellID = KN
SP:ReadyReminderResetIcon("elementaldevastation")
SP:ReadyReminderSetSpell("elementaldevastation", false)
W.fireEvent("SPELLS_CHANGED")
finish()
