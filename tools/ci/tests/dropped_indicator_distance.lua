-- client: both
-- (3.0.9.26, KoDu on Discord 12-02 and 12-23: the dropped totem's icon covered the duration bar) Dropped Totem
-- Indicator Distance moves the dropped-totem indicator further out from its button, the way it pops out, so it can
-- sit past the duration bar. Unset it sits where it always did (2 pixels from the button).
local SP = ShamanPower
local o = SP.opt
local keep = { pos = o.durationBarPosition, h = o.durationBarHeight, dir = o.activeOverlayDirection, far = o.activeOverlayDistance }

-- the row: Appearance > Totem Bar, right under Dropped Totem Indicator Position
local a = SP.options.args.fluffy.args.totembar_appearance.args
local row, posRow = a.activeOverlayDistance, a.activeOverlayDirection
check("the Distance row is on Appearance > Totem Bar", row ~= nil and row.type == "range")
check("right under Dropped Totem Indicator Position", row and posRow and row.order > posRow.order, tostring(row and row.order) .. " / " .. tostring(posRow and posRow.order))
if row and posRow then
	local between = false
	for _, x in pairs(a) do
		if type(x) == "table" and x ~= row and x ~= posRow and type(x.order) == "number" and x.order > posRow.order and x.order < row.order then between = true end
	end
	check("nothing between the two rows", not between)
	checkEq("its name", row.name, "Dropped Totem Indicator Distance")
	checkEq("0 to 60", tostring(row.min) .. "-" .. tostring(row.max), "0-60")
	checkEq("its default is 0", SP.db and SP.db.defaults and SP.db.defaults.profile.activeOverlayDistance, 0)
	checkEq("to start it reads 0", row.get(), 0)
	row.set(nil, 12); checkEq("the slider saves 12", o.activeOverlayDistance, 12)
	row.set(nil, 0); checkEq("0: today's spot", o.activeOverlayDistance, 0)
end

-- Reset Page Settings keeps it, as it keeps Position (both are placements)
if ShamanPowerConfig and ShamanPowerConfig.Open and __sim.click then
	o.activeOverlayDistance, o.activeOverlayDirection = 12, "below"
	o.totemBarPadding = 7
	ShamanPowerConfig:Open({ "fluffy", "totembar_appearance" }); __sim.advance(0.5)
	local okReset = __sim.click("Reset Page Settings"); __sim.advance(0.3)
	local okConfirm = __sim.click("Reset"); __sim.advance(0.3)
	check("Reset Page Settings clicked and confirmed", okReset and okConfirm)
	checkEq("Reset Page Settings: Distance kept", o.activeOverlayDistance, 12)
	checkEq("Reset Page Settings: Position kept", o.activeOverlayDirection, "below")
	check("Reset Page Settings: Button Spacing reset", (o.totemBarPadding or 2) == 2, tostring(o.totemBarPadding))
	if ShamanPowerConfig.Hide then ShamanPowerConfig:Hide() end
	__sim.advance(0.2)
end

o.durationBarPosition, o.durationBarHeight, o.activeOverlayDirection, o.activeOverlayDistance = "bottom", 3, "below", nil
SP:UpdateTotemProgressBarPositions()
local el = 2
SP.activeTotemOverlays[el] = SP.activeTotemOverlays[el] or SP:CreateActiveTotemOverlay(el)
local ov, bars, btn = SP.activeTotemOverlays[el], SP.totemProgressBars[el], SP.totemButtons[el]
if not (ov and ov.frame and bars and btn) then skip("no totem button / indicator here") end
local function place()
	SP:PositionActiveOverlays()
	ov.frame:Show(); bars.bg:Show()
	__sim.advance(0)
	return ov.frame:GetTop(), bars.bg:GetBottom(), btn:GetBottom()
end
local function near(x, y) return x and y and math.abs(x - y) < 0.05 end

local top, barBottom, btnBottom = place()
check("unset: 2 pixels under the button, as before", near(btnBottom - top, 2), tostring(btnBottom - top))
check("unset: it covers the duration bar (the report)", top > barBottom)

o.activeOverlayDistance = 4
top, barBottom = place()
check("4 pixels further: past the duration bar", top < barBottom, tostring(top) .. " / " .. tostring(barBottom))
check("4 pixels further: 6 under the button", near(btnBottom - top, 6), tostring(btnBottom - top))

o.activeOverlayDistance = 30
top = place()
check("30 pixels further: 32 under the button", near(btnBottom - top, 32), tostring(btnBottom - top))

-- every side it pops out on, and the Earth Shield indicator's anchor too
o.activeOverlayDistance = 4
for dir, want in pairs({ above = { 0, 6 }, below = { 0, -6 }, left = { -6, 0 }, right = { 6, 0 } }) do
	o.activeOverlayDirection = dir
	local _, _, x, y = SP:GetActiveOverlayAnchor()
	check("4 pixels further, " .. dir, x == want[1] and y == want[2], tostring(x) .. "," .. tostring(y))
end
o.activeOverlayDistance = nil
o.activeOverlayDirection = "above"
local _, _, x0, y0 = SP:GetActiveOverlayAnchor()
check("unset, above: 2 pixels, as before", x0 == 0 and y0 == 2, tostring(x0) .. "," .. tostring(y0))

o.durationBarPosition, o.durationBarHeight, o.activeOverlayDirection, o.activeOverlayDistance = keep.pos, keep.h, keep.dir, keep.far
SP:UpdateTotemProgressBarPositions()
SP:PositionActiveOverlays()
ov.frame:Hide()
finish()
