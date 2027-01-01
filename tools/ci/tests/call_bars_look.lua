-- client: forever
-- (3.0.9.26, Draqone on Discord 12-20: "when I enable a double totem bar, for example Ancestors + Elements, style
-- settings like transparency, dark icons and so on only apply to Elements") Show Extra Totem Bars: the totem bar's
-- look reaches each Call bar. Opacity rides on the totem bar's frame (their parent); Full Opacity When Totem Placed and
-- Fade Elements With No Totem Down go by each button's own totem (the totem bar leaves another bar's totem to that
-- bar); Dark Icons on their totems and Drop All, by the Icon Shape, off again with the switch.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.SetCallBarTicked and SP.CallBarsPages and SP.SetIconDark) then skip("no Call Bars here") end

-- ---- Blizzard's totem bar, three pages of four slots (as call_bars.lua makes it)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	known = {}, opt = {}, page = SP.db.char.callPage, totems = {},
	wrap = rawget(_G, "SecureHandlerWrapScript"), unwrap = rawget(_G, "SecureHandlerUnwrapScript"), snippets = SPCompat.snippetOverride,
}
SPCompat.snippetOverride = "on"
SecureHandlerWrapScript = function() end
SecureHandlerUnwrapScript = function() end
local function slotOf(page, element) return (page - 1) * 4 + SP.ElementToSlot[element] + first - 1 end
C_ActionBar.GetMultiCastBarIndex = function() return BAR end
GetActionInfo = function(a)
	if type(a) == "number" and a >= first and a < first + 12 then
		if slots[a] then return "spell", slots[a] end
		return nil
	end
	return was.GetActionInfo(a)
