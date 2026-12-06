-- client: forever
-- (3.0.9.22, A122; Turtle on Discord 11-29, the owner 12-04: "show all 3 calls bars at once", "free placement",
-- "if they havent learned a call yet dont have a grayed out one", "let them pick, 1 2 or 3") Totem Bar > Style >
-- Call Bars: (12-05) Show Call of Elements Bar (on to start), Show Call of Ancestors Bar and Show Call of Spirits Bar
-- (off to start); each bar its own box in Unlock UI, its own pulse, its own flyouts. The totem bar is the first Call
-- turned on and learned (the Call flyout put away meanwhile); each other one gets its own bar: its four totems, its Drop
-- All (that Call), Totemic Recall on the right-click, its own spot in Unlock UI. A Call not learned has no bar. Each bar
-- shows its own totems' time, and the totem bar leaves another bar's totem to it. Only the icon styles; Elements
-- alone: the bar as before.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.SetCallBarTicked and SP.SelectCall and SP.CallBarsPages) then skip("no Call Bars here") end
local mode = SP.options.args.settings.args.settings_totemMode.args
local section = mode.callBarsOptions
local sw = section and section.args or {}
check("the three switches are on Totem Bar > Style", sw.call_bars_1 ~= nil and sw.call_bars_2 ~= nil and sw.call_bars_3 ~= nil)
check("no other switch", sw.call_bars == nil)
checkEq("named as the owner named them", (sw.call_bars_1 and sw.call_bars_1.name or "") .. "|" .. (sw.call_bars_2 and sw.call_bars_2.name or "")
	.. "|" .. (sw.call_bars_3 and sw.call_bars_3.name or ""), "Show Call of Elements Bar|Show Call of Ancestors Bar|Show Call of Spirits Bar")
check("in its own section, right above Totem Rows", section and section.inline == true and mode.rowsOptions
	and section.order < mode.rowsOptions.order or false)
local function turn(page, on) sw["call_bars_" .. page].set(nil, on) end

-- ---- Blizzard's totem bar, three pages of four slots (as call_flyout.lua makes it)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	known = {}, opt = {}, page = SP.db.char.callPage,
	spots = SP.opt.display and SP.opt.display.callBarSpots,
	wrap = rawget(_G, "SecureHandlerWrapScript"), unwrap = rawget(_G, "SecureHandlerUnwrapScript"), snippets = SPCompat.snippetOverride,
}
-- the game's flyouts (the sim's are the arrow kind, which has no Call flyout), as call_flyout.lua
SPCompat.snippetOverride = "on"
SecureHandlerWrapScript = function() end
SecureHandlerUnwrapScript = function() end
local function slotOf(page, element) return (page - 1) * 4 + SP.ElementToSlot[element] + first - 1 end
C_ActionBar.GetMultiCastBarIndex = function() return BAR end
GetActionInfo = function(a)
	if type(a) == "number" and a >= first and a < first + 12 then
		if slots[a] then return "spell", slots[a] end
		return nil
	end
	return was.GetActionInfo(a)
end
SetMultiCastSpell = function(a, id) if id and id ~= 0 then slots[a] = id else slots[a] = nil end end
GetMultiCastTotemSpells = function(wowSlot)
	local list = {}
	for e = 1, 4 do
		if SP.ElementToSlot[e] == wowSlot then for _, id in pairs(SP.Totems[e]) do list[#list + 1] = id end end
	end
	return unpack(list)
end
for _, id in ipairs({ 66842, 66843, 66844, 36936 }) do was.known[id] = A.known[id]; A.known[id] = true end
for _, k in ipairs({ "callBarShown", "dropAllCallFlyout", "dropAllUsesTotemSets", "totemSetsSyncAssignments",
	"showTotemFlyouts", "durationBarPosition", "durationTextLocation" }) do was.opt[k] = SP.opt[k] end
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments, SP.opt.showTotemFlyouts = nil, nil, true
SP.opt.durationBarPosition, SP.opt.durationTextLocation = "bottom", "below"
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)

