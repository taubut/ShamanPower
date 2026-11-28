-- client: both
-- (3.0.9.20, pafcio on Discord 11-22: "binding for additional mouse buttons seems not working") Keybind Mode: a mouse's
-- extra buttons (Button4, Button5 ...) over a lit button bind like keys (BUTTON4, SHIFT-BUTTON5). Left, right and the
-- middle button don't bind (they keep doing what they do on the bar). The key catcher takes clicks but not the hover,
-- and passes each click on.
local SP = ShamanPower
if not (SP.SetKeybindMode and SP.KeybindModeActive) then skip("no Keybind Mode here") end
-- the game's click pass-through switch (the sim has none): given to the key catcher as it is made, noted on it
local realCF = CreateFrame
CreateFrame = function(kind, name, ...)
	local f = realCF(kind, name, ...)
	if name == "ShamanPowerKeybindCapture" then   -- (the sim answers an unknown method with a no-op)
		f.SetPropagateMouseClicks = function(self, v) self.spTestPropClicks = v end
	end
	return f
end
-- what got bound
local bound = {}
local realSet, realClick = SetBinding, SetBindingClick
SetBinding = function(key, action) if key and action then bound[key] = action end return true end
SetBindingClick = function(key, name, mouse) if key then bound[key] = "CLICK " .. tostring(name) .. ":" .. tostring(mouse) end return true end

SP:SetKeybindMode(true)
__sim.advance(0.1)
check("Keybind Mode is open", SP:KeybindModeActive())
local cap = _G.ShamanPowerKeybindCapture
check("its key catcher", cap ~= nil and cap:IsShown())
if not (cap and SP:KeybindModeActive()) then
	SetBinding, SetBindingClick, CreateFrame = realSet, realClick, realCF
	finish() return
end
check("the catcher takes clicks", cap:IsMouseClickEnabled() == true)
check("never the hover (the buttons under it keep theirs)", not cap:IsMouseMotionEnabled())
check("and passes each click on", cap.spTestPropClicks == true)

-- hover the Earth totem button
local earth = _G.ShamanPowerTotemBtn1
__sim.W.hovered = earth
__sim.advance(0.1)
local down = cap:GetScript("OnMouseDown")
check("the catcher hears mouse buttons", down ~= nil)
if down then
	down(cap, "Button4")
	checkEq("mouse button 4 over the Earth button: bound", bound.BUTTON4, "SHAMANPOWER_EARTH_TOTEM")
	local realShift = IsShiftKeyDown
	IsShiftKeyDown = function() return true end
	down(cap, "Button5")
	IsShiftKeyDown = realShift
	checkEq("Shift + mouse button 5: bound", bound["SHIFT-BUTTON5"], "SHAMANPOWER_EARTH_TOTEM")
	for _, b in ipairs({ "LeftButton", "RightButton", "MiddleButton" }) do down(cap, b) end
	check("left, right and middle never bind", bound.BUTTON1 == nil and bound.BUTTON2 == nil and bound.BUTTON3 == nil
		and bound.LeftButton == nil and bound.RightButton == nil and bound.MiddleButton == nil)
	-- nothing hovered: nothing bound
	__sim.W.hovered = nil
	__sim.advance(0.1)
	bound = {}
	down(cap, "Button4")
	check("not over a lit button: nothing bound", next(bound) == nil)
end

SP:SetKeybindMode(false)
__sim.advance(0.1)
check("closed: the catcher is gone", not cap:IsShown())
SetBinding, SetBindingClick, CreateFrame = realSet, realClick, realCF
finish()
