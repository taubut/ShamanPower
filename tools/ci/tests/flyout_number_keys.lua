-- client: both
-- (3.0.9.24, #51, Dumb on Discord: "I can just get the flyout menu open and then press 1->4 depending on what totem I
-- need to drop") General > Keybinds > Number Keys In Open Flyouts (off to start): while a totem flyout is open, 1, 2,
-- 3... (up to 9) click its totems in the order they sit out from the bar, the same keys in every flyout, in fights too
-- (bound by the buttons' secure code, as Drop Moused-Over Totem is). The totem the button already casts takes none and
-- the ones after it move up; the Empty choice takes none; closing gives every key back. A gold number on each. Not with
-- Blizzard-Style Flyout Arrows. The sim runs no secure code: the snippets run here against stand-ins.
local SP = ShamanPower
if not (SP.FLYOUT_NUM_BIND and SP.UpdateFlyoutHoverKeys and SP.FlyoutNumberLabel) then skip("no flyout number keys here") end
local o = SP.opt
local keep = { snippets = SPCompat.snippetOverride, flyouts = o.showTotemFlyouts, swap = o.swapFlyoutClickButtons, fl = SP.totemFlyouts[1] }

SPCompat.snippetOverride = "on"
o.showTotemFlyouts = true
o.swapFlyoutClickButtons = nil
SP.totemFlyouts[1] = nil
SP:CreateTotemFlyout(1)
SP:SetupKeybindings()
__sim.advance(0.2)
local fl = SP.totemFlyouts[1]
local list = fl and (fl.allButtons or fl.buttons) or {}
local totems, emptyBtn = {}, nil
for _, b in ipairs(list) do
	local i = b:GetAttribute("myTotemIndex") or 0
	if (b.totemIndex or 0) > 0 then totems[#totems + 1] = b elseif b.totemIndex == 0 then emptyBtn = b end
end
emptyBtn = emptyBtn or _G.ShamanPowerFlyout1Btn0
table.sort(totems, function(a, b) return (a:GetAttribute("myTotemIndex") or 0) < (b:GetAttribute("myTotemIndex") or 0) end)
if #totems < 3 then skip("fewer than 3 Earth flyout totems here") end

check("off to start", o.flyoutNumberKeys == nil and totems[1]:GetAttribute("sp-numon") == nil)
o.flyoutNumberKeys = true
SP:UpdateFlyoutHoverKeys()
check("on: every totem takes a number", totems[1]:GetAttribute("sp-numon") == true and totems[#totems]:GetAttribute("sp-numon") == true)
if emptyBtn then check("the Empty choice takes none", emptyBtn:GetAttribute("sp-numon") == nil) end
checkEq("the show code binds it", select(2, pcall(function() return list[1]:GetAttribute("_childupdate-show"):find("sp-numcur", 1, true) ~= nil end)), true)

-- the secure code, run against a stand-in for each button (their own attributes), the flyout open
local bound = {}   -- [key] = the button it clicks
local handles = {}
local parent = { GetChildren = function() return unpack(handles) end }
local function handleOf(b)
	local h = { b = b }
	h.GetAttribute = function(_, k) return b:GetAttribute(k) end
	h.SetAttribute = function(_, k, v) b:SetAttribute(k, v) end
	h.IsShown = function() return true end
	h.GetParent = function() return parent end
	h.SetBindingClick = function(_, priority, key, target, mouse) bound[key] = { b = target.b, mouse = mouse, priority = priority } end
	h.ClearBinding = function(_, key) if bound[key] and bound[key].b == b then bound[key] = nil end end
	h.ClearBindings = function() for k, v in pairs(bound) do if v.b == b then bound[k] = nil end end end
	return h
end
for _, b in ipairs(totems) do handles[#handles + 1] = handleOf(b) end
if emptyBtn then handles[#handles + 1] = handleOf(emptyBtn) end
local function run(h, body)
	local f = loadstring(body)
	setfenv(f, { self = h, newtable = function(...) return { ... } end })
	local ok, err = pcall(f)
	if not ok then print("snippet error: " .. tostring(err)) end
	return ok
end
local function openAll() for _, h in ipairs(handles) do run(h, SP.FLYOUT_NUM_BIND) end end

openAll()
check("1 clicks the first totem out from the bar", bound["1"] and bound["1"].b == totems[1] and bound["1"].priority == true)
check("2 the second", bound["2"] and bound["2"].b == totems[2])
check("3 the third", bound["3"] and bound["3"].b == totems[3])
check("with its cast click", bound["1"] and bound["1"].mouse == "LeftButton")
checkEq("the gold number on the first", (SP:FlyoutNumberLabel(totems[1]) or true) and totems[1].spNumText and totems[1].spNumText:GetText(), "1")
SP:FlyoutNumberLabel(totems[3])
checkEq("the third's number", totems[3].spNumText and totems[3].spNumText:GetText(), "3")

-- the totem the button casts now is not in the flyout: the ones after it move up
totems[1]:SetAttribute("isCurrentAssignment", true)
for _, h in ipairs(handles) do run(h, SP.FLYOUT_HOVER_CLEAR) end
check("closed: every key given back", next(bound) == nil)
openAll()
check("its totem out of the flyout: 1 is the next one", bound["1"] and bound["1"].b == totems[2])
check("and 2 the one after", bound["2"] and bound["2"].b == totems[3])
SP:FlyoutNumberLabel(totems[1])
check("no number on the one not shown", not (totems[1].spNumText and totems[1].spNumText:IsShown()))
totems[1]:SetAttribute("isCurrentAssignment", false)

-- leaving a button keeps its number (the flyout still open)
for _, h in ipairs(handles) do run(h, SP.FLYOUT_HOVER_CLEAR) end
openAll()
run(handles[1], SP.FLYOUT_HOVER_LEAVE)
check("leaving a button: its number stays", bound["1"] and bound["1"].b == totems[1])

-- off again: nothing bound when it opens
o.flyoutNumberKeys = nil
SP:UpdateFlyoutHoverKeys()
for _, h in ipairs(handles) do run(h, SP.FLYOUT_HOVER_CLEAR) end
openAll()
check("off: no number keys", next(bound) == nil)

-- Blizzard-Style Flyout Arrows (no secure code): never on
o.flyoutNumberKeys = true
SPCompat.snippetOverride = "off"
SP.totemFlyouts[1] = nil
SP:CreateTotemFlyout(1)
SP:UpdateFlyoutHoverKeys()
local b2
for _, b in ipairs(SP.totemFlyouts[1] and (SP.totemFlyouts[1].allButtons or SP.totemFlyouts[1].buttons) or {}) do
	if (b.totemIndex or 0) > 0 then b2 = b break end
end
check("arrow flyouts: no number keys", b2 ~= nil and b2:GetAttribute("sp-numon") == nil)

-- the Keybinds page has the switch
local page = SP.options and SP.options.args.settings and SP.options.args.settings.args.settings_keybinds
check("General > Keybinds has the switch", page and page.args.flyout_number_keys ~= nil)

o.flyoutNumberKeys = nil
SPCompat.snippetOverride, o.showTotemFlyouts, o.swapFlyoutClickButtons = keep.snippets, keep.flyouts, keep.swap
SP.totemFlyouts[1] = keep.fl
SP:SetupKeybindings()
finish()
