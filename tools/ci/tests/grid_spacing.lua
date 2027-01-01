-- client: both
-- (3.0.9.26, sayanel on Discord 12-18: "I'm using the Grid (all totems bar) option but the button spacing doesn't seem
-- to work, all my buttons are really far away from each other") Button Spacing (and Space Between Icons, the same
-- setting) lays the bar out solo too (UpdateRoster lays it out only in a group). In Grid it is the space between two
-- choices; the room for the duration bar and its time stays between the rows, and between choices only where the bar
-- sits between them (Left / Right on a row). The row's own button keeps the room before its first choice where its
-- party dots or pulse bar sit on that side.
local SP = ShamanPower
local o = SP.opt
if not (SP.SetGridStyle and SP.GridActive) then skip("no Grid here") end
local keep = { pad = o.totemBarPadding, cdpad = o.cooldownBarPadding, dots = o.showPartyRangeDots, pos = o.durationBarPosition,
	grid = o.gridStyle, pulse = o.pulseBarPosition, style = SP:GetTotemBarStyle(), n = GetNumGroupMembers }
o.showPartyRangeDots = false
o.pulseBarPosition = nil
GetNumGroupMembers = function() return 0 end   -- solo
local row = SP.options.args.fluffy.args.totembar_appearance.args.totemBarPadding
local tb = SP.options.args.buttons.args.auto_button.args.tb_bar_spacing
check("both sliders found", row ~= nil and tb ~= nil)

-- ---- solo: the slider lays the bar out at once (Normal)
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
local function step()
	local a, b = SP.totemButtons[1], SP.totemButtons[2]
	if not (a and b and a:IsShown() and b:IsShown()) then return nil end
	if SP:IsTotemBarHorizontal() then return math.abs(b:GetLeft() - a:GetLeft()) - a:GetWidth() end
	return math.abs(a:GetTop() - b:GetTop()) - a:GetHeight()
end
if not step() then skip("two totem buttons not on screen here") end
row.set(nil, 9); __sim.advance(0.3)
check("solo: Button Spacing 9 at once", math.abs(step() - 9) < 0.01, tostring(step()))
tb.set(nil, 5); __sim.advance(0.3)
check("solo: Space Between Icons 5 at once", math.abs(step() - 5) < 0.01, tostring(step()))
o.totemBarPadding = 7; SP:UpdateLayout(); __sim.advance(0.3)
SP:ResetSection("padding"); __sim.advance(0.3)
check("Reset Button Padding: back to 2 at once", o.totemBarPadding == nil and math.abs(step() - 2) < 0.01, tostring(step()))

-- ---- Grid: the space between two choices
SP:SetGridStyle(true); __sim.advance(0.5)
check("Grid on", SP:GridActive())
local function shownChoices(element)
	local fl = SP.totemFlyouts[element]
	local shown = {}
	for _, b in ipairs(fl and fl.allButtons or {}) do if b:IsShown() then shown[#shown + 1] = b end end
	table.sort(shown, function(a, b) return a:GetLeft() < b:GetLeft() end)
	return shown
end
local function gaps(element)
	local shown = shownChoices(element)
	local out = {}
	for i = 2, #shown do out[#out + 1] = shown[i]:GetLeft() - shown[i - 1]:GetRight() end
	return out
end
-- the row's own button to its first choice
local function firstGap(element)
	local shown = shownChoices(element)
	local main = SP.totemButtons[element]
	if not (shown[1] and main) then return nil end
	return shown[1]:GetLeft() - main:GetRight()
end
local function all(t, want)
	if #t == 0 then return false end
	for _, v in ipairs(t) do if math.abs(v - want) > 0.01 then return false end end
	return true
end
local function rowGap()
	local a, b = SP.totemButtons[1], SP.totemButtons[2]
	return a:GetTop() - b:GetTop() - a:GetHeight()
end
o.durationBarPosition = "bottom"
for _, v in ipairs({ 2, 0, -6, 10 }) do
	row.set(nil, v); __sim.advance(0.4)
	check("Grid, Button Spacing " .. v .. ": the choices that far apart", all(gaps(1), v), table.concat(gaps(1), ","))
end
local rows = rowGap()
row.set(nil, 2); __sim.advance(0.4)
check("the rows keep the room for the bar and its time", math.abs(rowGap() - rows) < 0.01 and rowGap() >= 24, tostring(rowGap()))
check("a Bottom bar: the first choice Button Spacing from the row's own button", math.abs((firstGap(1) or -99) - 2) < 0.01, tostring(firstGap(1)))
-- a pulse bar to the right of the row's own button keeps its room before the first choice
o.pulseBarPosition = "right"; SP:UpdateLayout(); __sim.advance(0.4)
check("a Right pulse bar: room before the first choice", (firstGap(1) or 0) >= 12 + 2, tostring(firstGap(1)))
check("a Right pulse bar: the choices still Button Spacing apart", all(gaps(1), 2), table.concat(gaps(1), ","))
o.pulseBarPosition = nil; SP:UpdateLayout(); __sim.advance(0.4)
-- the bar beside the buttons: its room between the choices
o.durationBarPosition = "right"; SP:UpdateLayout(); __sim.advance(0.4)
local g = gaps(1)
check("a Right bar: room for it between the choices", #g > 0 and g[1] >= 12 + 2, table.concat(g, ","))

-- ---- the settings preview's Grid (GridPreview.lua): its choices Button Spacing apart too
local function mockStep(pad)
	o.totemBarPadding = pad
	local card, inner = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
	inner:SetSize(400, 300); card:SetSize(400, 300)
	inner:SetPoint("CENTER", UIParent, "CENTER", 0, 0); card:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	local ok = SP.Wizard and SP.Wizard.BuildTotemBarStep and pcall(SP.Wizard.BuildTotemBarStep, card, inner, 0)
	if not ok then return nil end
	local function find(f, depth)
		if depth > 6 or not f then return nil end
		local m = rawget(f, "gridMock")
		if m then return m end
		for _, k in ipairs({ f:GetChildren() }) do
			local hit = find(k, depth + 1)
			if hit then return hit end
		end
		return nil
	end
	local mock = find(inner, 0)
	local row = mock and mock.rows and mock.rows[1]
	local b = row and row.buttons
	if not (b and b[1] and b[2]) then return nil end
	__sim.advance(0)
	local l1, l2 = b[1]:GetLeft(), b[2]:GetLeft()
	if not (l1 and l2) then return nil end
	return l2 - l1
end
o.durationBarPosition = "bottom"
local s2, s10 = mockStep(2), mockStep(10)
check("the preview's Grid was built", s2 ~= nil and s10 ~= nil)
if s2 and s10 then
	check("the preview's Grid: choices 28 + Button Spacing apart (2)", math.abs(s2 - 30) < 0.01, tostring(s2))
	check("the preview's Grid: choices 28 + Button Spacing apart (10)", math.abs(s10 - 38) < 0.01, tostring(s10))
end

-- ---- put back
o.durationBarPosition = keep.pos
o.pulseBarPosition = keep.pulse
o.totemBarPadding, o.cooldownBarPadding = keep.pad, keep.cdpad
SP:SetGridStyle(keep.grid and true or false); __sim.advance(0.3)
SP:SetTotemBarStyle(keep.style)
o.showPartyRangeDots = keep.dots
GetNumGroupMembers = keep.n
SP:UpdateLayout(); __sim.advance(0.3)
finish()
