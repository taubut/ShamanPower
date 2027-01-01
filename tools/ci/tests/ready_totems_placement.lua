-- client: both
-- (3.0.9.26, the owner's picks on A154 / A155) Totems in Ready Reminders in every Placement. Rows: under the rows, the ones on no
-- row are two lines, SPELLS then TOTEMS (no "NOT ON A ROW"); drag or click a totem onto a row as a spell. Free: a SPELLS line
-- and a TOTEMS line, each one shown on its own spot (Unlock UI boxes it). Grid: the totems that are on fill the grid as the
-- spells do; under it the ones not shown, a SPELLS line then a TOTEMS line, and the caption says so.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
local T = SP.ReadyTotems
if not (T and SP.ReadyIconsRow) then skip("no totems or no settings page here") end
local rows = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns.CustomRows
local Row, Unplaced = SP.ReadyIconsRow, rows and rows.readyUnplaced
check("the rows are there", Row ~= nil and Unplaced ~= nil)
local sv = ShamanPower_ReadyReminders
local keep = { arrange = sv.arrange, rows = sv.rows }
SP:SetReadyRemindersEnabled(true)

local magma
for _, e in ipairs(T.list) do
	if e.totem.element == 2 and SP.ReadyReminderUsable(e) and SP.ReadyReminderKnown(e) then magma = magma or e end
end
if not magma then skip("no fire totem known here") end
local function list(r)
	local out = {}
	r.def.list(out)
	return out
end
-- the groups as they run down the list: no group may come back after another (each is one line or a run of lines)
local function runs(r, out)
	local seq, seen, again = {}, {}, false
	local last
	for _, e in ipairs(out) do
		local g = r.def.group and r.def.group(e)
		if g ~= last then
			if seen[g] then again = true end
			seen[g] = true
			seq[#seq + 1] = tostring(g)
			last = g
		end
	end
	return table.concat(seq, ","), again
end
local function labelOf(key)
	local h = CreateFrame("Frame")
	Row.def.groupLabel(h, key)
	return h.text and h.text:GetText()
end
checkEq("the line names: SPELLS", labelOf("spells"), "SPELLS")
checkEq("the line names: TOTEMS", labelOf("totems"), "TOTEMS")

-- Rows
local opt = SP.options.args.fluffy.args.readyreminders_section.args.arrange
opt.set(nil, "rows")
SP:UpdateReadyReminders()
local un = list(Unplaced)
local seq, again = runs(Unplaced, un)
check("Rows: on no row, SPELLS then TOTEMS", seq == "spells,totems" and not again, seq)
local cap = type(Unplaced.def.caption) == "function" and Unplaced.def.caption() or Unplaced.def.caption
checkEq("Rows: their caption", cap, "These spells and totems are on no row, so they are off your screen. |cff3FA9F5DRAG|r one onto a row, or |cff3FA9F5CLICK|r it to put it on the last row. |cff3FA9F5RIGHT-CLICK|r it for its settings.")
local rowsCap = Row.def.caption()
check("Rows: the page's caption names Spells and Totems, never Not On A Row", rowsCap:find("down to Spells or Totems below", 1, true) ~= nil
	and not rowsCap:find("Not On A Row", 1, true))
local inUn = false
for _, e in ipairs(un) do if e == magma then inUn = true end end
check("Rows: Magma under TOTEMS to start (off, on no row)", inUn and Unplaced.def.group(magma) == "totems")
-- a click: on the last row, and on
Unplaced.def.toggle(magma)
check("a click: Magma on", SP.ReadyReminderOn(magma))
local ri = SP:ReadyRowOf(magma.key)
checkEq("a click: on the last row", ri, #SP:ReadyRows())
un = list(Unplaced)
inUn = false
for _, e in ipairs(un) do if e == magma then inUn = true end end
check("and off the TOTEMS line", not inUn)
local main = list(Row)
local onRow = false
for _, e in ipairs(main) do if e == magma then onRow = true end end
check("on the row's line, as a spell", onRow)
-- On Row in its menu: Not On A Row when on none
local function onRowValue()
	for _, it in ipairs(Row.def.menu({ key = magma.key })) do if it.text == "On Row" then return (it.value()) end end
end
SP:ReadyRowRemove(magma.key)
checkEq("On Row: Not On A Row when on none", onRowValue(), "Not On A Row")
SP:ReadyRowPlace(magma.key, 1, nil)
-- on screen: on its row
local mslot, mid = SP.ElementToSlot[2], magma.ids[1]
A.totems[mslot] = { GetSpellInfo(mid), GetTime(), 60, nil, mid }
W.fireEvent("PLAYER_TOTEM_UPDATE", mslot)
SP:InvalidateTotemInfo(); SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
local f = SP.readyReminderFrames[magma.key]
check("Rows: Magma down, on screen", f and f:IsShown())
local _, rel = f:GetPoint(1)
check("Rows: on its row's block", rel == _G["ShamanPowerReadyRow1"])
-- Magma's number Below The Icon, Show Name on: the other names on its row drop under the number's line
local mate
for _, k in ipairs(SP:ReadyRows()[1].spells) do
	local mf = SP.readyReminderFrames[k]
	if k ~= magma.key and mf and mf:IsShown() then mate = mate or k end
end
if mate then
	local mf = SP.readyReminderFrames[mate]
	SP:ReadyReminderSetIconOpt(mate, "showNames", true)
	SP:ReadyReminderSetIconOpt(magma.key, "showNames", true)
	SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "below")
	SP:ReadyReminderSetIconOpt(magma.key, "textSize", 30)
	SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
	local _, rel, _, _, y = mf.label:GetPoint(1)
	check("a neighbor's name under Magma's number line", rel == mf and y and y <= -(30 + 2), tostring(y))
	local _, mrel = f.label:GetPoint(1)
	check("Magma's own name under its number", mrel == f.count)
	SP:ReadyReminderSetIconOpt(magma.key, "textPosition", nil)
	SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
	_, rel, _, _, y = mf.label:GetPoint(1)
	check("Magma's number back in the middle: the name back under its icon", rel == mf and y == -3, tostring(y))
	-- a spell on the row with its own countdown Below The Icon, bigger than Magma's: its name stays under its own
	-- number, and the row's other names clear the taller number
	SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "below")
	SP:ReadyReminderSetIconOpt(mate, "textPosition", "below")
	SP:ReadyReminderSetIconOpt(mate, "textSize", 40)
	SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
	_, rel = mf.label:GetPoint(1)
	check("a spell's own countdown below: its name stays under its own number", rel == mf.count)
	local third
	for _, k in ipairs(SP:ReadyRows()[1].spells) do
		local tf = SP.readyReminderFrames[k]
		if k ~= magma.key and k ~= mate and tf and tf:IsShown() then third = third or tf end
	end
	if third then
		SP:ReadyReminderSetIconOpt(third.entry.key, "showNames", true)
		SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
		_, rel, _, _, y = third.label:GetPoint(1)
		check("the row's other names clear the taller number (40)", rel == third and y and y <= -(40 + 2), tostring(y))
		SP:ReadyReminderSetIconOpt(third.entry.key, "showNames", nil)
	end
	SP:ReadyReminderSetIconOpt(mate, "textPosition", nil)
	SP:ReadyReminderSetIconOpt(mate, "textSize", nil)
	-- Rows stacked by default: a second row moves down by the first row's room, and back
	local r2 = SP:ReadyRowAdd()
	local other
	for _, k in ipairs(SP:ReadyRows()[1].spells) do if k ~= magma.key and k ~= mate then other = other or k end end
	if other then SP:ReadyRowPlace(other, r2, nil) end
	SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
	local size = sv.iconSize or 48
	local base = -140 + size / 2 - (size + 12)
	local _, _, _, _, ry = _G["ShamanPowerReadyRow" .. r2]:GetPoint(1)
	local nameH = (select(2, f.label:GetFont()) or 11) + 2
	local want = base - (30 + 2) - nameH
	check("Rows: the row under Magma's row moves down by its number's and names' room", ry and math.abs(ry - want) < 0.5, tostring(ry) .. " / " .. want)
	SP:ReadyReminderSetIconOpt(magma.key, "textPosition", nil)
	SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
	_, _, _, _, ry = _G["ShamanPowerReadyRow" .. r2]:GetPoint(1)
	check("Rows: no number below: the second row exactly where it always sits", ry and math.abs(ry - base) < 0.01, tostring(ry))
	if other then SP:ReadyRowPlace(other, 1, nil) end
	SP:ReadyRowDelete(r2)
	SP:ReadyReminderSetIconOpt(mate, "showNames", nil)
	SP:ReadyReminderSetIconOpt(magma.key, "showNames", nil)
	SP:ReadyReminderSetIconOpt(magma.key, "textSize", nil)
	-- a name goes back where its own look puts it: Maelstrom Weapon's Charge Bar look, under its bar (the sim has no
	-- Maelstrom on screen: its look stubbed)
	local S = SP.ReadyStacks
	if S and S.Look then
		local realLook = S.Look
		local fake = { entry = { key = "maelstrom", stacks = {} }, countPlace = "center", label = { IsShown = function() return true end } }
		S.Look = function(e) if e == fake.entry then return "bar" end return realLook(e) end
		local spotRel, spotY = SP.ReadyNameSpot(fake)
		S.Look = realLook
		check("Maelstrom's Charge Bar look: its name's own spot under the bar", spotRel == "frame" and spotY == -(math.max(4, math.floor(48 * 0.16 + 0.5)) + 6), tostring(spotY))
	end
