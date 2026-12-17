-- client: both
-- (3.0.9.24, the owner: "yes ROWS" and "add it to a row automatically and let them drag it") A new player's Ready
-- Reminders start in Rows, with one row of the spells that are on. A reminder turned on that is on no row goes on
-- the end of the last row, so it shows; dragged to another row, it stays there.
local SP = ShamanPower
local sv = ShamanPower_ReadyReminders
SP:SetReadyRemindersEnabled(true)   -- (off by default on Anniversary)
SP:UpdateReadyReminders(); __sim.advance(1.5)
checkEq("a new player starts in Rows", sv.arrange, "rows")
check("Row 1 is built", type(sv.rows) == "table" and #sv.rows >= 1 and #sv.rows[1].spells > 0,
	tostring(type(sv.rows) == "table" and sv.rows[1] and #sv.rows[1].spells))
local first = sv.rows and sv.rows[1] and sv.rows[1].spells[1]
local f = first and SP.readyReminderFrames[first]
if f then
	local _, rel = f:GetPoint(1)
	check("its first icon sits on Row 1", rel ~= nil and rel.GetName and rel:GetName() == "ShamanPowerReadyRow1",
		tostring(rel and rel.GetName and rel:GetName()))
end
local function count(key)
	local n, at = 0, nil
	for i, r in ipairs(sv.rows) do for _, k in ipairs(r.spells) do if k == key then n = n + 1; at = i end end end
	return n, at
end
check("Shield is off to start, on no row", not SP.ReadyReminderOn({ key = "shield", def = false }) and count("shield") == 0)
SP:ReadyReminderSetSpell("shield", true)
SP:UpdateReadyReminders(); __sim.advance(1.5)
local last = sv.rows[#sv.rows].spells
checkEq("turned on: it goes on the end of the last row", last[#last], "shield")
local sf = SP.readyReminderFrames.shield
check("and it shows (no shield on you)", sf ~= nil and sf:IsShown())
SP:ReadyReminderSetSpell("shield", false)
SP:ReadyReminderSetSpell("shield", true)
checkEq("off and on again: still on one row, once", (count("shield")), 1)
local two = SP:ReadyRowAdd()
SP:ReadyRowPlace("shield", two, 1)
SP:ReadyReminderSetSpell("shield", false)
SP:ReadyReminderSetSpell("shield", true)
local n, at = count("shield")
check("dragged to Row 2: it stays there when turned off and on", n == 1 and at == two, n .. " on row " .. tostring(at))
SP:UpdateReadyReminders(); __sim.advance(1.5)
local _, rel = sf:GetPoint(1)
check("and sits on Row 2", rel ~= nil and rel.GetName and rel:GetName() == "ShamanPowerReadyRow" .. two,
	tostring(rel and rel.GetName and rel:GetName()))
finish()
