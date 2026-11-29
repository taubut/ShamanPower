-- ============================================================================
-- Setup share code: a short, anonymous string listing which ShamanPower features
-- a player uses, for them to paste in the ShamanPower Discord so the developer
-- can see what people actually use. Nothing personal goes in it (no name, realm,
-- guild). Built only when asked (the settings button, /sp share, the tour's
-- Finish page); nothing here runs otherwise.
--
-- Format:  "SPS1:" .. base64url(bytes), no padding (alphabet A-Z a-z 0-9 - _)
--   byte 1   code version            (1)
--   byte 2   client                  0 other, 1 WoW: Forever, 2 TBC Anniversary
--   byte 3   is a shaman             0 / 1
--   byte 4   spec                    0 unknown, 1 Restoration, 2 Enhancement, 3 Elemental
--   byte 5   level bucket            floor(level / 10)  (0..6)
--   byte 6   setup path              see SETUP_PATHS (index, 0 = unknown)
--   byte 7   totem bar style         see STYLES (index, 0 = unknown)
--   byte 8   feature count N         (how many bits follow; old codes decode with
--                                     the first N entries of SP.SHARE_FEATURES)
--   byte 9+  feature bits            feature i is bit ((i-1) % 8) of byte
--                                     9 + floor((i-1) / 8), least significant first
-- SP.SHARE_FEATURES is APPEND-ONLY: never reorder or remove an entry, or old
-- codes decode wrong. tools/share-code-features.json mirrors it for the decoder.
-- ============================================================================

local SP = ShamanPower
if not SP then return end

local CODE_VERSION = 1

SP.SHARE_CLIENTS = { "WoW: Forever", "TBC Anniversary" }                               -- 1, 2
SP.SHARE_SPECS = { "Restoration", "Enhancement", "Elemental" }                          -- 1..3
SP.SHARE_SETUP_PATHS = { "tour", "quick", "skipped", "declined", "windfury" }           -- 1..5
SP.SHARE_STYLES = { "normal", "totemtimers", "dynamic", "compact", "grid", "blizzard", "single", "dropped" }  -- 1..8 (append only)

-- ---------------------------------------------------------------------------
-- Safe readers: a missing table or module is simply "off".
-- ---------------------------------------------------------------------------
local function O() return SP.opt or {} end
local function sub(t, k) return type(t) == "table" and t[k] or nil end
local function G(name) return rawget(_G, name) end
local function on(v) return v == true end
-- Shield Charges (3.0.8): on for any shield (each shield owns its settings)
local function anyShield(...)
	local s = O().shieldChargeDisplay
	for i = 1, select("#", ...) do if on(sub(s, (select(i, ...)))) then return true end end
	return false
end
-- the Cooldown Bar's per-item settings (ShamanPowerCdItems.lua): one item's value, or on for any item
local function item(t, name) return SP.CdItemOpt and SP.opt and SP:CdItemOpt(t, name) end
local function anyItem(name) return SP.CdItemAny and SP.opt and SP:CdItemAny(name) or false end
local function notOff(v) return v ~= nil and v ~= false end   -- "on unless switched off", set tables only
local function changed(v) return v ~= nil and v ~= "default" end   -- a look picked away from its default
local function anyTrue(t)
	if type(t) ~= "table" then return false end
	for _, v in pairs(t) do if v then return true end end
	return false
end
-- Expiring Alerts' totem settings (3.0.8: each element has its own value, else the shared one): on
-- for any element. shared(totems): today's read of the shared key, when the module's per-alert
-- reader is not there
local EA_ELEMENTS = { "earth", "fire", "water", "air" }
local function anyTotemAlert(name, shared)
	local sv = G("ShamanPowerExpiringAlertsDB")
	if type(sv) ~= "table" then return false end
	if not SP.ExpiringAlertOpt then return shared(sub(sv, "totems")) end
	for _, k in ipairs(EA_ELEMENTS) do
		if SP:ExpiringAlertOpt(k, name) == true then return true end
	end
	return false
end

