local L = LibStub("AceLocale-3.0"):GetLocale("ShamanPower", true) or {}

-- Global constants for XML text references
SHAMANPOWER_NAME = "ShamanPower"
SHAMANPOWER_FREEASSIGN = "Free Assignment"

-- Keybinding names (displayed in WoW's keybinding menu)
BINDING_HEADER_SHAMANPOWER = "ShamanPower"
BINDING_NAME_SHAMANPOWER_DROPALL = "Drop All Totems"
-- the totem sets (Wrath-era Calls) exist on WoW: Forever only
do
	local off = not (SPCompat and SPCompat.FOREVER) and " (not in this game)" or ""
	BINDING_NAME_SHAMANPOWER_CALL_ELEMENTS = SPCompat.SpellLabel(66842, "Call of the Elements") .. off
	BINDING_NAME_SHAMANPOWER_CALL_ANCESTORS = SPCompat.SpellLabel(66843, "Call of the Ancestors") .. off
	BINDING_NAME_SHAMANPOWER_CALL_SPIRITS = SPCompat.SpellLabel(66844, "Call of the Spirits") .. off
end
BINDING_NAME_SHAMANPOWER_EARTH_TOTEM = "Cast Assigned Earth Totem"
BINDING_NAME_SHAMANPOWER_FIRE_TOTEM = "Cast Assigned Fire Totem"
BINDING_NAME_SHAMANPOWER_WATER_TOTEM = "Cast Assigned Water Totem"
BINDING_NAME_SHAMANPOWER_AIR_TOTEM = "Cast Assigned Air Totem"
BINDING_NAME_SHAMANPOWER_EARTH_SHIELD = "Cast " .. SPCompat.SpellLabel(974, "Earth Shield") .. " on Assigned Target"
    .. (ShamanPower.ESTrackerUnavailable and " (not in this game)" or "")
-- Compact style's Your Shield Line (Lightning / Water): the key clicks the line, so it casts the
-- shield the line casts, and does nothing while the line is off
BINDING_NAME_SHAMANPOWER_SHIELD_LINE = "Cast Your Shield (Compact Shield Line)"
BINDING_NAME_SHAMANPOWER_TOTEMIC_CALL = (GetSpellInfo(36936) or "Totemic Call") .. " (Recall Totems)"
-- (3.0.9.20) a key that does nothing by itself: a totem flyout button binds it to itself while the mouse is over it
BINDING_NAME_SHAMANPOWER_FLYOUT_HOVER = "Drop the Flyout Totem Under the Mouse"
-- (3.0.9.24, #24, the owner's name) the key that does a middle-click's pop-out on the button under the mouse; set, it
-- takes over from middle-click (ShamanPower:PopOutKey)
BINDING_NAME_SHAMANPOWER_POPOUT_HOVER = "Rebind Middle-Click Pop-Out"
-- (3.0.9.24, #42) Totem Wheels (ShamanPowerWheel.lua): hold to open, let go to pick
BINDING_NAME_SHAMANPOWER_WHEEL1 = "Totem Wheel 1"
BINDING_NAME_SHAMANPOWER_WHEEL2 = "Totem Wheel 2"
BINDING_NAME_SHAMANPOWER_WHEEL3 = "Totem Wheel 3"
BINDING_NAME_SHAMANPOWER_WHEEL4 = "Totem Wheel 4"
-- (3.0.9.20, A120) opens or closes the Windfury Log (Windfury Proc's Fight Log, WoW: Forever only)
BINDING_NAME_SHAMANPOWER_WINDFURY_LOG = "Open Windfury Log" .. ((SPCompat and SPCompat.FOREVER) and "" or " (not in this game)")

-- Cooldown Bar keybindings
BINDING_HEADER_SHAMANPOWER_CD = "ShamanPower Cooldown Bar"
BINDING_NAME_SHAMANPOWER_CD_SHIELD = "Cast Shield (Lightning/Water)"
BINDING_NAME_SHAMANPOWER_CD_RECALL = (GetSpellInfo(36936) or "Totemic Call") .. " (Recall)"
BINDING_NAME_SHAMANPOWER_CD_ANKH = SPCompat.SpellLabel(20608, "Reincarnation") .. " (Ankh)"
BINDING_NAME_SHAMANPOWER_CD_NS = SPCompat.SpellLabel(16188, "Nature's Swiftness")
BINDING_NAME_SHAMANPOWER_CD_MANATIDE = SPCompat.SpellLabel(16190, "Mana Tide Totem")
BINDING_NAME_SHAMANPOWER_CD_BLOODLUST = SPCompat.SpellLabel(2825, "Bloodlust") .. " / " .. SPCompat.SpellLabel(32182, "Heroism")
BINDING_NAME_SHAMANPOWER_CD_IMBUE = "Cast Weapon Imbue"
-- (3.0.9.7) the Cooldown Bar's other spells, a key each (Rage of the Farseer and WoW: Forever's
-- Totemic Call exist there only)
do
	local off = not (SPCompat and SPCompat.FOREVER) and " (not in this game)" or ""
	BINDING_NAME_SHAMANPOWER_CD_SHAMANISTIC_RAGE = SPCompat.SpellLabel(30823, "Shamanistic Rage")
	BINDING_NAME_SHAMANPOWER_CD_ELEMENTAL_MASTERY = SPCompat.SpellLabel(16166, "Elemental Mastery")
	BINDING_NAME_SHAMANPOWER_CD_RAGE_OF_THE_FARSEER = SPCompat.SpellLabel(425336, "Rage of the Farseer") .. off
	BINDING_NAME_SHAMANPOWER_CD_TOTEMIC_PROJECTION = SPCompat.SpellLabel(437009, "Totemic Call") .. off
	BINDING_NAME_SHAMANPOWER_CD_RIPTIDE = SPCompat.SpellLabel(408521, "Riptide") .. off   -- (3.0.9.21)
	BINDING_NAME_SHAMANPOWER_CD_GROUNDING = SPCompat.SpellLabel(8177, "Grounding Totem")   -- (3.0.9.24, both games)
end

-- Flyout keybindings (open a flyout from the keyboard, in or out of combat)
-- The flyout keys drive the box-mode flyouts, which only WoW: Forever uses; on
-- other clients the flyouts open on hover and these keys do nothing.
BINDING_HEADER_SHAMANPOWER_FLYOUT = (SPCompat.FOREVER) and "ShamanPower Flyouts (with Blizzard-style arrows)" or "ShamanPower Flyouts (WoW: Forever only)"
BINDING_NAME_SHAMANPOWER_FLYOUT_EARTH = "Toggle Earth Totem Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_FIRE = "Toggle Fire Totem Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_WATER = "Toggle Water Totem Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_AIR = "Toggle Air Totem Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_SHIELD = "Toggle Shield Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_IMBUE = "Toggle Weapon Imbue Flyout"
BINDING_NAME_SHAMANPOWER_FLYOUT_CLOSE = "Close All Flyouts"

-- (3.0.9.26, Didonko's ask) Reactive Totems: a key turns an alert off or on, in a fight too
-- (ShamanPower:ToggleReactiveAlert); the same switch as the alert's icon in the settings
BINDING_HEADER_SHAMANPOWER_REACTIVE = "ShamanPower Reactive Totems"
BINDING_NAME_SHAMANPOWER_REACTIVE_FEAR = "Turn the Fear Alert Off or On (" .. SPCompat.SpellLabel(8143, "Tremor Totem") .. ")"
BINDING_NAME_SHAMANPOWER_REACTIVE_POISON = "Turn the Poison Alert Off or On (" .. SPCompat.SpellLabel(8166, "Poison Cleansing Totem") .. ")"
BINDING_NAME_SHAMANPOWER_REACTIVE_DISEASE = "Turn the Disease Alert Off or On (" .. SPCompat.SpellLabel(8170, "Disease Cleansing Totem") .. ")"

-- Tooltip descriptions
SHAMANPOWER_REFRESH_DESC = "Refresh the shaman list"
SHAMANPOWER_CLEAR_DESC = "Clear all totem assignments"
SHAMANPOWER_AUTOASSIGN_DESC = "Auto-assign totems based on available shamans"
SHAMANPOWER_FREEASSIGN_DESC = "Allow players who are not the group leader or a raid assistant to change your assignments"

-- Tooltip strings for UI elements
ShamanPower.CONFIG_DRAGHANDLE = L["DRAGHANDLE_TOOLTIP"] or "|cffffffffLeft-Click|r Lock/Unlock ShamanPower\n|cffffffffLeft-Click-Hold|r Move ShamanPower\n|cffffffffRight-Click|r Open Totem Assignments\n|cffffffffShift-Right-Click|r Open Options"

ShamanPower.commPrefix = "SHPWR"
C_ChatInfo.RegisterAddonMessagePrefix(ShamanPower.commPrefix)
C_ChatInfo.RegisterAddonMessagePrefix("WFTracker")  -- Listen for popular WF tracking WeakAura

-- Constants
SHAMANPOWER_MAXELEMENTS = 4        -- Earth, Fire, Water, Air
SHAMANPOWER_MAXPERELEMENT = 8      -- Max totems per element
SHAMANPOWER_TOTEMDURATION = 2 * 60 -- 2 minutes base duration (some vary)


-- Default configuration values
SHAMANPOWER_DEFAULT_VALUES = {
    profile = {
        miniBar = {
            autobutton = true,
        },
        border = "Blizzard Tooltip",
        buffscale = 0.90,
        cBuffNeedAll = {r = 1.0, g = 0.0, b = 0.0, t = 0.5},
        cBuffNeedSome = {r = 1.0, g = 1.0, b = 0.5, t = 0.5},
        cBuffGood = {r = 0.0, g = 0.7, b = 0.0, t = 0.5},
        configscale = 0.90,
        display = {
            buttonWidth = 100,
            buttonHeight = 34,
            enableDragHandle = true,
            frameLocked = false,
            LockBuffBars = false,
            offsetX = 0,
            offsetY = 0
        },
        enabled = true,
        raidCDButtonHideFrame = true,   -- the caller buttons: icons only
        setupDone = false,
        layout = "Horizontal",
        minimap = {
            ["minimapPos"] = 190,
            ["show"] = true,
        },
        ShowInParty = true,
        ShowTooltips = true,
        ShowWhenSolo = true,
        showDropAllButton = true,  -- Show the Drop All Totems button on mini bar
        -- Show Totemic Call (recall) on totem bar instead of cooldown bar. (3.0.9.20) On by default on WoW: Forever;
        -- TBC Anniversary keeps the cooldown bar: with Earth Shield on the bar, UpdateAutoButtonSize doesn't count
        -- Totemic Call, so the bar would come out too short
        totemicCallOnTotemBar = (SPCompat.FOREVER == true),
        showPartyRangeDots = true,  -- Show party range indicator dots on mini totem bar
        partyBuffOff = false,       -- The whole Party Buff Tracker off (the sidebar switch): dots, counters, Coverage, Party Strip
        showCooldownBar = true,  -- Show the cooldown tracker bar below totem bar
        showButtonKeybinds = false,  -- Show keybind text on buttons (top-right corner)
        keybindSource = "actionbar",  -- which key the buttons show: actionbar (first) | sp (ShamanPower's own first) | sponly
        hideTotemBarFrame = true,   -- Hide the background/border around totem bar (icons only)
        hideCooldownBarFrame = true,   -- Hide the background/border around cooldown bar (icons only)
        cooldownBarLocked = false, -- CD bar floats free of the totem bar; use Unlock Bar to move it
        cooldownBarFrameLocked = false,  -- When CD bar is independent, this locks its position (red=locked, green=movable)
        cooldownBarScale = 0.90,  -- Separate scale for CD bar
        cooldownBarPoint = "CENTER",  -- Saved anchor point
        cooldownBarRelPoint = "CENTER",  -- Saved relative anchor point
        cooldownBarPosX = 0,  -- Saved X position offset
        cooldownBarPosY = -50,  -- Saved Y position offset
        totemBarPadding = 2,  -- Padding between totem bar buttons (pixels)
        cooldownBarPadding = 2,  -- Padding between cooldown bar buttons (pixels)
        totemBarOpacity = 1.0,  -- Opacity of totem bar (0.1 to 1.0)
        totemBarFullOpacityWhenActive = false,  -- Show totem at full opacity when placed
        cooldownBarOpacity = 1.0,  -- Opacity of cooldown bar (0.1 to 1.0)
        cooldownBarFullOpacityWhenActive = false,  -- Show CD button at full opacity when buff active or on cooldown
        -- elementColorPalette: no default here; nil = ShamanPower:DefaultElementPalette() (Blizzard's colours on WoW: Forever, classic elsewhere)
        totemFlyoutButtonSize = 28,     -- Totem flyout icon size on the icon bar
        -- compactFlyoutButtonSize / compactIconSize / compactIconSquares / compactLineTexture / compactIdleOutline:
        -- no defaults here on purpose, see the look defaults in ShamanPowerCompact.lua
        cooldownFlyoutButtonSize = 22,  -- Shield / imbue flyout icon size on the cooldown bar
        totemFlyoutOpacity = 1.0,  -- Opacity of totem bar flyout menus (0.1 to 1.0)
        cooldownFlyoutOpacity = 1.0,  -- Opacity of cooldown bar flyout menus (0.1 to 1.0)
        showTotemFlyouts = true,  -- Show flyout menus on mouseover for quick totem selection
        swapFlyoutClickButtons = false,  -- Swap flyout mouse buttons (left=assign, right=cast instead of default)
        totemBarClickThrough = "off",  -- Click Through The Totem Bar: off / combat / always (ShamanPowerClickThrough.lua)
        cdbarClickThrough = "off",     -- Click Through The Cooldown Bar: off / combat / always
        cdbarMouseoverHighlight = false,  -- (3.0.9.22) Cooldown Bar > Clicks > Highlight On Mouseover
        cdbarRightClickRemovesShield = false,  -- (3.0.9.26) Cooldown Bar > Clicks > Right-Click Removes Your Shield
        cdbarRightClickRemovesImbue = false,   -- (3.0.9.26) Cooldown Bar > Clicks > Right-Click Removes Your Weapon Imbue (TBC Anniversary)
        cdbarFlyoutsClickLikeTotems = false,   -- (3.0.9.26) Cooldown Bar > Clicks > Flyouts Click Like the Totem Flyouts
        -- (3.0.9.26) opt.cdbarCustom (your own items and spells on the Cooldown Bar, the Items row's +): no default, nil = none
        cdbarHideOutOfCombat = false,  -- Appearance > Visibility > Cooldown Bar Auto-Hide: Hide Out of Combat (3.0.9)
        cdbarFadeInsteadOfHide = false,  -- ... fade to cdbarFadeOpacity instead of hiding
        cdbarFadeOpacity = 0.25,       -- ... the faded opacity (cdbarFadeSmooth: nil = glide, false = at once)
        cdbarShowWithTarget = false,   -- ... back while targeting something attackable
        flyoutRequiresClick = false,  -- Require right-click to show flyout instead of mouseover
        flyoutSingleOpen = true,      -- In-combat arrow flyouts: opening one closes the others (false = they stay open)
        flyoutCloseOnCast = true,     -- Box-mode flyouts: picking from a flyout closes it (false = it stays open)
        flyoutShowEmpty = true,       -- WoW: Forever totem flyouts offer an "Empty" choice (leave the element unassigned), as on Blizzard's bar
        flyoutArrowsAlways = false,   -- Box-mode flyouts: keep the arrow tabs on the bar out of combat too
        flyoutArrowOnly = false,      -- Box-mode flyouts: never open on hover, only from the arrow or a key (implies the arrows stay)
        flyoutRouteBarKeys = true,    -- Box-mode flyouts: action bar keys for flyout spells press the flyout's own button, so they close it too
        flyoutStyle = "icons",        -- "icons" (bare icons) or "frame" (Blizzard's totem bar flyout frame)
        flyoutFrameOpacity = 1.0,     -- Opacity of the frame's border and fill in the "frame" style
        hideEarthShieldText = false,  -- Hide the Earth Shield target name text on totem bar
        -- Raid Cooldown caller button options
        raidCDButtonOpacity = 1.0,  -- Opacity of raid cooldown caller buttons (0.1 to 1.0)
        raidCDButtonScale = 1.0,  -- Scale of raid cooldown caller buttons (0.5 to 2.0)
        raidCDShowWarningIcon = true,  -- Show raid warning icon when calling cooldowns
        raidCDShowWarningText = true,  -- Show raid warning text when calling cooldowns
        raidCDPlaySound = true,  -- Play sound when calling cooldowns
        raidCDSoundVolume = 100,  -- Volume for raid cooldown sounds (0-100)
        raidCDShowButtonAnimation = true,  -- Show cooldown animation on caller buttons
        twistTotem = 2,  -- Air totem for twisting: index into ShamanPower.AirTotems (2=Grace of Air, 3=Wrath of Air, etc.)
        twistSoundEnabled = false,     -- Play a sound when the twist timer reaches the threshold
        twistSoundThreshold = 3,       -- Seconds remaining when beep plays
        twistSoundName = "Raid Warning",
        twistSoundVolume = 100,
        preferredShield = 1,  -- Preferred shield: 1=Lightning Shield, 2=Water Shield
        cdbarShieldRightClickOther = false,  -- Cooldown Bar > Items: the shield button's right-click casts the other shield and keeps it on the button
        shieldChargeColors = true,  -- Color shield charges based on amount (green=full, yellow=half, red=low)
        cdbarShowShieldCount = true,  -- Charge count on the cooldown bar's shield button
        cdbarShieldChargeBar = false,  -- Charge bar (one segment per charge) along the bottom of the cooldown bar's shield button
        -- Sound When Your Shield Drops (Shield Charges, Expiring Alerts > Sound: Shields; ShamanPowerShieldSound.lua)
        shieldDropSound = false,
        shieldDropSoundName = "Raid Warning",
        -- Effects (Settings > Bars > Totem Bar / Cooldown Bar > Effects, ShamanPowerCues.lua): all off
        totemCueDestroyed = false,          -- a totem killed before its time
        totemCueDestroyedStyle = "shake",   -- shake / pop / flash / glow
        totemCueDestroyedMark = true,       -- plus a red X until that element is dropped again (5 s at most)
        totemCueExpired = false,            -- a totem that ran out
        totemCueExpiredStyle = "pop",
        totemCueExpiring = false,           -- a loop over a totem's last seconds
        totemCueExpiringStyle = "pulse",    -- pulse / glow / drain / underbar / red (Turns red)
        totemCueExpiringSecs = 5,
        cdbarCueReady = false,              -- a cooldown on the cooldown bar ready again
        cdbarCueReadyStyle = "pop",
        cdbarCueImbue = false,              -- a weapon imbue gone
        cdbarCueImbueStyle = "shake",
        cdbarCueShield = false,             -- the shield gone (in combat on Forever: a red loop while missing)
        cdbarCueShieldStyle = "shake",
        cdbarCueImbueMark = false,          -- Red X Until You Imbue Again (with Weapon Imbue Gone)
        cdbarCueShieldMark = false,         -- Red X Until You Cast a Shield Again (with Shield Gone)
        cdbarCueMissing = false,            -- Turns Red While Missing: a shield / imbue that is gone, red until recast
        cdbarCueMissingGlow = false,        -- Glow While Missing: its edges glow red (and Proc Glow, when chosen) until recast
        -- The cooldown bar's "running out" moment (ShamanPowerCues.lua), one setting each, shown on
        -- Cooldown Bar > Display AND > Effects: a shield or imbue in its last N seconds (a shield also on
        -- its last charge), a cooldown in its last N seconds (0: only once it is ready)
        cdbarRunOutSecs = 60,
        cdbarAlmostSecs = 5,
        -- Show Items Only When Running Out (Cooldown Bar > Display): off to start
        cdbarRunOutOnly = false,
        cdbarRunOutReady = "hide",          -- a cooldown that is ready: "hide" (after its flash) / "keep" (until used)
        -- Running Out (Cooldown Bar > Effects): the shield / imbue (Earth Shield) button that runs out plays a look
        cdbarCueRunning = false,
        cdbarCueRunningStyle = "red",       -- red (Turns red) / pulse / glow / drain / underbar
        cdbarCueTimeColor = false,          -- Time Turns Red While Running Out (gold on a cooldown almost ready)
        cdbarCueTimeOnly = false,           -- Time Only While Running Out (the shield's time out of sight while there is plenty)
        cdmHideShieldIcon = false,          -- (WoW: Forever) the Cooldown Manager's own shield icon out of sight (on after Set Up The Cooldown Manager)
        -- Cooldown Almost Ready (Cooldown Bar > Effects): a cooldown's last seconds, in gold
        cdbarCueAlmost = false,
        cdbarCueAlmostStyle = "glow",       -- pulse / glow / drain / underbar
        dropOrder = {1, 2, 3, 4},  -- Order to drop totems: 1=Earth, 2=Fire, 3=Water, 4=Air
        excludeEarthFromDropAll = false,  -- Exclude Earth totem from Drop All button
        excludeFireFromDropAll = false,   -- Exclude Fire totem from Drop All button
        excludeWaterFromDropAll = false,  -- Exclude Water totem from Drop All button
        excludeAirFromDropAll = false,    -- Exclude Air totem from Drop All button
        totemBarOrder = {1, 2, 3, 4},  -- Order of totem buttons on mini bar: 1=Earth, 2=Fire, 3=Water, 4=Air
        totemBarShowEarth = true,  -- Show Earth totem button on mini bar
        totemBarShowFire = true,   -- Show Fire totem button on mini bar
        totemBarShowWater = true,  -- Show Water totem button on mini bar
        totemBarShowAir = true,    -- Show Air totem button on mini bar
        totemBarShowEarthShield = true,  -- Show Earth Shield button on mini bar
        enableESFlyout = false,  -- Enable Earth Shield flyout menu (disabled by default for performance)
        cooldownBarOrder = {1, 2, 3, 4, 5, 6, 7, 8},  -- Order of cooldown bar items (ShamanPower.CooldownTypeLabels): 1=Shield, 2=Recall, 3=Ankh, 4=NS, 5=ManaTide, 6=BL/Hero, 7=Imbues, 8=ShamanisticRage; 9-11 and 13 (Elemental / Lightning Mastery, Rage of the Farseer, Totemic Call, Riptide) follow unless the order places them (GetCooldownBarOrder)
        cdbarShowRiptide = false,  -- (3.0.9.21) Riptide on the Cooldown Bar (WoW: Forever): off until it is turned on
        cdbarShowGrounding = false,  -- (3.0.9.24) Grounding Totem on the Cooldown Bar (item 14): off until it is turned on
        -- Pop-out tracker settings
        -- Keys: "totem_earth", "totem_fire", "totem_water", "totem_air" (element with flyout)
        --       "single_1_3" (element 1, totem index 3 = Tremor Totem)
        --       "cd_1", "cd_2", etc. (cooldown bar items by type)
        poppedOut = {},  -- Values: true if popped out
        poppedOutPositions = {},  -- Values: {point="CENTER", relPoint="CENTER", x=0, y=0}
        poppedOutSettings = {},  -- Values: {scale=1.0, opacity=1.0}
        poppedOutDefaultScale = 1.0,  -- Default scale for new pop-outs
        poppedOutDefaultOpacity = 1.0,  -- Default opacity for new pop-outs
        skin = "Smooth",

        dynamicTotemMode = false,  -- Dynamic Mode: bar shows active totems instead of assigned (for PVP)
        activeTotemAsMain = false,  -- Show active totem as main icon, assigned as small corner indicator
        rightClickCastsAssigned = false,  -- With activeTotemAsMain: right-click casts assigned totem instead of Totemic Call
        assignRightClick = "previous",    -- Totem Assignments window, right-click on a totem: "previous" (the totem before it) | "clear" (no totem)
        activeOverlayDirection = "auto",
        activeOverlayDistance = 0,        -- (3.0.9.26) Dropped Totem Indicator Distance: pixels further out from its button; 0 = right next to it
        esFlyoutRoles = {},               -- ES flyout filter: show only these group roles (TANK/HEALER/DAMAGER); empty = everyone
        esFlyoutClasses = {},             -- ES flyout filter: show only these classes (WARRIOR, ...); combined with roles as OR  -- Dropped-totem indicator: "auto" (above, or flyout side on vertical bars), "above", "below", "left", "right"
        -- Compact style: element-colored lines instead of icons (see ShamanPowerCompact.lua)
        compactStyle = false,
        droppedTotems = false,  -- Dropped Totems: the bar is only the totems that are down (ShamanPowerDropped.lua)
        -- (3.0.9.21) Enable a Second Totem Bar: with Dropped Totems, the bar in another style too (droppedSecondStyle),
        -- the dropped totems on their own spot (display.droppedPosition); Show Alerts On: "dropped" | "bar" | "both"
        droppedSecondBar = false,
        droppedSecondStyle = "normal",
        droppedAlertsOn = "both",
        -- Show Duration Bars On / Show Timer Text On / Show Pulse On, the same three picks as Show Alerts On
        droppedDurationOn = "both",
        droppedTimerOn = "both",
        droppedPulseOn = "both",
        -- (3.0.9.22, WoW: Forever) Call Bars: Show Call of Elements / Ancestors / Spirits Bar (callBarShown[page]: Elements
        -- on unless false, the other two off unless true), each on its own spot once moved (display.callBarSpots[page]).
        -- ShamanPowerCallBars.lua
        -- Quick Totems (3.0.9.14, ShamanPowerQuickTotems.lua): up to two small buttons at each element button's corners,
        -- each dropping a totem picked in its right-click menu on Totem Bar > Bar (quickTotemPicks: { earth = { idx, idx } })
        quickTotems = false,
        quickTotemSide = "auto",   -- "auto" (away from the flyouts), "above", "below", "left", "right"
        quickTotemSize = 0.5,      -- of the button
        quickTotemKeys = true,     -- Show Their Keys
        compactOrientation = "horizontal",  -- "horizontal" (lines stacked) / "vertical" (lines side by side)
        compactLength = 120,                -- line length px
        compactThickness = nil,             -- line thickness px (nil = 14 horizontal / 16 vertical)
        compactOutlineWidth = 2,            -- duration outline px
        compactOutlineColorMode = "element", -- "element" (lightened element color) / "custom"
        compactOutlineColor = { r = 1, g = 1, b = 1 },
        compactDurationMode = "auto",       -- "auto" (outline horizontal / fill vertical), "outline", "fill"
        compactPulseText = true,            -- pulse countdown text inside the line
        compactPulseBar = true,             -- pulse refill inside the line
        compactShieldLine = false,          -- your Lightning / Water Shield as a 3-segment line at the start of the bar
        enableMiddleClickPopOut = true,  -- Allow middle-click to pop out buttons as standalone trackers
        -- Totem Loadout bar settings
        showLoadoutBar = false,         -- Show/hide the loadout flyout anchor (off until first loadout saved)
        activeLoadout = nil,            -- Currently active loadout index (or nil)
        loadoutBarPosition = nil,       -- {point, relPoint, x, y} saved position
        loadoutBarScale = 1.0,          -- Scale of the loadout bar (0.5 to 2.0)
        loadoutBarOpacity = 1.0,        -- Opacity of the loadout bar (0.1 to 1.0)
        loadoutBarLocked = false,       -- Lock the loadout bar position (prevent dragging)
        hideOutOfCombat = false,  -- Hide totem bar when not in combat
        hideWhenNoTotems = false,  -- Hide totem bar when no totems are placed
        hideInTown = false,        -- A27: Hide In Town (Appearance > Visibility > In Town)
        townWhere = "town",        -- town (a rested area) | anywhere (outside a fight, with no enemy targeted)
        townHow = "hide",          -- hide | fade (to fadeOpacity)
        townModules = {},          -- [module key] = false: that module stays on screen in town
        -- Duration Bar settings (shows totem remaining time)
        durationBarPosition = "bottom",  -- "none", "bottom", "bottom_vert", "top", "top_vert", "left", "right"
        durationBarHeight = 3,           -- Size of duration bar (2-26)
        durationTextLocation = "none",   -- "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "icon_top", "icon" (center), "icon_bottom"
        durationTextSize = 8,            -- Font size for duration text (6-20)
        totemCooldownTextColor = { r = 1, g = 1, b = 1 },  -- Color for totem cooldown text
        -- Pulse Bar settings (shows pulse countdown for pulsing totems)
        pulseOnIconSweep = false,        -- Pulse Bar On Icon: draw the pulse as a clock sweep instead of the sliding bar
        pulseBarPosition = "on_icon",    -- "none", "on_icon", "above", "above_vert", "below", "below_vert", "left", "right"
        pulseBarSize = 4,                -- Size of pulse bar (2-16)
        pulseTimeDisplay = "none",       -- "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "on_icon"
        pulseTextSize = 8,               -- Font size for pulse time text (6-20)
        -- Range Counter settings (shows number of players in range of each totem)
        rangeCounter = {
            enabled = false,           -- Enable range counter feature
            location = "icon",         -- "icon" = on totem button, "unlocked" = separate movable frame
            fontSize = 14,             -- Font size for the counter
            showZero = true,           -- Show "0" when no players in range (but party exists)
            useElementColors = true,   -- Use element colors (green/red/blue/white) vs white
            hideFrame = false,         -- Hide frame background (just show number)
            hideLabel = false,         -- Hide element label below number
            locked = false,            -- Lock frames (click-through, no ALT+drag)
            -- Unlocked frame positions per element (only used when location = "unlocked")
            positions = {
                -- [1] = Earth, [2] = Fire, [3] = Water, [4] = Air
            },
            scale = 1.0,               -- Scale for unlocked frames
            opacity = 1.0,             -- Opacity for unlocked frames
        },
        -- Party Strip (Party Buff Tracker > Party Strip, ShamanPower_PartyRange):
        -- one marker per party spot for each totem buff picked, on screen with or
        -- without that totem down. Off to start.
        -- (3.0.9.24, #38, MozartXD on Discord) your totems' buffs on friendly players' nameplates, out in the world
        -- (ShamanPower_PartyRange.lua SP.PlateBuffs)
        plateBuffs = {
            enabled = false,           -- Show Your Totem Buffs On Friendly Nameplates
            position = "above",        -- "above" (above the name), "left" / "right" (of the health bar)
            size = 18,                 -- Icon Size
        },
        partyStrip = {
            enabled = false,           -- Show Party Strip
            buff = "4:1",              -- the old Buff to Watch: "element:totem index" (4:1 = Windfury Totem), the first pick
            showIcon = false,          -- Show Totem Icon
            showNames = false,         -- Show Names
            layout = "row",            -- "row" (side by side) or "column" (stacked)
            scale = 1.0,               -- Size
            bgOpacity = 0.8,           -- Background Opacity (the panel only; the markers stay)
            breakUp = false,           -- Break Up Totem List: each picked totem a strip of its own
            onlyDown = false,          -- Only While The Totem Is Down: a totem's line only while you have it down
            -- position = { anchor, x, y } once moved (SP:SavePositionRecord)
            -- totems = { ["element:index"] = true }: the Totems row's picks. No default: until the
            --   first pick the strip shows the old Buff to Watch (buff above) alone
            -- strips = { ["element:index"] = { position = {...}, scale = n } }: Break Up Totem
            --   List's strips moved / sized in Unlock UI (none: under the strip before it, the tab's Size)
        },
        -- Shield Charge Display (large on-screen numbers)
        shieldChargeDisplay = {
            showPlayerShield = true,  -- Show Lightning/Water Shield charges
            showEarthShield = true,   -- Show Earth Shield charges on target
            scale = 1.0,              -- Size of the numbers
            opacity = 1.0,            -- Transparency
            locked = false,           -- Click-through when locked
            hideOutOfCombat = false,  -- Hide when not in combat
            hideNoShields = true,     -- Hide when no shields are active
            showIcon = false,         -- Draw the shield's icon (the number sits on it)
            showNumber = true,        -- The charge number (off only while the icon or bar is on)
            numberPosition = "center", -- "center" or "corner" (bottom-right, smaller); with the icon on
            showChargeBar = false,    -- Segmented charge bar under the icon / number
            playerShieldX = -50,      -- Position offset from center
            playerShieldY = -100,
            earthShieldX = 50,
            earthShieldY = -100,
            -- 3.0.8: each shield owns all its settings (LS Lightning, WS Water, ES Earth Shield; the
            -- shared keys above were copied into these once, ShamanPower_ShieldCharges ShieldMigrate).
            -- showWhen: "up" / "always" / "fightsUp" / "fights" (the two hide switches as one choice).
            -- Earth Shield keeps showEarthShield / earthShieldX / Y. Looks, colors, textures and
            -- gradients per shield start empty (nil = the starting look).
            showLS = true, showWS = true,
            xLS = -50, yLS = -100, xWS = -50, yWS = -100,
            showWhenLS = "up", showWhenWS = "up", showWhenES = "up",
            scaleLS = 1.0, scaleWS = 1.0, scaleES = 1.0,
            opacityLS = 1.0, opacityWS = 1.0, opacityES = 1.0,
            showIconLS = false, showIconWS = false, showIconES = false,
            showNumberLS = true, showNumberWS = true, showNumberES = true,
            numberPositionLS = "center", numberPositionWS = "center", numberPositionES = "center",
            showChargeBarLS = false, showChargeBarWS = false, showChargeBarES = false,
            -- 3.0.9.26: Show a Second Copy (its own Second Copy Scale; its spot secondCopyX/Y<S>, nil = under the
            -- shield's) and Orb Curve (0 = the straight row, 1 = a half circle)
            secondCopyLS = false, secondCopyWS = false, secondCopyES = false,
            secondCopyScaleLS = 1.0, secondCopyScaleWS = 1.0, secondCopyScaleES = 1.0,
            orbCurveLS = 0, orbCurveWS = 0, orbCurveES = 0,
        },
        -- Earth Shield Tracker (raid/party ES tracking)
        esTracker = {
            enabled = false,
            opacity = 1.0,
            iconSize = 40,
            vertical = false,
            hideNames = false,
            hideBorder = true,
            hideCharges = false,
            position = { point = "CENTER", x = 200, y = 0 },
        },
        -- Controller mode (3.0.8, WoW: Forever only: ShamanPowerController.lua and the pad layer /
        -- totem picker files). Off to start; on = the Controller switch beside Bars > Controller.
        -- look: "auto" (while Blizzard's Gamepad UI is on) / "always"; layout: "dpad" / "row" / "square";
        -- scale: Size (1.35 = 135%); position: its own spot (nil = its default spot);
        -- binds: the pad buttons of the held layer (the pad layer owns them)
        controller = {
            enabled = false,
            look = "auto",
            layout = "dpad",
            scale = 1.35,
            glyphs = true,
            rumble = false,
            binds = { layer = "PADLSHOULDER", earth = "PADDUP", fire = "PADDRIGHT", water = "PADDDOWN", air = "PADDLEFT",
                dropall = "PAD1", picker = "PADRSHOULDER" },
            -- Show My Cooldowns (ShamanPowerControllerCooldowns.lua): "off" / "bar" (on the controller bar) /
            -- "separate" (a frame of its own: cdLayout "cross" / "row", cdScale = Size (1 = 100%), cdPosition = its
            -- spot, nil = its default spot); hideCooldownBar: the cooldown bar hides while they show
            cooldowns = "off",
            cdLayout = "cross",
            cdScale = 1,
            hideCooldownBar = true,
        },
        -- Totem Range Tracker (SPRange)
        rangeTracker = {
            opacity = 1.0,
            iconSize = 36,
            vertical = false,
            hideNames = false,
            hideBorder = true,
        },
        -- Totem Plates (replace totem nameplates with icons)
        totemPlates = {
            enabled = false,
            showEnemy = true,
            showFriendly = true,
            iconSize = 40,
            alpha = 0.9,
            showName = false,
            borderStyle = "rounded",
            -- Pulse timer settings
            showPulseTimer = true,      -- Master toggle for pulse timers
            showPulseText = true,       -- Show countdown text on icon
            showPulseBar = true,        -- Show progress bar at bottom
            showPulseCooldown = false,  -- Show cooldown swipe animation
            pulseTextSize = 14,         -- Font size for pulse countdown text
            pulseBarHeight = 4,         -- Height of the pulse progress bar
            -- Per-totem settings (all enabled by default)
            perTotem = {},
        },
    }
}

-- Non-shaman profile (minimal display)
SHAMANPOWER_OTHER_VALUES = {
    profile = {
        miniBar = {
            autobutton = false,
        },
        border = "Blizzard Tooltip",
        buffscale = 0.90,
        cBuffNeedAll = {r = 1.0, g = 0.0, b = 0.0, t = 0.5},
        cBuffNeedSome = {r = 1.0, g = 1.0, b = 0.5, t = 0.5},
        cBuffGood = {r = 0.0, g = 0.7, b = 0.0, t = 0.5},
        configscale = 0.90,
        display = {
            buttonWidth = 100,
            buttonHeight = 34,
            enableDragHandle = false,
            frameLocked = false,
            LockBuffBars = false,
        },
        enabled = true,
        raidCDButtonHideFrame = true,   -- the caller buttons: icons only
        setupDone = false,
        layout = "Horizontal",
        minimap = {
            ["minimapPos"] = 190,
            ["show"] = true,
        },
        ShowInParty = true,
        ShowTooltips = true,
        ShowWhenSolo = true,
        showDropAllButton = true,
        skin = "Smooth",
    }
}


-- Element IDs
ShamanPower.Elements = {
    [1] = "EARTH",
    [2] = "FIRE",
    [3] = "WATER",
    [4] = "AIR"
}

ShamanPower.ElementToID = {
    ["EARTH"] = 1,
    ["FIRE"] = 2,
    ["WATER"] = 3,
    ["AIR"] = 4
}

-- Element colors for UI
ShamanPower.ElementColors = {
    [1] = {r = 0.6, g = 0.4, b = 0.2},  -- Earth - brown
    [2] = {r = 1.0, g = 0.4, b = 0.1},  -- Fire - orange
    [3] = {r = 0.2, g = 0.6, b = 1.0},  -- Water - blue
    [4] = {r = 0.8, g = 0.8, b = 1.0},  -- Air - light blue/white
}

-- Group names for display

-- ============================================================================
-- TOTEM SPELL DATA
-- Format: [totemIndex] = spellID (highest rank in TBC)
-- ============================================================================

-- Earth Totems (using Rank 1 spell IDs so all characters can use)
ShamanPower.EarthTotems = {
    [1] = 8075,     -- Strength of Earth Totem (Rank 1)
    [2] = 8071,     -- Stoneskin Totem (Rank 1)
    [3] = 8143,     -- Tremor Totem
    [4] = 2484,     -- Earthbind Totem
    [5] = 5730,     -- Stoneclaw Totem (Rank 1)
    [6] = 2062,     -- Earth Elemental Totem
}

-- Fire Totems (using Rank 1 spell IDs)
ShamanPower.FireTotems = {
    [1] = 30706,    -- Totem of Wrath (Elemental talent)
    [2] = 3599,     -- Searing Totem (Rank 1)
    [3] = 8190,     -- Magma Totem (Rank 1)
    [4] = 1535,     -- Fire Nova Totem (Rank 1)
    [5] = 8227,     -- Flametongue Totem (Rank 1)
    [6] = 8181,     -- Frost Resistance Totem (Rank 1)
    [7] = 2894,     -- Fire Elemental Totem
}

-- Water Totems (using Rank 1 spell IDs)
ShamanPower.WaterTotems = {
    [1] = 5675,     -- Mana Spring Totem (Rank 1)
    [2] = 5394,     -- Healing Stream Totem (Rank 1)
    [3] = 16190,    -- Mana Tide Totem (Resto talent)
    [4] = 8166,     -- Poison Cleansing Totem
    [5] = 8170,     -- Disease Cleansing Totem
    [6] = 8184,     -- Fire Resistance Totem (Rank 1)
}

-- Air Totems (using Rank 1 spell IDs)
ShamanPower.AirTotems = {
    [1] = 8512,     -- Windfury Totem (Rank 1)
    [2] = 8835,     -- Grace of Air Totem (Rank 1)
    [3] = 3738,     -- Wrath of Air Totem
    [4] = 25908,    -- Tranquil Air Totem
    [5] = 8177,     -- Grounding Totem
    [6] = 10595,    -- Nature Resistance Totem (Rank 1)
    [7] = 15107,    -- Windwall Totem (Rank 1)
    [8] = 6495,     -- Sentry Totem
}

-- Combined totems by element
ShamanPower.Totems = {
    [1] = ShamanPower.EarthTotems,
    [2] = ShamanPower.FireTotems,
    [3] = ShamanPower.WaterTotems,
    [4] = ShamanPower.AirTotems,
}

-- Totem names by element (for display)
ShamanPower.TotemNames = {
    [1] = {  -- Earth
        [1] = "Strength of Earth",
        [2] = "Stoneskin",
        [3] = "Tremor",
        [4] = "Earthbind",
        [5] = "Stoneclaw",
        [6] = "Earth Elemental",
    },
    [2] = {  -- Fire
        [1] = "Totem of Wrath",
        [2] = "Searing",
        [3] = "Magma",
        [4] = "Fire Nova",
        [5] = "Flametongue",
        [6] = "Frost Resistance",
        [7] = "Fire Elemental",
    },
    [3] = {  -- Water
        [1] = "Mana Spring",
        [2] = "Healing Stream",
        [3] = "Mana Tide",
        [4] = "Poison Cleansing",
        [5] = "Disease Cleansing",
        [6] = "Fire Resistance",
    },
    [4] = {  -- Air
        [1] = "Windfury",
        [2] = "Grace of Air",
        [3] = "Wrath of Air",
        [4] = "Tranquil Air",
        [5] = "Grounding",
        [6] = "Nature Resistance",
        [7] = "Windwall",
        [8] = "Sentry",
    },
}

-- Short names for buttons
ShamanPower.TotemShortNames = {
    [1] = {  -- Earth
        [1] = "SoE",
        [2] = "Stone",
        [3] = "Trem",
        [4] = "Bind",
        [5] = "Claw",
        [6] = "E.Ele",
    },
    [2] = {  -- Fire
        [1] = "ToW",
        [2] = "Sear",
        [3] = "Mag",
        [4] = "Nova",
        [5] = "FT",
        [6] = "FrRes",
        [7] = "F.Ele",
    },
    [3] = {  -- Water
        [1] = "MST",
        [2] = "HST",
        [3] = "MTT",
        [4] = "Pois",
        [5] = "Dis",
        [6] = "FiRes",
    },
    [4] = {  -- Air
        [1] = "WF",
        [2] = "GoA",
        [3] = "WoA",
        [4] = "Tranq",
        [5] = "Grnd",
        [6] = "NaRes",
        [7] = "Wall",
        [8] = "Sent",
    },
}

-- Talent-required totems (talent tree, required points)
ShamanPower.TalentTotems = {
    [30706] = {1, 41},   -- Totem of Wrath (Elemental 41 points)
    [16190] = {3, 31},   -- Mana Tide Totem (Restoration 31 points; keyed by Rank 1, which is what the totem tables and assignments resolve to)
}

-- ============================================================================
-- EARTH SHIELD (Restoration talent - 41 points)
-- ============================================================================

ShamanPower.EarthShield = {
    spellID = 32594,    -- Earth Shield Rank 3 (TBC)
    rank1 = 974,        -- Earth Shield Rank 1
    rank2 = 32593,      -- Earth Shield Rank 2
    rank3 = 32594,      -- Earth Shield Rank 3
    buffID = 32594,     -- Buff that appears on target
    talentTree = 3,     -- Restoration
    talentPoints = 41,  -- Required talent points
    icon = "Interface\\Icons\\Spell_Nature_SkinOfEarth",
}

-- Check if player has Earth Shield talent
function ShamanPower:HasEarthShield()
    return SPCompat.earthShieldExists and SPCompat.KnowsSpellID(self.EarthShield.rank1)
end

-- Get the highest rank of Earth Shield the player knows
function ShamanPower:GetEarthShieldSpell()
    if not SPCompat.earthShieldExists then return nil, nil end
    local spellName = GetSpellInfo(self.EarthShield.rank3)
    if spellName and SPCompat.KnowsExactSpellID(self.EarthShield.rank3) then
        return spellName, self.EarthShield.rank3
    end
    spellName = GetSpellInfo(self.EarthShield.rank2)
    if spellName and SPCompat.KnowsExactSpellID(self.EarthShield.rank2) then
        return spellName, self.EarthShield.rank2
    end
    spellName = GetSpellInfo(self.EarthShield.rank1)
    if spellName and SPCompat.KnowsExactSpellID(self.EarthShield.rank1) then
        return spellName, self.EarthShield.rank1
    end
    return nil, nil
end

-- ============================================================================
-- TOTEM BUFFS (what buffs the totems apply)
-- Used for checking if party members have the buff
-- ============================================================================

ShamanPower.TotemBuffs = {
    -- Earth totems
    [25528] = 25528,    -- Strength of Earth
    [25509] = 25509,    -- Stoneskin
    [8143] = 8143,      -- Tremor
    [2484] = 2484,      -- Earthbind
    [25525] = 25525,    -- Stoneclaw

    -- Fire totems
    [30706] = 30708,    -- Totem of Wrath buff
    [25557] = 25557,    -- Flametongue buff
    [25560] = 25560,    -- Frost Resistance

    -- Water totems
    [25570] = 25570,    -- Mana Spring
    [25567] = 25567,    -- Healing Stream
    [17359] = 17359,    -- Mana Tide
    [25563] = 25563,    -- Fire Resistance

    -- Air totems
    [25587] = 25587,    -- Windfury
    [25359] = 25359,    -- Grace of Air
    [3738] = 2895,      -- Wrath of Air buff
    [25908] = 25908,    -- Tranquil Air
    [25574] = 25574,    -- Nature Resistance
    [25577] = 25577,    -- Windwall
}

-- ============================================================================
-- WEAPON ENCHANTS
-- ============================================================================

-- Base spell IDs for weapon imbues (use rank 1 for IsSpellKnown checks)
ShamanPower.WeaponImbueSpells = {
    [1] = 8232,     -- Windfury Weapon
    [2] = 8024,     -- Flametongue Weapon
    [3] = 8033,     -- Frostbrand Weapon
    [4] = 8017,     -- Rockbiter Weapon
}

ShamanPower.WeaponEnchants = {
    [1] = 25505,    -- Windfury Weapon (Rank 4)
    [2] = 25489,    -- Flametongue Weapon (Rank 6)
    [3] = 25500,    -- Frostbrand Weapon (Rank 6)
    [4] = 25508,    -- Rockbiter Weapon (Rank 9)
}

ShamanPower.WeaponEnchantNames = {
    [1] = "Windfury",
    [2] = "Flametongue",
    [3] = "Frostbrand",
    [4] = "Rockbiter",
}

ShamanPower.WeaponEnchantShortNames = {
    [1] = "WF",
    [2] = "FT",
    [3] = "FB",
    [4] = "RB",
}

-- Map enchant IDs (from GetWeaponEnchantInfo) to imbue type index
-- This allows us to identify what imbue is currently active on a weapon
ShamanPower.EnchantIDToImbue = {
    -- Windfury Weapon (all ranks)
    [283] = 1, [284] = 1, [525] = 1, [1669] = 1, [2636] = 1,
    [3785] = 1, [3786] = 1, [3787] = 1, [7569] = 1,
    -- Flametongue Weapon (all ranks)
    [3] = 2, [4] = 2, [5] = 2, [523] = 2, [1665] = 2, [1666] = 2,
    [2634] = 2, [3779] = 2, [3780] = 2, [3781] = 2, [7567] = 2,
    -- Frostbrand Weapon (all ranks)
    [2] = 3, [12] = 3, [524] = 3, [1667] = 3, [1668] = 3, [2635] = 3,
    [3782] = 3, [3783] = 3, [3784] = 3, [7566] = 3,
    -- Rockbiter Weapon (all ranks)
    [1] = 4, [6] = 4, [29] = 4, [503] = 4, [504] = 4, [683] = 4,
    [1663] = 4, [1664] = 4, [2632] = 4, [2633] = 4, [3018] = 4, [7568] = 4,
}

-- (3.0.9.22) a weapon's temporary enchant (has, its enchant ID from GetWeaponEnchantInfo) is a shaman imbue: a
-- weightstone or an oil alone on the weapon is not (the read hands one over when no imbue is there). One the game
-- hides (a fight on WoW: Forever), or with no ID, counts as before.
function ShamanPower:EnchantIsImbue(has, id)
    if issecretvalue and (issecretvalue(has) or issecretvalue(id)) then return true end
    if not has then return false end
    if id == nil then return true end
    return self.EnchantIDToImbue[id] ~= nil
end

-- Combined imbue definitions for dual wield
-- These are virtual "spells" that cast one imbue on main hand, another on off hand
ShamanPower.CombinedImbues = {
    [1] = {main = 1, off = 2, name = "WF / FT", shortName = "WF+FT"},  -- Windfury MH, Flametongue OH
    [2] = {main = 1, off = 3, name = "WF / FB", shortName = "WF+FB"},  -- Windfury MH, Frostbrand OH
    [3] = {main = 2, off = 2, name = "FT / FT", shortName = "FT+FT"},  -- Flametongue both hands
}

-- ============================================================================
-- ICONS
-- ============================================================================

-- Element icons (for column headers)
ShamanPower.ElementIcons = {
    [1] = "Interface\\Icons\\Spell_Nature_EarthElemental_Totem",     -- Earth
    [2] = "Interface\\Icons\\Spell_Fire_SealOfFire",                 -- Fire
    [3] = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",      -- Water
    [4] = "Interface\\Icons\\Spell_Nature_InvisibilityTotem",        -- Air
}

-- Totem icons by element
ShamanPower.TotemIcons = {
    [1] = {  -- Earth
        [1] = "Interface\\Icons\\Spell_Nature_EarthBindTotem",       -- Strength of Earth
        [2] = "Interface\\Icons\\Spell_Nature_StoneSkinTotem",       -- Stoneskin
        [3] = "Interface\\Icons\\Spell_Nature_TremorTotem",          -- Tremor
        [4] = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02", -- Earthbind
        [5] = "Interface\\Icons\\Spell_Nature_StoneClawTotem",       -- Stoneclaw
        [6] = "Interface\\Icons\\Spell_Nature_EarthElemental_Totem", -- Earth Elemental
    },
    [2] = {  -- Fire
        [1] = "Interface\\Icons\\Spell_Fire_TotemOfWrath",           -- Totem of Wrath
        [2] = "Interface\\Icons\\Spell_Fire_SearingTotem",           -- Searing
        [3] = "Interface\\Icons\\Spell_Fire_SelfDestruct",           -- Magma
        [4] = "Interface\\Icons\\Spell_Fire_SealOfFire",             -- Fire Nova
        [5] = "Interface\\Icons\\Spell_Nature_GuardianWard",         -- Flametongue
        [6] = "Interface\\Icons\\Spell_FrostResistanceTotem_01",     -- Frost Resistance
        [7] = "Interface\\Icons\\Spell_Fire_Elemental_Totem",        -- Fire Elemental
    },
    [3] = {  -- Water
        [1] = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",       -- Mana Spring
        [2] = "Interface\\Icons\\INV_Spear_04",                      -- Healing Stream
        [3] = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",  -- Mana Tide
        [4] = "Interface\\Icons\\Spell_Nature_PoisonCleansingTotem", -- Poison Cleansing
        [5] = "Interface\\Icons\\Spell_Nature_DiseaseCleansingTotem",-- Disease Cleansing
        [6] = "Interface\\Icons\\Spell_FireResistanceTotem_01",      -- Fire Resistance
    },
    [4] = {  -- Air
        [1] = "Interface\\Icons\\Spell_Nature_Windfury",             -- Windfury
        [2] = "Interface\\Icons\\Spell_Nature_InvisibilityTotem",    -- Grace of Air
        [3] = "Interface\\Icons\\Spell_Nature_SlowingTotem",         -- Wrath of Air
        [4] = "Interface\\Icons\\Spell_Nature_Brilliance",           -- Tranquil Air
        [5] = "Interface\\Icons\\Spell_Nature_GroundingTotem",       -- Grounding
        [6] = "Interface\\Icons\\Spell_Nature_NatureResistanceTotem",-- Nature Resistance
        [7] = "Interface\\Icons\\Spell_Nature_EarthBind",            -- Windwall
        [8] = "Interface\\Icons\\Spell_Nature_RemoveCurse",          -- Sentry
    },
}

-- Weapon enchant icons
ShamanPower.WeaponIcons = {
    [1] = "Interface\\Icons\\Spell_Nature_Cyclone",                  -- Windfury
    [2] = "Interface\\Icons\\Spell_Fire_FlameTounge",                -- Flametongue
    [3] = "Interface\\Icons\\Spell_Frost_FrostBrand",                -- Frostbrand
    [4] = "Interface\\Icons\\Spell_Nature_RockBiter",                -- Rockbiter
}

-- ============================================================================
-- UI LAYOUTS
-- ab = mini totem bar button, dh = drag handle
-- ============================================================================

-- Helper to create player button positions

ShamanPower.Layouts = {
    ["Vertical"] = {
        -- Vertical layout - buttons stack down, players expand right
        ab = {x = 0, y = -4},
        dh = {x = 0, y = -6},
    },
    ["Horizontal"] = {
        -- Horizontal layout - buttons go right, players expand down
        ab = {x = 4, y = 0},
        dh = {x = 6, y = 0},
    },
    ["VerticalLeft"] = {
        -- Vertical Left layout - same as Vertical but flyouts expand to the left
        ab = {x = 0, y = -4},
        dh = {x = 0, y = -6},
    },
    ["Square"] = {
        -- (3.0.9.20, mockup A121) Square (2 x 2): the totems two by two; placed as Horizontal (rows of buttons)
        ab = {x = 4, y = 0},
        dh = {x = 6, y = 0},
    },
}

-- ============================================================================
-- RECOMMENDED ASSIGNMENTS (auto-assign presets)
-- ============================================================================

-- Default totem recommendations by group composition
ShamanPower.DefaultAssignments = {
    -- For melee groups (warriors, rogues, etc.)
    melee = {
        [1] = 1,  -- Strength of Earth
        [2] = 2,  -- Searing Totem (or ToW if Elemental)
        [3] = 1,  -- Mana Spring
        [4] = 1,  -- Windfury
    },
    -- For caster groups (mages, warlocks, etc.)
    caster = {
        [1] = 1,  -- Strength of Earth (or Stoneskin)
        [2] = 1,  -- Totem of Wrath (if available)
        [3] = 1,  -- Mana Spring
        [4] = 3,  -- Wrath of Air
    },
    -- For healer groups
    healer = {
        [1] = 2,  -- Stoneskin
        [2] = 5,  -- Flametongue
        [3] = 1,  -- Mana Spring
        [4] = 3,  -- Wrath of Air
    },
}

-- ============================================================================
-- SKINS (UI appearance)
-- ============================================================================

ShamanPower.Skins = {
    ["None"] = "",
    ["Banto"] = "Interface\\AddOns\\ShamanPower\\Skins\\Banto",
    ["Glaze"] = "Interface\\AddOns\\ShamanPower\\Skins\\Glaze",
    ["Gloss"] = "Interface\\AddOns\\ShamanPower\\Skins\\Gloss",
    ["Healbot"] = "Interface\\AddOns\\ShamanPower\\Skins\\HealBot",
    ["oCB"] = "Interface\\AddOns\\ShamanPower\\Skins\\oCB",
    ["Smooth"] = "Interface\\AddOns\\ShamanPower\\Skins\\smooth",
}

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

-- Get totem spell ID by element and index
function ShamanPower:GetTotemSpell(element, totemIndex)
    local elementTotems = self.Totems[element]
    if elementTotems and elementTotems[totemIndex] then
        return elementTotems[totemIndex]
    end
    return nil
end

-- Get totem name by element and index
function ShamanPower:GetTotemName(element, totemIndex)
    local names = self.TotemNames[element]
    if names and names[totemIndex] then
        local id = self:GetTotemSpell(element, totemIndex)
        if SPCompat.HasTotemCastAliases(id) then return SPCompat.TotemCastName(id, names[totemIndex]) end
        return SPCompat.SpellLabel(id, names[totemIndex])
    end
    return "Unknown"
end

-- Get totem icon by element and index
function ShamanPower:GetTotemIcon(element, totemIndex)
    local icons = self.TotemIcons[element]
    if icons and icons[totemIndex] then
        return icons[totemIndex]
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Check if a totem requires a talent
function ShamanPower:TotemRequiresTalent(spellID)
    return self.TalentTotems[spellID] ~= nil
end

-- Get talent requirement for a totem
function ShamanPower:GetTotemTalentRequirement(spellID)
    return self.TalentTotems[spellID]
end

-- Mainline source tables are sparse: #list can stop before later valid slots.
-- Keep the legacy bound on Classic, including the non-element fallback.
function ShamanPower:GetTotemIndexLimit(element)
    local names = self.TotemNames and self.TotemNames[element]
    if not SPCompat.FOREVER or not names then
        return names and #names or 8
    end
    local highest = 0
    for index in pairs(names) do
        if type(index) == "number" and index > highest then highest = index end
    end
    return highest
end

-- Totems holds the same Earth/Fire/Water/Air tables, so these removals also
-- update every per-element alias. SpellExists retains allow-listed spells
-- such as name-encrypted Tranquil Air. Saved assignment indexes stay intact.
if SPCompat.FOREVER and SPCompat and SPCompat.SpellExists then
    for element, list in pairs(ShamanPower.Totems) do
        for index, spellID in pairs(list) do
            if not SPCompat.SpellExists(spellID) then
                list[index] = nil
                local names = ShamanPower.TotemNames[element]
                if names then names[index] = nil end
                -- A stale saved loadout must not draw the removed spell's icon.
                local icons = ShamanPower.TotemIcons[element]
                if icons then icons[index] = nil end
            end
        end
    end
end

-- Every totem's length in seconds, by spell ID (each rank has its own), read from
-- WoW: Forever's own spell data (build 1.60.1.70009). Combat hides totem durations
-- from addons there, so the shadow totem model starts from this instead of guessing:
-- a totem killed early reads as "destroyed" even on its very first drop. A length
-- read from the game while it is readable (db.char.totemDurations) still wins, in
-- case a talent changes one. Classic clients never consult it.
ShamanPower.TotemBaseDurations = {
    [425874] = 10,          -- Decoy Totem
    [8170] = 120,           -- Disease Cleansing Totem
    [2484] = 45,            -- Earthbind Totem
    [8184] = 300,           -- Fire Resistance Totem
    [10537] = 300,          -- Fire Resistance Totem
    [10538] = 300,          -- Fire Resistance Totem
    [8227] = 300,           -- Flametongue Totem
    [8249] = 300,           -- Flametongue Totem
    [10526] = 300,          -- Flametongue Totem
    [16387] = 300,          -- Flametongue Totem
    [8181] = 300,           -- Frost Resistance Totem
    [10478] = 300,          -- Frost Resistance Totem
    [10479] = 300,          -- Frost Resistance Totem
    [8835] = 300,           -- Grace of Air Totem
    [10627] = 300,          -- Grace of Air Totem
    [25359] = 300,          -- Grace of Air Totem
    [8177] = 45,            -- Grounding Totem
    [5394] = 300,           -- Healing Stream Totem
    [6375] = 300,           -- Healing Stream Totem
    [6377] = 300,           -- Healing Stream Totem
    [10462] = 300,          -- Healing Stream Totem
    [10463] = 300,          -- Healing Stream Totem
    [8190] = 20,            -- Magma Totem
    [10585] = 20,           -- Magma Totem
    [10586] = 20,           -- Magma Totem
    [10587] = 20,           -- Magma Totem
    [5675] = 300,           -- Mana Spring Totem
    [10495] = 300,          -- Mana Spring Totem
    [10496] = 300,          -- Mana Spring Totem
    [10497] = 300,          -- Mana Spring Totem
    [16190] = 13,           -- Mana Tide Totem
    [17354] = 13,           -- Mana Tide Totem
    [17359] = 13,           -- Mana Tide Totem
    [1325256] = 13,         -- Mana Tide Totem (rank 4, WoW: Forever)
    [10595] = 300,          -- Nature Resistance Totem
    [10600] = 300,          -- Nature Resistance Totem
    [10601] = 300,          -- Nature Resistance Totem
    [8166] = 300,           -- Poison Cleansing Totem
    [3599] = 30,            -- Searing Totem
    [6363] = 35,            -- Searing Totem
    [6364] = 40,            -- Searing Totem
    [6365] = 45,            -- Searing Totem
    [10437] = 50,           -- Searing Totem
    [10438] = 55,           -- Searing Totem
    [6495] = 300,           -- Sentry Totem
    [5730] = 15,            -- Stoneclaw Totem
    [6390] = 15,            -- Stoneclaw Totem
    [6391] = 15,            -- Stoneclaw Totem
    [6392] = 15,            -- Stoneclaw Totem
    [10427] = 15,           -- Stoneclaw Totem
    [10428] = 15,           -- Stoneclaw Totem
    [8071] = 300,           -- Stoneskin Totem
    [8154] = 300,           -- Stoneskin Totem
    [8155] = 300,           -- Stoneskin Totem
    [10406] = 300,          -- Stoneskin Totem
    [10407] = 300,          -- Stoneskin Totem
    [10408] = 300,          -- Stoneskin Totem
    [8075] = 300,           -- Strength of Earth Totem
    [8160] = 300,           -- Strength of Earth Totem
    [8161] = 300,           -- Strength of Earth Totem
    [10442] = 300,          -- Strength of Earth Totem
    [25361] = 300,          -- Strength of Earth Totem
    [8143] = 300,           -- Tremor Totem
    [8512] = 300,           -- Windfury Totem
    [10613] = 300,          -- Windfury Totem
    [10614] = 300,          -- Windfury Totem
    [15107] = 300,          -- Windwall Totem
    [15111] = 300,          -- Windwall Totem
    [15112] = 300,          -- Windwall Totem
}
