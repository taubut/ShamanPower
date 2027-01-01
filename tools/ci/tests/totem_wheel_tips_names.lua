-- client: both
-- (3.0.9.26, @goatgoat944 on YouTube 12-29: "any chance we can get tool tips on the totem wheels when selecting or
-- atleast an option to name the totems"; mockup A148) Two new picture choices in the Totem Wheel page's Look
-- section, both off to start. Show Tooltips: the game's own tooltip for the spot pointed at, beside its icon, set only
-- when the spot pointed at changes, gone in the middle, on letting go and when the ring closes, never in the live
-- preview. Show Totem Names: each spot's name under its icon (10, outlined), wrapped, never cut; the one pointed at
-- white, the others light gray; the ring grows so nothing overlaps.
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.Tip and WH.HideTip and SP.TotemWheelLookRow) then skip("no wheel tooltips here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook, keepAdded = SP.opt.totemWheels, SP.opt.totemWheel, SP.opt.totemWheelsAdded
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}
SP.db.profile.totemWheelsAdded = nil

local known = {}
for _, t in ipairs(WH.AllTotems()) do if SP:KnowsTotem(t.e, t.i) then known[#known + 1] = t end end
if #known < 6 then skip("fewer than 6 known totems here") end
local function wheelOf(n)
	local keys = {}
	for k = 1, math.min(n, #known) do keys[k] = known[k].key end
	WH.Cfg(1).totems = keys
	WH.Push()
end

-- counting what the tooltip is asked to show
local calls = 0
local realSpell, realItem = GameTooltip.SetSpellByID, GameTooltip.SetItemByID
GameTooltip.SetSpellByID = function(self, ...) calls = calls + 1; if realSpell then return realSpell(self, ...) end end
GameTooltip.SetItemByID = function(self, ...) calls = calls + 1; if realItem then return realItem(self, ...) end end
local function tipOn(b) return GameTooltip:IsShown() and GameTooltip:GetOwner() == b end

-- both off to start: nothing new
check("Show Tooltips off to start", WH.Look("tips") == false)
check("Show Totem Names off to start", WH.Look("names") == false)
wheelOf(3)
WH.Open(1)
local f = WH.ring
f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER")
local sizeOff = f:GetWidth()
WH.Paint(f, 2)
check("off: no tooltip", not tipOn(f.icons[2]) and calls == 0)
check("off: no names", not (f.icons[1].label and f.icons[1].label:IsShown()))
WH.Close()

-- Show Tooltips
WH.SetLook("tips", true)
WH.Open(1)
f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER")
WH.Paint(f, 2)
check("pointing at spot 2: its tooltip, beside it", tipOn(f.icons[2]))
checkEq("asked once", calls, 1)
WH.Paint(f, 3)
check("pointing at spot 3: the tooltip moves to it", tipOn(f.icons[3]) and calls == 2)
WH.Paint(f, nil)
check("in the middle: gone", not GameTooltip:IsShown())
WH.Paint(f, 1)
check("pointing again: back", tipOn(f.icons[1]))
-- the ring's own tracking: the tooltip is set only when the spot pointed at changes
local realCursor = GetCursorPosition
local scale = UIParent:GetEffectiveScale()
GetCursorPosition = function() return (f.ox + 100) * scale, f.oy * scale end   -- (right of the middle)
f.picked = nil
WH.Track(f)
local after = calls
WH.Track(f); WH.Track(f)
checkEq("the same spot: the tooltip not set again", calls, after)
local k = f.picked
check("tracking: it follows the spot pointed at", k ~= nil and tipOn(f.icons[k]))
GetCursorPosition = realCursor
WH.Close()
check("let go (the ring closes): gone", not GameTooltip:IsShown())
-- the live preview never shows it
SP:TotemWheelDemo(true)
check("live preview: no tooltip", not (GameTooltip:IsShown() and WH.tipOwner ~= nil))
SP:TotemWheelDemo(false)
-- a fixed-rank spot shows that rank's tooltip; an item its item's
local ranked
for _, t in ipairs(known) do local r, n = WH.TotemRanks(t.e, t.i) if r and n >= 2 then ranked = { t, r } break end end
if ranked then
	WH.Cfg(1).totems = { ranked[1].key .. ":r1", known[1].key }
	WH.Push()
	WH.Open(1)
	local asked
	GameTooltip.SetSpellByID = function(self, id) asked = id; calls = calls + 1 end
	WH.Paint(WH.ring, 1)
	checkEq("a Rank 1 spot: Rank 1's tooltip", asked, ranked[2][1])
	WH.Close()
	GameTooltip.SetSpellByID = function(self, ...) calls = calls + 1; if realSpell then return realSpell(self, ...) end end
end

-- Show Totem Names: 3, 6 and 12 spots, nothing overlapping, nothing cut
WH.SetLook("tips", false)
WH.SetLook("names", true)
local function rect(r) return { r:GetLeft(), r:GetBottom(), r:GetRight(), r:GetTop() } end
local function overlap(a, b) return a[1] < b[3] - 0.5 and b[1] < a[3] - 0.5 and a[2] < b[4] - 0.5 and b[2] < a[4] - 0.5 end
-- (review S1) every count from 3 to 12, at Icon Size 24, 40 and 64, pointing at each spot in turn (the one pointed
-- at grows): no name on the middle's circle, another name or another icon
for _, size in ipairs({ 24, 40, 64 }) do
	WH.SetLook("iconSize", size)
	for n = 3, 12 do
		if #known >= n then
			wheelOf(n)
			WH.Open(1)
			f = WH.ring
			f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER")
			local bad
			for p = 1, n do
				WH.Paint(f, p)
				__sim.advance(0)
				local cx, cy = f:GetCenter()
				local labels, icons = {}, {}
				for i = 1, n do
					local b = f.icons[i]
					if not (b.label and b.label:IsShown() and b.label:GetText() == WH.slots[1][i].name) then bad = "name " .. i .. " missing" end
					-- the words' own box (the label is as wide as the longest word allows; its letters are what show)
					local w, h = math.min(b.label:GetStringWidth(), b.label:GetWidth()), b.label:GetStringHeight()
					local mx = (b.label:GetLeft() + b.label:GetRight()) / 2
					local top = b.label:GetTop()
					labels[i], icons[i] = { mx - w / 2, top - h, mx + w / 2, top }, rect(b)
					if h <= 0 then bad = "empty " .. i end
				end
				for i = 1, n do
					for j = 1, n do
						if i ~= j and overlap(labels[i], labels[j]) then bad = "names " .. i .. "/" .. j end
						if i ~= j and overlap(labels[i], icons[j]) then bad = "name " .. i .. " over icon " .. j end
					end
					local l = labels[i]
					local nx = math.max(l[1], math.min(cx, l[3]))
					local ny = math.max(l[2], math.min(cy, l[4]))
					if (nx - cx) ^ 2 + (ny - cy) ^ 2 < 55 * 55 then bad = "name " .. i .. " in the middle" end
				end
				if bad then bad = bad .. " (pointing at " .. p .. ")" break end
			end
			check("Icon Size " .. size .. ", " .. n .. " spots: no overlaps", bad == nil, bad)
			WH.Paint(f, 2)
			checkEq(size .. "/" .. n .. ": the pointed name in white", (select(1, f.icons[2].label:GetTextColor())), 1)
			check(size .. "/" .. n .. ": the others light gray", math.abs((select(1, f.icons[1].label:GetTextColor())) - 0.85) < 0.01)
			WH.Close()
		end
	end
end
WH.SetLook("iconSize", 40)
wheelOf(3)
WH.Open(1)
check("names on: the ring grows to make room", WH.ring:GetWidth() > sizeOff)
WH.Close()
-- a word is never broken: each name's box at least as wide as its longest word
WH.Open(1)
local m = WH.ring.measure
local wide = true
for i, b in ipairs(WH.ring.icons) do
	if b:IsShown() and m then
		for word in string.gmatch(b.label:GetText() or "", "%S+") do
			m:SetText(word)
			if m:GetStringWidth() > b.label:GetWidth() then wide = false end
		end
	end
end
check("names: never wider words than their box", wide)
WH.Close()

-- the page: picked by picture, and Reset Page Settings
local body = CreateFrame("Frame", nil, UIParent)
body:SetSize(900, 1400)
local Look = SP.TotemWheelLookRow
Look:Render(body, 0, 0, 900)
local cards = {}
for _, card in ipairs(Look.frame.cards) do cards[card.group .. ":" .. card.choice] = card end
check("Look: Tooltips' two pictures", cards["tips:off"] ~= nil and cards["tips:on"] ~= nil)
check("Look: Totem Names' two pictures", cards["names:off"] ~= nil and cards["names:on"] ~= nil)
checkEq("their words", cards["tips:on"] and cards["tips:on"].text:GetText(), "Show Tooltips")
checkEq("their words", cards["names:on"] and cards["names:on"].text:GetText(), "Show Totem Names")
cards["names:off"]:Click()
check("No Names picked: off", WH.Look("names") == false and cards["names:off"].sel:IsShown())
cards["tips:on"]:Click()
check("Show Tooltips picked: on", WH.Look("tips") == true and cards["tips:on"].sel:IsShown())
cards["names:on"]:Click()
SP:TotemWheelResetPage()
check("Reset Page Settings: both off again", WH.Look("tips") == false and WH.Look("names") == false)

GameTooltip.SetSpellByID, GameTooltip.SetItemByID = realSpell, realItem
GameTooltip:Hide()
SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
SP.db.profile.totemWheelsAdded = keepAdded
WH.Changed()
finish()
