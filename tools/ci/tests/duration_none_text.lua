-- client: both
-- (3.0.9.24, Joonetic on Discord: "I disabled the duration bar but the timer disappeared too") Duration Bar
-- Position: None keeps the time text. With no bar, Inside Bar (Top / Center / Bottom) and Below Bar sit right under
-- the icon, Above Bar right above it. Before, those texts had no spot at all and never showed.
local SP = ShamanPower
local W = __sim.W
local o = SP.opt
local keep = { loc = o.durationTextLocation, pos = o.durationBarPosition }

local e = 1
local idx
for i in pairs(SP.Totems[e]) do if SP:KnowsTotem(e, i) then idx = i break end end
if not idx then skip("no known Earth totem here") end
local id = SP:GetTotemSpell(e, idx)
local slot = SP.ElementToSlot[e]
__sim.A.totems[slot] = { GetSpellInfo(id), GetTime() - 10, 120, nil, id }
SP:InvalidateTotemInfo()

local btn = SP.totemButtons[e]
local function place(pos, loc)
	o.durationBarPosition, o.durationTextLocation = pos, loc
	SP:UpdateTotemProgressBarPositions()
	W.fireEvent("PLAYER_TOTEM_UPDATE", slot)
	__sim.advance(0.5)
	return SP.totemProgressBars and SP.totemProgressBars[e]
end
local TEXT = { inside_top = "insideTextTop", inside_center = "insideTextTop", inside_bottom = "insideTextBottom",
	above = "aboveBarText", below = "belowBarText" }

for _, loc in ipairs({ "inside_top", "inside_center", "inside_bottom", "below", "above" }) do
	local bars = place("none", loc)
	local fs = bars and bars[TEXT[loc]]
	check(loc .. ", bar None: the time shows", fs and fs:IsShown() and (fs:GetText() or "") ~= "", tostring(fs and fs:GetText()))
	check(loc .. ", bar None: it has a spot", fs and fs:GetNumPoints() >= 1)
	local p, rel, rp = fs:GetPoint(1)
	check(loc .. ", bar None: placed on the icon itself, not the missing bar", rel == btn, tostring(rel and rel.GetName and rel:GetName()))
	if loc == "above" then
		check("above, bar None: right above the icon", p == "BOTTOM" and rp == "TOP", tostring(p) .. " " .. tostring(rp))
	else
		check(loc .. ", bar None: right under the icon", p == "TOP" and rp == "BOTTOM", tostring(p) .. " " .. tostring(rp))
	end
	check(loc .. ", bar None: no bar drawn", not (bars.bar:IsShown() and bars.bar:GetAlpha() > 0))
end

-- with a bar, the texts still go by the bar
local bars = place("bottom", "below")
local _, rel = bars.belowBarText:GetPoint(1)
check("bar Bottom: Below Bar still sits under the bar", rel == bars.bg)
bars = place("bottom", "inside_center")
local p = bars.insideTextTop:GetPoint(1)
checkEq("bar Bottom: Inside Bar (Center) still at the bar's middle", p, "CENTER")

__sim.A.totems[slot] = nil
SP:InvalidateTotemInfo()
W.fireEvent("PLAYER_TOTEM_UPDATE", slot)
o.durationTextLocation, o.durationBarPosition = keep.loc, keep.pos
SP:UpdateTotemProgressBarPositions()
finish()
