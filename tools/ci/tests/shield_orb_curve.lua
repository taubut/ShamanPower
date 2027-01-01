-- client: both
-- (3.0.9.26, f8: SALA on Discord 12-18; the owner's picks A142 and A145 "C without the dots") Shield Charges, each
-- shield's menu: Orb Curve, 0% to 100%, starting at 0% (today's straight strip, drawn as always). Above 0 each orb sits on
-- one circular arc (180 degrees at 100%), evenly spaced along it and turned with it, the row's ends rising. Three orbs
-- spread from 1.0 to 1.4 cells apart over the first 25% (no jump at 1%); six orbs keep 1.0 (a half circle at 100%).
-- Upright bars bend sideways; Mirror the Orbs flips the side. A look: Copy, Reset and the theme keys cover it.
local SP = ShamanPower
if not (SP.ShieldChargeSample and SP.PaintShieldChargeSample and SP.SetShieldOpt and SP.ShieldIconsRow) then
	skip("no Shield Charges here")
end
SP:EnsureProfileTable("shieldChargeDisplay")
local function near(a, b, tol) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (tol or 0.01) end
local holder = CreateFrame("Frame", nil, UIParent)
holder:SetSize(400, 300); holder:SetPoint("CENTER")

-- one shield's sample with its bar, painted with `charges`
local function paint(shield, which, charges)
	local f = SP:ShieldChargeSample(which, holder)
	f:SetPoint("CENTER", holder, "CENTER")
	SP:PaintShieldChargeSample(f, charges)
	return f.chargeBar
end
local function setUp(shield, look)
	SP:SetShieldOpt(shield, "icon", false)
	SP:SetShieldOpt(shield, "bar", true)
	SP:SetShieldOpt(shield, "look", look)
	SP:SetShieldOpt(shield, "number", false)
	SP:SetShieldOpt(shield, "scale", 1)
	SP:SetShieldOpt(shield, "direction", nil)
	SP:SetShieldOpt(shield, "mirror", nil)
end

-- three orbs (Lightning Shield, Storm Orbs)
setUp("LS", "storm")
checkEq("Orb Curve starts at 0%", SP:ShieldOpt("LS", "curve"), 0)
local cb = paint("LS", 1, 3)
check("the bar is drawn", cb ~= nil)
if not cb then finish() end
local fill = cb:GetStatusBarTexture()
check("0%: today's strip, no curve layer", not (cb.spCurve and cb.spCurve.on) and fill:GetAlpha() == 1)
local cell = cb:GetWidth() / 3

-- 1%: no jump: every orb within a pixel of where the straight strip has it
SP:SetShieldOpt("LS", "curve", 0.01)
cb = paint("LS", 1, 3)
local c = cb.spCurve
check("1%: the curve layer on, the strip see-through", c ~= nil and c.on and fill:GetAlpha() == 0)
local ok1 = c ~= nil
for i = 1, 3 do
	if not (c and near(c.x[i], (i - 2) * cell, 1) and near(c.y[i], 0, 1)) then ok1 = false end
end
check("1%: each orb within 1 px of today's spot (no jump)", ok1, c and (tostring(c.x[1]) .. "," .. tostring(c.y[1])))

-- 25%: the spread reaches 1.4 cells; the ends rise evenly, the middle stays
SP:SetShieldOpt("LS", "curve", 0.25)
cb = paint("LS", 1, 3)
c = cb.spCurve
local step = math.pi * 0.25 / 2
local R = 1.4 * cell / step
check("25%: the middle orb stays in the middle", near(c.x[2], 0) and near(c.y[2], 0))
check("25%: the ends on the arc (1.4 cells apart along it)", near(c.x[3], R * math.sin(step)) and near(c.y[3], R * (1 - math.cos(step)))
	and near(c.x[1], -c.x[3]) and near(c.y[1], c.y[3]))
