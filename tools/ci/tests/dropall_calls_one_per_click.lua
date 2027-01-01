-- client: forever
-- (3.0.9.26, A158-A160: Lixins on Discord 01-01, "can we put in ancestors or spirit?") Drop All Casts Call of the
-- Elements off: every Drop All drops its Call's totems one per click. The Call your bar is on (Call Flyout on Drop All,
-- out of a fight and in one: the router's side against stand-in frames), each extra bar's Drop All, the Call of the
-- Ancestors / Spirits keys and SP_Ancestors / SP_Spirits. The Call flyout shows all three Calls, yours lit. Show Call Icon
-- In Corner puts the Call small in Drop All's bottom-right corner. With the setting on, all of it casts the Calls as
-- always (the owner: "Make sure they can still use the call of spells like always too if they turn that option on").
-- (A161, the owner) Highlight My Call lights yours, off to start; the lit edge is drawn on top of the icon (pick A);
-- Open Call Flyout: Hover, Right-Click or Shift+Click (a Shift key with the mouse elsewhere still drops).
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.CallOnePerClick and SP.CallDropList and SP.CallFlyoutSnippets and SP.SetCallBarTicked) then skip("no Calls here") end

-- ---- Blizzard's totem bar, three pages of four slots (as call_flyout.lua makes it)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	wrap = rawget(_G, "SecureHandlerWrapScript"), unwrap = rawget(_G, "SecureHandlerUnwrapScript"),
	known = {}, opt = {}, page = SP.db.char.callPage, snippets = SPCompat.snippetOverride,
	query = rawget(_G, "QueryCastSequence"), macro = SP.CreateOrUpdateMacro,
}
SPCompat.snippetOverride = "on"
QueryCastSequence = nil   -- (the count kept from your own casts stands in, as on a client without it)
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
SecureHandlerWrapScript = function() end
SecureHandlerUnwrapScript = function() end
for _, id in ipairs({ 66842, 66843, 66844, 36936 }) do was.known[id] = A.known[id]; A.known[id] = true end
for _, k in ipairs({ "dropAllCallFlyout", "dropAllUsesTotemSets", "totemSetsSyncAssignments", "showTotemFlyouts",
	"dropAllCallCorner", "callBarShown", "dropOrder", "dropAllCallLit", "dropAllCallFlyoutOpen", "flyoutRequiresClick",
	"ShowTooltips", "callDropOrders" }) do was.opt[k] = SP.opt[k] end
SP.opt.callDropOrders = nil
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments, SP.opt.showTotemFlyouts = nil, nil, true
SP.opt.dropAllCallCorner, SP.opt.callBarShown, SP.opt.dropOrder = nil, nil, { 1, 2, 3, 4 }
SP.opt.dropAllCallLit, SP.opt.dropAllCallFlyoutOpen, SP.opt.flyoutRequiresClick = nil, nil, nil
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)

