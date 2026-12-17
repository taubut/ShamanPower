-- client: both
-- (3.0.9.24, Darpriper on Discord: "Sometimes I still forget my keybinds") Ready Reminders: each icon's Appearance has
-- Show Keybind (off to start): the key its spell has on your action bars, top right, read as the totem bar reads its
-- keys (the core's scan, its exact pass). It follows the bars and bindings; Copy Show Keybind To All Icons.
local SP = ShamanPower
if not (SP.ReadyReminderSetIconOpt and SP.UpdateButtonKeybindText and SP.ScanActionBarKeybindsPass) then skip("no Ready Reminders here") end
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:UpdateReadyReminders(); __sim.advance(0.2)
local f = SP.readyReminderFrames.earthshock
check("Earth Shock's icon", f ~= nil)
if not f then finish() return end
local name = SPCompat.SpellName(8042) or "Earth Shock"

-- the action bars as the scan reads them
local bars = { [name] = "SHIFT-1" }
local realPass = SP.ScanActionBarKeybindsPass
SP.ScanActionBarKeybindsPass = function() local t = {}; for k, v in pairs(bars) do t[k] = v end; return t end
local function shown() return f.keyText ~= nil and f.keyText:IsShown() and f.keyText:GetText() end

SP:UpdateButtonKeybindText(); __sim.advance(0.1)
check("off to start: no key", not shown())

SP:ReadyReminderSetIconOpt("earthshock", "showKeybind", true)
__sim.advance(0.1)
checkEq("on: its key, short", shown(), "S-1")
check("from the exact pass (ShamanPower's own macros passed over)", SP.actionBarExactKeybinds ~= nil)
local p, rel, rp = f.keyText:GetPoint(1)
check("top right of the icon", p == "TOPRIGHT" and rel == f and rp == "TOPRIGHT", tostring(p) .. " " .. tostring(rp))

-- a new key on the bars: the scan after it
bars[name] = "CTRL-3"
SP:UpdateButtonKeybindText(); __sim.advance(0.1)
checkEq("a new key: shown", shown(), "C-3")
bars[name] = nil
SP:UpdateButtonKeybindText(); __sim.advance(0.1)
check("off the bars: no key", not shown())
bars[name] = "F"

-- (3.0.9.24, the owner 12-17: "keybind color and size please? its very small") Keybind Size and Keybind Color, its
-- menu's, while Show Keybind is on; unset: as it always was (a quarter of the icon, light gray)
SP:UpdateButtonKeybindText(); __sim.advance(0.1)   -- (F on the bars again)
checkEq("its key back on the bars: shown", shown(), "F")
local function size() local _, h = f.keyText:GetFont() return h and math.floor(h + 0.5) end
local auto = SP.ReadyKeybindAutoSize(f.entry)
checkEq("unset: its size as before (a quarter of the icon)", size(), auto)
local r0, g0, b0 = f.keyText:GetTextColor()
check("unset: light gray as before", math.abs(r0 - 0.9) < 0.01 and math.abs(g0 - 0.9) < 0.01 and math.abs(b0 - 0.9) < 0.01)
SP:ReadyReminderSetIconOpt("earthshock", "keySize", 22)
__sim.advance(0.1)
checkEq("Keybind Size 22: the key at 22", size(), 22)
SP:ReadyReminderSetIconOpt("earthshock", "keyColor", { r = 1, g = 0.82, b = 0 })
__sim.advance(0.1)
local r1, g1, b1 = f.keyText:GetTextColor()
check("Keybind Color gold: the key in gold", math.abs(r1 - 1) < 0.01 and math.abs(g1 - 0.82) < 0.01 and b1 < 0.01)
checkEq("and still its key", shown(), "F")

-- Copy Show Keybind To All Icons: its size and color go with it
SP:ReadyReminderCopyGroup("earthshock", { "showKeybind", "keySize", "keyColor" })
checkEq("copied to Frost Shock", SP:ReadyReminderIconOpt("frostshock", "showKeybind"), true)
checkEq("its Keybind Size too", SP:ReadyReminderIconOpt("frostshock", "keySize"), 22)
SP:ReadyReminderSetIconOpt("earthshock", "keySize", nil)
SP:ReadyReminderSetIconOpt("earthshock", "keyColor", nil)
__sim.advance(0.1)
checkEq("unset again: back to before", size(), auto)
for _, e in ipairs(SP.ReadyReminderSpells) do
	SP:ReadyReminderSetIconOpt(e.key, "keySize", nil)
	SP:ReadyReminderSetIconOpt(e.key, "keyColor", nil)
end

-- off again
SP:ReadyReminderSetIconOpt("earthshock", "showKeybind", nil)
SP:UpdateButtonKeybindText(); __sim.advance(0.1)
check("off: no key", not shown())

-- (3.0.9.24, the owner: "SHOW KEYBINDS ON ALL READY REMINDERS THAT HAVE A KEYBIND ASSOCIATED WITH THEM") every icon you
-- press something for offers it; a buff on you and the Weapon Set you hold do not
local byKey = {}
for _, e in ipairs(SP.ReadyReminderSpells) do byKey[e.key] = e end
for _, k in ipairs({ "earthshock", "shocks", "shield", "imbue", "recall" }) do
	if byKey[k] then check("offered: " .. k, SP.ReadyHasKeybind(byKey[k]) == true) end
end
for _, k in ipairs({ "clearcasting", "maelstrom", "weaponset", "elementaldevastation" }) do
	if byKey[k] then check("not offered (nothing to press): " .. k, SP.ReadyHasKeybind(byKey[k]) == false) end
end

-- Combined Shocks: the key of the shock it shows now
local shockNames = { earthshock = name, flameshock = SPCompat.SpellName(8050) or "Flame Shock", frostshock = SPCompat.SpellName(8056) or "Frost Shock" }
bars = { [shockNames.earthshock] = "1", [shockNames.flameshock] = "2", [shockNames.frostshock] = "3" }
local SHORT = { ["1"] = "1", ["2"] = "2", ["3"] = "3" }
SP:ReadyReminderSetSpell("shocks", true)
SP:UpdateReadyReminders(); __sim.advance(0.2)
local sf = SP.readyReminderFrames.shocks
if sf then
	SP:ReadyReminderSetIconOpt("shocks", "showKeybind", true)
	SP:UpdateButtonKeybindText(); __sim.advance(0.1)
	local cur = sf.cycKeys and sf.cycKeys[sf.cycIdx or 1] or "earthshock"
	local got = sf.keyText and sf.keyText:IsShown() and sf.keyText:GetText()
	checkEq("Combined Shocks: the key of the shock it shows (" .. cur .. ")", got, SHORT[bars[shockNames[cur]]])
	SP:ReadyReminderSetIconOpt("shocks", "showKeybind", nil)
end
SP:ReadyReminderSetSpell("shocks", false)

-- Shield and Weapon Imbue: the key of the spell each shows
for _, k in ipairs({ "shield", "imbue" }) do
	SP:ReadyReminderSetSpell(k, true)
	SP:UpdateReadyReminders(); __sim.advance(0.2)
	local kf = SP.readyReminderFrames[k]
	if kf then
		local spellName = SP.ReadyReminderKeyName and SP.ReadyReminderKeyName(kf.entry, kf)
		check(k .. ": a spell to look its key up by", type(spellName) == "string", tostring(spellName))
		if type(spellName) == "string" then
			bars = { [spellName] = "CTRL-5" }
			SP:ReadyReminderSetIconOpt(k, "showKeybind", true)
			SP:UpdateButtonKeybindText(); __sim.advance(0.1)
			checkEq(k .. ": its key", kf.keyText and kf.keyText:IsShown() and kf.keyText:GetText(), "C-5")
			SP:ReadyReminderSetIconOpt(k, "showKeybind", nil)
		end
	end
	SP:ReadyReminderSetSpell(k, false)
end

SP.ScanActionBarKeybindsPass = realPass
for _, e in ipairs(SP.ReadyReminderSpells) do SP:ReadyReminderSetIconOpt(e.key, "showKeybind", nil) end
SP:ReadyReminderSetSpell("earthshock", false)
SP:UpdateReadyReminders()
finish()
