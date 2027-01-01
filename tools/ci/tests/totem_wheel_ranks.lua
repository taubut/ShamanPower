-- client: both
-- (3.0.9.26, Vaxum on Discord 12-28 / 12-29: "the right-click options don't allow picking a rank at all ... no way to
-- have >1 rank on the same totem wheel"; mockup A147) A totem spot on a wheel has its own Rank (its right-click menu
-- on Your Wheels): Highest (the totem's own Rank from its Totem Bar menu, as before, and what old saved wheels keep)
-- or Rank 1..N you know. The same totem can be on one wheel twice, each spot at its own rank. A fixed-rank spot shows
-- R1 in its corner (ring and page) and "<Totem> (Rank 1)" in the ring's middle, and casts that exact rank; Set As Main
-- Totem still sets the totem itself.
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.SetSpotRank and WH.AddSpot and SPCompat.TotemRankCast and SP.TotemWheelRows) then skip("no wheel ranks here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook, keepAdded, keepRank = SP.opt.totemWheels, SP.opt.totemWheel, SP.opt.totemWheelsAdded, SP.opt.totemRank
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}
SP.db.profile.totemWheelsAdded = nil
SP.opt.totemRank = nil

-- a totem with at least two ranks you know
local pick, ranks, top
for _, t in ipairs(WH.AllTotems()) do
	local r, n = WH.TotemRanks(t.e, t.i)
	if r and n >= 2 and SP:KnowsTotem(t.e, t.i) then pick, ranks, top = t, r, n break end
end
if not pick then skip("no totem with two known ranks here") end
local base = pick.key
local normal = SPCompat.TotemCastSpell(pick.id, pick.name)

-- the saved keys
local k, e, i, r = WH.ParseKey(base .. ":r1")
check("a fixed-rank key", k == "totem" and e == pick.e and i == pick.i and r == 1)
k, e, i, r = WH.ParseKey(base)
check("an old key: no rank (Highest)", k == "totem" and r == nil)
checkEq("its base", WH.BaseKey(base .. ":r3"), base)
checkEq("with a rank", WH.RankKey(base, 2), base .. ":r2")
checkEq("Highest: the plain key", WH.RankKey(base .. ":r2", nil), base)

-- an old saved wheel loads as it was
WH.Cfg(1).totems = { base }
WH.Push()
local b = _G.ShamanPowerWheel1
checkEq("old wheel: one slot", b:GetAttribute("sp-n"), 1)
checkEq("old wheel: cast as before", b:GetAttribute("sp-spell1"), normal)
check("old wheel: no rank on the slot", WH.slots[1][1].rank == nil and WH.slots[1][1].title == nil)