-- three totems per element: i1 (Elements), i2 (Ancestors), i3 (Spirits)
local i1, i2, i3 = {}, {}, {}
for e = 1, 4 do
	local keys = {}
	for idx in pairs(SP.Totems[e]) do keys[#keys + 1] = idx end
	table.sort(keys)
	i1[e], i2[e], i3[e] = keys[1], keys[2], keys[3] or keys[1]
end
local function spell(e, idx) return SP:GetTotemSpell(e, idx) end
local savedAssign = {}
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
for e = 1, 4 do savedAssign[e] = ShamanPower_Assignments[SP.player][e] end
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = i1[e] end
SP.db.char.callPage = nil
SP:UpdateDropAllButton(); __sim.advance(0.2)
for e = 1, 4 do slots[slotOf(2, e)] = spell(e, i2[e]); slots[slotOf(3, e)] = spell(e, i3[e]) end

local D = _G.ShamanPowerAutoDropAll
local function dropIcon() local t = D.icon or _G.ShamanPowerAutoDropAllIcon return t and t:GetTexture() end
-- what a Call's list should be: its four totems in Drop All's order
local function wantText(set)
	local _, names = SP:DropAllSteps(set)
	return SP:DropAllResetPrefix() .. " " .. table.concat(names, ", ")
end
local function firstIcon(set) local steps = SP:DropAllSteps(set) return steps[1] and steps[1].icon end

-- ---- 1 · on (as it starts): everything casts the Calls, as always
SP:SetCallFlyout(true); __sim.advance(0.3)
local B = SP.callFlyoutButtons
local H = SP.callFlyoutHeader
check("on: not one per click", SP:CallOnePerClick() == false)
checkEq("on: Drop All casts Call of the Elements", D:GetAttribute("spell1"), 66842)
check("on: the router casts the Calls", H and not H:GetAttribute("spOnePer"))
check("on: Elements is left out of the flyout, as always", B[1]:GetAttribute("isCurrentAssignment") == true)
check("on: no Call lit", not B[1].spCurEdge:IsShown() and not B[2].spCurEdge:IsShown())
local KA, KS = _G.ShamanPowerCallAncestorsBtn, _G.ShamanPowerCallSpiritsBtn
check("setup: the Call keys' buttons are made", KA ~= nil and KS ~= nil)
if KA and KS then
	checkEq("on: the Ancestors key casts its Call", KA:GetAttribute("spell"), 66843)
	checkEq("on: the Spirits key casts its Call", KS:GetAttribute("spell"), 66844)
	check("on: the keys run no macro", KA:GetAttribute("type") == "spell" and KA:GetAttribute("macrotext") == nil)
end

-- ---- 2 · off: one per click, your bar on Elements
SP.opt.dropAllUsesTotemSets = false
SP:UpdateDropAllButton(); __sim.advance(0.3)
check("off: one per click", SP:CallOnePerClick())
check("off: Call Flyout on Drop All still works", SP:CallFlyoutOn())
checkEq("off: Drop All drops Elements' totems one per click", D:GetAttribute("macrotext"), "/castsequence " .. wantText(i1))
check("off: no Call spell on Drop All", D:GetAttribute("spell1") == nil)
check("off: the router drops one per click", H:GetAttribute("spOnePer") == true)
checkEq("off: the router knows Ancestors' list", H:GetAttribute("seq2"), "/castsequence " .. wantText(i2))
checkEq("off: and Spirits'", H:GetAttribute("seq3"), "/castsequence " .. wantText(i3))
check("off: every Call in the flyout", not B[1]:GetAttribute("isCurrentAssignment") and not B[2]:GetAttribute("isCurrentAssignment")
	and not B[3]:GetAttribute("isCurrentAssignment"))
check("off: no Call lit to start (Highlight My Call off)", not B[1].spCurEdge:IsShown() and not B[2].spCurEdge:IsShown()
	and not B[3].spCurEdge:IsShown())
SP.opt.dropAllCallLit = true
SP:UpdateDropAllButton(); __sim.advance(0.3)
check("Highlight My Call on: yours (Elements) lit", B[1].spCurEdge:IsShown() and not B[2].spCurEdge:IsShown()
	and not B[3].spCurEdge:IsShown())
-- (A161, pick A) the edge: on top of the icon, just inside it, all four sides shown
local e1 = B[1].spCurEdge
check("the lit edge: four sides, all shown", e1[1]:IsShown() and e1[2]:IsShown() and e1[3]:IsShown() and e1[4]:IsShown())
checkEq("the lit edge: drawn on top of the icon", (e1[1]:GetDrawLayer()), "OVERLAY")
local _, rel, _, ex, ey = e1[1]:GetPoint(1)
check("the lit edge: inside the button, not out past it", rel == B[1] and ex == 0 and ey == 0)
checkEq("the open-panel light: drawn the same way", (B[1].spLitEdge[1]:GetDrawLayer()), "OVERLAY")
checkEq("off: Drop All's icon is its next totem", dropIcon(), firstIcon(i1))
checkEq("off: the tooltip names the Call", SP:DropAllCallName(), (GetSpellInfo(66842)))
if KA and KS then
	checkEq("off: the Ancestors key drops its totems one per press", KA:GetAttribute("macrotext"), "/castsequence " .. wantText(i2))
	checkEq("off: the Spirits key too", KS:GetAttribute("macrotext"), "/castsequence " .. wantText(i3))
	check("off: the keys cast no Call", KA:GetAttribute("type") == "macro" and KA:GetAttribute("spell") == nil)
end
check("off: no corner to start", not (D.spCallCorner and D.spCallCorner:IsShown()))

-- ---- 3 · off: Ancestors picked, out of a fight
check("Ancestors picked", SP:SelectCall(2))
__sim.advance(0.3)
checkEq("the bar stays on Ancestors (one per click no longer sends it back)", SP:CallPage(), 2)
checkEq("Drop All drops Ancestors' totems one per click", D:GetAttribute("macrotext"), "/castsequence " .. wantText(i2))
checkEq("its icon: Ancestors' first totem", dropIcon(), firstIcon(i2))
check("Ancestors lit", B[2].spCurEdge:IsShown() and not B[1].spCurEdge:IsShown())
checkEq("the tooltip: Call of the Ancestors", SP:DropAllCallName(), (GetSpellInfo(66843)))
SP.opt.dropAllCallCorner = true
SP:UpdateDropAllButton(); __sim.advance(0.2)
check("Show Call Icon In Corner: shown", D.spCallCorner and D.spCallCorner:IsShown() and D.spCallCornerEdge:IsShown())
checkEq("the corner: Call of the Ancestors", D.spCallCorner and D.spCallCorner:GetTexture(), GetSpellTexture(66843))
local p, _, rp = D.spCallCornerEdge:GetPoint(1)
check("the corner: bottom right", p == "BOTTOMRIGHT" and rp == "BOTTOMRIGHT")
-- a cast of its first totem: the count moves on (no QueryCastSequence here), the icon to the second
local stepsA = SP:DropAllSteps(i2)
SP:DropAllOwnCast(stepsA[1].spellID); __sim.advance(0.1)
checkEq("one totem down: the icon is the next one", dropIcon(), stepsA[2] and stepsA[2].icon)
SP:OnDropAllSequenceReset(); __sim.advance(0.1)
checkEq("a death: back to the first", dropIcon(), stepsA[1].icon)

-- ---- 4 · on again with Ancestors on your bar: it casts Ancestors, as always
SP.opt.dropAllUsesTotemSets = nil
SP:UpdateDropAllButton(); __sim.advance(0.3)
checkEq("on again: Drop All casts Call of the Ancestors", D:GetAttribute("spell1"), 66843)
check("on again: no macro on Drop All", D:GetAttribute("macrotext") == nil)
check("on again: Ancestors left out of the flyout", B[2]:GetAttribute("isCurrentAssignment") == true and not B[2].spCurEdge:IsShown())
check("on again: no corner", not D.spCallCorner:IsShown())
if KA then checkEq("on again: the Ancestors key casts its Call", KA:GetAttribute("spell"), 66843) end
check("on again: the tooltip names no Call", SP:DropAllCallName() == nil)

-- ---- 5 · off, in a fight: Elements to Ancestors (the Lua side; the router's is below)
SP.opt.dropAllUsesTotemSets = false
SP:SelectCall(1); __sim.advance(0.3)
checkEq("setup: back on Elements", SP:CallPage(), 1)
__sim.setCombat(true); __sim.advance(0.1)
SP:CallFlyoutPicked(2)
checkEq("in a fight: the Call changes at once", SP:CallPage(), 2)
checkEq("in a fight: the icon follows Ancestors' list", dropIcon(), firstIcon(i2))
checkEq("in a fight: Drop All's sequence is Ancestors'", SP.dropAllSequenceKey, wantText(i2))
check("in a fight: Ancestors lit", B[2].spCurEdge:IsShown() and not B[1].spCurEdge:IsShown())
check("in a fight: the corner follows", D.spCallCorner:GetTexture() == GetSpellTexture(66843))
__sim.setCombat(false); __sim.advance(1)
checkEq("the fight over: Drop All's list is Ancestors'", D:GetAttribute("macrotext"), "/castsequence " .. wantText(i2))
SP:SelectCall(1); __sim.advance(0.3)

-- ---- 6 · the snippets, against stand-in frames
local function frame(attrs)
	local f = { attrs = attrs or {}, refs = {}, kids = {} }
	function f:GetAttribute(k) return self.attrs[k] end
	function f:SetAttribute(k, v) self.attrs[k] = v end
	function f:GetFrameRef(k) return self.refs[k] end
	function f:ChildUpdate() end
	function f:GetChildren() return unpack(self.kids) end
	function f:GetParent() return self.parent end
	return f
end
local C = SP.CallFlyoutSnippets
local function run(body, env)
	local fn = assert(loadstring(body))
	env.newtable = function(...) return { ... } end
	setfenv(fn, env)
	return fn()
end
local hdr = frame({ spPage = 1, call1 = 66842, call2 = 66843, call3 = 66844, spOnePer = true,
	seq1 = "/castsequence reset=combat/15 A, B", seq2 = "/castsequence reset=combat/15 C, D", seq3 = "" })
local dropall = frame({ type = "macro", macrotext = "/castsequence reset=combat/15 A, B" }); hdr.refs.dropall = dropall
local router = frame({ spPage = 2 }); router.refs.hdr = hdr
run(C.ROUTER, { self = router })
checkEq("router, one per click: Drop All takes Ancestors' list", dropall.attrs.macrotext, "/castsequence reset=combat/15 C, D")
checkEq("router, one per click: still a macro", dropall.attrs.type, "macro")
check("router, one per click: no Call spell", dropall.attrs.spell1 == nil)
router.attrs.spPage = 3
run(C.ROUTER, { self = router })
check("router, one per click: a Call with no totems drops nothing", dropall.attrs.type == nil and dropall.attrs.macrotext == nil)
hdr.attrs.spOnePer = nil
router.attrs.spPage = 2
run(C.ROUTER, { self = router })
checkEq("router, casting: Drop All casts the Call, as always", dropall.attrs.spell1, 66843)
local btn = frame({ mySpell = 66843 }); btn.parent = hdr
hdr.attrs.spOnePer = true
run(C.ASSIGNMENT, { self = btn, message = 66843 })
check("assignment, one per click: yours stays in the flyout", btn.attrs.isCurrentAssignment == false)
hdr.attrs.spOnePer = nil
run(C.ASSIGNMENT, { self = btn, message = 66843 })
check("assignment, casting: yours is left out, as always", btn.attrs.isCurrentAssignment == true)

-- ---- 6b · (A161) Open Call Flyout: Hover / Right-Click / Shift+Click
local function opensWith(v, rc)
	SP.opt.dropAllCallFlyoutOpen, SP.opt.flyoutRequiresClick = v, rc
	SP:RefreshCallFlyout(); __sim.advance(0.1)
end
opensWith(nil, nil)
checkEq("not picked: hover, as the totem flyouts", SP:CallFlyoutOpens(), "hover")
checkEq("hover: the holder opens on mouseover", H:GetAttribute("OpenMenu"), "mouseover")
opensWith(nil, true)
checkEq("not picked, Flyout Requires Right-Click on: right-click, as before", SP:CallFlyoutOpens(), "right")
opensWith("hover", true)
checkEq("Hover picked: hover, whatever the totem flyouts do", H:GetAttribute("OpenMenu"), "mouseover")
opensWith("right", nil)
check("Right-Click: opens on a click, the right one", H:GetAttribute("OpenMenu") == "click"
	and H:GetAttribute("spOpener") == "RightButton" and not H:GetAttribute("spOpenerShift"))
opensWith("shift", nil)
check("Shift+Click: opens on the cast click with Shift", H:GetAttribute("OpenMenu") == "click"
	and H:GetAttribute("spOpener") == "LeftButton" and H:GetAttribute("spOpenerShift") == true)
-- the click snippet against stand-ins (the real holder's attributes)
local shown
local ctl = frame({ OpenMenu = "click", spOpener = "LeftButton", spOpenerShift = true })
function ctl:ChildUpdate(what, v) if what == "show" then shown = v end end
local drop = frame({})
local under = true
function drop:IsUnderMouse() return under end
local shiftDown = true
local function click(button)
	shown = nil
	return run(C.WRAP_CLICK, { self = drop, control = ctl, button = button, IsShiftKeyDown = function() return shiftDown end })
end
check("Shift+Click on Drop All: the flyout opens, no totem drops", click("LeftButton") == false and shown == true)
shiftDown = false
check("a plain click: drops as usual", click("LeftButton") == nil and shown == nil)
shiftDown, under = true, false
check("a Drop All key with Shift, the mouse elsewhere: still drops", click("LeftButton") == nil and shown == nil)
under = true
check("Shift with the other click: no flyout", click("RightButton") == nil and shown == nil)
ctl.attrs.spOpener, ctl.attrs.spOpenerShift = "RightButton", nil
shiftDown = false
check("Right-Click: a right-click opens it", click("RightButton") == false and shown == true)
check("Right-Click: a left-click drops as usual", click("LeftButton") == nil and shown == nil)
-- the tooltips say the click
local lines
local oldAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(tt, text, ...) if lines then lines[#lines + 1] = tostring(text) end return oldAdd(tt, text, ...) end
local function tip()
	lines = {}
	SP:DropAllTooltip(D)
	local t = table.concat(lines, "\n")
	lines = nil
	GameTooltip:Hide()
	return t
end
SP.opt.ShowTooltips = true
opensWith("shift", nil)
check("one per click, Shift+Click: the tooltip says so", tip():find("Shift+Click:|r Pick another Call", 1, true) ~= nil)
opensWith("hover", nil)
check("one per click, Hover: no click line", tip():find("Pick another Call", 1, true) == nil)
SP.opt.dropAllUsesTotemSets = nil
SP:UpdateDropAllButton(); __sim.advance(0.3)
opensWith("shift", nil)
local t = tip()
check("casting, Shift+Click: Shift-click no longer says Call of the Ancestors",
	t:find("Shift-click:|r " .. GetSpellInfo(66843), 1, true) == nil and t:find("Shift+Click:|r Pick another Call", 1, true) ~= nil)
check("casting, Shift+Click: Call of the Ancestors still listed", t:find(GetSpellInfo(66843), 1, true) ~= nil)
check("casting, Shift+Click: Right-click still Totemic Recall", t:find("Right-click:|r " .. GetSpellInfo(36936), 1, true) ~= nil)
opensWith("right", nil)
t = tip()
check("casting, Right-Click: right-click picks a Call, no Totemic Recall", t:find("Right-click:|r Pick another Call", 1, true) ~= nil
	and t:find("Right-click:|r " .. GetSpellInfo(36936), 1, true) == nil)
check("casting, Right-Click: Shift-click still Call of the Ancestors", t:find("Shift-click:|r " .. GetSpellInfo(66843), 1, true) ~= nil)
GameTooltip.AddLine = oldAdd
SP.opt.dropAllUsesTotemSets = false
opensWith(nil, nil)
SP:UpdateDropAllButton(); __sim.advance(0.3)

-- ---- 6c · (the owner: "can we make DIFFERENT drop orders?") each Call's own drop order
local function elems(steps) local t = {} for i, s in ipairs(steps or {}) do t[i] = s.element end return table.concat(t, ",") end
checkEq("to start, Ancestors drops in Call of the Elements' order", elems((SP:CallDropList(2))), "1,2,3,4")
SP.opt.callDropOrders = { [2] = { order = { 4, 3, 2, 1 }, skip = { [2] = true } } }
SP:UpdateDropAllButton(); __sim.advance(0.3)
local stA, textA = SP:CallDropList(2)
checkEq("Ancestors' own order: Air, Water, Earth (Fire skipped)", elems(stA), "4,3,1")
checkEq("the Call flyout's Ancestors list follows it", H:GetAttribute("seq2"), "/castsequence " .. textA)
checkEq("Call of the Elements keeps its own order", elems((SP:CallDropList(1))), "1,2,3,4")
checkEq("Spirits still follows Call of the Elements", elems((SP:CallDropList(3))), "1,2,3,4")
checkEq("your bar on Elements: Drop All as before", D:GetAttribute("macrotext"), "/castsequence " .. wantText(i1))
if KA then checkEq("the Ancestors key drops in Ancestors' order", KA:GetAttribute("macrotext"), "/castsequence " .. textA) end
SP:SelectCall(2); __sim.advance(0.3)
local stBar, textBar = SP:CallDropList(2)
checkEq("your bar on Ancestors: Drop All drops in Ancestors' order", D:GetAttribute("macrotext"), "/castsequence " .. textBar)
checkEq("and its steps (the icon and tooltip) too", elems(SP.dropAllSequence), elems(stBar))
local bodiesO = {}
SP.CreateOrUpdateMacro = function(self, name, icon, body) bodiesO[name] = body return was.macro(self, name, icon, body) end
SP:UpdateSPMacros()
SP.CreateOrUpdateMacro = was.macro
local dropBody = bodiesO[SP.MacroNames and SP.MacroNames.DropAll or "SP_DropAll"]
check("SP_DropAll drops in the order of the Call your bar is on", dropBody and dropBody:find(textBar, 1, true) ~= nil)
SP.opt.callDropOrders = { [2] = { order = { 1, 2 } } }
checkEq("a broken own order: Call of the Elements' is used", table.concat((SP:DropAllOrder(2)), ","), "1,2,3,4")
SP.opt.callDropOrders = nil
SP:SelectCall(1); __sim.advance(0.3)
SP:UpdateDropAllButton(); __sim.advance(0.3)
checkEq("back to following: Ancestors in Call of the Elements' order", elems((SP:CallDropList(2))), "1,2,3,4")

-- ---- 7 · Show Extra Totem Bars, one per click
SP:SetCallBarTicked(2, true); SP:SetCallBarTicked(3, true); __sim.advance(0.5)
local D2, D3 = _G.ShamanPowerCallBar2DropAll, _G.ShamanPowerCallBar3DropAll
check("setup: the extra bars show", D2 and D3 and D2:IsVisible() and D3:IsVisible())
if D2 and D3 then
	checkEq("Ancestors' bar: its Drop All drops its totems one per click", D2:GetAttribute("macrotext1"), "/castsequence " .. wantText(i2))
	checkEq("Spirits' bar too", D3:GetAttribute("macrotext1"), "/castsequence " .. wantText(i3))
	check("their Drop All casts no Call", D2:GetAttribute("type1") == "macro" and D2:GetAttribute("spell1") == nil)
	checkEq("Ancestors' Drop All icon: its next totem", D2.icon:GetTexture(), firstIcon(i2))
	if KA then checkEq("the Ancestors key runs the same macro as its bar's Drop All", KA:GetAttribute("macrotext"), D2:GetAttribute("macrotext1")) end
	check("Show Call Icon In Corner: on the extra bars too", D2.spCallCorner and D2.spCallCorner:IsShown()
		and D2.spCallCorner:GetTexture() == GetSpellTexture(66843) and D3.spCallCorner:GetTexture() == GetSpellTexture(66844))
	check("and on your bar (Elements)", D.spCallCorner:IsShown() and D.spCallCorner:GetTexture() == GetSpellTexture(66842))
	local steps2 = SP:DropAllSteps(i2)
	SP:DropAllOwnCast(steps2[1].spellID); __sim.advance(0.1)
	checkEq("Ancestors' bar: one totem down, its icon the next one", D2.icon:GetTexture(), steps2[2] and steps2[2].icon)
	W.fireEvent("PLAYER_REGEN_ENABLED"); __sim.advance(0.1)
	checkEq("a fight's end: back to its first", D2.icon:GetTexture(), steps2[1].icon)
	-- SP_Ancestors follows its bar's Drop All
	local bodies = {}
	SP.CreateOrUpdateMacro = function(self, name, icon, body) bodies[name] = body return was.macro(self, name, icon, body) end
	SP:UpdateSPMacros()
	check("setup: SP_Ancestors is made (its bar is on)", bodies.SP_Ancestors ~= nil)
	if bodies.SP_Ancestors then
		check("SP_Ancestors: one per press", bodies.SP_Ancestors:find("/castsequence " .. wantText(i2), 1, true) ~= nil)
	end
	-- (the owner) Spirits' own drop order: its bar's Drop All and its key follow
	SP.opt.callDropOrders = { [3] = { order = { 2, 1, 4, 3 }, skip = {} } }
	SP:UpdateDropAllButton(); __sim.advance(0.5)
	local st3, text3 = SP:CallDropList(3)
	checkEq("Spirits' own order: Fire, Earth, Air, Water", elems(st3), "2,1,4,3")
	checkEq("Spirits' bar's Drop All drops in it", D3:GetAttribute("macrotext1"), "/castsequence " .. text3)
	if KS then checkEq("and the Spirits key", KS:GetAttribute("macrotext"), "/castsequence " .. text3) end
	checkEq("Ancestors' bar keeps Call of the Elements' order", D2:GetAttribute("macrotext1"), "/castsequence " .. wantText(i2))
	SP.opt.callDropOrders = nil
	SP:UpdateDropAllButton(); __sim.advance(0.5)
	-- on: the extra bars cast their Calls, as always
	SP.opt.dropAllUsesTotemSets = nil
	SP:UpdateDropAllButton(); __sim.advance(0.5)
	checkEq("on: Ancestors' bar casts its Call", D2:GetAttribute("spell1"), 66843)
	check("on: no macro on it", D2:GetAttribute("type1") == "spell" and D2:GetAttribute("macrotext1") == nil)
	checkEq("on: its icon is its Call's", D2.icon:GetTexture(), GetSpellTexture(66843))
	check("on: no corners", not D2.spCallCorner:IsShown() and not D.spCallCorner:IsShown())
	bodies = {}
	SP:UpdateSPMacros()
	if bodies.SP_Ancestors then check("on: SP_Ancestors casts its Call", bodies.SP_Ancestors:find("/cast " .. GetSpellInfo(66843), 1, true) ~= nil) end
	SP.CreateOrUpdateMacro = was.macro
end
SP:SetCallBarTicked(2, false); SP:SetCallBarTicked(3, false); __sim.advance(0.3)

-- ---- put back
SP:SetCallFlyout(false); __sim.advance(0.2)
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = savedAssign[e] end
for k, v in pairs(was.opt) do SP.opt[k] = v end
SP.db.char.callPage = was.page
for id, v in pairs(was.known) do A.known[id] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SecureHandlerWrapScript, SecureHandlerUnwrapScript = was.wrap, was.unwrap
SPCompat.snippetOverride = was.snippets
QueryCastSequence = was.query
SP.CreateOrUpdateMacro = was.macro
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