-- three totems per element: i1 Elements, i2 Ancestors, i3 Spirits
local i1, i2, i3 = {}, {}, {}
for e = 1, 4 do
	local keys = {}
	for idx in pairs(SP.Totems[e]) do keys[#keys + 1] = idx end
	table.sort(keys)
	i1[e], i2[e], i3[e] = keys[1], keys[2], keys[3] or keys[1]
end
local function spell(e, idx) return SP:GetTotemSpell(e, idx) end
local function cast(e, idx) local id = spell(e, idx) return SPCompat.TotemCastSpell(id, GetSpellInfo(id)) end
local savedAssign = {}
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
for e = 1, 4 do savedAssign[e] = ShamanPower_Assignments[SP.player][e] end
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = i1[e] end
SP.db.char.callPage = nil
SP:UpdateDropAllButton(); __sim.advance(0.2)
for e = 1, 4 do slots[slotOf(2, e)] = spell(e, i2[e]); slots[slotOf(3, e)] = spell(e, i3[e]) end
local function bar(p) return _G["ShamanPowerCallBar" .. p] end
local function shown(p) local f = bar(p) return f ~= nil and f:IsShown() end

-- ---- to start: Elements on, Ancestors and Spirits off: the bar as before, no Call bars
SP.opt.callBarShown = nil
check("to start: Show Call of Elements Bar on", sw.call_bars_1.get() == true)
check("to start: Ancestors' and Spirits' off", sw.call_bars_2.get() == false and sw.call_bars_3.get() == false)
SP.opt.dropAllCallFlyout = true
SP:UpdateDropAllButton(); __sim.advance(0.2)
check("Elements alone: no Call bar", not shown(2) and not shown(3) and #SP:CallBarsPages() == 0)
check("Elements alone: the Call flyout is there", SP:CallFlyoutOn() == true)

-- ---- Ancestors and Spirits turned on
turn(2, true); turn(3, true); __sim.advance(0.3)
check("on: saved", sw.call_bars_2.get() == true and sw.call_bars_3.get() == true)
checkEq("on: three Calls with a bar", table.concat(SP:CallBarsPages(), ","), "1,2,3")
checkEq("the totem bar is Elements'", SP:CallPage(), 1)
check("Ancestors and Spirits get bars of their own", shown(2) and shown(3))
check("the Call flyout is put away", SP:CallFlyoutOn() == false)
local B2 = bar(2)
check("each a child of the totem bar (shows, hides and scales with it)", B2 and B2:GetParent() == SP.autoButton)
checkEq("Ancestors' Earth casts Ancestors' Earth totem", _G.ShamanPowerCallBar2Totem1:GetAttribute("spell1"), cast(1, i2[1]))
checkEq("Spirits' Air casts Spirits' Air totem", _G.ShamanPowerCallBar3Totem4:GetAttribute("spell1"), cast(4, i3[4]))
checkEq("its Drop All drops that Call", _G.ShamanPowerCallBar2DropAll:GetAttribute("spell1"), 66843)
checkEq("Spirits' Drop All", _G.ShamanPowerCallBar3DropAll:GetAttribute("spell1"), 66844)
check("right-click: Totemic Recall", _G.ShamanPowerCallBar2DropAll:GetAttribute("type2") == "spell"
	and _G.ShamanPowerCallBar2Totem1:GetAttribute("type2") == "spell")
check("the totem bar's size", math.abs(_G.ShamanPowerCallBar2Totem1:GetWidth() - 26) < 0.01)
-- the starting spots: next to the totem bar, apart from each other
local function overlap(a, b)
	return a:GetLeft() < b:GetRight() and b:GetLeft() < a:GetRight() and a:GetBottom() < b:GetTop() and b:GetBottom() < a:GetTop()
end
check("starting spots: not on the totem bar", not overlap(B2, SP.autoButton) and not overlap(bar(3), SP.autoButton))
check("starting spots: not on each other", not overlap(B2, bar(3)))

-- ---- a Call's totem changed on Totem Bar > Bar: its bar follows
SP:SetCallTotem(2, 1, i3[1]); __sim.advance(0.2)
checkEq("Totem Bar > Bar: Ancestors' Earth changed, its bar follows", _G.ShamanPowerCallBar2Totem1:GetAttribute("spell1"), cast(1, i3[1]))
SP:SetCallTotem(2, 1, i2[1]); __sim.advance(0.2)

-- ---- pick 1, 2 or 3: Elements unticked, the totem bar is Ancestors'
SP:SetCallBarTicked(1, false); __sim.advance(0.3)
checkEq("Elements left out: Ancestors and Spirits", table.concat(SP:CallBarsPages(), ","), "2,3")
checkEq("the totem bar goes on Ancestors", SP:CallPage(), 2)
checkEq("and casts Ancestors' totems", ShamanPower_Assignments[SP.player][1], i2[1])
check("Ancestors has no second bar; Spirits keeps its", not shown(2) and shown(3))
check("the Call flyout still away", SP:CallFlyoutOn() == false)
SP:SetCallBarTicked(3, false); __sim.advance(0.3)
check("one Call: no Call bar at all", not shown(2) and not shown(3))
checkEq("the totem bar stays on Ancestors", SP:CallPage(), 2)
SP:SetCallBarTicked(1, true); SP:SetCallBarTicked(3, true); __sim.advance(0.3)
checkEq("ticked again: the totem bar back on Elements", SP:CallPage(), 1)
checkEq("with Elements' totems", ShamanPower_Assignments[SP.player][1], i1[1])

-- ---- a Call not learned: no bar (never grayed)
A.known[66844] = false
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.3)
check("Spirits not learned: no bar", shown(2) and not shown(3))
A.known[66844] = true
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.3)
check("learned: its bar", shown(3))

