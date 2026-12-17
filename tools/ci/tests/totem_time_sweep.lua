-- client: both
-- (3.0.9.24, Doubt and isak on Discord: "the basic cooldown style clock sweep effect for duration instead of a bar")
-- Totem Bar > Duration Bars > Time Left Sweep: None (the start), Darkens As It Runs Out, Clears As It Runs Out. A clock
-- sweep on each totem's icon for its time left, with the bar or without it; gone when the totem is.
local SP = ShamanPower
local W = __sim.W
local o = SP.opt
local keep = { sweep = o.durationSweep, pos = o.durationBarPosition }

local e = 1
local idx
for i in pairs(SP.Totems[e]) do if SP:KnowsTotem(e, i) then idx = i break end end
if not idx then skip("no known Earth totem here") end
local id = SP:GetTotemSpell(e, idx)
local slot = SP.ElementToSlot[e]
local btn = SP.totemButtons[e]
local function pass()
	SP:InvalidateTotemInfo()
	W.fireEvent("PLAYER_TOTEM_UPDATE", slot)
	__sim.advance(0.3)
	SP:UpdateTotemProgressBars()
end
local function sweep() return btn.spTimeSweep end
local function on() local s = sweep(); return s ~= nil and s:IsShown() and s.spStart ~= nil end

local t0 = GetTime() - 10
__sim.A.totems[slot] = { GetSpellInfo(id), t0, 120, nil, id }
pass()
checkEq("None to start", o.durationSweep, nil)
check("None: no sweep", not on())

o.durationSweep = "dark"
pass()
check("Darkens: a sweep on the totem's icon", on())
check("its time: the totem's own", sweep() and sweep().spStart == t0 and sweep().spDur == 120)
check("Darkens: reversed (dark grows as time goes)", sweep() and sweep():GetReverse() == true)
check("on the icon", sweep() and sweep():GetNumPoints() >= 1)
o.durationSweep = "light"
pass()
check("Clears: not reversed", sweep() and sweep():GetReverse() == false)

-- with no bar too
o.durationBarPosition = "none"
SP:UpdateTotemProgressBarPositions()
pass()
check("Duration Bar Position None: the sweep stays", on())
o.durationBarPosition = keep.pos
SP:UpdateTotemProgressBarPositions()

-- the totem gone: the sweep goes
__sim.A.totems[slot] = nil
pass()
check("no totem: no sweep", not on())

-- a new totem: a new time
local t1 = GetTime()
__sim.A.totems[slot] = { GetSpellInfo(id), t1, 60, nil, id }
pass()
check("dropped again: the new time", on() and sweep().spStart == t1 and sweep().spDur == 60)

-- back to None
o.durationSweep = nil
pass()
check("None again: gone", not on())

__sim.A.totems[slot] = nil
o.durationSweep, o.durationBarPosition = keep.sweep, keep.pos
pass()
finish()
