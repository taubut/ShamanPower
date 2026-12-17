-- client: both
-- (3.0.9.24, A139, the owner 12-17) the Totem Wheel module (ShamanPower_TotemWheel) and its page, Settings > Bars >
-- Totem Wheel (ShamanPower_Config/WheelIcons.lua), laid out as Ready Reminders' Icons tab: Your Wheels (four, named
-- Wheel 1 to Wheel 4 until renamed), All Your Totems under them (dragged up, a totem stays there too: the same totem
-- on as many wheels as the player likes), the look picked by picture (Background, Pointing At A Totem, The Middle's
-- Circle, In The Middle), Background Opacity and Icon Size, each wheel's key; the module's own switch; the live preview;
-- Reset Page Settings (the look and the wheels' names and switches; their totems and keys stay).
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.PlaceTotem and WH.Look and SP.TotemWheelRows and SP.TotemWheelLookRow) then skip("no Totem Wheel module here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook = SP.opt.totemWheels, SP.opt.totemWheel
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}

local picks = {}
for _, t in ipairs(WH.AllTotems()) do
	if SP:KnowsTotem(t.e, t.i) and #picks < 4 then picks[#picks + 1] = t end
end
if #picks < 4 then skip("fewer than 4 known totems here") end
local A, B, C, D = picks[1].key, picks[2].key, picks[3].key, picks[4].key

-- names and the module's switch
checkEq("a wheel's name to start", WH.Name(2), "Wheel 2")
WH.Cfg(2).name = "PvP"
checkEq("renamed", WH.Name(2), "PvP")
check("the module on to start", SP:TotemWheelModuleOn() and WH.On(1))

-- the same totem on two wheels; places; a move; off a wheel
check("A onto Wheel 1", WH.PlaceTotem(1, A))
check("B onto Wheel 1", WH.PlaceTotem(1, B))
check("A onto PvP too", WH.PlaceTotem(2, A))
check("the same totem on two wheels", WH.HasTotem(1, A) and WH.HasTotem(2, A))
checkEq("All Your Totems' green line: A on 2 wheels", WH.OnWheels(A), 2)
WH.PlaceTotem(1, C, 1)
checkEq("C dropped at the start of Wheel 1: first on its ring", WH.Cfg(1).totems[1], C)
WH.PlaceTotem(1, C, 3)
checkEq("dragged along its wheel to the end", WH.Cfg(1).totems[3], C)
WH.PlaceTotem(2, B, 1, 1)
check("B moved from Wheel 1 onto PvP (a move, not a copy)", WH.HasTotem(2, B) and not WH.HasTotem(1, B))
WH.SetTotem(2, A, false)
check("A dragged down off PvP: still on Wheel 1", WH.HasTotem(1, A) and not WH.HasTotem(2, A))
-- a full wheel refuses one more
local full = {}
for _, t in ipairs(WH.AllTotems()) do if #full < WH.MAX then full[#full + 1] = t.key end end
if #full == WH.MAX then
	WH.Cfg(3).totems = { unpack(full) }
	local other
	for _, t in ipairs(WH.AllTotems()) do if not WH.HasTotem(3, t.key) then other = t.key break end end
	if other then check("a full wheel (12) refuses one more", not WH.PlaceTotem(3, other)) end
	WH.Cfg(3).totems = {}
end

-- the page's rows
local rows = SP.TotemWheelRows
local items = {}
rows.wheels.def.list(items)
local empties, onW1 = 0, 0
for _, it in ipairs(items) do
	if it.isEmpty then empties = empties + 1 end
	if it.w == 1 and not it.isEmpty then onW1 = onW1 + 1 end
