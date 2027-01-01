-- client: both
-- (3.0.9.26, soul on Discord help 12-15: "way too small to read and there's no scale option") The Totem Assignments
-- window's Tools menu: Totem Range, Raid CDs, ES Tracker (where there is one), Options, then Scale, a slider for
-- Totem Assignments Scale (opt.configscale, the same setting as its row in the settings). The menu stays where it
-- opened while the window grows or shrinks.
local SP = ShamanPower
local o = SP.opt
if not (o and ShamanPower_ToggleAssignments) then skip("no Totem Assignments window here") end
local keepScale = o.configscale

ShamanPower_ToggleAssignments(); __sim.advance(0.5)
local win = _G.ShamanPowerAssignFrame
if not (win and win:IsShown()) then skip("the window did not open") end
local tools = __sim.find("Tools", win)
check("the Tools button", tools ~= nil)
if not tools then finish() return end
__sim.click("Tools", win); __sim.advance(0.3)
local menu = _G.ShamanPowerContextMenu
check("Tools opens its menu", menu ~= nil and menu:IsShown())
if not (menu and menu:IsShown()) then finish() return end

local texts, scaleRow = {}, nil
for _, b in ipairs(menu.rows or {}) do
	if b:IsShown() and b.item and b.item.text then
		texts[#texts + 1] = b.item.text
		if b.item.slider then scaleRow = b end
	end
end
local list = table.concat(texts, ", ")
local wantES = not SP.ESTrackerUnavailable
local want = wantES and "Totem Range, Raid CDs, ES Tracker, Options, Scale" or "Totem Range, Raid CDs, Options, Scale"
checkEq("the menu's lines, in order", list, want)
local mb, tt = (menu:GetBottom() or 0) * menu:GetEffectiveScale(), (tools:GetTop() or 0) * tools:GetEffectiveScale()
check("the menu opens above the Tools button", mb >= tt - 1, tostring(mb) .. " vs " .. tostring(tt))
check("Scale is a slider", scaleRow ~= nil)
if not scaleRow then finish() return end
local sl = scaleRow.item.slider
check("Scale: 40% to 300% in 5% steps, shown as a percent", sl.min == 0.4 and sl.max == 3.0 and sl.step == 0.05 and sl.isPercent == true)
checkEq("Scale reads Totem Assignments Scale", sl.get(), o.configscale or 0.9)

-- moving it: the setting, the window's scale, its center kept, the menu where it was
local cx, cy = win:GetCenter()
local cxs, cys = cx * win:GetEffectiveScale(), cy * win:GetEffectiveScale()
local mx, my = menu:GetLeft(), menu:GetBottom()
sl.set(1.5); __sim.advance(0.1)
checkEq("the setting follows", o.configscale, 1.5)
check("the window grows", math.abs(win:GetScale() - 1.5) < 0.001, tostring(win:GetScale()))
local nx, ny = win:GetCenter()
check("the window keeps its center", math.abs(nx * win:GetEffectiveScale() - cxs) < 2 and math.abs(ny * win:GetEffectiveScale() - cys) < 2)
check("the menu stays where it opened", math.abs((menu:GetLeft() or 0) - mx) < 0.5 and math.abs((menu:GetBottom() or 0) - my) < 0.5)
check("the menu is still open", menu:IsShown())
-- the real slider (its drag hands the value on)
if scaleRow.sl then
	scaleRow.sl:SetValue(1.2); __sim.advance(0.3)
	if scaleRow.slFlush then scaleRow.slFlush() end
	__sim.advance(0.1)
	check("the slider itself sets it", math.abs((o.configscale or 0) - 1.2) < 0.001, tostring(o.configscale))
end
-- the settings row reads the same setting
local row = SP.options and SP.options.args.settings and SP.options.args.settings.args.settings_newui
	and SP.options.args.settings.args.settings_newui.args.assignmentsscale
if row then checkEq("the settings row shows the same value", row.get(), o.configscale) end

-- a line still does what it did, and closes the menu
__sim.click("Raid CDs", menu); __sim.advance(0.2)
check("a line closes the menu", not menu:IsShown())

-- the window closing takes its menu with it
__sim.click("Tools", win); __sim.advance(0.3)
check("open again", menu:IsShown())
win:Hide(); __sim.advance(0.1)
check("the window closed: its menu closed", not menu:IsShown())

-- the Raid CDs panel toggled above: back
if SP.ToggleRaidCooldownPanel then pcall(SP.ToggleRaidCooldownPanel, SP) end
o.configscale = keepScale
finish()
