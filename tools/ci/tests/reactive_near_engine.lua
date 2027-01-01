-- client: forever
-- regime: secrets
-- (3.0.9.26) Reactive Totems' Only Warn About People Near Me / Only Warn About Me on WoW: Forever: the scan (sound, and
-- the watch's start), the game-drawn alerts (one display per party member, shown or hidden by the rule, in a fight too)
-- and the Reactive Totems Bar's lights follow both switches; the watch runs only while it matters and re-shows a
-- member's alert as they come close; both off: everything as before.
local SP = ShamanPower
local W = __sim.W
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveUnitWanted and C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex) then skip("no Reactive Totems scan here") end

local keep = { enabled = sv.enabled, inst = sv.onlyInInstance, hide = sv.hideWhenTotemActive, f = sv.trackFear,
	p = sv.trackPoison, d = sv.trackDisease, n = sv.onlyNearMe, m = sv.onlyAboutMe, bar = sv.bar, barLit = sv.barLit }
local real = { exists = UnitExists, name = UnitName, class = UnitClass, pos = UnitPosition, vis = UnitIsVisible,
	get = C_UnitAuras.GetDebuffDataByIndex, can = SP.ReactiveCanAnswer, print = print }
print = function() end
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = true, false, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
sv.onlyNearMe, sv.onlyAboutMe = false, false
SP.ReactiveCanAnswer = function() return true end

-- a party of two: party1, poisoned, at some distance
local partyOn, poisoned, yards = true, true, 50
UnitExists = function(u) return u == "player" or (partyOn and u == "party1") end
UnitName = function(u) if u == "party1" then return "Partymate" end return real.name(u) end
UnitClass = function(u) if u == "party1" then return "Warrior", "WARRIOR" end return real.class(u) end
UnitIsVisible = function(u) return u == "player" or (partyOn and u == "party1") end
UnitPosition = function(u)
	if u == "player" then return 0, 0, 0, 0 end
	if u == "party1" then return 0, yards, 0, 0 end
	return nil
end
local POISON = { name = "Deadly Poison", icon = 132290, applications = 1, spellId = 2818, dispelName = "Poison" }
C_UnitAuras.GetDebuffDataByIndex = function(unit, i)
	if unit == "party1" and poisoned and i == 1 then return POISON end
	return nil
end

-- the scan
local found = SP:ScanForReactiveDebuffs()
check("both off: a far party member's poison is found (as before)", found.poison ~= nil and found.poison.unit == "party1")
sv.onlyNearMe = true
found = SP:ScanForReactiveDebuffs()
checkEq("Near Me: 50 yards away, not found", found.poison, nil)
checkEq("Near Me: the scan saw a party member's poison (the watch starts on it)", SP.reactivePartyHit, true)
checkEq("the watch runs while a party member carries one", SP:ReactiveNearWatching(), true)
-- where no alert can show, nothing runs: Only Alert in Dungeons, Raids, and Battlegrounds, out in the world
sv.onlyInInstance = true
SP:ReactiveNearSync()
checkEq("Only Alert in Dungeons, Raids, and Battlegrounds, out in the world: no watch", SP:ReactiveNearWatching(), false)
sv.onlyInInstance = false
sv.trackFear, sv.trackPoison, sv.trackDisease = false, false, false
SP:ReactiveNearSync()
checkEq("every alert untracked: no watch", SP:ReactiveNearWatching(), false)
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
SP:ReactiveNearSync()
checkEq("back: the watch runs again", SP:ReactiveNearWatching(), true)
-- one look per party member a pass (your own position once), once nothing changes
__sim.advance(0.6)
local looks = 0
local realPos2 = UnitPosition
UnitPosition = function(u) looks = looks + 1 return realPos2(u) end
__sim.advance(0.6)
UnitPosition = realPos2
check("a watch pass reads each position once (you and party1: 2 a pass)", looks > 0 and looks <= 4, looks)
yards = 10
found = SP:ScanForReactiveDebuffs()
check("Near Me: 10 yards, found", found.poison ~= nil)
sv.onlyAboutMe = true
found = SP:ScanForReactiveDebuffs()
checkEq("About Me: a party member's poison is never found", found.poison, nil)
checkEq("About Me: no watch", SP:ReactiveNearWatching(), false)
sv.onlyAboutMe = false
poisoned = false
SP:ScanForReactiveDebuffs()
checkEq("nobody carries anything: no watch (nothing runs)", SP:ReactiveNearWatching(), false)
poisoned = true

