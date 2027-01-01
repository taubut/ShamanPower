-- client: forever
-- regime: secrets
-- regime: gameparts
-- (3.0.9.26) Reactive Totems' alert keys on WoW: Forever, where the game draws the alerts: a key pressed in a
-- fight hides or shows each alert's displays at once and builds nothing again (reactive_alert_keys.lua has the
-- rest: the key names, the chat line, the settings page).
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ToggleReactiveAlert) then skip("no Reactive Totems") end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, hide = sv.hideWhenTotemActive }
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = true, false, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
local realCan = SP.ReactiveCanAnswer
SP.ReactiveCanAnswer = function() return true end
local realPrint = print
print = function() end

SP:RebuildReactiveEngine()
local function restore()
	print = realPrint
	SP.ReactiveCanAnswer = realCan
	sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = keep.enabled, keep.onlyInInstance, keep.hide
	sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
	SP:ApplyReactiveEngineVisibility()
end
local slots = {}
for _, id in ipairs({ "poison", "disease" }) do
	local s = SP.reactiveEngine[id] and SP.reactiveEngine[id][1]
	slots[id] = s and s.container
end
if not (slots.poison and slots.disease) then restore() skip("no game-drawn alerts here") end
checkEq("built: the Poison display shown (the game decides if it draws)", slots.poison:IsShown(), true)

__sim.setCombat(true); __sim.advance(0.1)
for _, id in ipairs({ "poison", "disease" }) do
	local c = slots[id]
	SP:ToggleReactiveAlert(id)
	checkEq("in a fight, " .. id .. " key: hidden at once", c:IsShown(), false)
	check("in a fight, " .. id .. ": the same display", SP.reactiveEngine[id][1].container == c)
	local other = slots[id == "poison" and "disease" or "poison"]
	checkEq("in a fight, " .. id .. " key: the other alert untouched", other:IsShown(), true)
	SP:ToggleReactiveAlert(id)
	checkEq("in a fight, " .. id .. " key again: shown again", c:IsShown(), true)
end
__sim.setCombat(false); __sim.advance(0.1)

restore()
finish()
