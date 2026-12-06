-- client: both
-- (3.0.9.20) Show Flyout, at the top of the Flyout group in the shield's and the weapon imbue's right-click
-- menus (Cooldown Bar > Items): off, the button only casts and never opens a flyout (the owner 11-25: "Is it
-- possible in the CD bar weapon imbue to turn off the fly out for just that one CD?"). On for everyone until an
-- item is switched off; each item on its own. With every Button Style, Grid's row too (3.0.9.22).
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
SP:SetCdItemOpt(7, "flyoutShow", nil)
if hadImbue then check("imbue on again: its flyout is back", SP.weaponImbueFlyout ~= nil) end

-- the shield off, the imbue left alone
SP:SetCdItemOpt(1, "flyoutShow", false)
check("shield off: no shield flyout", SP.shieldFlyout == nil)
check("shield off: the shield button stays", SP.shieldButton ~= nil)
if hadImbue then check("shield off: the imbue's flyout stays", SP.weaponImbueFlyout ~= nil) end
SP:SetCdItemOpt(1, "flyoutShow", nil)
if hadShield then check("shield on again: its flyout is back", SP.shieldFlyout ~= nil) end

-- (3.0.9.22) every Button Style, and Same As The Totem Bar with every totem bar style: off is off, Grid's row too
-- (Didonko: a Grid totem bar, the imbue on Same As The Totem Bar, Show Flyout off, and every imbue still showed)
local keepBar = SP.GetTotemBarStyle and SP:GetTotemBarStyle()
local keepShieldStyle = SP:CdItemOwnOpt(1, "buttonStyle")
local function noneShown(prefix, n)
	for i = 1, n do
		local f = _G[prefix .. i]
		if f and f:IsVisible() then return false end
	end
	return true
end
local sawGrid = false
local function tryStyle(label, style, bar)
	if bar then SP:SetTotemBarStyle(bar); __sim.advance(0.3) end
	SP:SetCdItemOpt(7, "buttonStyle", style); SP:SetCdItemOpt(1, "buttonStyle", style)
	SP:SetCdItemOpt(7, "flyoutShow", nil); SP:SetCdItemOpt(1, "flyoutShow", nil)
	__sim.advance(0.2)
	local onI, onS = SP.weaponImbueFlyout ~= nil, SP.shieldFlyout ~= nil
	if onI and SP:CooldownBarGridOn(7) then sawGrid = true end
	SP:SetCdItemOpt(7, "flyoutShow", false); SP:SetCdItemOpt(1, "flyoutShow", false)
	__sim.advance(0.2)
	check(label .. ": imbue off, no imbue flyout", SP.weaponImbueFlyout == nil)
	check(label .. ": imbue off, none of its choices on screen", noneShown("ShamanPowerImbueFlyout", 4))
	check(label .. ": imbue off, the imbue button stays", SP.weaponImbueButton ~= nil)
	check(label .. ": shield off, no shield flyout", SP.shieldFlyout == nil)
	check(label .. ": shield off, none of its choices on screen", noneShown("ShamanPowerShieldFlyout", 6))
	SP:SetCdItemOpt(7, "flyoutShow", nil); SP:SetCdItemOpt(1, "flyoutShow", nil)
	__sim.advance(0.2)
	if onI then check(label .. ": imbue on again, its flyout is back", SP.weaponImbueFlyout ~= nil) end
	if onS then check(label .. ": shield on again, its flyout is back", SP.shieldFlyout ~= nil) end
end
for _, s in ipairs({ "normal", "totemtimers", "single", "dynamic", "grid" }) do tryStyle("Button Style " .. s, s) end
if SP.SetTotemBarStyle then
	for _, b in ipairs({ "normal", "totemtimers", "single", "dynamic", "compact", "grid" }) do
		tryStyle("Same As The Totem Bar, totem bar " .. b, "mirror", b)
	end
	if keepBar then SP:SetTotemBarStyle(keepBar); __sim.advance(0.3) end
end
if hadImbue then check("the sim had Grid's imbue row to switch off", sawGrid) end
SP:SetCdItemOpt(7, "buttonStyle", keepStyle); SP:SetCdItemOpt(1, "buttonStyle", keepShieldStyle)

-- in a fight: nothing is made then; the fight's end makes the bar again
__sim.setCombat(true)
SP:SetCdItemOpt(7, "flyoutShow", false)
if hadImbue then check("in a fight: the flyout waits (no frames made in a fight)", SP.weaponImbueFlyout ~= nil) end
__sim.setCombat(false)
check("the fight over: the imbue flyout is gone", SP.weaponImbueFlyout == nil)

SP:SetCdItemOpt(1, "flyoutShow", keepS)
SP:SetCdItemOpt(7, "flyoutShow", keepI)
finish()
