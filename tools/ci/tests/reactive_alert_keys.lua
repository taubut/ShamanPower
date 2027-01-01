-- client: both
-- (3.0.9.26, Didonko's ask on Discord 12-17: a Hyjal boss's disease must not be cured, and its alert flashed the
-- whole fight) Reactive Totems: a key turns an alert off or on (Key Bindings > ShamanPower Reactive Totems), in a
-- fight too. The same switch as the alert's icon in the settings; a chat line says which way it went; the
-- settings page is told on the next frame.
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ToggleReactiveAlert) then skip("no Reactive Totems") end

checkEq("the section's name", BINDING_HEADER_SHAMANPOWER_REACTIVE, "ShamanPower Reactive Totems")
for _, k in ipairs({ { "FEAR", "Fear" }, { "POISON", "Poison" }, { "DISEASE", "Disease" } }) do
	local name = _G["BINDING_NAME_SHAMANPOWER_REACTIVE_" .. k[1]]
	check("a key name for " .. k[2], type(name) == "string" and name:find("Turn the " .. k[2] .. " Alert Off or On", 1, true) ~= nil)
end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, hide = sv.hideWhenTotemActive }
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = true, false, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
local realCan = SP.ReactiveCanAnswer
SP.ReactiveCanAnswer = function() return true end

local lines = {}
local realPrint = print
print = function(...)
	local t = {}
	for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end
	lines[#lines + 1] = table.concat(t, " ")
end
local function last() return lines[#lines] or "" end

local told = 0
SP:ReactiveAlertWatch(function() told = told + 1 end)

-- out of a fight
SP:ToggleReactiveAlert("poison")
checkEq("Poison key: the alert off", sv.trackPoison, false)
checkEq("the settings icon reads it off", SP:ReactiveAlertOn("poison"), false)
check("a chat line says the Poison alert is off", last():find("Poison alert", 1, true) ~= nil and last():find("off", 1, true) ~= nil)
check("the others untouched", sv.trackFear == true and sv.trackDisease == true)
checkEq("the page is told on the next frame, not before", told, 0)
__sim.advance(0.05)
checkEq("the page told once", told, 1)
SP:ToggleReactiveAlert("poison")
checkEq("again: back on", sv.trackPoison, true)
check("a chat line says it is on", last():find("Poison alert", 1, true) ~= nil and last():find("on|r.", 1, true) ~= nil)
__sim.advance(0.05)

-- in a fight: the game-drawn alert (WoW: Forever) follows at once; nothing is built again
SP:RebuildReactiveEngine()
local slot = SP.reactiveEngine and SP.reactiveEngine.disease and SP.reactiveEngine.disease[1]
local c = slot and slot.container
__sim.setCombat(true); __sim.advance(0.1)
SP:ToggleReactiveAlert("disease")
checkEq("in a fight: the Disease alert off", sv.trackDisease, false)
if c then
	checkEq("in a fight: the game-drawn Disease alert hidden at once", c:IsShown(), false)
	check("in a fight: the same display, not a new one", SP.reactiveEngine.disease[1].container == c)
end
SP:ToggleReactiveAlert("disease")
checkEq("in a fight: back on", sv.trackDisease, true)
if c then checkEq("in a fight: the game-drawn Disease alert shown again", c:IsShown(), true) end
__sim.setCombat(false); __sim.advance(0.1)

-- Reactive Totems itself off: the alert still turns on, and the line says so
sv.enabled = false
SP:ToggleReactiveAlert("fear")
checkEq("Fear key with the module off: off", sv.trackFear, false)
SP:ToggleReactiveAlert("fear")
checkEq("Fear key with the module off: on again", sv.trackFear, true)
check("the line says Reactive Totems itself is off", last():find("Reactive Totems itself is off", 1, true) ~= nil)
sv.enabled = true

-- not one of the three: nothing happens
local n = #lines
SP:ToggleReactiveAlert("curse")
checkEq("an unknown alert: no line", #lines, n)

print = realPrint
SP.ReactiveCanAnswer = realCan
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = keep.enabled, keep.onlyInInstance, keep.hide
sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
SP:ApplyReactiveEngineVisibility()
finish()