-- the same totem again (dragged up again: a new spot), then Rank 1 on it
check("a second spot of the same totem", WH.AddSpot(1, base))
checkEq("two spots", #WH.Cfg(1).totems, 2)
WH.SetSpotRank(1, 2, 1)
checkEq("spot 2 at Rank 1", WH.Cfg(1).totems[2], base .. ":r1")
checkEq("spot 1 still Highest", WH.Cfg(1).totems[1], base)
checkEq("its Rank reads back", WH.SpotRank(1, 2), 1)
check("still one totem as far as Put It On goes", WH.HasTotem(1, base) and WH.OnWheels(base) == 1)
local rid, rn, text = SPCompat.TotemRankCast(pick.id, 1)
checkEq("Rank 1's spell", rid, ranks[1])
WH.Push()
checkEq("both on the ring", b:GetAttribute("sp-n"), 2)
checkEq("spot 1 casts as the totem bar does", b:GetAttribute("sp-spell1"), normal)
checkEq("spot 2 casts Rank 1 exactly", b:GetAttribute("sp-spell2"), text)
check("two different casts", b:GetAttribute("sp-spell1") ~= b:GetAttribute("sp-spell2"))
checkEq("its middle name", WH.slots[1][2].title, pick.name .. " (Rank 1)")
checkEq("its cooldown and tooltip: Rank 1's spell", WH.slots[1][2].id, ranks[1])
-- a higher rank on spot 2
WH.SetSpotRank(1, 2, top)
WH.Push()
checkEq("Rank " .. top .. " on spot 2", b:GetAttribute("sp-spell2"), (select(3, SPCompat.TotemRankCast(pick.id, top))))
WH.SetSpotRank(1, 2, 1)
WH.Push()

-- Highest follows the totem's own Rank (Totem Bar menu)
SP:SetTotemRank(ranks[1], 2)
WH.Push()
checkEq("Highest spot: the Totem Bar's Rank 2", b:GetAttribute("sp-spell1"), SPCompat.TotemCastSpell(pick.id, pick.name))
check("which isn't the plain highest", b:GetAttribute("sp-spell1") ~= normal)
checkEq("the Rank 1 spot stays Rank 1", b:GetAttribute("sp-spell2"), text)
SP:SetTotemRank(ranks[1], 0)
WH.Push()

-- Set As Main Totem: the totem itself goes on the bar, the spot's rank is what's cast
WH.Cfg(1).main = true
WH.Push()
local m = b:GetAttribute("sp-macro2")
check("Set As Main: spot 2 sets the totem", m and m:find("/click SPWheelSet" .. pick.e .. "_" .. pick.i, 1, true) ~= nil, tostring(m))
check("and casts Rank 1", m and m:find("/cast " .. text, 1, true) ~= nil, tostring(m))
local helper = _G["SPWheelSet" .. pick.e .. "_" .. pick.i]
checkEq("the bar gets the totem as it casts it (no fixed rank)", helper and helper:GetAttribute("attribute-value"), normal)
WH.Cfg(1).main = nil
WH.Push()

-- the ring: R1 on spot 2 only, its name in the middle
WH.Open(1)
local f = WH.ring
check("spot 1: no mark", not (f.icons[1].rankText and f.icons[1].rankText:IsShown()))
check("spot 2: its mark", f.icons[2].rankText and f.icons[2].rankText:IsShown())
checkEq("spot 2's mark reads R1", f.icons[2].rankText and f.icons[2].rankText:GetText(), "R1")
WH.Paint(f, 2)
checkEq("pointing at it: '<Totem> (Rank 1)'", f.name:GetText(), pick.name .. " (Rank 1)")
WH.Paint(f, 1)
checkEq("pointing at the Highest one: its plain name", f.name:GetText(), pick.name)
WH.Close()

-- the page: one line per spot, R1 on the second, a Rank line in its menu
local rows = SP.TotemWheelRows
local items = {}
rows.wheels.def.list(items)
local spots = {}
for _, it in ipairs(items) do if it.w == 1 and not it.isEmpty then spots[#spots + 1] = it end end
checkEq("Your Wheels: both spots", #spots, 2)
check("each spot its own key", spots[1] and spots[2] and spots[1].key ~= spots[2].key)
-- (the settings pages' one corner mark, IconRow's cornerMark, as Totem Bar > Bar marks a totem's copy)
check("spot 1: no corner mark", rows.wheels.def.cornerMark(spots[1]) == nil)
checkEq("spot 2: R1 in its corner", rows.wheels.def.cornerMark(spots[2]), "R1")
check("not the centered overlay word", rows.wheels.def.overlay == nil or rows.wheels.def.overlay(spots[2]) == nil)
local menu = rows.wheels.def.menu(spots[2])
local rankLine
for _, it in ipairs(menu) do if it.text == "Rank" then rankLine = it end end
check("its menu: Rank", rankLine ~= nil)
if rankLine then
	checkEq("Rank shows Rank 1", (rankLine.value()), "Rank 1")
	local sub = rankLine.sub()
	checkEq("Highest first", sub[1].text, "Highest")
	checkEq("then the ranks you know", #sub, 2 + top)
	for _, it in ipairs(sub) do if it.text == "Rank 2" then it.onClick() end end
	checkEq("picked Rank 2: spot 2", WH.Cfg(1).totems[2], base .. ":r2")
	rankLine = nil
	items = {}
	rows.wheels.def.list(items)
	for _, it in ipairs(items) do if it.w == 1 and it.pos == 2 then
		for _, x in ipairs(rows.wheels.def.menu(it)) do if x.text == "Rank" then rankLine = x end end
	end end
	if rankLine then
		for _, it in ipairs(rankLine.sub()) do if it.text == "Highest" then it.onClick() end end
		checkEq("picked Highest: the plain key again", WH.Cfg(1).totems[2], base)
	end
end
local menu1 = rows.wheels.def.menu(spots[1])
local takeOff = menu1[1]
check("Take It Off is the first line", takeOff and takeOff.text:find("Take It Off", 1, true) == 1)

-- spots move, come off one at a time; Put It On's off takes every rank
WH.SetSpotRank(1, 2, 1)
check("spot 2 moved to Wheel 2", WH.MoveSpot(1, 2, 2, 1) and WH.Cfg(2).totems[1] == base .. ":r1" and #WH.Cfg(1).totems == 1)
WH.AddSpot(1, base .. ":r1")
WH.RemoveSpot(1, 1)
checkEq("one spot taken off: the other stays", WH.Cfg(1).totems[1], base .. ":r1")
WH.AddSpot(1, base)
WH.SetTotem(1, base, false)
checkEq("Put It On off: every rank of it off Wheel 1", #WH.Cfg(1).totems, 0)

-- (review S4) dragged from one wheel onto another that already has it: one spot there, as before; only a drag up
-- from All Your Totems adds a second
local other
for _, t in ipairs(WH.AllTotems()) do if t.key ~= base and SP:KnowsTotem(t.e, t.i) then other = t.key break end end
WH.Cfg(1).totems = { base }
WH.Cfg(2).totems = { other, base }
check("moved onto a wheel that has it", WH.MoveSpot(1, 1, 2, 1))
checkEq("Wheel 2: still one of it (merged)", #WH.Cfg(2).totems, 2)
checkEq("Wheel 2: it sits where it was dropped", WH.Cfg(2).totems[1], base)
checkEq("Wheel 1: it came off", #WH.Cfg(1).totems, 0)
WH.Cfg(1).totems = { base .. ":r1" }
WH.MoveSpot(1, 1, 2, 3)
checkEq("another rank of it: its own spot", #WH.Cfg(2).totems, 3)
WH.Cfg(2).totems = { base }
-- the page's drag up from All Your Totems (its dropOut): a second spot
local wrows = SP.TotemWheelRows
local body = CreateFrame("Frame", nil, UIParent)
body:SetSize(900, 900)
wrows.wheels:Render(body, 0, 0, 900)
local at
for i, it in ipairs(wrows.wheels.list) do if it.w == 2 and not it.isEmpty then at = i end end
check("Wheel 2 drawn on the page", at ~= nil)
if at then
	wrows.pool.def.dropOut({ tk = base, name = "x" }, wrows.wheels, wrows.wheels.slotX[at] + 60, wrows.wheels.slotY[at] + 20)
	checkEq("dragged up again from All Your Totems: a second spot", #WH.Cfg(2).totems, 2)
end
wrows.wheels:Release()
WH.Cfg(1).totems, WH.Cfg(2).totems = {}, {}

SP.opt.totemRank = keepRank
SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
SP.db.profile.totemWheelsAdded = keepAdded
WH.Changed()
finish()