end
checkEq("Your Wheels: Wheel 1's totems", onW1, #WH.Cfg(1).totems)
checkEq("Your Wheels: the two empty wheels show an empty plate", empties, 2)
local pool = {}
rows.pool.def.list(pool)
check("All Your Totems: every totem", #pool == #WH.AllTotems())
local markA
for _, it in ipairs(pool) do if it.tk == A then markA = rows.pool.def.mark(it) end end
check("All Your Totems: A's green line (it's on a wheel)", markA == true)

-- the module off: no wheel opens
SP:SetTotemWheelModuleOn(false)
WH.Push()
checkEq("the module off: Wheel 1 has nothing to pick", _G.ShamanPowerWheel1 and _G.ShamanPowerWheel1:GetAttribute("sp-n"), 0)
SP:SetTotemWheelModuleOn(true)
WH.Push()
check("on again: Wheel 1's totems back", (_G.ShamanPowerWheel1:GetAttribute("sp-n") or 0) > 0)

-- the look on the ring: the new player's picks first
checkEq("Background Opacity to start", WH.Look("opacity"), 0.5)
checkEq("Pointing At A Totem to start: Gray Out The Others", WH.Look("point"), "gray")
checkEq("The Middle's Circle to start", WH.Look("circle"), "circle")
checkEq("In The Middle to start: Logo + Name", WH.Look("middle"), "logoname")
WH.Open(1)
local f = WH.ring
check("the ring opens", f and f:IsShown())
local _, _, _, bgA = f.bg:GetVertexColor()
check("its background at 50%", math.abs((bgA or 0) - 0.5) < 0.01, tostring(bgA))
check("the circle, the logo and the name", f.midRing:IsShown() and f.logo and f.logo:IsShown() and f.name:IsShown())
WH.Paint(f, 2)
check("pointing: the others grayed and faded", f.icons[1]:GetAlpha() < 0.7 and f.icons[2]:GetAlpha() == 1)
WH.SetLook("point", "edge")
WH.Paint(f, 2)
check("Blue Edge: the others as they are", f.icons[1]:GetAlpha() == 1)
WH.SetLook("circle", "nocircle")
check("No Circle: no ring, the logo and name stay", not f.midRing:IsShown() and f.logo:IsShown())
WH.SetLook("circle", "nothing")
check("Nothing: an empty middle", not f.midRing:IsShown() and not f.logo:IsShown() and not f.name:IsShown())
WH.SetLook("circle", "circle")
WH.SetLook("middle", "name")
check("Name Only: no logo, the name", not f.logo:IsShown() and f.name:IsShown())
WH.SetLook("opacity", 0)
check("Background None: no background", not f.bg:IsShown())
WH.SetLook("iconSize", 56)
WH.Close()
WH.Open(1)
checkEq("Icon Size: the totems at 56", math.floor(WH.ring.icons[1]:GetWidth() + 0.5), 56)
WH.Close()

-- the picture cards: drawn, and a click picks
local body = CreateFrame("Frame", nil, UIParent)
body:SetSize(900, 900)
local Look = SP.TotemWheelLookRow
local lf, lh = Look:Render(body, 0, 0, 900)
check("the look's pictures drawn", lf ~= nil and (lh or 0) > 400)
local seeCard
for _, card in ipairs(Look.frame.cards) do if card.group == "bg" and card.choice == "see" then seeCard = card end end
if seeCard then
	seeCard:Click()
	checkEq("See-Through's picture: Background Opacity 50%", WH.Look("opacity"), 0.5)
	check("its picture marked", seeCard.sel:IsShown())
end

-- the live preview
SP:TotemWheelDemo(true)
check("the live preview: the ring, pointing at a totem", WH.ring:IsShown() and WH.demoOn and WH.ring.picked ~= nil)
SP:TotemWheelDemo(false)
check("and back: hidden, tracking again", not WH.ring:IsShown() and not WH.demoOn and WH.ring:GetScript("OnUpdate") ~= nil)

-- Reset Page Settings: the look and the names go back; the totems stay
local had = #WH.Cfg(1).totems
SP:TotemWheelResetPage()
checkEq("reset: the look back", WH.Look("opacity"), 0.5)
checkEq("reset: the names back", WH.Name(2), "Wheel 2")
checkEq("reset: the totems stay", #WH.Cfg(1).totems, had)

SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
WH.Push()
finish()
