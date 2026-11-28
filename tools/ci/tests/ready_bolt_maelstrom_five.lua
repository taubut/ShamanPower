-- client: forever
-- (3.0.9.20, Miklo on Discord 11-21: "I only want the yellow glow to appear when Lightning Bolt is instantly castable due
-- to the proc") Lightning Bolt's Only At 5 Maelstrom Stacks (its When Ready menu, off to start; WoW: Forever, where
-- Maelstrom Weapon speeds only Lightning Bolt). On: the icon's own glow and pulse stay off and its Effect hangs on a bar
-- the game shows only from 5 stacks (in a fight too: nothing hidden is read). Off: as always. Not on Chain Lightning.
local SP = ShamanPower
local W = __sim.W
local e, cl
for _, x in ipairs(SP.ReadyReminderSpells or {}) do
	if x.key == "lightningbolt" then e = x elseif x.key == "chainlightning" then cl = x end
end
check("Lightning Bolt is in the list", e ~= nil)
if not e then finish() return end
local keepKnown = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 403 or id == 408498 then return true end return keepKnown(id) end
W.fireEvent("SPELLS_CHANGED")
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("lightningbolt", true)
SP:ReadyReminderSetIconOpt("lightningbolt", "readyEffect", "glow")
local function pass() SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders(); __sim.advance(0.3) end
pass()
local f = SP.readyReminderFrames.lightningbolt
check("its icon", f ~= nil and f:IsShown())
if not f then finish() return end

-- off (as always): its own glow, no game part
check("off to start", SP:ReadyReminderIconOpt("lightningbolt", "mwFive") ~= true)
check("off: its own glow plays (always ready)", f.glowShown == true)
check("off: no game part", f.spBolt == nil)

-- on
SP:ReadyReminderSetIconOpt("lightningbolt", "mwFive", true)
pass()
local B = f.spBolt
check("on: its own glow stays off", not f.glowShown)
check("on: the game's part is built", B ~= nil and B.c ~= nil and B.bar ~= nil)
if B and B.bar then
	local kids = { B.bar:GetChildren() }
	check("on: its Effect is drawn on the game's 5-stack bar", #kids >= 1)
	check("shown while the icon would play its Effect", B.holder:GetAlpha() == 1)
	__sim.auraApplications(4)
	check("4 stacks: the game hides it", not B.bar:IsShown())
	__sim.auraApplications(5)
	check("5 stacks: the game shows it", B.bar:IsShown())
	__sim.auraApplications(0)
	-- the icon's Effect switched to none: nothing shows
	SP:ReadyReminderSetIconOpt("lightningbolt", "readyEffect", "none")
	pass()
	check("Effect None: nothing at 5 either", f.spBolt == nil or f.spBolt.holder:GetAlpha() == 0)
	SP:ReadyReminderSetIconOpt("lightningbolt", "readyEffect", "glow")
	pass()
end

-- the menu: When Ready > Only At 5 Maelstrom Stacks, on Lightning Bolt only
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = SP.ReadyIconsRow and SP.ReadyIconsRow.def.menu({ key = "lightningbolt" })
local wr = sub(menu, "When Ready")
check("Lightning Bolt: When Ready > Only At 5 Maelstrom Stacks", wr and wr.sub and sub(wr.sub(), "Only At 5 Maelstrom Stacks") ~= nil)
if cl then
	local cmenu = SP.ReadyIconsRow.def.menu({ key = "chainlightning" })
	local cwr = sub(cmenu, "When Ready")
	check("Chain Lightning: not offered (Maelstrom speeds only Lightning Bolt here)", cwr and cwr.sub and sub(cwr.sub(), "Only At 5 Maelstrom Stacks") == nil)
end

-- off again: as always
SP:ReadyReminderSetIconOpt("lightningbolt", "mwFive", nil)
pass()
check("off again: the game part gone", f.spBolt == nil)
check("off again: its own glow back", f.glowShown == true)

SPCompat.KnowsSpellID = keepKnown
SP:ReadyReminderResetIcon("lightningbolt")
SP:ReadyReminderSetSpell("lightningbolt", false)
W.fireEvent("SPELLS_CHANGED")
finish()
