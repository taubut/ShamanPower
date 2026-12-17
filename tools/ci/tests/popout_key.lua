-- client: both
-- (3.0.9.24, #24, the owner's ask 12-09: "allow a keybind for it. Keep middle click the default"; "once they pick a
-- different key middle-click should stop doing it") Rebind Middle-Click Pop-Out on General > Keybinds, a key box as
-- Drop Moused-Over Totem's ("Middle Click" with no key). No key: middle-click pops a button out as before. A key set:
-- the key does it on the button under the mouse, and middle-click no longer does. Cleared: middle-click again.
-- Enable Middle-Click Pop-Out off, or a fight: the key does what middle-click would (nothing).
local SP = ShamanPower
__sim.advance(0.5)
local ACTION = "SHAMANPOWER_POPOUT_HOVER"
local keys = SP.options.args.settings.args.settings_keybinds.args
check("the row is drawn as a key box", keys.popout_hover_key ~= nil and SP.OptionCustomRow ~= nil
	and SP.OptionCustomRow[keys.popout_hover_key] == "keybox_popout")
check("its name", keys.popout_hover_key and keys.popout_hover_key.name():find("Rebind Middle-Click Pop-Out", 1, true) == 1)
check("right under Drop Moused-Over Totem", keys.popout_hover_key and keys.flyout_hover_key
	and keys.popout_hover_key.order > keys.flyout_hover_key.order)
if SP.OpenConfigWindow then
	SP:OpenConfigWindow({ "settings", "settings_keybinds" })
	__sim.advance(0.3)
	local win = _G.ShamanPowerConfigUIFrame
	check("on the page: its name", __sim.frameWithText("Rebind Middle-Click Pop-Out", win) ~= nil)
	check("on the page: its box says Middle Click with no key", __sim.frameWithText("Middle Click", win) ~= nil)
end

local da = _G.ShamanPowerAutoDropAll
if not (da and SP.PopOutDropAll and SP.ReturnPopOutToBar and SP.IsDropAllPoppedOut) then skip("no Drop All here") end
SP:UpdateDropAllButton()
if SP:IsDropAllPoppedOut() then SP:ReturnPopOutToBar("dropall"); __sim.advance(0.5) end
check("Drop All: its middle-click is the key's too", type(da.spPopOutClick) == "function")
if SP.totemButtons and SP.totemButtons[1] then
	check("a totem bar button: its middle-click is the key's too", type(SP.totemButtons[1].spPopOutClick) == "function")
end

-- the game's bindings, faked: key -> action
local binds = {}
local realKey, realCombat = GetBindingKey, InCombatLockdown
GetBindingKey = function(action)
	for k, a in pairs(binds) do if a == action then return k end end
	return nil
end
local keepEnabled = SP.opt.enableMiddleClickPopOut

-- no key: middle-click, as before
check("no key: the tooltips say Middle-click", SP:PopOutClickText() == "Middle-click")
da:Click("MiddleButton"); __sim.advance(0.5)
check("no key: middle-click pops it out", SP:IsDropAllPoppedOut())
da:Click("MiddleButton"); __sim.advance(0.5)
check("no key: middle-click again puts it back", not SP:IsDropAllPoppedOut())

-- a key: middle-click does nothing; the key on the button under the mouse does it
binds.F = ACTION
check("a key: the tooltips name it", SP:PopOutClickText() == "F")
da:Click("MiddleButton"); __sim.advance(0.5)
check("a key: middle-click no longer pops out", not SP:IsDropAllPoppedOut())
__sim.hover(da)
SP:PopOutKey(); __sim.advance(0.5)
check("a key: over Drop All, it pops out", SP:IsDropAllPoppedOut())
da:Click("MiddleButton"); __sim.advance(0.5)
check("a key: middle-click on the popped-out one does nothing", SP:IsDropAllPoppedOut())
SP:PopOutKey(); __sim.advance(0.5)
check("a key: again, back on the bar", not SP:IsDropAllPoppedOut())
__sim.unhover()
SP:PopOutKey(); __sim.advance(0.5)
check("a key over nothing: nothing", not SP:IsDropAllPoppedOut())

-- in a fight: as middle-click (nothing popped out)
InCombatLockdown = function() return true end
__sim.hover(da)
SP:PopOutKey()
InCombatLockdown = realCombat
check("a key in a fight: nothing, as middle-click", not SP:IsDropAllPoppedOut())
__sim.advance(0.5)

-- Enable Middle-Click Pop-Out off: the key does nothing either
SP.opt.enableMiddleClickPopOut = false
SP:PopOutKey(); __sim.advance(0.5)
check("Enable Middle-Click Pop-Out off: the key does nothing", not SP:IsDropAllPoppedOut())
SP.opt.enableMiddleClickPopOut = keepEnabled
__sim.unhover()

-- cleared: middle-click again
binds.F = nil
check("cleared: the tooltips say Middle-click", SP:PopOutClickText() == "Middle-click")
da:Click("MiddleButton"); __sim.advance(0.5)
check("cleared: middle-click pops out again", SP:IsDropAllPoppedOut())
SP:ReturnPopOutToBar("dropall"); __sim.advance(0.5)
GetBindingKey = realKey
check("back on the bar at the end", not SP:IsDropAllPoppedOut())
finish()