-- ---- each bar its own totem's time; the totem bar leaves it to that bar
local function lit(b) return b.times and b.times.bar:IsShown() end
local mainBars = SP.totemProgressBars and SP.totemProgressBars[1]
local slot = SP.ElementToSlot[1]
local id = spell(1, i2[1])
A.totems[slot] = { GetSpellInfo(id), GetTime() - 20, 120, nil, id }
SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.3)
check("Ancestors' Earth totem down: lit on Ancestors' bar", lit(_G.ShamanPowerCallBar2Totem1))
check("with its time left", _G.ShamanPowerCallBar2Totem1.times.belowBarText:IsShown())
check("not on Spirits' bar", not lit(_G.ShamanPowerCallBar3Totem1))
check("the totem bar leaves it to that bar", SP:CallBarsTakesTotem(1, (GetSpellInfo(id))) == true)
if mainBars then check("the totem bar draws no time for it", not mainBars.bar:IsShown()) end
id = spell(1, i1[1])
A.totems[slot] = { GetSpellInfo(id), GetTime() - 20, 120, nil, id }
SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.3)
check("Elements' Earth totem down: the totem bar's", SP:CallBarsTakesTotem(1, (GetSpellInfo(id))) == false)
if mainBars then check("the totem bar draws its time", mainBars.bar:IsShown()) end
check("Ancestors' bar does not", not lit(_G.ShamanPowerCallBar2Totem1))
A.totems[slot] = nil
SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.3)

-- ---- the pulse (the owner, 12-05: Tremor dropped from a Call bar pulsed on the totem bar's Earth): on that Call's bar
local tremor
for idx, sid in pairs(SP.Totems[1]) do
	local n = GetSpellInfo(sid)
	if n and n:find("Tremor", 1, true) then tremor = idx end
end
local function pulsing(o) return o ~= nil and o._pState ~= nil and o._pState ~= "off" end
check("Ancestors' Earth button has a pulse", _G.ShamanPowerCallBar2Totem1.pulse ~= nil)
if tremor then
	SP:SetCallTotem(2, 1, tremor); __sim.advance(0.3)
	id = spell(1, tremor)
	A.totems[slot] = { GetSpellInfo(id), GetTime() - 1, 120, nil, id }
	SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.5)
	check("Tremor down from Ancestors' bar: it pulses there", pulsing(_G.ShamanPowerCallBar2Totem1.pulse))
	check("not on the totem bar's Earth", not pulsing(SP.pulseOverlays and SP.pulseOverlays[1]))
	A.totems[slot] = nil
	SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", slot); __sim.advance(0.3)
	check("Tremor gone: no pulse", not pulsing(_G.ShamanPowerCallBar2Totem1.pulse))
	SP:SetCallTotem(2, 1, i2[1]); __sim.advance(0.3)
end

-- ---- flyouts (the owner, 12-05: "SHOW THE FLYOUTS ON EVERY SINGLE BAR"): each totem button opens its element's
local b2 = _G.ShamanPowerCallBar2Totem1
local h2 = b2.spHolder
check("flyouts: Ancestors' Earth has its flyout", h2 ~= nil and next(h2.spButtons) ~= nil)
local fb1 = h2 and h2.spButtons[i1[1]]
check("a click on a totem in it casts that totem", fb1 ~= nil and fb1:GetAttribute("type1") == "spell"
	and fb1:GetAttribute("spell1") == cast(1, i1[1]))
check("its right-click makes it Ancestors' totem", fb1 ~= nil and fb1:GetAttribute("type2") == "macro"
	and (fb1:GetAttribute("macrotext2") or ""):find("SPCBS21_" .. i1[1], 1, true) ~= nil)
check("its helper sets this button's spell", _G["SPCBS21_" .. i1[1]] and _G["SPCBS21_" .. i1[1]]:GetAttribute("attribute-frame") == b2)
checkEq("its slot helper writes Ancestors' Earth slot", _G["SPCBM21_" .. i1[1]] and _G["SPCBM21_" .. i1[1]]:GetAttribute("action"),
	slotOf(2, 1))
