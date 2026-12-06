-- client: forever
-- (3.0.9.22, Dumb on Discord 12-02: "move the empty totem to the end of queue") Totem Bar > Totems In The Flyouts: with
-- Show Empty Choice in Flyouts on, each element's line has the Empty choice too, first as it always was. Dragged along
-- its line, its place in the flyout follows (the hover flyout, the box and the in-fight re-sort order by the same rank);
-- moving a totem keeps it where it is; Reset Flyout Order puts it first again. A click or its right-click menu hides
-- it from that element's flyout (the owner, 12-04: "let people turn it off"). Show Empty Choice off: not on the lines.
local SP = ShamanPower
local o = SP.opt
local Row = SP.TotemBarRows and SP.TotemBarRows.totems
local fl = SP.totemFlyouts and SP.totemFlyouts[1]
local empty = _G.ShamanPowerFlyout1Btn0
if not (Row and fl and empty and SP.FlyoutEmptyPlace) then skip("no Earth flyout with an Empty choice here") end
local keep = { order = o.flyoutOrder, totems = o.flyoutTotems, show = o.flyoutShowEmpty }

local function list() local out = {} Row.def.list(out) return out end
local function line(e)
	local out = {}
	for i, it in ipairs(list()) do if it.e == e then out[#out + 1] = { at = i, it = it } end end
	return out
end
local function emptyAt(e) for n, x in ipairs(line(e)) do if x.it.empty then return n, x end end end
local function lastOf(list2) return list2[#list2] end
local function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end

o.flyoutOrder, o.flyoutTotems, o.flyoutShowEmpty = nil, nil, nil
SP:RecreateTotemFlyouts()
local n1, x1 = emptyAt(1)
checkEq("on the Earth line: Empty, first", n1, 1)
check("its picture: the faded totem of an empty slot", x1 and Row.def.texCoords(x1.it) ~= nil)
checkEq("in the flyout: first, as always", empty.flyoutRank, 0)
checkEq("its rank for the in-fight re-sort: 0", empty:GetAttribute("myTotemIndex"), 0)
checkEq("the other lines have theirs", select(1, emptyAt(4)), 1)

-- dragged to the end of the Earth line
local earth = line(1)
Row.def.move(x1.it, lastOf(earth).at)
local totems = #earth - 1
checkEq("the end of its line", (emptyAt(1)), #earth)
checkEq("saved: after every Earth totem", SP:FlyoutEmptyPlace(1), totems)
checkEq("the flyout: its rank after the last totem", empty.flyoutRank, totems + 0.5)
checkEq("the in-fight re-sort's rank too", empty:GetAttribute("myTotemIndex"), totems + 0.5)
checkEq("last in the flyout's list", fl.allButtons[#fl.allButtons], empty)
check("Reset Flyout Order has something to reset", not SP:FlyoutOrderIsUsual(1))
checkEq("Fire's Empty still first", (emptyAt(2)), 1)

-- a totem moved: Empty stays where it is
earth = line(1)
Row.def.move(earth[1].it, 2)
checkEq("a totem moved: Empty still at the end", (emptyAt(1)), #earth)
-- the middle
Row.def.move(line(1)[#earth].it, 2)
checkEq("dragged second", (emptyAt(1)), 2)
checkEq("saved: after one totem", SP:FlyoutEmptyPlace(1), 1)
checkEq("its rank between the first and the second", empty.flyoutRank, 1.5)

-- a hover key never rides on Empty, wherever it is
local realKey = GetBindingKey
GetBindingKey = function(a) if a == "SHAMANPOWER_FLYOUT_HOVER" then return "F" end return realKey(a) end
SP:UpdateFlyoutHoverKeys()
GetBindingKey = realKey
check("no hover key on Empty", empty:GetAttribute("sp-hoverkey1") == nil)
local any
for _, b in ipairs(fl.allButtons) do if b.totemIndex > 0 then any = b break end end
check("a totem has it", any and any:GetAttribute("sp-hoverkey1") == "F")

-- right-click: hide it from the Earth flyout; again: back
local _, xe = emptyAt(1)
local menu = Row.def.menu(xe.it)
checkEq("its menu: one line", #menu, 1)
checkEq("Hide From The Flyout", menu[1].text, "Hide From The Flyout")
menu[1].onClick()
check("hidden: saved for Earth only", o.flyoutTotems and o.flyoutTotems.earth_0 == false)
check("the row shows it hidden", not Row.def.shown(xe.it))
check("not in the Earth flyout", empty.isDisabledInFlyout and not tContains(fl.buttons, empty))
check("Fire's Empty still in its flyout", not _G.ShamanPowerFlyout2Btn0.isDisabledInFlyout)
checkEq("hidden: its menu shows it again", Row.def.menu(xe.it)[1].text, "Show In The Flyout")
Row.def.toggle(xe.it)   -- (a click: the same, as for a totem)
check("a click: back in the flyout", Row.def.shown(xe.it) and not empty.isDisabledInFlyout and tContains(fl.buttons, empty))
check("a totem's menu is its own still", #Row.def.menu(earth[2].it) > 1)

-- Reset Flyout Order: Empty first again
SP:SetFlyoutOrder(1, nil)
SP:RecreateTotemFlyouts()
checkEq("Reset Flyout Order: first again", (emptyAt(1)), 1)
checkEq("and in the flyout", empty.flyoutRank, 0)

-- Show Empty Choice in Flyouts off: not on the lines
o.flyoutShowEmpty = false
check("Show Empty Choice off: no Empty on any line", (emptyAt(1)) == nil and (emptyAt(3)) == nil)

o.flyoutOrder, o.flyoutTotems, o.flyoutShowEmpty = keep.order, keep.totems, keep.show
SP:RecreateTotemFlyouts()
finish()
