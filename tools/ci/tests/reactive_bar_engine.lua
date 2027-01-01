-- client: forever
-- regime: secrets
-- regime: gameparts
-- (3.0.9.26) the Reactive Totems Bar's light on WoW: Forever, where the game draws it: in Cast the Totem one display per
-- unit over each button (Tremor: you only), shown by the alerts' own rule in a fight too (an alert turned off never
-- lights), none in Turn the Alert Off or On, and built once when a setting settles (a color drag never piles them up).
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveBarRefresh) then skip("no Reactive Totems") end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, hide = sv.hideWhenTotemActive, bar = sv.bar, barLit = sv.barLit }
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = true, false, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
sv.bar, sv.barLit = nil, nil
local realCan = SP.ReactiveCanAnswer
SP.ReactiveCanAnswer = function() return true end
local realPrint = print
print = function() end

-- count the game's displays made on the bar
local made = 0
local realCreate = CreateFrame
CreateFrame = function(kind, name, parent, template, ...)
	if kind == "AuraContainer" and parent and parent.GetParent and parent:GetParent() == _G.ShamanPowerReactiveBar then made = made + 1 end
	return realCreate(kind, name, parent, template, ...)
end
local function restore()
	CreateFrame = realCreate
	print = realPrint
	SP.ReactiveCanAnswer = realCan
	sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = keep.enabled, keep.onlyInInstance, keep.hide
	sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
	sv.bar, sv.barLit = keep.bar, keep.barLit
	SP:ReactiveBarRefresh()
end

SP:SetReactiveBarOpt("on", true)
__sim.advance(0.6)
checkEq("Turn the Alert Off or On: no game displays", made, 0)
SP:SetReactiveBarOpt("click", "cast")
__sim.advance(0.6)
if made == 0 then restore() skip("no game-drawn displays here") end
checkEq("Cast the Totem: you only for Tremor, one per unit there is for Poison and Disease (solo: 3)", made, 3)

-- the displays: over the button, never taking the mouse from it
local P = _G.ShamanPowerReactiveBar_poison
local host = P.spLit
check("the light sits over the button", host and host:GetFrameLevel() > P:GetFrameLevel())
checkEq("the light's layer never takes the mouse", host:IsMouseEnabled(), false)

-- shown by the alerts' rule
local function lit(id)
	for _, k in ipairs({ host:GetChildren() }) do
		if k:GetObjectType() == "AuraContainer" or (k.AddAuraSlot ~= nil) then return k:IsShown() end
	end
	return nil
end
checkEq("Poison on: its display may show (the game decides if it draws)", lit("poison"), true)
__sim.setCombat(true); __sim.advance(0.1)
P:Click("RightButton", false)
checkEq("in a fight, a right-click turns the alert off: no light", lit("poison"), false)
P:Click("RightButton", false)
checkEq("in a fight, back on: its display again", lit("poison"), true)
__sim.setCombat(false); __sim.advance(0.1)

-- a color drag: built once, when it settles
made = 0
for i = 1, 10 do
	SP:SetReactiveBarLitOpt("poison", "rgb", { r = i / 10, g = 1, b = 0.2 })
	__sim.advance(0.05)
end
checkEq("ten color steps: nothing built yet", made, 0)
__sim.advance(0.6)
checkEq("settled: Poison's display built once", made, 1)

-- back to Turn the Alert Off or On: the lights go
SP:SetReactiveBarOpt("click", "switch")
__sim.advance(0.6)
checkEq("Turn the Alert Off or On: no light", lit("poison"), false)

restore()
finish()
