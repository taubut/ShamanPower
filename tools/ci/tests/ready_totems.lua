-- client: both
-- (3.0.9.26, the owner's ask; mockups A153-A155) Totems in Ready Reminders: every totem is a built-in reminder, one per
-- totem, after the spells (Earth, Fire, Water, Air, each in the totem bar's order), off to start. While the totem is down
-- its icon shows the seconds it has left (Time Left: Show Time Left, Where, Text Size, Color, Red For The Last, Tenths
-- Of A Second); its Show says what follows (While It's Down / While It's Down, Then Its Cooldown, only for a totem with
-- a cooldown and its default there / Always (Dim When It's Not Down)). When It Runs Out: its Sound the moment it's gone
-- (its time up, or destroyed), its Effect where the icon stays; nothing for a recall, a drop over it or a login.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
local T = SP.ReadyTotems
check("the totems module is loaded", T ~= nil and #T.list > 0)
if not T then finish() return end

-- the entries
local spellKeys, totemKeys, collide = {}, {}, false
for _, e in ipairs(SP.ReadyReminderSpells) do
	if e.totem then
		if spellKeys[e.key] then collide = true end
		totemKeys[e.key] = e
	else
		spellKeys[e.key] = true
	end
end
check("no totem's key is a spell's or a Custom Reminder's", not collide)
local allTotemKeys = true
for key, e in pairs(totemKeys) do if not key:match("^totem%d+$") or e.def ~= false then allTotemKeys = false end end
check("each key: totem and its first rank; off to start", allTotemKeys)
-- one per totem (never one per rank)
local perTotem = {}
for _, e in pairs(totemKeys) do
	local k = e.totem.element .. ":" .. e.totem.index
	perTotem[k] = (perTotem[k] or 0) + 1
end
local once = true
for _, n in pairs(perTotem) do if n ~= 1 then once = false end end
check("one reminder per totem", once)
-- the page's order: every spell first, then the totems: Earth, Fire, Water, Air
local ordered = SP:ReadyOrderedSpells({})
local seenTotem, spellAfter, lastEl, elOrder = false, false, 0, true
for _, e in ipairs(ordered) do
	if e.totem then
		seenTotem = true
		if e.totem.element < lastEl then elOrder = false end
		lastEl = e.totem.element
	elseif seenTotem and not e.custom then
		spellAfter = true
	end
end
check("the spells first, then the totems", seenTotem and not spellAfter)
check("the totems by element: Earth, Fire, Water, Air", elOrder)
-- each element in the totem bar's order
local fireOrder = SP:FlyoutOrder(2)
local fireRank = {}
for i, idx in ipairs(fireOrder) do fireRank[idx] = i end
local prev, inOrder = 0, true
for _, e in ipairs(ordered) do
	if e.totem and e.totem.element == 2 then
		local r = fireRank[e.totem.index] or 99
		if r < prev then inOrder = false end
		prev = r
	end
end
check("Fire's totems in the totem bar's order", inOrder)
-- off to start: nothing on, nothing shown
local anyOn = false
for _, e in pairs(totemKeys) do if SP.ReadyReminderOn(e) then anyOn = true end end
check("no totem is on to start", not anyOn)
-- the spells' own list is as it was: the first entries are the built-in spells
check("the built-in spells keep their places", SP.ReadyReminderSpells[1].key == "earthshock" and not SP.ReadyReminderSpells[1].totem)

-- two totems: one with no cooldown (Magma or Searing), one with one (Mana Tide; the sim's spell data has no cooldowns:
-- given here as the game has them)
local function find(element, name)
	for _, e in pairs(totemKeys) do
		if e.totem.element == element and SP.TotemNames[element][e.totem.index] == name and SP.ReadyReminderUsable(e) then return e end
	end
end
local magma = find(2, "Magma") or find(2, "Searing")
local tide = find(3, "Mana Tide") or find(3, "Healing Stream")
if not (magma and tide) then skip("no Magma / Mana Tide here") end
local realBase = GetSpellBaseCooldown
GetSpellBaseCooldown = function(id) if id == tide.ids[1] then return 300000, 1000 end return 0, 1000 end
T.Forget()
check("Magma: no cooldown", T.HasCooldown(magma) == false)
check("Mana Tide: a cooldown", T.HasCooldown(tide) == true)
check("Magma's Show starts While It's Down", T.Show(magma) == "down")
check("Mana Tide's Show starts While It's Down, Then Its Cooldown", T.Show(tide) == "cooldown")

-- the menu: Show (Then Its Cooldown only for the one with a cooldown), Time Left after Appearance, When It Runs Out
local Row = SP.ReadyIconsRow
local function menu(key)
	local items = Row.def.menu({ key = key })
	local byText, order = {}, {}
	for i, it in ipairs(items) do
		if it.text and not it.label then byText[it.text] = it; order[it.text] = order[it.text] or i end   -- (not the section labels)
	end
	return byText, order, items
end
local function subTexts(item)
	local t = {}
	for _, s in ipairs(item and item.sub and item.sub() or {}) do if s.text then t[#t + 1] = s.text end end
	return table.concat(t, "|")
end
if Row then
	local m, o = menu(magma.key)
	check("menu: Show", m.Show ~= nil)
	checkEq("Magma's Show: two choices", subTexts(m.Show), "While It's Down|Always (Dim When It's Not Down)")
	checkEq("its value", (m.Show.value()), "While It's Down")
	check("menu: Time Left right after Appearance", o["Time Left"] ~= nil and o["Time Left"] == o.Appearance + 1)
	check("menu: When It Runs Out", m["When It Runs Out"] ~= nil and m["When Ready"] == nil)
	check("menu: no Out of Range, no When Out of Mana", m["Out of Range"] == nil and m["When Out of Mana"] == nil)
	check("menu: no Show Early", m["Show Early"] == nil)
	check("menu: While It's Not Down only when its Show keeps it up", m["While It's Not Down"] == nil)
	check("menu: Only In Combat, Show For, Sound", m["Only In Combat"] ~= nil and m["Show For"] ~= nil and m.Sound ~= nil)
	checkEq("Time Left's rows", subTexts(m["Time Left"]),
		"Show Time Left|Where|Text Size|Color|Red For The Last|Tenths Of A Second|Font & Outline|Copy Time Left To All Totems")
	local tm = menu(tide.key)
	checkEq("Mana Tide's Show: three choices", subTexts(tm.Show),
		"While It's Down|While It's Down, Then Its Cooldown|Always (Dim When It's Not Down)")
	checkEq("its value", (tm.Show.value()), "While It's Down, Then Its Cooldown")
	check("Mana Tide: While It's Not Down (it stays up for its cooldown)", tm["While It's Not Down"] ~= nil)
	local where
	for _, s in ipairs(m["Time Left"].sub()) do if s.text == "Where" then where = s end end
	checkEq("Where's choices", subTexts(where), "In The Middle|At The Top|At The Bottom|Below The Icon|Above The Icon")
	checkEq("Where starts In The Middle", (where.value()), "In The Middle")
end

-- on screen
SP:SetReadyRemindersEnabled(true)
-- (only the reminder's own sound is counted: the totem bar's Effects may sound for a totem destroyed too)
local sounds = 0
local realPlay = SP.PlaySoundWithVolume
local OUR_SOUND = "ShamanPower: Ready Ping"
local ourFile = SP.GetSoundFile and SP:GetSoundFile(OUR_SOUND)
SP.PlaySoundWithVolume = function(_, file) if file == ourFile then sounds = sounds + 1 end end
local mslot = SP.ElementToSlot[2]
local mid = magma.ids[1]
local function pass() SP:InvalidateTotemInfo(); SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders() end
local function drop(start, dur) A.totems[mslot] = { GetSpellInfo(mid), start, dur, nil, mid }; W.fireEvent("PLAYER_TOTEM_UPDATE", mslot); pass() end
local function gone() A.totems[mslot] = nil; W.fireEvent("PLAYER_TOTEM_UPDATE", mslot); pass() end
SP:ReadyReminderSetSpell(magma.key, true)
SP:ReadyReminderSetIconOpt(magma.key, "soundOnReady", true)
SP:ReadyReminderSetIconOpt(magma.key, "soundName", OUR_SOUND)
pass()
local f = SP.readyReminderFrames[magma.key]
check("Magma on: its frame is made", f ~= nil)
if not f then SP.PlaySoundWithVolume = realPlay GetSpellBaseCooldown = realBase finish() return end
check("no totem down: not on screen (While It's Down)", not f:IsShown())
checkEq("no sound for that", sounds, 0)

-- down: its time left, colored as it runs out (the Buff Timers colors), red for the last 5 seconds, tenths under 3
drop(GetTime() - 5.5, 20)
check("Magma down: on screen", f:IsShown())
checkEq("its time left (14.5 s): 14", f.count:GetText(), "14")
local r, g, b = f.count:GetTextColor()
check("Changes As It Runs Out: white while more than half is left", r > 0.99 and g > 0.99 and b > 0.99)
drop(GetTime() - 11, 20)
r, g, b = f.count:GetTextColor()
check("then yellow (under half)", r > 0.99 and g > 0.99 and b < 0.2)
-- Ready Reminders' Buff Timers switch on (Appearance > Colors & Borders): those colors
SP.opt.readyBuffTimerColors = true
SP:CountdownChanged()
drop(GetTime() - 5.5, 20)
r, g, b = f.count:GetTextColor()
local er, eg, eb = SP:CountdownColorN(1, "buff")
check("Buff Timers on for Ready Reminders: its first color", math.abs(r - er) < 0.01 and math.abs(g - eg) < 0.01 and math.abs(b - eb) < 0.01)
SP.opt.readyBuffTimerColors = nil
SP:CountdownChanged()
drop(GetTime() - 5.5, 20)
check("bright: full opacity", math.abs(f:GetAlpha() - 1) < 0.01)
check("no glow while it's down", not f.glowShown)
drop(GetTime() - 15.5, 20)
checkEq("4.5 s left: 4", f.count:GetText(), "4")
r, g, b = f.count:GetTextColor()
local red = RED_FONT_COLOR
check("red for the last 5 seconds (WoW's red)", red and math.abs(r - red.r) < 0.01 and math.abs(g - red.g) < 0.01)
-- (each pass below runs a quarter of a second)
drop(GetTime() - 17.3, 20)
checkEq("2.45 s left: tenths, 2.4", f.count:GetText(), "2.4")
SP:ReadyReminderSetIconOpt(magma.key, "totemTenths", 0)
pass()
checkEq("Tenths Off: whole seconds to the end (2.2 s left: 3)", f.count:GetText(), "3")
SP:ReadyReminderSetIconOpt(magma.key, "totemTenths", 5)
drop(GetTime() - 15.3, 20)
checkEq("Under 5 sec: 4.4", f.count:GetText(), "4.4")
SP:ReadyReminderSetIconOpt(magma.key, "totemTenths", nil)
SP:ReadyReminderSetIconOpt(magma.key, "totemColor", "white")
pass()
r, g, b = f.count:GetTextColor()
check("White, under 5 seconds: red for the last 5 seconds all the same", red and math.abs(r - red.r) < 0.01 and math.abs(g - red.g) < 0.01)
SP:ReadyReminderSetIconOpt(magma.key, "totemRed", 0)
pass()
r, g, b = f.count:GetTextColor()
check("Red For The Last 0: never red (White stays white)", r > 0.99 and g > 0.99 and b > 0.99)
SP:ReadyReminderSetIconOpt(magma.key, "totemColor", "own")
SP:ReadyReminderSetIconOpt(magma.key, "totemColorOwn", { r = 0.2, g = 0.4, b = 0.6 })
pass()
r, g, b = f.count:GetTextColor()
check("Your Own Color", math.abs(r - 0.2) < 0.01 and math.abs(g - 0.4) < 0.01 and math.abs(b - 0.6) < 0.01)
SP:ReadyReminderSetIconOpt(magma.key, "totemTime", false)
pass()
checkEq("Show Time Left Off: no number", f.count:GetText(), "")
SP:ReadyReminderSetIconOpt(magma.key, "totemTime", nil)
-- Where: the countdown's own place
local function point() local p, rel, rp = f.count:GetPoint(1) return p, rp end
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "top")
pass()
local p, rp = point()
check("At The Top", p == "TOP" and rp == "TOP")
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "below")
pass()
p, rp = point()
check("Below The Icon: just under it", p == "TOP" and rp == "BOTTOM")
SP:ReadyReminderSetIconOpt(magma.key, "showNames", true)
pass()
local _, lrel = f.label:GetPoint(1)
check("Below The Icon with Show Name: the name under the number", lrel == f.count)
SP:ReadyReminderSetIconOpt(magma.key, "showNames", nil)
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "above")
pass()
p, rp = point()
check("Above The Icon: just over it", p == "BOTTOM" and rp == "TOP")
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", nil)
SP:ReadyReminderSetIconOpt(magma.key, "totemColor", nil)
SP:ReadyReminderSetIconOpt(magma.key, "totemColorOwn", nil)
SP:ReadyReminderSetIconOpt(magma.key, "totemRed", nil)
-- the Progress Bar: the time left
SP:ReadyReminderSetIconOpt(magma.key, "barStyle", "below")
drop(GetTime() - 5, 20)
check("Progress Bar: shown while it's down", f.bar:IsShown())
if not SPCompat.FOREVER then check("its value: the time left (15 of 20)", math.abs(f.bar:GetValue() - 0.75) < 0.05) end
SP:ReadyReminderSetIconOpt(magma.key, "barStyle", nil)
pass()
check("Progress Bar None: no bar", not f.bar:IsShown())

-- When It Runs Out: its time up (by the clock): the sound at once, the icon gone (While It's Down)
local before = sounds
drop(GetTime() - 19.9, 20)
__sim.advance(0.2)
gone()
checkEq("its time up: the sound", sounds, before + 1)
check("While It's Down: gone with the totem", not f:IsShown())
-- destroyed before its time: the sound a moment later
drop(GetTime() - 2, 20)
before = sounds
gone()
checkEq("destroyed: not at once", sounds, before)
__sim.advance(0.6)
checkEq("destroyed: the sound a moment later", sounds, before + 1)
-- a Totemic Recall: nothing
drop(GetTime() - 2, 20)
before = sounds
SP._totemRecallAt = GetTime()
gone()
__sim.advance(0.6)
checkEq("recalled: no sound", sounds, before)
SP._totemRecallAt = nil
-- another fire totem dropped over it: nothing
local other
for idx, id in pairs(SP.Totems[2]) do
	if idx ~= magma.totem.index and SPCompat.KnowsSpellID(id) and GetSpellInfo(id) then other = id break end
end
if other then
	drop(GetTime() - 2, 20)
	before = sounds
	A.totems[mslot] = { GetSpellInfo(other), GetTime(), 60, nil, other }
	W.fireEvent("PLAYER_TOTEM_UPDATE", mslot); pass()
	__sim.advance(0.6)
	checkEq("another fire totem over it: no sound", sounds, before)
	check("and Magma's icon goes", not f:IsShown())
	gone()
end
-- a loading screen: first sight again, nothing for it
drop(GetTime() - 2, 20)
before = sounds
W.fireEvent("PLAYER_ENTERING_WORLD")
gone()
__sim.advance(0.6)
checkEq("a loading screen: no sound", sounds, before)
-- Only In Combat hides it out of a fight: first sight again when it comes back (no sound for a totem gone meanwhile)
__sim.advance(3)

-- Always (Dim When It's Not Down): on screen dimmed, its Effect the moment it runs out
SP:ReadyReminderSetIconOpt(magma.key, "totemShow", "always")
pass()
check("Always, no totem: on screen", f:IsShown())
check("dimmed", f:GetAlpha() < 0.5)
checkEq("no number", f.count:GetText(), "")
drop(GetTime() - 19.5, 20)
check("Always, down: bright", math.abs(f:GetAlpha() - 1) < 0.01)
__sim.advance(0.3)
gone()
check("runs out: the icon stays, dimmed", f:IsShown() and f:GetAlpha() < 0.5)
check("its Effect: the glow", f.glowShown == true)
-- a moment: Glow For is 3 seconds to start for a totem, then the effect stops (a pulse too), and it never comes back
checkEq("a totem's Glow For starts at 3 seconds", SP:ReadyReminderIconOpt(magma.key, "glowFor"), 3)
checkEq("a spell's stays While Ready (0)", SP:ReadyReminderIconOpt("earthshock", "glowFor"), nil)
__sim.advance(3.2); pass()
check("3 seconds later: the glow is over, the icon still dimmed", not f.glowShown and f:IsShown() and f:GetAlpha() < 0.5)
SP:ReadyReminderSetIconOpt(magma.key, "readyEffect", "pulse")
drop(GetTime() - 19.5, 20)
__sim.advance(0.3)
gone()
check("Pulse: it pulses the moment it runs out", f.pulsing == true)
__sim.advance(3.2); pass()
check("Pulse: over after Glow For's 3 seconds", not f.pulsing)
SP:ReadyReminderSetIconOpt(magma.key, "readyEffect", nil)
-- a /reload (first sight): the moment is not played again
SP.ReadyTotems.Idle(f)
pass()
check("after a reload: dimmed, no effect", f:IsShown() and not f.glowShown and not f.pulsing)
-- 0: While Shown
SP:ReadyReminderSetIconOpt(magma.key, "glowFor", 0)
drop(GetTime() - 19.5, 20)
__sim.advance(0.3)
gone()
__sim.advance(3.2); pass()
check("Glow For 0 (While Shown): still glowing while it stays up", f.glowShown == true)
SP:ReadyReminderSetIconOpt(magma.key, "glowFor", nil)
drop(GetTime(), 20)
check("dropped again: no glow while it's down", not f.glowShown)
gone()
__sim.advance(0.6)

-- Then Its Cooldown: Mana Tide gone, its cooldown counting, dimmed; the cooldown over: gone
SP:ReadyReminderSetSpell(tide.key, true)
local tslot, tid = SP.ElementToSlot[3], tide.ids[1]
local tf
A.totems[tslot] = { GetSpellInfo(tid), GetTime() - 1, 12, nil, tid }
W.fireEvent("PLAYER_TOTEM_UPDATE", tslot); pass()
tf = SP.readyReminderFrames[tide.key]
check("Mana Tide down: on screen", tf and tf:IsShown())
local tname = GetSpellInfo(tid)
A.cooldowns[tid] = { GetTime() - 1, 300 }
if tname then A.cooldowns[tname] = { GetTime() - 1, 300 } end
local realDur = C_Spell.GetSpellCooldownDuration
if C_Spell and C_DurationUtil then
	C_Spell.GetSpellCooldownDuration = function(id)
		if id == tid then local d = C_DurationUtil.CreateDuration(); d:SetTimeFromStart(GetTime() - 1, 300); return d end
		return realDur and realDur(id)
	end
end
W.fireEvent("SPELL_UPDATE_COOLDOWN")
A.totems[tslot] = nil
W.fireEvent("PLAYER_TOTEM_UPDATE", tslot); pass()
check("gone, its cooldown running: still on screen", tf and tf:IsShown())
check("dimmed while it cools", tf and tf:GetAlpha() < 0.5)
if not SPCompat.FOREVER then check("its cooldown's number, as a spell's (4m)", tf and tf.count:GetText() == "4m", tf and tf.count:GetText()) end
A.cooldowns[tid] = nil
if tname then A.cooldowns[tname] = nil end
C_Spell.GetSpellCooldownDuration = realDur
W.fireEvent("SPELL_UPDATE_COOLDOWN")
pass(); pass()
check("the cooldown over: gone", tf and not tf:IsShown())
-- While It's Down picked: gone with the totem even with its cooldown running
SP:ReadyReminderSetIconOpt(tide.key, "totemShow", "down")
check("Show While It's Down on Mana Tide", T.Show(tide) == "down")

-- Copy Time Left To All Totems: only the Time Left settings, only onto totems
SP:ReadyReminderSetIconOpt(magma.key, "textPosition", "top")
SP:ReadyReminderSetIconOpt(magma.key, "totemRed", 3)
if Row then
	local m = menu(magma.key)
	for _, s in ipairs(m["Time Left"].sub()) do if s.text == "Copy Time Left To All Totems" then s.onClick() end end
	checkEq("copied onto Mana Tide: Where", SP:ReadyReminderOwnOpt(tide.key, "textPosition"), "top")
	checkEq("copied onto Mana Tide: Red For The Last", SP:ReadyReminderOwnOpt(tide.key, "totemRed"), 3)
	checkEq("not onto a spell", SP:ReadyReminderOwnOpt("earthshock", "totemRed"), nil)
	checkEq("Mana Tide keeps its own Show", SP:ReadyReminderOwnOpt(tide.key, "totemShow"), "down")
end
-- Copy Cooldown Appearance To All Icons from a totem: only what While It's Not Down shows (never its Where / Text Size / bar)
if Row then
	SP:ReadyReminderSetIconOpt(tide.key, "totemShow", nil)
	SP:ReadyReminderSetIconOpt(tide.key, "dimOpacity", 0.5)
	SP:ReadyReminderSetIconOpt(tide.key, "barStyle", "below")
	local tm = menu(tide.key)
	local grp = tm["While It's Not Down"]
	for _, s in ipairs(grp and grp.sub() or {}) do if s.text == "Copy Cooldown Appearance To All Icons" then s.onClick() end end
	checkEq("Copy Cooldown Appearance: its Opacity onto a spell", SP:ReadyReminderOwnOpt("earthshock", "dimOpacity"), 0.5)
	checkEq("but not its Where", SP:ReadyReminderOwnOpt("earthshock", "textPosition"), nil)
	checkEq("nor its Progress Bar", SP:ReadyReminderOwnOpt("earthshock", "barStyle"), nil)
	-- a totem with no cooldown: no Sweep keys either
	SP:ReadyReminderResetIcon("earthshock")
	SP:ReadyReminderSetIconOpt(magma.key, "totemShow", "always")
	SP:ReadyReminderSetIconOpt(magma.key, "sweepStyle", "vertical")
	local mm = menu(magma.key)
	for _, s in ipairs(mm["While It's Not Down"] and mm["While It's Not Down"].sub() or {}) do
		if s.text == "Copy Cooldown Appearance To All Icons" then s.onClick() end
	end
	checkEq("from a totem with no cooldown: no Sweep", SP:ReadyReminderOwnOpt("earthshock", "sweepStyle"), nil)
	SP:ReadyReminderResetIcon("earthshock")
	SP:ReadyReminderSetIconOpt(magma.key, "sweepStyle", nil)
	SP:ReadyReminderSetIconOpt(tide.key, "barStyle", nil)
	SP:ReadyReminderSetIconOpt(tide.key, "dimOpacity", nil)
	SP:ReadyReminderSetIconOpt(tide.key, "totemShow", "down")
end
-- HasCooldown: no answer from the game is never kept (asked again)
T.Forget()
local answer = nil
GetSpellBaseCooldown = function(id) if id == tide.ids[1] then return answer end return 0, 1000 end
check("no answer yet: no cooldown for now", T.HasCooldown(tide) == false)
answer = 300000
check("the answer comes: a cooldown", T.HasCooldown(tide) == true)
GetSpellBaseCooldown = function(id) if id == tide.ids[1] then return 300000, 1000 end return 0, 1000 end
-- Copy Settings onto a spell: a totem's own settings stay off it
SP:ReadyReminderCopyIcon(magma.key, "earthshock")
checkEq("a spell never takes a totem's own setting", SP:ReadyReminderOwnOpt("earthshock", "totemShow"), nil)
checkEq("but the shared ones (Where)", SP:ReadyReminderOwnOpt("earthshock", "textPosition"), "top")
SP:ReadyReminderResetIcon("earthshock")
-- Reset This Icon: back to the defaults
SP:ReadyReminderResetIcon(magma.key)
check("Reset This Icon: nothing of its own", not SP:ReadyReminderHasOwn(magma.key))
checkEq("Show back to While It's Down", T.Show(magma), "down")

-- defaults, nil-safe for an old profile
local sv = ShamanPower_ReadyReminders
sv.totemTime, sv.totemColor, sv.totemRed, sv.totemTenths, sv.totemColorOwn = nil, nil, nil, nil, nil
__sim.advance(1.1)   -- (the defaults are filled in again once a second at most)
SP:UpdateAllReadyReminderAppearance()
checkEq("Show Time Left on to start", SP:ReadyReminderIconOpt(magma.key, "totemTime"), true)
checkEq("Changes As It Runs Out to start", SP:ReadyReminderIconOpt(magma.key, "totemColor"), "fade")
checkEq("Red For The Last 5 to start", SP:ReadyReminderIconOpt(magma.key, "totemRed"), 5)
checkEq("Tenths Under 3 sec to start", SP:ReadyReminderIconOpt(magma.key, "totemTenths"), 3)

-- the totems' order follows Totems In The Flyouts however Ready Reminders comes back on: spells changing while it's off
-- (then /spready on, which writes the switch alone), and a profile of its own (a new SP.opt)
local function fireRank(e)
	local r = 0
	for i, idx in ipairs(SP:FlyoutOrder(2)) do if idx == e.totem.index then r = i end end
	return r
end
local fires = {}
for _, e in ipairs(T.list) do if e.totem.element == 2 and SP.ReadyReminderUsable(e) then fires[#fires + 1] = e end end
if #fires >= 2 then
	local keepOrder = SP.opt.flyoutOrder
	SP:SetReadyRemindersEnabled(false)
	W.fireEvent("SPELLS_CHANGED")
	check("spells changed while it's off: marked to read again", T.stale == true)
	-- the flyout order changed meanwhile, written straight in (no SetFlyoutOrder): the last fire totem first
	local rev = {}
	local cur = SP:FlyoutOrder(2)
	for i = #cur, 1, -1 do rev[#rev + 1] = cur[i] end
	SP.opt.flyoutOrder = { [2] = rev }
	sv.enabled = true   -- (/spready on)
	SP:UpdateReadyReminders()
	local inOrder = true
	table.sort(fires, function(a, b) return a.order < b.order end)
	for i = 2, #fires do if fireRank(fires[i]) < fireRank(fires[i - 1]) then inOrder = false end end
	check("/spready on: the fire totems in the new flyout order", inOrder and T.stale == nil)
	-- a profile of its own: read again for it
	SP.opt.flyoutOrder = keepOrder
	T.optSeen = {}   -- (as a profile switch does: SP.opt is another table)
	SP:UpdateReadyReminders()
	table.sort(fires, function(a, b) return a.order < b.order end)
	inOrder = true
	for i = 2, #fires do if fireRank(fires[i]) < fireRank(fires[i - 1]) then inOrder = false end end
	check("another profile: its own flyout order", inOrder and T.optSeen == SP.opt)
end

-- the setup tour lists no totems (they're off to start, on this page)
-- (the support code: the module's saved table, totems with it)
local ok, code = pcall(SP.BuildSupportCode, SP)
check("the support code builds with totems on", ok and type(code) == "string")

SP:ReadyReminderResetIcon(tide.key)
SP:ReadyReminderSetSpell(magma.key, false)
SP:ReadyReminderSetSpell(tide.key, false)
A.totems[mslot], A.totems[tslot] = nil, nil
SP.PlaySoundWithVolume = realPlay
GetSpellBaseCooldown = realBase
T.Forget()
SP:UpdateReadyReminders()
finish()