local rot = c.lit[3].GetRotation and c.lit[3]:GetRotation()
check("25%: the end orb turned with the curve", rot == nil or near(rot, step))

-- 100%: a half circle: the ends straight up from the arc's middle
SP:SetShieldOpt("LS", "curve", 1)
cb = paint("LS", 1, 3)
c = cb.spCurve
R = 1.4 * cell / (math.pi / 2)
check("100%: the ends a quarter turn round, R out and R up", near(c.x[3], R) and near(c.y[3], R) and near(c.x[1], -R))
rot = c.lit[1].GetRotation and c.lit[1]:GetRotation()
check("100%: the left end turned a quarter the other way", rot == nil or near(rot, -math.pi / 2))
checkEq("no dots: three orbs, three rings, nothing between", #c.lit + #c.rings, 6)

-- the charges: two lit, the third an empty ring
cb = paint("LS", 1, 2)
c = cb.spCurve
check("two charges: two orbs lit, the third not", c.lit[1]:IsShown() and c.lit[2]:IsShown() and not c.lit[3]:IsShown())
check("the empty ring shows where the third was (Empty Orbs on)", c.rings[3]:IsShown())

-- stood up: bends sideways; Mirror the Orbs flips the side
SP:SetShieldOpt("LS", "curve", 0.5)
SP:SetShieldOpt("LS", "direction", "right")
cb = paint("LS", 1, 3)
c = cb.spCurve
local leftEnds = c and c.x[3] < -0.5 and near(c.x[1], c.x[3]) and c.y[3] > c.y[1]
check("stood up: the ends bend to the left, the row runs up", leftEnds, c and (tostring(c.x[3]) .. "," .. tostring(c.y[3])))
SP:SetShieldOpt("LS", "mirror", true)
cb = paint("LS", 1, 3)
c = cb.spCurve
check("Mirror the Orbs: they bend to the right", c and c.x[3] > 0.5)
SP:SetShieldOpt("LS", "mirror", nil)
SP:SetShieldOpt("LS", "direction", nil)

-- (the review's S2) Charge Bar Gradient kept: Glowing + Two-Tone and Flat + Shade, at 0% and 1% each orb has the
-- color the straight fill had at that orb's middle (only the shape changes)
local ST = __sim.ST
local function mix(a, b, f) return a + (b - a) * f end
local function gradCase(look, grad)
	SP:SetShieldOpt("LS", "look", look)
	SP:SetShieldOpt("LS", "gradient", grad)
	SP:SetShieldOpt("LS", "curve", nil)
	cb = paint("LS", 1, 3)
	local g0 = ST[cb:GetStatusBarTexture()] and ST[cb:GetStatusBarTexture()].gradient
	check(look .. " + " .. grad .. " at 0%: the strip has its gradient", g0 ~= nil)
	if not g0 then return end
	SP:SetShieldOpt("LS", "curve", 0.01)
	cb = paint("LS", 1, 3)
	c = cb.spCurve
	local ok = c ~= nil and c.on
	for i = 1, 3 do
		local gi = c and ST[c.lit[i]] and ST[c.lit[i]].gradient
		if not gi then ok = false else
			local f = (i - 0.5) / 3
			for k = 1, 4 do
				local want = mix(g0.min[k], g0.max[k], f)
				local got = (gi.min[k] + gi.max[k]) / 2
				if math.abs(want - got) > 0.01 then ok = false end
			end
		end
	end
	check(look .. " + " .. grad .. " at 1%: each orb the straight fill's color at its middle", ok)
end
gradCase("glow", "two")
gradCase("flat", "shade")
SP:SetShieldOpt("LS", "gradient", nil)
SP:SetShieldOpt("LS", "look", "storm")

-- (the review's S3) the curve never runs into the icon: the strip moves out by its rise
SP:SetShieldOpt("LS", "icon", true)
SP:SetShieldOpt("LS", "curve", 1)
for _, d in ipairs({ { nil, false }, { "right", false }, { "right", true }, { "left", false }, { "left", true }, { "above", false } }) do
	SP:SetShieldOpt("LS", "direction", d[1])
	SP:SetShieldOpt("LS", "mirror", d[2] or nil)
	local f = SP:ShieldChargeSample(1, holder)
	SP:PaintShieldChargeSample(f, 3)
	cb = f.chargeBar
	c = cb.spCurve
	local fx, fy = f:GetCenter()
	local bx, by = cb:GetCenter()
	local half = 24 * f:GetScale()   -- the icon's half (48 at 100%)
	local clear = true
	for i = 1, 3 do
		local ox, oy = bx - fx + c.x[i], by - fy + c.y[i]
		-- the orb's middle stays outside the icon's square, past the bar gap
		if math.abs(ox) < half + 3 and math.abs(oy) < half + 3 then clear = false end
	end
	check("100%, " .. tostring(d[1] or "below") .. (d[2] and " + Mirror" or "") .. ": no orb over the icon", clear)
end
SP:SetShieldOpt("LS", "direction", nil)
SP:SetShieldOpt("LS", "mirror", nil)
SP:SetShieldOpt("LS", "icon", false)
SP:SetShieldOpt("LS", "curve", 0.5)

-- the plain bar: nothing curves (the slider only shows with the orbs)
SP:SetShieldOpt("LS", "look", "bar")
cb = paint("LS", 1, 3)
check("the plain bar: no curve, the strip as today", not (cb.spCurve and cb.spCurve.on) and cb:GetStatusBarTexture():GetAlpha() == 1)
local function sub(items, text) for _, x in ipairs(items or {}) do if x.text == text and not x.label then return x end end end
check("the plain bar: no Orb Curve in the menu", sub(SP.ShieldIconsRow.def.menu({ key = "LS" }), "Orb Curve") == nil)
SP:SetShieldOpt("LS", "look", "storm")
check("orbs: Orb Curve in the menu, right under Opacity", sub(SP.ShieldIconsRow.def.menu({ key = "LS" }), "Orb Curve") ~= nil)

-- a look: Copy Charge Bar To All copies it, Reset This Shield puts it back to 0%
SP:CopyShield("LS", "WS", "bar")
checkEq("Copy Charge Bar: Water Shield gets the curve", SP:ShieldOpt("WS", "curve"), 0.5)
SP:ResetShield("WS")
checkEq("Reset This Shield: back to 0%", SP:ShieldOpt("WS", "curve"), 0)
check("0% is the default: nothing saved of its own", rawget(SP.opt.shieldChargeDisplay, "orbCurveWS") == nil)
SP:SetShieldOpt("LS", "curve", 2)
checkEq("held to 100%", SP:ShieldOpt("LS", "curve"), 1)

-- six orbs (Earth Shield, TBC Anniversary): a half circle at 100%, 1.0 cell apart
if not SPCompat.FOREVER and not SP.ESTrackerUnavailable then
	setUp("ES", "storm")
	SP:SetShieldOpt("ES", "curve", 1)
	cb = paint("ES", 3, 6)
	c = cb and cb.spCurve
	local cell6 = cb and cb:GetWidth() / 6
	local R6 = cell6 and cell6 / (math.pi / 5)
	check("six orbs, 100%: the ends a quarter turn round (a half circle)", c and near(c.x[6], R6) and near(c.y[6], R6) and near(c.x[1], -R6))
	SP:SetShieldOpt("ES", "curve", 0.25)
	cb = paint("ES", 3, 6)
	c = cb and cb.spCurve
	local st = math.pi * 0.25 / 5
	R6 = cell6 / st
	check("six orbs, 25%: no spread (1.0 cell apart along the arc)", c and near(c.x[6], R6 * math.sin(2.5 * st)))
	SP:ResetShield("ES")
end

-- put back
SP:ResetShield("LS")
holder:Hide()
finish()
