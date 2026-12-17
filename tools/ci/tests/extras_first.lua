-- client: both
-- (3.0.9.24, the owner: "make it so both totemic recall and totemic call can be dragged around the same way the drop all
-- button can be") Totem Bar > Bar's Buttons row: Totemic Recall (and WoW: Forever's Totemic Call) drag to the start or the
-- end of the bar, each on its own, as Drop All does. At the start they go before the totems, in the order Drop All,
-- Totemic Recall, Totemic Call, with the separator after them; the rest stay at the end after a second separator. Square
-- too. Dragged back, or Reset Page Settings: at the end again.
local SP = ShamanPower
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
if not (ns and SP.TotemBarExtrasLead and SP.autoButton and SP.CooldownTypeExists and SP:CooldownTypeExists(2)) then
	skip("no totem bar with Totemic Recall here")
end
local o = SP.opt
local keep = { d = o.dropAllFirst, r = o.recallFirst, c = o.callFirst, layout = o.layout, shown = o.cdbarShowRecall,
	proj = o.cdbarShowTotemicProjection, bar = o.showCooldownBar,
	recall = SP:CdItemOwnOpt(2, "onTotemBar"), call = SP:CdItemOwnOpt(11, "onTotemBar") }
local forever = SPCompat.FOREVER and SPCompat.SpellExists(437009)
local KN, realKnown = SPCompat.KnowsSpellID, IsSpellKnown
if forever then
	SPCompat.KnowsSpellID = function(id) if id == 437009 then return true end return KN(id) end
	IsSpellKnown = function(id, ...) if id == 437009 then return true end return realKnown(id, ...) end
	o.showCooldownBar, o.cdbarShowTotemicProjection = true, true
end
o.cdbarShowRecall = true
SP:SetCdItemOpt(2, "onTotemBar", true)
if forever then SP:SetCdItemOpt(11, "onTotemBar", true) end
o.dropAllFirst, o.recallFirst, o.callFirst = nil, nil, nil
SP:RecreateCooldownBar()
SP:UpdateMiniTotemBar()
__sim.advance(0.3)

local function putBack()
	o.dropAllFirst, o.recallFirst, o.callFirst, o.layout = keep.d, keep.r, keep.c, keep.layout
	o.cdbarShowRecall, o.cdbarShowTotemicProjection, o.showCooldownBar = keep.shown, keep.proj, keep.bar
	SP:SetCdItemOpt(2, "onTotemBar", keep.recall)
	SP:SetCdItemOpt(11, "onTotemBar", keep.call)
	SPCompat.KnowsSpellID, IsSpellKnown = KN, realKnown
	if ShamanPowerConfig.Hide then ShamanPowerConfig:Hide() end
	SP:RecreateCooldownBar()
	SP:UpdateMiniTotemBar()
end
if not SP:IsTotemBarHorizontal() then putBack(); skip("this test reads a bar that runs across") end
local tc, da = _G.ShamanPowerAutoTotemicCall, _G.ShamanPowerAutoDropAll
local call = forever and SP:TotemBarCall() or nil
if forever then check("Totemic Call is on the totem bar", call ~= nil) end
check("Totemic Recall is on the totem bar", tc and tc:IsShown())

local scaleK = SP.totemButtons[1]:GetEffectiveScale() / tc:GetEffectiveScale()
local function x(f) return f and f:GetLeft() end
local function totemX(pick)
	local best
	for e = 1, 4 do
		local b = SP.totemButtons[e]
		if b and b:IsShown() and (not best or pick(b:GetLeft(), best)) then best = b:GetLeft() end
	end
	return (best or 0) * scaleK
end
local function firstX() return totemX(function(a, b) return a < b end) end
local function lastX() return totemX(function(a, b) return a > b end) end
local w0 = SP.autoButton:GetWidth()
check("as before: Totemic Recall after the totems", x(tc) > lastX())
do
	local right = 0
	for _, n in ipairs({ "ShamanPowerAutoTotemicCall", "ShamanPowerAutoDropAll", "ShamanPowerEarthShieldBtn" }) do
		local f = _G[n]
		if f and f:IsShown() then right = math.max(right, f:GetRight()) end
	end
	check("as before: every button inside the bar's frame", SP.autoButton:GetRight() >= right - 0.5,
		tostring(SP.autoButton:GetRight()) .. " vs " .. tostring(right))
end
checkEq("as before: no room before the totems", SP:TotemBarExtrasLead(), 0)

-- the row: Recall and Call drag like Drop All
ShamanPowerConfig:Open({ "buttons", "auto_button" })
__sim.advance(0.3)
local row = ns.CustomRows.tbButtons
local function refresh()
	if row:ListChanged() and ShamanPowerConfig.RefreshCurrent then ShamanPowerConfig:RefreshCurrent() end
	__sim.advance(0.2)
	row = ns.CustomRows.tbButtons
end
local function item(key) for _, it in ipairs(row.list or {}) do if it.key == key then return it end end end
local function at(key) for i, it in ipairs(row.list or {}) do if it.key == key then return i end end end
local r = item("recall")
check("Totemic Recall can be dragged", r and row.def.movable(r))
local firstE, lastE
for i, it in ipairs(row.list) do if type(it.key) == "number" then firstE = firstE or i; lastE = i end end
checkEq("Totemic Recall dropped before the first two elements: the start", r and row.def.snapGap(r, firstE + 1), firstE)
checkEq("Totemic Recall dropped near the end: after the elements", r and row.def.snapGap(r, lastE), lastE + 1)
if forever then
	local c = item("totemiccall")
	check("Totemic Call can be dragged", c and row.def.movable(c))
end

-- Totemic Recall to the start
row.def.move(r, 1)
__sim.advance(0.2)
check("Totemic Recall dragged to the start: saved", o.recallFirst == true)
check("Totemic Recall before the totems on the bar", x(tc) < firstX(), tostring(x(tc)) .. " vs " .. tostring(firstX()))
check("Drop All stays after the totems", x(da) > lastX())
local sep, sep2 = _G.ShamanPowerAutoSeparator, _G.ShamanPowerAutoSeparator2
check("a separator between Totemic Recall and the totems", sep and sep:IsShown() and x(sep) > x(tc) and x(sep) < firstX())
check("a second one before Drop All", sep2 and sep2:IsShown() and x(sep2) > lastX() and x(sep2) < x(da))
local grow = 12 - SP:TotemBarSpacing()
check("the bar keeps its size, a separator more", math.abs(SP.autoButton:GetWidth() - (w0 + grow)) < 0.01,
	tostring(w0) .. " -> " .. tostring(SP.autoButton:GetWidth()))
-- (3.0.9.24, the owner: "fix the anniversary issue") with Earth Shield's button too (Anniversary), every button inside the
-- bar's frame: its size used to leave Totemic Recall and the separator out
local function insideBar()
	local right = 0
	for _, n in ipairs({ "ShamanPowerAutoTotemicCall", "ShamanPowerAutoDropAll", "ShamanPowerEarthShieldBtn" }) do
		local f = _G[n]
		if f and f:IsShown() then right = math.max(right, f:GetRight()) end
	end
	return SP.autoButton:GetRight() >= right - 0.5, tostring(SP.autoButton:GetRight()) .. " vs " .. tostring(right)
end
check("every button inside the bar's frame (Totemic Recall first)", insideBar())
refresh()
check("the row lists Totemic Recall before the elements, Drop All after", at("recall") < at(1) and at("dropall") > at(1))

-- Totemic Call too (WoW: Forever), then Drop All: the order at the start is Drop All, Totemic Recall, Totemic Call
if forever then
	row.def.move(item("totemiccall"), 1)
	__sim.advance(0.2)
	call = SP:TotemBarCall()
	check("Totemic Call dragged to the start: saved", o.callFirst == true)
	check("Totemic Call before the totems, after Totemic Recall", call and x(call) > x(tc) and x(call) < firstX(),
		tostring(call and x(call)) .. " / " .. tostring(x(tc)) .. " / " .. tostring(firstX()))
	refresh()
	row.def.move(item("dropall"), 1)
	__sim.advance(0.2)
	check("all three at the start: Drop All, Totemic Recall, Totemic Call", x(da) < x(tc) and x(tc) < x(call) and x(call) < firstX())
	check("all three at the start: the bar keeps its size", math.abs(SP.autoButton:GetWidth() - w0) < 0.01,
		tostring(w0) .. " -> " .. tostring(SP.autoButton:GetWidth()))
	check("all three at the start: no second separator", not (sep2 and sep2:IsShown()))
	refresh()
	check("the row: Drop All, Totemic Recall, Totemic Call, then the elements",
		at("dropall") < at("recall") and at("recall") < at("totemiccall") and at("totemiccall") < at(1))
	o.dropAllFirst = nil
	SP:UpdateMiniTotemBar()
	__sim.advance(0.1)
end

-- Square: the ones at the start in a column before the square
o.layout = "Square"
SP:UpdateMiniTotemBar()
__sim.advance(0.2)
if SP:TotemBarSquare() then
	check("Square: Totemic Recall before the square", x(tc) < firstX())
	check("Square: Drop All after the square", x(da) > lastX())
	if forever then
		call = SP:TotemBarCall()
		check("Square: Totemic Call under Totemic Recall", call and math.abs(x(call) - x(tc)) < 0.5 and call:GetTop() < tc:GetTop())
	end
	local right = 0
	for _, f in ipairs({ tc, da, call }) do if f and f:IsShown() and f:GetRight() > right then right = f:GetRight() end end
	check("Square: everything inside the bar", SP.autoButton:GetRight() >= right - 0.5)
end
o.layout = keep.layout
SP:UpdateMiniTotemBar()
__sim.advance(0.2)

-- dragged back to the end, and Reset Page Settings
refresh()
row.def.move(item("recall"), #row.list)
__sim.advance(0.2)
check("Totemic Recall dragged back to the end", not o.recallFirst)
check("and after the totems on the bar", x(tc) > lastX())
o.recallFirst, o.callFirst = true, true
SP:TotemBarResetPage()
__sim.advance(0.2)
check("Reset Page Settings: both at the end again", not o.recallFirst and not o.callFirst)

putBack()
finish()
