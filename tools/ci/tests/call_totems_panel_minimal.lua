-- client: forever
-- (3.0.9.26, A149, the owner 12-30: "yeah, flat. it should follow the theme") The Call totems panel under ShamanPower
-- Minimal: its totems are the totem flyouts' flat boxes (the flyout boxes spot, tb.flyout-boxes), drawn exactly as the
-- bar's own flyout button of the same totem: the letters and their color, the box's color, Show Icons As (letters, the
-- faint icon, the one-color icon, the small icon) and the Colors (the palette). A theme change repaints them with the
-- panel closed or open, no reload; Standard puts the plain icons back.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.RefreshCallFlyout and SP.CallFlyoutSnippets and SP.CallFlyoutSnippets.TOGGLE) then skip("no Call totems panel here") end
if not (SP.SetThemeGlobal and SP.SetThemeField) then skip("no themes here") end

-- ---- Blizzard's totem bar and the Calls (as call_totems_panel.lua)
local BAR = 7
local first = (BAR - 1) * 12 + 1
local slots = {}
local was = {
	GetActionInfo = GetActionInfo, SetMultiCastSpell = rawget(_G, "SetMultiCastSpell"),
	GetMultiCastTotemSpells = rawget(_G, "GetMultiCastTotemSpells"), barIndex = C_ActionBar.GetMultiCastBarIndex,
	known = {}, opt = {}, snippets = SPCompat.snippetOverride,
	theme = SP.ThemeGlobal and SP:ThemeGlobal() or "standard",   -- (put back at the end)
}
SPCompat.snippetOverride = "on"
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
for _, k in ipairs({ "dropAllUsesTotemSets", "showTotemFlyouts" }) do was.opt[k] = SP.opt[k] end
SP.opt.dropAllUsesTotemSets, SP.opt.showTotemFlyouts = nil, true
W.fireEvent("SPELLS_CHANGED"); __sim.advance(0.2)
local function settle() __sim.advance(0.8) end
SP:SetCallFlyout(true); settle()
local p = SP.callTotemsPanel
if not p then skip("the panel was not made") end

