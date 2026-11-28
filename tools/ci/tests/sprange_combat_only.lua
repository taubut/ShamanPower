-- client: both
-- (3.0.9.20, Vetax on Discord 11-22: "hide out of combat, or show only when a totem is down and I'm out of
-- its range") Totem Range Tracker:
--   * Only In Combat (Settings > Totem Range Tracker, off by default): out of a fight the overlay waits
--     hidden but keeps its buttons and keeps reading; a fight starting brings it up as it is, the fight
--     ending puts it away. Off, nothing changes.
--   * each totem's Show (right-click it in Totems to Track): Only While I'm Out of Range shows it only
--     while the totem is down and you don't have its buff.
local SP = ShamanPower
if not (SP.SPRangeLoaded and SP.ToggleSPRange and SP.SPRangeIconOpt) then skip("no Totem Range Tracker here") end
SP:InitSPRange()
if not SP.spRangeFrame then SP:CreateSPRangeFrame() end
local rt = SP.opt.rangeTracker
local keep = { showWhen = rt.showWhen, combatOnly = rt.combatOnly, icons = rt.icons,
	manual = SP.spRangeManuallyOpened, shown = ShamanPower_RangeTracker.shown, tracked = {} }
for k, v in pairs(ShamanPower_RangeTracker.tracked) do keep.tracked[k] = v end
rt.icons, rt.combatOnly = nil, nil
rt.showWhen = "always"   -- (solo in the sim)
local ids = {}
for _, t in ipairs(SP.TrackableTotems) do if #ids < 2 and t.detection ~= "weapon" then ids[#ids + 1] = t.id end end
for _, t in ipairs(SP.TrackableTotems) do ShamanPower_RangeTracker.tracked[t.id] = false end
for _, id in ipairs(ids) do ShamanPower_RangeTracker.tracked[id] = true end
if not SP:SPRangeOverlayOn() then SP:ToggleSPRange() end
SP:UpdateSPRangeVisibility()
__sim.advance(0.2)
local frame = SP.spRangeFrame

-- ---- Only In Combat ----
check("off (as always): the overlay is up out of a fight", frame:IsShown())
local page = SP.options and SP.options.args.fluffy and SP.options.args.fluffy.args.sprange_section
local opt = page and page.args.combat_only
check("Settings > Totem Range Tracker has Only In Combat", opt ~= nil and opt.name == "Only In Combat")
-- where it sits: right under Show Tracker When (not at the end of the page, after Position)
local sw, ow, pos = page and page.args.show_when, page and page.args.open_window, page and page.args.sprange_move
check("right under Show Tracker When", opt and sw and ow and opt.order > sw.order and opt.order < ow.order,
	tostring(opt and opt.order) .. " / " .. tostring(sw and sw.order))
check("not after Position", opt and pos and opt.order < pos.order)
check("it is off to start", opt ~= nil and opt.get() == false)
if opt then opt.set(nil, true) else rt.combatOnly = true; SP:UpdateSPRangeVisibility() end
__sim.advance(0.1)
check("on, out of a fight: hidden", not frame:IsShown())
check("it still counts as on (waiting for a fight)", SP:SPRangeOverlayOn() == true)
local btn = frame.totemButtons[ids[1]]
check("its buttons stay built", btn ~= nil)
if btn then
	btn.status = "not read"
	__sim.advance(1.3)
	check("it keeps reading while it waits", btn.status ~= "not read", tostring(btn.status))
end

__sim.setCombat(true)
__sim.advance(0.1)
check("a fight starts: up", frame:IsShown())
check("up as it was (the same buttons, not built again)", btn ~= nil and frame.totemButtons[ids[1]] == btn)
__sim.setCombat(false)
__sim.advance(0.1)
check("the fight ends: hidden again", not frame:IsShown())

-- turned off by hand while it waits: stays off through a fight
SP:ToggleSPRange()
check("switched off by hand: off", SP:SPRangeOverlayOn() == false)
__sim.setCombat(true)
__sim.advance(0.1)
check("switched off: a fight doesn't bring it up", not frame:IsShown())
__sim.setCombat(false)
__sim.advance(0.1)
SP:ToggleSPRange()
check("switched on again out of a fight: waits", not frame:IsShown() and SP:SPRangeOverlayOn() == true)

if opt then opt.set(nil, false) else rt.combatOnly = nil; SP:UpdateSPRangeVisibility() end
__sim.advance(0.1)
check("Only In Combat off again: up out of a fight", frame:IsShown())
checkEq("off leaves nothing saved", rt.combatOnly, nil)

-- ---- Only While I'm Out of Range ----
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.rangeIcons
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local show = row and sub(row.def.menu({ key = ids[1], name = "x" }), "Show")
local pick = show and sub(show.sub(), "Only While I'm Out of Range")
check("a totem's Show has Only While I'm Out of Range", pick ~= nil)
if pick then pick.onClick() else SP:SetSPRangeIconOpt(ids[1], "showMode", "outofrange") end
checkEq("picked: its own Show", SP:SPRangeIconOpt(ids[1], "showMode"), "outofrange")
local a, b = frame.totemButtons[ids[1]], frame.totemButtons[ids[2]]
local function shownWith(status)
	a.status, b.status = status, status
	SP:LayoutSPRangeButtons()
	return a:IsShown(), b:IsShown()
end
local aIn, bIn = shownWith("inrange")
check("in range: hidden", not aIn)
check("in range: the other totem (Always) shows", bIn)
local aOut = shownWith("outofrange")
check("down and out of range: shows", aOut)
local aMiss, bMiss = shownWith("missing")
check("nobody has it down: hidden", not aMiss)
check("nobody has it down: the other totem (Always) shows", bMiss)

-- put everything back
rt.icons, rt.showWhen, rt.combatOnly = keep.icons, keep.showWhen, keep.combatOnly
for k, v in pairs(keep.tracked) do ShamanPower_RangeTracker.tracked[k] = v end
if SP:SPRangeOverlayOn() ~= (keep.manual == true) then SP:ToggleSPRange() end
ShamanPower_RangeTracker.shown = keep.shown
SP:UpdateSPRangeFrame()
SP:UpdateSPRangeVisibility()
finish()
