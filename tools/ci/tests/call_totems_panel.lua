-- client: forever
-- (3.0.9.26, A149) Right-click a Call in Drop All's Call flyout: its totems panel. A left-click still switches Drop All;
-- a right-click opens the panel (no switch), a second one closes it, another Call's moves it; the lit totem per
-- element is that Call's; a click sets that Call's totem (its slot, not Drop All's Call), in a fight through the
-- secure path, saved when the fight ends. Nothing with Call Flyout on Drop All off. The sim runs no secure snippets:
-- the Lua side runs on the real frames, the snippets against stand-in frames at the end. The sim has no Blizzard
-- totem bar: its three pages are made here (as call_flyout.lua does).
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.SelectCall and SP.RefreshCallFlyout and SP.CallFlyoutSnippets) then skip("no Call flyout here") end
local C = SP.CallFlyoutSnippets
if not C.TOGGLE then skip("no Call totems panel here") end

-- ---- Blizzard's totem bar, three pages of four slots
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	known = {}, opt = {}, page = SP.db.char.callPage, snippets = SPCompat.snippetOverride,
}
SPCompat.snippetOverride = "on"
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
for _, k in ipairs({ "dropAllCallFlyout", "dropAllUsesTotemSets", "totemSetsSyncAssignments", "showTotemFlyouts",
	"ShowTooltips" }) do was.opt[k] = SP.opt[k] end
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments, SP.opt.showTotemFlyouts = nil, nil, true
SP.opt.ShowTooltips = true
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)

-- the totems you know, per element (flyout order), and two picks per element
local known, i1, i2 = {}, {}, {}
for e = 1, 4 do
	known[e] = {}
	for _, idx in ipairs(SP:FlyoutOrder(e)) do
		if idx > 0 and SP:KnowsTotem(e, idx) then known[e][#known[e] + 1] = idx end
	end
	i1[e], i2[e] = known[e][1], known[e][2]
end
local function spell(e, idx) return SP:GetTotemSpell(e, idx) end
local savedAssign = {}
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
for e = 1, 4 do savedAssign[e] = ShamanPower_Assignments[SP.player][e] end
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = i1[e] end
SP:UpdateDropAllButton(); __sim.advance(0.2)
for e = 1, 4 do slots[slotOf(2, e)] = spell(e, i2[e]); slots[slotOf(3, e)] = spell(e, i1[e]) end

-- ---- off: nothing
SP:SetCallFlyout(false); __sim.advance(0.2)
check("off: no panel made", SP.callTotemsPanel == nil and _G.SPCALLT2 == nil)

-- ---- on: the panel, the Call buttons' clicks (the totem buttons' script wraps counted on the way)
local wrapWas = SecureHandlerWrapScript
local wrapped = {}
SecureHandlerWrapScript = function(f, script, header, pre)
	if type(f) == "table" and type(f.GetName) == "function" and (f:GetName() or ""):find("^SPCTB") then
		wrapped[f] = { script, header, pre }
	end
	return wrapWas(f, script, header, pre)
end
SP:SetCallFlyout(true); __sim.advance(0.2)
SecureHandlerWrapScript = wrapWas
local B = SP.callFlyoutButtons
local p = SP.callTotemsPanel
check("on: the panel is made, hidden", p ~= nil and not p:IsShown())
if not p then finish() end
local allWrapped, anyButton = true, false
for _, b in pairs(SP.callTotemsPanelButtons or {}) do
	anyButton = true
	local w = wrapped[b]
	if not (w and w[1] == "OnClick" and w[2] == p and w[3] == C.PICK) then allWrapped = false end
