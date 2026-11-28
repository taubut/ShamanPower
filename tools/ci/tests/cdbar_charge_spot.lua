-- client: both
-- (3.0.9.20, Magic on Discord 11-24: "Is there a way to adjust the charge text location on shields on the CD
-- Bar?") The Cooldown Bar's shield: Charges > Charge Count Spot (Bottom Right, where it always sat; Bottom,
-- Bottom Left, Top Right, Top, Top Left, Center). With the Charge Bar on, a spot along the bottom sits just
-- above the bar; a top spot stays at the top. (In a fight on WoW: Forever the game's own count hangs on the
-- same corner: ShieldChargeSpot.)
local SP = ShamanPower
if not (SP.SetCdItemOpt and SP.PlaceShieldChargeText) then skip("no charge spot here") end
__sim.advance(0.5)
local btn = SP:GetCooldownButtonByCooldownType(1)
if not (btn and btn.chargeText) then skip("no shield button on the Cooldown Bar") end
local keepSpot, keepBar = SP:CdItemOwnOpt(1, "chargeSpot"), SP:CdItemOwnOpt(1, "chargeBar")
local function at()
	local p, rel, rp, x, y = btn.chargeText:GetPoint(1)
	return p, rel == btn and rp == p, x, y
end

SP:SetCdItemOpt(1, "chargeSpot", nil)
SP:SetCdItemOpt(1, "chargeBar", false)
__sim.advance(0.2)
local p, same, x, y = at()
checkEq("as always: Bottom Right", p, "BOTTOMRIGHT")
check("as always: 1 px in from the corner", same and x == -1 and y == 1, tostring(x) .. "," .. tostring(y))

SP:SetCdItemOpt(1, "chargeSpot", "topleft")
__sim.advance(0.2)
p, same, x, y = at()
checkEq("Top Left: moved at once", p, "TOPLEFT")
check("Top Left: 1 px in from that corner", same and x == 1 and y == -1)
SP:SetCdItemOpt(1, "chargeSpot", "center")
__sim.advance(0.2)
checkEq("Center", (at()), "CENTER")

-- the Charge Bar: a bottom spot above the bar, a top one stays put
SP:SetCdItemOpt(1, "chargeBar", true)
SP:SetCdItemOpt(1, "chargeSpot", "bottomleft")
__sim.advance(0.2)
SP:PaintShieldChargeStrip(btn, 3)
p, same, x, y = at()
checkEq("Bottom Left over the Charge Bar: bottom left", p, "BOTTOMLEFT")
check("above the bar", y and y > 3, tostring(y))
SP:SetCdItemOpt(1, "chargeSpot", "top")
__sim.advance(0.2)
SP:PaintShieldChargeStrip(btn, 3)
p, same, x, y = at()
check("Top over the Charge Bar: still at the top", p == "TOP" and y == -1, tostring(p) .. " " .. tostring(y))

-- the game's count in a fight uses the same corner
local sp, sx, sy = SP:ShieldChargeSpot(1)
checkEq("the fight count's corner follows", sp, "TOP")

-- the menu: Charges > Charge Count Spot
local Row = SP.CooldownBarRow
if Row and Row.def and Row.def.menu then
	local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
	local charges = sub(Row.def.menu({ key = 1, name = "Shield" }), "Charges")
	local rows = charges and charges.sub()
	local spot = sub(rows, "Charge Count Spot")
	check("Charges has Charge Count Spot", spot ~= nil)
	if spot then
		checkEq("it reads the item's spot", (spot.value()), "Top")
		local bl = sub(spot.sub(), "Bottom Right")
		if bl then bl.onClick() end
		__sim.advance(0.2)
		checkEq("picked from the menu: saved", SP:CdItemOpt(1, "chargeSpot"), "bottomright")
	end
	check("not on Totemic Call's menu", sub((sub(Row.def.menu({ key = 2, name = "Recall" }), "Charges") or { sub = function() end }).sub(), "Charge Count Spot") == nil)
end

SP:SetCdItemOpt(1, "chargeSpot", keepSpot)
SP:SetCdItemOpt(1, "chargeBar", keepBar)
__sim.advance(0.2)
finish()
