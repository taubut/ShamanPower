-- client: both
-- (3.0.9.20, the owner: "cant you just make a fucking box the player can press into to set the key? not even a stupid
-- ass button?", WoW's Key Bindings as the look, one box) General > Keybinds: Drop Moused-Over Totem with one key box.
-- Click the box ("Press a Key"), then a key (with Shift / Ctrl / Alt) binds and saves, replacing the old key; a mouse
-- side button clicked on the box binds too (left, right, middle never); Escape leaves the key as it was; a right-click
-- clears it ("Not Bound"); not in a fight, and a fight starting or the window closing stops the waiting.
local SP = ShamanPower
if not (SP.KeyCaptureStart and SP.OpenConfigWindow) then skip("no key box here") end
local ACTION = "SHAMANPOWER_FLYOUT_HOVER"
local keys = SP.options.args.settings.args.settings_keybinds.args
check("the line is drawn as a key box", keys.flyout_hover_key and SP.OptionCustomRow
	and SP.OptionCustomRow[keys.flyout_hover_key] == "keybox_flyout_hover")
check("no Set Key button", keys.flyout_hover_set == nil)

-- the game's bindings, faked: key -> action
local binds, saves = {}, 0
local real = { SetBinding = SetBinding, GetBindingKey = GetBindingKey, GetBindingAction = GetBindingAction,
	SaveBindings = SaveBindings, IsShiftKeyDown = IsShiftKeyDown }
SetBinding = function(key, action)
	if not key then return false end
	binds[key] = (action ~= nil and action ~= "") and action or nil
	return true
end
GetBindingKey = function(action)
	local out = {}
	for k, a in pairs(binds) do if a == action then out[#out + 1] = k end end
	table.sort(out)
	return unpack(out)
end
GetBindingAction = function(key) return binds[key] or "" end
SaveBindings = function() saves = saves + 1 end
local function restore()
	for k, v in pairs(real) do _G[k] = v end
end
local function keysOf(action) return { GetBindingKey(action) } end

SP:OpenConfigWindow({ "settings", "settings_keybinds" })
__sim.advance(0.3)
local win = _G.ShamanPowerConfigUIFrame
check("the row's name: Drop Moused-Over Totem", __sim.frameWithText("Drop Moused-Over Totem", win) ~= nil)
local box = __sim.frameWithText("Not Bound", win)
check("its box says Not Bound with no key", box ~= nil)
if not box then restore() finish() return end

binds.F = ACTION
binds.G = "SOMETHING_ELSE"
local function text(t) return __sim.frameWithText(t, win) ~= nil end

-- click the box, then a key with Shift: bound, the old key let go
box:Click("LeftButton")
__sim.advance(0.05)
local ask = _G.ShamanPowerKeyAsk
check("a click: the box waits (Press a Key)", text("Press a Key"))
check("and the key catcher", ask ~= nil and ask:IsShown())
if not ask then restore() finish() return end
local onKey = ask:GetScript("OnKeyDown")
onKey(ask, "LSHIFT")
check("Shift alone binds nothing", binds.LSHIFT == nil and binds.F == ACTION)
IsShiftKeyDown = function() return true end
onKey(ask, "G")
IsShiftKeyDown = real.IsShiftKeyDown
__sim.advance(0.05)
checkEq("Shift + G: bound", binds["SHIFT-G"], ACTION)
check("its old key F let go (one key)", binds.F == nil)
check("G alone keeps its own action", binds.G == "SOMETHING_ELSE")
check("saved", saves >= 1)
check("the box shows the key", text("SHIFT-G"))
check("and the catcher lets go of the keyboard", not ask:IsShown())

-- Escape: nothing changes
saves = 0
box:Click("LeftButton")
__sim.advance(0.05)
onKey(ask, "ESCAPE")
__sim.advance(0.05)
checkEq("Escape: the key stays", binds["SHIFT-G"], ACTION)
check("nothing saved", saves == 0)
check("Escape stops it", not ask:IsShown() and text("SHIFT-G"))

-- a mouse side button clicked on the box
box:Click("LeftButton")
__sim.advance(0.05)
local down = box:GetScript("OnMouseDown")
check("the box hears mouse buttons", down ~= nil)
if down then
	for _, b in ipairs({ "LeftButton", "RightButton", "MiddleButton" }) do down(box, b) end
	check("left, right and middle never bind", binds["SHIFT-G"] == ACTION and binds.BUTTON1 == nil and binds.BUTTON3 == nil)
	down(box, "Button4")
	__sim.advance(0.05)
	checkEq("mouse button 4: bound", binds.BUTTON4, ACTION)
	check("Shift + G let go", binds["SHIFT-G"] == nil)
	check("stopped after it", not ask:IsShown())
end

-- a right-click clears
box:Click("RightButton")
__sim.advance(0.05)
check("a right-click: no key left", #keysOf(ACTION) == 0)
check("Not Bound again", text("Not Bound"))

-- not in a fight; a fight starting stops it; the window closing stops it
__sim.setCombat(true)
box:Click("LeftButton")
__sim.advance(0.05)
check("in a fight: no waiting", not ask:IsShown() and not text("Press a Key"))
__sim.setCombat(false)
box:Click("LeftButton")
__sim.advance(0.05)
local ev = ask:GetScript("OnEvent")
if ev then ev(ask, "PLAYER_REGEN_DISABLED") end
__sim.advance(0.05)
check("a fight starting stops it", not ask:IsShown() and not text("Press a Key"))
box:Click("LeftButton")
__sim.advance(0.05)
check("waiting again", ask:IsShown())
if win then win:Hide() end
__sim.advance(0.05)
check("the window closing stops it", not ask:IsShown() and SP:KeyCaptureAction() == nil)

restore()
finish()
