-- client: forever
-- (3.0.9.26, isak on Discord 12-09, Maxter_ and Lapa 12-23) With Set Up The Cooldown Manager on, ShamanPower hid WoW's
-- own Maelstrom Weapon icon even with Ready Reminders' Maelstrom Weapon reminder off, so nothing showed Maelstrom
-- Weapon anywhere. It is hidden only while that reminder is on (ShamanPower shows it there), and it follows the
-- reminder and Ready Reminders being turned on or off. Other icons are never touched.
local SP = ShamanPower
if not (SP.BindShieldGoneHooks and SP.ReadyReminderSetSpell and SP.SetReadyRemindersEnabled and SP.ReadyRemindersEnabled and SP.opt) then
	skip("no Shield Charges hook or Ready Reminders here")
end
-- the game's Cooldown Manager items (their methods as Blizzard_CooldownViewer has them): Maelstrom Weapon, another buff
local function item(id)
	local it = { id = id, a = 1 }
	function it:GetCooldownID() return self.id end
	function it:TriggerAuraAppliedAlert() end
	function it:TriggerAuraRemovedAlert() end
	function it:OnAuraInstanceInfoSet() end
	function it:SetAlpha(v) self.a = v end
	return it
end
local mw, other = item(200560), item(999)
local viewer = { itemFramePool = { EnumerateActive = function() return pairs({ [mw] = true, [other] = true }) end } }
function viewer:RefreshLayout() end
local CV, BV = C_CooldownViewer, _G.BuffIconCooldownViewer
C_CooldownViewer = { GetCooldownViewerCooldownInfo = function(id)
	if id == 200560 then return { spellID = 408498, linkedSpellIDs = { 408505 } } end
	if id == 999 then return { spellID = 1234 } end
end }
_G.BuffIconCooldownViewer = viewer
local e
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "maelstrom" then e = x end end
local keep = { hide = SP.opt.cdmHideShieldIcon, rr = SP.ReadyRemindersEnabled(), mw = e and SP.ReadyReminderOn(e) }

SP.opt.cdmHideShieldIcon = true
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("maelstrom", false)
__sim.advance(0.1)
SP.BindShieldGoneHooks()
checkEq("the Maelstrom Weapon reminder off: WoW's Maelstrom icon shows", mw.a, 1)
checkEq("another buff's icon: untouched", other.a, 1)
SP:ReadyReminderSetSpell("maelstrom", true); __sim.advance(0.1)
checkEq("the reminder turned on: WoW's Maelstrom icon hidden (Ready Reminders shows it)", mw.a, 0)
SP:SetReadyRemindersEnabled(false); __sim.advance(0.1)
checkEq("Ready Reminders turned off: WoW's Maelstrom icon back", mw.a, 1)
SP:SetReadyRemindersEnabled(true); __sim.advance(0.1)
checkEq("Ready Reminders back on: hidden again", mw.a, 0)
SP.opt.cdmHideShieldIcon = false; SP.BindShieldGoneHooks()
checkEq("Set Up The Cooldown Manager off: shown (as before)", mw.a, 1)

-- put back
SP.opt.cdmHideShieldIcon = keep.hide
SP:ReadyReminderSetSpell("maelstrom", keep.mw and true or false)
SP:SetReadyRemindersEnabled(keep.rr)
C_CooldownViewer, _G.BuffIconCooldownViewer = CV, BV
__sim.advance(0.1)
finish()
