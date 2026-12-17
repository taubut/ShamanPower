-- client: both
-- (3.0.9.24, the owner, from a shaman on Discord: "I know my totems and my range, I just want to track the other
-- shamans' totems") Totem Range Tracker: each totem's right-click menu (Totems to Track) has Exclude My Own Totem,
-- off to start. On, that totem is hidden while you have it down yourself and back when yours is gone; the other
-- totems and its Show rule are untouched. Your own totem comes from the totem bar's read (in a fight too).
local SP = ShamanPower
if not (SP.SPRangeLoaded and SP.ToggleSPRange and SP.SPRangeIconOpt and SP.SPRangeOwnTotemDown) then skip("no Totem Range Tracker here") end
SP:InitSPRange()
if not SP.spRangeFrame then SP:CreateSPRangeFrame() end
local rt = SP.opt.rangeTracker
local keep = { showWhen = rt.showWhen, icons = rt.icons, manual = SP.spRangeManuallyOpened,
	shown = ShamanPower_RangeTracker.shown, tracked = {}, getInfo = SP.GetElementTotemInfo }
for k, v in pairs(ShamanPower_RangeTracker.tracked) do keep.tracked[k] = v end
rt.icons = nil
rt.showWhen = "always"   -- (solo in the sim)
-- two buff totems of different elements
local a, b
for _, t in ipairs(SP.TrackableTotems) do
	if t.detection ~= "weapon" then
		if not a then a = t elseif not b and t.element ~= a.element then b = t end
	end
end
for _, t in ipairs(SP.TrackableTotems) do ShamanPower_RangeTracker.tracked[t.id] = false end
ShamanPower_RangeTracker.tracked[a.id], ShamanPower_RangeTracker.tracked[b.id] = true, true
if not SP:SPRangeOverlayOn() then SP:ToggleSPRange() end
SP:UpdateSPRangeVisibility()
SP:UpdateSPRangeFrame()
__sim.advance(0.2)
local frame = SP.spRangeFrame

-- your own totems: nothing down, or totem a down
local mine
SP.GetElementTotemInfo = function(self, e)
	if mine and e == mine.element then return true, SPCompat.SpellName(mine.spellID), GetTime() - 5, 300, nil, e end
	return false
end
local function shown()
	local x, y = frame.totemButtons[a.id], frame.totemButtons[b.id]
	if x then x.status = "outofrange" end
	if y then y.status = "outofrange" end
	SP:LayoutSPRangeButtons()
	return x and x:IsShown(), y and y:IsShown()
end

-- the menu line
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.rangeIcons
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local line = row and sub(row.def.menu({ key = a.id, name = a.name }), "Exclude My Own Totem")
check("a totem's right-click menu has Exclude My Own Totem", line ~= nil)
check("off to start", SP:SPRangeIconOpt(a.id, "excludeOwn") ~= true)

-- off: your own totem down changes nothing
mine = a
local sa, sb = shown()
check("off, yours down: it shows as always", sa and sb)

-- on, for totem a only
local on = line and sub(line.sub(), "On")
if on then on.onClick() else SP:SetSPRangeIconOpt(a.id, "excludeOwn", true) end
checkEq("on: saved on that totem", SP:SPRangeIconOpt(a.id, "excludeOwn"), true)
check("on: only that totem", SP:SPRangeIconOpt(b.id, "excludeOwn") ~= true)
sa, sb = shown()
check("on, yours down: hidden", not sa)
check("on, yours down: the other totem still shows", sb)
mine = nil
sa = shown()
check("on, yours gone: back", sa)
mine = b
sa, sb = shown()
check("on, your totem of another element down: it shows", sa)
check("that other totem (not excluded) shows while yours is down", sb)

-- the status pass hides it by itself (the signature check), in a fight too
mine = a
__sim.setCombat(true)
SP:UpdateSPRangeStatus()
check("in a fight, yours down: the status pass hides it", not frame.totemButtons[a.id]:IsShown())
mine = nil
SP:UpdateSPRangeStatus()
check("in a fight, yours gone: the status pass brings it back", frame.totemButtons[a.id]:IsShown())
__sim.setCombat(false)

-- its Show rule still applies on top
SP:SetSPRangeIconOpt(a.id, "showMode", "inrange")
sa = shown()
check("Show: Only While I'm in Range still hides it out of range", not sa)
SP:SetSPRangeIconOpt(a.id, "showMode", nil)

-- the preview shows every icon
mine = a
SP:SPRangeDemo(true)
local d = SP.spRangeFrame.totemButtons[a.id]
check("the preview shows it anyway", d ~= nil and d:IsShown())
SP:SPRangeDemo(false)

-- off again leaves nothing saved
local off = line and sub(line.sub(), "Off")
if off then off.onClick() else SP:SetSPRangeIconOpt(a.id, "excludeOwn", nil) end
checkEq("off again: nothing saved", rt.icons and rt.icons[a.id] and rt.icons[a.id].excludeOwn, nil)
sa = shown()
check("off again, yours down: it shows", sa)

-- put everything back
SP.GetElementTotemInfo = keep.getInfo
rt.icons, rt.showWhen = keep.icons, keep.showWhen
for k, v in pairs(keep.tracked) do ShamanPower_RangeTracker.tracked[k] = v end
if SP:SPRangeOverlayOn() ~= (keep.manual == true) then SP:ToggleSPRange() end
ShamanPower_RangeTracker.shown = keep.shown
SP:UpdateSPRangeFrame()
SP:UpdateSPRangeVisibility()
finish()
