-- client: both
-- (3.0.9.20, GitHub #34) Ready Reminders: Dark Edge, each icon's own (its right-click menu, next to Background).
-- On (the default, as always): the picture sits 2 px in from the icon's edge, a thin dark edge round it, so two
-- icons side by side at Spacing 0 still show 4 px of dark between their pictures (the report). Off: the
-- picture fills the icon and the pictures meet. Part of Appearance (Copy Appearance To...), and Reset clears it.
local SP = ShamanPower
if not (SP.ReadyReminderSetIconOpt and SP.UpdateReadyReminderAppearance) then skip("no Ready Reminders here") end
SP:SetReadyRemindersEnabled(true)
for _, k in ipairs({ "earthshock", "flameshock" }) do
	SP:ReadyReminderResetIcon(k)
	SP:ReadyReminderSetSpell(k, true)
end
SP:UpdateReadyReminders(); __sim.advance(0.2)
local a, b = _G.ShamanPowerReady_earthshock, _G.ShamanPowerReady_flameshock
check("two icons made", a ~= nil and b ~= nil)
if not (a and b) then finish() return end

local function inset(f)
	SP:UpdateReadyReminderAppearance(f.entry.key)
	local _, _, _, x, y = f.icon:GetPoint(1)
	return x, y
end
-- side by side, Spacing 0: B's frame starts where A's ends
local function pictureGap()
	b:ClearAllPoints(); b:SetPoint("TOPLEFT", a, "TOPRIGHT", 0, 0)
	__sim.advance(0.05)
	local ar, bl = a.icon:GetRight(), b.icon:GetLeft()
	return ar and bl and math.floor((bl - ar) + 0.5) or nil   -- (in the icons' own units, as Spacing is)
end

-- the default: as always
check("the default: Dark Edge on", SP:ReadyReminderIconOpt("earthshock", "darkEdge") ~= false)
checkEq("on: the picture 2 px in", (inset(a)), 2)
inset(b)
checkEq("on: two touching icons show 4 px between their pictures", pictureGap(), 4)

-- off: the picture fills the icon
SP:ReadyReminderSetIconOpt("earthshock", "darkEdge", false)
SP:ReadyReminderSetIconOpt("flameshock", "darkEdge", false)
checkEq("off: the picture right to the edge", (inset(a)), 0)
inset(b)
checkEq("off: the pictures meet", pictureGap(), 0)
check("each icon's own: Flame Shock took its own Off", SP:ReadyReminderIconOpt("flameshock", "darkEdge") == false)

-- the menu row, next to Background
local Row = SP.ReadyIconsRow
local function sub(items, text)
	for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end
end
if Row and Row.def and Row.def.menu then
	SP:ReadyReminderResetIcon("earthshock"); SP:ReadyReminderResetIcon("flameshock")
	local app = sub(Row.def.menu({ key = "earthshock" }), "Appearance")
	local rows = app and app.sub()
	local de = sub(rows, "Dark Edge")
	check("Appearance has Dark Edge", de ~= nil)
	local bgAt, deAt
	for i, it in ipairs(rows or {}) do
		if it.text == "Background" then bgAt = i elseif it.text == "Dark Edge" then deAt = i end
	end
	check("right after Background", bgAt and deAt and deAt == bgAt + 1)
	if de then
		local v = de.value()
		checkEq("it reads On by default", v, "On")
		local off = sub(de.sub(), "Off")
		if off then off.onClick() end
		check("Off from the menu: saved as this icon's own", SP:ReadyReminderOwnOpt("earthshock", "darkEdge") == false)
		checkEq("and drawn", (inset(a)), 0)
	end
	-- Copy Appearance To... carries it
	local pick = sub(rows, "Copy Appearance To...")
	local target = pick and pick.sub and sub(pick.sub(), "Flame Shock")
	if target then target.onClick() end
	check("Copy Appearance To... Flame Shock: Dark Edge off there too", SP:ReadyReminderOwnOpt("flameshock", "darkEdge") == false)
end

-- Reset This Icon: back to on
SP:ReadyReminderResetIcon("earthshock")
check("Reset: Dark Edge back to on", SP:ReadyReminderIconOpt("earthshock", "darkEdge") ~= false)
checkEq("and the picture 2 px in again", (inset(a)), 2)
SP:ReadyReminderResetIcon("flameshock")
finish()
