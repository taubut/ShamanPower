-- client: both
-- (3.0.9.20, mockup A121; isak, suggestions 11-24: "a squared layout of my totems ... in comparison to how my
-- character is placed") Totem Bar Layout "Square (2 x 2)": the totems two by two in Totem Order (1st top left, 2nd
-- top right, 3rd bottom left, 4th bottom right), Drop All and Totemic Call in a column beside them, the top row's
-- flyouts up and the bottom row's down, a hidden totem closes the square up, the rows apart by the duration bar's room;
-- the icon styles only (Compact keeps its lines); the Cooldown Bar never takes it.
local SP = ShamanPower
if not (SP.TotemBarSquare and SP.autoButton and SP.totemButtons) then skip("no totem bar here") end
local o = SP.opt
local keep = { layout = o.layout, order = o.totemBarOrder, cd = o.cdbarLayout, lead = o.dropAllFirst, onBar = SP:CdItemOwnOpt(2, "onTotemBar"),
	recall = o.cdbarShowRecall, showAir = o.totemBarShowAir, barH = o.durationBarHeight, barPos = o.durationBarPosition, dir = o.totemFlyoutDirection }
local function relayout() SP:UpdateLayout(); SP:UpdateMiniTotemBar(); __sim.advance(0.2) end
local function at(e)
	local _, rel, _, x, y = SP.totemButtons[e]:GetPoint(1)
	return rel == SP.autoButton and x or nil, y
