-- client: both
-- (3.0.9.20) Ready Reminders > Grid, every spell hidden (all under Not Shown), then the first spell clicked
-- on: it moves up into the shown group at once. Before, its place in the list didn't change (the first spell
-- first either way), so the row only repainted it: it lit up but stayed under Not Shown until the page was
-- opened again (Abaddon's report, 11-21). The row is laid out again when an item changes group, not only
-- when the order changes (IconRow ListChanged).
local SP = ShamanPower
local RR = ShamanPower_ReadyReminders
if not (RR and SP.ReadyIconsRow and SP.ReadyReminderSetSpell and ShamanPowerConfig) then skip("no Ready Reminders row") end
local Row = SP.ReadyIconsRow
local keepArrange, keepSpells = RR.arrange, {}
for k, v in pairs(RR.spells or {}) do keepSpells[k] = v end

RR.arrange = "grid"
ShamanPowerConfig:Open({ "fluffy", "readyreminders_section" })
__sim.advance(0.3)
local function settle()
	Row:OnSettingsChanged()   -- (what the page's settings watch does after each change)
	__sim.advance(0.3)
end
local function where(key)
	for i, it in ipairs(Row.list) do if it.key == key then return i, Row.def.group(it), Row.slotY and Row.slotY[i] end end
end

-- every spell hidden
for _, it in ipairs(Row.list) do
	if Row.def.shown(it) then SP:ReadyReminderSetSpell(it.key, false) end
end
settle()
-- (3.0.9.26, A155: the ones not shown sit under the grid as a SPELLS line then a TOTEMS line; NOT SHOWN before)
local first, second = Row.list[1], Row.list[2]
check("the row has spells", first ~= nil and second ~= nil)
local _, g1 = where(first.key)
checkEq("all hidden: the first spell is under Spells (not shown)", g1, "spells")

-- the first spell clicked on (the row's own click)
Row.def.toggle(first)
settle()
local i1, ga, y1 = where(first.key)
local _, gb, y2 = where(second.key)
checkEq("shown: it's first in the list", i1, 1)
check("shown: in the shown group, not the Spells line", ga ~= "spells", tostring(ga))
checkEq("the next spell stays on the Spells line", gb, "spells")
check("drawn on a line of its own, above the Spells line", y1 ~= nil and y2 ~= nil and y1 < y2, tostring(y1) .. " / " .. tostring(y2))

-- put back
for k in pairs(RR.spells or {}) do RR.spells[k] = nil end
for k, v in pairs(keepSpells) do RR.spells[k] = v end
RR.arrange = keepArrange
if ShamanPowerConfig.Close then ShamanPowerConfig:Close() elseif ShamanPowerConfigFrame then ShamanPowerConfigFrame:Hide() end
__sim.advance(0.2)
finish()