local fb2 = h2 and h2.spButtons[i2[1]]
check("the totem it has now is left out", fb2 ~= nil and fb2:GetAttribute("isCurrentAssignment") == true)
checkEq("it opens on hover, as the totem bar's", h2 and h2:GetAttribute("OpenMenu"), "mouseover")
if fb1 and fb2 then
	fb1:GetScript("PostClick")(fb1, "LeftButton"); __sim.advance(0.3)
	checkEq("the cast click changes nothing", slots[slotOf(2, 1)], spell(1, i2[1]))
	fb1:GetScript("PostClick")(fb1, "RightButton"); __sim.advance(0.3)
	checkEq("a pick: Ancestors' Earth totem is it now", slots[slotOf(2, 1)], spell(1, i1[1]))
	checkEq("and its bar casts it", b2:GetAttribute("spell1"), cast(1, i1[1]))
	__sim.setCombat(true)
	fb2:GetScript("PostClick")(fb2, "RightButton")
	checkEq("in a fight: the button shows the pick at once", b2.spSpell, spell(1, i2[1]))
	__sim.setCombat(false); __sim.advance(0.5)
	checkEq("the fight over: saved in Ancestors", slots[slotOf(2, 1)], spell(1, i2[1]))
end
SP.opt.showTotemFlyouts = false
SP:UpdateMiniTotemBar(); __sim.advance(0.3)
check("Show Totem Flyouts off: no flyout", not b2.spWrapped)
SP.opt.showTotemFlyouts = true
SP:UpdateMiniTotemBar(); __sim.advance(0.3)
check("on again: its flyout back", b2.spWrapped == true)

-- ---- Unlock UI: a box each (opened for real: Unlock UI makes a box only for a module it has a preview of), the spot
-- kept, Reset back next to the totem bar
SP:SetMasterUnlock(true); __sim.advance(0.6)
local box2 = SP.barMovers and SP.barMovers["unlock_callbar2_1"]
local box3 = SP.barMovers and SP.barMovers["unlock_callbar3_1"]
check("Unlock UI: Ancestors' bar has its own box", box2 ~= nil and box2:IsShown())
check("and Spirits' bar its own", box3 ~= nil and box3:IsShown())
SP:SetMasterUnlock(false); __sim.advance(0.6)
local mod
for _, m in ipairs(SP.UnlockModules or {}) do if m.key == "callbar2" then mod = m end end
check("Unlock UI: Ancestors' bar has a box", mod and mod.enabled() and #mod.frames() == 1)
B2:ClearAllPoints()
B2:SetPoint("CENTER", UIParent, "CENTER", 120, 60)
mod.save()
local rec = SP.opt.display.callBarSpots and SP.opt.display.callBarSpots[2]
check("moved: its spot is kept", rec ~= nil and rec.anchor ~= nil)
local function screenX(f) return f:GetCenter() * f:GetEffectiveScale() end
local before = screenX(B2)
SP:UpdateMiniTotemBar(); __sim.advance(0.2)
check("a layout pass leaves it there", math.abs(screenX(B2) - before) < 1, tostring(screenX(B2)) .. " vs " .. tostring(before))
check("on UIParent's spot, not the totem bar's", select(2, B2:GetPoint(1)) == UIParent)
mod.reset()
check("Reset: next to the totem bar again", not (SP.opt.display.callBarSpots and SP.opt.display.callBarSpots[2])
	and select(2, B2:GetPoint(1)) == SP.autoButton)

-- ---- in a fight nothing changes; its end does it
__sim.setCombat(true)
check("in a fight a switch can't change", SP:SetCallBarTicked(2, false) == false and SP:CallBarTicked(2) == true)
__sim.setCombat(false); __sim.advance(0.2)

-- ---- another style: one bar
SP:SetTotemBarStyle("compact"); __sim.advance(0.3)
check("Compact: no Call bars", not shown(2) and not shown(3) and #SP:CallBarsPages() == 0)
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
check("Normal again: the Call bars back", shown(2) and shown(3))

-- ---- Ancestors and Spirits off again: the bar as before
turn(2, false); turn(3, false); __sim.advance(0.3)
check("Elements alone again: no Call bars", not shown(2) and not shown(3))
check("Elements alone again: the Call flyout back", SP:CallFlyoutOn() == true)
check("nothing left saved", SP.opt.callBarShown == nil)

-- ---- put back
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = savedAssign[e] end
for k, v in pairs(was.opt) do SP.opt[k] = v end
SP.opt.display.callBarSpots = was.spots
SP.db.char.callPage = was.page
for i, v in pairs(was.known) do A.known[i] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SecureHandlerWrapScript, SecureHandlerUnwrapScript = was.wrap, was.unwrap
SPCompat.snippetOverride = was.snippets
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