-- APPEND-ONLY. { key, label, get }
SP.SHARE_FEATURES = {
	-- Bars
	{ key = "cooldownBar",        label = "Cooldown bar shown",                 get = function() return on(O().showCooldownBar) end },
	{ key = "loadoutBar",         label = "Loadout bar shown",                  get = function() return on(O().showLoadoutBar) end },
	{ key = "flyouts",            label = "Totem flyouts on",                   get = function() return on(O().showTotemFlyouts) end },
	{ key = "twisting",           label = "Totem twisting on",                  get = function() return on(O().enableTotemTwisting) end },
	{ key = "hideOutOfCombat",    label = "Hide totem bar out of combat",       get = function() return on(O().hideOutOfCombat) end },
	{ key = "hideWhenNoTotems",   label = "Hide totem bar with no totems down", get = function() return on(O().hideWhenNoTotems) end },
	{ key = "fadeInsteadOfHide",  label = "Fade instead of hide",               get = function() return on(O().fadeInsteadOfHide) end },
	{ key = "showWithTarget",     label = "Show bar when targeting",            get = function() return on(O().showWithTarget) end },
	{ key = "hideTotemBarFrame",  label = "Totem bar frame hidden",             get = function() return on(O().hideTotemBarFrame) end },
	{ key = "fullOpacityPlaced",  label = "Full opacity when totem placed",     get = function() return on(O().totemBarFullOpacityWhenActive) end },
	{ key = "keybindsShown",      label = "Keybinds shown on buttons",          get = function() return on(O().showButtonKeybinds) end },
	{ key = "rightClickDestroy",  label = "Right-click destroys a totem",       get = function() return on(O().rightClickDestroysTotem) end },
	{ key = "hideBlizzardBar",    label = "Hide Blizzard's totem bar",          get = function() return O().hideBlizzardTotemBar ~= false end },
	{ key = "gridSplit",          label = "Grid split by element",              get = function() return on(O().gridSplit) end },
	{ key = "gridDropAssigns",    label = "Grid left-click also assigns",       get = function() return O().gridDropAssigns ~= false end },
	{ key = "manaTint",           label = "Mana tint",                          get = function() return on(O().manaTint) end },
	{ key = "customFont",         label = "Custom font chosen",                 get = function() return O().fontName ~= nil or anyTrue(O().fontAreas) end },
	{ key = "customOutline",      label = "Custom outline chosen",              get = function() return O().fontOutline ~= nil end },
	{ key = "customTexture",      label = "Custom bar texture chosen",          get = function() return O().barTexture ~= nil or anyTrue(O().barTextureAreas) end },
	{ key = "compactTexture",     label = "Compact line texture set",           get = function() return O().compactLineTexture ~= nil end },
	{ key = "popOuts",            label = "Pop-out trackers in use",            get = function() return anyTrue(O().poppedOut) end },
	{ key = "totemicCallOnBar",   label = "Totemic Call on the totem bar",      get = function() return on(item(2, "onTotemBar")) end },
	{ key = "twistSound",         label = "Twist sound",                        get = function() return on(O().twistSoundEnabled) end },
	{ key = "keybindsFlyoutKeys", label = "Flyouts open from bar keys",         get = function() return on(O().flyoutRouteBarKeys) end },
	-- Modules
	{ key = "esTracker",          label = "Earth Shield tracker",               get = function() return on(sub(O().esTracker, "enabled")) end },
	{ key = "shieldChargesSelf",  label = "Shield charges (own shield)",        get = function() return anyShield("showLS", "showWS") end },   -- (3.0.8: one switch per shield)
	{ key = "shieldChargesES",    label = "Shield charges (Earth Shield)",      get = function() return on(sub(O().shieldChargeDisplay, "showEarthShield")) end },
	{ key = "reactive",           label = "Reactive totems",                    get = function() return on(sub(G("ShamanPower_ReactiveTotems"), "enabled")) end },
	{ key = "readyReminders",     label = "Ready reminders",                    get = function() return on(sub(G("ShamanPower_ReadyReminders"), "enabled")) end },
	{ key = "expiring",           label = "Expiring alerts",                    get = function() return on(sub(G("ShamanPowerExpiringAlertsDB"), "enabled")) end },
	{ key = "expiringShields",    label = "Expiring alerts: shields",           get = function() return on(sub(sub(G("ShamanPowerExpiringAlertsDB"), "shields"), "enabled")) end },
	{ key = "expiringTotems",     label = "Expiring alerts: totems",            get = function() return on(sub(sub(G("ShamanPowerExpiringAlertsDB"), "totems"), "enabled")) end },
	{ key = "expiringImbues",     label = "Expiring alerts: weapon imbues",     get = function() return on(sub(sub(G("ShamanPowerExpiringAlertsDB"), "weaponImbues"), "enabled")) end },
	-- (3.0.8: each element's own value, else the shared one: on for any element)
	{ key = "totemDestroyed",     label = "Totem destroyed alert",              get = function() return anyTotemAlert("destroyed", function(t) return notOff(sub(t, "destroyed")) end) end },
	{ key = "destroyedChat",      label = "Destroyed: chat line",               get = function() return anyTotemAlert("destroyedChat", function(t) return notOff(sub(t, "destroyedChat")) end) end },
	{ key = "destroyedCenter",    label = "Destroyed: big text",                get = function() return anyTotemAlert("destroyedCenter", function(t) return on(sub(t, "destroyedCenter")) end) end },
	{ key = "destroyedParty",     label = "Destroyed: group chat",              get = function() return anyTotemAlert("destroyedParty", function(t) return on(sub(t, "destroyedParty")) end) end },
	{ key = "totemExpired",       label = "Totem expired alert",                get = function() return anyTotemAlert("expired", function(t) return on(sub(t, "expired")) end) end },
	{ key = "tremor",             label = "Tremor reminder",                    get = function() return on(sub(G("ShamanPowerTremorReminderDB"), "enabled")) end },
	{ key = "partyDots",          label = "Party buff dots",                    get = function() return on(O().showPartyRangeDots) end },
	{ key = "rangeCounters",      label = "Party range counters",               get = function() return on(sub(O().rangeCounter, "enabled")) end },
	{ key = "coverage",           label = "Totem coverage",                     get = function() return on(sub(O().coverage, "enabled")) end },
	{ key = "totemPlates",        label = "Totem plates",                       get = function() return on(sub(O().totemPlates, "enabled")) end },
	{ key = "rangeOverlay",       label = "Totem range overlay shown",          get = function() return on(sub(G("ShamanPower_RangeTracker"), "shown")) end },
	{ key = "minimapMarkers",     label = "Minimap totem markers",              get = function() return SP.MinimapTotemsAvailable == true and O().minimapTotemMarkers ~= false end },
	{ key = "raidCDSound",        label = "Raid cooldown call sound",           get = function() return O().raidCDPlaySound ~= false end },
	{ key = "raidCDFrame",        label = "Raid cooldown caller frame shown",   get = function() return not on(O().raidCDButtonHideFrame) end },
	{ key = "readyCheck",         label = "Ready check sweep",                  get = function()
		local c = O().readyCheck
		if type(c) == "table" and c.enabled ~= nil then return c.enabled == true end
		return SPCompat.FOREVER    -- its default: on for Forever, off elsewhere
	end },
	{ key = "announceUse",        label = "Announce: cooldown used",            get = function() return on(sub(O().announce, "announceUse")) end },
	{ key = "announceSoon",       label = "Announce: ready soon",               get = function() return on(sub(O().announce, "announceSoon")) end },
	{ key = "announceReply",      label = "Announce: tide auto-reply",          get = function() return on(sub(O().announce, "reply")) end },
	{ key = "announceLocalCall",  label = "Announce: local Mana Tide call",     get = function() return on(sub(O().announce, "localCall")) end },
	{ key = "loadoutAutoSwitch",  label = "Auto loadout groups",                get = function() local g = G("ShamanPower_LoadoutGroups"); return type(g) == "table" and #g > 0 end },
	{ key = "trainerReminder",    label = "Trainer reminder",                   get = function()
		if not SPCompat.FOREVER then return false end
		local t = O().trainerReminder
		return not (type(t) == "table" and t.enabled == false)
	end },
	{ key = "windfuryOnly",       label = "Windfury-only mode (non-shaman)",    get = function() return on(O().windfuryOnly) end },
	{ key = "hasLoadouts",        label = "Has saved loadouts",                 get = function() local l = G("ShamanPower_TotemLoadouts"); return type(l) == "table" and #l > 0 end },
	{ key = "enabled",            label = "ShamanPower enabled",                get = function() return O().enabled ~= false end },
	{ key = "minimapIcon",        label = "Minimap icon shown",                 get = function() return sub(O().minimap, "show") ~= false end },
	{ key = "readyCheckList",     label = "Ready check: on-screen list",        get = function() return sub(O().readyCheck, "showPanel") ~= false end },
	{ key = "readyRemindersAlways", label = "Ready reminders: always shown (dim on cooldown)", get = function()
		return sub(G("ShamanPower_ReadyReminders"), "mode") == "always"   -- "cooldown" has its own entry (readyRemindersCooldownOnly)
	end },
	{ key = "coverageFreeCells",  label = "Coverage: one box per totem",        get = function() return on(sub(O().coverage, "freeCells")) end },
	-- 3.0.3: Shield Charges looks, the cooldown bar's shield charge bar, the bar Effects
	{ key = "shieldChargesIcon",  label = "Shield charges: shield icon",        get = function() return anyShield("showIconLS", "showIconWS", "showIconES") end },
	{ key = "shieldChargesBar",   label = "Shield charges: charge bar",         get = function() return anyShield("showChargeBarLS", "showChargeBarWS", "showChargeBarES") end },
	{ key = "shieldChargesCorner", label = "Shield charges: number in the corner", get = function()
		local s = O().shieldChargeDisplay
		for _, sh in ipairs({ "LS", "WS", "ES" }) do   -- (3.0.8: each shield its own)
			if on(sub(s, "showIcon" .. sh)) and sub(s, "numberPosition" .. sh) == "corner" and sub(s, "showNumber" .. sh) ~= false then return true end
		end
		return false
	end },
	{ key = "cdbarShieldBar",     label = "Cooldown bar: shield charge bar",    get = function() return on(item(1, "chargeBar")) end },
	{ key = "cdbarShieldNoCount", label = "Cooldown bar: shield count hidden",  get = function() return item(1, "chargeCount") == false end },
	{ key = "cueTotemDestroyed",  label = "Effect: totem destroyed",            get = function() return on(O().totemCueDestroyed) end },
	{ key = "cueTotemExpired",    label = "Effect: totem expired",              get = function() return on(O().totemCueExpired) end },
	{ key = "cueTotemExpiring",   label = "Effect: totem expiring soon",        get = function() return on(O().totemCueExpiring) end },
	{ key = "cueCooldownReady",   label = "Effect: cooldown ready",             get = function() return on(anyItem("cueReady")) end },
	{ key = "cueImbueGone",       label = "Effect: weapon imbue gone",          get = function() return on(item(7, "cueGone")) end },
	{ key = "cueShieldGone",      label = "Effect: shield gone",                get = function() return on(item(1, "cueGone")) end },
	{ key = "coverageDots",       label = "Coverage: dots instead of names",    get = function() return on(sub(O().coverage, "dots")) end },
	{ key = "partyDotsMissing",   label = "Party dots: only who's missing",     get = function() return on(O().partyDotsMissingOnly) end },
	{ key = "coverageDotsMissing", label = "Coverage dots: only who's missing", get = function() return on(sub(O().coverage, "dotsMissingOnly")) end },
	{ key = "coverageTimer",      label = "Coverage: totem time left",          get = function() return on(sub(O().coverage, "showTimer")) end },
	{ key = "coveragePlainIcon",  label = "Coverage: plain totem icon",         get = function() return on(sub(O().coverage, "plainIcon")) end },
	-- 3.0.5: the 3.0.4 looks (Themes, Shapes & Textures, Class Colors, Shield Charge orbs) and options
	{ key = "themeShamanPower",   label = "Theme: ShamanPower",                 get = function() return SP.ThemeGlobal and SP:ThemeGlobal() == "shamanpower" end },
	{ key = "themeMinimal",       label = "Theme: ShamanPower Minimal",         get = function() return SP.ThemeGlobal and SP:ThemeGlobal() == "minimal" end },
	{ key = "themeCustom",        label = "Theme: Custom look",                 get = function() return SP.ThemeIsCustom and SP:ThemeIsCustom() end },
	{ key = "elementBorders",     label = "Element-colored borders",            get = function()
		local t = O().theme
		return on(sub(t, "borders")) or on(sub(t, "bordersFlyouts")) or on(sub(t, "bordersCooldown")) or on(sub(t, "bordersCooldownFlyouts"))
	end },
	{ key = "shapeTotemBar",      label = "Totem bar icon shape changed",       get = function() return changed(O().iconShape) end },
	{ key = "shapeCircle",        label = "Circle icons on any bar",            get = function()
		local o = O()
		return o.iconShape == "circle" or o.iconShapeCooldown == "circle" or o.iconShapeReady == "circle"
	end },
	{ key = "shapeCooldownBar",   label = "Cooldown bar icon shape changed",    get = function() return changed(SP.IconShapeOf and SP:IconShapeOf("cooldown")) end },
	{ key = "shapeReady",         label = "Ready Reminders icon shape changed", get = function() return changed(O().iconShapeReady) end },
	{ key = "barGradient",        label = "Bar gradient on",                    get = function() return changed(O().barGradient) end },
	{ key = "outlineGradient",    label = "Outline gradient on",                get = function() return changed(O().outlineGradient) end },
	{ key = "roundGlows",         label = "Round glows",                        get = function() return O().glowShape == "round" end },
	{ key = "dotShape",           label = "Party dot shape changed",            get = function() return changed(O().dotShape) end },
	{ key = "frameEdge",          label = "Frame edge changed",                 get = function() return changed(O().frameEdge) end },
	{ key = "classColorSet",      label = "Class colors set picked",            get = function() return sub(O().theme, "classColors") ~= nil end },
	{ key = "gemDots",            label = "Gem dot finish",                     get = function() return on(O().dotGem) end },
	{ key = "noDurationBarBg",    label = "Duration bar background off",        get = function() return O().durationBarBackground == false end },
	{ key = "shieldOrbs",         label = "Shield charges: orbs on any shield", get = function()
		if not SP.GetShieldLook then return false end
		for which = 1, 3 do if SP:GetShieldLook(which) ~= "bar" then return true end end
		return false
	end },
	{ key = "shieldOrbsAnimated", label = "Shield charges: animated orbs",      get = function()
		local s = O().shieldChargeDisplay
		return on(sub(s, "orbAnim")) or on(sub(s, "orbAnimWS")) or on(sub(s, "orbAnimES"))
	end },
	{ key = "shieldChargeColors", label = "Shield charges: own charge colors",  get = function()
		local s = O().shieldChargeDisplay
		return sub(s, "chargeColorLS") ~= nil or sub(s, "chargeColorWS") ~= nil or sub(s, "chargeColorES") ~= nil
	end },
	{ key = "combinedShocks",     label = "Ready reminders: Combined Shocks",   get = function() return on(sub(sub(G("ShamanPower_ReadyReminders"), "spells"), "shocks")) end },
	{ key = "flyoutRightClick",   label = "Flyout requires right-click",        get = function() return SP.FlyoutOpensOnRightClick and SP:FlyoutOpensOnRightClick() end },
	{ key = "shiftPullsTotem",    label = "Shift+right-click pulls the totem back", get = function() return on(O().shiftRightClickPullsTotem) end },
	{ key = "hidePlayerTotems",   label = "Hide Blizzard's totem timers",       get = function() return on(O().hidePlayerTotems) end },
	-- 3.0.5: Ready Reminders "only while on cooldown" and Grid placement
	{ key = "readyRemindersCooldownOnly", label = "Ready reminders: only while on cooldown", get = function() return sub(G("ShamanPower_ReadyReminders"), "mode") == "cooldown" end },
	{ key = "readyRemindersGrid", label = "Ready reminders: grid placement",    get = function() return sub(G("ShamanPower_ReadyReminders"), "arrange") == "grid" end },
	-- 3.0.6: Target Tracker (any spell's Missing Warning / Every Nameplate: each spell's own saved setting)
	{ key = "targetTracker",      label = "Target Tracker",                     get = function() return on(sub(G("ShamanPower_TargetTracker"), "enabled")) end },
	{ key = "ttMissingWarning",   label = "Target Tracker: Missing Warning",    get = function()
		local spells = sub(G("ShamanPower_TargetTracker"), "spells")
		for _, k in ipairs({ "fs", "frs", "ss" }) do if on(sub(sub(spells, k), "missing")) then return true end end
		return false
	end },
	{ key = "ttEveryNameplate",   label = "Target Tracker: Every Nameplate",    get = function()
		local spells = sub(G("ShamanPower_TargetTracker"), "spells")
		for _, k in ipairs({ "fs", "frs", "ss", "purge" }) do if on(sub(sub(spells, k), "everyPlate")) then return true end end
		return false
	end },
	-- 3.0.7
	{ key = "dropAllIcon",        label = "Drop All: a picked icon",             get = function() return O().dropAllIcon ~= nil end },
	{ key = "totemRows",          label = "Totem Rows on",                       get = function() return on(O().totemRows) end },
	{ key = "totemRowsBarHidden", label = "Totem Rows: bar hidden",              get = function() return O().rowsShowBar == false and on(O().totemRows) end },
	{ key = "nextShock",          label = "Target Tracker: Next Shock",          get = function()
		return on(sub(G("ShamanPower_TargetTracker"), "enabled")) and on(sub(sub(sub(G("ShamanPower_TargetTracker"), "spells"), "ns"), "on"))
	end },
	-- (Keep Flyouts on Main Totem Bar: only while the main bar shows)
	{ key = "totemRowsKeepFlyouts", label = "Totem Rows: flyouts kept on the bar", get = function()
		return on(O().totemRows) and on(O().rowsKeepFlyouts) and O().rowsShowBar ~= false
	end },
	-- 3.0.8: Ready Reminders Fade Instead of Hide (the page's default, or any icon's own)
	{ key = "readyRemindersFade", label = "Ready reminders: fade instead of hide", get = function()
		local sv = G("ShamanPower_ReadyReminders")
		if on(sub(sv, "fadeInsteadOfHide")) then return true end
		local icons = sub(sv, "icons")
		if type(icons) == "table" then
			for _, own in pairs(icons) do if on(sub(own, "fadeInsteadOfHide")) then return true end end
		end
		return false
	end },
	-- (only while the sweep itself is on: its default is on for Forever, off elsewhere)
	{ key = "readyCheckRez",      label = "Ready check after resurrection",     get = function()
		local c = O().readyCheck
		if type(c) ~= "table" or c.onResurrect ~= true then return false end
		if c.enabled ~= nil then return c.enabled == true end
		return SPCompat.FOREVER
	end },
	-- 3.0.8: Show Spell Keybind (the key under each Reactive Totems alert's totem name)
	{ key = "reactiveKeybinds",   label = "Reactive alerts show keybinds",       get = function()
		local sv = G("ShamanPower_ReactiveTotems")
		if not on(sub(sv, "enabled")) then return false end
		-- (3.0.8: each alert's own value, else the shared one: on for any alert)
		if SP.ReactiveAnyKeybind then return SP:ReactiveAnyKeybind() == true end
		return on(sub(sv, "showSpellKeybind"))
	end },
	-- 3.0.8: Totem Bar > Clicks > Right-Click an Assignment = Clear Assignment
	{ key = "assignRightClickClears", label = "Assignment window: right-click clears", get = function() return O().assignRightClick == "clear" end },
	-- 3.0.8: the Party Strip (Party Buff Tracker > Party Strip: one buff, one marker per party member)
	{ key = "partyStrip",         label = "Party buff strip",                    get = function() return on(sub(O().partyStrip, "enabled")) end },
	-- 3.0.8: Ready Reminders, your buff on its icon (D52: the page's default, or any icon's own look)
	{ key = "readyRemindersBuff", label = "Ready reminders: your buff on its icon", get = function()
		local sv = G("ShamanPower_ReadyReminders")
		local function shown(v) return type(v) == "string" and v ~= "off" end
		if shown(sub(sv, "buffLook")) then return true end
		local icons = sub(sv, "icons")
		if type(icons) == "table" then
			for _, own in pairs(icons) do if shown(sub(own, "buffLook")) then return true end end
		end
		return false
	end },
	-- 3.0.8: the cooldown bar's shield button, Right-Click Casts Your Other Shield
	{ key = "shieldRightClickOther", label = "Cooldown bar: right-click casts the other shield", get = function()
		return on(item(1, "rightClickOther")) and O().showCooldownBar == true and O().cdbarShowShields ~= false
	end },
	-- 3.0.8 (alpha): Totem Bar > Effects > Put Your Usual Totem Back
	{ key = "usualTotemReminder", label = "Return to usual totem reminder",   get = function() return on(O().usualTotemReminder) end },
	-- 3.0.8: the cooldown bar's running-out moment
	{ key = "cdbarRunOutOnly",    label = "Cooldown bar: only items running out", get = function() return on(anyItem("runOutOnly")) end },
	{ key = "cueRunningOut",      label = "Effect: running out",                get = function() return on(anyItem("cueRunning")) end },
	{ key = "cueTimeRed",         label = "Effect: time turns red",             get = function() return on(anyItem("cueTimeColor")) end },
	{ key = "cueAlmostReady",     label = "Effect: cooldown almost ready",      get = function() return on(anyItem("cueAlmost")) end },
	{ key = "cueRedXCooldownBar", label = "Effect: red X on imbue / shield",    get = function()
		return (on(item(7, "cueGone")) and on(item(7, "cueMark"))) or (on(item(1, "cueGone")) and on(item(1, "cueMark")))
	end },
	{ key = "cueMissingRed",      label = "Effect: red while shield / imbue missing", get = function() return on(anyItem("cueMissing")) end },
	-- 3.0.8: the Party Strip broken up (Break Up Totem List: each picked totem a strip of its own)
	{ key = "partyStripBreakUp",  label = "Party strip: broken up per totem",    get = function()
		local ps = O().partyStrip
		if not (on(sub(ps, "enabled")) and on(sub(ps, "breakUp"))) then return false end
		local picked, n = sub(ps, "totems"), 0
		if type(picked) ~= "table" then return false end   -- (still the one old Buff to Watch)
		for _, v in pairs(picked) do if v == true then n = n + 1 end end
		return n > 1
	end },
	{ key = "cdbarHideOutOfCombat", label = "Hide cooldown bar out of combat",    get = function() return on(O().cdbarHideOutOfCombat) end },
	-- 3.0.9: Click an Icon Opens Its Screen (General > Main)
	{ key = "iconScreens",        label = "Icon screens",                       get = function() return on(O().iconScreens) end },
	-- 3.0.9: Totems In The Flyouts, your own order (any element)
	{ key = "flyoutOrder",        label = "Totem flyouts: own order",           get = function() return type(O().flyoutOrder) == "table" and next(O().flyoutOrder) ~= nil end },
	{ key = "partyStripOnlyDown", label = "Party strip: only while the totem is down", get = function()
		local ps = O().partyStrip
		return on(sub(ps, "enabled")) and on(sub(ps, "onlyDown"))
	end },
	{ key = "alertsGrowUp",       label = "Expiring alerts grow upward",        get = function() return on(sub(G("ShamanPowerExpiringAlertsDB"), "growUp")) end },
	{ key = "totemBarClickThrough", label = "Totem bar: click through",         get = function() local v = O().totemBarClickThrough; return v ~= nil and v ~= "off" end },
	{ key = "cdbarClickThrough",  label = "Cooldown bar: click through",        get = function() local v = O().cdbarClickThrough; return v ~= nil and v ~= "off" end },
	-- 3.0.9.1
	{ key = "loadoutsRememberOrder", label = "Loadouts remember the totem bar and drop order", get = function() return on(O().loadoutsRememberOrder) end },
	{ key = "raidCoverage",       label = "Raid coverage",                      get = function() return on(sub(O().raidCoverage, "enabled")) end },
	-- Cooldown Numbers / Buff Timers (Appearance > Colors & Borders): on for any bar
	{ key = "countdownColors",    label = "Cooldown numbers colored",           get = function()
		for _, k in pairs(SP.COUNTDOWN_SWITCHES or {}) do if on(O()[k]) then return true end end
		return false
	end },
	{ key = "buffTimerColors",    label = "Buff timers colored",                get = function()
		for _, k in pairs(SP.BUFF_TIMER_SWITCHES or {}) do if on(O()[k]) then return true end end
		return false
	end },
	{ key = "keysWhenOff",        label = "Keybinds work with the icon off",    get = function() return on(O().keybindsWorkWhenOff) end },
	{ key = "totemBarFadeNoTotem", label = "Totem bar: fade elements with no totem down", get = function() return on(O().totemBarFadeNoTotem) end },
	{ key = "redXUntilRecast",    label = "Effect: red X kept until recast",    get = function()
		if on(O().totemCueDestroyedMark) and on(O().totemCueDestroyedMarkStays) then return true end
		return (on(item(1, "cueMark")) and on(item(1, "cueMarkStays"))) or (on(item(7, "cueMark")) and on(item(7, "cueMarkStays")))
	end },
	{ key = "dropAllStartOver",   label = "Drop All: start over time changed",  get = function() local v = O().dropAllResetSeconds; return v ~= nil and v ~= 15 end },
	{ key = "readyLightningBolt", label = "Ready reminders: Lightning Bolt",    get = function() return on(sub(sub(G("ShamanPower_ReadyReminders"), "spells"), "lightningbolt")) end },
	{ key = "readyOwnIconShape",  label = "Ready reminders: an icon's own shape", get = function()
		local icons = sub(G("ShamanPower_ReadyReminders"), "icons")
		if type(icons) == "table" then
			for _, own in pairs(icons) do if sub(own, "iconShape") ~= nil then return true end end
		end
		return false
	end },
	{ key = "totemPlatesImportant", label = "Totem plates: important totems",   get = function()
		local t = sub(O().totemPlates, "totems")
		if type(t) == "table" then
			for _, own in pairs(t) do if on(sub(own, "important")) then return true end end
		end
		return false
	end },
	-- 3.0.9.5: Miska's Clock Sweep and time spots (Totem Bar > Duration Bars)
	{ key = "pulseClockSweep",    label = "Pulse bar: On Icon (Clock Sweep)",   get = function() return (O().pulseBarPosition or "on_icon") == "on_icon" and on(O().pulseOnIconSweep) end },
	{ key = "timeLeftIconEdge",   label = "Time left: On Icon (Top or Bottom)", get = function() local v = O().durationTextLocation; return v == "icon_top" or v == "icon_bottom" end },
	{ key = "timeInsideBarCenter", label = "Time text: Inside Bar (Center)",    get = function() return O().durationTextLocation == "inside_center" or O().pulseTimeDisplay == "inside_center" end },
	-- 3.0.9.21: Dropped Totems with Enable a Second Totem Bar
	{ key = "droppedSecondBar",   label = "Dropped Totems: second totem bar",   get = function() return on(O().droppedTotems) and on(O().droppedSecondBar) end },
}

-- ---------------------------------------------------------------------------
local function indexOf(list, value)
	for i, v in ipairs(list) do if v == value then return i end end
	return 0
end

-- talentsOnly (3.0.9.14, Profile by Spec): no guess from the setup's spec when the talents can't tell (at login,
-- before the spell book is in): 0 then
local function specIndex(talentsOnly)
	-- (3.0.9.14) WoW: Forever has no talent-tab points to count: the spell book says it. Rage of the Farseer
	-- = Enhancement, Lightning Mastery = Elemental, Riptide = Restoration (asked in that order)
	if SPCompat and SPCompat.FOREVER and SPCompat.KnowsSpellID then
		local K = SPCompat.KnowsSpellID
		if K(425336) then return 2 end
		if K(16166) then return 3 end
		if K(408521) or K(61295) then return 1 end
	end
	local role = SP.Wizard and SP.Wizard.DetectSpec and SP.Wizard.DetectSpec()
	if not role and select(2, UnitClass("player")) == "SHAMAN" and GetNumTalentTabs and GetTalentTabInfo then
		-- the same talent-tab count the setup's detection uses (Config may not be loaded)
		local tabs, best, bestPts, second = { "elemental", "enhancement", "restoration" }, nil, 0, 0
		for i = 1, math.min(GetNumTalentTabs() or 0, 3) do
			local r = { pcall(GetTalentTabInfo, i) }
			local pts = r[1] and ((type(r[2]) == "number") and r[6] or r[4]) or nil
			if type(pts) == "number" and not (issecretvalue and issecretvalue(pts)) then
				if pts > bestPts then second = bestPts; best, bestPts = tabs[i], pts elseif pts > second then second = pts end
			end
		end
		if best and bestPts > second then role = best end
	end
	-- the talents cannot tell (below level 10, a tie, no readable points): the spec picked in the setup
	if not role and not talentsOnly then role = sub(sub(SP.db, "char"), "setupRole") end
	if role == "restoration" then return 1 elseif role == "enhancement" then return 2 elseif role == "elemental" then return 3 end
	return 0
end
SP.ShareSpecIndex = specIndex   -- the support code reports the same spec

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local function base64url(bytes)
	local out, n = {}, #bytes
	for i = 1, n, 3 do
		local a, b, c = bytes[i], bytes[i + 1] or 0, bytes[i + 2] or 0
		local v = a * 65536 + b * 256 + c
		local c1 = math.floor(v / 262144) % 64
		local c2 = math.floor(v / 4096) % 64
		local c3 = math.floor(v / 64) % 64
		local c4 = v % 64
		out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
		if i + 1 <= n then out[#out + 1] = B64:sub(c3 + 1, c3 + 1) end
		if i + 2 <= n then out[#out + 1] = B64:sub(c4 + 1, c4 + 1) end
	end
	return table.concat(out)
end

function SP:BuildShareCode()
	local client = 0
	if SPCompat.FOREVER then client = 1 elseif WOW_PROJECT_ID ~= nil then client = 2 end
	local isShaman = select(2, UnitClass("player")) == "SHAMAN"
	local okStyle, style = pcall(function() return SP.GetTotemBarStyle and SP:GetTotemBarStyle() end)
	local path = self.opt and self.opt.setupPath
	-- the tour's Finish page offers the code before its Finish button records "tour"
	local tour = rawget(_G, "ShamanPowerWizard")
	if tour and tour:IsShown() then path = "tour" end
	local bytes = {
		CODE_VERSION,
		client,
		isShaman and 1 or 0,
		isShaman and specIndex() or 0,
		math.min(255, math.floor((UnitLevel("player") or 0) / 10)),
		indexOf(SP.SHARE_SETUP_PATHS, path),
		isShaman and okStyle and indexOf(SP.SHARE_STYLES, style) or 0,
		#SP.SHARE_FEATURES,
	}
	local acc, bit = 0, 0
	for i, f in ipairs(SP.SHARE_FEATURES) do
		local ok, v = pcall(f.get)
		if ok and v then acc = acc + 2 ^ bit end
		bit = bit + 1
		if bit == 8 or i == #SP.SHARE_FEATURES then
			bytes[#bytes + 1] = acc
			acc, bit = 0, 0
		end
	end
	return "SPS1:" .. base64url(bytes)
end

-- ---------------------------------------------------------------------------
-- The copy box. WoW cannot write the clipboard, so the code sits selected in a
-- box: Ctrl+C copies it. Typing in the box changes nothing. ShamanPower's own
-- dialog (ShamanPowerDialog.lua) opens above the setup tour, whose Finish page
-- has the button.
-- ---------------------------------------------------------------------------
function SP:ShowShareCode()
	local ok, code = pcall(self.BuildShareCode, self)
	if not ok then
		print("|cff0070ddShamanPower|r: could not build the setup code (" .. tostring(code) .. ").")
		return
	end
	self:ShowSPDialog({
		key = "sharecode",
		title = "Your ShamanPower setup code",
		text = "Press |cffFFD100Ctrl+C|r, then paste it in #setup-stats on the ShamanPower Discord (discord.gg/shamanpower). It lists which features you use - nothing personal.",
		editText = code,
	})
end

-- General > Main: the button, for every class, right after the Discord section
do
	local main = SP.options and SP.options.args and SP.options.args.settings
		and SP.options.args.settings.args.settings_show and SP.options.args.settings.args.settings_show.args
	if main then
		main.share_setup = {
			order = 91, type = "execute", name = "Share Feature Use With Developer", width = "full",
			desc = "Share which ShamanPower features you use. No name, realm or guild is included. Paste the code in #setup-stats on the ShamanPower Discord to help me see which features people use most. Also: /sp share",
			func = function() SP:ShowShareCode() end,
		}
	end
end