-- one totem per element: the panel's button and the bar flyout's button of the same totem
local pairsOf = {}
for e = 1, 4 do
	local fly = SP.totemFlyouts and SP.totemFlyouts[e]
	for _, fb in ipairs(fly and fly.allButtons or {}) do
		-- (not the element's assigned totem: the flyout marks that one, the panel lights it its own way)
		local pb = fb.totemIndex and fb.totemIndex > 0 and fb.totemIndex ~= SP:AssignedIndex(e)
			and _G["SPCTB" .. e .. "_" .. fb.totemIndex]
		if pb and not pairsOf[e] then pairsOf[e] = { fb = fb, pb = pb } end
	end
end
check("each element has a panel totem with a bar flyout twin", pairsOf[1] and pairsOf[2] and pairsOf[3] and pairsOf[4])

-- what the theme drew on a button: its letters (text and color) and its box layers (sublevel and color), sorted
local function sig(b)
	local parts = {}
	for _, r in ipairs({ b:GetRegions() }) do
		if r:IsShown() then
			local kind = r:GetObjectType()
			if kind == "FontString" then
				local t = r:GetText()
				if t and t:match("^%u%u%u?$") then
					local cr, cg, cb = r:GetTextColor()
					parts[#parts + 1] = string.format("L%s:%.2f,%.2f,%.2f", t, cr, cg, cb)
				end
			elseif kind == "Texture" then
				local layer, sub = r:GetDrawLayer()
				if layer == "ARTWORK" and sub and sub >= 2 and sub <= 6 then
					local vr, vg, vb = r:GetVertexColor()
					parts[#parts + 1] = string.format("T%d:%.2f,%.2f,%.2f", sub, vr, vg, vb)
				end
			end
		end
	end
	table.sort(parts)
	return table.concat(parts, " ")
end
local function allSame(label)
	for e = 1, 4 do
		local pr = pairsOf[e]
		if pr then
			local a, b = sig(pr.pb), sig(pr.fb)
			check(label .. " (element " .. e .. ")", a == b and a ~= "", "panel [" .. a .. "] flyout [" .. b .. "]")
		end
	end
end

-- ---- Standard: the plain icons
SP:SetThemeGlobal("standard"); settle()
checkEq("Standard: no box on the panel's totem", sig(pairsOf[2].pb), "")

-- ---- Minimal, the panel closed: the flyouts' boxes
SP:SetThemeGlobal("minimal"); settle()
check("Minimal: letters on the panel's totem", sig(pairsOf[2].pb):find("L%u") ~= nil, sig(pairsOf[2].pb))
allSame("Minimal, closed: as the bar's flyout")

-- no text on the panel itself but the title under Minimal too (the owner, 12-30: "no no extra text"), with no element,
-- one and two excluded from Drop All (the boxes' letters are on the totem buttons, the theme's look)
local function onlyTitle()
	local found = {}
	local function scan(f)
		for _, r in ipairs({ f:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" and r ~= p.spTitle then found[#found + 1] = tostring(r:GetText()) end
		end
	end
	scan(p)
	for _, box in ipairs(p.spBoxes or {}) do scan(box) end
	return #found == 0, table.concat(found, " | ")
end
check("Minimal: no text but the title (none excluded)", onlyTitle())
SP:SetDropAllExclude(4, true); settle()
check("Minimal: no text but the title (one excluded)", onlyTitle())
SP:SetDropAllExclude(3, true); settle()
check("Minimal: no text but the title (two excluded)", onlyTitle())
SP:SetDropAllExclude(3, false); SP:SetDropAllExclude(4, false); settle()

-- ---- Show Icons As: each look, as the flyouts
local seen = {}
for _, mode in ipairs({ "letters", "tint", "mini", "both" }) do
	SP:SetThemeField("showAs", mode); settle()
	allSame("Show Icons As " .. mode)
	seen[mode] = sig(pairsOf[2].pb)
end
check("Show Icons As changes the panel's look", seen.letters ~= seen.mini and seen.letters ~= seen.both)
SP:SetThemeField("showAs", nil); settle()

-- ---- Colors: a palette, as the flyouts
local before = sig(pairsOf[2].pb)
SP:SetThemeField("palette", "classic"); settle()
allSame("Colors Classic")
SP:SetThemeField("palette", "blizzard"); settle()
allSame("Colors Blizzard")
check("Colors change the panel's box", sig(pairsOf[2].pb) ~= before)
SP:SetThemeField("palette", nil); settle()

-- ---- open: the same; Standard again puts the icons back without a reload, open or closed
p:SetAttribute("spPage", 2)
p:Show(); settle()
allSame("Minimal, open: as the bar's flyout")
SP:SetThemeGlobal("standard"); settle()
checkEq("Standard, open: the box goes", sig(pairsOf[2].pb), "")
check("Standard, open: the icon shows", pairsOf[2].pb.icon:IsShown() and (pairsOf[2].pb.icon:GetAlpha() or 0) > 0)
p:Hide()
SP:SetThemeGlobal("minimal"); settle()
allSame("Minimal again, closed")
SP:SetThemeGlobal("standard"); settle()
checkEq("Standard again, closed: no box", sig(pairsOf[2].pb), "")

-- ---- put back
SP:SetThemeGlobal(was.theme); settle()
for k, v in pairs(was.opt) do SP.opt[k] = v end
SP:SetCallFlyout(false)
for id, v in pairs(was.known) do A.known[id] = v end
GetActionInfo, SetMultiCastSpell, GetMultiCastTotemSpells = was.GetActionInfo, was.SetMultiCastSpell, was.GetMultiCastTotemSpells
C_ActionBar.GetMultiCastBarIndex = was.barIndex
SPCompat.snippetOverride = was.snippets
W.fireEvent("SPELLS_CHANGED"); SP:UpdateDropAllButton(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