end
-- the option row by its key (and, for "layout", the totem bar's: the one with the vertical-left choice)
local function findOption(key, want)
	local function walk(t, d)
		if type(t) ~= "table" or d > 8 then return nil end
		if t.args then
			local hit = t.args[key]
			if hit and (not want or want(hit)) then return hit end
			for _, v in pairs(t.args) do local r = walk(v, d + 1) if r then return r end end
		end
		return nil
	end
	return walk(SP.options, 0)
end
local layoutOpt = findOption("layout", function(h) return type(h.values) == "table" and h.values.VerticalLeft ~= nil end)   -- (Totem Bar > Appearance)
local dirOpt = findOption("totem_flyout_direction")
check("Totem Bar Layout offers Square (2 x 2), last", layoutOpt and layoutOpt.values and layoutOpt.values.Square == "Square (2 x 2)"
	and layoutOpt.sorting and layoutOpt.sorting[4] == "Square")
-- (the owner: "all other totem bar layout options are here in totem bar > style") Layout sits on Totem Bar > Style
local styleArgs = SP.options.args.settings.args.settings_totemMode.args
check("Layout sits on Totem Bar > Style", styleArgs.layout ~= nil and styleArgs.layout == layoutOpt)
check("right under the style picker", styleArgs.layout and styleArgs.style_pick and styleArgs.style_note
	and styleArgs.layout.order > styleArgs.style_pick.order and styleArgs.layout.order < styleArgs.style_note.order)
check("not on Appearance > Totem Bar anymore", SP.options.args.fluffy.args.totembar_appearance.args.layout == nil)
local alias = SP.SettingsPathAliases and SP.SettingsPathAliases["fluffy/totembar_appearance/layout"]
check("an old link to it lands on Totem Bar > Style", type(alias) == "table" and alias[1] == "settings" and alias[2] == "settings_totemMode")

-- isak's square: fire, earth / air, water
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", true) end
o.cdbarShowRecall, o.totemBarOrder, o.layout, o.cdbarLayout, o.dropAllFirst = true, { 2, 1, 4, 3 }, "Square", nil, nil
o.durationBarPosition, o.durationBarHeight, o.totemFlyoutDirection = "bottom", 3, "above"
relayout()
check("Square is on (an icon style)", SP:TotemBarSquare())
local sp = SP:TotemBarSpacing()
local rowGap = 1 + 3   -- (the duration bar under each icon, 3 tall, 1 off it)
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end
local x, y = at(2); check("1st in Totem Order (fire): top left", near(x, 4) and near(y, -4), tostring(x) .. "," .. tostring(y))
x, y = at(1); check("2nd (earth): top right", near(x, 4 + 26 + sp) and near(y, -4), tostring(x) .. "," .. tostring(y))
x, y = at(4); check("3rd (air): bottom left, under fire with room for its duration bar", near(x, 4) and near(y, -(4 + 26 + sp + rowGap)), tostring(x) .. "," .. tostring(y))
x, y = at(3); check("4th (water): bottom right", near(x, 4 + 26 + sp) and near(y, -(4 + 26 + sp + rowGap)), tostring(x) .. "," .. tostring(y))
checkEq("rows: fire on the top row", SP.totemButtons[2].spSquareRow, 1)
checkEq("rows: water on the bottom row", SP.totemButtons[3].spSquareRow, 2)
local squareW, squareH = 2 * 26 + sp, 2 * 26 + sp + rowGap
local da, tc = _G.ShamanPowerAutoDropAll, _G.ShamanPowerAutoTotemicCall
local _, _, _, dx, dy = da:GetPoint(1)
local _, _, _, tx, ty = tc:GetPoint(1)
check("Drop All beside the square, on the top row", da:IsShown() and near(dx, 4 + squareW + 12) and near(dy, -4), tostring(dx) .. "," .. tostring(dy))
check("Totemic Call under it, on the bottom row", tc:IsShown() and near(tx, 4 + squareW + 12) and near(ty, -(4 + 26 + sp + rowGap)), tostring(tx) .. "," .. tostring(ty))
local es = _G.ShamanPowerEarthShieldBtn
local esW = (es and es:IsShown() and not (SP.IsEarthShieldPoppedOut and SP:IsEarthShieldPoppedOut())) and (sp + 26) or 0   -- (Anniversary: Earth Shield's column)
check("the bar fits the square and its column (and Earth Shield's)", near(SP.autoButton:GetWidth(), 4 * 2 + squareW + 12 + 26 + esW) and near(SP.autoButton:GetHeight(), squareH + 8),
	tostring(SP.autoButton:GetWidth()) .. "x" .. tostring(SP.autoButton:GetHeight()))

-- flyouts: away from the square, whatever Totem Flyout Direction says (it's hidden here)
check("the top row's flyouts open up", SP:FlyoutGoesBelow(SP.totemButtons[2]) == false and SP:FlyoutGoesBelow(SP.totemButtons[1]) == false)
check("the bottom row's open down (even with Totem Flyout Direction on Above)", SP:FlyoutGoesBelow(SP.totemButtons[4]) == true and SP:FlyoutGoesBelow(SP.totemButtons[3]) == true)
if dirOpt and dirOpt.hidden then check("Totem Flyout Direction is hidden with Square", dirOpt.hidden() == true) end
if SP.totemFlyouts and SP.totemFlyouts[3] then checkEq("the bottom row's flyout: bottom", SP:FlyoutDirection(SP.totemFlyouts[3]), "bottom") end
local p = SP:GetActiveOverlayAnchor(SP.totemButtons[3])
checkEq("the bottom row's dropped-totem indicator pops out below", p, "TOP")

-- the Cooldown Bar never takes it (it followed the totem bar's layout)
checkEq("a Cooldown Bar that followed the totem bar: Horizontal", o.cdbarLayout, "Horizontal")

-- the rows apart by the duration bar's room
o.durationBarHeight = 8
relayout()
x, y = at(4); check("a taller duration bar: the rows further apart", near(y, -(4 + 26 + sp + 9)), tostring(y))
o.durationBarPosition = "none"
relayout()
x, y = at(4); check("no duration bar: the rows just Button Spacing apart", near(y, -(4 + 26 + sp)), tostring(y))
o.durationBarPosition, o.durationBarHeight = "bottom", 3

-- a hidden totem closes the square up
o.totemBarShowAir = false
relayout()
x, y = at(3); check("air hidden: water moves up to the bottom left", near(x, 4) and near(y, -(4 + 26 + sp + rowGap)), tostring(x) .. "," .. tostring(y))
checkEq("air hidden: water on the bottom row", SP.totemButtons[3].spSquareRow, 2)
o.totemBarShowAir = keep.showAir

-- Drop All dragged to the start: Drop All, a line, the square, a line, Totemic Call
o.dropAllFirst = true
relayout()
x, y = at(2); check("Drop All first: the square after Drop All's column", near(x, 4 + 26 + 12) and near(y, -4), tostring(x))
_, _, _, dx, dy = da:GetPoint(1)
_, _, _, tx, ty = tc:GetPoint(1)
check("Drop All at the start", near(dx, 4) and near(dy, -4))
check("Totemic Call after the square, on the top row", near(tx, 4 + 26 + 12 + squareW + 12) and near(ty, -4), tostring(tx) .. "," .. tostring(ty))
o.dropAllFirst = nil

-- Compact (lines) keeps its own lines: no Square there
if SP.SetTotemBarStyle and SP.CompactActive then
	SP:SetTotemBarStyle("compact")
	relayout()
	check("Compact: no Square (its lines)", not SP:TotemBarSquare())
	check("Compact: no Square rows on the buttons", SP.totemButtons[3].spSquareRow == nil)
	SP:SetTotemBarStyle("normal")
end

-- back to Horizontal: a row again
o.layout = "Horizontal"
relayout()
x, y = at(4); check("Horizontal again: one row", near(y, -4), tostring(y))
checkEq("Horizontal again: no Square rows", SP.totemButtons[4].spSquareRow, nil)

o.layout, o.totemBarOrder, o.cdbarLayout, o.dropAllFirst, o.cdbarShowRecall = keep.layout, keep.order, keep.cd, keep.lead, keep.recall
o.durationBarHeight, o.durationBarPosition, o.totemFlyoutDirection, o.totemBarShowAir = keep.barH, keep.barPos, keep.dir, keep.showAir
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", keep.onBar) end
relayout()
finish()
