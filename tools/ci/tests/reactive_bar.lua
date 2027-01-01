-- client: both
-- (3.0.9.26, A140; Didonko's ask on Discord 12-17, the owner's picks 12-26) the Reactive Totems Bar: off to start; on,
-- a button per alert you can answer, above the totem bar until moved. Turn the Alert Off or On: a click flips the
-- alert (gray and half as bright while off); Cast the Totem: the left-click casts (secure attributes), the right-click
-- flips the alert. Its keys (the alert's binding, or a CLICK key on the button), Keybind Mode's list, Unlock UI's box,
-- its spot kept once moved, Only Alert Inside Instances, Reactive Totems off, nothing laid out in a fight.
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveBarRefresh) then skip("no Reactive Totems") end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, bar = sv.bar, barLit = sv.barLit }
sv.enabled, sv.onlyInInstance = true, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
sv.bar, sv.barLit = nil, nil
local realCan = SP.ReactiveCanAnswer
local learned = { fear = true, poison = true, disease = true }
SP.ReactiveCanAnswer = function(_, id) return learned[id] == true end
local realPrint = print
print = function() end
local function settle() __sim.advance(0.6) end

checkEq("off to start", SP:ReactiveBarOpt("on"), false)
checkEq("off to start: no bar made", _G.ShamanPowerReactiveBar, nil)
checkEq("a click turns the alert off or on, to start", SP:ReactiveBarOpt("click"), "switch")

SP:SetReactiveBarOpt("on", true)
settle()
local bar = _G.ShamanPowerReactiveBar
check("on: the bar is made", bar ~= nil)
if not bar then print = realPrint SP.ReactiveCanAnswer = realCan finish() return end
checkEq("on: shown", bar:IsShown(), true)
local P = _G.ShamanPowerReactiveBar_poison
local F = _G.ShamanPowerReactiveBar_fear
local D = _G.ShamanPowerReactiveBar_disease
check("a button per alert", P ~= nil and F ~= nil and D ~= nil)
checkEq("three buttons, the totem bar's size: its width", math.floor(bar:GetWidth() + 0.5), 3 * 26 + 2 * 4 + 2 * 4)
checkEq("Turn the Alert Off or On: the left-click casts nothing", P:GetAttribute("type1"), nil)
local _, rel, relPoint = bar:GetPoint(1)
check("until moved: above the totem bar", rel == SP.autoButton and relPoint == "TOPLEFT")

-- Turn the Alert Off or On
P:Click("LeftButton", true)
checkEq("the down half of a click does nothing", sv.trackPoison, true)
P:Click("LeftButton", false)
checkEq("a click turns the Poison alert off", sv.trackPoison, false)
local r = select(1, P.icon:GetVertexColor())
check("off: gray and half as bright", P.icon:IsDesaturated() and math.abs(r - 0.5) < 0.01)
P:Click("RightButton", false)
checkEq("a right-click too: back on", sv.trackPoison, true)
check("on: in color", not P.icon:IsDesaturated())
SP:ToggleReactiveAlert("poison")
check("its key turns it off: the bar follows", P.icon:IsDesaturated())
SP:ToggleReactiveAlert("poison")

-- not learned: no button, the bar closes up
learned.fear = false
SP:ReactiveBarRefresh()
checkEq("no Tremor Totem learned: no Tremor button", F:IsShown(), false)
checkEq("two buttons: its width", math.floor(bar:GetWidth() + 0.5), 2 * 26 + 4 + 2 * 4)
learned.fear = true
SP:ReactiveBarRefresh()

-- Cast the Totem
SP:SetReactiveBarOpt("click", "cast")
checkEq("Cast the Totem: the left-click casts", P:GetAttribute("type1"), "spell")
check("Cast the Totem: its spell is set", type(P:GetAttribute("spell1")) == "string" and P:GetAttribute("spell1") ~= "")
P:Click("LeftButton", false)
checkEq("Cast the Totem: the left-click leaves the alert alone", sv.trackPoison, true)
P:Click("RightButton", false)
checkEq("Cast the Totem: the right-click turns the alert off", sv.trackPoison, false)
P:Click("RightButton", false)
checkEq("Cast the Totem: and on again", sv.trackPoison, true)

