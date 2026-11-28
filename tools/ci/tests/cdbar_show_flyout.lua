-- client: both
-- (3.0.9.20) Show Flyout, at the top of the Flyout group in the shield's and the weapon imbue's right-click
-- menus (Cooldown Bar > Items): off, the button only casts and never opens a flyout (the owner 11-25: "Is it
-- possible in the CD bar weapon imbue to turn off the fly out for just that one CD?"). On for everyone until an
-- item is switched off; each item on its own. Grid (a Button Style) lays its row out all the same.
local SP = ShamanPower
if not (SP.SetCdItemOpt and SP.CreateShieldFlyout and SP.CreateWeaponImbueFlyout) then skip("no Cooldown Bar flyouts here") end
__sim.advance(0.5)
checkEq("on for everyone: the shield", SP:CdItemOpt(1, "flyoutShow"), true)
checkEq("on for everyone: the imbue", SP:CdItemOpt(7, "flyoutShow"), true)
check("a setting of the shield and the imbue only",
	SP:CdItemApplies(1, "flyoutShow") and SP:CdItemApplies(7, "flyoutShow") and not SP:CdItemApplies(5, "flyoutShow"))
local flyoutGroup = SP:CdItemNames("flyout")
checkEq("first in the Flyout group (copied with it)", flyoutGroup and flyoutGroup[1], "flyoutShow")

local keepS, keepI, keepStyle = SP:CdItemOwnOpt(1, "flyoutShow"), SP:CdItemOwnOpt(7, "flyoutShow"), SP:CdItemOwnOpt(7, "buttonStyle")
local hadShield, hadImbue = SP.shieldFlyout ~= nil, SP.weaponImbueFlyout ~= nil
check("the sim has a flyout to switch off", hadShield or hadImbue, "shield " .. tostring(hadShield) .. ", imbue " .. tostring(hadImbue))

-- the imbue off, the shield left alone
SP:SetCdItemOpt(7, "flyoutShow", false)
check("imbue off: no imbue flyout", SP.weaponImbueFlyout == nil)
check("imbue off: the imbue button stays", SP.weaponImbueButton ~= nil)
if hadShield then check("imbue off: the shield's flyout stays", SP.shieldFlyout ~= nil) end
checkEq("imbue off: saved as the imbue's own", SP:CdItemOwnOpt(7, "flyoutShow"), false)
-- Grid lays its row out all the same
if hadImbue then
	SP:SetCdItemOpt(7, "buttonStyle", "grid")
	local fl = SP.weaponImbueFlyout
	if SP:CooldownBarGridOn(7) and fl then check("Grid: its row still laid out (Show Flyout is for the flyout)", fl.grid and true or false) end
	SP:SetCdItemOpt(7, "buttonStyle", keepStyle)
end
SP:SetCdItemOpt(7, "flyoutShow", nil)
if hadImbue then check("imbue on again: its flyout is back", SP.weaponImbueFlyout ~= nil) end

-- the shield off, the imbue left alone
SP:SetCdItemOpt(1, "flyoutShow", false)
check("shield off: no shield flyout", SP.shieldFlyout == nil)
check("shield off: the shield button stays", SP.shieldButton ~= nil)
if hadImbue then check("shield off: the imbue's flyout stays", SP.weaponImbueFlyout ~= nil) end
SP:SetCdItemOpt(1, "flyoutShow", nil)
if hadShield then check("shield on again: its flyout is back", SP.shieldFlyout ~= nil) end

-- in a fight: nothing is made then; the fight's end makes the bar again
__sim.setCombat(true)
SP:SetCdItemOpt(7, "flyoutShow", false)
if hadImbue then check("in a fight: the flyout waits (no frames made in a fight)", SP.weaponImbueFlyout ~= nil) end
__sim.setCombat(false)
check("the fight over: the imbue flyout is gone", SP.weaponImbueFlyout == nil)

SP:SetCdItemOpt(1, "flyoutShow", keepS)
SP:SetCdItemOpt(7, "flyoutShow", keepI)
finish()
