-- client: both
-- (3.0.9.26, killerstroke on CurseForge 12-26: the Water Shield and Lightning Shield trackers twice, one near the raid
-- frames, one elsewhere) Shield Charges, each shield's menu: Show a Second Copy, off to start. The copy shows the same
-- thing at the same times with every setting of its shield (its look, colors, Show, Opacity, While Shield Is
-- Missing) except its own spot and its own Second Copy Scale; it has its own box in Unlock UI (drag, wheel = its
-- Scale, Reset = back under its shield). Off: nothing is made and nothing changes.
local SP = ShamanPower
local W = __sim.W
if not (SP.CreateShieldChargeDisplays and SP.SetShieldOpt and SP.UpdateShieldChargeDisplays and SP.ShieldIconsRow
	and SP.ShieldChargeCopyFrameOf) then
	skip("no Shield Charges here")
end
SP:EnsureProfileTable("shieldChargeDisplay")
if not (SP.shieldChargeFrames and SP.shieldChargeFrames.player) then SP:CreateShieldChargeDisplays() end
local f = SP.shieldChargeFrames.player
local s = SP.opt.shieldChargeDisplay
local keep = { locked = s.locked, x = s.xLS, y = s.yLS }
s.locked = nil

-- Lightning Shield known; the buff as the game answers out of a fight (shield_missing_effect_kohi.lua's stand-in)
local LS = {}
for _, id in ipairs(SP.ShieldAuraSets[1].ids) do LS[id] = true end
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if LS[id] then return true end return KN(id) end
local up = false
local FAM = SPCompat.AuraFamilyName
SPCompat.AuraFamilyName = function() return nil end
local A = C_UnitAuras
local byID, byIndex = A.GetPlayerAuraBySpellID, A.GetBuffDataByIndex
local AURA = { name = "Lightning Shield", spellId = 10432, applications = 3, icon = 136051, duration = 600, auraInstanceID = 77,
	sourceUnit = "player", isHelpful = true }
A.GetPlayerAuraBySpellID = function(id) if up and id == 10432 then AURA.expirationTime = GetTime() + 500 return AURA end return nil end
A.GetBuffDataByIndex = function(unit, i) if up and unit == "player" and i == 1 then AURA.expirationTime = GetTime() + 500 return AURA end return nil end
W.fireEvent("SPELLS_CHANGED")
local function pass()
	if SPCompat.FOREVER then
		W.fireEvent("UNIT_AURA", "player", { isFullUpdate = true })
	else
		SP.shieldCache = { hasShield = up, rawCount = up and 3 or nil, shieldID = up and 324 or nil, shieldCharges = up and 3 or 0,
			shieldDuration = up and 600 or 0, shieldExpiration = up and (GetTime() + 500) or 0, shieldName = up and "Lightning Shield" or nil }
		SP._shieldCheckedGen = SP.auraGen and SP.auraGen.player or 0
	end
	__sim.advance(0.2)
	SP:UpdateShieldChargeDisplays()
end
local function sub(items, text) for _, x in ipairs(items or {}) do if x.text == text and not x.label then return x end end end
local function menu() return SP.ShieldIconsRow.def.menu({ key = "LS" }) end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.5 end

SP:SetShieldOpt("LS", "enabled", true)
SP:SetShieldOpt("LS", "show", nil)

-- off to start: no copy, nothing made
checkEq("off to start", SP:ShieldOpt("LS", "copy"), false)
up = true; pass()
check("off: no second copy made", SP:ShieldChargeCopyFrameOf(1) == nil)
check("off: no Second Copy Scale in the menu", sub(menu(), "Second Copy Scale") == nil)
local line = sub(menu(), "Show a Second Copy")
check("the menu: Show a Second Copy, says Off", line ~= nil and select(1, line.value()) == "Off")

-- on, through the menu
local on = line and line.sub and sub(line.sub(), "On")
if on then on.onClick() end
checkEq("turned on through the menu", SP:ShieldOpt("LS", "copy"), true)
local c = SP:ShieldChargeCopyFrameOf(1)
check("its own frame", c ~= nil and c ~= f and c.spCopy == true and c.spWhich == 1)
if not c then finish() end
check("the menu now has Second Copy Scale, under Scale", sub(menu(), "Second Copy Scale") ~= nil)
pass()
check("shield up: the shield's charges and its copy both shown", f:IsShown() and c:IsShown())
checkEq("the copy shows the same number", c.text:GetText(), f.text:GetText())
local fx, fy = select(4, f:GetPoint())
local cx, cy = select(4, c:GetPoint())
check("it starts just under the shield's spot", near(cx, fx) and near(cy, fy - 90), tostring(cx) .. "," .. tostring(cy))

-- it follows every setting of the shield
SP:SetShieldOpt("LS", "icon", true)
SP:SetShieldOpt("LS", "bar", true)
pass()
check("Shield Icon on: the copy has it too", c.icon ~= nil and c.icon:IsShown() and f.icon:IsShown())
check("Charge Bar on: the copy has it too", c.chargeBar ~= nil and c.chargeBar:IsShown())
SP:SetShieldOpt("LS", "chargeColor", { r = 1, g = 0, b = 1 })
pass()
local r1, g1, b1 = f.chargeBar:GetStatusBarColor()
local r2, g2, b2 = c.chargeBar:GetStatusBarColor()
check("Charge Color: the copy's bar the same color", near(r1 * 100, r2 * 100) and near(g1 * 100, g2 * 100) and near(b1 * 100, b2 * 100))
SP:SetShieldOpt("LS", "opacity", 0.5)
pass()
check("Opacity: the copy's too", near(c:GetAlpha() * 100, 50) and near(f:GetAlpha() * 100, 50))
SP:SetShieldOpt("LS", "opacity", nil)

-- its own Scale
SP:SetShieldOpt("LS", "copyScale", 1.5)
pass()
check("Second Copy Scale 150%: the copy is drawn at 150%, the shield at 100%", c.layScale == 1.5 and f.layScale == 1)
local half = SP:ShieldChargeDisplayExtent(c)
local halfF = SP:ShieldChargeDisplayExtent(f)
check("its reach (the Unlock box) at its own Scale", half > halfF)

-- shield gone, While Shield Is Active: both go; Always: both gray
up = false; pass()
check("shield gone (While Shield Is Active): both hidden", not f:IsShown() and not c:IsShown())
SP:SetShieldOpt("LS", "show", "always")
pass()
check("Always: both shown gray", f:IsShown() and c:IsShown() and c.icon:IsDesaturated())
SP:SetShieldOpt("LS", "show", nil)

-- its own spot: a drop saves the copy's, the shield's stays
c:ClearAllPoints(); c:SetPoint("CENTER", UIParent, "CENTER", 300, 200)
c:GetScript("OnDragStop")(c)
check("dropped: the copy's own spot saved", s.secondCopyXLS == 300 and s.secondCopyYLS == 200)
check("the shield's spot untouched", s.xLS == keep.x and s.yLS == keep.y, tostring(s.xLS) .. "," .. tostring(s.yLS))

-- Unlock UI: its own box, the wheel its Scale, Reset back under its shield
local mod
for _, m in ipairs(SP.UnlockModules or {}) do if m.key == "shieldcharges" then mod = m end end
local boxed = false
for _, fr in ipairs(mod and mod.frames() or {}) do
	if fr == c then boxed = fr.spMoverLabel == "Lightning Shield Charges (Second Copy)" end
end
check("Unlock UI: a box of its own, named for it", boxed)
local get, set = SP:ShieldBoxAccess("scale", c)
check("the wheel over its box: its own Scale", get and get() == 1.5)
if set then set(1.25) end
checkEq("the wheel sets the copy's Scale", SP:ShieldOpt("LS", "copyScale"), 1.25)
checkEq("not the shield's", SP:ShieldOpt("LS", "scale"), 1)
SP:ResetShieldChargeFramePosition(c)
check("its box's Reset: back under its shield, the shield untouched", s.secondCopyXLS == nil and s.secondCopyYLS == nil
	and s.xLS == keep.x and s.yLS == keep.y)

-- Reset This Shield Display: the copy off, its Scale and spot back
SP:SetShieldCopySpot(1, 10, 10)
local reset = sub(menu(), "Reset This Shield Display")
if reset then reset.onClick() end
check("Reset This Shield Display: the copy off, its Scale and spot back",
	SP:ShieldOpt("LS", "copy") == false and SP:ShieldOpt("LS", "copyScale") == 1 and not SP:ShieldCopySpotMoved(1))
up = true; pass()
check("off again: the copy hidden, the shield shown", f:IsShown() and not c:IsShown())
local still = false
for _, fr in ipairs(mod and mod.frames() or {}) do if fr == c then still = true end end
check("off: no box in Unlock UI", not still)

-- (WoW: Forever's game layer for the copy, in a fight: shield_copy_curve_engine.lua, under the secret regime)

-- put back
SP:ResetShield("LS")
A.GetPlayerAuraBySpellID, A.GetBuffDataByIndex = byID, byIndex
SPCompat.AuraFamilyName, SPCompat.KnowsSpellID = FAM, KN
s.locked = keep.locked
up = false; pass()
finish()
