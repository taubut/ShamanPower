-- ShamanPower_Config :: Wizard
-- First-time setup. A large, self-contained screen: pick your spec, then walk
-- the features that matter to it, each showing its REAL frame live inside the
-- wizard (via ShamanPowerPreview) with sample data. Ends in a forced reload so
-- everything is rebuilt cleanly from the profile.

local ADDON, ns = ...
local Core = ns.Core
local SP = ShamanPower
-- Mocks read options through OPT() so the Quick Setup preview can point them
-- at a decoded preset profile instead of the live one.
local function OPT() return SP.Wizard.optOverride or SP.opt end
if not SP or not Core then return end

-- Preferred size; Build() shrinks it to fit small screens.
local WIZ_W, WIZ_H = 1180, 760
local RAIL_W = 210
local HEADER_H = 64
local FOOTER_H = 56
-- The header's wordmark lockup (D32): the settings sidebar's 46 px of totem graphic
-- beside its 19 pt wordmark, scaled to this 16 pt title; the title starts after it
local LOGO_W, TITLE_X = 39, 66

SP.Wizard = SP.Wizard or {}
local wiz            -- the frame
local state = { role = nil, step = 1, steps = {} }
local RenderStep   -- defined further down; forward-declared so earlier code (positioning) can call it
local LooksLikeExistingUser   -- defined near the login hook; used by Open()

-- Conditional sweep rows change only after a click. Keep the user's scroll spot.
local function RefreshSweepRows()
	if not (wiz and wiz:IsShown()) then return end
	local offset = wiz.sweepScroll and wiz.sweepScroll:GetVerticalScroll() or 0
	RenderStep()
	if wiz.sweepScroll then wiz.sweepScroll:SetVerticalScroll(offset) end
end

local function PaintVerticalSweep(gray, icon, size, amount, style, direction)
	local fromTop = SP:SweepGrayFromTop(style, direction)
	if gray._spSweepTop ~= fromTop then
		gray._spSweepTop = fromTop
		gray:ClearAllPoints()
		if fromTop then
			gray:SetPoint("TOPLEFT", icon, "TOPLEFT"); gray:SetPoint("TOPRIGHT", icon, "TOPRIGHT")
		else
			gray:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT"); gray:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT")
		end
	end
	gray:SetHeight(math.max(0.5, size * amount))
	if fromTop then gray:SetTexCoord(0.08, 0.92, 0.08, 0.08 + 0.84 * amount)
	else gray:SetTexCoord(0.08, 0.92, 0.92 - 0.84 * amount, 0.92) end
	gray:Show()
end

-- ---------------------------------------------------------------------------
-- Enable bindings: get/set for each feature's on/off, reused from the options.
-- ---------------------------------------------------------------------------
local function notify()
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end
local function safecall(fn) if SP[fn] then pcall(SP[fn], SP) end end

-- Tremor's pulse for the mocks: the real bar's own table (3 s, 4 on WoW: Forever).
function SP.Wizard.TremorPulse()
	local t = SP.PulsingTotems and SP.PulsingTotems.Tremor
	return t and t.interval or 3
end

-- The mocks' Fire totem: Totem of Wrath where the client has it (TBC), else
-- Searing Totem (WoW: Forever has no Totem of Wrath).
function SP.Wizard.FireMockIcon()
	if SPCompat and SPCompat.SpellExists and not SPCompat.SpellExists(30706) then
		return "Interface\\Icons\\Spell_Fire_SearingTotem"
	end
	return "Interface\\Icons\\Spell_Fire_TotemOfWrath"
end

local BIND = {
	coverage = {
		get = function() return SP.opt.coverage and SP.opt.coverage.enabled or false end,
		set = function(v) SP.opt.coverage = SP.opt.coverage or {}; SP.opt.coverage.enabled = v; safecall("RebuildCoverage"); safecall("UpdatePartyRangeDots"); notify()
			if SP.coverageDemoActive then SP:CoverageDemo(true) end; if SP.Wizard._coverageFit then SP.Wizard._coverageFit() end
			-- the step's options are greyed out while Coverage is off: redraw them
			if ns.Widgets and SP.Wizard._coverageCard then ns.Widgets:RefreshAll(SP.Wizard._coverageCard) end end,
	},
	estracker = {
		get = function() return SP.opt.esTracker and SP.opt.esTracker.enabled end,
		set = function(v) SP.opt.esTracker = SP.opt.esTracker or {}; SP.opt.esTracker.enabled = v
			if SP.SetESTrackerEnabled then pcall(SP.SetESTrackerEnabled, SP, v) end; notify() end,
	},
	playershield = {
		-- (3.0.8: Lightning and Water Shield each have their own switch: this sets both)
		get = function() local t = SP.opt.shieldChargeDisplay; return t and (t.showLS ~= false or t.showWS ~= false) or false end,
		set = function(v) SP.opt.shieldChargeDisplay = SP.opt.shieldChargeDisplay or {}; local t = SP.opt.shieldChargeDisplay; t.showLS, t.showWS = v, v; safecall("UpdateShieldChargeDisplays"); notify()
			if SP.shieldChargesDemoActive then SP:ShieldChargesDemo(true) end; if SP.Wizard._shieldFit then SP.Wizard._shieldFit() end end,
	},
	earthshieldcharge = {
		get = function() return SP.opt.shieldChargeDisplay and SP.opt.shieldChargeDisplay.showEarthShield ~= false end,
		set = function(v) SP.opt.shieldChargeDisplay = SP.opt.shieldChargeDisplay or {}; SP.opt.shieldChargeDisplay.showEarthShield = v; safecall("UpdateShieldChargeDisplays"); notify()
			if SP.shieldChargesDemoActive then SP:ShieldChargesDemo(true) end; if SP.Wizard._shieldFit then SP.Wizard._shieldFit() end end,
	},
	twisting = {
		get = function() return SP.opt.enableTotemTwisting end,
		set = function(v)
			SP.opt.enableTotemTwisting = v
			-- the load reads the player's twist state from the assignments table: keep it in step
			ShamanPower_TwistAssignments = ShamanPower_TwistAssignments or {}
			if SP.player then ShamanPower_TwistAssignments[SP.player] = v end
			if SP.SendMessage and SP.player then pcall(SP.SendMessage, SP, "TWIST " .. SP.player .. " " .. (v and "1" or "0")) end
			safecall("UpdateMiniTotemBar"); safecall("UpdateSPMacros")
			if v then safecall("SetupTwistTimer") else safecall("HideTwistTimer") end
			notify()
			if ns.Widgets and SP.Wizard._twistCard then ns.Widgets:RefreshAll(SP.Wizard._twistCard) end
		end,
	},
	reactive = {
		get = function() return ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.enabled ~= false end,
		set = function(v) ShamanPower_ReactiveTotems = ShamanPower_ReactiveTotems or {}; ShamanPower_ReactiveTotems.enabled = v; safecall("UpdateReactiveTotems"); notify()
			if ns.Widgets and SP.Wizard._reactiveCard then ns.Widgets:RefreshAll(SP.Wizard._reactiveCard) end end,
	},
	readyreminders = {
		get = function() return ShamanPower_ReadyReminders and ShamanPower_ReadyReminders.enabled ~= false end,
		set = function(v) ShamanPower_ReadyReminders = ShamanPower_ReadyReminders or {}; ShamanPower_ReadyReminders.enabled = v; safecall("UpdateReadyReminders"); notify()
			if ns.Widgets and SP.Wizard._readyCard then ns.Widgets:RefreshAll(SP.Wizard._readyCard) end; RefreshSweepRows() end,
	},
	targettracker = {
		get = function() return SP.TT_Enabled and SP:TT_Enabled() or false end,
		set = function(v) if SP.TT_SetEnabled then SP:TT_SetEnabled(v and true or false) end; notify()
			if ns.Widgets and SP.Wizard._ttCard then ns.Widgets:RefreshAll(SP.Wizard._ttCard) end end,
	},
	tremor = {
		get = function() return ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.enabled ~= false end,
		set = function(v) ShamanPowerTremorReminderDB = ShamanPowerTremorReminderDB or {}; ShamanPowerTremorReminderDB.enabled = v; safecall("UpdateTremorReminderAppearance"); notify()
			if ns.Widgets and SP.Wizard._tremorCard then ns.Widgets:RefreshAll(SP.Wizard._tremorCard) end end,
	},
	expiring = {
		get = function() return ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.enabled ~= false end,
		set = function(v) ShamanPowerExpiringAlertsDB = ShamanPowerExpiringAlertsDB or {}; ShamanPowerExpiringAlertsDB.enabled = v; notify()
			safecall("UpdateShieldSounds")
			if ns.Widgets and SP.Wizard._expiringCard then ns.Widgets:RefreshAll(SP.Wizard._expiringCard) end end,
	},
	partybuff = {
		get = function() return SP.opt.rangeCounter and SP.opt.rangeCounter.enabled end,
		set = function(v) SP.opt.rangeCounter = SP.opt.rangeCounter or {}; SP.opt.rangeCounter.enabled = v; safecall("UpdatePartyRangeDots"); notify() end,
	},
	totemplates = {
		get = function() return SP.opt.totemPlates and SP.opt.totemPlates.enabled end,
		set = function(v) SP:EnsureProfileTable("totemPlates"); SP.opt.totemPlates.enabled = v; safecall("ToggleTotemPlates"); notify()
			if SP.totemPlatesDemoActive then SP:TotemPlatesDemo(true) end
			if ns.Widgets and SP.Wizard._platesCard then ns.Widgets:RefreshAll(SP.Wizard._platesCard) end end,
	},
	totembar = {
		get = function() return SP.opt.miniBar and SP.opt.miniBar.autobutton and true or false end,
		set = function(v)
			SP:EnsureProfileTable("miniBar"); SP.opt.miniBar.autobutton = v
			if not v and SP.opt.cooldownBarLocked then SP.opt.cooldownBarLocked = nil; safecall("UpdateCooldownBarPosition") end
			safecall("UpdateLayout"); safecall("UpdateRoster"); notify()
		end,
	},
	cdprogress = {
		get = function() return SP.opt.cdbarShowProgressBars ~= false end,
		set = function(v) SP.opt.cdbarShowProgressBars = v; safecall("UpdateCooldownBarProgressBars"); safecall("UpdateCooldownBar"); notify() end,
	},
	cdsweep = {
		get = function() return SP.opt.cdbarShowColorSweep ~= false end,
		set = function(v) SP.opt.cdbarShowColorSweep = v; safecall("UpdateCooldownBar"); notify()
			RefreshSweepRows() end,
	},
	cdtext = {
		get = function() return SP.opt.cdbarShowCDText ~= false end,
		set = function(v) SP.opt.cdbarShowCDText = v; safecall("UpdateCooldownBar"); notify() end,
	},
}

-- Switch the totem bar layout the way the options page does: keep the bar's
-- on-screen position, and do not touch it in combat.
local function SetTotemBarLayout(val)
	if InCombatLockdown() then return end
	if SP.opt.cdbarLayout == nil then SP.opt.cdbarLayout = SP.opt.layout end
	local autoBtn = SP.autoButton
	local ox, oy
	if autoBtn and autoBtn:IsShown() then ox, oy = autoBtn:GetCenter() end
	SP.opt.layout = val
	safecall("UpdateLayout"); safecall("UpdateRoster")
	-- (a bar with no saved spot has just been put back on its default one)
	if ox and oy and autoBtn and SP.Header and (not SP.TotemBarRecord or SP:TotemBarRecord()) then
		local nx, ny = autoBtn:GetCenter()
		local frame = _G["ShamanPowerFrame"]
		if nx and ny and frame then
			local point, rel, relPoint, x, y = frame:GetPoint()
			if point and x and y then
				frame:ClearAllPoints(); frame:SetPoint(point, rel, relPoint, x + (ox - nx), y + (oy - ny))
				if SP.SaveFramePosition then pcall(SP.SaveFramePosition, SP, frame) end
			end
		end
	end
	safecall("UpdateCooldownBar")
end
local LAYOUT_VALUES = function() return { Horizontal = "Horizontal", Vertical = "Vertical (flyouts right)", VerticalLeft = "Vertical (flyouts left)" } end
local LAYOUT_ORDER  = function() return { "Horizontal", "Vertical", "VerticalLeft" } end

-- ---------------------------------------------------------------------------
-- Per-spec defaults, applied the moment a spec is picked. Everything here can
-- still be changed on the steps that follow; this only sets the starting point.
-- ---------------------------------------------------------------------------
function SP.Wizard.ApplyRoleDefaults(role)
	if role == "nonshaman" then
		SP:EnsureProfileTable("rangeTracker"); SP.opt.rangeTracker.hideBorder = true; safecall("UpdateSPRangeBorder")
		SP.opt.raidCDButtonHideFrame = true; safecall("UpdateCallerButtonFrameStyle")
		notify()
		return
	end
	SP.Wizard.ApplySpecPicks(role)
	-- Clean look by default: both bars run across, and no black panel / border
	-- behind any frame. Each step still has Layout and a "Show frame" / "Show
	-- border" toggle to change it.
	if not InCombatLockdown() then
		SP.opt.layout = "Horizontal"; SP.opt.cdbarLayout = "Horizontal"
		safecall("UpdateLayout"); safecall("UpdateCooldownBarLayout"); safecall("UpdateCooldownBar")
	end
	SP.opt.hideTotemBarFrame = true;                 safecall("UpdateTotemBarFrame")
	SP.opt.hideCooldownBarFrame = true;              safecall("UpdateCooldownBarFrame")
	SP.opt.raidCDButtonHideFrame = true;             safecall("UpdateCallerButtonFrameStyle")
	SP.opt.esTracker.hideBorder = true;              safecall("UpdateESTrackerBorder")
	SP:EnsureProfileTable("rangeTracker");           SP.opt.rangeTracker.hideBorder = true; safecall("UpdateSPRangeBorder")
	SP.opt.rangeCounter = SP.opt.rangeCounter or {}; SP.opt.rangeCounter.hideFrame = true; safecall("UpdateRangeCounterFrameStyle")
	ShamanPower_ReactiveTotems = ShamanPower_ReactiveTotems or {}
	ShamanPower_ReactiveTotems.hideBackground = true; safecall("UpdateReactiveTotemAppearance")
	notify()
end

-- The spec-specific part only (no look changes), so it can sit on top of a preset:
-- Earth Shield, twisting, the cooldown bar's talent spells, Ready Reminders.
function SP.Wizard.ApplySpecPicks(role)
	local resto, enh, ele = role == "restoration", role == "enhancement", role == "elemental"
	-- Earth Shield is Resto-only: tracker and the Earth Shield charge number.
	-- Where the spell has no acquisition path, leave both off for every spec.
	local hasES = not SP.ESTrackerUnavailable
	SP:EnsureProfileTable("esTracker");           SP.opt.esTracker.enabled = resto and hasES
	SP:EnsureProfileTable("shieldChargeDisplay"); SP.opt.shieldChargeDisplay.showLS, SP.opt.shieldChargeDisplay.showWS = true, true
	SP.opt.shieldChargeDisplay.showEarthShield = resto and hasES
	-- Twisting: on by default for Enhancement only.
	if SP.opt.enableTotemTwisting ~= enh then
		SP.opt.enableTotemTwisting = enh
		ShamanPower_TwistAssignments = ShamanPower_TwistAssignments or {}
		if SP.player then ShamanPower_TwistAssignments[SP.player] = enh end
		if SP.SendMessage and SP.player then pcall(SP.SendMessage, SP, "TWIST " .. SP.player .. " " .. (enh and "1" or "0")) end
		safecall("UpdateMiniTotemBar"); safecall("UpdateSPMacros")
		if enh then safecall("SetupTwistTimer") else safecall("HideTwistTimer") end
	end
	-- Cooldown bar: spec talents only where they exist (the bar also hides unknown spells).
	SP.opt.cdbarShowNS = resto; SP.opt.cdbarShowManaTide = resto
	SP.opt.cdbarShowRiptide = resto   -- WoW: Forever (3.0.9.21)
	SP.opt.cdbarShowShamanisticRage = enh
	SP.opt.cdbarShowRageOfTheFarseer = enh   -- WoW: Forever Enhancement capstone
	SP.opt.cdbarShowElementalMastery = ele
	-- WoW: Forever: Ready Reminders follow the spec's talents (read from the client's
	-- trait tree). Elemental Mastery is Elemental's 31-point talent again since the 10-15
	-- patch (build 70425), Lightning Mastery since the November 2 notes, which also took
	-- Lava Burst out of the game. Fire Nova and Earthbind stay opt-in (AoE / PvP).
	if SPCompat.FOREVER then
		ShamanPower_ReadyReminders = ShamanPower_ReadyReminders or {}
		ShamanPower_ReadyReminders.spells = ShamanPower_ReadyReminders.spells or {}
		local rr = ShamanPower_ReadyReminders.spells
		rr.riptide, rr.manatide, rr.ns = resto, resto, resto
		rr.stormstrike, rr.farseer = enh, enh
		rr.elemastery = ele
		rr.earthshock = true                             -- the interrupt, for every spec
		rr.flameshock, rr.frostshock = not resto, not resto
		safecall("UpdateReadyReminders")
	end
	if SP.SetESTrackerEnabled and SP.opt.esTracker then pcall(SP.SetESTrackerEnabled, SP, SP.opt.esTracker.enabled) end
	safecall("UpdateShieldChargeDisplays")
	if not InCombatLockdown() then safecall("RecreateCooldownBar") end
	notify()
end

-- ---------------------------------------------------------------------------
-- Steps. roles = which specs see the step. previewKey = which module frame to
-- borrow into the preview panel (nil = a drawn mock or none).
-- ---------------------------------------------------------------------------
local ALL = { restoration = true, enhancement = true, elemental = true }                   -- shaman specs
local EVERYONE = { restoration = true, enhancement = true, elemental = true, nonshaman = true }
local IS_SHAMAN = select(2, UnitClass("player")) == "SHAMAN"

-- Which raid cooldowns this client can call, for the texts below: WoW: Forever
-- has neither Bloodlust / Heroism nor Drums of Battle, so only Mana Tide is
-- named (and mocked) there.
local function HasBL() return not (SPCompat and SPCompat.HasBloodlust) or SPCompat.HasBloodlust() end
local function HasDrums() return not (SPCompat and SPCompat.HasDrums) or SPCompat.HasDrums() end
local function RaidCDNames(blName, conj)
	if SPCompat and SPCompat.RaidCooldownNames then return SPCompat.RaidCooldownNames(blName, conj) end
	return (blName or "Bloodlust / Heroism") .. ", Mana Tide " .. (conj or "and") .. " Drums of Battle"
end

local STEPS = {
	-- the look (Appearance > Themes): new installs only; anyone else keeps the look
	-- they have and is shown the themes once in the What's New card instead
	{ id = "look", title = "Pick your look", roles = ALL, build = "BuildLookStep",
	  -- new installs; "/sp setup look" shows it on any setup (to try it: nothing is reset)
	  when = function() return (state.freshInstall or SP.Wizard.showLookStep) and SP.SetThemeGlobal ~= nil and SP.ThemeGlobal ~= nil end,
	  desc = "Choose the colors of ShamanPower's bars, panels and effects. This changes how they look, not what they do.",
	  bullets = {
	    "Hover a look to see it in the preview; click one to use it. Standard is how ShamanPower has always looked.",
	    "Change it any time, or change any single part of it, in |cff3FA9F5Settings > Appearance > Themes|r.",
	  } },
	{ id = "forever", title = "WoW: Forever", roles = ALL, build = "BuildForeverStep",   -- shaman-only content; the Raid Cooldowns step covers what a non-shaman needs
	  when = function() return SPCompat.FOREVER end,
	  desc = "Welcome to WoW: Forever. Some spells are not available here, and a few features work differently.",
	  bullets = {
	    "Not in this game: Earth Shield, Bloodlust / Heroism, Drums of Battle, Totem of Wrath, Wrath of Air, Fire Nova Totem and the Elementals. Their settings and previews are hidden.",
	    "Timers, party dots, alerts and cooldown numbers work in combat. Some sounds can only start out of combat.",
	    "Blizzard's own totem bar is a style choice here, and its three totem sets stay in step with your assignments and loadouts.",
	  } },
	{ id = "totembar", title = "Totem Bar", roles = ALL, build = "BuildTotemBarStep",
	  desc = "Choose a Totem Bar style. Hover a card to see it in the preview, then click one to use it and watch it drop, run down and expire.",
	  bullets = {
	    "|cffffd100Normal|r: assigned totems stay put; a different dropped totem pops up above its slot.",
	    "|cffffd100TotemTimers Style|r: the dropped totem becomes the big icon, assigned shrinks to the corner.",
	    "|cffffd100Dynamic|r: the bar is simply whatever you last dropped. Great for PvP.",
	    "|cffffd100Single Totem|r: the button shows the totem you dropped, but a click always drops your assigned one, and it goes back to it the moment the dropped totem is gone. Also great for PvP.",
	    "|cffffd100Compact|r: no icons - each slot is a colored line that drains with the totem and refills with each pulse.",
	    "|cffffd100Dropped Totems|r: only the totems you have down, centered as a group, each with its bar, time and pulse. No flyouts, no clicks; your keybinds still cast.",
	    { "|cffffd100Grid|r: all your totems in rows, together or in a separate group for each element.",
	      when = function() return SP.SetGridStyle ~= nil end },
	    { "|cffffd100Show every totem in rows|r (under the cards, with any style but Grid): each element's totems also in a row of their own that you place anywhere.",
	      when = function() return SP.SetTotemRows ~= nil end },
	    { "|cffffd100Blizzard's Totem Bar|r: keep the game's own bar and get ShamanPower's timers, bars and dots on its slots. Its flyouts open only from the little arrow above each slot, one click before you can pick a totem.",
	      when = function() return SP.HasTotemBar and SP:HasTotemBar() end },
	    { "|cff3FA9F5ShamanPower's own bar: just hover.|r By default, hovering any totem opens its flyout, in combat too, with no arrow to click (Totem Bar > Clicks can change that). Left-click drops that totem, right-click makes it the assigned one.",
	      when = function() return SP.HasTotemBar and SP:HasTotemBar() end },
	    { "By default, hover any totem for its flyout (Totem Bar > Clicks can change that): left-click drops that totem, right-click makes it the assigned one.",
	      when = function() return not (SP.HasTotemBar and SP:HasTotemBar()) end },
	  },
	  toggles = { { label = "Show the totem bar", bind = "totembar" } } },
	{ id = "assign", title = "Assignments", roles = ALL, build = "BuildAssignStep",
	  desc = "See which totems each shaman in your group should drop. Only shamans with ShamanPower appear here.",
	  bullets = {
	    "Your row is always yours to set. The raid leader or an assistant can set everyone's - or a shaman can allow it with Free Assign.",
	    function() return "Left-click a totem or scroll for the next one. Right-click for the previous one. Set Twisting" .. (SP.ESTrackerUnavailable and "" or " and the Earth Shield target") .. " here too." end,
	    "Open it any time with /sp totems, the minimap icon, or the totem bar's handle.",
	  } },
	{ id = "totemsets", title = "Totem Sets", roles = ALL, build = "BuildTotemSetsStep",
	  when = function() return SP.HasTotemBar and SP:HasTotemBar() end,
	  desc = "Blizzard's totem bar has three sets: Call of the Elements at 20, Ancestors at 30 and Spirits at 40. ShamanPower keeps them in step with what you set here.",
	  bullets = {
	    "Call of the Elements always holds your assignments: change one here and the set changes; pick a totem on Blizzard's bar and the assignment follows.",
	    "Ancestors and Spirits each take a saved loadout (Loadouts > Loadouts: right-click a loadout, then Blizzard Totem Set). That loadout's bar button then casts the whole set in one press.",
	    "Drop All can cast the set instead of dropping four totems one after another.",
	  } },
	{ id = "durationbars", title = "Duration Bars", roles = ALL, build = "BuildDurationBarsStep",
	  desc = "How each totem shows its remaining time, cooldown and pulse timer.",
	  bullets = {
	    "The preview updates as you change these settings.",
	  } },
	{ id = "cooldownbar", title = "Cooldown Bar", roles = ALL, build = "BuildCooldownBarStep",
	  desc = "A separate bar that tracks your big cooldowns so you never lose one in a crowded action bar.",
	  bullets = {
	    "Each button shows a cooldown sweep, a colored progress bar and the time left.",
	    "Your shield shows its charges; Ankh shows how many you carry.",
	    "Choose which spells appear below - the preview updates as you click.",
	  },
	  toggles = {
	    { label = "Progress bars",      bind = "cdprogress" },
	    { label = "Cooldown sweep",     bind = "cdsweep" },
	    { label = "Show Time Left", bind = "cdtext" },
	  } },
	{ id = "effects", title = "Effects", roles = ALL, build = "BuildEffectsStep",
	  desc = "Short animations on your bars when something happens, so you notice it mid-fight. Every one is off until you turn it on.",
	  bullets = {
	    "Totem bar: a totem destroyed, a totem that ran out, and a totem about to run out.",
	    "Cooldown bar: a cooldown ready again, a weapon imbue gone, your shield gone.",
	    "Pick a style for each - shake, pop, flash or glow. The preview plays the ones you turn on.",
	  } },
	{ id = "estracker", title = "Earth Shield Tracker", roles = { restoration = true }, module = "ShamanPower_ESTracker", flag = "ESTrackerLoaded", build = "BuildESTrackerStep",
	  -- Skipped outright where Earth Shield has no acquisition path, rather than
	  -- shown with the generic "module did not start" note, which would be wrong.
	  when = function() return not SP.ESTrackerUnavailable end,
	  desc = "Every Earth Shield in your raid - not just yours - with who it is on, who cast it, and how many charges are left.",
	  bullets = {
	    "One icon per shield: target name inside, charges top-right, caster below in class color.",
	    "A shield vanishes the moment it drops off, so you can see who needs one back.",
	    "Grows and shrinks with the raid; drag it anywhere once setup is done.",
	  },
	  toggles = { { label = "Enable Earth Shield Tracker", bind = "estracker" } } },
	{ id = "shieldcharges", title = "Shield Charges", roles = ALL, module = "ShamanPower_ShieldCharges", flag = "ShieldChargesLoaded", build = "BuildShieldChargesStep",
	  desc = "Large numbers show your shield charges so you can refresh your shield before they run out.",
	  bullets = {
	    "Your Lightning / Water Shield charges - useful to every shaman.",
	    { "Earth Shield charges on your target - for Resto healing a tank.", roles = { restoration = true },
	      when = function() return not SP.ESTrackerUnavailable end },
	    "Numbers turn yellow, then red, as charges drop.",
	  },
	  toggles = {
	    { label = "Player Shield charges", bind = "playershield" },
	    { label = "Earth Shield charges", bind = "earthshieldcharge", roles = { restoration = true } },
	  } },
	{ id = "twisting", title = "Totem Twisting", roles = ALL, build = "BuildTwistingStep",
	  when = function() return not SP.NoTotemTwisting end,   -- WoW: Forever cannot twist
	  desc = "Keep the Windfury buff on your melee all the time by alternating Windfury with a second air totem.",
	  bullets = {
	    "Drop Windfury, then your twist totem; the Air slot shows what to cast next.",
	    "A countdown on the icon shows how long the Windfury buff has left - white, then yellow, then red.",
	    "Optional sound when it is time to re-drop Windfury. On by default for Enhancement.",
	  },
	  toggles = { { label = "Enable Totem Twisting", bind = "twisting" } } },
	{ id = "raidcd", title = "Raid Cooldowns", roles = EVERYONE,
	  descNonShaman = function() return "As raid leader or assistant you can call for your shamans' " .. RaidCDNames() .. " with one press - the shaman gets an alert they cannot miss." end,
	  bulletsNonShaman = {
	    "Assign which shaman does what in Settings > Group Tools > Raid Cooldowns.",
	    "Your buttons appear only when you are allowed to call, or a shaman gives you control.",
	    "Try it: press a button in the preview to see what the shaman sees.",
	  }, module = "ShamanPower_RaidCooldowns", flag = "RaidCooldownsLoaded", build = "BuildRaidCDStep",
	  desc = function() return "Call for " .. RaidCDNames() .. " with one press. The whole raid is told, and the assigned player gets an alert they can't miss." end,
	  bullets = {
	    "Assign who does what in Settings > Group Tools > Raid Cooldowns (raid leader or assistant).",
	    "Call buttons appear only for people allowed to call. You can give control to anyone.",
	    "Try it: press a button in the preview to see what the assigned player sees.",
	  } },
	{ id = "reactive", title = "Reactive Totems", roles = ALL, module = "ShamanPower_ReactiveTotems", flag = "ReactiveTotemsLoaded", build = "BuildReactiveStep",
	  desc = function()   -- on WoW: Forever the Fear alert is yours only
	    if SPCompat.FOREVER then return "Big on-screen alerts the instant you get feared, or someone in your group gets poisoned or diseased - telling you which totem fixes it." end
	    return "Big on-screen alerts the instant someone in your group gets feared, poisoned or diseased - telling you which totem fixes it."
	  end,
	  bullets = {
	    "Tremor for fear and charm, Poison Cleansing for poison, Disease Cleansing for disease.",
	    "Shows who has it and what it is; goes away when it is cleared or the totem is already down.",
	    "Each alert can be dragged to its own spot later.",
	  },
	  toggles = { { label = "Enable Reactive Totems", bind = "reactive" } } },
	{ id = "readyreminders", title = "Ready Reminders", roles = ALL, module = "ShamanPower_ReadyReminders", flag = "ReadyRemindersLoaded", build = "BuildReadyRemindersStep",
	  desc = "Place an icon for each spell anywhere you like. It appears when the spell comes off cooldown: Earth Shock, Stormstrike, Riptide and more.",
	  bullets = {
	    "Only when ready: the icon shows up when you can press the spell and vanishes while it recharges.",
	    "Only while on cooldown: the icon shows with a countdown while the spell recharges and vanishes when ready.",
	    "Always: the icon stays put, dimmed with a countdown, and lights up when ready.",
	    "Pick the spells below; icons only appear for spells you know.",
	  },
	  toggles = { { label = "Enable Ready Reminders", bind = "readyreminders" } } },
	{ id = "targettracker", title = "Target Tracker", roles = ALL, module = "ShamanPower_TargetTracker", flag = "TargetTrackerLoaded", build = "BuildTargetTrackerStep",
	  desc = "Your Flame Shock, Frost Shock and Stormstrike on your target, where you want them, and a Purge reminder when your target has a Magic buff you can remove.",
	  bullets = {
	    "Each of your debuffs on your target, with the time it has left.",
	    "Warn When It's Missing grays a shock out while it is not on your target.",
	    "Purge lights up while your target has a Magic buff you can remove.",
	    "Rules can turn any part on or off in a place or against a boss: Settings > Alerts & Reminders > Target Tracker.",
	  },
	  toggles = { { label = "Enable Target Tracker", bind = "targettracker" } } },
	{ id = "tremor", title = "Tremor Reminder", roles = ALL, module = "ShamanPower_TremorReminder", flag = "TremorReminderLoaded", build = "BuildTremorStep",
	  desc = "A heads-up to drop Tremor Totem the moment you target a mob that is known to fear - before anyone in your group gets feared.",
	  bullets = {
	    "Built-in list of hundreds of fear-casting dungeon and raid mobs; add your own.",
	    "Goes away as soon as your Tremor Totem is down.",
	    "Icon, text or both, with an optional glow and sound.",
	  },
	  toggles = { { label = "Enable Tremor Reminder", bind = "tremor" } } },
	{ id = "expiring", title = "Expiring Alerts", roles = ALL, module = "ShamanPower_ExpiringAlerts", flag = "ExpiringAlertsLoaded", build = "BuildExpiringStep",
	  desc = "Alerts like scrolling combat text when a shield runs out, a totem is destroyed or expires, or a weapon imbue fades.",
	  bullets = {
	    function() return (SP.ESTrackerUnavailable and "Lightning / Water Shield, " or "Lightning / Water Shield, Earth Shield on your target, ") .. "totems destroyed or expired, main- and off-hand imbues." end,
	    "Choose the look, animation and sound for each kind of alert.",
	  },
	  toggles = { { label = "Enable Expiring Alerts", bind = "expiring" } } },
	{ id = "partybuff", title = "Party Buff Tracker", roles = ALL, module = "ShamanPower_PartyRange", flag = "PartyRangeLoaded", build = "BuildPartyBuffStep",
	  desc = "Shows, right on your totem bar, which party members your totems are actually reaching.",
	  bullets = {
	    "A corner dot for each party member: class color when they have your totem's buff, red when they don't.",
	    "Or a number: how many of them the totem reaches. Or both.",
	    "Party Buff Tracker is about YOUR totems. Totem Range Tracker (later) is about other shamans' totems reaching you.",
	  } },
	{ id = "coverage", title = "Totem Coverage", roles = ALL, module = "ShamanPower_PartyRange", flag = "PartyRangeLoaded", build = "BuildCoverageStep",
	  when = function() return SP.CoverageAvailable and SP:CoverageAvailable() or false end,
	  desc = "See which party members are out of range of each of your totems.",
	  bullets = {
	    "Each totem has party members' names underneath: class color when they have the buff, red when they don't.",
	    "Works in combat and in dungeons.",
	    "Once everyone is in range of a totem, it drops out of the list (you can turn that off). Pick which totems it watches in Settings.",
	  },
	  toggles = { { label = "Enable Totem Coverage", bind = "coverage" } } },
	{ id = "wfcompanion", title = "Windfury Companion", roles = EVERYONE,
	  -- WeakAuras is not a thing on Mainline-family clients (retail, WoW: Forever): the step does not exist there
	  when = function() return not SPCompat.FOREVER end,
	  descNonShaman = "The game never shows Windfury Totem's weapon buff on other players, so your shaman's addon cannot see that you have it. A tiny WeakAura on YOUR side fixes that.",
	  bulletsNonShaman = {
	    "Import it into WeakAuras once. Nothing to configure.",
	    "Only matters if you are melee (warrior, rogue, paladin). Casters can skip this step.",
	  }, build = "BuildWFCompanionStep",
	  desc = "The game never shows Windfury Totem's weapon buff on other players, so ShamanPower cannot see who has it. A tiny WeakAura on your melee fixes that.",
	  bullets = {
	    "Melee who run it quietly tell your addon they have Windfury.",
	    "Your Air slot then counts them and shows whether each is in range.",
	  } },
	{ id = "range", title = "Totem Range", roles = EVERYONE,
	  descNonShaman = "See whether you are in range of your shaman's totems. A green, red or gray border shows each totem's status. It's the main reason a non-shaman runs ShamanPower.",
	  bulletsNonShaman = {
	    "Pick the totems you care about: green in range, red out of range, gray when nobody has it down.",
	    "Shows up automatically whenever there is a shaman in your group.",
	  }, module = "ShamanPower_SPRange", flag = "SPRangeLoaded", build = "BuildRangeStep",
	  desc = "See whether you are in range of other shamans' totems. A green, red or gray border shows each totem's status.",
	  bullets = {
	    "Tracks the totems you pick: green in range, red out of range, gray when nobody has it down.",
	    "Shows up automatically whenever there is a shaman in your group.",
	    "The opposite of Party Buff Tracker, which is about YOUR totems reaching THEM.",
	  } },
	{ id = "totemplates", title = "Totem Plates", roles = EVERYONE, module = "ShamanPower_TotemPlates", flag = "TotemPlatesLoaded", build = "BuildTotemPlatesStep",
	  desc = "Replaces the tiny nameplate on a totem with a big icon, so you can see exactly which totem that is - and kill the right one.",
	  bullets = {
	    "Red border for enemy totems, green for friendly. Optional name under the icon.",
	    "Pulsing totems get a countdown to their next tick: text, bar, or swipe.",
	    -- WoW: Forever hides which totem is which on instanced maps (enemy totems too)
	    (SPCompat and SPCompat.FOREVER)
	      and "|cffFFB000Inside dungeons and raids the game hides which totem is which|r, so no icons show there, enemy or friendly: you see WoW's own nameplates instead."
	      or "|cffFFB000Friendly totems do NOT show inside dungeons or raids|r (the game hides those nameplates there). Enemy totems work everywhere.",
	    "Friendly totems (yours too) need WoW's friendly nameplates turned on (Shift+V) to get an icon.",
	  },
	  toggles = { { label = "Enable Totem Plates", bind = "totemplates" } } },
	{ id = "position", title = "Position", roles = EVERYONE,
	  descNonShaman = "Put Totem Range Tracker where you want it.",
	  bulletsNonShaman = {
	    "Setup steps aside. Drag the tracker, then click Done.",
	    "The caller buttons can be dragged any time they are on screen.",
	  }, build = "BuildPositionStep",
	  desc = "Move your bars, trackers and alerts wherever you like.",
	  bullets = {
	    "The setup window hides while you drag things into place.",
	    "Click below to unlock everything and position it.",
	    "You can always move things later from Settings.",
	  } },

}

local function VisibleSteps()
	local out = { { id = "role", title = IS_SHAMAN and "Your Spec" or "Welcome" } }
	if not state.role then return out end
	for _, s in ipairs(STEPS) do
		if s.roles[state.role] and (not s.when or s.when()) then out[#out + 1] = s end
	end
	out[#out + 1] = { id = "finish", title = "Finish" }
	return out
end

-- Each step wears the element of the settings group its feature lives in (the
-- sidebar groups, SP.Brand.groupElement: General = Air, Bars = Earth, Group Tools =
-- Water, Alerts & Reminders = Fire, Other = logo blue). Steps with no settings page
-- of their own (Your Spec, WoW: Forever, Position, Finish) are Air.
local STEP_GROUP = {
	look = "General",   -- Appearance > Themes
	totembar = "Bars", totemsets = "Bars", durationbars = "Bars", cooldownbar = "Bars",
	effects = "Bars", twisting = "Bars",
	assign = "Group Tools",   -- the Totem Assignments window
	estracker = "Group Tools", raidcd = "Group Tools", partybuff = "Group Tools",
	coverage = "Group Tools", range = "Group Tools",
	shieldcharges = "Alerts & Reminders", reactive = "Alerts & Reminders", readyreminders = "Alerts & Reminders",
	tremor = "Alerts & Reminders", expiring = "Alerts & Reminders",
	totemplates = "Other",
	wfcompanion = "More",   -- its page is not in the sidebar's map: it sits under More, in logo blue
}
local function StepElement(s)
	local group = s and STEP_GROUP[s.id]
	if not group then return "air" end
	local map = SP.Brand and SP.Brand.groupElement
	return map and map[group] or "spirit"
end
-- {r, g, b} 0-1 (SP.Brand's own table: read it, never write into it). Without the
-- brand file (a new file the game only sees after a restart) today's accent blue.
local ACCENT = { Core:Color("accent") }
local function ElementColor(key)
	local els = SP.Brand and SP.Brand.elements
	if not els then return ACCENT end
	return els[key] or els.spirit
end

-- The step's element on the window (D32b "lit by the element"): the header band's
-- light (26% over the band's navy), the content's faint light (11% over contentBg)
-- and the title's underline. The rail's lit row, the step's switches and its
-- slider fills take it as they are drawn. The lights stay at full strength: the
-- tour's own panels do not fade with Background Opacity either.
local function PaintStepElement(key)
	local ec = ElementColor(key)
	wiz.bandLight:SetVertexColor(Core:Mix(ec, "bandLight", 0.26))
	wiz.contentLight:SetVertexColor(Core:Mix(ec, "contentBg", 0.11))
	wiz.underline:SetColorTexture(ec[1], ec[2], ec[3])
	wiz._element = key
end

-- The on / off switch: the tiny totem switch (D32 C2) in the element; without the
-- brand file, the pill it replaced (accent on, `off` off), with the same SetChecked.
local function PillSetChecked(b, on)
	b.pillTrack:SetColorTexture(Core:ColorIf(on, "accent", "off"))
	b.pillKnob:ClearAllPoints()
	if on then
		b.pillKnob:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	else
		b.pillKnob:SetPoint("LEFT", b, "LEFT", 3, 0)
	end
end
local function MakeSwitch(parent, element)
	if SP.CreateTotemSwitch then return SP:CreateTotemSwitch(parent, { element = element }) end
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(38, 18)
	b.pillTrack = b:CreateTexture(nil, "BACKGROUND"); b.pillTrack:SetAllPoints(b)
	Core:MakeBorder(b, "border")
	b.pillKnob = b:CreateTexture(nil, "OVERLAY")
	b.pillKnob:SetSize(12, 12); b.pillKnob:SetColorTexture(0.95, 0.96, 0.98, 1)
	b.SetChecked = PillSetChecked
	return b
end

-- ===========================================================================
-- Frame construction
-- ===========================================================================
local function Build()
	if wiz then return wiz end
	wiz = CreateFrame("Frame", "ShamanPowerWizard", UIParent)
	-- Use the room the screen gives us (wider card = readable option rows),
	-- but never larger than the screen itself.
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	wiz:SetSize(math.max(900, math.min(WIZ_W, sw - 60)), math.max(600, math.min(WIZ_H, sh - 60)))
	wiz:SetPoint("CENTER")
	wiz:SetFrameStrata("FULLSCREEN_DIALOG")
	-- Not toplevel: the config kit's dropdown popup (level 20) and its
	-- click-away catcher (level 10) must stay above this frame.
	wiz:SetFrameLevel(1)
	wiz:EnableMouse(true)
	wiz:Hide()
	Core:SolidTex(wiz, "windowBg", "BACKGROUND")
	local W, H = wiz:GetWidth(), wiz:GetHeight()

	-- Dim the world behind it.
	local shade = CreateFrame("Frame", nil, wiz)
	shade:SetPoint("TOPLEFT", UIParent); shade:SetPoint("BOTTOMRIGHT", UIParent)
	shade:SetFrameStrata("FULLSCREEN")
	local st = shade:CreateTexture(nil, "BACKGROUND"); st:SetAllPoints(shade); st:SetColorTexture(0, 0, 0, 0.55)
	wiz.shade = shade

	-- Header: the settings window's band (D32b) at its own height and navy: a soft
	-- light warmed by the step's element, a 1 px edge along its bottom, and the
	-- wordmark lockup (the brand kit's totem graphic beside the name, as in the
	-- settings sidebar) with the step counter under the name
	local header = CreateFrame("Frame", nil, wiz)
	header:SetPoint("TOPLEFT", wiz, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", wiz, "TOPRIGHT", 0, 0)
	header:SetHeight(HEADER_H)
	Core:SolidTex(header, "sidebarBg", "BACKGROUND")
	wiz.bandLight = Core:Light(header, W, HEADER_H, 0.12, 0, 1.2)
	wiz.bandLight:SetVertexColor(Core:Color("bandLight"))
	local bandEdge = header:CreateTexture(nil, "BORDER")
	bandEdge:SetHeight(1)
	bandEdge:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
	bandEdge:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
	bandEdge:SetColorTexture(Core:Color("border"))
	-- (no brand file: no graphic, and the title where it always was)
	local titleX = 20
	if SP.CreateTotemGraphic then
		local logo = SP:CreateTotemGraphic(header)
		logo:SetGraphicHeight(LOGO_W * 682 / 650)
		logo:SetPoint("TOPLEFT", header, "TOPLEFT", 20, -12)
		titleX = TITLE_X
	end
	local brand = header:CreateFontString(nil, "OVERLAY")
	brand:SetFontObject(Core.fonts.brand)
	brand:SetPoint("LEFT", header, "TOPLEFT", titleX, -24)
	brand:SetText("|cff3FA9F5Shaman|r|cffFFFFFFPower Setup|r")
	local stepTitle = header:CreateFontString(nil, "OVERLAY")
	stepTitle:SetFontObject(Core.fonts.tiny)
	stepTitle:SetPoint("TOPLEFT", brand, "BOTTOMLEFT", 1, -3)
	wiz.stepTitle = stepTitle
	-- a short underline under the title in the step's element, as under a settings page's title
	local underline = header:CreateTexture(nil, "ARTWORK")
	underline:SetSize(44, 3)
	underline:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", titleX, 0)
	wiz.underline = underline

	-- Left rail (step list), like the settings sidebar: a 1 px edge on its right.
	-- Its rows never draw past it (a long list on a short screen is cut, not laid
	-- over the footer).
	local rail = CreateFrame("Frame", nil, wiz)
	rail:SetPoint("TOPLEFT", wiz, "TOPLEFT", 0, -HEADER_H)
	rail:SetPoint("BOTTOMLEFT", wiz, "BOTTOMLEFT", 0, FOOTER_H)
	rail:SetWidth(RAIL_W)
	rail:SetClipsChildren(true)
	Core:SolidTex(rail, "sidebarBg", "BACKGROUND")
	local railEdge = rail:CreateTexture(nil, "BORDER")
	railEdge:SetWidth(1)
	railEdge:SetPoint("TOPRIGHT", rail, "TOPRIGHT", 0, 0)
	railEdge:SetPoint("BOTTOMRIGHT", rail, "BOTTOMRIGHT", 0, 0)
	railEdge:SetColorTexture(Core:Color("border"))
	wiz.rail, wiz.railRows = rail, {}

	-- Content: lit faintly by the step's element from its top left (RenderStep fits
	-- the light to the step: the welcome page has no rail)
	local content = CreateFrame("Frame", nil, wiz)
	content:SetPoint("TOPLEFT", rail, "TOPRIGHT", 0, 0)
	content:SetPoint("BOTTOMRIGHT", wiz, "BOTTOMRIGHT", 0, FOOTER_H)
	Core:SolidTex(content, "contentBg", "BACKGROUND")
	wiz.contentLight = Core:Light(content, W - RAIL_W, H - HEADER_H - FOOTER_H, 0.05, 0, 1)
	wiz.contentLight:SetVertexColor(Core:Color("contentBg"))
	wiz.content = content

	-- Footer: its rule is the footer's top line, just under the rail and the content
	-- (on their bottom line it sat under them and never showed)
	local footRule = wiz:CreateTexture(nil, "ARTWORK")
	footRule:SetHeight(1)
	footRule:SetPoint("TOPLEFT", wiz, "BOTTOMLEFT", 0, FOOTER_H)
	footRule:SetPoint("TOPRIGHT", wiz, "BOTTOMRIGHT", 0, FOOTER_H)
	footRule:SetColorTexture(Core:Color("border"))

	local back = Core:MakeButton(wiz, "Back", 90, false)
	back:SetPoint("BOTTOMLEFT", wiz, "BOTTOMLEFT", 16, 14)
	back:SetScript("OnClick", function() SP.Wizard:Go(state.step - 1) end)
	wiz.back = back

	local next = Core:MakeButton(wiz, "Next", 120, true)
	next:SetPoint("BOTTOMRIGHT", wiz, "BOTTOMRIGHT", -16, 14)
	next:SetScript("OnClick", function() SP.Wizard:NextOrFinish() end)
	wiz.next = next

	local skip = Core:MakeButton(wiz, "Skip Setup", 100, false)
	skip:SetPoint("BOTTOM", wiz, "BOTTOM", 0, 14)
	skip:SetScript("OnClick", function() SP.Wizard:Close(true) end)
	wiz.skip = skip

	-- The window's edge (the settings window's soft 1.5 px `border`) and the four
	-- elements along its top edge (D32b), over everything
	local edge = CreateFrame("Frame", nil, wiz)
	edge:SetAllPoints(wiz)
	edge:SetFrameLevel(wiz:GetFrameLevel() + 14)
	Core:MakeBorder(edge, "border", 1.5)
	if SP.CreateElementStripe then
		local stripe = SP:CreateElementStripe(wiz)
		stripe:SetPoint("TOPLEFT", wiz, "TOPLEFT", 0, 0)
		stripe:SetPoint("TOPRIGHT", wiz, "TOPRIGHT", 0, 0)
		stripe:SetFrameLevel(wiz:GetFrameLevel() + 15)
	end

	wiz:SetScript("OnHide", function() SP:RestoreAllPreviews() end)
	return wiz
end

-- ===========================================================================
-- Rail + content rendering
-- ===========================================================================
local pageWidgets = {}
local function ClearContent()
	SP.Wizard._shieldFit = nil
	SP.Wizard._twistCard = nil
	SP.Wizard._reactiveCard = nil
	SP.Wizard._tremorCard = nil
	SP.Wizard._expiringCard = nil
	SP.Wizard._platesCard = nil
	SP:RestoreAllPreviews()
	if ns.Widgets then
		ns.Widgets:HidePopup()
		for _, w in ipairs(pageWidgets) do
			ns.Widgets:ReleaseAll(w)
			if w.body then ns.Widgets:ReleaseAll(w.body) end
		end
	end
	for _, w in ipairs(pageWidgets) do w:Hide(); w:SetParent(nil) end
	wipe(pageWidgets)
end
local function track(w) pageWidgets[#pageWidgets + 1] = w; return w end

-- The step list, like the settings sidebar (D32b): the current step's row lit in
-- the step's element (28% over rowHover, fading out to the right) with a 3 px
-- element bar at its left edge; a done step shows a tick. The rows are made once
-- and reused. Every step always shows: a row is 30 tall, less when the list would
-- not fit (a short screen: UI Scale 1.0 on a 768 high screen leaves a 588 rail for
-- up to 21 steps, so 27 each; the smallest tour still gives 22, room for the text).
local function RenderRail(steps, element)
	local ec = ElementColor(element)
	local litR, litG, litB = Core:Mix(ec, "rowHover", 0.28)
	local hovR, hovG, hovB = Core:Color("rowHover")
	local rows = wiz.railRows
	-- the rail's height from the window's own (set once, when it is built), as its
	-- anchors make it; read back, it can be 0 before the first layout
	local railH = wiz:GetHeight() - HEADER_H - FOOTER_H
	local pitch = math.min(30, math.floor((railH - 10) / math.max(1, #steps)))
	local y = 10
	for i, s in ipairs(steps) do
		local row = rows[i]
		if not row then
			row = CreateFrame("Frame", nil, wiz.rail)
			row:SetSize(RAIL_W - 1, 30)   -- clear of the rail's edge
			row.lit = row:CreateTexture(nil, "BACKGROUND", nil, 1)
			row.lit:SetAllPoints(row)
			row.lit:SetColorTexture(1, 1, 1, 1)
			row.bar = row:CreateTexture(nil, "ARTWORK")
			row.bar:SetWidth(3)
			row.bar:SetPoint("TOPLEFT"); row.bar:SetPoint("BOTTOMLEFT")
			row.num = row:CreateFontString(nil, "OVERLAY")
			row.num:SetFontObject(Core.fonts.tiny)
			row.num:SetPoint("LEFT", row, "LEFT", 16, 0)
			row.text = row:CreateFontString(nil, "OVERLAY")
			row.text:SetPoint("LEFT", row.num, "RIGHT", 8, 0)
			rows[i] = row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", wiz.rail, "TOPLEFT", 0, -y)
		row:SetHeight(pitch)
		local on = (i == state.step)
		local done = (i < state.step)
		row.lit:SetShown(on)
		row.bar:SetShown(on)
		if on then
			Core:Gradient(row.lit, "HORIZONTAL", litR, litG, litB, 1, hovR, hovG, hovB, 1)
			row.bar:SetColorTexture(ec[1], ec[2], ec[3])
			row.text:SetFontObject(Core.fonts.navOn)
			row.text:SetTextColor(Core:Color("text"))
		else
			row.text:SetFontObject(Core.fonts.nav)
			row.text:SetTextColor(Core:Color("textDim"))
		end
		row.num:SetText(done and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t" or tostring(i))
		row.text:SetText(s.title)
		row:Show()
		y = y + pitch
	end
	for i = #steps + 1, #rows do rows[i]:Hide() end
end

-- A framed preview panel on the right of the content; returns the inner box.
-- A framed, CLIPPED preview panel on the right; nothing drawn inside can spill
-- outside the box. Returns the inner container to render into.
local function PreviewPanel(parent)
	local box = track(CreateFrame("Frame", nil, parent))
	box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -26, -26)
	box:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -26, 26)
	box:SetWidth((parent:GetWidth() - 52) * 0.50)
	Core:SolidTex(box, "windowBg", "BACKGROUND")
	Core:MakeBorder(box, "border", 1.5)   -- the soft edge of the settings window's preview pane (D32b)
	local cap = track(box:CreateFontString(nil, "OVERLAY"))
	cap:SetFontObject(Core.fonts.tiny)
	cap:SetPoint("TOP", box, "TOP", 0, -9)
	cap:SetText("|cff5A6678LIVE PREVIEW|r")
	-- Inner clip region below the caption.
	local inner = track(CreateFrame("Frame", nil, box))
	inner:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -26)
	inner:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -8, 8)
	inner:SetClipsChildren(true)
	box.inner = inner
	return box
end

-- A left card holding the step's title, description and controls, so controls
-- never float in empty space.
local function LeftCard(parent)
	local card = track(CreateFrame("Frame", nil, parent))
	card:SetPoint("TOPLEFT", parent, "TOPLEFT", 26, -26)
	card:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 26, 26)
	card:SetWidth((parent:GetWidth() - 52) * 0.46)
	Core:SolidTex(card, "rowBg", "BACKGROUND")
	Core:MakeBorder(card, "borderSoft")
	-- Scrollable body: steps with many controls scroll instead of overflowing.
	local scroll = CreateFrame("ScrollFrame", nil, card)
	scroll:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -2)
	scroll:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -14, 2)
	local body = CreateFrame("Frame", nil, scroll)
	body:SetSize(card:GetWidth() - 14, 10)
	scroll:SetScrollChild(body)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local maxS = math.max(0, body:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(maxS, self:GetVerticalScroll() - delta * 40)))
	end)
	Core:AttachScrollbar(scroll, body, { offset = -6 })
	card.scroll, card.body = scroll, body
	return card
end

-- Size the scroll body to its content (measured after layout settles).
local function FitCardBody(card, minH)
	local body, scroll = card.body, card.scroll
	local function measure()
		if not body:IsShown() or not body:GetTop() then return end
		local top, bottom = body:GetTop(), body:GetTop()
		local function take(r)
			if r and r.GetBottom and r:IsShown() then
				local b = r:GetBottom()
				if b and b < bottom then bottom = b end
			end
		end
		for _, c in ipairs({ body:GetChildren() }) do take(c) end
		for _, r in ipairs({ body:GetRegions() }) do take(r) end
		local h = math.max(minH or 0, (top - bottom) + 24, scroll:GetHeight())
		body:SetHeight(h)
	end
	C_Timer.After(0, measure); C_Timer.After(0.1, measure)
end

-- A step's own on / off: the tiny totem switch (D32 C2) in the step's element,
-- its label beside it. Only the switch takes the click, as before.
local function ToggleRow(parent, y, label, bind, element)
	local row = track(CreateFrame("Frame", nil, parent))
	row:SetSize(parent:GetWidth() - 36, 28)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, -y)
	local tr = MakeSwitch(row, element)
	tr:SetPoint("LEFT", row, "LEFT", 0, 0)
	local b = BIND[bind]
	local function paint() tr:SetChecked(b and b.get()) end
	tr:SetScript("OnClick", function() if b then b.set(not b.get()); paint() end end)
	paint()
	local lbl = row:CreateFontString(nil, "OVERLAY")
	lbl:SetFontObject(Core.fonts.row); lbl:SetPoint("LEFT", tr, "RIGHT", 10, 0)
	lbl:SetText(label)
	return row
end

function SP.Wizard.BuildTotemBarStep(card, inner, y)
	-- assigned = what is on the bar; active = a different totem you dropped.
	local ELE = {
		{ n = "Earth", r = 0.72, g = 0.52, b = 0.32, dur = 9,  gap = 2.5, off = 0.0,
		  icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem", active = "Interface\\Icons\\Spell_Nature_StoneClawTotem" },
		{ n = "Fire",  r = 1.00, g = 0.36, b = 0.22, dur = 7,  gap = 2.0, off = 3.1,
		  icon = SP.Wizard.FireMockIcon(),
		  -- Fire Nova Totem is not on WoW: Forever; its icon gives way to Magma there
		  active = (SPCompat and SPCompat.SpellExists and not SPCompat.SpellExists(1535)) and "Interface\\Icons\\Spell_Fire_SelfDestruct" or "Interface\\Icons\\Spell_Fire_SealOfFire" },
		{ n = "Water", r = 0.42, g = 0.58, b = 1.00, dur = 11, gap = 2.5, off = 6.4,
		  icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem", active = "Interface\\Icons\\Spell_Frost_SummonWaterElemental" },
		{ n = "Air",   r = 0.86, g = 0.88, b = 0.98, dur = 8,  gap = 2.0, off = 1.7,
		  icon = "Interface\\Icons\\Spell_Nature_Windfury",     active = "Interface\\Icons\\Spell_Nature_InvisibilityTotem" },
	}
	-- The styles come from the shared list (ShamanPowerStyles.lua) and the
	-- captions from Styles.lua, so the tour, the settings window and the
	-- what's-new card describe each one with the same words. is() reads the
	-- options the mock is drawn from, so a preset preview names its own style.
	local STYLES = {}
	if SP.TotemBarStyleList then
		for _, st in ipairs(SP:TotemBarStyleList()) do
			local key = st.key
			STYLES[#STYLES + 1] = { key = key, label = st.label,
				caption = ns.StyleCaptions and ns.StyleCaptions[key] or "",
				is = function() return SP:GetTotemBarStyle(OPT()) == key end }
		end
	end
	local SIZE, GAP, STEP = 46, 12, 58
	local bar = CreateFrame("Frame", nil, inner)
	bar:SetSize(4 * STEP - GAP, SIZE * 2 + 30); bar:SetPoint("CENTER", inner, "CENTER", 0, 8)
	-- Grid style shows the settings pane's grid mock instead of the bar
	local gridHost
	if ns.PaneBuilders and ns.PaneBuilders.BuildGridMock then
		-- centred and sized to the grid mock itself (below), never filling the panel:
		-- the settings pane fits its mocks by their width, and a host as wide as
		-- the pane would make that fit shrink the pane a little on every pass
		gridHost = CreateFrame("Frame", nil, inner); gridHost:SetPoint("CENTER", inner, "CENTER", 0, 0); gridHost:SetSize(1, 1); gridHost:Hide()
		pcall(ns.PaneBuilders.BuildGridMock, gridHost)
	end
	-- frame behind the bar (Hide Totem Bar Frame option)
	local frameBg = bar:CreateTexture(nil, "BACKGROUND", nil, -1); frameBg:SetPoint("TOPLEFT", bar, "TOPLEFT", -8, 8); frameBg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 8, -8); frameBg:SetColorTexture(0, 0, 0, 0.7)
	local frameBd = CreateFrame("Frame", nil, bar); frameBd:SetPoint("TOPLEFT", frameBg); frameBd:SetPoint("BOTTOMRIGHT", frameBg); Core:MakeBorder(frameBd, "border")
	local slots = {}
	for i, e in ipairs(ELE) do
		local slot = CreateFrame("Frame", nil, bar); slot:SetSize(SIZE, SIZE * 2 + 30)
		slot:SetPoint("LEFT", bar, "LEFT", (i - 1) * STEP, 0)
		-- Main button (the assigned totem slot). Sits at the bottom; in the
		-- single-row styles it is centered by moving the whole bar instead.
		local main = CreateFrame("Frame", nil, slot); main:SetSize(SIZE, SIZE); main:SetPoint("BOTTOM", slot, "BOTTOM", 0, 14)
		local mbg = main:CreateTexture(nil, "BACKGROUND"); mbg:SetAllPoints(main); mbg:SetColorTexture(0, 0, 0, 0.6)
		local mIcon = main:CreateTexture(nil, "ARTWORK"); mIcon:SetPoint("TOPLEFT", 2, -2); mIcon:SetPoint("BOTTOMRIGHT", -2, 2); mIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		if SP.ShapeIconTexture then SP:ShapeIconTexture(mIcon, mIcon, "totem"); SP:ShapeIconTexture(mbg, main, "totem") end   -- Totem Bar Icon Shape
		Core:MakeBorder(main, "border")
		local key = main:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(key, "labels", 9, "OUTLINE", "Fonts\\ARIALN.TTF"); key:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 2, 2); key:SetText("S-" .. i); key:SetTextColor(0.9, 0.9, 0.9)
		-- Assigned-totem corner badge.
		local inset = main:CreateTexture(nil, "OVERLAY"); inset:SetSize(18, 18); inset:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -2, 2); inset:SetTexCoord(0.08, 0.92, 0.08, 0.92); inset:SetTexture(e.icon)
		local insetBd = main:CreateTexture(nil, "OVERLAY"); insetBd:SetPoint("TOPLEFT", inset, -1, 1); insetBd:SetPoint("BOTTOMRIGHT", inset, 1, -1); insetBd:SetColorTexture(0, 0, 0, 0.9); insetBd:SetDrawLayer("OVERLAY", -1)
		-- Duration bar under the button (3px, element color), like the real bar.
		local dbg = main:CreateTexture(nil, "BACKGROUND"); dbg:SetHeight(3); dbg:SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -1); dbg:SetPoint("TOPRIGHT", main, "BOTTOMRIGHT", 0, -1); dbg:SetColorTexture(0, 0, 0, 0.6)
		local dbar = main:CreateTexture(nil, "ARTWORK"); dbar:SetHeight(3); dbar:SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -1); dbar:SetWidth(SIZE); SP:SetSPBarColor(dbar, "duration", e.r, e.g, e.b, 0.95)
		-- Active-totem overlay above the button (Normal style).
		local over = CreateFrame("Frame", nil, slot); over:SetSize(SIZE, SIZE); over:SetPoint("BOTTOM", main, "TOP", 0, 4)
		slot.main, slot.over = main, over
		local obg = over:CreateTexture(nil, "BACKGROUND"); obg:SetAllPoints(over); obg:SetColorTexture(0, 0, 0, 0.6)
		local oIcon = over:CreateTexture(nil, "ARTWORK"); oIcon:SetPoint("TOPLEFT", 2, -2); oIcon:SetPoint("BOTTOMRIGHT", -2, 2); oIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92); oIcon:SetTexture(e.active)
		if SP.ShapeIconTexture then SP:ShapeIconTexture(oIcon, oIcon, "totem"); SP:ShapeIconTexture(obg, over, "totem") end   -- Totem Bar Icon Shape
		Core:MakeBorder(over, "border")
		-- Blizzard's own button ring, shown for the Blizzard's-bar style in place of our border
		local ring = main:CreateTexture(nil, "OVERLAY", nil, 2); ring:SetTexture("Interface\\Buttons\\UI-Quickslot2"); ring:SetPoint("CENTER", main, "CENTER", 0, 0); ring:SetSize(SIZE * 1.7, SIZE * 1.7); ring:Hide()
		-- ...and the arrow tab above it: on Blizzard's bar a slot's flyout opens only
		-- from this arrow, clicked first. ShamanPower's own bar opens on hover.
		local arrow = main:CreateTexture(nil, "OVERLAY", nil, 3); arrow:Hide()
		local art = SP.FlyoutArrowArt
		if art and art.open[i] then
			local c = art.open[i]
			arrow:SetTexture(art.texture); arrow:SetTexCoord(c[1], c[2], c[3], c[4])
			arrow:SetSize(SIZE * art.w / 30, SIZE * art.h / 30)   -- Blizzard's tab is 28x18 on a 30px slot
			arrow:SetPoint("BOTTOM", main, "TOP", 0, 0)
		end
		slots[i] = { e = e, main = main, mIcon = mIcon, inset = inset, insetBd = insetBd, dbg = dbg, dbar = dbar, over = over, key = key, ring = ring, arrow = arrow, t = e.off, lastMode = nil }
		-- Appearance > Themes > Element-Colored Borders, as on the real bar (the preview is rebuilt on a theme change)
		local th = SP.opt and SP.opt.theme
		if type(th) == "table" and th.borders == true and SP.ThemeElement then
			local br, bgc, bb = SP:ThemeElement("tb.boxes", i)
			local function edge(p1, p2, x1, y1, x2, y2, w, h)
				local t = main:CreateTexture(nil, "OVERLAY", nil, -1)
				t:SetPoint(p1, mIcon, p1, x1, y1); t:SetPoint(p2, mIcon, p2, x2, y2)
				if w then t:SetWidth(w) else t:SetHeight(h) end
				t:SetColorTexture(br, bgc, bb, 1)
			end
			-- (3.0.9.26) Icon Border Sides, as the real bar: a side turned off is left out, and the left and right
			-- edges run on into that corner
			local function on(side) return not SP.ThemeBorderSideOn or SP:ThemeBorderSideOn(side) end
			local cT, cB = 0, 0
			if on(1) then cT = 2; edge("TOPLEFT", "TOPRIGHT", 0, 0, 0, 0, nil, 2) end
			if on(2) then cB = 2; edge("BOTTOMLEFT", "BOTTOMRIGHT", 0, 0, 0, 0, nil, 2) end
			if on(3) then edge("TOPLEFT", "BOTTOMLEFT", 0, -cT, 0, cB, 2, nil) end
			if on(4) then edge("TOPRIGHT", "BOTTOMRIGHT", 0, -cT, 0, cB, 2, nil) end
		end
	end
	-- Totem Rows (its switch, with an icon style): every element's totems in a row of their own, apart from the bar
	-- (two by two above it here; to its side on a vertical bar): plain totems, as the
	-- real rows (the bar shows what is down and assigned).
	local RS, RG, RT = 22, 3, 4                   -- a row's totem, the gap, the room under a row
	local RW = 4 * RS + 3 * RG                    -- a row's width
	local RM_H = 2 * (RS + RT) + 6 + 8            -- the rows above a horizontal bar, and the gap to it
	local rowsMock = CreateFrame("Frame", nil, bar); rowsMock:SetSize(1, 1); rowsMock:Hide()
	local rowsUI = {}
	for i, e in ipairs(ELE) do
		local row = CreateFrame("Frame", nil, rowsMock); row:SetSize(RW, RS + RT)
		local icons, seen = { e.icon, e.active }, { [e.icon] = true, [e.active] = true }
		local list = SP.TotemIcons and SP.TotemIcons[i] or {}
		for idx = 1, 12 do
			local tex = list[idx]
			if tex and not seen[tex] and #icons < 4 and (not SP.TotemExistsOnClient or SP:TotemExistsOnClient(i, idx)) then
				icons[#icons + 1] = tex; seen[tex] = true
			end
		end
		row.cells = {}
		for k = 1, 4 do
			local c = CreateFrame("Frame", nil, row); c:SetSize(RS, RS)
			c:SetPoint("TOPLEFT", row, "TOPLEFT", (k - 1) * (RS + RG), 0)
			local cbg = c:CreateTexture(nil, "BACKGROUND"); cbg:SetAllPoints(c); cbg:SetColorTexture(0, 0, 0, 0.6)
			local ic = c:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 1, -1); ic:SetPoint("BOTTOMRIGHT", -1, 1)
			ic:SetTexCoord(0.08, 0.92, 0.08, 0.92); ic:SetTexture(icons[k] or e.icon)
			c.edges = {}
			for n, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
				local t = c:CreateTexture(nil, "OVERLAY", nil, 4)
				if side == "TOP" or side == "BOTTOM" then
					t:SetPoint(side .. "LEFT", c, side .. "LEFT", -1, side == "TOP" and 1 or -1)
					t:SetPoint(side .. "RIGHT", c, side .. "RIGHT", 1, side == "TOP" and 1 or -1); t:SetHeight(2)
				else
					t:SetPoint("TOP" .. side, c, "TOP" .. side, side == "LEFT" and -1 or 1, 1)
					t:SetPoint("BOTTOM" .. side, c, "BOTTOM" .. side, side == "LEFT" and -1 or 1, -1); t:SetWidth(2)
				end
				t:Hide()
				c.edges[n] = t
			end
			row.cells[k] = c
		end
		rowsUI[i] = row
	end
	-- Effects tab: Earth plays Totem Destroyed, Fire Totem Expired, Water the expiring loop
	if SP.Wizard.effectsDemo and SP.Wizard.RunEffectsDemo then
		for i = 1, 4 do slots[i].main.icon = slots[i].mIcon; slots[i].main.spShapeKind = "totem" end   -- (Icon Shape: the totem bar's)
		slots[4].main.element = 4   -- (the Elemental look paints the reminder in Air's color)
		SP.Wizard.RunEffectsDemo(bar, {
			{ btn = slots[1].main, cap = "Destroyed", on = "totemCueDestroyed", style = "totemCueDestroyedStyle", def = "shake", kind = "destroyed", at = 0.3 },
			{ btn = slots[2].main, cap = "Expired", on = "totemCueExpired", style = "totemCueExpiredStyle", def = "pop", kind = "expired", at = 1.0 },
			{ btn = slots[3].main, cap = "Expiring", on = "totemCueExpiring", style = "totemCueExpiringStyle", def = "pulse", kind = "expiring", loop = true },
			-- Put Your Usual Totem Back (ShamanPowerUsualTotem.lua): Air asks for its usual totem
			{ btn = slots[4].main, cap = "Put back", on = "usualTotemReminder", style = "usualTotemStyle", def = "glow", kind = "usual", loop = true },
		})
	end
	local styleCap = inner:CreateFontString(nil, "OVERLAY"); styleCap:SetFontObject(Core.fonts.rowDim)
	styleCap:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); styleCap:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	styleCap:SetJustifyH("CENTER"); styleCap:SetWordWrap(true)

	-- A style card under the mouse previews its style without changing anything.
	local hoverKey
	local HOVER_MODE = { normal = "normal", totemtimers = "tt", single = "single", dynamic = "dynamic", compact = "compact", grid = "grid", blizzard = "blizzard", dropped = "dropped" }
	-- a profile written on Forever can carry the Blizzard-bar flag onto a client without that bar
	local blizzardStyle = SP.TotemBarStyle and SP:TotemBarStyle("blizzard") ~= nil
	local function mode()
		if hoverKey then return HOVER_MODE[hoverKey] or "normal" end
		if blizzardStyle and OPT().useBlizzardTotemBar then return "blizzard" end
		if OPT().gridStyle then return "grid" end
		if OPT().droppedTotems then return "dropped" end
		if OPT().compactStyle then return "compact" end
		if OPT().dynamicTotemMode then return "dynamic" end
		-- Single Totem shows the active totem without the assigned corner
		if OPT().activeTotemAsMain then return (OPT().activeAssignedCorner == false) and "single" or "tt" end
		return "normal"
	end

	-- Simulation: each slot drops a totem (different from the assigned one),
	-- it runs down, expires, and after a short gap is dropped again.
	-- Re-orient the mock for the chosen layout. Horizontal: overlay above the
	-- button. Vertical: overlay pops out on the flyout side.
	local lastLay, lastMode, lastRowsGo
	-- the tour plays Blizzard's flyout demo, which is taller than ours: that
	-- style's bar sits lower there so the flyout's top is not cut off
	local blizzDrop = SP.Wizard.previewOnly and 0 or 40
	local function relayout(lay, m)
		local vertical = (lay ~= "Horizontal")
		local side = (lay == "VerticalLeft") and -1 or 1
		local normal = (m == "normal")
		-- (Totem Rows' switch, drawn with the four icon styles)
		local rowsOn = OPT().totemRows == true and (m == "normal" or m == "tt" or m == "single" or m == "dynamic" or m == "dropped")
		local downRows = rowsOn and OPT().rowsGo == "down"
		-- vertical with rows: the bar's column on the left (Normal's dropped totem on its side of it), the rows to
		-- its right, never over it
		local colX = (vertical and normal and side < 0) and (SIZE + 4) or 0
		local rowsX = colX + SIZE + ((vertical and normal and side > 0) and (SIZE + 4) or 0) + 14
		local rowsW = downRows and (4 * (RS + 30)) or RW   -- (beside a vertical bar)
		-- room the rows take above a horizontal bar / beside a vertical one
		local rmH = downRows and (RW + 8) or RM_H
		rowsMock:SetShown(rowsOn)
		frameBg:ClearAllPoints()
		frameBg:SetPoint("TOPLEFT", bar, "TOPLEFT", -8, 8)   -- (horizontal rows sit under the bar, inside its box)
		frameBg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", rowsOn and vertical and (-(rowsW + 14) + 8) or 8, -8)
		if rowsOn then
			for i, row in ipairs(rowsUI) do
				row:ClearAllPoints()
				for k, c in ipairs(row.cells) do
					c:ClearAllPoints()
					if downRows then c:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -(k - 1) * (RS + RG))
					else c:SetPoint("TOPLEFT", row, "TOPLEFT", (k - 1) * (RS + RG), 0) end
				end
				if downRows then
					row:SetSize(RS + 28, RW)
					if vertical then row:SetPoint("TOPLEFT", bar, "TOPLEFT", rowsX + (i - 1) * (RS + 30), 0)
					else row:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", (i - 1) * (RS + 30), 0) end   -- under the bar
				else
					row:SetSize(RW, RS + RT)
					if vertical then
						row:SetPoint("TOPLEFT", bar, "TOPLEFT", rowsX, -(i - 1) * (RS + RT + 6))
					else
						local col, line = (i <= 2) and 0 or 1, (i - 1) % 2
						-- under the bar: the first line right below it, the second under that
						row:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", col == 0 and 0 or (4 * STEP - GAP - RW), (1 - line) * (RS + RT + 6))
					end
				end
			end
		end
		for i, s in ipairs(slots) do
			local slot, main, over = s.main:GetParent(), s.main, s.over
			slot:ClearAllPoints(); main:ClearAllPoints(); over:ClearAllPoints()
			if vertical then
				slot:SetSize(SIZE, SIZE + 14)
				if rowsOn then slot:SetPoint("TOPLEFT", bar, "TOPLEFT", colX, -(i - 1) * (SIZE + 14 + 8))
				else slot:SetPoint("TOP", bar, "TOP", 0, -(i - 1) * (SIZE + 14 + 8)) end
				main:SetPoint("TOP", slot, "TOP", 0, 0)
				over:SetPoint(side > 0 and "LEFT" or "RIGHT", main, side > 0 and "RIGHT" or "LEFT", side * 4, 0)
			else
				slot:SetSize(SIZE, normal and (SIZE * 2 + 30) or (SIZE + 14))
				if rowsOn then slot:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * STEP, 0)   -- (the rows below)
				else slot:SetPoint("LEFT", bar, "LEFT", (i - 1) * STEP, 0) end
				main:SetPoint("BOTTOM", slot, "BOTTOM", 0, 14)
				over:SetPoint("BOTTOM", main, "TOP", 0, 4)
			end
		end
		if vertical then bar:SetSize(rowsOn and (rowsX + rowsW) or (SIZE + (normal and (SIZE + 4) or 0)), 4 * (SIZE + 14 + 8) - 8)
		else
			-- the rows' room is above the bar in every style: Normal's own two rows of icons (the totem and the
			-- one that is down over it) stay whole under them
			local barH = normal and (SIZE * 2 + 30) or (SIZE + 14)
			bar:SetSize(math.max(4 * STEP - GAP, rowsOn and downRows and 4 * (RS + 30) or 0), barH + (rowsOn and rmH or 0))
		end
		bar:ClearAllPoints(); bar:SetPoint("CENTER", inner, "CENTER", (vertical and normal) and (-side * (SIZE + 4) / 2) or 0, vertical and 10 or (normal and 8 or (m == "blizzard" and -14 - blizzDrop or -14)))
	end

	-- ---- Compact style mock: painted by the SAME code as the real bar ----
	local cm = CreateFrame("Frame", nil, inner); cm:Hide()
	local cmBg = cm:CreateTexture(nil, "BACKGROUND", nil, -1); cmBg:SetPoint("TOPLEFT", cm, "TOPLEFT", -8, 8); cmBg:SetPoint("BOTTOMRIGHT", cm, "BOTTOMRIGHT", 8, -8); cmBg:SetColorTexture(0, 0, 0, 0.7)
	local cmBd = CreateFrame("Frame", nil, cm); cmBd:SetPoint("TOPLEFT", cmBg); cmBd:SetPoint("BOTTOMRIGHT", cmBg); Core:MakeBorder(cmBd, "border")
	local cl = {}
	for i = 1, 4 do
		local f = CreateFrame("Frame", nil, cm)
		cl[i] = { f = f, c = SP.CreateCompactVisuals and SP:CreateCompactVisuals(f) }
	end
	-- Your shield line (3 segments) at the start of the bar, when that option is on
	local shMock
	if SP.LayoutCompactSegments then
		local f = CreateFrame("Frame", nil, cm)
		shMock = { f = f, c = SP:CreateCompactVisuals(f), t = 0 }
	end
	-- Earth Shield line (segments = charges), shown when this character has ES
	local esMock
	if SP.HasEarthShield and SP:HasEarthShield() and SP.LayoutCompactSegments then
		local f = CreateFrame("Frame", nil, cm)
		local nameFs = f:CreateFontString(nil, "OVERLAY", nil, 7); nameFs:SetTextColor(0.2, 1, 0.2)
		esMock = { f = f, c = SP:CreateCompactVisuals(f), name = nameFs, t = 0 }
	end
	local cmSig
	local function layoutCompact()
		if not SP.CompactOpts then return end
		local o = OPT()
		local co = SP:CompactOpts(o)
		local bw, bh, sw, sh, ox, oy = SP:GetTotemSlotDims(o)
		local sp = o.totemBarPadding or 2
		local esOn = esMock ~= nil and o.totemBarShowEarthShield ~= false
		local sig = table.concat({ tostring(co.vertical), co.L, co.T, co.ow, tostring(co.fill), co.sq, co.iq, tostring(co.pulseText), tostring(co.pulseBar), sp, tostring(o.compactShieldLine), tostring(esOn) }, ":")
		if sig == cmSig then return end
		cmSig = sig
		local first = (shMock and o.compactShieldLine) and 1 or 0
		if shMock then
			local f = shMock.f
			f:SetSize(bw, bh); f:ClearAllPoints(); f:SetPoint("TOPLEFT", cm, "TOPLEFT", ox, oy)
			SP:LayoutCompactVisuals(shMock.c, f, co, bw, bh); shMock.c.line:Hide()
			SP:LayoutCompactSegments(f, shMock.c, 3)
			f:SetShown(first == 1)
		end
		for i, l in ipairs(cl) do
			l.f:SetSize(bw, bh); l.f:ClearAllPoints()
			if co.vertical then l.f:SetPoint("TOPLEFT", cm, "TOPLEFT", (i - 1 + first) * (sw + sp) + ox, oy)
			else l.f:SetPoint("TOPLEFT", cm, "TOPLEFT", ox, -(i - 1 + first) * (sh + sp) + oy) end
			SP:LayoutCompactVisuals(l.c, l.f, co, bw, bh)
		end
		local n = 4 + first
		if esMock then esMock.f:SetShown(esOn) end
		if esOn then
			n = n + 1
			local f = esMock.f
			f:SetSize(bw, bh); f:ClearAllPoints()
			if co.vertical then f:SetPoint("TOPLEFT", cm, "TOPLEFT", (4 + first) * (sw + sp) + ox, oy)
			else f:SetPoint("TOPLEFT", cm, "TOPLEFT", ox, -(4 + first) * (sh + sp) + oy) end
			SP:LayoutCompactVisuals(esMock.c, f, co, bw, bh); esMock.c.line:Hide()
			SP:LayoutCompactSegments(f, esMock.c, 6)
			esMock.name:ClearAllPoints(); SP:SetSPFont(esMock.name, "labels", math.max(7, math.min(12, co.T - 3)), "OUTLINE")
			if co.vertical then esMock.name:SetPoint("TOP", f, "BOTTOM", 0, -2) else esMock.name:SetPoint("CENTER", f, "CENTER", 0, 0) end
			esMock.name:SetText("")   -- the real line carries no name (too big on a compact bar); the mock matches
		end
		if co.vertical then cm:SetSize(n * sw + (n - 1) * sp, sh) else cm:SetSize(sw, n * sh + (n - 1) * sp) end
		cm:ClearAllPoints(); cm:SetPoint("CENTER", inner, "CENTER", 0, 10)
	end
	local PULSE = { SP.Wizard.TremorPulse(), nil, 2, nil }   -- Tremor (3 s, 4 on WoW: Forever), Mana Spring every 2 s
	local function paintCompact(el)
		if not SP.PaintCompactVisuals then return end
		layoutCompact()
		local K = 1.8 * (OPT().buffscale or 1)
		if SP.Wizard.previewOnly then K = math.min(K, (inner:GetHeight() - 30) / math.max(1, cm:GetHeight() + 16), (inner:GetWidth() - 30) / math.max(1, cm:GetWidth() + 16)) end
		cm:SetScale(K)
		cmBg:SetShown(not OPT().hideTotemBarFrame); cmBd:SetShown(not OPT().hideTotemBarFrame)
		local opacity, fullActive = OPT().totemBarOpacity or 1, OPT().totemBarFullOpacityWhenActive
		for i, s in ipairs(slots) do
			local e, l = s.e, cl[i]
			local activeNow = s.t < e.dur
			l.f:SetAlpha((fullActive and activeNow) and 1 or opacity)
			if activeNow then
				local pp, pr
				if PULSE[i] then pp = (s.t % PULSE[i]) / PULSE[i]; pr = PULSE[i] * (1 - pp) end
				SP:PaintCompactVisuals(l.c, SP.ElementColors[i], 1 - s.t / e.dur, false, pp, pr, e.active, 1)
			else
				SP:PaintCompactVisuals(l.c, nil, 0, false, nil, nil, e.icon, 0.35)
			end
		end
		if shMock and shMock.f:IsShown() then
			-- Water Shield: 3 charges used over ~9s, then recast
			shMock.t = shMock.t + (el or 0)
			if shMock.t >= 11 then shMock.t = shMock.t - 11 end
			local ch = 3 - math.floor(shMock.t / 3)
			shMock.f:SetAlpha(opacity)
			SP:PaintCompactSegments(shMock.f.compactSeg, math.max(0, ch), ch > 0, OPT().shieldChargeColors, { r = 0.35, g = 0.65, b = 1.0 })
			shMock.c.bg:Show()
		end
		if esMock and esMock.f:IsShown() then
			-- charges tick down 6 -> 1, then the shield is recast
			esMock.t = esMock.t + (el or 0)
			local cyc = 14
			if esMock.t >= cyc then esMock.t = esMock.t - cyc end
			local charges = 6 - math.floor(esMock.t / 2)
			esMock.f:SetAlpha(opacity)
			SP:PaintCompactSegments(esMock.f.compactSeg, math.max(0, charges), charges > 0, OPT().shieldChargeColors)
			esMock.c.bg:Show()
		end
	end

	-- Blizzard's-bar style: the game's button ring instead of our border and hotkey text.
	local function skin(m)
		local blizz = (m == "blizzard")
		for _, s in ipairs(slots) do
			s.ring:SetShown(blizz); s.arrow:SetShown(blizz and s.arrow:GetTexture() ~= nil); s.key:SetShown(not blizz)
			if s.main.spBorder then for _, t in pairs(s.main.spBorder) do t:SetShown(not blizz) end end
		end
	end
	local droppedSig
	bar:SetScript("OnUpdate", function(_, el)
		local m = mode()
		local lay = OPT().layout or "Horizontal"
		if lay == "Square" then lay = "Horizontal" end   -- (3.0.9.20: Square (2 x 2), rows of buttons: drawn as a row here)
		local rowsMode = OPT().totemRows == true and (m == "normal" or m == "tt" or m == "single" or m == "dynamic" or m == "dropped")
		local rg = rowsMode and (OPT().rowsGo == "down" and "down" or "across") or nil
		if lay ~= lastLay or m ~= lastMode or rg ~= lastRowsGo then lastLay, lastMode, lastRowsGo = lay, m, rg; relayout(lay, m); skin(m) end
		local sc = OPT().buffscale or 1
		if SP.Wizard.previewOnly then sc = math.min(sc, (inner:GetHeight() - 6) / math.max(1, bar:GetHeight() + 16)) end
		bar:SetScale(sc)
		local opacity, fullActive = OPT().totemBarOpacity or 1, OPT().totemBarFullOpacityWhenActive
		local frameOn = not OPT().hideTotemBarFrame and m ~= "blizzard" and m ~= "dropped"   -- Blizzard's bar has no frame of ours, Dropped Totems none at all
		frameBg:SetShown(frameOn); frameBd:SetShown(frameOn)
		for _, s in ipairs(slots) do
			local e = s.e
			s.t = s.t + el
			local cycle = e.dur + e.gap
			if s.t >= cycle then s.t = s.t - cycle end
			local activeNow = s.t < e.dur
			local frac = activeNow and (1 - s.t / e.dur) or 0
			s.main:GetParent():SetAlpha((fullActive and activeNow) and 1 or opacity)
			-- duration bars have their own step; keep this one about the styles
			s.dbg:Hide(); s.dbar:Hide()
			if m == "normal" then
				s.over:SetShown(activeNow and not s.flyOpen)
				s.mIcon:SetTexture(e.icon)
				s.mIcon:SetDesaturated(activeNow); s.mIcon:SetAlpha(activeNow and 0.5 or 1)
				s.inset:Hide(); s.insetBd:Hide()
			elseif m == "tt" or m == "single" then
				-- the dropped totem takes the button; the corner display keeps the assigned one
				-- in the corner, Single Totem shows nothing else and goes back to it after
				s.over:Hide()
				s.mIcon:SetTexture(activeNow and e.active or e.icon)
				s.mIcon:SetDesaturated(false); s.mIcon:SetAlpha(1)
				local corner = activeNow and m == "tt"
				s.inset:SetShown(corner); s.insetBd:SetShown(corner)
			elseif m == "blizzard" then
				-- Blizzard's slot keeps the assigned totem's icon; ShamanPower's lifetime bar runs under it
				s.over:Hide()
				s.mIcon:SetTexture(e.icon)
				s.mIcon:SetDesaturated(false); s.mIcon:SetAlpha(1)
				s.inset:Hide(); s.insetBd:Hide()
				s.dbg:SetAlpha(SP:DurationTrackAlpha(1)); s.dbg:Show(); s.dbar:SetShown(activeNow); s.dbar:SetWidth(math.max(1, SIZE * frac))
			elseif m == "dropped" then
				-- Dropped Totems: the slot is there only while its totem is down, and shows that totem
				s.over:Hide()
				s.mIcon:SetTexture(e.active)
				s.mIcon:SetDesaturated(false); s.mIcon:SetAlpha(1)
				s.inset:Hide(); s.insetBd:Hide()
				s.droppedOn = activeNow
			else -- dynamic: the slot becomes whatever was dropped, and stays that way
				s.over:Hide()
				s.mIcon:SetTexture(e.active)
				s.mIcon:SetDesaturated(false); s.mIcon:SetAlpha(1)
				s.inset:Hide(); s.insetBd:Hide()
			end
		end
		if rowsMode then
			-- the rows: plain totems (the bar shows what is down); Show the Bar off leaves only the rows
			local off = OPT().rowsOff
			for i, row in ipairs(rowsUI) do row:SetShown(not (type(off) == "table" and off[i])) end
			local barOn = OPT().rowsShowBar ~= false
			for _, sl in ipairs(slots) do sl.main:GetParent():SetShown(barOn) end
			if not barOn then frameBg:Hide(); frameBd:Hide() end
		else
			for _, sl in ipairs(slots) do sl.main:GetParent():SetShown(m ~= "dropped" or sl.droppedOn == true) end
		end
		-- Dropped Totems: the slots in sight as one group centered in the bar, as the real bar does
		if m == "dropped" then
			local vis = {}
			for _, s in ipairs(slots) do if s.main:GetParent():IsShown() then vis[#vis + 1] = s end end
			local sig = #vis .. lay
			for _, s in ipairs(vis) do sig = sig .. s.e.n end
			if sig ~= droppedSig then
				droppedSig = sig
				local n = #vis
				local vertical = (lay ~= "Horizontal")
				for i, s in ipairs(vis) do
					local slot = s.main:GetParent()
					slot:ClearAllPoints()
					if vertical then
						local h = SIZE + 14 + 8
						slot:SetPoint("TOP", bar, "TOP", 0, -((bar:GetHeight() - (n * h - 8)) / 2 + (i - 1) * h))
					else
						slot:SetPoint("TOPLEFT", bar, "TOPLEFT", (bar:GetWidth() - (n * STEP - GAP)) / 2 + (i - 1) * STEP, 0)
					end
				end
			end
		elseif droppedSig then
			droppedSig = nil
			relayout(lay, m)   -- (back on the fixed slots)
		end
		if m == "compact" then bar:SetAlpha(0); cm:Show(); paintCompact(el)
		elseif m == "grid" then bar:SetAlpha(0); cm:Hide()
		else bar:SetAlpha(1); cm:Hide() end
		if gridHost then
			gridHost:SetShown(m == "grid")
			local root = gridHost.gridMock
			-- the mock follows the Size setting live (it was read once at build)
			if m == "grid" and root then
				local want = OPT().buffscale or 1
				if math.abs(root:GetScale() - want) > 0.001 then root:SetScale(want) end
			end
			if m == "grid" and root then
				local w, h = root:GetWidth() * root:GetScale(), root:GetHeight() * root:GetScale()
				gridHost:SetSize(math.max(1, w), math.max(1, h))
				-- shrink the grid to fit whatever panel shows it (the tour's own preview,
				-- the what's-new card, a preset preview): split rows can be wider than any of them
				gridHost:SetScale(math.max(0.2, math.min(1, (inner:GetHeight() - 6) / math.max(1, h + 16), (inner:GetWidth() - 6) / math.max(1, w + 16))))
			end
		end
	end)

	if SP.Wizard.previewOnly then
		for _, st in ipairs(STYLES) do if st.is() then styleCap:SetText(st.caption) end end
		return y
	end
	-- ---- flyout demo on the Fire slot ------------------------------------
	-- A pretend cursor hovers the slot, the flyout opens with the real Fire
	-- totem icons, left-click drops one, right-click assigns one.
	local fire = slots[2]
	local FIRE_ICONS = (SP.TotemIcons and SP.TotemIcons[2]) or {}
	local FB = SIZE                                  -- flyout buttons match the totem size
	local fly = CreateFrame("Frame", nil, bar); fly:SetFrameLevel(bar:GetFrameLevel() + 12); fly:SetSize(1, 1); fly:SetPoint("CENTER", fire.main); fly:Hide()
	-- The flyout lists the client's other fire totems (never the assigned one): on
	-- WoW: Forever Totem of Wrath and Fire Nova Totem do not exist, so a fixed
	-- 2-3-4 pick showed Searing twice and Magma in Fire Nova's place.
	local fireAssigned = (SPCompat and SPCompat.SpellExists and not SPCompat.SpellExists(30706)) and 2 or 1   -- matches FireMockIcon
	local flyBtns, flyIdx = {}, {}
	for idx = 1, 7 do
		if idx ~= fireAssigned and FIRE_ICONS[idx] and (not SP.TotemExistsOnClient or SP:TotemExistsOnClient(2, idx)) then
			flyIdx[#flyIdx + 1] = idx
			if #flyIdx == 3 then break end
		end
	end
	if #flyIdx < 3 then flyIdx = { 2, 3, 4 } end   -- totem data not ready: the classic pick
	fire.assignedIdx = fire.assignedIdx or fireAssigned
	for i = 1, 3 do
		local b = CreateFrame("Frame", nil, fly); b:SetSize(FB, FB)
		local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0, 0, 0, 0.75)
		local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		Core:MakeBorder(b, "border")
		local hl = b:CreateTexture(nil, "OVERLAY"); hl:SetAllPoints(b); hl:SetColorTexture(1, 1, 1, 0.25); hl:Hide()
		flyBtns[i] = { f = b, ic = ic, hl = hl }
	end
	local function paintFly()
		for i, b in ipairs(flyBtns) do b.ic:SetTexture(FIRE_ICONS[flyIdx[i]] or fire.e.active); b.hl:Hide() end
	end
	local function layoutFly()
		local lay = OPT().layout or "Horizontal"
		if lay == "Square" then lay = "Horizontal" end   -- (3.0.9.20: its flyouts open up, as a horizontal bar's)
		for i, b in ipairs(flyBtns) do
			b.f:ClearAllPoints()
			if lay == "Horizontal" then b.f:SetPoint("BOTTOM", fire.main, "TOP", 0, 2 + (i - 1) * FB)
			elseif lay == "VerticalLeft" then b.f:SetPoint("RIGHT", fire.main, "LEFT", -((i - 1) * FB), 0)
			else b.f:SetPoint("LEFT", fire.main, "RIGHT", (i - 1) * FB, 0) end
		end
	end
	paintFly()
	-- the pretend cursor (tip at its top-left) + a click flash
	local cur = CreateFrame("Frame", nil, inner); cur:SetSize(26, 26); cur:SetFrameLevel(inner:GetFrameLevel() + 40); cur:Hide()
	local curTex = cur:CreateTexture(nil, "OVERLAY"); curTex:SetAllPoints(cur); curTex:SetTexture("Interface\\Cursor\\Point")
	local flash = cur:CreateTexture(nil, "OVERLAY"); flash:SetSize(44, 44); flash:SetPoint("CENTER", cur, "TOPLEFT", 3, -3)
	flash:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); flash:SetBlendMode("ADD"); flash:SetAlpha(0)
	local flyCap = inner:CreateFontString(nil, "OVERLAY"); flyCap:SetFontObject(Core.fonts.row)
	flyCap:SetPoint("BOTTOM", styleCap, "TOP", 0, 12); flyCap:SetWidth(inner:GetWidth() - 40); flyCap:SetJustifyH("CENTER"); flyCap:SetWordWrap(true)

	-- position the cursor tip on a frame's centre, in inner's coordinates
	local cx, cy, tx, ty = 0, 0, 0, 0
	local function targetOf(f)
		local x, y = f:GetCenter(); if not x then return end
		local es, is = f:GetEffectiveScale(), inner:GetEffectiveScale()
		tx = x * es / is - inner:GetLeft()
		ty = y * es / is - inner:GetBottom()
	end
	local function parkOffscreen() tx, ty = inner:GetWidth() - 30, 60 end
	parkOffscreen(); cx, cy = tx, ty

	-- Blizzard's own flyout on the Fire slot, for the Blizzard's-bar style: opened
	-- from the arrow tab, an Empty choice first, then the totems on a band, and a
	-- close tab on top. Blizzard's sizes (MultiCastActionBarFrame): 24px buttons on
	-- a 32px band over a 30px slot, 4px up from the slot then 2px apart.
	local ART = SP.FlyoutArrowArt
	local K = SIZE / 30
	local bfly = CreateFrame("Frame", nil, bar); bfly:SetFrameLevel(bar:GetFrameLevel() + 12); bfly:Hide()
	local bBtns, bClose, arrowPin = {}, nil, nil
	if ART then
		local BB = math.floor(24 * K)
		local n = 1 + #flyIdx
		bfly:SetSize(32 * K, (4 + 24 * n + 2 * (n - 1) + 2 + 18) * K)
		bfly:SetPoint("BOTTOM", fire.main, "TOP", 0, 0)
		local cap = bfly:CreateTexture(nil, "BACKGROUND"); cap:SetTexture(ART.texture); cap:SetTexCoord(unpack(ART.cap[2]))
		cap:SetSize(32 * K, 20 * K); cap:SetPoint("TOP", bfly, "TOP", 0, -10 * K)
		local band = bfly:CreateTexture(nil, "BACKGROUND"); band:SetTexture(ART.texture); band:SetTexCoord(unpack(ART.band[2]))
		band:SetPoint("TOPLEFT", cap, "BOTTOMLEFT"); band:SetPoint("BOTTOMRIGHT", bfly, "BOTTOMRIGHT")
		bClose = CreateFrame("Frame", nil, bfly); bClose:SetSize(28 * K, 18 * K); bClose:SetPoint("TOP", bfly, "TOP", 0, 0)
		local ct = bClose:CreateTexture(nil, "ARTWORK"); ct:SetAllPoints(bClose); ct:SetTexture(ART.texture); ct:SetTexCoord(unpack(ART.close[2]))
		for i = 1, n do
			local b = CreateFrame("Frame", nil, bfly); b:SetSize(BB, BB)
			b:SetPoint("BOTTOM", bfly, "BOTTOM", 0, (4 + (i - 1) * 26) * K)
			local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetAllPoints(b)
			local hl = b:CreateTexture(nil, "OVERLAY"); hl:SetAllPoints(b); hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square"); hl:SetBlendMode("ADD"); hl:Hide()
			bBtns[i] = { f = b, ic = ic, hl = hl }
		end
		arrowPin = CreateFrame("Frame", nil, fire.main); arrowPin:SetSize(1, 1); arrowPin:SetPoint("CENTER", fire.arrow, "CENTER")
	end
	local function paintB()
		if not bBtns[1] then return end
		bBtns[1].ic:SetTexture(ART.texture); bBtns[1].ic:SetTexCoord(unpack(ART.empty[2])); bBtns[1].hl:Hide()   -- Blizzard's "Empty"
		for i = 2, #bBtns do
			bBtns[i].ic:SetTexture(FIRE_ICONS[flyIdx[i - 1]] or fire.e.active); bBtns[i].ic:SetTexCoord(0, 1, 0, 1); bBtns[i].hl:Hide()
		end
	end
	-- opening hides the tab it came from, as on Blizzard's bar
	local function openB() paintB(); bfly:Show(); fire.arrow:Hide() end
	local function closeB() bfly:Hide(); fire.arrow:SetShown(fire.arrow:GetTexture() ~= nil) end
	local function clickFlash() flash:SetVertexColor(1, 1, 1); flash:SetAlpha(1) end
	local BLIZZ_SCRIPT = {
		{ at = 0.0,  go = function() cur:Show(); parkOffscreen(); flyCap:SetText("") end },
		{ at = 0.8,  go = function() targetOf(fire.main); flyCap:SetText("On Blizzard's bar, hovering a totem opens nothing...") end },
		{ at = 2.2,  go = function() if arrowPin then targetOf(arrowPin) end; flyCap:SetText("...you aim for the little arrow above it...") end },
		{ at = 3.2,  go = function() clickFlash(); openB(); flyCap:SetText("...click it, and the flyout opens.") end },
		{ at = 4.3,  go = function() local b = bBtns[3] or bBtns[#bBtns]; if b then targetOf(b.f); b.hl:Show() end end },
		{ at = 5.3,  go = function()
			clickFlash()
			local k = bBtns[3] and 2 or 1                                     -- the totem under the cursor
			local newAssigned, old = flyIdx[k], fire.assignedIdx or 1
			fire.e.icon = FIRE_ICONS[newAssigned] or fire.e.icon; fire.assignedIdx = newAssigned
			flyIdx[k] = old                                                     -- the old one is back in the list
			closeB()
			flyCap:SetText("Click a totem and it goes into the slot; the flyout closes.")
		end },
		{ at = 6.8,  go = function() parkOffscreen() end },
		{ at = 7.4,  go = function() if arrowPin then targetOf(arrowPin) end; flyCap:SetText("Only looking? The arrow again...") end },
		{ at = 8.4,  go = function() clickFlash(); openB() end },
		{ at = 9.4,  go = function() if bClose then targetOf(bClose) end; flyCap:SetText("...and the arrow on top to close it.") end },
		{ at = 10.4, go = function()
			clickFlash(); closeB()
			flyCap:SetText("Two clicks for every pick there. |cff3FA9F5ShamanPower's own bar opens its flyouts on hover, in combat too.|r")
		end },
		{ at = 12.0, go = function() parkOffscreen() end },
		{ at = 14.5, go = function() cur:Hide(); flyCap:SetText("") end },
	}

	-- choreography: { at = seconds, do = function }
	local SCRIPT = {
		{ at = 0.0,  go = function() cur:Show(); parkOffscreen(); flyCap:SetText("") end },
		{ at = 0.8,  go = function() targetOf(fire.main); flyCap:SetText("Mouse over a totem on the bar...") end },
		{ at = 2.0,  go = function() fire.flyOpen = true; layoutFly(); paintFly(); fly:Show(); flyCap:SetText("...and its flyout opens with your other totems of that element.") end },
		{ at = 3.0,  go = function() targetOf(flyBtns[3].f); flyBtns[3].hl:Show() end },
		{ at = 4.0,  go = function()
			flash:SetVertexColor(1, 1, 1); flash:SetAlpha(1)
			fire.e.active = FIRE_ICONS[flyIdx[3]] or fire.e.active; fire.t = 0     -- dropped right now
			flyCap:SetText("|cffffffffLeft-click|r drops that totem right now.")
		end },
		{ at = 5.0,  go = function() fly:Hide(); fire.flyOpen = nil; parkOffscreen() end },
		{ at = 7.0,  go = function() targetOf(fire.main); flyCap:SetText("Now the other click...") end },
		{ at = 8.0,  go = function() fire.flyOpen = true; layoutFly(); paintFly(); fly:Show() end },
		{ at = 9.0,  go = function() targetOf(flyBtns[1].f); flyBtns[1].hl:Show() end },
		{ at = 10.0, go = function()
			flash:SetVertexColor(0.3, 0.7, 1); flash:SetAlpha(1)
			local newAssigned = flyIdx[1]
			local old = fire.assignedIdx or 1
			fire.e.icon = FIRE_ICONS[newAssigned] or fire.e.icon; fire.assignedIdx = newAssigned
			flyIdx[1] = old; paintFly()                                          -- the old one is back in the flyout
			flyCap:SetText("|cffffffffRight-click|r makes it your |cffffffffassigned|r Fire totem - the one that lives on the bar and drops with your keybind.")
		end },
		{ at = 11.2, go = function() fly:Hide(); fire.flyOpen = nil; parkOffscreen() end },
		{ at = 13.5, go = function() cur:Hide(); flyCap:SetText("") end },
	}
	local CYCLE, ft, fi = 14.5, 0, 0
	local demoMode
	local demo = CreateFrame("Frame", nil, inner)
	demo:SetScript("OnUpdate", function(_, el)
		local m = mode()
		if m ~= demoMode then   -- a different style: start its demo from the top
			demoMode = m; ft, fi = 0, 0
			fly:Hide(); fire.flyOpen = nil; bfly:Hide(); flyCap:SetText("")
			if m == "blizzard" then closeB() end
		end
		-- (Totem Rows' switch on: no flyout to open, its totems are always out in their rows)
		if m == "compact" or m == "grid" or m == "dropped" or OPT().totemRows == true or (m == "blizzard" and not bBtns[1]) then   -- no icon bar to hover (Dropped Totems: no flyouts)
			cur:Hide(); flyCap:SetText("")
			return
		end
		local script = (m == "blizzard") and BLIZZ_SCRIPT or SCRIPT
		local cycle = (m == "blizzard") and 15.5 or CYCLE
		ft = ft + el
		if ft >= cycle then ft = 0; fi = 0 end
		while script[fi + 1] and script[fi + 1].at <= ft do fi = fi + 1; script[fi].go() end
		-- glide the cursor, fade the flash
		cx = cx + (tx - cx) * math.min(1, el * 6); cy = cy + (ty - cy) * math.min(1, el * 6)
		cur:ClearAllPoints(); cur:SetPoint("TOPLEFT", inner, "BOTTOMLEFT", cx, cy)
		if flash:GetAlpha() > 0 then flash:SetAlpha(math.max(0, flash:GetAlpha() - el * 2.5)) end
		if fly:IsShown() then layoutFly() end
	end)

	local buttons = {}
	local function refresh()
		for _, st in ipairs(STYLES) do
			local on = st.is()
			buttons[st.key].bg:SetColorTexture(Core:Color("accent", on and 0.34 or 0.10))
			Core:SetBorderColor(buttons[st.key], on and "accent" or "border")
			buttons[st.key].text:SetTextColor(Core:Color(on and "accentHi" or "text"))
			if on then styleCap:SetText(st.caption) end
		end
	end
	-- ---- appearance (from Settings > Bars) ----
	local Widgets = ns.Widgets
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	-- Layout and the frame lead, right under "Show the totem bar": the bullets and
	-- the cards push everything under them out of sight, and whether the bar runs
	-- across or down is the first thing a new player looks for
	do
		local style = SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT())
		if style ~= "blizzard" and not OPT().compactStyle and not (style == "grid" and OPT().gridSplit) then
			row("Dropdown", { label = "Layout", get = function() return OPT().layout or "Horizontal" end,
				set = function(v) SetTotemBarLayout(v); notify() end, values = LAYOUT_VALUES, order = LAYOUT_ORDER })
		end
		if style ~= "blizzard" and style ~= "grid" then
			row("Toggle", { label = "Show Bar Background and Border", get = function() return not OPT().hideTotemBarFrame end,
				set = function(v) OPT().hideTotemBarFrame = not v; safecall("UpdateTotemBarFrame"); notify() end })
		end
		y = y + 6
	end
	-- Style cards: a picture of each style over its name, two to a row. Hovering
	-- a card plays that style in the preview; clicking makes it the style.
	local CW, CH, CG = math.floor((card:GetWidth() - 36 - 8) / 2), 68, 8
	for i, st in ipairs(STYLES) do
		local col, rowi = (i - 1) % 2, math.floor((i - 1) / 2)
		local btn = Core:MakeButton(card, st.label, CW, false)
		btn:SetSize(CW, CH)
		btn:SetPoint("TOPLEFT", card, "TOPLEFT", 18 + col * (CW + CG), -(y + rowi * (CH + CG)))
		btn.text:ClearAllPoints(); btn.text:SetPoint("BOTTOM", btn, "BOTTOM", 0, 8)
		if ns.DrawStyleThumb then
			local th = ns.DrawStyleThumb(btn, st.key, CW - 24, 34)
			th:SetPoint("TOP", btn, "TOP", 0, -7)
		end
		btn:HookScript("OnEnter", function() hoverKey = st.key; styleCap:SetText(st.caption) end)
		btn:HookScript("OnLeave", function() if hoverKey == st.key then hoverKey = nil end; refresh() end)
		btn:SetScript("OnClick", function()
			local wasCompact = OPT().compactStyle and true or false
			local wasStyle = SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT())
			if not (SP.SetTotemBarStyle and SP:SetTotemBarStyle(st.key)) then return end   -- in combat: it says so
			hoverKey = nil
			refresh()
			-- the Compact options sit under the style cards: rebuild the step when it toggles
			-- the settings under the cards differ per style: redraw them whenever it changes
			if SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT()) ~= wasStyle then SP.Wizard:Go(state.step) end
		end)
		buttons[st.key] = btn
	end
	y = y + math.ceil(#STYLES / 2) * (CH + CG) - CG + 6
	refresh()
	y = y + 6
	-- Only the settings the chosen style actually uses. Blizzard's bar has its own
	-- layout (Edit Mode) and ignores the bar's layout, size, opacity and frame; its
	-- one ShamanPower setting is the scale override.
	if SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT()) == "blizzard" then
		local scaleQueued
		row("Slider", { label = "Size", min = 0.5, max = 2, step = 0.05, isPercent = true,
			get = function() return OPT().blizzardTotemBarScale or 1 end,
			set = function(v)
				OPT().blizzardTotemBarScale = v
				if not scaleQueued then   -- a drag sets this many times a second; refresh once after it
					scaleQueued = true
					C_Timer.After(0.15, function() scaleQueued = false; safecall("RefreshBlizzardTotemBar") end)
				end
				notify()
			end })
		row("Description", { text = "|cffffa040Blizzard's bar keeps its own layout: move it with Edit Mode. Size is relative to Blizzard's normal size.|r" })
	elseif SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT()) == "grid" then
		-- Grid: its rows are laid out by Layout (or per row when split), sized by
		-- Size; it has no bar frame of its own and no bar opacity
		row("Slider", { label = "Size", min = 0.4, max = 3.0, step = 0.05, get = function() return OPT().buffscale or 1 end,
			set = function(v)
				OPT().buffscale = v
				safecall("UpdateLayout")
				-- split rows are pop-out frames with their own scale: Size sets all four
				if OPT().gridSplit and SP.SetPopOutScale and not InCombatLockdown() then
					for _, key in ipairs({ "totem_earth", "totem_fire", "totem_water", "totem_air" }) do
						if SP.poppedOutFrames and SP.poppedOutFrames[key] then pcall(SP.SetPopOutScale, SP, key, v) end
					end
				end
				notify()
			end })
		row("Toggle", { label = "Split by element (move each row separately)", get = function() return OPT().gridSplit == true end,
			set = function(v) OPT().gridSplit = v or nil; safecall("RefreshGridStyle"); notify(); SP.Wizard:Go(state.step) end })
	else
		row("Slider", { label = "Size", min = 0.4, max = 3.0, step = 0.05, get = function() return OPT().buffscale or 1 end,
			set = function(v) OPT().buffscale = v; safecall("UpdateLayout"); safecall("UpdateCooldownBarScale"); safecall("UpdateRoster"); notify() end })
		row("Slider", { label = "Opacity", min = 0, max = 1, step = 0.05, get = function() return OPT().totemBarOpacity or 1 end,
			set = function(v) OPT().totemBarOpacity = v; safecall("UpdateTotemBarOpacity"); notify() end })
		row("Toggle", { label = "Full opacity while a totem is down", get = function() return OPT().totemBarFullOpacityWhenActive and true or false end,
			set = function(v) OPT().totemBarFullOpacityWhenActive = v; safecall("UpdateTotemBarOpacity"); notify() end })
	end
	local tourStyle = SP.GetTotemBarStyle and SP:GetTotemBarStyle(OPT())
	if SP.SetTotemRows and tourStyle ~= "grid" then
		-- Totem Rows' switch (with any style but Grid) and, while it is on, the two choices a new player
		-- looks for (Totem Bar > Style has the rest)
		y = y + 6
		row("Toggle", { label = "Show every totem in rows (Totem Rows)", get = function() return OPT().totemRows == true end,
			set = function(v) if SP.SetTotemRows then SP:SetTotemRows(v) end; notify(); SP.Wizard:Go(state.step) end })
		if OPT().totemRows then
			row("Dropdown", { label = "Rows go", get = function() return OPT().rowsGo == "down" and "down" or "across" end,
				set = function(v) OPT().rowsGo = (v == "down") and "down" or nil; safecall("RefreshRowsStyle"); notify() end,
				values = function() return { across = "Horizontal", down = "Vertical" } end,
				order = function() return { "across", "down" } end })
			if tourStyle ~= "blizzard" then
				row("Toggle", { label = "Show main totem bar", get = function() return OPT().rowsShowBar ~= false end,
					set = function(v)
						if v then OPT().rowsShowBar = nil else OPT().rowsShowBar = false end
						safecall("RefreshRowsStyle")
						if v then safecall("UpdateLayout") end
						notify()
					end })
			end
			row("Description", { text = "|cff9aa4b1Move each row where you want it with Unlock UI.|r" })
		end
	end
	if OPT().compactStyle then
		-- ---- Compact style options (Settings > Totem Bar > Compact Style) ----
		local function cset(key) return function(v) OPT()[key] = v; safecall("ApplyCompactStyle"); notify() end end
		y = y + 6
		row("Dropdown", { label = "Lines", get = function() return OPT().compactOrientation or "horizontal" end, set = cset("compactOrientation"),
			values = function() return { horizontal = "Horizontal (stacked)", vertical = "Vertical (side by side)" } end,
			order = function() return { "horizontal", "vertical" } end })
		row("Dropdown", { label = "Duration shown as", get = function() return OPT().compactDurationMode or "auto" end, set = cset("compactDurationMode"),
			values = function() return { auto = "Auto (outline / fill by orientation)", outline = "Outline draining around the line", fill = "Line draining" } end,
			order = function() return { "auto", "outline", "fill" } end })
		row("Slider", { label = "Line length", min = 40, max = 300, step = 2, get = function() return OPT().compactLength or 120 end, set = cset("compactLength") })
		row("Slider", { label = "Line thickness", desc = "Pulse text needs at least 14", min = 4, max = 30, step = 1,
			get = function() return SP.CompactOpts and SP:CompactOpts(OPT()).T or 10 end, set = cset("compactThickness") })
		row("Slider", { label = "Outline width", min = 1, max = 4, step = 1, get = function() return OPT().compactOutlineWidth or 2 end, set = cset("compactOutlineWidth") })
		row("Dropdown", { label = "Outline color", get = function() return OPT().compactOutlineColorMode or "element" end, set = cset("compactOutlineColorMode"),
			values = function() return { element = "Element color", custom = "Custom" } end,
			order = function() return { "element", "custom" } end })
		row("Color", { label = "Custom outline color", disabled = function() return (OPT().compactOutlineColorMode or "element") ~= "custom" end,
			get = function() local c = OPT().compactOutlineColor; if c then return c.r or 1, c.g or 1, c.b or 1 end; return 1, 1, 1 end,
			set = function(r, g, b) OPT().compactOutlineColor = OPT().compactOutlineColor or {}; local c = OPT().compactOutlineColor; c.r, c.g, c.b = r, g, b; safecall("ApplyCompactStyle"); notify() end })
		row("Slider", { label = "Gap between lines", min = 0, max = 20, step = 1, get = function() return OPT().totemBarPadding or 2 end,
			set = function(v) OPT().totemBarPadding = v; safecall("ApplyCompactStyle"); notify() end })
		row("Dropdown", { label = "Icon squares", set = cset("compactIconSquares"),
			get = function() local v = OPT().compactIconSquares or (SP.CompactLookDefaults and SP.CompactLookDefaults.compactIconSquares) or "off"; if v == "above" then v = "before" elseif v == "below" then v = "after" end; return v end,
			values = function()
				if SP.CompactOpts and SP:CompactOpts(OPT()).vertical then return { off = "Off", before = "Above the line", after = "Below the line" } end
				return { off = "Off", before = "Left of the line", after = "Right of the line" }
			end,
			order = function() return { "off", "before", "after" } end })
		row("Slider", { label = "Icon square size", min = 8, max = 24, step = 1, get = function() return OPT().compactIconSize or (SP.CompactLookDefaults and SP.CompactLookDefaults.compactIconSize) or 15 end, set = cset("compactIconSize") })
		row("Toggle", { label = "Pulse refill in the line", get = function() return OPT().compactPulseBar ~= false end, set = cset("compactPulseBar") })
		row("Toggle", { label = "Pulse countdown text", get = function() return OPT().compactPulseText ~= false end, set = cset("compactPulseText") })
		row("Toggle", { label = "Your shield line (Lightning / Water)", get = function() return OPT().compactShieldLine and true or false end, set = cset("compactShieldLine") })
		-- the Earth Shield line is the Earth Shield button: same setting as Totem Bar > Items > Show Earth Shield
		if not SP.ESTrackerUnavailable then
			row("Toggle", { label = "Earth Shield line",
				get = function() return OPT().totemBarShowEarthShield ~= false end,
				set = function(v)
					OPT().totemBarShowEarthShield = v
					safecall("UpdateEarthShieldButton"); safecall("ApplyCompactStyle"); notify()
				end })
		end
	end
	return y
end

-- Duration Bars: the same simulated totem row, but every duration / cooldown /
-- pulse option from the Totem Bar > Duration Bars page is live in the card.
function SP.Wizard.BuildDurationBarsStep(card, inner, y)
	local Widgets = ns.Widgets
	local SIZE = 46
	local K = SIZE / 26          -- real totem buttons are 26px; bar/text sizes scale with the icon
	local function px(v) return math.max(1, math.floor(v * K + 0.5)) end
	local ELE = {
		{ r = 0.72, g = 0.52, b = 0.32, dur = 9,  gap = 2.5, off = 0.0, pulse = SP.Wizard.TremorPulse(),
		  icon = "Interface\\Icons\\Spell_Nature_TremorTotem" },                -- Earth: pulsing (Tremor)
		{ r = 1.00, g = 0.36, b = 0.22, dur = 7,  gap = 2.0, off = 3.1,
		  icon = "Interface\\Icons\\Spell_Fire_SealOfFire" },                   -- Fire
		{ r = 0.42, g = 0.58, b = 1.00, dur = 11, gap = 2.5, off = 6.4, cd = 14,
		  icon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental" },        -- Water: has a cooldown (Mana Tide)
		{ r = 0.86, g = 0.88, b = 0.98, dur = 8,  gap = 2.0, off = 1.7,
		  icon = "Interface\\Icons\\Spell_Nature_Windfury" },                   -- Air
	}
	local bar = CreateFrame("Frame", nil, inner); bar:SetPoint("CENTER", inner, "CENTER", 0, 6)
	local slots = {}
	for i, e in ipairs(ELE) do
		local b = CreateFrame("Frame", nil, bar); b:SetSize(SIZE, SIZE)
		local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0, 0, 0, 0.6)
		local icon = b:CreateTexture(nil, "ARTWORK"); icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", -2, 2); icon:SetTexture(e.icon); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		if SP.ShapeIconTexture then SP:ShapeIconTexture(icon, icon, "totem"); SP:ShapeIconTexture(bg, b, "totem") end   -- Totem Bar Icon Shape
		Core:MakeBorder(b, "border")
		local s = { e = e, f = b, icon = icon, t = e.off, wasActive = false }
		-- the time texts sit on a layer above the pulse bar and the sweeps, as on the real bar (on the button
		-- itself they were drawn under them)
		s.th = CreateFrame("Frame", nil, b); s.th:SetAllPoints(b); s.th:SetFrameLevel(b:GetFrameLevel() + 4)
		-- duration bar + its five text slots (mirrors totemProgressBars)
		s.dbg = b:CreateTexture(nil, "BACKGROUND", nil, 1); s.dbg:SetColorTexture(0, 0, 0, 0.6)
		s.dbar = b:CreateTexture(nil, "ARTWORK", nil, 1); SP:SetSPBarColor(s.dbar, "duration", e.r, e.g, e.b, 0.95)
		local function fs(parent) local t = parent:CreateFontString(nil, "OVERLAY", nil, 7); SP:SetSPFont(t, "timers", 8, "OUTLINE"); t:SetTextColor(1, 1, 1); t:Hide(); return t end
		s.txt = { inside_top = fs(s.th), inside_center = fs(s.th), inside_bottom = fs(s.th), above = fs(s.th), below = fs(s.th), icon = fs(s.th), icon_top = fs(s.th), icon_bottom = fs(s.th) }
		s.txt.icon:SetPoint("CENTER", b, "CENTER"); s.txt.icon_top:SetPoint("TOP", b, "TOP", 0, -2); s.txt.icon_bottom:SetPoint("BOTTOM", b, "BOTTOM", 0, 2)
		-- totem cooldown: Clock Sweep + colored remaining text (Water only)
		if e.cd then
			s.cdf = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); s.cdf:SetAllPoints(b); s.cdf:SetDrawEdge(false)
			if s.cdf.SetHideCountdownNumbers then s.cdf:SetHideCountdownNumbers(true) end
			s.cdt = s.th:CreateFontString(nil, "OVERLAY", nil, 7); SP:SetSPFont(s.cdt, "timers", 11, "OUTLINE"); s.cdt:SetPoint("CENTER", b, "CENTER"); s.cdt:Hide()
			-- Vertical sweep; its gray edge follows Sweep Direction and the chosen style.
			s.cdgray = b:CreateTexture(nil, "ARTWORK", nil, 1); s.cdgray:SetPoint("TOPLEFT", icon, "TOPLEFT"); s.cdgray:SetPoint("TOPRIGHT", icon, "TOPRIGHT")
			s.cdgray:SetTexture(e.icon); s.cdgray:SetDesaturated(true); s.cdgray:SetVertexColor(0.5, 0.5, 0.5); s.cdgray:Hide()
			if SP.ShapeIconTexture then SP:ShapeIconTexture(s.cdgray, icon, "totem"); SP:ShapeCooldown(s.cdf, "totem") end   -- Icon Shape
		end
		-- pulse wipe (Earth only): white overlay, plus its text slots
		if e.pulse then
			s.wf = CreateFrame("Frame", nil, b); s.wf:SetFrameLevel(b:GetFrameLevel() + 2)
			s.wipe = s.wf:CreateTexture(nil, "OVERLAY"); SP:SetSPBarColor(s.wipe, "pulse", 1, 1, 1, 0.7)
			-- On Icon (Clock Sweep): the pulse as a sweep filling the icon, as SP:PulseSweepFrame draws it
			s.psw = CreateFrame("Cooldown", nil, s.wf, "CooldownFrameTemplate")
			s.psw:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); s.psw:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
			s.psw:SetDrawEdge(false); if s.psw.SetDrawBling then s.psw:SetDrawBling(false) end
			s.psw:SetHideCountdownNumbers(true); s.psw:SetReverse(true); s.psw.noCooldownCount = true
			s.psw:SetFrameLevel(s.wf:GetFrameLevel()); s.psw:Hide()
			-- the flash at each pulse, as the bar draws it (green glow around the button, sized outward)
			s.flash = b:CreateTexture(nil, "OVERLAY", nil, 7); s.flash:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); SP:ShapeGlow(s.flash, "border")
			s.flash:SetBlendMode("ADD"); s.flash:SetVertexColor(0.4, 1, 0.4); s.flash:SetPoint("CENTER", b, "CENTER", 0, 0)
			s.flash:SetSize(SIZE * 1.8, SIZE * 1.8); s.flash:SetAlpha(0)
			-- the pulse bar's own texts on a layer above it and the sweep (hidden with the bar)
			s.wth = CreateFrame("Frame", nil, s.wf); s.wth:SetAllPoints(s.wf); s.wth:SetFrameLevel(s.wf:GetFrameLevel() + 2)
			s.ptxt = { inside_top = fs(s.wth), inside_center = fs(s.wth), inside_bottom = fs(s.wth), above = fs(s.wth), below = fs(s.wth), on_icon = fs(s.th) }
			s.ptxt.inside_top:SetPoint("TOP", s.wf, "TOP", 0, -1); s.ptxt.inside_bottom:SetPoint("BOTTOM", s.wf, "BOTTOM", 0, 1)
			s.ptxt.inside_center:SetPoint("CENTER", s.wf, "CENTER", 0, 0)
			s.ptxt.above:SetPoint("BOTTOM", s.wf, "TOP", 0, 1); s.ptxt.below:SetPoint("TOP", s.wf, "BOTTOM", 0, -1)
			s.ptxt.on_icon:SetPoint("CENTER", b, "CENTER", 0, -12)
		end
		slots[i] = s
	end

	local function O(k, d) local v = OPT()[k]; if v == nil then return d end; return v end
	local function sideSpace()
		local dp, pp = O("durationBarPosition", "bottom"), O("pulseBarPosition", "on_icon")
		local n = 0
		if dp == "left" or dp == "right" then n = n + px(O("durationBarHeight", 3)) + 2 end
		if pp == "left" or pp == "right" then n = n + px(O("pulseBarSize", 4)) + 2 end
		return n
	end

	-- Re-anchor everything from the current options (called on any change).
	local function layout()
		local dp, ds = O("durationBarPosition", "bottom"), px(O("durationBarHeight", 3))
		local pp, ps = O("pulseBarPosition", "on_icon"), px(O("pulseBarSize", 4))
		local step = SIZE + 14 + sideSpace()
		bar:SetSize(4 * step - 14 - sideSpace(), SIZE)
		for i, s in ipairs(slots) do
			local b = s.f
			b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", (i - 1) * step + math.floor(sideSpace() / 2), 0)
			-- duration bar geometry (same anchors as UpdateTotemProgressBarPositions)
			s.dbg:ClearAllPoints(); s.dbar:ClearAllPoints()
			s.vert = (dp == "left" or dp == "right" or dp == "top_vert" or dp == "bottom_vert")
			if dp == "bottom" then
				s.dbg:SetHeight(ds); s.dbg:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1); s.dbg:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -1)
				s.dbar:SetHeight(ds); s.dbar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1)
			elseif dp == "top" then
				s.dbg:SetHeight(ds); s.dbg:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 1); s.dbg:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 1)
				s.dbar:SetHeight(ds); s.dbar:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 1)
			elseif dp == "bottom_vert" then
				s.dbg:SetSize(ds, SIZE); s.dbg:SetPoint("TOP", b, "BOTTOM", 0, -1)
				s.dbar:SetWidth(ds); s.dbar:SetPoint("TOP", s.dbg, "TOP", 0, 0)
			elseif dp == "top_vert" then
				s.dbg:SetSize(ds, SIZE); s.dbg:SetPoint("BOTTOM", b, "TOP", 0, 1)
				s.dbar:SetWidth(ds); s.dbar:SetPoint("BOTTOM", s.dbg, "BOTTOM", 0, 0)
			elseif dp == "left" then
				s.dbg:SetWidth(ds); s.dbg:SetPoint("TOPRIGHT", b, "TOPLEFT", -1, 0); s.dbg:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -1, 0)
				s.dbar:SetWidth(ds); s.dbar:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -1, 0)
			elseif dp == "right" then
				s.dbg:SetWidth(ds); s.dbg:SetPoint("TOPLEFT", b, "TOPRIGHT", 1, 0); s.dbg:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 1, 0)
				s.dbar:SetWidth(ds); s.dbar:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 1, 0)
			end
			for _, t in pairs(s.txt) do t:ClearAllPoints() end
			s.txt.icon:SetPoint("CENTER", b, "CENTER"); s.txt.icon_top:SetPoint("TOP", b, "TOP", 0, -2); s.txt.icon_bottom:SetPoint("BOTTOM", b, "BOTTOM", 0, 2)
			s.txt.inside_top:SetPoint("TOP", s.dbg, "TOP", 0, -1); s.txt.inside_bottom:SetPoint("BOTTOM", s.dbg, "BOTTOM", 0, 1)
			s.txt.inside_center:SetPoint("CENTER", s.dbg, "CENTER", 0, 0)
			s.txt.above:SetPoint("BOTTOM", s.dbg, "TOP", 0, 1); s.txt.below:SetPoint("TOP", s.dbg, "BOTTOM", 0, -1)
			if dp == "none" then   -- (3.0.9.24, as the totem bar: no bar, the time right under the icon, Above Bar right above it)
				for _, k in ipairs({ "inside_top", "inside_bottom", "inside_center", "below" }) do
					s.txt[k]:ClearAllPoints(); s.txt[k]:SetPoint("TOP", b, "BOTTOM", 0, -1)
				end
				s.txt.above:ClearAllPoints(); s.txt.above:SetPoint("BOTTOM", b, "TOP", 0, 1)
			end
			-- pulse wipe geometry (same anchors as PositionPulseWipe)
			if s.wf then
				local wf, w = s.wf, s.wipe
				wf:ClearAllPoints(); w:ClearAllPoints()
				s.pvert, s.pmax = true, SIZE - 4
				if pp == "on_icon" then
					wf:SetAllPoints(b); w:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2); w:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -2); w:SetHeight(1)
				elseif pp == "above" then
					wf:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 1); wf:SetSize(SIZE, ps); w:SetPoint("LEFT", wf, "LEFT"); w:SetHeight(ps); w:SetWidth(1); s.pvert, s.pmax = false, SIZE
				elseif pp == "above_vert" then
					wf:SetPoint("BOTTOM", b, "TOP", 0, 1); wf:SetSize(ps, SIZE); w:SetPoint("BOTTOMLEFT", wf, "BOTTOMLEFT"); w:SetWidth(ps); w:SetHeight(1); s.pmax = SIZE
				elseif pp == "below" then
					wf:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1); wf:SetSize(SIZE, ps); w:SetPoint("LEFT", wf, "LEFT"); w:SetHeight(ps); w:SetWidth(1); s.pvert, s.pmax = false, SIZE
				elseif pp == "below_vert" then
					wf:SetPoint("TOP", b, "BOTTOM", 0, -1); wf:SetSize(ps, SIZE); w:SetPoint("TOPLEFT", wf, "TOPLEFT"); w:SetWidth(ps); w:SetHeight(1); s.pmax = SIZE
				elseif pp == "left" then
					wf:SetPoint("TOPRIGHT", b, "TOPLEFT", -1, 0); wf:SetSize(ps, SIZE); w:SetPoint("BOTTOMLEFT", wf, "BOTTOMLEFT"); w:SetWidth(ps); w:SetHeight(1); s.pmax = SIZE
				elseif pp == "right" then
					wf:SetPoint("TOPLEFT", b, "TOPRIGHT", 1, 0); wf:SetSize(ps, SIZE); w:SetPoint("BOTTOMLEFT", wf, "BOTTOMLEFT"); w:SetWidth(ps); w:SetHeight(1); s.pmax = SIZE
				end
				-- when the duration bar and pulse bar share a side, stack the pulse text outside it
				if (pp == "above" or pp == "below") then wf:SetFrameLevel(b:GetFrameLevel() + 2) end
			end
		end
	end

	bar:SetScript("OnUpdate", function(_, el)
		-- same size as the Totem Bar step's preview: the bar's Size setting, shrunk only to fit the panel
		local sc = OPT().buffscale or 1
		sc = math.min(sc, (inner:GetHeight() - 20) / math.max(1, bar:GetHeight() + 60), (inner:GetWidth() - 20) / math.max(1, bar:GetWidth() + 60))
		if sc > 0 and math.abs(bar:GetScale() - sc) > 0.01 then bar:SetScale(sc) end
		local dp, tl, ts = O("durationBarPosition", "bottom"), O("durationTextLocation", "none"), px(O("durationTextSize", 8))
		local showCd, cdc = O("showTotemCooldowns", true), OPT().totemCooldownTextColor
		local pp, ptl, pts = O("pulseBarPosition", "on_icon"), O("pulseTimeDisplay", "none"), px(O("pulseTextSize", 8))
		-- Duration Bar / Pulse Bar / Pulse Flash Opacity, as on the real bar
		local dOp, pOp, fOp = O("durationBarOpacity", 1), O("pulseBarOpacity", 1), O("pulseFlashOpacity", 1)
		local fc = OPT().pulseFlashColor   -- Pulse Flash Color (green by default)
		-- Only Show Pulse Bars / Pulse Flash for Specific Totems: the sample pulsing totem is Tremor
		local po = OPT()
		local barOn = not (po.pulseOnlySome and po.pulseTotemsOff and po.pulseTotemsOff.Tremor)
		local flashOn = not (po.pulseFlashOnlySome and po.pulseFlashTotemsOff and po.pulseFlashTotemsOff.Tremor)
		for _, s in ipairs(slots) do
			s.dbg:SetAlpha(SP:DurationTrackAlpha(dOp)); s.dbar:SetAlpha(dOp)   -- Duration Bar Background: no track
			local e = s.e
			s.t = s.t + el
			local cycle = e.dur + e.gap
			if s.t >= cycle then s.t = s.t - cycle end
			local active = s.t < e.dur
			local remain = active and (e.dur - s.t) or 0
			local pct = active and (remain / e.dur) or 0
			-- duration bar
			local showBar = active and dp ~= "none"
			s.dbg:SetShown(showBar); s.dbar:SetShown(showBar)
			if showBar then
				if s.vert then s.dbar:SetHeight(math.max(1, SIZE * pct)) else s.dbar:SetWidth(math.max(1, SIZE * pct)) end
			end
			for k, t in pairs(s.txt) do
				local on = active and tl == k   -- (3.0.9.24: with the bar on None too)
				t:SetShown(on)
				if on then
					if t._spSize ~= ts then SP:SetSPFont(t, "timers", ts, "OUTLINE"); t._spSize = ts end   -- not every frame
					t:SetText(tostring(math.ceil(remain)))
				end
			end
			-- totem cooldown (starts when the totem is dropped)
			if s.cdf then
				local cdStyleOpt = O("totemCooldownSweep", "radial")
				local vertical = (cdStyleOpt == "vertical" or cdStyleOpt == "reverse")
				if active and not s.wasActive then s.cdStart = GetTime(); s.cdStyle = nil end
				local cdRemain = s.cdStart and (s.cdStart + e.cd - GetTime()) or 0
				if showCd and cdRemain > 0 then
					local style = cdStyleOpt
					if s.cdStyle ~= style then
						s.cdStyle = style
						if vertical then s.cdf:Clear() else s.cdf:SetCooldown(s.cdStart, e.cd) end
					end
					if vertical then
						local dep = (cdStyleOpt == "reverse") and (cdRemain / e.cd) or (1 - cdRemain / e.cd)
						PaintVerticalSweep(s.cdgray, s.icon, SIZE - 4, dep, cdStyleOpt, OPT().totemCooldownSweepDirection)
					else s.cdgray:Hide() end
					if O("totemCooldownText", true) ~= false then
						s.cdt:SetText(tostring(math.ceil(cdRemain))); s.cdt:Show()
						if cdc then s.cdt:SetTextColor(cdc.r or 1, cdc.g or 1, cdc.b or 1) else s.cdt:SetTextColor(1, 1, 1) end
					else s.cdt:Hide() end
				else
					s.cdt:Hide(); s.cdgray:Hide(); s.cdf:Clear(); s.cdStyle = nil
				end
			end
			-- pulse wipe: fills up to the next pulse, then resets
			if s.wf then
				local vis = active and pp ~= "none"
				s.wf:SetShown(vis and barOn)
				if vis and barOn and pp == "on_icon" and O("pulseOnIconSweep", false) then
					-- On Icon (Clock Sweep): restarted at each pulse, the engine draws it in between
					s.wipe:Hide()
					local n = math.floor(s.t / e.pulse)
					if s.pswN ~= n then s.pswN = n; s.psw:SetCooldown(GetTime() - (s.t % e.pulse), e.pulse) end
					if s.pswA ~= pOp then s.pswA = pOp; s.psw:SetSwipeColor(1, 1, 1, 0.7 * pOp) end
					s.psw:Show()
				else
					s.psw:Hide(); s.pswN = nil
					if vis and barOn then
						local prog = (s.t % e.pulse) / e.pulse
						local size = math.max(1, s.pmax * prog)
						if s.pvert then s.wipe:SetHeight(size) else s.wipe:SetWidth(size) end
						s.wipe:SetShown(prog > 0.02); s.wipe:SetAlpha(pOp)
					end
				end
				-- the flash: bright at the pulse, gone after 15% of the cycle (0% = off)
				if s.flash then
					local prog = (s.t % e.pulse) / e.pulse
					local k = (vis and flashOn and fOp > 0 and prog < 0.15) and (1 - prog / 0.15) or 0
					if fc then s.flash:SetVertexColor(fc.r or 0.4, fc.g or 1, fc.b or 0.4) else s.flash:SetVertexColor(0.4, 1, 0.4) end
					s.flash:SetAlpha(0.9 * k * fOp)
				end
				for k, t in pairs(s.ptxt) do
					local on = active and barOn and ptl == k and (k == "on_icon" or pp ~= "none")
					t:SetShown(on)
					if on then
						if t._spSize ~= pts then SP:SetSPFont(t, "timers", pts, "OUTLINE"); t._spSize = pts end   -- not every frame
						t:SetText(string.format("%.1f", e.pulse - (s.t % e.pulse)))
					end
				end
			end
			s.wasActive = active
		end
	end)

	if SP.Wizard.previewOnly then layout(); return y end
	if OPT().compactStyle then
		-- Compact style draws duration and pulse inside its lines; say so up front.
		local calW = card:GetWidth() - 36 - 24
		local callout = CreateFrame("Frame", nil, card); callout:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); callout:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
		Core:SolidTex(callout, "warn", "BACKGROUND", 0.10); Core:MakeBorder(callout, "warn")
		local body = callout:CreateFontString(nil, "OVERLAY"); body:SetFontObject(Core.fonts.row); body:SetPoint("TOPLEFT", callout, "TOPLEFT", 12, -10); body:SetWidth(calW); body:SetJustifyH("LEFT"); body:SetWordWrap(true)
		body:SetText("You picked the Compact style, which draws duration and pulse inside its lines. The options below only apply to the icon styles (Normal, TotemTimers Style, Dynamic, Single Totem).")
		callout:SetHeight(20 + body:GetStringHeight())
		y = y + callout:GetHeight() + 14
	end
	-- ---- controls (same widget kit as the options screen) ----
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		opts.onChanged = function() layout() end
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(...) for _, fn in ipairs({ ... }) do safecall(fn) end; notify(); layout() end
	row("Dropdown", { label = "Bar position", get = function() return O("durationBarPosition", "bottom") end,
		set = function(v) OPT().durationBarPosition = v; upd("UpdateTotemProgressBarPositions", "UpdateMiniTotemBar") end,
		values = function() return { none = "None", bottom = "Bottom (Horizontal)", bottom_vert = "Bottom (Vertical)", top = "Top (Horizontal)", top_vert = "Top (Vertical)", left = "Left", right = "Right" } end,
		order = function() return { "none", "bottom", "bottom_vert", "top", "top_vert", "left", "right" } end })
	row("Slider", { label = "Bar size", min = 2, max = 26, step = 1, get = function() return O("durationBarHeight", 3) end,
		set = function(v) OPT().durationBarHeight = v; upd("UpdateTotemProgressBarHeight") end })
	row("Dropdown", { label = "Show duration", get = function() return O("durationTextLocation", "none") end,
		set = function(v) OPT().durationTextLocation = v; upd("UpdateTotemProgressBarPositions", "UpdateTotemProgressBars") end,
		values = function() return { none = "None", inside_top = "Inside Bar (Top)", inside_center = "Inside Bar (Center)", inside_bottom = "Inside Bar (Bottom)", above = "Above Bar", below = "Below Bar", icon_top = "On Icon (Top)", icon = "On Icon (Center)", icon_bottom = "On Icon (Bottom)" } end,
		order = function() return { "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "icon_top", "icon", "icon_bottom" } end })
	row("Slider", { label = "Text size", min = 6, max = 20, step = 1, get = function() return O("durationTextSize", 8) end,
		set = function(v) OPT().durationTextSize = v; upd("UpdateTotemProgressBarPositions", "UpdateTotemProgressBars") end })
	row("Toggle", { label = "Show totem cooldowns", get = function() return O("showTotemCooldowns", true) end,
		set = function(v) OPT().showTotemCooldowns = v; upd("SetupTotemProgressBars"); RefreshSweepRows() end })
	row("Dropdown", { label = "Cooldown style", disabled = function() return O("showTotemCooldowns", true) == false end,
		get = function() return O("totemCooldownSweep", "radial") end,
		set = function(v) OPT().totemCooldownSweep = v; upd("UpdateTotemCooldowns"); RefreshSweepRows() end,
		values = function() return { radial = "Clock Sweep", vertical = "Vertical - Grays Out", reverse = "Vertical - Fills Back In" } end, order = function() return { "radial", "vertical", "reverse" } end })
	if O("showTotemCooldowns", true) and O("totemCooldownSweep", "radial") ~= "radial" then
		row("Dropdown", { label = "Sweep Direction", desc = "Where the gray (Grays Out) or color (Fills Back In) starts.",
			get = function() return OPT().totemCooldownSweepDirection or (OPT().totemCooldownSweep == "reverse" and "bottom" or "top") end,
			set = function(v) OPT().totemCooldownSweepDirection = v; upd("UpdateTotemCooldowns"); safecall("RefreshBlizzardTotemBar") end,
			values = function() return { top = "From The Top", bottom = "From The Bottom" } end, order = function() return { "top", "bottom" } end })
	end
	row("Toggle", { label = "Show cooldown time", desc = "The remaining seconds on the totem. Off = just the swipe.",
		disabled = function() return O("showTotemCooldowns", true) == false end,
		get = function() return O("totemCooldownText", true) ~= false end,
		set = function(v) OPT().totemCooldownText = v; upd("UpdateTotemCooldowns"); Widgets:RefreshAll(card) end })
	row("Color", { label = "Cooldown text color", disabled = function() return O("showTotemCooldowns", true) == false or O("totemCooldownText", true) == false end,
		get = function() local c = OPT().totemCooldownTextColor; if c then return c.r or 1, c.g or 1, c.b or 1 end; return 1, 1, 1 end,
		set = function(r, g, b) OPT().totemCooldownTextColor = OPT().totemCooldownTextColor or {}; local c = OPT().totemCooldownTextColor; c.r, c.g, c.b = r, g, b; upd("ApplyTotemCooldownTextColor") end })
	-- On Icon (Clock Sweep) is saved as On Icon plus pulseOnIconSweep, as on Totem Bar > Duration Bars
	row("Dropdown", { label = "Pulse position", get = function()
			local pos = O("pulseBarPosition", "on_icon")
			if pos == "on_icon" and O("pulseOnIconSweep", false) then return "on_icon_sweep" end
			return pos
		end,
		set = function(v)
			OPT().pulseOnIconSweep = (v == "on_icon_sweep") or nil
			OPT().pulseBarPosition = (v == "on_icon_sweep") and "on_icon" or v
			upd("UpdatePulseBarPositions")
		end,
		values = function() return { none = "None", on_icon = "On Icon (Sliding Bar)", on_icon_sweep = "On Icon (Clock Sweep)", above = "Above (Horizontal)", above_vert = "Above (Vertical)", below = "Below (Horizontal)", below_vert = "Below (Vertical)", left = "Left", right = "Right" } end,
		order = function() return { "none", "on_icon", "on_icon_sweep", "above", "above_vert", "below", "below_vert", "left", "right" } end })
	row("Slider", { label = "Pulse size", min = 2, max = 26, step = 1, get = function() return O("pulseBarSize", 4) end,
		set = function(v) OPT().pulseBarSize = v; upd("UpdatePulseBarPositions") end })
	row("Dropdown", { label = "Pulse time", get = function() return O("pulseTimeDisplay", "none") end,
		set = function(v) OPT().pulseTimeDisplay = v; upd("UpdatePulseBarPositions") end,
		values = function() return { none = "None", inside_top = "Inside Bar (Top)", inside_center = "Inside Bar (Center)", inside_bottom = "Inside Bar (Bottom)", above = "Above Bar", below = "Below Bar", on_icon = "On Icon" } end,
		order = function() return { "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "on_icon" } end })
	row("Slider", { label = "Pulse text size", min = 6, max = 20, step = 1, get = function() return O("pulseTextSize", 8) end,
		set = function(v) OPT().pulseTextSize = v; upd("UpdatePulseBarPositions") end })
	local endY = y

	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Tremor (left) shows the white pulse bar. Mana Tide (third) shows a totem cooldown. Change anything on the left and watch it here.")
	layout()
	return endY
end

-- Earth Shield Tracker: the REAL tracker frame, borrowed into the preview and
-- fed a simulated raid, with every option from its settings page live.
function SP.Wizard.BuildESTrackerStep(card, inner, y)
	local Widgets = ns.Widgets
	local function es() SP:EnsureProfileTable("esTracker"); return SP.opt.esTracker end
	local function get(k, d) local t = SP.opt.esTracker; local v = t and t[k]; if v == nil then return d end; return v end

	-- Borrow the real frame; re-fit whenever its size changes (options or the
	-- simulation adding / removing shields).
	inner.previewInsetBottom = 60   -- keep the caption strip clear
	inner.previewMaxScale = 1.4     -- close to life size
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("estracker", inner) end end
	C_Timer.After(0.02, fit)
	local watcher, lastW, lastH, acc = CreateFrame("Frame", nil, inner), 0, 0, 0
	watcher:SetScript("OnUpdate", function(_, e)
		acc = acc + e; if acc < 0.25 then return end; acc = 0
		local f = SP.esTrackerFrame
		if f and f:GetParent() == inner then
			local w, h = f:GetWidth(), f:GetHeight()
			if w ~= lastW or h ~= lastH then lastW, lastH = w, h; fit() end
		end
	end)

	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Three shamans, three Earth Shields. Watch charges get used up, a shield drop off, and its shaman put it back.")

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(...) for _, fn in ipairs({ ... }) do safecall(fn) end; notify(); fit() end
	row("Slider", { label = "Icon size", min = 20, max = 60, step = 4, get = function() return get("iconSize", 40) end,
		set = function(v) es().iconSize = v; upd("UpdateESTrackerFrame") end })
	row("Slider", { label = "Opacity", min = 0.2, max = 1.0, step = 0.1, get = function() return get("opacity", 1.0) end,
		set = function(v) es().opacity = v; upd("UpdateESTrackerOpacity") end })
	row("Toggle", { label = "Vertical layout", get = function() return get("vertical", false) end,
		set = function(v) es().vertical = v; upd("UpdateESTrackerFrame", "UpdateESTrackerBorder") end })
	row("Toggle", { label = "Hide caster names", get = function() return get("hideNames", false) end,
		set = function(v) es().hideNames = v; upd("UpdateESTrackerFrame") end })
	row("Toggle", { label = "Hide charge counts", get = function() return get("hideCharges", false) end,
		set = function(v) es().hideCharges = v; upd("UpdateESTrackerFrame") end })
	row("Toggle", { label = "Hide border and title", get = function() return get("hideBorder", false) end,
		set = function(v) es().hideBorder = v; upd("UpdateESTrackerBorder") end })
	return y
end

-- Shield Charges: both real number frames borrowed side by side, charges
-- ticking down through their color thresholds, options live in the card.
function SP.Wizard.BuildShieldChargesStep(card, inner, y)
	local Widgets = ns.Widgets
	local function sc() SP:EnsureProfileTable("shieldChargeDisplay"); return SP.opt.shieldChargeDisplay end
	local function get(k, d) local t = SP.opt.shieldChargeDisplay; local v = t and t[k]; if v == nil then return d end; return v end
	-- (3.0.8) each shield owns its settings: the tour's rows read Lightning Shield's and set every shield
	local SH = { "LS", "WS", "ES" }
	local function sget(name) return SP.ShieldOpt and SP:ShieldOpt("LS", name) end
	local function sset(name, v) if SP.SetShieldOpt then for _, sh in ipairs(SH) do SP:SetShieldOpt(sh, name, v) end end end
	local HIDE_SHOW = { up = { false, true }, always = { false, false }, fightsUp = { true, true }, fights = { true, false } }
	local function hideFlag(i) local h = HIDE_SHOW[sget("show") or "up"] or HIDE_SHOW.up; return h[i] end
	local function setHide(i, v)
		if not SP.SetShieldOpt then return end
		for _, sh in ipairs(SH) do
			local h = HIDE_SHOW[SP:ShieldOpt(sh, "show")] or HIDE_SHOW.up
			local hoc, hns = h[1], h[2]
			if i == 1 then hoc = v and true or false else hns = v and true or false end
			SP:SetShieldOpt(sh, "show", (hoc and (hns and "fightsUp" or "fights")) or (hns and "up" or "always"))
		end
	end

	local resto = state.role == "restoration"
	if not resto or SP.ESTrackerUnavailable then sc().showEarthShield = false end   -- Enhancement / Elemental cannot cast Earth Shield; Forever has none
	inner.previewInsetBottom = 60
	inner.previewMaxScale = 1.0     -- the Scale option is the real size control
	local lblL = inner:CreateFontString(nil, "OVERLAY"); lblL:SetFontObject(Core.fonts.rowDim); lblL:SetText("Lightning / Water Shield")
	local lblR = inner:CreateFontString(nil, "OVERLAY"); lblR:SetFontObject(Core.fonts.rowDim); lblR:SetText("Earth Shield on target")
	local function fit()
		if not (inner:IsShown() and inner:GetWidth() > 0) then return end
		SP:ShowPreview("shieldcharges", inner)
		local p, e = SP.shieldChargeFrames and SP.shieldChargeFrames.player, SP.shieldChargeFrames and SP.shieldChargeFrames.earth
		-- Measure the rendered parts (number, icon, charge bar) so both displays
		-- always sit inside the box at their true size; only the spacing between
		-- them adapts.
		local hw, above, below = 15, 24, 24
		for _, f in ipairs({ p, e }) do
			if f and SP.ShieldChargeDisplayExtent then
				local w, a, b = SP:ShieldChargeDisplayExtent(f)
				hw, above, below = math.max(hw, w), math.max(above, a), math.max(below, b)
			end
		end
		local halfW = hw + 12
		local dx = math.max(70, halfW + 16)
		dx = math.max(halfW, math.min(dx, inner:GetWidth() / 2 - halfW - 10))
		local showE = resto and get("showEarthShield", true) ~= false
		if e then e:SetShown(showE) end
		if not showE then dx = 0 end        -- one number: center it
		local cy = math.min(140, inner:GetHeight() / 2 - above - 16)   -- well above the staged character's head
		if p then p:ClearAllPoints(); p:SetPoint("CENTER", inner, "CENTER", -dx, cy) end
		if e then e:ClearAllPoints(); e:SetPoint("CENTER", inner, "CENTER", dx, cy) end
		local ly = cy - below - 8
		lblL:ClearAllPoints(); lblL:SetPoint("TOP", inner, "CENTER", -dx, ly)
		lblR:ClearAllPoints(); lblR:SetPoint("TOP", inner, "CENTER", dx, ly)
		lblL:SetShown(sget("enabled") ~= false or (SP.ShieldOpt and SP:ShieldOpt("WS", "enabled")) or false); lblR:SetShown(showE)
	end
	C_Timer.After(0.02, fit)
	SP.Wizard._shieldFit = fit

	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Charges are being used up: blue / green while healthy, yellow when getting low, red when almost gone, then the shield is re-applied.")

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd() notify(); if SP.ShieldChargesDemo then SP:ShieldChargesDemo(true) end; fit() end
	-- the look: same options and rules as Settings > Shield Charges (the number
	-- can only be off while the icon or the charge bar is on)
	local function other(k) return sget(k) and true or false end
	row("Toggle", { label = "Show shield icon", desc = "The shield's icon with the charge count on it. Grayed out while no shield is up.",
		get = function() return other("icon") end,
		set = function(v) sset("icon", v); upd(); Widgets:RefreshAll(card) end })
	row("Toggle", { label = "Show number", desc = "The charge count as a number. It can only be off while the icon or the charge bar is on.",
		disabled = function() return not (other("icon") or other("bar")) end,
		get = function() return sget("number") ~= false end,
		set = function(v) sset("number", v); upd(); Widgets:RefreshAll(card) end })
	row("Dropdown", { label = "Number position", desc = "Where the number sits on the icon.",
		disabled = function() return not (other("icon") and sget("number") ~= false) end,
		get = function() return sget("numberPosition") or "center" end,
		set = function(v) sset("numberPosition", v); upd() end,
		values = function() return { center = "Center", corner = "Bottom-right corner" } end, order = function() return { "center", "corner" } end })
	row("Toggle", { label = "Show charge bar", desc = "A bar under the display with one segment per charge, filled to the charges left.",
		get = function() return other("bar") end,
		set = function(v) sset("bar", v); upd(); Widgets:RefreshAll(card) end })
	row("Slider", { label = "Size", min = 0.5, max = 3.0, step = 0.1, get = function() return sget("scale") or 1.0 end,
		set = function(v) sset("scale", v); upd() end })
	row("Slider", { label = "Opacity", min = 0.1, max = 1.0, step = 0.1, get = function() return sget("opacity") or 1.0 end,
		set = function(v) sset("opacity", v); upd() end })
	row("Toggle", { label = "Hide out of combat", get = function() return hideFlag(1) end,
		set = function(v) setHide(1, v); upd() end })
	row("Toggle", { label = "Hide when no shield is up", get = function() return hideFlag(2) end,
		set = function(v) setHide(2, v); upd() end })
	return y
end

-- Totem Twisting: a life-size Air button running the real twist cycle
-- (Windfury down -> countdown on the icon -> twist totem -> re-drop before 0),
-- with every twisting option live in the card.
function SP.Wizard.BuildTwistingStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._twistCard = card
	local WF = "Interface\\Icons\\Spell_Nature_Windfury"
	local S = 1.5                       -- preview zoom (button is 40px in game)
	local SIZE = math.floor(40 * S)
	local function twistIcon() return SP.GetTwistTotemIcon and SP:GetTwistTotemIcon() or "Interface\\Icons\\Spell_Nature_InvisibilityTotem" end
	local function twistName() return SP.GetTwistTotemName and SP:GetTwistTotemName() or "Grace of Air Totem" end

	local btn = CreateFrame("Frame", nil, inner); btn:SetSize(SIZE, SIZE); btn:SetPoint("CENTER", inner, "CENTER", 0, 40)
	local bg = btn:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(btn); bg:SetColorTexture(0, 0, 0, 0.6)
	local icon = btn:CreateTexture(nil, "ARTWORK"); icon:SetPoint("TOPLEFT", 2, -2); icon:SetPoint("BOTTOMRIGHT", -2, 2); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	Core:MakeBorder(btn, "border")
	local glows = {}
	for i = 1, 3 do
		local g = btn:CreateTexture(nil, "OVERLAY", nil, 7); local o = (6 + i * 4) * S
		g:SetPoint("TOPLEFT", btn, "TOPLEFT", -o, o); g:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", o, -o)
		g:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); SP:ShapeGlow(g, "border"); g:SetBlendMode("ADD"); g:SetVertexColor(0.4, 1, 0.4); g:SetAlpha(0)
		glows[i] = g
	end
	local key = btn:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(key, "labels", math.floor(9 * S), "OUTLINE", "Fonts\\ARIALN.TTF"); key:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 1, 0); key:SetText("S-4"); key:SetTextColor(0.9, 0.9, 0.9)
	local timer = btn:CreateFontString(nil, "OVERLAY", nil, 7); SP:SetSPFont(timer, "timers", math.floor(16 * S), "OUTLINE"); timer:SetPoint("CENTER", btn, "CENTER", 0, 0)
	local status = inner:CreateFontString(nil, "OVERLAY"); status:SetFontObject(Core.fonts.row); status:SetPoint("TOP", btn, "BOTTOM", 0, -18 - 10 * S)
	status:SetWidth(inner:GetWidth() - 40); status:SetJustifyH("CENTER"); status:SetWordWrap(true)
	local sub = inner:CreateFontString(nil, "OVERLAY"); sub:SetFontObject(Core.fonts.rowDim); sub:SetPoint("TOP", status, "BOTTOM", 0, -6)
	sub:SetWidth(inner:GetWidth() - 40); sub:SetJustifyH("CENTER"); sub:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("The Air slot always shows the totem to cast NEXT. The number is how long the Windfury buff has left.")

	-- Simulation of one twist cycle: WF at 0s, twist totem at 1.5s, buff runs
	-- out at 10s (the real TWIST_WINDOW), a short pause, repeat.
	local WINDOW = SP.TWIST_WINDOW or 10
	local t, soundPlayed = 0, false
	local function offState()
		icon:SetTexture(WF); icon:SetDesaturated(true); timer:SetText("")
		for _, g in ipairs(glows) do g:SetAlpha(0) end
		status:SetText("Twisting is off"); sub:SetText("Turn it on to see the cycle.")
	end
	btn:SetScript("OnUpdate", function(_, e)
		if not SP.opt.enableTotemTwisting then offState(); return end
		icon:SetDesaturated(false)
		t = t + e
		local cycle = WINDOW + 2.5
		if t >= cycle then t = 0; soundPlayed = false end
		local remaining = WINDOW - t
		local twistDown = t >= 1.5
		icon:SetTexture(twistDown and WF or twistIcon())
		if remaining > 0 then
			local fmt = SP.opt.twistTimerNoDecimals and "%.0f" or "%.1f"
			timer:SetText(string.format(fmt, remaining))
			if remaining <= 1 then timer:SetTextColor(1, 0.2, 0.2) elseif remaining <= 3 then timer:SetTextColor(1, 1, 0.2) else timer:SetTextColor(1, 1, 1) end
			local pulse = 0.55 + 0.45 * math.sin(GetTime() * 4)
			for i, g in ipairs(glows) do g:SetAlpha(pulse * (1.1 - i * 0.2)) end
			if SP.opt.twistSoundEnabled and not soundPlayed and remaining <= (SP.opt.twistSoundThreshold or 3) then
				soundPlayed = true
				if SP.PlaySoundWithVolume and SP.GetSoundFile then
					pcall(SP.PlaySoundWithVolume, SP, SP:GetSoundFile(SP.opt.twistSoundName or "Raid Warning"), SP.opt.twistSoundVolume or 100, true)
				end
			end
			if twistDown then
				status:SetText("|cffffffff" .. twistName() .. "|r is down - re-drop Windfury before the timer hits 0")
				sub:SetText("Your group keeps the Windfury buff the whole time.")
			else
				status:SetText("Windfury is down - drop |cffffffff" .. twistName() .. "|r now")
				sub:SetText("The 10 second Windfury buff has started ticking.")
			end
		else
			timer:SetText(""); for _, g in ipairs(glows) do g:SetAlpha(0) end
			status:SetText("|cffff4040Windfury buff expired|r"); sub:SetText("Drop Windfury again to restart the cycle.")
		end
	end)

	-- ---- options (same widget kit as the settings page) ----
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function twistValues()
		local v = {}
		for idx, spellID in pairs(SP.AirTotems or {}) do
			local forever = SPCompat.FOREVER
			local exists = not forever or not (SPCompat and SPCompat.SpellExists) or SPCompat.SpellExists(spellID)
			if exists and SP.TwistTotemIcons and SP.TwistTotemIcons[idx] then
				local fallback = forever and SP.TotemNames and SP.TotemNames[4] and SP.TotemNames[4][idx]
				v[idx] = GetSpellInfo(spellID) or fallback or ("Air totem " .. idx)
			end
		end
		return v
	end
	local function twistOrder() local o = {}; for k in pairs(twistValues()) do o[#o + 1] = k end; table.sort(o); return o end
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	local function soundList() return LSM and LSM:List("sound") or { "Raid Warning" } end
	local function soundValues() local v = {}; for _, n in ipairs(soundList()) do v[n] = n end; return v end
	local function disabled() return not SP.opt.enableTotemTwisting end
	local function noSound() return not SP.opt.enableTotemTwisting or not SP.opt.twistSoundEnabled end

	row("Dropdown", { label = "Twist totem", disabled = disabled, get = function() return SP.opt.twistTotem or 2 end,
		set = function(v) SP.opt.twistTotem = v; safecall("UpdateMiniTotemBar"); safecall("UpdateSPMacros"); notify() end,
		values = twistValues, order = twistOrder })
	row("Toggle", { label = "Whole seconds", desc = "Show the twist countdown as whole seconds instead of decimals (8 instead of 8.3)", disabled = disabled, get = function() return SP.opt.twistTimerNoDecimals and true or false end,
		set = function(v) SP.opt.twistTimerNoDecimals = v; notify() end })
	row("Toggle", { label = "Warning sound", desc = "Play a sound shortly before the Windfury buff runs out", disabled = disabled, get = function() return SP.opt.twistSoundEnabled and true or false end,
		set = function(v) SP.opt.twistSoundEnabled = v; notify(); Widgets:RefreshAll(card) end })
	row("Slider", { label = "Warn at (sec)", desc = "How many seconds of Windfury buff are left when the sound plays", min = 0, max = 10, step = 1, disabled = noSound, get = function() return SP.opt.twistSoundThreshold or 3 end,
		set = function(v) SP.opt.twistSoundThreshold = v; notify() end })
	row("Dropdown", { label = "Sound", disabled = noSound, get = function() return SP.opt.twistSoundName or "Raid Warning" end,
		set = function(v) SP.opt.twistSoundName = v; notify() end,
		values = soundValues, order = soundList })
	row("Slider", { label = "Volume", min = 0, max = 100, step = 1, disabled = noSound, get = function() return SP.opt.twistSoundVolume or 100 end,
		set = function(v) SP.opt.twistSoundVolume = v; notify() end })
	row("Button", { label = "Hear it", buttonText = "Test sound", disabled = noSound,
		func = function()
			if SP.PlaySoundWithVolume and SP.GetSoundFile then
				pcall(SP.PlaySoundWithVolume, SP, SP:GetSoundFile(SP.opt.twistSoundName or "Raid Warning"), SP.opt.twistSoundVolume or 100, true)
			end
		end })
	return y
end

-- Windfury Companion: explain the melee-side WeakAura, show what it unlocks on
-- the Air slot, and hand out the import string / link.
function SP.Wizard.BuildWFCompanionStep(card, inner, y)
	local comp = SP.Companions and SP.Companions.windfury

	-- ---- preview: the Air slot without / with a melee running the aura ----
	-- Drawn exactly like the Party Buff Tracker mock, from the SAME options the
	-- user just chose there (dots on/off + position, numbers on/off + size +
	-- element color + on-icon vs separate frame).
	local SIZE = 46
	local ROGUE = { r = 1.00, g = 0.96, b = 0.41 }
	local AIR = { 1.0, 1.0, 1.0 }
	local function airSlot(x, yy)
		local ZOOM = 1.4
		local holder = CreateFrame("Frame", nil, inner); holder:SetSize(SIZE * ZOOM, SIZE * ZOOM); holder:SetPoint("CENTER", inner, "CENTER", x, yy)
		local b = CreateFrame("Frame", nil, holder); b:SetSize(SIZE, SIZE); b:SetPoint("CENTER", holder, "CENTER"); b:SetScale(ZOOM)
		local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0, 0, 0, 0.6)
		local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2)
		ic:SetTexture("Interface\\Icons\\Spell_Nature_Windfury"); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		Core:MakeBorder(b, "border")
		local key = b:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(key, "labels", 9, "OUTLINE", "Fonts\\ARIALN.TTF"); key:SetPoint("TOPRIGHT", b, "TOPRIGHT", 1, 0); key:SetText("S-4"); key:SetTextColor(0.9, 0.9, 0.9)
		local dots, rings = {}, {}
		for d = 1, 4 do
			local ring = b:CreateTexture(nil, "OVERLAY", nil, 6); ring:SetTexture(SP:DotTexture()); ring:SetVertexColor(0, 0, 0, 0.9); ring:Hide()
			local dot = b:CreateTexture(nil, "OVERLAY", nil, 7); dot:SetTexture(SP:DotTexture()); dot:SetSize(6, 6); dot:Hide()
			ring:SetPoint("CENTER", dot, "CENTER"); dots[d] = dot; rings[d] = ring
		end
		local n = b:CreateFontString(nil, "OVERLAY", nil, 7); n:SetPoint("CENTER", b, "CENTER", 0, 0); n:Hide()
		-- separate counter frame (if the user chose that style)
		local cf = CreateFrame("Frame", nil, holder); cf:SetSize(40, 40); cf:SetPoint("TOP", b, "BOTTOM", 0, -6); cf:Hide()
		local cbg = cf:CreateTexture(nil, "BACKGROUND"); cbg:SetAllPoints(cf); cbg:SetColorTexture(0, 0, 0, 0.7); Core:MakeBorder(cf, "border")
		local ct = cf:CreateFontString(nil, "OVERLAY"); ct:SetPoint("CENTER", cf, "CENTER", 0, 0)
		local cl = cf:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(cl, "labels", 9, "OUTLINE"); cl:SetPoint("BOTTOM", cf, "BOTTOM", 0, 4); cl:SetText("Air"); cl:SetTextColor(unpack(AIR))
		return { holder = holder, f = b, dots = dots, rings = rings, n = n, cf = cf, cbg = cbg, ct = ct, cl = cl }
	end
	local function placeDots(sl)
		local pos = SP.opt.partyDotPosition or "corners"
		local size, gap = math.floor((SP.opt.partyDotSize or 5) * 1.2 + 0.5), 2
		local span = 4 * size + 3 * gap
		for d = 1, 4 do
			local dot, along = sl.dots[d], (d - 1) * (size + gap)
			dot:SetSize(size, size); sl.rings[d]:SetSize(size + 2, size + 2)
			dot:ClearAllPoints()
			if pos == "above" then dot:SetPoint("BOTTOMLEFT", sl.f, "TOP", along - span / 2, 2)
			elseif pos == "below" then dot:SetPoint("TOPLEFT", sl.f, "BOTTOM", along - span / 2, -2)
			elseif pos == "left" then dot:SetPoint("TOPRIGHT", sl.f, "LEFT", -2, span / 2 - along)
			elseif pos == "right" then dot:SetPoint("TOPLEFT", sl.f, "RIGHT", 2, span / 2 - along)
			elseif d == 1 then dot:SetPoint("TOPLEFT", sl.f, "TOPLEFT", 1, -1)
			elseif d == 2 then dot:SetPoint("TOPRIGHT", sl.f, "TOPRIGHT", -1, -1)
			elseif d == 3 then dot:SetPoint("BOTTOMLEFT", sl.f, "BOTTOMLEFT", 1, 1)
			else dot:SetPoint("BOTTOMRIGHT", sl.f, "BOTTOMRIGHT", -1, 1) end
		end
	end
	-- paint a slot: `known` = the rogue runs the companion (dot 1 is the rogue)
	local function paint(sl, known)
		local rc = SP.opt.rangeCounter or {}
		-- always dots + numbers on this page so the two slots read differently
		local showDots, showNum = true, true
		local separate = rc.location == "unlocked"
		local fontSize, useEle = rc.fontSize or 14, rc.useElementColors ~= false
		for d = 1, 4 do sl.dots[d]:Hide(); sl.rings[d]:Hide() end
		if known and showDots then
			sl.dots[1]:SetVertexColor(ROGUE.r, ROGUE.g, ROGUE.b); sl.dots[1]:Show()
			sl.rings[1]:SetShown(SP.opt.partyDotOutline ~= false)
		end
		local count = known and 1 or 0
		if showNum and not separate then
			SP:SetSPFont(sl.n, "labels", fontSize, "OUTLINE")
			if useEle then sl.n:SetTextColor(unpack(AIR)) else sl.n:SetTextColor(1, 1, 1) end
			sl.n:SetText(tostring(count)); sl.n:Show()
		else sl.n:Hide() end
		if separate then
			sl.cf:Show(); sl.cf:SetScale(rc.scale or 1.0); sl.cf:SetAlpha(rc.opacity or 1.0)
			sl.cbg:SetShown(not rc.hideFrame); Core:SetBorderColor(sl.cf, rc.hideFrame and "windowBg" or "border")
			sl.cl:SetShown(not rc.hideLabel)
			if rc.hideFrame and rc.hideLabel then sl.cf:SetSize(30, 25) elseif rc.hideLabel then sl.cf:SetSize(40, 35) else sl.cf:SetSize(40, 40) end
			SP:SetSPFont(sl.ct, "labels", fontSize, "OUTLINE")
			if useEle then sl.ct:SetTextColor(unpack(AIR)) else sl.ct:SetTextColor(1, 1, 1) end
			sl.ct:SetText(tostring(count))
		else sl.cf:Hide() end
	end
	-- Two rows: icon on the left, its explanation to the right (full width).
	local IX = -(inner:GetWidth() / 2) + 70
	local without = airSlot(IX, 105)
	local with    = airSlot(IX, -35)
	local textW = inner:GetWidth() - 170
	local function cap(anchor, text, color)
		local t = inner:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row); t:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 26, -4)
		t:SetWidth(textW); t:SetJustifyH("LEFT"); t:SetWordWrap(true); t:SetText(text); if color then t:SetTextColor(Core:Color(color)) end
		return t
	end
	local c1 = cap(without.holder, "Rogue WITHOUT the aura", "textDim")
	local c2 = cap(with.holder, "Rogue WITH the aura", "accentHi")
	local e1 = inner:CreateFontString(nil, "OVERLAY"); e1:SetFontObject(Core.fonts.rowDim); e1:SetPoint("TOPLEFT", c1, "BOTTOMLEFT", 0, -6); e1:SetWidth(textW); e1:SetJustifyH("LEFT"); e1:SetWordWrap(true)
	e1:SetText("Nothing shows - the addon cannot see Windfury on his weapon, so he is not counted and has no dot.")
	local e2 = inner:CreateFontString(nil, "OVERLAY"); e2:SetFontObject(Core.fonts.rowDim); e2:SetPoint("TOPLEFT", c2, "BOTTOMLEFT", 0, -6); e2:SetWidth(textW); e2:SetJustifyH("LEFT"); e2:SetWordWrap(true)
	e2:SetText("He is counted, and his dot shows in his class color while he is in range of your totem (red when he is not).")
	local modeNote = inner:CreateFontString(nil, "OVERLAY"); modeNote:SetFontObject(Core.fonts.tiny); modeNote:SetPoint("TOP", inner, "TOP", 0, -8); modeNote:SetTextColor(Core:Color("textDim"))
	local lastPos
	inner:SetScript("OnUpdate", function()
		local pos = (SP.opt.partyDotPosition or "corners") .. (SP.opt.partyDotSize or 5)
		if pos ~= lastPos then lastPos = pos; placeDots(without); placeDots(with) end
		paint(without, false); paint(with, true)
		local rc = SP.opt.rangeCounter or {}
		local d, n = SP.opt.showPartyRangeDots, rc.enabled
		local yours = (d and n) and "dots and numbers" or d and "dots only" or n and "numbers only" or "nothing"
		modeNote:SetText("Shown with dots and numbers on. Your Party Buff Tracker is set to: " .. yours .. (yours == "nothing" and "  |cffff6060(turn it on to get this)|r" or ""))
	end)

	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("The number on the Air slot is how many melee have Windfury; each dot is one of them, in their class color when in range and red when not.")

	-- ---- card: the one thing people get wrong, said loudly ----
	local callout = CreateFrame("Frame", nil, card); callout:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); callout:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	Core:SolidTex(callout, "warn", "BACKGROUND", 0.10); Core:MakeBorder(callout, "warn")
	local calW = card:GetWidth() - 36 - 24
	local h = callout:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.row); h:SetPoint("TOPLEFT", callout, "TOPLEFT", 12, -10); h:SetWidth(calW)
	h:SetJustifyH("LEFT"); h:SetWordWrap(true); h:SetTextColor(Core:Color("warn"))
	h:SetText(IS_SHAMAN and "THIS IS FOR YOUR MELEE - NOT FOR YOU" or "THIS ONE IS FOR YOU")
	local body = callout:CreateFontString(nil, "OVERLAY"); body:SetFontObject(Core.fonts.rowDim); body:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6); body:SetWidth(calW)
	body:SetJustifyH("LEFT"); body:SetWordWrap(true)
	body:SetText(IS_SHAMAN and "You do NOT install this. Send it to the rogues, warriors and paladins in your group. They import it into WeakAuras once, nothing to set up, and from then on your totem bar can see their Windfury."
		or "You are the melee. Import this WeakAura once and your shaman's totem bar can see that you have Windfury and whether you are in range of the totem. Nothing to configure.")
	callout:SetHeight(20 + h:GetStringHeight() + 6 + body:GetStringHeight() + 12)
	y = y + callout:GetHeight() + 14

	local b1 = Core:MakeButton(card, IS_SHAMAN and "Show the WeakAura string to copy" or "Show the WeakAura string (copy, then import in WeakAuras)", 10, true)
	b1:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); b1:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	b1:SetScript("OnClick", function()
		if comp and SP.ShowExportDialog then SP:ShowExportDialog(comp.str, "send this to your melee - they import it in WeakAuras", "Windfury Companion") end
	end)
	y = y + 38
	local b2 = Core:MakeButton(card, "Show the wago.io link instead", 10, false)
	b2:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); b2:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	b2:SetScript("OnClick", function()
		if comp and SP.ShowExportDialog then SP:ShowExportDialog(comp.url, "send this link to your melee", "Windfury Companion") end
	end)
	y = y + 38
	local note = card:CreateFontString(nil, "OVERLAY"); note:SetFontObject(Core.fonts.tiny); note:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y)
	note:SetWidth(card:GetWidth() - 36); note:SetJustifyH("LEFT"); note:SetWordWrap(true); note:SetTextColor(Core:Color("textDim"))
	note:SetText("Need it again later? It lives in Settings under Windfury Companion.")
	y = y + 30
	return y
end

-- Party Buff Tracker: the totem bar with a simulated 5-man group moving in
-- and out of range of your totems, drawn the way the module draws it
-- (class-colored corner dots, red when out of range, count in the middle).
function SP.Wizard.BuildPartyBuffStep(card, inner, y)
	local Widgets = ns.Widgets
	local SIZE, STEP = 46, 62
	local ELE = {
		{ icon = "Interface\\Icons\\Spell_Nature_EarthBindTotem",       col = { 0.2, 0.9, 0.2 } },   -- Strength of Earth uses the EarthBind art
		{ icon = SP.Wizard.FireMockIcon(),                                col = { 0.9, 0.2, 0.2 } },
		{ icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem",      col = { 0.2, 0.6, 1.0 } },
		{ icon = "Interface\\Icons\\Spell_Nature_Windfury",            col = { 1.0, 1.0, 1.0 } },
	}
	-- Your party: class color + a personal wander pattern.
	local PARTY = {
		{ name = "Rogue",   r = 1.00, g = 0.96, b = 0.41, period = 5.0, off = 0.0, wf = true },
		{ name = "Warrior", r = 0.78, g = 0.61, b = 0.43, period = 7.0, off = 2.0, wf = true },
		{ name = "Priest",  r = 1.00, g = 1.00, b = 1.00, period = 9.0, off = 4.5 },
		{ name = "Hunter",  r = 0.67, g = 0.83, b = 0.45, period = 6.0, off = 1.0 },
	}
	local bar = CreateFrame("Frame", nil, inner); bar:SetSize(4 * STEP - (STEP - SIZE), SIZE); bar:SetPoint("CENTER", inner, "CENTER", 0, 130)
	local slots = {}
	for i, e in ipairs(ELE) do
		local b = CreateFrame("Frame", nil, bar); b:SetSize(SIZE, SIZE); b:SetPoint("LEFT", bar, "LEFT", (i - 1) * STEP, 0)
		local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(b); bg:SetColorTexture(0, 0, 0, 0.6)
		local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 2, -2); ic:SetPoint("BOTTOMRIGHT", -2, 2); ic:SetTexture(e.icon); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		Core:MakeBorder(b, "border")
		local key = b:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(key, "labels", 9, "OUTLINE", "Fonts\\ARIALN.TTF"); key:SetPoint("TOPRIGHT", b, "TOPRIGHT", 1, 0); key:SetText("S-" .. i); key:SetTextColor(0.9, 0.9, 0.9)
		local dots, rings = {}, {}
		for d = 1, 4 do
			local ring = b:CreateTexture(nil, "OVERLAY", nil, 6); ring:SetTexture(SP:DotTexture()); ring:SetVertexColor(0, 0, 0, 0.9); ring:Hide()
			local dot = b:CreateTexture(nil, "OVERLAY", nil, 7); dot:SetTexture(SP:DotTexture()); dot:SetSize(6, 6)
			ring:SetPoint("CENTER", dot, "CENTER")
			dots[d] = dot; rings[d] = ring
		end
		local n = b:CreateFontString(nil, "OVERLAY", nil, 7); n:SetPoint("CENTER", b, "CENTER", 0, 0)
		slots[i] = { e = e, f = b, dots = dots, rings = rings, n = n }
	end
	-- "Separate movable frames" counter style: one small frame per element,
	-- drawn like CreateRangeCounterFrame (dark backdrop, number, element label).
	local ENAMES = { "Earth", "Fire", "Water", "Air" }
	local cframes = {}
	for i = 1, 4 do
		local f = CreateFrame("Frame", nil, inner); f:SetSize(40, 40); f:SetPoint("BOTTOM", bar, "TOP", (i - 2.5) * STEP, 10)   -- above its own totem, clear of the readout
		local fbg = f:CreateTexture(nil, "BACKGROUND"); fbg:SetAllPoints(f); fbg:SetColorTexture(0, 0, 0, 0.7)
		Core:MakeBorder(f, "border")
		local t = f:CreateFontString(nil, "OVERLAY"); t:SetPoint("CENTER", f, "CENTER", 0, 0)
		local l = f:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(l, "labels", 9, "OUTLINE"); l:SetPoint("BOTTOM", f, "BOTTOM", 0, 4); l:SetText(ENAMES[i])
		l:SetTextColor(unpack(ELE[i].col))
		cframes[i] = { f = f, bg = fbg, t = t, l = l }
		f:Hide()
	end
	-- who is where: a member is "in range" of an element when their wander wave is positive
	local function inRange(m, element, t)
		local phase = (t + m.off + element * 1.3) / m.period
		return math.sin(phase * 2 * math.pi) > -0.35
	end
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Every totem has its own bubble, so someone can be inside Strength of Earth's range and outside Windfury's at the same time. A dot per member: class color = has that totem's buff, red = doesn't. The number = how many it reaches."
		.. (not SPCompat.FOREVER and " Windfury (Air) only knows about melee running the companion aura - next step." or ""))
	-- who is inside which totem's bubble right now (each totem has its own range)
	local ENAME = { "Earth", "Fire", "Water", "Air" }
	-- a small grid: member down the side, element across the top, in / out in the cells
	local NAME_W, COL_W, ROW_H = 76, 62, 22
	local readout = CreateFrame("Frame", nil, inner); readout:SetSize(NAME_W + 4 * COL_W, 20 + ROW_H * 5); readout:SetPoint("TOP", bar, "BOTTOM", 0, -70)
	local rh = readout:CreateFontString(nil, "OVERLAY"); rh:SetFontObject(Core.fonts.tiny); rh:SetPoint("TOPLEFT", readout, "TOPLEFT", 0, 0); rh:SetTextColor(Core:Color("textDim"))
	rh:SetText("WHO IS IN RANGE OF WHICH TOTEM")
	for i = 1, 4 do
		local h = readout:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.rowDim); h:SetPoint("TOPLEFT", readout, "TOPLEFT", NAME_W + (i - 1) * COL_W, -18)
		h:SetWidth(COL_W); h:SetJustifyH("CENTER"); h:SetText(ENAME[i]); h:SetTextColor(unpack(ELE[i].col))
	end
	local lines = {}
	for d, m in ipairs(PARTY) do
		local yrow = -(18 + ROW_H * d)
		local n = readout:CreateFontString(nil, "OVERLAY"); n:SetFontObject(Core.fonts.row); n:SetPoint("TOPLEFT", readout, "TOPLEFT", 0, yrow); n:SetWidth(NAME_W); n:SetJustifyH("LEFT"); n:SetWordWrap(false)
		n:SetText(m.name); n:SetTextColor(m.r, m.g, m.b)
		local cells = {}
		for i = 1, 4 do
			local c = readout:CreateFontString(nil, "OVERLAY"); c:SetFontObject(Core.fonts.row); c:SetPoint("TOPLEFT", readout, "TOPLEFT", NAME_W + (i - 1) * COL_W, yrow)
			c:SetWidth(COL_W); c:SetJustifyH("CENTER"); c:SetWordWrap(false)
			cells[i] = c
		end
		lines[d] = cells
	end

	-- dot placement, same geometry as ShamanPower:PositionPartyDots (6px dots here)
	local lastDotPos
	local function placeDots()
		local pos = SP.opt.partyDotPosition or "corners"
		local size, gap = math.floor((SP.opt.partyDotSize or 5) * 1.2 + 0.5), 2   -- mock icon is bigger than the real 26px button
		local tex = SP:DotTexture()   -- Dot Shape
		for _, s in ipairs(slots) do for d = 1, 4 do s.dots[d]:SetSize(size, size); s.rings[d]:SetSize(size + 2, size + 2); s.dots[d]:SetTexture(tex); s.rings[d]:SetTexture(tex) end end
		local span = 4 * size + 3 * gap
		for _, s in ipairs(slots) do
			for d = 1, 4 do
				local dot, along = s.dots[d], (d - 1) * (size + gap)
				dot:ClearAllPoints()
				if pos == "above" then dot:SetPoint("BOTTOMLEFT", s.f, "TOP", along - span / 2, 2)
				elseif pos == "below" then dot:SetPoint("TOPLEFT", s.f, "BOTTOM", along - span / 2, -2)
				elseif pos == "left" then dot:SetPoint("TOPRIGHT", s.f, "LEFT", -2, span / 2 - along)
				elseif pos == "right" then dot:SetPoint("TOPLEFT", s.f, "RIGHT", 2, span / 2 - along)
				elseif d == 1 then dot:SetPoint("TOPLEFT", s.f, "TOPLEFT", 1, -1)
				elseif d == 2 then dot:SetPoint("TOPRIGHT", s.f, "TOPRIGHT", -1, -1)
				elseif d == 3 then dot:SetPoint("BOTTOMLEFT", s.f, "BOTTOMLEFT", 1, 1)
				else dot:SetPoint("BOTTOMRIGHT", s.f, "BOTTOMRIGHT", -1, 1) end
			end
		end
	end
	local t = 0
	bar:SetScript("OnUpdate", function(_, el)
		t = t + el
		local dotKey = (SP.opt.partyDotPosition or "corners") .. (SP.opt.partyDotSize or 5) .. tostring(SP.opt.dotShape)
		if dotKey ~= lastDotPos then placeDots(); lastDotPos = dotKey end
		local outline = SP.opt.partyDotOutline ~= false
		local showDots = SP.opt.showPartyRangeDots and true or false
		local rc = SP.opt.rangeCounter or {}
		local showNum = rc.enabled and true or false
		local fontSize = rc.fontSize or 14
		local useEle = rc.useElementColors ~= false
		local separate = showNum and (rc.location == "unlocked")
		local missingOnly = SP.opt.partyDotsMissingOnly
		local cScale, cAlpha = rc.scale or 1.0, rc.opacity or 1.0
		for i, s in ipairs(slots) do
			local count = 0
			for d, m in ipairs(PARTY) do
				local dot = s.dots[d]
				local known = (i ~= 4) or m.wf or SPCompat.FOREVER   -- Windfury: only companion users are visible (Forever: everyone, it is a party buff there)
				local cell = lines[d][i]
				if not known then
					dot:Hide(); s.rings[d]:Hide()
					cell:SetText("|cff607080?|r")
				else
					local ok = inRange(m, i, t)
					if ok then count = count + 1 end
					-- "only who's missing": class colour for the ones out, nothing for the rest
					if ok or missingOnly then dot:SetVertexColor(m.r, m.g, m.b) else dot:SetVertexColor(1, 0, 0) end
					local vis = showDots and not (missingOnly and ok)
					dot:SetShown(vis); s.rings[d]:SetShown(vis and outline)
					cell:SetText(ok and "|cff40ff40in|r" or "|cffff5050out|r")
				end
			end
			if showNum and not separate then
				SP:SetSPFont(s.n, "labels", fontSize, "OUTLINE")
				if useEle then s.n:SetTextColor(unpack(s.e.col)) else s.n:SetTextColor(1, 1, 1) end
				s.n:SetText(tostring(count)); s.n:Show()
			else
				s.n:Hide()
			end
			local c = cframes[i]
			if separate then
				c.f:Show(); c.f:SetAlpha(cAlpha)
				if c.scaleApplied ~= cScale then
					-- offsets are in the frame's own (scaled) units: divide, or the four spread out with the scale
					c.scaleApplied = cScale
					c.f:SetScale(cScale)
					c.f:ClearAllPoints()
					c.f:SetPoint("BOTTOM", bar, "TOP", (i - 2.5) * STEP / cScale, 10 / cScale)
				end
				c.bg:SetShown(not rc.hideFrame)
				for _, t in pairs(c.f.spBorder or {}) do t:SetShown(not rc.hideFrame) end   -- no frame background = no box at all
				c.l:SetShown(not rc.hideLabel)
				if rc.hideFrame and rc.hideLabel then c.f:SetSize(30, 25) elseif rc.hideLabel then c.f:SetSize(40, 35) else c.f:SetSize(40, 40) end
				SP:SetSPFont(c.t, "labels", fontSize, "OUTLINE")
				if useEle then c.t:SetTextColor(unpack(s.e.col)) else c.t:SetTextColor(1, 1, 1) end
				c.t:SetText(tostring(count))
			else
				c.f:Hide()
			end
		end
	end)

	if SP.Wizard.previewOnly then return y end   -- the settings window's pane mounts the mock alone
	-- ---- controls ----
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function rc() SP.opt.rangeCounter = SP.opt.rangeCounter or {}; return SP.opt.rangeCounter end
	local function upd() safecall("UpdatePartyRangeDots"); safecall("UpdateRangeCounters"); notify(); Widgets:RefreshAll(card) end
	row("Dropdown", { label = "Show on the totem bar",
		get = function()
			local d, n = SP.opt.showPartyRangeDots, SP.opt.rangeCounter and SP.opt.rangeCounter.enabled
			if d and n then return "both" elseif d then return "dots" elseif n then return "numbers" else return "none" end
		end,
		set = function(v)
			local r = rc()
			SP.opt.showPartyRangeDots = (v == "dots" or v == "both")
			r.enabled = (v == "numbers" or v == "both")
			safecall("UpdatePartyDotPositions")
			upd()
		end,
		values = function() return { dots = "Dots only", numbers = "Numbers only", both = "Dots and numbers", none = "Nothing" } end,
		order = function() return { "dots", "numbers", "both", "none" } end })
	row("Dropdown", { label = "Dot position", disabled = function() return not SP.opt.showPartyRangeDots end,
		get = function() return SP.opt.partyDotPosition or "corners" end,
		set = function(v) SP.opt.partyDotPosition = v; safecall("UpdatePartyDotPositions"); upd() end,
		values = function() return { corners = "Icon corners", above = "Row above the icon", below = "Row below the icon", left = "Column left of the icon", right = "Column right of the icon" } end,
		order = function() return { "corners", "above", "below", "left", "right" } end })
	row("Toggle", { label = "Outline the dots", desc = "A thin dark ring under each dot so it shows on bright icons like Windfury.", disabled = function() return not SP.opt.showPartyRangeDots end,
		get = function() return SP.opt.partyDotOutline ~= false end, set = function(v) SP.opt.partyDotOutline = v; safecall("UpdatePartyDotPositions"); upd() end })
	row("Toggle", { label = "Only show who's missing the buff", desc = "A dot in class color only for party members WITHOUT the totem's buff; anyone who has it shows no dot." .. ((SPCompat and SPCompat.FOREVER) and " In fights on WoW: Forever it goes by estimated range instead." or ""), disabled = function() return not SP.opt.showPartyRangeDots end,
		get = function() return SP.opt.partyDotsMissingOnly and true or false end, set = function(v) SP.opt.partyDotsMissingOnly = v or nil; upd() end })
	row("Slider", { label = "Dot size", min = 4, max = 10, step = 1, disabled = function() return not SP.opt.showPartyRangeDots end,
		get = function() return SP.opt.partyDotSize or 5 end, set = function(v) SP.opt.partyDotSize = v; safecall("UpdatePartyDotPositions"); upd() end })
	local function noNum() return not (SP.opt.rangeCounter and SP.opt.rangeCounter.enabled) end
	row("Toggle", { label = "Color numbers by element", disabled = noNum, get = function() return not (SP.opt.rangeCounter and SP.opt.rangeCounter.useElementColors == false) end,
		set = function(v) rc().useElementColors = v; upd() end })
	row("Slider", { label = "Number size", min = 8, max = 32, step = 1, disabled = noNum, get = function() return (SP.opt.rangeCounter and SP.opt.rangeCounter.fontSize) or 14 end,
		set = function(v) rc().fontSize = v; upd() end })
	row("Dropdown", { label = "Numbers shown", disabled = noNum, get = function() return (SP.opt.rangeCounter and SP.opt.rangeCounter.location) or "icon" end,
		set = function(v) rc().location = v; upd() end,
		values = function() return { icon = "On the totem icon", unlocked = "In separate movable frames" } end, order = function() return { "icon", "unlocked" } end })
	local function noSep() return noNum() or (SP.opt.rangeCounter and SP.opt.rangeCounter.location) ~= "unlocked" end
	row("Toggle", { label = "    Show frame background", disabled = noSep, get = function() return not (SP.opt.rangeCounter and SP.opt.rangeCounter.hideFrame) end,
		set = function(v) rc().hideFrame = not v; safecall("UpdateRangeCounterFrameStyle"); upd() end })
	row("Toggle", { label = "    Show element label", disabled = noSep, get = function() return not (SP.opt.rangeCounter and SP.opt.rangeCounter.hideLabel) end,
		set = function(v) rc().hideLabel = not v; safecall("UpdateRangeCounterFrameStyle"); upd() end })
	row("Slider", { label = "    Frame scale", min = 0.5, max = 3.0, step = 0.1, disabled = noSep, get = function() return (SP.opt.rangeCounter and SP.opt.rangeCounter.scale) or 1.0 end,
		set = function(v)
			rc().scale = v
			for el = 1, 4 do
				local f = SP.rangeCounterFrames and SP.rangeCounterFrames[el]
				if f then
					if SP.SetFrameScaleKeepCenter then pcall(SP.SetFrameScaleKeepCenter, SP, f, v) else f:SetScale(v) end
					if SP.SaveRangeCounterPosition then pcall(SP.SaveRangeCounterPosition, SP, el) end
				end
			end
			upd()
		end })
	row("Slider", { label = "    Frame opacity", min = 0.1, max = 1.0, step = 0.05, isPercent = true, disabled = noSep, get = function() return (SP.opt.rangeCounter and SP.opt.rangeCounter.opacity) or 1.0 end,
		set = function(v)
			v = math.floor(v * 100 + 0.5) / 100   -- whole percents, as before
			rc().opacity = v
			for el = 1, 4 do local f = SP.rangeCounterFrames and SP.rangeCounterFrames[el]; if f then f:SetAlpha(v) end end
			upd()
		end })
	return y
end

-- Raid Cooldowns: a clickable copy of the caller bar. Pressing a caller shows
-- what the assigned player sees (the big USE ... NOW! alert, sound) and puts
-- the button on cooldown, exactly per the module's options.
function SP.Wizard.BuildRaidCDStep(card, inner, y)
	local Widgets = ns.Widgets
	local horde = UnitFactionGroup and UnitFactionGroup("player") == "Horde"
	local BL_ICON = horde and "Interface\\Icons\\Spell_Nature_Bloodlust" or "Interface\\Icons\\Ability_Shaman_Heroism"
	local BL_NAME = horde and "BLOODLUST" or "HEROISM"
	local MT_ICON = "Interface\\Icons\\Spell_Frost_SummonWaterElemental"
	local DRUM_ICON = "Interface\\Icons\\INV_Misc_Drum_02"
	-- Only the callers this client can have (no Bloodlust / Drums on WoW: Forever)
	local CALLERS = {}
	if HasBL() then
		CALLERS[#CALLERS + 1] = { key = "bl",   icon = BL_ICON,   border = { 1, 0.5, 0 },       who = "Srumar",  alert = "USE " .. BL_NAME .. " NOW!", cd = 14 }
	end
	CALLERS[#CALLERS + 1] = { key = "mt1",  icon = MT_ICON,   border = { 0.3, 0.6, 1 },     who = "Group 1", alert = "USE MANA TIDE NOW!",        cd = 10 }
	CALLERS[#CALLERS + 1] = { key = "mt2",  icon = MT_ICON,   border = { 0.3, 0.6, 1 },     who = "Group 3", alert = "USE MANA TIDE NOW!",        cd = 10 }
	if HasDrums() then
		CALLERS[#CALLERS + 1] = { key = "drum", icon = DRUM_ICON, border = { 0.9, 0.65, 0.2 },  who = "Kabum",   alert = "USE DRUMS NOW!",            cd = 8 }
	end
	local function O(k, d) local v = SP.opt[k]; if v == nil then return d end; return v end

	-- ---- the caller bar ----
	local bar = CreateFrame("Frame", nil, inner); bar:SetPoint("CENTER", inner, "CENTER", 0, -40)
	local bbg = bar:CreateTexture(nil, "BACKGROUND"); bbg:SetAllPoints(bar); bbg:SetColorTexture(0, 0, 0, 0.7)
	Core:MakeBorder(bar, "border")
	bar.bg = bbg
	local buttons, alertFn = {}, nil
	for i, c in ipairs(CALLERS) do
		local b = CreateFrame("Button", nil, bar); b:SetSize(40, 40); b:SetPoint("TOPLEFT", bar, "TOPLEFT", 8 + (i - 1) * 44, -8)
		local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetPoint("TOPLEFT", 3, -3); ic:SetPoint("BOTTOMRIGHT", -3, 3); ic:SetTexture(c.icon); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
			local t = b:CreateTexture(nil, "BORDER"); t:SetColorTexture(c.border[1], c.border[2], c.border[3], 1)
			if side == "TOP" or side == "BOTTOM" then t:SetHeight(3); t:SetPoint(side .. "LEFT", 0, 0); t:SetPoint(side .. "RIGHT", 0, 0)
			else t:SetWidth(3); t:SetPoint("TOP" .. side, 0, 0); t:SetPoint("BOTTOM" .. side, 0, 0) end
		end
		local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(ic); hl:SetColorTexture(1, 1, 1, 0.3)
		local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate"); cd:SetAllPoints(ic); cd:SetDrawEdge(false); cd:SetDrawBling(false); cd:SetSwipeColor(0, 0, 0, 0.8)
		if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
		local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); lbl:SetPoint("TOP", b, "BOTTOM", 0, -2); lbl:SetText(c.who)
		b:SetScript("OnClick", function() if alertFn then alertFn(c, b) end end)
		b:SetScript("OnEnter", function(self)
			local tip = Core:Tooltip()
			tip:SetOwner(self, "ANCHOR_CURSOR")
			tip:SetText("Call " .. c.alert:gsub("^USE ", ""):gsub(" NOW!$", ""):lower():gsub("^%l", string.upper))
			tip:AddLine("Will call: " .. c.who, Core:Color("on"))
			tip:Show()
		end)
		b:SetScript("OnLeave", function() Core:Tooltip():Hide() end)
		buttons[i] = { f = b, icon = ic, cd = cd, until_ = 0 }
	end
	bar:SetSize(#CALLERS * 44 + 16, 62)

	-- ---- the alert the assigned player sees (drawn inside the box) ----
	local alert = CreateFrame("Frame", nil, inner); alert:SetSize(150, 150); alert:SetPoint("CENTER", inner, "CENTER", 0, 70); alert:Hide()
	local aIcon = alert:CreateTexture(nil, "ARTWORK"); aIcon:SetSize(96, 96); aIcon:SetPoint("CENTER", 0, 10); aIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local aText = alert:CreateFontString(nil, "OVERLAY"); SP:SetSPFont(aText, "alerts", 22, "OUTLINE"); aText:SetPoint("TOP", aIcon, "BOTTOM", 0, -6); aText:SetTextColor(1, 0.3, 0)
	local aWho = alert:CreateFontString(nil, "OVERLAY"); aWho:SetFontObject(Core.fonts.tiny); aWho:SetPoint("TOP", aText, "BOTTOM", 0, -4); aWho:SetTextColor(Core:Color("textDim"))
	local hint = inner:CreateFontString(nil, "OVERLAY"); hint:SetFontObject(Core.fonts.rowDim); hint:SetPoint("CENTER", inner, "CENTER", 0, 70)
	hint:SetText("Click a caller button below"); hint:SetWidth(inner:GetWidth() - 40); hint:SetJustifyH("CENTER"); hint:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Raid leaders, assistants and anyone you give control to see these buttons. One press and the assigned " .. (HasDrums() and "shaman or drummer" or "shaman") .. " gets this alert.")

	local alertT, alertUntil = 0, 0
	alertFn = function(c, b)
		local showIcon, showText, sound = O("raidCDShowWarningIcon", true), O("raidCDShowWarningText", true), O("raidCDPlaySound", true)
		-- the button goes on cooldown (if animation is on)
		for _, bt in ipairs(buttons) do
			if bt.f == b then
				bt.until_ = GetTime() + c.cd
				if O("raidCDShowButtonAnimation", true) then bt.cd:SetCooldown(GetTime(), c.cd); bt.icon:SetDesaturated(true) end
			end
		end
		if sound and SP.PlaySoundWithVolume then pcall(SP.PlaySoundWithVolume, SP, 8959, O("raidCDSoundVolume", 100), false) end
		if not showIcon and not showText then return end
		aIcon:SetTexture(c.icon); aIcon:SetShown(showIcon)
		aText:SetText(c.alert); aText:SetShown(showText)
		aWho:SetText("what " .. c.who .. " sees")
		alertT, alertUntil = 0, GetTime() + 5
		alert:Show(); hint:Hide()
	end
	inner:SetScript("OnUpdate", function(_, e)
		-- panel style / scale / opacity follow the options live
		local hide = O("raidCDButtonHideFrame", nil) and true or false
		bar.bg:SetShown(not hide); Core:SetBorderColor(bar, hide and "windowBg" or "border")
		bar:SetScale(O("raidCDButtonScale", 1.0)); bar:SetAlpha(O("raidCDButtonOpacity", 1.0))
		for _, bt in ipairs(buttons) do
			if bt.until_ > 0 and GetTime() >= bt.until_ then bt.until_ = 0; bt.cd:Clear(); bt.icon:SetDesaturated(false) end
			if not O("raidCDShowButtonAnimation", true) then bt.cd:Clear(); bt.icon:SetDesaturated(false) end
		end
		if alert:IsShown() then
			alertT = alertT + e
			alert:SetAlpha(0.6 + 0.4 * math.sin(alertT * 4))
			local s = 1 + 0.05 * math.sin(alertT * 5); aIcon:SetSize(96 * s, 96 * s)
			if GetTime() >= alertUntil then alert:Hide(); hint:Show() end
		end
	end)

	-- ---- the requirement people miss, said in red ----
	local req = CreateFrame("Frame", nil, card); req:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); req:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	Core:SolidTex(req, "warn", "BACKGROUND", 0.10); Core:MakeBorder(req, "warn")
	local reqW = card:GetWidth() - 36 - 24
	local rh = req:CreateFontString(nil, "OVERLAY"); rh:SetFontObject(Core.fonts.row); rh:SetPoint("TOPLEFT", req, "TOPLEFT", 12, -10); rh:SetWidth(reqW)
	rh:SetJustifyH("LEFT"); rh:SetWordWrap(true); rh:SetTextColor(1, 0.25, 0.25)
	rh:SetText("CALLERS NEED SHAMANPOWER TOO - EVEN IF THEY ARE NOT A SHAMAN")
	local rb = req:CreateFontString(nil, "OVERLAY"); rb:SetFontObject(Core.fonts.rowDim); rb:SetPoint("TOPLEFT", rh, "BOTTOMLEFT", 0, -6); rb:SetWidth(reqW)
	rb:SetJustifyH("LEFT"); rb:SetWordWrap(true)
	rb:SetText("Any class can call for " .. RaidCDNames("Bloodlust", "or") .. " if they are the raid leader, an assistant or someone you give control to. They need |cffE6EAF0ShamanPower|r installed and |cffE6EAF0Raid Cooldowns|r turned on in their AddOns list to see the call buttons.")
	req:SetHeight(20 + rh:GetStringHeight() + 6 + rb:GetStringHeight() + 12)
	y = y + req:GetHeight() + 14

	-- ---- options ----
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify() end
	row("Slider", { label = "Button size", min = 0.5, max = 2.0, step = 0.05, get = function() return O("raidCDButtonScale", 1.0) end,
		set = function(v) SP.opt.raidCDButtonScale = v; upd("UpdateCallerButtonScale") end })
	row("Slider", { label = "Button opacity", min = 0.1, max = 1.0, step = 0.05, get = function() return O("raidCDButtonOpacity", 1.0) end,
		set = function(v) SP.opt.raidCDButtonOpacity = v; upd("UpdateCallerButtonOpacity") end })
	row("Toggle", { label = "Show panel behind buttons", get = function() return not O("raidCDButtonHideFrame", nil) end,
		set = function(v) SP.opt.raidCDButtonHideFrame = not v; upd("UpdateCallerButtonFrameStyle") end })
	row("Toggle", { label = "Cooldown swipe on buttons", get = function() return O("raidCDShowButtonAnimation", true) end,
		set = function(v) SP.opt.raidCDShowButtonAnimation = v; upd("UpdateCallerButtonCooldowns") end })
	row("Toggle", { label = "Alert: big icon", get = function() return O("raidCDShowWarningIcon", true) end,
		set = function(v) SP.opt.raidCDShowWarningIcon = v; upd() end })
	row("Toggle", { label = "Alert: USE ... NOW text", get = function() return O("raidCDShowWarningText", true) end,
		set = function(v) SP.opt.raidCDShowWarningText = v; upd() end })
	row("Toggle", { label = "Alert: sound", get = function() return O("raidCDPlaySound", true) end,
		set = function(v) SP.opt.raidCDPlaySound = v; upd(); Widgets:RefreshAll(card) end })
	row("Slider", { label = "Sound volume", min = 0, max = 100, step = 1, disabled = function() return not O("raidCDPlaySound", true) end,
		get = function() return O("raidCDSoundVolume", 100) end, set = function(v) SP.opt.raidCDSoundVolume = v; upd() end })
	return y
end

-- Reactive Totems: the three REAL alert frames, side by side, running a
-- looping raid scene (fear -> poison -> disease), with every option live.
function SP.Wizard.BuildReactiveStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._reactiveCard = card
	local function sv() ShamanPower_ReactiveTotems = ShamanPower_ReactiveTotems or {}; return ShamanPower_ReactiveTotems end
	local function get(k, d) local v = sv()[k]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 90
	inner.previewMaxScale = 1.0
	local ORDER = { "fear", "poison", "disease" }
	local function fit()
		if not (inner:IsShown() and inner:GetWidth() > 0) then return end
		SP:ShowPreview("reactive", inner)
		local size = get("iconSize", 64)
		local gap = math.max(size + 40, 120)
		gap = math.min(gap, (inner:GetWidth() - size) / 2 - 10)
		for i, id in ipairs(ORDER) do
			local f = SP.reactiveFrames and SP.reactiveFrames[id]
			if f then
				f:ClearAllPoints(); f:SetPoint("CENTER", inner, "CENTER", (i - 2) * gap, 40)
				f:SetShown(f.currentDebuffName ~= nil)   -- the harness shows everything; only live alerts stay up
			end
		end
	end
	C_Timer.After(0.02, fit)

	-- ghost outlines so you can see where each alert lives even while hidden
	local ghosts = {}
	for i, id in ipairs(ORDER) do
		local g = CreateFrame("Frame", nil, inner); g:SetFrameLevel(inner:GetFrameLevel() + 1)
		Core:MakeBorder(g, "border"); g:SetAlpha(0.35)
		local t = g:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.tiny); t:SetPoint("TOP", g, "BOTTOM", 0, -4)
		t:SetText(({ fear = "Tremor", poison = "Poison Cleansing", disease = "Disease Cleansing" })[id]); t:SetTextColor(Core:Color("textDim"))
		ghosts[i] = g
	end
	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 62); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText(SPCompat.FOREVER   -- on WoW: Forever the Fear alert is yours only
		and "An alert pops up the moment you get feared, or someone in your group gets poisoned or diseased, and disappears when it is cleared or the right totem is already down."
		or "An alert pops up the moment someone in your group gets feared, poisoned or diseased, and disappears when it is cleared or the right totem is already down.")
	inner:SetScript("OnUpdate", function()
		story:SetText(SP.reactiveDemoStatus or "")
		local size = get("iconSize", 64)
		for i, id in ipairs(ORDER) do
			local f = SP.reactiveFrames and SP.reactiveFrames[id]
			local g = ghosts[i]
			if f and f:GetParent() == inner then
				g:ClearAllPoints(); g:SetPoint("CENTER", f, "CENTER"); g:SetSize(size, size)
				g:SetShown(not f:IsShown())
			else g:Hide() end
		end
	end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); if SP.reactiveDemoActive then SP:ReactiveDemo(true) end; fit(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", true) end
	row("Toggle", { label = "Fear / Charm  (Tremor Totem)", disabled = off, get = function() return get("trackFear", true) end, set = function(v) sv().trackFear = v; upd("UpdateReactiveTotems") end })
	row("Toggle", { label = "Poison  (Poison Cleansing Totem)", disabled = off, get = function() return get("trackPoison", true) end, set = function(v) sv().trackPoison = v; upd("UpdateReactiveTotems") end })
	row("Toggle", { label = "Disease  (Disease Cleansing Totem)", disabled = off, get = function() return get("trackDisease", true) end, set = function(v) sv().trackDisease = v; upd("UpdateReactiveTotems") end })
	row("Toggle", { label = "Only alert inside instances", disabled = off, get = function() return get("onlyInInstance", false) end, set = function(v) sv().onlyInInstance = v; upd("UpdateReactiveTotems") end })
	row("Toggle", { label = "Hide when that totem is already down", disabled = off, get = function() return get("hideWhenTotemActive", true) end, set = function(v) sv().hideWhenTotemActive = v; upd("UpdateReactiveTotems") end })
	row("Slider", { label = "Icon size", min = 32, max = 256, step = 4, disabled = off, get = function() return get("iconSize", 64) end, set = function(v) sv().iconSize = v; upd("UpdateReactiveTotemAppearance") end })
	row("Slider", { label = "Opacity", min = 0.2, max = 1.0, step = 0.1, disabled = off, get = function() return get("opacity", 1.0) end, set = function(v) sv().opacity = v; upd("UpdateReactiveTotemAppearance") end })
	row("Slider", { label = "Text size", min = 8, max = 24, step = 1, disabled = off, get = function() return get("fontSize", 14) end, set = function(v) sv().fontSize = v; upd("UpdateReactiveTotemAppearance") end })
	row("Toggle", { label = "Show who has the debuff", disabled = off, get = function() return get("showDebuffName", true) end, set = function(v) sv().showDebuffName = v; upd("UpdateReactiveTotemAppearance") end })
	row("Toggle", { label = "Show totem name", disabled = off, get = function() return get("showTotemName", true) end, set = function(v) sv().showTotemName = v; upd("UpdateReactiveTotemAppearance") end })
	if SPCompat and SPCompat.secretsRegime then
		row("Toggle", { label = "Show the debuff's icon", desc = "Show the debuff's icon in the corner. Its name is unavailable in combat on this version of the game.",
			disabled = off, get = function() return get("showDebuffIcon", false) and true or false end, set = function(v) sv().showDebuffIcon = v; upd("UpdateReactiveTotemAppearance") end })
	end
	row("Toggle", { label = "Show border", disabled = off, get = function() return not get("hideBorder", false) end, set = function(v) sv().hideBorder = not v; upd("UpdateReactiveTotemAppearance") end })
	row("Toggle", { label = "Show background", disabled = off, get = function() return not get("hideBackground", false) end, set = function(v) sv().hideBackground = not v; upd("UpdateReactiveTotemAppearance") end })
	row("Toggle", { label = "Pulsing glow", disabled = off, get = function() return get("showGlow", true) end, set = function(v) sv().showGlow = v; upd("UpdateReactiveTotemAppearance") end })
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	local function soundList() return LSM and LSM:List("sound") or { "Raid Warning" } end
	local function soundValues() local v = {}; for _, n in ipairs(soundList()) do v[n] = n end; return v end
	local function noSound() return off() or not get("playSound", false) end
	row("Toggle", { label = "Alert sound", disabled = off, get = function() return get("playSound", false) end, set = function(v) sv().playSound = v; upd() end })
	row("Dropdown", { label = "Sound", disabled = noSound, get = function() return get("soundName", "Raid Warning") end, set = function(v) sv().soundName = v; upd() end, values = soundValues, order = soundList })
	row("Slider", { label = "Volume", min = 0, max = 100, step = 1, disabled = noSound, get = function() return get("soundVolume", 100) end, set = function(v) sv().soundVolume = v; upd() end })
	row("Button", { label = "Hear it", buttonText = "Test sound", disabled = noSound,
		func = function() if SP.PlaySoundWithVolume and SP.GetSoundFile then pcall(SP.PlaySoundWithVolume, SP, SP:GetSoundFile(get("soundName", "Raid Warning")), get("soundVolume", 100), true) end end })
	return y
end

-- Ready Reminders: the real icons running a staggered pretend-cooldown scene,
-- laid out in a row inside the preview, with the main options live in the card.
function SP.Wizard.BuildReadyRemindersStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._readyCard = card
	local function sv() ShamanPower_ReadyReminders = ShamanPower_ReadyReminders or {}; return ShamanPower_ReadyReminders end
	local function get(k, d) local v = sv()[k]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 110
	inner.previewMaxScale = 1.0
	local function shownEntries()
		local out = {}
		for _, entry in ipairs(SP.ReadyReminderSpells or {}) do
			if SP.ReadyReminderOn and SP.ReadyReminderOn(entry) and SP.ReadyReminderUsable and SP.ReadyReminderUsable(entry) then out[#out + 1] = entry end
		end
		return out
	end
	-- The harness sizes the borrowed frames as a vertical stack of EVERY usable
	-- spell, which shrinks them; lay the enabled ones out life-size instead, in a
	-- grid, so neither the icons nor their names shrink (spell names need wider
	-- gaps). Scaled down only if not even one fits.
	local function fit()
		if not (inner:IsShown() and inner:GetWidth() > 0) then return end
		SP:ShowPreview("readyreminders", inner)
		local entries = shownEntries()
		local size = get("iconSize", 48)
		local n = #entries
		local names = get("showNames", false)
		local gap = names and math.max(size + 14, 104) or (size + 14)
		local avail = inner:GetWidth() - 40
		-- a near-square grid (2x2 for four, 3 across for up to nine): the panel is
		-- tall, and life-size icons read better than one long row
		local perRow = math.max(1, math.min(math.floor((avail + gap - size) / gap), math.ceil(math.sqrt(n))))
		local rows = math.ceil(n / perRow)
		local rowH = size + (names and 26 or 14)
		local scale = math.min(1, avail / math.max(size, 1))
		for _, entry in ipairs(SP.ReadyReminderSpells or {}) do
			local f = SP.readyReminderFrames and SP.readyReminderFrames[entry.key]
			if f and f:GetParent() == inner then f:SetScale(scale) end
		end
		for i, entry in ipairs(entries) do
			local f = SP.readyReminderFrames and SP.readyReminderFrames[entry.key]
			if f and f:GetParent() == inner then
				local r = math.floor((i - 1) / perRow)         -- this icon's row, 0 at the top
				local inRow = math.min(perRow, n - r * perRow)  -- icons on that row
				local c = (i - 1) - r * perRow
				f:ClearAllPoints()
				f:SetPoint("CENTER", inner, "CENTER", (c - (inRow - 1) / 2) * gap, 40 / scale + ((rows - 1) / 2 - r) * rowH)
			end
		end
	end
	C_Timer.After(0.02, fit)
	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 78); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Each icon is running a pretend cooldown. In play they sit wherever you put them:"
		.. " Move the Icons on Settings > Alerts & Reminders > Ready Reminders > Icons.")
	inner:SetScript("OnUpdate", function() story:SetText(SP.readyDemoStatus or "") end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); if SP.readyDemoActive then SP:ReadyRemindersDemo(true) end; fit(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", true) end
	row("Dropdown", { label = "Show", disabled = off, get = function() return get("mode", "ready") end,
		set = function(v)
			-- only while on cooldown starts in full colour, as it does in Settings
			if v == "cooldown" and sv().mode ~= "cooldown" then sv().desaturate = false; sv().dimOpacity = 1 end
			if v == "always" and (sv().dimOpacity or 0.35) >= 1 then sv().desaturate = true; sv().dimOpacity = 0.35 end   -- "dim + countdown"
			sv().mode = v; upd("UpdateAllReadyReminderAppearance"); RefreshSweepRows()
		end,
		values = function() return { ready = "Only when ready", cooldown = "Only while on cooldown", always = "Always (dim + countdown)" } end, order = function() return { "ready", "cooldown", "always" } end })
	row("Dropdown", { label = "Ready effect", disabled = off, get = function() return get("readyEffect", "glow") end, set = function(v) sv().readyEffect = v; upd("UpdateAllReadyReminderAppearance") end,
		values = function() return { glow = "Glow", pulse = "Pulse", both = "Glow + pulse", none = "None" } end, order = function() return { "glow", "pulse", "both", "none" } end })
	row("Dropdown", { label = "Sweep while on cooldown", disabled = function() return off() or get("mode", "ready") == "ready" end,
		get = function() return get("sweepStyle", "radial") end, set = function(v) sv().sweepStyle = v; upd("UpdateAllReadyReminderAppearance"); RefreshSweepRows() end,
		values = function() return { radial = "Radial (Clock)", vertical = "Vertical - Fills Back In", none = "None" } end, order = function() return { "radial", "vertical", "none" } end })
	if not off() and get("mode", "ready") ~= "ready" and get("sweepStyle", "radial") == "vertical" then
		row("Dropdown", { label = "Sweep Direction", desc = "Where the color starts returning as the cooldown runs out.",
			get = function() return get("sweepDirection", "bottom") end,
			set = function(v) sv().sweepDirection = v; upd("UpdateAllReadyReminderAppearance"); safecall("UpdateReadyReminders") end,
			values = function() return { top = "From The Top", bottom = "From The Bottom" } end, order = function() return { "top", "bottom" } end })
	end
	row("Slider", { label = "Icon size", min = 24, max = 96, step = 2, disabled = off, get = function() return get("iconSize", 48) end, set = function(v) sv().iconSize = v; upd("UpdateAllReadyReminderAppearance") end })
	row("Slider", { label = "Opacity", min = 0.2, max = 1.0, step = 0.05, disabled = off, get = function() return get("opacity", 1.0) end, set = function(v) sv().opacity = v; upd("UpdateAllReadyReminderAppearance") end })
	row("Toggle", { label = "Show spell names", disabled = off, get = function() return get("showNames", false) end, set = function(v) sv().showNames = v; upd("UpdateAllReadyReminderAppearance") end })
	row("Toggle", { label = "Only in combat", disabled = off, get = function() return get("onlyInCombat", false) end, set = function(v) sv().onlyInCombat = v; upd() end })
	row("Toggle", { label = "Sound when a long cooldown is ready", disabled = off, get = function() return get("soundOnReady", false) end, set = function(v) sv().soundOnReady = v; upd() end })
	-- the spells this client has
	local any = false
	for _, entry in ipairs(SP.ReadyReminderSpells or {}) do
		-- (3.0.9.26) the spells only: the totems are on the Ready Reminders page, off to start
		if SP.ReadyReminderUsable and SP.ReadyReminderUsable(entry) and not entry.totem then
			any = true
			row("Toggle", { label = entry.optName or entry.name, disabled = off,
				get = function() return SP.ReadyReminderOn(entry) end,
				set = function(v)
					sv().spells = sv().spells or {}; sv().spells[entry.key] = v
					if v and SP.ReadyRowOnTurnOn then SP.ReadyRowOnTurnOn(entry.key) end   -- (3.0.9.24) Rows: on the last row, so it shows
					upd("UpdateReadyReminders")
					if v and entry.combo and SP.ReadyShocksTurnedOn then SP.ReadyShocksTurnedOn() end   -- Shocks: hide the three singles?
				end })
		end
	end
	if not any then
		local t = card:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.rowDim); t:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); t:SetText("No reminder spells are available in this version of the game.")
		y = y + 24
	end
	return y
end

-- Totem Coverage: the REAL overlay with sample cells, every option live.
function SP.Wizard.BuildCoverageStep(card, inner, y)
	if not SP.Wizard.previewOnly then SP.Wizard._coverageCard = card end   -- its switch redraws the step's rows
	local Widgets = ns.Widgets
	local function co() SP.opt.coverage = SP.opt.coverage or {}; return SP.opt.coverage end
	local function get(k, d) local v = co()[k]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 70
	inner.previewMaxScale = 1.4
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("coverage", inner) end end
	SP.Wizard._coverageFit = fit
	C_Timer.After(0.02, fit)

	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 64); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Red = out of range, colored = has the buff. Place it in the Position step or with Move the Coverage List in Settings.")
	inner:SetScript("OnUpdate", function() story:SetText(SP.coverageDemoStatus or "") end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); if SP.coverageDemoActive then SP:CoverageDemo(true) end; fit(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", false) end
	row("Toggle", { label = "Hide a totem once everyone is in range", desc = "When the whole party is getting a totem's buff, its cell disappears; it comes back as soon as someone is out of range.", disabled = off,
		get = function() return get("hideWhenCovered", true) ~= false end, set = function(v) co().hideWhenCovered = v; upd("UpdateCoverage") end })
	row("Slider", { label = "Icon size", min = 20, max = 60, step = 4, disabled = off, get = function() return get("iconSize", 36) end, set = function(v) co().iconSize = v; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Show totem time left instead of number of players out of range", desc = "The totem's time left on its icon, in place of how many are out of range (\"1 OUT\").", disabled = off,
		get = function() return get("showTimer", false) and true or false end, set = function(v) co().showTimer = v or nil; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Plain totem icon (no dim or colored outline)", desc = "No dim red tint and no red or green outline: just the totem icon as normal. Dots and the time left still show when they are on.", disabled = off,
		get = function() return get("plainIcon", false) and true or false end, set = function(v) co().plainIcon = v or nil; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Show dots instead of names", desc = "A dot per party member instead of the names, like the totem bar's dots: class color with the buff, red without.",
		disabled = off, get = function() return get("dots", false) and true or false end,
		set = function(v) co().dots = v; upd("UpdateCoverageLayout"); Widgets:RefreshAll(card) end })
	-- the totem bar's dot options, same labels and choices
	local function noDots() return off() or not get("dots", false) end
	row("Dropdown", { label = "Dot position", disabled = noDots,
		get = function() return get("dotPosition", "corners") end,
		set = function(v) co().dotPosition = v; upd("UpdateCoverageLayout") end,
		values = function() return { corners = "Icon corners", above = "Row above the icon", below = "Row below the icon", left = "Column left of the icon", right = "Column right of the icon" } end,
		order = function() return { "corners", "above", "below", "left", "right" } end })
	row("Toggle", { label = "Outline the dots", desc = "A thin dark ring under each dot so it shows on bright icons like Windfury.", disabled = noDots,
		get = function() return get("dotOutline", true) ~= false end, set = function(v) co().dotOutline = v; upd("UpdateCoverageLayout") end })
	row("Slider", { label = "Dot size", min = 4, max = 10, step = 1, disabled = noDots,
		get = function() return get("dotSize", 5) end, set = function(v) co().dotSize = v; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Only show who's missing the buff", desc = "A dot in class color only for party members WITHOUT the totem's buff; anyone who has it shows no dot." .. ((SPCompat and SPCompat.FOREVER) and " In fights on WoW: Forever it goes by estimated range instead." or ""), disabled = noDots,
		get = function() return get("dotsMissingOnly", false) and true or false end, set = function(v) co().dotsMissingOnly = v or nil; upd("UpdateCoverageLayout") end })
	row("Slider", { label = "Name size", min = 7, max = 14, step = 1,
		disabled = function() return (type(off) == "function" and off()) or get("dots", false) end,
		get = function() return get("fontSize", 9) end, set = function(v) co().fontSize = v; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Place each totem freely", desc = "Move and resize each totem separately"
		.. ". Change each totem's size in Settings > Group Tools > Party Buff Tracker > Coverage.", disabled = off,
		get = function() return get("freeCells", false) and true or false end, set = function(v) co().freeCells = v; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Vertical layout", disabled = function() return off() or get("freeCells", false) end,
		get = function() return get("vertical", false) and true or false end, set = function(v) co().vertical = v; upd("UpdateCoverageLayout") end })
	row("Toggle", { label = "Hide the frame", desc = "Show only the totems and party members. Alt-drag to move. Right-click a totem's panel for settings.", disabled = off,
		get = function() return get("hideBorder", false) and true or false end, set = function(v) co().hideBorder = v; upd("UpdateCoverageBorder") end })
	-- Which totems it watches: fewer ticked = fewer cells on screen (and fewer boxes
	-- in Unlock UI). Only totems that exist on this client, labelled by totem name.
	if SP.TotemBuffSpellIDs and SP.SetCoverageWatch and SP.CoverageWatches then
		y = y + 6
		row("SectionHeader", { label = "Totems to watch" })
		for element = 1, 4 do
			local list = SP.TotemBuffSpellIDs[element] or {}
			local idxs = {}
			for idx in pairs(list) do idxs[#idxs + 1] = idx end
			table.sort(idxs)
			for _, idx in ipairs(idxs) do
				local base = list[idx]
				local totemSpell = SP.GetTotemSpell and SP:GetTotemSpell(element, idx)
				local exists = totemSpell and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totemSpell)
				if base and exists then
					local name = GetSpellInfo(totemSpell) or GetSpellInfo(base) or "?"
					row("Toggle", { label = name, disabled = off,
						get = function() return SP:CoverageWatches(element, idx) and true or false end,
						set = function(v) SP:SetCoverageWatch(base, v); upd("UpdateCoverage") end })
				end
			end
		end
	end
	return y
end

-- Tremor Reminder: the REAL reminder frame running a targeting scene, with
-- every option from its settings page live in the card.
-- Target Tracker: its settings page's own live preview (your shocks on a target, Purge
-- lighting up on its Magic buff), with where they show and which spells in the card.
function SP.Wizard.BuildTargetTrackerStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._ttCard = card
	inner.previewInsetBottom = 60
	inner.previewMaxScale = 1.4
	local function fit()
		if not (inner:IsShown() and inner:GetWidth() > 0) then return end
		SP:ShowPreview("targettracker", inner)
	end
	C_Timer.After(0.02, fit)   -- (the preview carries its own caption)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function off() return not (SP.TT_Enabled and SP:TT_Enabled()) end
	local function upd() notify(); fit(); Widgets:RefreshAll(card) end
	row("Dropdown", { label = "Where Your Debuffs Show", disabled = off,
		values = function() return { spot = "A spot you place", plate = "On your target's nameplate", frame = "Under the target frame" } end,
		order = function() return { "spot", "plate", "frame" } end,
		get = function() return SP.TT_GetPage and SP:TT_GetPage("showOn") or "spot" end,
		set = function(v) if SP.TT_SetPage then SP:TT_SetPage("showOn", v) end; upd() end })
	-- one switch per spell this character can use (Stormstrike only with its talent)
	local debuffs = {}
	for _, spell in ipairs(SP.TT_SPELLS or {}) do
		if SP.TT_Usable and SP:TT_Usable(spell.key) then
			local key = spell.key
			if key ~= "purge" then debuffs[#debuffs + 1] = key end
			row("Toggle", { label = key == "purge" and "Purge reminder" or spell.name, disabled = off,
				get = function() return SP:TT_Get(key, "shown") and true or false end,
				set = function(v) SP:TT_Set(key, "shown", v and true or false); upd() end })
		end
	end
	if #debuffs > 0 then
		row("Toggle", { label = "Warn When It's Missing", desc = "Gray a shock out while it is not on your target, so you see when to cast it again.",
			disabled = off,
			get = function()
				for _, key in ipairs(debuffs) do
					if SP:TT_Get(key, "missing") then return true end
				end
				return false
			end,
			set = function(v)
				for _, key in ipairs(debuffs) do SP:TT_Set(key, "missing", v and true or false) end
				upd()
			end })
	end
	return y
end

function SP.Wizard.BuildTremorStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._tremorCard = card
	local function sv() ShamanPowerTremorReminderDB = ShamanPowerTremorReminderDB or {}; return ShamanPowerTremorReminderDB end
	local function get(k, d) local v = sv()[k]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 90
	inner.previewMaxScale = 1.0
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("tremor", inner) end end
	C_Timer.After(0.02, fit)

	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 62); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Target a mob known to fear and the reminder appears. Drop Tremor and it goes away. It starts just above the middle of your screen. Move it in the Position step.")
	inner:SetScript("OnUpdate", function() story:SetText(SP.tremorDemoStatus or "") end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); if SP.TremorDemoActive then SP:TremorDemo(true) end; fit(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", true) end
	row("Toggle", { label = "Hide while Tremor Totem is down", disabled = off, get = function() return get("hideWhenTremorActive", true) end, set = function(v) sv().hideWhenTremorActive = v; upd() end })
	row("Toggle", { label = "Use the built-in fear-caster list", desc = "Known fear-casting mobs from dungeons and raids."
		.. " Add your own in Settings > Alerts & Reminders > Tremor Reminder > Open Fear-Caster Mob List.",
		disabled = off, get = function() return get("useDefaultList", true) end, set = function(v) sv().useDefaultList = v; upd() end })
	row("Dropdown", { label = "Display", disabled = off, get = function() return get("displayMode", "icon") end,
		set = function(v) sv().displayMode = v; upd("UpdateTremorReminderAppearance") end,
		values = function() return { icon = "Icon", text = "TREMOR! text", both = "Icon and text" } end, order = function() return { "icon", "text", "both" } end })
	row("Slider", { label = "Icon size", min = 32, max = 256, step = 1, disabled = off, get = function() return get("iconSize", 64) end, set = function(v) sv().iconSize = v; upd("UpdateTremorReminderAppearance") end })
	-- stored as a whole percent (50-100); the slider runs on fractions so it reads "100%"
	row("Slider", { label = "Opacity", min = 0.5, max = 1.0, step = 0.05, isPercent = true, disabled = off, get = function() return get("opacity", 100) / 100 end, set = function(v) sv().opacity = math.floor(v * 100 + 0.5); upd("UpdateTremorReminderAppearance") end })
	row("Slider", { label = "Text size", min = 12, max = 48, step = 1, disabled = off, get = function() return get("textSize", 24) end, set = function(v) sv().textSize = v; upd("UpdateTremorReminderAppearance") end })
	row("Toggle", { label = "Pulsing glow", disabled = off, get = function() return get("showGlow", true) end, set = function(v) sv().showGlow = v; upd("UpdateTremorReminderAppearance") end })
	row("Color", { label = "Glow color", disabled = function() return off() or not get("showGlow", true) end,
		get = function() local c = get("glowColor", nil) or {}; return c.r or 1, c.g or 0.8, c.b or 0 end,
		set = function(r, g, b) sv().glowColor = { r = r, g = g, b = b }; upd("UpdateTremorReminderAppearance") end })
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	local function soundList() return LSM and LSM:List("sound") or { "Raid Warning" } end
	local function soundValues() local v = {}; for _, n in ipairs(soundList()) do v[n] = n end; return v end
	local function noSound() return off() or not get("playSound", false) end
	row("Toggle", { label = "Alert sound", disabled = off, get = function() return get("playSound", false) end, set = function(v) sv().playSound = v; upd() end })
	row("Dropdown", { label = "Sound", disabled = noSound, get = function() return get("soundName", "Raid Warning") end, set = function(v) sv().soundName = v; upd() end, values = soundValues, order = soundList })
	row("Slider", { label = "Volume", min = 0, max = 100, step = 1, disabled = noSound, get = function() return get("soundVolume", 100) end, set = function(v) sv().soundVolume = v; upd() end })
	row("Button", { label = "Hear it", buttonText = "Test sound", disabled = noSound,
		func = function() if SP.PlaySoundWithVolume and SP.GetSoundFile then pcall(SP.PlaySoundWithVolume, SP, SP:GetSoundFile(get("soundName", "Raid Warning")), get("soundVolume", 100), true) end end })
	local note = card:CreateFontString(nil, "OVERLAY"); note:SetFontObject(Core.fonts.tiny); note:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -(y + 6))
	note:SetWidth(W); note:SetJustifyH("LEFT"); note:SetWordWrap(true); note:SetTextColor(Core:Color("textDim"))
	note:SetText("Add or remove fear-casting mobs in Settings > Alerts & Reminders > Tremor Reminder"
		.. " > Open Fear-Caster Mob List.")
	y = y + 6 + note:GetStringHeight() + 10
	return y
end

-- Expiring Alerts: real alerts through the module's real queue + animation,
-- with the display options and what-to-alert-on toggles live in the card.
function SP.Wizard.BuildExpiringStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._expiringCard = card
	local function sv() ShamanPowerExpiringAlertsDB = ShamanPowerExpiringAlertsDB or {}; return ShamanPowerExpiringAlertsDB end
	local function sub(k) local t = sv(); t[k] = t[k] or {}; return t[k] end
	local function get(k, d) local v = sv()[k]; if v == nil then return d end; return v end
	local function sget(k, f, d) local t = sv()[k]; local v = t and t[f]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 90
	inner.previewMaxScale = 1.0
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("expiring", inner) end end
	C_Timer.After(0.02, fit)

	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 62); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Alerts appear like scrolling combat text. The preview shows one every few seconds. In game, they appear when something fades.")
	-- Keep every alert inside the box: shrink the borrowed frame (never
	-- enlarge) to fit the LONGEST demo line at the chosen sizes. Computed from
	-- the settings, not the live alerts, so the scale never changes while an
	-- alert is animating (that made them jitter).
	local measure = inner:CreateFontString(nil, "OVERLAY"); measure:Hide()
	local LONGEST = "Mana Spring Totem Expired FADED!"
	local lastKey
	local offMsg = inner:CreateFontString(nil, "OVERLAY"); offMsg:SetFontObject(Core.fonts.rowDim); offMsg:SetPoint("CENTER", inner, "CENTER", 0, 40); offMsg:SetWidth(inner:GetWidth() - 60); offMsg:SetJustifyH("CENTER"); offMsg:SetWordWrap(true); offMsg:Hide()
	offMsg:SetText("|cffff6060Every alert type is switched off|r - turn one on in the card to see it fire here.")
	inner:SetScript("OnUpdate", function()
		story:SetText(SP.expiringDemoStatus or "")
		local db = ShamanPowerExpiringAlertsDB
		local anyOn = db and get("enabled", true) and ((db.shields and db.shields.enabled) or (db.totems and db.totems.enabled) or (db.weaponImbues and db.weaponImbues.enabled))
		offMsg:SetShown(not anyOn)
		local f = SP.expiringAlertsFrame
		if not (f and f:GetParent() == inner) then return end
		local ts, is, dm, ol = get("textSize", 24), get("iconSize", 32), get("displayMode", "both"), get("fontOutline", true)
		local key = ts .. ":" .. is .. ":" .. dm .. ":" .. tostring(ol) .. ":" .. math.floor(inner:GetWidth()) .. ":" .. table.concat({ SP:FontFor("alerts", ts, ol and "OUTLINE" or "") }, ":")   -- a font change re-measures
		if key == lastKey then return end
		lastKey = key
		local w = 0
		if dm ~= "text" then w = w + is + 8 end
		if dm ~= "icon" then
			SP:SetSPFont(measure, "alerts", ts, ol and "OUTLINE" or ""); measure:SetText(LONGEST)
			w = w + (measure:GetStringWidth() or 0)
		end
		local target = math.min(1, (inner:GetWidth() - 24) / math.max(1, w))
		if math.abs(f:GetScale() - target) > 0.01 then f:SetScale(target) end
	end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function header(text)
		local h = card:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.tiny); h:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -(y + 6))
		h:SetText(text); h:SetTextColor(Core:Color("textDim")); y = y + 24
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", true) end

	header("LOOK")
	row("Dropdown", { label = "Display", disabled = off, get = function() return get("displayMode", "both") end, set = function(v) sv().displayMode = v; upd() end,
		values = function() return { both = "Icon + text", text = "Text only", icon = "Icon only" } end, order = function() return { "both", "text", "icon" } end })
	row("Dropdown", { label = "Animation", disabled = off, get = function() return get("animationStyle", "scrollUp") end, set = function(v) sv().animationStyle = v; upd() end,
		values = function() return { scrollUp = "Scroll up", scrollDown = "Scroll down", staticFade = "Static fade", bounce = "Bounce" } end, order = function() return { "scrollUp", "scrollDown", "staticFade", "bounce" } end })
	row("Slider", { label = "Text size", min = 12, max = 36, step = 1, disabled = off, get = function() return get("textSize", 24) end, set = function(v) sv().textSize = v; upd("UpdateExpiringAlertsAppearance") end })
	row("Slider", { label = "Icon size", min = 24, max = 64, step = 2, disabled = off, get = function() return get("iconSize", 32) end, set = function(v) sv().iconSize = v; upd("UpdateExpiringAlertsAppearance") end })
	row("Slider", { label = "Duration (s)", min = 1, max = 5, step = 0.5, disabled = off, get = function() return get("duration", 2.5) end, set = function(v) sv().duration = v; upd() end })
	-- stored as a whole percent (50-100); the slider runs on fractions so it reads "100%"
	row("Slider", { label = "Opacity", min = 0.5, max = 1.0, step = 0.05, isPercent = true, disabled = off, get = function() return get("opacity", 100) / 100 end, set = function(v) sv().opacity = math.floor(v * 100 + 0.5); upd() end })
	row("Toggle", { label = "Outlined text", disabled = off, get = function() return get("fontOutline", true) end, set = function(v) sv().fontOutline = v; upd("UpdateExpiringAlertsAppearance") end })

	header("ALERT WHEN THESE FADE")
	local function shOff() return off() or not sget("shields", "enabled", true) end
	row("Toggle", { label = "Shields", disabled = off, get = function() return sget("shields", "enabled", true) end, set = function(v) sub("shields").enabled = v; upd() end })
	row("Toggle", { label = "    " .. SPCompat.SpellLabel(324, "Lightning Shield"), disabled = shOff, get = function() return sget("shields", "lightning", true) end, set = function(v) sub("shields").lightning = v; upd() end })
	row("Toggle", { label = "    " .. SPCompat.SpellLabel(SPCompat.FOREVER and 408510 or 24398, "Water Shield"), disabled = shOff, get = function() return sget("shields", "water", true) end, set = function(v) sub("shields").water = v; upd() end })
	if not SP.ESTrackerUnavailable then
		row("Toggle", { label = "    " .. SPCompat.SpellLabel(974, "Earth Shield") .. " on your target", disabled = shOff,
			get = function() return sget("shields", "earthShield", true) end,
			set = function(v) sub("shields").earthShield = v; upd() end })
	end
	-- the shield-drop sound is ShamanPower's own (one setting with Shield Charges): it plays with these alerts off too
	row("Toggle", { label = "Sound When Your Shield Drops", get = function() return SP.opt ~= nil and SP.opt.shieldDropSound == true end,
		set = function(v) if SP.SetShieldDropSound then SP:SetShieldDropSound(v) end; upd() end })
	local function toOff() return off() or not sget("totems", "enabled", true) end
	row("Toggle", { label = "Totems", disabled = off, get = function() return sget("totems", "enabled", true) end, set = function(v) sub("totems").enabled = v; upd() end })
	row("Toggle", { label = "    Destroyed by a mob", disabled = toOff, get = function() return sget("totems", "destroyed", true) end, set = function(v) sub("totems").destroyed = v; upd() end })
	row("Toggle", { label = "    Expired", desc = "Off by default: it can show a lot of alerts.", disabled = toOff, get = function() return sget("totems", "expired", false) end, set = function(v) sub("totems").expired = v; upd() end })
	row("Toggle", { label = "    Sound", disabled = toOff, get = function() return sget("totems", "sound", false) end, set = function(v) sub("totems").sound = v; upd() end })
	local function imOff() return off() or not sget("weaponImbues", "enabled", true) end
	row("Toggle", { label = "Weapon imbues", disabled = off, get = function() return sget("weaponImbues", "enabled", true) end, set = function(v) sub("weaponImbues").enabled = v; upd() end })
	row("Toggle", { label = "    Sound", disabled = imOff, get = function() return sget("weaponImbues", "sound", false) end, set = function(v) sub("weaponImbues").sound = v; upd() end })
	row("Slider", { label = "Sound volume", min = 0, max = 100, step = 1, disabled = off, get = function() return get("soundVolume", 100) end, set = function(v) sv().soundVolume = v; upd() end })
	local note = card:CreateFontString(nil, "OVERLAY"); note:SetFontObject(Core.fonts.tiny); note:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -(y + 6))
	note:SetWidth(W); note:SetJustifyH("LEFT"); note:SetWordWrap(true); note:SetTextColor(Core:Color("textDim"))
	note:SetText("Pick each category's sound and main-hand / off-hand imbues separately in"
		.. " Settings > Alerts & Reminders > Expiring Alerts.")
	y = y + 6 + note:GetStringHeight() + 10
	return y
end

-- Totem Range: the REAL range overlay, animated for the totems the user
-- tracks, with the picker and appearance options in the card.
function SP.Wizard.BuildRangeStep(card, inner, y)
	local Widgets = ns.Widgets
	local function rt() SP:EnsureProfileTable("rangeTracker"); return SP.opt.rangeTracker end
	local function get(k, d) local t = SP.opt.rangeTracker; local v = t and t[k]; if v == nil then return d end; return v end
	local function tracked() ShamanPower_RangeTracker = ShamanPower_RangeTracker or {}; ShamanPower_RangeTracker.tracked = ShamanPower_RangeTracker.tracked or {}; return ShamanPower_RangeTracker.tracked end

	-- ---- preview: borrow the real frame; refit whenever it changes size ----
	inner.previewInsetBottom = 90
	inner.previewMaxScale = 1.4
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("sprange", inner) end end
	C_Timer.After(0.02, fit)
	local story = inner:CreateFontString(nil, "OVERLAY"); story:SetFontObject(Core.fonts.row)
	story:SetPoint("BOTTOM", inner, "BOTTOM", 0, 62); story:SetWidth(inner:GetWidth() - 40); story:SetJustifyH("CENTER"); story:SetWordWrap(true)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Green = you have that totem's buff. Red = the totem is down but you are out of its range. Gray = nobody has it down. Appears by itself whenever a shaman is in your group.")
	local lastW, lastH, acc = 0, 0, 0
	inner:SetScript("OnUpdate", function(_, e)
		story:SetText(SP.sprangeDemoStatus or "")
		acc = acc + e; if acc < 0.25 then return end; acc = 0
		local f = SP.spRangeFrame
		if f and f:GetParent() == inner then
			local w, h = f:GetWidth(), f:GetHeight()
			if w ~= lastW or h ~= lastH then lastW, lastH = w, h; fit() end
		end
	end)

	-- ---- card: not just for shamans ----
	local box = CreateFrame("Frame", nil, card); box:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); box:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	Core:SolidTex(box, "accent", "BACKGROUND", 0.10); Core:MakeBorder(box, "accent")
	local bw = card:GetWidth() - 36 - 24
	local bh = box:CreateFontString(nil, "OVERLAY"); bh:SetFontObject(Core.fonts.row); bh:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -10); bh:SetWidth(bw)
	bh:SetJustifyH("LEFT"); bh:SetWordWrap(true); bh:SetTextColor(Core:Color("accentHi"))
	bh:SetText(IS_SHAMAN and "NOT JUST FOR SHAMANS" or "THIS IS THE ONE FOR YOU")
	local bb = box:CreateFontString(nil, "OVERLAY"); bb:SetFontObject(Core.fonts.rowDim); bb:SetPoint("TOPLEFT", bh, "BOTTOMLEFT", 0, -6); bb:SetWidth(bw)
	bb:SetJustifyH("LEFT"); bb:SetWordWrap(true)
	bb:SetText(IS_SHAMAN and "Any class can use |cffE6EAF0Totem Range Tracker|r to see whether they are in range of their shaman's totems. Keep it on to track other shamans' totems in your group."
		or "Green means you are getting that totem's buff, red means the totem is down but you are standing outside it - move closer to your shaman. It only appears when there is a shaman in your group.")
	box:SetHeight(20 + bh:GetStringHeight() + 6 + bb:GetStringHeight() + 12)
	y = y + box:GetHeight() + 14

	-- ---- totem picker (chips, like the cooldown bar) ----
	local hdr = card:CreateFontString(nil, "OVERLAY"); hdr:SetFontObject(Core.fonts.tiny)
	hdr:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); hdr:SetText("TOTEMS TO TRACK"); hdr:SetTextColor(Core:Color("textDim"))
	y = y + 18
	local chipW = math.floor((card:GetWidth() - 36 - 8) / 2)
	local col, row = 0, 0
	local function paintChip(c)
		local on = tracked()[c.id] and true or false
		c.bg:SetColorTexture(Core:Color("accent", on and 0.28 or 0.06))
		Core:SetBorderColor(c, on and "accent" or "border")
		c.lbl:SetTextColor(Core:Color(on and "accentHi" or "textDim"))
		c.ic:SetDesaturated(not on); c.ic:SetAlpha(on and 1 or 0.55)
	end
	local seen = {}
	for _, t in ipairs(SP.TrackableTotems or {}) do
		if not seen[t.id] then
			seen[t.id] = true
			local c = CreateFrame("Button", nil, card); c:SetSize(chipW, 26)
			c:SetPoint("TOPLEFT", card, "TOPLEFT", 18 + col * (chipW + 8), -(y + row * 32))
			c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints(c); Core:MakeBorder(c, "border")
			c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(18, 18); c.ic:SetPoint("LEFT", c, "LEFT", 5, 0)
			c.ic:SetTexture(SP.TrackableTotemIcon and SP:TrackableTotemIcon(t) or GetSpellTexture(t.spellID)); c.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			c.lbl = c:CreateFontString(nil, "OVERLAY"); c.lbl:SetFontObject(Core.fonts.row); c.lbl:SetPoint("LEFT", c.ic, "RIGHT", 7, 0)
			c.lbl:SetPoint("RIGHT", c, "RIGHT", -6, 0); c.lbl:SetJustifyH("LEFT"); c.lbl:SetText(t.name)
			c.id = t.id
			c:SetScript("OnClick", function()
				tracked()[t.id] = (not tracked()[t.id]) or nil
				paintChip(c)
				if SP.sprangeDemo and SP.sprangeDemo.build then SP.sprangeDemo.build() else safecall("UpdateSPRangeFrame") end
				fit()
			end)
			paintChip(c)
			col = col + 1; if col == 2 then col = 0; row = row + 1 end
		end
	end
	y = y + (row + (col > 0 and 1 or 0)) * 32 + 10

	-- ---- appearance ----
	local W = card:GetWidth() - 36
	local function wrow(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(...) for _, fn in ipairs({ ... }) do safecall(fn) end; notify(); if SP.sprangeDemo and SP.sprangeDemo.build then SP.sprangeDemo.build() end; fit() end
	wrow("Slider", { label = "Icon size", min = 20, max = 60, step = 4, get = function() return get("iconSize", 36) end, set = function(v) rt().iconSize = v; upd("UpdateSPRangeFrame") end })
	wrow("Slider", { label = "Opacity", min = 0.2, max = 1.0, step = 0.1, get = function() return get("opacity", 1.0) end, set = function(v) rt().opacity = v; upd("UpdateSPRangeOpacity") end })
	wrow("Toggle", { label = "Vertical layout", get = function() return get("vertical", false) end, set = function(v) rt().vertical = v; upd("UpdateSPRangeFrame", "UpdateSPRangeBorder") end })
	wrow("Toggle", { label = "Show totem names", get = function() return not get("hideNames", false) end, set = function(v) rt().hideNames = not v; upd("UpdateSPRangeFrame") end })
	wrow("Toggle", { label = "Show border and title", get = function() return not get("hideBorder", false) end, set = function(v) rt().hideBorder = not v; upd("UpdateSPRangeBorder") end })
	return y
end

-- Assignments: the real window with a fake three-shaman roster.
function SP.Wizard.BuildAssignStep(card, inner, y)
	local Widgets = ns.Widgets
	inner.previewInsetBottom = 60
	inner.previewMaxScale = 1.0
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("assign", inner) end end
	C_Timer.After(0.02, fit)
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("You plus two other shamans who also run ShamanPower. Watch the raid leader change Nazgrel's Fire totem - everyone's window updates instantly.")

	-- other shamans need the addon too
	local box = CreateFrame("Frame", nil, card); box:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); box:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	Core:SolidTex(box, "accent", "BACKGROUND", 0.10); Core:MakeBorder(box, "accent")
	local bw = card:GetWidth() - 36 - 24
	local bh = box:CreateFontString(nil, "OVERLAY"); bh:SetFontObject(Core.fonts.row); bh:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -10); bh:SetWidth(bw)
	bh:SetJustifyH("LEFT"); bh:SetWordWrap(true); bh:SetTextColor(Core:Color("accentHi")); bh:SetText("OTHER SHAMANS SHOW UP ONLY IF THEY RUN SHAMANPOWER")
	local bb = box:CreateFontString(nil, "OVERLAY"); bb:SetFontObject(Core.fonts.rowDim); bb:SetPoint("TOPLEFT", bh, "BOTTOMLEFT", 0, -6); bb:SetWidth(bw)
	bb:SetJustifyH("LEFT"); bb:SetWordWrap(true)
	bb:SetText("Shamans talk to each other through the addon. A shaman without it will not appear in this list and cannot receive assignments - tell your fellow shamans to install it.")
	box:SetHeight(20 + bh:GetStringHeight() + 6 + bb:GetStringHeight() + 12)
	y = y + box:GetHeight() + 14

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	row("Toggle", { label = "Free Assign", desc = "Let anyone in the group set your totems, not just the leader and assistants.",
		get = function() return SP.opt.freeassign and true or false end,
		set = function(v)
			SP.opt.freeassign = v
			local me = SP.AllShamans and SP.AllShamans[SP.player]; if me then me.freeassign = v end
			if SP.SendSelf and IsInGroup() then pcall(SP.SendSelf, SP) end
			notify(); if ShamanPowerAssign and ShamanPowerAssign.Redraw then ShamanPowerAssign:Redraw() end
		end })
	row("Slider", { label = "Window size", min = 0.4, max = 3.0, step = 0.05, get = function() return SP.opt.configscale or 0.9 end,
		set = function(v) SP.opt.configscale = v; safecall("UpdateLayout"); safecall("UpdateRoster"); notify() end })
	return y
end

-- The Effects tab's preview is the split bar preview (MOCK_BARS) with the
-- effects running on it: MountMocks raises SP.Wizard.effectsDemo while it
-- builds that tab's mocks, and each mock hands its buttons here. Every effect
-- that is on plays on its button in the chosen style (the real effect code,
-- ShamanPowerCues.lua); the one-shots take turns in a 3.6 s cycle and the
-- expiring loop runs while it is on; a caption under each button says what it
-- shows. items: { btn (a frame with .icon) or pick (several: the first one
-- shown), cap, capAbove (the caption over the button: another effect's sits
-- under it), on, style, def, kind, at (one-shot: its point in the cycle) or
-- loop = true }.
function SP.Wizard.RunEffectsDemo(parent, items)
	local fx = SP.CueFx
	if not fx then return end
	local function O() return SP.Wizard.optOverride or SP.opt end
	local driver = CreateFrame("Frame", nil, parent)
	driver:SetAllPoints(parent)
	driver:SetFrameLevel(parent:GetFrameLevel() + 20)
	-- what each spot shows, under its button; "off" (dimmed) while that effect is off
	local function shownBtn(it)
		if not it.pick then return it.btn end
		for _, b in ipairs(it.pick) do if b:IsVisible() then return b end end
	end
	for _, it in ipairs(items) do
		if it.cap then
			local fs = driver:CreateFontString(nil, "OVERLAY")
			fs:SetFontObject(Core.fonts.tiny)
			fs:SetJustifyH("CENTER")
			fs:SetWordWrap(true)
			it.fs, it.offText = fs, it.cap .. "\n|cff808080off|r"
		end
	end
	local function captions(o)
		for _, it in ipairs(items) do
			local fs = it.fs
			if fs then
				local btn = shownBtn(it)
				if btn ~= it.capAt then
					it.capAt = btn
					fs:ClearAllPoints()
					if btn then
						if it.capAbove then fs:SetPoint("BOTTOM", btn, "TOP", 0, 6) else fs:SetPoint("TOP", btn, "BOTTOM", 0, -6) end
						fs:SetWidth(math.max(40, btn:GetWidth() + 8))
					end
				end
				fs:SetShown(btn ~= nil and btn:IsVisible())
				local on = o[it.on] and true or false
				if it.capOn ~= on then
					it.capOn = on
					fs:SetText(on and it.cap or it.offText)
					if on then fs:SetTextColor(Core:Color("text")) else fs:SetTextColor(Core:Color("textDim")) end
				end
			end
		end
	end
	local CYCLE, t, last, tick = 3.6, 0, 0, 1
	driver:SetScript("OnUpdate", function(_, e)
		local o = O()
		tick = tick + e
		if tick >= 0.25 then
			tick = 0
			captions(o)
			for _, it in ipairs(items) do
				local lb = it.loop and shownBtn(it)
				if lb then
					if it.loopAt and it.loopAt ~= lb then fx.stop(it.loopAt) end   -- (a pick that moved to another button)
					it.loopAt = lb
					if o[it.on] and lb:IsVisible() then fx.loop(lb, o[it.style] or it.def, it.kind) else fx.stop(lb) end
				end
			end
		end
		t = (t + e) % CYCLE
		for _, it in ipairs(items) do
			if it.at and o[it.on] and ((last < it.at and t >= it.at) or (t < last and (it.at > last or it.at <= t))) then
				local btn = it.btn
				if it.pick then
					btn = nil
					for _, b in ipairs(it.pick) do if b:IsVisible() then btn = b break end end
				end
				if btn and btn:IsVisible() then
					fx.play(btn, o[it.style] or it.def, it.kind)
					if it.kind == "destroyed" and o.totemCueDestroyedMark ~= false then fx.mark(btn) end
					-- the cooldown bar's Red X Until Recast, in that bar's own look
					if it.mark and o[it.mark] then fx.mark(btn, SP.ThemeCue and SP.ThemeCue.lookOf and SP.ThemeCue.lookOf(it.kind) or nil) end
				end
			end
		end
		last = t
	end)
end

-- Effects: the totem bar and cooldown bar mocks stacked, with every effect
-- that is on playing on them (RunEffectsDemo), and the Effects settings in the
-- card: the same options as Settings > Bars > Totem Bar / Cooldown Bar > Effects.
function SP.Wizard.BuildEffectsStep(card, inner, y)
	local Widgets = ns.Widgets
	local W = SP.Wizard
	local top = CreateFrame("Frame", nil, inner)
	top:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, 0)
	top:SetPoint("BOTTOMRIGHT", inner, "RIGHT", 0, -20)
	local bottom = CreateFrame("Frame", nil, inner)
	bottom:SetPoint("TOPLEFT", inner, "LEFT", 0, -20)
	bottom:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", 0, 0)
	local dummy = CreateFrame("Frame", nil, inner)
	dummy:SetSize(400, 10)
	dummy:Hide()
	local wasPreviewOnly, wasEffects = W.previewOnly, W.effectsDemo
	W.previewOnly, W.effectsDemo = true, true
	local totemMock = (ns.PaneBuilders and ns.PaneBuilders.BuildTotemBarPane) or W.BuildTotemBarStep
	local ok, err = pcall(totemMock, dummy, top, 0)
	if not ok then print("|cff0070ddShamanPower|r: effects preview (totem bar) failed: " .. tostring(err)) end
	ok, err = pcall(W.BuildCooldownBarStep, dummy, bottom, 0)
	if not ok then print("|cff0070ddShamanPower|r: effects preview (cooldown bar) failed: " .. tostring(err)) end
	W.previewOnly, W.effectsDemo = wasPreviewOnly, wasEffects
	-- the mocks' own captions describe their own steps
	for _, pin in ipairs({ top, bottom }) do
		pin:SetClipsChildren(true)
		for _, r in ipairs({ pin:GetRegions() }) do
			if r.IsObjectType and r:IsObjectType("FontString") then r:Hide() end
		end
	end
	-- The mocks size themselves by height (and from their own OnUpdate); a bar
	-- wider than the panel is shrunk to fit, as the settings pane does (MountMocks),
	-- with room for the captions under its end buttons.
	local function fit()
		for _, pin in ipairs({ top, bottom }) do
			if pin:IsShown() then
				local widest = 0
				for _, ch in ipairs({ pin:GetChildren() }) do
					if ch:IsShown() then
						local w = ch:GetWidth() * ch:GetScale()
						if w > widest then widest = w end
					end
				end
				local avail = pin:GetWidth() * pin:GetScale() - 60   -- the panel's own width, whatever scale the pin has now
				if widest > 0 and avail > 40 then pin:SetScale(math.min(1, avail / widest)) end
			end
		end
	end
	fit()
	C_Timer.After(0, fit)
	C_Timer.After(0.2, fit)

	local width = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, width
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function O() return SP.opt end
	local function set(key)
		return function(v) SP.opt[key] = v; if SP.ApplyCueSettings then SP:ApplyCueSettings() end; notify(); Widgets:RefreshAll(card) end
	end
	local STYLES = function() return { shake = "Shake", pop = "Pop", flash = "Flash", glow = "Glow" } end
	local STYLE_ORDER = function() return { "shake", "pop", "flash", "glow" } end
	-- each effect's own two added styles (the same lists as the Effects page)
	local function plus(base, baseOrder, k1, n1, k2, n2)
		return function() local v = base(); v[k1], v[k2] = n1, n2; return v end,
			function() local o = baseOrder(); o[#o + 1] = k1; o[#o + 1] = k2; return o end
	end
	local function cue(label, desc, onKey, styleKey, def, values, order)
		row("Toggle", { label = label, desc = desc, get = function() return O()[onKey] and true or false end, set = set(onKey) })
		row("Dropdown", { label = "Style", disabled = function() return not O()[onKey] end,
			get = function() return O()[styleKey] or def end, set = set(styleKey),
			values = values or STYLES, order = order or STYLE_ORDER })
	end
	row("SectionHeader", { label = "Totem bar" })
	cue("Totem destroyed", "A totem killed before its time plays this, in red. Your own dismiss, Totemic Call and dying do not count.",
		"totemCueDestroyed", "totemCueDestroyedStyle", "shake", plus(STYLES, STYLE_ORDER, "crumble", "Crumble", "frameblink", "Frame blink"))
	row("Toggle", { label = "Red X until recast", desc = "Also a red X on the button until you drop that element again (5 seconds at most).",
		disabled = function() return not O().totemCueDestroyed end,
		get = function() return O().totemCueDestroyedMark ~= false end, set = set("totemCueDestroyedMark") })
	cue("Totem expired", "A totem that runs out plays this, in white.", "totemCueExpired", "totemCueExpiredStyle", "pop",
		plus(STYLES, STYLE_ORDER, "ringin", "Ring draws in", "underline", "Underline runs out"))
	cue("Totem expiring soon", "Over a totem's last seconds its button pulses darker, or its edges glow orange.",
		"totemCueExpiring", "totemCueExpiringStyle", "pulse",
		(function()   -- (and Turns red, as on the Effects page)
			local v, o = plus(function() return { pulse = "Pulse", glow = "Glow" } end, function() return { "pulse", "glow" } end,
				"drain", "Frame drains", "underbar", "Bar under it")
			return function() local t = v(); t.red = "Turns red"; return t end,
				function() local t = o(); t[#t + 1] = "red"; return t end
		end)())
	row("Slider", { label = "Seconds before it ends", min = 3, max = 15, step = 1,
		disabled = function() return not O().totemCueExpiring end,
		get = function() return O().totemCueExpiringSecs or 5 end, set = set("totemCueExpiringSecs") })
	row("SectionHeader", { label = "Cooldown bar" })
	cue("Cooldown ready", "A cooldown on the bar that is ready again plays this, in gold.", "cdbarCueReady", "cdbarCueReadyStyle", "pop",
		plus(STYLES, STYLE_ORDER, "shine", "Shine", "dot", "Dot"))
	cue("Weapon imbue gone", "A weapon imbue that drops off (it ran out, or the weapon was swapped) plays this on the imbue button, in blue.",
		"cdbarCueImbue", "cdbarCueImbueStyle", "shake", plus(STYLES, STYLE_ORDER, "flare", "Element flare", "flag", "Corner flag"))
	cue("Shield gone", SPCompat.FOREVER
			and "The shield button plays a blue effect when your shield fades out of combat. In combat, it pulses red while you have no shield (at 100% Cooldown Bar opacity)."
			or "The shield button plays this effect in blue when your shield fades.",
		"cdbarCueShield", "cdbarCueShieldStyle", "shake", plus(STYLES, STYLE_ORDER, "burst", "Shield burst", "blinkflag", "Frame blink + flag"))
	return y
end

function SP.Wizard.BuildCooldownBarStep(card, inner, y)
	if not SP.Wizard.previewOnly then SP.Wizard._cdbarCard = card end   -- its switch redraws the step's rows
	local Widgets = ns.Widgets
	local horde = UnitFactionGroup and UnitFactionGroup("player") == "Horde"
	-- Spells the real bar can track, in bar order. roles = who sees the chip.
	local SPELLS = {
		{ id = 324,   name = "Shield",         cdType = 1, opt = "cdbarShowShields",          cd = 0,  ready = 0,  charges = "3", color = {0.4, 0.6, 1.0} },
		{ id = 36936, name = "Recall", long = GetSpellInfo(36936) or "Totemic Call",
		  cdType = 2, opt = "cdbarShowRecall", cd = 6, ready = 5, color = {0.6, 0.4, 0.2} },
		{ id = 20608, name = "Ankh",           cdType = 3, opt = "cdbarShowReincarnation",    cd = 14, ready = 6,  count = "2", color = {0.8, 0.2, 0.2} },
		{ id = 16188, name = "NS", long = "Nature's Swiftness", cdType = 4, opt = "cdbarShowNS",           cd = 9,  ready = 4,  color = {0.2, 0.8, 0.3}, roles = { restoration = true } },
		{ id = 16190, name = "Mana Tide",      cdType = 5, opt = "cdbarShowManaTide",         cd = 11, ready = 3,  color = {0.2, 0.5, 1.0}, roles = { restoration = true } },
		{ id = 30823, name = "Sham. Rage", long = "Shamanistic Rage", cdType = 8, opt = "cdbarShowShamanisticRage", cd = 8, ready = 5,  color = {0.8, 0.5, 0.1}, roles = { enhancement = true } },
		{ id = horde and 2825 or 32182, name = horde and "Bloodlust" or "Heroism", cdType = 6, opt = "cdbarShowBloodlust", cd = 16, ready = 4, color = {0.8, 0.1, 0.1} },
		{ id = 16166, name = SPCompat.FOREVER and "Ltng. Mastery" or "Ele. Mastery", long = SPCompat.SpellLabel(16166, "Elemental Mastery"), cdType = 9, opt = "cdbarShowElementalMastery", cd = 10, ready = 5, color = {0.9, 0.6, 0.1}, roles = { elemental = true } },
		-- WoW: Forever only; the chips exist only where the client has the spell
		{ id = 425336, name = "Farseer", long = "Rage of the Farseer", cdType = 10, opt = "cdbarShowRageOfTheFarseer", cd = 16, ready = 4, color = {0.8, 0.1, 0.1}, roles = { enhancement = true }, only = function() return GetSpellInfo(425336) ~= nil end },
		{ id = 437009, name = "Totemic Call", long = SPCompat.SpellLabel(437009, "Totemic Call"), cdType = 11, opt = "cdbarShowTotemicProjection", cd = 12, ready = 5, color = {0.6, 0.4, 0.2}, only = function() return GetSpellInfo(437009) ~= nil end },
		{ id = 408521, name = "Riptide", cdType = 13, opt = "cdbarShowRiptide", cd = 6, ready = 3, color = {0.2, 0.8, 0.8}, roles = { restoration = true }, only = function() return GetSpellInfo(408521) ~= nil end },
		{ id = 8232,  name = "Imbues", long = "Weapon Imbues",  cdType = 7, opt = "cdbarShowImbues",           cd = 0,  ready = 0,  imbue = true, color = {0.6, 0.8, 1.0} },
	}
	-- spell exists in this client's data (asked of the client for every chip: WoW: Forever has no
	-- Bloodlust, Shamanistic Rage ...; other clients have no Rage of the Farseer / Totemic Call)
	-- a sample's look as its item on the real bar has it (the Cooldown Bar page's item menus:
	-- SP:CdItemOpt); a preview of other settings (Wizard.optOverride) keeps the shared ones
	local function ItemLook(sp, name, shared)
		if sp.cdType and SP.CdItemOpt and OPT() == SP.opt then return SP:CdItemOpt(sp.cdType, name) end
		return shared
	end
	local function ItemSweep(sp)
		if sp.cdType and SP.CdItemOpt and OPT() == SP.opt then return SP:CdItemOpt(sp.cdType, "sweep") end
		if OPT().cdbarShowColorSweep == false then return "none" end
		return OPT().cdbarSweepStyle or "greys"
	end
	local function onClient(sp)
		if sp.only and not sp.only() then return false end
		if SPCompat and SPCompat.SpellExists and sp.id then return SPCompat.SpellExists(sp.id) end
		return true
	end
	local function visible(sp) return onClient(sp) and (not sp.roles or sp.roles[state.role] or SP.Wizard.previewOnly) and OPT()[sp.opt] ~= false end
	local function roleSees(sp) return onClient(sp) and (not sp.roles or sp.roles[state.role]) end

	-- ---- mock bar (mirrors the real bar: dark backdrop, 36px buttons) ----
	local SIZE, GAP = 36, 6
	local bar = CreateFrame("Frame", nil, inner)
	bar:SetPoint("CENTER", inner, "CENTER", 0, 10)
	local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(bar); bg:SetColorTexture(0, 0, 0, 0.7)
	Core:MakeBorder(bar, "border")
	local buttons = {}
	for i, sp in ipairs(SPELLS) do
		-- The mock's short labels have fixed-width slots; only the long chip labels localize.
		if not sp.imbue then
			if sp.long then sp.long = SPCompat.SpellLabel(sp.id, sp.long) end
		end
		local btn = CreateFrame("Frame", nil, bar); btn:SetSize(SIZE, SIZE)
		local icon = btn:CreateTexture(nil, "ARTWORK"); icon:SetAllPoints(btn)
		icon:SetTexture(GetSpellTexture(sp.id)); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- Gray sweep overlay; style and direction match the real bar.
		local gray = btn:CreateTexture(nil, "ARTWORK", nil, 1); gray:SetPoint("TOPLEFT"); gray:SetPoint("TOPRIGHT"); gray:SetHeight(0)
		gray:SetTexture(GetSpellTexture(sp.id)); gray:SetDesaturated(true); gray:SetVertexColor(0.5, 0.5, 0.5); gray:Hide()
		-- Clock Sweep (only used when Sweep Style is "Clock Sweep")
		local cdr = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate"); cdr:SetAllPoints(icon); cdr:SetDrawEdge(false); cdr:SetSwipeColor(0, 0, 0, 0.8)
		if SP.ShapeIconTexture then   -- Cooldown Bar Icon Shape
			SP:ShapeIconTexture(icon, icon, "cooldown"); SP:ShapeIconTexture(gray, icon, "cooldown"); SP:ShapeCooldown(cdr, "cooldown")
		end
		if cdr.SetHideCountdownNumbers then cdr:SetHideCountdownNumbers(true) end
		-- Progress bar (position follows cdbarProgressPosition, laid out below).
		local pbg = btn:CreateTexture(nil, "BACKGROUND", nil, 2); pbg:SetColorTexture(0, 0, 0, 0.6); pbg:SetSize(3, SIZE)
		local pb = btn:CreateTexture(nil, "ARTWORK", nil, 2); SP:SetSPBarColor(pb, "cooldown", sp.color[1], sp.color[2], sp.color[3], 1); pb:SetSize(3, SIZE)
		local txt = btn:CreateFontString(nil, "OVERLAY", nil, 7); SP:SetSPFont(txt, "timers", 10, "OUTLINE"); txt:SetPoint("CENTER"); txt:SetTextColor(1, 1, 1)
		local corner = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); corner:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
		corner:SetText(sp.charges or sp.count or "")
		local lbl = btn:CreateFontString(nil, "OVERLAY"); lbl:SetFontObject(Core.fonts.tiny); lbl:SetPoint("TOP", btn, "BOTTOM", 0, -8)
		-- Fira is wider than the old narrow font: at 9 neighbors like Bloodlust / Imbues stay apart
		local capPath, _, capFlags = lbl:GetFont(); if capPath then lbl:SetFont(capPath, 9, capFlags or "") end
		lbl:SetText(sp.name); lbl:SetWidth(SIZE + GAP + 14); lbl:SetJustifyH("CENTER"); lbl:SetWordWrap(false)
		-- Shield charge bar (Show Shield Charge Bar): full, like the "3" on the chip
		local strip
		if sp.charges then
			strip = CreateFrame("StatusBar", nil, btn)
			local back = strip:CreateTexture(nil, "BACKGROUND")
			back:SetPoint("TOPLEFT", strip, "TOPLEFT", -1, 1); back:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 1, -1)
			back:SetColorTexture(0, 0, 0, 0.6)
			strip:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8"); strip:SetStatusBarColor(0.2, 0.6, 1.0)
			strip:SetMinMaxValues(0, 3); strip:SetValue(tonumber(sp.charges) or 3)
			strip.d = {}
			for k = 1, 2 do local d = strip:CreateTexture(nil, "OVERLAY"); d:SetColorTexture(0, 0, 0, 0.9); strip.d[k] = d end
			strip:Hide()
		end
		-- Staggered sim clock so the bar is not in lockstep.
		btn.icon = icon   -- for the Effects tab's demo (RunEffectsDemo)
		btn.spShapeKind = "cooldown"   -- (its looks take the Cooldown Bar's Icon Shape)
		buttons[i] = { sp = sp, f = btn, icon = icon, gray = gray, cdr = cdr, lbl = lbl, pbg = pbg, corner = corner, pb = pb, txt = txt, strip = strip, t = (i * 2.7) % math.max(1, sp.cd + sp.ready), onCd = false }
	end
	-- Effects tab: the first cooldown shown plays Cooldown Ready, the imbue chip
	-- Weapon Imbue Gone and the shield chip Shield Gone
	if SP.Wizard.effectsDemo and SP.Wizard.RunEffectsDemo then
		local cds, imbue, shield = {}, nil, nil
		for _, b in ipairs(buttons) do
			if b.sp.charges then shield = b.f
			elseif b.sp.imbue then imbue = b.f
			elseif (b.sp.cd or 0) > 0 then cds[#cds + 1] = b.f end
		end
		local cdsAlmost = {}   -- (every cooldown but the first, which shows Ready)
		for k = 2, #cds do cdsAlmost[#cdsAlmost + 1] = cds[k] end
		SP.Wizard.RunEffectsDemo(bar, {
			{ pick = cds, cap = "Ready", on = "cdbarCueReady", style = "cdbarCueReadyStyle", def = "pop", kind = "ready", at = 1.7 },
			{ btn = imbue, cap = "Imbue gone", on = "cdbarCueImbue", style = "cdbarCueImbueStyle", def = "shake", kind = "imbue", at = 2.4, mark = "cdbarCueImbueMark" },
			{ btn = shield, cap = "Shield gone", on = "cdbarCueShield", style = "cdbarCueShieldStyle", def = "shake", kind = "shield", at = 3.1, mark = "cdbarCueShieldMark" },
			-- Running Out (its last seconds): a loop on the shield chip, captioned over it
			{ btn = shield, cap = "Running out", capAbove = true, on = "cdbarCueRunning", style = "cdbarCueRunningStyle", def = "red", kind = "running", loop = true },
			-- Turns Red While Missing: the imbue chip red, captioned over it
			{ btn = imbue, cap = "Missing", capAbove = true, on = "cdbarCueMissing", def = "red", kind = "running", loop = true },
			-- Cooldown Almost Ready: a loop in gold on another cooldown (the first one shown plays Ready)
			{ pick = cdsAlmost, cap = "Almost ready", on = "cdbarCueAlmost", style = "cdbarCueAlmostStyle", def = "glow", kind = "almost", loop = true },
		})
	end

	-- Progress bar + duration text geometry, same anchors as
	-- UpdateCooldownBarProgressBars / the duration text locations.
	local function layoutBars()
		local pos, size = OPT().cdbarProgressPosition or "left", OPT().cdbarProgressBarHeight or 3
		local tl, ts = OPT().cdbarDurationTextLocation or "none", OPT().cdbarDurationTextSize or 8
		for _, b in ipairs(buttons) do
			local f, pbg, pb, txt = b.f, b.pbg, b.pb, b.txt
			pbg:ClearAllPoints(); pb:ClearAllPoints(); txt:ClearAllPoints()
			b.vert = (pos == "left" or pos == "right" or pos == "top_vert" or pos == "bottom_vert" or pos == "on_icon")
			if pos == "bottom" then
				pbg:SetSize(SIZE, size); pbg:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -1); pb:SetSize(SIZE, size); pb:SetPoint("TOPLEFT", pbg, "TOPLEFT")
			elseif pos == "top" then
				pbg:SetSize(SIZE, size); pbg:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 1); pb:SetSize(SIZE, size); pb:SetPoint("TOPLEFT", pbg, "TOPLEFT")
			elseif pos == "bottom_vert" then
				pbg:SetSize(size, SIZE); pbg:SetPoint("TOP", f, "BOTTOM", 0, -1); pb:SetSize(size, SIZE); pb:SetPoint("BOTTOMLEFT", pbg, "BOTTOMLEFT")
			elseif pos == "top_vert" then
				pbg:SetSize(size, SIZE); pbg:SetPoint("BOTTOM", f, "TOP", 0, 1); pb:SetSize(size, SIZE); pb:SetPoint("BOTTOMLEFT", pbg, "BOTTOMLEFT")
			elseif pos == "on_icon" then
				pbg:SetSize(size, SIZE); pbg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); pb:SetSize(size, SIZE); pb:SetPoint("BOTTOMLEFT", pbg, "BOTTOMLEFT")
			elseif pos == "right" then
				pbg:SetSize(size, SIZE); pbg:SetPoint("TOPLEFT", f, "TOPRIGHT", 1, 0); pb:SetSize(size, SIZE); pb:SetPoint("BOTTOMLEFT", pbg, "BOTTOMLEFT")
			else -- left
				pbg:SetSize(size, SIZE); pbg:SetPoint("TOPRIGHT", f, "TOPLEFT", -1, 0); pb:SetSize(size, SIZE); pb:SetPoint("BOTTOMLEFT", pbg, "BOTTOMLEFT")
			end
			b.textMode = tl
			if tl == "inside" then
				SP:SetSPFont(txt, "timers", ts, "OUTLINE"); txt:SetPoint("CENTER", pbg, "CENTER")
			elseif tl == "outside" then
				SP:SetSPFont(txt, "timers", ts, "OUTLINE")
				if pos == "bottom" or pos == "bottom_vert" then txt:SetPoint("TOP", pbg, "BOTTOM", 0, -1)
				elseif pos == "top" or pos == "top_vert" then txt:SetPoint("BOTTOM", pbg, "TOP", 0, 1)
				elseif pos == "right" then txt:SetPoint("LEFT", pbg, "RIGHT", 1, 0)
				else txt:SetPoint("RIGHT", pbg, "LEFT", -1, 0) end
			elseif tl == "icon" then
				SP:SetSPFont(txt, "timers", 9, "OUTLINE"); txt:SetPoint("CENTER", f, "CENTER")
			else -- "none": legacy centre text, only if the CD Text toggle is on
				SP:SetSPFont(txt, "timers", 10, "OUTLINE"); txt:SetPoint("CENTER", f, "CENTER")
			end
			-- shield charge bar: same geometry as PaintShieldChargeStrip, count lifted above it
			if b.strip then
				local on = ItemLook(b.sp, "chargeBar", OPT().cdbarShieldChargeBar) and true or false
				local sh = math.max(3, math.floor(SIZE * 0.14 + 0.5))
				if on then
					local inset = 2 + ((pos == "on_icon" and ItemLook(b.sp, "progressBar", OPT().cdbarShowProgressBars ~= false)) and size or 0)
					local st = b.strip
					st:ClearAllPoints()
					st:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, 2); st:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, 2); st:SetHeight(sh)
					local sw = SIZE - 2 * inset
					for k, d in ipairs(st.d) do
						d:ClearAllPoints(); d:SetWidth(1)
						d:SetPoint("TOP", st, "TOPLEFT", sw * k / 3, 0); d:SetPoint("BOTTOM", st, "BOTTOMLEFT", sw * k / 3, 0)
					end
				end
				b.strip:SetShown(on)
				b.corner:ClearAllPoints(); b.corner:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, on and (sh + 3) or 1)
				b.corner:SetShown(ItemLook(b.sp, "chargeCount", OPT().cdbarShowShieldCount ~= false) and true or false)
			end
		end
	end
	local lastGeom = { false }   -- never equal to a real value: the first frame lays out
	local function layoutMock()
		local lay = OPT().cdbarLayout or OPT().layout or "Horizontal"
		local vertical = (lay ~= "Horizontal" and lay ~= "Square")   -- (3.0.9.20: Square is the totem bar's; a row here)
		local n, x = 0, 10
		for _, b in ipairs(buttons) do
			if visible(b.sp) then
				b.f:ClearAllPoints(); b.lbl:ClearAllPoints()
				if vertical then
					b.f:SetPoint("TOP", bar, "TOP", -30, -x)
					b.lbl:SetPoint("LEFT", b.f, "RIGHT", 10, 0); b.lbl:SetJustifyH("LEFT"); b.lbl:SetWidth(90)
				else
					b.f:SetPoint("LEFT", bar, "LEFT", x, 6)
					b.lbl:SetPoint("TOP", b.f, "BOTTOM", 0, -8); b.lbl:SetJustifyH("CENTER"); b.lbl:SetWidth(SIZE + GAP + 14)
				end
				b.f:Show(); b.lbl:SetShown(not SP.Wizard.previewOnly)
				x = x + SIZE + GAP + 4; n = n + 1
			else b.f:Hide() end
		end
		local labelH = SP.Wizard.previewOnly and 0 or 24
		if vertical then bar:SetSize(SIZE + (SP.Wizard.previewOnly and 20 or 120), math.max(60, x + 6)) else bar:SetSize(math.max(60, x + 6), SIZE + 12 + labelH) end
		bar:ClearAllPoints(); bar:SetPoint("CENTER", inner, "CENTER", 0, SP.Wizard.previewOnly and 0 or 10)
		layoutBars()
	end

	bar:SetScript("OnUpdate", function(_, e)
		local showBars  = OPT().cdbarShowProgressBars ~= false
		local showText  = OPT().cdbarShowCDText ~= false
		-- the bars' geometry settings, compared one by one (no string built per frame)
		local o = OPT()
		local g = lastGeom
		local shieldSp = buttons[1] and buttons[1].sp   -- (the shield: its charge bar and count)
		local chargeBar = ItemLook(shieldSp, "chargeBar", o.cdbarShieldChargeBar)
		local chargeCount = ItemLook(shieldSp, "chargeCount", o.cdbarShowShieldCount)
		local shieldBar = ItemLook(shieldSp, "progressBar", o.cdbarShowProgressBars)
		if o.cdbarProgressPosition ~= g[1] or o.cdbarProgressBarHeight ~= g[2] or o.cdbarDurationTextLocation ~= g[3]
			or o.cdbarDurationTextSize ~= g[4] or chargeBar ~= g[5] or chargeCount ~= g[6] or shieldBar ~= g[7] then
			g[1], g[2], g[3] = o.cdbarProgressPosition, o.cdbarProgressBarHeight, o.cdbarDurationTextLocation
			g[4], g[5], g[6], g[7] = o.cdbarDurationTextSize, chargeBar, chargeCount, shieldBar
			layoutBars()
		end
		local opacity, fullActive = OPT().cooldownBarOpacity or 1, OPT().cooldownBarFullOpacityWhenActive
		local sc = OPT().cooldownBarScale or 0.9
		if SP.Wizard.previewOnly then sc = math.min(sc, (inner:GetHeight() - 6) / math.max(1, bar:GetHeight())) end
		bar:SetScale(sc)
		local hideFrame = OPT().hideCooldownBarFrame
		bg:SetShown(not hideFrame)
		for _, t in pairs(bar.spBorder or {}) do t:SetShown(not hideFrame) end
		for _, b in ipairs(buttons) do
			if b.f:IsShown() then
				local sp = b.sp
				b.f:SetAlpha((fullActive and b.onCd) and 1 or opacity)
				local bars = ItemLook(sp, "progressBar", showBars) and true or false
				b.pbg:SetShown(bars); b.pb:SetShown(bars)
				local sweep = ItemSweep(sp)
				local direction = ItemLook(sp, "sweepDirection", OPT().cdbarSweepDirection)
				if sp.cd > 0 then
					b.t = b.t + e
					local cycle = sp.cd + sp.ready
					if b.t >= cycle then b.t = b.t - cycle end
					local onCd = b.t < sp.cd
					b.onCd = onCd
					if onCd then
						local remain = sp.cd - b.t
						local frac = remain / sp.cd
						if b.vert then b.pb:SetHeight(math.max(0.5, SIZE * frac)) else b.pb:SetWidth(math.max(0.5, SIZE * frac)) end
						-- duration text: chosen location, or the legacy centre text when the toggle is on
						local wantText = (b.textMode ~= "none" and b.textMode ~= nil) or ItemLook(sp, "timeOnIcon", showText)
						b.txt:SetText(wantText and tostring(math.ceil(remain)) or "")
						local style = sweep
						if style == "radial" then
							b.gray:Hide()
							if not b.radialSet then b.cdr:SetCooldown(GetTime() - b.t, sp.cd); b.radialSet = true end
						elseif style ~= "none" then
							if b.radialSet then b.cdr:Clear(); b.radialSet = nil end
							local dep = (style == "fills") and frac or (1 - frac)
							PaintVerticalSweep(b.gray, b.icon, SIZE, dep, style, direction)
						else
							b.gray:Hide(); if b.radialSet then b.cdr:Clear(); b.radialSet = nil end
						end
						if sp.count then b.corner:Hide() end          -- Ankh count hides while on cooldown
					else
						if b.vert then b.pb:SetHeight(SIZE) else b.pb:SetWidth(SIZE) end
						b.txt:SetText(""); b.gray:Hide()
						if b.radialSet then b.cdr:Clear(); b.radialSet = nil end
						if sp.count then b.corner:Show() end
					end
				else
					-- Shields stay up; imbues show their duration, even with Clock Sweep.
					if b.vert then b.pb:SetHeight(SIZE) else b.pb:SetWidth(SIZE) end
					b.gray:Hide(); b.txt:SetText("")
					if sp.imbue and sweep ~= "none" then
						b.t = (b.t + e) % 20
						local style = sweep
						local dep = b.t / 20
						if style == "fills" then dep = 1 - dep end
						PaintVerticalSweep(b.gray, b.icon, SIZE, dep, style, direction)
					end
				end
			end
		end
	end)

	if SP.Wizard.previewOnly then layoutMock(); return y end
	-- ---- appearance (from Settings > Bars) ----
	local function wrow(kind, opts)
		opts.x, opts.y, opts.width = 18, y, card:GetWidth() - 36
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	-- Layout and the frame lead, as on the totem bar step: the first things a new
	-- player looks for, and everything under the spell chips is out of sight
	wrow("Dropdown", { label = "Layout", get = function() return OPT().cdbarLayout or OPT().layout or "Horizontal" end,
		set = function(v) OPT().cdbarLayout = v; safecall("UpdateCooldownBarLayout"); safecall("UpdateCooldownBar"); safecall("LayoutShieldFlyout"); safecall("LayoutWeaponImbueFlyout"); notify(); layoutMock() end,
		values = LAYOUT_VALUES, order = LAYOUT_ORDER })
	wrow("Slider", { label = "Size", min = 0.4, max = 3.0, step = 0.05, get = function() return OPT().cooldownBarScale or 0.9 end,
		set = function(v) OPT().cooldownBarScale = v; safecall("UpdateCooldownBarScale"); notify() end })
	wrow("Toggle", { label = "Show Bar Background and Border", get = function() return not OPT().hideCooldownBarFrame end,
		set = function(v) OPT().hideCooldownBarFrame = not v; safecall("UpdateCooldownBarFrame"); notify() end })
	y = y + 12
	-- ---- spell chips in the card: which spells appear on the bar ----
	local hdr = card:CreateFontString(nil, "OVERLAY"); hdr:SetFontObject(Core.fonts.tiny)
	hdr:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y); hdr:SetText("SPELLS ON THE BAR"); hdr:SetTextColor(Core:Color("textDim"))
	y = y + 18
	local chipW = math.floor((card:GetWidth() - 36 - 8) / 2)
	local chips, col, row = {}, 0, 0
	local function paintChip(c)
		local on = OPT()[c.sp.opt] ~= false
		c.bg:SetColorTexture(Core:Color("accent", on and 0.28 or 0.06))
		Core:SetBorderColor(c, on and "accent" or "border")
		c.lbl:SetTextColor(Core:Color(on and "accentHi" or "textDim"))
		c.ic:SetDesaturated(not on); c.ic:SetAlpha(on and 1 or 0.55)
	end
	for _, sp in ipairs(SPELLS) do
		if roleSees(sp) then
			local c = CreateFrame("Button", nil, card); c:SetSize(chipW, 26)
			c:SetPoint("TOPLEFT", card, "TOPLEFT", 18 + col * (chipW + 8), -(y + row * 32))
			c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints(c)
			Core:MakeBorder(c, "border")
			c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(18, 18); c.ic:SetPoint("LEFT", c, "LEFT", 5, 0)
			c.ic:SetTexture(GetSpellTexture(sp.id)); c.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			c.lbl = c:CreateFontString(nil, "OVERLAY"); c.lbl:SetFontObject(Core.fonts.row); c.lbl:SetPoint("LEFT", c.ic, "RIGHT", 7, 0)
			c.lbl:SetPoint("RIGHT", c, "RIGHT", -6, 0); c.lbl:SetJustifyH("LEFT"); c.lbl:SetText(sp.long or sp.name)
			c.sp = sp
			c:SetScript("OnClick", function()
				OPT()[sp.opt] = not (OPT()[sp.opt] ~= false)
				if not InCombatLockdown() and SP.RecreateCooldownBar then pcall(SP.RecreateCooldownBar, SP) end
				local reg = LibStub and LibStub("AceConfigRegistry-3.0", true); if reg then reg:NotifyChange("ShamanPower") end
				paintChip(c); layoutMock(); if sp.imbue then RefreshSweepRows() end
			end)
			paintChip(c)
			chips[#chips + 1] = c
			col = col + 1; if col == 2 then col = 0; row = row + 1 end
		end
	end
	local note = card:CreateFontString(nil, "OVERLAY"); note:SetFontObject(Core.fonts.tiny)
	note:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -(y + (row + (col > 0 and 1 or 0)) * 32 + 6))
	note:SetWidth(card:GetWidth() - 36); note:SetJustifyH("LEFT"); note:SetWordWrap(true); note:SetTextColor(Core:Color("textDim"))
	note:SetText("Spells you have not learned yet are hidden on the real bar automatically.")
	y = y + (row + (col > 0 and 1 or 0)) * 32 + 6 + note:GetStringHeight() + 14

	wrow("Dropdown", { label = "Sweep style", disabled = function() return OPT().cdbarShowColorSweep == false end,
		get = function() return OPT().cdbarSweepStyle or "greys" end,
		set = function(v) SP.opt.cdbarSweepStyle = v; safecall("RebuildShieldChargeContainer"); safecall("UpdateCooldownBar"); notify(); RefreshSweepRows() end,
		values = function() return { greys = "Vertical - Grays Out", fills = "Vertical - Fills Back In", radial = "Clock Sweep" } end,
		order = function() return { "greys", "fills", "radial" } end })
	if OPT().cdbarShowColorSweep ~= false and ((OPT().cdbarSweepStyle or "greys") ~= "radial" or OPT().cdbarShowImbues ~= false) then
		wrow("Dropdown", { label = "Sweep Direction", desc = "Where the gray (Grays Out) or color (Fills Back In) starts. With Clock Sweep, this only changes weapon imbues, which keep Vertical - Grays Out.",
			get = function() return OPT().cdbarSweepDirection or (OPT().cdbarSweepStyle == "fills" and "bottom" or "top") end,
			set = function(v) OPT().cdbarSweepDirection = v; safecall("RebuildShieldChargeContainer"); safecall("UpdateCooldownBar"); notify() end,
			values = function() return { top = "From The Top", bottom = "From The Bottom" } end, order = function() return { "top", "bottom" } end })
	end
	wrow("Dropdown", { label = "Progress bar position", get = function() return OPT().cdbarProgressPosition or "left" end,
		set = function(v) SP.opt.cdbarProgressPosition = v; if not InCombatLockdown() then safecall("RecreateCooldownBar") end; notify(); layoutMock() end,
		values = function() return { left = "Left", right = "Right", top = "Top (horizontal)", top_vert = "Top (vertical)", bottom = "Bottom (horizontal)", bottom_vert = "Bottom (vertical)", on_icon = "On the icon" } end,
		order = function() return { "left", "right", "top", "top_vert", "bottom", "bottom_vert", "on_icon" } end })
	wrow("Slider", { label = "Progress bar size", min = 3, max = 16, step = 1, get = function() return OPT().cdbarProgressBarHeight or 3 end,
		set = function(v) SP.opt.cdbarProgressBarHeight = v; safecall("UpdateCooldownBarProgressBars"); safecall("UpdateCooldownBar"); notify(); layoutMock() end })
	wrow("Dropdown", { label = "Time text", get = function() return OPT().cdbarDurationTextLocation or "none" end,
		set = function(v) SP.opt.cdbarDurationTextLocation = v; safecall("UpdateCooldownBarProgressBars"); safecall("UpdateCooldownBarLayout"); safecall("RebuildShieldChargeContainer"); safecall("UpdateCooldownBar"); notify(); layoutMock() end,
		values = function() return { none = "None (center number if Time text is on)", inside = "Inside the bar", outside = "Beside the bar", icon = "On the icon" } end,
		order = function() return { "none", "inside", "outside", "icon" } end })
	wrow("Slider", { label = "Time text size", min = 6, max = 20, step = 1, get = function() return OPT().cdbarDurationTextSize or 8 end,
		set = function(v) SP.opt.cdbarDurationTextSize = v; safecall("ApplyCdbarTextSize"); safecall("UpdateCooldownBarProgressBars"); notify(); layoutMock() end })
	wrow("Toggle", { label = "Show shield charge count", desc = "The number of charges left in the corner of the shield button. Turn it off to show only the charge bar.",
		disabled = function() return OPT().cdbarShowShields == false end,
		get = function() return OPT().cdbarShowShieldCount ~= false end,
		set = function(v) SP.opt.cdbarShowShieldCount = v; safecall("RebuildShieldChargeContainer"); safecall("UpdateCooldownBar"); notify(); layoutMock() end })
	wrow("Toggle", { label = "Show shield charge bar", desc = "A bar along the bottom of the shield button with one segment per charge, filled to the charges left: the same look as the Shield Charges display's charge bar.",
		disabled = function() return OPT().cdbarShowShields == false end,
		get = function() return OPT().cdbarShieldChargeBar and true or false end,
		set = function(v) SP.opt.cdbarShieldChargeBar = v; safecall("RebuildShieldChargeContainer"); safecall("UpdateCooldownBar"); notify(); layoutMock() end })
	wrow("Slider", { label = "Opacity", min = 0, max = 1, step = 0.05, get = function() return OPT().cooldownBarOpacity or 1 end,
		set = function(v) OPT().cooldownBarOpacity = v; safecall("UpdateCooldownBarOpacity"); notify() end })
	wrow("Toggle", { label = "Full opacity while on cooldown", get = function() return OPT().cooldownBarFullOpacityWhenActive and true or false end,
		set = function(v) OPT().cooldownBarFullOpacityWhenActive = v; safecall("UpdateCooldownBarOpacity"); notify() end })

	layoutMock()
	return y
end

-- Totem Plates: real plate frames on mock enemy / friendly nameplates, with
-- every Totem Plates option live in the card.
function SP.Wizard.BuildTotemPlatesStep(card, inner, y)
	local Widgets = ns.Widgets
	SP.Wizard._platesCard = card
	local function tp() SP:EnsureProfileTable("totemPlates"); return SP.opt.totemPlates end
	local function get(k, d) local t = SP.opt.totemPlates; local v = t and t[k]; if v == nil then return d end; return v end

	inner.previewInsetBottom = 44
	inner.previewMaxScale = 1.0
	local function fit() if inner:IsShown() and inner:GetWidth() > 0 then SP:ShowPreview("totemplates", inner) end end
	C_Timer.After(0.02, fit)
	-- scene labels (the demo frame is centered by the harness; labels sit around it)
	local lblE = inner:CreateFontString(nil, "OVERLAY"); lblE:SetFontObject(Core.fonts.rowDim); lblE:SetPoint("CENTER", inner, "CENTER", 0, 35 + 95 + 10)
	lblE:SetText("|cffff5050Enemy shaman's totems|r  (their nameplates replaced by icons)")
	local lblF = inner:CreateFontString(nil, "OVERLAY"); lblF:SetFontObject(Core.fonts.rowDim); lblF:SetPoint("CENTER", inner, "CENTER", 0, 35 - 70 - 42)
	lblF:SetText("|cff50ff50Your party's totem|r")
	local legend = inner:CreateFontString(nil, "OVERLAY"); legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 12, 14); legend:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -12, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	legend:SetText("Spot the Tremor or Grounding you need to kill at a glance. Pulsing totems (Tremor, Mana Spring...) count down to their next tick.")
	inner:SetScript("OnUpdate", function()
		local f = SP.totemPlatesDemoFrame
		if f and f:GetParent() == inner then
			-- captions ride just above each row's plates, wherever those end up
			local pe, pf = f.plates and f.plates[2], f.plates and f.plates[4]
			local te = pe and pe.totemPlateFrame or pe
			local tf = pf and pf.totemPlateFrame or pf
			if te then lblE:ClearAllPoints(); lblE:SetPoint("BOTTOM", te, "TOP", 0, 8) end
			if tf then lblF:ClearAllPoints(); lblF:SetPoint("BOTTOM", tf, "TOP", 0, 8) end
		end
		local on = get("enabled", false) and true or false
		lblE:SetShown(on and get("showEnemy", true) ~= false)
		lblF:SetShown(on and get("showFriendly", true) ~= false)
	end)

	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function upd(fn) if fn then safecall(fn) end; notify(); if SP.totemPlatesDemoActive then SP:TotemPlatesDemo(true) end; fit(); Widgets:RefreshAll(card) end
	local function off() return not get("enabled", false) end
	row("Toggle", { label = "Enemy totems", disabled = off, get = function() return get("showEnemy", true) ~= false end, set = function(v) tp().showEnemy = v; upd() end })
	row("Toggle", { label = "Friendly totems", desc = (SPCompat and SPCompat.FOREVER)
			and "Needs WoW's friendly nameplates turned on (Shift+V). Works in the open world. Inside dungeons and raids the game hides which totem is which, so no totem icons show there, enemy or friendly."
			or "Needs WoW's friendly nameplates turned on (Shift+V). Only works in the open world and battlegrounds. Inside dungeons and raids the game hides friendly totem nameplates, so friendly plates cannot show there - enemy totems still work everywhere.",
		disabled = off, get = function() return get("showFriendly", true) ~= false end, set = function(v) tp().showFriendly = v; upd() end })
	row("Slider", { label = "Icon size", min = 20, max = 80, step = 2, disabled = off, get = function() return get("iconSize", 40) end, set = function(v) tp().iconSize = v; upd("UpdateTotemPlatesSize") end })
	row("Slider", { label = "Opacity", min = 0.3, max = 1.0, step = 0.1, disabled = off, get = function() return get("alpha", 0.9) end, set = function(v) tp().alpha = v; upd() end })
	row("Toggle", { label = "Show totem name", disabled = off, get = function() return get("showName", false) and true or false end, set = function(v) tp().showName = v; upd() end })
	local function noPulse() return off() or get("showPulseTimer", true) == false end
	row("Toggle", { label = "Pulse timer", desc = "Countdown to the next tick on pulsing totems (Tremor, Mana Spring, Healing Stream, Searing...).",
		disabled = off, get = function() return get("showPulseTimer", true) ~= false end, set = function(v) tp().showPulseTimer = v; upd("UpdateTotemPlatesPulseSettings") end })
	row("Toggle", { label = "    Countdown text", disabled = noPulse, get = function() return get("showPulseText", true) ~= false end, set = function(v) tp().showPulseText = v; upd("UpdateTotemPlatesPulseSettings") end })
	row("Toggle", { label = "    Pulse bar", disabled = noPulse, get = function() return get("showPulseBar", true) ~= false end, set = function(v) tp().showPulseBar = v; upd("UpdateTotemPlatesPulseSettings") end })
	row("Toggle", { label = "    Cooldown swipe", disabled = noPulse, get = function() return get("showPulseCooldown", false) and true or false end, set = function(v) tp().showPulseCooldown = v; upd("UpdateTotemPlatesPulseSettings") end })
	row("Slider", { label = "    Text size", min = 8, max = 24, step = 1, disabled = noPulse, get = function() return get("pulseTextSize", 14) end, set = function(v) tp().pulseTextSize = v; upd("UpdateTotemPlatesPulseSettings") end })
	row("Slider", { label = "    Bar height", min = 2, max = 12, step = 1, disabled = noPulse, get = function() return get("pulseBarHeight", 4) end, set = function(v) tp().pulseBarHeight = v; upd("UpdateTotemPlatesPulseSettings") end })
	return y
end

function SP.Wizard.BuildFinishNote(card, inner, y) end

function SP.Wizard.BuildPositionStep(card, inner, y)
	local btn = Core:MakeButton(card, IS_SHAMAN and "Unlock & Move Everything" or "Move Totem Range Tracker", 10, true)
	btn:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y)
	btn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, -y)
	btn:SetScript("OnClick", function() SP.Wizard:EnterPositioning() end)

	local pic = inner:CreateFontString(nil, "OVERLAY")
	pic:SetFontObject(Core.fonts.rowDim); pic:SetPoint("CENTER"); pic:SetWidth(inner:GetWidth() - 24)
	pic:SetJustifyH("CENTER"); pic:SetWordWrap(true)
	pic:SetText(IS_SHAMAN and "The setup window hides while you move your Totem Bar, Cooldown Bar"
		.. " and everything you turned on. Click Done on the bar at the top when you are finished."
		.. " Settings > General > Main > Unlock UI does the same any time."
		or "The setup window hides while you move Totem Range Tracker. Click Done on the bar at the top when you are finished.")
end

local posBar
function SP.Wizard:EnterPositioning()
	if wiz then wiz:Hide() end
	if not IS_SHAMAN then
		-- nothing to unlock: put the range overlay on screen so it can be dragged
		if SP.InitSPRange then SP:InitSPRange() end
		local f = SP.spRangeFrame or (SP.CreateSPRangeFrame and SP:CreateSPRangeFrame())
		if f then safecall("UpdateSPRangeFrame"); safecall("UpdateSPRangeBorder"); f:Show(); SP._rangeShownForPositioning = true end
	end
	-- anything else of ours on screen would sit over the bars being moved
	local cfg = _G["ShamanPowerConfigUIFrame"]; if cfg and cfg:IsShown() then cfg:Hide() end
	if ShamanPowerAssign and ShamanPowerAssign.Hide then ShamanPowerAssign:Hide() end
	-- Shamans get the full Unlock: the bars plus every module switched on in the
	-- tour (ticked-off modules get no box). Its own Done bar brings the tour back.
	if IS_SHAMAN and SP.SetMasterUnlock then
		SP.unlockOnDone = function() if wiz then wiz:Show(); RenderStep() end end
		SP:SetMasterUnlock(true)
		return
	end
	if IS_SHAMAN and SP.SetTotemBarUnlocked then SP:SetTotemBarUnlocked(true) end
	if IS_SHAMAN and SP.SetCooldownBarUnlocked then SP:SetCooldownBarUnlocked(true) end
	if not posBar then
		posBar = CreateFrame("Frame", "ShamanPowerWizardPosBar", UIParent)
		posBar:SetSize(420, 52); posBar:SetPoint("TOP", UIParent, "TOP", 0, -80)
		posBar:SetFrameStrata("FULLSCREEN_DIALOG")
		Core:SolidTex(posBar, "windowBg", "BACKGROUND", nil, true)
		-- every window's soft edge and the four elements along its top (D32b)
		Core:MakeBorder(posBar, "border", 1.5)
		if SP.CreateElementStripe then
			local posStripe = SP:CreateElementStripe(posBar)
			posStripe:SetPoint("TOPLEFT", posBar, "TOPLEFT", 0, 0)
			posStripe:SetPoint("TOPRIGHT", posBar, "TOPRIGHT", 0, 0)
		end
		local t = posBar:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row)
		t:SetPoint("LEFT", posBar, "LEFT", 16, 0); t:SetText(IS_SHAMAN and "Drag your bars to move them" or "Drag the highlighted boxes to move them")
		local done = Core:MakeButton(posBar, "Done", 90, true)
		done:SetPoint("RIGHT", posBar, "RIGHT", -12, 0)
		done:SetScript("OnClick", function() SP.Wizard:ExitPositioning() end)
	end
	posBar:Show()
end

function SP.Wizard:ExitPositioning()
	if IS_SHAMAN and SP.SetTotemBarUnlocked then SP:SetTotemBarUnlocked(false) end
	if IS_SHAMAN and SP.SetCooldownBarUnlocked then SP:SetCooldownBarUnlocked(false) end
	if SP._rangeShownForPositioning then SP._rangeShownForPositioning = nil; safecall("UpdateSPRangeVisibility") end
	if posBar then posBar:Hide() end
	if wiz then wiz:Show(); RenderStep() end
end

function RenderStep()
	ClearContent()
	local steps = state.steps
	local s = steps[state.step]
	local element = StepElement(s)
	if wiz._element ~= element then PaintStepElement(element) end
	-- the counter under the title, in small caps (as a window's subtitle)
	wiz.stepTitle:SetText(string.upper(string.format("Step %d of %d", state.step, #steps)))
	RenderRail(steps, element)

	-- Role/welcome is a full-bleed centered screen (no rail); feature steps use
	-- the rail.
	local roleStep = (s.id == "role")
	wiz.rail:SetShown(not roleStep)
	wiz.content:ClearAllPoints()
	if roleStep then
		wiz.content:SetPoint("TOPLEFT", wiz, "TOPLEFT", 0, -HEADER_H)
	else
		wiz.content:SetPoint("TOPLEFT", wiz.rail, "TOPRIGHT", 0, 0)
	end
	wiz.content:SetPoint("BOTTOMRIGHT", wiz, "BOTTOMRIGHT", 0, FOOTER_H)
	-- the content's light over the width the content has on this step
	local contentW = wiz:GetWidth()
	if not roleStep then contentW = contentW - RAIL_W end
	Core:PlaceLight(wiz.contentLight, wiz.content, contentW, wiz:GetHeight() - HEADER_H - FOOTER_H, 0.05, 0, 1)

	if roleStep then
		SP.Wizard:RenderRole()
		wiz.stepTitle:SetText(string.upper("Welcome"))
		wiz.next:SetShown(IS_SHAMAN and state.role ~= nil)   -- a non-shaman's welcome has its own Start
		wiz.back:Hide()
		wiz.next.text:SetText("Next")
		return
	end
	wiz.back:SetShown(state.step > 1)

	if s.id == "finish" then
		SP.Wizard:RenderFinish()
		wiz.next.text:SetText("Finish & Reload")
		wiz.next:Show()
		return
	end

	-- Feature step: left card (title + description + controls) and a clipped
	-- preview panel on the right.
	local cardFrame = track(LeftCard(wiz.content))
	wiz.sweepScroll = cardFrame.scroll
	local card = cardFrame.body
	local box = track(PreviewPanel(wiz.content))

	-- The step's name on the settings page header's band (D39 A), in the element of the settings
	-- group its feature lives in, as the window around it
	local band = card:CreateTexture(nil, "BACKGROUND")
	band:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -10)
	band:SetPoint("BOTTOMRIGHT", card, "TOPRIGHT", -10, -52)
	local rule = card:CreateTexture(nil, "ARTWORK")
	rule:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
	rule:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
	local title = card:CreateFontString(nil, "OVERLAY")
	title:SetPoint("LEFT", band, "LEFT", 8, 1)
	Core:PageBanner({ host = card, glow = band, rule = rule, title = title, element = element, textX = 8 })   -- sets the title's font
	title:SetText(s.title)
	local desc = card:CreateFontString(nil, "OVERLAY")
	desc:SetFontObject(Core.fonts.rowDim)
	desc:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -66)
	desc:SetWidth(card:GetWidth() - 36); desc:SetJustifyH("LEFT")
	local d = (state.role == "nonshaman" and s.descNonShaman) or s.desc
	desc:SetText(type(d) == "function" and d() or d)   -- a description may depend on the client

	local y = 96 + math.max(desc:GetStringHeight(), 30)

	local blist = (state.role == "nonshaman" and s.bulletsNonShaman) or s.bullets
	if blist then
		for _, line in ipairs(blist) do
			local roles, when
			if type(line) == "table" then roles = line.roles; when = line.when; line = line[1] end
			if roles and not roles[state.role] then line = nil end
			if when and not when() then line = nil end          -- e.g. a spell this client does not have
			if type(line) == "function" then line = line() end   -- text that depends on the client
			if line then
			local dot = card:CreateFontString(nil, "OVERLAY")
			dot:SetFontObject(Core.fonts.row); dot:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y)
			dot:SetTextColor(Core:Color("accentHi")); dot:SetText("\226\128\162")
			local b = card:CreateFontString(nil, "OVERLAY")
			b:SetFontObject(Core.fonts.rowDim); b:SetPoint("TOPLEFT", dot, "TOPRIGHT", 8, 0)
			b:SetWidth(card:GetWidth() - 54); b:SetJustifyH("LEFT"); b:SetText(line)
			y = y + math.max(b:GetStringHeight(), 18) + 8
			end
		end
	end

	if s.toggles then
		y = y + 6
		for _, tg in ipairs(s.toggles) do
			if (not tg.roles or tg.roles[state.role]) and not (tg.bind == "earthshieldcharge" and SP.ESTrackerUnavailable) then
				ToggleRow(card, y, tg.label, tg.bind, element)
				y = y + 34
			end
		end
	end

	-- A step that borrows a module's frame needs that module running.
	local missing
	if s.module then
		if IsAddOnLoaded and not IsAddOnLoaded(s.module) then
			missing = "|cffffffff" .. s.module .. "|r is turned off.\n\nTurn it on in the AddOns list at character select or in the game menu. Type /reload, then return to this step."
		elseif s.flag and not SP[s.flag] then
			missing = "|cffffffff" .. (s.title or s.module) .. "|r is turned on but did not start. Type /reload. If it still does not start, copy your Support Code (Settings > General) and post it in #help on the ShamanPower Discord."
		end
	end
	if missing then
		local t = box.inner:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row); t:SetPoint("CENTER", box.inner, "CENTER", 0, 20)
		t:SetWidth(box.inner:GetWidth() - 60); t:SetJustifyH("CENTER"); t:SetWordWrap(true); t:SetTextColor(Core:Color("warn")); t:SetText(missing)
		FitCardBody(cardFrame, y + 4)
	elseif s.build and SP.Wizard[s.build] then
		-- the step's switches and slider fills in its element (none again after; none
		-- at all without the brand file, which has the element colors)
		local Widgets = ns.Widgets
		if Widgets and SP.Brand then Widgets:SetElement(element) end
		local ok, endY = pcall(SP.Wizard[s.build], card, box.inner, y + 4)
		if Widgets then Widgets:SetElement(nil) end
		if not ok then
			print("|cff0070ddShamanPower setup|r: step '" .. s.id .. "' failed: " .. tostring(endY))
			local err = box.inner:CreateFontString(nil, "OVERLAY"); err:SetFontObject(Core.fonts.rowDim); err:SetPoint("CENTER"); err:SetWidth(box.inner:GetWidth() - 40); err:SetJustifyH("CENTER"); err:SetWordWrap(true)
			err:SetText("This preview hit an error - please report the message printed in chat.")
			endY = nil
		end
		FitCardBody(cardFrame, type(endY) == "number" and (endY + 24) or (y + 4))
	elseif s.previewKey then
		FitCardBody(cardFrame, y)
		C_Timer.After(0.02, function()
			if wiz:IsShown() and state.steps[state.step] and state.steps[state.step].id == s.id then
				SP:ShowPreview(s.previewKey, box.inner)
			end
		end)
	else
		local none = box.inner:CreateFontString(nil, "OVERLAY")
		none:SetFontObject(Core.fonts.rowDim); none:SetPoint("CENTER")
		none:SetText("|cff5A6678This feature has no preview.|r")
	end

	wiz.next.text:SetText(state.step < #steps and "Next" or "Finish & Reload")
	wiz.next:Show()
end


-- Role selection: three cards
local SPEC_ICON = {
	restoration = "Interface\\Icons\\Spell_Nature_HealingWaveGreater",
	enhancement = "Interface\\Icons\\Spell_Nature_LightningShield",
	elemental   = "Interface\\Icons\\Spell_Nature_Lightning",
}

-- The spec picked in the setup (a spec card, or the welcome's spec question),
-- kept per character for the share code (ShamanPowerShareCode.lua), which uses
-- it when the talents cannot tell.
local function RememberRole(role)
	if SPEC_ICON[role] and SP.db and SP.db.char then SP.db.char.setupRole = role end
end

-- ---------------------------------------------------------------------------
-- Quick Setup preview: what a built-in preset looks like and what it sets,
-- decoded from the preset string itself, before the user commits to it.
-- ---------------------------------------------------------------------------
local previewDlg
local function PresetSummary(preset)
	local payload = SP.DecodeShare and SP:DecodeShare(preset.str)
	local p = payload and payload.profile or {}
	local x = payload and payload.extras or {}
	local function on(v) return v and "|cff40ff40on|r" or "|cff8090a0off|r" end
	local function pct(v) return math.floor(v * 100 + 0.5) end   -- scale reads as a percent: 0.9 -> "90%"
	local style = p.dynamicTotemMode and "Dynamic (PvP)" or (p.activeTotemAsMain and (p.activeAssignedCorner == false and "Single Totem" or "TotemTimers Style") or "Normal")
	local dbp = ({ none = "none", bottom = "bottom", bottom_vert = "bottom (vertical)", top = "top", top_vert = "top (vertical)", left = "left", right = "right" })[p.durationBarPosition or "bottom"] or tostring(p.durationBarPosition)
	local dots = (p.showPartyRangeDots and (p.rangeCounter and p.rangeCounter.enabled) and "dots + numbers") or (p.showPartyRangeDots and "dots") or ((p.rangeCounter and p.rangeCounter.enabled) and "numbers") or "off"
	local lines = {
		{ "Totem bar", string.format("%s, %s, size %d%%%s", p.layout or "Horizontal", style, pct(p.buffscale or 1), p.hideTotemBarFrame and ", no frame" or "") },
		{ "Duration bars", dbp .. ((p.durationTextLocation and p.durationTextLocation ~= "none") and (", time " .. p.durationTextLocation) or "") },
		{ "Cooldown bar", (p.showCooldownBar == false) and "off" or string.format("%s, size %d%%%s", p.cdbarLayout or p.layout or "Horizontal", pct(p.cooldownBarScale or 0.9), p.hideCooldownBarFrame and ", no frame" or "") },
		{ "Totem twisting", on(p.enableTotemTwisting) },
		{ "Shield charges", on(p.shieldChargeDisplay and (p.shieldChargeDisplay.showLS ~= false or p.shieldChargeDisplay.showWS ~= false)) },
		{ "Party Buff Tracker", dots .. (p.partyDotPosition and p.partyDotPosition ~= "corners" and (", dots " .. p.partyDotPosition) or "") },
		{ "Totem Plates", on(p.totemPlates and p.totemPlates.enabled) },
		{ "Reactive Totems", on(x.ShamanPower_ReactiveTotems and x.ShamanPower_ReactiveTotems.enabled ~= false) },
		{ "Tremor Reminder", on(x.ShamanPowerTremorReminderDB and x.ShamanPowerTremorReminderDB.enabled ~= false) },
		{ "Expiring Alerts", on(x.ShamanPowerExpiringAlertsDB and x.ShamanPowerExpiringAlertsDB.enabled ~= false) },
	}
	-- Inserted rather than placed inline: a nil inside the constructor would put
	-- a hole in the array and silently drop every row after it.
	if not SP.ESTrackerUnavailable then
		table.insert(lines, 5, { "Earth Shield tracker", on(p.esTracker and p.esTracker.enabled) })
	end
	return lines, payload ~= nil
end

function SP.Wizard:ShowPresetPreview(preset, opts)
	opts = opts or {}
	if not previewDlg then
		previewDlg = Core:CreateDialog({
			name = "ShamanPowerPresetPreview", width = 940,
			title = preset.name, subtitle = "quick setup - preview before you apply", headerHeight = 46, footer = 52,
			special = true, strata = "FULLSCREEN_DIALOG",
		})
		local body = previewDlg.body
		-- opaque: this sits over the welcome screen and must be readable
		local solid = previewDlg:CreateTexture(nil, "BACKGROUND", nil, 1); solid:SetAllPoints(previewDlg); solid:SetColorTexture(Core:Color("windowBg", 1))
		-- (the header's copy sits under the header's own fill and light, never over them)
		local solidH = previewDlg.header:CreateTexture(nil, "BACKGROUND", nil, -1)
		solidH:SetAllPoints(previewDlg.header); solidH:SetColorTexture(Core:Color("sidebarBg", 1))
		-- live mocks of the preset (rebuilt on every open, see below)
		local shot = CreateFrame("Frame", nil, body); shot:SetSize(520, 400); shot:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
		previewDlg.shot = shot
		local desc = body:CreateFontString(nil, "OVERLAY"); desc:SetFontObject(Core.fonts.rowDim); desc:SetPoint("TOPLEFT", shot, "BOTTOMLEFT", 0, -8); desc:SetWidth(520); desc:SetJustifyH("LEFT"); desc:SetWordWrap(true)
		previewDlg.desc = desc
		-- spOnHide keeps the dialog shell's own OnHide (popup cleanup) intact
		previewDlg.spOnHide = function() SP.Wizard.optOverride = nil; SP.Wizard.previewOnly = nil end
		-- summary
		local hdr = body:CreateFontString(nil, "OVERLAY"); hdr:SetFontObject(Core.fonts.tiny); hdr:SetPoint("TOPLEFT", shot, "TOPRIGHT", 22, 0); hdr:SetText("WHAT IT SETS"); hdr:SetTextColor(Core:Color("textDim"))
		previewDlg.rows = {}
		for i = 1, 12 do
			-- rows are re-stacked after filling so long values can wrap to two lines
			local k = body:CreateFontString(nil, "OVERLAY"); k:SetFontObject(Core.fonts.rowDim); k:SetWidth(128); k:SetJustifyH("LEFT"); k:SetJustifyV("TOP")
			local v = body:CreateFontString(nil, "OVERLAY"); v:SetFontObject(Core.fonts.row); v:SetPoint("TOPLEFT", k, "TOPRIGHT", 6, 0); v:SetWidth(240); v:SetJustifyH("LEFT"); v:SetJustifyV("TOP"); v:SetWordWrap(true)
			previewDlg.rows[i] = { k = k, v = v }
		end
		previewDlg.hdr = hdr
		local note = body:CreateFontString(nil, "OVERLAY"); note:SetFontObject(Core.fonts.tiny); note:SetWidth(370); note:SetJustifyH("LEFT"); note:SetWordWrap(true); note:SetTextColor(Core:Color("textDim"))
		previewDlg.note = note
		note:SetText("Positions, colors, sounds and every other setting come along too, except the totem bar and cooldown bar: they start low in the middle of the screen, for you to move with |cffffffff/sp unlock|r. Your totem choices and raid assignments are not touched.")
		-- footer
		local apply = Core:MakeButton(previewDlg, "Apply this layout & reload", 220, true)
		apply:SetPoint("BOTTOMRIGHT", previewDlg, "BOTTOMRIGHT", -14, 12)
		previewDlg.apply = apply
		apply:SetScript("OnClick", function()
			local p = previewDlg.preset
			previewDlg:Hide()
			SP:ApplyPreset(p.key, "overwrite")
			SP.opt.setupDone = true
			SP.opt.movePromptAfterReload = true   -- its bars land on their default spots: offer to move them
			SP.Wizard:Close(true, "quick")
			local b = SP.db.global.setupBackups and SP.db.global.setupBackups[1]
			SP.Wizard:ShowBackupNotice(b, p.name .. " is applied.", function() Core:RequestReload(p.name .. " is applied.") end)
		end)
		local cont = Core:MakeButton(previewDlg, "Apply & continue the setup", 220, false)
		cont:SetPoint("RIGHT", apply, "LEFT", -8, 0)
		previewDlg.cont = cont
		cont:SetScript("OnClick", function()
			local p = previewDlg.preset
			previewDlg:Hide()
			local ok = SP:ApplyPreset(p.key, "overwrite")   -- applies live, no reload needed
			state.presetApplied = ok and p or nil
			print("|cff0070ddShamanPower|r: " .. p.name .. " applied. The setup will keep it as your starting point.")
			RenderStep()
			local b = SP.db.global.setupBackups and SP.db.global.setupBackups[1]
			SP.Wizard:ShowBackupNotice(b, p.name .. " is now your starting point - pick your spec to continue.")
		end)
		local back = Core:MakeButton(previewDlg, "Back", 90, false)
		back:SetScript("OnClick", function() previewDlg:Hide() end)
		previewDlg.back = back
	end
	previewDlg.preset = preset
	previewDlg:SetTitles(preset.name, opts.fromSettings and "built-in layout - preview before you apply" or "quick setup - preview before you apply")
	-- outside the setup there is no setup to continue: Back sits next to Apply
	previewDlg.cont:SetShown(not opts.fromSettings)
	previewDlg.back:ClearAllPoints()
	previewDlg.back:SetPoint("RIGHT", opts.fromSettings and previewDlg.apply or previewDlg.cont, "LEFT", -8, 0)
	previewDlg.desc:SetText(preset.desc or "")
	-- Rebuild the mocks against the preset's own profile.
	local payload = SP.DecodeShare and SP:DecodeShare(preset.str)
	if previewDlg.host then previewDlg.host:Hide(); previewDlg.host:SetParent(nil) end
	local host = CreateFrame("Frame", nil, previewDlg.shot); host:SetAllPoints(previewDlg.shot)
	previewDlg.host = host
	if payload and payload.profile then
		SP.Wizard.optOverride = payload.profile
		SP.Wizard.previewOnly = true
		local dummyCard = CreateFrame("Frame", nil, host); dummyCard:SetSize(400, 10); dummyCard:Hide()
		local PANELS = {
			{ label = "Totem bar",     build = "BuildTotemBarStep",     h = 176 },
			{ label = "Duration bars", build = "BuildDurationBarsStep", h = 108 },
			{ label = "Cooldown bar",  build = "BuildCooldownBarStep",  h = 108 },
		}
		local yy = 0
		for _, pdef in ipairs(PANELS) do
			local panel = CreateFrame("Frame", nil, host); panel:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -yy); panel:SetSize(520, pdef.h)
			Core:SolidTex(panel, "contentBg", "BACKGROUND"); Core:MakeBorder(panel, "border")
			local lbl = panel:CreateFontString(nil, "OVERLAY"); lbl:SetFontObject(Core.fonts.tiny); lbl:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -6); lbl:SetText(strupper(pdef.label)); lbl:SetTextColor(Core:Color("textDim"))
			local inner = CreateFrame("Frame", nil, panel); inner:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -18); inner:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -4, 4); inner:SetClipsChildren(true)
			local fn = SP.Wizard[pdef.build]
			if fn then pcall(fn, dummyCard, inner, 0) end
			-- the mocks' own captions are for the step pages, not this card
			for _, r in ipairs({ inner:GetRegions() }) do if r.IsObjectType and r:IsObjectType("FontString") then r:Hide() end end
			yy = yy + pdef.h + 4
		end
	else
		local t = host:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.rowDim); t:SetPoint("CENTER"); t:SetText("Could not read this preset.")
	end
	local lines, decoded = PresetSummary(preset)
	local yy, last = 8, nil
	for i, r in ipairs(previewDlg.rows) do
		local l = lines[i]
		if l then
			r.k:SetText(l[1]); r.v:SetText(l[2]); r.k:Show(); r.v:Show()
			r.k:ClearAllPoints(); r.k:SetPoint("TOPLEFT", previewDlg.hdr, "BOTTOMLEFT", 0, -yy)
			local h = math.max(r.k:GetStringHeight(), r.v:GetStringHeight(), 14)
			yy = yy + h + 8
		else r.k:Hide(); r.v:Hide() end
	end
	previewDlg.note:ClearAllPoints(); previewDlg.note:SetPoint("TOPLEFT", previewDlg.hdr, "BOTTOMLEFT", 0, -(yy + 6))
	if not decoded then previewDlg.rows[1].k:Show(); previewDlg.rows[1].k:ClearAllPoints(); previewDlg.rows[1].k:SetPoint("TOPLEFT", previewDlg.hdr, "BOTTOMLEFT", 0, -8); previewDlg.rows[1].k:SetText("Could not read this preset"); previewDlg.rows[1].v:SetText("") end
	-- as tall as its taller column: the mocks and description, or the summary and note
	local leftH = previewDlg.shot:GetHeight() + 8 + previewDlg.desc:GetStringHeight()
	local rightH = previewDlg.hdr:GetStringHeight() + yy + 6 + previewDlg.note:GetStringHeight()
	previewDlg:SetHeight(46 + 4 + 10 + math.ceil(math.max(leftH, rightH)) + previewDlg.pad + 52)
	previewDlg:Show()
end

function SP.Wizard:RenderRole()
	local c = wiz.content
	local cw = c:GetWidth()

	-- The welcome banner (D39 A): the settings page header's band, the totem logo in front.
	local band = track(CreateFrame("Frame", nil, c))
	band:SetWidth(640); band:SetPoint("TOP", c, "TOP", 0, -30)
	local glow = band:CreateTexture(nil, "BACKGROUND"); glow:SetAllPoints(band); glow:SetColorTexture(1, 1, 1, 1)
	local bandRule = band:CreateTexture(nil, "ARTWORK")
	bandRule:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT", 0, 0); bandRule:SetPoint("BOTTOMRIGHT", band, "BOTTOMRIGHT", 0, 0)
	local bandIcon = band:CreateTexture(nil, "ARTWORK"); bandIcon:SetSize(44, 44)
	bandIcon:SetPoint("TOPLEFT", band, "TOPLEFT", 8, -9); bandIcon:SetTexture("Interface\\WorldStateFrame\\Icons-Classes"); bandIcon:SetTexCoord(0.25, 0.5, 0.25, 0.5)   -- shaman emblem, no background
	local intro = band:CreateFontString(nil, "OVERLAY")
	intro:SetPoint("TOPLEFT", bandIcon, "TOPRIGHT", 12, 0)
	local sub = band:CreateFontString(nil, "OVERLAY")
	sub:SetFontObject(Core.fonts.row)
	sub:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 1, -3)
	sub:SetWidth(640 - 64 - 12); sub:SetJustifyH("LEFT"); sub:SetWordWrap(true)
	sub:SetText(not IS_SHAMAN and "A quick look at what ShamanPower does for your class, then you are done."
		or state.freshInstall
		and "Pick your spec and we will walk you through the features that matter for it, showing each one live. You can change anything later."
		or "Pick your spec and we will walk you through the features that matter for it, showing each one live. Your current settings are kept - nothing changes unless you change it here.")
	Core:PageBanner({ host = band, glow = glow, rule = bandRule, title = intro, sub = sub, icon = bandIcon, element = "spirit",
		big = true, textX = 64 })   -- sets the title's font
	intro:SetText("Welcome to ShamanPower")
	band:SetHeight(math.max(62, 9 + intro:GetStringHeight() + 3 + sub:GetStringHeight() + 12))

	-- Not a shaman: a short, tailored run (no spec, no preset).
	if not IS_SHAMAN then
		local box = track(CreateFrame("Frame", nil, c))
		box:SetSize(640, 10); box:SetPoint("TOP", band, "BOTTOM", 0, -18)
		Core:SolidTex(box, "accent", "BACKGROUND", 0.10); Core:MakeBorder(box, "accent")
		local h = box:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.title); h:SetPoint("TOP", box, "TOP", 0, -16); h:SetWidth(600); h:SetJustifyH("CENTER")
		h:SetTextColor(Core:Color("accentHi")); h:SetText("You are not a shaman - this will be quick")
		local b = box:CreateFontString(nil, "OVERLAY"); b:SetFontObject(Core.fonts.rowDim); b:SetPoint("TOP", h, "BOTTOM", 0, -6); b:SetWidth(560); b:SetJustifyH("CENTER"); b:SetWordWrap(true)
		b:SetText("This tour skips the features that only shamans can use. Here is what ShamanPower does for you:")
		local hr = box:CreateTexture(nil, "ARTWORK"); hr:SetSize(560, 1); hr:SetPoint("TOP", b, "BOTTOM", 0, -12); hr:SetColorTexture(Core:Color("accent", 0.4))
		-- one row per feature: icon, name, what it does
		local spellTex = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
		local function tex(id) local ok, t = pcall(spellTex, id); return ok and t or "Interface\\Icons\\INV_Misc_QuestionMark" end
		local feats = {
			{ 8075, "Totem Range", "See whether you are inside your shaman's totem buffs." },
			{ HasBL() and 2825 or 16190, "Raid Cooldowns", "Call for " .. RaidCDNames("Bloodlust") .. " as leader or assistant." },
			(not SPCompat.FOREVER) and { 8512, "Windfury Companion", "A WeakAura so your shaman can see your Windfury (melee)." } or nil,
			{ 8177, "Totem Plates", "Big icons on enemy totems so you kill the right one." },
		}
		local rowX, rowW, y = -250, 500, -12
		for idx = 1, 4 do local f = feats[idx]; if f then
			local ic = box:CreateTexture(nil, "ARTWORK"); ic:SetSize(32, 32); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92); ic:SetTexture(tex(f[1]))
			ic:SetPoint("TOPLEFT", hr, "BOTTOM", rowX, y)
			local nm = box:CreateFontString(nil, "OVERLAY"); nm:SetFontObject(Core.fonts.row); nm:SetTextColor(1, 0.82, 0)
			nm:SetPoint("TOPLEFT", ic, "TOPRIGHT", 12, -1); nm:SetText(f[2])
			local ds = box:CreateFontString(nil, "OVERLAY"); ds:SetFontObject(Core.fonts.rowDim)
			ds:SetPoint("TOPLEFT", nm, "BOTTOMLEFT", 0, -3); ds:SetWidth(rowW - 44); ds:SetJustifyH("LEFT"); ds:SetWordWrap(true); ds:SetText(f[3])
			y = y - math.max(32, nm:GetStringHeight() + 3 + ds:GetStringHeight()) - 12
		end end
		box:SetHeight(16 + h:GetStringHeight() + 6 + b:GetStringHeight() + 12 + 1 - y + 6)
		local go = track(Core:MakeButton(c, "Start", 200, true))
		go:SetSize(200, 34); go:SetPoint("TOP", box, "BOTTOM", 0, -22)
		go:SetScript("OnClick", function()
			-- Back here from a later step, Start just carries on (as Next did):
			-- re-applying the defaults would undo what was changed since.
			local first = state.role ~= "nonshaman"
			state.role = "nonshaman"
			if state.freshInstall and first then SP.Wizard.ApplyRoleDefaults("nonshaman") end
			state.steps = VisibleSteps()
			SP.Wizard:Go(2)          -- straight into the first step
			if not state.freshInstall and not state.tourBackup and SP.BackupCurrentSetup then
				state.tourBackup = SP:BackupCurrentSetup("Before the setup tour")
				SP.Wizard:ShowBackupNotice(state.tourBackup, "You can change anything in the steps that follow without worrying about it.")
			end
		end)
		-- The one-click way out for melee who only want their shaman to see their Windfury.
		-- (Not on WoW: Forever: Windfury is a party buff there, their shaman sees it anyway.)
		if not SPCompat.FOREVER then
			local wfOnly = track(Core:MakeButton(c, "Just here so my shaman sees my Windfury", 320, false))
			wfOnly:SetSize(320, 30); wfOnly:SetPoint("TOP", go, "BOTTOM", 0, -16)
			wfOnly.text:SetTextColor(1, 0.82, 0)
			wfOnly:SetScript("OnClick", function()
				if SP.SetWindfuryOnly then SP:SetWindfuryOnly(true) end
				SP.Wizard:Close(true, "windfury")
				print("|cff0070ddShamanPower|r: Windfury-only mode. Your shamans see your Windfury; nothing else runs or shows. Type |cffffffff/sp|r to change it.")
			end)
			local wfHint = track(c:CreateFontString(nil, "OVERLAY"))
			wfHint:SetFontObject(Core.fonts.tiny)
			wfHint:SetPoint("TOP", wfOnly, "BOTTOM", 0, -6); wfHint:SetWidth(460); wfHint:SetJustifyH("CENTER"); wfHint:SetWordWrap(true)
			wfHint:SetText("Turns off every window, bar and icon ShamanPower has. It keeps quietly telling your group's shamans whether your weapon has Windfury. /sp brings everything back.")
			wfHint:SetTextColor(Core:Color("textDim"))
		end
		if wiz.next then wiz.next:Hide() end   -- Start is the only way forward here
		return
	end
	SP.Wizard._welcomeExtra = 0
	-- Loud, on purpose: first-timers should not skip this.
	local warn = track(CreateFrame("Frame", nil, c))
	warn:SetSize(640, 10); warn:SetPoint("TOP", band, "BOTTOM", 0, -14)
	Core:SolidTex(warn, "warn", "BACKGROUND", 0.12); Core:MakeBorder(warn, "warn", 2)
	local wh = warn:CreateFontString(nil, "OVERLAY"); wh:SetFontObject(Core.fonts.title)
	wh:SetPoint("TOP", warn, "TOP", 0, -12); wh:SetWidth(600); wh:SetJustifyH("CENTER"); wh:SetWordWrap(true)
	wh:SetTextColor(Core:Color("warn")); wh:SetText("FIRST TIME HERE?  DO NOT SKIP THIS SETUP")
	local wb = warn:CreateFontString(nil, "OVERLAY"); wb:SetFontObject(Core.fonts.row)
	wb:SetPoint("TOP", wh, "BOTTOM", 0, -6); wb:SetWidth(600); wb:SetJustifyH("CENTER"); wb:SetWordWrap(true)
	wb:SetText("ShamanPower does a LOT more than a totem bar. This walkthrough shows every feature working and lets you set it up as you go - it is the fastest way to get the most out of the addon.")
	warn:SetHeight(12 + wh:GetStringHeight() + 6 + wb:GetStringHeight() + 12)

	-- Each card: the role in gold, then what picking it sets up, one spell per row.
	-- Items are { spellID or list of IDs (first the client has), text }.
	local FOREVER = SPCompat.FOREVER
	local roles = FOREVER and {
		{ key = "restoration", name = "Restoration", role = "Healer", items = {
			{ 16190, "Mana Tide Totem" }, { 16188, "Nature's Swiftness" },
			{ 408521, "Riptide" }, { 408510, "Water Shield" },
			{ 8042, "Earth Shock" } } },   -- the interrupt: ApplySpecPicks turns it on for every spec
		{ key = "enhancement", name = "Enhancement", role = "Melee", items = {
			{ 17364, "Stormstrike" }, { 425336, "Rage of the Farseer" },
			{ 8042, "Earth Shock" }, { 8050, "Flame Shock" }, { 8056, "Frost Shock" },
			(not (SPCompat and SPCompat.FOREVER)) and { 8512, "Totem twisting" } or nil } },
		{ key = "elemental",   name = "Elemental",   role = "Caster", items = {
			{ 16166, SPCompat.SpellLabel(16166, "Lightning Mastery") },
			{ 8042, "Earth Shock" }, { 8050, "Flame Shock" }, { 8056, "Frost Shock" } } },
	} or {
		{ key = "restoration", name = "Restoration", role = "Healer", items = {
			not SP.ESTrackerUnavailable and { 974, "Earth Shield tracker" } or nil,
			{ 16190, "Mana Tide Totem" }, { 16188, "Nature's Swiftness" },
			{ { 24398, 324 }, "Shield charges" } } },
		{ key = "enhancement", name = "Enhancement", role = "Melee", items = {
			{ 8512, "Totem twisting" }, { 30823, "Shamanistic Rage" } } },
		{ key = "elemental",   name = "Elemental",   role = "Caster", items = {
			{ 16166, "Elemental Mastery" } } },
	}
	local spellTex = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
	local function itemIcon(ids)
		if type(ids) ~= "table" then ids = { ids } end
		for _, id in ipairs(ids) do
			local ok, tex = pcall(spellTex, id)
			if ok and tex then return tex end
		end
		return "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	-- tall enough for the longest list (header ~135 px, 27 px a row)
	local most = 0
	for _, r in ipairs(roles) do local n = 0; for idx = 1, 8 do if r.items[idx] then n = n + 1 end end; most = math.max(most, n) end
	local cardW, cardH, gap = 244, math.max(264, 150 + most * 27), 26
	local totalW = #roles * cardW + (#roles - 1) * gap
	local x0 = (cw - totalW) / 2
	for i, r in ipairs(roles) do
		local card = track(CreateFrame("Button", nil, c))
		card:SetSize(cardW, cardH)
		card:SetPoint("TOPLEFT", c, "TOPLEFT", x0 + (i - 1) * (cardW + gap), -(216 + (SP.Wizard._welcomeExtra or 0)))

		local bg = card:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(card)
		local glow = card:CreateTexture(nil, "ARTWORK")
		glow:SetHeight(2); glow:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -1); glow:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -1)
		glow:SetColorTexture(Core:Color("accent"))

		local icon = card:CreateTexture(nil, "ARTWORK")
		icon:SetSize(56, 56); icon:SetPoint("TOP", card, "TOP", 0, -20)
		icon:SetTexture(SPEC_ICON[r.key]); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

		local nm = card:CreateFontString(nil, "OVERLAY"); nm:SetFontObject(Core.fonts.brand)
		nm:SetPoint("TOP", icon, "BOTTOM", 0, -10); nm:SetText(r.name)
		local tag = card:CreateFontString(nil, "OVERLAY"); tag:SetFontObject(Core.fonts.tiny)
		tag:SetPoint("TOP", nm, "BOTTOM", 0, -4); tag:SetText(r.role:upper()); tag:SetTextColor(1, 0.82, 0)
		local rule = card:CreateTexture(nil, "ARTWORK")
		rule:SetSize(40, 1); rule:SetPoint("TOP", tag, "BOTTOM", 0, -8); rule:SetColorTexture(Core:Color("accent", 0.7))

		-- the list, left-aligned in a centred column
		local listW = cardW - 56
		local y = -8
		for idx = 1, 8 do local it = r.items[idx]; if it then   -- a gated item can leave a hole
			local ic = card:CreateTexture(nil, "ARTWORK")
			ic:SetSize(20, 20); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92); ic:SetTexture(itemIcon(it[1]))
			ic:SetPoint("TOPLEFT", rule, "BOTTOM", -listW / 2, y)
			local tx = card:CreateFontString(nil, "OVERLAY"); tx:SetFontObject(Core.fonts.row)
			tx:SetPoint("LEFT", ic, "RIGHT", 8, 0); tx:SetWidth(listW - 28); tx:SetJustifyH("LEFT"); tx:SetWordWrap(true)
			local label = it[2]
			if type(it[1]) == "number" and it[1] ~= 8512 then
				if it[1] == 974 then label = SPCompat.SpellLabel(974, "Earth Shield") .. " tracker"
				else label = SPCompat.SpellLabel(it[1], label) end
			end
			tx:SetText(label); tx:SetTextColor(Core:Color("text"))
			y = y - math.max(20, tx:GetStringHeight()) - 7
		end end

		local function paint()
			local sel = (state.role == r.key)
			bg:SetColorTexture(Core:Color(sel and "accent" or "rowBg", sel and 0.20 or 1))
			glow:SetShown(sel)
			nm:SetTextColor(Core:Color(sel and "accentHi" or "text"))
			Core:SetBorderColor(card, sel and "accent" or "border")
		end
		Core:MakeBorder(card, "border")
		paint()
		card:SetScript("OnEnter", function()
			if state.role ~= r.key then bg:SetColorTexture(Core:Color("rowHover")); Core:SetBorderColor(card, "accent") end
		end)
		card:SetScript("OnLeave", function()
			if state.role ~= r.key then bg:SetColorTexture(Core:Color("rowBg")); Core:SetBorderColor(card, "border") end
		end)
		card:SetScript("OnClick", function()
			state.role = r.key
			RememberRole(r.key)
			if state.freshInstall and not state.presetApplied then SP.Wizard.ApplyRoleDefaults(r.key) end   -- existing setups are never touched
			state.steps = VisibleSteps()
			RenderStep()
			-- an existing setup gets a safety snapshot before the tour can change anything
			if not state.freshInstall and not state.presetApplied and not state.tourBackup and SP.BackupCurrentSetup then
				state.tourBackup = SP:BackupCurrentSetup("Before the setup tour")
				SP.Wizard:ShowBackupNotice(state.tourBackup, "You can change anything in the steps that follow without worrying about it.")
			end
		end)
		paint()
	end

	-- Quick Setup: skip the walkthrough and apply the built-in preset.
	local preset = SP.Presets and SP.Presets[1]
	if preset and preset.str then
		local qbtn = track(Core:MakeButton(c, "Use " .. preset.name .. "  (Quick Setup)", 320, true))
		qbtn:SetSize(320, 34)
		qbtn:SetPoint("TOP", c, "TOP", 0, -(216 + (SP.Wizard._welcomeExtra or 0) + cardH + 24))
		qbtn:SetScript("OnClick", function() SP.Wizard:ShowPresetPreview(preset) end)
		if state.presetApplied then
			qbtn.text:SetText(preset.name .. " applied - pick your spec to continue")
		end
		local qhint = track(c:CreateFontString(nil, "OVERLAY"))
		qhint:SetFontObject(Core.fonts.tiny)
		qhint:SetPoint("TOP", qbtn, "BOTTOM", 0, -8)
		qhint:SetWidth(560); qhint:SetJustifyH("CENTER"); qhint:SetTextColor(Core:Color("textMute"))
		qhint:SetText("Shows you the layout first - nothing is applied until you confirm.")
	end
end

function SP.Wizard:RenderFinish()
	local c = wiz.content
	local t = track(c:CreateFontString(nil, "OVERLAY"))
	t:SetFontObject(Core.fonts.title)
	t:SetPoint("TOP", c, "TOP", 0, -70)
	t:SetText("You're all set!")
	local d = track(c:CreateFontString(nil, "OVERLAY"))
	d:SetFontObject(Core.fonts.rowDim)
	d:SetPoint("TOP", t, "BOTTOM", 0, -12); d:SetWidth(520); d:SetJustifyH("CENTER"); d:SetWordWrap(true)
	d:SetText("Reload to finish applying your settings. Run this setup again any time with /spsetup.")

	-- The big one: setup only scratched the surface.
	local box = track(CreateFrame("Frame", nil, c))
	box:SetSize(560, 10); box:SetPoint("TOP", d, "BOTTOM", 0, -28)
	Core:SolidTex(box, "accent", "BACKGROUND", 0.10); Core:MakeBorder(box, "accent")
	local h = box:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.title)
	h:SetPoint("TOPLEFT", box, "TOPLEFT", 20, -16); h:SetWidth(520); h:SetJustifyH("LEFT")
	h:SetTextColor(Core:Color("accentHi")); h:SetText(IS_SHAMAN and "There is a LOT more in Settings" or "There is more in Settings")
	local b = box:CreateFontString(nil, "OVERLAY"); b:SetFontObject(Core.fonts.rowDim)
	b:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8); b:SetWidth(520); b:SetJustifyH("LEFT"); b:SetWordWrap(true)
	b:SetText(IS_SHAMAN and ("This walkthrough only covered the essentials. The full settings window has far more:"
		.. " every totem bar and cooldown bar option, flyouts, macros, loadouts and the loadout bar,"
		.. " pop-out trackers, mini bar, assignments, colors, sounds, keybinds, profiles"
		.. (not SPCompat.FOREVER and ", the Windfury Companion" or "") .. ", and more.")
		or ("The settings window has the rest of what runs on your class: the Totem Range overlay's size,"
		.. " opacity and layout, the Raid Cooldown caller buttons, Totem Plates"
		.. (not SPCompat.FOREVER and ", the Windfury Companion" or "") .. " and profiles."))
	local cmd = box:CreateFontString(nil, "OVERLAY"); cmd:SetFontObject(Core.fonts.row)
	cmd:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -10); cmd:SetWidth(520); cmd:SetJustifyH("LEFT"); cmd:SetWordWrap(true)
	cmd:SetText(IS_SHAMAN and "Open it any time with  |cffFFFFFF/spui|r  or the settings button on your totem bar."
		or "Open it any time with  |cffFFFFFF/spui|r  or the minimap icon.")

	-- Offer to open it straight after the reload (the tiny totem switch, in this step's element).
	local tr = MakeSwitch(box, wiz._element)
	tr:SetPoint("TOPLEFT", cmd, "BOTTOMLEFT", 0, -14)
	local function paint() tr:SetChecked(SP.opt.openSettingsAfterSetup) end
	tr:SetScript("OnClick", function() SP.opt.openSettingsAfterSetup = not SP.opt.openSettingsAfterSetup or nil; paint() end)
	if SP.opt.openSettingsAfterSetup == nil then SP.opt.openSettingsAfterSetup = true end
	paint()
	local tl = box:CreateFontString(nil, "OVERLAY"); tl:SetFontObject(Core.fonts.row); tl:SetPoint("LEFT", tr, "RIGHT", 10, 0)
	tl:SetText("Open the full settings window after the reload")

	box:SetHeight(16 + h:GetStringHeight() + 8 + b:GetStringHeight() + 10 + cmd:GetStringHeight() + 14 + 18 + 18)

	-- the setup share code: an invitation, never opened by itself
	local below = box
	if SP.ShowShareCode then
		local share = track(CreateFrame("Frame", nil, c))
		share:SetSize(560, 10); share:SetPoint("TOP", box, "BOTTOM", 0, -14)
		Core:SolidTex(share, "accent", "BACKGROUND", 0.06); Core:MakeBorder(share, "border")
		local sh = share:CreateFontString(nil, "OVERLAY"); sh:SetFontObject(Core.fonts.brand)
		sh:SetPoint("TOPLEFT", share, "TOPLEFT", 20, -12); sh:SetTextColor(1, 0.82, 0); sh:SetText("Proud of your setup?")
		local sb = share:CreateFontString(nil, "OVERLAY"); sb:SetFontObject(Core.fonts.rowDim)
		sb:SetPoint("TOPLEFT", sh, "BOTTOMLEFT", 0, -6); sb:SetWidth(360); sb:SetJustifyH("LEFT"); sb:SetWordWrap(true)
		sb:SetText("Post your setup code in the ShamanPower Discord so the developer can see which features people use most.")
		local sbtn = Core:MakeButton(share, "Copy my setup code", 150, false)
		sbtn:SetPoint("RIGHT", share, "RIGHT", -16, 0)
		sbtn.text:SetTextColor(1, 0.82, 0)
		-- the code says how setup ended; on this page that is the tour, even before
		-- Finish is pressed (Finish sets it too)
		sbtn:SetScript("OnClick", function() SP.opt.setupPath = "tour"; SP:ShowShareCode() end)
		share:SetHeight(12 + sh:GetStringHeight() + 6 + sb:GetStringHeight() + 14)
		below = share
	end

	-- the release highlights, for anyone curious (never shown automatically after the tour);
	-- named after the installed version so the button never goes stale
	if SP.ShowWhatsNew then
		local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
		local ver = getMeta and getMeta("ShamanPower", "Version")
		local wn = track(Core:MakeButton(c, ver and ("What's New in ShamanPower " .. ver) or "What's New in ShamanPower", 240, false))
		wn:SetPoint("TOP", below, "BOTTOM", 0, -18)
		wn:SetScript("OnClick", function() SP:ShowWhatsNew(true) end)
	end
end

-- ===========================================================================
-- Navigation
-- ===========================================================================
function SP.Wizard:Go(step)
	if step < 1 then step = 1 end
	if step > #state.steps then step = #state.steps end
	state.step = step
	RenderStep()
end

function SP.Wizard:NextOrFinish()
	local steps = state.steps
	if steps[state.step].id == "finish" then
		self:Finish()
	else
		self:Go(state.step + 1)
	end
end

function SP.Wizard:Finish()
	SP.opt.setupDone = true
	SP.opt.setupPath = "tour"   -- how setup ended, for the share code (ShamanPowerShareCode.lua)
	self:Close(false)
	Core:RequestReload("Setup finished.")
end

-- path: how setup ended, for the share code ("skipped" when the tour is just closed)
function SP.Wizard:Close(markDone, path)
	if markDone then SP.opt.setupDone = true; SP.opt.setupPath = path or "skipped" end
	-- Give every borrowed module frame back (and stop the demos) before hiding.
	ClearContent()
	if posBar then posBar:Hide() end
	if wiz then wiz:Hide() end
end

function SP.Wizard:Open()
	Build()
	Core:SyncOpacity()
	state.role = nil
	state.presetApplied = nil
	-- Only a brand-new install gets the per-spec starting defaults. Anyone
	-- re-running the tour keeps every setting exactly as it is.
	state.freshInstall = (not SP.opt.setupDone) and not LooksLikeExistingUser()
	state.step = 1
	state.steps = VisibleSteps()
	wiz:Show()
	RenderStep()
end

-- "We backed up your setup" - shown whenever the wizard takes a snapshot.
local backupDlg
function SP.Wizard:ShowBackupNotice(backup, extra, onOk)
	if not backup then if onOk then onOk() end return end
	if not backupDlg then
		backupDlg = Core:CreateDialog({
			name = "ShamanPowerBackupNotice", width = 520,
			title = "Your setup is backed up", subtitle = "nothing you had is lost", headerHeight = 46, footer = 52,
			special = true, strata = "FULLSCREEN_DIALOG",
		})
		local solid = backupDlg:CreateTexture(nil, "BACKGROUND", nil, 1); solid:SetAllPoints(backupDlg); solid:SetColorTexture(Core:Color("windowBg", 1))
		local t = backupDlg.body:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row)
		t:SetPoint("TOPLEFT", backupDlg.body, "TOPLEFT", 0, -2); t:SetWidth(490); t:SetJustifyH("LEFT"); t:SetWordWrap(true)
		backupDlg.text = t
		local ok = Core:MakeButton(backupDlg, "OK", 120, true)
		ok:SetPoint("BOTTOMRIGHT", backupDlg, "BOTTOMRIGHT", -14, 12)
		ok:SetScript("OnClick", function() backupDlg:Hide() end)
		backupDlg.close:SetScript("OnClick", function() ok:Click() end)
		-- OK, the X and Escape all close it, and each carries the flow on (the reload
		-- after a layout is applied). A hidden parent (Alt+Z) is not a close. On
		-- Forever the flow goes on a frame later, so the reload prompt it opens is
		-- not closed by the same Escape; on Anniversary the reload runs at once,
		-- inside the click or key press, as it always has.
		backupDlg.spOnHide = function(self)
			if self:IsShown() or not self.onOk then return end
			local f = self.onOk
			self.onOk = nil
			if SPCompat.FOREVER then C_Timer.After(0, f) else f() end
		end
	end
	backupDlg.onOk = onOk
	backupDlg.text:SetText(string.format(
		"Your setup was backed up: profile |cffFFD100%s|r, all settings and all positions (|cffFFD100%s|r).\n\n"
		.. "If you ever want it back: |cff3FA9F5Settings > Profiles > Built-in Layouts > Restore My Previous Setup|r. It comes back as a new profile named |cffFFD100%s (restored ...)|r, so nothing gets overwritten.%s",
		backup.profile or "?", backup.date or "", backup.profile or "?", extra and ("\n\n" .. extra) or ""))
	backupDlg:SetHeight(46 + 4 + 10 + 2 + math.ceil(backupDlg.text:GetStringHeight()) + backupDlg.pad + 52)
	backupDlg:Show()
end

-- Someone upgrading from an older ShamanPower already has a configured bar:
-- assigned totems, loadouts, or saved bar positions. A brand-new install has
-- none of those.
function LooksLikeExistingUser()
	local a = ShamanPower_Assignments and SP.player and ShamanPower_Assignments[SP.player]
	if a then for e = 1, 4 do if (a[e] or 0) > 0 then return true end end end
	if ShamanPower_TotemLoadouts and #ShamanPower_TotemLoadouts > 0 then return true end
	if (SP.opt.display and SP.opt.display.position) or SP.opt.cooldownBarPosition then return true end
	return false
end

-- Small one-time card for upgraders: a lot changed, here is the tour.
local upgradeDlg
function SP.Wizard:ShowUpgradePrompt()
	if InCombatLockdown() then C_Timer.After(5, function() SP.Wizard:ShowUpgradePrompt() end) return end
	if not upgradeDlg then
		upgradeDlg = Core:CreateDialog({
			name = "ShamanPowerUpgradePrompt", width = 480,
			title = "ShamanPower has changed", subtitle = "new settings window, new guided setup", headerHeight = 46, footer = 52,
			special = true, strata = "DIALOG", logo = true,   -- the wordmark lockup (the name is in the title)
		})
		local t = upgradeDlg.body:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row)
		t:SetPoint("TOPLEFT", upgradeDlg.body, "TOPLEFT", 0, -4); t:SetWidth(440); t:SetJustifyH("LEFT"); t:SetWordWrap(true)
		t:SetText("This version replaces the old options screen with a new settings window, and adds a guided setup that shows every feature of the addon working live - quite a few of them are easy to miss.\n\nIf you want to see what is new, take the tour. It only takes a few minutes, nothing is changed until you choose it, and you can run it again any time with |cffffffff/spsetup|r.")
		upgradeDlg:SetHeight(46 + 4 + 10 + 4 + math.ceil(t:GetStringHeight()) + upgradeDlg.pad + 52)
		local go = Core:MakeButton(upgradeDlg, "Take the tour", 150, true)
		go:SetPoint("BOTTOMRIGHT", upgradeDlg, "BOTTOMRIGHT", -14, 12)
		go:SetScript("OnClick", function() upgradeDlg:Hide(); SP.Wizard:Open() end)
		local later = Core:MakeButton(upgradeDlg, "Not now", 110, false)
		later:SetPoint("RIGHT", go, "LEFT", -8, 0)
		later:SetScript("OnClick", function()
			upgradeDlg:Hide()
			SP.opt.setupDone = true      -- do not nag again; /spsetup is always there
			SP.opt.setupPath = "declined"
			print("|cff0070ddShamanPower|r: run the guided setup any time with /spsetup.")
		end)
	end
	upgradeDlg:Show()
end

-- ---------------------------------------------------------------------------
-- Very first login on a character: a small choice, not the whole tour at once.
-- Shamans: the tour, or Srumar's setup in one click (spec from the talents, or
-- asked when there are none yet). Other classes: the quick tour or Windfury-only.
-- ---------------------------------------------------------------------------
local SPEC_NAME = { restoration = "Restoration", enhancement = "Enhancement", elemental = "Elemental" }

-- the spec with the most talent points; nil below level 10, on a tie, or when
-- the game gives no counts (then the player is asked)
function SP.Wizard.DetectSpec()
	if (UnitLevel("player") or 0) < 10 then return nil end
	if not (GetNumTalentTabs and GetTalentTabInfo) then return nil end
	local tabs = { "elemental", "enhancement", "restoration" }   -- the shaman talent tabs, in order
	local best, bestPts, second = nil, 0, 0
	for i = 1, math.min(GetNumTalentTabs() or 0, 3) do
		local r = { pcall(GetTalentTabInfo, i) }
		if r[1] then
			-- older clients return name, icon, points; newer ones id, name, description, icon, points
			local pts = (type(r[2]) == "number") and r[6] or r[4]
			if type(pts) == "number" and not (issecretvalue and issecretvalue(pts)) then
				if pts > bestPts then second = bestPts; best, bestPts = tabs[i], pts
				elseif pts > second then second = pts end
			end
		end
	end
	if best and bestPts > second then return best end
	return nil
end

local welcomeDlg
local function quickSetup(role)
	local preset = SP.Presets and SP.Presets[1]
	if preset and preset.key then SP:ApplyPreset(preset.key, "overwrite") end
	if role then SP.Wizard.ApplySpecPicks(role) end
	SP.opt.setupDone = true
	SP.opt.setupPath = "quick"
	RememberRole(role)
	welcomeDlg:Hide()
	local name = preset and preset.name or "The quick setup"
	local line = "|cff0070ddShamanPower|r: " .. name .. " applied" .. (role and (" (" .. SPEC_NAME[role] .. ")") or "")
		.. ". Your totem bar and cooldown bar start low in the middle of the screen: move them with |cffffffff/sp unlock|r."
		.. " Change anything with |cffffffff/sp|r, or take the tour any time with |cffffffff/sp setup|r. Share your setup with |cffffffff/sp share|r."
	print(line)
	-- Anniversary reloads at once and the reload clears the chat: said again after it
	SP.opt.chatAfterReload = line
	SP.opt.movePromptAfterReload = true   -- its bars land on their default spots: offer to move them
	Core:RequestReload(name .. " is applied.")
end

function SP.Wizard:ShowWelcomeChoice()
	if InCombatLockdown() then C_Timer.After(5, function() SP.Wizard:ShowWelcomeChoice() end) return end
	if not welcomeDlg then
		welcomeDlg = Core:CreateDialog({
			name = "ShamanPowerWelcomeChoice", width = 440,
			title = "Welcome to ShamanPower", subtitle = "first time with ShamanPower", headerHeight = 46, footer = 52,
			special = true, strata = "DIALOG", logo = true,   -- the wordmark lockup (the name is in the title)
		})
		local body = welcomeDlg.body
		local t = body:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row)
		t:SetPoint("TOP", body, "TOP", 0, -6); t:SetWidth(400); t:SetJustifyH("CENTER"); t:SetWordWrap(true)
		welcomeDlg.text = t
		-- the two main choices
		local a = Core:MakeButton(body, "", 360, true); a:SetSize(360, 34); a:SetPoint("TOP", t, "BOTTOM", 0, -16)
		local b = Core:MakeButton(body, "", 360, false); b:SetSize(360, 34); b:SetPoint("TOP", a, "BOTTOM", 0, -10)
		b.text:SetTextColor(1, 0.82, 0)
		welcomeDlg.a, welcomeDlg.b = a, b
		-- the spec question (only when the talents cannot tell)
		welcomeDlg.specs = {}
		for i, role in ipairs({ "restoration", "enhancement", "elemental" }) do
			local s = Core:MakeButton(body, SPEC_NAME[role], 118, false); s:SetSize(118, 34)
			s:SetPoint("TOP", t, "BOTTOM", (i - 2) * 126, -16)
			local ic = s:CreateTexture(nil, "OVERLAY"); ic:SetSize(20, 20); ic:SetPoint("LEFT", s, "LEFT", 7, 0)
			ic:SetTexture(SPEC_ICON[role]); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			s.text:ClearAllPoints(); s.text:SetPoint("LEFT", ic, "RIGHT", 6, 0)
			s:SetScript("OnClick", function() quickSetup(role) end)
			s:Hide()
			welcomeDlg.specs[i] = s
		end
		local never = Core:MakeButton(welcomeDlg, "Don't ask again", 130, false)
		never:SetPoint("BOTTOMRIGHT", welcomeDlg, "BOTTOMRIGHT", -14, 12)
		never:SetScript("OnClick", function()
			welcomeDlg:Hide(); SP.opt.setupDone = true; SP.opt.setupPath = "declined"
			print("|cff0070ddShamanPower|r: run the setup any time with |cffffffff/sp setup|r.")
		end)
		local later = Core:MakeButton(welcomeDlg, "Not now", 100, false)
		later:SetPoint("RIGHT", never, "LEFT", -8, 0)
		later:SetScript("OnClick", function() welcomeDlg:Hide() end)   -- asks again next login
	end
	local d = welcomeDlg
	-- once offered, this stays the window a later login shows (MaybeAutoOpen), even after
	-- the new player has picked totems or moved a bar
	SP.opt.welcomeOffered = true
	local function showSpecs(on)
		d.a:SetShown(not on); d.b:SetShown(not on)
		for _, s in ipairs(d.specs) do s:SetShown(on) end
	end
	showSpecs(false)
	if IS_SHAMAN then
		local preset = SP.Presets and SP.Presets[1]
		d.text:SetText("Set it up your way, or start playing right now.")
		d.a.text:SetText("Take the setup tour  (a few minutes)")
		d.a:SetScript("OnClick", function() d:Hide(); SP.Wizard:Open() end)
		d.b.text:SetText("Use " .. (preset and preset.name or "the quick setup") .. "  (instant)")
		d.b:SetScript("OnClick", function()
			local role = SP.Wizard.DetectSpec()
			if role then quickSetup(role) return end
			-- under 10 there are no talents yet; at 10+ the points could not tell (tied, or not readable)
			d.text:SetText(((UnitLevel("player") or 0) >= 10) and "What spec do you play?" or "What spec are you leveling as?")
			showSpecs(true)
		end)
	else
		d.text:SetText("ShamanPower helps you play alongside shamans.")
		d.a.text:SetText("Quick tour  (a minute)")
		d.a:SetScript("OnClick", function() d:Hide(); SP.Wizard:Open() end)
		if SPCompat.FOREVER then
			-- WoW: Forever: Windfury is a party buff there, no Windfury-only mode to offer
			d.b:Hide()
		else
			d.b.text:SetText("Just here so my shaman sees my Windfury")
			d.b:SetScript("OnClick", function()
				d:Hide(); SP.opt.setupDone = true; SP.opt.setupPath = "windfury"
				if SP.SetWindfuryOnly then SP:SetWindfuryOnly(true) end
				print("|cff0070ddShamanPower|r: Windfury-only mode. Your shamans see your Windfury; nothing else runs or shows. Type |cffffffff/sp|r to change it.")
			end)
		end
	end
	-- the text and both choices (the spec question that can replace them is shorter)
	d:SetHeight(46 + 4 + 10 + 6 + math.ceil(d.text:GetStringHeight()) + 16 + 34 + (d.b:IsShown() and (10 + 34) or 0) + d.pad + 52)
	d:Show()
end

-- Auto-open on first login (once profile data is ready).
-- New install: the small welcome choice. Upgrade: the upgrade prompt.
local function MaybeAutoOpen()
	if not SP.opt then return end
	if SP.opt.setupDone then return end
	-- (the owner, 11-12) Call Flyout on Drop All starts on for a new install (WoW: Forever). Everyone who
	-- already has the addon keeps what they have: an unset value reads as off, so the AceDB default stays off
	if SPCompat and SPCompat.FOREVER and SP.opt.dropAllCallFlyout == nil and not LooksLikeExistingUser() then
		SP.opt.dropAllCallFlyout = true
		if not InCombatLockdown() and SP.UpdateDropAllButton then SP:UpdateDropAllButton() end
	end
	if SP.IsOff and SP:IsOff() then return end   -- switched off: offered at a login with it on
	C_Timer.After(1.5, function()
		if SP.opt.setupDone or (SP.IsOff and SP:IsOff()) then return end
		if IS_SHAMAN and not SP.opt.welcomeOffered and LooksLikeExistingUser() then SP.Wizard:ShowUpgradePrompt() else SP.Wizard:ShowWelcomeChoice() end
	end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	MaybeAutoOpen()
	-- Finish screen asked for the settings window after the reload.
	if SP.opt and SP.opt.openSettingsAfterSetup and SP.opt.setupDone then
		SP.opt.openSettingsAfterSetup = nil
		C_Timer.After(2, function() if ns.SPConfig and ns.SPConfig.Open then ns.SPConfig:Open() end end)
	end
	-- a chat line printed just before a reload (quickSetup), again now that it is readable
	local line = SP.opt and SP.opt.chatAfterReload
	if line then
		SP.opt.chatAfterReload = nil
		C_Timer.After(2, function() print(line) end)
	end
	-- a preset was applied just before the reload: its bars sit on their default
	-- spots, so ask once whether to move everything now (after a fight, if in one)
	if SP.opt and SP.opt.movePromptAfterReload then
		SP.opt.movePromptAfterReload = nil
		local function ask()
			if InCombatLockdown() then C_Timer.After(5, ask) return end
			if not (SP.ShowSPDialog and SP.SetMasterUnlock) then return end
			SP:ShowSPDialog({
				key = "move_after_preset",
				title = "Move things into place?",
				text = "Your layout is on. The totem bar and cooldown bar start low in the middle of the screen."
					.. " Move everything to where you want it now?\n\nYou can always do it later with |cffffd100/sp unlock|r.",
				buttons = {
					{ text = "Move Everything", onClick = function() if not InCombatLockdown() then SP:SetMasterUnlock(true) end end },
					{ text = "Keep It As Is" },
				},
			})
		end
		C_Timer.After(3, ask)
	end
end)

-- WoW: Forever intro: what is not here and what the engine draws. Text only.
function SP.Wizard.BuildForeverStep(card, inner, y)
	local gone = { "Earth Shield", "Bloodlust / Heroism", "Drums of Battle", "Totem of Wrath", "Wrath of Air", "Fire Nova Totem", "Earth / Fire Elemental" }
	local engine = { "Totem timers and countdown numbers", "Party buff dots and range counters", "Reactive and expiring alerts", "Cooldown sweeps and Ready Reminders" }
	local function column(title, items, x)
		local h = inner:CreateFontString(nil, "OVERLAY"); h:SetFontObject(Core.fonts.section); h:SetPoint("TOPLEFT", inner, "TOPLEFT", x, -14)
		h:SetTextColor(Core:Color("accentHi")); h:SetText(title)
		local yy = 36
		for _, item in ipairs(items) do
			local t = inner:CreateFontString(nil, "OVERLAY"); t:SetFontObject(Core.fonts.row); t:SetPoint("TOPLEFT", inner, "TOPLEFT", x, -yy)
			t:SetWidth(inner:GetWidth() / 2 - 24); t:SetJustifyH("LEFT"); t:SetWordWrap(true); t:SetText("- " .. item)
			yy = yy + t:GetStringHeight() + 6
		end
	end
	column("NOT IN THIS GAME", gone, 14)
	column("WORKS IN COMBAT", engine, inner:GetWidth() / 2 + 6)
	local foot = inner:CreateFontString(nil, "OVERLAY"); foot:SetFontObject(Core.fonts.rowDim)
	foot:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 14, 12); foot:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -14, 12)
	foot:SetJustifyH("LEFT"); foot:SetWordWrap(true)
	foot:SetTextColor(1, 0.627, 0.251)   -- the settings window's note orange (|cffffa040)
	foot:SetText("Everything else works as usual. Where a setting behaves differently on WoW: Forever, its page says so in an orange note.")
	return y
end

-- Totem sets (WoW: Forever): the pane's two-row mock plus the three sync toggles.
function SP.Wizard.BuildTotemSetsStep(card, inner, y)
	local Widgets = ns.Widgets
	if ns.PaneBuilders and ns.PaneBuilders.BuildLoadoutSetsPane then pcall(ns.PaneBuilders.BuildLoadoutSetsPane, card, inner) end
	local W = card:GetWidth() - 36
	local function row(kind, opts)
		opts.x, opts.y, opts.width = 18, y, W
		local _, h = Widgets[kind](Widgets, card, opts)
		y = y + h
	end
	local function after() safecall("SyncTotemSetFromAssignments"); safecall("UpdateDropAllButton"); notify() end
	row("Toggle", { label = "Keep Call of the Elements in step with my assignments",
		get = function() return OPT().totemSetsSyncAssignments ~= false end,
		set = function(v) OPT().totemSetsSyncAssignments = v; after() end })
	row("Toggle", { label = "Adopt totems picked on Blizzard's bar as my assignments",
		get = function() return OPT().totemSetsAdoptFromBar ~= false end,
		set = function(v) OPT().totemSetsAdoptFromBar = v; after() end })
	row("Toggle", { label = "Drop All casts the set (one press for all four totems)",
		get = function() return OPT().dropAllUsesTotemSets ~= false end,
		set = function(v) OPT().dropAllUsesTotemSets = v; after() end })
	return y
end

-- ===========================================================================
-- Pick your look (the themes of Appearance > Themes), for new installs only.
-- Three cards, each with a mini totem bar drawn in that look; the look under
-- the mouse, or the one picked, runs large in the preview. A card calls
-- SP:SetThemeGlobal, exactly like the theme cards on Appearance > Themes, and
-- nothing else. The mini bar is also the What's New card's (WhatsNew.lua).
-- ===========================================================================
local LOOK = {
	BEBAS = "Interface\\AddOns\\ShamanPower\\Media\\Fonts\\BebasNeue-Regular.ttf",
	CREAM = { 0.957, 0.937, 0.902 },   -- letters on a dark box
	INK   = { 0.102, 0.133, 0.188 },   -- letters on a light box
	ICON  = { "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02", false,
	          "Interface\\Icons\\Spell_Nature_ManaRegenTotem", "Interface\\Icons\\Spell_Nature_Windfury" },
	CODE  = { "SE", false, "MS", "WF" },
	FILL  = { 0.72, 0.45, 0.8, 0.25 },   -- sample time left per totem
	TIME  = { 12, 9, 15, 7 },            -- the preview's sample durations (s)
	STD_DURATION = { "33CC33", "E64D1A", "3380E6", "CCCCCC" },   -- today's duration bars
	STD_COUNT    = { "00FF00", "FFFF00", "FF0000" },             -- today's shield charge count
	WOW_COUNT    = { { "GREEN_FONT_COLOR", "19FF19" }, { "YELLOW_FONT_COLOR", "FFFF00" }, { "RED_FONT_COLOR", "FF1919" } },
	COUNT_ROLE   = { "high", "mid", "low" },
	KEYS  = { "standard", "shamanpower", "minimal" },
	NAME  = { standard = "Standard", shamanpower = "ShamanPower", minimal = "ShamanPower Minimal", now = "Now" },
	DESC  = {
		standard    = "Every feature in its own colors, as ShamanPower has always looked.",
		shamanpower = "The logo's element colors everywhere, WoW's own green, yellow and red for charges and timers, navy panels.",
		minimal     = "The ShamanPower colors, with flat element boxes and each totem's letters in place of the icons.",
	},
	LEGEND = {
		standard    = "Standard: every feature in its own colors, as ShamanPower has always looked.",
		shamanpower = "ShamanPower: the logo's element colors, WoW's own green, yellow and red for charges and timers, and navy panels.",
		minimal     = "ShamanPower Minimal: the ShamanPower colors, flat element boxes with each totem's letters over a faint icon.",
	},
}

function LOOK.Hex(h)
	return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end
-- the Fire totem the tour's mocks use (Totem of Wrath, or Searing where there is none)
function LOOK.Icon(e)
	if e == 2 then return SP.Wizard.FireMockIcon() end
	return LOOK.ICON[e]
end
function LOOK.Code(e)
	if e == 2 then return SP.Wizard.FireMockIcon():find("TotemOfWrath", 1, true) and "TW" or "SR" end
	return LOOK.CODE[e]
end
-- a WoW color, from the game's global (the hex only when the global is missing)
function LOOK.WoW(name, hex)
	if SP.WoWColor then return SP:WoWColor(name) end
	local c = _G[name]
	if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
	return LOOK.Hex(hex)
end

-- The colors of a look. key: "standard" / "shamanpower" / "minimal", or
-- "now" = what the player has on screen right now.
function LOOK.Element(key, e, spot)
	if key == "now" then
		if SP.ThemeElement then return SP:ThemeElement(spot or "tb.overlay-border", e) end
	elseif key ~= "standard" then
		if SP.ThemePaletteRGB then return SP:ThemePaletteRGB("shamanpower", e) end
	elseif SP.ThemeGlobal and SP:ThemeGlobal() ~= "standard" and SP.ThemePaletteRGB and SP.DefaultElementPalette then
		-- a theme holds the Element Colors setting until Standard puts the player's
		-- own back; a new install's own is the game's default one
		return SP:ThemePaletteRGB(SP:DefaultElementPalette(), e)
	end
	local c = SP.ElementColors and SP.ElementColors[e]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end
function LOOK.Duration(key, e)
	if key == "now" and SP.ThemeDisplayColor then
		local r, g, b = SP:ThemeDisplayColor("tb.duration", e)
		return r, g, b
	end
	if key == "standard" or key == "now" then return LOOK.Hex(LOOK.STD_DURATION[e]) end
	return LOOK.Element(key, e)
end
function LOOK.Count(key, i)
	if key == "now" and SP.ThemeDisplayColor then
		local r, g, b = SP:ThemeDisplayColor("cd.count", LOOK.COUNT_ROLE[i])
		return r, g, b
	end
	if key == "standard" or key == "now" then return LOOK.Hex(LOOK.STD_COUNT[i]) end
	return LOOK.WoW(LOOK.WOW_COUNT[i][1], LOOK.WOW_COUNT[i][2])
end
-- the bar's panel: bg r, g, b, a, then the border's r, g, b
function LOOK.Panel(key)
	if key == "now" and SP.ThemeDisplayColor then
		local r, g, b = SP:ThemeDisplayColor("tb.frame", "bg")
		local er, eg, eb = SP:ThemeDisplayColor("tb.frame", "border")
		return r, g, b, (SP.ThemeAlpha and SP:ThemeAlpha("tb.frame", "bg")) or 0.7, er, eg, eb
	end
	if key == "standard" or key == "now" then return 0, 0, 0, 0.7, LOOK.Hex("4D4D4D") end
	local nb = SP.THEME_BRAND
	if nb and nb.navyBg and nb.navyEdge then
		return nb.navyBg[1], nb.navyBg[2], nb.navyBg[3], nb.navyBgAlpha or 0.92, nb.navyEdge[1], nb.navyEdge[2], nb.navyEdge[3]
	end
	local r, g, b = LOOK.Hex("141B26")
	local er, eg, eb = LOOK.Hex("2B374A")
	return r, g, b, 0.92, er, eg, eb
end

-- Recolour a mini bar in place for a look (nothing is created here).
function LOOK.PaintBar(m, key)
	local boxed, showAs = (key == "minimal"), "both"
	if key == "now" then
		boxed = SP.ThemeBoxed and SP:ThemeBoxed("tb.boxes") or false
		showAs = SP.ThemeShowAs and SP:ThemeShowAs("tb.boxes") or "both"
	elseif boxed and SP.ThemeField then
		showAs = SP:ThemeField("showAs") or "both"
	end
	local br, bg, bb, ba, er, eg, eb = LOOK.Panel(key)
	m.bg:SetColorTexture(br, bg, bb, ba)
	for _, t in pairs(m.spBorder) do t:SetColorTexture(er, eg, eb, 1) end
	for e = 1, 4 do
		local s = m.slots[e]
		local r, g, b = LOOK.Element(key, e)
		s.edge:SetColorTexture(r, g, b, 1)
		if boxed then
			-- the flat box in the element color, as the real bar draws it
			local xr, xg, xb = r, g, b
			if key == "now" then xr, xg, xb = LOOK.Element("now", e, "tb.boxes") end
			if showAs == "tint" then
				s.box:SetColorTexture(xr * 0.35, xg * 0.35, xb * 0.35, 1)   -- the icon in one color on a dark box
			else
				s.box:SetColorTexture(xr, xg, xb, 1)
			end
			s.box:Show()
			s.faint:SetVertexColor(xr, xg, xb)
			s.faint:SetAlpha(showAs == "tint" and 1 or 0.35)
			s.faint:SetShown(showAs == "both" or showAs == "tint")
			s.mini:SetShown(showAs == "mini")
			local ink = (0.299 * xr + 0.587 * xg + 0.114 * xb) > 0.45
			local c = ink and LOOK.INK or LOOK.CREAM
			s.letters:SetTextColor(c[1], c[2], c[3])
			s.letters:SetShown(showAs == "both" or showAs == "letters")
		else
			s.box:Hide(); s.faint:Hide(); s.mini:Hide(); s.letters:Hide()
		end
		s.fill:SetColorTexture(LOOK.Duration(key, e))
	end
	if m.counts then
		for i = 1, 3 do m.counts[i]:SetTextColor(LOOK.Count(key, i)) end
	end
end

-- A mini totem bar in one look: the four totems (flat boxes under ShamanPower
-- Minimal), their duration bars and, with counts, a shield charge count as it
-- runs down, on the look's own panel. S = the icon size. m:Paint(key) recolours
-- it; m:SetFill(e, frac) moves one duration bar.
local function MiniBarSetFill(m, e, frac)
	m.slots[e].fill:SetWidth(math.max(0.01, m.S * frac))
end
function SP.Wizard.ThemeMiniBar(parent, S, withCounts)
	S = S or 26
	local GAP   = math.max(3, math.floor(S * 0.15 + 0.5))
	local PAD   = math.max(6, math.floor(S * 0.3 + 0.5))
	local BAR_H = math.max(3, math.floor(S * 0.14 + 0.5))
	local FONT  = math.max(10, math.floor(S * 0.5 + 0.5))
	local m = CreateFrame("Frame", nil, parent)
	local w = PAD * 2 + 4 * S + 3 * GAP
	local h = PAD + S + 3 + BAR_H + PAD
	if withCounts then h = h + 4 + FONT + 2 end
	m:SetSize(w, h)
	m.S = S
	m.bg = m:CreateTexture(nil, "BACKGROUND")
	m.bg:SetAllPoints(m)
	Core:MakeBorder(m, "border")
	m.slots = {}
	for e = 1, 4 do
		local x = PAD + (e - 1) * (S + GAP)
		local s = {}
		s.edge = m:CreateTexture(nil, "ARTWORK", nil, 0)
		s.edge:SetSize(S + 2, S + 2)
		s.edge:SetPoint("TOPLEFT", m, "TOPLEFT", x - 1, -(PAD - 1))
		s.icon = m:CreateTexture(nil, "ARTWORK", nil, 1)
		s.icon:SetSize(S, S)
		s.icon:SetPoint("TOPLEFT", m, "TOPLEFT", x, -PAD)
		s.icon:SetTexture(LOOK.Icon(e)); s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		s.box = m:CreateTexture(nil, "ARTWORK", nil, 2)
		s.box:SetAllPoints(s.icon)
		s.faint = m:CreateTexture(nil, "ARTWORK", nil, 3)
		s.faint:SetAllPoints(s.icon)
		s.faint:SetTexture(LOOK.Icon(e)); s.faint:SetTexCoord(0.08, 0.92, 0.08, 0.92); s.faint:SetDesaturated(true)
		s.mini = m:CreateTexture(nil, "ARTWORK", nil, 4)   -- "Small icon"
		s.mini:SetSize(math.floor(S * 0.6 + 0.5), math.floor(S * 0.6 + 0.5))
		s.mini:SetPoint("CENTER", s.icon, "CENTER", 0, 0)
		s.mini:SetTexture(LOOK.Icon(e)); s.mini:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- the letters: Bebas Neue at half the box, inside it
		s.letters = m:CreateFontString(nil, "OVERLAY")
		s.letters:SetFont(LOOK.BEBAS, math.floor(S * 0.5), "")
		if not s.letters:GetFont() then s.letters:SetFontObject(Core.fonts.row) end
		s.letters:SetShadowOffset(0, 0)
		s.letters:SetPoint("CENTER", s.icon, "CENTER", 0, 0)
		s.letters:SetText(LOOK.Code(e))
		s.track = m:CreateTexture(nil, "ARTWORK", nil, 0)
		s.track:SetSize(S, BAR_H)
		s.track:SetPoint("TOPLEFT", s.icon, "BOTTOMLEFT", 0, -3)
		s.track:SetColorTexture(0, 0, 0, 0.8)
		s.fill = m:CreateTexture(nil, "ARTWORK", nil, 1)
		s.fill:SetHeight(BAR_H)
		s.fill:SetPoint("TOPLEFT", s.track, "TOPLEFT", 0, 0)
		s.fill:SetWidth(S * LOOK.FILL[e])
		s.box:Hide(); s.faint:Hide(); s.mini:Hide(); s.letters:Hide()
		m.slots[e] = s
	end
	if withCounts then
		m.counts = {}
		for i = 1, 3 do
			local c = m:CreateFontString(nil, "OVERLAY")
			if SP.SetSPFont then SP:SetSPFont(c, "charges", FONT, "OUTLINE") else c:SetFont(STANDARD_TEXT_FONT, FONT, "OUTLINE") end
			c:SetPoint("TOP", m, "TOPLEFT", w / 2 + (i - 2) * math.floor(FONT * 1.6), -(PAD + S + 3 + BAR_H + 4))
			c:SetText(tostring(4 - i))
			m.counts[i] = c
		end
	end
	m.Paint, m.SetFill = LOOK.PaintBar, MiniBarSetFill
	return m
end

function SP.Wizard.BuildLookStep(card, inner, y)
	-- this new install has been offered the looks: the What's New card never
	-- offers them again on this account
	if SP.db and SP.db.global then SP.db.global.themesCardSeen = true end
	local W = card:GetWidth() - 36
	local cards = {}
	local stage, preview, name, legend

	local function show(key)
		preview:Paint(key)
		name:SetText(LOOK.NAME[key])
		legend:SetText(LOOK.LEGEND[key])
	end
	-- selectable card (ui-style-guide 7.1): rest rowBg + border, hover rowHover
	-- + accent border, picked accent fill + accent border + top bar, name in accentHi
	local function paint(c)
		local on = (c.key == SP:ThemeGlobal())
		if on then
			c.bg:SetColorTexture(Core:Color("accent", 0.20))
		elseif c.hover then
			c.bg:SetColorTexture(Core:Color("rowHover"))
		else
			c.bg:SetColorTexture(Core:Color("rowBg"))
		end
		Core:SetBorderColor(c, (on or c.hover) and "accent" or "border")
		c.top:SetShown(on)
		c.name:SetTextColor(Core:ColorIf(on, "accentHi", "text"))
	end
	local function paintAll() for _, c in ipairs(cards) do paint(c) end end

	for _, key in ipairs(LOOK.KEYS) do
		local c = CreateFrame("Button", nil, card)
		c.key = key
		c:SetWidth(W)
		c:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -y)
		c.bg = c:CreateTexture(nil, "BACKGROUND")
		c.bg:SetAllPoints(c)
		Core:MakeBorder(c, "border")
		c.top = c:CreateTexture(nil, "ARTWORK")
		c.top:SetHeight(2)
		c.top:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0); c.top:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
		c.top:SetColorTexture(Core:Color("accent"))
		local bar = SP.Wizard.ThemeMiniBar(c, 24, true)
		bar:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -12)
		bar:Paint(key)
		c.name = c:CreateFontString(nil, "OVERLAY")
		c.name:SetFontObject(Core.fonts.brand)
		c.name:SetJustifyH("LEFT"); c.name:SetWordWrap(true)
		local desc = c:CreateFontString(nil, "OVERLAY")
		desc:SetFontObject(Core.fonts.rowDim)
		desc:SetJustifyH("LEFT"); desc:SetWordWrap(true)
		-- the text beside the bar when the card has the room, under it when not
		local textW = W - bar:GetWidth() - 38
		local stacked = textW < 150
		if stacked then
			textW = W - 24
			c.name:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -10)
		else
			c.name:SetPoint("TOPLEFT", bar, "TOPRIGHT", 14, -2)
		end
		c.name:SetWidth(textW); c.name:SetText(LOOK.NAME[key])
		desc:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -4)
		desc:SetWidth(textW); desc:SetText(LOOK.DESC[key])
		local textH = math.ceil(c.name:GetStringHeight()) + 4 + math.ceil(desc:GetStringHeight())
		local h
		if stacked then
			h = 12 + bar:GetHeight() + 10 + textH + 12
		else
			h = math.max(12 + bar:GetHeight() + 12, 14 + textH + 12)
		end
		c:SetHeight(h)
		c.bar = bar
		c:SetScript("OnEnter", function(self) self.hover = true; paint(self); show(self.key) end)
		c:SetScript("OnLeave", function(self) self.hover = false; paint(self); show(SP:ThemeGlobal()) end)
		c:SetScript("OnClick", function(self)
			-- the same lock as the settings' General page: never in combat, and it says so
			if InCombatLockdown() then
				local r, g, b = Core:Color("warn")
				if UIErrorsFrame then UIErrorsFrame:AddMessage("Can't change the look in combat", r, g, b) end
				return
			end
			SP:SetThemeGlobal(self.key)
			for _, other in ipairs(cards) do other.bar:Paint(other.key) end   -- live: drawn from the colors now in place
			paintAll()
			show(self.key)
		end)
		cards[#cards + 1] = c
		y = y + h + 8
	end

	-- the preview: the look under the mouse (or the one picked) at a larger size,
	-- its duration bars running down
	stage = CreateFrame("Frame", nil, inner)
	stage:SetAllPoints(inner)
	name = stage:CreateFontString(nil, "OVERLAY")
	name:SetFontObject(Core.fonts.brand)
	name:SetPoint("TOP", stage, "TOP", 0, -24)
	preview = SP.Wizard.ThemeMiniBar(stage, 44, true)
	preview:SetPoint("CENTER", stage, "CENTER", 0, 24)
	legend = stage:CreateFontString(nil, "OVERLAY")
	legend:SetFontObject(Core.fonts.rowDim)
	legend:SetPoint("BOTTOMLEFT", stage, "BOTTOMLEFT", 14, 14)
	legend:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", -14, 14)
	legend:SetJustifyH("CENTER"); legend:SetWordWrap(true)
	local t, acc = 0, 0
	stage:SetScript("OnUpdate", function(_, elapsed)   -- only while this step is on screen
		acc = acc + elapsed
		if acc < 0.05 then return end
		t = t + acc; acc = 0
		for e = 1, 4 do
			local d = LOOK.TIME[e]
			preview:SetFill(e, 1 - ((t + d * (1 - LOOK.FILL[e])) % d) / d)
		end
	end)
	paintAll()
	show(SP:ThemeGlobal())
	return y
end

SLASH_SHAMANPOWERSETUP1 = "/spsetup"
SlashCmdList["SHAMANPOWERSETUP"] = function() SP.Wizard:Open() end

return true
