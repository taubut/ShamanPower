-- client: both
-- (3.0.9.22, Suzy on Discord 11-30: "the command (cmd) modifier isn't supported when keybinding with sp") A Mac's
-- Command key binds as the game writes it (META-, after ALT-CTRL-SHIFT-), in Keybind Mode and in a setting's key
-- box. Before, Cmd was left out, so Cmd+1 bound plain 1.
local SP = ShamanPower
if not (SP.SetKeybindMode and SP.KeybindModeActive and SP.KeyCaptureStart) then skip("no Keybind Mode here") end
local bound = {}
local realSet, realClick, realSave = SetBinding, SetBindingClick, SaveBindings
SetBinding = function(key, action) if key and action then bound[key] = action end return true end
SetBindingClick = function(key, name, mouse) if key then bound[key] = "CLICK " .. tostring(name) .. ":" .. tostring(mouse) end return true end
SaveBindings = function() end
local realMeta, realShift = IsMetaKeyDown, IsShiftKeyDown
local function restore()
	SetBinding, SetBindingClick, SaveBindings = realSet, realClick, realSave
	IsMetaKeyDown, IsShiftKeyDown = realMeta, realShift
end

-- Keybind Mode: Cmd+1 over the Earth totem button
SP:SetKeybindMode(true)
__sim.advance(0.1)
local cap = _G.ShamanPowerKeybindCapture
check("Keybind Mode is open", SP:KeybindModeActive() and cap ~= nil)
if not (cap and SP:KeybindModeActive()) then restore() finish() return end
__sim.W.hovered = _G.ShamanPowerTotemBtn1
__sim.advance(0.1)
local key = cap:GetScript("OnKeyDown")
check("the catcher hears keys", key ~= nil)
if key then
	IsMetaKeyDown = function() return true end
	key(cap, "LMETA")
	check("Cmd alone binds nothing", next(bound) == nil)
	key(cap, "1")
	checkEq("Cmd+1: bound as META-1", bound["META-1"], "SHAMANPOWER_EARTH_TOTEM")
	check("never plain 1", bound["1"] == nil)
	IsShiftKeyDown = function() return true end
	key(cap, "2")
	checkEq("Shift+Cmd+2: in the game's order", bound["SHIFT-META-2"], "SHAMANPOWER_EARTH_TOTEM")
	IsMetaKeyDown, IsShiftKeyDown = realMeta, realShift
	bound = {}
	key(cap, "3")
	checkEq("no Cmd: plain 3 as before", bound["3"], "SHAMANPOWER_EARTH_TOTEM")
end
__sim.W.hovered = nil
SP:SetKeybindMode(false)
__sim.advance(0.1)

-- a setting's key box
bound = {}
local done
SP:KeyCaptureStart("SHAMANPOWER_EARTH_TOTEM", function(ok) done = ok end)
local ask = _G.ShamanPowerKeyAsk
local askKey = ask and ask:GetScript("OnKeyDown")
check("the key box listens", askKey ~= nil)
if askKey then
	IsMetaKeyDown = function() return true end
	askKey(ask, "4")
	IsMetaKeyDown = realMeta
	checkEq("Cmd+4 in the key box: bound as META-4", bound["META-4"], "SHAMANPOWER_EARTH_TOTEM")
	check("never plain 4", bound["4"] == nil)
	check("the key box is done", done == true)
end
SP:KeyCaptureStop()
-- (the owner, 12-05) the Cmd / Super key reads SUPER on the buttons; the bind stays META- (the game's own word)
checkEq("on a button: SUPER", SP.ShortKeybindText and SP.ShortKeybindText("SHIFT-META-1"), "S-SUPER-1")
restore()
finish()
