-- client: forever
-- (3.0.9.22, coredump on Discord 12-02: "how call of the ancestors and call of the elements work when using the gamepad
-- interface of the addon? I assume I can have different sets") Controller mode: three lines in the pad layer, Switch to
-- Call of the Elements / Ancestors / Spirits. Each presses that Call's button in the Call Flyout on Drop All (so the bar,
-- and the controller bar that presses the bar's buttons, take that Call's totems, in fights too: the flyout's own way).
-- No button to start. Only while the Call Flyout is on and the Call is learned. (The Blizzard totem bar is made here, as
-- call_flyout.lua makes it.)
local SP = ShamanPower
local A, W = __sim.A, __sim.W
local Pad, C = SP.ControllerPad, SP.Controller
if not (Pad and C and C.TargetButton and SP.SelectCall and SP.SetCallFlyout) then skip("no controller mode or Calls here") end

-- ---- Blizzard's totem bar, three pages of four slots (as call_flyout.lua)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	wrap = rawget(_G, "SecureHandlerWrapScript"), unwrap = rawget(_G, "SecureHandlerUnwrapScript"),
	known = {}, opt = {}, page = SP.db.char.callPage, snippets = SPCompat.snippetOverride, ctrl = SP.opt.controller,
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
SecureHandlerWrapScript = function() end
SecureHandlerUnwrapScript = function() end
for _, id in ipairs({ 66842, 66843, 66844, 36936 }) do was.known[id] = A.known[id]; A.known[id] = true end
for _, k in ipairs({ "dropAllCallFlyout", "dropAllUsesTotemSets", "totemSetsSyncAssignments", "showTotemFlyouts" }) do was.opt[k] = SP.opt[k] end
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments, SP.opt.showTotemFlyouts, SP.opt.dropAllCallFlyout = nil, nil, true, nil
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)
local i1, i2 = {}, {}
for e = 1, 4 do
	local keys = {}
	for idx in pairs(SP.Totems[e]) do keys[#keys + 1] = idx end
	table.sort(keys)
	i1[e], i2[e] = keys[1], keys[2]
end
local savedAssign = {}
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
for e = 1, 4 do savedAssign[e] = ShamanPower_Assignments[SP.player][e]; ShamanPower_Assignments[SP.player][e] = i1[e] end
for e = 1, 4 do slots[slotOf(2, e)] = SP:GetTotemSpell(e, i2[e]) end   -- Ancestors as set on Blizzard's bar
SP:UpdateDropAllButton(); __sim.advance(0.2)

-- ---- the controller look on, the pad layer as it starts
SP.opt.controller = { enabled = true, look = "always", layout = "dpad", scale = 1.35, glyphs = true,
	binds = { layer = "PADLSHOULDER", earth = "PADDUP", fire = "PADDRIGHT", water = "PADDDOWN", air = "PADDLEFT",
		dropall = "PAD1", picker = "PADRSHOULDER" } }
C:Refresh(); __sim.advance(0.2)
check("the controller look is on", C:IsActive() == true)
local function layer()
	local h, out = Pad.handler, {}
	if not h then return out end
	for i = 1, h:GetAttribute("sp-n") or 0 do
		out[h:GetAttribute("sp-key" .. i)] = { h:GetAttribute("sp-target" .. i), h:GetAttribute("sp-mouse" .. i) }
	end
	return out
end
local names = { "Switch to Call of the Elements", "Switch to Call of the Ancestors", "Switch to Call of the Spirits" }
local inOrder = 0
for i, key in ipairs(Pad.ORDER) do
	local page = tonumber(key:match("^call(%d)$") or "")
	if page then
		inOrder = inOrder + 1
		checkEq("line " .. page .. ": its name", Pad.LABEL[key], names[page])
		check("line " .. page .. ": no button to start", Pad:Get(key) == nil)
		check("line " .. page .. ": after the picker", i > 7)
	end
end
checkEq("three Switch to Call lines on the Controller page", inOrder, 3)
SP.opt.controller.binds.call1, SP.opt.controller.binds.call2 = nil, nil
Pad:UseRecommended()
check("Use The Recommended Buttons: still none (they take no pad button until set)", Pad:Get("call1") == nil and Pad:Get("call2") == nil)
check("Use The Recommended Buttons: the others as before", Pad:Get("dropall") == "PAD1" and Pad:Get("picker") == "PADRSHOULDER")

-- ---- a button set while the Call Flyout is off: nothing to press yet
check("set Y for Ancestors", Pad:Set("call2", "PAD4"))
check("Set X for Elements", Pad:Set("call1", "PAD3"))
local L = layer()
check("Call Flyout off: not laid over the pad", L.PAD4 == nil and L.PAD3 == nil)
check("Call Flyout off: the rest as before", L.PAD1 ~= nil and L.PADDUP ~= nil)

-- ---- Call Flyout on: laid over the pad, pressing the flyout's own Call buttons
SP:SetCallFlyout(true); __sim.advance(0.3)
L = layer()
check("Call Flyout on: Y presses Ancestors' button", L.PAD4 and L.PAD4[1] == "ShamanPowerCallFlyoutBtn2", L.PAD4 and L.PAD4[1])
check("Call Flyout on: X presses Elements' button", L.PAD3 and L.PAD3[1] == "ShamanPowerCallFlyoutBtn1", L.PAD3 and L.PAD3[1])
checkEq("with the left button (its macro)", L.PAD4 and L.PAD4[2], "LeftButton")
local b2 = _G.ShamanPowerCallFlyoutBtn2
check("that button switches the Call in a fight too (its router)", b2 and b2:GetAttribute("type1") == "macro"
	and b2:GetAttribute("macrotext1") == "/click SPCALLR2")

-- ---- a press (the button's own Lua after the click): the bar takes Ancestors, the controller bar shows it
local post = b2 and b2:GetScript("PostClick")
if post then post(b2, "LeftButton", false) end
__sim.advance(0.2)
checkEq("pressed: the bar is on Ancestors", SP.db.char.callPage, 2)
checkEq("pressed: Drop All casts Ancestors", _G.ShamanPowerAutoDropAll:GetAttribute("spell1"), 66843)
local a = ShamanPower_Assignments[SP.player]
check("pressed: the four totems are Ancestors'", a[1] == i2[1] and a[2] == i2[2] and a[3] == i2[3] and a[4] == i2[4])
L = layer()
check("switching Calls keeps the pad layer as it was", L.PAD4 and L.PAD4[1] == "ShamanPowerCallFlyoutBtn2")
local b1 = _G.ShamanPowerCallFlyoutBtn1
post = b1 and b1:GetScript("PostClick")
if post then post(b1, "LeftButton", false) end
__sim.advance(0.2)
check("Elements pressed: back on Elements", SP.db.char.callPage == nil)

-- in a fight: the Call changes at once, its totems follow when it ends (the flyout's own way)
__sim.setCombat(true); __sim.advance(0.1)
post = b2:GetScript("PostClick")
post(b2, "LeftButton", false)
checkEq("in a fight: the Call changes at once", SP.db.char.callPage, 2)
__sim.setCombat(false); __sim.advance(1)
a = ShamanPower_Assignments[SP.player]
check("the fight over: Ancestors' totems", a[1] == i2[1] and a[4] == i2[4])
SP:SelectCall(1); __sim.advance(0.2)

-- ---- a Call not learned: nothing to press
check("set B for Spirits", Pad:Set("call3", "PAD2"))
check("Spirits learned: laid over the pad", layer().PAD2 ~= nil)
A.known[66844] = nil
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.3)
Pad:Apply()
check("Spirits not learned: not laid over the pad", layer().PAD2 == nil)
A.known[66844] = true

-- ---- Call Flyout off again: gone from the pad
SP:SetCallFlyout(false); __sim.advance(0.3)
L = layer()
check("Call Flyout off again: not laid over the pad", L.PAD4 == nil and L.PAD3 == nil)
check("Call Flyout off again: the rest as before", L.PAD1 ~= nil)

-- ---- put back
SP.opt.controller = was.ctrl
C:Refresh(); Pad:Apply()
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = savedAssign[e] end
for k, v in pairs(was.opt) do SP.opt[k] = v end
SP.db.char.callPage = was.page
for id, v in pairs(was.known) do A.known[id] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SecureHandlerWrapScript, SecureHandlerUnwrapScript = was.wrap, was.unwrap
SPCompat.snippetOverride = was.snippets
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
