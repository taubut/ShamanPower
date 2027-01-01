-- client: both
-- (3.0.9.26, Vaxum on Discord 12-28 and 12-29, mockup A147) Also Show: a second part of a totem's Rank menu on Totem
-- Bar > Bar. Each rank picked there adds one more of that totem at that fixed rank (a copy): in its element's flyout,
-- on Totem Bar > Bar's list (its own tile: moved, hidden from the flyout, right-clicked), on Grid and Totem Rows,
-- marked R1 (R2...) in the bottom-right corner, casting that exact rank. Picked as the element's main totem (out of a
-- fight or in one) the totem itself stays assigned (what other shamans, the trackers and the wheels see) while the
-- button, Drop All and the macros cast the copy's rank. Taken out again, the totem itself is the main totem again.
-- An old profile (no copies) changes nothing.
local SP = ShamanPower
local A = __sim.A
if not (SP.SetTotemCopy and SPCompat.TotemRankCast and SP.TotemBarRows and SP.TotemBarRows.totems) then skip("no Also Show here") end
local FIRE, SEARING, MAGMA = 2, 3599, 8190
local ranks = SPCompat.SpellRanks(SEARING)
if not (ranks and #ranks > 2) then skip("Searing Totem has fewer than three ranks here") end
local idx, magmaIdx
for i, id in pairs(SP.Totems[FIRE] or {}) do
	if id == SEARING then idx = i end
	if id == MAGMA then magmaIdx = i end
end
if not idx then skip("no Searing Totem in the Fire list") end
local COPY1, COPY3 = 100 + idx, 300 + idx
local o = SP.opt
local char = SP.db.char
local keep = { copies = o.totemCopies, rank = o.totemRank, order = o.flyoutOrder, totems = o.flyoutTotems,
	fire = ShamanPower_Assignments[SP.player][FIRE], grid = o.gridStyle, rows = o.totemRows, keepRows = o.rowsKeepFlyouts,
	main = char.totemCopyMain, flyouts = o.showTotemFlyouts, tips = o.ShowTooltips, dots = o.showPartyRangeDots,
	dotPos = o.partyDotPosition }
local knownKeep = {}
for _, id in ipairs(ranks) do knownKeep[id] = A.known[id] end
local function know(top)
	for n, id in ipairs(ranks) do A.known[id] = (n <= top) or nil end
	SPCompat.InvalidateSpellData()
end
know(#ranks)
o.totemCopies, o.totemRank, o.flyoutOrder, o.flyoutTotems = nil, nil, nil, nil
char.totemCopyMain = nil
o.showTotemFlyouts, o.ShowTooltips = true, true

local name = SPCompat.SpellName(SEARING)
local getSub = rawget(_G, "GetSpellSubtext") or (C_Spell and C_Spell.GetSpellSubtext)
local function rankText(n)
	local sub = getSub and getSub(ranks[n])
	if type(sub) ~= "string" or sub == "" then sub = "Rank " .. n end
	return SPCompat.SpellName(ranks[n]) .. "(" .. sub .. ")"
end
check("the rank-1 cast reads Name(Rank 1)", rankText(1) == name .. "(Rank 1)", rankText(1))

local bodies = {}
local realMacro = SP.CreateOrUpdateMacro
SP.CreateOrUpdateMacro = function(_, mname, _, body) bodies[mname] = body return "updated" end
local function macros() wipe(bodies) SP:UpdateSPMacros() return bodies end

local function bar() return SP.totemButtons and SP.totemButtons[FIRE] end
local function fly(i)
	local f = SP.totemFlyouts and SP.totemFlyouts[FIRE]
	for _, b in ipairs(f and f.allButtons or {}) do if b.totemIndex == i then return b end end
end
local function flyCast(b) return b and (b:GetAttribute("spell1") or b:GetAttribute("spell2") or b:GetAttribute("spell")) end
local function markOf(b)
	local m = b and b.spCopyMark
	if m and m:IsShown() then return m:GetText() end
	return nil
end
local function anyCopyButton()
	for e = 1, 4 do
		local f = SP.totemFlyouts and SP.totemFlyouts[e]
		for _, b in ipairs(f and f.allButtons or {}) do if b.totemIndex >= 100 or b.spCopyRank then return b end end
	end
end
local row = SP.TotemBarRows.totems
local function rowItem(key)
	local list = {}
	row.def.list(list)
	for _, it in ipairs(list) do if it.key == key then return it end end
end
local item = rowItem(SEARING)
local function menuItem(it, text)
	for _, x in ipairs(row.def.menu(it)) do if x.text == text then return x end end
end
-- the Rank menu's Also Show part: its "Rank n" rows after the Also Show label
local function alsoShow(it, n)
	local rk = menuItem(it, "Rank")
	if not rk then return nil end
	local after = false
	for _, x in ipairs(rk.sub()) do
		if x.text == "Also Show" and x.label then after = true
		elseif after and x.text == "Rank " .. n then return x end
	end
end
local function assignClick(b)
	local post = b and b:GetScript("PostClick")
	if post then post(b, b:GetAttribute("assignButton")) end
end

-- 1. an old profile: no copies, nothing changes
SP:ApplyAssignment(FIRE, idx)
SP:RefreshTotemCasts()
check("no copies: no copy button in any flyout", anyCopyButton() == nil)
checkEq("no copies: the bar casts the totem as always", bar() and bar():GetAttribute("spell1"), name)
checkEq("no copies: SP_Fire as always", macros().SP_Fire, "#showtooltip\n/cast " .. name)
check("no copies: no copy tile on Totem Bar > Bar", rowItem(SEARING .. ":1") == nil)
checkEq("no copies: no mark on the bar", markOf(bar()), nil)
check("no copies: nothing saved", o.totemCopies == nil and char.totemCopyMain == nil)
check("the item is on the list", item ~= nil)

-- 2. Also Show > Rank 1 from the menu
local as1 = item and alsoShow(item, 1)
check("the Rank menu has Also Show > Rank 1", as1 ~= nil)
if as1 then
	check("Rank 1 not picked yet", not as1.selected)
	as1.onClick()
end
check("saved in the profile", o.totemCopies and o.totemCopies[SEARING] and o.totemCopies[SEARING][1] == true)
local c1 = fly(COPY1)
check("the copy is in the Fire flyout", c1 ~= nil)
checkEq("it casts rank 1", flyCast(c1), rankText(1))
checkEq("it assigns rank 1 (mySpell)", c1 and c1:GetAttribute("mySpell"), rankText(1))
checkEq("it has its totem's spell (the same buff)", c1 and c1.spellID, SEARING)
checkEq("its mark", markOf(c1), "R1")
if c1 and c1.spCopyMark then
	local p, _, rp = c1.spCopyMark:GetPoint(1)
	check("the mark sits bottom right", p == "BOTTOMRIGHT" and rp == "BOTTOMRIGHT", tostring(p) .. " " .. tostring(rp))
	local _, _, flags = c1.spCopyMark:GetFont()
	check("the mark is outlined", type(flags) == "string" and flags:find("OUTLINE", 1, true) ~= nil, tostring(flags))
	local r, g, b = c1.spCopyMark:GetTextColor()
	check("the mark is white", r == 1 and g == 1 and b == 1)
end
-- its corner and size: bottom right (-1, +1) even with Party Range Dots on (they are the element button's, in a
-- group), sized with the button (0.36 of it)
o.showPartyRangeDots, o.partyDotPosition = true, nil
SP:PaintCopyMark(c1, 1)
if c1 and c1.spCopyMark then
	local _, _, _, x, y = c1.spCopyMark:GetPoint(1)
	checkEq("dots on: the flyout's mark stays in the corner (x)", x, -1)
	checkEq("dots on: (y)", y, 1)
	local _, size = c1.spCopyMark:GetFont()
	checkEq("its size follows the button", size, SP:CopyMarkSize(c1:GetWidth()))
end
checkEq("mark size at 28 px", SP:CopyMarkSize(28), 10)
checkEq("mark size at 36 px", SP:CopyMarkSize(36), 13)
checkEq("mark size at 15 px (Compact)", SP:CopyMarkSize(15), 7)
checkEq("the totem itself keeps its rank", flyCast(fly(idx)), name)
checkEq("the totem itself has no mark", markOf(fly(idx)), nil)
checkEq("the bar still casts the totem", bar():GetAttribute("spell1"), name)
local order = SP:FlyoutOrder(FIRE)
local at
for i, x in ipairs(order) do if x == idx then at = i end end
checkEq("the copy flies out right after its totem", at and order[at + 1], COPY1)
local rk = menuItem(item, "Rank")
checkEq("the Rank row says so", rk and (rk.value()), "Highest + R1")
local tile = rowItem(SEARING .. ":1")
check("a tile of its own on Totem Bar > Bar", tile ~= nil and tile.copy and tile.idx == COPY1)
checkEq("the tile's mark", tile and row.def.cornerMark(tile), "R1")
check("the tile counts as learned", tile and row.def.learned(tile))
check("the totem's own tile has no mark", row.def.cornerMark(item) == nil)
check("the tile's tooltip names the rank", tile and (row.def.tooltip(tile) or ""):find("Rank 1", 1, true) ~= nil)
-- its tooltip: the game's spell tooltip of rank 1 (which names the rank)
local shownID
local realSet = GameTooltip.SetSpellByID
GameTooltip.SetSpellByID = function(tt, id) shownID = id return realSet(tt, id) end
if c1 then
	local enter = c1:GetScript("OnEnter")
	if enter then enter(c1) end
end
GameTooltip.SetSpellByID = realSet
GameTooltip:Hide()
checkEq("its tooltip is rank 1's", shownID, ranks[1])
checkEq("the tooltip spell of the copy", SP:TotemChoiceTooltipID(FIRE, COPY1), ranks[1])
check("the wheels' list is untouched (no copy in the game's totem list)", SP.Totems[FIRE][COPY1] == nil)

-- 3. picked as the main totem (its assign click, out of a fight)
assignClick(c1)
checkEq("assigned: the totem itself (what others see)", ShamanPower_Assignments[SP.player][FIRE], idx)
checkEq("the copy is the main copy", SP:StoredCopyMain(FIRE), COPY1)
checkEq("the bar casts rank 1", bar():GetAttribute("spell1"), rankText(1))
checkEq("the bar's mark", markOf(bar()), "R1")
do
	local _, _, _, x = bar().spCopyMark:GetPoint(1)
	if not IsInGroup() then checkEq("solo (no dots showing): the bar's mark in the corner", x, -1) end
	local realIG = IsInGroup
	IsInGroup = function() return true end
	SP:PaintMainCopyMark(FIRE)
	_, _, _, x = bar().spCopyMark:GetPoint(1)
	checkEq("in a group, dots in the corners: the bar's mark just left of the last dot", x, -((o.partyDotSize or 5) + 2))
	o.partyDotPosition = "below"
	SP:PaintMainCopyMark(FIRE)
	_, _, _, x = bar().spCopyMark:GetPoint(1)
	checkEq("in a group, dots below the button: the mark in the corner", x, -1)
	o.partyDotPosition = nil
	IsInGroup = realIG
	SP:PaintMainCopyMark(FIRE)
end
checkEq("SP_Fire casts rank 1", macros().SP_Fire, "#showtooltip\n/cast " .. rankText(1))
check("SP_DropAll casts rank 1", (bodies.SP_DropAll or ""):find(rankText(1), 1, true) ~= nil)
check("Drop All casts rank 1", (SP.dropAllLastMacro or ""):find(rankText(1), 1, true) ~= nil, tostring(SP.dropAllLastMacro))
if SP.totemFlyouts[FIRE].box then
	-- Blizzard-Style Flyout Arrows: every choice stays, the one on the button drawn faded
	check("arrow flyout: the copy is the faded one", fly(COPY1).icon:GetAlpha() < 0.5)
	check("arrow flyout: its R1 fades with it", fly(COPY1).spCopyMark and fly(COPY1).spCopyMark:GetAlpha() < 0.5)
	check("arrow flyout: the totem itself is not", fly(idx).icon:GetAlpha() == 1)
else
	check("the copy is the one left out of the flyout", fly(COPY1):GetAttribute("isCurrentAssignment") == true)
	check("the totem itself is back in the flyout", fly(idx):GetAttribute("isCurrentAssignment") == false)
end
checkEq("AssignedChoice: the copy", SP:AssignedChoice(FIRE), COPY1)
checkEq("AssignedIndex (trackers, Assignments): the totem", SP:AssignedIndex(FIRE), idx)
checkEq("the Buttons row's Fire tile carries R1", SP.TotemBarRows.buttons.def.cornerMark({ key = FIRE }), "R1")

-- 4. in a fight: the totem itself picked, then the copy again (as the flyout's picks work there)
__sim.setCombat(true)
assignClick(fly(idx))
checkEq("in a fight: the pick waits", SP.pendingAssignments and SP.pendingAssignments[FIRE], idx)
checkEq("in a fight: no main copy", SP:TotemCopyMain(FIRE), nil)
checkEq("in a fight: the mark goes at once", markOf(bar()), nil)
assignClick(fly(COPY1))
checkEq("in a fight, the copy: its totem waits", SP.pendingAssignments and SP.pendingAssignments[FIRE], idx)
checkEq("in a fight, the copy: the main copy", SP:TotemCopyMain(FIRE), COPY1)
checkEq("in a fight, the copy: its mark at once", markOf(bar()), "R1")
__sim.setCombat(false)
__sim.advance(0.2)
checkEq("after the fight: the totem assigned", ShamanPower_Assignments[SP.player][FIRE], idx)
checkEq("after the fight: the bar casts rank 1", bar():GetAttribute("spell1"), rankText(1))
__sim.setCombat(true)
assignClick(fly(idx))
__sim.setCombat(false)
__sim.advance(0.2)
checkEq("the totem picked in a fight: the bar casts it after", bar():GetAttribute("spell1"), name)
checkEq("and no mark", markOf(bar()), nil)

-- 5. picked by index (the settings, a controller): ApplyAssignment takes a copy's index
SP:ApplyAssignment(FIRE, COPY1)
checkEq("ApplyAssignment(copy): the totem assigned", ShamanPower_Assignments[SP.player][FIRE], idx)
checkEq("ApplyAssignment(copy): rank 1 cast", bar():GetAttribute("spell1"), rankText(1))
if magmaIdx then
	SP:ApplyAssignment(FIRE, magmaIdx)
	checkEq("another totem assigned: no main copy", SP:StoredCopyMain(FIRE), nil)
	SP:ApplyAssignment(FIRE, idx)
	checkEq("the totem back: its own rank (the copy isn't main again)", bar():GetAttribute("spell1"), name)
end
-- another totem assigned some other way (the Assignments window, a loadout, another shaman): let go too
SP:ApplyAssignment(FIRE, COPY1)
if magmaIdx then
	ShamanPower_Assignments[SP.player][FIRE] = magmaIdx
	checkEq("assigned elsewhere: the copy is let go", SP:TotemCopyMain(FIRE), nil)
	checkEq("assigned elsewhere: nothing kept", SP:StoredCopyMain(FIRE), nil)
	SP:ApplyAssignment(FIRE, COPY1)
end

-- 5b. Dynamic Mode (the totem dropped becomes the assignment): the copy's cast click makes it the main copy when its
-- totem lands; the totem itself cast lets it go
local slot = SP.ElementToSlot and SP.ElementToSlot[FIRE] or FIRE
local wasDyn, wasTotem = o.dynamicTotemMode, A.totems[slot]
o.dynamicTotemMode = true
SP:ApplyAssignment(FIRE, idx)
local cast = fly(COPY1)
local castClick = cast and ((cast:GetAttribute("assignButton") == "RightButton") and "LeftButton" or "RightButton")
if cast then cast:GetScript("PostClick")(cast, castClick) end
local W = __sim.W
local function drop(id)
	A.totems[slot] = id and { GetSpellInfo(id), GetTime(), 60, nil, id } or nil
	SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.3)
	SP:UpdateDynamicTotemIcons()
end
drop(ranks[1])
checkEq("Dynamic Mode: the copy cast, then dropped: the main copy", SP:StoredCopyMain(FIRE), COPY1)
checkEq("Dynamic Mode: the bar casts rank 1", bar():GetAttribute("spell1"), rankText(1))
local own = fly(idx)
if own then own:GetScript("PostClick")(own, castClick) end
drop(ranks[#ranks])
checkEq("Dynamic Mode: the totem itself cast: no main copy", SP:StoredCopyMain(FIRE), nil)
drop(wasTotem and wasTotem[5] or nil)
A.totems[slot] = wasTotem
o.dynamicTotemMode = wasDyn
SP.copyCastPending = nil
SP:ApplyAssignment(FIRE, COPY1)

-- 6. Grid: the copy is one of its choices, marked, and the assigned ring is on it
if SP.SetGridStyle and SP:SetGridStyle(true) then
	__sim.advance(0.3)
	if SP:GridActive() then
		local g = fly(COPY1)
		check("Grid: the copy is a choice", g and g.spGridEligible == true)
		check("Grid: shown", g and g:IsShown())
		checkEq("Grid: its mark", markOf(g), "R1")
		SP:UpdateGridTotems()
		local v = g and g.spGridVisual
		check("Grid: the assigned ring on the copy", v and v.assigned and v.assigned:IsShown())
		local t = fly(idx) and fly(idx).spGridVisual
		check("Grid: not on the totem itself", not (t and t.assigned and t.assigned:IsShown()))
	else
		check("Grid applies", false)
	end
	SP:SetGridStyle(false)
	__sim.advance(0.3)
end

-- 7. Totem Rows, then Keep Flyouts on Main Totem Bar (the row's own copies)
if SP.SetTotemRows then
	o.rowsKeepFlyouts = nil
	SP:SetTotemRows(true)
	__sim.advance(0.3)
	check("Totem Rows hold the Fire flyout's buttons", SP:RowsOwnFlyouts(FIRE))
	if SP:RowsOwnFlyouts(FIRE) then
		local rb = fly(COPY1)
		check("Totem Rows: the copy is in the Fire row", rb and rb.spRowSlot ~= nil and rb:IsShown())
		checkEq("Totem Rows: its mark", markOf(rb), "R1")
	end
	o.rowsKeepFlyouts = true
	SP:RefreshRowsStyle()
	__sim.advance(0.3)
	local rc
	for _, c in ipairs(SP:RowsCopies(FIRE) or {}) do if c.totemIndex == COPY1 then rc = c end end
	check("Keep Flyouts: the row has its own button for the copy", rc ~= nil)
	checkEq("Keep Flyouts: it casts rank 1", rc and (rc:GetAttribute("spell1") or rc:GetAttribute("spell2")), rankText(1))
	checkEq("Keep Flyouts: its mark", markOf(rc), "R1")
	check("Keep Flyouts: the flyout keeps the copy", fly(COPY1) ~= nil)
	o.rowsKeepFlyouts = nil
	SP:SetTotemRows(false)
	__sim.advance(0.3)
end

-- 8. its own tile: Hide From The Flyout, its place, its menu
tile = rowItem(SEARING .. ":1")
local hide = tile and menuItem(tile, "Hide From The Flyout")
check("the copy's menu: Hide From The Flyout", hide ~= nil)
check("the copy's menu: its totem's Rank", tile and menuItem(tile, "Rank") ~= nil)
check("the copy's menu: no Quick Totem (that's the totem's)", tile and menuItem(tile, "Quick Totem") == nil)
if hide then hide.onClick() end
check("hidden: saved like a totem's", o.flyoutTotems and o.flyoutTotems["fire_" .. COPY1] == false)
check("hidden: out of the flyout", fly(COPY1) and fly(COPY1).isDisabledInFlyout == true)
check("hidden: the tile shows it", tile and not row.def.shown(tile))
local show = tile and menuItem(tile, "Show In The Flyout")
if show then show.onClick() end
check("shown again", fly(COPY1) and not fly(COPY1).isDisabledInFlyout)
local earlier = tile and menuItem(tile, "Earlier in Flyout")
if earlier and not earlier.disabled then earlier.onClick() end
order = SP:FlyoutOrder(FIRE)
for i, x in ipairs(order) do if x == idx then at = i end end
checkEq("moved one place earlier: before its totem now", order[at - 1], COPY1)

-- 9. a second rank, not learned yet (a profile shared with a lower character)
SP:SetTotemCopy(SEARING, 3, true)
check("Rank 3 too: in the flyout", fly(COPY3) ~= nil)
checkEq("Rank 3: its mark", markOf(fly(COPY3)), "R3")
checkEq("two copies: the Rank row", (menuItem(item, "Rank").value()), "Highest + R1, R3")
know(2)
SP:RefreshTotemCasts()
check("Rank 3 not learned: out of the flyout", fly(COPY3) == nil)
local t3 = rowItem(SEARING .. ":3")
check("Rank 3 not learned: its tile is dark", t3 and not row.def.learned(t3))
local as3 = alsoShow(item, 3)
check("Rank 3 not learned: still in Also Show, to take out", as3 and as3.selected)
know(#ranks)
SP:RefreshTotemCasts()
SP:SetTotemCopy(SEARING, 3, false)
check("Rank 3 taken out", fly(COPY3) == nil and not (o.totemCopies[SEARING][3]))

-- 10. taken out while it is the main totem: the totem itself again, nothing of it kept
SP:ApplyAssignment(FIRE, COPY1)
checkEq("the copy is main again", bar():GetAttribute("spell1"), rankText(1))
as1 = alsoShow(item, 1)
check("Also Show > Rank 1 is picked", as1 and as1.selected)
-- a Keybind Mode key on the copy's flyout button (the sim keeps no bindings: a small table stands in)
local binds, saved = {}, 0
local real = { get = GetBindingKey, set = SetBinding, click = SetBindingClick, save = SaveBindings }
GetBindingKey = function(cmd) for k, c in pairs(binds) do if c == cmd then return k end end end
SetBinding = function(key, cmd) binds[key] = cmd return true end
SetBindingClick = function(key, btn, mouse) binds[key] = "CLICK " .. btn .. ":" .. (mouse or "LeftButton") return true end
SaveBindings = function() saved = saved + 1 end
SetBindingClick("F7", "ShamanPowerFlyout" .. FIRE .. "Btn" .. COPY1, "LeftButton")
SetBindingClick("F8", "ShamanPowerFlyout" .. FIRE .. "Btn" .. idx, "LeftButton")
local retired = fly(COPY1)
if as1 then as1.onClick() end
checkEq("taken out: its key is unbound", binds.F7, nil)
check("taken out: the bindings are saved", saved > 0)
checkEq("taken out: the totem's own key stays", binds.F8, "CLICK ShamanPowerFlyout" .. FIRE .. "Btn" .. idx .. ":LeftButton")
check("taken out: its retired button casts nothing", retired and retired:GetAttribute("spell1") == nil
	and retired:GetAttribute("spell2") == nil and retired:GetAttribute("type1") == nil)
GetBindingKey, SetBinding, SetBindingClick, SaveBindings = real.get, real.set, real.click, real.save
checkEq("taken out: nothing saved", o.totemCopies, nil)
checkEq("taken out: no main copy", char.totemCopyMain, nil)
checkEq("taken out: the bar casts the totem", bar():GetAttribute("spell1"), name)
checkEq("taken out: SP_Fire too", macros().SP_Fire, "#showtooltip\n/cast " .. name)
checkEq("taken out: the totem stays assigned", ShamanPower_Assignments[SP.player][FIRE], idx)
check("taken out: no copy button", fly(COPY1) == nil)
checkEq("taken out: no mark on the bar", markOf(bar()), nil)
check("taken out: Hide From The Flyout not kept", not (o.flyoutTotems and o.flyoutTotems["fire_" .. COPY1] ~= nil))
local kept = false
for _, x in ipairs(type(o.flyoutOrder) == "table" and o.flyoutOrder[FIRE] or {}) do if x == COPY1 then kept = true end end
check("taken out: no place kept in the order", not kept)
check("taken out: no tile", rowItem(SEARING .. ":1") == nil)

-- 11. Reset This Totem and Reset Page take copies out too
SP:SetTotemCopy(SEARING, 1, true)
local reset = menuItem(item, "Reset This Totem")
check("Reset This Totem is on with a copy", reset and not reset.disabled)
if reset then reset.onClick() end
checkEq("Reset This Totem: no copies", o.totemCopies, nil)
SP:SetTotemCopy(SEARING, 1, true)
SP:ApplyAssignment(FIRE, COPY1)
SP.TotemBarResetPage(SP)
checkEq("Reset Page: no copies", o.totemCopies, nil)
checkEq("Reset Page: no main copy", char.totemCopyMain, nil)
checkEq("Reset Page: the bar casts the totem", bar():GetAttribute("spell1"), name)

-- 12. a profile of its own
SP:SetTotemCopy(SEARING, 1, true)
SP:ApplyAssignment(FIRE, COPY1)
local db = SP.db
local start = db:GetCurrentProfile()
db:SetProfile("Totem Copy Test")
SP:RefreshTotemCasts()
check("another profile: no copy", fly(COPY1) == nil)
checkEq("another profile: the bar casts the totem", bar():GetAttribute("spell1"), name)
db:SetProfile(start)
o = SP.opt
SP:RefreshTotemCasts()
check("back: the copy", fly(COPY1) ~= nil)
checkEq("back: still the main copy", bar():GetAttribute("spell1"), rankText(1))
db:DeleteProfile("Totem Copy Test", true)

-- put back
SP:ApplyAssignment(FIRE, idx)
o.totemCopies, o.totemRank, o.flyoutOrder, o.flyoutTotems = keep.copies, keep.rank, keep.order, keep.totems
char.totemCopyMain = keep.main
o.gridStyle, o.totemRows, o.rowsKeepFlyouts = keep.grid, keep.rows, keep.keepRows
o.showTotemFlyouts, o.ShowTooltips, o.showPartyRangeDots, o.partyDotPosition = keep.flyouts, keep.tips, keep.dots, keep.dotPos
for id, v in pairs(knownKeep) do A.known[id] = v end
SPCompat.InvalidateSpellData()
SP:ApplyAssignment(FIRE, keep.fire or 0)
SP:RefreshTotemCasts()
SP.CreateOrUpdateMacro = realMacro
finish()