-- the game-drawn alerts: one display per unit (built out of combat)
SP:RebuildReactiveEngine()
local list = SP.reactiveEngine and SP.reactiveEngine.poison
local c2 = list and list[2] and list[2].container
local c1 = list and list[1] and list[1].container
if not (c1 and c2) then
	skip("no game-drawn displays here")
end
local function shown(c) SP:ApplyReactiveEngineVisibility() return c:IsShown() end
sv.onlyNearMe, sv.onlyAboutMe = false, false
checkEq("engine, both off: the party member's display may show", shown(c2), true)
sv.onlyNearMe = true
yards = 50
checkEq("engine, Near Me, 50 yards: hidden", shown(c2), false)
checkEq("engine, Near Me: yours still may show", shown(c1), true)
yards = 10
checkEq("engine, Near Me, 10 yards: may show", shown(c2), true)

-- in a fight: the watch runs and follows them as they move
__sim.setCombat(true)
yards = 50
SP:ReactiveNearSync()
checkEq("in a fight with Near Me on: the watch runs", SP:ReactiveNearWatching(), true)
__sim.advance(0.6)
checkEq("in a fight, they walk away: the watch hides their display", c2:IsShown(), false)
yards = 12
__sim.advance(0.6)
checkEq("in a fight, they come close: shown again", c2:IsShown(), true)
-- no positions in a fight (a dungeon): the spell's range, and a hidden one counts as near
UnitPosition = function(u) return nil end
local realRange = C_Spell.IsSpellInRange
C_Spell.IsSpellInRange = function() return false end
__sim.advance(0.6)
checkEq("in a fight, no positions, out of range: hidden", c2:IsShown(), false)
C_Spell.IsSpellInRange = function() return __sim.secret("inRange") end
__sim.advance(0.6)
checkEq("in a fight, a hidden answer: shown (no alert lost)", c2:IsShown(), true)
C_Spell.IsSpellInRange = realRange
UnitPosition = function(u)
	if u == "player" then return 0, 0, 0, 0 end
	if u == "party1" then return 0, yards, 0, 0 end
	return nil
end
sv.onlyAboutMe = true
SP:ApplyReactiveEngineVisibility()
checkEq("in a fight, About Me: hidden", c2:IsShown(), false)
sv.onlyAboutMe = false
__sim.setCombat(false)

-- the Reactive Totems Bar's lights follow the same rule
SP:SetReactiveBarOpt("on", true)
SP:SetReactiveBarOpt("click", "cast")
__sim.advance(0.8)
SP:ApplyReactiveBarLights()
-- find the bar's displays for Poison: AuraContainers under its button's light layer
local P = _G.ShamanPowerReactiveBar_poison
local lights = {}
if P and P.spLit then
	for _, k in ipairs({ P.spLit:GetChildren() }) do
		if k.AddAuraSlot ~= nil or k:GetObjectType() == "AuraContainer" then lights[#lights + 1] = k end
	end
end
if #lights >= 2 then
	local function anyShownBut(first)
		SP:ApplyReactiveBarLights()
		local n = 0
		for _, k in ipairs(lights) do if k:IsShown() then n = n + 1 end end
		return n
	end
	yards = 10
	checkEq("bar, Near Me, close: both lights may show", anyShownBut(), 2)
	yards = 50
	checkEq("bar, Near Me, far: only yours", anyShownBut(), 1)
	sv.onlyNearMe = false
	checkEq("bar, both off: both again", anyShownBut(), 2)
else
	check("bar: a light per unit was built (party of two)", false, #lights)
end
SP:SetReactiveBarOpt("on", false)

-- both off: no watch, everything as before
sv.onlyNearMe, sv.onlyAboutMe = false, false
SP:ReactiveNearSync()
checkEq("both off: no watch", SP:ReactiveNearWatching(), false)

partyOn = false
UnitExists, UnitName, UnitClass, UnitPosition, UnitIsVisible = real.exists, real.name, real.class, real.pos, real.vis
C_UnitAuras.GetDebuffDataByIndex = real.get
SP.ReactiveCanAnswer = real.can
sv.enabled, sv.onlyInInstance, sv.hideWhenTotemActive = keep.enabled, keep.inst, keep.hide
sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
sv.onlyNearMe, sv.onlyAboutMe, sv.bar, sv.barLit = keep.n, keep.m, keep.bar, keep.barLit
SP:RebuildReactiveEngine()
print = real.print
finish()
