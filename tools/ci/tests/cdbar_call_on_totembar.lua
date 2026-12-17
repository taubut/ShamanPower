-- client: forever
-- (3.0.9.24, #41, Lambert on Discord: "the drop all icon left side that has totemic recall when right clicked, and the
-- totemic call right side to move them") WoW: Forever's Totemic Call (Cooldown Bar item 11) has the Bar choice Totemic
-- Recall has: Totem Bar puts the Cooldown Bar's own button at the end of the totem bar, after Totemic Recall (it keeps
-- its cast, cooldown and key), and out of the Cooldown Bar. Off to start (never Recall's old saved value); back on the
-- Cooldown Bar when switched back. Not with the Compact style.
local SP = ShamanPower
local o = SP.opt
if not (SP.TotemBarCall and SPCompat.SpellExists(437009)) then skip("no Totemic Call here") end
__sim.advance(0.3)
local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end
local keep = { bar = o.showCooldownBar, show = o.cdbarShowTotemicProjection, items = copy(o.cdbarItem), legacy = o.totemicCallOnTotemBar,
	style = o.totemBarStyle }
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 437009 then return true end return KN(id) end
local realKnown = IsSpellKnown
IsSpellKnown = function(id, ...) if id == 437009 then return true end return realKnown(id, ...) end
o.showCooldownBar = true
o.cdbarShowTotemicProjection = true
SP:RecreateCooldownBar()
SP:UpdateMiniTotemBar()
__sim.advance(0.2)
local function callBtn() return SP:GetCooldownButtonByCooldownType(11) end
check("Totemic Call on the Cooldown Bar", callBtn() ~= nil)
if not callBtn() then
	SPCompat.KnowsSpellID, IsSpellKnown = KN, realKnown
	finish() return
end

-- off to start, whatever Totemic Recall's old shared key says
o.totemicCallOnTotemBar = true
checkEq("off to start (Recall's old key on)", SP:CdItemOpt(11, "onTotemBar"), false)
check("on the Cooldown Bar", callBtn():GetParent() == SP.cooldownBar and SP:TotemBarCall() == nil)
o.totemicCallOnTotemBar = keep.legacy

-- Totem Bar
SP:SetCdItemOpt(11, "onTotemBar", true)
__sim.advance(0.2)
local b = callBtn()
check("Totem Bar: the same button", SP:TotemBarCall() == b)
check("on the totem bar", b and b:GetParent() == SP.autoButton and b.spOnTotemBar == true)
check("shown", b and b:IsShown())
checkEq("the totem bar's button size", b and math.floor(b:GetWidth() + 0.5), 26)
-- at the end: right of every totem, and of Totemic Recall when it's there
local _, _, _, bx = b:GetPoint(1)
local rightmost = 0
for e = 1, 4 do
	local t = SP.totemButtons[e]
	if t and t:IsShown() then local _, _, _, x = t:GetPoint(1); if x and x > rightmost then rightmost = x end end
end
check("after the totems", bx and bx > rightmost, tostring(bx) .. " vs " .. tostring(rightmost))
local recall = _G.ShamanPowerAutoTotemicCall
if recall and recall:IsShown() then
	local _, _, _, rx = recall:GetPoint(1)
	check("after Totemic Recall", bx > rx, tostring(bx) .. " vs " .. tostring(rx))
end
-- the totem bar is wide enough for it
local right = (bx or 0) + 26
check("inside the totem bar", SP.autoButton:GetWidth() >= right, tostring(SP.autoButton:GetWidth()) .. " < " .. tostring(right))
-- the Cooldown Bar laid out without it
SP:UpdateCooldownBarLayout()
check("not laid out on the Cooldown Bar", b:GetParent() == SP.autoButton)

-- back to the Cooldown Bar
SP:SetCdItemOpt(11, "onTotemBar", false)
__sim.advance(0.2)
local b2 = callBtn()
check("Cooldown Bar again: on it", b2 and b2:GetParent() == SP.cooldownBar and not b2.spOnTotemBar)
check("the old button not left on the totem bar", not (b:GetParent() == SP.autoButton and b:IsShown()))

-- Compact: it stays on the Cooldown Bar
SP:SetCdItemOpt(11, "onTotemBar", true)
if SP.CompactActive then
	local realC = SP.CompactActive
	SP.CompactActive = function() return true end
	check("Compact: stays on the Cooldown Bar", SP:TotemBarCall() == nil)
	SP.CompactActive = realC
end

-- put back
SP:SetCdItemOpt(11, "onTotemBar", nil)
o.cdbarItem = keep.items
o.showCooldownBar, o.cdbarShowTotemicProjection = keep.bar, keep.show
SPCompat.KnowsSpellID, IsSpellKnown = KN, realKnown
SP:RecreateCooldownBar()
SP:UpdateMiniTotemBar()
finish()