-- Keybind Mode's list and the keys
local list = SP:ReactiveBarKeyButtons()
checkEq("Keybind Mode: three buttons", #list, 3)
local byButton = {}
for _, it in ipairs(list) do byButton[it[1]] = it[2] end
checkEq("Cast the Totem: a key on the button itself", byButton[P], "CLICK ShamanPowerReactiveBar_poison:LeftButton")
SP:SetReactiveBarOpt("click", "switch")
list = SP:ReactiveBarKeyButtons()
byButton = {}
for _, it in ipairs(list) do byButton[it[1]] = it[2] end
checkEq("Turn the Alert Off or On: the alert's own key", byButton[P], "SHAMANPOWER_REACTIVE_POISON")
checkEq("back to Turn the Alert Off or On: no cast", P:GetAttribute("type1"), nil)

-- Unlock UI
local mod
for _, m in ipairs(SP.UnlockModules or {}) do if m.key == "reactivebar" then mod = m end end
check("Unlock UI has a box for it", mod ~= nil and SP.PreviewRegistry and SP.PreviewRegistry.reactivebar ~= nil)
if mod then
	checkEq("Unlock UI: on", mod.enabled(), true)
	checkEq("Unlock UI: its frame", mod.frames()[1], bar)
	bar:ClearAllPoints()
	bar:SetPoint("CENTER", UIParent, "CENTER", 200, -100)
	mod.save(bar)
	local spot = SP:ReactiveBarOpt("spot")
	check("moved: its spot is kept", type(spot) == "table" and spot.anchor ~= nil)
	SP:ReactiveBarRefresh()
	local _, rel2 = bar:GetPoint(1)
	checkEq("moved: it stays put (no longer on the totem bar)", rel2, UIParent)
	mod.reset()
	checkEq("Reset: back above the totem bar", SP:ReactiveBarOpt("spot"), nil)
end

-- when it shows
sv.onlyInInstance = true
SP:ReactiveBarRefresh()
checkEq("Only Alert Inside Instances, outside: hidden", bar:IsShown(), false)
sv.onlyInInstance = false
sv.enabled = false
SP:ReactiveBarRefresh()
checkEq("Reactive Totems off: hidden", bar:IsShown(), false)
sv.enabled = true
SP:ReactiveBarRefresh()
checkEq("back on: shown", bar:IsShown(), true)

-- a fight: nothing laid out, the off look still at once, the rest when it ends
__sim.setCombat(true); __sim.advance(0.1)
SP:SetReactiveBarOpt("layout", "vertical")
check("in a fight: not laid out again", bar:GetWidth() > bar:GetHeight())
P:Click("LeftButton", false)
check("in a fight: a click still turns the alert off, gray at once", sv.trackPoison == false and P.icon:IsDesaturated())
P:Click("LeftButton", false)
__sim.setCombat(false); __sim.W.fireEvent("PLAYER_REGEN_ENABLED"); settle()
check("after the fight: vertical", bar:GetHeight() > bar:GetWidth())

-- Cast the Totem's light on Anniversary (the scan): shown while the alert shows, gone with it
if not (SPCompat.secretsRegime) then
	SP:SetReactiveBarOpt("click", "cast")
	settle()
	check("Cast the Totem: the light's pieces are made", P.spLitArt ~= nil)
	if P.spLitArt then
		SP:ReactiveBarScanLit("poison", { debuffName = "Deadly Poison", debuffIcon = 132290, unit = "player" })
		checkEq("someone poisoned: Poison lights up", P.spLitArt:IsShown(), true)
		SP:ReactiveBarScanLit("poison", nil)
		checkEq("the poison gone: the light too", P.spLitArt:IsShown(), false)
		SP:SetReactiveBarOpt("click", "switch")
		SP:ReactiveBarScanLit("poison", { debuffName = "Deadly Poison", debuffIcon = 132290, unit = "player" })
		checkEq("Turn the Alert Off or On: never lights", P.spLitArt:IsShown(), false)
	end
end

-- Reset This Page: each alert's light back to how it starts
SP:SetReactiveBarLitOpt("poison", "glow", true)
checkEq("a light's own setting", SP:ReactiveBarLitOpt("poison", "glow"), true)
SP:ResetReactiveBarLights()
checkEq("Reset: the light as it starts (no glow)", SP:ReactiveBarLitOpt("poison", "glow"), false)
checkEq("Reset: green to start", SP:ReactiveBarLitOpt("poison", "rgb").g, 1)

print = realPrint
SP.ReactiveCanAnswer = realCan
sv.enabled, sv.onlyInInstance = keep.enabled, keep.onlyInInstance
sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
sv.bar, sv.barLit = keep.bar, keep.barLit
SP:ReactiveBarRefresh()
finish()