else
	check("a spell beside Magma on Row 1", false)
end
-- Unlock UI: its row's box
local boxes = SP:ReadyReminderMoverFrames()
check("Rows: Unlock UI boxes the rows", #boxes >= 1 and boxes[1] == _G["ShamanPowerReadyRow1"])

-- Free
opt.set(nil, "free")
SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
check("Free: no Unplaced row", #list(Unplaced) == 0)
main = list(Row)
seq, again = runs(Row, main)
check("Free: SPELLS then TOTEMS", seq == "spells,totems" and not again, seq)
checkEq("Free: the line names have their gutter", Row.def.groupLabelWidth, 98)
check("Free: Magma on screen on its own spot", f:IsShown() and select(2, f:GetPoint(1)) == UIParent)
local ownBox = false
for _, b in ipairs(SP:ReadyReminderMoverFrames()) do if b == f then ownBox = true end end
check("Free: Unlock UI boxes Magma itself", ownBox)
-- its default spot: a row of its own, under every spell's (the spells' spots are as they were)
local p, _, _, x, y = f:GetPoint(1)
check("Free: its default spot under the spells' rows", p == "CENTER" and y and y < -140, tostring(y))

-- Grid
opt.set(nil, "grid")
SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
main = list(Row)
local gridLines, offLines, magmaGroup = {}, {}, nil
for _, e in ipairs(main) do
	local g = Row.def.group(e)
	if e == magma then magmaGroup = g end
	if type(g) == "string" and g:match("^g%d+$") then gridLines[g] = true elseif g then offLines[g] = true end
end
check("Grid: Magma (on) fills into the grid", magmaGroup and magmaGroup:match("^g%d+$") ~= nil, tostring(magmaGroup))
seq = runs(Row, main)
check("Grid: under it, the ones not shown: SPELLS then TOTEMS", seq:find("spells,totems$") ~= nil, seq)
check("Grid: no NOT SHOWN line", offLines.off == nil)
check("Grid: the caption", Row.def.caption():find("Under your grid: the spells and totems that aren't shown.", 1, true) ~= nil)
check("Grid: Magma on screen in the block", f:IsShown() and select(2, f:GetPoint(1)) == _G["ShamanPowerReadyGrid"])
-- Grid with more than one line: Magma first, 2 per line, its number Below The Icon (Text Size 30), names on: the next
-- lines move down by the number's room, and the block grows; no number below: today's grid exactly
local keepCols = sv.gridColumns
sv.gridColumns = 2
local firstKey
for _, e in ipairs(SP:ReadyOrderedSpells({})) do if SP.ReadyReminderOn(e) and e ~= magma then firstKey = firstKey or e.key end end
SP:ReadyOrderMove(magma.key, firstKey)
for _, e in ipairs(SP.ReadyReminderSpells) do if SP.ReadyReminderOn(e) then SP:ReadyReminderSetIconOpt(e.key, "showNames", true) end end
SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
local function lineTops()
	local tops, n = {}, 0
	for _, e in ipairs(SP.ReadyReminderSpells) do
		local gf = SP.readyReminderFrames[e.key]
		if gf and gf:IsShown() and gf.gridAnchored == _G["ShamanPowerReadyGrid"] then tops[gf.gridY] = true end
	end
	local list = {}
	for y in pairs(tops) do list[#list + 1] = y end
	table.sort(list, function(a, b) return a > b end)
	return list
end
local plain = lineTops()
local plainH = _G["ShamanPowerReadyGrid"]:GetHeight()
check("Grid: two lines or more here", #plain >= 2, #plain)
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "below")
SP:ReadyReminderSetIconOpt(magma.key, "textSize", 30)
SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
local dropped = lineTops()
checkEq("Grid: Magma's number on the first line", f.gridY, dropped[1])
if #plain >= 2 and #dropped >= 2 then
	local room = 32 + (select(2, f.label:GetFont()) or 11) + 2   -- (the number, then the names under it)
	check("Grid: the second line moves down by the number's and names' room", math.abs((plain[2] - dropped[2]) - room) < 0.5, plain[2] .. " -> " .. dropped[2])
	check("Grid: the block grows by it", math.abs(_G["ShamanPowerReadyGrid"]:GetHeight() - plainH - room) < 0.5)
	-- nothing of line 1 lands on line 2: the lowest name on line 1 sits above line 2's icons' top... (names under the
	-- number line: drop + 1)
	for _, e in ipairs(SP.ReadyReminderSpells) do
		local gf = SP.readyReminderFrames[e.key]
		if gf and gf:IsShown() and gf.gridY == dropped[1] and gf ~= f and gf.label:IsShown() then
			local _, lrel, _, _, ly = gf.label:GetPoint(1)
			check("Grid: line 1's names under Magma's number (" .. e.key .. ")", lrel == gf and ly == -33, tostring(ly))
		end
	end
end
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", nil)
SP:ReadyReminderSetIconOpt(magma.key, "textSize", nil)
SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders()
local back = lineTops()
check("Grid: no number below: every line exactly where it was", #back == #plain and back[2] == plain[2] and _G["ShamanPowerReadyGrid"]:GetHeight() == plainH)
for _, e in ipairs(SP.ReadyReminderSpells) do SP:ReadyReminderSetIconOpt(e.key, "showNames", nil) end
sv.gridColumns = keepCols
sv.order = nil

-- off again: as it was
A.totems[mslot] = nil
W.fireEvent("PLAYER_TOTEM_UPDATE", mslot)
SP:ReadyReminderSetSpell(magma.key, false)
SP:ReadyRowRemove(magma.key)
sv.arrange, sv.rows = keep.arrange, keep.rows
SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders()
finish()
