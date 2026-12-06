-- client: both
-- (built 3.0.9.13 from A106, shipped 3.0.9.20 with A119) The Mana Bar: off by default; on, it shows your mana as a
-- bar with its texts; Low Mana Color, Show In Combat / Below Full Mana; on WoW: Forever in a fight your mana is a
-- secret value, and nothing here may compare or add it up (the game draws it: curves, UnitPowerPercent /
-- UnitPowerMissing); its looks are part of the themes (the Dark card gives it the Dark border).
-- A119: Next Cast Mark (owner 11-28: while you cast, the cast's cost darker at the end of the fill), the
-- Five-Second Rule, Regen per 5 Seconds (A119's Mana Ticks, Next Tick, Regen per Tick: taken out 11-28), and the Mana Tide /
-- mana potion ready icons beside the bar.
local SP = ShamanPower
local MB = SP.MANA_BAR
if not (MB and SP.UpdateManaBar) then skip("no Mana Bar here (not a shaman?)") end

local was = { power = UnitPower, max = UnitPowerMax, pct = UnitPowerPercent, missing = UnitPowerMissing, mb = SP.opt.manaBar,
	regen = GetManaRegen, knows = SPCompat.KnowsSpellID, top = SPCompat.HighestKnownRank, running = SPCompat.CooldownRunning,
	spellcd = GetSpellCooldown, count = GetItemCount, cost = C_Spell and C_Spell.GetSpellPowerCost,
	usable = C_Item and C_Item.IsUsableItem, itemcd = C_Container and C_Container.GetItemCooldown, gitemcd = GetItemCooldown }
local cur, max = 8000, 8000
UnitPower = function() return cur end
UnitPowerMax = function() return max end
local function near(a, b, tol) return type(a) == "number" and math.abs(a - b) <= (tol or 0.5) end

-- off by default: nothing on screen
SP.opt.manaBar = nil
SP:UpdateManaBar()
check("off by default", not (MB.f and MB.f:IsShown()))
checkEq("its on/off reads off", SP:ManaBarOn(), false)

-- on
SP.opt.manaBar = { enabled = true }
SP:UpdateManaBar()
local f = MB.f
check("on: the bar shows", f and f:IsShown())
local r, g, b = f.bar:GetStatusBarColor()
check("WoW's mana blue by default", r == 0 and g == 0 and b == 1, string.format("%s %s %s", tostring(r), tostring(g), tostring(b)))
checkEq("its text: Mana / Max", f.text[1]:GetText(), "8000 / 8000")
check("the second text off by default", not f.text[2]:IsShown())
check("A119's extras off by default: no gold line, no ready icons",
	not f.fsr:IsShown() and not f.icons[1]:IsShown() and not f.icons[2]:IsShown())

-- low mana
cur = 1200
MB.Paint()
r, g, b = f.bar:GetStatusBarColor()
check("under 25%: the Low Mana color", math.abs(r - 1) < 0.01 and math.abs(g - 0.5) < 0.01 and math.abs(b - 0.1) < 0.01,
	string.format("%s %s %s", tostring(r), tostring(g), tostring(b)))
checkEq("the text follows", f.text[1]:GetText(), "1200 / 8000")
SP.opt.manaBar.lowOff = true
SP:ManaBarChanged()
r, g, b = f.bar:GetStatusBarColor()
check("Low Mana Color off: blue", r == 0 and b == 1)
SP.opt.manaBar.lowOff = nil

-- the texts
SP.opt.manaBar.text2 = { show = "pct", spot = "right" }
SP.opt.manaBar.text1 = { show = "missing" }
SP:ManaBarChanged()
checkEq("Percent", f.text[2]:GetText(), "15%")
checkEq("Mana Missing", f.text[1]:GetText(), "-6800")
cur = 8000
MB.Paint()
checkEq("Mana Missing at full: hidden (no -0)", f.text[1]:GetAlpha(), 0)
SP.opt.manaBar.text1, SP.opt.manaBar.text2 = nil, nil
SP:ManaBarChanged()

-- Show: Below Full Mana, In Combat
SP.opt.manaBar.show = "missing"
SP:ManaBarChanged()
checkEq("Below Full Mana, at full: out of sight", f:GetAlpha(), 0)
cur = 5000
MB.Paint()
checkEq("Below Full Mana, below full: seen", f:GetAlpha(), 1)
SP.opt.manaBar.show = "combat"
SP:ManaBarChanged()
check("In Combat, out of a fight: hidden", not f:IsShown())
__sim.setCombat(true)
check("In Combat, in a fight: shown", f:IsShown())
__sim.setCombat(false)
check("the fight over: hidden again", not f:IsShown())
SP.opt.manaBar.show = nil
SP:ManaBarChanged()

-- ---- Next Cast Mark (owner 11-28): while you cast, the mana the cast will spend, darker at the end of the fill ----
local COST = { [25357] = 620, [8017] = 0 }
if C_Spell then C_Spell.GetSpellPowerCost = function(id) return COST[id] and { { type = 0, name = "MANA", cost = COST[id] } } or nil end end
local castEvent = MB.ev and MB.ev:GetScript("OnEvent")
local function cast(event, id) castEvent(MB.ev, event, "player", "guid", id) end
cur = 6000
SP.opt.manaBar.mark = true
SP:ManaBarChanged()
check("Next Cast Mark: nothing before a cast", not f.cost:IsShown())
cast("UNIT_SPELLCAST_START", 25357)
check("a cast starts: the mark shows", f.cost:IsShown())
checkEq("it holds the cast's cost (620)", f.cost:GetValue(), 620)
local _, cmax = f.cost:GetMinMaxValues()
checkEq("out of your max mana", cmax, max)
local cp, crel, crp = f.cost:GetPoint(1)
check("pinned to the fill's right edge (it follows your mana, nothing read)",
	cp == "TOPRIGHT" and crel == f.bar:GetStatusBarTexture() and crp == "TOPRIGHT", tostring(cp) .. " " .. tostring(crp))
check("as wide as the fill can be", near(f.cost:GetWidth(), (MB.Inner())), tostring(f.cost:GetWidth()))
check("filled from the right", f.cost:GetReverseFill() == true)
check("the bar clips it at its left end", f.bar:DoesClipChildren() == true)
local _, _, _, ca = f.cost:GetStatusBarColor()
check("the fill's own color, darker (a dark shade over it)", near(ca, 0.5, 0.01), tostring(ca))
cast("UNIT_SPELLCAST_STOP", 25357)
check("the cast over: gone", not f.cost:IsShown())
cast("UNIT_SPELLCAST_START", 25357)
cast("UNIT_SPELLCAST_INTERRUPTED", 25357)
check("interrupted: gone", not f.cost:IsShown())
cast("UNIT_SPELLCAST_START", 8017)
check("a spell that costs nothing: no mark", not f.cost:IsShown())
cast("UNIT_SPELLCAST_START", 12345)
check("a spell with no cost: no mark", not f.cost:IsShown())
if SPCompat.FOREVER and issecretvalue and __sim.secret then
	local hiddenCost = __sim.secret("cost")
	if C_Spell then C_Spell.GetSpellPowerCost = function() return { { type = hiddenCost, name = hiddenCost, cost = hiddenCost } } end end
	local ok, err = pcall(cast, "UNIT_SPELLCAST_START", 25357)
	check("a secret cost (a fight on WoW: Forever): no error, nothing compared", ok, tostring(err))
	check("a secret cost: the mark shows (the status bar takes it)", f.cost:IsShown())
	pcall(cast, "UNIT_SPELLCAST_START", __sim.secret("spell"))
	check("a secret spell (a fight on WoW: Forever): its cost still looked up", f.cost:IsShown())
	if C_Spell then C_Spell.GetSpellPowerCost = function(id) return COST[id] and { { type = 0, name = "MANA", cost = COST[id] } } or nil end end
	cast("UNIT_SPELLCAST_STOP", 25357)
end
SP.opt.manaBar.mark = nil
SP:ManaBarChanged()
cast("UNIT_SPELLCAST_START", 25357)
check("Next Cast Mark off: nothing", not f.cost:IsShown())
local markRow = SP.options.args.fluffy.args.manabar_page.args.mark
checkEq("its row is an on/off switch (no spell to pick)", markRow and markRow.type, "toggle")
SP.opt.manaBar.mark = "hw"
check("an old pick (the 11-13 build saved a spell) reads as on", markRow and markRow.get() == true)
SP.opt.manaBar.mark = nil
SP:ManaBarChanged()

-- ---- no Mana Ticks (owner 11-28: off on both clients; WoW: Forever hides your mana even out of a fight and
-- sends about ten mana updates a second, so there is no tick to time), the Five-Second Rule ----
local regenBase, regenCast = 24, 6   -- per second
GetManaRegen = function() return regenBase, regenCast end
do
	local rows = SP.options.args.fluffy.args.manabar_page.args
	check("no Mana Ticks or Tick Color rows", rows.ticks == nil and rows.tickColor == nil)
	local shows = rows.t1show.values
	check("no Next Tick or Regen per Tick to pick (Regen per 5 Seconds stays)",
		shows.nexttick == nil and shows.regentick == nil and shows.regen5 ~= nil)
	check("no tick line or spark on the bar", f.tick == nil and f.spark == nil)
	SP.opt.manaBar.ticks = "line"
	SP.opt.manaBar.text2 = { show = "nexttick", spot = "right" }
	SP:ManaBarChanged()
	checkEq("a text saved on Next Tick: the second text's default (Nothing)", MB.TextOpt(2, "show"), "none")
	SP.opt.manaBar.text1 = { show = "regentick" }
	checkEq("a text saved on Regen per Tick: the first text's default (Mana / Max)", MB.TextOpt(1, "show"), "curmax")
	local ok, err = pcall(function() cur = 5000; MB.Paint(); MB.OnUpdate(nil, 0.2) end)
	check("an old saved Mana Ticks setting: no error", ok, tostring(err))
	SP.opt.manaBar.ticks, SP.opt.manaBar.text1, SP.opt.manaBar.text2 = nil, nil, nil
end
-- the Five-Second Rule (it starts from your casts, not your mana)
MB.spentAt = nil
SP.opt.manaBar.fsr = true
SP:ManaBarChanged()
check("Five-Second Rule: nothing before mana is spent", not f.fsr:IsShown())
MB.Spent()
check("mana spent: the gold line runs", f.fsr:IsShown())
__sim.advance(2.5)
MB.OnUpdate(nil, 0.2)
check("halfway: the gold line is half the bar", near(f.fsr:GetWidth(), MB.Inner() / 2, 2), tostring(f.fsr:GetWidth()))
__sim.advance(2.8)
MB.OnUpdate(nil, 0.2)
check("five seconds on: the gold line is gone", not f.fsr:IsShown())
check("and nothing runs any more (asleep)", f.over:GetScript("OnUpdate") == nil)
SP.opt.manaBar.fsr = nil
MB.spentAt = nil
SP:ManaBarChanged()

-- Bar Texture: the one picked is on the fill (owner 11-28: "picked a different one and it doesnt change")
do
	local LSM = LibStub("LibSharedMedia-3.0", true)
	local page = SP.options.args.fluffy.args.manabar_page.args
	local names = {}
	for k in pairs(page.texture.values()) do if k ~= "__default" then names[#names + 1] = k end end
	table.sort(names)
	check("Bar Texture lists the bar textures", #names > 1, tostring(#names))
	for _, pickName in ipairs({ names[1], names[#names] }) do
		page.texture.set(nil, pickName)
		local fillTex = f.bar:GetStatusBarTexture()
		checkEq("Texture " .. tostring(pickName) .. ": on the fill", fillTex and fillTex:GetTexture(), LSM:Fetch("statusbar", pickName, true))
		checkEq("Texture " .. tostring(pickName) .. ": on the empty part too (one texture)", f.bg:GetTexture(), LSM:Fetch("statusbar", pickName, true))
	end
	page.texture.set(nil, "__default")
	-- one texture setting (owner 11-28: "dont have a background texture and bar texture ... have a single texture")
	checkEq("no Background Texture setting", page.bgTexture, nil)
	checkEq("it's called Texture", page.texture.name, "Texture")
end

-- ---- the text: Regen per 5 Seconds ----
cur = 5000
MB.spentAt = nil
SP.opt.manaBar.text1 = { show = "regen5" }
SP:ManaBarChanged()
checkEq("Regen per 5 Seconds", f.text[1]:GetText(), "+120 mp5")
MB.Spent()
SP:ManaBarChanged()
checkEq("inside the five-second rule: the casting regen", f.text[1]:GetText(), "+30 mp5")
if SPCompat.FOREVER and issecretvalue then
	local hiddenRegen = __sim.secret("regen")
	GetManaRegen = function() return hiddenRegen, hiddenRegen end
	MB.Paint()
	checkEq("WoW: Forever in a fight (regen hidden): the regen text is blank", f.text[1]:GetText(), "")
	GetManaRegen = function() return regenBase, regenCast end
end
cur = 8000
MB.Paint()
SP.opt.manaBar.text1, SP.opt.manaBar.text2, SP.opt.manaBar.fsr = nil, nil, nil
MB.spentAt = nil
SP:ManaBarChanged()

-- ---- the ready icons: Mana Tide Totem and the best mana potion ----
local tideReady, potionCD = true, { 0, 0, 1 }
SPCompat.KnowsSpellID = function(id) return id == 16190 end
SPCompat.HighestKnownRank = function(id) return id == 16190 and 17359 or id end
if was.running then SPCompat.CooldownRunning = function() return not tideReady end
else GetSpellCooldown = function() if tideReady then return 0, 0, 1 end return GetTime() - 10, 300, 1 end end
local BAGS = { [13443] = 1, [6149] = 2 }
GetItemCount = function(id) return BAGS[id] or 0 end
if C_Item then C_Item.IsUsableItem = function() return true end end
local function itemcd() return potionCD[1], potionCD[2], potionCD[3] end
if C_Container then C_Container.GetItemCooldown = itemcd end
GetItemCooldown = itemcd
SP.opt.manaBar.tide, SP.opt.manaBar.potion = true, true
cur = 6000   -- (75%: over the line)
SP:ManaBarChanged()
local tide, potion = f.icons[1], f.icons[2]
check("Mana Tide Totem shows beside the bar", tide:IsShown())
check("the potion shows", potion:IsShown())
checkEq("the best mana potion in the bags: Superior (1,200) over Greater (800)", potion.id, 13443)
checkEq("over the line, ready: dark (the lit picture unseen)", tide.lit:GetAlpha(), 0)
cur = 3000   -- (37%)
MB.Paint()
check("under the line and ready: lit", tide.lit:IsShown() and tide.lit:GetAlpha() == 1 and potion.lit:GetAlpha() == 1)
potionCD = { GetTime() - 10, 120, 1 }
tideReady = false
MB.ReadyScan()
check("on cooldown: dark, even under the line", not tide.lit:IsShown() and not potion.lit:IsShown())
potionCD, tideReady = { 0, 0, 1 }, true
SP.opt.manaBar.readyAt = 0.3
SP:ManaBarChanged()
checkEq("Light Up Under 30%: 37% stays dark", tide.lit:GetAlpha(), 0)
SP.opt.manaBar.readyAt = nil
-- the side, and nothing for a spell you don't know
SP.opt.manaBar.readySide = "left"
SP:ManaBarChanged()
local p1 = tide:GetPoint(1)
checkEq("Icons Side: Left of the Bar", p1, "RIGHT")
-- (3.0.9.22, Bobjee on Discord 11-29) above or below the bar too: from that corner, or centered
local function at(b) local p, rel, rp, x, y = b:GetPoint(1) return p, rel, rp, x, y end
local size = MB.ReadySize()
SP.opt.manaBar.readySide = nil
SP:ManaBarChanged()
local rp0, _, rrp0, rx0 = at(tide)
local _, _, _, rx1 = at(potion)
check("Right of the Bar as before: Mana Tide 6 off the bar's right, the potion next to it",
	rp0 == "LEFT" and rrp0 == "RIGHT" and rx0 == 6 and rx1 == 6 + size + 4)
for _, c in ipairs({
	{ "aboveleft", "BOTTOMLEFT", "TOPLEFT", 0, size + 4 }, { "aboveright", "BOTTOMRIGHT", "TOPRIGHT", 0, -(size + 4) },
	{ "above", "BOTTOM", "TOP", -(size + 4) / 2, (size + 4) / 2 }, { "belowleft", "TOPLEFT", "BOTTOMLEFT", 0, size + 4 },
	{ "below", "TOP", "BOTTOM", -(size + 4) / 2, (size + 4) / 2 }, { "belowright", "TOPRIGHT", "BOTTOMRIGHT", 0, -(size + 4) } }) do
	SP.opt.manaBar.readySide = c[1]
	SP:ManaBarChanged()
	local p, rel, rp, x, y = at(tide)
	local _, _, _, px, py = at(potion)
	check("Icons Side " .. c[1] .. ": Mana Tide on the bar's " .. c[3] .. ", the potion beside it",
		p == c[2] and rel == f and rp == c[3] and x == c[4] and px == c[5] and (y > 0) == (c[1]:find("above") ~= nil) and py == y)
end
local opt = SP.options.args.fluffy.args.manabar_page.args.readySide
checkEq("the setting lists all eight", #opt.sorting, 8)
SP.opt.manaBar.readySide = nil
SPCompat.KnowsSpellID = function() return false end
SP:ManaBarChanged()
check("Mana Tide not learned: not shown; the potion still is", not tide:IsShown() and potion:IsShown())
BAGS = {}
SP:ManaBarChanged()
check("no mana potion in the bags: no potion icon", not potion:IsShown())
SPCompat.KnowsSpellID = function(id) return id == 16190 end
BAGS = { [13443] = 1 }
SP:ManaBarChanged()

-- WoW: Forever in a fight: the mana is a secret value; the game works the rest out
local CU = C_CurveUtil
if SPCompat.FOREVER and CU and CU.CreateCurve and issecretvalue then
	-- (the game's Step is 1, Forever's API docs; the sim stubs an Enum it doesn't know, so the curves are made again with the real one)
	local wasCurveType = rawget(Enum, "LuaCurveType")
	rawset(Enum, "LuaCurveType", { Linear = 0, Step = 1, Cosine = 2, Cubic = 3 })
	MB.pct, MB.lowSig, MB.underAt = nil, nil, nil
	cur = 1200
	local hidden = __sim.secret("mana")
	UnitPower = function() return hidden end
	UnitPowerPercent = function(_, _, _, curve) local p = 1200 / 8000 if curve then return curve:Evaluate(p) end return p end
	UnitPowerMissing = function() return 6800 end
	SP.opt.manaBar.text2 = { show = "curpct", spot = "right" }
	SP.opt.manaBar.fsr = true
	local ok, err = pcall(MB.Paint)
	check("a secret mana value: no error (nothing compares or adds it up)", ok, tostring(err))
	r, g, b = f.bar:GetStatusBarColor()
	check("Low Mana Color through the game's color curve", math.abs(r - 1) < 0.01 and math.abs(g - 0.5) < 0.01, string.format("%s %s %s", tostring(r), tostring(g), tostring(b)))
	check("the text drawn from the secret", (f.text[1]:GetText() or ""):find("secret mana", 1, true) ~= nil, tostring(f.text[1]:GetText()))
	checkEq("the percent through the game's curve", f.text[2]:GetText(), "<secret mana> (15%)")
	checkEq("the ready icons' line through the game's curve: 15% is under, lit", tide.lit:GetAlpha(), 1)
	MB.Spent()
	ok, err = pcall(MB.OnUpdate, nil, 0.2)
	check("the gold line runs in the fight (no error)", ok and f.fsr:IsShown(), tostring(err))
	SP.opt.manaBar.text2, SP.opt.manaBar.fsr, MB.spentAt = nil, nil, nil
	UnitPower = function() return cur end
	rawset(Enum, "LuaCurveType", wasCurveType)
	MB.pct, MB.lowSig, MB.underAt = nil, nil, nil
end
SP.opt.manaBar.tide, SP.opt.manaBar.potion = nil, nil
SP:ManaBarChanged()
check("ready icons off: none shown", not tide:IsShown() and not potion:IsShown())

-- its looks are part of the themes: the Dark card gives it the Dark border, Standard takes it off
if SP.SetThemeGlobal then
	SP:SetThemeGlobal("dark")
	checkEq("the Dark card: the Dark border", SP.opt.manaBarBorder, "dark")
	SP:SetThemeGlobal("standard")
	checkEq("Standard: its own border again", SP.opt.manaBarBorder, nil)
end

-- placed anywhere: an Unlock UI box; Appearance > Visibility's In Town knows it
local unlock
for _, m in ipairs(SP.UnlockModules or {}) do if m.key == "manabar" then unlock = m end end
check("an Unlock UI box", unlock ~= nil)
local town
for _, m in ipairs(SP.TOWN_MODULES or {}) do if m.key == "mb" then town = m end end
check("In Town lists it", town ~= nil)
-- (3.0.9.22) and Out Of The Way's Displays to Hide or Fade has its line: off, the Mana Bar keeps its own show and hide
local townPage
for _, g in pairs(SP.options.args) do
	for _, sub in pairs(type(g) == "table" and type(g.args) == "table" and g.args or {}) do
		if type(sub) == "table" and type(sub.args) == "table" and sub.args.townMod_mb then townPage = sub.args end
	end
end
local mbLine = townPage and townPage.townMod_mb
check("Out Of The Way has a Mana Bar line", mbLine ~= nil and not mbLine.hidden())
if mbLine then
	local keepOn, keepMods = SP.opt.hideInTown, SP.opt.townModules
	SP.opt.hideInTown, SP.opt.townModules = true, {}
	check("on to start: the Mana Bar follows it", mbLine.get() == true and SP:TownCovers("mb"))
	mbLine.set(nil, false)
	check("off: the Mana Bar keeps its own show and hide", mbLine.get() == false and not SP:TownCovers("mb"))
	SP.opt.hideInTown, SP.opt.townModules = keepOn, keepMods
	SP:TownRefresh(true)
end
-- the page: A119's rows in Shaman Extras
local page = SP.options.args.fluffy.args.manabar_page
local rows = page and page.args or {}
check("the page has Five-Second Rule, the two ready icons, Light Up Under and Icons Side",
	rows.fsr and rows.tide and rows.potion and rows.readyAt and rows.readySide and true or false)

UnitPower, UnitPowerMax, UnitPowerPercent, UnitPowerMissing = was.power, was.max, was.pct, was.missing
GetManaRegen, SPCompat.KnowsSpellID, SPCompat.HighestKnownRank, SPCompat.CooldownRunning = was.regen, was.knows, was.top, was.running
GetSpellCooldown, GetItemCount, GetItemCooldown = was.spellcd, was.count, was.gitemcd
if C_Spell then C_Spell.GetSpellPowerCost = was.cost end
if C_Item then C_Item.IsUsableItem = was.usable end
if C_Container then C_Container.GetItemCooldown = was.itemcd end
SP.opt.manaBar = was.mb
SP:UpdateManaBar()
finish()
