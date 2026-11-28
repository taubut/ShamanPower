-- client: both
-- (3.0.9.20, Abaddon on Discord 11-21, with a video: "the CD reminder row will grow sideways when it should be anchored
-- to the center and expand accordingly") Ready Reminders > Rows: each row's Anchor (its right-click menu): the end that
-- stays put while its icons come and go. Left (a moved row, as always), Center (it grows both ways from its middle),
-- Right; a column's Top / Center / Bottom. Picking one doesn't move the row.
local SP = ShamanPower
if not (SP.ReadyRowSetGrow and SP.SetReadyRemindersEnabled) then
	check("each row has an Anchor", false)
	finish() return
end
local sv = ShamanPower_ReadyReminders
local was = { rows = sv.rows, arrange = sv.arrange }
local KEYS = { "earthshock", "flameshock", "frostshock" }
SP:SetReadyRemindersEnabled(true)
for _, k in ipairs(KEYS) do SP:ReadyReminderSetSpell(k, true); SP:ReadyReminderSetShow(k, "always_bright") end
sv.arrange = "rows"
sv.rows = { { name = "Row 1", spells = { "earthshock", "flameshock", "frostshock" }, spacing = 8, direction = "row",
	pos = { point = "TOPLEFT", x = 600, y = -500 } } }   -- (a row moved in Unlock UI: saved by its top left)
local function pass() SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders(); __sim.advance(0.3) end
pass()
local a = _G.ShamanPowerReadyRow1
check("the row's box", a ~= nil)
if not a then finish() return end
local function cx() return (a:GetLeft() + a:GetRight()) / 2 end
local function cy() return (a:GetTop() + a:GetBottom()) / 2 end
local function near(p, q) return math.abs(p - q) < 0.6 end
local function frost(on) SP:ReadyReminderSetSpell("frostshock", on); pass() end

-- unset (as always): a moved row holds its left edge
checkEq("a moved row: Left, as always", SP:ReadyRowGrow(1), "start")
local L = a:GetLeft()
frost(false)
check("as always: one icon fewer, the left edge stays", near(a:GetLeft(), L))
frost(true)

-- Center: the row doesn't jump, then grows both ways from its middle
local c0 = cx()
SP:ReadyRowSetGrow(1, "center"); pass()
checkEq("Center picked", SP:ReadyRowGrow(1), "center")
check("picking it doesn't move the row", near(cx(), c0), tostring(cx()) .. " vs " .. tostring(c0))
local w3 = a:GetWidth()
frost(false)
check("Center: one icon fewer, the middle stays", near(cx(), c0), tostring(cx()) .. " vs " .. tostring(c0))
check("Center: and it got narrower", a:GetWidth() < w3 - 1)
frost(true)
check("Center: back to three, the middle still there", near(cx(), c0))

-- Right: the right edge stays
SP:ReadyRowSetGrow(1, "end"); pass()
local R0 = a:GetRight()
frost(false)
check("Right: one icon fewer, the right edge stays", near(a:GetRight(), R0))
frost(true)

-- a column with Center: the vertical middle stays
SP:ReadyRowSetGrow(1, "center")
SP:ReadyRowSet(1, "direction", "column"); pass()
local y0 = cy()
frost(false)
check("a column, Center: one icon fewer, the middle stays", near(cy(), y0), tostring(cy()) .. " vs " .. tostring(y0))
frost(true)

-- the row's menu: Anchor, in the row's words
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local function labels(items) local t = {} for _, it in ipairs(items or {}) do t[#t + 1] = it.text end return table.concat(t, ",") end
local menu = SP.ReadyIconsRow and SP.ReadyIconsRow.def.menu({ empty = true, row = 1 })
local an = sub(menu, "Anchor")
check("the row's menu: Anchor", an ~= nil)
if an then checkEq("a column's choices", labels(an.sub()), "Top,Center,Bottom") end
SP:ReadyRowSet(1, "direction", "row"); pass()
menu = SP.ReadyIconsRow.def.menu({ empty = true, row = 1 })
an = sub(menu, "Anchor")
if an then checkEq("a row's choices", labels(an.sub()), "Left,Center,Right") end

-- a row never moved: as always (it sits by the top middle of the screen)
sv.rows[1].pos, sv.rows[1].grow = nil, nil
pass()
checkEq("a row never moved: Center, as always", SP:ReadyRowGrow(1), "center")

sv.rows, sv.arrange = was.rows, was.arrange
for _, k in ipairs(KEYS) do SP:ReadyReminderSetShow(k, nil); SP:ReadyReminderSetSpell(k, false) end
SP:UpdateAllReadyReminderAppearance()
finish()
