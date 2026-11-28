-- client: both
-- (3.0.9.20, eisn on Discord 11-18: "Charge bar direction has vertical, but enable horizontal mirroring as well,
-- so that the orbs are curved to the right, not the left") Shield Charges > Charge Bar > Mirror the Orbs, each
-- shield's own, Off by default (as always). With an orb look on a vertical bar (Direction Right / Left) the bar
-- uses the mirrored strip (Media/Textures/<strip>_M.tga: the game turns it the same way, so its middle orb sticks
-- out to the left) and its empty track is turned the same way and flipped. Flat bars and the plain bar don't
-- change. Only offered while the bar is vertical with orbs.
local SP = ShamanPower
if not (SP.SetShieldOpt and SP.ShieldChargesDemo and SP.ShieldIconsRow) then skip("no Shield Charges here") end
local keep = {}
for _, n in ipairs({ "enabled", "bar", "look", "direction", "mirror" }) do keep[n] = SP:ShieldOpt("LS", n) end
SP:SetShieldOpt("LS", "enabled", true)
SP:SetShieldOpt("LS", "bar", true)
SP:SetShieldOpt("LS", "look", "storm")
SP:SetShieldOpt("LS", "direction", "right")
SP:SetShieldOpt("LS", "mirror", nil)
SP:ShieldChargesDemo(true)
__sim.advance(0.3)
local f = SP.shieldChargeFrames and SP.shieldChargeFrames.player
local cb = f and f.chargeBars and f.chargeBars[1]
check("Lightning Shield's orb bar is drawn", cb ~= nil)
if not cb then SP:ShieldChargesDemo(false) finish() return end
local function tc() local a = { cb.back:GetTexCoord() } return table.concat(a, ",") end

check("the default: Mirror the Orbs off", SP:ShieldOpt("LS", "mirror") ~= true)
check("off: today's strip", cb.spOrbFile and cb.spOrbFile:find("Orbs_Storm_LS_3$") ~= nil, tostring(cb.spOrbFile))
checkEq("off: the track turned as always", tc(), "1,0,0,0,1,1,0,1")

SP:SetShieldOpt("LS", "mirror", true)
__sim.advance(0.3)
check("on: the mirrored strip", cb.spOrbFile and cb.spOrbFile:find("Orbs_Storm_LS_3_M$") ~= nil, tostring(cb.spOrbFile))
checkEq("on: the track turned the same way and flipped", tc(), "1,1,0,1,1,0,0,0")
check("the vertical bar still stands up", cb:GetOrientation() == "VERTICAL")

SP:SetShieldOpt("LS", "direction", "left")
__sim.advance(0.3)
check("Left of the icon: mirrored too", cb.spOrbFile and cb.spOrbFile:find("_M$") ~= nil)

SP:SetShieldOpt("LS", "direction", "below")
__sim.advance(0.3)
check("a flat bar (Below): never mirrored", cb.spOrbFile and cb.spOrbFile:find("_M$") == nil, tostring(cb.spOrbFile))
checkEq("flat: the track lies flat", tc(), "0,0,0,1,1,0,1,1")   -- (SetTexCoord(0, 1, 0, 1), read back in 8-number form)

-- every mirrored strip the code can ask for is in the addon
local files = { "Orbs_Icon_Lightning_3", "Orbs_Icon_Water_3", "Orbs_Icon_Earth_6", "Orbs_Storm_LS_3", "Orbs_Storm_WS_3",
	"Orbs_Storm_ES_6", "Orbs_Tide_WS_3", "Orbs_Bubble_WS_3", "Orbs_Foam_WS_3", "Orbs_Stone_ES_6", "Orbs_Leaf_ES_6",
	"Orbs_Spike_ES_6", "Orbs_Flat_3", "Orbs_Flat_6", "Orbs_Glow_3", "Orbs_Glow_6" }
local tree = __sim.tree or (__sim.A and __sim.A.tree)
if tree and io and io.open then
	local missing = {}
	for _, n in ipairs(files) do
		local h = io.open(tree .. "/Media/Textures/" .. n .. "_M.tga", "rb")
		if h then h:close() else missing[#missing + 1] = n end
	end
	check("every mirrored strip is shipped", #missing == 0, table.concat(missing, ", "))
end

-- the menu: only with orbs on a vertical bar, under Direction
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local function barRows()
	local g = sub(SP.ShieldIconsRow.def.menu({ key = "LS" }), "Charge Bar")
	return g and g.sub and g.sub() or {}
end
check("flat bar: no Mirror the Orbs", sub(barRows(), "Mirror the Orbs") == nil)
SP:SetShieldOpt("LS", "direction", "right")
local rows = barRows()
local m = sub(rows, "Mirror the Orbs")
check("vertical with orbs: Mirror the Orbs", m ~= nil)
local dirAt, mAt
for i, it in ipairs(rows) do if it.text == "Direction" then dirAt = i elseif it.text == "Mirror the Orbs" then mAt = i end end
check("right under Direction", dirAt and mAt and mAt == dirAt + 1)
SP:SetShieldOpt("LS", "look", "bar")
check("the plain bar: no Mirror the Orbs", sub(barRows(), "Mirror the Orbs") == nil)

SP:ShieldChargesDemo(false)
for n, v in pairs(keep) do SP:SetShieldOpt("LS", n, v) end
SP:SetShieldOpt("LS", "mirror", keep.mirror)
finish()
