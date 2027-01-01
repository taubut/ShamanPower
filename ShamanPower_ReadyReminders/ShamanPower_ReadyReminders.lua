-- ============================================================================
-- ShamanPower Ready Reminders
-- One placeable icon per spell that appears when the spell is off cooldown
-- (or, in "always" mode, sits there dimmed with a countdown and lights up
-- when ready). Display only: no secure buttons, so the icons may show and
-- hide freely in combat and never fight the client's combat restrictions.
-- Cooldowns are read through SPCompat when it is present, so clients with
-- secret cooldown values still get the addon's shadow model.
-- ============================================================================

local SP = ShamanPower
if not SP then return end
-- Only load for Shamans (the core keeps no-op stubs for everything this module provides)
if select(2, UnitClass("player")) ~= "SHAMAN" then return end
SP.ReadyRemindersLoaded = true   -- the setup tour checks this before borrowing our frames

local GetSpellCooldownC = (SPCompat and SPCompat.GetSpellCooldown) or GetSpellCooldown
local GetSpellTextureC = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture

-- SavedVariables
ShamanPower_ReadyReminders = ShamanPower_ReadyReminders or {}

local DEFAULTS = {
	-- On for WoW: Forever (no WeakAuras there); opt-in on Anniversary, where most
	-- players already cover this with WeakAuras. The setup tour and settings turn it on.
	enabled = (SPCompat.FOREVER),
	mode = "ready",        -- "ready": show only when ready | "cooldown": show only while on cooldown | "always": dim + countdown on cooldown
	                       -- | "flash": never on screen, only the Ready Flash
	-- (3.0.9.20, the owner's ask: "say i wanna know when like riptide has like 3 seconds left on CD") Only When
	-- Ready: the icon comes up this many seconds before it is ready, as it looks While On Cooldown (0 = when ready)
	totemMoveText = "short",
	showEarly = 0,
	onlyInCombat = false,
	-- D51: with Only In Combat on, the icon fades to fadeOpacity out of combat instead of
	-- hiding (the page's default; each icon sets its own in its right-click menu)
	fadeInsteadOfHide = false,
	fadeOpacity = 0.4,
	-- D52: the buff the spell puts on you, shown with its icon (each icon sets its own in
	-- its right-click menu; these are what an icon that never set one uses)
	buffLook = "off",      -- off | corner (in the icon's corner) | own (as its own icon) | edge (round the icon)
	buffCorner = "tr",     -- corner: tr | tl | br | bl
	buffSize = 0.45,       -- corner: its size, a share of the icon's (30% to 70%)
	buffSide = "above",    -- own icon: above | below | left | right | spot (In Its Own Spot)
	buffOwnSize = 1.0,     -- own icon: its size, a share of the icon's (30% to 100%)
	buffTime = true,       -- the time it has left, in whole seconds
	buffTimeSize = 0,      -- its size (0 = automatic, as the buff's look sizes it; 3.0.9.2)
	buffGoldUnder = 3,     -- seconds: the time turns WoW's gold under this (0 = never)
	-- edge: WoW's mana-bar blue (PowerBarColor.MANA, read from the game; 0, 0, 1 on both)
	buffEdgeColor = (function()
		local all = rawget(_G, "PowerBarColor")
		local m = type(all) == "table" and type(all.MANA) == "table" and all.MANA or nil
		if not (m and type(m.r) == "number" and type(m.g) == "number" and type(m.b) == "number") then return { r = 0, g = 0, b = 1 } end
		return { r = m.r, g = m.g, b = m.b }
	end)(),
	buffPositions = {},    -- [key] = { anchor, x, y }: a buff In Its Own Spot, once moved (none: above its icon)
	iconSize = 48,
	opacity = 1.0,
	dimOpacity = 0.35,     -- "always" mode, while on cooldown
	desaturate = true,     -- "always" mode, while on cooldown
	sweepStyle = "radial", -- "always" mode: radial | vertical | none
	sweepDirection = "bottom", -- vertical: the color returns from this edge (top | bottom)
	barStyle = "none",     -- "always" mode: none | below | above  (thin bar draining with the cooldown)
	barHeight = 4,
	barColor = { r = 0.3, g = 0.8, b = 1.0 },
	showCountdown = true,  -- "always" mode
	countdownUnder = 0,    -- seconds: the countdown shows only once less is left (0 = always)
	textPosition = "center", -- center | top | bottom | below | above
	textSize = 0,          -- 0 = automatic from icon size
	readyEffect = "glow",  -- glow | pulse | both | none
	glowColor = { r = 0.3, g = 0.8, b = 1.0 },
	borderColor = { r = 0.2, g = 0.7, b = 1.0 },
	outOfRange = false,    -- Show Out of Range, for every icon (an icon's own setting wins)
	rangeLook = "red",     -- red | gray | dim
	-- Red Tint: the game's own out-of-range icon red (its Cooldown Manager's ITEM_NOT_IN_RANGE_COLOR)
	rangeColor = { r = 0.64, g = 0.15, b = 0.15 },
	hideBackground = false,
	-- (3.0.9.20) Dark Edge: the thin dark edge round the picture, inside the icon (the picture 2 px in). Off: the
	-- picture fills the icon, so icons side by side at Spacing 0 touch (GitHub #34)
	darkEdge = true,
	showNames = false,     -- spell name under each icon
	soundOnReady = false,
	soundName = "Raid Warning",
	soundVolume = 100,
	-- Ready Flash (D38): a big copy of the icon on its own spot when the spell is ready
	flash = false,
	flashAnim = "grow",    -- grow (and fade) | pop | fade (only)
	flashSize = 96,
	flashHold = 1.0,       -- seconds on screen, start to finish
	flashEarly = 0,        -- seconds before it is ready (0 = the moment it is ready)
	flashName = false,     -- the spell's name under it
	flashCombat = false,   -- A26: Only In Combat: no flashes out of a fight
	-- A25: When The Cooldown Resets (Stormstrike on WoW: Forever: a tank's dodge or parry resets it)
	resetVisual = "none", -- none | burst (the Proc Glow ring) | word (RESET over the icon) | both
	resetColor = { r = 1, g = 0.82, b = 0 },   -- the burst's color: WoW's gold
	resetLength = 1.5,     -- seconds the burst / word stays
	resetFlash = false,    -- the Ready Flash, saying it was a reset
	resetSound = false,    -- its own sound (the Ready sound stays quiet for a reset)
	resetSoundName = "ShamanPower: Ready Ping",
	resetVolume = 100,
	-- (3.0.9.2, A55) Maelstrom Weapon: how its stacks show (ShamanPower_ReadyStacks.lua)
	stackLook = "number",  -- number (Icon + Stack Number) | bar (Charge Bar) | baronly | numberonly (Number Only) | wings | fill | iconfill (Fill The Icon) | storm (Storm Glow)
	stackShow = "stacks",  -- stacks: while you have any | five: only at 5 | always: 0 too, dimmed
	stackNumber = false,   -- the count on the looks that are not Icon + Stack Number
	stackLeft = "off",     -- the buff's time left: off | number | drain (the look grays from the top)
	stackBarHeight = 0,    -- Charge Bar Only's height (0: a third of Size)
	stackColor = { r = 0.35, g = 0.65, b = 1.0 },   -- the stacks below 5: the Charge Bar, the Storm Glow
	stackColor5 = { r = 1, g = 0.82, b = 0 },       -- at 5: the number and the Charge Bar (WoW's gold)
	-- (3.0.9.17, A116) Shield: Show (missing: only while no shield is on you | always: the icon stays), and with Always
	-- the cooldown bar's charge count and charge bar on the icon (ShamanPower_ReadyShield.lua)
	shieldShow = "missing",
	shieldCount = true,
	shieldCountPos = "corner",   -- corner: bottom right, over the bar (the cooldown bar's) | center: large in the middle (Shield Charges')
	shieldBar = true,
	-- (3.0.9.2) When Out of Mana: the tint and the effect, off to start; ShamanPower's out-of-mana
	-- blue (the totem bar's Low-Mana Tint's) for both colors
	oomTint = false,
	oomEffect = "none",    -- none | glow | pulse | both
	oomColor = { r = 0.45, g = 0.45, b = 1.0 },
	oomGlowColor = { r = 0.45, g = 0.45, b = 1.0 },
	-- (3.0.9.26) Show the Global Cooldown (R.Gcd): the page's, off to start
	showGCD = false,
	-- (3.0.9.26, A155) a totem's Time Left (ShamanPower_ReadyTotems.lua): the seconds it has left on its icon, white, then
	-- yellow, then red as it runs out, red for its last 5 seconds, tenths under 3. Where and Text Size are the
	-- countdown's own textPosition / textSize. Its Show (totemShow) has no saved default: Then Its Cooldown for a totem
	-- with a cooldown, else While It's Down
	totemTime = true,
	totemColor = "fade",   -- white | fade (Changes As It Runs Out) | own (Your Own Color)
	totemColorOwn = { r = 1, g = 1, b = 1 },
	totemRed = 5,          -- seconds (0 = never)
	totemTenths = 3,       -- seconds (0 = never)
	-- flashPos = { anchor, x, y }: its spot (nil = the default, a little above the middle)
	flashPositions = {},   -- [key] = { point, x, y }: a spell's own flash spot (none: the shared one)
	layout = "row",        -- row | column: arrangement used by Reset Positions
	-- free: a spot per icon | grid: one block, filled in the order the icons appear | rows: the player's own rows
	-- (3.0.9.24, the owner: new players start in Rows; a player who had Ready Reminders before has "free" saved)
	arrange = "rows",
	gridColumns = 6,       -- grid: icons per row
	gridGrow = "down",     -- grid: new rows go down | up
	gridAlign = "center",  -- grid: a row that is not full sits left | center | right
	-- gridPos = { point, x, y }: the grid's spot (nil = default)
	shockIcon = "cycle",   -- the Shocks entry's icon: cycle | split | one ("earth" = the old Earth Shock only: one, Earth)
	shockPick = "earthshock",   -- One Shock: the shock shown (earthshock | flameshock | frostshock)
	shockKeepLast = false,      -- Keep Showing the Last Shock (Cycle, One Shock)
	spacing = 8,
	locked = true,
	spells = {},           -- [key] = true/false (nil = catalog default)
	positions = {},        -- [key] = { point, x, y }
	icons = {},            -- [key] = { setting = value }: an icon's own settings (nil = the page's)
}
-- the support code (/sp support) reports only what differs from these
if SP and SP.SUPPORT_MODULE_DEFAULTS then SP.SUPPORT_MODULE_DEFAULTS.ShamanPower_ReadyReminders = DEFAULTS end

-- Catalog. ids: every spell ID the spell has had across clients; the first one
-- the client knows is used. No cooldown lengths here: on a secret-value client
-- the compat shadow model takes each cast's length from the game's own spell
-- data (GetSpellBaseCooldown), then the real one once seen readable.
-- noCooldownIDs: client IDs where the spell has no real cooldown (never shown there).
-- def: on by default. order: default placement (a row, left to right).
SP.ReadyReminderSpells = {
	{ key = "earthshock",   name = "Earth Shock",         ids = { 8042 },                 def = true },
	{ key = "flameshock",   name = "Flame Shock",         ids = { 8050 },                 def = true },
	{ key = "frostshock",   name = "Frost Shock",         ids = { 8056 },                 def = true },
	{ key = "stormstrike",  name = "Stormstrike",         ids = { 17364 },                def = true, reset = true },   -- reset: a tank's dodge or parry resets its cooldown (WoW: Forever)
	-- Lava Burst: out of WoW: Forever since the November 2 notes (SPCompat lists its ranks as
	-- unobtainable, so it never shows); kept so the default row keeps its spacing
	{ key = "lavaburst",    name = "Lava Burst",          ids = { 408490, 51505 },        def = true },
	{ key = "riptide",      name = "Riptide",             ids = { 408521, 61295 },        def = true },
	{ key = "farseer",      name = "Rage of the Farseer", ids = { 425336 },               def = true },
	{ key = "firenova",     name = "Fire Nova",           ids = { 408341, 1535 },         def = false },
	{ key = "projection",   name = "Totemic Call",        ids = { 437009 },               def = false },   -- (Totemic Projection until the November 2 notes)
	{ key = "grounding",    name = "Grounding Totem",     ids = { 8177 },                 def = false },
	{ key = "ns",           name = "Nature's Swiftness",  ids = { 16188 },                def = false },
	{ key = "manatide",     name = "Mana Tide Totem",     ids = { 16190 },                def = false },
	{ key = "shamrage",     name = "Shamanistic Rage",    ids = { 30823 },                def = false },
	{ key = "elemastery",   name = SPCompat.FOREVER and "Lightning Mastery" or "Elemental Mastery", ids = { 16166 }, def = false },
	{ key = "earthbind",    name = "Earthbind Totem",     ids = { 2484 },                 def = false },
	{ key = "stoneclaw",    name = "Stoneclaw Totem",     ids = { 5730 },                 def = false },   -- (3.0.9.2, a reviewer's ask)
	{ key = "reincarnation", name = "Reincarnation",      ids = { 20608 },                def = false },   -- (3.0.9.2) its long cooldown
	{ key = "chainlightning", name = "Chain Lightning",   ids = { 421 },                  def = false },   -- 6 s cooldown on both clients
	-- Lightning Bolt has no cooldown: an always-ready icon whose Out of Range tint checks the
	-- target's range, as the shocks do, until Chain Lightning is learned (a reviewer's ask, 3.0.9.1)
	{ key = "lightningbolt", name = "Lightning Bolt",     ids = { 403 },                  def = false },
	-- Maelstrom Weapon (3.0.9.2, A55; WoW: Forever only, TBC has none): your stacks of its buff (1 to 5)
	-- instead of a cooldown, in the look picked in its menu (ShamanPower_ReadyStacks.lua). Learned with
	-- the talent 408498 (node 104741); the buff 408505 stacks to 5 and "Maelstrom Ready!" 408501 comes on
	-- at 5 (Forever's own spell data)
	{ key = "maelstrom", name = "Maelstrom Weapon", ids = { 408498 }, def = false,
		stacks = { buff = 408505, max = 5, ready = 408501, talent = 408498, node = 104741 } },
	-- Weapon Imbue (3.0.8, a shaman tank's ask): shows while an imbue is missing (the main hand;
	-- with an off-hand weapon, either hand) with the icon of the imbue last on, and counts the
	-- shorter one down while both are on. ids: Rockbiter, Flametongue, Windfury, Frostbrand.
	{ key = "imbue", name = "Weapon Imbue", optName = "Weapon Imbue (shows while it is missing)", ids = { 8017, 8024, 8232, 8033 }, def = false, imbue = true },
	-- A28: what you hold (a shield, a two-hander, two weapons, a one-hander), read from the weapon slots; no spell
	{ key = "weaponset", name = "Weapon Set", optName = "Weapon Set (shows what you hold)", ids = {}, def = false, weaponSet = true },
	-- Earth, Flame and Frost Shock in one icon (they share one cooldown). Earth Shock's
	-- ID stands for the cooldown: the game puts all three on it whichever is cast.
	{ key = "shocks", name = "Combined Shocks", optName = "Combined Shocks (Earth, Flame and Frost Shock)", ids = { 8042 }, def = false, combo = true },
	-- (3.0.9.9) Racials, off until clicked. races: the race IDs (UnitRace's third value) that have it; any
	-- other race never sees it, not even dark on the page. From each game's own data (11-07: ChrRaces,
	-- CharBaseInfo, SkillLineAbility; the owner checked the list): a shaman's races there are Orc 2,
	-- Dwarf 3, Tauren 6, Troll 8 and Windshaper Skyborne 96 on WoW: Forever, Orc, Tauren, Troll and
	-- Draenei 11 on Anniversary. Left out: Find Treasure (a toggle, no cooldown) and Cultivation (herbs).
	{ key = "bloodfury",    name = "Blood Fury",          ids = SPCompat.FOREVER and { 20572 } or { 33697 }, def = false, races = { [2] = true } },   -- (Anniversary: the shaman's own, Attack Power and Spell Power)
	{ key = "shattercurse", name = "Shatter Curse",       ids = SPCompat.FOREVER and { 1299026 } or {}, def = false, races = { [2] = true } },
	{ key = "stoneform",    name = "Stoneform",           ids = SPCompat.FOREVER and { 20594 } or {}, def = false, races = { [3] = true } },   -- (no Dwarf shaman on Anniversary)
	{ key = "warstomp",     name = "War Stomp",           ids = { 20549 },                def = false, races = { [6] = true } },
	{ key = "berserking",   name = "Berserking",          ids = { 20554 },                def = false, races = { [8] = true } },
	{ key = "rapidregen",   name = "Rapid Regeneration",  ids = SPCompat.FOREVER and { 1260270 } or {}, def = false, races = { [8] = true } },
	{ key = "naaru",        name = "Gift of the Naaru",   ids = SPCompat.FOREVER and {} or { 28880 }, def = false, races = { [11] = true } },   -- (no Draenei on WoW: Forever)
	{ key = "skysight",     name = "Skysight",            ids = SPCompat.FOREVER and { 1259686 } or {}, def = false, races = { [96] = true } },
	{ key = "walkonair",    name = "Walk on Air",         ids = SPCompat.FOREVER and { 1259416 } or {}, def = false, races = { [96] = true } },
	-- (3.0.9.14, a Discord ask; last in the list, so no default spot before it moves) Clearcasting, WoW: Forever: shows while the buff is on you, instead of a cooldown
	-- (ShamanPower_ReadyProcs.lua). The buff 16246 comes from the Elemental talent Elemental Focus (16164); one
	-- charge on Forever (its own spell data)
	{ key = "clearcasting", name = "Clearcasting", optName = "Clearcasting (shows while it is on you)", ids = { 16164 }, def = false,
		foreverOnly = true, proc = { buff = 16246, talent = 16164, map = { [16246] = true }, icon = 136170 } },   -- (136170: both spells' icon, the game's data)
	-- (3.0.9.17, a CurseForge ask) Shield: shows while neither Lightning Shield nor Water Shield is on you, the way
	-- Weapon Imbue shows while an imbue is missing, with the icon of the shield last on (SP.ReadyShield, below).
	-- Append new spells here so existing default spots stay put.
	{ key = "shield", name = "Shield", optName = "Shield (shows while it is missing)", ids = { 324 }, def = false, shield = true },
	-- (3.0.9.24, Darth Whispers on Discord: "add elemental devastation like we have improved stormstrike") Elemental
	-- Devastation, WoW: Forever: shows while its buff is on you, as Clearcasting does (ShamanPower_ReadyProcs.lua). The
	-- buff 30165 (10 s, melee crit after a spell crit) comes from the Elemental talent 30160 (the game's live data).
	-- Last in the list, so no default spot before it moves
	{ key = "elementaldevastation", name = "Elemental Devastation", optName = "Elemental Devastation (shows while it is on you)",
		ids = { 30160 }, def = false, foreverOnly = true,
		proc = { buff = 30165, talent = 30160, map = { [30165] = true }, icon = 135791 } },   -- (135791: both spells' icon)
	-- (3.0.9.24, Miska's PR) besideShield: its default spot is one step past Shield's, so no other icon moves
	{ key = "recall", name = "Totemic Recall", ids = { 36936 }, def = false, foreverOnly = true, besideShield = true },
}

local frames = {}
-- Cooldown Numbers (ShamanPowerCountdown.lua): the addon's own count text bound to the game's duration
-- object on WoW: Forever; let go when the icon leaves its cooldown or the look is rebuilt
function SP:ReadyUnbindCount(f)   -- (a method: the file's main chunk is at the 200-local limit)
	if f and f.countBound then
		if SP.CountdownUnbind then SP:CountdownUnbind(f.count) end
		f.countBound = nil
	end
end
SP.readyReminderFrames = frames   -- read by the setup tour's preview
local catalogByKey = {}
for i, e in ipairs(SP.ReadyReminderSpells) do
	e.order = i
	catalogByKey[e.key] = e
	if not (e.combo or e.shield) then   -- (Shield: both shields, so never one spell's name)
		for _, id in ipairs(e.ids) do
			local name = SPCompat.SpellName(id)
			if name then e.name = SPCompat.SpellLabel(id, e.name) break end
		end
	end
end

-- D52: the buff each spell puts on you, on this game (its display: "Your buff on its
-- Ready Reminder", below). One table for all of it (this file is near Lua's 200 locals).
local Buff = { of = {}, list = {}, formatters = {}, proxies = {},
	KEY = { buffLook = true, buffCorner = true, buffSize = true, buffSide = true, buffOwnSize = true, buffTime = true,
		buffTimeSize = true, buffGoldUnder = true, buffEdgeColor = true },
	-- (3.0.9.2) Maelstrom Weapon's own settings
	STACK = { stackLook = true, stackShow = true, stackNumber = true, stackLeft = true, stackColor = true, stackColor5 = true, stackBarHeight = true },
	-- (3.0.9.17) Shield's own settings
	SHIELD = { shieldShow = true, shieldCount = true, shieldCountPos = true, shieldBar = true },
	-- (3.0.9.26) a totem's own settings (Where and Text Size are every icon's countdown settings: not these)
	TOTEM = { totemShow = true, totemTime = true, totemColor = true, totemColorOwn = true, totemRed = true, totemTenths = true } }
-- a buff setting copied or pasted onto an icon whose spell puts no buff on you here: left out
-- (and a stacks setting onto an icon that shows no stacks, a shield setting onto any other icon, a totem's onto a spell)
function Buff.Skip(key, opt)
	local e = catalogByKey[key]
	if Buff.STACK[opt] then return not (e and e.stacks) end
	if Buff.TOTEM[opt] then return not (e and e.totem) end
	if Buff.SHIELD[opt] then return not (e and e.shield) end
	return Buff.KEY[opt] == true and not (e and e.buff)
end
do
	-- Every buff by spell ID, from each game's own data (SpellName / SpellEffect /
	-- SpellMisc / ItemSet, read 2026-10-06, and Wowhead's tooltips for each game); each has
	-- one rank. talent / setBonus: what puts the buff in reach (the menu says when it is
	-- missing). timed = false: it lasts until used, so it has no time left to show.
	local list
	if SPCompat.FOREVER then
		list = {
			-- Improved Stormstrike: the talent 1223031 (trait node 104742, 2 points) gives the
			-- buff 1238931 (15 s) when you Stormstrike
			-- wings: its Buff Display can be Maelstrom Weapon's wings, whole (3.0.9.22, Lixins on Discord 11-29)
			stormstrike = { ids = { 1238931 }, name = "Improved Stormstrike", talent = 1223031, node = 104742, wings = true },
			farseer = { ids = { 425336 }, name = "Rage of the Farseer" },               -- 25 s
			ns = { ids = { 16188 }, name = "Nature's Swiftness", timed = false },        -- until your next Nature spell
			-- Elemental Mastery is back since the 10-15 patch (build 70425), the 31-point Elemental
			-- talent, renamed Lightning Mastery by the November 2 notes: 15 s of faster Lightning Bolt
			-- and no Chain Lightning cooldown, 3-minute cooldown. The buff is the spell's own aura, 16166.
			-- (3.0.9.24, a CurseForge ask: "show the 15s buff duration while Elemental Mastery is active") its Buff
			-- Display can be Wings too, like Improved Stormstrike's
			elemastery = { ids = { 16166 }, name = "Lightning Mastery", wings = true },   -- 15 s
			-- (no Shamanistic Rage in this game's data)
		}
	else
		list = {
			-- no Improved Stormstrike here: Stormstrike's buff is Stormpower (38430, 12 s), from the
			-- 4-piece bonus 38432 of the Skyshatter Harness (item set 682, any 4 of its 8 pieces)
			stormstrike = { ids = { 38430 }, name = "Stormpower", setBonus = 38432, setID = 682, setName = "Skyshatter Harness",
				setItems = { 31018, 31011, 31015, 31021, 31024, 34567, 34439, 34545 } },
			shamrage = { ids = { 30823 }, name = "Shamanistic Rage" },                  -- 15 s
			elemastery = { ids = { 16166 }, name = "Elemental Mastery", timed = false }, -- until your next damage spell
			ns = { ids = { 16188 }, name = "Nature's Swiftness", timed = false },        -- until your next Nature spell
			-- (no Rage of the Farseer in this game's data)
		}
	end
	for _, e in ipairs(SP.ReadyReminderSpells) do
		local b = list[e.key]
		if b then
			b.timed = b.timed ~= false
			b.map = {}
			for _, id in ipairs(b.ids) do b.map[id] = true end
			if b.setItems then
				b.setMap = {}
				for _, id in ipairs(b.setItems) do b.setMap[id] = true end
			end
			b.label = SPCompat.SpellLabel(b.ids[1], b.name) or b.name
			e.buff = b
			Buff.list[#Buff.list + 1] = e
		end
	end
end

-- Filling in the defaults walks every one of them, and SV() is called about 20
-- times per update pass. So the walk runs only when the saved table is a new one
-- (it loaded, an import replaced it), when a theme reset cleared one of the
-- colors, and once a second besides (a setting cleared some other way); every
-- other call hands the table straight back.
local filledFor, filledAt = nil, 0
-- Bumped on every settings write (the options, an icon's menu, an import, a theme,
-- Reset This Icon ...) and whenever SV() finds a new table or a cleared value:
-- IconOpt's kept answers are thrown away then.
local optGen = 1
local function SV()
	local sv = ShamanPower_ReadyReminders
	local now = GetTime()
	if sv == filledFor and now - filledAt < 1 and sv.borderColor ~= nil and sv.glowColor ~= nil and sv.barColor ~= nil
		and sv.rangeColor ~= nil and sv.buffEdgeColor ~= nil and sv.resetColor ~= nil
		and sv.stackColor ~= nil and sv.stackColor5 ~= nil and sv.oomColor ~= nil and sv.oomGlowColor ~= nil then
		return sv
	end
	local changed = sv ~= filledFor
	filledFor, filledAt = sv, now
	for k, v in pairs(DEFAULTS) do
		if sv[k] == nil then
			changed = true
			if type(v) == "table" then
				local t = {}
				for kk, vv in pairs(v) do t[kk] = vv end
				sv[k] = t
			else
				sv[k] = v
			end
		end
	end
	-- older saved setting
	if sv.showGlow == false and sv.readyEffect == "glow" then sv.readyEffect = "none"; sv.showGlow = nil end
	if type(sv.icons) ~= "table" then sv.icons = {}; changed = true end   -- (a damaged import)
	if changed then optGen = optGen + 1 end
	return sv
end

-- ---------------------------------------------------------------------------
-- Settings per icon: SV().icons[catalog key] holds only what an icon sets for
-- itself; everything else follows the page. An explicit value (false too) wins,
-- nil follows the page. IconOpt is the one way an icon's setting is read: the
-- answers are kept per icon until a setting changes (optGen), so an update pass
-- reads plain fields and builds nothing.
-- ---------------------------------------------------------------------------
local ICON_KEYS = { "totemMoveText", "totemMoveBorder", "suggestTotemicCall", "suggestTotemicRecall", "mode", "outOfRange", "readyEffect", "glowColor", "glowShape", "glowThick", "glowCombatOnly", "soundOnReady", "soundName",
	"onlyInCombat", "showCountdown", "iconSize", "iconShape", "countdownUnder", "flash",
	"flashAnim", "flashSize", "flashHold", "flashEarly", "flashName",
	-- D40: every setting the page had is the icon's own now (the page's saved value is
	-- what an icon that never set one uses, so nothing on screen changed on the update)
	"opacity", "dimOpacity", "desaturate", "sweepStyle", "sweepDirection", "barStyle", "barHeight", "barColor",
	"textPosition", "textSize", "borderColor", "rangeLook", "rangeColor", "hideBackground", "hideBorder",
	"showNames", "soundVolume",
	"darkEdge",   -- (3.0.9.20)
	-- D51: Fade Instead of Hide (with Only In Combat) and its Faded Opacity
	"fadeInsteadOfHide", "fadeOpacity",
	-- D52: the buff the spell puts on you, on its icon
	"buffLook", "buffCorner", "buffSize", "buffSide", "buffOwnSize", "buffTime", "buffTimeSize", "buffGoldUnder", "buffEdgeColor",
	-- A25: When The Cooldown Resets (Stormstrike on WoW: Forever)
	"resetVisual", "resetColor", "resetLength", "resetFlash", "resetFlashWord", "resetSound", "resetSoundName", "resetVolume",
	-- A28: Weapon Set (the word under the icon, the set that glows, the swap switches)
	"wsWord", "wsGlow", "wsSound", "wsFlash",
	-- (3.0.9.2, A55) Maelstrom Weapon's stacks
	"stackLook", "stackShow", "stackNumber", "stackLeft", "stackColor", "stackColor5", "stackBarHeight",
	-- (3.0.9.2) When Out of Mana
	"oomTint", "oomColor", "oomEffect", "oomGlowShape", "oomGlowColor",
	-- (3.0.9.14) Show For: the specs it shows for (none ticked: every spec)
	"specElemental", "specEnhancement", "specRestoration",
	-- (3.0.9.17, A116) Shield's Show and its charges
	"shieldShow", "shieldCount", "shieldCountPos", "shieldBar",
	-- (3.0.9.20) Only When Ready: Show Early
	"showEarly",
	-- (3.0.9.20, Rakii on Discord 11-22) Clearcasting's Time Left (ShamanPower_ReadyProcs.lua)
	"procTime",
	-- (3.0.9.20, Miklo on Discord 11-21) Lightning Bolt: Only At 5 Maelstrom Stacks (ShamanPower_ReadyStacks.lua Bolt)
	"mwFive",
	-- (3.0.9.22) Lightning Bolt: Only Show At 5 Maelstrom Stacks (the same Bolt)
	"mwHide",
	-- (3.0.9.24) Fire Nova: Dim While No Fire Totem Is Down (R.FireNova)
	"noFireDim",
	-- (3.0.9.26) Fire Nova: Only Show While a Fire Totem Is Down (R.FireNova.hides)
	"noFireHide",
	-- (3.0.9.24) Glow For (Seconds) (playEffects)
	"glowFor",
	-- (3.0.9.24) Show Keybind (R.Keys), its Keybind Size (nil: a quarter of the icon) and Keybind Color (nil: light gray)
	"showKeybind", "keySize", "keyColor",
	-- (3.0.9.26, A155) a totem's Show and Time Left (ShamanPower_ReadyTotems.lua)
	"totemShow", "totemTime", "totemColor", "totemColorOwn", "totemRed", "totemTenths" }
local ICON_KEY = {}
for _, k in ipairs(ICON_KEYS) do ICON_KEY[k] = true end
local resolved = {}   -- [catalog key] = { gen = n, <setting> = value }: one table per icon, made once
local function IconOpt(entry, key)
	-- (3.0.9.26) a totem: on screen exactly while ShamanPower_ReadyTotems.lua shows it (its own Show decides)
	if key == "mode" and entry and entry.totem then return "always" end
	if key == "mode" and entry and (entry.imbue or entry.shield or entry.weaponSet or entry.stacks or entry.proc) then return "ready" end   -- (Maelstrom Weapon: its stacks)   -- Weapon Imbue: only while it is missing; Weapon Set: always (always ready)
	local r = resolved[entry.key]
	if not r then r = {}; resolved[entry.key] = r end
	if r.gen ~= optGen or ShamanPower_ReadyReminders ~= filledFor then   -- (a new saved table: SV() moves optGen)
		local sv = SV()
		local own = type(sv.icons) == "table" and sv.icons[entry.key] or nil
		if type(own) ~= "table" then own = nil end
		for i = 1, #ICON_KEYS do
			local k = ICON_KEYS[i]
			local v = own and own[k]
			if v == nil then v = sv[k] end
			r[k] = v
		end
		-- its own Show (not the page's): an icon set to "only while on cooldown" draws
		-- as the page does in that mode (see coolingLook)
		local ownMode
		if own then ownMode = own.mode end
		r.ownMode = ownMode
		-- Keep the saved Show mode. Only a ready recommendation extends cooldown-only visibility.
		r.moveAdvice = SPCompat.FOREVER and ((entry.key == "projection" and r.suggestTotemicCall == true)
			or (entry.key == "recall" and r.suggestTotemicRecall ~= false))
		-- its own cooling look (Gray Out / Opacity While On Cooldown) set (see coolingLook)
		r.ownCoolLook = own ~= nil and (own.desaturate ~= nil or own.dimOpacity ~= nil)
		-- (3.0.9.26) a totem's When It Runs Out is a moment: its effect plays 3 seconds unless it sets its own Glow For
		if entry.totem and r.glowFor == nil then r.glowFor = 3 end
		r.gen = optGen
	end
	return r[key]
end

-- the icons' own settings, always a table (even straight after a damaged import)
local function iconTable()
	local sv = SV()
	if type(sv.icons) ~= "table" then sv.icons = {}; optGen = optGen + 1 end
	return sv.icons
end

-- Everything that shows an icon's settings (the Your Icons row and its menu in
-- the settings window) hears about a change once, on the next frame.
local watchers, watchQueued = {}, false
local function runWatchers()
	watchQueued = false
	for i = 1, #watchers do
		local ok, err = pcall(watchers[i])
		if not ok then geterrorhandler()(err) end
	end
end
local function settingsChanged()
	optGen = optGen + 1
	if #watchers > 0 and not watchQueued then
		watchQueued = true
		C_Timer.After(0, runWatchers)
	end
end
function SP.ReadyReminderWatch(_, fn)
	if type(fn) == "function" then watchers[#watchers + 1] = fn end
end

local function color(c, dr, dg, db)
	if type(c) == "table" then return c.r or dr, c.g or dg, c.b or db end
	return dr, dg, db
end

function SP.ReadyReminderOn(entry)   -- (its on / off as set: the settings show this one)
	local v = SV().spells[entry.key]
	if v == nil then return entry.def end
	return v
end
-- (3.0.9.14, Snugs' ask on Discord) Show For: the specs a reminder is ticked for, in its menu; nothing ticked:
-- every spec. Your spec is the talent tree with the most points (the setup's own reading, SP.ShareSpecIndex;
-- below level 10 or on a tie, the spec picked in the setup); while it can't be told at all, every reminder
-- shows. Read once, again when your talents or spells change. A reminder not for your spec is as one turned
-- off on screen (the rows and the grid close up), and stays on in the settings. (Fields, not locals: this
-- file's main chunk is at Lua's 200-local limit.)
SP.ReadySpec = { keys = { "specElemental", "specEnhancement", "specRestoration" },
	byIndex = { [1] = "specRestoration", [2] = "specEnhancement", [3] = "specElemental" }, cur = false }
function SP:ReadyReminderMySpec()   -- your spec as Show For reads it: "specElemental" etc., or nil
	local s = SP.ReadySpec
	if s.cur == false then s.cur = s.byIndex[SP.ShareSpecIndex and SP.ShareSpecIndex() or 0] end
	return s.cur
end
function SP.ReadyReminderSpecOK(entry)
	local k = SP.ReadySpec.keys
	if not (IconOpt(entry, k[1]) or IconOpt(entry, k[2]) or IconOpt(entry, k[3])) then return true end
	local cur = SP:ReadyReminderMySpec()
	if not cur then return true end
	return IconOpt(entry, cur) == true
end
local function spellOn(entry) return SP.ReadyReminderOn(entry) and SP.ReadyReminderSpecOK(entry) end

-- The spell ID this client has for the entry (client data, not the spellbook).
local function clientSpellID(entry)
	if entry.clientID ~= nil then return entry.clientID or nil end
	-- SPCompat.SpellExists, not a name lookup: this client ships encrypted
	-- spell names, so GetSpellInfo returns nil for live spells such as
	-- Elemental Mastery 16166 and the entry would be written off as absent.
	for _, id in ipairs(entry.ids) do
		if SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(id) then entry.clientID = id; return id end
	end
	entry.clientID = false
	return nil
end

-- Usable on this client: exists in the data and has a real cooldown here.
-- (3.0.9.9) your race's ID, read once (it never changes in a session)
function SP:ReadyPlayerRace()
	if self.readyRaceID == nil then
		local _, _, id = UnitRace("player")
		self.readyRaceID = id
	end
	return self.readyRaceID
end
local function usable(entry)
	if entry.foreverOnly and not (SPCompat and SPCompat.FOREVER) then return false end   -- (3.0.9.14: Clearcasting)
	if entry.item or entry.byName then return true end   -- (3.0.9.24) a Custom Reminder's item, a buff added by name: no spell ID to ask about (SP.ReadyCustom, below)
	if entry.weaponSet then return true end   -- (A28) no spell: what you hold
	if entry.races and not entry.races[SP:ReadyPlayerRace() or 0] then return false end   -- (a racial: another race's)
	local id = clientSpellID(entry)
	if not id then return false end
	if entry.noCooldownIDs and entry.noCooldownIDs[id] then return false end
	return true
end
SP.ReadyReminderUsable = usable
-- (SP.ReadyReminderOn, above: the settings read its on / off as set; Show For only hides it on screen)

-- Does the player know the spell (any rank)? Cached until SPELLS_CHANGED.
local knownCache = {}
local function playerKnows(entry)
	if entry.weaponSet then return true end   -- (A28)
	if entry.item then return SP.ReadyCustom.HasItem(entry) end   -- (3.0.9.24) a Custom Reminder's item: while it's on you or in your bags (never kept)
	if entry.byName then return true end   -- (3.0.9.24) a buff added by name: whenever it's on you
	local c = knownCache[entry.key]
	if c ~= nil then return c end
	local id = clientSpellID(entry)
	local known = false
	if id and entry.custom then
		known = SP.ReadyCustom.Knows(entry)   -- (3.0.9.24) a Custom Reminder: a buff always; a spell, any rank of it
	elseif id and entry.proc then
		known = Buff.KnowsTalent(entry.proc) and true or false   -- (3.0.9.14, Clearcasting: its talent, Elemental Focus)
	elseif id and entry.stacks then
		known = Buff.KnowsTalent(entry.stacks) and true or false   -- (Maelstrom Weapon: a talent)
	elseif id and entry.shield then
		known = SP.ReadyShield.knows(1) or SP.ReadyShield.knows(2)   -- (3.0.9.17) either shield
	elseif id then
		known = SPCompat.KnowsSpellID(id)
	end
	knownCache[entry.key] = known
	return known
end

local GCD_MAX = 1.6   -- a "cooldown" this short is only the global cooldown

-- start, duration (plain numbers) for the highest known rank, or nil when unreadable.
local function ownCooldownOf(entry)
	local id = clientSpellID(entry)
	if not id then return nil end
	local name = SPCompat.SpellName(id)
	local start, duration = GetSpellCooldownC(name or id)
	if type(start) ~= "number" or type(duration) ~= "number" then return nil end
	return start, duration
end

-- Earth, Flame and Frost Shock share one cooldown (category 19 in the spell data).
-- WoW: Forever in combat: the compat model knows only the shock that was cast, so
-- the other two read ready while the shared cooldown runs. A shock with no run of
-- its own takes the family's. ownOnly: the game's own flags already say whether
-- this shock is cooling (they report the shared cooldown), so it keeps its own.
local IS_MAINLINE = (SPCompat.FOREVER)
-- Weapon Imbue: an imbue that is missing reads as ready (no cooldown); imbues on both hands
-- read as a cooldown that ends when the shorter one does (imbues run 60 min on WoW: Forever,
-- 30 on the Classic line). In a fight on WoW: Forever the game can hide the answer: then the
-- last one stands. The icon is the imbue on now, else the one last seen (kept in the saved
-- settings, so it is still right after a reload).
local IMBUE_MAX = IS_MAINLINE and 3600 or 1800
local imbueLast = { start = nil, duration = nil }
local function imbueCooldown()
	local read = (SPCompat and SPCompat.GetWeaponEnchantInfo) or GetWeaponEnchantInfo
	local hasMain, mainMs, _, mainID, hasOff, offMs, _, offID = read()
	if issecretvalue and (issecretvalue(hasMain) or issecretvalue(hasOff)) then return imbueLast.start, imbueLast.duration end
	-- (3.0.9.22) only a shaman imbue counts as on: a weightstone or an oil left on the weapon after the imbue faded
	-- kept the reminder away
	if SP.EnchantIsImbue then hasMain, hasOff = SP:EnchantIsImbue(hasMain, mainID), SP:EnchantIsImbue(hasOff, offID) end
	local map = SP.EnchantIDToImbue
	local idx = (hasMain and map and map[mainID]) or (hasOff and map and map[offID]) or nil
	if idx and SV().lastImbue ~= idx then SV().lastImbue = idx end
	local dual = SP.HasOffHandWeapon and SP:HasOffHandWeapon()
	if not (hasMain and (not dual or hasOff)) then
		imbueLast.start, imbueLast.duration = nil, nil
		return nil, nil
	end
	local left
	if type(mainMs) == "number" and not (issecretvalue and issecretvalue(mainMs)) then left = mainMs / 1000 end
	if dual and type(offMs) == "number" and not (issecretvalue and issecretvalue(offMs)) and (left == nil or offMs / 1000 < left) then left = offMs / 1000 end
	local duration = IMBUE_MAX
	if left == nil then left = duration elseif left > duration then duration = left end
	imbueLast.start, imbueLast.duration = GetTime() - (duration - left), duration
	return imbueLast.start, imbueLast.duration
end
-- the icon of the imbue on now, else the one last seen, else the one the imbue button would cast
local function imbueIcon()
	local idx = SV().lastImbue or (SP.DefaultImbueIndex and SP:DefaultImbueIndex()) or 1
	return (SP.WeaponIcons and SP.WeaponIcons[idx]) or 136024
end
-- (3.0.9.17) Shield: no shield on reads as ready (no cooldown); a shield on reads as a cooldown that ends when it
-- runs out. [1] Lightning Shield, [2] Water Shield (SP.ShieldAuraSets: every rank). In a fight on WoW: Forever the
-- game hides your buffs: casting a shield puts it up, and the word that it went (SP:ReadyShieldHook) takes it down;
-- otherwise the last answer stands until the game answers again. The icon is the shield last on (kept in the saved
-- settings, so it is still right after a reload). (A table, not locals: this file is at Lua's 200-local limit.)
SP.ReadyShield = { up = {}, exp = {}, dur = {}, tex = {}, count = {}, readAt = 0, wanted = false }
function SP.ReadyShield.sets()
	local S = SP.ReadyShield
	if not S.list then
		S.list = {}
		for w = 1, 2 do
			local set = SP.ShieldAuraSets and SP.ShieldAuraSets[w]
			local ids = set and set.ids or {}
			local map = {}
			for _, id in ipairs(ids) do map[id] = true end
			S.list[w] = { ids = ids, map = map }
		end
	end
	return S.list
end
-- does the player know this shield (any rank)?
function SP.ReadyShield.knows(w)
	for _, id in ipairs(SP.ReadyShield.sets()[w].ids) do
		if SPCompat.KnowsSpellID(id) then return true end
	end
	return false
end
-- may an empty answer be taken as "not on you"? (WoW: Forever hides your buffs in a fight, and a moment after it)
function SP.ReadyShield.readable()
	if not SPCompat.FOREVER then return true end
	if InCombatLockdown() then return false end
	return not (SPCompat.AurasUnreadable and SPCompat.AurasUnreadable())
end
-- true, duration, expirationTime, icon, charges: on you; false: not on you; nil: the game would not say
function SP.ReadyShield.find(b)
	local secret = issecretvalue or function() return false end
	local A = C_UnitAuras
	if A and A.GetPlayerAuraBySpellID then
		for _, id in ipairs(b.ids) do
			local ok, a = pcall(A.GetPlayerAuraBySpellID, id)
			if not ok or secret(a) then return nil end
			if type(a) == "table" then
				local tex = not secret(a.icon) and a.icon or nil
				local n = not secret(a.applications) and tonumber(a.applications) or nil
				if secret(a.duration) or secret(a.expirationTime) then return true, nil, nil, tex, n end
				return true, tonumber(a.duration) or 0, tonumber(a.expirationTime) or 0, tex, n
			end
		end
		return false
	end
	if not SPCompat.UnitBuff then return nil end
	for i = 1, 40 do
		local name, icon, count, _, dur, exp, _, _, _, spellID = SPCompat.UnitBuff("player", i)
		if not name then break end
		if secret(spellID) then return nil end
		if b.map[spellID] then
			local tex = not secret(icon) and icon or nil
			local n = not secret(count) and tonumber(count) or nil
			if secret(dur) or secret(exp) then return true, nil, nil, tex, n end
			return true, tonumber(dur) or 0, tonumber(exp) or 0, tex, n
		end
	end
	return false
end
function SP.ReadyShield.mark(w)
	if SV().lastShield ~= w then SV().lastShield = w end
end
-- the game's answer, at most every 0.4 s, only while it may be taken at its word
function SP.ReadyShield.read()
	local S = SP.ReadyShield
	local now = GetTime()
	if now - S.readAt < 0.4 or not S.readable() then return end
	S.readAt = now
	for w, b in ipairs(S.sets()) do
		local on, dur, exp, tex, n = S.find(b)
		if on ~= nil then
			S.up[w] = on
			S.count[w] = on and n or nil   -- (its charges, where the game says: Show: Always draws them)
			if tex then S.tex[w] = tex end   -- (the buff's own icon: the one shown from then on)
			if on then
				S.dur[w] = (dur and dur > 0) and dur or S.dur[w]
				S.exp[w] = (exp and exp > 0) and exp or nil
			else
				S.exp[w] = nil
			end
		end
	end
end
-- your own cast (told in a fight too): that shield is on for its whole length, the other one gone
function SP.ReadyShield.cast(spellID)
	if type(spellID) ~= "number" or (issecretvalue and issecretvalue(spellID)) then return end
	local S = SP.ReadyShield
	for w, b in ipairs(S.sets()) do
		if b.map[spellID] then
			local now = GetTime()
			S.up[w], S.exp[w] = true, now + (S.dur[w] or 600)
			S.up[3 - w], S.exp[3 - w], S.count[3 - w] = false, nil, nil
			S.readAt = now   -- (the buff may land a moment after the cast: no read before it can)
			S.mark(w)
			SP.readyWake = true
			return
		end
	end
end
-- start, duration of the shield on now; nil, nil while none is on
function SP.ReadyShield.cooldown()
	local S = SP.ReadyShield
	S.read()
	local now = GetTime()
	for w = 1, 2 do
		if S.up[w] then
			local exp, dur = S.exp[w], S.dur[w]
			if exp and exp <= now then
				S.up[w], S.exp[w] = false, nil   -- (ran out)
			else
				S.mark(w)
				if exp and dur and dur >= exp - now then return exp - dur, dur end
				if exp then return now, exp - now end
				return now, 3600   -- (on, no end known: it holds)
			end
		end
	end
	if S.up[1] == nil and S.up[2] == nil then return now, 3600 end   -- (no answer yet: says nothing it cannot know)
	return nil, nil
end
-- the icon of the shield on now, else the one last seen, else Lightning Shield (Water Shield when it is the only one known)
function SP.ReadyShield.icon()
	local w = SV().lastShield
	if w ~= 1 and w ~= 2 then w = (SP.ReadyShield.knows(2) and not SP.ReadyShield.knows(1)) and 2 or 1 end
	if SP.ReadyShield.tex[w] then return SP.ReadyShield.tex[w] end   -- (seen on you this session)
	for _, id in ipairs(SP.ReadyShield.sets()[w].ids) do
		if SPCompat.KnowsSpellID(id) then return GetSpellTextureC(id) or 136024 end
	end
	local first = SP.ReadyShield.sets()[w].ids[1]
	return first and GetSpellTextureC(first) or 136024
end
-- (3.0.9.24) the spell of the shield the icon shows (Show Keybind looks its key up by it)
function SP.ReadyShield.spell()
	local w = SV().lastShield
	if w ~= 1 and w ~= 2 then w = (SP.ReadyShield.knows(2) and not SP.ReadyShield.knows(1)) and 2 or 1 end
	for _, id in ipairs(SP.ReadyShield.sets()[w].ids) do
		if SPCompat.KnowsSpellID(id) then return id end
	end
	return SP.ReadyShield.sets()[w].ids[1]
end
-- ShamanPower_ShieldCharges' Cooldown Manager hook (WoW: Forever): a shield went (up false) or came (up true), in a fight too
function SP:ReadyShieldHook(w, up)
	local S = SP.ReadyShield
	if w ~= 1 and w ~= 2 then return end
	S.up[w] = up and true or false
	if up then
		local now = GetTime()
		if not (S.exp[w] and S.exp[w] > now) then S.exp[w] = now + (S.dur[w] or 600) end
		S.mark(w)
	else
		S.exp[w] = nil
	end
	SP.readyWake = true
end
-- is the Shield reminder in use (ShamanPower_ShieldCharges then keeps that hook bound, and offers its one setup)
function SP:ReadyShieldWanted() return SP.ReadyShield.wanted == true end
function SP.ReadyShield.setWanted(on)
	on = on and true or false
	if SP.ReadyShield.wanted == on then return end
	SP.ReadyShield.wanted = on
	if SP.ShieldGoneBindQueue then SP:ShieldGoneBindQueue() end
end
-- (A116) Show: Always: the icon stays while a shield is on you too, its charges on it (ShamanPower_ReadyShield.lua)
function SP.ReadyShield.always(entry) return IconOpt(entry, "shieldShow") == "always" end
-- the charges of the shield on you, as the game last said (nil: none on you, or not said)
function SP.ReadyShield.charges()
	local S = SP.ReadyShield
	for w = 1, 2 do
		if S.up[w] then return S.count[w] end
	end
	return nil
end
local SHOCK_FAMILY = { "earthshock", "flameshock", "frostshock" }
local isShock = { earthshock = true, flameshock = true, frostshock = true }
local function cooldownOf(entry, ownOnly)
	if entry.stacks then return nil, nil end   -- (Maelstrom Weapon: stacks, no cooldown)
	if entry.proc then return nil, nil end     -- (3.0.9.14, Clearcasting: a buff, no cooldown)
	if entry.item then return SP.ReadyCustom.ItemCooldown(entry) end   -- (3.0.9.24) a Custom Reminder's item
	if entry.imbue then return imbueCooldown() end
	if entry.shield then return SP.ReadyShield.cooldown() end   -- (3.0.9.17)
	if entry.weaponSet then return 0, 0 end   -- (A28) always ready: always on screen
	if entry.combo then
		-- Shocks: the family's cooldown (the latest end among the shocks known)
		local bs, bd
		for _, key in ipairs(SHOCK_FAMILY) do
			local e = catalogByKey[key]
			if e then
				local s, d = ownCooldownOf(e)
				if s and d and d > GCD_MAX and (not bd or s + d > bs + bd) then bs, bd = s, d end
			end
		end
		return bs, bd
	end
	local start, duration = ownCooldownOf(entry)
	if IS_MAINLINE and not ownOnly and isShock[entry.key] and not (duration and duration > GCD_MAX) then
		for _, key in ipairs(SHOCK_FAMILY) do
			local other = catalogByKey[key]
			if other and other ~= entry then
				local s, d = ownCooldownOf(other)
				if s and d and d > GCD_MAX and not (duration and duration > GCD_MAX and start + duration >= s + d) then
					start, duration = s, d
				end
			end
		end
	end
	return start, duration
end

-- ---------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------
-- the row / column Reset Positions lays out: the single spells only (Shocks
-- is placed from Earth Shock, below), so adding it moved nobody's icons. Each
-- spot is as wide as that icon's own Icon Size, so a bigger one never overlaps
-- its neighbors (every icon at the page's size: the same spots as before).
-- ---------------------------------------------------------------------------
-- The icons' order, and the Rows placement (3.0.8). One table holds the state: the
-- file is close to Lua's limit on locals.
--   sv.order: the keys in the order the settings page shows them (drag a spell there
--   to change it, in every placement): the grid fills in that order, Reset Position
--   lays Free out in it. A spell not in it goes after them, in the catalog's order
--   (a spell new to an update).
--   sv.rows: Rows placement, the rows you build: { name, spells = { key, ... },
--   spacing, direction = "row" | "column", pos }. A spell on no row stays off screen.
-- ---------------------------------------------------------------------------
local R = { anchors = {}, gen = 0, orderIndex = {}, orderGen = 0, orderBuilt = -1, list = {} }
local function rankOf(entry)
	if R.orderBuilt ~= R.orderGen then
		wipe(R.orderIndex)
		local list = SV().order
		if type(list) == "table" then for n, key in ipairs(list) do R.orderIndex[key] = n end end
		R.orderBuilt = R.orderGen
	end
	return R.orderIndex[entry.key] or (10000 + (entry.order or 0))
end
local function rankBefore(a, b) return rankOf(a) < rankOf(b) end
-- (3.0.9.2) Maelstrom Weapon's Wings and Fill are three icons wide: a spot of their own, never
-- in the grid or on a row (Free placement keeps them as any icon)
function R.own(entry) return entry ~= nil and entry.stacks ~= nil and SP.ReadyStacks ~= nil and SP.ReadyStacks.Wide(entry) end
local function rowsOn() return SV().arrange == "rows" end
local function freeOn() local a = SV().arrange; return a == nil or a == "free" end
local function rowsList()
	local sv = SV()
	if type(sv.rows) ~= "table" then
		-- (3.0.9.24) a new player starts in Rows with no rows yet: one row of the spells that are on, as the
		-- first switch to Rows builds it (a spell not learned yet takes its place once learned)
		if sv.arrange == "rows" then R.buildRows("free") else sv.rows = {} end
	end
	return sv.rows
end
local function rowOf(key)
	for i, r in ipairs(rowsList()) do
		for j, k in ipairs(r.spells) do if k == key then return i, j end end
	end
end
-- on screen at all: in Rows placement only a spell on a row is
-- (3.0.9.2) Rows placement: Wings / Fill / Charge Bar Only dragged down to Not On A Row are off your
-- screen (sv.ownOff[key]); dragged back up, or a click there, they're on their own spot again
function R.ownOff(entry)
	local o = rowsOn() and SV().ownOff
	return type(o) == "table" and o[entry.key] == true or false
end
local function placed(entry)
	if not rowsOn() then return true end
	-- (3.0.9.24) Wings / Fill: its own spot alone decides (a row it was on before it went wide doesn't keep it up)
	if R.own(entry) then return not R.ownOff(entry) end
	return rowOf(entry.key) ~= nil
end

local function defaultPos(entry)
	local sv = SV()
	if R.own(entry) then return { point = "CENTER", x = 0, y = -70 } end   -- (above the default row)
	local gap = sv.spacing or 8
	if entry.combo then
		-- Earth Shock's spot when its own reminder is off (the three singles hidden),
		-- else one step before it (half of each icon, and the gap)
		local es = catalogByKey.earthshock
		local p = sv.positions.earthshock or defaultPos(es)
		local x, y = p.x or 0, p.y or 0
		local v = sv.spells.earthshock
		if v == nil then v = es.def end
		if v then
			local step = ((IconOpt(es, "iconSize") or 48) + (IconOpt(entry, "iconSize") or 48)) / 2 + gap
			if sv.layout == "column" then y = y + step else x = x - step end
		end
		return { point = p.point or "CENTER", x = x, y = y }
	end
	if entry.custom then
		-- (3.0.9.24) a Custom Reminder: a short row of its own under the racials' (centered), so every spell's
		-- spot is as it was
		local width, before = -gap, 0
		for _, e in ipairs(SP.ReadyReminderSpells) do
			if e.custom then
				local cell = (IconOpt(e, "iconSize") or 48) + gap
				width = width + cell
				if rankOf(e) < rankOf(entry) then before = before + cell end
			end
		end
		local size = IconOpt(entry, "iconSize") or 48
		local off, step = before + size / 2 - width / 2, size + gap
		if sv.layout == "column" then return { point = "CENTER", x = 260 + 2 * step, y = -off } end
		return { point = "CENTER", x = off, y = -140 - 2 * step }
	end
	if entry.totem then
		-- (3.0.9.26) a totem: a row of its own under the Custom Reminders' (the totems you know, centered), so every
		-- other spot is as it was
		local width, before = -gap, 0
		for _, e in ipairs(SP.ReadyReminderSpells) do
			if e.totem and usable(e) and playerKnows(e) then
				local cell = (IconOpt(e, "iconSize") or 48) + gap
				width = width + cell
				if rankOf(e) < rankOf(entry) then before = before + cell end
			end
		end
		local size = IconOpt(entry, "iconSize") or 48
		local off, step = before + size / 2 - width / 2, size + gap
		if sv.layout == "column" then return { point = "CENTER", x = 260 + 3 * step, y = -off } end
		return { point = "CENTER", x = off, y = -140 - 3 * step }
	end
	if entry.races then
		-- (3.0.9.9) a racial: a short row of its own under the spells' (only your race's racials,
		-- centered), so every spell's spot is as it was
		local width, before = -gap, 0
		for _, e in ipairs(SP.ReadyReminderSpells) do
			if e.races and usable(e) then
				local cell = (IconOpt(e, "iconSize") or 48) + gap
				width = width + cell
				if rankOf(e) < rankOf(entry) then before = before + cell end
			end
		end
		local size = IconOpt(entry, "iconSize") or 48
		local off, step = before + size / 2 - width / 2, size + gap
		if sv.layout == "column" then return { point = "CENTER", x = 260 + step, y = -off } end
		return { point = "CENTER", x = off, y = -140 - step }
	end
	if entry.proc or entry.shield or entry.besideShield then
		-- (3.0.9.14) Clearcasting: just past the end of the spells' row, so every spell's spot is as it was;
		-- (3.0.9.17) Shield: just before its start; (3.0.9.24, Miska's PR) Totemic Recall: one step past Shield
		local width = -gap
		for _, e in ipairs(SP.ReadyReminderSpells) do
			if not (e.combo or e.races or e.proc or e.shield or e.besideShield or e.custom or e.totem) then width = width + (IconOpt(e, "iconSize") or 48) + gap end
		end
		local past = width / 2 + gap + (IconOpt(entry, "iconSize") or 48) / 2
		if entry.besideShield then past = past + (IconOpt(catalogByKey.shield, "iconSize") or 48) + gap end
		if entry.shield or entry.besideShield then past = -past end
		if sv.layout == "column" then return { point = "CENTER", x = 260, y = -past } end
		return { point = "CENTER", x = past, y = -140 }
	end
	local total, before = -gap, 0
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if not (e.combo or e.races or e.proc or e.shield or e.besideShield or e.custom or e.totem) then   -- (3.0.9.26: a totem's row is its own)
			local cell = (IconOpt(e, "iconSize") or 48) + gap
			total = total + cell
			if rankOf(e) < rankOf(entry) then before = before + cell end
		end
	end
	local off = before + (IconOpt(entry, "iconSize") or 48) / 2 - total / 2   -- its center, the row centered
	if sv.layout == "column" then return { point = "CENTER", x = 260, y = -off } end
	return { point = "CENTER", x = off, y = -140 }
end

local function savePos(frame)
	local point, _, _, x, y = frame:GetPoint()
	SV().positions[frame.entry.key] = { point = point, x = x, y = y }
end

-- ---------------------------------------------------------------------------
-- Grid placement: the icons sit in one block that moves as a whole, and the
-- ones on screen fill its slots in the order they appeared, so no hole is left
-- where a hidden spell would be. Free placement (the default) keeps a spot per
-- icon. The icons stay parented to UIParent (only anchored to the block), so
-- the settings preview can still borrow them one by one.
-- ---------------------------------------------------------------------------
local gridAnchor
local gridSeq = 0      -- counts appearances: a lower number came on screen first
local gridList = {}    -- reused each pass
local gridByCatalog = false
-- Most passes nobody appears or leaves: the layout then only notices that and
-- stops. gridDirty (a setting changed, an icon was re-anchored) or a change in
-- who is on screen or in the grid's settings (gridKey) sorts and places again.
local gridDirty = true
local gridKey = {}

local function gridOn() return SV().arrange == "grid" end

-- the corner (or edge middle) the grid grows from: it stays put when the grid grows or shrinks
local function gridOrigin(sv)
	local v = (sv.gridGrow == "up") and "BOTTOM" or "TOP"
	local h = sv.gridAlign == "left" and "LEFT" or sv.gridAlign == "right" and "RIGHT" or ""
	return v .. h
end

local function saveGridPos()
	local a, sv = gridAnchor, SV()
	if not a then return end
	local point = gridOrigin(sv)
	-- still hanging off its origin on UIParent (Unlock UI's box shifts it that way):
	-- read the offsets, as the screen spot can lag straight after a SetPoint
	if a:GetNumPoints() == 1 then
		local p, rel, relP, x, y = a:GetPoint(1)
		if p == point and relP == point and rel == UIParent then sv.gridPos = { point = point, x = x, y = y }; return end
	end
	if not a:GetLeft() then return end
	local pw, ph = UIParent:GetWidth(), UIParent:GetHeight()
	local x, y
	if point:find("LEFT") then x = a:GetLeft()
	elseif point:find("RIGHT") then x = a:GetRight() - pw
	else x = (a:GetLeft() + a:GetRight()) / 2 - pw / 2 end
	if point:find("TOP") then y = a:GetTop() - ph else y = a:GetBottom() end
	sv.gridPos = { point = point, x = x, y = y }
end

local function applyGridPos()
	local sv = SV()
	-- by default the first row sits where the default row of icons does
	local p = sv.gridPos or { point = "TOP", x = 0, y = -140 + (sv.iconSize or 48) / 2 }
	gridAnchor:ClearAllPoints()
	gridAnchor:SetPoint(p.point or "TOP", UIParent, p.point or "TOP", p.x or 0, p.y or 0)
end

local function ensureGridAnchor()
	if gridAnchor then return gridAnchor end
	local a = CreateFrame("Frame", "ShamanPowerReadyGrid", UIParent)
	a:SetSize(48, 48); a:SetMovable(true); a:SetClampedToScreen(true)
	a.spMoverLabel = "Ready Reminders"   -- Unlock UI's box
	-- Unlock UI's box and a dragged icon both end here: record where the block is now
	a:SetScript("OnMouseUp", function(self)
		if self.isMoving then self:StopMovingOrSizing(); self.isMoving = false; saveGridPos(); applyGridPos() end
	end)
	-- (3.0.9.14, a CurseForge report) the game switches a frame's mouse on with that script: this invisible
	-- holder under the first icon then took clicks and hovering with Click Through on, and the camera would not
	-- turn over it. It never needs the mouse: drags start on the icons, and Unlock UI runs the script itself.
	a:EnableMouse(false)
	gridAnchor = a
	applyGridPos()
	return a
end

-- the icons still on screen but invisible (a cooldown curve holds them at
-- alpha 0) go after the visible ones, so they never leave a hole
-- (3.0.8: the grid fills in the Spells row's order, the one you drag on the settings page;
-- before, in the order the icons came on screen)
-- (3.0.9.26, A11) a totem on screen with its Time Left Below The Icon: every other name on that row (or grid line) goes
-- under the number's line, so no name runs into the number. Only then: a spell's own Countdown Position is as it was.
-- R.labelSpot says where a name sits by its own look, as UpdateReadyReminderAppearance (and Maelstrom Weapon's Charge
-- Bar look, ShamanPower_ReadyStacks.lua S.Appearance) put it: under its own number ("count", y) or under the icon
-- ("frame", y). Keep them alike.
function R.labelSpot(f)
	local e = f.entry
	local tp = f.countPlace or "center"
	local namesOn = f.label:IsShown()
	local barStyle = IconOpt(e, "barStyle")
	local bh = IconOpt(e, "barHeight") or 4
	local rel, y = "frame", -3
	if tp == "below" then rel, y = "count", -1 end
	if barStyle == "above" and namesOn then rel, y = "frame", -3 end
	if (e.proc or e.totem) and barStyle == "below" and namesOn and not (e.totem and tp == "below") then rel, y = "frame", -(bh + 4) end
	if e.totem and tp == "below" and namesOn then rel, y = "count", -1 end
	local S = SP.ReadyStacks
	if e.stacks and S and S.Look and S.Look(e) == "bar" then
		rel, y = "frame", -(math.max(4, math.floor((IconOpt(e, "iconSize") or 48) * 0.16 + 0.5)) + 6)
	end
	return rel, y
end
function R.labelHome(f)
	local rel, y = R.labelSpot(f)
	f.label:ClearAllPoints()
	if rel == "count" then f.label:SetPoint("TOP", f.count, "BOTTOM", 0, y) else f.label:SetPoint("TOP", f, "BOTTOM", 0, y) end
end
-- the number's height under a frame whose number sits Below The Icon (0: none there)
function R.belowHeight(f)
	local _, size = f.count:GetFont()   -- (the size we set: never a hidden value)
	local h = (tonumber(size) or 12) + 2
	local e = f.entry
	if e.totem and IconOpt(e, "barStyle") == "below" then h = h + (IconOpt(e, "barHeight") or 4) + 2 end
	return h
end
-- list[first..last]: one line of icons. The room its names and numbers need under the line, beyond today's: 0 unless a
-- shown totem on it has its Time Left Below The Icon (then the tallest Below number on the line, a spell's countdown
-- below too). off: never (a column)
function R.lineDrop(list, first, last, off)
	if off then return 0 end
	local totemBelow = false
	for i = first, last do
		local f = list[i]
		local e = f.entry
		if f.gridVis and e.totem and IconOpt(e, "totemTime") ~= false and IconOpt(e, "textPosition") == "below" then totemBelow = true break end
	end
	if not totemBelow then return 0 end
	local drop = 0
	for i = first, last do
		local f = list[i]
		local e = f.entry
		local below = f.countPlace == "below"
			and ((e.totem and IconOpt(e, "totemTime") ~= false) or (not e.totem and IconOpt(e, "showCountdown") ~= false))
		if f.gridVis and below then
			local h = R.belowHeight(f)
			if h > drop then drop = h end
		end
	end
	return drop
end
-- the line's names under that room (a name under its own number stays there), or back where their own look puts them
function R.namesDrop(list, first, last, drop)
	for i = first, last do
		local f = list[i]
		local want
		if drop > 0 and f.label:IsShown() then
			local rel, y = R.labelSpot(f)
			if rel ~= "count" then want = math.max(drop + 1, -y) end   -- (never shallower than its own spot)
		end
		if f.labelDrop ~= want then
			f.labelDrop = want
			if want then f.label:ClearAllPoints(); f.label:SetPoint("TOP", f, "BOTTOM", 0, -want)
			else R.labelHome(f) end
		end
	end
end
-- the room the next line (or the row stacked under it) moves down by: the drop, and with names on the line their height
-- too, so a dropped name never sits on the next line's icons (0 with no drop: today's spacing)
function R.lineRoom(list, first, last, drop)
	if drop <= 0 then return 0 end
	local nh = 0
	for i = first, last do
		local f = list[i]
		if f.gridVis and f.label:IsShown() then
			local _, size = f.label:GetFont()   -- (the size we set)
			local h = (tonumber(size) or 11) + 2
			if h > nh then nh = h end
		end
	end
	return drop + nh
end
R.rowDrop = {}   -- [row index] = its line's room (Rows: the rows stacked by default under it move down by it)
SP.ReadyNameSpot = function(f) return R.labelSpot(f) end   -- (the test round reaches it here)
local function gridBefore(p, q)
	if p.gridVis ~= q.gridVis then return p.gridVis end
	return rankBefore(p.entry, q.entry)
end

-- byCatalog: every icon at once, in the list's order (Unlock Positions)
local function layoutGrid(byCatalog)
	local sv = SV()   -- once: SV() walks the defaults on every call, and this runs every pass
	if sv.arrange ~= "grid" then return end
	local a = ensureGridAnchor()
	local spells = sv.spells
	byCatalog = byCatalog and true or false
	local changed = gridDirty or byCatalog ~= gridByCatalog
	wipe(gridList)
	local enabled, nVis, biggest = 0, 0, 0
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		local own = R.own(entry)   -- (its own spot)
		local on = spells[entry.key]   -- spellOn(), without its SV() call
		if on == nil then on = entry.def end
		if on and usable(entry) and not own and SP.ReadyReminderSpecOK(entry) then
			enabled = enabled + 1
			local sz = IconOpt(entry, "iconSize") or 48
			if sz > biggest then biggest = sz end
		end
		local f = frames[entry.key]
		if f and not own then
			local mode = IconOpt(entry, "mode") or "ready"
			local inList = f:IsShown() and f:GetParent() == UIParent   -- not while the settings preview has it
			local vis = false
			if inList then
				if byCatalog or mode == "always" or f.moveRecommended then vis = true
				elseif mode == "ready" then vis = (f.gridReady or f.realDone == true or f.gridEarly) and true or false   -- realDone: the curve has lit it; gridEarly: Show Early
				else vis = not f.gridReady and not f.realDone end                                         -- "cooldown": the curve has hidden it
				if vis and not f.gridVis then gridSeq = gridSeq + 1; f.gridSeq = gridSeq end
				if vis then nVis = nVis + 1 end
				gridList[#gridList + 1] = f
			end
			if vis ~= (f.gridVis or false) or inList ~= (f.gridIn or false) then changed = true end
			f.gridVis, f.gridIn = vis, inList
		end
	end

	-- the cell of the biggest icon: every icon the page's Icon Size = today's grid exactly
	local size, gap, perRow = biggest > 0 and biggest or (sv.iconSize or 48), sv.spacing or 8, sv.gridColumns or 6
	local grow, align = sv.gridGrow or "down", sv.gridAlign or "center"
	local k = gridKey
	if k.enabled ~= enabled or k.size ~= size or k.gap ~= gap or k.perRow ~= perRow or k.grow ~= grow or k.align ~= align
		or k.gen ~= optGen then   -- an icon's own Icon Size
		changed = true
		k.enabled, k.size, k.gap, k.perRow, k.grow, k.align, k.gen = enabled, size, gap, perRow, grow, align, optGen
	end
	if not changed then return end   -- the usual pass: nothing to move
	gridDirty = false
	gridByCatalog = byCatalog
	table.sort(gridList, gridBefore)

	-- the block is sized for every enabled icon, so its box in Unlock UI holds them all
	local cell = size + gap
	local n = math.max(enabled, 1)
	local cols = math.max(1, math.min(perRow, n))
	local rows = math.ceil(n / cols)
	local W, H = cols * cell - gap, rows * cell - gap
	-- (3.0.9.26) a line with a totem's number Below The Icon needs room under it for the number and its names: the
	-- lines after it move by that much, and the block grows by it (0 everywhere else: today's grid exactly)
	local drops, rooms = R.gridDrops or {}, R.gridRooms or {}
	R.gridDrops, R.gridRooms = drops, rooms
	wipe(drops); wipe(rooms)
	for first = 1, #gridList, cols do
		local last = math.min(#gridList, first + cols - 1)
		local d = R.lineDrop(gridList, first, last)
		drops[#drops + 1] = d
		rooms[#rooms + 1] = R.lineRoom(gridList, first, last, d)
		H = H + rooms[#rooms]
	end
	-- Grow or Align changed: keep the block where it is, measured from its new origin
	if (sv.gridPos and sv.gridPos.point or "TOP") ~= gridOrigin(sv) then saveGridPos(); applyGridPos() end
	if a.gridW ~= W or a.gridH ~= H then a:SetSize(W, H); a.gridW, a.gridH = W, H end

	-- Row by row: a row is as tall as its tallest icon on screen, each icon sits in
	-- the middle of its row's height, and Align Rows places the row's icons on screen
	-- (the rest trail after them). Rows stack down from the block's top, or up from
	-- its bottom.
	local up = grow == "up"
	local count = #gridList
	local rowTop = 0   -- down: this row's top under the block's top; up: its bottom over the block's bottom
	local line = 0
	for first = 1, count, cols do
		local last = math.min(count, first + cols - 1)
		line = line + 1
		local d, room = drops[line] or 0, rooms[line] or 0
		if up then rowTop = rowTop + room end   -- (growing up: its room sits under it, before it)
		local inRow = math.min(cols, nVis - (first - 1))   -- icons on screen in this row
		local rowW, rowH = 0, 0
		if inRow > 0 then
			for i = first, first + inRow - 1 do
				local sz = IconOpt(gridList[i].entry, "iconSize") or 48
				rowW = rowW + sz + gap
				if sz > rowH then rowH = sz end
			end
			rowW = rowW - gap
		else
			rowW = W   -- none on screen: they sit from the left, as a full row would
			for i = first, last do
				local sz = IconOpt(gridList[i].entry, "iconSize") or 48
				if sz > rowH then rowH = sz end
			end
		end
		local x = align == "left" and 0 or align == "right" and (W - rowW) or (W - rowW) / 2
		for i = first, last do
			local f = gridList[i]
			local sz = IconOpt(f.entry, "iconSize") or 48
			local y = -rowTop - (rowH - sz) / 2
			if up then y = -(H - rowTop - rowH) - (rowH - sz) / 2 end
			if f.gridX ~= x or f.gridY ~= y or f.gridAnchored ~= a then
				f:ClearAllPoints(); f:SetPoint("TOPLEFT", a, "TOPLEFT", x, y)
				f.gridX, f.gridY, f.gridAnchored = x, y, a
			end
			x = x + sz + gap
		end
		R.namesDrop(gridList, first, last, d)   -- (3.0.9.26) a totem's number Below The Icon on this line
		rowTop = rowTop + rowH + gap
		if not up then rowTop = rowTop + room end   -- (growing down: the next line starts under its room)
	end
end

-- ---------------------------------------------------------------------------
-- Rows placement: each row is a block of its own (as the grid is one block), the
-- icons on it in the row's order, its spacing apart, running right (a row) or down
-- (a column). Each row's block is its own box in Unlock UI.
-- ---------------------------------------------------------------------------
-- (3.0.9.20, Abaddon on Discord 11-21: "the CD reminder row will grow sideways when it should be anchored to the center
-- and expand accordingly") Each row's Anchor (its right-click menu): the end that stays where the row was put while its
-- icons come and go: "start" (left; a column's top), "center" (it grows both ways from its middle), "end" (right; a
-- column's bottom). The row's spot is saved by that point, so its box grows away from it. Unset: as always (by its top
-- left once moved; a row never moved sits by the top middle of the screen).
function R.rowGrow(r)
	local g = r and r.grow
	if g == "start" or g == "center" or g == "end" then return g end
	return (r and r.pos) and "start" or "center"
end
function R.saveRowPos(i)
	local a, r = R.anchors[i], rowsList()[i]
	if not (a and r and a:GetLeft()) then return end
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local col = r.direction == "column"
	if r.grow == "center" then
		if col then r.pos = { point = "LEFT", x = a:GetLeft(), y = (a:GetTop() + a:GetBottom()) / 2 - H / 2 }
		else r.pos = { point = "TOP", x = (a:GetLeft() + a:GetRight()) / 2 - W / 2, y = a:GetTop() - H } end
	elseif r.grow == "end" then
		if col then r.pos = { point = "BOTTOMLEFT", x = a:GetLeft(), y = a:GetBottom() }
		else r.pos = { point = "TOPRIGHT", x = a:GetRight() - W, y = a:GetTop() - H } end
	else
		r.pos = { point = "TOPLEFT", x = a:GetLeft(), y = a:GetTop() - H }
	end
end
function R.applyRowPos(i)
	local a, r = R.anchors[i], rowsList()[i]
	if not (a and r) then return end
	a:ClearAllPoints()
	local p = r.pos
	if p then
		a:SetPoint(p.point or "TOPLEFT", UIParent, p.point or "TOPLEFT", p.x or 0, p.y or 0)
	else
		-- by default the rows stack where the default row of icons sits, one under the other
		local size = SV().iconSize or 48
		-- (3.0.9.26) a row stacked above by default with a totem's number Below The Icon: down by its room (0: as always)
		local below = 0
		local rows = rowsList()
		for j = 1, i - 1 do if rows[j] and not rows[j].pos then below = below + (R.rowDrop[j] or 0) end end
		a:SetPoint("TOP", UIParent, "TOP", 0, -140 + size / 2 - (i - 1) * (size + 12) - below)
	end
end
function R.ensureRowAnchor(i)
	local a = R.anchors[i]
	if a then return a end
	a = CreateFrame("Frame", "ShamanPowerReadyRow" .. i, UIParent)
	a:SetSize(48, 48); a:SetMovable(true); a:SetClampedToScreen(true)
	a.spRowIndex = i
	-- Unlock UI's box and a dragged icon both end here: record where the row is now
	a:SetScript("OnMouseUp", function(self)
		if self.isMoving then self:StopMovingOrSizing(); self.isMoving = false; R.saveRowPos(i); R.applyRowPos(i) end
	end)
	-- (3.0.9.14, a CurseForge report) the game switches a frame's mouse on with that script: this invisible
	-- holder under the first icon then took clicks and hovering with Click Through on, and the camera would not
	-- turn over it. It never needs the mouse: drags start on the icons, and Unlock UI runs the script itself.
	a:EnableMouse(false)
	R.anchors[i] = a
	R.applyRowPos(i)
	return a
end
-- a row's icons: the ones on screen first, each run in the row's order (no hole where a
-- hidden spell would be, as in the grid)
function R.rowBefore(p, q)
	if p.gridVis ~= q.gridVis then return p.gridVis end
	return p.rowAt < q.rowAt
end
local function layoutRows(byCatalog)
	local sv = SV()
	if sv.arrange ~= "rows" then return end
	local rows = rowsList()
	byCatalog = byCatalog and true or false
	local changed = gridDirty or byCatalog ~= gridByCatalog
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		local f = frames[entry.key]
		if f and not R.own(entry) then
			local mode = IconOpt(entry, "mode") or "ready"
			local inList = f:IsShown() and f:GetParent() == UIParent   -- not while the settings preview has it
			local vis = false
			if inList then
				if byCatalog or mode == "always" or f.moveRecommended then vis = true
				elseif mode == "ready" then vis = (f.gridReady or f.realDone == true or f.gridEarly) and true or false
				else vis = not f.gridReady and not f.realDone end
			end
			if vis ~= (f.gridVis or false) or inList ~= (f.gridIn or false) then changed = true end
			f.gridVis, f.gridIn = vis, inList
		end
	end
	local k = gridKey
	if k.rowsGen ~= R.gen or k.gen ~= optGen or k.mode ~= "rows" then
		changed = true
		k.rowsGen, k.gen, k.mode = R.gen, optGen, "rows"
	end
	if not changed then return end   -- the usual pass: nothing to move
	gridDirty = false
	gridByCatalog = byCatalog
	local list = R.list
	local dropsMoved = false   -- (3.0.9.26: a row's room for a totem's number below changed)
	for i, r in ipairs(rows) do
		local a = R.ensureRowAnchor(i)
		a.spMoverLabel = r.name or ("Row " .. i)
		local gap, column = tonumber(r.spacing) or 8, r.direction == "column"
		wipe(list)
		for j, key in ipairs(r.spells) do
			local f = frames[key]
			if f and f.gridIn and not R.own(f.entry) then f.rowAt = j; list[#list + 1] = f end
		end
		table.sort(list, R.rowBefore)
		local x, y, W, H, nVis = 0, 0, 0, 0, 0
		for _, f in ipairs(list) do
			local sz = IconOpt(f.entry, "iconSize") or 48
			if f.gridX ~= x or f.gridY ~= -y or f.gridAnchored ~= a then
				f:ClearAllPoints(); f:SetPoint("TOPLEFT", a, "TOPLEFT", x, -y)
				f.gridX, f.gridY, f.gridAnchored = x, -y, a
			end
			if f.gridVis then
				nVis = nVis + 1
				if column then W = math.max(W, sz); H = y + sz else H = math.max(H, sz); W = x + sz end
			end
			if column then y = y + sz + gap else x = x + sz + gap end
		end
		-- (3.0.9.26) a totem's number Below The Icon on this row (a column: none): its names under it, its box taller,
		-- and the rows stacked by default under it moved down by that much (below)
		local d = R.lineDrop(list, 1, #list, column)
		R.namesDrop(list, 1, #list, d)
		local room = R.lineRoom(list, 1, #list, d)
		if nVis == 0 then W, H = sv.iconSize or 48, sv.iconSize or 48 end   -- (an empty row keeps a box)
		if room > 0 and nVis > 0 then H = H + room end
		if (R.rowDrop[i] or 0) ~= room then R.rowDrop[i] = room; dropsMoved = true end
		if a.gridW ~= W or a.gridH ~= H then a:SetSize(W, H); a.gridW, a.gridH = W, H end
		a:Show()
	end
	for i = #rows + 1, #R.rowDrop do R.rowDrop[i] = nil end
	if dropsMoved then
		for i, r in ipairs(rows) do if not r.pos and R.anchors[i] and not R.anchors[i].isMoving then R.applyRowPos(i) end end
	end
	for i = #rows + 1, #R.anchors do R.anchors[i]:Hide() end
end
-- a row or the order changed (the settings page): laid out again, the page told
function R.changed()
	R.gen = R.gen + 1
	gridDirty = true
	settingsChanged()
	SP:UpdateAllReadyReminderAppearance()
	SP:UpdateReadyReminders()
end
-- the first switch to Rows: from the grid, each of its lines becomes a row; from Free,
-- one row of the spells shown; always in the page's order, with the page's spacing
function R.buildRows(prev)
	local sv, rows, shown = SV(), {}, {}
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		if spellOn(entry) and usable(entry) then shown[#shown + 1] = entry end
	end
	table.sort(shown, rankBefore)
	local per = (prev == "grid") and (sv.gridColumns or 6) or #shown
	if per < 1 then per = 1 end
	local row
	for i, entry in ipairs(shown) do
		if (i - 1) % per == 0 then
			row = { name = "Row " .. (#rows + 1), spells = {}, spacing = sv.spacing or 8, direction = "row" }
			rows[#rows + 1] = row
		end
		row.spells[#row.spells + 1] = entry.key
	end
	if #rows == 0 then rows[1] = { name = "Row 1", spells = {}, spacing = sv.spacing or 8, direction = "row" } end
	sv.rows = rows
end

-- ---- for the settings page (ShamanPower_Config ReadyIcons.lua)
function SP:ReadyRowsOn() return rowsOn() end
function SP:ReadyRows() return rowsList() end
function SP:ReadyRowOf(key) return rowOf(key) end
function SP:ReadyRowAdd()
	local rows = rowsList()
	rows[#rows + 1] = { name = "Row " .. (#rows + 1), spells = {}, spacing = SV().spacing or 8, direction = "row" }
	R.changed()
	return #rows
end
function SP:ReadyRowDelete(i)
	local rows = rowsList()
	if not rows[i] then return end
	table.remove(rows, i)
	for j = i, #R.anchors do   -- the rows after it move up one block
		if R.anchors[j] then R.anchors[j]:Hide(); R.applyRowPos(j) end
	end
	for _, f in pairs(frames) do f.gridAnchored = nil end   -- every icon finds its row again
	R.changed()
end
function SP:ReadyOwnOff(key)
	local e = catalogByKey[key]
	return e ~= nil and R.ownOff(e)
end
function SP:ReadySetOwnOff(key, off)
	local sv = SV()
	if off then
		if type(sv.ownOff) ~= "table" then sv.ownOff = {} end
		sv.ownOff[key] = true
	elseif type(sv.ownOff) == "table" then
		sv.ownOff[key] = nil
		if next(sv.ownOff) == nil then sv.ownOff = nil end
	end
	R.changed()
end
function SP:ReadyRowRemove(key)
	local i, j = rowOf(key)
	if not i then return end
	table.remove(rowsList()[i].spells, j)
	R.changed()
end
-- the spell onto row i (nil: the last row) at place `at` (nil: its end), from wherever it was
function SP:ReadyRowPlace(key, i, at)
	local rows = rowsList()
	if #rows == 0 then rows[1] = { name = "Row 1", spells = {}, spacing = SV().spacing or 8, direction = "row" } end
	local target = rows[i] or rows[#rows]
	local oi, oj = rowOf(key)
	if oi then
		table.remove(rows[oi].spells, oj)   -- (`at` is counted without this spell already)
	end
	local n = #target.spells
	at = at or (n + 1)
	if at < 1 then at = 1 elseif at > n + 1 then at = n + 1 end
	table.insert(target.spells, at, key)
	local f = frames[key]
	if f then f.gridAnchored = nil end
	R.changed()
end
-- (3.0.9.24, the owner: "add it to a row automatically and let them drag it") Rows: a reminder turned on that is on
-- no row goes on the end of the last row, so it shows; drag it to another row from there (Wings / Fill keep their spot)
function R.rowOnTurnOn(key)
	local entry = catalogByKey[key]
	if entry and rowsOn() and not R.own(entry) and not rowOf(key) then SP:ReadyRowPlace(key, nil, nil) end
end
SP.ReadyRowOnTurnOn = R.rowOnTurnOn   -- (the setup tour turns reminders on too)
function SP:ReadyRowSet(i, field, value)
	local r = rowsList()[i]
	if not r then return end
	r[field] = value
	-- (3.0.9.20) a row with an Anchor turned into a column (or back): its spot held by that end the new way
	if field == "direction" and r.grow and R.anchors[i] and R.anchors[i]:GetLeft() then R.saveRowPos(i); R.applyRowPos(i) end
	R.changed()
end
-- (3.0.9.20) the row's Anchor (R.rowGrow): its spot is saved again by the new end, so it stays where it is on screen
function SP:ReadyRowGrow(i) return R.rowGrow(rowsList()[i]) end
function SP:ReadyRowSetGrow(i, value)
	local r = rowsList()[i]
	if not r then return end
	r.grow = (value == "start" or value == "center" or value == "end") and value or nil
	local a = R.anchors[i]
	if a and a:GetLeft() then R.saveRowPos(i); R.applyRowPos(i) end
	R.changed()
end
-- Unlock UI with just this row's box
function SP:ReadyRowMove(i)
	if InCombatLockdown() then return end
	R.moveOnly = i
	if SP.UnlockModuleFrames then SP:UnlockModuleFrames("readyreminders") end
end
-- the page's order (drag a spell): the key goes before `beforeKey` (nil: to the end)
function SP:ReadyOrderMove(key, beforeKey)
	local sorted, list = {}, {}
	for _, entry in ipairs(SP.ReadyReminderSpells) do sorted[#sorted + 1] = entry end
	table.sort(sorted, rankBefore)
	for _, entry in ipairs(sorted) do if entry.key ~= key then list[#list + 1] = entry.key end end
	local at = #list + 1
	if beforeKey then for n, k in ipairs(list) do if k == beforeKey then at = n break end end end
	table.insert(list, at, key)
	SV().order = list
	R.orderGen = R.orderGen + 1
	R.changed()
end
-- the catalog in the page's order
function SP:ReadyOrderedSpells(out)
	if SP.ReadyCustom then SP.ReadyCustom.Sync() end   -- (3.0.9.24) a profile, an import: its Custom Reminders
	if SP.ReadyTotems then SP.ReadyTotems.Fresh() end   -- (3.0.9.26) the totems' order, if spells changed while it was off
	wipe(out)
	for _, entry in ipairs(SP.ReadyReminderSpells) do out[#out + 1] = entry end
	table.sort(out, rankBefore)
	return out
end

local function applyPos(frame)
	local own = R.own(frame.entry)   -- (its own spot, whatever the placement)
	if gridOn() and not own then
		-- the grid places it (layoutGrid); until then it waits on the first slot
		local a = ensureGridAnchor()
		if frame.gridAnchored ~= a then
			frame:ClearAllPoints(); frame:SetPoint("TOPLEFT", a, "TOPLEFT", 0, 0)
			frame.gridX, frame.gridY, frame.gridAnchored = 0, 0, a
			gridDirty = true   -- off its slot: the next layout puts it back
		end
		return
	end
	if rowsOn() and not own then
		local i = rowOf(frame.entry.key)
		if i then   -- (on no row: off screen, left where it is)
			local a = R.ensureRowAnchor(i)
			if frame.gridAnchored ~= a then
				frame:ClearAllPoints(); frame:SetPoint("TOPLEFT", a, "TOPLEFT", 0, 0)
				frame.gridX, frame.gridY, frame.gridAnchored = 0, 0, a
				gridDirty = true
			end
		end
		return
	end
	frame.gridAnchored = nil
	local pos = SV().positions[frame.entry.key] or defaultPos(frame.entry)
	frame:ClearAllPoints()
	frame:SetPoint(pos.point or "CENTER", UIParent, pos.point or "CENTER", pos.x or 0, pos.y or 0)
end

function SP:CreateReadyReminderFrame(entry)
	if frames[entry.key] then return frames[entry.key] end
	local size = IconOpt(entry, "iconSize") or 48
	local f = CreateFrame("Button", "ShamanPowerReady_" .. entry.key, UIParent, "BackdropTemplate")
	f:SetSize(size, size)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f.entry = entry
	applyPos(f)

	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.6)
	f.bg = bg
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", -2, 2)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.icon = icon
	local border = CreateFrame("Frame", nil, f, "BackdropTemplate")
	border:SetPoint("TOPLEFT", -2, 2); border:SetPoint("BOTTOMRIGHT", 2, -2)
	border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
	border:SetBackdropBorderColor(0.2, 0.7, 1.0, 1)
	f.border = border
	-- cooldown sweep for "always" mode (plain numbers only; SetCooldown takes secret values too)
	local cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
	cd:SetAllPoints(icon)
	cd:SetDrawEdge(false)
	cd:SetHideCountdownNumbers(true)
	if cd.SetIgnoreParentAlpha then cd:SetIgnoreParentAlpha(true) end   -- its countdown stays readable while the icon dims
	cd:Hide()
	f.cooldown = cd
	-- vertical sweep: a gray sheet shrinks toward the edge opposite the returning color
	local overlay = f:CreateTexture(nil, "ARTWORK", nil, 2)
	overlay:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0); overlay:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
	overlay:SetHeight(1); overlay:SetColorTexture(0, 0, 0, 0.65); overlay:Hide()
	f.overlay = overlay
	-- thin bar draining with the cooldown (below or above the icon)
	local bar = CreateFrame("StatusBar", nil, f)
	SP:SetSPStatusBarTexture(bar, "other", "Interface\\Buttons\\WHITE8X8")
	bar:SetMinMaxValues(0, 1); bar:SetValue(1); bar:Hide()
	if bar.SetIgnoreParentAlpha then bar:SetIgnoreParentAlpha(true) end   -- the dim is for the icon, not the bar
	local barBg = bar:CreateTexture(nil, "BACKGROUND"); barBg:SetAllPoints(bar); barBg:SetColorTexture(0, 0, 0, 0.6)
	f.bar = bar
	-- the number sits on a frame above the cooldown widget (f+3 at most, styleEngine) and the
	-- drain bar: on the icon frame itself the sweep covered it (3.0.9.2)
	local countHost = CreateFrame("Frame", nil, f)
	countHost:SetAllPoints(f)
	countHost:SetFrameLevel(f:GetFrameLevel() + 4)
	f.countHost = countHost
	local count = countHost:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(count, "alerts", math.max(10, math.floor(size * 0.34)), "OUTLINE")
	count:SetPoint("CENTER", f, "CENTER", 0, 0)
	count:SetTextColor(1, 1, 1)
	if count.SetIgnoreParentAlpha then count:SetIgnoreParentAlpha(true) end   -- the dim is for the icon, not the number
	f.count = count
	local glow = f:CreateTexture(nil, "OVERLAY", nil, 1)
	glow:SetPoint("TOPLEFT", -10, 10); glow:SetPoint("BOTTOMRIGHT", 10, -10)
	glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	if SP.ShapeGlow then SP:ShapeGlow(glow, "alert") end   -- Glow Shape
	glow:SetBlendMode("ADD"); glow:SetVertexColor(0.3, 0.8, 1.0); glow:SetAlpha(0)
	f.glow = glow
	local ag = glow:CreateAnimationGroup(); ag:SetLooping("REPEAT")
	local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.15); a1:SetToAlpha(0.8); a1:SetDuration(0.5); a1:SetOrder(1)
	local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(0.8); a2:SetToAlpha(0.15); a2:SetDuration(0.5); a2:SetOrder(2)
	f.glowAnim = ag
	-- pulse: the whole icon breathes
	local pg = f:CreateAnimationGroup(); pg:SetLooping("REPEAT")
	local p1 = pg:CreateAnimation("Scale"); p1:SetScale(1.12, 1.12); p1:SetDuration(0.45); p1:SetOrder(1)
	local p2 = pg:CreateAnimation("Scale"); p2:SetScale(1 / 1.12, 1 / 1.12); p2:SetDuration(0.45); p2:SetOrder(2)
	f.pulseAnim = pg
	-- Icon Shape (Ready Reminders): the icon, the sweep over it, its backing and the swipe
	if SP.ShapeIconTexture then
		SP:ShapeIconTexture(icon, icon, "ready")
		SP:ShapeIconTexture(overlay, icon, "ready")
		SP:ShapeIconTexture(bg, f, "ready")
		SP:ShapeCooldown(cd, "ready")
	end
	local label = f:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(label, "alerts", 11, "OUTLINE")
	label:SetPoint("TOP", f, "BOTTOM", 0, -3)
	label:SetText(entry.name); label:SetTextColor(1, 0.82, 0)
	label:Hide()
	f.label = label

	f:SetScript("OnMouseDown", function(self, button)
		-- icons move only while positions are unlocked
		if button == "LeftButton" and SP.readyPositioning then
			local own = R.own(self.entry)   -- (its own spot: it moves alone)
			local ri = rowsOn() and not own and rowOf(self.entry.key) or nil
			if ri then   -- Rows: an icon drags its row
				local a = R.ensureRowAnchor(ri)
				a:StartMoving(); a.isMoving = true; self.movesRow = ri
			elseif gridOn() and not own then   -- one block: any icon drags the whole grid
				local a = ensureGridAnchor()
				a:StartMoving(); a.isMoving = true; self.movesGrid = true
			else
				self:StartMoving(); self.isMoving = true
			end
		end
	end)
	f:SetScript("OnMouseUp", function(self)
		if self.movesRow then
			local i = self.movesRow
			self.movesRow = nil
			local a = R.anchors[i]
			if a and a.isMoving then a:StopMovingOrSizing(); a.isMoving = false; R.saveRowPos(i); R.applyRowPos(i) end
		elseif self.movesGrid then
			self.movesGrid = nil
			local a = gridAnchor
			if a and a.isMoving then a:StopMovingOrSizing(); a.isMoving = false; saveGridPos(); applyGridPos() end
		elseif self.isMoving then self:StopMovingOrSizing(); self.isMoving = false; savePos(self) end
	end)
	f:SetScript("OnClick", function(self, button)
		if button ~= "RightButton" then return end
		-- (3.0.9.17, the owner) only while the icons are being placed (Move the Icons, Unlock UI): outside it a
		-- right-click on an icon does nothing (it opened the settings in the middle of play)
		if not (SP.readyPositioning or (SP.IsMasterUnlocked and SP:IsMasterUnlocked())) then return end
		-- the settings page with this icon's own menu open (ShamanPower_Config ReadyIcons.lua)
		if SP.ReadyReminderOpenIconMenu then SP:ReadyReminderOpenIconMenu(self.entry.key)
		elseif ShamanPowerConfig then ShamanPowerConfig:Open({ "fluffy", "readyreminders_section" }) end
	end)
	f:SetScript("OnEnter", function(self)
		if not (SP.opt and SP.opt.ShowTooltips) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(self.entry.name .. (self.entry.shield and " missing" or " ready"), 0.3, 0.8, 1.0)
		if SP.readyPositioning then GameTooltip:AddLine("Drag to move | Right-click for options", 0.5, 0.5, 0.5) end
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- (3.0.9.24) Glow For (Seconds): an icon that hides (Only When Ready, while it cools down) glows again when it comes back
	f:HookScript("OnHide", function(self) self.glowSpent, self.glowAt, self.glowReadyState = nil, nil, nil end)
	f:Hide()
	frames[entry.key] = f
	if R.applyThrough then R.applyThrough() end   -- (3.0.9.9) Click Through
	self:UpdateReadyReminderAppearance(entry.key)   -- styles the engine string too
	return f
end

local styleEngine   -- defined with the engine helpers below; used by the appearance update

-- ---------------------------------------------------------------------------
-- Shocks (the combined entry). Shock Icon picks the look:
--   cycle: Earth, Flame, Frost in turn, each held SHOCK_HOLD then crossfaded
--          into the next (a game-drawn Alpha animation on a second texture;
--          Lua runs once per shock, to swap the textures). Only while ready:
--          on cooldown it stops on the shock just cast, and the cycle starts
--          again from that one.
--   split: Earth's icon with the matching thirds of Flame and Frost laid over
--          its middle and right (halves at two shocks), like the cooldown
--          bar's split imbue icon. A theme's flat box still covers it whole.
--   one:   one shock, picked in Shock (Earth by default; "earth" is the old
--          "Earth Shock only", read as one + Earth).
-- Keep Showing the Last Shock (Cycle, One Shock): once a shock is cast, the icon
-- stays on the shock cast last, ready or not, until another is cast. It starts
-- over (cycling, or the picked shock) after a reload.
-- Only the shocks the character knows (the setup tour's demo shows them all).
-- ---------------------------------------------------------------------------
local SHOCK_HOLD, SHOCK_FADE = 1.2, 0.3
local lastShockKey   -- the shock cast last (UNIT_SPELLCAST_SUCCEEDED, see the wake frame)

-- Own casts' spell IDs stay readable in combat. Any rank, matched by name once per ID.
local shockKeyOf = {}   -- [spellID] = "earthshock" | "flameshock" | "frostshock" | false
local function noteShockCast(spellID)
	if (issecretvalue and issecretvalue(spellID)) or spellID == nil then return end
	local key = shockKeyOf[spellID]
	if key == nil then
		key = false
		local name = SPCompat.SpellName(spellID)
		if name then
			for _, k in ipairs(SHOCK_FAMILY) do
				local e = catalogByKey[k]
				local id = e and clientSpellID(e)
				if id and SPCompat.SpellName(id) == name then key = k break end
			end
		end
		shockKeyOf[spellID] = key
	end
	if key then
		lastShockKey = key
		SP.readyWake = true   -- the icon shows it on the next pass
	end
end

local function setIconTex(f, tex)
	if f.shownTex ~= tex then f.shownTex = tex; f.icon:SetTexture(tex) end
end

-- The icon's look, on the icon and every texture drawn with it (the Shocks
-- crossfade, the split slices): Gray Out while it cools (f.desatCool) and the
-- out-of-range look while its spell cannot reach the target (f.oorLook: "red",
-- "gray" or "dim"). The two stack, and each comes off exactly when it ends.
-- Repainted only when something in it changed (any setting change repaints once).
-- how light Gray and Dim leave the icon (the D29 mock: 25% / 55% toward black)
local RANGE_GRAY, RANGE_DIM = 0.75, 0.45
-- the icon's own Out of Range look (red | gray | dim)
local function rangeLookOf(f)
	local l = IconOpt(f.entry, "rangeLook")
	if l == "gray" or l == "dim" then return l end
	return "red"
end
local function lookOn(f, tex)
	local look = f.oorLook or f.noFireLook   -- (3.0.9.24: Fire Nova with no fire totem down, R.FireNova)
	tex:SetDesaturated((f.desatCool or look == "gray") and true or false)
	if look == "red" then tex:SetVertexColor(color(IconOpt(f.entry, "rangeColor"), 0.64, 0.15, 0.15))
	elseif look == "gray" then tex:SetVertexColor(RANGE_GRAY, RANGE_GRAY, RANGE_GRAY)
	elseif look == "dim" then tex:SetVertexColor(RANGE_DIM, RANGE_DIM, RANGE_DIM)
	else tex:SetVertexColor(1, 1, 1) end
end
local function paintIcon(f)
	local look = f.oorLook or f.noFireLook
	local d = (f.desatCool or look == "gray") and true or false
	if f.lkD == d and f.lkL == look and f.lkG == optGen then return end
	f.lkD, f.lkL, f.lkG = d, look, optGen
	lookOn(f, f.icon)
	if f.icon2 then lookOn(f, f.icon2) end
	if f.slices then
		for i = 2, 3 do if f.slices[i] then lookOn(f, f.slices[i]) end end
	end
	if (f.oomSet or f.boxTinted) and R.Oom then R.Oom.tint(f) end   -- (3.0.9.2) When Out of Mana's tint, over the look just painted (3.0.9.26: and taken off a theme's box)
end
local function setDesat(f, on)
	f.desatCool = on and true or false
	paintIcon(f)
end

local function stopCycle(f)
	if not f.cycling then return end
	f.cycling = nil
	f.cycAG:Stop()
	f.icon2:SetAlpha(0); f.icon2:Hide()
end

local function cycleNext(f)
	local n = f.cycN or 0
	if not f.cycling or n < 2 then return end
	f.cycIdx = (f.cycIdx or 1) % n + 1
	setIconTex(f, f.cycTex[f.cycIdx])
	if R.Keys then R.Keys.paint(f) end   -- (3.0.9.24, Show Keybind: the key of the shock now shown)
	f.icon2:SetTexture(f.cycTex[f.cycIdx % n + 1])
	f.cycAG:Play()
end

local function shockStyle(sv)
	local st = sv.shockIcon or "cycle"
	if st == "earth" then return "one" end
	return st
end

-- the shock the icon stays on (an index into f.cycKeys), or nil to cycle
local function staticShock(f, sv, style)
	local want
	if sv.shockKeepLast and lastShockKey then
		want = lastShockKey
	elseif style == "one" then
		want = (sv.shockIcon == "earth") and "earthshock" or (sv.shockPick or "earthshock")
	end
	if not want then return nil end
	for i = 1, f.cycN or 0 do
		if f.cycKeys[i] == want then return i end
	end
	return (style == "one") and 1 or nil   -- a picked shock not known yet: the first one known
end

local function startCycle(f)
	if f.cycling or shockStyle(SV()) ~= "cycle" or (f.cycN or 0) < 2 then return end
	if not f.icon2 then
		local t = f:CreateTexture(nil, "ARTWORK", nil, 1)
		t:SetAllPoints(f.icon)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetAlpha(0)
		local ag = t:CreateAnimationGroup()
		local a = ag:CreateAnimation("Alpha")
		a:SetFromAlpha(0); a:SetToAlpha(1); a:SetStartDelay(SHOCK_HOLD); a:SetDuration(SHOCK_FADE)
		-- the next shock is now fully up: it becomes the icon, and the next fade starts
		ag:SetScript("OnFinished", function() cycleNext(f) end)
		f.icon2, f.cycAG = t, ag
		if SP.ShapeIconTexture then SP:ShapeIconTexture(t, f.icon, "ready") end   -- Icon Shape
	end
	lookOn(f, f.icon2)   -- gray / out of range, as the icon it fades over
	f.icon2:SetTexture(f.cycTex[(f.cycIdx or 1) % f.cycN + 1])
	f.icon2:SetAlpha(0); f.icon2:Show()
	f.cycling = true
	f.cycAG:Play()
end

-- The icon for the state: ready (Cycle cycles unless a shock is kept) or on
-- cooldown (Cycle stops on the shock just cast and picks up from it later).
local function shockIcon(f, ready)
	if not f.cycKeys then return end
	local sv = SV()
	local style = shockStyle(sv)
	if style == "split" then stopCycle(f) return end
	local idx = staticShock(f, sv, style)
	if not idx and style == "cycle" then
		if ready then startCycle(f) return end
		stopCycle(f)
		if lastShockKey then
			for i = 1, f.cycN or 0 do
				if f.cycKeys[i] == lastShockKey then f.cycIdx = i break end
			end
		end
		setIconTex(f, f.cycTex[f.cycIdx or 1])
		return
	end
	stopCycle(f)
	idx = idx or 1
	f.cycIdx = idx
	setIconTex(f, f.cycTex[idx])
	if R.Keys then R.Keys.paint(f) end   -- (3.0.9.24, Show Keybind: the key of the shock now shown)
end
local function showCastShock(f) shockIcon(f, false) end

local function applyShockLook(f)
	local sv = SV()
	local style = shockStyle(sv)
	f.cycTex, f.cycKeys = f.cycTex or {}, f.cycKeys or {}
	local n = 0
	for _, key in ipairs(SHOCK_FAMILY) do
		local e = catalogByKey[key]
		if e and usable(e) and (SP.readyDemoActive or playerKnows(e)) then
			n = n + 1
			f.cycTex[n] = GetSpellTextureC(clientSpellID(e)) or 136024
			f.cycKeys[n] = key
		end
	end
	for i = n + 1, 3 do f.cycTex[i], f.cycKeys[i] = nil, nil end
	if n == 0 then n = 1; f.cycTex[1] = GetSpellTextureC(8042) or 136024; f.cycKeys[1] = "earthshock" end
	f.cycN = n
	if not f.cycIdx or f.cycIdx > n then f.cycIdx = 1 end
	stopCycle(f)   -- the next ready pass starts it again with this look
	-- split: slices 2 and 3 over Earth's icon, each the matching part of its own icon
	local iw = (IconOpt(f.entry, "iconSize") or 48) - 4   -- the icon sits 2 px inside the frame
	f.slices = f.slices or {}
	for i = 2, 3 do
		local sl = f.slices[i]
		if style == "split" and i <= n then
			if not sl then
				sl = f:CreateTexture(nil, "ARTWORK", nil, 1); f.slices[i] = sl
				if SP.ShapeIconTexture then SP:ShapeIconTexture(sl, f.icon, "ready") end   -- Icon Shape: the whole icon's shape
			end
			sl:ClearAllPoints()
			sl:SetPoint("TOPLEFT", f.icon, "TOPLEFT", iw * (i - 1) / n, 0)
			sl:SetPoint("BOTTOMLEFT", f.icon, "BOTTOMLEFT", iw * (i - 1) / n, 0)
			sl:SetWidth(iw / n)
			sl:SetTexture(f.cycTex[i])
			sl:SetTexCoord(0.08 + 0.84 * (i - 1) / n, 0.08 + 0.84 * i / n, 0.08, 0.92)
			lookOn(f, sl)   -- gray / out of range, as the icon under it
			sl:Show()
		elseif sl then
			sl:Hide()
		end
	end
	if style == "split" then setIconTex(f, f.cycTex[1]) else shockIcon(f, false) end   -- the ready pass starts a cycle
end

function SP:UpdateReadyReminderAppearance(key)
	local f = frames[key]; if not f then return end
	local e = f.entry
	local size = IconOpt(e, "iconSize") or 48
	f:SetSize(size, size)
	-- (3.0.9.20) Dark Edge: the picture 2 px in from the icon's edge (the thin dark edge), or right to it
	-- (off: icons side by side at Spacing 0 touch). The swipe, the gray sheet and Dark Icons follow the picture
	local inset = (IconOpt(e, "darkEdge") == false) and 0 or 2
	if f.spIconInset ~= inset then
		f.icon:ClearAllPoints()
		f.icon:SetPoint("TOPLEFT", inset, -inset); f.icon:SetPoint("BOTTOMRIGHT", -inset, inset)
		f.spIconInset = inset
	end
	-- Icon Shape (3.0.9): this spell's own, else the shape every icon shares: the icon and what is
	-- drawn on it, the backing (shaped on the frame's rectangle) and the swipe
	local ownShape = IconOpt(e, "iconShape")
	if SP.SetIconShapeOwn then
		SP:SetIconShapeOwn(f.icon, ownShape, f.cooldown)
		SP:SetIconShapeOwn(f, ownShape)
	end
	-- Fills Back In: the remaining gray sheet sits opposite the edge where color returns.
	local fromTop = IconOpt(e, "sweepDirection") == "top"
	f.overlay:ClearAllPoints()
	if fromTop then
		f.overlay:SetPoint("BOTTOMLEFT", f.icon, "BOTTOMLEFT", 0, 0)
		f.overlay:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", 0, 0)
	else
		f.overlay:SetPoint("TOPLEFT", f.icon, "TOPLEFT", 0, 0)
		f.overlay:SetPoint("TOPRIGHT", f.icon, "TOPRIGHT", 0, 0)
	end
	-- countdown text: size and position
	local tsz = IconOpt(e, "textSize")
	local ts = (tsz and tsz > 0) and tsz or math.max(10, math.floor(size * 0.34))
	SP:SetSPFont(f.count, "alerts", ts, "OUTLINE")
	f.count:ClearAllPoints()
	local tp = IconOpt(e, "textPosition") or "center"
	f.countPlace = tp   -- remembered for the game-drawn number (styleEngine): a GetPoint read is a secret in a fight
	if tp == "top" then f.count:SetPoint("TOP", f, "TOP", 0, -2)
	elseif tp == "bottom" then f.count:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
	elseif tp == "below" then f.count:SetPoint("TOP", f, "BOTTOM", 0, -2)
	elseif tp == "above" then f.count:SetPoint("BOTTOM", f, "TOP", 0, 2)
	else f.count:SetPoint("CENTER", f, "CENTER", 0, 0) end
	-- name goes under the text when the text is below the icon
	if f.labelDrop then f.labelDrop = nil; gridDirty = true end   -- (3.0.9.26: the next layout drops it again if a totem's number below asks: R.namesDrop)
	f.label:ClearAllPoints()
	if tp == "below" then f.label:SetPoint("TOP", f.count, "BOTTOM", 0, -1) else f.label:SetPoint("TOP", f, "BOTTOM", 0, -3) end
	-- the border (Hide Border: just the border); round a Rounded / Circle icon it
	-- follows the shape as a ring, unless Keep Borders Square
	local hideBg = IconOpt(e, "hideBackground") and true or false
	local borderOn = not hideBg and not IconOpt(e, "hideBorder")
	local ringFile = SP.BorderRingFile and SP:BorderRingFile("ready", ownShape)
	-- Dark Icons (3.0.9.13): the black edge and vignette on the icon, and the border black
	local dark = SP.IconDarkOf and SP:IconDarkOf("ready")
	if SP.DarkIcon then SP:DarkIcon(f, f.icon, "ready", dark, ownShape) end
	local br, bgc, bb = color(IconOpt(e, "borderColor"), 0.2, 0.7, 1.0)
	if dark then br, bgc, bb = 0, 0, 0 end
	f.bg:SetShown(not hideBg); f.border:SetShown(borderOn and not ringFile)
	f.bg:SetColorTexture(0, 0, 0, dark and 1 or 0.6)   -- (Dark: solid, so no lighter band shows between the border and the icon)
	f.border:SetBackdropBorderColor(br, bgc, bb)
	if ringFile then
		if not f.ring then
			f.ring = f:CreateTexture(nil, "OVERLAY")
			f.ring:SetAllPoints(f.border)
		end
		-- (Dark: a ring thick enough to reach the icon's backing, so no light line shows between them)
		local file = dark and SP.BorderRingSizedFile and SP:BorderRingSizedFile("ready", 4, size + 4, ownShape) or ringFile
		if f.ring.spFile ~= file then f.ring:SetTexture(file); f.ring.spFile = file end
		f.ring:SetVertexColor(br, bgc, bb)
		f.ring:SetShown(borderOn)
	elseif f.ring then
		f.ring:Hide()
	end
	f.glow:SetVertexColor(color(IconOpt(e, "glowColor"), 0.3, 0.8, 1.0))
	local shape = IconOpt(e, "glowShape") or (SP.opt and SP.opt.glowShape) or "default"
	if SP.PaintGlowShape then SP:PaintGlowShape(f.glow, shape) end
	-- a running glow takes a new shape, color or thickness now (only the thickness: no start burst)
	local gc = IconOpt(e, "glowColor")
	local sig = shape .. "|" .. tostring(gc and (gc.r or gc[1])) .. "," .. tostring(gc and (gc.g or gc[2])) .. "," .. tostring(gc and (gc.b or gc[3]))
	local thick = tostring(IconOpt(e, "glowThick"))
	if f.glowShown and (f.glowSig ~= sig or f.glowThickSig ~= thick) then
		SP:ReadyReminderGlowRefresh(f, f.glowSig == sig)
	end
	f.glowSig, f.glowThickSig = sig, thick
	local namesOn = IconOpt(e, "showNames") == true
	if e.weaponSet then namesOn = IconOpt(e, "wsWord") ~= false; R.WeaponSet.label(f) end   -- (A28) the word under the icon
	f.label:SetShown(namesOn)
	if R.Keys then R.Keys.paint(f) end   -- (3.0.9.24) Show Keybind
	-- bar placement
	local barStyle = IconOpt(e, "barStyle")
	local bh = IconOpt(e, "barHeight") or 4
	f.bar:ClearAllPoints(); f.bar:SetHeight(bh)
	if barStyle == "above" then
		f.bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 2); f.bar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 2)
	else
		f.bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2); f.bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
	end
	f.bar:SetStatusBarColor(color(IconOpt(e, "barColor"), 0.3, 0.8, 1.0))
	if barStyle == "above" and namesOn then f.label:ClearAllPoints(); f.label:SetPoint("TOP", f, "BOTTOM", 0, -3) end
	-- (3.0.9.22) Clearcasting's Progress Bar shows whenever it does (ShamanPower_ReadyProcs.lua): its name under the bar
	-- (3.0.9.26) and a totem's, its time left; a totem's number Below / Above The Icon sits past its bar on that side
	if e.totem and tp == "below" and barStyle == "below" then f.count:ClearAllPoints(); f.count:SetPoint("TOP", f, "BOTTOM", 0, -(bh + 4)) end
	if e.totem and tp == "above" and barStyle == "above" then f.count:ClearAllPoints(); f.count:SetPoint("BOTTOM", f, "TOP", 0, bh + 4) end
	if (e.proc or e.totem) and barStyle == "below" and namesOn and not (e.totem and tp == "below") then f.label:ClearAllPoints(); f.label:SetPoint("TOP", f, "BOTTOM", 0, -(bh + 4)) end
	if e.totem and tp == "below" and namesOn then f.label:ClearAllPoints(); f.label:SetPoint("TOP", f.count, "BOTTOM", 0, -1) end   -- (its name under the number)
	if f.entry.combo then
		applyShockLook(f)
	elseif f.entry.imbue then
		f.icon:SetTexture(imbueIcon())
	elseif f.entry.shield then
		f.icon:SetTexture(SP.ReadyShield.icon())   -- (3.0.9.17)
	elseif f.entry.weaponSet then
		f.icon:SetTexture(R.WeaponSet.icon())   -- (A28)
	elseif f.entry.item then
		f.icon:SetTexture(f.entry.item.icon or 134400)   -- (3.0.9.24) a Custom Reminder's item
	else
		local id = clientSpellID(f.entry)
		local tex = id and GetSpellTextureC(id)
		f.icon:SetTexture(tex or (f.entry.proc and f.entry.proc.icon) or 136024)
	end
	f:SetAlpha((IconOpt(e, "opacity") or 1) * (f.fade or 1))   -- (D51: below 1 only while faded)
	if e.stacks and SP.ReadyStacks then SP.ReadyStacks.Appearance(f) end   -- (3.0.9.2) its stacks draw it
	if e.proc and SP.ReadyProcs then SP.ReadyProcs.Appearance(f) end      -- (3.0.9.14) Clearcasting: the buff's look draws it
	if e.totem and SP.ReadyTotems then SP.ReadyTotems.Appearance(f) end   -- (3.0.9.26) a totem: its look drawn whole on the next pass
	if e.key == "lightningbolt" and SP.ReadyStacks and SP.ReadyStacks.Bolt then SP.ReadyStacks.Bolt.Appearance(f) end   -- (3.0.9.22)
	applyPos(f)
	styleEngine(f)
end

local rangeRepaintAll   -- the out-of-range look, defined with the range check below

function SP:UpdateAllReadyReminderAppearance()
	settingsChanged()   -- any setting may have changed: each icon reads its own settings again
	for key, f in pairs(frames) do self:UpdateReadyReminderAppearance(key); applyPos(f) end   -- positions too: an import replaces them
	if gridAnchor then applyGridPos() end   -- an import replaces the grid's spot as well
	-- (3.0.9.17) and each row's spot and the page's order: a profile switch or an import replaces them too (before, the
	-- rows stayed where the last profile had them, and the grid and rows kept the last profile's order)
	for i, a in ipairs(R.anchors) do if not a.isMoving then R.applyRowPos(i) end end
	R.orderGen, R.gen = R.orderGen + 1, R.gen + 1
	gridDirty = true   -- any setting may have changed
	layoutGrid(self.readyPositioning); layoutRows(self.readyPositioning)
	rangeRepaintAll()   -- the Out of Range look or color may have changed
	if self.ReadyFlashRefresh then self:ReadyFlashRefresh() end   -- (defined below, with the flash)
	Buff.LayoutAll()   -- (D52) each spell's buff: its look and place (defined below)
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- WoW: Forever: in combat the addon cannot read a cooldown, so "is it ready"
-- comes from our own estimate (cast time + learned length). The game can still
-- judge the REAL cooldown for us: a curve evaluated on the spell's duration
-- object gives an alpha (possibly a hidden value) that goes straight to
-- SetAlpha, never compared in Lua. Used for the one thing a curve can do here:
-- the icon's opacity at the moment the real cooldown ends. The ready sound,
-- glow and pulse still follow the estimate (Lua has to decide those).
-- One curve per (ready alpha, cooling alpha) pair, made once.
-- ---------------------------------------------------------------------------
local readyCurves = {}
local function readyCurve(readyA, coolingA)
	if not (C_CurveUtil and C_CurveUtil.CreateCurve) then return nil end
	local row = readyCurves[readyA]
	if not row then row = {}; readyCurves[readyA] = row end
	local c = row[coolingA]
	if c == nil then
		local ok, made = pcall(C_CurveUtil.CreateCurve)
		c = ok and made or false
		if c then
			if c.SetType and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear then pcall(c.SetType, c, Enum.LuaCurveType.Linear) end
			-- remaining 0 (run out, or an expired duration that lingers): ready; from 0.05 s up: cooling
			if not (pcall(c.AddPoint, c, 0, readyA) and pcall(c.AddPoint, c, 0.05, coolingA)) then c = false end
		end
		row[coolingA] = c
	end
	return c or nil
end

-- The icon's alpha from the real cooldown; false when the game gave nothing usable.
local function curveAlpha(f, d, readyA, coolingA)
	local c = d and d.EvaluateRemainingDuration and readyCurve(readyA, coolingA)
	if not c then return false end
	local ok, a = pcall(d.EvaluateRemainingDuration, d, c)
	if not ok then return false end
	return pcall(f.SetAlpha, f, a)   -- a may be secret: handed over, never looked at
end

-- "Only when ready" keeps a cooling icon on screen at alpha 0 so the curve can
-- show it the moment the real cooldown ends; it must not catch clicks then.
-- A faded icon (D51, see setFade) lets clicks through too, and so does Click Through
-- (3.0.9.9, R.applyThrough below). Three holders, one mouse: it is off while any holds
-- it (mouseByCurve, mouseByFade, mouseByThrough) and comes back once none does. A mouse
-- something else switched off is not taken, nor given back.
local function mouseHold(f, holder)
	if f[holder] then return end
	if not (f.mouseByCurve or f.mouseByFade or f.mouseByThrough) then
		if not f:IsMouseEnabled() then return end
		f:EnableMouse(false)
	end
	f[holder] = true
end
local function mouseRelease(f, holder)
	if not f[holder] then return end
	f[holder] = nil
	if not (f.mouseByCurve or f.mouseByFade or f.mouseByThrough) then f:EnableMouse(true) end
end
local function curveMouseOff(f) mouseHold(f, "mouseByCurve") end
local function curveMouseBack(f) mouseRelease(f, "mouseByCurve") end

-- (3.0.9.9) Click Through (Off / In Combat / Always), as the Totem Bar's and the Cooldown Bar's (a Discord
-- ask): the icons ignore the mouse, so a click lands on whatever is behind them; no tooltip, no right-click
-- settings. In Combat: they let go as the fight starts and take it back when it ends. The icons are plain
-- buttons, so this works in a fight too. While they are being moved they always take the mouse.
-- fighting: true at the fight's start, false at its end, nil to ask the game.
function R.applyThrough(fighting)
	local mode = SV().clickThrough
	if fighting == nil then fighting = InCombatLockdown() or UnitAffectingCombat("player") end
	local want = not SP.readyPositioning and (mode == "always" or (mode == "combat" and fighting))
	for _, f in pairs(frames) do
		if want then mouseHold(f, "mouseByThrough") else mouseRelease(f, "mouseByThrough") end
	end
end
function SP:ReadyReminderSetClickThrough(mode)   -- (the page's setting; the tests)
	SV().clickThrough = (mode == "combat" or mode == "always") and mode or nil
	R.applyThrough()
end
R.throughEvents = CreateFrame("Frame")
R.throughEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
R.throughEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
R.throughEvents:SetScript("OnEvent", function(_, event)
	if SV().clickThrough ~= "combat" then return end
	R.applyThrough(event == "PLAYER_REGEN_DISABLED")
end)

-- The curve is evaluated once per pass, so on its own the icon would light up
-- on the next 0.2 s pass after the real cooldown ends. A Cooldown widget that
-- draws nothing carries the same duration object; the game fires its
-- OnCooldownDone when the real cooldown ends and a pass runs on the next frame.
-- That signal is the game's, not a value read, so "only when ready" also gives
-- the icon its mouse back there (f.realDone) instead of when our estimate ends.
-- If a client never fires it for this watch, nothing breaks: the icon lights
-- on the next pass, and the mouse comes back when our estimate ends.
local passQueued = false
local function passNow()
	passQueued = false
	SP:UpdateReadyReminders()
end
local function onRealCooldownDone(watch)
	local f = watch:GetParent()
	if f then
		f.realDone = true; curveMouseBack(f)
		f.flagFresh = true   -- WoW: Forever: that pass reads the cooldown's own flags again (a wake, not the answer)
	end
	if not passQueued then passQueued = true; C_Timer.After(0, passNow) end
end
local function watchRealEnd(f, d)
	local w = f.endWatch
	if w == nil then
		local ok, made = pcall(CreateFrame, "Cooldown", nil, f)
		w = ok and made or false
		if w then
			w.noCooldownCount = true   -- OmniCC and the like: not a cooldown to draw on
			w:SetSize(1, 1); w:SetPoint("CENTER", f, "CENTER", 0, 0)
			pcall(w.SetDrawSwipe, w, false); pcall(w.SetDrawEdge, w, false); pcall(w.SetDrawBling, w, false)
			pcall(w.SetHideCountdownNumbers, w, true)
			w:SetScript("OnCooldownDone", onRealCooldownDone)
		end
		f.endWatch = w
	end
	if not w then return end
	if not w:IsShown() then w:Show() end
	pcall(w.SetCooldownFromDurationObject, w, d, true)
end

-- each icon's own Glow Shape (nil: Appearance > Themes' Glow Shape) and Proc Glow Thickness
local function glowShapeOf(e) return IconOpt(e, "glowShape") or (SP.opt and SP.opt.glowShape) or "default" end
-- Proc Glow: WeakAuras' Proc Glow on the icon, in the glow's color, instead of the glow texture
local function glowOn(f, quiet)
	if glowShapeOf(f.entry) == "proc" and SP.ProcGlow_Start then
		-- the color from the setting (the texture's own color reads back secret in a fight on WoW: Forever)
		local r, g, b = color(IconOpt(f.entry, "glowColor"), 0.3, 0.8, 1.0)
		local c = { r or 1, g or 1, b or 1, 1 }
		if c[1] > 0.98 and c[2] > 0.98 and c[3] > 0.98 then c = nil end   -- (white: the game's gold)
		-- (3.0.9.8) a Proc Glow started while the icon breathes (Glow + Pulse, mid-scale) grew in the game until
		-- it covered the whole screen (a player's ticket, 11-07: Glow Only In Combat, so the glow came at the
		-- pull with the pulse already going). The pulse holds while the glow starts, then plays on, as when the
		-- two start together (the glow first, playEffects).
		local pulsing = f.pulsing and f.pulseAnim:IsPlaying()
		if pulsing then f.pulseAnim:Stop() end
		SP.ProcGlow_Start(f, SP:ProcGlowOptions(f, c, "rr", quiet, IconOpt(f.entry, "glowThick") or SP.PROC_GLOW_OUT or 0.2))   -- (its own thickness; 20% until it picks one)
		if pulsing then f.pulseAnim:Play() end
	else
		if SP.PaintGlowShape then SP:PaintGlowShape(f.glow, glowShapeOf(f.entry)) end
		f.glow:Show(); f.glowAnim:Play()
	end
end
local function glowOff(f)
	f.glow:Hide(); f.glowAnim:Stop()
	if SP.ProcGlow_Stop then SP.ProcGlow_Stop(f, "rr") end
end
-- the Ready Effect's glow and pulse off (alone: a faded icon's Shocks picture keeps cycling)
local function stopGlowPulse(f)
	if f.glowShown then glowOff(f); f.glowShown = nil end
	if f.pulsing then f.pulseAnim:Stop(); f.pulsing = nil end
	if f.spBolt then SP.ReadyStacks.Bolt.Shown(f, false) end   -- (3.0.9.20) Lightning Bolt's 5-stack Effect too
end
local function stopEffects(f)
	stopGlowPulse(f)
	if f.entry.combo then showCastShock(f) end   -- Shocks: no cycling while not ready
end

-- The Ready Effect (glow / pulse): on a ready icon, or in "only while on
-- cooldown" (where a ready icon is never shown) on the icon while it counts down.
local function playEffects(f)
	if f.entry.weaponSet and not R.WeaponSet.glowWanted(f.entry) then stopGlowPulse(f) return end   -- (A28) the effect only while holding the picked set
	-- (3.0.9.20, Miklo) Lightning Bolt's Only At 5 Maelstrom Stacks: the game's part plays the Effect, only at 5 stacks
	-- (ShamanPower_ReadyStacks.lua Bolt); the icon's own glow and pulse stay off. Switched off: that part goes
	local bolt = SP.ReadyStacks and SP.ReadyStacks.Bolt
	if bolt then
		if bolt.On(f.entry) then
			stopGlowPulse(f)
			bolt.Ensure(f)
			local bfx = IconOpt(f.entry, "readyEffect") or "glow"
			local glowOK = (bfx == "glow" or bfx == "both") and not (IconOpt(f.entry, "glowCombatOnly") and not InCombatLockdown())
			bolt.Shown(f, glowOK or bfx == "pulse" or bfx == "both")
			return
		elseif f.spBolt then
			bolt.Ensure(f)
		end
	end
	local fx = IconOpt(f.entry, "readyEffect") or "glow"
	-- Glow Only In Combat: out of a fight the icon shows with no glow (the pulse is its own)
	local glowWanted = (fx == "glow" or fx == "both") and not (IconOpt(f.entry, "glowCombatOnly") and not InCombatLockdown())
	-- (3.0.9.24, Sunnier) Glow For (Seconds): the glow plays that long, then stops until the icon's moment comes
	-- again (setReady clears glowSpent on the next change); 0 or unset: the whole time, as always
	local glowFor = tonumber(IconOpt(f.entry, "glowFor")) or 0
	if glowWanted and glowFor > 0 then
		if f.glowSpent then
			glowWanted = false
		elseif not f.glowShown then
			local stamp = GetTime()
			f.glowAt = stamp
			C_Timer.After(glowFor, function()
				if f.glowAt ~= stamp then return end
				f.glowSpent = true
				if f.glowShown then glowOff(f); f.glowShown = nil end
			end)
		end
	end
	if glowWanted then
		if not f.glowShown then glowOn(f); f.glowShown = true end
	elseif f.glowShown then glowOff(f); f.glowShown = nil end
-- Glow Shape, Proc Glow Size or a glow color changed while icons glow: each glowing icon's
-- glow redone the new way (only: just that icon; quiet: no start burst, for the size slider)
function SP:ReadyReminderGlowRefresh(only, quiet)
	for _, f in pairs(frames) do
		if only == nil or f == only then
			if SP.PaintGlowShape and f.glow then SP:PaintGlowShape(f.glow, glowShapeOf(f.entry)) end   -- (its own shape, after any shared repaint)
			if f.glowShown then glowOff(f); glowOn(f, quiet) end
			if f.spBolt then SP.ReadyStacks.Bolt.Ensure(f) end   -- (3.0.9.20) Lightning Bolt's 5-stack Effect, in the new look
		end
	end
end
	if (fx == "pulse" or fx == "both") then
		if not f.pulsing then f.pulseAnim:Play(); f.pulsing = true end
	elseif f.pulsing then f.pulseAnim:Stop(); f.pulsing = nil end
end

-- ---------------------------------------------------------------------------
-- When Out of Mana (3.0.9.2; each icon's menu, under Effects & Sound): while you can't
-- afford the spell, the icon takes the Out of Mana Color (ShamanPower's out-of-mana blue
-- to start) and/or plays an effect of its own: a glow in its own shape and color, a pulse,
-- or both. The game says when a spell's usability changes (SPELL_UPDATE_USABLE). In a fight
-- on WoW: Forever the answer can be hidden: it then goes straight to the icon's color and
-- the effect's opacity (SetVertexColorFromBoolean / SetAlphaFromBoolean), never looked at.
-- Out of Range's look wins over the tint while the target is out of range. Only icons with
-- one of the two on are asked; with none, nothing listens.
-- ---------------------------------------------------------------------------
R.Oom = { n = 0 }
function R.Oom.on(e)
	if e.weaponSet or e.stacks or e.proc or e.shield or e.totem then return false end   -- (Shield: two spells, not one cost; 3.0.9.26: a totem's icon is its time left)
	return IconOpt(e, "oomTint") == true or (IconOpt(e, "oomEffect") or "none") ~= "none"
end
-- true / false, a hidden value in a fight, or nil (no answer)
function R.Oom.read(e)
	local id = clientSpellID(e)
	local fn = (C_Spell and C_Spell.IsSpellUsable) or rawget(_G, "IsUsableSpell")
	if not (id and fn) then return nil end
	local ok, _, noMana = pcall(fn, SPCompat.SpellName(id) or id)   -- (by name: the highest rank you know)
	if not ok then return nil end
	return noMana
end
function R.Oom.paintTex(tex, v, r, g, b)
	if not tex then return end
	if issecretvalue and issecretvalue(v) then
		if tex.SetVertexColorFromBoolean and CreateColor then
			local O = R.Oom
			O.cTrue = O.cTrue or CreateColor(1, 1, 1, 1)
			O.cFalse = O.cFalse or CreateColor(1, 1, 1, 1)   -- (no Out of Range look here: the icon's own white)
			O.cTrue:SetRGBA(r, g, b, 1)
			pcall(tex.SetVertexColorFromBoolean, tex, v, O.cTrue, O.cFalse)
		end
	elseif v == true then
		tex:SetVertexColor(r, g, b)
	end
end
-- the tint, over the look paintIcon just painted (it calls this)
function R.Oom.tint(f)
	local on = f.oomSet and not f.oorLook and IconOpt(f.entry, "oomTint") == true
	-- (3.0.9.26, sandoichi on CurseForge 12-26: "using tiny icons theme ... don't seem to show oom effects") a theme's
	-- flat box over the icon (ShamanPower Minimal) shows the tint too (ShamanPowerThemeBoxes.lua SP:ThemeBoxTint)
	if SP.ThemeBoxTint and (on or f.boxTinted) then
		if on then
			SP:ThemeBoxTint(f.icon, f.oomV, color(IconOpt(f.entry, "oomColor"), 0.45, 0.45, 1.0))
			f.boxTinted = true
		else
			SP:ThemeBoxTint(f.icon, nil)
			f.boxTinted = nil
		end
	end
	if not on then return end
	local r, g, b = color(IconOpt(f.entry, "oomColor"), 0.45, 0.45, 1.0)
	R.Oom.paintTex(f.icon, f.oomV, r, g, b)
	if f.icon2 then R.Oom.paintTex(f.icon2, f.oomV, r, g, b) end
	-- Combined Shocks' split picture: its slices over the icon take it too
	if f.slices then
		for i = 2, 3 do
			local sl = f.slices[i]
			if sl and sl:IsShown() then R.Oom.paintTex(sl, f.oomV, r, g, b) end
		end
	end
end
-- the effect's own frame: a glow like the Ready Effect's, and a copy of the icon that pulses
function R.Oom.fx(f)
	local h = f.oomFx
	if h then return h end
	h = CreateFrame("Frame", nil, f)
	h:SetAllPoints(f)
	h:SetFrameLevel(f:GetFrameLevel() + 2)
	local g = h:CreateTexture(nil, "OVERLAY", nil, 1)
	g:SetPoint("TOPLEFT", -10, 10); g:SetPoint("BOTTOMRIGHT", 10, -10)
	g:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	g:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	if SP.ShapeGlow then SP:ShapeGlow(g, "alert") end   -- Glow Shape
	g:SetBlendMode("ADD"); g:Hide()
	local ag = g:CreateAnimationGroup(); ag:SetLooping("REPEAT")
	local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.15); a1:SetToAlpha(0.8); a1:SetDuration(0.5); a1:SetOrder(1)
	local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(0.8); a2:SetToAlpha(0.15); a2:SetDuration(0.5); a2:SetOrder(2)
	local p = h:CreateTexture(nil, "ARTWORK")
	p:SetAllPoints(f.icon); p:Hide()
	local pg = p:CreateAnimationGroup(); pg:SetLooping("REPEAT")
	local p1 = pg:CreateAnimation("Scale"); p1:SetScale(1.12, 1.12); p1:SetDuration(0.45); p1:SetOrder(1)
	local p2 = pg:CreateAnimation("Scale"); p2:SetScale(1 / 1.12, 1 / 1.12); p2:SetDuration(0.45); p2:SetOrder(2)
	h.glow, h.glowAnim, h.copy, h.pulseAnim = g, ag, p, pg
	h:Hide()
	f.oomFx = h
	return h
end
function R.Oom.fxOff(f)
	local h = f.oomFx
	if not (h and h.spOn) then return end
	h.glow:Hide(); h.glowAnim:Stop(); h.copy:Hide(); h.pulseAnim:Stop()
	if h.spProc and SP.ProcGlow_Stop then SP.ProcGlow_Stop(h, "oom") end
	h.spProc, h.spOn = nil, nil
	h:Hide()
end
-- the effect on (its settings as they are now), its opacity from the answer
function R.Oom.effect(f, v)
	local e = f.entry
	local fx = IconOpt(e, "oomEffect") or "none"
	local hidden = issecretvalue and issecretvalue(v)
	if fx == "none" or not (hidden or v == true) or (f.fade or 1) < 1 then R.Oom.fxOff(f) return end   -- (a faded icon stays quiet)
	local h = R.Oom.fx(f)
	if not h.spOn or h.spFx ~= fx or h.spGen ~= optGen then
		R.Oom.fxOff(f)
		local r, g, b = color(IconOpt(e, "oomGlowColor"), 0.45, 0.45, 1.0)
		if fx == "glow" or fx == "both" then
			local shape = IconOpt(e, "oomGlowShape") or glowShapeOf(e)
			if shape == "proc" and SP.ProcGlow_Start then
				local pulsing = f.pulsing and f.pulseAnim:IsPlaying()   -- (3.0.9.8) as glowOn: not on a breathing icon
				if pulsing then f.pulseAnim:Stop() end
				SP.ProcGlow_Start(h, SP:ProcGlowOptions(h, { r, g, b, 1 }, "oom", false, IconOpt(e, "glowThick") or SP.PROC_GLOW_OUT or 0.2))
				if pulsing then f.pulseAnim:Play() end
				h.spProc = true
			else
				if SP.PaintGlowShape then SP:PaintGlowShape(h.glow, shape) end
				h.glow:SetVertexColor(r, g, b)
				h.glow:Show(); h.glowAnim:Play()
			end
		end
		if fx == "pulse" or fx == "both" then
			h.copy:SetTexture(f.icon:GetTexture())
			h.copy:SetTexCoord(f.icon:GetTexCoord())
			if SP.SetIconShapeOwn then SP:SetIconShapeOwn(h.copy, IconOpt(e, "iconShape")) end   -- (Icon Shape)
			if IconOpt(e, "oomTint") == true then h.copy:SetVertexColor(color(IconOpt(e, "oomColor"), 0.45, 0.45, 1.0))
			else h.copy:SetVertexColor(1, 1, 1) end
			h.copy:Show(); h.pulseAnim:Play()
		end
		h.spOn, h.spFx, h.spGen = true, fx, optGen
		h:Show()
	end
	if hidden then
		if h.SetAlphaFromBoolean then pcall(h.SetAlphaFromBoolean, h, v) else h:SetAlpha(0) end   -- (true: shown, false: clear)
	else
		h:SetAlpha(1)
	end
end
-- one icon: asked again, painted again
function R.Oom.apply(f)
	if not (f:IsShown() and R.Oom.on(f.entry)) or SP.readyPositioning or SP.readyDemoActive then
		if f.oomSet then f.oomSet, f.oomV = nil, nil; f.lkG = nil; paintIcon(f) end
		R.Oom.fxOff(f)
		return false
	end
	local v = R.Oom.read(f.entry)
	if v == nil then return true end   -- (no answer: as it was until the game says more)
	f.oomSet, f.oomV = true, v
	f.lkG = nil; paintIcon(f)   -- the look, then the tint (paintIcon ends with it)
	R.Oom.effect(f, v)
	return true
end
function R.Oom.onEvent()
	for _, f in pairs(frames) do if f.oomSet or f.oomFx then R.Oom.apply(f) end end
end

-- (3.0.9.24, Soggy on Discord: "dimmed or not ready if you don't have a fire totem down"; the owner: "allow as option
-- dont force") Fire Nova's Dim While No Fire Totem Is Down (its menu, When Ready; off to start): the icon takes the
-- Dim look while no fire totem of yours is down, in fights too (the totem bar's own read). A hidden answer leaves it
-- as it is. Out of Range's look wins while it applies.
R.FireNova = {}
function R.FireNova.sync()
	local f = frames.firenova
	if not f then return end
	local look
	if IconOpt(f.entry, "noFireDim") == true and f:IsShown() and not SP.readyPositioning and not SP.readyDemoActive then
		local have = SP.GetElementTotemInfo and SP:GetElementTotemInfo(2)
		if issecretvalue and issecretvalue(have) then return end
		if not have then look = "dim" end
	end
	if f.noFireLook ~= look then f.noFireLook = look; paintIcon(f) end
	-- Only Show While a Fire Totem Is Down: the answer flipped, the icon follows on the next pass
	local hid = R.FireNova.hid
	R.FireNova.hides(f.entry)
	if R.FireNova.hid ~= hid then SP.readyWake = true end
end
-- (3.0.9.26, Joonetic on Discord 12-18: "I see an option to dim it when fire totem is dropped but not to completely
-- hide"; the owner: next update) Only Show While a Fire Totem Is Down (When Ready, off to start; WoW: Forever, where
-- Fire Nova needs a fire totem: on TBC Anniversary the reminder is Fire Nova Totem, itself a fire totem): the icon is
-- hidden while no fire totem of yours is down, in fights too (the totem bar's own read, as Dim's). A hidden answer
-- keeps the last one. readyPass hides it, so coming back because a totem went down is first sight: no Ready sound.
function R.FireNova.hides(e)
	if not (SPCompat.FOREVER and IconOpt(e, "noFireHide") == true) then R.FireNova.hid = nil return false end
	local have = SP.GetElementTotemInfo and SP:GetElementTotemInfo(2)
	if not (issecretvalue and issecretvalue(have)) then R.FireNova.hid = not have end
	return R.FireNova.hid == true
end

-- (3.0.9.26, Paton on Discord general 12-02: "Is it possible to the ready reminder to have the global cooldown ?")
-- Show the Global Cooldown (the page's, off to start): when a cast starts the global cooldown, the totem bar's short
-- sweep on every ready icon whose spell waits for it too. A spell with a cast time starts it when the cast starts
-- (UNIT_SPELLCAST_START), an instant one when it goes off (SUCCEEDED). Timed as the totem bar times its own
-- (ShamanPower.lua TriggerGCDSwipe): the game's global cooldown, read from a spell with no cooldown of its own (Healing
-- Wave; the totem bar's Earthbind Totem has 15 seconds of its own); in a fight on WoW: Forever, where the game hides
-- it, the cast spell's own global cooldown from its spell data, from now. Readable and not running: nothing drawn.
-- An icon drawing its own cooldown keeps that.
R.Gcd = { off = {} }
function R.Gcd.frame(f)
	local g = f.gcdSwipe
	if g then return g end
	g = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")   -- (the totem bar's own: ShamanPower.lua SetupGCDSwipes)
	g:SetAllPoints(f.icon)
	g:SetDrawEdge(true)
	g:SetDrawSwipe(true)
	g:SetSwipeColor(0, 0, 0, 0.6)
	g:SetHideCountdownNumbers(true)
	if SP.ShapeCooldown then SP:ShapeCooldown(g, "ready") end   -- Icon Shape
	f.gcdSwipe = g
	return g
end
-- the spell's own global cooldown from its spell data (plain in fights too): 0 = none; nil = can't tell
function R.Gcd.baseOf(id)
	if type(id) ~= "number" or not GetSpellBaseCooldown then return nil end
	local ok, _, ms = pcall(GetSpellBaseCooldown, id)
	if not ok or type(ms) ~= "number" or (issecretvalue and issecretvalue(ms)) then return nil end
	return ms
end
function R.Gcd.wants(f)
	local e = f.entry
	if e.stacks or e.proc or e.weaponSet or e.item or e.totem then return false end   -- (no spell of yours to wait on; 3.0.9.26: a totem's icon is its time left)
	if f.cooldown:IsShown() or f.overlay:IsShown() or (f.engineSheet and f.engineSheet:IsShown()) then return false end
	local off = R.Gcd.off[e.key]
	if off == nil then
		off = R.Gcd.baseOf(clientSpellID(e)) == 0   -- off the global cooldown (Nature's Swiftness, the racials)
		R.Gcd.off[e.key] = off
	end
	return not off
end
-- the global cooldown running now: start, duration (plain numbers), or nil (none running)
function R.Gcd.times(spellID)
	local hidden = SPCompat.AnyRestrictionActive and SPCompat.AnyRestrictionActive()
	if not hidden then
		-- a fresh read (the kept answer may be from before this cast)
		local start, duration
		if SPCompat.CooldownTableNow then
			local c = SPCompat.CooldownTableNow(331)   -- Healing Wave
			if type(c) == "table" then start, duration = c.startTime, c.duration end
		else
			start, duration = (SPCompat.GetSpellCooldown or GetSpellCooldown)(331)
		end
		if issecretvalue and (issecretvalue(start) or issecretvalue(duration)) then   -- luacheck: ignore 542
			-- hidden after all: the spell data, below
		elseif type(start) == "number" and start > 0 and type(duration) == "number" and duration > 0 and duration <= 2 then
			return start, duration
		else
			return nil   -- the game says none is running
		end
	end
	local ms = R.Gcd.baseOf(spellID)
	if not ms or ms <= 0 or ms > 2000 then ms = 1500 end
	return GetTime(), ms / 1000
end
function R.Gcd.draw(spellID)
	local start, duration = R.Gcd.times(spellID)
	if not start then return end
	for _, f in pairs(frames) do
		if f:IsShown() and R.Gcd.wants(f) then R.Gcd.frame(f):SetCooldown(start, duration); f.gcdOn = true end
	end
end
-- a cast's own spell ID, plainly, when it touches the global cooldown
function R.Gcd.spell(spellID)
	if SV().showGCD ~= true or SP:IsOff() then return nil end
	if (issecretvalue and issecretvalue(spellID)) or type(spellID) ~= "number" then return nil end
	if R.Gcd.baseOf(spellID) == 0 then return nil end   -- a cast off the global cooldown starts none
	return spellID
end
-- UNIT_SPELLCAST_START: a cast with a cast time starts the global cooldown now
function R.Gcd.start(spellID)
	local id = R.Gcd.spell(spellID)
	if not id then return end
	R.Gcd.startID, R.Gcd.startAt = id, GetTime()
	R.Gcd.draw(id)
end
-- UNIT_SPELLCAST_SUCCEEDED: an instant cast starts it now; a cast that started earlier already drew it
function R.Gcd.cast(spellID)
	local id = R.Gcd.spell(spellID)
	if not id then return end
	if R.Gcd.startID == id and GetTime() - (R.Gcd.startAt or 0) < 15 then R.Gcd.startID = nil return end
	R.Gcd.draw(id)
end
-- switched off: any sweep running goes
function R.Gcd.clear()
	for _, f in pairs(frames) do if f.gcdSwipe then f.gcdSwipe:Clear(); f.gcdOn = nil end end
end
if hooksecurefunc and SP.PLAYER_TOTEM_UPDATE then hooksecurefunc(SP, "PLAYER_TOTEM_UPDATE", function() R.FireNova.sync() end) end

-- (3.0.9.24, Darpriper on Discord: "Sometimes I still forget my keybinds") Show Keybind (each icon's own, off to
-- start): the key its spell has on your action bars, in the icon's top-right corner, read as the totem bar reads its
-- keys (the core's key scan, ShamanPower.lua ScanActionBarKeybinds; its exact pass, which passes over ShamanPower's
-- SP_ macros). Text only, so in fights too. Its events run only while an icon shows its key (Reactive Totems' way).
R.Keys = {}
function R.Keys.anyOn()
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if IconOpt(e, "showKeybind") == true then return true end
	end
	return false
end
SP.ReadyAnyKeybind = function() return R.Keys.anyOn() end   -- (the core's scan runs its exact pass for it)
-- (3.0.9.24, the owner: "SHOW KEYBINDS ON ALL READY REMINDERS THAT HAVE A KEYBIND ASSOCIATED WITH THEM") every icon
-- you press something for: a spell, Combined Shocks (the shock it shows now, following it as it cycles), Shield (the
-- shield it shows), Weapon Imbue (the imbue it shows), a Custom Reminder's item. Not what nobody presses: a buff on
-- you (Clearcasting, Elemental Devastation, a buff added by name), Maelstrom Weapon's stacks, the Weapon Set you hold.
function R.Keys.has(e)
	return not (e.weaponSet or e.proc or e.stacks or e.byName)
end
SP.ReadyHasKeybind = function(e) return R.Keys.has(e) end   -- (its menu offers the row by it)
-- the name the key is looked up by (the core's scan keys spells and items by name)
function R.Keys.name(e, f)
	if not R.Keys.has(e) then return nil end
	if e.item then
		local getItem = GetItemInfo or (C_Item and C_Item.GetItemInfo)
		return (getItem and e.item.id and getItem(e.item.id)) or e.name
	end
	local id
	if e.combo then
		local k = f and f.cycKeys and f.cycKeys[f.cycIdx or 1]
		local s = k and catalogByKey[k]
		if not s then   -- (Split, or nothing cycled yet: the first shock you know)
			for _, key in ipairs(SHOCK_FAMILY) do
				local c = catalogByKey[key]
				if c and usable(c) and playerKnows(c) then s = c break end
			end
		end
		id = s and clientSpellID(s)
	elseif e.shield then
		id = SP.ReadyShield.spell()
	elseif e.imbue then
		local idx = SV().lastImbue or (SP.DefaultImbueIndex and SP:DefaultImbueIndex()) or 1
		id = SP.WeaponImbueSpells and SP.WeaponImbueSpells[idx]
	else
		id = clientSpellID(e)
	end
	return id and SPCompat.SpellName(id) or nil
end
SP.ReadyReminderKeyName = function(e, f) return R.Keys.name(e, f) end   -- (the test round reaches it here)
function R.Keys.word(e, f)
	local name = R.Keys.name(e, f)
	if not name then return nil end
	local exact = SP.actionBarExactKeybinds
	local key = (exact and exact[name]) or (SP.actionBarKeybinds and SP.actionBarKeybinds[name])
	return key and SP.ShortKeybindText and SP.ShortKeybindText(key) or nil
end
-- the key's size: its own Keybind Size, else a quarter of the icon (9 at the least), as it always was
function R.Keys.autoSize(e)
	return math.max(9, math.floor((IconOpt(e, "iconSize") or 48) * 0.24 + 0.5))
end
function R.Keys.size(e)
	local n = tonumber(IconOpt(e, "keySize"))
	if n and n > 0 then return n end
	return R.Keys.autoSize(e)
end
SP.ReadyKeybindAutoSize = function(e) return R.Keys.autoSize(e) end   -- (its menu's slider starts there)
function R.Keys.paint(f)
	local on = IconOpt(f.entry, "showKeybind") == true
	-- turned on (its menu, Copy, a profile): the core's exact pass and the bar events, once
	if on and not (SP.actionBarExactKeybinds and R.Keys.frame and R.Keys.frame.spOn) and not R.Keys.queued and C_Timer then
		R.Keys.queued = true
		C_Timer.After(0, function()
			R.Keys.queued = nil
			if SP.UpdateButtonKeybindText then SP:UpdateButtonKeybindText() end
		end)
	end
	local word = on and R.Keys.word(f.entry, f) or nil
	if not word then
		if f.keyText then f.keyText:Hide() end
		return
	end
	local t = f.keyText
	if not t then
		t = (f.countHost or f):CreateFontString(nil, "OVERLAY")
		t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
		f.keyText = t
	end
	-- (3.0.9.24, the owner 12-17: "its very small") its own Keybind Size and Keybind Color (its menu); unset: as before
	SP:SetSPFont(t, "labels", R.Keys.size(f.entry), "OUTLINE", "Fonts\\ARIALN.TTF")
	local r, g, b = color(IconOpt(f.entry, "keyColor"), 0.9, 0.9, 0.9)
	t:SetTextColor(r, g, b, 1)
	t:SetText(word)
	t:Show()
end
function R.Keys.events(on)
	local ev = R.Keys.frame
	if not ev then
		if not on then return end
		ev = CreateFrame("Frame")
		ev:SetScript("OnEvent", function()
			if SP.IsOff and SP:IsOff() then return end
			if SP.QueueKeybindTextRefresh then SP:QueueKeybindTextRefresh() end
		end)
		R.Keys.frame = ev
	end
	if (ev.spOn or false) == on then return end
	ev.spOn = on
	for _, event in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "SPELLS_CHANGED" }) do
		if on then ev:RegisterEvent(event) else ev:UnregisterEvent(event) end
	end
end
function R.Keys.refresh()
	R.Keys.events(R.Keys.anyOn())
	for _, f in pairs(frames) do R.Keys.paint(f) end
end
-- every key scan the core runs (logins, bindings, bars, Keybind Mode) ends in UpdateButtonKeybindText
if hooksecurefunc and type(SP.UpdateButtonKeybindText) == "function" then
	hooksecurefunc(SP, "UpdateButtonKeybindText", function() R.Keys.refresh() end)
end
-- every icon, at the end of an update pass; the event only while an icon wants it
function R.Oom.sync()
	local n = 0
	for _, f in pairs(frames) do if R.Oom.apply(f) then n = n + 1 end end
	local ev = R.Oom.ev
	if n > 0 and not (ev and ev.spOn) then
		if not ev then
			ev = CreateFrame("Frame")
			ev:SetScript("OnEvent", R.Oom.onEvent)
			R.Oom.ev = ev
		end
		ev:RegisterEvent("SPELL_UPDATE_USABLE")
		ev.spOn = true
	elseif n == 0 and ev and ev.spOn then
		ev:UnregisterAllEvents()
		ev.spOn = nil
	end
end

-- ---------------------------------------------------------------------------
-- Fade Instead of Hide (D51, a Discord request): out of combat an icon with Only In
-- Combat on stays on screen at its Faded Opacity instead of hiding, so the player
-- still sees which spells are ready. f.fade is that opacity out of combat, and 1 in a
-- fight, while hidden, in Unlock UI and in the previews. It multiplies every alpha the
-- icon is given: setReady, the appearance, and on WoW: Forever the cooldown curves'
-- two inputs (plain numbers going in; the curve's answer, maybe a hidden value, still
-- goes straight to SetAlpha and is never looked at). At 1 each is today's value
-- exactly. The countdown, the sweep (the engine's numbers live in it) and the bar
-- ignore the icon's alpha, so they take the fade themselves. A faded icon lets clicks
-- through and stays quiet: no glow, pulse, sound or Ready Flash (setReady, the pass).
-- Display-only frames: none of this is protected, in a fight either.
-- ---------------------------------------------------------------------------
local FADE_GLIDE = 0.2   -- a fight ended: down to faded over this long (the totem bar's Smooth Fade)

-- an icon's Faded Opacity (its own, else the page's), inside the slider's range
local function fadedOpacity(entry)
	local v = tonumber(IconOpt(entry, "fadeOpacity")) or 0.4
	if v < 0.05 then return 0.05 elseif v > 0.9 then return 0.9 end
	return v
end

-- Only when the value changes: the three children, the mouse, and the glide's turn.
local function setFade(f, v)
	local old = f.fade or 1
	if old == v then return end
	f.fade = v
	f.cooldown:SetAlpha(v); f.bar:SetAlpha(v); f.count:SetAlpha(v)
	if v < 1 then mouseHold(f, "mouseByFade") else mouseRelease(f, "mouseByFade") end
	if old >= 1 and v < 1 and f:IsShown() then
		f.fadeGlide = true   -- full to faded on screen (a fight ended): glided once this pass set the alpha
	else
		f.fadeGlide = nil
		if f.fadeAG then f.fadeAG:Stop() end   -- back to full (a pull): at once
	end
end

-- The glide (the totem bar's playFade): the icon already has its faded alpha; an Alpha
-- animation runs from the alpha it had at full down to it and ends on the icon's own.
-- f.fadeBase is the plain alpha the pass gave it at full (nothing is read back from
-- the icon: on WoW: Forever its alpha may be a hidden value). An icon held at 0 (a
-- curve keeps it invisible while it cools) has nothing to glide. One group per icon,
-- made on its first glide; it stops by itself after FADE_GLIDE.
local function fadeGlideNow(f)
	f.fadeGlide = nil
	local base = f.fadeBase
	if not (base and base > 0.01 and f:IsShown()) then return end
	local ag = f.fadeAG
	if not ag then
		ag = f:CreateAnimationGroup()
		ag.alpha = ag:CreateAnimation("Alpha")
		ag.alpha:SetDuration(FADE_GLIDE)
		ag.alpha:SetSmoothing("IN_OUT")
		f.fadeAG = ag
	end
	ag:Stop()
	ag.alpha:SetFromAlpha(base)
	ag.alpha:SetToAlpha(base * (f.fade or 1))
	ag:Play()
end

-- ---------------------------------------------------------------------------
-- Your buff on its Ready Reminder (D52, a Discord request: "a way to show, maybe on the
-- ready reminder, that you currently have the stormstrike mana regen buff", then "a small
-- buff icon that I could track"). A spell that puts a buff on you can show that buff with
-- its icon: in the icon's corner, as its own icon (beside it, or In Its Own Spot with a
-- box of its own in Unlock UI), or as an edge round the icon; with its time left in whole
-- seconds, in WoW's gold for the last few. Each icon's own, in its right-click menu, off
-- to start. The buff is found by spell ID only (Buff.list, at the top).
--
-- WoW: Forever: nothing is read. An AuraContainer slot on "player", filtered to the buff's
-- spell IDs, has the game draw it: the game shows the slot's button only while the buff is
-- on you, gives it the buff's icon and counts its time left (gold: a color code in the
-- number formatter's text; the game writes it). Our parts hang on that button, made and
-- painted out of combat; in a fight only the container's own switch (SetEnabled) and the
-- alpha of a frame of ours (the holder) change, never the game's button or what is on it.
-- TBC Anniversary: the buff is read by its ID on UNIT_AURA (player) and drawn on frames of
-- our own; its time left is a duration text binding, or the pass where the client has none.
--
-- The holder is ours: anchored to the icon's spot (so the buff stays there while the icon
-- hides between casts, and follows the icon when it moves), on its own spot, or for the
-- edge a child of the icon (it shows and hides with the icon). The buff follows its icon's
-- Opacity, Only In Combat and Fade Instead of Hide (D51: faded, gliding down as the fight
-- ends, just like the icon), and stays off while the icons are being placed (Unlock UI) or
-- borrowed by the settings preview. Nothing runs while idle: the game draws, or UNIT_AURA.
-- ---------------------------------------------------------------------------
Buff.CORNER = { tr = { "TOPRIGHT", -4, -4 }, tl = { "TOPLEFT", 4, -4 }, br = { "BOTTOMRIGHT", -4, 4 }, bl = { "BOTTOMLEFT", 4, 4 } }
Buff.SIDES = { above = true, below = true, left = true, right = true, spot = true }
-- (3.0.9.22, Lixins on Discord 11-29: the Stormstrike buff "like maelstrom did") Wings: Maelstrom Weapon's whole emblem
-- (Blizzard's own, as Maelstrom's Wings at 5 stacks; it never builds up here), a box 3.125 x 1.5625 icon sizes, the time
-- in its middle. Only a buff with b.wings (Improved Stormstrike). Placed as its own icon is (Position, Size, its own spot).
Buff.WINGS_FILE, Buff.WINGS_W, Buff.WINGS_H = 450927, 3.125, 1.5625
function Buff.OwnLike(look) return look == "own" or look == "wings" end

function Buff.Clamp(v, lo, hi, def)
	v = tonumber(v) or def
	if v < lo then return lo elseif v > hi then return hi end
	return v
end

-- WoW: Forever: the game's AuraContainer can draw (the probe's container is the first one used)
function Buff.Engine()
	if Buff.engine ~= nil then return Buff.engine end
	Buff.engine = false
	if not IS_MAINLINE then return false end
	if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer") end
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
	if ok and c and type(c.AddAuraSlot) == "function" and type(c.SetUnit) == "function" then
		Buff.engine = true
		c:Hide()
		Buff.spare = c
	end
	return Buff.engine
end

-- The game's button (and what hangs on it) must not be touched now: a fight, or WoW: Forever
-- hiding auras. Only the engine's buffs care; Anniversary's are frames of our own.
function Buff.Locked()
	if not (IS_MAINLINE and Buff.engine ~= false) then return false end
	return SP:GameAuraButtonsLocked()   -- (a fight, or the game hiding auras: ShamanPowerFonts.lua)
end

-- WoW's gold (NORMAL_FONT_COLOR, read from the game: #FFD100 Anniversary, #FFD200 Forever)
function Buff.GoldRGB()
	local c = NORMAL_FONT_COLOR
	if c and c.GetRGB then return c:GetRGB() end
	return 1, 0.82, 0
end

-- The time left as the game writes it: whole seconds, rounded up as WoW counts down, in
-- WoW's gold under `gold` seconds (a color code in the text), minutes from a minute on.
-- One formatter per number of seconds, made once; nil where the client has none.
function Buff.Formatter(gold)
	gold = math.floor(tonumber(gold) or 0)
	local f = Buff.formatters[gold]
	if f ~= nil then return f or nil end
	Buff.formatters[gold] = false
	local S = C_StringUtil
	if not (S and S.CreateNumericRuleFormatter) then return nil end
	local ok, made = pcall(S.CreateNumericRuleFormatter)
	if not (ok and made and made.AddBreakpoint) then return nil end
	local up = Enum and Enum.NumericRuleFormatRounding and Enum.NumericRuleFormatRounding.Up or 1
	local good
	if gold > 0 then
		local r, g, b = Buff.GoldRGB()
		local code = string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
		good = pcall(made.AddBreakpoint, made, { threshold = 0, step = 1, rounding = up, format = code .. "%d|r" })
			and pcall(made.AddBreakpoint, made, { threshold = gold, step = 1, rounding = up, format = "%d" })
	else
		good = pcall(made.AddBreakpoint, made, { threshold = 0, step = 1, rounding = up, format = "%d" })
	end
	if not good then return nil end
	pcall(made.AddBreakpoint, made, { threshold = 60, format = "%dm", components = { { div = 60, step = 1, rounding = up } } })
	Buff.formatters[gold] = made
	return made
end

-- The parts, on `host` (the game's button, or a frame of ours): the backing, the buff's
-- icon and its edge (four sides, or a ring round a Rounded / Circle icon) on one frame,
-- the time left on a frame above it. Made once; Buff.Paint gives them their look.
function Buff.NewParts(host)
	local P = {}
	local art = CreateFrame("Frame", nil, host)
	art:SetAllPoints(host)
	art:EnableMouse(false)
	P.art = art
	P.bg = art:CreateTexture(nil, "BACKGROUND")
	P.bg:SetAllPoints(art)
	P.icon = art:CreateTexture(nil, "ARTWORK")
	P.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	P.edges = {}
	for i = 1, 4 do P.edges[i] = art:CreateTexture(nil, "OVERLAY") end
	P.ring = art:CreateTexture(nil, "OVERLAY")
	P.ring:Hide()
	P.wings = art:CreateTexture(nil, "ARTWORK", nil, 1)   -- (3.0.9.22) Wings
	P.wings:SetAllPoints(art)
	P.wings:Hide()
	local tf = CreateFrame("Frame", nil, host)
	tf:SetAllPoints(host)
	tf:SetFrameLevel(art:GetFrameLevel() + 3)
	tf:EnableMouse(false)
	P.text = tf
	P.time = tf:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(P.time, "alerts", 12, "OUTLINE")   -- a font at once: the game may write the time into it straight away
	P.time:SetTextColor(1, 1, 1)
	return P
end

-- Icon Shape (Ready Reminders) on the buff's backing and icon, with masks of our own: the
-- shared shape walk runs whenever a shape changes, in a fight too, and must never reach
-- the game's button (Paint runs only while the button may be touched).
function Buff.Shape(P, own)
	local shape = own
	if shape == nil then shape = SP.IconShapeOf and SP:IconShapeOf("ready") elseif shape == "default" then shape = nil end
	local file = shape and SP.IconShapeMaskFile and SP:IconShapeMaskFile(shape) or false
	if P.maskFile == file or not P.bg.AddMaskTexture then return end
	if P.maskFile then
		P.bg:RemoveMaskTexture(P.bgMask)
		P.icon:RemoveMaskTexture(P.iconMask)
	end
	P.maskFile = file
	if not file then return end
	if not P.bgMask then
		P.bgMask = P.art:CreateMaskTexture()
		P.bgMask:SetAllPoints(P.art)
		P.iconMask = P.art:CreateMaskTexture()
		P.iconMask:SetAllPoints(P.icon)
	end
	P.bgMask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	P.iconMask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	P.bg:AddMaskTexture(P.bgMask)
	P.icon:AddMaskTexture(P.iconMask)
end

-- the edge: `t` px thick, `out` px outside the parts' frame; a ring round a Rounded /
-- Circle icon (Keep Borders Square off), as the icon's own border does
function Buff.Edges(P, t, out, r, g, b, shown, own)
	local ringFile = shown and SP.BorderRingFile and SP:BorderRingFile("ready", own) or nil
	local E, art = P.edges, P.art
	for i = 1, 4 do E[i]:SetShown(shown and not ringFile) end
	if ringFile then
		P.ring:ClearAllPoints()
		P.ring:SetPoint("TOPLEFT", art, "TOPLEFT", -out, out)
		P.ring:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", out, -out)
		if P.ring.spFile ~= ringFile then P.ring:SetTexture(ringFile); P.ring.spFile = ringFile end
		P.ring:SetVertexColor(r, g, b)
		P.ring:Show()
		return
	end
	P.ring:Hide()
	if not shown then return end
	E[1]:ClearAllPoints(); E[1]:SetPoint("TOPLEFT", art, "TOPLEFT", -out, out); E[1]:SetPoint("TOPRIGHT", art, "TOPRIGHT", out, out); E[1]:SetHeight(t)
	E[2]:ClearAllPoints(); E[2]:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", -out, -out); E[2]:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", out, -out); E[2]:SetHeight(t)
	E[3]:ClearAllPoints(); E[3]:SetPoint("TOPLEFT", art, "TOPLEFT", -out, out); E[3]:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", -out, -out); E[3]:SetWidth(t)
	E[4]:ClearAllPoints(); E[4]:SetPoint("TOPRIGHT", art, "TOPRIGHT", out, out); E[4]:SetPoint("BOTTOMRIGHT", art, "BOTTOMRIGHT", out, -out); E[4]:SetWidth(t)
	for i = 1, 4 do E[i]:SetColorTexture(r, g, b, 1) end
end

-- the look of the parts for the buff's look (WoW: Forever: only while Buff.Locked() is false)
function Buff.Paint(B)
	local P = B.P
	if not P then return end
	local entry, look, s = B.entry, B.look, B.size or 24
	local ownShape = IconOpt(entry, "iconShape")   -- (Icon Shape: the spell's own, else the shared one)
	local tsz = tonumber(IconOpt(entry, "buffTimeSize")) or 0   -- Time Left Size (0: each look's own size)
	local function timeSize(auto) if tsz > 0 then return tsz end return auto end
	Buff.Shape(P, ownShape)
	if P.wings then P.wings:Hide() end   -- (3.0.9.22: Wings only shows in its own look)
	P.icon:SetAlpha(1)
	if look == "wings" and P.wings then
		-- (3.0.9.22) Wings: the emblem whole while the buff is on you, the time in its middle; no backing, edge or
		-- icon (the game still puts the buff's icon on it: kept out of sight)
		P.bg:Hide()
		P.icon:SetAlpha(0)
		Buff.Edges(P, 2, 2, 0, 0, 0, false, ownShape)
		P.wings:SetTexture(Buff.WINGS_FILE); P.wings:SetTexCoord(0, 1, 0, 1); P.wings:Show()
		SP:SetSPFont(P.time, "alerts", timeSize(math.max(10, math.floor(s * 0.3 + 0.5))), "OUTLINE")
		P.time:ClearAllPoints()
		P.time:SetPoint("CENTER", P.art, "CENTER", 0, 0)
	elseif look == "swap" then
		-- Replaces The Icon: the buff's own icon over this icon's picture while it is on (the
		-- game paints it on WoW: Forever), with the time in the corner; the icon's border and
		-- background stay as they are
		P.bg:Hide()
		P.icon:ClearAllPoints()
		P.icon:SetPoint("TOPLEFT", P.art, "TOPLEFT", 2, -2); P.icon:SetPoint("BOTTOMRIGHT", P.art, "BOTTOMRIGHT", -2, 2)
		P.icon:Show()
		Buff.Edges(P, 2, 2, 0, 0, 0, false, ownShape)
		SP:SetSPFont(P.time, "alerts", timeSize(math.max(10, math.floor(s * 0.30))), "OUTLINE")
		P.time:ClearAllPoints()
		P.time:SetPoint("BOTTOMRIGHT", P.art, "BOTTOMRIGHT", -2, 3)
	elseif look == "edge" then
		-- the icon's border, in the edge's color, with the time in the icon's corner
		P.bg:Hide(); P.icon:Hide()
		local r, g, b = color(IconOpt(entry, "buffEdgeColor"), 0, 0, 1)
		Buff.Edges(P, 2, 2, r, g, b, true, ownShape)
		SP:SetSPFont(P.time, "alerts", timeSize(math.max(10, math.floor(s * 0.30))), "OUTLINE")
		P.time:ClearAllPoints()
		P.time:SetPoint("BOTTOMRIGHT", P.art, "BOTTOMRIGHT", -2, 3)
	elseif look == "corner" then
		-- a small badge: dark backing, the buff's icon, a 1 px edge in the icon's Border Color
		P.bg:SetColorTexture(0, 0, 0, 0.85); P.bg:Show()
		P.icon:ClearAllPoints()
		P.icon:SetPoint("TOPLEFT", P.art, "TOPLEFT", 1, -1); P.icon:SetPoint("BOTTOMRIGHT", P.art, "BOTTOMRIGHT", -1, 1)
		P.icon:Show()
		local r, g, b = color(IconOpt(entry, "borderColor"), 0.2, 0.7, 1.0)
		Buff.Edges(P, 1, 1, r, g, b, true, ownShape)
		SP:SetSPFont(P.time, "alerts", timeSize(math.max(8, math.floor(s * 0.55 + 0.5))), "OUTLINE")
		P.time:ClearAllPoints()
		P.time:SetPoint("CENTER", P.art, "CENTER", 1, 0)
	else
		-- its own icon, drawn like a Ready Reminder (the icon's Background, Border and Border Color)
		local hideBg = IconOpt(entry, "hideBackground") and true or false
		local e = (s >= 24) and 2 or 1
		P.bg:SetColorTexture(0, 0, 0, 0.6); P.bg:SetShown(not hideBg)
		P.icon:ClearAllPoints()
		P.icon:SetPoint("TOPLEFT", P.art, "TOPLEFT", e, -e); P.icon:SetPoint("BOTTOMRIGHT", P.art, "BOTTOMRIGHT", -e, e)
		P.icon:Show()
		local r, g, b = color(IconOpt(entry, "borderColor"), 0.2, 0.7, 1.0)
		Buff.Edges(P, e, e, r, g, b, not hideBg and not IconOpt(entry, "hideBorder"), ownShape)
		SP:SetSPFont(P.time, "alerts", timeSize(math.max(8, math.floor(s * 0.34 + 0.5))), "OUTLINE")
		P.time:ClearAllPoints()
		P.time:SetPoint("CENTER", P.art, "CENTER", 0, 0)
	end
	if P.engine then
		P.text:SetShown(B.timeOn and true or false)   -- (the game's button shows the buff only while it is on you)
		Buff.EngineTime(B)
	else
		Buff.ShowParts(B)
	end
end

-- WoW: Forever: the game counts the time left on its button, in the gold formatter
-- (again only when the seconds of gold changed; never in a fight: Buff.Locked)
function Buff.EngineTime(B)
	local P = B.P
	if not (P and P.engine and B.entry.buff.timed) then return end
	local gold = B.gold or 3
	if B.goldSet == gold then return end
	if pcall(P.button.SetDurationText, P.button, P.time, { textFormatter = Buff.Formatter(gold) }) then B.goldSet = gold end
end

-- WoW: Forever: the game's button for the buff, made with the container (out of combat)
function Buff.Init(B, button)
	button:ClearAllPoints()
	button:SetAllPoints(B.frame)
	if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end
	if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, false) end
	local P = Buff.NewParts(button)
	P.engine, P.button = true, button
	B.P = P
	Buff.Paint(B)
	SP:SPFontGameOwned(P.time)   -- on the game's button: a font change waits out fights and hidden auras
	pcall(button.SetIcon, button, P.icon)   -- the game puts the buff's own icon on it
end

-- WoW: Forever: the container, one slot for the buff (out of combat, once; three tries)
function Buff.Build(B)
	local h, c = B.frame, Buff.spare
	if c then
		Buff.spare = nil
		c:SetParent(h)
		c:Show()
	else
		local ok, made = pcall(CreateFrame, "AuraContainer", nil, h, "CustomAuraContainerTemplate")
		c = ok and made and type(made.AddAuraSlot) == "function" and made or nil
	end
	if not c then B.fails = (B.fails or 0) + 1 return false end
	c:ClearAllPoints()
	c:SetSize(1, 1)
	c:SetPoint("CENTER", h, "CENTER", 0, 0)
	c:SetFrameLevel(h:GetFrameLevel() + 1)
	-- WoW's Edit Mode fills aura displays with made-up auras while it is open: never this one
	if c.SetEditModePreviewEnabled then pcall(c.SetEditModePreviewEnabled, c, false) end
	local ok = pcall(c.AddAuraSlot, c, "buff", "HELPFUL", {
		candidateFilters = { includeSpellIDs = B.entry.buff.map },
		initializeFrame = function(button) Buff.Init(B, button) end,
	})
	if not (ok and B.P) then
		pcall(c.SetEnabled, c, false)
		c:Hide()
		B.P = nil   -- (parts on a refused slot's button are never used)
		B.fails = (B.fails or 0) + 1
		return false
	end
	pcall(c.SetUnit, c, "player")
	pcall(c.SetEnabled, c, false)   -- on only while the buff may show (Buff.Switch)
	B.c, B.on = c, false
	return true
end

-- a buff's display (the holder, ours): made the first time its look is turned on
function Buff.Make(entry)
	local h = CreateFrame("Frame", "ShamanPowerReadyBuff_" .. entry.key, UIParent)
	h:SetSize(1, 1)
	h:EnableMouse(false)
	h:SetAlpha(0)
	local B = { entry = entry, key = entry.key, frame = h, look = "off", on = false, alpha = 0, fade = 1 }
	Buff.of[entry.key] = B
	return B
end

-- Its own icon's place: beside the Ready Reminder (Side), or its own spot (In Its Own Spot:
-- where Unlock UI put it; above the icon until it is moved there)
function Buff.PlaceOwn(B, f)
	local h, side, gap = B.frame, B.side, SV().spacing or 8
	if side == "spot" then
		local rec = SV().buffPositions[B.key]
		if type(rec) == "table" and SP.ApplyPositionRecord and SP:ApplyPositionRecord(h, rec) then return end
		side = "above"
	end
	if side == "below" then h:SetPoint("TOP", f, "BOTTOM", 0, -gap)
	elseif side == "left" then h:SetPoint("RIGHT", f, "LEFT", -gap, 0)
	elseif side == "right" then h:SetPoint("LEFT", f, "RIGHT", gap, 0)
	else h:SetPoint("BOTTOM", f, "TOP", 0, gap) end
end

-- One buff's look and place, after a setting changed (WoW: Forever: out of combat, and
-- not while the game hides auras: then right after, Buff.Flush). Off: switched off at once.
function Buff.Layout(entry)
	local b = entry.buff
	if not b then return end
	local B = Buff.of[entry.key]
	local look = IconOpt(entry, "buffLook")
	if look ~= "corner" and look ~= "own" and look ~= "edge" and look ~= "swap" and not (look == "wings" and b.wings) then look = "off" end
	if look == "off" or not usable(entry) or not SV().enabled then   -- (Ready Reminders off: nothing made either)
		if B then B.look = "off"; Buff.Switch(B, false, 0) end
		return
	end
	if IS_MAINLINE and Buff.engine == nil and not InCombatLockdown() then Buff.Engine() end
	-- a fight: it all waits. The game hiding auras out of a fight: a container already made
	-- waits to be painted again, but a new one is made now (as Compact's shield line does)
	if Buff.Locked() and (InCombatLockdown() or (B and B.c)) then Buff.dirty = true return end
	B = B or Buff.Make(entry)
	local f = frames[entry.key] or SP:CreateReadyReminderFrame(entry)
	local h = B.frame
	local S = IconOpt(entry, "iconSize") or 48
	local side = IconOpt(entry, "buffSide")
	B.look = look
	B.side = Buff.OwnLike(look) and (Buff.SIDES[side] and side or "above") or nil
	B.timeOn = b.timed and IconOpt(entry, "buffTime") ~= false
	B.gold = math.floor(Buff.Clamp(IconOpt(entry, "buffGoldUnder"), 0, 10, 3))
	local parent = (look == "edge" or look == "swap") and f or UIParent
	if h:GetParent() ~= parent then h:SetParent(parent) end
	h:SetFrameStrata(f:GetFrameStrata())
	h:SetFrameLevel(f:GetFrameLevel() + 10)
	h:ClearAllPoints()
	if look == "edge" or look == "swap" then
		h:SetAllPoints(f)
		B.size = S
	elseif look == "corner" then
		local s = math.floor(S * Buff.Clamp(IconOpt(entry, "buffSize"), 0.3, 0.7, 0.45) + 0.5)
		h:SetSize(s, s)
		B.size = s
		local c = Buff.CORNER[IconOpt(entry, "buffCorner")] or Buff.CORNER.tr
		h:SetPoint("CENTER", f, c[1], c[2], c[3])
	elseif look == "wings" then   -- (3.0.9.22) the emblem's box, its Size as its own icon's
		local k = Buff.Clamp(IconOpt(entry, "buffOwnSize"), 0.3, 1, 1)
		local hh = math.floor(S * Buff.WINGS_H * k + 0.5)
		h:SetSize(math.floor(S * Buff.WINGS_W * k + 0.5), hh)
		B.size = hh
		Buff.PlaceOwn(B, f)
	else
		local s = math.floor(S * Buff.Clamp(IconOpt(entry, "buffOwnSize"), 0.3, 1, 1) + 0.5)
		h:SetSize(s, s)
		B.size = s
		Buff.PlaceOwn(B, f)
	end
	if B.c then
		B.c:SetFrameLevel(h:GetFrameLevel() + 1)
		Buff.Paint(B)
	elseif Buff.engine and (B.fails or 0) < 3 then
		-- the game's container (B.P is painted by its button's Init). Refused: tried again on the
		-- next layout; the third refusal goes on to frames of our own at once (below)
		if not Buff.Build(B) and B.fails < 3 then return end
	end
	if not B.c then
		-- TBC Anniversary, or the game's container refused three times: frames of our own
		-- (WoW: Forever then shows the buff out of combat only: in a fight it cannot be read)
		if not B.P then B.P = Buff.NewParts(h) end
		Buff.Paint(B)
		if B.on then   -- a new look, Time Left or gold: the buff as it is now, its time started again
			B.bindOn, B.ticking = nil, nil
			Buff.Read(B)
		end
	end
	B.ready = true
end

-- this game's buffs by name, for the settings page's text (what a search finds)
function Buff.Names()
	local t = {}
	for i = 1, #Buff.list do t[i] = Buff.list[i].buff.label end
	return table.concat(t, ", ")
end

function Buff.LayoutAll()
	for i = 1, #Buff.list do Buff.Layout(Buff.list[i]) end
	Buff.Events()
end

-- WoW: Forever: what waited for the end of a fight (or for the game to show auras again)
function Buff.Flush()
	if not Buff.dirty or Buff.Locked() then return end
	Buff.dirty = nil
	Buff.LayoutAll()
	SP:UpdateReadyReminders()   -- (the pass switches them on)
end

-- On or off (in a fight too): the container's own switch (WoW: Forever) or our parts
-- (Anniversary), and the holder's alpha. The pass calls it with what the icon allows.
function Buff.Switch(B, on, alpha)
	alpha = on and alpha or 0
	if B.on ~= on then
		B.on = on
		if B.c then
			pcall(B.c.SetEnabled, B.c, on)
			if on then pcall(B.c.UpdateAllAuras, B.c) end
		elseif on then
			Buff.Read(B)
		else
			Buff.Hide(B)
		end
	end
	if B.alpha ~= alpha then
		B.alpha = alpha
		if B.ag then B.ag:Stop() end
		B.frame:SetAlpha(alpha)
	end
end

-- a fight ended and the icon fades (D51): the buff glides down with it, over the same 0.2 s
function Buff.Glide(B, from, to)
	if not (from and from > 0.01) then return end
	local ag = B.ag
	if not ag then
		ag = B.frame:CreateAnimationGroup()
		ag.alpha = ag:CreateAnimation("Alpha")
		ag.alpha:SetDuration(FADE_GLIDE)
		ag.alpha:SetSmoothing("IN_OUT")
		B.ag = ag
	end
	ag:Stop()
	ag.alpha:SetFromAlpha(from)
	ag.alpha:SetToAlpha(to)
	ag:Play()
end

-- What the icon allows its buff now: on, the holder's alpha, the fade. As the icon: the
-- spell switched on and known (In Its Own Spot: its own, the icon need not be on), Only In
-- Combat (hidden out of combat, or faded with Fade Instead of Hide), Opacity. The edge is
-- on the icon itself: the icon's own alpha carries all of that to it.
-- In the icon's corner or beside it, the buff goes only where its icon can be: never with
-- Show: Never (the icon is never on screen), and in a grid not while the icon is hidden
-- (its cell goes to the next icon, and the buff would sit on that spell). WoW: Forever: an
-- icon a cooldown keeps invisible stays shown, in a free cell after the ones on screen
-- (gridBefore), so its buff shows there and on no other icon. Our own frame's IsShown only.
function Buff.Wanted(entry, B, inCombat)
	if not usable(entry) then return false, 0, 1 end
	local ownSpot = Buff.OwnLike(B.look) and B.side == "spot"
	if not ownSpot and not (spellOn(entry) and playerKnows(entry) and placed(entry)) then return false, 0, 1 end
	if not ownSpot and B.look ~= "edge" and B.look ~= "swap" then
		if IconOpt(entry, "mode") == "flash" then return false, 0, 1 end
		if gridOn() and not (frames[entry.key] and frames[entry.key]:IsShown()) then return false, 0, 1 end
		if gridOn() and Buff.OwnLike(B.look) then return false, 0, 1 end   -- (beside the icon in a grid = on its neighbor)
	end
	local fade = 1
	if not inCombat and IconOpt(entry, "onlyInCombat") then
		if IconOpt(entry, "fadeInsteadOfHide") and IconOpt(entry, "mode") ~= "flash" then fade = fadedOpacity(entry)
		else return false, 0, 1 end
	end
	if B.look == "edge" or B.look == "swap" then return true, 1, 1 end
	if SP.TownHides and SP:TownHides("rr") then   -- (A27) Out Of The Way: a buff on its own frame follows the rule itself
		if SP:TownFades() then fade = fade * SP:TownFadeAlpha() else return false, 0, 1 end
	end
	return true, (IconOpt(entry, "opacity") or 1) * fade, fade
end

-- Every pass (readyPass, 5 a second while something counts down, else once a second and on
-- the wake events): each buff on or off. allOff: the icons are hidden, placed or previewed.
-- Returns true while a buff's time is counted here (Anniversary without a binding).
function Buff.Pass(inCombat, allOff)
	allOff = allOff or Buff.placing
	local ticks, now = false, nil
	for i = 1, #Buff.list do
		local entry = Buff.list[i]
		local B = Buff.of[entry.key]
		if B then
			local on, alpha, fade = false, 0, 1
			if not allOff and B.ready and B.look ~= "off" then on, alpha, fade = Buff.Wanted(entry, B, inCombat) end
			local glide = on and B.on and (B.fade or 1) >= 1 and fade < 1   -- a fight ended: down to faded, as the icon
			B.fade = fade
			Buff.Switch(B, on, alpha)
			if glide then Buff.Glide(B, alpha / fade, alpha) end
			if B.ticking and B.on and B.shown then
				now = now or GetTime()
				Buff.TickText(B, now)
				ticks = true
			end
		end
	end
	return ticks
end

-- ---- TBC Anniversary (and WoW: Forever without the engine): read by spell ID ----------
-- found, icon, duration, expirationTime of the buff on you; nothing when it is not (or when
-- the game hides it: a hidden value is never looked at)
function Buff.FindAura(b)
	local A = C_UnitAuras
	local secret = issecretvalue or function() return false end
	if A and A.GetPlayerAuraBySpellID then
		for i = 1, #b.ids do
			local ok, a = pcall(A.GetPlayerAuraBySpellID, b.ids[i])
			if ok and type(a) == "table" and not secret(a) then
				local dur, exp = a.duration, a.expirationTime
				if secret(dur) or secret(exp) or secret(a.icon) then return false end
				return true, a.icon, tonumber(dur) or 0, tonumber(exp) or 0
			end
		end
		return false
	end
	if not SPCompat.UnitBuff then return false end
	for i = 1, 40 do
		local name, icon, _, _, dur, exp, _, _, _, spellID = SPCompat.UnitBuff("player", i)
		if not name then break end
		if not secret(spellID) and b.map[spellID] then
			if secret(dur) or secret(exp) then return false end
			return true, icon, tonumber(dur) or 0, tonumber(exp) or 0
		end
	end
	return false
end

function Buff.ShowParts(B)
	local P = B.P
	if not P then return end
	P.art:SetShown(B.shown and true or false)
	P.text:SetShown((B.shown and B.timeOn and B.timedNow) and true or false)
end

-- the time left drawn by the game from numbers of ours (a duration text binding, with the
-- gold formatter); false where the client has neither (the pass writes it then)
function Buff.TimeBinding(B, start, duration)
	-- Buff Timers (ShamanPowerCountdown.lua): the game colors the time by what is left; the gold steps aside
	local cc = SP.CountdownOn and SP:CountdownOn("ready", "buff") or false
	local gold = cc and 0 or B.gold
	local f = Buff.Formatter(gold)
	if not f then return false end
	if B.bind == nil then
		B.bind = false
		local D = C_DurationUtil
		if D and D.CreateDurationTextBinding and D.CreateDuration then
			local ok, bnd = pcall(D.CreateDurationTextBinding)
			local okD, d = pcall(D.CreateDuration)
			if ok and bnd and okD and d and pcall(bnd.SetFontString, bnd, B.P.time) then
				if bnd.SetExpiredText then pcall(bnd.SetExpiredText, bnd, "") end
				B.bind, B.dur = bnd, d
			end
		end
	end
	local bnd = B.bind
	if not bnd then return false end
	if B.bindGold ~= gold then
		if not pcall(bnd.SetFormatter, bnd, f) then return false end
		B.bindGold = gold
	end
	local ccv = cc and SP:CountdownVersion() or 0
	if B.bindCC ~= ccv then
		B.bindCC = ccv
		local P = SP.CountdownCurveProperty and SP:CountdownCurveProperty()   -- the time left in percent
		local curve = cc and SP.CountdownCurve and SP:CountdownCurve("buff")
		if curve and P then pcall(bnd.SetTextColorCurve, bnd, curve, P)
		elseif bnd.ClearTextColorCurve then pcall(bnd.ClearTextColorCurve, bnd) end
	end
	B.P.time:SetTextColor(1, 1, 1)
	return pcall(B.dur.SetTimeFromStart, B.dur, start, duration) and pcall(bnd.SetDuration, bnd, B.dur)
		and pcall(bnd.SetEnabled, bnd, true)
end

function Buff.StopTime(B)
	if B.bind then pcall(B.bind.SetEnabled, B.bind, false) end
	B.ticking, B.sec = nil, nil
	if B.P then B.P.time:SetText("") end
end

-- the time left written by the pass (a client with no binding): once a second, gold at the end
function Buff.TickText(B, now)
	local left = (B.exp or 0) - now
	local sec = (left > 0) and math.ceil(left) or 0
	if B.sec == sec then return end
	B.sec = sec
	local t = B.P.time
	if sec <= 0 then t:SetText("") return end
	if sec >= 60 then t:SetText(string.format("%dm", math.ceil(left / 60))) else t:SetText(string.format("%d", sec)) end
	if SP.CountdownOn and SP:CountdownOn("ready", "buff") then t:SetTextColor(SP:CountdownColor(left, B.total or left, "buff"))   -- Buff Timers
	elseif (B.gold or 0) > 0 and left < B.gold then t:SetTextColor(Buff.GoldRGB()) else t:SetTextColor(1, 1, 1) end
end

-- the buff as it is on you now (on UNIT_AURA, and when the buff is switched on)
function Buff.Read(B)
	if B.c or not B.P then return end
	local found, icon, dur, exp = Buff.FindAura(B.entry.buff)
	if not found then Buff.Hide(B) return end
	B.shown = true
	B.P.icon:SetTexture(icon or GetSpellTextureC(B.entry.buff.ids[1]) or 136243)
	B.timedNow = (dur or 0) > 0 and (exp or 0) > 0
	B.total = dur   -- (Countdown Colors: the whole length, for the share left)
	if B.timeOn and B.timedNow then
		if B.exp ~= exp or not (B.ticking or B.bindOn) then
			B.exp = exp
			if Buff.TimeBinding(B, exp - dur, dur) then
				B.ticking, B.bindOn = nil, true
			else
				B.ticking, B.bindOn, B.sec = true, nil, nil
				Buff.TickText(B, GetTime())
				SP.readyWake = true   -- the pass counts it down from now (five times a second)
			end
		end
	else
		Buff.StopTime(B)
		B.bindOn = nil
	end
	Buff.ShowParts(B)
end

function Buff.Hide(B)
	B.shown, B.exp, B.bindOn = nil, nil, nil
	Buff.StopTime(B)
	Buff.ShowParts(B)
end

function Buff.OnAura()
	for i = 1, #Buff.list do
		local B = Buff.of[Buff.list[i].key]
		if B and B.on and not B.c then Buff.Read(B) end
	end
end

-- Countdown Colors switched or changed (ShamanPowerCountdown.lua): every timed buff's text starts over
function SP:ReadyCountdownChanged()
	-- the icons' cooldown numbers: the engine's feed starts over (the number on the addon's text, or the game's own)
	for _, f in pairs(frames) do
		SP:ReadyUnbindCount(f)
		if f.count and f.count.spCdBucket then f.count.spCdBucket = nil; f.count:SetTextColor(1, 1, 1) end
		f.ecdOn = nil
		if styleEngine and f.cooldown then styleEngine(f) end
	end
	for i = 1, #Buff.list do
		local B = Buff.of[Buff.list[i].key]
		if B then
			B.bindGold, B.bindCC, B.sec = nil, nil, nil
			if B.on and not B.c then
				B.bindOn, B.ticking = nil, nil
				Buff.Read(B)
			end
		end
	end
end

-- The events: UNIT_AURA (player) while a buff is read here; the end of a fight while
-- something waits for it (WoW: Forever).
Buff.ev = CreateFrame("Frame")
Buff.ev:SetScript("OnEvent", function(_, event, unit)
	if event == "UNIT_AURA" then
		if unit == "player" then Buff.OnAura() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		Buff.Flush()
	end
end)
function Buff.Events()
	local ev, read = Buff.ev, false
	if SV().enabled then
		for _, B in pairs(Buff.of) do
			if B.look ~= "off" and B.P and not B.c then read = true break end
		end
	end
	if read ~= (ev.read or false) then
		ev.read = read
		if read then
			if not pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player") then ev:RegisterEvent("UNIT_AURA") end
		else
			ev:UnregisterEvent("UNIT_AURA")
		end
	end
	if Buff.dirty then ev:RegisterEvent("PLAYER_REGEN_ENABLED") else ev:UnregisterEvent("PLAYER_REGEN_ENABLED") end
end
if SPCompat.OnUnrestricted then SPCompat.OnUnrestricted(function() Buff.Flush() end) end

-- ---- what the menu says (the plain line before it can show) --------------------------
-- WoW: Forever: the talent, by its spell ID, else its node's rank in your talents
function Buff.KnowsTalent(b)
	if SPCompat.KnowsSpellID(b.talent) then return true end
	local CT, T = C_ClassTalents, C_Traits
	if not (b.node and CT and CT.GetActiveConfigID and T and T.GetNodeInfo) then return false end
	local secret = issecretvalue or function() return false end
	local ok, cfg = pcall(CT.GetActiveConfigID)
	if not ok or secret(cfg) or type(cfg) ~= "number" then return false end
	local ok2, info = pcall(T.GetNodeInfo, cfg, b.node)
	if not ok2 or type(info) ~= "table" then return false end
	local rank = info.activeRank
	if secret(rank) or type(rank) ~= "number" then rank = info.ranksPurchased end
	return not secret(rank) and type(rank) == "number" and rank > 0
end

-- TBC Anniversary: four pieces of the set on (by item ID), else the bonus itself on you
function Buff.HasSetBonus(b)
	local n = 0
	if GetInventoryItemID then
		for slot = 1, 19 do
			local id = GetInventoryItemID("player", slot)
			if id and b.setMap[id] then n = n + 1 end
		end
	end
	if n >= 4 then return true end
	local A = C_UnitAuras
	if A and A.GetPlayerAuraBySpellID then
		local ok, a = pcall(A.GetPlayerAuraBySpellID, b.setBonus)
		if ok and type(a) == "table" then return true end
	end
	return SPCompat.KnowsExactSpellID and SPCompat.KnowsExactSpellID(b.setBonus) or false
end

-- the set's name in the game's language
function Buff.SetName(b)
	local I = C_Item
	if I and I.GetItemSetInfo then
		local ok, name = pcall(I.GetItemSetInfo, b.setID)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	return b.setName
end

-- ---- In Its Own Spot: Unlock UI's box (a still copy of the buff, as the flash's own spots) ----
-- where the spot starts: above its icon (until moved)
function Buff.DefaultSpot(entry, s)
	local f = frames[entry.key] or SP:CreateReadyReminderFrame(entry)
	local cx, cy = f:GetCenter()
	if not cx then return { anchor = "CENTER", x = 0, y = -80 } end
	local fs = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local S = IconOpt(entry, "iconSize") or 48
	cx, cy = cx * fs, (cy + S / 2 + (SV().spacing or 8)) * fs + s / 2
	return { anchor = "CENTER", x = cx - UIParent:GetWidth() / 2, y = cy - UIParent:GetHeight() / 2 }
end

function Buff.Proxy(key)
	local entry = catalogByKey[key]
	if not (entry and entry.buff) then return nil end
	local p = Buff.proxies[key]
	if not p then
		p = CreateFrame("Frame", nil, UIParent)
		p:SetFrameStrata("HIGH")
		p.icon = p:CreateTexture(nil, "ARTWORK")
		p.icon:SetAllPoints(p)
		p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		p.spBuffKey = key
		p.spMoverLabel = entry.buff.label .. " Buff"   -- Unlock UI's box (the menu's name for it)
		p:Hide()
		Buff.proxies[key] = p
	end
	local s = math.floor((IconOpt(entry, "iconSize") or 48) * Buff.Clamp(IconOpt(entry, "buffOwnSize"), 0.3, 1, 1) + 0.5)
	if IconOpt(entry, "buffLook") == "wings" and entry.buff.wings then   -- (3.0.9.22) Wings: the emblem's box, the emblem
		local w = math.floor(s * Buff.WINGS_W + 0.5)
		s = math.floor(s * Buff.WINGS_H + 0.5)
		p:SetSize(w, s)
		p.icon:SetTexture(Buff.WINGS_FILE); p.icon:SetTexCoord(0, 1, 0, 1)
	else
		p:SetSize(s, s)
		p.icon:SetTexture(GetSpellTextureC(entry.buff.ids[1]) or 136243); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	p.icon:SetAlpha(0.6)
	local rec = SV().buffPositions[key]
	if type(rec) ~= "table" then rec = Buff.DefaultSpot(entry, s) end
	if not (SP.ApplyPositionRecord and SP:ApplyPositionRecord(p, rec)) then
		p:ClearAllPoints()
		p:SetPoint("CENTER", UIParent, "CENTER", 0, -80)
	end
	return p
end

-- the buffs shown In Their Own Spot (Move This Buff: that one only)
function Buff.SpotKeys(out)
	for _, entry in ipairs(Buff.list) do
		if usable(entry) and (Buff.moveOnly == nil or Buff.moveOnly == entry.key)
			and Buff.OwnLike(IconOpt(entry, "buffLook")) and IconOpt(entry, "buffSide") == "spot" then
			out[#out + 1] = entry.key
		end
	end
	return out
end

-- The look while it cools: the icon's Gray Out The Icon and Opacity While On
-- Cooldown. An icon set to "only while on cooldown" in its menu before these were
-- its own (3.0.5) looks as the page did in that mode: no gray, full opacity.
local function coolingLook(f)
	local e = f.entry
	if IconOpt(e, "ownMode") == "cooldown" and not IconOpt(e, "ownCoolLook") then return false, 1 end
	return IconOpt(e, "desaturate") ~= false, IconOpt(e, "dimOpacity") or 0.35
end

local Reset = { SLACK = 1.0 }   -- (A25, below) When The Cooldown Resets: one table (this file is near Lua's 200 locals)
R.FlashTab = {}                 -- (A26, below) the Ready Flash tab: its page, its switch per spell, the one-time move (no local left for it)
R.WeaponSet = {}                -- (A28, below) Weapon Set: what you hold, its icon and word, the swap
local function setReady(f, ready)
	local fade = f.fade or 1   -- (D51: below 1 only while faded out of combat)
	-- (3.0.9.24) Glow For (Seconds): a new moment (ready, or the cooldown starting) plays the glow again
	if f.glowReadyState ~= ready then f.glowReadyState, f.glowSpent, f.glowAt = ready, nil, nil end
	if ready then
		setDesat(f, false)
		f.cooldown:Hide(); f.overlay:Hide(); f.bar:Hide(); SP:ReadyUnbindCount(f); f.count:SetText(""); f.countShown = nil
		f.ecdOn, f.ecdDur, f.readyDur, f.readyDurStart, f.realDone = nil, nil, nil, nil, nil
		curveMouseBack(f)
		if f.engineSheet then f.engineSheet:Hide() end
		local a = IconOpt(f.entry, "opacity") or 1
		f:SetAlpha(a * fade); f.fadeBase = a
		-- faded: quiet; (3.0.9.26) a totem down: no Effect (it plays when the totem runs out, ShamanPower_ReadyTotems.lua)
		if fade < 1 or f.entry.totem then stopGlowPulse(f) else playEffects(f) end
		if f.entry.combo then shockIcon(f, true) end
	else
		local gray, dim = coolingLook(f)
		setDesat(f, gray)
		if Reset.stop then Reset.stop(f) end   -- (A25) on cooldown again: the reset's burst and word off
		f:SetAlpha(dim * fade); f.fadeBase = dim
		-- (3.0.9.26) a totem that has just run out: its Effect while it stays on screen (f.totemFx)
		if IconOpt(f.entry, "mode") == "cooldown" or f.totemFx then
			-- runs on untouched each pass: only a change starts or stops it (faded: quiet)
			if fade < 1 then stopGlowPulse(f) else playEffects(f) end
			if f.entry.combo then showCastShock(f) end   -- Shocks: no cycling while not ready
		else
			stopEffects(f)
		end
	end
end

-- A value that is plainly true or false (a hidden value is neither).
local function plainBool(v)
	if issecretvalue and issecretvalue(v) then return false end
	return type(v) == "boolean"
end

-- A cooldown's length: the run the estimate saw, else the length learned from the
-- game, else the spell's base cooldown (a cooldown the game's flags reported with no
-- run of ours).
local function soundLength(entry, duration)
	if type(duration) == "number" and duration > GCD_MAX then return duration end
	local id = clientSpellID(entry)
	if not id then return 0 end
	local name = SPCompat.SpellName(id)
	local shadow = SPCompat and SPCompat.shadowCooldowns
	local learned = shadow and name and shadow[name]
	if type(learned) == "table" and type(learned.duration) == "number" then return learned.duration end
	if GetSpellBaseCooldown then
		local ok, ms = pcall(GetSpellBaseCooldown, id)
		if ok and type(ms) == "number" and not (issecretvalue and issecretvalue(ms)) then return ms / 1000 end
	end
	return 0
end

-- The icon's own Sound When Ready and sound, else the page's. WoW: Forever: one
-- sound per icon per second at most (the same edge reported twice).
local SOUND_GAP = 1.0
-- (3.0.9.9) Whatever its cooldown: the page's Sound When Ready too, the shocks' 6 seconds as well (its
-- Minimum Cooldown, 20 seconds, is gone, as Ready Flash's is)
local function readySound(f)
	local entry = f.entry
	if not IconOpt(entry, "soundOnReady") then return end
	if SP.TownHides and SP:TownHides("rr") then return end   -- (A27) Out Of The Way: quiet (a flash-only spell reaches here)
	if IS_MAINLINE then
		local now = GetTime()
		if f.soundAt and now - f.soundAt < SOUND_GAP then return end
		f.soundAt = now
	end
	if SP.PlaySoundWithVolume and SP.GetSoundFile then
		SP:PlaySoundWithVolume(SP:GetSoundFile(IconOpt(entry, "soundName") or "Raid Warning"), IconOpt(entry, "soundVolume") or 100, true)
	end
end

-- ---------------------------------------------------------------------------
-- Ready Flash (D38; a Discord request: Doom Cooldown Pulse). When a spell is
-- ready, or Flash Early seconds before, a big copy of its icon flashes on the
-- flash's own spot (the middle of the screen, a little above the character,
-- until Unlock UI moves it) and fades away. One frame, made the first time it
-- is needed and reused; it never takes a click. A spell ready while another
-- flash plays waits its turn. The motion is ours, a step each frame while a flash
-- plays (so it looks the same on every client), and nothing runs while none does.
-- The flash is the icon in the page's Look (background, border, its shape, the
-- ready glow) at Flash Size: no colors of its own.
-- ---------------------------------------------------------------------------
local FLASH_X, FLASH_Y = 0, 150
-- each animation: how long it takes to come in, how fast it fades in, the size it
-- starts at, and Pop's size past full before it settles (seconds; 1 = Flash Size)
local FLASH_MOTION = {
	grow = { inT = 0.32, fadeIn = 0.08, from = 0.35 },
	pop = { inT = 0.36, fadeIn = 0.05, from = 0.45, over = 1.3 },
	fade = { inT = 0.2, fadeIn = 0.2 },
}
local flashFrame        -- the spot (Unlock UI's box); flashFrame.body is what flashes
local flashQueue = {}   -- catalog entries waiting their turn, oldest first
local flashPlaying      -- the entry on screen now
local flashSampleOn     -- Unlock UI: a still sample sits on the spot

local function applyFlashPos()
	local f = flashFrame
	if not f then return end
	local rec = SV().flashPos
	if not (rec and SP.ApplyPositionRecord and SP:ApplyPositionRecord(f, rec)) then
		f:ClearAllPoints()
		f:SetPoint("CENTER", UIParent, "CENTER", FLASH_X, FLASH_Y)
	end
end

local function saveFlashPos(frame)
	frame = frame or flashFrame
	if not frame then return end
	local rec = SP.GetPositionRecord and SP:GetPositionRecord(frame)
	if rec then SV().flashPos = rec end
	applyFlashPos()
end

-- the texture and words the flash shows for a catalog entry (Combined Shocks:
-- the shock its icon shows now)
local function flashArt(entry)
	local f = frames[entry.key]
	if entry.combo then
		local idx = f and f.cycIdx or 1
		local tex = f and f.cycTex and f.cycTex[idx]
		local k = f and f.cycKeys and f.cycKeys[idx]
		local e = k and catalogByKey[k]
		return tex or GetSpellTextureC(8042) or 136024, e and e.name or entry.name
	end
	if entry.imbue then return imbueIcon(), entry.name end
	if entry.shield then return SP.ReadyShield.icon(), entry.name end   -- (3.0.9.17)
	if entry.weaponSet then return R.WeaponSet.icon(), R.WeaponSet.word() end   -- (A28)
	-- (3.0.9.20, Kai) Clearcasting: the buff's own picture (the entry is the talent's)
	if entry.proc then return (entry.proc.buff and GetSpellTextureC(entry.proc.buff)) or entry.proc.icon or 136170, entry.name end   -- (a buff added by name, never seen: no ID yet)
	if entry.item then return entry.item.icon or 134400, entry.name end   -- (3.0.9.24) a Custom Reminder's item
	local id = clientSpellID(entry)
	return id and GetSpellTextureC(id) or 136024, entry.name
end

local flashDone   -- (below) a flash has faded: the next one in line, if any

-- One flash player: the frame on its spot and the body that flashes. The shared spot's
-- player is Unlock UI's "Ready Flash" box; a spell with a spot of its own gets its own
-- player, so flashes on different spots play at the same time.
local function newFlashFrame(name)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetFrameStrata("HIGH")
	f:SetSize(96, 96)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(false)   -- a flash never takes a click
	local body = CreateFrame("Frame", nil, f)
	body:SetPoint("CENTER", f, "CENTER", 0, 0)   -- sized with the flash, scaled around its middle
	body:SetSize(96, 96)
	body:EnableMouse(false)
	f.body = body
	local bg = body:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(body); bg:SetColorTexture(0, 0, 0, 0.6)
	body.bg = bg
	local icon = body:CreateTexture(nil, "ARTWORK")
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	body.icon = icon
	-- the border: four plain edges (a backdrop's corner pieces came apart under Pop's
	-- quick size change and drew past the corners)
	local border = CreateFrame("Frame", nil, body)
	border:EnableMouse(false)
	border.edges = {}
	for i = 1, 4 do border.edges[i] = border:CreateTexture(nil, "OVERLAY") end
	body.border = border
	local glow = body:CreateTexture(nil, "OVERLAY", nil, 1)
	glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	if SP.ShapeGlow then SP:ShapeGlow(glow, "alert") end   -- Glow Shape
	glow:SetBlendMode("ADD")
	body.glow = glow
	if SP.ShapeIconTexture then   -- Icon Shape (Ready Reminders): the icon and its backing
		SP:ShapeIconTexture(icon, icon, "ready")
		SP:ShapeIconTexture(bg, body, "ready")
	end
	local label = body:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(label, "alerts", 15, "OUTLINE")
	label:SetTextColor(1, 0.82, 0)
	label:Hide()
	body.label = label
	body.spPlayer = f
	body:Hide()
	f:Hide()
	return f
end

local function ensureFlash()
	if flashFrame then return flashFrame end
	flashFrame = newFlashFrame("ShamanPowerReadyFlash")
	flashFrame.spMoverLabel = "Ready Flash"   -- Unlock UI's box
	applyFlashPos()
	return flashFrame
end

local ownPlayers = {}   -- [catalog key] = the player of a spell with its own spot, made on its first flash
local playersOn = {}    -- [player] = true while it shows a flash

-- the page's Look on the flash, at the spell's Flash Size (its own, else the page's;
-- any setting change repaints it)
local function flashLook(entry, f)
	f = f or ensureFlash()
	entry = entry or f.spEntry   -- (a settings change repaints the spell it shows)
	f.spEntry = entry
	local body, sv = f.body, SV()
	local size
	if entry then size = IconOpt(entry, "flashSize") end
	size = size or sv.flashSize or 96
	if f.spSize ~= size then f:SetSize(size, size); body:SetSize(size, size); f.spSize = size end
	local edge = math.max(2, math.floor(size / 32 + 0.5))
	body.icon:ClearAllPoints()
	body.icon:SetPoint("TOPLEFT", body, "TOPLEFT", edge, -edge); body.icon:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -edge, edge)
	body.border:ClearAllPoints()
	body.border:SetPoint("TOPLEFT", body, "TOPLEFT", -edge, edge); body.border:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", edge, -edge)
	if body.border.spEdge ~= edge then
		local b, e = body.border, body.border.edges
		e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0); e[1]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0); e[1]:SetHeight(edge)
		e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0); e[2]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0); e[2]:SetHeight(edge)
		e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT", e[1], "BOTTOMLEFT", 0, 0); e[3]:SetPoint("BOTTOMLEFT", e[2], "TOPLEFT", 0, 0); e[3]:SetWidth(edge)
		e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT", e[1], "BOTTOMRIGHT", 0, 0); e[4]:SetPoint("BOTTOMRIGHT", e[2], "TOPRIGHT", 0, 0); e[4]:SetWidth(edge)
		body.border.spEdge = edge
	end
	local hideBg, hideBorder, borderColor
	if entry then
		hideBg, hideBorder, borderColor = IconOpt(entry, "hideBackground"), IconOpt(entry, "hideBorder"), IconOpt(entry, "borderColor")
	else
		hideBg, hideBorder, borderColor = sv.hideBackground, sv.hideBorder, sv.borderColor
	end
	local borderOn = not hideBg and not hideBorder
	-- Icon Shape: the spell's own (else the shared one) on the flash's icon, its backing and its ring
	local ownShape = entry and IconOpt(entry, "iconShape") or nil
	if SP.SetIconShapeOwn then
		SP:SetIconShapeOwn(body.icon, ownShape)
		SP:SetIconShapeOwn(body, ownShape)
	end
	local ringFile = SP.BorderRingFile and SP:BorderRingFile("ready", ownShape)
	body.bg:SetShown(not hideBg)
	body.border:SetShown(borderOn and not ringFile)
	do
		local r, g, b = color(borderColor, 0.2, 0.7, 1.0)
		for i = 1, 4 do body.border.edges[i]:SetColorTexture(r, g, b, 1) end
	end
	if ringFile then
		if not body.ring then
			body.ring = body:CreateTexture(nil, "OVERLAY")
			body.ring:SetAllPoints(body.border)
		end
		if body.ring.spFile ~= ringFile then body.ring:SetTexture(ringFile); body.ring.spFile = ringFile end
		body.ring:SetVertexColor(color(borderColor, 0.2, 0.7, 1.0))
		body.ring:SetShown(borderOn)
	elseif body.ring then
		body.ring:Hide()
	end
	-- the ready glow (Ready Effect Glow, or Glow + pulse), still, in the icon's Glow Color
	local fx = entry and IconOpt(entry, "readyEffect") or sv.readyEffect or "glow"
	local glowOn = fx == "glow" or fx == "both"
	local pad = math.floor(size * 0.21 + 0.5)
	body.glow:ClearAllPoints()
	body.glow:SetPoint("TOPLEFT", body, "TOPLEFT", -pad, pad); body.glow:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", pad, -pad)
	body.glow:SetVertexColor(color(entry and IconOpt(entry, "glowColor") or sv.glowColor, 0.3, 0.8, 1.0))
	body.glow:SetAlpha(0.8)
	body.glow:SetShown(glowOn)
	-- Show Spell Name (the spell's own, else the page's): under it, in the reminders' gold
	local nameOn
	if entry then nameOn = IconOpt(entry, "flashName") == true else nameOn = sv.flashName == true end
	if nameOn then
		SP:SetSPFont(body.label, "alerts", math.max(12, math.floor(size * 0.16 + 0.5)), "OUTLINE")
		body.label:ClearAllPoints()
		body.label:SetPoint("TOP", body, "BOTTOM", 0, -(edge + 4))
	end
	body.label:SetShown(nameOn)
	if entry then f:SetAlpha(IconOpt(entry, "opacity") or 1) else f:SetAlpha(sv.opacity or 1) end
	if entry then
		local tex, name = flashArt(entry)
		-- Combined Shocks set to Split: the shocks side by side, as its icon draws them
		-- (the first shock whole, the others as slices over it)
		local rf = entry.combo and shockStyle(sv) == "split" and frames[entry.key] or nil
		local n = rf and rf.cycN or 1
		if rf and rf.cycTex and rf.cycTex[1] then tex, name = rf.cycTex[1], entry.name end
		body.icon:SetTexture(tex)
		body.label:SetText(name or "")
		body.slices = body.slices or {}
		local iw = size - 2 * edge
		for i = 2, 3 do
			local sl = body.slices[i]
			if rf and i <= n and rf.cycTex[i] then
				if not sl then
					sl = body:CreateTexture(nil, "ARTWORK", nil, 1)
					body.slices[i] = sl
					if SP.ShapeIconTexture then SP:ShapeIconTexture(sl, body.icon, "ready") end   -- Icon Shape: the whole icon's shape
				end
				sl:ClearAllPoints()
				sl:SetPoint("TOPLEFT", body.icon, "TOPLEFT", iw * (i - 1) / n, 0)
				sl:SetPoint("BOTTOMLEFT", body.icon, "BOTTOMLEFT", iw * (i - 1) / n, 0)
				sl:SetWidth(iw / n)
				sl:SetTexture(rf.cycTex[i])
				sl:SetTexCoord(0.08 + 0.84 * (i - 1) / n, 0.08 + 0.84 * i / n, 0.08, 0.92)
				sl:Show()
			elseif sl then
				sl:Hide()
			end
		end
	end
end

local function easeOut(p) return 1 - (1 - p) * (1 - p) end
local function easeInOut(p)
	if p < 0.5 then return 2 * p * p end
	return 1 - 2 * (1 - p) * (1 - p)
end

-- one frame of the flash's motion (its OnUpdate, set only while a flash plays):
-- in (fade in, and grow or spring), hold, out (fade out; Grow and Fade swells a little)
local function flashStep(body)
	local m, t = body.spMotion, GetTime() - body.spT0
	local inT = m.inT
	local a, sc = 1, 1
	if t < m.fadeIn then a = t / m.fadeIn end
	if m.from and t < inT then
		if m.over then
			local up = inT * 0.55
			if t < up then sc = m.from + (m.over - m.from) * easeOut(t / up)
			else sc = m.over + (1 - m.over) * easeInOut((t - up) / (inT - up)) end
		else
			sc = m.from + (1 - m.from) * easeOut(t / inT)
		end
	end
	local outStart = inT + body.spHold
	if t >= outStart then
		local p = (t - outStart) / body.spOutT
		if p >= 1 then
			body:SetScript("OnUpdate", nil)
			body:SetScale(1)
			body:SetAlpha(0)
			flashDone(body.spPlayer)
			return
		end
		a = 1 - p
		if m.from and not m.over then sc = 1 + 0.12 * p end
	end
	body:SetScale(math.max(0.05, sc))
	body:SetAlpha(a)
end

local function stopFlashMotion(body)
	body:SetScript("OnUpdate", nil)
	body:SetScale(1)
end

-- the player for a spell's flash, on its spot: its own (Move This Flash), else the
-- shared one; the second answer says which
local function playerFor(entry)
	local rec = entry and SV().flashPositions[entry.key]
	if rec then
		local f = ownPlayers[entry.key]
		if not f then f = newFlashFrame(nil); ownPlayers[entry.key] = f end
		if not (SP.ApplyPositionRecord and SP:ApplyPositionRecord(f, rec)) then
			f:ClearAllPoints()
			f:SetPoint("CENTER", UIParent, "CENTER", FLASH_X, FLASH_Y)
		end
		local size = IconOpt(entry, "flashSize") or 96
		f:SetSize(size, size)
		return f, true
	end
	local f = ensureFlash()
	applyFlashPos()
	return f, false
end

-- does this player's spot overlap a flash on screen now (another spot placed on top)?
local function overlapsPlaying(f)
	local l, r, b, t = f:GetLeft(), f:GetRight(), f:GetBottom(), f:GetTop()
	if not (l and r and b and t) then return false end
	for p in pairs(playersOn) do
		if p ~= f then
			local pl, pr, pb, pt = p:GetLeft(), p:GetRight(), p:GetBottom(), p:GetTop()
			if pl and pr and pb and pt and l < pr and r > pl and b < pt and t > pb then return true end
		end
	end
	return false
end

local function flashPlay(entry, f)
	local body = f.body
	f.spPlaying = entry
	playersOn[f] = true
	if f == flashFrame then flashPlaying = entry end
	flashLook(entry, f)
	-- (A25) a reset's flash says so under the icon, in the flash's own font
	local rt = f.spResetText
	f.spResetText = nil
	if rt then
		local size = f.spSize or 96
		local edge = math.max(2, math.floor(size / 32 + 0.5))
		SP:SetSPFont(body.label, "alerts", math.max(12, math.floor(size * 0.16 + 0.5)), "OUTLINE")
		body.label:ClearAllPoints()
		body.label:SetPoint("TOP", body, "BOTTOM", 0, -(edge + 4))
		body.label:SetText(rt)
		body.label:Show()
	end
	-- the spell's animation over its Time On Screen (start to finish)
	local m = FLASH_MOTION[IconOpt(entry, "flashAnim")] or FLASH_MOTION.grow
	local total = IconOpt(entry, "flashHold") or SV().flashHold or 1
	local outT = math.min(0.4, math.max(0.2, total * 0.35))
	body.spMotion, body.spOutT = m, outT
	body.spHold = math.max(0.05, total - m.inT - outT)
	body.spT0 = GetTime()
	if not f:IsShown() then f:Show() end
	body:Show()
	flashStep(body)
	body:SetScript("OnUpdate", flashStep)
end

-- a flash has faded: the ones waiting whose spot is free now play (in the order they
-- came), then the player hides unless one of them took it
flashDone = function(f)
	f = f or flashFrame
	if not f then return end
	f.spPlaying = nil
	playersOn[f] = nil
	if f == flashFrame then flashPlaying = nil end
	if flashSampleOn and f == flashFrame then return end   -- Unlock UI took the spot meanwhile: the sample stays
	local i = 1
	while i <= #flashQueue do
		local e = flashQueue[i]
		local pf = playerFor(e)
		if not pf.spPlaying and not overlapsPlaying(pf) then
			table.remove(flashQueue, i)
			flashPlay(e, pf)
		else
			i = i + 1
		end
	end
	if not f.spPlaying then f.body:Hide(); f:Hide() end
end

-- one flash for this spell: now, or after the ones waiting (never twice in the line)
-- A flash plays the moment its spell is ready, unless its spot overlaps a flash on
-- screen (the shared spot, or spots placed on top of each other): then it waits its
-- turn. Never twice in the line.
local function flashQueueUp(entry)
	if flashSampleOn then return end   -- Unlock UI is placing it
	local f = playerFor(entry)
	if f.spPlaying == entry then return end
	for i = 1, #flashQueue do if flashQueue[i] == entry then return end end
	if f.spPlaying or overlapsPlaying(f) then
		if #flashQueue < 8 then flashQueue[#flashQueue + 1] = entry end
		return
	end
	flashPlay(entry, f)
end

-- Ready Flash on for this spell (the Ready Flash tab). (3.0.9.9) Whatever its cooldown: a
-- spell turned on flashes, the shocks' 6 seconds too (the tab's Minimum Cooldown is gone).
local function flashWanted(entry)
	if not IconOpt(entry, "flash") then return false end
	if SV().flashCombat and not InCombatLockdown() then return false end   -- (A26) Only In Combat
	if SP.TownHides and SP:TownHides("rr") then return false end   -- (A27) Hide In Town
	return true
end

local function readyFlash(f)
	if flashWanted(f.entry) then flashQueueUp(f.entry) end
end

-- Flash Early: once per cooldown, when the countdown (our estimate) reaches it;
-- the ready moment then brings no second flash. A cooldown no longer than Flash
-- Early flashes when it is ready instead.
local function flashEarlyCheck(f, duration, remaining)
	local early = IconOpt(f.entry, "flashEarly") or 0
	if early <= 0 or not duration or duration <= early or remaining > early then return end
	f.flashedEarly = true
	readyFlash(f)
end

-- ---------------------------------------------------------------------------
-- When The Cooldown Resets (A25; WoW: Forever). A shaman tank's dodge or parry resets
-- Stormstrike's cooldown. The addon sees the cast and knows the cooldown's length; a
-- spell that turns ready more than a second before that length is up was reset. Our
-- own clock and our own count, nothing the game hides in a fight. The icon can burst
-- (the Proc Glow ring in its own color), show the word RESET, flash (the Ready Flash,
-- saying so) and sound, each its own switch; all off to start. Only a spell whose
-- catalog entry says reset = true; the reset's sound takes the Ready sound's place.
-- ---------------------------------------------------------------------------
-- UNIT_SPELLCAST_SUCCEEDED: a reset spell was cast; when, and how long its cooldown is
function Reset.noteCast(spellID)
	if (issecretvalue and issecretvalue(spellID)) or spellID == nil then return end
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		if entry.reset then
			local f = frames[entry.key]
			if f and f.inUse then
				local id = clientSpellID(entry)
				local same = id == spellID
				if not same and id then
					local n1, n2 = SPCompat.SpellName(id), SPCompat.SpellName(spellID)
					same = n1 ~= nil and n1 == n2
				end
				if same then
					f.resetCastAt = GetTime()
					f.resetCastDur = soundLength(entry, nil)   -- (learned from the game out of a fight, else its base cooldown)
				end
			end
		end
	end
end

-- the word over the icon, made the first time it is wanted
function Reset.word(f)
	local w = f.resetWord
	if not w then
		w = CreateFrame("Frame", nil, f)
		w:SetAllPoints(f)
		w:SetFrameLevel(f:GetFrameLevel() + 12)
		local fs = w:CreateFontString(nil, "OVERLAY", nil, 7)
		fs:SetPoint("LEFT", w, "LEFT", 0, 0); fs:SetPoint("RIGHT", w, "RIGHT", 0, 0)
		fs:SetJustifyH("CENTER")
		fs:SetTextColor(1, 0.82, 0)
		w.text = fs
		w:Hide()
		f.resetWord = w
	end
	SP:SetSPFont(w.text, "alerts", math.max(12, math.floor(f:GetWidth() * 0.3 + 0.5)), "OUTLINE")
	w.text:SetText("RESET")
	return w
end

function Reset.stop(f)
	f.resetSerial = (f.resetSerial or 0) + 1   -- (an older timer sees a newer serial and leaves the next effect alone)
	if f.resetBurst then
		f.resetBurst = nil
		if SP.ProcGlow_Stop then SP.ProcGlow_Stop(f, "reset") end
	end
	if f.resetWord and f.resetWord:IsShown() then f.resetWord:Hide() end
end

-- the reset's own burst / word, flash and sound; answers: did its sound play, did its flash
function Reset.play(f)
	local entry = f.entry
	if SP.TownHides and SP:TownHides("rr") then return false, false end   -- (A27) quiet in town
	local vis = IconOpt(entry, "resetVisual") or "none"
	local len = tonumber(IconOpt(entry, "resetLength")) or 1.5
	Reset.stop(f)
	if f:IsShown() and (f.fade or 1) >= 1 then
		if (vis == "burst" or vis == "both") and SP.ProcGlow_Start then
			local r, g, b = color(IconOpt(entry, "resetColor"), 1, 0.82, 0)
			SP.ProcGlow_Start(f, SP:ProcGlowOptions(f, { r or 1, g or 0.82, b or 0, 1 }, "reset", false,
				IconOpt(entry, "glowThick") or SP.PROC_GLOW_OUT or 0.2))   -- (the icon's own thickness)
			f.resetBurst = true
		end
		if vis == "word" or vis == "both" then Reset.word(f):Show() end
		if f.resetBurst or (f.resetWord and f.resetWord:IsShown()) then
			local serial = (f.resetSerial or 0) + 1
			f.resetSerial = serial
			C_Timer.After(len, function() if f.resetSerial == serial then Reset.stop(f) end end)
		end
	end
	local flashed = false
	if IconOpt(entry, "resetFlash") and not flashSampleOn then
		local p = playerFor(entry)
		p.spResetText = (IconOpt(entry, "resetFlashWord") ~= false) and (entry.name .. " reset!") or nil   -- (Word Under The Flash)
		flashQueueUp(entry)
		flashed = true
	end
	local sounded = false
	if IconOpt(entry, "resetSound") and SP.PlaySoundWithVolume and SP.GetSoundFile then
		SP:PlaySoundWithVolume(SP:GetSoundFile(IconOpt(entry, "resetSoundName") or "ShamanPower: Ready Ping"), IconOpt(entry, "resetVolume") or 100, true)
		sounded = true
	end
	return sounded, flashed
end

-- the spell turned ready: was its cooldown reset (ready well before the length it started with)?
function Reset.check(f)
	local at, dur = f.resetCastAt, f.resetCastDur
	f.resetCastAt, f.resetCastDur = nil, nil
	if not (f.entry.reset and at and dur and dur > 2) then return false end
	return (GetTime() - at) < (dur - Reset.SLACK)
end

-- the menu's Test: the reset's effects once, as a reset would play them
-- (3.0.9.2) Maelstrom Weapon's Test Icon (its right-click menu): the look you picked on the icon's
-- spot, the stacks counting up 1 to 5 and holding, then the icon goes back to your real stacks.
-- Out of a fight only (in one the game draws the stacks); a fight starting ends it.
function SP:ReadyReminderStacksTest(key)
	if InCombatLockdown() or not SP.ReadyStacks then return false end
	local entry
	for _, e in ipairs(self.ReadyReminderSpells) do if e.key == key then entry = e break end end
	if not (entry and entry.stacks) then return false end
	local f = frames[key] or self:CreateReadyReminderFrame(entry)
	if f.spStacksTest then f.spStacksTest:Cancel() end
	local t0 = GetTime()
	f:Show()
	SP.ReadyStacks.Demo(f, 0)
	f.spStacksTest = C_Timer.NewTicker(0.05, function(tk)
		local t = GetTime() - t0
		if t >= 6.35 or InCombatLockdown() then   -- (1 to 5, then 5 held: the demo's 8 steps of 0.8 s)
			tk:Cancel()
			f.spStacksTest = nil
			self:UpdateReadyReminders()
			return
		end
		SP.ReadyStacks.Demo(f, t)
	end)
	return true
end

function SP:ReadyReminderResetTest(key)
	local f = key and frames[key]
	if f then Reset.play(f) end
end

-- ---------------------------------------------------------------------------
-- Weapon Set (A28; the reviewer's ask: a tank swaps between a two-hander and a one-hander
-- with a shield all day). An entry that is always on screen and shows what you hold: your
-- shield's icon (a one-hander and shield), your two-hander's, your off-hand weapon's (two
-- weapons) or your weapon's (a one-hander alone), with the word under it. Read from the two
-- weapon slots (plain on both games; a hidden answer keeps the last set), told by the game
-- the moment a slot changes, in a fight too. Glow While Holding: the icon's effect plays
-- only while you hold the picked set. A swap can play the icon's Sound and Ready Flash.
-- ---------------------------------------------------------------------------
R.WeaponSet.WORD = { shield = "Shield", ["2h"] = "Two-Hander", dual = "Two Weapons", one = "One-Hander" }
function R.WeaponSet.read()
	local get = GetInventoryItemID
	local mh = get and get("player", 16)
	local oh = get and get("player", 17)
	if issecretvalue and (issecretvalue(mh) or issecretvalue(oh)) then return R.WeaponSet.set or "one", R.WeaponSet.set ~= nil end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	local function loc(id)
		if not id or not info then return nil end
		local ok, _, _, _, _, _, _, _, _, equipLoc = pcall(info, id)
		if not ok or (issecretvalue and issecretvalue(equipLoc)) then return nil end
		return equipLoc
	end
	local ml, ol = loc(mh), loc(oh)
	-- known: every equipped item answered (an item the game has not cached yet answers nothing: not a one-hander)
	local known = (mh == nil or ml ~= nil) and (oh == nil or ol ~= nil)
	if ml == "INVTYPE_2HWEAPON" then return "2h", known end
	if ol == "INVTYPE_SHIELD" then return "shield", known end
	if ol == "INVTYPE_WEAPON" or ol == "INVTYPE_WEAPONOFFHAND" then return "dual", known end
	return "one", known
end
function R.WeaponSet.cur()
	if not R.WeaponSet.set then
		local set, known = R.WeaponSet.read()
		if not known then R.WeaponSet.pending = true return set end   -- (asked again when the item's info arrives)
		R.WeaponSet.set = set
	end
	return R.WeaponSet.set
end
function R.WeaponSet.word() return R.WeaponSet.WORD[R.WeaponSet.cur()] or "One-Hander" end
-- the item's own icon: the off hand for a shield or two weapons, the main hand otherwise
function R.WeaponSet.icon()
	local set = R.WeaponSet.cur()
	local slot = (set == "shield" or set == "dual") and 17 or 16
	local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
	if issecretvalue and issecretvalue(tex) then tex = nil end
	return tex or 134400
end
function R.WeaponSet.glowWanted(entry)
	local want = IconOpt(entry, "wsGlow") or "never"
	return want ~= "never" and want == R.WeaponSet.cur()
end
function R.WeaponSet.label(f)
	if f.label then f.label:SetText(R.WeaponSet.word()) end
end
-- a slot changed: the set again; a real swap repaints the icon, plays the effect for the new set
-- and the swap switches (Sound On A Swap, Ready Flash On A Swap)
function R.WeaponSet.changed()
	local before = R.WeaponSet.set
	local now, known = R.WeaponSet.read()
	if not known then R.WeaponSet.pending = true return end   -- (GET_ITEM_INFO_RECEIVED brings it back here)
	R.WeaponSet.pending = nil
	R.WeaponSet.set = now
	local entry = catalogByKey.weaponset
	local f = entry and frames[entry.key]
	if not (f and f.inUse) then return end
	f.wsTex = nil   -- (the next pass paints the icon again)
	R.WeaponSet.label(f)
	local live = f:IsShown() and (f.fade or 1) >= 1
	if f.wasReady and live then playEffects(f) end
	if before and before ~= now and live and not (SP.TownHides and SP:TownHides("rr")) then
		if IconOpt(entry, "wsSound") and SP.PlaySoundWithVolume and SP.GetSoundFile then
			SP:PlaySoundWithVolume(SP:GetSoundFile(IconOpt(entry, "soundName") or "Raid Warning"), IconOpt(entry, "soundVolume") or 100, true)
		end
		if IconOpt(entry, "wsFlash") then flashQueueUp(entry) end
	end
	SP.readyWake = true
end
function SP:ReadyReminderWeaponSetChanged() R.WeaponSet.changed() end

-- the page or any icon of its own has the flash on (the settings rows, Unlock UI)
local function flashUsedAnywhere()
	if SV().flash == true then return true end
	for _, own in pairs(iconTable()) do
		if type(own) == "table" and own.flash == true then return true end
	end
	return false
end

-- Test Flash: the spell asked for (its own menu's Test Flash), else the first spell
-- the icons show (any spell when none), right away
function SP:ReadyFlashTest(key)
	local pick = key and catalogByKey[key] or nil
	if not pick then
		for _, entry in ipairs(self.ReadyReminderSpells) do
			if spellOn(entry) and usable(entry) and playerKnows(entry) then pick = entry break end
		end
	end
	if not pick then
		for _, entry in ipairs(self.ReadyReminderSpells) do
			if usable(entry) and not entry.combo then pick = entry break end
		end
	end
	if not pick then return end
	local f, own = playerFor(pick)
	if not own then wipe(flashQueue) end
	flashSampleOn = nil
	flashPlay(pick, f)
end

-- Unlock UI: a still sample on the spot while it is placed (Demo(true)), gone after (Demo(false))
function SP:ReadyFlashDemo(on)
	local f = ensureFlash()
	local body = f.body
	if on then
		wipe(flashQueue)
		stopFlashMotion(body)
		flashPlaying = nil
		f.spPlaying = nil
		for _, p in pairs(ownPlayers) do stopFlashMotion(p.body); p.spPlaying = nil; p.body:Hide(); p:Hide() end
		wipe(playersOn)
		flashSampleOn = true
		local pick
		for _, entry in ipairs(self.ReadyReminderSpells) do
			if spellOn(entry) and usable(entry) and playerKnows(entry) and IconOpt(entry, "flash") then pick = entry break end
		end
		pick = pick or catalogByKey.earthshock
		flashLook(pick, f)
		applyFlashPos()   -- the shared spot's box
		body:SetAlpha(1)
		body:Show()
		f:Show()
	else
		flashSampleOn = nil
		body:Hide()
		f:Hide()
	end
end

-- The Ready Flash tab's live preview (A26): a still flash of its own in the settings pane,
-- in the tab's look, for the first spell that flashes. Never the real spot: a flash on
-- screen keeps playing there while the pane is open.
function SP:ReadyFlashPaneDemo(on)
	local p = R.flashPreview
	if on then
		if not p then p = newFlashFrame(nil); R.flashPreview = p end
		local pick
		for _, entry in ipairs(self.ReadyReminderSpells) do
			if R.FlashTab.on(entry) and usable(entry) and playerKnows(entry) then pick = entry break end
		end
		if not pick then
			for _, entry in ipairs(self.ReadyReminderSpells) do
				if usable(entry) and playerKnows(entry) and not entry.combo then pick = entry break end
			end
		end
		pick = pick or catalogByKey.earthshock
		flashLook(pick, p)
		stopFlashMotion(p.body)
		p.body:SetAlpha(1)
		p.body:Show()
		p:Show()
	elseif p then
		p.body:Hide()
		p:Hide()
	end
end
if SP.RegisterPreview then
	SP:RegisterPreview("readyflashpane", { frame = function() return R.flashPreview end, demo = "SP:ReadyFlashPaneDemo", pad = 24 })
end

-- a setting changed or a profile came in: the flash's spot and look again (once it exists)
function SP:ReadyFlashRefresh()
	if not flashFrame then return end
	applyFlashPos()   -- an import replaces its spot
	flashLook(nil)
end

-- Move Ready Flash: Unlock UI with only the shared flash's box
function SP:ReadyFlashMove()
	if SP.UnlockModuleFrames then SP:UnlockModuleFrames("readyflash") end
end

-- Reset This Page (Window.lua): every spell's Ready Flash switch and Flash Early back off (spots and sizes stay)
function SP:ReadyFlashResetPage()
	local icons = iconTable()
	for key, own in pairs(icons) do
		if type(own) == "table" then
			own.flash, own.flashEarly = nil, nil
			if next(own) == nil then icons[key] = nil end
		end
	end
	settingsChanged()
end
function SP:ReadyFlashResetPosition()
	SV().flashPos = nil
	applyFlashPos()
end

-- A spell's own flash spot (Move This Flash in its menu): Unlock UI gets a box for
-- every spell that has one, a still copy of its flash in the box. The box starts on
-- the shared spot; a drop there gives the spell its spot. Use Shared Spot takes it away.
local flashProxies = {}   -- [key] = the box's frame, made once
local flashMoveOnly       -- Move This Flash: the one spell whose box Unlock UI shows
local function flashProxy(key)
	local entry = catalogByKey[key]
	local p = flashProxies[key]
	if not p then
		p = CreateFrame("Frame", nil, UIParent)
		p:SetFrameStrata("HIGH")
		p.icon = p:CreateTexture(nil, "ARTWORK")
		p.icon:SetAllPoints(p)
		p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		p.spFlashKey = key
		p.spMoverLabel = "Ready Flash: " .. entry.name
		p:Hide()
		flashProxies[key] = p
	end
	local size = IconOpt(entry, "flashSize") or 96
	p:SetSize(size, size)
	p.icon:SetTexture((flashArt(entry)))
	p.icon:SetAlpha(0.6)
	local rec = SV().flashPositions[key] or SV().flashPos
	if not (rec and SP.ApplyPositionRecord and SP:ApplyPositionRecord(p, rec)) then
		p:ClearAllPoints()
		p:SetPoint("CENTER", UIParent, "CENTER", FLASH_X, FLASH_Y)
	end
	return p
end
function SP:ReadyFlashSpellFrames()
	local out = {}
	if flashMoveOnly then
		if catalogByKey[flashMoveOnly] then out[1] = flashProxy(flashMoveOnly) end
		return out
	end
	for _, entry in ipairs(self.ReadyReminderSpells) do
		if SV().flashPositions[entry.key] then out[#out + 1] = flashProxy(entry.key) end
	end
	return out
end
function SP:ReadyFlashSpellDemo(on)
	if on then
		for _, p in ipairs(self:ReadyFlashSpellFrames()) do p:Show() end
	else
		flashMoveOnly = nil
		for _, p in pairs(flashProxies) do p:Hide() end
	end
end
local function saveFlashSpot(frame)
	local key = frame and frame.spFlashKey
	local rec = key and SP.GetPositionRecord and SP:GetPositionRecord(frame)
	if rec then SV().flashPositions[key] = rec; settingsChanged() end
end
function SP:ReadyFlashMoveSpell(key)
	if not catalogByKey[key] then return end
	if Buff.CombatRefused() then return end   -- (no one-box filter left behind for the next Unlock UI)
	flashMoveOnly = key
	if SP.UnlockModuleFrames then SP:UnlockModuleFrames("readyflashspell") end
end
function SP.ReadyFlashHasOwnSpot(_, key) return SV().flashPositions[key] ~= nil end
function SP.ReadyFlashUseShared(_, key)
	SV().flashPositions[key] = nil
	settingsChanged()
end
function SP:ReadyFlashResetSpellSpots()
	wipe(SV().flashPositions)
	for _, p in pairs(flashProxies) do p:Hide() end
	settingsChanged()
end
-- One spell's own flash spot (Unlock UI: that box's Reset): back on the shared spot
function SP:ReadyFlashResetSpellSpot(frame)
	local key = frame and frame.spFlashKey
	if not key then return self:ReadyFlashResetSpellSpots() end
	SV().flashPositions[key] = nil
	local rec = SV().flashPos
	if not (rec and self.ApplyPositionRecord and self:ApplyPositionRecord(frame, rec)) then
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", UIParent, "CENTER", FLASH_X, FLASH_Y)
	end
	settingsChanged()
end

-- Move This Buff / Move This Flash in a fight: Unlock UI never opens in one, so nothing is
-- set up for it; the player gets the line Unlock UI itself prints then
function Buff.CombatRefused()
	if not InCombatLockdown() then return false end
	print("|cff0070ddShamanPower|r: |cffe64a4athe UI cannot be unlocked in combat.|r")
	return true
end

-- A buff In Its Own Spot (D52; its menu's Side, "Move This Buff"): Unlock UI gets a box
-- for each one, a still copy of the buff in it. It starts above its icon; a drop gives it
-- its spot, the box's Reset puts it back above the icon.
function SP:ReadyBuffSpotFrames()
	local out = {}
	for _, key in ipairs(Buff.SpotKeys({})) do
		local p = Buff.Proxy(key)
		if p then out[#out + 1] = p end
	end
	return out
end
function SP:ReadyBuffSpotDemo(on)
	if on then
		Buff.placing = true
		Buff.Pass(false, true)   -- the real buffs stay off while their boxes are placed
		for _, p in ipairs(self:ReadyBuffSpotFrames()) do p:Show() end
	else
		Buff.placing, Buff.moveOnly = nil, nil
		for _, p in pairs(Buff.proxies) do p:Hide() end
		self:UpdateReadyReminders()
	end
end
-- a buff's own spot, and the buff on it (out of combat: Unlock UI never runs in a fight)
function Buff.SaveSpot(frame)
	local key = frame and frame.spBuffKey
	local rec = key and SP.GetPositionRecord and SP:GetPositionRecord(frame)
	if not rec then return end
	SV().buffPositions[key] = rec
	settingsChanged()
	if catalogByKey[key] then Buff.Layout(catalogByKey[key]) end
end
-- one box's Reset: that buff back above its icon (Reset All Positions: every one)
function SP:ReadyBuffSpotReset(frame)
	local key = frame and frame.spBuffKey
	if not key then return self:ReadyBuffSpotResetAll() end
	SV().buffPositions[key] = nil
	settingsChanged()
	Buff.Proxy(key)
	if catalogByKey[key] then Buff.Layout(catalogByKey[key]) end
end
function SP:ReadyBuffSpotResetAll()
	wipe(SV().buffPositions)
	settingsChanged()
	for key in pairs(Buff.proxies) do Buff.Proxy(key) end
	Buff.LayoutAll()
end
-- Move This Buff: Unlock UI with that buff's box only
function SP:ReadyBuffMoveSpot(key)
	if not (catalogByKey[key] and catalogByKey[key].buff) then return end
	if Buff.CombatRefused() then return end   -- (no one-box filter left behind for the next Unlock UI)
	Buff.moveOnly = key
	if SP.UnlockModuleFrames then SP:UnlockModuleFrames("readybuffspot") end
end

-- ---------------------------------------------------------------------------
-- WoW: Forever: the REAL "ready". C_Spell.GetSpellCooldown's isActive and
-- isEnabled are never secret (readable in combat, measured 2026-09-30; Flame
-- Shock reports the shocks' shared cooldown), so they decide ready or cooling;
-- the estimate only times the countdown. isOnGCD can be trusted only while
-- SPELL_UPDATE_COOLDOWN is handled, so it is latched there; an active cooldown
-- never latched is unknown. isEnabled false = on hold (Nature's Swiftness until
-- its buff is used) = not ready. No answer = unknown: the estimate decides, as
-- before. The call makes a new table, so the flags are read only for the icons in
-- use: on SPELL_UPDATE_COOLDOWN / SPELL_UPDATE_CHARGES, when the cooldown widget's
-- OnCooldownDone wakes a pass, and when the estimate says a cooling spell is done.
-- A fresh read is kept in SPCompat's cooldown cache, so the pass after it reads
-- nothing new. Anniversary keeps its path (its numbers are readable).
-- ---------------------------------------------------------------------------
local FLAGS = IS_MAINLINE and C_Spell and C_Spell.GetSpellCooldown and SPCompat
	and SPCompat.CooldownTable and SPCompat.CooldownTableNow and true or false
local flagState = {}   -- [catalog key] = "cooling" | "ready"; nil = unknown
local flagGCD = {}     -- [catalog key] = isOnGCD as SPELL_UPDATE_COOLDOWN last reported it
local freshSerial, eventSerial = {}, 0   -- one fresh read per spell per event

-- the spell whose flags stand for the entry: its own (by name, as the cooldown
-- reads ask, so both use one cache entry); Combined Shocks: the first shock known
local function flagSpell(entry)
	local e = entry
	if entry.combo then
		e = nil
		for _, key in ipairs(SHOCK_FAMILY) do
			local s = catalogByKey[key]
			if s and usable(s) and playerKnows(s) then e = s break end
		end
		if not e then return nil end
	end
	local id = clientSpellID(e)
	if not id then return nil end
	local name = SPCompat.SpellName(id)
	if name == nil then return id end
	return name
end

-- fresh: a new read (else SPCompat's kept one); latch: SPELL_UPDATE_COOLDOWN is
-- being handled, so isOnGCD is kept; inEvent: one read per spell for this event
local function readFlags(entry, fresh, latch, inEvent)
	local spell = flagSpell(entry)
	local c
	if spell then
		if fresh and inEvent then
			if freshSerial[spell] == eventSerial then fresh = false else freshSerial[spell] = eventSerial end
		end
		local ok, v = pcall(fresh and SPCompat.CooldownTableNow or SPCompat.CooldownTable, spell)
		if ok and type(v) == "table" then c = v end
	end
	local key, st = entry.key, nil
	if c and plainBool(c.isActive) and plainBool(c.isEnabled) then
		if latch then
			local g = c.isOnGCD
			if plainBool(g) and g then flagGCD[key] = true else flagGCD[key] = false end
		end
		if not c.isEnabled then st = "cooling"               -- on hold
		elseif not c.isActive then st = "ready"
		elseif flagGCD[key] == true then st = "ready"        -- only the global cooldown
		elseif flagGCD[key] == false then st = "cooling"
		end                                                  -- active, never latched: unknown
	end
	flagState[key] = st
end

-- SPELL_UPDATE_COOLDOWN (isOnGCD trustworthy: latched) / SPELL_UPDATE_CHARGES
local function flagsAtEvent(latch)
	if not FLAGS then return end
	eventSerial = eventSerial + 1
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		local f = frames[entry.key]
		if f and f.inUse and not entry.stacks and not entry.proc and not entry.item then
			readFlags(entry, true, latch, true)
			f.flagRecheck = nil
		end
	end
end

-- login, a reload, a loading screen: first sight again, so nothing sounds for it
local function primeFlags()
	if not FLAGS then return end
	wipe(flagState); wipe(flagGCD)
	for _, f in pairs(frames) do f.wasReady = nil end
end

-- ---------------------------------------------------------------------------
-- Out of range. An icon on screen whose Out of Range setting is on (its own, or
-- the page's) and whose spell has a range is checked against the current target
-- (Riptide: a friendly one). Totems, Fire Nova, Nature's Swiftness, Mana Tide,
-- Water Shield ... have none and are never checked. The game reports changes:
-- EnableSpellRangeCheck, then SPELL_RANGE_CHECK_UPDATE; PLAYER_TARGET_CHANGED
-- samples too. The registration is one per spell, shared with other addons, and
-- the game's Cooldown Manager switches it off when it resets an item: so it is
-- asked for again whenever an icon starts being checked and at every target
-- change, and never switched off here. Registering does not report where things
-- stand, so a spell is sampled the moment its icon starts being checked. Only an
-- explicit, readable false is out of range: no target, a target the spell cannot
-- be cast on, or a hidden answer leave the icon as it is. The events are
-- registered only while an icon is being checked. A client that never sends
-- SPELL_RANGE_CHECK_UPDATE (none seen this session a second after the target
-- appeared) is sampled four times a second instead, only while a target exists
-- and an icon is checked; the first event for one of our spells ends that for
-- the session.
-- ---------------------------------------------------------------------------
local RANGE_API = C_Spell and C_Spell.IsSpellInRange and C_Spell.SpellHasRange and C_Spell.EnableSpellRangeCheck
	and true or false
local RANGE_FALLBACK_WAIT, RANGE_FALLBACK_EVERY = 1.0, 0.25
local rangeIDs = {}          -- [catalog key] = the spell ID checked, or false (no range, not known)
local tracked, trackedN = {}, 0
local rangeFrame, rangeTicker
local rangeEventSeen, rangeWaiting = false, false

local function rangeIDOf(entry)
	local id = rangeIDs[entry.key]
	if id ~= nil then return id or nil end
	if entry.stacks or entry.proc or entry.shield then rangeIDs[entry.key] = false return nil end   -- (Maelstrom Weapon, Clearcasting, Shield: no target)
	id = false
	if RANGE_API then
		local cand
		if entry.combo then
			for _, key in ipairs(SHOCK_FAMILY) do
				local s = catalogByKey[key]
				if s and usable(s) and playerKnows(s) then cand = clientSpellID(s) break end
			end
		else
			cand = clientSpellID(entry)
		end
		if cand then
			local ok, has = pcall(C_Spell.SpellHasRange, cand)
			if ok and plainBool(has) and has then id = cand end
		end
	end
	rangeIDs[entry.key] = id
	return id or nil
end

-- true: out of range (a readable false); nil: in range, or unknown
local function rangeOut(id)
	local ok, v = pcall(C_Spell.IsSpellInRange, id, "target")
	if ok and plainBool(v) and not v then return true end
	return nil
end

local function hasTarget()
	local v = UnitExists("target")
	return plainBool(v) and v
end

local function setRangeLook(f)
	local look
	if f.oor then look = rangeLookOf(f) end
	if f.oorLook ~= look then f.oorLook = look; paintIcon(f) end
end

local function rangeSampleAll()
	for i = 1, trackedN do
		local f = tracked[i]
		f.oor = rangeOut(f.rangeID)
		setRangeLook(f)
	end
end

local function rangeStopFallback()
	if rangeTicker then rangeTicker:Cancel(); rangeTicker = nil end
end
local function rangeFallbackTick()
	if rangeEventSeen or trackedN == 0 or not hasTarget() then rangeStopFallback() return end
	rangeSampleAll()
end
local function rangeFallbackStart()
	rangeWaiting = false
	if rangeTicker or rangeEventSeen or trackedN == 0 or not hasTarget() then return end
	rangeTicker = C_Timer.NewTicker(RANGE_FALLBACK_EVERY, rangeFallbackTick)
end
local function rangeFallbackCheck()
	if rangeEventSeen or trackedN == 0 or not hasTarget() then rangeStopFallback() return end
	if not rangeTicker and not rangeWaiting then
		rangeWaiting = true
		C_Timer.After(RANGE_FALLBACK_WAIT, rangeFallbackStart)
	end
end

local function rangeOnEvent(_, event, id, inRange, checksRange)
	if event == "PLAYER_TARGET_CHANGED" then
		-- ask for the reports again (someone may have switched them off), then read now
		for i = 1, trackedN do pcall(C_Spell.EnableSpellRangeCheck, tracked[i].rangeID, true) end
		rangeSampleAll()
		rangeFallbackCheck()
		return
	end
	-- SPELL_RANGE_CHECK_UPDATE: one spell, any addon's; a hidden id: ours are read again
	local hiddenID = issecretvalue and issecretvalue(id)
	local mine = false
	for i = 1, trackedN do
		local f = tracked[i]
		if hiddenID or f.rangeID == id then
			mine = true
			if not hiddenID and plainBool(checksRange) and plainBool(inRange) then
				if checksRange and not inRange then f.oor = true else f.oor = nil end
			else
				f.oor = rangeOut(f.rangeID)
			end
			setRangeLook(f)
		end
	end
	if mine and not rangeEventSeen then rangeEventSeen = true; rangeStopFallback() end
end

-- Which icons are checked: worked out again by every update pass (positioning and
-- the setup tour's demo check none). A spell is registered (again) and sampled the
-- moment its icon starts being checked.
local function rangeSync()
	local n = 0
	local off = not RANGE_API or SP.readyPositioning or SP.readyDemoActive
	for _, f in pairs(frames) do
		local id
		if not off and f:IsShown() and f:GetParent() == UIParent and IconOpt(f.entry, "outOfRange") then
			id = rangeIDOf(f.entry)
		end
		if id then
			n = n + 1
			tracked[n] = f
			if f.rangeID ~= id then
				f.rangeID = id
				pcall(C_Spell.EnableSpellRangeCheck, id, true)
				f.oor = rangeOut(id)
			end
		else
			f.rangeID, f.oor = nil, nil
		end
		setRangeLook(f)
	end
	for i = n + 1, trackedN do tracked[i] = nil end
	trackedN = n
	if n > 0 then
		if not rangeFrame then
			rangeFrame = CreateFrame("Frame")
			if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(rangeFrame, "Ready Reminders (range)") end
			rangeFrame:SetScript("OnEvent", rangeOnEvent)
		end
		if not rangeFrame.spOn then
			rangeFrame.spOn = true
			pcall(rangeFrame.RegisterEvent, rangeFrame, "SPELL_RANGE_CHECK_UPDATE")
			rangeFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
		end
		rangeFallbackCheck()
	elseif rangeFrame and rangeFrame.spOn then
		rangeFrame.spOn = nil
		rangeFrame:UnregisterAllEvents()
		rangeStopFallback()
	end
end

-- the Out of Range look or color changed: every icon painted again
rangeRepaintAll = function()
	for _, f in pairs(frames) do
		setRangeLook(f)
		paintIcon(f)
	end
end

-- ---------------------------------------------------------------------------
-- Engine-drawn countdown on the Mainline family (the core's totem buttons
-- do the same): the Cooldown widget draws the sweep and the numbers from a
-- duration object handed over once per cooldown; the vertical sheet and the
-- bar are StatusBars the engine fills. The addon keeps the ready / dim state.
-- The demo's cooldowns are made up, so it stays on the addon's own path.
-- ---------------------------------------------------------------------------
local function engineOn()
	return SP.EngineCooldownsOn and SP:EngineCooldownsOn() or false
end

-- The engine's countdown string takes the addon text's font, colour and place.
styleEngine = function(f)
	if not engineOn() or not f.cooldown then return end
	local cd = f.cooldown
	cd:SetHideCountdownNumbers(IconOpt(f.entry, "showCountdown") == false)
	pcall(cd.SetMinimumCountdownDuration, cd, 2000)
	pcall(cd.SetCountdownMillisecondsThreshold, cd, 0)
	cd:SetFrameLevel(f:GetFrameLevel() + 3)   -- above the engine sheet, so the numbers stay readable
	local ok, fs = pcall(cd.GetCountdownFontString, cd)
	if ok and fs then
		local font, size = f.count:GetFont()
		if font then SP:SetSPFont(fs, "alerts", size, "OUTLINE") end   -- same area as f.count, so a font change restyles both
		local r, g, b = f.count:GetTextColor()
		fs:SetTextColor(r or 1, g or 1, b or 1)
		fs:ClearAllPoints()
		-- the number's place as the addon set it (f.countPlace): a GetPoint read is a secret in a fight on WoW: Forever
		local tp = f.countPlace
		if tp == "top" then fs:SetPoint("TOP", f, "TOP", 0, -2)
		elseif tp == "bottom" then fs:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
		elseif tp == "below" then fs:SetPoint("TOP", f, "BOTTOM", 0, -2)
		elseif tp == "above" then fs:SetPoint("BOTTOM", f, "TOP", 0, 2)
		else fs:SetPoint("CENTER", f, "CENTER", 0, 0) end
	end
	f.ecdOn = nil   -- re-fed with the new look
end

local function drawEngineCooldown(f)
	local style = IconOpt(f.entry, "sweepStyle") or "radial"
	local direction = IconOpt(f.entry, "sweepDirection") or "bottom"
	local barOn = (IconOpt(f.entry, "barStyle") or "none") ~= "none"
	if f.ecdOn and not f.cdChanged and f.ecdStyle == style and f.ecdDirection == direction and f.ecdBar == barOn then return end
	local id = clientSpellID(f.entry)
	if not id then return end
	local ok, d = pcall(C_Spell.GetSpellCooldownDuration, id, true)   -- true: not the global cooldown
	if not ok or d == nil then return end   -- tried again next pass
	f.ecdOn, f.ecdStyle, f.ecdBar, f.ecdDur, f.cdChanged = true, style, barOn, d, nil
	f.ecdDirection = direction
	watchRealEnd(f, d)   -- the curve's switch to full runs when the real cooldown ends
	local cd = f.cooldown
	if f.countShown ~= false then f.countShown = false; f.count:SetText("") end   -- the engine's string counts
	f.overlay:Hide()
	cd:SetDrawSwipe(style == "radial")
	if not cd:IsShown() then cd:Show() end
	pcall(cd.SetCooldownFromDurationObject, cd, d, true)
	-- Cooldown Numbers (ShamanPowerCountdown.lua): the game writes the number on the addon's own text,
	-- colored by what is left; the engine's own string steps aside meanwhile
	if SP.CountdownOn and SP:CountdownOn("ready") and IconOpt(f.entry, "showCountdown") ~= false
		and SP.CountdownBind and SP:CountdownBind(f.count, d, "ready") then
		cd:SetHideCountdownNumbers(true); f.countBound = true
	elseif f.countBound then
		SP:ReadyUnbindCount(f)
		cd:SetHideCountdownNumbers(IconOpt(f.entry, "showCountdown") == false)
	end
	local Dir = Enum and Enum.StatusBarTimerDirection or {}
	local Interp = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
	-- the vertical sheet: an engine-filled bar in place of the addon's overlay
	if style == "vertical" then
		local sheet = f.engineSheet
		if not sheet then
			sheet = CreateFrame("StatusBar", nil, f)
			sheet:SetPoint("TOPLEFT", f.icon, "TOPLEFT", 0, 0)
			sheet:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", 0, 0)
			sheet:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
			sheet:SetStatusBarColor(0, 0, 0, 0.65)
			sheet:SetOrientation("VERTICAL")
			if sheet.SetFillStyle then sheet:SetFillStyle("STANDARD") end
			sheet:SetFrameLevel(f:GetFrameLevel() + 1)
			f.engineSheet = sheet
			if SP.ShapeIconTexture then SP:ShapeIconTexture(sheet:GetStatusBarTexture(), f.icon, "ready") end   -- Icon Shape
		end
		-- Remaining time drains toward the edge opposite the returning color.
		sheet:SetReverseFill(direction ~= "top")
		local okb = pcall(sheet.SetTimerDuration, sheet, d, Interp, Dir.RemainingTime)
		sheet:SetShown(okb and true or false)
	elseif f.engineSheet then
		f.engineSheet:Hide()
	end
	if barOn then
		local okb = pcall(f.bar.SetTimerDuration, f.bar, d, Interp, Dir.RemainingTime)
		f.bar:SetShown(okb and true or false)
	elseif f.bar:IsShown() then
		f.bar:Hide()
	end
end

-- Countdown Only Under on the engine's countdown: a step on the real time left
-- (it may be a hidden value) gives the numbers' opacity, handed straight to
-- SetAlpha and never looked at. One curve per number of seconds, made once.
local underCurves = {}
local function underCurve(sec)
	local c = underCurves[sec]
	if c == nil then
		c = false
		if C_CurveUtil and C_CurveUtil.CreateCurve then
			local ok, made = pcall(C_CurveUtil.CreateCurve)
			if ok and made then
				local linear = Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear
				if made.SetType and linear then pcall(made.SetType, made, linear) end
				-- under the seconds: shown; from there up: hidden
				if pcall(made.AddPoint, made, math.max(0, sec - 0.05), 1) and pcall(made.AddPoint, made, sec, 0) then c = made end
			end
		end
		underCurves[sec] = c
	end
	return c or nil
end
local function engineCountdownUnder(f)
	local fs = f.countBound and f.count or f.cdText   -- (the addon's bound number takes the under-N rule too)
	if fs == nil then
		local ok, got = pcall(f.cooldown.GetCountdownFontString, f.cooldown)
		fs = ok and got or false
		f.cdText = fs
	end
	if not fs then return end
	local under = IconOpt(f.entry, "countdownUnder") or 0
	local c = under > 0 and f.ecdDur and f.ecdDur.EvaluateRemainingDuration and underCurve(under)
	if c then
		local ok, a = pcall(f.ecdDur.EvaluateRemainingDuration, f.ecdDur, c)
		if ok and pcall(fs.SetAlpha, fs, a) then f.cdTextUnder = true return end
	end
	if f.cdTextUnder then f.cdTextUnder = nil; fs:SetAlpha(1) end
end

-- "Always" and "only while on cooldown" modes, on cooldown: dim, countdown, sweep, bar.
local function drawCooldown(f, start, duration, remaining)
	local e = f.entry
	setReady(f, false)
	if engineOn() and not SP.readyDemoActive and not e.item then   -- (3.0.9.24: a Custom Reminder's item has no spell cooldown for the game to draw: its own numbers)
		if f.ecdStartSeen ~= start then f.ecdStartSeen = start; f.realDone = nil end   -- a new cooldown
		drawEngineCooldown(f)
		-- Gray Out holds while the REAL cooldown runs: the game's end signal (realDone)
		-- brings the colour back even if our estimate still says cooling
		if f.realDone then setDesat(f, false) end
		-- dim while the REAL cooldown runs, full the moment it ends (the estimate may lag);
		-- "only while on cooldown" goes invisible (and stops catching clicks) then instead
		local onlyCooling = IconOpt(f.entry, "mode") == "cooldown"
		local _, dim = coolingLook(f)
		-- faded (D51): both inputs times the fade, plain numbers (the curve's answer is never read)
		local fade = f.fade or 1
		local readyA = onlyCooling and 0 or (IconOpt(e, "opacity") or 1)
		if f.ecdDur then curveAlpha(f, f.ecdDur, readyA * fade, dim * fade) end
		if f.realDone then f.fadeBase = readyA end   -- the game says it is over: the curve shows it ready
		if onlyCooling and f.realDone then curveMouseOff(f) end
		engineCountdownUnder(f)
		return
	end
	local under = IconOpt(f.entry, "countdownUnder") or 0
	if IconOpt(f.entry, "showCountdown") ~= false and (under <= 0 or remaining < under) then
		-- the text only changes once a second (or once a minute): build the string then, not ten times a second
		local shown = remaining >= 60 and -math.floor(remaining / 60) or math.ceil(remaining)
		if f.countShown ~= shown then
			f.countShown = shown
			f.count:SetText(shown < 0 and string.format("%dm", -shown) or string.format("%d", shown))
		end
	elseif f.countShown ~= false then f.countShown = false; f.count:SetText("") end
	if f.countShown then SP:CountdownPaint(f.count, "ready", remaining, duration) end   -- Cooldown Numbers (the addon's own number)
	local frac = duration > 0 and math.max(0, math.min(1, remaining / duration)) or 0
	local style = IconOpt(e, "sweepStyle") or "radial"
	if style == "radial" then
		if not f.cooldown:IsShown() then f.cooldown:Show() end
		if f.cdStart ~= start or f.cdDuration ~= duration then
			f.cooldown:SetCooldown(start, duration); f.cdStart, f.cdDuration = start, duration
		end
		f.overlay:Hide()
	elseif style == "vertical" then
		f.cooldown:Hide()
		f.overlay:SetHeight(math.max(0.5, frac * f.icon:GetHeight()))
		if not f.overlay:IsShown() then f.overlay:Show() end
	else
		f.cooldown:Hide(); f.overlay:Hide()
	end
	if (IconOpt(e, "barStyle") or "none") ~= "none" then
		f.bar:SetValue(frac)
		if not f.bar:IsShown() then f.bar:Show() end
	elseif f.bar:IsShown() then f.bar:Hide() end
end

-- (3.0.9.26) a totem's own cooldown, read as a spell's is in the pass below (WoW: Forever: the game's flags decide,
-- the estimate times it): cooling (true / false), then start, duration, remaining for drawCooldown (a start may stand
-- for a run the game draws). ShamanPower_ReadyTotems.lua asks while the totem is not down.
function R.totemCooldown(f, entry, now)
	local st
	if FLAGS then
		if f.flagFresh then f.flagFresh = nil; readFlags(entry, true, false, false)
		elseif flagState[entry.key] == "cooling" then readFlags(entry, false, false, false) end
		st = flagState[entry.key]
	end
	local start, duration = cooldownOf(entry, st ~= nil)
	local timed = start and duration and duration > GCD_MAX
	local remaining = 0
	if timed then remaining = start + duration - now end
	local ready = not timed or remaining <= 0
	if st == "cooling" and timed and ready and not f.flagRecheck then
		f.flagRecheck = true   -- the estimate's run is over: ask the game once
		readFlags(entry, true, false, false)
		st = flagState[entry.key]
	end
	if FLAGS then
		if st == "cooling" and f.flagWas ~= "cooling" then f.flagRun = (f.flagRun or 0) + 1; f.realDone = nil end
		if st ~= "cooling" then f.flagRecheck = nil end
		f.flagWas = st
	end
	if st == "ready" then return false end
	if st == "cooling" then
		if remaining < 0 then remaining = 0 end
		if not timed then
			if engineOn() then start, duration = -f.flagRun, nil else start, duration = now, 0 end
		end
		return true, start, duration, remaining
	end
	if ready then return false end
	return true, start, duration, remaining
end

-- The 0.2 s pass and the events that wake it run only while Ready Reminders is
-- on (off is the Anniversary default). Everything that changes the setting (the
-- settings, /spready on|off, the setup tour, an import) calls
-- UpdateReadyReminders, which switches them here. The pass itself never
-- switches the ticker off: it runs inside the core's walk over the active
-- subsystems, and taking an entry out of that list mid-walk breaks the walk.
local wakeFrame   -- made at login with the subsystem
local WAKE_EVENTS = { "PLAYER_TOTEM_UPDATE", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
	"WEAPON_ENCHANT_CHANGED", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED" }   -- (the last four: Weapon Imbue, Weapon Set)
local ticking = nil
local function setTicking(on)
	if ticking == on or not wakeFrame then return end
	ticking = on
	if on then
		if SP.EnableUpdateSubsystem then SP:EnableUpdateSubsystem("readyReminders") end
		for _, ev in ipairs(WAKE_EVENTS) do pcall(wakeFrame.RegisterEvent, wakeFrame, ev) end
		pcall(wakeFrame.RegisterUnitEvent, wakeFrame, "UNIT_SPELLCAST_SUCCEEDED", "player")   -- Shocks: which shock was cast
	else
		if SP.DisableUpdateSubsystem then SP:DisableUpdateSubsystem("readyReminders") end
		wakeFrame:UnregisterAllEvents()
	end
	R.Gcd.sync()
end
-- (3.0.9.26) Show the Global Cooldown: a cast's start, heard only while the setting is on
function R.Gcd.sync()
	if not wakeFrame then return end
	if ticking and SV().showGCD == true then
		pcall(wakeFrame.RegisterUnitEvent, wakeFrame, "UNIT_SPELLCAST_START", "player")
	else
		pcall(wakeFrame.UnregisterEvent, wakeFrame, "UNIT_SPELLCAST_START")
	end
end

local function readyPass(self)
	local sv = SV()
	if SP.ReadyCustom then SP.ReadyCustom.Sync() end   -- (3.0.9.24) a profile, an import: its Custom Reminders
	if SP.ReadyTotems then SP.ReadyTotems.Fresh() end   -- (3.0.9.26) the totems' order, if spells changed while it was off
	if self.readyPositioning or self.readyDemoActive then return end
	local hideAll = not sv.enabled or self:IsOff()
	if hideAll then
		for _, f in pairs(frames) do
			if f:IsShown() then f:Hide() end; f.wasReady = nil; f.gridVis = nil   -- gridVis: they appear anew
			setFade(f, 1)   -- (D51) a hidden icon is never faded
			if f.stack and SP.ReadyStacks then SP.ReadyStacks.Idle() end   -- (3.0.9.2) nothing to read
			if f.procSt and SP.ReadyProcs then SP.ReadyProcs.Idle(f) end   -- (3.0.9.14) Clearcasting
			if f.shieldSt and SP.ReadyShieldCharges then SP.ReadyShieldCharges.Idle(f) end   -- (3.0.9.17) Shield's charges
			if f.entry.totem and SP.ReadyTotems then SP.ReadyTotems.Idle(f) end   -- (3.0.9.26) a totem: first sight again
		end
		Buff.Pass(false, true)   -- (D52) their buffs too
		SP.ReadyShield.setWanted(false)   -- (3.0.9.17)
		self.readyCooling = false   -- nothing to draw: sleep until an event wakes the ticker
		rangeSync()
		return
	end
	local now = GetTime()
	local inCombat = InCombatLockdown()
	-- a fight began or ended: every ready icon's effects redone (Glow Only In Combat)
	if R.fxCombat ~= inCombat then
		R.fxCombat = inCombat
		for _, f in pairs(frames) do
			if f.wasReady and f:IsShown() and (f.fade or 1) >= 1 and IconOpt(f.entry, "mode") ~= "flash" then playEffects(f) end
		end
	end
	local cooling = false   -- anything still counting down? if not, the ticker can sleep (see the subsystem callback)
	for _, entry in ipairs(self.ReadyReminderSpells) do
		local f = frames[entry.key]
		local can = usable(entry) and playerKnows(entry)
		local want = can and spellOn(entry) and placed(entry)
		-- (A26) off on the Icons tab, on in Ready Flash: timed like the rest, never on screen
		local flashOnly = false
		if not want and can and not entry.totem and R.FlashTab.on(entry) and not entry.stacks and not entry.proc then want = true; flashOnly = true end   -- (3.0.9.26: a totem has no Ready Flash)
		if entry.shield then SP.ReadyShield.setWanted(want) end   -- (3.0.9.17) the shield-gone hook kept bound while it is used
		if f then f.inUse = want end   -- its flags are read on the cooldown events (Forever)
		-- Only In Combat (the icon's own, else the page's): hidden out of combat, or faded
		-- with Fade Instead of Hide (D51; not in "never", where it is never on screen)
		local faded = false
		if want and not flashOnly and not inCombat and IconOpt(entry, "onlyInCombat") then   -- (a flash-only spell: the Ready Flash tab's Only In Combat, in flashWanted)
			if IconOpt(entry, "fadeInsteadOfHide") and IconOpt(entry, "mode") ~= "flash" then faded = true
			else want = false end
		end
		-- (A27) Hide In Town: hidden, or faded to Appearance > Visibility's Faded Opacity (quiet, as a fade is)
		local townFade
		if want and not flashOnly and SP.TownHides and SP:TownHides("rr") then
			if SP:TownFades() then faded = true; townFade = SP:TownFadeAlpha() else want = false end
		end
		-- (3.0.9.26) Fire Nova: Only Show While a Fire Totem Is Down (R.FireNova.hides)
		if want and not flashOnly and entry.key == "firenova" and R.FireNova.hides(entry) then want = false end
		-- Keep the countdown clear until the spell is ready.
		local recall = entry.key == "recall"
		local suggest = want and not flashOnly and (recall or entry.key == "projection") and IconOpt(entry, "moveAdvice")
		if want and entry.stacks then
			-- (3.0.9.2) Maelstrom Weapon: its stacks, drawn by ShamanPower_ReadyStacks.lua
			if not f then f = self:CreateReadyReminderFrame(entry) end
			f.inUse = false   -- (no cooldown flags to read)
			setFade(f, faded and (townFade or fadedOpacity(entry)) or 1)
			if SP.ReadyStacks and not f.spStacksTest then SP.ReadyStacks.Pass(f, inCombat) end   -- (Test Icon running: it draws)
			if f.fadeGlide then fadeGlideNow(f) end
		elseif want and entry.proc then
			-- (3.0.9.14) Clearcasting: shown while the buff is on you, drawn by ShamanPower_ReadyProcs.lua
			if not f then f = self:CreateReadyReminderFrame(entry) end
			f.inUse = false   -- (no cooldown flags to read)
			setFade(f, faded and (townFade or fadedOpacity(entry)) or 1)
			if SP.ReadyProcs then SP.ReadyProcs.Pass(f, inCombat) end
			if f.fadeGlide then fadeGlideNow(f) end
		elseif want and entry.totem and SP.ReadyTotems then
			-- (3.0.9.26) a totem: its time left while it's down, then as its Show says (ShamanPower_ReadyTotems.lua)
			if not f then f = self:CreateReadyReminderFrame(entry) end
			f.inUse = true   -- (its cooldown's flags are read on the cooldown events, as a spell's)
			setFade(f, faded and (townFade or fadedOpacity(entry)) or 1)
			if SP.ReadyTotems.Pass(f, now) then cooling = true end   -- (a number ticking: the passes keep coming)
			if f.fadeGlide then fadeGlideNow(f) end
		elseif want then
			if not f then f = self:CreateReadyReminderFrame(entry); f.inUse = true end
			local mode = flashOnly and "flash" or (IconOpt(entry, "mode") or "ready")
			setFade(f, faded and (townFade or fadedOpacity(entry)) or 1)   -- before any alpha this pass (in a fight: 1)
			-- WoW: Forever: the game's own flags decide (see readFlags); the estimate times it
			local st
			local flags = FLAGS and not entry.imbue and not entry.shield and not entry.weaponSet and not entry.item   -- (the imbue, the shield, the weapon set and a Custom Reminder's item have no spell cooldown to ask about)
			if flags then
				if f.flagFresh then f.flagFresh = nil; readFlags(entry, true, false, false)
				elseif flagState[entry.key] == "cooling" then readFlags(entry, false, false, false) end
				st = flagState[entry.key]
			end
			local start, duration = cooldownOf(entry, st ~= nil)
			local ready, remaining = true, 0
			local timed = start and duration and duration > GCD_MAX
			if timed then
				remaining = start + duration - now
				ready = remaining <= 0
			end
			if st == "cooling" and timed and ready and not f.flagRecheck then
				-- the estimate's run is over: ask the game once (its end signal may not come)
				f.flagRecheck = true
				readFlags(entry, true, false, false)
				st = flagState[entry.key]
			end
			if entry.imbue then
				local tex = imbueIcon()
				if f.imbueTex ~= tex then f.imbueTex = tex; f.icon:SetTexture(tex); R.Keys.paint(f) end   -- (3.0.9.24: its key follows)
			elseif entry.shield then   -- (3.0.9.17)
				local tex = SP.ReadyShield.icon()
				if f.shieldTex ~= tex then f.shieldTex = tex; f.icon:SetTexture(tex); R.Keys.paint(f) end   -- (3.0.9.24: its key follows)
			elseif entry.weaponSet then
				local tex = R.WeaponSet.icon()
				if f.wsTex ~= tex then f.wsTex = tex; f.icon:SetTexture(tex); R.WeaponSet.label(f) end
			end
			if flags then
				if st == "cooling" and f.flagWas ~= "cooling" then
					f.flagRun = (f.flagRun or 0) + 1   -- a new cooldown: the last one's end signal is not this one's
					f.realDone = nil
				end
				if st ~= "cooling" then f.flagRecheck = nil end
				f.flagWas = st
			end
			if st == "ready" then
				ready, remaining = true, 0
			elseif st == "cooling" then
				ready = false
				if remaining < 0 then remaining = 0 end
				if not timed then
					-- a cooldown the game reports and we never timed: the engine draws it
					if engineOn() then start, duration = -f.flagRun, nil else start, duration = now, 0 end
				end
			end
			if not ready then
				cooling = true
				if f.gcdOn then f.gcdOn = nil; f.gcdSwipe:Clear() end   -- (3.0.9.26) its own cooldown now: that one shows
				if timed and not f.flashedEarly and not faded then flashEarlyCheck(f, duration, remaining) end
			end
			-- (3.0.9.20) Show Early: Only When Ready comes up its seconds before the spell is ready, drawn as a cooling
			-- icon is in "always" mode (While On Cooldown's look); our estimate times it, as it times Flash Early. A
			-- cooldown we never timed waits for ready, as before.
			local se = mode == "ready" and IconOpt(entry, "showEarly") or 0
			local early = se > 0 and not ready and timed and remaining <= se
				and not entry.imbue and not entry.shield and not entry.weaponSet
			f.gridEarly = early or nil
			f.gridReady = ready
			if recall or entry.key == "projection" then
				f.moveRecommended = suggest and ready and self:TotemMoveSpell() == entry.ids[1]
				self:SetTotemMoveLabel(f, f.moveRecommended, recall, SV().totemMoveText, false, SV().totemMoveBorder)
			end
			if ready then
				-- faded (D51): quiet; it still counts as seen ready, so the pull plays nothing for it
				if f.wasReady == false and not faded then
					-- (A25) reset early: its own effects; its sound takes the Ready sound's place, its flash the Ready Flash's
					local sounded, flashed = false, false
					if Reset.check(f) then sounded, flashed = Reset.play(f) end
					if not sounded then readySound(f) end
					if not f.flashedEarly and not flashed then readyFlash(f) end   -- (Flash Early already flashed it)
				elseif f.wasReady == false then
					Reset.check(f)   -- (faded: quiet; the cast is spent all the same)
				end
				f.wasReady, f.flashedEarly = true, nil
				if (mode == "cooldown" and not f.moveRecommended) or mode == "flash" then
					-- "only while on cooldown" / "never" (Ready Flash only): a ready spell has nothing to show
					if f:IsShown() then setReady(f, true); stopEffects(f); f:Hide() end
				else
					if not f:IsShown() then f:Show() end
					setReady(f, true)
				end
			elseif mode == "always" or mode == "cooldown" or early then
				f.wasReady = false; f.lastDuration = duration
				if early then curveMouseBack(f) end   -- (hidden, Only When Ready held its mouse: on screen now)
				if not f:IsShown() then f:Show() end
				drawCooldown(f, start, duration, remaining)
			elseif entry.shield and SP.ReadyShield.always(entry) then
				-- (3.0.9.17, A116) Shield, Show: Always: a shield on you, the icon stays, plain (no effect, no cooldown
				-- look); its charges are drawn on it below
				f.wasReady = false; f.lastDuration = duration
				f.gridReady = true
				stopEffects(f)
				setDesat(f, false)
				if f.cooldown:IsShown() then f.cooldown:Hide() end
				if f.overlay:IsShown() then f.overlay:Hide() end
				if f.bar:IsShown() then f.bar:Hide() end
				if f.countShown ~= nil then f.count:SetText(""); f.countShown = nil end
				curveMouseBack(f)
				local a = IconOpt(entry, "opacity") or 1
				f:SetAlpha(a * (f.fade or 1)); f.fadeBase = a
				if not f:IsShown() then f:Show() end
			elseif mode == "flash" then
				-- never on screen (Ready Flash only): the pass still times it for the flash
				f.wasReady = false; f.lastDuration = duration
				stopEffects(f); curveMouseBack(f)
				if f:IsShown() then f:Hide() end
			else
				f.wasReady = false; f.lastDuration = duration
				stopEffects(f)
				-- Forever: stay on screen, invisible, and let the real cooldown's curve
				-- show the icon when it ends, even if our estimate says it is still cooling
				local curved = false
				if engineOn() and not entry.imbue and not entry.shield and not entry.weaponSet and not entry.item and not self.readyDemoActive and C_CurveUtil then   -- (the imbue, the shield, the weapon set and a Custom Reminder's item have no spell cooldown object: plain hide)
					-- fetch the duration object once per cooldown, and again when the client
					-- says a cooldown changed (see the wake frame)
					if f.readyDurStart ~= start or f.cdChanged then
						if f.readyDurStart ~= start then f.realDone = nil end   -- a new cooldown, not a refetch of this one
						f.readyDurStart, f.cdChanged = start, nil
						local id = clientSpellID(entry)
						local okd, d = pcall(C_Spell.GetSpellCooldownDuration, id, true)
						f.readyDur = okd and d or nil
						if f.readyDur then watchRealEnd(f, f.readyDur) end
					end
					if f.readyDur then
						-- nothing of "always" mode may stay behind: the sweep's numbers and
						-- the bar ignore the icon's alpha (the mode can change mid-cooldown)
						if f.cooldown:IsShown() then f.cooldown:Hide() end
						if f.overlay:IsShown() then f.overlay:Hide() end
						if f.bar:IsShown() then f.bar:Hide() end
						if f.engineSheet and f.engineSheet:IsShown() then f.engineSheet:Hide() end
						SP:ReadyUnbindCount(f)
						if f.countShown ~= nil then f.count:SetText(""); f.countShown = nil end
						f.ecdOn = nil
						if not f.realDone then curveMouseOff(f) end
						if not f:IsShown() then f:Show() end
						-- faded (D51): the ready input times the fade (a plain number; the answer is never read)
						local readyA = IconOpt(entry, "opacity") or 1
						curved = curveAlpha(f, f.readyDur, readyA * (f.fade or 1), 0)
						f.fadeBase = f.realDone and readyA or 0   -- held at 0 while it cools: nothing to glide
					end
				end
				if not curved then
					curveMouseBack(f)
					if f:IsShown() then f:Hide() end
				end
			end
			if f.fadeGlide then fadeGlideNow(f) end   -- (D51) a fight ended: down to faded
			if entry.shield and SP.ReadyShieldCharges then SP.ReadyShieldCharges.Pass(f, ready) end   -- (3.0.9.17, A116) its charges
		elseif f and not f.spStacksTest then   -- (Maelstrom's Test Icon shows it whatever Show says)
			-- not on screen now (switched off, or Only In Combat out of combat): it is
			-- first sight again when it comes back, as when every icon was hidden
			-- (a cooldown that ended meanwhile makes no sound at the next pull)
			if f:IsShown() then f:Hide() end
			f.wasReady, f.flashedEarly = nil, nil
			setFade(f, 1)   -- (D51) a hidden icon is never faded
			if entry.stacks and SP.ReadyStacks then SP.ReadyStacks.Idle() end   -- (3.0.9.2) nothing to read
			if entry.proc and SP.ReadyProcs then SP.ReadyProcs.Idle(f) end   -- (3.0.9.14) Clearcasting
			if entry.shield and SP.ReadyShieldCharges then SP.ReadyShieldCharges.Idle(f, can and spellOn(entry) and placed(entry)) end   -- (3.0.9.17) its charges
			if entry.totem and SP.ReadyTotems then SP.ReadyTotems.Idle(f) end   -- (3.0.9.26) a totem: first sight again when it comes back
		end
		-- (3.0.9.14) Clearcasting hidden out of combat by Only In Combat (or Hide In Town): its game parts made
		-- now, still hidden, because a fight cannot make them
		if entry.proc and not want and not inCombat and can and spellOn(entry) and placed(entry) and SP.ReadyProcs then
			if not f then f = self:CreateReadyReminderFrame(entry) end
			if f:IsShown() then f:Hide() end
			SP.ReadyProcs.Prepare(f)
		end
		-- (3.0.9.13) Maelstrom Weapon hidden out of combat only by Only In Combat (or Hide In Town): its game
		-- parts made now, still hidden, because a fight cannot make them (ShamanPower_ReadyStacks.lua S.Prepare)
		if entry.stacks and not want and not inCombat and can and spellOn(entry) and placed(entry)
			and SP.ReadyStacks and SP.ReadyStacks.Prepare then
			if not f then f = self:CreateReadyReminderFrame(entry) end
			if not f.spStacksTest then
				if f:IsShown() then f:Hide() end
				SP.ReadyStacks.Prepare(f)
			end
		end
	end
	layoutGrid(false); layoutRows(false)
	rangeSync()
	R.Oom.sync()   -- (3.0.9.2) When Out of Mana
	R.FireNova.sync()   -- (3.0.9.24) Fire Nova: Dim While No Fire Totem Is Down
	-- (D52) each spell's buff on or off as its icon allows; a buff whose time this pass writes
	-- (a client with no duration binding) keeps the passes coming, as a countdown does
	local buffTicks = Buff.Pass(inCombat)
	self.readyCooling = cooling or buffTicks
end

-- fromTick: the subsystem's own pass. A setting found off there (changed
-- without a call to this) switches the ticker off on the next frame, outside
-- the core's walk.
local function tickerOffIfDisabled()
	if not SV().enabled or SP:IsOff() then setTicking(false) end
end
function SP:UpdateReadyReminders(fromTick)
	local on = SV().enabled and not self:IsOff() and true or false   -- off as well while ShamanPower is switched off
	if on or not fromTick then setTicking(on)
	elseif ticking then C_Timer.After(0, tickerOffIfDisabled) end
	readyPass(self)
end

-- ---------------------------------------------------------------------------
-- Positioning / test / reset
-- ---------------------------------------------------------------------------
function SP:ShowAllReadyReminders()
	self.readyPositioning = true
	SV().locked = false
	R.applyThrough()   -- (3.0.9.9) moving: every icon takes the mouse, whatever Click Through says
	for _, entry in ipairs(self.ReadyReminderSpells) do
		if spellOn(entry) and usable(entry) and placed(entry) then
			local f = self:CreateReadyReminderFrame(entry)
			setFade(f, 1)       -- (D51) full while placed
			curveMouseBack(f)   -- draggable again
			stopEffects(f)
			f.cooldown:Hide(); f.overlay:Hide(); f.bar:Hide(); SP:ReadyUnbindCount(f); f.count:SetText(""); f.countShown = nil
			setDesat(f, false); f:SetAlpha(IconOpt(entry, "opacity") or 1)
			f.label:SetShown(entry.weaponSet and IconOpt(entry, "wsWord") ~= false or (not entry.weaponSet and IconOpt(entry, "showNames") == true)); f:Show()
			if entry.stacks and SP.ReadyStacks then SP.ReadyStacks.Demo(f, nil) end   -- (3.0.9.2) its whole look, at 5 stacks
			if entry.proc and SP.ReadyProcs then SP.ReadyProcs.Demo(f) end   -- (3.0.9.14) Clearcasting: as if it were on you
		end
	end
	layoutGrid(true); layoutRows(true)
	rangeSync()   -- nothing is range-checked while positioning
	Buff.Pass(false, true)   -- (D52) no buffs while the icons are placed
	SP:Print("Ready Reminders unlocked: drag the icons where you want them, then /spready lock"
		.. " (or turn off Unlock Position in settings).")
end

function SP:HideAllReadyReminders()
	self.readyPositioning = false
	SV().locked = true
	R.applyThrough()   -- (3.0.9.9) Click Through again
	for _, f in pairs(frames) do f:Hide() end
	self:UpdateReadyReminders()
	if self.SettingsTestDone then self:SettingsTestDone() end
end

function SP:ResetReadyReminderPositions()
	-- only the placement in use: Grid puts the block back on its default spot and
	-- keeps the Free spots, Free lays the icons out again and keeps the grid's spot,
	-- Rows puts every row back on its default spot, one under the other
	local grid, rows = gridOn(), rowsOn()
	if grid then
		SV().gridPos = nil
		if gridAnchor then applyGridPos() end
	elseif rows then
		for i, r in ipairs(rowsList()) do r.pos = nil; if R.anchors[i] then R.applyRowPos(i) end end
	else
		SV().positions = {}
	end
	for _, f in pairs(frames) do applyPos(f) end
	gridDirty = true
	layoutGrid(self.readyPositioning); layoutRows(self.readyPositioning)
	SP:Print(grid and "Ready Reminders: grid position reset." or rows and "Ready Reminders: row positions reset." or "Ready Reminders: positions reset.")
end

-- One reminder back where it starts (Unlock UI: that box's Reset). Grid: the block's spot, as above.
-- Rows: that row's spot.
function SP:ResetReadyReminderPosition(frame)
	if frame and frame.spRowIndex then
		local i = frame.spRowIndex
		local r = rowsList()[i]
		if r then r.pos = nil end
		R.applyRowPos(i)
		gridDirty = true
		layoutRows(self.readyPositioning)
		return
	end
	if (gridOn() or rowsOn()) and frame and frame.entry and R.own(frame.entry) then   -- (3.0.9.2) its own spot
		SV().positions[frame.entry.key] = nil
		applyPos(frame)
		return
	end
	if gridOn() or rowsOn() or not (frame and frame.entry) then return self:ResetReadyReminderPositions() end
	SV().positions[frame.entry.key] = nil
	applyPos(frame)
	gridDirty = true
	layoutGrid(self.readyPositioning); layoutRows(self.readyPositioning)
end

-- Setup tour demo: every enabled icon runs a pretend cooldown, staggered, so
-- both looks are on screen: on cooldown (dimmed, counting down) then ready
-- (lit up). Honors the mode: in "only when ready" the icon vanishes while
-- on cooldown, as it does in play.
local DEMO_CD, DEMO_READY = 5, 3
function SP:ReadyRemindersDemo(on)
	if on then
		local wasActive = self.readyDemoActive
		self.readyDemoActive = true
		for _, f in pairs(frames) do setFade(f, 1) end   -- (D51) the previews keep the in-a-fight look
		self:UpdateAllReadyReminderAppearance()
		rangeSync()   -- the demo's icons are never range-checked
		Buff.Pass(false, true)   -- (D52) nor do the buffs show over the borrowed icons
		-- The preview shows every borrowed icon (enabled or not) before calling
		-- this; sorting them right here, in the same frame, means the disabled
		-- ones never get drawn. Waiting for the first tick flashed them all.
		if wasActive then
			if self.readyDemoTick then self.readyDemoTick() end
			return   -- re-entrant: options changed, keep cycling
		end
		local t0 = GetTime()
		if self.readyDemoTicker then self.readyDemoTicker:Cancel() end
		local function tick()
			if not self.readyDemoActive then return end
			local now = GetTime()
			local idx, readyCount, total = 0, 0, 0
			for _, entry in ipairs(self.ReadyReminderSpells) do
				local f = frames[entry.key]
				local want = spellOn(entry) and usable(entry) and placed(entry)
				if want then
					if not f then f = self:CreateReadyReminderFrame(entry) end
					idx = idx + 1; total = total + 1
					local cycle = DEMO_CD + DEMO_READY
					local t = (now - t0 + idx * 1.7) % cycle
					local mode = IconOpt(entry, "mode") or "ready"
					f.moveRecommended = nil
					f.gridReady = t >= DEMO_CD
					if entry.stacks then
						-- (3.0.9.2) Maelstrom Weapon: its stacks count up 1 to 5 and hold, the time running down
						readyCount = readyCount + 1
						if not f:IsShown() then f:Show() end
						if SP.ReadyStacks then SP.ReadyStacks.Demo(f, now - t0 + idx * 1.7) end
					elseif entry.proc then
						-- (3.0.9.14) Clearcasting: as if the buff were on you
						readyCount = readyCount + 1
						if not f:IsShown() then f:Show() end
						if SP.ReadyProcs then SP.ReadyProcs.Demo(f) end
					elseif entry.totem and SP.ReadyTotems then
						-- (3.0.9.26) a totem: as if it were down, its time left counting
						readyCount = readyCount + 1
						if not f:IsShown() then f:Show() end
						SP.ReadyTotems.Demo(f, now - t0 + idx * 1.7)
					elseif entry.shield and SP.ReadyShield.always(entry) and t < DEMO_CD then
						-- (3.0.9.17, A116) Shield, Show: Always: on screen with its charges, 3, 2, 1, then gone (below)
						if not f:IsShown() then f:Show() end
						stopEffects(f)
						f.cooldown:Hide(); f.overlay:Hide(); f.bar:Hide()
						if SP.ReadyShieldCharges then SP.ReadyShieldCharges.Demo(f, 3 - math.floor(t / DEMO_CD * 3)) end
					elseif t < DEMO_CD then
						if mode == "always" or mode == "cooldown" then
							if not f:IsShown() then f:Show() end
							drawCooldown(f, now - t, DEMO_CD, DEMO_CD - t)
						elseif f:IsShown() then f:Hide(); stopEffects(f) end
					else
						readyCount = readyCount + 1
						if mode == "cooldown" then
							if f:IsShown() then setReady(f, true); stopEffects(f); f:Hide() end
						else
							if not f:IsShown() then f:Show() end
							setReady(f, true)
						end
						if entry.shield and SP.ReadyShieldCharges then SP.ReadyShieldCharges.Demo(f, 0) end   -- (gone: no charges)
					end
				elseif f and f:IsShown() then
					f:Hide()
				end
				if f then f.spDemoOff = not want end   -- ticked off: no cell in the settings preview's grid
			end
			layoutGrid(false); layoutRows(false)   -- the grid fills and empties as it would in play
			-- tell the preview which icons this demo is keeping hidden (see ShamanPowerPreview showFrame)
			for _, fr in pairs(frames) do fr.spDemoHidden = not fr:IsShown() end
			self.readyDemoStatus = total == 0 and "No spells enabled - tick some below."
				or string.format("%d of %d ready - the rest are counting down", readyCount, total)
		end
		self.readyDemoTick = tick
		self.readyDemoTicker = C_Timer.NewTicker(0.1, tick)
		tick()
	else
		self.readyDemoActive = nil
		self.readyDemoTick = nil
		if self.readyDemoTicker then self.readyDemoTicker:Cancel(); self.readyDemoTicker = nil end
		self.readyDemoStatus = nil
		for _, f in pairs(frames) do stopEffects(f); f.cooldown:Hide(); f.overlay:Hide(); f.bar:Hide(); SP:ReadyUnbindCount(f); f.count:SetText(""); f.countShown = nil; f.spDemoHidden = nil; f.spDemoOff = nil; f:Hide() end
		if frames.shocks then applyShockLook(frames.shocks) end   -- the demo showed every shock: back to the known ones
		-- the settings preview hands its frames back on the points they had when it
		-- borrowed them (this runs after that): Placement, Reset or a drag made meanwhile
		-- would be undone, so every icon goes back on the spot the settings say now
		for _, f in pairs(frames) do f.gridAnchored = nil; applyPos(f) end
		self:UpdateReadyReminders()
		layoutGrid(self.readyPositioning); layoutRows(self.readyPositioning)   -- the pass skips the layout while positioning
	end
end

-- The icons that are switched on (and usable on this client): Unlock UI boxes
-- only these, never a row of every reminder the player turned off.
function SP:ReadyReminderEnabledFrames()
	local out = {}
	for _, entry in ipairs(self.ReadyReminderSpells) do
		if spellOn(entry) and usable(entry) and placed(entry) and IconOpt(entry, "mode") ~= "flash" then
			out[#out + 1] = frames[entry.key] or self:CreateReadyReminderFrame(entry)
		end
	end
	return out
end

-- (3.0.9.2) the reminders on their own spot (Maelstrom Weapon's Wings / Fill), added to `out`
function R.ownFrames(out)
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		if R.own(entry) and not R.ownOff(entry) and spellOn(entry) and usable(entry) then
			out[#out + 1] = frames[entry.key] or SP:CreateReadyReminderFrame(entry)
		end
	end
	return out
end
-- What Unlock UI boxes: the icons one by one, or in Grid placement the one block
-- (sized for every enabled icon; the demo fills and empties it meanwhile).
function SP:ReadyReminderMoverFrames()
	if rowsOn() then
		-- one box per row (Move This Row: just that one); the frames the rows lay out are made first
		local only = R.moveOnly
		R.moveOnly = nil
		self:ReadyReminderEnabledFrames()
		local out = {}
		for i in ipairs(rowsList()) do
			if only == nil or only == i then out[#out + 1] = R.ensureRowAnchor(i) end
		end
		if only == nil then R.ownFrames(out) end   -- (3.0.9.2) Wings / Fill: a box of its own
		layoutRows(self.readyPositioning)
		return out
	end
	if not gridOn() then return self:ReadyReminderEnabledFrames() end
	local enabled = self:ReadyReminderEnabledFrames()   -- (makes the frames the block lays out)
	if #enabled == 0 then return {} end
	local out = {}
	for _, f in ipairs(enabled) do if not R.own(f.entry) then out[1] = ensureGridAnchor() break end end
	R.ownFrames(out)   -- (3.0.9.2) Wings / Fill: a box of its own
	layoutGrid(self.readyPositioning); layoutRows(self.readyPositioning)
	return out
end

if SP.RegisterPreview then
	local list = {}
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		-- every usable spell's frame is borrowed (so toggling one on during the
		-- step lands inside the preview); the demo shows only the enabled ones
		list[#list + 1] = function()
			if not usable(entry) then return nil end
			local f = frames[entry.key] or SP:CreateReadyReminderFrame(entry)
			-- created after the demo sorted its icons (first mount): a ticked-off spell stays hidden
			if SP.readyDemoActive and not spellOn(entry) then f.spDemoHidden = true; f.spDemoOff = true end
			return f
		end
	end
	SP:RegisterPreview("readyreminders", { frames = list, demo = "SP:ReadyRemindersDemo", pad = 24,
		pane = { grid = true, columns = 2, maxScale = 2.4 } })   -- settings-window pane only: big icons in a grid
	-- Ready Flash's spot (Unlock UI only: the settings preview never borrows it)
	SP:RegisterPreview("readyflash", { frame = function() return ensureFlash() end, demo = "SP:ReadyFlashDemo" })
end
if SP.RegisterPreview then
	-- the spells' own flash spots (Unlock UI only)
	SP:RegisterPreview("readyflashspell", { frame = function() return nil end, demo = "SP:ReadyFlashSpellDemo" })
	-- (D52) the buffs In Their Own Spot (Unlock UI only)
	SP:RegisterPreview("readybuffspot", { frame = function() return nil end, demo = "SP:ReadyBuffSpotDemo" })
end
if SP.UnlockModules then
	table.insert(SP.UnlockModules, {
		key = "readyflash", label = "Ready Flash",
		enabled = function() return SV().enabled ~= false and flashUsedAnywhere() end,
		save = function(frame) saveFlashPos(frame) end,
		reset = function() SP:ReadyFlashResetPosition() end,
	})
	table.insert(SP.UnlockModules, {
		key = "readyflashspell", label = "Ready Flash",
		frames = function() return SP:ReadyFlashSpellFrames() end,
		enabled = function() return SV().enabled ~= false and (flashMoveOnly ~= nil or next(SV().flashPositions) ~= nil) end,
		save = function(frame) saveFlashSpot(frame) end,
		reset = function() SP:ReadyFlashResetSpellSpots() end,
		resetOne = "ReadyFlashResetSpellSpot",   -- a box's Reset: that spell's own spot only
	})
	-- (D52) a buff In Its Own Spot: a box each
	table.insert(SP.UnlockModules, {
		key = "readybuffspot", label = "Buff",
		frames = function() return SP:ReadyBuffSpotFrames() end,
		enabled = function() return SV().enabled ~= false and #Buff.SpotKeys({}) > 0 end,
		save = function(frame) Buff.SaveSpot(frame) end,
		reset = function() SP:ReadyBuffSpotResetAll() end,
		resetOne = "ReadyBuffSpotReset",   -- a box's Reset: that buff only
	})
end

-- ---------------------------------------------------------------------------
-- Diagnostics: /spdiag ready
-- ---------------------------------------------------------------------------
function SP:ReadyRemindersDiag()
	local out = { "=== ShamanPower ready reminders probe ===" }
	local sv = SV()
	out[#out + 1] = string.format("enabled=%s mode=%s locked=%s cooldown api=%s", tostring(sv.enabled), tostring(sv.mode), tostring(sv.locked),
		(SPCompat and SPCompat.GetSpellCooldown) and "SPCompat" or "native")
	for _, entry in ipairs(self.ReadyReminderSpells) do
		local id = clientSpellID(entry)
		local start, duration = cooldownOf(entry)
		out[#out + 1] = string.format("%-20s on=%-5s clientID=%-7s known=%-5s cd start=%s dur=%s shown=%s", entry.name, tostring(spellOn(entry)),
			tostring(id), tostring(id and playerKnows(entry)), tostring(start), tostring(duration), tostring(frames[entry.key] and frames[entry.key]:IsShown()))
	end
	-- (3.0.9.2) Maelstrom Weapon: how its stacks are drawn
	if SP.ReadyStacks and catalogByKey.maelstrom and usable(catalogByKey.maelstrom) then
		out[#out + 1] = SP.ReadyStacks.Diag(frames.maelstrom)
	end
	if SP.ReadyTotems and SP.ReadyTotems.Diag then out[#out + 1] = SP.ReadyTotems.Diag() end   -- (3.0.9.26) the totems
	-- (D52) each buff's display: its look, how the game draws it, on / off (never what the buff reads)
	for _, entry in ipairs(Buff.list) do
		local B = Buff.of[entry.key]
		out[#out + 1] = string.format("buff %-20s ids=%s look=%s drawn by=%s on=%s alpha=%s fails=%s waiting=%s", entry.buff.label,
			table.concat(entry.buff.ids, ","), tostring(IconOpt(entry, "buffLook")),
			B and (B.c and "game" or (B.P and "addon" or "-")) or "-", tostring(B and B.on), tostring(B and B.alpha),
			tostring(B and B.fails or 0), tostring(Buff.dirty == true))
	end
	return out
end

-- ---------------------------------------------------------------------------
-- Options (injected into the core options table under fluffy)
-- ---------------------------------------------------------------------------
-- Shocks switched on while a single shock reminder is still on: offer to hide
-- the three, so there are not four icons for one cooldown
local function shocksTurnedOn()
	local sv = SV()
	local any = false
	for _, key in ipairs(SHOCK_FAMILY) do
		local e = catalogByKey[key]
		if e and usable(e) and spellOn(e) then any = true end
	end
	if not any or not SP.ShowSPDialog then return end
	SP:ShowSPDialog({
		key = "ready_shocks_singles",
		title = "Hide the single shock reminders?",
		text = "Combined Shocks now stands for Earth, Flame and Frost Shock. Hide their own three reminders so you do not see four icons for one cooldown? You can turn them back on in the list any time.",
		buttons = {
			{ text = "Hide Them", onClick = function()
				for _, key in ipairs(SHOCK_FAMILY) do sv.spells[key] = false end
				SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders()
				local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
				if reg then reg:NotifyChange("ShamanPower") end   -- the open settings show the three switched off
			end },
			{ text = "Keep Them" },
		},
	})
end

SP.ReadyShocksTurnedOn = shocksTurnedOn   -- the setup tour's spell list offers the same

-- ---------------------------------------------------------------------------
-- Settings per icon, for the settings window's Your Icons row and its
-- right-click menu (ShamanPower_Config ReadyIcons.lua). Every write goes one
-- way: the icons read their settings again and are drawn again.
-- ---------------------------------------------------------------------------
local function refreshIcons()
	SP:UpdateAllReadyReminderAppearance()   -- (reads every setting again: settingsChanged)
	SP:UpdateReadyReminders()
end
local function copyValue(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = x end
	return t
end
-- (3.0.9.24) a Custom Reminder's item is never dark on the page: it shows on screen while it's on you or in your bags
SP.ReadyReminderKnown = function(entry) if entry.item then return true end return playerKnows(entry) end
-- (D52) the buff an icon's spell puts on you, for its menu: nil when it puts none on you in
-- this game. name, timed (it has a time left), known (it can come up now) and, when not,
-- the plain line saying why nothing shows yet (two rows, as the menu draws them).
function SP.ReadyReminderBuffInfo(_, key)
	local entry = catalogByKey[key]
	local b = entry and entry.buff
	if not (b and usable(entry)) then return nil end
	local info = b.info or {}
	b.info = info
	info.name, info.timed = b.label, b.timed
	info.wings = b.wings and true or nil   -- (3.0.9.22) its Buff Display offers Wings
	local known
	if b.talent then
		known = Buff.KnowsTalent(b)
		info.line1 = "You don't have the " .. b.label .. " talent:"
	elseif b.setBonus then
		known = Buff.HasSetBonus(b)
		info.line1 = "You don't have the " .. Buff.SetName(b) .. " 4-piece bonus:"
	else
		known = playerKnows(entry)
		info.line1 = "You haven't learned " .. entry.name .. " yet:"
	end
	info.known = known and true or false
	info.line2 = "there's no buff to show yet."
	return info
end
-- (D52) Move This Buff: its box in Unlock UI (In Its Own Spot)
function SP.ReadyReminderBuffMove(_, key) SP:ReadyBuffMoveSpot(key) end
function SP.ReadyReminderIconOpt(_, key, opt)   -- what the icon uses now: its own, else the page's
	local entry = catalogByKey[key]
	return entry and IconOpt(entry, opt)
end
function SP.ReadyReminderPageOpt(_, opt) return SV()[opt] end
-- (3.0.9.3) the page's own value (Appearance > Fonts & Textures' Number Sizes): every icon
-- without its own uses it; an icon's own (its right-click menu) still wins
function SP.ReadyReminderSetPageOpt(_, opt, value)
	if not ICON_KEY[opt] then return end
	SV()[opt] = copyValue(value)
	refreshIcons()
end
function SP.ReadyReminderOwnOpt(_, key, opt)    -- nil: the icon follows the page
	local own = iconTable()[key]
	if type(own) ~= "table" then return nil end
	return own[opt]
end
function SP.ReadyReminderHasOwn(_, key)
	local own = iconTable()[key]
	return type(own) == "table" and next(own) ~= nil
end
-- value nil: back to the page's setting
function SP.ReadyReminderSetIconOpt(_, key, opt, value)
	if not (catalogByKey[key] and ICON_KEY[opt]) then return end
	local icons = iconTable()
	local own = icons[key]
	if type(own) ~= "table" then
		if value == nil then return end
		own = {}
		icons[key] = own
	end
	own[opt] = copyValue(value)
	if opt == "mode" and value == "flash" and not IconOpt(catalogByKey[key], "flash") then own.flash = true end
	if next(own) == nil then icons[key] = nil end
	-- as the page's Countdown Text does: the game's own numbers switched on too
	if opt == "showCountdown" and value == true and SP.EnableCountdownNumbers then SP:EnableCountdownNumbers() end
	refreshIcons()
end
function SP.ReadyReminderResetIcon(_, key)
	local icons = iconTable()
	if icons[key] == nil then return end
	icons[key] = nil
	refreshIcons()
end
-- this icon's own settings become theirs (none: theirs are removed); targets: a key or a list
function SP.ReadyReminderCopyIcon(_, fromKey, targets)
	local icons = iconTable()
	local src = icons[fromKey]
	if type(targets) ~= "table" then targets = { targets } end
	for _, key in ipairs(targets) do
		if key ~= fromKey and catalogByKey[key] then
			if type(src) == "table" and next(src) ~= nil then
				local t = {}
				for k, v in pairs(src) do
					if not Buff.Skip(key, k) then t[k] = copyValue(v) end   -- (D52) no buff here: not its buff's settings
				end
				icons[key] = next(t) and t or nil
			else
				icons[key] = nil
			end
		end
	end
	refreshIcons()
end
-- Show, as the old page offered it: "always" split by the cooling look
-- (always_bright: full color while it cools)
function SP.ReadyReminderShowOf(_, key)
	local entry = catalogByKey[key]
	if not entry then return "ready" end
	local m = IconOpt(entry, "mode") or "ready"
	if m == "cooldown" or m == "flash" then return m end
	if m ~= "always" then return "ready" end
	if IconOpt(entry, "desaturate") == false and (IconOpt(entry, "dimOpacity") or 0.35) >= 1 then return "always_bright" end
	return "always"
end
function SP.ReadyReminderSetShow(_, key, v)
	local entry = catalogByKey[key]
	if not entry then return end
	local icons = iconTable()
	local own = icons[key]
	if type(own) ~= "table" then own = {}; icons[key] = own end
	if v == "cooldown" then
		-- starts in full color (it is the only look it has); Gray Out / Opacity still apply
		if IconOpt(entry, "mode") ~= "cooldown" then own.desaturate = false; own.dimOpacity = 1 end
		own.mode = "cooldown"
	elseif v == "always_bright" then
		own.mode = "always"; own.desaturate = false; own.dimOpacity = 1
	elseif v == "always" then
		own.mode = "always"; own.desaturate = true
		if (IconOpt(entry, "dimOpacity") or 0.35) >= 1 then own.dimOpacity = 0.35 end
	elseif v == "flash" then
		own.mode = "flash"; own.flash = true   -- the flash is all it shows: on
	else
		own.mode = "ready"
	end
	refreshIcons()
end
-- the icon's own settings as they are (nothing: it uses the defaults), for Copy Settings
function SP.ReadyReminderOwnSnapshot(_, key)
	local own = iconTable()[key]
	local t = {}
	if type(own) == "table" then for k, v in pairs(own) do t[k] = copyValue(v) end end
	return t
end
-- Paste Settings: a copied icon's settings become this icon's (exactly: what the
-- source used from the defaults, this one uses from them too)
function SP.ReadyReminderPasteSnapshot(_, key, snap)
	if not (catalogByKey[key] and type(snap) == "table") then return end
	local t = {}
	for k, v in pairs(snap) do
		if not Buff.Skip(key, k) then t[k] = copyValue(v) end   -- (D52) no buff here: not its buff's settings
	end
	iconTable()[key] = next(t) and t or nil
	refreshIcons()
end
-- Copy <Group> To All Icons: these settings of this icon, on every other icon; the
-- rest of their settings stay as they are. targets (a list of keys): only those icons
-- (3.0.9.2: Copy Appearance To... one icon, and To This Row)
function SP.ReadyReminderCopyGroup(_, fromKey, opts, targets)
	local icons = iconTable()
	local src = icons[fromKey]
	if type(src) ~= "table" then src = nil end
	local only
	if type(targets) == "table" then only = {}; for _, k in ipairs(targets) do only[k] = true end end
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		local key = entry.key
		if key ~= fromKey and usable(entry) and (not only or only[key]) then
			local own = icons[key]
			if type(own) ~= "table" then own = {}; icons[key] = own end
			for _, opt in ipairs(opts) do
				local v = src and src[opt]
				if v == nil then own[opt] = nil else own[opt] = copyValue(v) end
			end
			if next(own) == nil then icons[key] = nil end
		end
	end
	refreshIcons()
end
-- Combined Shocks: how its icon shows the shocks (its menu's Shocks group)
function SP.ReadyReminderShockOpt(_, field)
	local sv = SV()
	if field == "shockIcon" then return shockStyle(sv) end
	if field == "shockPick" then
		if sv.shockIcon == "earth" then return "earthshock" end
		return sv.shockPick or "earthshock"
	end
	if field == "shockKeepLast" then return sv.shockKeepLast == true end
end
function SP.ReadyReminderSetShockOpt(_, field, v)
	local sv = SV()
	if field == "shockIcon" then
		if sv.shockIcon == "earth" then sv.shockPick = "earthshock" end   -- the old choice kept its shock
		sv.shockIcon = v
	elseif field == "shockPick" then
		if sv.shockIcon == "earth" then sv.shockIcon = "one" end
		sv.shockPick = v
	elseif field == "shockKeepLast" then
		sv.shockKeepLast = v and true or false
	else
		return
	end
	refreshIcons()
end
-- the module switched on and off (the sidebar's switch)
function SP.ReadyRemindersEnabled() return SV().enabled and true or false end
function SP.SetReadyRemindersEnabled(_, v)
	SV().enabled = v and true or false
	refreshIcons()
end
-- The "settings moved" notice at the top of the page (3.0.6 and 3.0.7 only), for
-- players who had Ready Reminders before; Got it hides it for good.
local function noticeVersionOK()
	local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local v = meta and meta("ShamanPower", "Version")
	if type(v) ~= "string" then return false end
	local a, b, c = v:match("^(%d+)%.(%d+)%.(%d+)")
	a, b, c = tonumber(a), tonumber(b), tonumber(c)
	-- 3.0.6 and 3.0.7 (3.0.5: this beta build, before its version goes up)
	return a == 3 and b == 0 and c ~= nil and c >= 5 and c <= 7
end
function SP.ReadyReminderNoticeShown()
	return SV().notice306 ~= true and noticeVersionOK()
end
function SP.ReadyReminderNoticeDone()
	SV().notice306 = true
	settingsChanged()
end
-- Unlock UI's mouse wheel over a Ready Reminders box: get, set, min, max, step, percent.
-- An icon's box: its own Icon Size / Opacity. The Grid block: every icon in it, each
-- a step. The flash: the spell's own Flash Size (a spell's own spot), or every
-- spell's that uses the shared spot.
function SP.ReadyReminderBoxAccess(_, what, frame)
	if not frame then return nil end
	local opt, lo, hi, step, pct = "iconSize", 24, 96, 2, false
	if what == "opacity" then opt, lo, hi, step, pct = "opacity", 0.2, 1, 0.05, true
	elseif what == "flashSize" then opt, lo, hi, step = "flashSize", 48, 200, 4
	elseif what == "buffOwnSize" then opt, lo, hi, step, pct = "buffOwnSize", 0.3, 1, 0.05, true end   -- (D52) a buff In Its Own Spot
	local targets = {}
	if what == "buffOwnSize" then
		targets[1] = frame.spBuffKey and catalogByKey[frame.spBuffKey] or nil
	elseif frame.entry and frame.entry.key and what ~= "flashSize" then
		targets[1] = frame.entry
	elseif frame.spFlashKey then
		targets[1] = catalogByKey[frame.spFlashKey]
	elseif what == "flashSize" then
		for _, entry in ipairs(SP.ReadyReminderSpells) do
			if usable(entry) and IconOpt(entry, "flash") and not SV().flashPositions[entry.key] then targets[#targets + 1] = entry end
		end
	else   -- the Grid block
		for _, entry in ipairs(SP.ReadyReminderSpells) do
			if spellOn(entry) and usable(entry) then targets[#targets + 1] = entry end
		end
	end
	if #targets == 0 then return nil end
	local first = targets[1]
	local function get() return IconOpt(first, opt) end
	local function set(v)
		local base = IconOpt(first, opt) or v
		local icons = iconTable()
		for _, entry in ipairs(targets) do
			local cur = IconOpt(entry, opt) or base
			local nv = math.max(lo, math.min(hi, cur + (v - base)))
			local own = icons[entry.key]
			if type(own) ~= "table" then own = {}; icons[entry.key] = own end
			own[opt] = nv
		end
		refreshIcons()
		if frame.spFlashKey then flashProxy(frame.spFlashKey) end
		if frame.spBuffKey then Buff.Proxy(frame.spBuffKey) end   -- (its box's copy, at the new size)
	end
	return get, set, lo, hi, step, pct
end
-- the same setting as its switch under Spells
function SP.ReadyReminderSetSpell(_, key, on)
	local entry = catalogByKey[key]
	if not entry then return end
	SV().spells[key] = on and true or false
	if on then R.rowOnTurnOn(key) end   -- (Rows: on the last row, so it shows)
	refreshIcons()
	if on and entry.combo then shocksTurnedOn() end
end
-- the icon's picture: one texture, or (Combined Shocks) each shock known
function SP.ReadyReminderIconTextures(_, key, out)
	local entry = catalogByKey[key]
	if not entry then return 0 end
	if entry.combo then
		local n = 0
		for _, k in ipairs(SHOCK_FAMILY) do
			local e = catalogByKey[k]
			if e and usable(e) and playerKnows(e) then n = n + 1; out[n] = GetSpellTextureC(clientSpellID(e)) or 136024 end
		end
		if n == 0 then n = 1; out[1] = GetSpellTextureC(8042) or 136024 end
		return n
	end
	if entry.imbue then out[1] = imbueIcon(); return 1 end
	if entry.shield then out[1] = SP.ReadyShield.icon(); return 1 end   -- (3.0.9.17)
	if entry.weaponSet then out[1] = R.WeaponSet.icon(); return 1 end   -- (A28)
	if entry.item then out[1] = entry.item.icon or 134400; return 1 end   -- (3.0.9.24) a Custom Reminder's item
	if entry.byName then out[1] = entry.proc.icon or 134400; return 1 end   -- (3.0.9.24) a buff added by name: its picture once seen
	local id = clientSpellID(entry)
	out[1] = id and GetSpellTextureC(id) or 136024
	return 1
end
-- a sound from the list, at the icon's volume (the menu's speaker buttons and Test Sound)
function SP.ReadyReminderPlaySound(_, name, key)
	local entry = key and catalogByKey[key]
	local vol = entry and IconOpt(entry, "soundVolume") or SV().soundVolume or 100
	if SP.PlaySoundWithVolume and SP.GetSoundFile then
		SP:PlaySoundWithVolume(SP:GetSoundFile(name or (entry and IconOpt(entry, "soundName")) or "Raid Warning"), vol, true)
	end
end

-- ---------------------------------------------------------------------------
-- The Ready Flash tab (A26). Everything about the flash in one place: its own Spells
-- row (click a spell: it flashes when ready, whether or not it shows an icon), one look
-- every flash shares, when it plays, and its spot. A spell's menu on the tab keeps only
-- what is truly per spell (on / off, Flash Early, a spot of its own with its own size).
-- One table (this file is near Lua's 200 locals).
-- ---------------------------------------------------------------------------
-- the spell flashes when ready (its own switch; the page's old "all icons" switch is moved below)
function R.FlashTab.on(entry) return IconOpt(entry, "flash") == true end

-- once, the first load with the tab: what every icon's menu held becomes the tab's.
-- The page's one switch: every spell it covered gets its own On. A spell's own look
-- values go (the look is one now); its own spot keeps its own Size. "Never (Ready
-- Flash Only)" becomes: off on the Icons tab, on in Ready Flash. Nobody's flash stops,
-- and nobody's starts: a spell that was off on the Icons tab never flashed, so it keeps no flash.
function R.FlashTab.migrate()
	local sv = SV()
	if sv.flashTab then return end
	sv.flashTab = 1
	local icons = iconTable()
	if sv.flash == true then
		for _, entry in ipairs(SP.ReadyReminderSpells) do
			if IconOpt(entry, "flash") and SP.ReadyReminderOn(entry) then
				local own = icons[entry.key]
				if type(own) ~= "table" then own = {}; icons[entry.key] = own end
				own.flash = true
			end
		end
		sv.flash = false
	end
	for key, own in pairs(icons) do
		if type(own) == "table" then
			own.flashAnim, own.flashHold, own.flashName, own.flashMin = nil, nil, nil, nil
			if not sv.flashPositions[key] then own.flashSize = nil end
			local e = catalogByKey[key]
			local wasOn = e == nil or SP.ReadyReminderOn(e)
			if own.mode == "flash" then
				own.mode = nil; sv.spells[key] = false
				if wasOn then own.flash = true else own.flash = nil end
			elseif not wasOn then
				own.flash = nil   -- (off on the Icons tab: it never flashed)
			end
			if next(own) == nil then icons[key] = nil end
		end
	end
	settingsChanged()
end

-- the spells with a spot of their own, by name
function R.FlashTab.ownSpots()
	local names = {}
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		if SV().flashPositions[entry.key] then names[#names + 1] = entry.name end
	end
	return names
end

function R.FlashTab.inject(root)
	if root.args.fluffy.args.readyflash_section then return end
	local function sv() return SV() end
	local function look() SP:ReadyFlashRefresh() end
	local args = {
		iconsHeader = { order = 0.1, type = "header", name = "Spells" },
		-- the Spells row: the settings window draws it (ReadyIcons.lua); the text is what a search finds
		yourFlash = { order = 0.2, type = "description", width = "full",
			name = "Click a spell to flash it when it is ready. Right-click it for its own spot, its size there and Flash Early." },
		lookHeader = { order = 1, type = "header", name = "Look" },
		flashAnim = { order = 1.1, type = "select", name = "Animation", width = 1.0,
			values = { grow = "Grow and Fade", pop = "Pop", fade = "Fade Only" }, sorting = { "grow", "pop", "fade" },
			get = function() return sv().flashAnim or "grow" end, set = function(_, v) sv().flashAnim = v end },
		flashSize = { order = 1.2, type = "range", name = "Size", min = 48, max = 200, step = 4, width = 1.0,
			desc = "The flash on the shared spot. A spell with a spot of its own has its own Size in its menu.",
			get = function() return sv().flashSize or 96 end, set = function(_, v) sv().flashSize = v; look() end },
		flashHold = { order = 1.3, type = "range", name = "Time On Screen", min = 0.5, max = 3, step = 0.1, width = 1.0,
			desc = "Seconds from the flash's start to its end.",
			get = function() return sv().flashHold or 1 end, set = function(_, v) sv().flashHold = v end },
		flashName = { order = 1.4, type = "toggle", name = "Show Spell Name", width = 1.0,
			desc = "The spell's name under the flash.",
			get = function() return sv().flashName == true end, set = function(_, v) sv().flashName = v and true or false; look() end },
		flashTest = { order = 1.9, type = "execute", name = "Test the Ready Flash", width = 1.2,
			desc = "Plays one flash on the shared spot with the look above.",
			func = function() SP:ReadyFlashTest(nil) end },
		whenHeader = { order = 2, type = "header", name = "When" },
		flashEarly = { order = 2.2, type = "range", name = "Flash Early", min = 0, max = 5, step = 0.5, width = 1.0,
			desc = "Seconds before the spell is ready, once per cooldown. 0: the moment it is ready. A spell's menu can give it its own.",
			get = function() return sv().flashEarly or 0 end, set = function(_, v) sv().flashEarly = v end },
		flashCombat = { order = 2.3, type = "toggle", name = "Only In Combat", width = 1.0,
			desc = "No flashes out of a fight.",
			get = function() return sv().flashCombat == true end, set = function(_, v) sv().flashCombat = v and true or false end },
		positionHeader = { order = 3, type = "header", name = "Position" },
		flashMove = { order = 3.1, type = "execute", name = "Move Ready Flash", width = 1.2,
			desc = "Unlock UI with just the Ready Flash's box: drag it where you want it, then press Done to come back here.",
			hidden = function() return not SP.UnlockModuleFrames end,
			func = function() SP:ReadyFlashMove() end },
		flashReset = { order = 3.2, type = "execute", name = "Reset Position", width = 1.0,
			desc = "Puts the shared spot back a little above the middle of your screen.",
			func = function() SP:ReadyFlashResetPosition() end },
		ownSpots = { order = 3.3, type = "description", width = "full",
			name = function()
				local names = R.FlashTab.ownSpots()
				if #names == 0 then return "Every spell flashes on the shared spot. Right-click a spell above to give it a spot of its own." end
				return "Spells with a spot of their own: " .. table.concat(names, ", ") .. ". Right-click a spell above to move it or send it back to the shared spot."
			end },
		ownReset = { order = 3.4, type = "execute", name = "Use Shared Position for All Spells", width = 1.0,
			desc = "Every spell flashes on the shared spot again.",
			hidden = function() return #R.FlashTab.ownSpots() == 0 end,
			func = function() SP:ReadyFlashResetSpellSpots() end },
	}
	SP.OrderSettingsBands({ args = args }, {
		{ header = "iconsHeader", name = "Spells", keys = { "yourFlash" } },
		{ header = "lookHeader", name = "Look", keys = { "flashSize", "flashAnim", "flashHold", "flashName" } },
		{ header = "whenHeader", name = "When", keys = { "flashEarly", "flashCombat" } },
		{ header = "positionHeader", name = "Position", keys = { "flashMove", "ownSpots", "ownReset", "flashReset" },
			names = { flashMove = "Move the Ready Flash", flashReset = "Reset Shared Flash Position" } },
		{ header = "testHeader", name = "Test", keys = { "flashTest" } },
	})
	-- every write on the tab: each icon reads its settings again
	for _, option in pairs(args) do
		if type(option) == "table" and type(option.set) == "function" then
			local set = option.set
			option.set = function(...) set(...); settingsChanged() end
		end
	end
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[args.yourFlash] = "readyFlashIcons"
	root.args.fluffy.args.readyflash_section = { order = 9.6, type = "group", name = "Ready Flash", args = args }
end

-- The page (D40, 2026-10-02): the notice, the Spells row and Position. Every other
-- setting lives in each icon's right-click menu (ShamanPower_Config ReadyIcons.lua).
local function InjectOptions()
	local root = SP.options
	if not (root and root.args and root.args.fluffy and root.args.fluffy.args) then return end
	if root.args.fluffy.args.readyreminders_section then return end
	local function refresh() SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders() end
	local args = {
			-- 3.0.6 and 3.0.7: a card at the top for players who had Ready Reminders before
			-- (the settings window draws it: ReadyIcons.lua, the notice row)
			enabled = { order = 0.005, type = "toggle", width = "full", name = "Enable Ready Reminders",
				desc = "Turn Ready Reminders on or off. Every spell's settings stay as they are.",
				get = function() return SP.ReadyRemindersEnabled() end,
				set = function(_, v) SP:SetReadyRemindersEnabled(v) end },
			noticeHeader = { order = 0.01, type = "header", name = "Settings Moved",
				hidden = function() return not SP.ReadyReminderNoticeShown() end },
			notice306 = { order = 0.02, type = "description", width = "full",
				name = "Ready Reminders has moved to a per-spell settings menu.",
				hidden = function() return not SP.ReadyReminderNoticeShown() end },
			-- the Spells row: the settings window draws it (ReadyIcons.lua); the text is what a
			-- search finds (every setting is in an icon's menu)
			iconsHeader = { order = 0.1, type = "header", name = "Spells" },
			yourIcons = { order = 0.2, type = "description", width = "full",
				name = "Click a spell to show or hide it. Right-click it for its settings: Show, Only In Combat,"
					.. " Fade Instead of Hide, Look, When Ready, While On Cooldown, Out of Range and Sound."
					.. " Vertical - Fills Back In, Sweep Direction: From The Top or From The Bottom."
					-- (D52) the buff a spell puts on you, in that spell's menu (this game's buffs only)
					.. " Your buff on its icon (" .. Buff.Names() .. "): Show The Buff In The Icon's Corner,"
					.. " As Its Own Icon (Side: Above, Below, Left, Right or In Its Own Spot) or As An Edge Around The Icon;"
					.. " Time Left, Time Turns Gold Under, Edge Color."
					-- (3.0.9.2) Maelstrom Weapon (WoW: Forever)
					.. (catalogByKey.maelstrom and usable(catalogByKey.maelstrom) and (" Maelstrom Weapon: Look (Icon + Stack Number, Charge Bar,"
						.. " Charge Bar Only, Number Only, Wings, Fill, Fill The Icon, Storm Glow), Show While You Have Stacks or Only At 5 Stacks, Stacks: Stack Number,"
						.. " Time Left (Number or Drain), Stack Color, Color At 5 Stacks, At 5 Stacks.") or "")
					-- (3.0.9.26, A155) every totem you know, under Totems
					.. " Totems: Show While It's Down, While It's Down, Then Its Cooldown or Always (Dim When It's Not Down);"
					.. " Time Left: Show Time Left, Where, Text Size, Color, Red For The Last, Tenths Of A Second; When It Runs Out." },

			-- Rows placement: the spells on no row (ShamanPower_Config ReadyIcons.lua, the unplaced row)
			yourUnplaced = { order = 0.21, type = "description", width = "full", name = " " },
			-- (3.0.9.24, A123-A125) WoW: Forever: the Custom Reminders you added, right under Spells (ShamanPower_Config
			-- ReadyIcons.lua, the custom row, with its own +); always there on Forever. The text is what a search finds.
			customHeader = { order = 0.22, type = "header", name = "Custom Reminders" },
			yourCustom = { order = 0.23, type = "description", width = "full",
				name = "Your own reminders: a spell's cooldown, a buff on you or an item's cooldown, added with the +."
					.. " Right-click one for its settings, or Remove Custom Reminder.",
				hidden = function() return not (SPCompat and SPCompat.FOREVER and SP.ReadyCustom) end },
			-- (A27) Hide In Town covers this page: one plain line, where the icons are
			townNote = { order = 0.015, type = "description", width = "full",
				name = function() return "|cff3FA9F5Out of the way|r " .. (SP.opt and SP.opt.townWhere == "anywhere" and "outside a fight" or "in a city or inn") .. " (Appearance > Visibility > Out Of The Way)." end,
				hidden = function() return not (SP.TownCovers and SP:TownCovers("rr")) end },
			move = { order = 1.5, type = "execute", name = "Move the Icons", width = 1.2,
				desc = function()
					if rowsOn() then return "Unlock UI with a box for each row: drag it where you want it, then press Done to come back here." end
					if gridOn() then return "Unlock UI with a box for the grid: drag it where you want it, then press Done to come back here." end
					return "Unlock UI with a box for each icon: drag it where you want it, then press Done to come back here."
				end,
				hidden = function() return not SP.UnlockModuleFrames end,
				func = function() SP:UnlockModuleFrames("readyreminders") end },
			-- (3.0.8: the old drag-the-icons switch is gone from the page; Move opens Unlock UI, with its boxes)
			unlock = { order = 3, type = "toggle", name = "Unlock Positions", width = 1.0, hidden = function() return SP.UnlockModuleFrames ~= nil end,
				desc = "Shows every enabled icon with settings hidden. Drag them, then press Done to return here.",
				get = function() return SP.readyPositioning == true end,
				set = function(_, v)
					if v then SP:RunWithSettingsHidden(nil, SP.ShowAllReadyReminders, SP.HideAllReadyReminders)
					else SP:HideAllReadyReminders() end
				end },
			reset = { order = 5, type = "execute", name = "Reset Positions",
				desc = function()
					if gridOn() then return "Puts the grid back on its default spot." end
					if rowsOn() then return "Puts every row back on its default spot, one under the other." end
					return "Lays the icons out again in a row or column (see Layout After Reset)."
				end, width = 1.0,
				func = function() SP:ResetReadyReminderPositions() end },
			arrange = { order = 4.9, type = "select", name = "Placement", width = 1.4,
				desc = "Free: each icon has its own spot, and a hidden icon leaves a gap. Grid: the icons form one block you move as a whole; the icons on screen fill it in the Spells row's order (drag a spell there to change it). Rows: you build each row yourself in the Spells row above, as many as you want, and move each row on its own.",
				values = { free = "Free (each icon its own spot)", grid = "Grid (fills in the Spells row's order)", rows = "Rows (you build each row)" },
				sorting = { "free", "grid", "rows" },
				get = function() return SV().arrange or "free" end,
				set = function(_, v)
					local sv = SV()
					local prev = sv.arrange or "free"
					sv.arrange = v
					if v == "rows" and type(sv.rows) ~= "table" then R.buildRows(prev) end   -- (the first time: from what is on screen)
					for _, f in pairs(frames) do f.gridAnchored = nil end
					R.changed()
				end },
			gridColumns = { order = 4.91, type = "range", name = "Icons Per Row", min = 1, max = 12, step = 1, width = 1.0,
				desc = "How many icons fit in a row before the next row starts. 1 makes a column.",
				hidden = function() return not gridOn() end,
				get = function() return SV().gridColumns or 6 end, set = function(_, v) SV().gridColumns = v; refresh() end },
			gridGrow = { order = 4.92, type = "select", name = "New Rows Go", width = 1.0,
				hidden = function() return not gridOn() end,
				values = { down = "Down", up = "Up" }, sorting = { "down", "up" },
				get = function() return SV().gridGrow or "down" end, set = function(_, v) SV().gridGrow = v; refresh() end },
			gridAlign = { order = 4.93, type = "select", name = "Align Rows", width = 1.0,
				desc = "Where a row that is not full sits: packed to the left, centered, or packed to the right. Left keeps every icon still as new ones join; Center and Right shift the row to make room.",
				hidden = function() return not gridOn() end,
				values = { left = "Left", center = "Center", right = "Right" }, sorting = { "left", "center", "right" },
				get = function() return SV().gridAlign or "center" end, set = function(_, v) SV().gridAlign = v; refresh() end },
			addRow = { order = 4.95, type = "execute", name = "Add a Row", width = 1.0,
				desc = "A new empty row under the others. Put spells and totems on it on this page (click one on the Spells or Totems line, or drag it); right-click the row's name for its spacing, direction and spot.",
				hidden = function() return not rowsOn() end,
				func = function() SP:ReadyRowAdd() end },
			layout = { order = 5.1, type = "select", name = "Layout After Reset", width = 1.0,
				hidden = function() return not freeOn() end,
				values = { row = "Row", column = "Column" },
				get = function() return SV().layout or "row" end, set = function(_, v) SV().layout = v end },
			-- (3.0.9.9) Click Through, as the Totem Bar's and the Cooldown Bar's (R.applyThrough)
			clickThrough = { order = 5.3, type = "select", name = "Click Through", width = 1.4,
				desc = "The icons ignore the mouse: no tooltip. Clicks land on whatever is behind them. In Combat: only during fights, so they're yours again between them. Move the Icons still works.",
				values = { off = "Off", combat = "In Combat", always = "Always" },
				sorting = { "off", "combat", "always" },
				get = function() return SV().clickThrough or "off" end,
				set = function(_, v) SP:ReadyReminderSetClickThrough(v) end },
			spacing = { order = 5.2, type = "range", name = "Icon Spacing", min = 0, max = 40, step = 1, width = 1.0,
				desc = "The gap between the icons: in the grid, or on every row at once (a row's own menu can give that row its own).",
				hidden = function() return not (gridOn() or rowsOn()) end,
				get = function() return SV().spacing or 8 end,
				set = function(_, v)
					SV().spacing = v
					if rowsOn() then
						for _, r in ipairs(rowsList()) do r.spacing = v end
						R.changed()
					elseif gridOn() then refresh() end
				end },
	}
	SP.OrderSettingsBands({ args = args }, {
		-- the pictures first, the switches under them (the owner, 2026-10-17: every icon page); the two
		-- Countdown Colors switches below join the "enabled" band by their order (3000 + n)
		{ header = "noticeHeader", name = "Settings Moved", keys = { "notice306" } },
		{ header = "iconsHeader", name = "Spells", keys = { "townNote", "yourIcons", "yourUnplaced" } },
		{ keys = { "enabled" } },
		{ header = "positionHeader", name = "Position", keys = { "move", "unlock", "arrange", "gridColumns", "gridGrow", "gridAlign", "addRow", "layout", "spacing", "reset" },
			names = { move = "Move the Ready Reminders", unlock = "Unlock Position", layout = "Layout After Reset",
				spacing = "Spacing", reset = "Reset Ready Reminder Positions" } },
		{ header = "clicksHeader", name = "Clicks", keys = { "clickThrough" }, names = { clickThrough = "Click Through the Ready Reminders" } },
		{ header = "customHeader", name = "Custom Reminders", keys = { "yourCustom" } },   -- (3.0.9.24, moved up below)
	})
	-- (3.0.9.24) Custom Reminders right under Spells, above the switches: listed last so every band before keeps its
	-- orders (the switches join the "enabled" band by theirs), then moved between Spells (2000s) and the switches (3000s)
	args.customHeader.order, args.yourCustom.order = 2500, 2501
	-- every write on this page: each icon reads its settings again (some setters draw nothing)
	for _, option in pairs(args) do
		if type(option) == "table" and type(option.set) == "function" then
			local set = option.set
			option.set = function(...) set(...); settingsChanged() end
		end
	end
	-- the notice and the Spells row, drawn by the settings window (ShamanPower_Config ReadyIcons.lua)
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[args.yourIcons] = "readyIcons"
	SP.OptionCustomRow[args.yourUnplaced] = "readyUnplaced"
	SP.OptionCustomRow[args.yourCustom] = "readyCustom"   -- (3.0.9.24) Custom Reminders
	SP.OptionCustomRow[args.notice306] = "readyNotice"
	-- Countdown Colors (3.0.9.1, A49): this page's own switch; the colors on Appearance > Colors & Borders
	args.countdownColors = { order = 3002, type = "toggle", width = "full", name = "Color the Cooldown Numbers",
		desc = "The number that counts a spell's cooldown down on its icon (Combined Shocks too) changes color as it runs: the Cooldown"
			.. " Numbers colors on Appearance > Colors & Borders (the same switch as there).",
		get = function() return SP.opt.readyCountdownColors == true end,
		set = function(_, v)
			if v then SP.opt.readyCountdownColors = true else SP.opt.readyCountdownColors = nil end
			if SP.CountdownChanged then SP:CountdownChanged() end
		end }
	args.buffTimerColors = { order = 3003, type = "toggle", width = "full", name = "Color the Buff Timers",
		desc = "A buff's time left on its icon changes color as it runs out: the Buff Timers colors on Appearance > Colors & Borders"
			.. " (the same switch as there). While this is on, the gold under N seconds steps aside.",
		get = function() return SP.opt.readyBuffTimerColors == true end,
		set = function(_, v)
			if v then SP.opt.readyBuffTimerColors = true else SP.opt.readyBuffTimerColors = nil end
			if SP.CountdownChanged then SP:CountdownChanged() end
		end }
	-- Dark Icons (3.0.9.13): a black edge and a slight vignette on each icon, the border black
	args.darkIcons = { order = 3004, type = "toggle", width = "full", name = "Dark Icons",
		desc = "A black edge and a slight dark vignette on each icon, and a black border; the pictures stay as they are."
			.. " Works with every Icon Shape. The same switch as on Appearance > Themes; the Dark theme card turns it on.",
		get = function() return SP.IconDarkOf and SP:IconDarkOf("ready") end,
		set = function(_, v) if SP.SetIconDark then SP:SetIconDark(v, "ready") end end }
	-- (3.0.9.26, Paton on Discord 12-02) the global cooldown's sweep on the icons (R.Gcd), with the page's other switches
	-- for how every icon draws
	args.showGCD = { order = 3005, type = "toggle", width = "full", name = "Show the Global Cooldown",
		desc = "While a spell you cast holds the global cooldown, a short sweep on every ready icon, the one the totem bar"
			.. " shows. In fights too. An icon showing its own cooldown keeps it.",
		get = function() return SV().showGCD == true end,
		set = function(_, v)
			SV().showGCD = v and true or false
			if not v then R.Gcd.clear() end
			R.Gcd.sync()
			settingsChanged()
		end }
	root.args.fluffy.args.readyreminders_section = { order = 9.5, type = "group", name = "Ready Reminders", args = args }
	R.FlashTab.migrate()   -- (A26) once: the icons' flash settings become the tab's
	R.FlashTab.inject(root)
end

-- (3.0.9.2) a color an icon picks in its menu, as a theme entry: "default" = the shared one, a
-- color = this icon's own (a function on R: this file's main chunk is at Lua's limit on locals)
function R.themeColor(key, opt, label)
	return { key = opt .. "." .. key, label = label,
		mayBeColor = true,   -- (a theme may hold a color here while the icon has none)
		get = function()
			local c = SP:ReadyReminderOwnOpt(key, opt)
			if type(c) ~= "table" then return "default" end
			local r, g, b = color(c, 1, 1, 1)
			return { r = r, g = g, b = b }
		end,
		set = function(v)
			if v == "default" then SP:ReadyReminderSetIconOpt(key, opt, nil)
			elseif type(v) == "table" then
				SP:ReadyReminderSetIconOpt(key, opt, { r = v.r or v[1], g = v.g or v[2], b = v.b or v[3] })
			end
		end }
end

-- (3.0.9.2) Maelstrom Weapon's stacks (ShamanPower_ReadyStacks.lua, loaded next): what it uses from here
SP.ReadyStacksAPI = { IconOpt = IconOpt, SV = SV, Buff = Buff, color = color, spellOn = spellOn, usable = usable,
	knows = playerKnows, mouseOff = curveMouseOff, mouseBack = curveMouseBack,
	readySound = readySound }   -- (3.0.9.9) Maelstrom Weapon's sound at 5 stacks: every reminder's own ready sound
-- (3.0.9.14) Clearcasting (ShamanPower_ReadyProcs.lua, loaded next): what it uses from here
SP.ReadyProcAPI = { IconOpt = IconOpt, Buff = Buff, color = color, mouseOff = curveMouseOff, mouseBack = curveMouseBack,
	readySound = readySound,
	readyFlash = readyFlash }   -- (3.0.9.20, Kai on Discord 11-21) the Ready Flash when it procs
-- (3.0.9.26, A155) the totems (ShamanPower_ReadyTotems.lua, loaded next): what they use from here. add: a totem's entry
-- in the list (after the spells; false: that key is taken); changed: the page and the layouts told
SP.ReadyTotemAPI = { IconOpt = IconOpt, color = color, setReady = setReady, drawCooldown = drawCooldown,
	playEffects = playEffects, stopGlowPulse = stopGlowPulse, readySound = readySound, mouseBack = curveMouseBack,
	engineOn = engineOn, cooldown = R.totemCooldown,
	add = function(e)
		if type(e) ~= "table" or type(e.key) ~= "string" or catalogByKey[e.key] then return false end
		local cat = SP.ReadyReminderSpells
		cat[#cat + 1] = e
		e.order = e.order or (2000 + #cat)
		catalogByKey[e.key] = e
		return true
	end,
	changed = function() R.gen = R.gen + 1; gridDirty = true; settingsChanged() end }

-- ---------------------------------------------------------------------------
-- (3.0.9.24, the owner's ask 12-09, A123-A125) Custom Reminders, WoW: Forever: a reminder of your own, added with
-- the page's + (ShamanPower_Config ReadyIcons.lua) by its name or ID: a spell's cooldown (Spell Cooldown), a buff on you
-- (Buff On You) or an item's cooldown (Item Cooldown). Each one is an entry in the list the built-in reminders are
-- in, so it works exactly as they do (Show, its menu, Free, Grid and Rows, Ready Flash, Unlock UI). A spell is read
-- as the built-in ones are (by its name: the highest rank you know); a buff as Clearcasting is (ShamanPower_ReadyProcs
-- .lua); an item by the game's cooldown for it, as the Mana Bar's potion is. Saved in sv.custom = { { t = "spell" |
-- "buff" | "item", id = n, name = s }, ... } (a buff added by its name: byName = true, name, ids = the IDs seen on
-- you), so profiles, export and the support code carry them. (Fields, not
-- locals: this file's main chunk is at Lua's 200-local limit.)
-- ---------------------------------------------------------------------------
SP.ReadyCustom = { gen = 0, KINDS = { spell = true, buff = true, item = true } }
function SP.ReadyCustom.KeyOf(t, id)
	id = tonumber(id)
	if not (SP.ReadyCustom.KINDS[t] and id) then return nil end
	return "custom" .. t .. id
end
-- (the owner, 12-09) a Buff On You added by its name: { t = "buff", byName = true, name = s, ids = { the IDs seen } }
function SP.ReadyCustom.NameKey(name)
	local s = tostring(name or ""):lower():gsub("[^%w]", "")
	if s == "" then return nil end
	return "custombuffn" .. s
end
function SP.ReadyCustom.RecKey(rec)
	if type(rec) ~= "table" then return nil end
	if rec.byName then
		if rec.t ~= "buff" then return nil end
		return SP.ReadyCustom.NameKey(rec.name)
	end
	return SP.ReadyCustom.KeyOf(rec.t, rec.id)
end
-- any spell in the game's data (SPCompat.SpellExists asks by name first, and this client hides some names: the
-- game's own answer, then its icon)
function SP.ReadyCustom.SpellExists(id)
	if SPCompat.SpellExists(id) then return true end
	local does = C_Spell and C_Spell.DoesSpellExist
	if does then
		local ok, yes = pcall(does, id)
		if ok and yes == true then return true end
	end
	return GetSpellTextureC(id) ~= nil
end
function SP.ReadyCustom.ItemExists(id)
	local get = (C_Item and C_Item.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
	if not get then return false end
	local ok, itemID = pcall(get, id)
	return ok and itemID ~= nil
end
-- nil while the game hasn't sent it yet (asked for here; GET_ITEM_INFO_RECEIVED, below, brings it)
function SP.ReadyCustom.ItemName(id)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if not name and rawget(_G, "GetItemInfo") then name = GetItemInfo(id) end
	if type(name) == "string" and name ~= "" then return name end
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	return nil
end
function SP.ReadyCustom.ItemIcon(id)
	local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
	if not icon and rawget(_G, "GetItemInfoInstant") then icon = select(5, GetItemInfoInstant(id)) end
	return icon or 134400   -- (the question mark)
end
-- the entry for a saved record (nil: a broken one)
function SP.ReadyCustom.Build(rec)
	local C = SP.ReadyCustom
	local t, id = rec.t, tonumber(rec.id)
	local key = C.RecKey(rec)
	if not key then return nil end
	local e = { key = key, custom = t, def = false, foreverOnly = true }
	if rec.byName then
		-- by name: shown while a buff of that name is on you; the game's part that draws it in a fight takes IDs,
		-- so the IDs seen on you out of a fight (SeenByName) are kept and used there
		e.byName = tostring(rec.name)
		e.name = e.byName
		e.ids = {}
		local map, first = {}, nil
		if type(rec.ids) == "table" then
			for _, x in ipairs(rec.ids) do
				x = tonumber(x)
				if x then map[x] = true; first = first or x end
			end
		end
		e.clientID = false
		e.proc = { buff = first, map = map, icon = (first and GetSpellTextureC(first)) or tonumber(rec.icon) or 134400 }
		return e
	end
	if t == "item" then
		e.ids = {}
		e.item = { id = id, icon = C.ItemIcon(id) }
		e.name = C.ItemName(id) or rec.name or ("Item " .. id)
	else
		e.ids = { id }
		e.clientID = id   -- (checked when it was added: SpellExists, above)
		e.name = SPCompat.SpellName(id) or rec.name or ((t == "buff" and "Buff " or "Spell ") .. id)
		if t == "buff" then e.proc = { buff = id, map = { [id] = true }, icon = GetSpellTextureC(id) or 134400 } end
	end
	return e
end
-- the list's custom entries as the saved table has them (a profile, an import, an add, a remove): each pass and the
-- page ask; nothing is done unless something changed
function SP.ReadyCustom.Sync()
	local C = SP.ReadyCustom
	local sv = ShamanPower_ReadyReminders
	if type(sv) ~= "table" then return end
	local list = type(sv.custom) == "table" and sv.custom or nil
	local n = list and #list or 0
	if C.seenSV == sv and C.seenList == list and C.seenN == n and C.seenGen == C.gen then return end
	C.seenSV, C.seenList, C.seenN, C.seenGen = sv, list, n, C.gen
	local want, keys = {}, {}
	if SPCompat and SPCompat.FOREVER then
		for i = 1, n do
			local rec = list[i]
			local key = C.RecKey(rec)
			if key and not want[key] then want[key] = rec; keys[#keys + 1] = key end
		end
	end
	local cat, changed = SP.ReadyReminderSpells, false
	for i = #cat, 1, -1 do
		local e = cat[i]
		if e.custom and not want[e.key] then
			table.remove(cat, i)
			catalogByKey[e.key] = nil
			local f = frames[e.key]
			if f then
				if f.procSt and SP.ReadyProcs then SP.ReadyProcs.Idle(f) end
				f:Hide()
				frames[e.key] = nil
			end
			changed = true
		end
	end
	for i, key in ipairs(keys) do
		local e = catalogByKey[key]
		if not e then
			e = C.Build(want[key])
			if e then cat[#cat + 1] = e; catalogByKey[key] = e; changed = true end
		end
		if e then e.order = 1000 + i end
	end
	if changed then
		R.gen = R.gen + 1
		gridDirty = true
		settingsChanged()
	end
end
function SP.ReadyCustom.Any()
	SP.ReadyCustom.Sync()
	for _, e in ipairs(SP.ReadyReminderSpells) do if e.custom then return true end end
	return false
end
-- a Spell Cooldown: known when any rank is (the game's answer for its name is the highest rank you know);
-- a Buff On You: always (it shows whenever the buff is on you)
function SP.ReadyCustom.Knows(e)
	if e.custom == "buff" then return true end
	local id = e.ids[1]
	if SPCompat.KnowsSpellID(id) then return true end
	local name = SPCompat.SpellName(id)
	local info = name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	local found = type(info) == "table" and info.spellID or nil
	if type(found) ~= "number" or (issecretvalue and issecretvalue(found)) then return false end
	return (IsPlayerSpell and IsPlayerSpell(found)) or (IsSpellKnown and IsSpellKnown(found)) or false
end
-- an Item Cooldown: on screen while the item is on you or in your bags
function SP.ReadyCustom.HasItem(e)
	local id = e.item.id
	local count = (C_Item and C_Item.GetItemCount) or rawget(_G, "GetItemCount")
	if count then
		local ok, n = pcall(count, id)
		if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) and n > 0 then return true end
	end
	local equipped = (C_Item and C_Item.IsEquippedItem) or rawget(_G, "IsEquippedItem")
	if equipped then
		local ok, on = pcall(equipped, id)
		if ok and on == true then return true end
	end
	return false
end
-- an Item Cooldown's start, duration: the game's, read the way the Mana Bar reads its potion's; when the game won't
-- say (a hidden value in a fight, or a cooldown on hold) the last run it said
function SP.ReadyCustom.ItemCooldown(e)
	local get = (C_Container and C_Container.GetItemCooldown) or rawget(_G, "GetItemCooldown")
	if get then
		local ok, start, dur, enable = pcall(get, e.item.id)
		local secret = issecretvalue
		if ok and type(start) == "number" and type(dur) == "number"
			and not (secret and (secret(start) or secret(dur) or secret(enable)))
			and enable ~= false and enable ~= 0 then
			local l = e.itemLast or {}
			l[1], l[2] = start, dur
			e.itemLast = l
			return start, dur
		end
	end
	local l = e.itemLast
	if l then return l[1], l[2] end
	return nil, nil
end
-- the + (ShamanPower_Config ReadyIcons.lua): true, or false and the line the box shows in red
function SP.ReadyCustom.Add(t, text)
	local C = SP.ReadyCustom
	if not (SPCompat and SPCompat.FOREVER and C.KINDS[t]) then return false end
	-- (the owner, 12-09) Buff On You by its name, any time; an exact ID as before
	local typed = tostring(text or ""):match("^%s*(.-)%s*$") or ""
	if t == "buff" and typed ~= "" and not typed:match("^%d+$") then return C.AddByName(typed) end
	-- (the owner, 12-09) a spell or an item by its name too: its ID found here, then added by it as below (typed with
	-- a number in it and no name found: the number, as before)
	if typed ~= "" and not typed:match("^%d+$") then
		local found = C.FindByName(t, typed)
		if found then
			text = tostring(found)
		elseif not typed:match("%d") then
			return false, (t == "item") and "There's no item by that name in your bags or on you."
				or "There's no spell you know by that name."
		end
	end
	local id = tonumber(tostring(text or ""):match("%d+") or "")
	local name
	if t == "item" then
		if not (id and C.ItemExists(id)) then return false, "There's no item with that ID." end
		name = C.ItemName(id)
	else
		if not (id and C.SpellExists(id)) then return false, "There's no " .. t .. " with that ID." end
		name = SPCompat.SpellName(id)
	end
	local builtin = C.BuiltIn(t, id, name)
	if builtin then return false, builtin.name .. " is already a reminder above: click it to show it." end
	local key = C.KeyOf(t, id)
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if e.custom == t and (e.key == key or (t == "spell" and name and SPCompat.SpellName(e.ids[1]) == name)) then
			return false, "You already have a reminder for " .. e.name .. "."
		end
	end
	local sv = SV()
	if type(sv.custom) ~= "table" then sv.custom = {} end
	sv.custom[#sv.custom + 1] = { t = t, id = id, name = name }
	sv.spells[key] = true
	C.gen = C.gen + 1
	C.Sync()
	R.rowOnTurnOn(key)   -- (Rows: on the last row, so it shows)
	SP:ReadyOrderMove(key, nil)   -- the end of the page's order (the icons and the page drawn again)
	return true
end
-- (the owner, 12-09) a Spell Cooldown or an Item Cooldown typed by its name: the ID it's added by (nil: none found).
-- A spell: the game's answer for a name in your spellbook (the highest rank you know; this client hides a few spells'
-- names, so those still need the ID). An item: one in your bags or worn with that name, in any capitals.
function SP.ReadyCustom.FindByName(t, typed)
	local secret = issecretvalue
	local function plain(v) return type(v) == "number" and not (secret and secret(v)) end
	if t == "spell" then
		local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(typed)
		local id = type(info) == "table" and info.spellID or nil
		if plain(id) then return id end
		return nil
	end
	if t ~= "item" then return nil end
	local low = typed:lower()
	local function named(id)
		if not plain(id) then return nil end
		local n = SP.ReadyCustom.ItemName(id)
		if n and n:lower() == low then return id end
		return nil
	end
	local box = C_Container
	local slots = (box and box.GetContainerNumSlots) or rawget(_G, "GetContainerNumSlots")
	local itemAt = (box and box.GetContainerItemID) or rawget(_G, "GetContainerItemID")
	if slots and itemAt then
		for bag = 0, rawget(_G, "NUM_TOTAL_EQUIPPED_BAG_SLOTS") or rawget(_G, "NUM_BAG_SLOTS") or 4 do
			local ok, n = pcall(slots, bag)
			if ok and plain(n) then
				for slot = 1, n do
					local ok2, id = pcall(itemAt, bag, slot)
					local hit = ok2 and named(id)
					if hit then return hit end
				end
			end
		end
	end
	local worn = rawget(_G, "GetInventoryItemID")
	if worn then
		for slot = 1, 19 do
			local ok, id = pcall(worn, "player", slot)
			local hit = ok and named(id)
			if hit then return hit end
		end
	end
	return nil
end
-- the game's spelling of a buff's name: a buff of that name on you now (out of a fight; then its ID and picture
-- too), else a spell you know by it, else as typed
function SP.ReadyCustom.GameSpelling(typed)
	local low, secret = typed:lower(), issecretvalue
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if get and not InCombatLockdown() then
		for i = 1, 255 do
			local ok, a = pcall(get, "player", i, "HELPFUL")
			if not ok or type(a) ~= "table" or (secret and secret(a)) then break end
			local n = a.name
			if type(n) == "string" and not (secret and secret(n)) and n:lower() == low then
				local id, icon = nil, nil
				if type(a.spellId) == "number" and not (secret and secret(a.spellId)) then id = a.spellId end
				if type(a.icon) == "number" and not (secret and secret(a.icon)) then icon = a.icon end
				return n, id, icon
			end
		end
	end
	local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(typed)
	local n = type(info) == "table" and info.name or nil
	if type(n) == "string" and not (secret and secret(n)) and n ~= "" then return n end
	return typed
end
-- Buff On You by name: refused only when a built-in reminder or one of yours is already that buff
function SP.ReadyCustom.AddByName(typed)
	local C = SP.ReadyCustom
	local name, seenID, seenIcon = C.GameSpelling(typed)
	local key, low = C.NameKey(name), name:lower()
	if not key then return false, "There's no buff with that name." end
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if not e.custom and usable(e) and (e.proc or e.stacks) then
			local b = e.proc and e.proc.buff or e.stacks.buff
			local bn = b and SPCompat.SpellName(b)
			if (bn and bn:lower() == low) or (e.name and e.name:lower() == low) then
				return false, e.name .. " is already a reminder above: click it to show it."
			end
		end
	end
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if e.custom == "buff" and (e.key == key or (e.name and e.name:lower() == low)) then
			return false, "You already have a reminder for " .. e.name .. "."
		end
	end
	local sv = SV()
	if type(sv.custom) ~= "table" then sv.custom = {} end
	sv.custom[#sv.custom + 1] = { t = "buff", byName = true, name = name, ids = seenID and { seenID } or nil, icon = seenIcon }
	sv.spells[key] = true
	C.gen = C.gen + 1
	C.Sync()
	R.rowOnTurnOn(key)   -- (Rows: on the last row, so it shows)
	SP:ReadyOrderMove(key, nil)   -- the end of the page's order (the icons and the page drawn again)
	return true
end
-- Buff On You by name, out of a fight (ShamanPower_ReadyProcs.lua asks each pass): is a buff of that name on you?
-- (nil: the game would not say) An ID not seen before is kept, and the game's part that draws it in a fight is made
-- again with it (a fight hides buff names; that part takes IDs). Typed in other capitals than the game's, a look
-- through your buffs (every 2 s at most, until found) puts the game's spelling in its place.
function SP.ReadyCustom.SeenByName(e)
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
	if not get then return nil end
	local secret = issecretvalue
	local ok, a = pcall(get, "player", e.byName, "HELPFUL")
	if not ok or (secret and secret(a)) then return nil end
	if type(a) ~= "table" and not e.spelled then
		local now = GetTime()
		if not e.scanAt or now - e.scanAt >= 2 then
			e.scanAt = now
			local n = SP.ReadyCustom.GameSpelling(e.byName)
			if n ~= e.byName then
				e.byName, e.name, e.spelled = n, n, true
				local list = ShamanPower_ReadyReminders and ShamanPower_ReadyReminders.custom
				if type(list) == "table" then
					for _, r in ipairs(list) do if SP.ReadyCustom.RecKey(r) == e.key then r.name = n end end
				end
				ok, a = pcall(get, "player", n, "HELPFUL")
				if not ok or (secret and secret(a)) then return nil end
			end
		end
	end
	if type(a) ~= "table" then return false end
	e.spelled = true
	local id = a.spellId
	if type(id) ~= "number" or (secret and secret(id)) or e.proc.map[id] then return true end
	e.proc.map[id] = true
	if not e.proc.buff then
		e.proc.buff = id
		e.proc.icon = GetSpellTextureC(id) or e.proc.icon
	end
	local list = ShamanPower_ReadyReminders and ShamanPower_ReadyReminders.custom
	if type(list) == "table" then
		for _, r in ipairs(list) do
			if SP.ReadyCustom.RecKey(r) == e.key then
				if type(r.ids) ~= "table" then r.ids = {} end
				r.ids[#r.ids + 1] = id
				r.icon = e.proc.icon
			end
		end
	end
	local f = frames[e.key]
	if f and f.procSt then f.procSt.engineSig = nil end   -- (made again with the new ID: ShamanPower_ReadyProcs.lua)
	settingsChanged()
	return true
end
-- the built-in reminder that already is this spell (any rank of it) or buff, if one is
function SP.ReadyCustom.BuiltIn(t, id, name)
	if t == "item" then return nil end
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if not e.custom and usable(e) then
			if t == "buff" then
				if (e.proc and e.proc.buff == id) or (e.stacks and (e.stacks.buff == id or e.stacks.ready == id)) then return e end
			elseif not (e.proc or e.stacks or e.combo or e.imbue or e.shield or e.weaponSet or e.totem) then   -- (3.0.9.26: a totem's reminder is its time left, not its spell's cooldown)
				for _, sid in ipairs(e.ids) do
					if sid == id or (name and SPCompat.SpellName(sid) == name) then return e end
				end
			end
		end
	end
	return nil
end
-- Remove Custom Reminder (its menu, after it asks): gone from the page and the screen, its settings with it
function SP.ReadyCustom.Remove(key)
	local C = SP.ReadyCustom
	local sv = SV()
	if type(sv.custom) == "table" then
		for i = #sv.custom, 1, -1 do
			local r = sv.custom[i]
			if C.RecKey(r) == key then table.remove(sv.custom, i) end
		end
	end
	if rowOf(key) then SP:ReadyRowRemove(key) end
	sv.spells[key] = nil
	sv.icons[key] = nil
	if type(sv.positions) == "table" then sv.positions[key] = nil end
	if type(sv.flashPositions) == "table" then sv.flashPositions[key] = nil end
	if type(sv.ownOff) == "table" then sv.ownOff[key] = nil end
	if type(sv.order) == "table" then
		for i = #sv.order, 1, -1 do if sv.order[i] == key then table.remove(sv.order, i) end end
		R.orderGen = R.orderGen + 1
	end
	C.gen = C.gen + 1
	C.Sync()
	SP:UpdateReadyReminders()
end
-- the saved list once it's loaded; then an item in your bags or its cooldown wakes the pass, and its name, once the
-- game sends it, is kept
SP.ReadyCustom.ev = CreateFrame("Frame")
SP.ReadyCustom.ev:RegisterEvent("ADDON_LOADED")
SP.ReadyCustom.ev:SetScript("OnEvent", function(self, event, arg1)
	local C = SP.ReadyCustom
	if event == "ADDON_LOADED" then
		if arg1 ~= "ShamanPower_ReadyReminders" then return end
		self:UnregisterEvent("ADDON_LOADED")
		if not (SPCompat and SPCompat.FOREVER) then return end
		C.Sync()
		for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED" }) do pcall(self.RegisterEvent, self, ev) end
		return
	end
	local anyItem = false
	for _, e in ipairs(SP.ReadyReminderSpells) do
		if e.item then
			anyItem = true
			if event == "GET_ITEM_INFO_RECEIVED" and e.item.id == arg1 then
				local name = C.ItemName(arg1)
				if name and name ~= e.name then
					e.name = name
					local list = ShamanPower_ReadyReminders and ShamanPower_ReadyReminders.custom
					if type(list) == "table" then
						for _, r in ipairs(list) do if type(r) == "table" and r.t == "item" and tonumber(r.id) == arg1 then r.name = name end end
					end
					settingsChanged()
				end
			end
		end
	end
	if anyItem and event ~= "GET_ITEM_INFO_RECEIVED" then SP:UpdateReadyReminders() end
end)

-- ---------------------------------------------------------------------------
-- Slash + events
-- ---------------------------------------------------------------------------
SLASH_SPREADY1 = "/spready"
SlashCmdList["SPREADY"] = function(msg)
	msg = (msg or ""):trim():lower()
	if msg == "show" or msg == "unlock" then SP:ShowAllReadyReminders()
	elseif msg == "hide" or msg == "lock" then SP:HideAllReadyReminders(); SP:Print("Ready Reminders locked.")
	elseif msg == "reset" then SP:ResetReadyReminderPositions()
	elseif msg == "on" then SV().enabled = true; SP:UpdateReadyReminders()
	elseif msg == "off" then SV().enabled = false; SP:UpdateReadyReminders()
	else
		if ShamanPowerConfig then ShamanPowerConfig:Open({ "fluffy", "readyreminders_section" })
		else SP:Print("/spready unlock | lock | reset | on | off") end
	end
end

-- The "settings moved" notice is for players who had Ready Reminders before 3.0.6: a
-- saved table that loaded empty (or not at all) is a brand-new install.
do
	local nf = CreateFrame("Frame")
	nf:RegisterEvent("ADDON_LOADED")
	nf:SetScript("OnEvent", function(self, _, name)
		if name ~= "ShamanPower_ReadyReminders" then return end
		self:UnregisterEvent("ADDON_LOADED")
		local sv = rawget(_G, "ShamanPower_ReadyReminders")
		if type(sv) ~= "table" then sv = {}; ShamanPower_ReadyReminders = sv end
		if next(sv) == nil then sv.notice306 = true end
	end)
end

local ef = CreateFrame("Frame")
if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(ef, "Ready Reminders") end
ef:RegisterEvent("PLAYER_LOGIN")
ef:RegisterEvent("PLAYER_ENTERING_WORLD")
ef:RegisterEvent("SPELLS_CHANGED")
ef:RegisterEvent("PLAYER_TALENT_UPDATE")
pcall(ef.RegisterEvent, ef, "CHARACTER_POINTS_CHANGED")   -- (3.0.9.14, Show For: a talent point spent or a respec)
ef:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		SV()
		InjectOptions()
		if SP.RegisterUpdateSubsystem then
			-- Ten passes a second are only needed while something is counting down. With
			-- every spell ready nothing on screen can change until the client says a
			-- cooldown changed, so the ticker sleeps and these events wake it; one pass a
			-- second runs regardless, as a safety net.
			local idleTicks = 0
			-- Five passes a second while something counts down: the number changes once a second, the
			-- radial sweep animates by itself, and a spell coming ready is noticed within 0.2 s. (Ten a
			-- second was this module's whole in-combat cost, measured with /spperf.)
			SP:RegisterUpdateSubsystem("readyReminders", 0.2, function()
				if SP.readyCooling == false and not SP.readyWake then
					idleTicks = idleTicks + 1
					if idleTicks < 5 then return end
				end
				idleTicks = 0
				SP.readyWake = nil
				SP:UpdateReadyReminders(true)
			end)
			local wake = CreateFrame("Frame")   -- its events follow the setting (setTicking)
			if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(wake, "Ready Reminders (wake)") end
			wake:SetScript("OnEvent", function(_, event, _, _, spellID)
				if event == "UNIT_SPELLCAST_SUCCEEDED" then noteShockCast(spellID); Reset.noteCast(spellID); SP.ReadyShield.cast(spellID); R.Gcd.cast(spellID) return end
				if event == "UNIT_SPELLCAST_START" then R.Gcd.start(spellID) return end   -- (3.0.9.26, Show the Global Cooldown)
				if event == "GET_ITEM_INFO_RECEIVED" then if R.WeaponSet.pending then R.WeaponSet.changed() end return end   -- (A28: an item answered late)
				if event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_INVENTORY_CHANGED" then R.WeaponSet.changed() end   -- (A28)
				SP.readyWake = true
				-- a cooldown can change without its start time changing (reset, haste,
				-- a secret start): fetch the duration object again on the next pass,
				-- in both modes
				if event == "SPELL_UPDATE_COOLDOWN" then
					for _, f in pairs(frames) do f.cdChanged = true end
				end
				-- WoW: Forever: the cooldowns' own flags, read while the event is handled
				if event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_CHARGES" then
					flagsAtEvent(event == "SPELL_UPDATE_COOLDOWN")
				elseif event == "PLAYER_ENTERING_WORLD" then
					primeFlags()   -- after a loading screen: first sight again, no sound for it
				end
			end)
			wakeFrame = wake
			setTicking(SV().enabled and not SP:IsOff() and true or false)
		else
			C_Timer.NewTicker(0.1, function() SP:UpdateReadyReminders() end)
		end
	else
		knownCache = {}
		SP.ReadySpec.cur = false   -- (3.0.9.14) Show For: a respec, a talent point
		wipe(rangeIDs)   -- the spells known (and so which one a range is checked with) may have changed
		for _, entry in ipairs(SP.ReadyReminderSpells) do entry.clientID = nil end
		wipe(R.Gcd.off)   -- (3.0.9.26) which spells wait on the global cooldown: asked again
		SP:UpdateAllReadyReminderAppearance()
	end
end)

-- Enable ShamanPower switched: the same pass a settings change runs (off hides
-- every icon and stops the ticker; on shows what the settings say)
SP:OnOnOff(function() SP:UpdateReadyReminders() end)

-- Theme (Appearance > Themes, spot mod.readyreminders): the existing Border Color
-- setting is the theme's Border swatch. A theme writes it exactly as the Border
-- Color option does (this module's page still shows and changes it); Standard
-- puts the player's own colour back.
if SP.ThemeSpotSettings then
	local entries = {
		{ role = "border", label = "Border",
		  get = function()
			local r, g, b = color(SV().borderColor, 0.2, 0.7, 1.0)
			return { r = r, g = g, b = b }
		  end,
		  set = function(v)
			if type(v) ~= "table" then return end
			SV().borderColor = { r = v.r or v[1], g = v.g or v[2], b = v.b or v[3] }
			SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders()
		  end,
		  -- ShamanPower and ShamanPower Minimal: logo blue #3FA9F5
		  shamanpower = { r = 63 / 255, g = 169 / 255, b = 245 / 255 },
		},
		{ key = "sweepDirection", label = "Sweep Direction",
		  get = function() return SV().sweepDirection end,
		  set = function(v)
			if v ~= "top" and v ~= "bottom" then return end
			SV().sweepDirection = v
			SP:UpdateAllReadyReminderAppearance(); SP:UpdateReadyReminders()
		  end,
		},
	}
	for _, entry in ipairs(SP.ReadyReminderSpells) do
		local key = entry.key
		entries[#entries + 1] = { key = "sweepDirection." .. key, label = entry.name .. " Sweep Direction",
			-- Keep inheritance: restoring a theme must not turn the shared default into an override.
			get = function() return SP:ReadyReminderOwnOpt(key, "sweepDirection") or "default" end,
			set = function(v)
				if v == "default" then SP:ReadyReminderSetIconOpt(key, "sweepDirection", nil)
				elseif v == "top" or v == "bottom" then SP:ReadyReminderSetIconOpt(key, "sweepDirection", v) end
			end }
		-- (A25) the reset burst's color, the same way ("default" = the shared one, WoW's gold)
		if entry.reset then
			entries[#entries + 1] = { key = "resetColor." .. key, label = entry.name .. " Reset Burst Color",
				mayBeColor = true,
				get = function()
					local c = SP:ReadyReminderOwnOpt(key, "resetColor")
					if type(c) ~= "table" then return "default" end
					local r, g, b = color(c, 1, 0.82, 0)
					return { r = r, g = g, b = b }
				end,
				set = function(v)
					if v == "default" then SP:ReadyReminderSetIconOpt(key, "resetColor", nil)
					elseif type(v) == "table" then
						SP:ReadyReminderSetIconOpt(key, "resetColor", { r = v.r or v[1], g = v.g or v[2], b = v.b or v[3] })
					end
				end }
		end
		-- (3.0.9.2) Maelstrom Weapon's Stack Color and Color At 5 Stacks: the same way ("default" =
		-- the shared ones, the stack blue and WoW's gold)
		if entry.stacks then
			entries[#entries + 1] = R.themeColor(key, "stackColor", entry.name .. " Stack Color")
			entries[#entries + 1] = R.themeColor(key, "stackColor5", entry.name .. " Color At 5 Stacks")
		end
		-- (3.0.9.2) When Out of Mana's two colors, the same way ("default" = the shared out-of-mana blue)
		if not (entry.weaponSet or entry.stacks or entry.proc or entry.shield) then
			entries[#entries + 1] = R.themeColor(key, "oomColor", entry.name .. " Out of Mana Color")
			entries[#entries + 1] = R.themeColor(key, "oomGlowColor", entry.name .. " Out of Mana Glow Color")
		end
		-- (D52) the buff's Edge Color, picked in the icon's menu: the same way ("default" = the
		-- shared one, WoW's mana-bar blue; a color = this icon's own). Only a spell with a buff here.
		if entry.buff then
			entries[#entries + 1] = { key = "buffEdgeColor." .. key, label = entry.buff.label .. " Buff Edge Color",
				mayBeColor = true,   -- (a theme may hold a color here while the icon has none: ShamanPowerTheme Cards.FitsEntry)
				get = function()
					local c = SP:ReadyReminderOwnOpt(key, "buffEdgeColor")
					if type(c) ~= "table" then return "default" end
					local r, g, b = color(c, 0, 0, 1)
					return { r = r, g = g, b = b }
				end,
				set = function(v)
					if v == "default" then SP:ReadyReminderSetIconOpt(key, "buffEdgeColor", nil)
					elseif type(v) == "table" then
						SP:ReadyReminderSetIconOpt(key, "buffEdgeColor", { r = v.r or v[1], g = v.g or v[2], b = v.b or v[3] })
					end
				end }
		end
	end
	SP:ThemeSpotSettings("mod.readyreminders", entries)
end

-- The Out of Range color is a theme color too (ShamanPowerTheme.lua Cards.RR): Reset
-- All Colors (and Reset Everything, which runs it) clears it with the module's
-- other colors, back to the game's red on the next read. So is each icon's buff Edge
-- Color (D52): back to the shared one, WoW's mana-bar blue.
if SP.ResetAllColorsToDefault and hooksecurefunc then
	hooksecurefunc(SP, "ResetAllColorsToDefault", function()
		local sv = rawget(_G, "ShamanPower_ReadyReminders")
		if type(sv) == "table" then
			sv.rangeColor = nil
			sv.stackColor, sv.stackColor5 = nil, nil   -- (3.0.9.2) back to the stack blue and WoW's gold on the next read
			sv.oomColor, sv.oomGlowColor = nil, nil     -- (3.0.9.2) back to the out-of-mana blue
			if type(sv.icons) == "table" then
				for k, own in pairs(sv.icons) do
					if type(own) == "table" and (own.buffEdgeColor ~= nil or own.resetColor ~= nil or own.stackColor ~= nil or own.stackColor5 ~= nil
						or own.oomColor ~= nil or own.oomGlowColor ~= nil) then
						own.buffEdgeColor, own.resetColor = nil, nil   -- (A25: the burst back to the shared gold too)
						own.stackColor, own.stackColor5 = nil, nil     -- (3.0.9.2: Maelstrom Weapon's two colors)
						own.oomColor, own.oomGlowColor = nil, nil      -- (3.0.9.2: When Out of Mana's)
						if next(own) == nil then sv.icons[k] = nil end
					end
				end
			end
		end
		settingsChanged()
	end)
end

-- (A27) Hide In Town changed: a pass now, so the icons hide, fade or come back at once
if SP.OnTownChange then SP:OnTownChange(function() SP.readyWake = true; if SP.UpdateReadyReminders then SP:UpdateReadyReminders(true) end end) end
