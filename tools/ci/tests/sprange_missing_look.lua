-- client: both
-- (3.0.9.24, the owner, for a player who wants a missing totem easier to notice) Totem Range Tracker: a totem's
-- right-click menu, When Missing, has a Red look and an Effect (Glow, Pulse, both) with its own Glow Shape and
-- Glow Color, like When Out of Range. Icon Size goes up to 120. Unset, a missing icon looks as it always did.
local SP = ShamanPower
if not (SP.SPRangeLoaded and SP.SPRangeDemo and SP.SPRangeIconOpt and SP.SPRangePaint) then skip("no Totem Range Tracker here") end
SP:InitSPRange()
local rt = SP.opt.rangeTracker
local keepIcons, keepTracked = rt.icons, {}
for k, v in pairs(ShamanPower_RangeTracker.tracked) do keepTracked[k] = v end
rt.icons = nil
local ids = {}
for _, t in ipairs(SP.TrackableTotems) do if #ids < 2 then ids[#ids + 1] = t.id end end
for _, t in ipairs(SP.TrackableTotems) do ShamanPower_RangeTracker.tracked[t.id] = false end
for _, id in ipairs(ids) do ShamanPower_RangeTracker.tracked[id] = true end
SP:SPRangeDemo(true)
local frame = SP.spRangeFrame
local function btn() return frame.totemButtons[ids[1]] end
local function border(b) local r, g = b:GetBackdropBorderColor(); return r, g end

-- unset: as always (gray, no film, gray border, no effect)
local a = btn()
SP:SPRangePaint(a, "missing")
check("missing, unset: gray as always", a.icon:IsDesaturated() and not a.rangeOverlay:IsShown())
local r, g = border(a)
check("missing, unset: the gray border", r and math.abs(r - 0.4) < 0.01 and math.abs(g - 0.4) < 0.01)
check("missing, unset: no effect", not (a.spGlow and a.spGlow:IsShown()) and a.spFx == "none")

-- the menu
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.rangeIcons
local function find(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = row and row.def.menu({ key = ids[1], name = "Test" })
local group = find(menu, "When Missing")
check("the menu has When Missing", group ~= nil)
local rows = group and group.sub() or {}
local look = find(rows, "Look")
local red = look and find(look.sub(), "Red (Grayed With a Red Film)")
check("When Missing > Look has Red", red ~= nil)
check("When Missing has an Effect", find(rows, "Effect") ~= nil)
check("no Glow Shape or Glow Color while the Effect is None", find(rows, "Glow Shape") == nil and find(rows, "Glow Color") == nil)
local appearance = find(menu, "Appearance")
local size = appearance and find(appearance.sub(), "Icon Size")
checkEq("Icon Size goes up to 120", size and size.slider and size.slider.max, 120)

-- Red
if red then red.onClick() else SP:SetSPRangeIconOpt(ids[1], "missingLook", "red") end
a = btn()
SP:SPRangePaint(a, "missing")
check("Red: the red film, grayed", a.rangeOverlay:IsShown() and a.icon:IsDesaturated())
r, g = border(a)
check("Red: a red border", r and r > 0.7 and g < 0.1)
local tr, tg = a.statusText:GetTextColor()
check("Red: MISSING in red", tr and tr > 0.9 and tg < 0.3)
checkEq("Red: still says MISSING", a.statusText:GetText(), "MISSING")
check("the other totem keeps its gray", (function()
	local b = frame.totemButtons[ids[2]]; SP:SPRangePaint(b, "missing"); return not b.rangeOverlay:IsShown()
end)())

-- Effect: Glow, then its own Glow Shape and Color rows
local fx = find(rows, "Effect")
local glow = fx and find(fx.sub(), "Glow")
if glow then glow.onClick() else SP:SetSPRangeIconOpt(ids[1], "missingEffect", "glow") end
a = btn()
SP:SPRangePaint(a, "missing")
check("Glow: the icon glows while missing", (a.spGlow ~= nil and a.spGlow:IsShown()) or a.spProc == true)
local gr, gg = a.spFxR, a.spFxG
check("Glow: red to start", gr and gr > 0.9 and gg < 0.3)
rows = group.sub()
check("Glow: Glow Shape and Glow Color rows show", find(rows, "Glow Shape") ~= nil and find(rows, "Glow Color") ~= nil)
SP:SetSPRangeIconOpt(ids[1], "missingGlowShape", "proc")
a = btn()
SP:SPRangePaint(a, "missing")
check("its own Glow Shape: Proc Glow", a.spProc == true and a.spFxShape == "proc")
SP:SPRangePaint(a, "inrange")
check("in range, unset: no effect (its own effects stay per moment)", a.spFx == "none")
SP:SetSPRangeIconOpt(ids[1], "missingEffect", "pulse")
a = btn()
SP:SPRangePaint(a, "missing")
check("Pulse: it pulses while missing", a.spPulse ~= nil and a.spFx == "pulse")

-- Copy Missing Look To All Icons carries the new settings
local copy = find(group.sub(), "Copy Missing Look To All Icons")
check("Copy Missing Look To All Icons is there", copy ~= nil)
if copy then copy.onClick() end
checkEq("copied: Red", SP:SPRangeIconOpt(ids[2], "missingLook"), "red")
checkEq("copied: the Effect", SP:SPRangeIconOpt(ids[2], "missingEffect"), "pulse")

-- the glow color travels with a theme and goes back with Reset All Colors
SP:SetSPRangeIconOpt(ids[1], "missingGlowColor", { r = 0, g = 0, b = 1 })
if SP.ResetAllColorsToDefault then
	SP:ResetAllColorsToDefault()
	local own = rt.icons and rt.icons[ids[1]]
	check("Reset All Colors: the missing glow color back to the overlay's", not (own and own.missingGlowColor))
end

-- big icons
SP:SetSPRangeIconOpt(ids[1], "iconSize", 120)
checkEq("a 120 icon", btn().spSize, 120)

SP:SPRangeDemo(false)
rt.icons = keepIcons
for k, v in pairs(keepTracked) do ShamanPower_RangeTracker.tracked[k] = v end
finish()
