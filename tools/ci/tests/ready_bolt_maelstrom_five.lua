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
	-- (3.0.9.23) the game locks the Effect on its aura button: no error, and the 5-stack part still shows and hides
	local fx = B.fx and B.fx[1]
	check("its Effect is kept for switching", fx ~= nil)
	if fx then
		local was = rawget(fx, "SetAlpha")
		fx.SetAlpha = function() error("calling 'SetAlpha' on bad self (Attempt to access forbidden object from code tainted by an AddOn)") end
		local ok, err = pcall(SP.ReadyStacks.Bolt.Shown, f, false)
		check("locked Effect: no error", ok, tostring(err))
		check("locked Effect: the part still hides", B.holder:GetAlpha() == 0)
		ok, err = pcall(SP.ReadyStacks.Bolt.Shown, f, true)
		check("locked Effect: still no error", ok, tostring(err))
		check("locked Effect: the part still shows", B.holder:GetAlpha() == 1)
		fx.SetAlpha = was
	end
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

-- (3.0.9.22) Only Show At 5 Maelstrom Stacks: the icon itself only at 5 (its copy on the game's 5-stack bar)
check("Hide Until 5: off to start", SP:ReadyReminderIconOpt("lightningbolt", "mwHide") ~= true and f.icon:IsShown())
check("Hide Until 5: in the When Ready menu", wr and wr.sub and sub(wr.sub(), "Only Show At 5 Maelstrom Stacks") ~= nil)
SP:ReadyReminderSetIconOpt("lightningbolt", "mwHide", true)
pass()
local H = f.spBolt
check("Hide Until 5: its own icon steps aside", not f.icon:IsShown() and not f.border:IsShown())
check("Hide Until 5: the game's part is built", H ~= nil and H.bar ~= nil and H.hides == true)
if H and H.bar then
	check("Hide Until 5: the copy is always drawn (its Effect apart)", H.holder:GetAlpha() == 1)
	__sim.auraApplications(4)
	check("Hide Until 5: 4 stacks, nothing", not H.bar:IsShown())
	__sim.auraApplications(5)
	check("Hide Until 5: 5 stacks, the icon", H.bar:IsShown())
	__sim.auraApplications(0)
	SP:ReadyReminderSetIconOpt("lightningbolt", "readyEffect", "none")
	pass()
	check("Hide Until 5 with Effect None: the icon still drawn", f.spBolt and f.spBolt.holder:GetAlpha() == 1)
	SP:ReadyReminderSetIconOpt("lightningbolt", "readyEffect", "glow")
	pass()
end
SP:ReadyReminderSetIconOpt("lightningbolt", "mwHide", nil)
pass()
check("Hide Until 5 off: its icon back", f.icon:IsShown() and f.spBolt == nil)

SPCompat.KnowsSpellID = keepKnown
SP:ReadyReminderResetIcon("lightningbolt")
SP:ReadyReminderSetSpell("lightningbolt", false)
W.fireEvent("SPELLS_CHANGED")
finish()