end
SetMultiCastSpell = function(a, id) if id and id ~= 0 then slots[a] = id else slots[a] = nil end end
GetMultiCastTotemSpells = function(wowSlot)
	local list = {}
	for e = 1, 4 do
		if SP.ElementToSlot[e] == wowSlot then for _, id in pairs(SP.Totems[e]) do list[#list + 1] = id end end
	end
	return unpack(list)
end
for _, id in ipairs({ 66842, 66843, 66844, 36936 }) do was.known[id] = A.known[id]; A.known[id] = true end
for _, k in ipairs({ "callBarShown", "dropAllUsesTotemSets", "totemSetsSyncAssignments", "totemBarOpacity",
	"totemBarFullOpacityWhenActive", "totemBarFadeNoTotem", "totemBarFadeNoTotemOpacity", "iconDark", "iconShape" }) do was.opt[k] = SP.opt[k] end
for s = 1, 4 do was.totems[s] = A.totems[s] end
SP.opt.dropAllUsesTotemSets, SP.opt.totemSetsSyncAssignments = nil, nil
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)
local i1, i2 = {}, {}
for e = 1, 4 do
	local keys = {}
	for idx in pairs(SP.Totems[e]) do keys[#keys + 1] = idx end
	table.sort(keys)
	i1[e], i2[e] = keys[1], keys[2]
end
local function spell(e, idx) return SP:GetTotemSpell(e, idx) end
local savedAssign = {}
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
for e = 1, 4 do savedAssign[e] = ShamanPower_Assignments[SP.player][e]; ShamanPower_Assignments[SP.player][e] = i1[e] end
SP.db.char.callPage = nil
SP:UpdateDropAllButton(); __sim.advance(0.2)
for e = 1, 4 do slots[slotOf(2, e)] = spell(e, i2[e]) end
SP:SetCallBarTicked(2, true); __sim.advance(0.3)
local B = _G.ShamanPowerCallBar2
if not (B and B:IsShown()) then skip("Ancestors' bar not on screen here") end
local main = SP.totemButtons
local cb = { _G.ShamanPowerCallBar2Totem1, _G.ShamanPowerCallBar2Totem2, _G.ShamanPowerCallBar2Totem3 }
local function ea(f) return f:GetEffectiveAlpha() end
local function near(a, b) return math.abs(a - b) < 0.01 end
local function down(e, id) A.totems[SP.ElementToSlot[e]] = { GetSpellInfo(id), GetTime() - 5, 120, nil, id } end

-- ---- Opacity: the totem bar's frame carries it (to start, as before)
SP.opt.totemBarOpacity = 0.3; SP:UpdateTotemBarOpacity(); __sim.advance(0.1)
check("Opacity: the Call bar's buttons at it", near(ea(cb[1]), 0.3) and near(ea(_G.ShamanPowerCallBar2DropAll), 0.3), tostring(ea(cb[1])))

-- Elements' Earth and Ancestors' Fire down
down(1, spell(1, i1[1])); down(2, spell(2, i2[2]))
SP:InvalidateTotemInfo(); W.fireEvent("PLAYER_TOTEM_UPDATE", SP.ElementToSlot[1]); W.fireEvent("PLAYER_TOTEM_UPDATE", SP.ElementToSlot[2]); __sim.advance(0.3)

-- ---- Full Opacity When Totem Placed: each bar's own totem
SP.opt.totemBarFullOpacityWhenActive = true; SP:UpdateTotemBarOpacity(); __sim.advance(0.1)
check("Full Opacity: Ancestors' Fire down, full on its bar", near(ea(cb[2]), 1), tostring(ea(cb[2])))
check("and the totem bar's Fire stays at the bar's opacity", near(ea(main[2]), 0.3), tostring(ea(main[2])))
check("Elements' Earth down: full on the totem bar", near(ea(main[1]), 1), tostring(ea(main[1])))
check("and Ancestors' Earth stays at the bar's opacity", near(ea(cb[1]), 0.3), tostring(ea(cb[1])))
-- Ancestors' bar turned off and on again: the totem bar follows at once, not on its next opacity pass
SP:SetCallBarTicked(2, false)
check("Ancestors' bar off: the totem bar's Fire full at once", near(ea(main[2]), 1), tostring(ea(main[2])))
SP:SetCallBarTicked(2, true)
check("and on again: its Fire full on its bar, the totem bar's at the bar's opacity at once",
	near(ea(cb[2]), 1) and near(ea(main[2]), 0.3), tostring(ea(cb[2])) .. " / " .. tostring(ea(main[2])))
__sim.advance(0.3)
SP.opt.totemBarFullOpacityWhenActive = nil

-- ---- Fade Elements With No Totem Down: each bar's own totem
SP.opt.totemBarOpacity = 1
SP.opt.totemBarFadeNoTotem, SP.opt.totemBarFadeNoTotemOpacity = true, 0.4
SP:UpdateTotemBarOpacity(); __sim.advance(0.1)
check("Fade: Ancestors' Earth not down fades", near(ea(cb[1]), 0.4), tostring(ea(cb[1])))
check("Ancestors' Fire down stays", near(ea(cb[2]), 1), tostring(ea(cb[2])))
check("Ancestors' Water fades", near(ea(cb[3]), 0.4), tostring(ea(cb[3])))
check("the totem bar's Fire (Ancestors' is down) fades", near(ea(main[2]), 0.4), tostring(ea(main[2])))
check("the totem bar's Earth down stays", near(ea(main[1]), 1), tostring(ea(main[1])))
SP.opt.totemBarOpacity = 0.5; SP:UpdateTotemBarOpacity(); __sim.advance(0.1)
check("Fade under a 50% bar: the lower of the two, as the totem bar's", near(ea(cb[1]), 0.4) and near(ea(main[3]), 0.4), tostring(ea(cb[1])))
SP.opt.totemBarFadeNoTotem = nil; SP.opt.totemBarOpacity = 1; SP:UpdateTotemBarOpacity(); __sim.advance(0.1)
check("rules off: back to the bar's", near(ea(cb[1]), 1) and near(ea(cb[2]), 1))

-- ---- Dark Icons: on the Call bar too, by the shape; off again
local function file(b) local d = rawget(b, "spDark") return d and d:IsShown() and d.spFile or nil end
check("Dark Icons off: nothing made on the Call bar", rawget(cb[1], "spDark") == nil)
SP:SetIconDark(true, "totem"); __sim.advance(0.1)
check("Dark Icons on: the Call bar's totems", (file(cb[1]) or ""):find("Dark_Square_6", 1, true) ~= nil, tostring(file(cb[1])))
check("and its Drop All", file(_G.ShamanPowerCallBar2DropAll) ~= nil)
SP:SetIconShape("circle", "totem"); __sim.advance(0.2)
check("Circle: the circle picture, as the totem bar's", (file(cb[1]) or ""):find("Dark_Circle_6", 1, true) ~= nil
	and file(cb[1]) == file(main[1]), tostring(file(cb[1])))
SP:SetIconDark(false, "totem"); __sim.advance(0.1)
check("off: hidden", file(cb[1]) == nil and file(_G.ShamanPowerCallBar2DropAll) == nil)

-- ---- put back
for s = 1, 4 do A.totems[s] = was.totems[s] end
SP:InvalidateTotemInfo()
SP:SetCallBarTicked(2, false); __sim.advance(0.3)
for e = 1, 4 do ShamanPower_Assignments[SP.player][e] = savedAssign[e] end
for k in pairs(was.opt) do SP.opt[k] = was.opt[k] end
SP:SetIconShape(was.opt.iconShape or "default", "totem")
SP.db.char.callPage = was.page
for i, v in pairs(was.known) do A.known[i] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SecureHandlerWrapScript, SecureHandlerUnwrapScript = was.wrap, was.unwrap
SPCompat.snippetOverride = was.snippets
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); SP:UpdateTotemBarOpacity(); __sim.advance(0.3)
finish()