end
check("every totem button's click is wrapped with the pick snippet, the panel its header", anyButton and allWrapped)
local function clicks(b) local s = __sim.W.ST[b] return s and s.clicks and table.concat(s.clicks, ",") or "" end
local one = _G["SPCTB1_" .. i1[1]]
checkEq("a totem acts on the release only", clicks(one), "AnyUp")
checkEq("its action on the release too", one:GetAttribute("useOnKeyDown"), false)
for page = 1, 3 do
	checkEq("left-click still switches (" .. page .. ")", B[page]:GetAttribute("macrotext1"), "/click SPCALLR" .. page)
	checkEq("right-click opens the panel (" .. page .. ")", B[page]:GetAttribute("macrotext2"), "/click SPCALLT" .. page)
	local t = _G["SPCALLT" .. page]
	check("the toggler (" .. page .. ")", t and t:GetAttribute("_onclick") == C.TOGGLE and t:GetFrameRef("panel") == p
		and t:GetAttribute("spPage") == page)
	check("the panel knows each Call (" .. page .. ")", p:GetFrameRef("cb" .. page) == B[page])
end
checkEq("the Call buttons' leave waits for the panel", B[2]:GetAttribute("_onleave"), C.LEAVE_CALL)
checkEq("the holder knows the panel", SP.callFlyoutHeader:GetFrameRef("sppanel"), p)
checkEq("Esc's target", _G.ShamanPowerCallTotemsClose and _G.ShamanPowerCallTotemsClose:GetAttribute("_onclick"), C.PANEL_CLOSE)

-- ---- the rows: every totem you know, in your flyout order, flyout-sized, the slot rule's attributes
local size = SP:TotemFlyoutButtonSize()
local n, rowsOK, sizeOK, orderOK = 0, true, true, true
for e = 1, 4 do
	local lastX
	for k, idx in ipairs(known[e]) do
		local b = _G["SPCTB" .. e .. "_" .. idx]
		if not (b and b:IsShown()) then rowsOK = false
		else
			n = n + 1
			if p:GetFrameRef("b" .. n) ~= b then rowsOK = false end
			if math.abs(b:GetWidth() - size) > 0.01 then sizeOK = false end
			local x = b:GetLeft()
			if lastX and x and not (x > lastX) then orderOK = false end
			lastX = x
			if b:GetAttribute("spBase") ~= slotOf(1, e) or b:GetAttribute("spElement") ~= e then rowsOK = false end
			if b:GetAttribute("spCast") ~= (GetSpellInfo(spell(e, idx))) then rowsOK = false end
		end
	end
