-- client: both
-- (3.0.9.26; sayanel on Discord 12-19: "In a BG the cleansing totem alert pops all the time even if I'm super far away
-- from the target", Didonko 12-17, a CurseForge comment 12-25) Reactive Totems: Only Warn About People Near Me and Only
-- Warn About Me, in the Behavior band under Only Alert in Dungeons, Raids, and Battlegrounds, both off to start. Near =
-- within reach of the alert's totem from you (the game's spell data: Tremor 30 yards; the cleansing totems 30 on WoW:
-- Forever, 20 on TBC Anniversary); no positions (dungeons, raids): a 30-yard spell's range; nothing readable: near.
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveUnitNear and SP.ReactiveUnitWanted) then skip("no Reactive Totems here") end

-- the settings rows
local rt = SP.options.args.fluffy.args.reactivetotems_section.args
local inst, near, me = rt.reactive_only_instance, rt.reactive_only_near, rt.reactive_only_me
check("Behavior: Only Warn About People Near Me", near and near.name == "Only Warn About People Near Me")
check("Behavior: Only Warn About Me", me and me.name == "Only Warn About Me")
check("both right under Only Alert in Dungeons, Raids, and Battlegrounds, in that order",
	inst and near and me and near.order > inst.order and me.order > near.order
	and (not rt.bar_header or me.order < rt.bar_header.order))
check("off to start (the module's defaults)", SP:ReactiveTotemsDefaults().onlyNearMe == false and SP:ReactiveTotemsDefaults().onlyAboutMe == false)
check("off to start (the rows)", near.get() == false and me.get() == false)

local keep = { n = sv.onlyNearMe, m = sv.onlyAboutMe }
local real = { pos = UnitPosition, vis = UnitIsVisible, exists = UnitExists, cRange = C_Spell and C_Spell.IsSpellInRange,
	gRange = rawget(_G, "IsSpellInRange") }
local pos = { player = { 0, 0, 0 } }
local visible, rangeAns = true, nil
UnitPosition = function(u) local p = pos[u] if not p then return nil end return p[2], p[1], 0, p[3] end
UnitIsVisible = function(u) if u == "player" then return true end return visible end
UnitExists = function(u) return u == "player" or u == "party1" end
local function range(_, u) return rangeAns end
if C_Spell then C_Spell.IsSpellInRange = range end
if rawget(_G, "IsSpellInRange") then IsSpellInRange = range end
local function at(yards, map) pos.party1 = { yards, 0, map or 0 } end

local cleanse = SPCompat.FOREVER and 30 or 20
if SP.ReactiveNearForget then SP:ReactiveNearForget() end
at(cleanse - 1)
checkEq("Poison: just inside its totem's reach (" .. cleanse .. " yd) is near", SP:ReactiveUnitNear("party1", "poison"), true)
-- at the edge it doesn't flicker: 2 yards each way
at(cleanse + 1)
checkEq("Poison: just past the edge, still near (2-yard margin)", SP:ReactiveUnitNear("party1", "poison"), true)
at(cleanse + 3)
checkEq("Poison: 3 yards past it: far", SP:ReactiveUnitNear("party1", "poison"), false)
at(cleanse - 1)
checkEq("Poison: back just inside: still far (2-yard margin)", SP:ReactiveUnitNear("party1", "poison"), false)
at(cleanse - 3)
checkEq("Poison: 3 yards inside: near", SP:ReactiveUnitNear("party1", "poison"), true)
SP:ReactiveNearForget()
at(cleanse + 1)
checkEq("Poison: a first look just outside is far", SP:ReactiveUnitNear("party1", "poison"), false)
SP:ReactiveNearForget()
at(25)
checkEq("Tremor: 25 yards is near (30 on both games)", SP:ReactiveUnitNear("party1", "fear"), true)
if not SPCompat.FOREVER then
	checkEq("TBC Anniversary: Disease at 25 yards is far (20 there)", SP:ReactiveUnitNear("party1", "disease"), false)
end
checkEq("you: always near", SP:ReactiveUnitNear("player", "poison"), true)
at(5)
visible = false
checkEq("out of sight: far", SP:ReactiveUnitNear("party1", "poison"), false)
visible = true
at(5, 99)
checkEq("another map: no distance, nothing else readable: near", SP:ReactiveUnitNear("party1", "poison"), true)

-- no positions (inside a dungeon or raid): the 30-yard spell's range
pos.party1 = nil
rangeAns = false
checkEq("no positions, out of the spell's range: far", SP:ReactiveUnitNear("party1", "poison"), false)
rangeAns = true
checkEq("no positions, in range: near", SP:ReactiveUnitNear("party1", "poison"), true)
if SPCompat.FOREVER then   -- (TBC Anniversary hides nothing)
	rangeAns = __sim.secret("inRange")
	checkEq("no positions, a hidden answer: near (no alert lost)", SP:ReactiveUnitNear("party1", "poison"), true)
end
rangeAns = nil
checkEq("no positions, no answer: near", SP:ReactiveUnitNear("party1", "poison"), true)
-- a hidden position: never compared, the spell's range instead
UnitPosition = function(u) if u == "player" then return 0, 0, 0, 0 end return __sim.secret("y"), __sim.secret("x"), 0, 0 end
rangeAns = false
checkEq("a hidden position: the spell's range (far)", SP:ReactiveUnitNear("party1", "poison"), false)
UnitPosition = function(u) local p = pos[u] if not p then return nil end return p[2], p[1], 0, p[3] end

-- who the alerts are for
at(cleanse + 10)
sv.onlyNearMe, sv.onlyAboutMe = false, false
checkEq("both off: a far party member's alert shows (as before)", SP:ReactiveUnitWanted("party1", "poison"), true)
near.set(nil, true)
checkEq("Near Me: a far party member's alert doesn't", SP:ReactiveUnitWanted("party1", "poison"), false)
at(2)
checkEq("Near Me: a close one's does", SP:ReactiveUnitWanted("party1", "poison"), true)
checkEq("Near Me: yours always does", SP:ReactiveUnitWanted("player", "poison"), true)
me.set(nil, true)
checkEq("About Me: a close party member's doesn't either", SP:ReactiveUnitWanted("party1", "poison"), false)
checkEq("About Me: yours does", SP:ReactiveUnitWanted("player", "poison"), true)
check("About Me on: Near Me is grayed (it does nothing then)", near.disabled() == true)
me.set(nil, false)
check("About Me off: Near Me can be changed", near.disabled() == false)
near.set(nil, false)

UnitPosition, UnitIsVisible, UnitExists = real.pos, real.vis, real.exists
if C_Spell then C_Spell.IsSpellInRange = real.cRange end
if real.gRange then IsSpellInRange = real.gRange end
sv.onlyNearMe, sv.onlyAboutMe = keep.n, keep.m
finish()
