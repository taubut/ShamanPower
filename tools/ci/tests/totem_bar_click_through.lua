-- client: both
-- (3.0.9.20) Click Through The Totem Bar, the bar's own frame (a report: "if i put my mouse on the totem
-- bar I cant actually click through it. It still eats my mouse clicks", on Always and In Combat).
-- ShamanPowerAuto, the frame holding the buttons, is a Button: its mouse is on from the start and it
-- covers the bar. Under In Combat or Always it lets go with its buttons; Off, it takes the mouse as
-- before. Dropped Totems keeps it off whatever the setting.
local SP = ShamanPower
if not (SP.ApplyClickThrough and SP.autoButton) then skip("no Click Through here") end
local bar = SP.autoButton
local was = SP.opt.totemBarClickThrough
bar:EnableMouse(true)   -- (the game gives a Button its mouse; the sim doesn't)

local function anyButtonMouse()
	for e = 1, 4 do local b = SP.totemButtons and SP.totemButtons[e]; if b and b:IsMouseEnabled() then return true end end
	return false
end

SP.opt.totemBarClickThrough = "off"; SP:ApplyClickThrough()
check("Off: the bar's frame takes the mouse (ALT-drag)", bar:IsMouseEnabled())

SP.opt.totemBarClickThrough = "always"; SP:ApplyClickThrough()
check("Always: the bar's frame lets go of the mouse", not bar:IsMouseEnabled())
check("Always: its buttons too", not anyButtonMouse())
SP:UpdateMiniTotemBar(); __sim.advance(0.2)   -- (a rebuild of the bar)
check("Always: rebuilt, still no mouse", not bar:IsMouseEnabled())

local d = _G.ShamanPowerClickThrough
local listed = false
for i = 1, (d and d:GetAttribute("spctN") or 0) do
	if d:GetFrameRef("spct" .. i) == bar then listed = true end
end
check("the fight's start (the secure side) has the bar's frame too", listed)

SP.opt.totemBarClickThrough = "combat"; SP:ApplyClickThrough()
check("In Combat, out of a fight: the bar's frame takes the mouse", bar:IsMouseEnabled())
__sim.setCombat(true); __sim.advance(0.1)
check("In Combat, in a fight: it lets go", not bar:IsMouseEnabled())
__sim.setCombat(false); __sim.advance(0.1)
check("In Combat, the fight over: the mouse back", bar:IsMouseEnabled())

-- Dropped Totems: its own mouse-off stays, and giving it back respects the setting
bar.spDroppedMouse = true; bar:EnableMouse(false)
SP.opt.totemBarClickThrough = "off"; SP:ApplyClickThrough()
check("Dropped Totems showing, Off: still no mouse (Dropped Totems keeps it off)", not bar:IsMouseEnabled())
SP.opt.totemBarClickThrough = "always"
bar.spDroppedMouse = nil
bar:EnableMouse(not SP.ClickThroughMouse or SP:ClickThroughMouse("tb"))   -- (as ShamanPowerDropped.lua gives it back)
check("Dropped Totems gone under Always: no mouse", not bar:IsMouseEnabled())

-- put back
SP.opt.totemBarClickThrough = was
SP:ApplyClickThrough(); __sim.advance(0.2)
finish()
