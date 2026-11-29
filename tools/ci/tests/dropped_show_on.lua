-- client: both
-- (3.0.9.21, the owner's ask, 11-29: "its exactly like the show alerts but with the other stuff") Show Duration
-- Bars On / Show Timer Text On / Show Pulse On: with a second bar beside Dropped Totems, each pick (Dropped Totems
-- / Second Bar / Both, Both to start) leaves its part off one of the two bars. Both bars already draw the same
-- things from the same settings; the picks only skip a part. Without a second bar they have no say.
local SP = ShamanPower
local o = SP.opt
if not (SP.DroppedShowsOn and SP.SetSecondTotemBar) then skip("no Show ... On picks here") end
__sim.advance(0.3)
local keep = { style = SP:GetTotemBarStyle(), second = o.droppedSecondBar, secondStyle = o.droppedSecondStyle,
	pos = o.display.droppedPosition, dur = o.droppedDurationOn, timer = o.droppedTimerOn, pulse = o.droppedPulseOn,
	barPos = o.durationBarPosition, textLoc = o.durationTextLocation, pulsePos = o.pulseBarPosition, pulseTime = o.pulseTimeDisplay,
	dropAll = o.showDropAllButton }
o.droppedSecondBar, o.droppedSecondStyle, o.display.droppedPosition = false, "normal", nil
o.droppedDurationOn, o.droppedTimerOn, o.droppedPulseOn = "both", "both", "both"
o.durationBarPosition, o.durationTextLocation, o.pulseBarPosition, o.pulseTimeDisplay = "bottom", "below", "on_icon", "above"
SP:UpdateTotemProgressBarPositions()
SP:UpdatePulseBarPositions()

-- Mana Spring down (a totem that pulses), faked as the Dropped Totems tests do
local realInfo = SP.GetElementTotemInfo
local down = {}
SP.GetElementTotemInfo = function(self, e)
	if down[e] then return true, "Mana Spring Totem", down[e], 120, "Interface\\Icons\\Spell_Nature_ManaRegenTotem", e end
	return realInfo(self, e)
end

local main = SP.options.args.settings.args.settings_show.args
local mode = SP.options.args.settings.args.settings_totemMode.args
local function hidden(opt) return type(opt.hidden) == "function" and opt.hidden() or opt.hidden == true end
local PICKS = { { "second_duration", "Show Duration Bars On", "droppedDurationOn" },
	{ "second_timer", "Show Timer Text On", "droppedTimerOn" }, { "second_pulse", "Show Pulse On", "droppedPulseOn" } }

-- the picks: the owner's names, Show Alerts On's three choices, Both to start, waiting for the second bar
SP:SetTotemBarStyle("dropped"); __sim.advance(0.3)
if not SP:DroppedActive() then skip("Dropped Totems not active") end
for _, p in ipairs(PICKS) do
	local opt = main[p[1]]
	check(p[2] .. ": there", opt ~= nil and opt.name == p[2])
	check(p[2] .. ": Dropped Totems / Second Bar / Both", opt and opt.values.dropped == "Dropped Totems"
		and opt.values.bar == "Second Bar" and opt.values.both == "Both")
	check(p[2] .. ": hidden until the second bar is on", opt and hidden(opt))
	checkEq(p[2] .. ": the default is Both", SP.db.defaults.profile[p[3]], "both")
end

main.second_bar.set(nil, true); __sim.advance(0.3)
check("second bar on (Normal)", SP:DroppedSecondBar() and SP:SecondTotemBarStyle() == "normal")
for _, p in ipairs(PICKS) do
	check(p[2] .. ": shows with the second bar", not hidden(main[p[1]]))
	check(p[2] .. ": on Totem Bar > Style too", mode["style_" .. p[1]] ~= nil and not hidden(mode["style_" .. p[1]]))
	checkEq(p[2] .. ": reads Both", main[p[1]].get(), "both")
end

down[3] = GetTime() - 1
local pic = _G.ShamanPowerDropped3
local function refresh()
	SP:WakeUpdateSubsystem("dropped")
	__sim.advance(0.6)
	SP:UpdateTotemProgressBars()
	local data, start = SP:GetActivePulsingTotem(3)
	SP:UpdatePulseGlow(3, data, start)
	pic = _G.ShamanPowerDropped3
end
refresh()
local bars = SP.totemProgressBars[3]
check("Mana Spring down: its picture shows", pic ~= nil and pic:IsShown())
check("and the bar has its duration bar", bars ~= nil)

local function picBar() return pic.bars.bar:IsShown() end
local function picText() return pic.bars.belowBarText:IsShown() end
local function barBar() return bars.bar:IsShown() end
local function barText() return bars.belowBarText:IsShown() end
local function pulseOn(ov) return ov ~= nil and ov._pState == "on" end
local function barPulse()
	local ao = SP.activeTotemOverlays and SP.activeTotemOverlays[3]
	return pulseOn(SP.pulseOverlays[3]) or pulseOn(ao)
end
local function barPulseOff()
	local ao = SP.activeTotemOverlays and SP.activeTotemOverlays[3]
	return not pulseOn(SP.pulseOverlays[3]) and not pulseOn(ao)
end
local picVisible = pic and pic:IsVisible()
local glow = SP.pulseOverlays[3]
local barVisible = glow and (glow.button or glow.frame) and (glow.button or glow.frame):IsVisible()

-- Both: as before, both bars
check("Both: duration bar on the dropped totem", picBar())
check("Both: duration bar on the second bar", barBar())
check("Both: time left on the dropped totem", picText())
check("Both: time left on the second bar", barText())
if picVisible then check("Both: pulse on the dropped totem", pulseOn(pic.pulse)) end
if barVisible then check("Both: pulse on the second bar", barPulse()) end

-- Show Duration Bars On
main.second_duration.set(nil, "dropped"); refresh()
check("Duration Bars: Dropped Totems: on the dropped totem", picBar())
check("Duration Bars: Dropped Totems: not on the second bar", not barBar())
check("Duration Bars: Dropped Totems: the time left stays on both", picText() and barText())
main.second_duration.set(nil, "bar"); refresh()
check("Duration Bars: Second Bar: on the second bar", barBar())
check("Duration Bars: Second Bar: not on the dropped totem", not picBar())
main.second_duration.set(nil, "both"); refresh()
check("Duration Bars: Both again: on both", picBar() and barBar())

-- Show Timer Text On
main.second_timer.set(nil, "dropped"); refresh()
check("Timer Text: Dropped Totems: on the dropped totem", picText())
check("Timer Text: Dropped Totems: not on the second bar", not barText())
check("Timer Text: Dropped Totems: the duration bars stay on both", picBar() and barBar())
main.second_timer.set(nil, "bar"); refresh()
check("Timer Text: Second Bar: on the second bar", barText())
check("Timer Text: Second Bar: not on the dropped totem", not picText())
main.second_timer.set(nil, "both"); refresh()
check("Timer Text: Both again: on both", picText() and barText())

-- Show Pulse On (the pulse bar, its time and the flash: all of the pulse visual)
main.second_pulse.set(nil, "dropped"); refresh()
if picVisible then check("Pulse: Dropped Totems: on the dropped totem", pulseOn(pic.pulse)) end
check("Pulse: Dropped Totems: not on the second bar", barPulseOff())
main.second_pulse.set(nil, "bar"); refresh()
check("Pulse: Second Bar: not on the dropped totem", not pulseOn(pic.pulse))
if barVisible then check("Pulse: Second Bar: on the second bar", barPulse()) end
main.second_pulse.set(nil, "both"); refresh()
if picVisible then check("Pulse: Both again: on the dropped totem", pulseOn(pic.pulse)) end
if barVisible then check("Pulse: Both again: on the second bar", barPulse()) end
if not (picVisible and barVisible) then
	check("(a pulse host is not on screen in this sim: those pulse checks are Run Checks' in game)", true)
end

-- all three on Second Bar: the dropped totem is the plain one
o.droppedDurationOn, o.droppedTimerOn, o.droppedPulseOn = "bar", "bar", "bar"; refresh()
check("all on Second Bar: the dropped totem is plain", not picBar() and not picText() and not pulseOn(pic.pulse))
check("all on Second Bar: the icon still shows", pic:IsShown())

-- Compact as the second bar: no looks of its own, so the picks step aside with Show Alerts On (Both)
main.second_bar_style.set(nil, "compact"); __sim.advance(0.3)
check("Compact: the picks hidden", hidden(main.second_duration) and hidden(main.second_timer) and hidden(main.second_pulse))
check("Compact: they have no say (Both)", SP:DroppedShowsOn("duration") == "both" and SP:DroppedShowsOn("timer") == "both"
	and SP:DroppedShowsOn("pulse") == "both")
main.second_bar_style.set(nil, "normal"); __sim.advance(0.3)

-- no second bar: no say, Dropped Totems alone draws everything as before
main.second_bar.set(nil, false); __sim.advance(0.3); refresh()
check("second bar off: the picks have no say", SP:DroppedShowsOn("duration") == "both" and SP:DroppedShowsOn("timer") == "both"
	and SP:DroppedShowsOn("pulse") == "both")
check("second bar off: the dropped totem has its duration bar and time again", picBar() and picText())

-- another style: the bar draws everything whatever the picks say
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
SP:UpdateTotemProgressBars()
check("Normal picked: the bar has its duration bar and time", barBar() and barText())

-- back as it was
SP.GetElementTotemInfo = realInfo
o.droppedSecondBar, o.droppedSecondStyle, o.display.droppedPosition = keep.second, keep.secondStyle, keep.pos
o.droppedDurationOn, o.droppedTimerOn, o.droppedPulseOn = keep.dur, keep.timer, keep.pulse
o.durationBarPosition, o.durationTextLocation, o.pulseBarPosition, o.pulseTimeDisplay = keep.barPos, keep.textLoc, keep.pulsePos, keep.pulseTime
SP:SetTotemBarStyle("normal")
SP:SetTotemBarStyle(keep.style)
if keep.style ~= "dropped" then o.showDropAllButton = keep.dropAll end
SP:UpdateTotemProgressBarPositions()
SP:UpdatePulseBarPositions()
__sim.advance(0.3)
finish()
