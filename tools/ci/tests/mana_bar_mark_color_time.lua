-- client: both
-- (3.0.9.24, denko on Discord: "make it easier to see the darkened mana cost of spells" and "a countdown on mana tide /
-- mana pots cooldown to display a number similar to action bar cooldowns") Mana Bar > Shaman Extras: Next Cast Mark
-- Color (its color and opacity; unset, the dark as always), and Show Time Left (off to start): the seconds left on
-- Mana Tide Totem and the potion while they cool down.
local SP = ShamanPower
local MB = SP.MANA_BAR
if not (MB and SP.UpdateManaBar and MB.ReadyTimePaint) then skip("no Mana Bar here") end
local was = { mb = SP.opt.manaBar, knows = SPCompat.KnowsSpellID, top = SPCompat.HighestKnownRank, running = SPCompat.CooldownRunning,
	spellcd = GetSpellCooldown, count = GetItemCount, usable = C_Item and C_Item.IsUsableItem,
	itemcd = C_Container and C_Container.GetItemCooldown, gitemcd = GetItemCooldown,
	dur = C_Spell and C_Spell.GetSpellCooldownDuration }
SP.opt.manaBar = { enabled = true, mark = true }
SP:ManaBarChanged()
local f = MB.f
check("the bar is up", f and f:IsShown())

-- the settings rows
local page = SP.options.args.fluffy.args.manabar_page
local mc, rt = page and page.args.markColor, page and page.args.readyTime
check("Next Cast Mark Color is on the page", mc ~= nil and mc.name == "Next Cast Mark Color" and mc.hasAlpha == true)
check("Show Time Left is on the page", rt ~= nil and rt.name == "Show Time Left")

-- unset: the dark as always
local r, g, b, a = mc.get()
check("unset: black at 50%, as always", r == 0 and g == 0 and b == 0 and math.abs(a - 0.5) < 0.01)
local cr, cg, cb, ca = f.cost:GetStatusBarColor()
check("the mark itself: as always", cr == 0 and math.abs((ca or 0) - 0.5) < 0.01)
mc.set(nil, 1, 1, 1, 0.55)
cr, cg, cb, ca = f.cost:GetStatusBarColor()
check("white at 55%: the mark takes it", cr == 1 and cg == 1 and cb == 1 and math.abs((ca or 0) - 0.55) < 0.01)
mc.set(nil, 0, 0, 0, 0.85)
cr, cg, cb, ca = f.cost:GetStatusBarColor()
check("black at 85%", cr == 0 and math.abs((ca or 0) - 0.85) < 0.01)
SP.opt.manaBar.mark = nil
check("Next Cast Mark off: its color can't change", mc.disabled() == true)
SP.opt.manaBar.mark = true

-- the ready icons, cooling down
local tideReady, potionCD = false, { GetTime() - 30, 120, 1 }
SPCompat.KnowsSpellID = function(id) return id == 16190 end
SPCompat.HighestKnownRank = function(id) return id == 16190 and 16190 or id end
if was.running then SPCompat.CooldownRunning = function() return not tideReady end end
GetSpellCooldown = function() if tideReady then return 0, 0, 1 end return GetTime() - 10, 300, 1 end
if C_Spell then C_Spell.GetSpellCooldownDuration = nil end   -- (the readable path; the game's own text binding is its own test)
local BAGS = { [13443] = 1 }
GetItemCount = function(id) return BAGS[id] or 0 end
if C_Item then C_Item.IsUsableItem = function() return true end end
local function itemcd() return potionCD[1], potionCD[2], potionCD[3] end
if C_Container then C_Container.GetItemCooldown = itemcd end
GetItemCooldown = itemcd
SP.opt.manaBar.tide, SP.opt.manaBar.potion = true, true
SP:ManaBarChanged()
local tide, potion = f.icons[1], f.icons[2]
check("off to start: no time on Mana Tide", (tide.time:GetText() or "") == "")
check("Show Time Left off to start", rt.get() == false)
rt.set(nil, true)
check("on: Mana Tide shows its time (4m 50s left: 5m)", tide.time:GetText() == "5m", tostring(tide.time:GetText()))
check("on: the potion shows its time (90 s left: 2m)", potion.time:GetText() == "2m", tostring(potion.time:GetText()))
potionCD = { GetTime() - 75, 120, 1 }
MB.ReadyScan()
checkEq("under a minute: seconds", potion.time:GetText(), "45")
tideReady, potionCD = true, { 0, 0, 1 }
MB.ReadyScan()
check("ready: no time", (tide.time:GetText() or "") == "" and (potion.time:GetText() or "") == "")
rt.set(nil, false)
check("off again: nothing saved", SP.opt.manaBar.readyTime == nil)

SP.opt.manaBar = was.mb
SPCompat.KnowsSpellID, SPCompat.HighestKnownRank, SPCompat.CooldownRunning = was.knows, was.top, was.running
GetSpellCooldown, GetItemCount, GetItemCooldown = was.spellcd, was.count, was.gitemcd
if C_Item then C_Item.IsUsableItem = was.usable end
if C_Container then C_Container.GetItemCooldown = was.itemcd end
if C_Spell then C_Spell.GetSpellCooldownDuration = was.dur end
SP:ManaBarChanged()
finish()
