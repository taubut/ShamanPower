-- client: both
-- (3.0.9.26, Raylan on Discord 12-10: "Right now you have double the borders between the different totems") Icon
-- Border Sides (Top, Bottom, Left, Right) on Appearance > Colors & Borders, under Colored Icon Borders, and the same
-- rows on Appearance > Themes: each side of the edge around the icons (the colored border, the Dark Icons edge, the
-- icon's own dark frame on Square) can be left out, on the totem bar, its flyouts, the cooldown bar and its flyouts.
-- All four on to start (today's look). A look: the theme cards save, reset and share it, and the Custom card lists it.
local SP = ShamanPower
local o = SP.opt
if not (SP.ThemeBorderSideOn and SP.ThemeBorderEdges and SP.SetThemeField) then skip("no Icon Border Sides here") end
local F = SP.options.args.fluffy.args
local B = F.borders_appearance and F.borders_appearance.args
check("the Colors & Borders rows are there", B ~= nil and B.cb_side_top ~= nil and B.cb_side_right ~= nil)
if not B then finish() return end
local rows = { B.cb_side_top, B.cb_side_bottom, B.cb_side_left, B.cb_side_right }
local NAMES = { "Top", "Bottom", "Left", "Right" }
for i = 1, 4 do checkEq("row " .. i .. " is named", rows[i] and rows[i].name, NAMES[i]) end
checkEq("their band", B.cb_sides_header and B.cb_sides_header.name, "Icon Border Sides")
check("the band right under Colored Icon Borders", B.cb_sides_header.order > B.cb_size_cd.order
	and B.cb_sides_header.order < B.sg_header.order and B.cb_header.order < B.cb_size_cd.order)

local keepStyle = SP:GetTotemBarStyle()
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
SP:SetThemeGlobal("standard")

-- to start: all four on, nothing saved
for i = 1, 4 do check("side " .. i .. " on to start", SP:ThemeBorderSideOn(i)) end
for _, f in ipairs(SP.BORDER_SIDE_FIELDS) do checkEq("nothing saved: " .. f, SP:ThemeField(f), nil) end
-- a Square totem bar shows the icon picture's own frame: the rows are there with the borders off (Raylan's case)
check("Square, borders off: the rows shown", rows[1].hidden() == false and B.cb_sides_header.hidden() == false)

local tbs = {}
for e = 1, 4 do if SP.totemButtons[e] then tbs[#tbs + 1] = SP.totemButtons[e] end end
check("the totem bar's buttons", #tbs == 4)
local function shown(btn, i) local e = btn.spThemeBorder return e and e[i] and e[i]:IsShown() or false end
local function sides(btn) return string.format("%s%s%s%s", shown(btn, 1) and "T" or "-", shown(btn, 2) and "B" or "-", shown(btn, 3) and "L" or "-", shown(btn, 4) and "R" or "-") end
local function allAre(list, want)
	for _, b in ipairs(list) do if sides(b) ~= want then return false, sides(b) end end
	return #list > 0, ""
end

SP:SetThemeField("borders", true); __sim.advance(0.2)
check("borders on: the rows shown", rows[1].hidden() == false and B.cb_sides_header.hidden() == false)
local ok, got = allAre(tbs, "TBLR")
check("borders on: all four sides, as today", ok, got)

-- each side, from the row
for i = 1, 4 do
	rows[i].set(nil, false); __sim.advance(0.1)
	local want = { "T", "B", "L", "R" }
	want[i] = "-"
	ok, got = allAre(tbs, table.concat(want))
	check(NAMES[i] .. " off: only that side gone on every totem button", ok, got)
	checkEq(NAMES[i] .. " off: saved", SP:ThemeField(SP.BORDER_SIDE_FIELDS[i]), true)
	checkEq(NAMES[i] .. " off: the row reads off", rows[i].get(), false)
	rows[i].set(nil, true); __sim.advance(0.1)
	checkEq(NAMES[i] .. " on again: nothing saved", SP:ThemeField(SP.BORDER_SIDE_FIELDS[i]), nil)
end
ok, got = allAre(tbs, "TBLR")
check("all on again: as today", ok, got)

-- Top off: the left and right edges run on into the top corner
local btn = tbs[1]
local e = btn.spThemeBorder
local function near(a, b) return a and b and math.abs(a - b) < 0.05 end
check("all on: the left edge starts under the top edge", near(e[3]:GetTop(), btn.icon:GetTop() - 2), tostring(e[3]:GetTop()) .. " / " .. tostring(btn.icon:GetTop()))
rows[1].set(nil, false); __sim.advance(0.1)
check("Top off: the left edge runs to the top", near(e[3]:GetTop(), btn.icon:GetTop()), tostring(e[3]:GetTop()) .. " / " .. tostring(btn.icon:GetTop()))
check("Top off: the right edge too", near(e[4]:GetTop(), btn.icon:GetTop()))
check("Top off: the bottom corner as before", near(e[3]:GetBottom(), btn.icon:GetBottom() + 2))

-- the flyouts follow (Also on the Flyouts)
SP:SetThemeField("bordersFlyouts", true); __sim.advance(0.2)
local flys = {}
for el = 1, 4 do
	local fl = SP.totemFlyouts and SP.totemFlyouts[el]
	for _, fb in ipairs(fl and fl.allButtons or {}) do if fb.totemIndex ~= 0 and fb.spThemeBorder then flys[#flys + 1] = fb end end
end
if #flys > 0 then
	ok, got = allAre(flys, "-BLR")
	check("the totem flyouts: Top off too", ok, got)
else
	skip("no totem flyout buttons here")
end

-- the cooldown bar follows (Also on the Cooldown Bar)
SP:SetThemeField("bordersCooldown", true); __sim.advance(0.2)
local cds = {}
for _, b in ipairs(SP.cooldownButtons or {}) do if b.spThemeBorder then cds[#cds + 1] = b end end
if #cds > 0 then
	ok, got = allAre(cds, "-BLR")
	check("the cooldown bar: Top off too", ok, got)
end

-- a look: the Custom card lists it by name
check("a side off: Custom", SP:ThemeIsCustom())
local listed = false
for _, name in ipairs(SP:ThemeChanges() or {}) do if name == "Icon Border Sides" then listed = true end end
check("the Custom card lists Icon Border Sides", listed)

-- saved as a theme, Standard, the theme brings it back; the share code carries it
local id = SP:ThemeSaveAs("CI Border Sides")
check("saved as a theme", id ~= nil)
local code = id and SP:ThemeShareCode(id)
SP:SetThemeGlobal("standard"); __sim.advance(0.1)
check("Standard: every side on again", SP:ThemeBorderSideOn(1) and SP:ThemeBorderSideOn(2) and SP:ThemeBorderSideOn(3) and SP:ThemeBorderSideOn(4))
if id then
	SP:ThemePickMine(id); __sim.advance(0.1)
	check("the saved theme brings Top off back", not SP:ThemeBorderSideOn(1) and SP:ThemeBorderSideOn(3))
	SP:SetThemeGlobal("standard")
	SP:ThemeDelete(id)
end
if code then
	local th = SP:ThemeImport(code)
	check("the share code imports", th ~= nil)
	local flat = th and th.flat or {}
	check("and carries Top off", flat["t.borderOffTop"] == true and flat["t.borderOffLeft"] == nil)
	if th and th.id then SP:ThemeDelete(th.id) end
end

-- Rounded / Circle icons: the ring stays whole, and with no square border anywhere the rows go
SP:SetThemeGlobal("standard"); __sim.advance(0.1)
SP:SetThemeField("borders", true)
SP:SetThemeField(SP.BORDER_SIDE_FIELDS[3], true); __sim.advance(0.1)
SP:SetIconShape("circle", "totem"); __sim.advance(0.2)
e = btn.spThemeBorder
check("Circle: the ring shown", e.ring ~= nil and e.ring:IsShown())
ok, got = allAre(tbs, "----")
check("Circle: no square edges", ok, got)
check("Circle (cooldown borders off): the rows hidden", rows[1].hidden() == true)
local keepSquare = o.iconBordersSquare
o.iconBordersSquare = true
check("Keep Borders Square: the rows back", rows[1].hidden() == false)
o.iconBordersSquare = keepSquare
SP:SetIconShape("default", "totem"); __sim.advance(0.2)
ok, got = allAre(tbs, "TB-R")
check("Square again: Left still off", ok, got)

-- ---- Raylan's setup: Dark Icons on a Square bar, the colored borders off (the review measured Raylan's black band
-- as the Dark Icons edge). Each side turned off is cut from the dark edge and from the picture's own frame.
SP:SetThemeGlobal("standard"); __sim.advance(0.1)
local function near4(t, a, b, c, d)
	local l, tp, _, _, _, _, r, bt = t:GetTexCoord()
	return math.abs(l - a) < 0.001 and math.abs(r - b) < 0.001 and math.abs(tp - c) < 0.001 and math.abs(bt - d) < 0.001,
		string.format("%.3f %.3f %.3f %.3f", l, r, tp, bt)
end
local icon = btn.icon
ok, got = near4(icon, 0, 1, 0, 1)
check("Square, every side on: the whole picture, as today", ok, got)
SP:SetIconDark(true, "totem"); __sim.advance(0.1)
local dark = rawget(btn, "spDark")
check("Dark Icons on: the dark edge made", dark ~= nil and dark:IsShown())
ok, got = near4(dark, 0, 1, 0, 1)
check("Dark Icons, every side on: the whole dark picture", ok, got)
check("Dark Icons, borders off: the rows shown", rows[1].hidden() == false)
rows[2].set(nil, false); __sim.advance(0.1)   -- Bottom off
local cut = 6 / 64
ok, got = near4(dark, 0, 1, 0, 1 - cut)
check("Bottom off: the dark edge's bottom band cut", ok, got)
ok, got = near4(icon, 0, 1, 0, 0.92)
check("Bottom off: the picture's own frame trimmed at the bottom only", ok, got)
rows[3].set(nil, false); rows[4].set(nil, false); __sim.advance(0.1)   -- Left and Right off too
ok, got = near4(dark, cut, 1 - cut, 0, 1 - cut)
check("Left and Right off: the dark edge cut on both sides", ok, got)
ok, got = near4(icon, 0.08, 0.92, 0, 0.92)
check("Left and Right off: the picture trimmed on both sides", ok, got)
-- every totem button and its flyouts follow
local allCut = true
for _, b in ipairs(tbs) do
	local d = rawget(b, "spDark")
	if not (d and near4(d, cut, 1 - cut, 0, 1 - cut)) then allCut = false end
end
check("every totem button's dark edge follows", allCut)
local fl1 = SP.totemFlyouts and SP.totemFlyouts[1]
local fb = fl1 and fl1.allButtons and fl1.allButtons[1]
if fb and rawget(fb, "spDark") then
	ok, got = near4(rawget(fb, "spDark"), cut, 1 - cut, 0, 1 - cut)
	check("a totem flyout button's dark edge follows", ok, got)
end
-- Rounded: the dark ring stays whole
SP:SetIconShape("rounded", "totem"); __sim.advance(0.1)
ok, got = near4(dark, 0, 1, 0, 1)
check("Rounded: the dark ring whole", ok, got)
SP:SetIconShape("default", "totem"); __sim.advance(0.1)
ok, got = near4(dark, cut, 1 - cut, 0, 1 - cut)
check("Square again: the cuts back", ok, got)
-- every side on again: today's pictures
for i = 1, 4 do rows[i].set(nil, true) end
__sim.advance(0.1)
ok, got = near4(dark, 0, 1, 0, 1)
check("every side on again: the whole dark picture", ok, got)
ok, got = near4(icon, 0, 1, 0, 1)
check("every side on again: the whole icon picture", ok, got)
-- a theme card brings the sides with it (the listener redoes the edges): Standard after Bottom off
rows[2].set(nil, false); __sim.advance(0.1)
SP:SetThemeGlobal("standard"); __sim.advance(0.1)
check("Standard card: Bottom on again", SP:ThemeBorderSideOn(2))
ok, got = near4(icon, 0, 1, 0, 1)
check("Standard card: the picture whole again", ok, got)
-- (Standard also turns Dark Icons off, a look of its own; on again it is whole)
SP:SetIconDark(true, "totem"); __sim.advance(0.1)
ok, got = near4(dark, 0, 1, 0, 1)
check("Standard card: the dark edge whole again", ok, got)
SP:SetIconDark(false, "totem"); __sim.advance(0.1)

-- ---- styles that draw none of these edges on the totem bar, with nothing on the cooldown bar: no rows
SP:SetTotemBarStyle("compact"); __sim.advance(0.3)
if SP.CompactActive and SP:CompactActive() then
	check("Compact (cooldown bar plain): the rows hidden", rows[1].hidden() == true)
	SP:SetIconDark(true, "cooldown")
	check("Compact, cooldown bar Dark Icons: the rows shown", rows[1].hidden() == false)
	SP:SetIconDark(false, "cooldown")
end

SP:SetThemeGlobal("standard"); __sim.advance(0.1)
SP:SetTotemBarStyle(keepStyle)
finish()
