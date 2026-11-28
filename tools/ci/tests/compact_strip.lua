-- client: forever
-- (3.0.9.20, mockup A118 B "slim strip", the owner's pick; Falcon on Discord, bug-reports 11-22: a button for Call of the
-- Ancestors next to Drop All in Compact (lines)) In Compact, Drop All, Call of the Ancestors / Spirits (once learned) and
-- Totemic Call share one slim row after the separator: squares the size of the lines' icon squares, the Calls from the
-- start and Totemic Call at the far end; a column beside vertical lines. A Call square drops its Call; a right-click opens
-- Totem Bar > Bar. The icon styles keep the big buttons, and a popped-out Drop All keeps its own.
local SP = ShamanPower
local A = __sim.A
if not SP.SetTotemBarStyle then skip("no bar styles here") end
local o = SP.opt
local keep = { style = SP:GetTotemBarStyle(o), orient = o.compactOrientation, recall = o.cdbarShowRecall,
	onBar = SP.CdItemOpt and SP:CdItemOpt(2, "onTotemBar"), known = {} }
-- the totem sets' API (the sim has no Blizzard totem bar) and all three Calls learned
local was = { set = rawget(_G, "SetMultiCastSpell"), get = rawget(_G, "GetMultiCastTotemSpells"), bar = C_ActionBar.GetMultiCastBarIndex }
SetMultiCastSpell = was.set or function() end
GetMultiCastTotemSpells = was.get or function() return nil end
C_ActionBar.GetMultiCastBarIndex = was.bar or function() return 7 end
for _, id in ipairs({ 66842, 66843, 66844, 36936 }) do keep.known[id] = A.known[id]; A.known[id] = true end
__sim.W.fireEvent("SPELLS_CHANGED")
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", true) end
o.cdbarShowRecall = true
o.compactOrientation = nil
SP:SetTotemBarStyle("compact")
__sim.advance(0.3)
SP:UpdateMiniTotemBar()
__sim.advance(0.2)

local da, tc = _G.ShamanPowerAutoDropAll, _G.ShamanPowerAutoTotemicCall
local anc, spi = _G.ShamanPowerStripAncestorsBtn, _G.ShamanPowerStripSpiritsBtn
check("Call of the Ancestors has a square", anc ~= nil and anc:IsShown())
check("Call of the Spirits has a square", spi ~= nil and spi:IsShown())
if not (anc and spi) then finish() return end
local q = SP:CompactStripSquare()
local function near(a, b) return a and b and math.abs(a - b) < 0.6 end
checkEq("Drop All is a square the size of the lines' icons", math.floor(da:GetWidth() + 0.5), q)
checkEq("Totemic Call too", math.floor(tc:GetWidth() + 0.5), q)
checkEq("the Call squares too", math.floor(anc:GetWidth() + 0.5), q)
check("one row: Drop All, Ancestors, Spirits, Totemic Call", near(da:GetTop(), anc:GetTop()) and near(da:GetTop(), spi:GetTop()) and near(da:GetTop(), tc:GetTop()))
check("Drop All first, then Ancestors, then Spirits", da:GetRight() < anc:GetLeft() and anc:GetRight() < spi:GetLeft())
-- the totem lines: the strip sits under them, Totemic Call at their far end
local lowest
for e = 1, 4 do local b = SP.totemButtons[e]; if b and b:IsShown() and (not lowest or b:GetTop() < lowest:GetTop()) then lowest = b end end
check("under the totem lines", da:GetTop() < lowest:GetBottom())
local lineRight = lowest:GetRight() * lowest:GetEffectiveScale() / tc:GetEffectiveScale()
check("Totemic Call at the far end of the lines", math.abs(tc:GetRight() - lineRight) < 1.5, tostring(tc:GetRight()) .. " vs " .. tostring(lineRight))
check("the bar holds the strip", SP.autoButton:GetBottom() <= da:GetBottom() and da:GetBottom() - SP.autoButton:GetBottom() < 10)

-- the Call squares cast their Call; right-click opens Totem Bar > Bar
checkEq("Ancestors: a click drops it", anc:GetAttribute("type1"), "spell")
check("Ancestors: its spell", anc:GetAttribute("spell1") == (GetSpellInfo(66843) or 66843), tostring(anc:GetAttribute("spell1")))
check("Spirits: its spell", spi:GetAttribute("spell1") == (GetSpellInfo(66844) or 66844))
local opened
local realOpen = SP.OpenConfigWindow
SP.OpenConfigWindow = function(_, path) opened = path end
local onClick = anc:GetScript("OnClick")
if onClick then pcall(onClick, anc, "RightButton", false) end
SP.OpenConfigWindow = realOpen
check("right-click: Totem Bar > Bar", type(opened) == "table" and opened[1] == "buttons" and opened[2] == "auto_button")

-- not learned yet: no square for it, Totemic Call still at the far end
A.known[66844] = false
SP:UpdateMiniTotemBar(); __sim.advance(0.1)
check("Call of the Spirits not learned: no square", not spi:IsShown())
check("Ancestors still there", anc:IsShown())
check("Totemic Call still at the far end", math.abs(tc:GetRight() - lineRight) < 1.5)
A.known[66844] = true

-- vertical lines: the strip is a column beside them, Totemic Call at the bottom
o.compactOrientation = "vertical"
SP:ApplyCompactStyle(); __sim.advance(0.2)
SP:UpdateMiniTotemBar(); __sim.advance(0.2)
check("vertical lines: one column", near(da:GetLeft(), anc:GetLeft()) and near(da:GetLeft(), tc:GetLeft()))
check("vertical lines: Drop All on top, then the Calls", da:GetBottom() > anc:GetTop() and anc:GetBottom() > spi:GetTop())
check("vertical lines: Totemic Call at the bottom", tc:GetTop() < spi:GetBottom())
o.compactOrientation = nil
SP:ApplyCompactStyle(); __sim.advance(0.2)

-- Drop All popped out: its own size in its own frame; the strip keeps the others
if SP.PopOutDropAll and SP.ReturnPopOutToBar then
	SP:PopOutDropAll(); __sim.advance(0.3)
	SP:UpdateMiniTotemBar(); __sim.advance(0.2)
	checkEq("Drop All popped out: its own size again", math.floor(da:GetWidth() + 0.5), 26)
	check("popped out: the Call squares stay in the strip", anc:IsShown() and near(anc:GetTop(), tc:GetTop()))
	SP:ReturnPopOutToBar("dropall"); __sim.advance(0.3)
	SP:UpdateMiniTotemBar(); __sim.advance(0.2)
	checkEq("back on the bar: a square again", math.floor(da:GetWidth() + 0.5), q)
end

-- an icon style: the big buttons as before, no Call squares
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
SP:UpdateMiniTotemBar(); __sim.advance(0.2)
checkEq("Normal style: Drop All is 26 again", math.floor(da:GetWidth() + 0.5), 26)
checkEq("Normal style: Totemic Call is 26 again", math.floor(tc:GetWidth() + 0.5), 26)
check("Normal style: no Call squares", not anc:IsShown() and not spi:IsShown())

-- put everything back
SP:SetTotemBarStyle(keep.style)
o.compactOrientation, o.cdbarShowRecall = keep.orient, keep.recall
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", keep.onBar) end
for id, v in pairs(keep.known) do A.known[id] = v end
SetMultiCastSpell, GetMultiCastTotemSpells, C_ActionBar.GetMultiCastBarIndex = was.set, was.get, was.bar
__sim.W.fireEvent("SPELLS_CHANGED")
SP:UpdateMiniTotemBar()
finish()
