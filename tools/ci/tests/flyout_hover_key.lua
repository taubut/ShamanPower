-- client: both
-- (3.0.9.20, a player's ask through the owner, 11-25: "they could go over the flyout, and whatever totem they were moused
-- over they could drop that") Drop the Flyout Totem Under the Mouse: a key set on SHAMANPOWER_FLYOUT_HOVER (Key Bindings)
-- does nothing by itself; a totem flyout button the mouse comes onto binds it to its own cast click, in fights too (its
-- secure _onenter), and gives it back on leaving or when the flyout closes. Not the Empty choice; not with Blizzard-Style
-- Flyout Arrows (no secure code there). The sim runs no secure code: the snippets are run here against a stand-in.
local SP = ShamanPower
if not (SP.UpdateFlyoutHoverKeys and SP.FLYOUT_HOVER_ENTER) then
	check("Drop the Flyout Totem Under the Mouse is there", false)
	finish() return
end
local o = SP.opt
local keep = { snippets = SPCompat.snippetOverride, flyouts = o.showTotemFlyouts, swap = o.swapFlyoutClickButtons, getKey = GetBindingKey }
check("its binding has a name", type(BINDING_NAME_SHAMANPOWER_FLYOUT_HOVER) == "string" and BINDING_NAME_SHAMANPOWER_FLYOUT_HOVER ~= "")

-- the game's way (secure flyouts), the hover key on F and the mouse's side button. Flyouts are built once (the sim
-- builds them as arrow flyouts at login): a fresh Earth flyout is built here the game's way, the old one put back after
keep.fl = SP.totemFlyouts[1]
SPCompat.snippetOverride = "on"
o.showTotemFlyouts = true
o.swapFlyoutClickButtons = nil
GetBindingKey = function(action, ...) if action == "SHAMANPOWER_FLYOUT_HOVER" then return "F", "BUTTON4" end return keep.getKey(action, ...) end
SP.totemFlyouts[1] = nil
SP:CreateTotemFlyout(1)
SP:SetupKeybindings()
__sim.advance(0.2)

local fl = SP.totemFlyouts and SP.totemFlyouts[1]
local list = fl and (fl.allButtons or fl.buttons) or {}
local totemBtn, emptyBtn
for _, b in ipairs(list) do
	local i = b:GetAttribute("myTotemIndex") or 0
	if i > 0 and not totemBtn then totemBtn = b elseif i == 0 then emptyBtn = b end
end
emptyBtn = emptyBtn or _G.ShamanPowerFlyout1Btn0
check("an Earth flyout totem", totemBtn ~= nil, totemBtn and (tostring(totemBtn:GetName()) .. " " .. tostring(totemBtn:GetAttribute("_onhide") ~= nil) .. " " .. tostring(SP:FlyoutBoxMode())))
if not totemBtn then
	SPCompat.snippetOverride, o.showTotemFlyouts, o.swapFlyoutClickButtons, GetBindingKey = keep.snippets, keep.flyouts, keep.swap, keep.getKey
	finish() return
end
checkEq("its hover code: bind the key on entering", totemBtn:GetAttribute("_onenter"), SP.FLYOUT_HOVER_ENTER)
checkEq("give it back when the flyout closes", totemBtn:GetAttribute("_onhide"), SP.FLYOUT_HOVER_CLEAR)
local leave = totemBtn:GetAttribute("_onleave")
-- (3.0.9.24: leaving gives back the hover keys only; Number Keys In Open Flyouts' number stays while it's open)
check("give it back on leaving, first", type(leave) == "string" and leave:sub(1, #SP.FLYOUT_HOVER_LEAVE) == SP.FLYOUT_HOVER_LEAVE)
checkEq("its first key", totemBtn:GetAttribute("sp-hoverkey1"), "F")
checkEq("its second key", totemBtn:GetAttribute("sp-hoverkey2"), "BUTTON4")
checkEq("the cast click", totemBtn:GetAttribute("sp-hovermouse"), "LeftButton")
if emptyBtn then check("the Empty choice gets no key", emptyBtn:GetAttribute("sp-hoverkey1") == nil) end

-- the snippets themselves, run against a stand-in for the secure handle
local bound, cleared = {}, 0
local handle = {
	GetAttribute = function(_, k) return totemBtn:GetAttribute(k) end,
	SetAttribute = function(_, k, v) totemBtn:SetAttribute(k, v) end,
	SetBindingClick = function(_, priority, key, target, mouse) bound[key] = { priority = priority, target = target, mouse = mouse } end,
	ClearBinding = function(_, key) bound[key] = nil end,
	ClearBindings = function() cleared = cleared + 1; bound = {} end,
}
local function run(body)
	local f = loadstring(body)
	setfenv(f, { self = handle })
	return pcall(f)
end
check("entering runs", (run(SP.FLYOUT_HOVER_ENTER)))
check("mouse on it: F clicks it", bound.F and bound.F.target == handle and bound.F.mouse == "LeftButton" and bound.F.priority == true)
check("mouse on it: the side button too", bound.BUTTON4 ~= nil)
check("leaving / closing runs", (run(SP.FLYOUT_HOVER_CLEAR)))
check("mouse off it: the keys given back", cleared == 1 and next(bound) == nil)
handle.IsShown = function() return true end
handle.GetParent = function() return { GetChildren = function() return end } end
run(SP.FLYOUT_HOVER_ENTER)
check("leaving (the flyout still open) runs", (run(SP.FLYOUT_HOVER_LEAVE)))
check("leaving: both hover keys given back", next(bound) == nil)

-- the swapped clicks: the cast click is the right button
o.swapFlyoutClickButtons = true
SP:UpdateFlyoutHoverKeys()
checkEq("swapped clicks: the right button casts", totemBtn:GetAttribute("sp-hovermouse"), "RightButton")
o.swapFlyoutClickButtons = nil

-- no key set: nothing bound on hover
GetBindingKey = keep.getKey
SP:UpdateFlyoutHoverKeys()
bound = {}
run(SP.FLYOUT_HOVER_ENTER)
check("no key set: nothing bound", next(bound) == nil)

-- Blizzard-Style Flyout Arrows (no secure code): no hover code
SPCompat.snippetOverride = "off"
SP.totemFlyouts[1] = nil
SP:CreateTotemFlyout(1)
__sim.advance(0.2)
local fl2 = SP.totemFlyouts and SP.totemFlyouts[1]
local b2
for _, b in ipairs(fl2 and (fl2.allButtons or fl2.buttons) or {}) do if (b:GetAttribute("myTotemIndex") or 0) > 0 then b2 = b break end end
check("arrow flyouts: no hover code", b2 ~= nil and b2:GetAttribute("_onenter") == nil and b2:GetAttribute("_onhide") == nil)

-- the Keybinds page has its key box (Drop Moused-Over Totem)
local page = SP.options and SP.options.args.settings and SP.options.args.settings.args.settings_keybinds
local row = page and page.args.flyout_hover_key
check("Settings > Keybinds has its key box", row ~= nil and SP.OptionCustomRow and SP.OptionCustomRow[row] == "keybox_flyout_hover")

SPCompat.snippetOverride, o.showTotemFlyouts, o.swapFlyoutClickButtons, GetBindingKey = keep.snippets, keep.flyouts, keep.swap, keep.getKey
SP.totemFlyouts[1] = keep.fl
SP:SetupKeybindings()
finish()