end
check("every known totem has its button, in order", rowsOK and orderOK)
check("flyout-sized", sizeOK)
checkEq("the snippet's count", p:GetAttribute("spN"), n)
-- no text but the title (the owner, 12-30: "no no extra text"); the bottom edge a side pad under the last row
local function onlyTitle()
	local found = {}
	local function scan(f)
		for _, r in ipairs({ f:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" and r ~= p.spTitle then found[#found + 1] = tostring(r:GetText()) end
		end
	end
	scan(p)
	for _, box in ipairs(p.spBoxes or {}) do scan(box) end
	return #found == 0, table.concat(found, " | ")
end
local function bottomPad()
	local low
	for _, b in pairs(SP.callTotemsPanelButtons or {}) do
		if b.spIn and b:GetBottom() and (not low or b:GetBottom() < low) then low = b:GetBottom() end
	end
	return low and p:GetBottom() and (low - p:GetBottom())
end
check("no text but the title (none excluded)", onlyTitle())
check("no hint fields left", p.spHint == nil and p.spHintKept == nil)
p:ClearAllPoints()   -- (placed as its right-click places it, to be measured)
p:SetPoint(p:GetAttribute("spPoint"), B[2], p:GetAttribute("spRelPoint"), p:GetAttribute("spX"), p:GetAttribute("spY"))
local pad = bottomPad()
check("the bottom edge: the side pad under the last row", pad and math.abs(pad - 10) < 0.6, pad)
check("nothing cut: the panel holds its title", p:GetWidth() >= p.spTitle:GetStringWidth() + 20)
check("where it opens", p:GetAttribute("spPoint") ~= nil and p:GetAttribute("spRelPoint") ~= nil)

-- ---- Also Show (a totem's rank copy on the bar's flyout, 3.0.9.26): not a Call choice (a Call's slot drops its
-- totem's top rank), the rows stay as they are
check("Also Show: its API is here (SetTotemCopy, TotemCopyIndex)", SP.SetTotemCopy ~= nil and SP.TotemCopyIndex ~= nil)
if SP.SetTotemCopy and SP.TotemCopyIndex then
	local fid = spell(2, i1[2])
	SP:SetTotemCopy(fid, 1, true); __sim.advance(0.3)
	local copyIdx = SP:TotemCopyIndex(i1[2], 1)
	check("Also Show: the copy is not in the panel", _G["SPCTB2_" .. copyIdx] == nil)
	checkEq("Also Show: the rows as before", p:GetAttribute("spN"), n)
	SP:SetTotemCopy(fid, 1, false); __sim.advance(0.3)
end

-- ---- a pull with nothing changed reads nothing; a Call changed while the panel is closed is read at the next pull,
-- so its first open in that fight lights the new totem (round 2 review, nit 3)
local callTotemsWas = SP.CallTotems
local reads = 0
SP.CallTotems = function(...) reads = reads + 1 return callTotemsWas(...) end
__sim.advance(0.3)
reads = 0
__sim.setCombat(true); __sim.advance(0.1)
checkEq("a pull with nothing changed reads no Call", reads, 0)
__sim.setCombat(false); __sim.advance(1)
local w2 = SP:CallTotems(2)[3]
local wNew
for _, idx in ipairs(known[3]) do if idx ~= w2 then wNew = idx break end end
SP:SetCallTotem(2, 3, wNew)                              -- (Totem Bar > Bar's Ancestors line, the panel closed)
reads = 0
__sim.setCombat(true); __sim.advance(0.1)
check("a Call changed since: the pull reads the Calls", reads > 0)
SP.CallTotems = callTotemsWas
p:SetAttribute("spPage", 2)
p:Show()
B[2]:GetScript("PostClick")(B[2], "RightButton", false)
local litNow
for _, idx in ipairs(known[3]) do
	local b = _G["SPCTB3_" .. idx]
	if b.spLit:IsShown() then litNow = idx end
end
checkEq("its first open in the fight lights the new totem", litNow, wNew)
p:Hide()
__sim.setCombat(false); __sim.advance(1)
SP:SetCallTotem(2, 3, w2); __sim.advance(0.3)

-- ---- open for Ancestors (the snippet's part done here): the lit totems are Ancestors', Drop All stays on Elements
local function open(page)
	p:SetAttribute("spPage", page)
	p:ClearAllPoints()
	p:SetPoint(p:GetAttribute("spPoint"), B[page], p:GetAttribute("spRelPoint"), p:GetAttribute("spX"), p:GetAttribute("spY"))
	p:Show()
	B[page]:GetScript("PostClick")(B[page], "RightButton", false)
end
local function litIn(e)
	local out
	for _, idx in ipairs(known[e]) do
		local b = _G["SPCTB" .. e .. "_" .. idx]
		if b.spLit:IsShown() then
			if out then return "two" end
			out = idx
		end
	end
	return out
end
local function lits() local t = {} for e = 1, 4 do t[e] = tostring(litIn(e)) end return table.concat(t, ",") end
local function idxs(set) local t = {} for e = 1, 4 do t[e] = tostring(set[e]) end return table.concat(t, ",") end
open(2)
check("right-click: no switch", SP.db.char.callPage == nil)
checkEq("the title is the Call", p.spTitle:GetText(), (GetSpellInfo(66843)))
checkEq("Ancestors' totems are lit", lits(), idxs(i2))
check("its Call is lit in the flyout", B[2].spLitEdge:IsShown() and not B[3].spLitEdge:IsShown())

-- ---- press, drag off, release elsewhere: the game sends no click (release only); a press that did reach it does nothing
local fireBtn = _G["SPCTB2_" .. i1[2]]
fireBtn:GetScript("PostClick")(fireBtn, "LeftButton", true)
__sim.advance(0.1)
checkEq("a press alone picks nothing", slots[slotOf(2, 2)], spell(2, i2[2]))
checkEq("a press alone moves no lit edge", litIn(2), i2[2])
-- ---- a pick out of a fight (the release): Ancestors' slot, nothing else
fireBtn:GetScript("PostClick")(fireBtn, "LeftButton", false)
__sim.advance(0.2)
checkEq("the pick is Ancestors' Fire now", slots[slotOf(2, 2)], spell(2, i1[2]))
check("Drop All stays on Elements", SP.db.char.callPage == nil)
checkEq("your assignments untouched", ShamanPower_Assignments[SP.player][2], i1[2])
checkEq("Elements untouched", slots[slotOf(1, 2)], spell(2, i1[2]))
checkEq("the lit edge moved", litIn(2), i1[2])
check("the panel stays open", p:IsShown())
local rb = _G["SPCTB3_" .. i1[3]]
rb:GetScript("PostClick")(rb, "RightButton", false)
checkEq("a right-click on a totem picks nothing", slots[slotOf(2, 3)], spell(3, i2[3]))

-- ---- the Call your bar is on: a pick is your assignment, as the bar's flyouts
open(1)
checkEq("Elements' lit totems are your assignments", lits(), idxs(i1))
local eb = _G["SPCTB1_" .. i2[1]]
eb:GetScript("PostClick")(eb, "LeftButton", false)
__sim.advance(0.2)
checkEq("Elements' pick is your assignment", ShamanPower_Assignments[SP.player][1], i2[1])
checkEq("and Elements drops it", slots[slotOf(1, 1)], spell(1, i2[1]))
check("still on Elements", SP.db.char.callPage == nil)
SP:ApplyAssignment(1, i1[1]); __sim.advance(0.2)

-- ---- a change by other code while it is open: the panel follows
open(2)
SP:SetCallTotem(2, 4, i2[4] == litIn(4) and i1[4] or i2[4])
__sim.advance(0.2)
checkEq("Totem Bar > Bar's change shows in the panel", litIn(4), SP:CallTotems(2)[4])

-- ---- in a fight: Spirits' pick waits for the fight's end, the panel shows it at once
open(3)
__sim.setCombat(true); __sim.advance(0.1)
local wb = _G["SPCTB3_" .. i2[3]]
wb:GetScript("PostClick")(wb, "LeftButton", false)
checkEq("in a fight: lit at once", litIn(3), i2[3])
check("in a fight: Drop All stays on Elements", SP.db.char.callPage == nil)
check("in a fight: your assignments wait", (SP.pendingAssignments or {})[3] == nil)
-- the Call your bar is on, in a fight: as a flyout pick (pending)
open(1)
local ab = _G["SPCTB4_" .. i2[4]]
ab:GetScript("PostClick")(ab, "LeftButton", false)
checkEq("in a fight: Elements' pick waits as a flyout pick", (SP.pendingAssignments or {})[4], i2[4])
checkEq("in a fight: lit at once (Elements)", litIn(4), i2[4])
__sim.setCombat(false); __sim.advance(1)
checkEq("the fight over: Spirits' pick saved", slots[slotOf(3, 3)], spell(3, i2[3]))
checkEq("the fight over: Elements' pick is your assignment", ShamanPower_Assignments[SP.player][4], i2[4])
check("still on Elements after the fight", SP.db.char.callPage == nil)

-- ---- review case: a panel pick for a Call, that Call put on Drop All, a newer pick on the bar, back to Elements,
-- all in one fight: the fight's end keeps the newer pick (the panel's older one is the bar's since the switch)
local function other(e, notA, notB)
	for _, idx in ipairs(known[e]) do if idx ~= notA and idx ~= notB then return idx end end
end
local w0 = SP:CallTotems(3)[3]
local wB = other(3, w0)
local wC = other(3, w0, wB)
__sim.setCombat(true); __sim.advance(0.1)
open(3)
local bB = _G["SPCTB3_" .. wB]
bB:GetScript("PostClick")(bB, "LeftButton", false)
slots[slotOf(3, 3)] = spell(3, wB)                       -- (its secure action: Spirits' Water slot)
B[3]:GetScript("PostClick")(B[3], "LeftButton", false)   -- Spirits onto Drop All
checkEq("in a fight: Spirits on Drop All", SP.db.char.callPage, 3)
checkEq("in a fight: the panel's pick is the bar's now", (SP.pendingAssignments or {})[3], wB)
SP.pendingAssignments[3] = wC                            -- a newer pick on the bar's own Water flyout
slots[slotOf(3, 3)] = spell(3, wC)                       -- (its SPFM helper: Spirits' Water slot)
SP:MarkAssignedInFlyout(3)
B[1]:GetScript("PostClick")(B[1], "LeftButton", false)   -- back to Elements
__sim.setCombat(false); __sim.advance(1)
checkEq("the fight over: Spirits keeps the newer pick", slots[slotOf(3, 3)], spell(3, wC))
check("the fight over: back on Elements", SP.db.char.callPage == nil)

-- ---- review case: an element Exclude from Drop All keeps out, picked for a Call that then goes on Drop All in the
-- fight: the bar takes the panel's pick when the fight ends (the Call's kept totem)
SP:SetDropAllExclude(3, true); __sim.advance(0.3)
check("Exclude one: no text but the title", onlyTitle())
local padOne = bottomPad()
check("Exclude one: the bottom edge a side pad under the last row", padOne and math.abs(padOne - 10) < 0.6, padOne)
SP:SetDropAllExclude(4, true); __sim.advance(0.3)
check("Exclude two: no text but the title", onlyTitle())
SP:SetDropAllExclude(4, false); __sim.advance(0.3)
local k0 = SP:CallTotems(3)[3]
local kX = other(3, k0, ShamanPower_Assignments[SP.player][3])
__sim.setCombat(true); __sim.advance(0.1)
open(3)
local bX = _G["SPCTB3_" .. kX]
bX:GetScript("PostClick")(bX, "LeftButton", false)
checkEq("Exclude, in a fight: lit at once", litIn(3), kX)
B[3]:GetScript("PostClick")(B[3], "LeftButton", false)   -- Spirits onto Drop All
__sim.setCombat(false); __sim.advance(1)
checkEq("Exclude: the fight over, Spirits is on the bar", SP.db.char.callPage, 3)
checkEq("Exclude: the bar took the panel's pick", ShamanPower_Assignments[SP.player][3], kX)
SP:SelectCall(1); __sim.advance(0.3)
SP:SetDropAllExclude(3, false); __sim.advance(0.3)
check("no Exclude again: no text but the title", onlyTitle())

-- ---- review case: Air while twisting, picked for a Call that then goes on Drop All in the fight: saved at the end
local twistWas = SP.opt.enableTotemTwisting
SP.opt.enableTotemTwisting = true
local a0 = SP:CallTotems(3)[4]
local aY = other(4, a0, ShamanPower_Assignments[SP.player][4])
__sim.setCombat(true); __sim.advance(0.1)
open(3)
local bY = _G["SPCTB4_" .. aY]
bY:GetScript("PostClick")(bY, "LeftButton", false)
B[3]:GetScript("PostClick")(B[3], "LeftButton", false)   -- Spirits onto Drop All (the twist keeps Air)
__sim.setCombat(false); __sim.advance(1)
checkEq("Twisting: the fight over, Spirits is on the bar", SP.db.char.callPage, 3)
checkEq("Twisting: Air is the panel's pick", ShamanPower_Assignments[SP.player][4], aY)
SP.opt.enableTotemTwisting = twistWas
SP:SelectCall(1); __sim.advance(0.3)
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = i1[e] end
SP:UpdateDropAllButton(); __sim.advance(0.3)

-- ---- round 2 review, nit 2: a Call whose page was never readable (no copy of its totems): a pick in a fight makes
-- one, so a switch to that Call later in the fight still puts the pick on the bar
__sim.setCombat(true); __sim.advance(0.1)
C.sets[3] = nil
open(3)
local uW = other(3, litIn(3), ShamanPower_Assignments[SP.player][3])
local bU = _G["SPCTB3_" .. uW]
bU:GetScript("PostClick")(bU, "LeftButton", false)
check("never readable: the pick makes that Call's copy", C.sets[3] ~= nil and C.sets[3][3] == uW)
B[3]:GetScript("PostClick")(B[3], "LeftButton", false)   -- Spirits onto Drop All
checkEq("never readable: the switch puts the pick on the bar", (SP.pendingAssignments or {})[3], uW)
__sim.setCombat(false); __sim.advance(1)
checkEq("never readable: the fight over, the bar has it", ShamanPower_Assignments[SP.player][3], uW)
SP:SelectCall(1); __sim.advance(0.3)
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = i1[e] end
SP:UpdateDropAllButton(); __sim.advance(0.3)

-- ---- the other Call's tooltip would cover the open panel: none while it is open
open(2)
B[3]:Show()
GameTooltip:Hide()
B[3]:GetScript("OnEnter")(B[3])
check("panel open: no Call tooltip over it", not GameTooltip:IsShown())
GameTooltip:Hide()

-- ---- the Call buttons' tooltip: the click lines
p:Hide()
B[2]:Show()
GameTooltip:Hide()
B[2]:GetScript("OnEnter")(B[2])
local lines = {}
for i = 1, GameTooltip:NumLines() do
	local fs = _G["GameTooltipTextLeft" .. i]
	lines[#lines + 1] = fs and fs:GetText() or ""
end
local all = table.concat(lines, "\n")
check("tooltip: left-click line", all:find("|cff00ff00Left-click:|r Switch Drop All to this Call", 1, true) ~= nil, all)
check("tooltip: right-click line", all:find("|cffffcc00Right-click:|r Pick this Call's totems", 1, true) ~= nil, all)
GameTooltip:Hide()

-- ---- left-click on a Call: still switches (PostClick)
B[2]:GetScript("PostClick")(B[2], "LeftButton", false)
__sim.advance(0.2)
checkEq("left-click: Ancestors on Drop All", SP.db.char.callPage, 2)
SP:SelectCall(1); __sim.advance(0.2)

-- ---- the switch off: the panel goes
open(2)
SP:SetCallFlyout(false); __sim.advance(0.2)
check("off: the panel closes", not p:IsShown())

-- ---- the snippets, against stand-in frames
local function frame(attrs)
	local f = { attrs = attrs or {}, refs = {}, kids = {}, shown = false, calls = "" }
	function f:GetAttribute(k) return self.attrs[k] end
	function f:SetAttribute(k, v) self.attrs[k] = v end
	function f:GetFrameRef(k) return self.refs[k] end
	function f:ChildUpdate(id, msg) self.updates = (self.updates or "") .. id .. "=" .. tostring(msg) .. ";" end
	function f:GetChildren() return unpack(self.kids) end
	function f:GetParent() return self.parent end
	function f:IsUnderMouse() return self.mouse and true or false end
	function f:IsShown() return self.shown end
	function f:Show() self.shown = true end
	function f:Hide() self.shown = false end
	function f:ClearAllPoints() self.point = nil end
	function f:SetPoint(a, rel, b, x, y) self.point = { a, rel, b, x, y } end
	function f:RegisterAutoHide(t) self.calls = self.calls .. "reg" .. tostring(t) .. ";" end
	function f:AddToAutoHide(o) self.calls = self.calls .. "add;"; self.autoHideWith = o end
	function f:UnregisterAutoHide() self.calls = self.calls .. "unreg;" end
	function f:ClearBindings() self.calls = self.calls .. "clear;" end
	function f:SetBindingClick(pri, key, name) self.calls = self.calls .. "bind " .. key .. " " .. name .. ";" end
	return f
end
local function run(body, env)
	local fn = assert(loadstring(body))
	env.newtable = function(...) return { ... } end
	setfenv(fn, env)
	return fn()
end
local hdr = frame({ spPage = 1, keep3 = true })
local tbs = {}
for e = 1, 4 do tbs[e] = frame({ spell1 = "Old " .. e, type1 = "spell", spSecureResort = true }); hdr.refs["tb" .. e] = tbs[e] end
tbs[4].attrs.type1 = "macro"
local pn = frame({ spN = 4, spPoint = "BOTTOMLEFT", spRelPoint = "BOTTOMRIGHT", spX = 8, spY = 0, spLinger = 0.5 })
pn.refs.hdr = hdr
local cb = { frame(), frame(), frame() }
for page = 1, 3 do pn.refs["cb" .. page] = cb[page] end
local b1 = frame({ spBase = 80, spElement = 1, spCast = "Strength of Earth Totem" })
local b2 = frame({ spBase = 81, spElement = 2, spNever = true, spCast = "Magma Totem" })
local b3 = frame({ spBase = 82, spElement = 3, spPage1Off = true, spCast = "Mana Spring Totem" })
local b4 = frame({ spBase = 83, spElement = 4, spNoSlot = true, spCast = "" })
pn.refs.b1, pn.refs.b2, pn.refs.b3, pn.refs.b4 = b1, b2, b3, b4
local tog = frame({ spPage = 2 }); tog.refs.panel = pn
run(C.TOGGLE, { self = tog })
check("toggle: opens", pn.shown)
checkEq("toggle: for that Call", pn.attrs.spPage, 2)
check("toggle: beside its Call", pn.point and pn.point[2] == cb[2] and pn.point[1] == "BOTTOMLEFT" and pn.point[4] == 8)
checkEq("toggle: a totem writes that Call's slot", b1.attrs.action1, 84)
checkEq("toggle: with the multi-cast action", b1.attrs.type1, "multispell")
check("toggle: a totem that never writes, doesn't", b2.attrs.type1 == nil)
checkEq("toggle: Follows My Assignments off is Elements' only", b3.attrs.action1, 86)
checkEq("toggle: the auto-hide, with its Call", pn.calls, "reg0.5;add;")
check("toggle: its Call counts as inside", pn.autoHideWith == cb[2])
run(C.TOGGLE, { self = tog })
check("toggle again: closes", not pn.shown)
tog.attrs.spPage = 1
pn.calls = ""
run(C.TOGGLE, { self = tog })
check("Elements' panel: open", pn.shown and pn.attrs.spPage == 1)
check("Elements, Follows My Assignments off, Elements on Drop All: no write", b3.attrs.type1 == nil)
checkEq("Elements' slot", b1.attrs.action1, 80)
local tog3 = frame({ spPage = 3 }); tog3.refs.panel = pn
run(C.TOGGLE, { self = tog3 })
check("another Call's right-click: moves it, stays open", pn.shown and pn.attrs.spPage == 3 and pn.point[2] == cb[3])
checkEq("and its slots", b1.attrs.action1, 88)

-- a pick: the Call on Drop All is the bar's button; another Call goes into the router's memory
pn.attrs.spPage = 1
run(C.PICK, { self = b1, control = pn, button = "LeftButton" })
checkEq("pick, Drop All's Call: the bar's button casts it", tbs[1].attrs.spell1, "Strength of Earth Totem")
checkEq("pick, Drop All's Call: its flyout re-sorts", tbs[1].updates, "assignment=Strength of Earth Totem;relayout=true;")
run(C.PICK, { self = b4, control = pn, button = "LeftButton" })
checkEq("pick, twisting Air: left as it is", tbs[4].attrs.spell1, "Old 4")
pn.attrs.spPage = 2
tbs[3].attrs.spell1 = "Old 3"
run(C.PICK, { self = b3, control = pn, button = "LeftButton" })
checkEq("pick, another Call: the router learns it", hdr.attrs.p2e3, "Mana Spring Totem")
checkEq("pick, another Call: the bar untouched", tbs[3].attrs.spell1, "Old 3")
run(C.PICK, { self = b4, control = pn, button = "LeftButton" })
check("pick, a totem that Call's slot does not take: nothing", hdr.attrs.p2e4 == nil)
check("pick: a right-click does nothing", run(C.PICK, { self = b1, control = pn, button = "RightButton" }) == false)
hdr.attrs.p2e1 = nil
check("pick: a press does nothing", run(C.PICK, { self = b1, control = pn, button = "LeftButton", down = true }) == false
	and hdr.attrs.p2e1 == nil)

-- open / close: Esc bound and given back; the flyout closes with it unless the mouse is on it
pn.calls = ""
run(C.PANEL_SHOW, { self = pn })
checkEq("open: Esc closes it", pn.calls, "bind ESCAPE ShamanPowerCallTotemsClose;")
local holder = frame()
local call2 = frame({ spFlyoutProtocol = true })
holder.kids = { call2, pn }
pn.parent, pn.shown, pn.calls = holder, false, ""
run(C.PANEL_HIDE, { self = pn })
checkEq("closed: the auto-hide and Esc given back", pn.calls, "unreg;clear;")
checkEq("closed: the flyout closes too", holder.updates, "show=false;")
holder.updates = nil
call2.shown, call2.mouse = true, true
run(C.PANEL_HIDE, { self = pn })
check("closed with the mouse on a Call: the flyout stays", holder.updates == nil)
pn.shown = true
run(C.PANEL_HIDE, { self = pn })
check("its bar gone: it shuts too", not pn.shown)
call2.mouse = false
-- the flyout's leave waits while it is open
call2.parent = holder
holder.refs.sppanel = pn
pn.shown = true
holder.updates = nil
run(C.LEAVE_CALL, { self = call2 })
check("leave with the panel open: the flyout stays", holder.updates == nil)
run(C.WRAP_LEAVE_CALL, { self = frame(), control = holder })
check("Drop All's leave with the panel open: the flyout stays", holder.updates == nil)
pn.shown = false
run(C.LEAVE_CALL, { self = call2 })
checkEq("leave, panel closed: as before", holder.updates, "show=false;")
pn.shown = true
run(C.PANEL_CHILD_SHOW, { self = pn, message = true })
check("the flyout opening leaves it as it is", pn.shown)
run(C.PANEL_CHILD_SHOW, { self = pn, message = false })
check("the flyout closing closes it", not pn.shown)
pn.shown = true
local x = frame(); x.refs.panel = pn
run(C.PANEL_CLOSE, { self = x })
check("Esc closes it", not pn.shown)
pn.calls = ""
pn.attrs.spPage = 3
run(C.PANEL_ENTER, { self = pn })
check("the mouse back on it: the auto-hide again, with its Call", pn.calls == "reg0.5;add;" and pn.autoHideWith == cb[3])

-- ---- put back
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = savedAssign[e] end
for k, v in pairs(was.opt) do SP.opt[k] = v end
SP.db.char.callPage = was.page
SP.pendingAssignments = nil
for id, v in pairs(was.known) do A.known[id] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SPCompat.snippetOverride = was.snippets
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
