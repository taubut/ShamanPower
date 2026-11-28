-- client: both
-- (3.0.9.20) Reactive Totems: a Poison / Disease alert shows the cure (Cure Poison / Cure Disease) while only the
-- cure is learned, and its totem once the totem is learned (a player at level 37 was told to drop Disease
-- Cleansing Totem, a level 38 spell; the owner: "show the cure spell until the totem is learned"). Tremor's
-- alert is unchanged. The alert still comes up with only the cure learned, as since 10-23.
local SP = ShamanPower
local RT = SP.ReactiveTotems
if not (RT and SP.CreateReactiveTotemFrame) then skip("no Reactive Totems here") end
local W = __sim.W

local known = {}
local keepKnows = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) return known[id] == true end
local function learn(list)
	known = {}
	for _, id in ipairs(list) do known[id] = true end
	W.fireEvent("SPELLS_CHANGED")
	__sim.advance(0.1)
end

local CURE_POISON, CURE_DISEASE = RT.poison.cureSpellID, RT.disease.cureSpellID
check("each cleansing alert knows its cure", CURE_POISON == 526 and CURE_DISEASE == 2870)

-- only the cures (a shaman below 22 for Poison, below 38 for Disease)
learn({ RT.fear.totemSpellID, CURE_POISON, CURE_DISEASE })
local disease = SP:CreateReactiveTotemFrame("disease")
local poison = SP:CreateReactiveTotemFrame("poison")
checkEq("Disease alert: the cure's name", disease.totemText:GetText(), RT.disease.cureName)
checkEq("Disease alert: the cure's icon", disease.icon:GetTexture(), RT.disease.cureIcon)
checkEq("Poison alert: the cure's name", poison.totemText:GetText(), RT.poison.cureName)
check("the alert still comes up with only the cure", SP:ReactiveCanAnswer("disease") == true)
checkEq("Tremor's alert: Tremor Totem as always", RT.fear.showName, RT.fear.totemName)
checkEq("the totem-down check still asks about the totem", RT.disease.totemName, SPCompat.SpellLabel(8170, "Disease Cleansing Totem"))

-- the totem learned: it takes the cure's place, on the alert already drawn
learn({ RT.fear.totemSpellID, CURE_POISON, CURE_DISEASE, RT.disease.totemSpellID })
checkEq("Disease Cleansing Totem learned: its name", disease.totemText:GetText(), RT.disease.totemName)
checkEq("and its icon", disease.icon:GetTexture(), RT.disease.icon)
checkEq("Poison (totem not learned yet): still the cure", poison.totemText:GetText(), RT.poison.cureName)

-- the totem and no cure (a profile that never learned the cure): the totem
learn({ RT.poison.totemSpellID })
checkEq("totem without the cure: the totem", RT.poison.showName, RT.poison.totemName)

-- put back
SPCompat.KnowsSpellID = keepKnows
W.fireEvent("SPELLS_CHANGED")
__sim.advance(0.1)
finish()
