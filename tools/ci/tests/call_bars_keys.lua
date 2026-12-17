-- client: forever
-- (3.0.9.24, Klown on Discord: "I can get the second bar up but I can't keybind to it ... second won't let me
-- keybind at all") Show Extra Totem Bars: Keybind Mode lights up each extra bar's buttons too. Its Drop All takes its
-- Call's own key (Key Bindings > ShamanPower > Call of the ...), its totems and their flyout totems a key on the button
-- itself (as Quick Totems), and the bar shows that key. Call Flyout on Drop All says why it can't change (it does
-- nothing while extra bars show).
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.SetCallBarTicked and SP.CallBarsPages and SP.CallBarKeyButtons and SP.SetKeybindMode) then skip("no Call Bars here") end

-- ---- Blizzard's totem bar, three pages of four slots (as call_bars.lua makes it)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	known = {}, opt = {}, page = SP.db.char.callPage, spots = SP.opt.display and SP.opt.display.callBarSpots,
	wrap = rawget(_G, "SecureHandlerWrapScript"), unwrap = rawget(_G, "SecureHandlerUnwrapScript"), snippets = SPCompat.snippetOverride,
	set = SetBinding, setClick = SetBindingClick, save = SaveBindings, key = GetBindingKey,
}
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
	"showTotemFlyouts", "showButtonKeybinds" }) do was.opt[k] = SP.opt[k] end
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments, SP.opt.showTotemFlyouts = nil, nil, true
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)
local i2, i3 = {}, {}
for e = 1, 4 do
	local keys = {}
	for idx in pairs(SP.Totems[e]) do keys[#keys + 1] = idx end
	table.sort(keys)
	i2[e], i3[e] = keys[2], keys[3] or keys[1]
end
for e = 1, 4 do slots[slotOf(2, e)] = SP:GetTotemSpell(e, i2[e]); slots[slotOf(3, e)] = SP:GetTotemSpell(e, i3[e]) end
SP.db.char.callPage = nil
SP.opt.callBarShown = nil
SP:SetCallBarTicked(2, true); SP:SetCallBarTicked(3, true); __sim.advance(0.3)
local function shown(p) local f = _G["ShamanPowerCallBar" .. p] return f ~= nil and f:IsShown() end
check("setup: the Ancestors and Spirits bars show", shown(2) and shown(3))

-- ---- what Keybind Mode gets
local list = SP:CallBarKeyButtons()
local by = {}
for _, it in ipairs(list) do by[it[1]:GetName()] = it[2] end
checkEq("Ancestors' Drop All: its Call's key", by.ShamanPowerCallBar2DropAll, "SHAMANPOWER_CALL_ANCESTORS")
checkEq("Spirits' Drop All: its Call's key", by.ShamanPowerCallBar3DropAll, "SHAMANPOWER_CALL_SPIRITS")
checkEq("Spirits' Earth totem: a key on the button", by.ShamanPowerCallBar3Totem1, "CLICK ShamanPowerCallBar3Totem1:LeftButton")
checkEq("Ancestors' Air totem: a key on the button", by.ShamanPowerCallBar2Totem4, "CLICK ShamanPowerCallBar2Totem4:LeftButton")

-- ---- Keybind Mode: hover a button, press a key
local bound = {}
SetBinding = function(key, action) if key and action then bound[key] = action end return true end
SetBindingClick = function(key, name, mouse) if key then bound[key] = "CLICK " .. tostring(name) .. ":" .. tostring(mouse) end return true end
SaveBindings = function() end
SP:SetKeybindMode(true); __sim.advance(0.1)
local cap = _G.ShamanPowerKeybindCapture
local press = cap and cap:GetScript("OnKeyDown")
check("Keybind Mode is open", SP:KeybindModeActive() and press ~= nil)
if press then
	__sim.W.hovered = _G.ShamanPowerCallBar2DropAll; __sim.advance(0.1)
	press(cap, "F")
	checkEq("F over Ancestors' Drop All: Call of the Ancestors' key", bound.F, "SHAMANPOWER_CALL_ANCESTORS")
	__sim.W.hovered = _G.ShamanPowerCallBar3Totem1; __sim.advance(0.1)
	press(cap, "G")
	checkEq("G over Spirits' Earth totem: that button's key", bound.G, "CLICK ShamanPowerCallBar3Totem1:LeftButton")
	__sim.W.hovered = _G.ShamanPowerTotemBtn1; __sim.advance(0.1)
	press(cap, "H")
	checkEq("the main bar as before", bound.H, "SHAMANPOWER_EARTH_TOTEM")
end
__sim.W.hovered = nil
SP:SetKeybindMode(false); __sim.advance(0.1)

-- ---- the totem bar hidden when Keybind Mode opens (Hide Out of Combat, as most players have it): Keybind Mode
-- shows it, and the extra bars with it, and they take keys too
SP.totemBarHidden = true; SP.autoButton:Hide()
bound = {}
SP:SetKeybindMode(true); __sim.advance(0.1)
press = cap and cap:GetScript("OnKeyDown")
check("bar hidden first: Keybind Mode shows it", SP.autoButton:IsShown())
check("bar hidden first: the extra bar shows with it", _G.ShamanPowerCallBar2DropAll:IsVisible() and _G.ShamanPowerCallBar3Totem1:IsVisible())
if press then
	__sim.W.hovered = _G.ShamanPowerCallBar2DropAll; __sim.advance(0.1)
	press(cap, "J")
	checkEq("bar hidden first: J over Ancestors' Drop All", bound.J, "SHAMANPOWER_CALL_ANCESTORS")
	__sim.W.hovered = _G.ShamanPowerCallBar3Totem2; __sim.advance(0.1)
	press(cap, "K")
	checkEq("bar hidden first: K over Spirits' Fire totem", bound.K, "CLICK ShamanPowerCallBar3Totem2:LeftButton")
end
__sim.W.hovered = nil
SP:SetKeybindMode(false); __sim.advance(0.1)

-- ---- the bar shows the key
SP.opt.showButtonKeybinds = true
GetBindingKey = function(action)
	if action == "CLICK ShamanPowerCallBar3Totem1:LeftButton" then return "G" end
	return was.key(action)
end
W.fireEvent("UPDATE_BINDINGS"); __sim.advance(0.2)
local kt = _G.ShamanPowerCallBar3Totem1.keybindText
check("Spirits' Earth totem shows its key", kt and kt:IsShown() and kt:GetText() == "G", tostring(kt and kt:GetText()))
GetBindingKey = was.key

-- ---- Call Flyout on Drop All: grayed while extra bars show, and says why
local opt
local function find(t)
	if type(t) ~= "table" or opt then return end
	if t.name == "Call Flyout on Drop All" and t.type == "toggle" then opt = t return end
	for _, v in pairs(t.args or {}) do find(v) end
end
find(SP.options)
check("Call Flyout on Drop All is there", opt ~= nil)
if opt then
	check("extra bars showing: it can't change", opt.disabled() == true)
	local d = type(opt.desc) == "function" and opt.desc() or opt.desc
	check("and its tip says why", type(d) == "string" and d:find("Can't change right now: Show Extra Totem Bars is on", 1, true) ~= nil)
	SP:SetCallBarTicked(2, false); SP:SetCallBarTicked(3, false); __sim.advance(0.3)
	check("no extra bars: it can change again", opt.disabled() == false)
	d = type(opt.desc) == "function" and opt.desc() or opt.desc
	check("and its tip has no reason line", type(d) == "string" and d:find("Can't change right now", 1, true) == nil)
end

-- ---- put back
SetBinding, SetBindingClick, SaveBindings = was.set, was.setClick, was.save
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
