-- ============================================================================
-- ShamanPower [Expiring Alerts] Module
-- Scrolling combat text style alerts for expiring shields, totems, and imbues
-- ============================================================================

-- "First Surname" on WoW: Forever (SPCompat.UnitName); other clients unchanged
local UnitName = (SPCompat and SPCompat.UnitName) or UnitName
local SP = ShamanPower
local UnitBuff = SPCompat and SPCompat.UnitBuff or UnitBuff   -- ShamanPower's own reader on Forever, never another addon's global
-- Forever returns a LIST of enchants per weapon; the legacy global reports only
-- the first entry, which is empty when the imbue lands in the second.
local GetWeaponEnchantInfo = (SPCompat and SPCompat.GetWeaponEnchantInfo) or GetWeaponEnchantInfo
local isSecretValue = _G.issecretvalue or function() return false end
if not SP then
	print("|cff0070ddShamanPower [Expiring Alerts]:|r ShamanPower is not loaded.")
	return
end

-- Only load for Shamans
local _, playerClass = UnitClass("player")
if playerClass ~= "SHAMAN" then
	return
end

-- Mark module as loaded
SP.ExpiringAlertsLoaded = true

-- SavedVariables
ShamanPowerExpiringAlertsDB = ShamanPowerExpiringAlertsDB or {}

-- ============================================================================
-- Helper Functions
-- ============================================================================

-- Strip rank from spell/totem names (e.g., "Strength of Earth Totem VII" -> "Strength of Earth Totem")
local function StripRank(name)
	return SPCompat.StripSpellRank(name)
end

-- ============================================================================
-- Spell IDs and Names (for Classic compatibility)
-- ============================================================================

local ShieldSpells = {
	lightningShield = {
		id = 324,
		name = GetSpellInfo(324) or "Lightning Shield",
		icon = "Interface\\Icons\\Spell_Nature_LightningShield",
	},
	waterShield = {
		-- 24398 on TBC, 408510 on WoW: Forever (Restoration talent), 52127 on retail
		id = (GetSpellInfo(24398) and 24398) or (GetSpellInfo(408510) and 408510) or (GetSpellInfo(52127) and 52127) or 24398,
		name = GetSpellInfo(24398) or GetSpellInfo(408510) or GetSpellInfo(52127) or "Water Shield",
		icon = "Interface\\Icons\\Ability_Shaman_WaterShield",
	},
	earthShield = {
		id = 974,
		name = GetSpellInfo(974) or "Earth Shield",
		icon = "Interface\\Icons\\Spell_Nature_SkinOfEarth",
	},
}

local WeaponImbues = {
	windfury = {
		id = 8232,
		name = GetSpellInfo(8232) or "Windfury Weapon",
		icon = "Interface\\Icons\\Spell_Nature_Cyclone",
	},
	flametongue = {
		id = 8024,
		name = GetSpellInfo(8024) or "Flametongue Weapon",
		icon = "Interface\\Icons\\Spell_Fire_FlameTounge",
	},
	frostbrand = {
		id = 8033,
		name = GetSpellInfo(8033) or "Frostbrand Weapon",
		icon = "Interface\\Icons\\Spell_Frost_IceShock",
	},
	rockbiter = {
		id = 8017,
		name = GetSpellInfo(8017) or "Rockbiter Weapon",
		icon = "Interface\\Icons\\Spell_Nature_RockBiter",
	},
	earthliving = {
		id = 51730,
		name = GetSpellInfo(51730) or "Earthliving Weapon",
		icon = "Interface\\Icons\\Spell_Shaman_EarthlivingWeapon",
	},
}

local TotemElements = {
	[1] = { name = "Earth", color = {r = 0.6, g = 0.4, b = 0.2} },
	[2] = { name = "Fire", color = {r = 1.0, g = 0.3, b = 0.0} },
	[3] = { name = "Water", color = {r = 0.0, g = 0.6, b = 1.0} },
	[4] = { name = "Air", color = {r = 0.6, g = 0.8, b = 1.0} },
}
-- each element's settings key (sv.totems.earth ...), made once instead of lower() per totem
local ELEMENT_KEY = { "earth", "fire", "water", "air" }
local WHITE = { r = 1, g = 1, b = 1 }
local DESTROYED_CENTER_COLOR = { r = 1, g = 0.3, b = 0.3 }

-- Element colors for alerts
local ElementColors = {
	lightning = { r = 0.5, g = 0.5, b = 1.0 },
	water = { r = 0.0, g = 0.6, b = 1.0 },
	earth = { r = 0.6, g = 0.4, b = 0.2 },
	fire = { r = 1.0, g = 0.5, b = 0.0 },
	air = { r = 0.6, g = 0.8, b = 1.0 },
}

-- Theme looks (Appearance > Themes, ShamanPowerTheme.lua), spot mod.alerts. A
-- theme recolours these tables in place and puts today's numbers back on
-- Standard: totem lines by element; Lightning Shield by the shield colour,
-- Water and Earth Shield by their element; the centre "destroyed!" warning.
-- A faded imbue's colour is read when its alert is made (ImbueAlertColor).
local THEME_SPOT = "mod.alerts"
if SP.ThemeBind then
	for e = 1, 4 do SP:ThemeBind(TotemElements[e].color, THEME_SPOT, e) end
	SP:ThemeBind(ElementColors.lightning, THEME_SPOT, "shield")
	SP:ThemeBind(ElementColors.water, THEME_SPOT, 3)
	SP:ThemeBind(ElementColors.earth, THEME_SPOT, 1)
	SP:ThemeBind(ElementColors.air, THEME_SPOT, 4)
	SP:ThemeBind(DESTROYED_CENTER_COLOR, THEME_SPOT, "destroyed")
end
-- an element's totem line color (themed in place above), for Put Your Usual Totem
-- Back's text line (ShamanPowerUsualTotem.lua): its line looks like the totem lines
function SP:ExpiringAlertElementColor(element)
	local info = TotemElements[element]
	return info and info.color or WHITE
end
local THEME_IMBUE = { r = 1.0, g = 0.5, b = 0.0 }   -- refilled with the theme's colour
local function ImbueAlertColor(sv)
	local r, g, b
	if SP.ThemeColor then r, g, b = SP:ThemeColor(THEME_SPOT, "imbue") end
	if not r then return sv.weaponImbues.color end   -- Standard: today's colour
	THEME_IMBUE.r, THEME_IMBUE.g, THEME_IMBUE.b = r, g, b
	return THEME_IMBUE
end

-- ============================================================================
-- Default Settings
-- ============================================================================

local defaultSettings = {
	enabled = true,
	locked = false,
	displayMode = "both",  -- "text", "icon", "both"
	animationStyle = "scrollUp",  -- "scrollUp", "scrollDown", "staticFade", "bounce"
	position = { point = "CENTER", x = 0, y = 150 },
	textSize = 24,
	iconSize = 32,
	duration = 2.5,
	opacity = 100,
	fontOutline = true,
	growUp = false,        -- Grow Upward (3.0.9, a user's ask): the second and third alerts stack above the first
	lineSpacing = 40,      -- Line Spacing: from one alert's middle to the next (px)
	soundVolume = 100,

	shields = {
		enabled = true,
		lightning = true,
		water = true,
		earthShield = true,
		-- no longer played from here: ShamanPower's Sound When Your Shield Drops
		-- (ShamanPowerShieldSound.lua) took them over once, in 3.0.6
		sound = false,
		soundName = "Raid Warning",
		color = { r = 0.5, g = 0.5, b = 1.0 },
	},
	totems = {
		enabled = true,
		destroyed = true,
		-- a line in your own chat window (nobody else sees it): on for Forever, where it is how
		-- you notice a totem killed mid-fight; opt-in on Anniversary, where the alert always worked
		destroyedChat = (SPCompat.FOREVER),
		destroyedCenter = false,  -- big raid-warning-style text, drawn only on your screen
		destroyedParty = false,   -- tell the party / raid in chat (opt-in)
		groundingSay = false,     -- (3.0.9.22) Grounding Totem only, Air's menu: "Grounding Totem used!" in /say (opt-in)
		expired = false,  -- off by default (can be spammy)
		earth = true,
		fire = true,
		water = true,
		air = true,
		-- totem alert sound: on for Forever, like the chat line above (it is how you
		-- notice a totem killed mid-fight); opt-in on Anniversary as before. "expired"
		-- is off, so out of the box it only sounds for a destroyed totem.
		sound = (SPCompat.FOREVER),
		soundName = "Alarm Clock Warning 3",
	},
	weaponImbues = {
		enabled = true,
		mainHand = true,
		offHand = true,
		sound = false,
		soundName = "Raid Warning",
		color = { r = 1.0, g = 0.5, b = 0.0 },
	},
}
-- the support code (/sp support) reports only what differs from these
if SP and SP.SUPPORT_MODULE_DEFAULTS then SP.SUPPORT_MODULE_DEFAULTS.ShamanPowerExpiringAlertsDB = defaultSettings end

-- ============================================================================
-- Each alert's own settings (3.0.8, the settings page's icon row: A16)
-- ============================================================================
-- The four totem elements each have their own When One Is Destroyed (the alert, the
-- chat line, the big text, telling your group), When One Expires and sound; Main
-- Hand and Off Hand their own sound. sv.alertOwn[key][name], key = earth / fire /
-- water / air / mh / oh: EMPTY until the player changes one, and until then the
-- shared value it always used (sv.totems.* / sv.weaponImbues.*), so an untouched
-- profile works exactly as before. The shields' sound is ShamanPower's own (one per
-- shield, ShamanPowerShieldSound.lua). The on / off of each alert is today's keys
-- (shields.lightning ..., totems.earth ..., weaponImbues.mainHand ...) behind their
-- group switches (shields.enabled ...): an alert is on only while both are.
local ALERT_GROUP = { earth = "totems", fire = "totems", water = "totems", air = "totems", mh = "weaponImbues", oh = "weaponImbues",
	LS = "shields", WS = "shields", ES = "shields" }
local ALERT_SWITCH = { earth = "earth", fire = "fire", water = "water", air = "air", mh = "mainHand", oh = "offHand",
	LS = "lightning", WS = "water", ES = "earthShield" }
-- what each kind owns, and how today's code reads the shared value (nil = on, or a boolean)
local OWN_TOTEM = { destroyed = "notFalse", destroyedChat = "notFalse", destroyedCenter = "bool", destroyedParty = "bool",
	expired = "bool", sound = "bool", soundName = "name" }
local OWN_IMBUE = { sound = "bool", soundName = "name" }
-- (3.0.9.26, corrado on Discord 12-08 and 12-15: "persistent sound or message") each shield alert's Stay Until Your
-- Shield Is Back and Repeat the Sound Until It's Back, off to start. There is no shared switch for them: the shared
-- value they fall back on is always off (nothing in sv.shields).
local OWN_SHIELD = { stay = "bool", repeatSound = "bool" }
local SOUND_DEFAULT = { totems = "Alarm Clock Warning 3", weaponImbues = "Raid Warning" }
SP.ExpiringAlertTotemNames = { "destroyed", "destroyedChat", "destroyedCenter", "destroyedParty", "expired", "sound", "soundName" }
SP.ExpiringAlertImbueNames = { "sound", "soundName" }
SP.ExpiringAlertShieldNames = { "stay", "repeatSound" }

local function OwnSpec(key)
	local g = ALERT_GROUP[key]
	if g == "totems" then return OWN_TOTEM, g end
	if g == "weaponImbues" then return OWN_IMBUE, g end
	if g == "shields" then return OWN_SHIELD, g end
	return nil, g
end
local function Normal(kind, v, group)
	if kind == "notFalse" then return v ~= false end
	if kind == "bool" then return v and true or false end
	if type(v) ~= "string" or v == "" then return SOUND_DEFAULT[group] end
	return v
end
-- the shared value (today's), as today's code reads it
local function SharedOpt(sv, group, name, kind)
	local t = sv and sv[group]
	return Normal(kind, t and t[name], group)
end

-- value, own: own = this alert has a value of its own that differs from the shared one
function SP:ExpiringAlertOpt(key, name)
	local spec, group = OwnSpec(key)
	local kind = spec and spec[name]
	local sv = ShamanPowerExpiringAlertsDB
	if not kind then return nil, false end
	local shared = SharedOpt(sv, group, name, kind)
	local all = sv and sv.alertOwn
	local mine = type(all) == "table" and all[key]
	local own
	if type(mine) == "table" then own = mine[name] end
	if own == nil or (own == false and kind == "name") then return shared, false end
	local v = Normal(kind, own, group)
	return v, v ~= shared
end
-- v: the alert's own value; nil puts it back on the shared one
function SP:SetExpiringAlertOpt(key, name, v)
	local spec = OwnSpec(key)
	local sv = ShamanPowerExpiringAlertsDB
	if not (spec and spec[name] and sv) then return end
	if type(sv.alertOwn) ~= "table" then sv.alertOwn = {} end
	local own = sv.alertOwn[key]
	if v == nil then
		if type(own) == "table" then
			own[name] = nil
			if next(own) == nil then sv.alertOwn[key] = nil end
		end
	else
		if type(own) ~= "table" then own = {}; sv.alertOwn[key] = own end
		own[name] = v
	end
	if next(sv.alertOwn) == nil then sv.alertOwn = nil end
	if OWN_SHIELD[name] and ALERT_GROUP[key] == "shields" then
		-- (3.0.9.26) turned off: a held alert or a repeating sound stops now. Turned on for Lightning or Water Shield:
		-- in a fight on WoW: Forever only the Cooldown Manager says the shield is back, so Set Up The Cooldown Manager
		-- comes on (Shield Charges' SP:ShieldCdmAuto, as a While Shield Is Missing Effect does)
		if SP.ExpiringAlertHoldsCheck then SP:ExpiringAlertHoldsCheck() end
		if v and key ~= "ES" and SP.ShieldCdmAuto then SP:ShieldCdmAuto() end
	end
end
-- the blue corner: any value of its own that differs from the shared one
function SP:ExpiringAlertOwnChanged(key)
	local spec = OwnSpec(key)
	if not spec then return false end
	for name in pairs(spec) do
		local _, own = self:ExpiringAlertOpt(key, name)
		if own then return true end
	end
	return false
end
-- Reset This Alert: back on the shared values
function SP:ResetExpiringAlert(key)
	local sv = ShamanPowerExpiringAlertsDB
	if sv and type(sv.alertOwn) == "table" then
		sv.alertOwn[key] = nil
		if next(sv.alertOwn) == nil then sv.alertOwn = nil end
	end
	if ALERT_GROUP[key] == "shields" and SP.ExpiringAlertHoldsCheck then SP:ExpiringAlertHoldsCheck() end   -- (3.0.9.26)
end
-- the alert on / off: on, offByGroup (off only through its group's old Enable switch)
function SP:ExpiringAlertOn(key)
	local sv = ShamanPowerExpiringAlertsDB
	local group, switch = ALERT_GROUP[key], ALERT_SWITCH[key]
	local g = sv and group and sv[group]
	if type(g) ~= "table" then return true, false end
	local own = g[switch] ~= false
	local groupOn = g.enabled ~= false
	return own and groupOn, own and not groupOn
end
-- on: this alert alone comes on. An alert that was off through its group's old Enable
-- switch: the switch goes back on and the others of that group that were off through
-- it stay off, each by its own switch (a click turns on only that one).
function SP:SetExpiringAlertOn(key, on)
	local sv = ShamanPowerExpiringAlertsDB
	local group, switch = ALERT_GROUP[key], ALERT_SWITCH[key]
	if not (sv and group) then return end
	if type(sv[group]) ~= "table" then sv[group] = {} end
	local g = sv[group]
	if on then
		if g.enabled == false then
			for k, grp in pairs(ALERT_GROUP) do
				if grp == group and k ~= key then g[ALERT_SWITCH[k]] = false end
			end
			g.enabled = true
		end
		g[switch] = true
	else
		g[switch] = false
	end
	-- (3.0.9.20) a shield's sound goes with its alert (ShamanPowerShieldSound.lua): set it up again
	if group == "shields" and SP.UpdateShieldSounds then SP:UpdateShieldSounds() end
end
-- the shared value an alert falls back on (for the settings page)
function SP:ExpiringAlertShared(key, name)
	local spec, group = OwnSpec(key)
	local kind = spec and spec[name]
	if not kind then return nil end
	return SharedOpt(ShamanPowerExpiringAlertsDB, group, name, kind)
end
-- the defaults (Reset This Page)
function SP:ExpiringAlertsDefaults() return defaultSettings end

-- one element's value at alert time (element 1-4; nil: the shared one)
local ELEMENT_ALERT_KEY = { "earth", "fire", "water", "air" }
local function TotemOpt(element, name)
	local key = element and ELEMENT_ALERT_KEY[element]
	if key then return (SP:ExpiringAlertOpt(key, name)) end
	return SharedOpt(ShamanPowerExpiringAlertsDB, "totems", name, OWN_TOTEM[name])
end

-- ============================================================================
-- State Tracking
-- ============================================================================

local previousState = {
	shields = {
		lightning = false,
		water = false,
	},
	totems = {
		[1] = { active = false, name = nil, startTime = 0, duration = 0 },
		[2] = { active = false, name = nil, startTime = 0, duration = 0 },
		[3] = { active = false, name = nil, startTime = 0, duration = 0 },
		[4] = { active = false, name = nil, startTime = 0, duration = 0 },
	},
	weaponEnchants = {
		mainHand = false,
		offHand = false,
	},
	earthShieldTarget = nil,
	earthShieldActive = false,
}

-- Login, a reload and every loading screen: what is true once the world is up is
-- where the alerts start from, not news (a totem the zone change took, a shield or
-- an imbue read before it had loaded). From login, and from the moment the world
-- goes, until SETTLE seconds after it is back, a look only takes note: no alert, no
-- sound. One more silent look then sets the starting point.
local SETTLE = 2
local AWAY_MAX = 30       -- still not back this long after the world went: stop waiting (never silent for good)
local inWorld = (IsLoggedIn and IsLoggedIn()) and true or false   -- false from login and through every loading screen
local leftAt = GetTime()  -- when the world went (or this file loaded)
local quietUntil = 0      -- 0 once the window has passed: no clock read after that
local function Quiet()
	if not inWorld then
		if GetTime() - leftAt < AWAY_MAX then return true end
		inWorld = true
		return false
	end
	if quietUntil == 0 then return false end
	if GetTime() < quietUntil then return true end
	quietUntil = 0
	return false
end
local function SettleDone()
	-- a later loading screen keeps the window open: its own timer closes it
	if not inWorld or GetTime() < quietUntil - 0.05 then return end
	if SP.expiringAlertsEventsSetup then SP:UpdateExpiringAlertsState() end
end
local function WorldUp()
	inWorld = true
	quietUntil = GetTime() + SETTLE
	C_Timer.After(SETTLE, SettleDone)
end
if inWorld then WorldUp() end   -- loaded after login
do
	local gate = CreateFrame("Frame")
	gate:RegisterEvent("PLAYER_ENTERING_WORLD")
	gate:RegisterEvent("PLAYER_LEAVING_WORLD")
	pcall(gate.RegisterEvent, gate, "LOADING_SCREEN_DISABLED")   -- may trail the world coming back: settle from it
	gate:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_LEAVING_WORLD" then
			inWorld, leftAt = false, GetTime()
		else
			WorldUp()
		end
	end)
end

-- ============================================================================
-- Initialization
-- ============================================================================

function SP:InitExpiringAlerts()
	local sv = ShamanPowerExpiringAlertsDB

	-- Apply defaults for missing settings
	for key, value in pairs(defaultSettings) do
		if sv[key] == nil then
			if type(value) == "table" then
				sv[key] = {}
				for k, v in pairs(value) do
					if type(v) == "table" then
						sv[key][k] = {}
						for k2, v2 in pairs(v) do
							sv[key][k][k2] = v2
						end
					else
						sv[key][k] = v
					end
				end
			else
				sv[key] = value
			end
		end
	end

	-- Ensure sub-tables exist
	if not sv.shields then sv.shields = {} end
	if not sv.totems then sv.totems = {} end
	if not sv.weaponImbues then sv.weaponImbues = {} end
	if not sv.position then sv.position = { point = "CENTER", x = 0, y = 150 } end

	-- Apply sub-defaults
	for k, v in pairs(defaultSettings.shields) do
		if sv.shields[k] == nil then sv.shields[k] = v end
	end
	for k, v in pairs(defaultSettings.totems) do
		if sv.totems[k] == nil then sv.totems[k] = v end
	end
	for k, v in pairs(defaultSettings.weaponImbues) do
		if sv.weaponImbues[k] == nil then sv.weaponImbues[k] = v end
	end
	-- Forever: a profile made before the totem sound defaulted on already holds the
	-- old default (off), written above on its first load. Turn it on once; a later
	-- choice in the settings sticks.
	if SPCompat.FOREVER and not sv.totems.soundDefaultForever then
		sv.totems.sound = true
		sv.totems.soundDefaultForever = true
	end

	-- Create the alert frame
	self:CreateExpiringAlertsFrame()

	-- Setup events
	self:SetupExpiringAlertsEvents()

	-- Initialize state
	self:UpdateExpiringAlertsState()
end

-- ============================================================================
-- Alert Frame and Pool System
-- ============================================================================

SP.expiringAlertsFrame = nil
SP.alertPool = {}
SP.activeAlerts = {}
SP.alertQueue = {}

-- (3.0.9.26, corrado on Discord 12-08 and 12-15: "persistent sound or message") each shield alert's Stay Until Your
-- Shield Is Back and Repeat the Sound Until It's Back. held[LS / WS / ES]: the alert standing still on screen until
-- that shield is back; gone[...]: that shield's alert said it went and it isn't back yet; repeats[...]: the ticker
-- playing its sound again. "Back": Lightning or Water Shield on you again (either one: you have a shield), or your
-- Earth Shield on someone again; in a fight on WoW: Forever the Cooldown Manager's word (ExpiringAlertShieldHook),
-- the way the alert itself hears the shield go. Nothing runs while no shield is missing: a ticker exists only from a
-- shield going until it is back, with Repeat on.
local hold = { held = {}, gone = {}, repeats = {}, which = { LS = 1, WS = 2, ES = 3 },
	-- the gap between repeats: no other repeat exists in the addon; 3 s is the gap the Expiring Alerts preview leaves
	-- between its sample alerts, longer than an alert's own 2.5 s, so one sound never runs into the next
	EVERY = 3 }
function hold.StayOn(key) return (SP:ExpiringAlertOpt(key, "stay")) and true or false end
function hold.RepeatOn(key)
	if not (SP:ExpiringAlertOpt(key, "repeatSound")) then return false end
	return SP.ShieldSoundOn ~= nil and SP:ShieldSoundOn(hold.which[key]) == true   -- (it repeats the alert's own sound)
end
-- the module, ShamanPower and this alert are on: what is held or repeating may stay
function hold.Live(key)
	local sv = ShamanPowerExpiringAlertsDB
	return type(sv) == "table" and sv.enabled ~= false and not SP:IsOff() and (SP:ExpiringAlertOn(key)) == true
end
function hold.Release(key)
	local f = hold.held[key]
	if not f then return end
	hold.held[key], f.spHeld = nil, nil
	for i = #SP.activeAlerts, 1, -1 do
		if SP.activeAlerts[i] == f then tremove(SP.activeAlerts, i) end
	end
	SP:ReleaseAlertFrame(f)
	SP:ProcessAlertQueue()
end
function hold.StopRepeat(key)
	local t = hold.repeats[key]
	if t then t:Cancel(); hold.repeats[key] = nil end
end
-- the shield is back (or no longer watched): its alert goes and its sound stops, at once
function hold.Back(key)
	hold.gone[key] = nil
	hold.StopRepeat(key)
	hold.Release(key)
end
function hold.PlayAgain(key)
	if not (hold.gone[key] and hold.Live(key) and hold.RepeatOn(key)) then hold.StopRepeat(key) return end
	if SP.TownHides and SP:TownHides("ea") then return end   -- (A27) nothing nags in town
	if UnitIsDeadOrGhost then
		local ok, dead = pcall(UnitIsDeadOrGhost, "player")
		if ok and not isSecretValue(dead) and dead then return end   -- (dead: nothing to cast it with yet)
	end
	local which, vol = hold.which[key], nil
	-- at the volume its first sound plays at: yours at Shield Sound Volume, Earth Shield's at Alert Volume
	if which == 3 then
		if SP.ShieldSoundEarthVolume then vol = SP.ShieldSoundEarthVolume() end
	elseif SP.ShieldSoundVolume then
		vol = SP.ShieldSoundVolume()
	end
	SP:PlaySoundWithVolume(SP:GetSoundFile(SP:ShieldSoundName(which)), vol or 100, true)
end
function hold.StartRepeat(key)
	hold.StopRepeat(key)
	if not hold.RepeatOn(key) then return end
	hold.repeats[key] = C_Timer.NewTicker(hold.EVERY, function() hold.PlayAgain(key) end)
end
-- a setting, an alert, the module or ShamanPower switched: what no longer applies stops
function SP:ExpiringAlertHoldsCheck()
	for key in pairs(hold.which) do
		if not hold.Live(key) then
			hold.Back(key)
		else
			if hold.held[key] and not hold.StayOn(key) then hold.Release(key) end
			if not hold.RepeatOn(key) then
				hold.StopRepeat(key)
			elseif hold.gone[key] and not hold.repeats[key] then
				hold.StartRepeat(key)   -- (turned on while the shield is gone)
			end
		end
	end
end
-- (the tests) what is held, gone or repeating for a shield key
function SP:ExpiringAlertHoldState(key)
	return hold.held[key] ~= nil, hold.gone[key] == true, hold.repeats[key] ~= nil
end
SP.ExpiringAlertRepeatGap = hold.EVERY

function SP:CreateExpiringAlertsFrame()
	if self.expiringAlertsFrame then return end

	local sv = ShamanPowerExpiringAlertsDB
	local pos = sv.position or defaultSettings.position

	-- Main container frame
	local frame = CreateFrame("Frame", "ShamanPowerExpiringAlertsFrame", UIParent)
	frame:SetSize(300, 100)
	frame:SetPoint(pos.point or "CENTER", UIParent, pos.point or "CENTER", pos.x or 0, pos.y or 150)
	frame:SetMovable(true)
	frame:EnableMouse(false)  -- Normally not interactive
	frame:SetClampedToScreen(true)
	frame:SetFrameStrata("HIGH")

	self.expiringAlertsFrame = frame

	-- Positioning frame (shown when unlocked)
	local posFrame = CreateFrame("Frame", "ShamanPowerExpiringAlertsPosFrame", UIParent, "BackdropTemplate")
	posFrame:SetSize(200, 60)
	posFrame:SetPoint("CENTER", frame, "CENTER", 0, 0)
	posFrame:SetMovable(true)
	posFrame:EnableMouse(true)
	posFrame:SetClampedToScreen(true)
	posFrame:SetFrameStrata("DIALOG")
	posFrame:SetBackdrop({
		bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 }
	})
	posFrame:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
	posFrame:SetBackdropBorderColor(0.4, 0.6, 1.0, 1)

	local posText = posFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	posText:SetPoint("CENTER", posFrame, "CENTER", 0, 8)
	posText:SetText("Expiring Alerts")
	posText:SetTextColor(1, 0.82, 0)

	local posHint = posFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	posHint:SetPoint("CENTER", posFrame, "CENTER", 0, -10)
	posHint:SetText("Drag to move")
	posHint:SetTextColor(0.7, 0.7, 0.7)

	posFrame:RegisterForDrag("LeftButton")
	posFrame:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	posFrame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint()
		ShamanPowerExpiringAlertsDB.position = { point = point, x = x, y = y }
		-- Update main frame position
		SP.expiringAlertsFrame:ClearAllPoints()
		SP.expiringAlertsFrame:SetPoint(point, UIParent, point, x, y)
	end)

	posFrame:Hide()
	self.expiringAlertsPosFrame = posFrame
end

function SP:GetAlertFrame()
	-- Return a frame from the pool or create a new one
	local frame = tremove(self.alertPool)
	if not frame then
		frame = self:CreateAlertSubFrame()
	end
	return frame
end

function SP:ReleaseAlertFrame(frame)
	if frame.spHeld then   -- (3.0.9.26) a held one let go any way (the preview ending, ShamanPower switched off)
		hold.held[frame.spHeld] = nil
		frame.spHeld = nil
	end
	frame:Hide()
	frame:ClearAllPoints()
	if frame.animGroup then
		frame.animGroup:Stop()
	end
	tinsert(self.alertPool, frame)
end

function SP:CreateAlertSubFrame()
	local sv = ShamanPowerExpiringAlertsDB

	local frame = CreateFrame("Frame", nil, self.expiringAlertsFrame)
	frame:SetSize(400, 50)
	frame:SetPoint("CENTER", self.expiringAlertsFrame, "CENTER", 0, 0)

	-- Icon (position set dynamically in ProcessAlertQueue for centering)
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetSize(sv.iconSize or 32, sv.iconSize or 32)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	frame.icon = icon

	-- Text (position set dynamically in ProcessAlertQueue for centering)
	local text = frame:CreateFontString(nil, "OVERLAY")
	local outline = sv.fontOutline and "OUTLINE" or ""
	SP:SetSPFont(text, "alerts", sv.textSize or 24, outline)
	text:SetShadowColor(0, 0, 0, 1)
	text:SetShadowOffset(2, -2)
	frame.text = text

	-- Animation group for scroll/fade
	local ag = frame:CreateAnimationGroup()
	frame.animGroup = ag

	-- These will be configured per-animation style
	frame.moveAnim = ag:CreateAnimation("Translation")
	frame.fadeAnim = ag:CreateAnimation("Alpha")
	frame.scaleAnim = ag:CreateAnimation("Scale")

	ag:SetScript("OnFinished", function()
		SP:ReleaseAlertFrame(frame)
		-- Remove from active alerts
		for i, f in ipairs(SP.activeAlerts) do
			if f == frame then
				tremove(SP.activeAlerts, i)
				break
			end
		end
		-- Process queue
		SP:ProcessAlertQueue()
	end)

	frame:Hide()
	return frame
end

function SP:ConfigureAlertAnimation(frame, style, duration)
	local ag = frame.animGroup
	local move = frame.moveAnim
	local fade = frame.fadeAnim
	local scale = frame.scaleAnim

	-- Reset animations
	ag:Stop()
	move:SetOffset(0, 0)
	move:SetDuration(0)
	fade:SetFromAlpha(1)
	fade:SetToAlpha(1)
	fade:SetDuration(0)
	scale:SetScale(1, 1)
	scale:SetDuration(0)

	if style == "scrollUp" then
		move:SetOffset(0, 100)
		move:SetDuration(duration)
		move:SetSmoothing("OUT")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(duration)
		fade:SetStartDelay(duration * 0.4)
	elseif style == "scrollDown" then
		move:SetOffset(0, -100)
		move:SetDuration(duration)
		move:SetSmoothing("OUT")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(duration)
		fade:SetStartDelay(duration * 0.4)
	elseif style == "staticFade" then
		-- Pulse then fade
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(duration)
		fade:SetStartDelay(duration * 0.3)
		-- Add a scale pulse effect
		scale:SetScale(1.1, 1.1)
		scale:SetDuration(0.2)
		scale:SetSmoothing("OUT")
	elseif style == "bounce" then
		-- Move up slightly, then down
		move:SetOffset(0, 20)
		move:SetDuration(0.3)
		move:SetSmoothing("OUT")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetDuration(duration)
		fade:SetStartDelay(duration * 0.5)
	end
end

-- ============================================================================
-- Alert Display Functions
-- ============================================================================

-- Queued alerts are small records kept for reuse (ProcessAlertQueue hands them back)
local alertRecordPool = {}
-- soundKey: whose sound it plays (a totem's element 1-4, "mh" / "oh"; nil: the shared one)
-- holdKey (3.0.9.26): a shield's alert ("LS" / "WS" / "ES"), held while its Stay Until Your Shield Is Back is on
local function QueueAlert(queue, alertType, spellName, spellIcon, color, soundKey, holdKey)
	local r = tremove(alertRecordPool) or {}
	r.alertType, r.spellName, r.spellIcon, r.color, r.soundKey = alertType, spellName, spellIcon, color, soundKey
	r.holdKey = holdKey
	queue[#queue + 1] = r
end
local function ReleaseAlertRecord(r)
	r.alertType, r.spellName, r.spellIcon, r.color, r.soundKey = nil, nil, nil, nil, nil
	r.holdKey = nil
	alertRecordPool[#alertRecordPool + 1] = r
end
-- empty the queue, keeping its records
local function ClearAlertQueue(queue)
	for i = #queue, 1, -1 do
		ReleaseAlertRecord(queue[i])
		queue[i] = nil
	end
end
-- "<name> FADED!", made once per name
local fadedText = {}

function SP:ShowExpiringAlert(alertType, spellName, spellIcon, color, soundKey, holdKey)
	local sv = ShamanPowerExpiringAlertsDB
	if not sv.enabled then return end
	if self.expiringAlertsDemoActive then return end

	-- Queue the alert
	QueueAlert(self.alertQueue, alertType, spellName, spellIcon, color, soundKey, holdKey)

	self:ProcessAlertQueue()
end

function SP:ProcessAlertQueue()
	local sv = ShamanPowerExpiringAlertsDB

	-- Limit active alerts to prevent overlap
	if #self.activeAlerts >= 3 then return end
	if #self.alertQueue == 0 then return end

	local alertData = tremove(self.alertQueue, 1)
	local frame = self:GetAlertFrame()

	local showIcon = sv.displayMode == "icon" or sv.displayMode == "both"
	local showText = sv.displayMode == "text" or sv.displayMode == "both"

	-- Clear previous anchor points
	frame.icon:ClearAllPoints()
	frame.text:ClearAllPoints()

	-- Configure icon
	local iconSize = sv.iconSize or 32
	if showIcon and alertData.spellIcon then
		frame.icon:SetTexture(alertData.spellIcon)
		frame.icon:SetSize(iconSize, iconSize)
		frame.icon:Show()
	else
		frame.icon:Hide()
	end

	-- Configure text
	local textWidth = 0
	if showText then
		-- shields and imbues name the buff that faded; totem alerts carry their
		-- own ending ("Destroyed!", "Expired"), and so does a reminder ("Put Windfury back",
		-- ShamanPowerUsualTotem.lua: no sound either, PlayAlertSound has none for it)
		local displayText = alertData.spellName
		if alertData.alertType ~= "totem" and alertData.alertType ~= "reminder" then
			local faded = fadedText[displayText]
			if not faded then faded = displayText .. " FADED!"; fadedText[displayText] = faded end
			displayText = faded
		end
		frame.text:SetText(displayText)
		local outline = sv.fontOutline and "OUTLINE" or ""
		SP:SetSPFont(frame.text, "alerts", sv.textSize or 24, outline)
		if alertData.color then
			frame.text:SetTextColor(alertData.color.r, alertData.color.g, alertData.color.b)
		else
			frame.text:SetTextColor(1, 1, 1)
		end
		frame.text:Show()
		textWidth = frame.text:GetStringWidth()
	else
		frame.text:Hide()
	end

	-- Calculate total content width and center it
	local spacing = 8
	local totalWidth = 0
	if showIcon and showText then
		totalWidth = iconSize + spacing + textWidth
	elseif showIcon then
		totalWidth = iconSize
	elseif showText then
		totalWidth = textWidth
	end

	-- Position content centered in frame
	local startX = -totalWidth / 2
	if showIcon and showText then
		-- Icon + Text: position icon at left of centered content, text to its right
		frame.icon:SetPoint("LEFT", frame, "CENTER", startX, 0)
		frame.text:SetPoint("LEFT", frame.icon, "RIGHT", spacing, 0)
	elseif showIcon then
		-- Icon only: center it
		frame.icon:SetPoint("CENTER", frame, "CENTER", 0, 0)
	elseif showText then
		-- Text only: center it
		frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
	end

	-- (3.0.9.26, corrado) Stay Until Your Shield Is Back: the shield's alert stands still at its line, without
	-- scrolling or fading, until the shield is back (hold.Back lets it go). Only while that shield is still gone: one
	-- that waited in the queue past its return shows as usual.
	local holdKey = alertData.holdKey
	if holdKey and not (hold.gone[holdKey] and hold.StayOn(holdKey) and hold.Live(holdKey)) then holdKey = nil end
	local old = holdKey and hold.held[holdKey]
	if old then   -- (the same shield's alert held already: the new one takes its place)
		for i = #self.activeAlerts, 1, -1 do
			if self.activeAlerts[i] == old then tremove(self.activeAlerts, i) end
		end
		self:ReleaseAlertFrame(old)
	end

	-- Position based on active alerts (stagger vertically): Line Spacing apart, downward from the
	-- first, or upward with Grow Upward (3.0.9)
	local step = tonumber(sv.lineSpacing) or 40
	if sv.growUp ~= true then step = -step end
	local slot = #self.activeAlerts
	if next(hold.held) then
		-- (3.0.9.26) an alert held on screen keeps its line: a new one takes the first line nobody is on
		for s = 0, #self.activeAlerts do
			local used = false
			for i = 1, #self.activeAlerts do
				if self.activeAlerts[i].spSlot == s then used = true break end
			end
			if not used then slot = s break end
		end
	end
	frame.spSlot = slot
	local yOffset = slot * step
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", self.expiringAlertsFrame, "CENTER", 0, yOffset)

	-- Configure and play animation
	local alpha = (sv.opacity or 100) / 100
	if holdKey then
		frame.animGroup:Stop()
		frame.spHeld = holdKey
		hold.held[holdKey] = frame
	else
		-- (3.0.9.26) while a shield's alert is held on its line, the others fade where they are (Static Fade) instead of
		-- scrolling, so none runs across it
		local style = sv.animationStyle or "scrollUp"
		if next(hold.held) and (style == "scrollUp" or style == "scrollDown") then style = "staticFade" end
		self:ConfigureAlertAnimation(frame, style, sv.duration or 2.5)
	end
	frame:SetAlpha(alpha)
	frame.icon:SetAlpha(alpha)
	frame.text:SetAlpha(alpha)
	frame:Show()
	if not holdKey then frame.animGroup:Play() end

	tinsert(self.activeAlerts, frame)

	-- Play sound
	local alertType, soundKey = alertData.alertType, alertData.soundKey
	ReleaseAlertRecord(alertData)
	self:PlayAlertSound(alertType, soundKey)
end

-- soundKey: a totem's element (1-4) or "mh" / "oh": that alert's own sound (3.0.8),
-- else the shared one, as before
function SP:PlayAlertSound(alertType, soundKey)
	local sv = ShamanPowerExpiringAlertsDB

	local soundName = nil
	local playSound = false

	-- your own faded shield has no sound here: ShamanPower's own Sound When Your Shield
	-- Drops plays it (ShamanPowerShieldSound.lua), one sound per drop, not two
	if alertType == "totem" and type(soundKey) == "number" and ELEMENT_ALERT_KEY[soundKey] then
		local key = ELEMENT_ALERT_KEY[soundKey]
		if self:ExpiringAlertOpt(key, "sound") then
			soundName = self:ExpiringAlertOpt(key, "soundName")
			playSound = true
		end
	elseif alertType == "imbue" and (soundKey == "mh" or soundKey == "oh") then
		if self:ExpiringAlertOpt(soundKey, "sound") then
			soundName = self:ExpiringAlertOpt(soundKey, "soundName")
			playSound = true
		end
	elseif alertType == "totem" and sv.totems and sv.totems.sound then
		soundName = sv.totems.soundName or "Alarm Clock Warning 3"
		playSound = true
	elseif alertType == "imbue" and sv.weaponImbues and sv.weaponImbues.sound then
		soundName = sv.weaponImbues.soundName or "Raid Warning"
		playSound = true
	elseif alertType == "earthshield" and SP.opt and SP.ShieldSoundOn and SP:ShieldSoundOn(3) then
		-- Earth Shield off the player it is on: Earth Shield's own Sound When It Drops
		-- (3.0.8: one per shield, the shared one until it is changed). Only here, with
		-- this alert on, as before. The game's own drop sound (WoW: Forever) covers
		-- only your own shields, so this one is always played here.
		soundName = SP:ShieldSoundName(3)
		playSound = true
	end

	if playSound then
		ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(soundName), sv.soundVolume, true)
	end
end

-- ============================================================================
-- Shield-dropped sound
-- ============================================================================
-- ShamanPower's own since 3.0.6 (Sound When Your Shield Drops,
-- ShamanPowerShieldSound.lua): both clients, in combat too, only while this module is on
-- (3.0.9.6). The visual shield alert below stays this module's.

-- ============================================================================
-- State Detection and Updates
-- ============================================================================

-- One change, one alert. WoW: Forever can see one change twice (the core's in-combat
-- totem record and the slot read meeting at a combat edge, a re-check landing with an
-- aura event, reads settling as restrictions lift): the same alert again within
-- REPEAT_GAP is that, and goes with its sound. A real second one needs a new cast
-- first, which takes longer. Anniversary has no second path: as before.
local REPEAT_GAP = 0.5
local repeatGuard = (SPCompat.FOREVER)
local lastRaised = {}   -- [alert text] = when it was last raised
local function Fresh(key)
	if not repeatGuard then return true end
	local now = GetTime()
	local last = lastRaised[key]
	if last and now - last < REPEAT_GAP then return false end
	lastRaised[key] = now
	return true
end

-- An alert from a state change: none while settling in, one per change. key: what
-- counts as "the same alert" when the text cannot tell (nil = the text)
-- holdKey (3.0.9.26): a shield's alert ("LS" / "WS" / "ES"): it is gone until it is back (Stay Until Your Shield Is
-- Back holds the alert, Repeat the Sound Until It's Back plays its sound again)
local function Raise(alertType, text, icon, color, key, soundKey, holdKey)
	if Quiet() or (SP.TownHides and SP:TownHides("ea")) or not Fresh(key or text) then return end   -- (A27) nothing nags in town
	if holdKey then hold.gone[holdKey] = true end
	SP:ShowExpiringAlert(alertType, text, icon, color, soundKey, holdKey)
	if holdKey and hold.Live(holdKey) then hold.StartRepeat(holdKey) end
end
-- a shield is back: Lightning or Water Shield (either one: you have a shield on), or Earth Shield ("ES")
local function ShieldBack(key)
	if key == "ES" then
		if hold.gone.ES or hold.held.ES or hold.repeats.ES then hold.Back("ES") end
	elseif hold.gone.LS or hold.gone.WS or hold.held.LS or hold.held.WS or hold.repeats.LS or hold.repeats.WS then
		hold.Back("LS")
		hold.Back("WS")
	end
end

-- ----------------------------------------------------------------------------
-- Shield presence without a buff scan
-- ----------------------------------------------------------------------------
-- Every buff read builds a table on both clients (UnitBuff wraps
-- C_UnitAuras.GetBuffDataByIndex), so scanning all of the player's buffs on each
-- of their aura changes cost a table per buff, every time: 5.5 KB an event with
-- four buffs up, ~33 KB/s under /spperf stress. Scanning a raid tank's 25 auras
-- for Earth Shield on each of the tank's aura changes cost ten times that.
--  * The UNIT_AURA payload says which auras came and went. With the shields' aura
--    instance IDs known, an event that adds no shield and removes none of the
--    known ones cannot change the answer, and is let go without a read.
--  * When a read is needed (a shield came or went, a full update, no payload,
--    nothing known yet) each shield is looked up by name: nothing is built for a
--    shield that is not there, one table for one that is.
--    A client without that lookup reads buff by buff as before, keeping the
--    instance IDs, so its events are let go the same way.
-- Anything neither can vouch for (an error, a secret answer) takes the old
-- scan through UnitBuff, unchanged.
local LS_NAME = ShieldSpells.lightningShield.name
local WS_NAME = ShieldSpells.waterShield.name
local ES_NAME = ShieldSpells.earthShield.name
local auraByName = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
local playerAuraByID = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
local unitAuraByID = C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
local buffByIndex = C_UnitAuras and C_UnitAuras.GetBuffDataByIndex   -- what UnitBuff wraps
local spellAuraSecret = C_Secrets and C_Secrets.ShouldSpellAuraBeSecret

-- Every rank of each shield (the core's lists), to ask the game whether it hides them
local LS_IDS, WS_IDS = { 324 }, { 24398 }
for _, set in ipairs(SP.ShieldAuraSets or {}) do
	if set.name == "Lightning Shield" then LS_IDS = set.ids elseif set.name == "Water Shield" then WS_IDS = set.ids end
end
local ES_IDS = { 974, 32593, 32594, 408514, 383648 }

-- WoW: Forever: can "not there" be believed for this shield right now? A hidden aura
-- reads exactly like a missing one. Never after a read that ran into a secret or was
-- blocked; outside a restriction nothing is hidden; inside one, only when the game
-- says none of the ranks you know (the auras your casts put up; none known: every
-- rank on the list) is kept secret. Other clients: always (nothing is hidden there).
local function AbsenceKnown(ids)
	if not (SPCompat and SPCompat.secretsRegime) then return true end
	if SPCompat.combatDataSecret then return false end
	if SPCompat.AurasUnreadable and SPCompat.AurasUnreadable() then return false end
	if not (SPCompat.AnyRestrictionActive and SPCompat.AnyRestrictionActive()) then return true end
	if not spellAuraSecret then return false end
	local isKnown = _G.IsPlayerSpell
	local asked = false
	for pass = 1, 2 do
		for i = 1, #ids do
			local id = ids[i]
			local ask = pass == 2
			if not ask and isKnown then
				local okK, known = pcall(isKnown, id)
				ask = okK and known == true
			end
			if ask then
				asked = true
				local ok, hidden = pcall(spellAuraSecret, id)
				if not ok or isSecretValue(hidden) or hidden ~= false then return false end
			end
		end
		if asked then return true end
	end
	return true
end

-- Which shield an aura from a UNIT_AURA payload is, by the scans' own tests:
-- 1 Lightning, 2 Water, 3 Earth, 0 none, -1 cannot tell (secret)
local function ShieldKind(a)
	if type(a) ~= "table" or isSecretValue(a) then return -1 end
	local id, name = a.spellId, a.name
	if isSecretValue(id) or isSecretValue(name) then return -1 end
	if SPCompat.AuraMatches(name, id, LS_IDS) then return 1 end
	if SPCompat.AuraMatches(name, id, WS_IDS) then return 2 end
	if SPCompat.AuraMatches(name, id, ES_IDS) then return 3 end
	return 0
end

-- May this UNIT_AURA payload have added a shield of kind kindA/kindB, or removed
-- aura instance instA/instB? False only when every entry could be read and none
-- is one of those; a full update (or no payload) always may.
local function PayloadTouches(info, kindA, kindB, instA, instB)
	if type(info) ~= "table" or isSecretValue(info) then return true end
	local full = info.isFullUpdate
	if isSecretValue(full) or full then return true end
	local removed = info.removedAuraInstanceIDs
	if isSecretValue(removed) then return true end   -- test before comparing: a secret cannot be compared
	if removed ~= nil then
		if type(removed) ~= "table" then return true end
		for i = 1, #removed do
			local id = removed[i]
			if isSecretValue(id) or id == instA or id == instB then return true end
		end
	end
	local added = info.addedAuras
	if isSecretValue(added) then return true end
	if added ~= nil then
		if type(added) ~= "table" then return true end
		for i = 1, #added do
			local kind = ShieldKind(added[i])
			if kind == -1 or kind == kindA or kind == kindB then return true end
		end
	end
	return false
end

-- One helpful aura on `unit`, looked up once by the cached family name. Only
-- clients with no readable family name need to try the individual rank IDs.
-- true, instanceID when
-- it is there; true, nil when it is not; false when the answer cannot be trusted
-- (the caller scans instead).
local function LookupAura(unit, ids)
	local a, tried
	local name = SPCompat.AuraFamilyName(ids)
	if name then
		if not auraByName then return false end
		local ok
		ok, a = pcall(auraByName, unit, name, "HELPFUL")
		tried = true
		if not ok or isSecretValue(a) then return false end
	else
		for _, spellID in ipairs(ids) do
			local ok = true
			if unit == "player" and playerAuraByID then
				ok, a = pcall(playerAuraByID, spellID)
				tried = true
			elseif unitAuraByID then
				ok, a = pcall(unitAuraByID, unit, spellID)
				tried = true
			end
			if not ok or isSecretValue(a) then return false end
			-- ID reads are not filtered: a harmful aura is not one the scans saw.
			if type(a) == "table" then
				local helpful = a.isHelpful
				if not isSecretValue(helpful) and helpful == false then a = nil end
			end
			if a ~= nil then break end
		end
	end
	if not tried then return false end
	if a == nil then
		-- WoW: Forever: these lookups answer nothing (no error) for an aura the client
		-- keeps secret, so "not there" holds only for a spell it does not hide, and
		-- never while combat data is restricted (then an empty answer can mean "not
		-- allowed to look": a false FADED at the pull). Asked by spell ID, which the
		-- check accepts, so a client name that differs cannot slip past it.
		if SPCompat and SPCompat.secretsRegime then
			if SPCompat.AurasUnreadable and SPCompat.AurasUnreadable() then return false end
			if not AbsenceKnown(ids) then return false end
		end
		return true, nil
	end
	if isSecretValue(a) or type(a) ~= "table" then return false end
	local inst = a.auraInstanceID
	if isSecretValue(inst) or type(inst) ~= "number" then return false end
	return true, inst
end

-- The buffs on `unit` one by one, as UnitBuff reads them, keeping the aura
-- instance IDs: true, instL, instW, instE (the first of each shield; nil = none).
-- stopAtEarth: stop at the first Earth Shield, as the Earth Shield scan does.
-- false when a read cannot be trusted (the caller takes the old scan).
local function IndexedShieldScan(unit, stopAtEarth)
	if not buffByIndex then return false end
	local instL, instW, instE
	for i = 1, 40 do
		local ok, a = pcall(buffByIndex, unit, i)
		if not ok or isSecretValue(a) then return false end
		if a == nil then break end
		if type(a) ~= "table" then return false end
		local name = a.name
		if isSecretValue(name) then return false end
		if name == nil then break end   -- UnitBuff's first value: the scans end there too
		local kind = ShieldKind(a)
		if kind == -1 then return false end
		if kind > 0 then
			local inst = a.auraInstanceID
			if isSecretValue(inst) or type(inst) ~= "number" then return false end
			if kind == 1 then
				instL = instL or inst
			elseif kind == 2 then
				instW = instW or inst
			else
				instE = instE or inst
				if stopAtEarth then break end
			end
		end
	end
	return true, instL, instW, instE
end

-- Lightning / Water Shield on the player: hasLightning, hasWater, instL, instW, exact
-- (the instance IDs are known). nil while auras cannot be read (keep the old state).
local function ReadPlayerShields()
	local unreadable = SPCompat and SPCompat.AurasUnreadable
	if unreadable and unreadable() then
		UnitBuff("player", 1)   -- the guarded read notes the blocked look, as the scan's first read did
		return nil
	end
	local okL, instL = LookupAura("player", LS_IDS)
	if okL then
		local okW, instW = LookupAura("player", WS_IDS)
		if okW then return instL ~= nil, instW ~= nil, instL, instW, true end
	end
	local ok, scanL, scanW = IndexedShieldScan("player", false)
	if ok then return scanL ~= nil, scanW ~= nil, scanL, scanW, true end

	-- The full scan
	local hasLightningShield = false
	local hasWaterShield = false

	for i = 1, 40 do
		local name, _, _, _, _, _, _, _, _, spellId = UnitBuff("player", i)
		if isSecretValue(name) or isSecretValue(spellId) then return nil end
		if not name then break end

		-- Check by spell ID or name
		if SPCompat.AuraMatches(name, spellId, LS_IDS) then
			hasLightningShield = true
		elseif SPCompat.AuraMatches(name, spellId, WS_IDS) then
			hasWaterShield = true
		end
	end

	-- A blocked read in combat returns nothing, same as "no shield". The flag in
	-- CheckShieldState is only raised BY a blocked read, so the first one of a fight
	-- gets this far: keep the old state instead of calling a shield that's still on faded.
	if unreadable and unreadable() then return nil end
	return hasLightningShield, hasWaterShield, nil, nil, false
end

-- What the last read found: while shieldTracked, shieldInstL / shieldInstW are the
-- aura instances of the shields up (nil = that shield is not), and a payload that
-- touches neither (nor adds a shield) needs no read.
local shieldTracked = false
local shieldInstL, shieldInstW

function SP:UpdateExpiringAlertsState()
	-- Initialize current state without triggering alerts
	self:CheckShieldState(true)
	self:CheckTotemState(true)
	self:CheckWeaponEnchantState(true)
	self:CheckEarthShieldState(nil, true)
end

function SP:CheckShieldState(initializing)
	shieldTracked = false   -- set again below by an exact read
	-- Restricted client (retail rules): state reads return nothing in combat; don't alert on that
	if SPCompat and SPCompat.combatDataSecret then return end
	local sv = ShamanPowerExpiringAlertsDB
	if not sv.enabled or self:IsOff() or not sv.shields or not sv.shields.enabled then return end
	if Quiet() then initializing = true end   -- settling in: take note only

	local hasLightningShield, hasWaterShield, instL, instW, exact = ReadPlayerShields()
	if hasLightningShield == nil then return end
	-- WoW: Forever: unknown is not "gone". A look that ran into a secret changes nothing;
	-- a shield that was on and now reads gone while the game may be hiding it stays as
	-- it was, until a readable look decides (at the latest when restrictions lift).
	if SPCompat and SPCompat.combatDataSecret then return end
	-- (an exact look still vouches for the aura instances, so aura events that touch no
	-- shield need no look meanwhile; restrictions lifting decides)
	if previousState.shields.lightning and not hasLightningShield and not AbsenceKnown(LS_IDS) then
		hasLightningShield = true
	end
	if previousState.shields.water and not hasWaterShield and not AbsenceKnown(WS_IDS) then
		hasWaterShield = true
	end
	-- (3.0.9.26) a shield on you: a held alert, a repeating sound, done. Held or repeated only while NO shield is on
	-- (one shield swapped for the other shows today's alert and nothing more)
	local noShield = not (hasLightningShield or hasWaterShield)
	if not noShield then ShieldBack("LS") end
	local holdLS, holdWS
	if noShield then holdLS, holdWS = "LS", "WS" end

	-- Detect fade
	if not initializing then
		if previousState.shields.lightning and not hasLightningShield and sv.shields.lightning then
			Raise("shield", LS_NAME, ShieldSpells.lightningShield.icon, ElementColors.lightning, nil, nil, holdLS)
		end
		if previousState.shields.water and not hasWaterShield and sv.shields.water then
			Raise("shield", WS_NAME, ShieldSpells.waterShield.icon, ElementColors.water, nil, nil, holdWS)
		end
	end

	previousState.shields.lightning = hasLightningShield
	previousState.shields.water = hasWaterShield
	if exact then shieldInstL, shieldInstW, shieldTracked = instL, instW, true end
end

-- WoW: Forever, in a fight: the game's Cooldown Manager item for Lightning / Water Shield
-- says the moment the shield goes (and comes back): ShamanPower_ShieldCharges' ShieldGoneHooks
-- calls this with which (1 Lightning, 2 Water) and up. The alert fires on "gone" as the
-- readable path would, and the state is kept so the look when restrictions lift says nothing twice.
-- are the shield-gone alerts on (the Cooldown Manager hook is wanted then)
function SP:ExpiringAlertShieldsOn()
	local sv = ShamanPowerExpiringAlertsDB
	return (sv and sv.enabled and sv.shields and sv.shields.enabled and (sv.shields.lightning or sv.shields.water)) and true or false
end
function SP:ExpiringAlertShieldHook(which, up)
	local sv = ShamanPowerExpiringAlertsDB
	local key = (which == 1) and "lightning" or (which == 2) and "water" or nil
	if not key then return end
	if up then
		previousState.shields[key] = true
		ShieldBack("LS")   -- (3.0.9.26) in a fight too: a held alert, a repeating sound, done the moment it is back
		return
	end
	local was = previousState.shields[key]
	previousState.shields[key] = false
	if was == false then return end   -- (already seen down; unknown: the game's removal is the word, it counts)
	if not sv or not sv.enabled or self:IsOff() or not sv.shields or not sv.shields.enabled or not sv.shields[key] then return end
	-- (3.0.9.26) held or repeated only while the other shield isn't on you (a swap shows today's alert alone)
	local other = (key == "lightning") and "water" or "lightning"
	local free = previousState.shields[other] ~= true
	if key == "lightning" then
		Raise("shield", LS_NAME, ShieldSpells.lightningShield.icon, ElementColors.lightning, nil, nil, free and "LS" or nil)
	else
		Raise("shield", WS_NAME, ShieldSpells.waterShield.icon, ElementColors.water, nil, nil, free and "WS" or nil)
	end
end
-- Totem state by addon element (1 Earth, 2 Fire, 3 Water, 4 Air). The core's
-- resolver handles clients that fill slots in cast order; otherwise the fixed
-- slot map applies (WoW slot 1 is Fire, slot 2 is Earth). Sixth value: the slot.
local function ElementTotemInfo(element)
	if ShamanPower.GetElementTotemInfo then return ShamanPower:GetElementTotemInfo(element) end
	local slot = ShamanPower.ElementToSlot[element]
	local haveTotem, totemName, startTime, duration, icon = GetTotemInfo(slot)
	return haveTotem, totemName, startTime, duration, icon, slot
end

-- The picture on a totem's Destroyed / Expired alert: that totem's own icon, from
-- ShamanPower's own record of it (on WoW: Forever in a fight that is the spell you
-- cast, never the slot the game hides). A totem the record does not know shows its
-- element's picture, which both clients have (Totemic Recall's picture, used here
-- before, is not in TBC Anniversary at all: its alerts drew no icon).
local function TotemAlertIcon(icon, element)
	-- (hidden first: nothing is compared until the value is known to be readable)
	if not isSecretValue(icon) and icon ~= nil and icon ~= "" and icon ~= 0 then return icon end
	local icons = ShamanPower.ElementIcons
	return (icons and icons[element]) or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Every way of saying "a totem was destroyed": the alert (and its sound), a line
-- in your own chat window, the big centre text, and (opt-in) the group chat.
-- (3.0.8: each element's own choices, the shared ones until it has its own)
function SP:TotemDestroyedAlert(totemName, elementColor, element, icon)
	if not TotemOpt(element, "destroyed") or self:IsOff() then return end
	local stripped = StripRank(totemName or "")
	local label = stripped ~= "" and stripped or "Totem"
	-- none while settling in; one totem, one of each (chat lines too). A totem the
	-- client gives no name (encrypted on WoW: Forever) counts by its element instead.
	local key = label
	if stripped == "" then key = element end
	if Quiet() or (key ~= nil and not Fresh(key)) then return end
	self:ShowExpiringAlert("totem", label .. " Destroyed!", TotemAlertIcon(icon, element), elementColor, element)
	if TotemOpt(element, "destroyedChat") and DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cff0070ddShamanPower|r: |cffff5050" .. label .. " destroyed.|r")
	end
	if TotemOpt(element, "destroyedCenter") and RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, label .. " destroyed!", DESTROYED_CENTER_COLOR)
	end
	if TotemOpt(element, "destroyedParty") and IsInGroup() then
		local channel = (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT") or (IsInRaid() and "RAID") or "PARTY"
		-- Forever has SendChatMessage only as C_ChatInfo.SendChatMessage, and locks
		-- addon chat in boss fights, M+ and PvP matches: skip the send there (as
		-- Cooldown Announce does) and tell only you that the group was not told
		local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
		local locked = _G.SPK and _G.SPK() == true
		local sent = not locked and send and pcall(send, label .. " destroyed!", channel)
		if not sent and DEFAULT_CHAT_FRAME then
			local why = locked and "the game locks group chat right now, your group was not told."
				or "the group chat message could not be sent."
			DEFAULT_CHAT_FRAME:AddMessage("|cff0070ddShamanPower|r: |cff999999" .. label .. " destroyed: " .. why .. "|r")
		end
	end
	if element == 4 then self:GroundingSay(totemName, icon) end
end

-- (3.0.9.22, Angus on Discord: "Can it announce in /say chat through the add on as well?") Announce Grounding in
-- /say (Air's menu, under When a Totem Is Destroyed): Grounding Totem gone before its time says "Grounding Totem
-- used!" in /say. On WoW: Forever the combat log is closed to addons, so which spell it pulled in can't be told,
-- nor a spell from a hit: only that it went. The game lets addons /say only inside instances; outside them it goes
-- to your group's chat, as Cooldown Announce's Say does (solo: nothing). The send and its chat lock as Tell My
-- Group in Chat above.
local GROUNDING = 8177
local function IsGrounding(totemName, icon)
	local name, _, gIcon = GetSpellInfo(GROUNDING)
	if gIcon ~= nil and not isSecretValue(icon) and icon == gIcon then return true end
	if type(totemName) ~= "string" or isSecretValue(totemName) or type(name) ~= "string" then return false end
	local s = StripRank(totemName)
	return s ~= "" and (s == StripRank(name) or s == ShamanPower:CanonicalTotemName(name, GROUNDING))
end
local function InInstance()
	local ok, inside = pcall(IsInInstance)
	return ok and not isSecretValue(inside) and inside == true
end
function SP:GroundingSay(totemName, icon)
	local sv = ShamanPowerExpiringAlertsDB
	if not (sv and type(sv.totems) == "table" and sv.totems.groundingSay == true) then return end
	if not IsGrounding(totemName, icon) then return end
	local channel = InInstance() and "SAY"
		or (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT") or (IsInRaid() and "RAID") or (IsInGroup() and "PARTY") or nil
	if not channel then return end
	local stripped = StripRank(type(totemName) == "string" and not isSecretValue(totemName) and totemName or "")
	local label = stripped ~= "" and stripped or GetSpellInfo(GROUNDING) or "Grounding Totem"
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	local locked = _G.SPK and _G.SPK() == true
	local sent = not locked and send and pcall(send, label .. " used!", channel)
	if not sent and DEFAULT_CHAT_FRAME then
		local why = locked and "the game locks chat right now, nobody was told." or "the chat message could not be sent."
		DEFAULT_CHAT_FRAME:AddMessage("|cff0070ddShamanPower|r: |cff999999" .. label .. " used: " .. why .. "|r")
	end
end

-- WoW: Forever: your own right-click destroy (ShamanPower's opt-in one on the totem
-- bar, or Blizzard's totem frame) empties a slot on purpose, so it is not "destroyed"
-- either. The core's DestroyTotem post-hook notes which slot, and when
-- (ShamanPower._totemDismissedAt).
local function DestroyedByPlayer(slot)
	local dismissed = ShamanPower._totemDismissedAt
	local at = slot and dismissed and dismissed[slot]
	return at ~= nil and GetTime() - at < 2
end

-- The repeat key of a totem's "Expired" alert: its text, or for a totem the client
-- gives no name, its element (4 + element: never the same key as a "destroyed" one)
local function ExpiredKey(name, element, text)
	if type(name) == "string" and not isSecretValue(name) and StripRank(name) ~= "" then return text end
	return 4 + element
end

-- While the game hides totem data (combat on WoW: Forever), CheckTotemState stands
-- down; the core's own totem record still sees a slot empty with no cast, recall or
-- death behind it, and says why (ShamanPower.lua ShadowTotemSlotUpdate).
function SP:OnShadowTotemGone(element, entry, why)
	local sv = ShamanPowerExpiringAlertsDB
	if not (sv and sv.enabled and not self:IsOff() and sv.totems and sv.totems.enabled) then return end
	local info = TotemElements[element]
	local elementKey = info and info.name and ELEMENT_KEY[element]
	if elementKey and sv.totems[elementKey] == false then return end
	local color = info and info.color or WHITE
	if why == "destroyed" then
		-- the core cannot tell your own right-click destroy from an enemy's
		if not DestroyedByPlayer(entry.slot) then self:TotemDestroyedAlert(entry.name, color, element, entry.icon) end
	elseif why == "expired" and TotemOpt(element, "expired") then
		local text = StripRank(entry.name or "Totem") .. " Expired"
		Raise("totem", text, TotemAlertIcon(entry.icon, element), color, ExpiredKey(entry.name, element, text), element)
	end
	if previousState.totems[element] then previousState.totems[element].active = false end
end

-- WoW: Forever, out of combat: Totemic Recall empties every slot on purpose, and its
-- cast event can land either side of the slot updates. So the verdict waits one bind
-- window (as the core's in-combat path does); a recall, your own destroy, your death,
-- or a totem of that element standing again by then (a totem set re-filling the
-- slots) is not "destroyed".
local deferDestroyed = (SPCompat.FOREVER)
local DESTROYED_BIND_WINDOW = 0.5
local function ConfirmDestroyed(element, slot, totemName, elementColor, icon)
	local recallAt = ShamanPower._totemRecallAt
	if recallAt and GetTime() - recallAt < 2 then return end
	if DestroyedByPlayer(slot) then return end
	if UnitIsDeadOrGhost("player") then return end
	local hits = SPCompat and SPCompat.secretHits
	local seen = hits and hits.totem
	if ElementTotemInfo(element) then return end
	-- that look ran into a secret slot: whether a totem stands there again is not known
	if hits and hits.totem ~= seen then return end
	if previousState.totems[element] then previousState.totems[element].active = false end
	SP:TotemDestroyedAlert(totemName, elementColor, element, icon)
end
-- The verdicts waiting out the window, per element and first in first out (a
-- totem can be replaced and destroyed again inside it): reused arrays, answered
-- by one callback per element, so no closure is made per destroyed totem.
local pendingSlot, pendingName, pendingColor, pendingIcon, pendingHead, pendingTail = {}, {}, {}, {}, {}, {}
local confirmCallbacks = {}
for element = 1, 4 do
	pendingSlot[element], pendingName[element], pendingColor[element], pendingIcon[element] = {}, {}, {}, {}
	pendingHead[element], pendingTail[element] = 1, 0
	confirmCallbacks[element] = function()
		local h = pendingHead[element]
		if h > pendingTail[element] then return end
		local slots, names, colors, icons = pendingSlot[element], pendingName[element], pendingColor[element], pendingIcon[element]
		local slot, totemName, elementColor, icon = slots[h], names[h], colors[h], icons[h]
		slots[h], names[h], colors[h], icons[h] = nil, nil, nil, nil
		if h >= pendingTail[element] then
			pendingHead[element], pendingTail[element] = 1, 0
		else
			pendingHead[element] = h + 1
		end
		ConfirmDestroyed(element, slot, totemName, elementColor, icon)
	end
end
local function QueueDestroyedVerdict(element, slot, totemName, elementColor, icon)
	local t = pendingTail[element] + 1
	pendingTail[element] = t
	pendingSlot[element][t], pendingName[element][t], pendingColor[element][t] = slot, totemName, elementColor
	pendingIcon[element][t] = icon
	C_Timer.After(DESTROYED_BIND_WINDOW, confirmCallbacks[element])
end

function SP:CheckTotemState(initializing)
	-- Restricted client (retail rules): state reads return nothing in combat; don't alert on that
	if SPCompat and SPCompat.combatDataSecret then return end
	-- The core serves totems from its shadow model whenever a restriction is on (its
	-- totemsSecretNow), and its OnShadowTotemGone announces those; the flag above is
	-- only raised by a secret read, which the shadow model never makes. Stand down on
	-- the same test, or one totem gets two "destroyed" alerts.
	if SPCompat and SPCompat.AnyRestrictionActive and SPCompat.AnyRestrictionActive() then return end
	local sv = ShamanPowerExpiringAlertsDB
	if not sv.enabled or self:IsOff() or not sv.totems or not sv.totems.enabled then return end
	if Quiet() then initializing = true end   -- settling in: take note only

	for element = 1, 4 do
		local haveTotem, totemName, startTime, duration, totemIcon, slot = ElementTotemInfo(element)
		-- WoW: Forever: a look that ran into a secret slot tells nothing: stop, keep what is known
		if isSecretValue(haveTotem) or (SPCompat and SPCompat.combatDataSecret) then
			-- not known: the totems that stood go to the deferred verdict, which asks the
			-- core's record once the restriction is up and drops them while still secret
			if deferDestroyed and not initializing then
				for e = element, 4 do
					local p = previousState.totems[e]
					if p.active and sv.totems[ELEMENT_KEY[e] or "totem"] ~= false
						and not (p.duration > 0 and GetTime() - p.startTime >= p.duration - 0.5) then
						QueueDestroyedVerdict(e, p.slot, p.name, TotemElements[e] and TotemElements[e].color or WHITE, p.icon)
					end
				end
			end
			return
		end

		local prev = previousState.totems[element]
		local wasActive = prev.active
		local prevName = prev.name
		local prevSlot = prev.slot
		local prevStart = prev.startTime
		local prevDuration = prev.duration
		local prevIcon = prev.icon

		if not initializing and wasActive and not haveTotem then
			-- Totem is gone - determine if destroyed or expired
			local elementColor = TotemElements[element] and TotemElements[element].color or WHITE

			-- Check element-specific toggle
			if sv.totems[ELEMENT_KEY[element] or "totem"] ~= false then
				local elapsed = GetTime() - prevStart
				local isExpired = prevDuration > 0 and elapsed >= (prevDuration - 0.5)

				if isExpired then
					-- Totem expired naturally
					if TotemOpt(element, "expired") then
						local text = StripRank(prevName) .. " Expired"
						Raise("totem", text, TotemAlertIcon(prevIcon, element), elementColor, ExpiredKey(prevName, element, text), element)
					end
				elseif deferDestroyed then
					-- Totem was destroyed, unless a recall, your own destroy or death says otherwise (above)
					QueueDestroyedVerdict(element, prevSlot, prevName, elementColor, prevIcon)
				else
					-- Totem was destroyed
					self:TotemDestroyedAlert(prevName, elementColor, element, prevIcon)
				end
			end
		end

		-- Update state
		prev.active = haveTotem
		prev.name = totemName
		prev.startTime = startTime
		prev.duration = duration
		prev.slot = slot
		prev.icon = totemIcon   -- the totem's own picture, for its alert when it goes
	end
end

local mainlineWeaponChecks = SPCompat.FOREVER
local weaponExpiryTimer, weaponExpiryAt

local function CancelWeaponExpiry()
	if weaponExpiryTimer then weaponExpiryTimer:Cancel() weaponExpiryTimer = nil end
	weaponExpiryAt = nil
end

local function WeaponExpiryReached()
	weaponExpiryTimer, weaponExpiryAt = nil, nil
	SP:CheckWeaponEnchantState(false)
end

-- Read the native list: the compatibility tuple turns failed reads into false.
-- Unknown/secret data must preserve the previous state, not announce a fade.
local function ReadMainlineWeaponEnchant(inventorySlot, weaponSlot)
	local link = _G.GetInventoryItemLink("player", inventorySlot)
	if isSecretValue(link) then return end
	local enchants = _G.C_Item.GetWeaponEnchantInfo(weaponSlot)
	if isSecretValue(enchants) or type(enchants) ~= "table" then return end
	local active, timeLeft = false, nil
	for _, enchant in pairs(enchants) do
		if isSecretValue(enchant) or type(enchant) ~= "table" then return end
		local hasEnchant = enchant.hasEnchant
		if isSecretValue(hasEnchant) or type(hasEnchant) ~= "boolean" then return end
		if hasEnchant then
			active = true
			local remaining = enchant.timeLeft
			if not isSecretValue(remaining) and type(remaining) == "number" and remaining > 0 then
				if not timeLeft or remaining < timeLeft then timeLeft = remaining end
			end
		end
	end
	return link ~= nil, active, timeLeft
end

function SP:CheckWeaponEnchantState(initializing)
	-- Weapon enchants are not hidden in combat the way buffs are (the cooldown
	-- bar reads them every update mid-fight), so imbue alerts keep working there.
	local sv = ShamanPowerExpiringAlertsDB
	-- ShamanPower switched off: no alert and no expiry timer (switching on takes a fresh baseline)
	if self:IsOff() then return end
	if not sv.enabled or not sv.weaponImbues or not sv.weaponImbues.enabled then
		-- Settings can flip without an update callback. Keep the event-driven
		-- baseline/deadline while disabled, but never emit an expiration alert.
		initializing = true
	end
	if Quiet() then initializing = true end   -- settling in: take note only (the deadline still runs)

	-- Check if weapons are equipped (nil if no weapon in slot)
	-- Slot 16 = MainHandSlot, Slot 17 = SecondaryHandSlot (off-hand)
	local hasMainHandWeapon, hasOffHandWeapon, hasMainHandEnchant, hasOffHandEnchant
	local mainTimeLeft, offTimeLeft
	if mainlineWeaponChecks then
		local slots = _G.Enum and _G.Enum.WeaponSlot
		if not (slots and _G.C_Item and _G.C_Item.GetWeaponEnchantInfo) then return end
		local mainOK, offOK
		mainOK, hasMainHandWeapon, hasMainHandEnchant, mainTimeLeft =
			pcall(ReadMainlineWeaponEnchant, 16, slots.MainHand)
		offOK, hasOffHandWeapon, hasOffHandEnchant, offTimeLeft =
			pcall(ReadMainlineWeaponEnchant, 17, slots.OffHand)
		if not mainOK or not offOK or hasMainHandWeapon == nil or hasOffHandWeapon == nil then return end
	else
		hasMainHandWeapon = GetInventoryItemLink("player", 16) ~= nil
		hasOffHandWeapon = GetInventoryItemLink("player", 17) ~= nil
		-- Classic tuple: hasMain, mainExp, mainCharges, mainID, hasOff, offExp, offCharges, offID.
		local main, mainExp, _, _, off, offExp = GetWeaponEnchantInfo()
		hasMainHandEnchant, hasOffHandEnchant = main, off
		-- milliseconds left, the same unit the Mainline list reports
		if type(mainExp) == "number" and mainExp > 0 then mainTimeLeft = mainExp end
		if type(offExp) == "number" and offExp > 0 then offTimeLeft = offExp end
	end

	-- Convert to explicit booleans (API may return 1/nil instead of true/false)
	local mainHandEnchanted = hasMainHandWeapon and hasMainHandEnchant and true or false
	local offHandEnchanted = hasOffHandWeapon and hasOffHandEnchant and true or false

	-- Get previous states (default to false if nil)
	local prevMainHand = previousState.weaponEnchants.mainHand and true or false
	local prevOffHand = previousState.weaponEnchants.offHand and true or false

	if not initializing then
		-- Main hand: was enchanted, now not enchanted, and still has weapon
		if prevMainHand and not mainHandEnchanted and hasMainHandWeapon and sv.weaponImbues.mainHand then
			Raise("imbue", "Weapon Imbue (MH)", WeaponImbues.windfury.icon, ImbueAlertColor(sv), nil, "mh")
		end

		-- Off hand: was enchanted, now not enchanted, and still has weapon
		if prevOffHand and not offHandEnchanted and hasOffHandWeapon and sv.weaponImbues.offHand then
			Raise("imbue", "Weapon Imbue (OH)", WeaponImbues.flametongue.icon, ImbueAlertColor(sv), nil, "oh")
		end
	end

	-- Store as explicit booleans
	previousState.weaponEnchants.mainHand = mainHandEnchanted
	previousState.weaponEnchants.offHand = offHandEnchanted
	local delay = mainHandEnchanted and mainTimeLeft or nil
	if offHandEnchanted and offTimeLeft and (not delay or offTimeLeft < delay) then delay = offTimeLeft end
	-- One cancellable deadline, no idle polling. The callback confirms actual
	-- absence; an elapsed prediction by itself never triggers an alert.
	-- A re-read that lands on the same deadline (a bag change, another imbue event)
	-- keeps the running timer instead of making a new one; the kept one fires at
	-- most one frame late, or up to half a second early (that check finds the imbue
	-- still on and sets a timer for the rest).
	if delay then
		local at = GetTime() + delay / 1000
		if not (weaponExpiryTimer and weaponExpiryAt and at >= weaponExpiryAt - 0.02 and at - weaponExpiryAt < 0.5) then
			CancelWeaponExpiry()
			weaponExpiryTimer, weaponExpiryAt = _G.C_Timer.NewTimer(delay / 1000, WeaponExpiryReached), at
		end
	else
		CancelWeaponExpiry()
	end
end

-- ----------------------------------------------------------------------------
-- Earth Shield carrier
-- ----------------------------------------------------------------------------
-- The unit tokens the carrier can be seen through (group, target, focus; never
-- nameplates or pets), made once.
local ES_UNITS = { "player", "target", "focus" }
for i = 1, 4 do ES_UNITS[#ES_UNITS + 1] = "party" .. i end
local RAID_UNITS = {}
for i = 1, 40 do RAID_UNITS[i] = "raid" .. i; ES_UNITS[#ES_UNITS + 1] = RAID_UNITS[i] end
local ES_TOKENS = {}
for _, u in ipairs(ES_UNITS) do ES_TOKENS[u] = true end
local ES_SEARCH = { "player", "target", "focus", "party1", "party2", "party3", "party4" }

-- The player your Earth Shield is actually on (cast tracking), else the assigned
-- target, else the last name we saw: the core clears its tracking on the same
-- UNIT_AURA that tells us the shield fell off, so the name must survive that moment.
-- Without a realm, and cached until the source name changes (no string per call).
local cachedESSource, cachedESName
local function CarrierName()
	local esTarget = ShamanPower.esTrackedTarget
		or (ShamanPower_EarthShieldAssignments and ShamanPower_EarthShieldAssignments[SP.player])
		or previousState.earthShieldTarget
	if not esTarget then return nil end
	if esTarget ~= cachedESSource then
		cachedESSource, cachedESName = esTarget, esTarget:match("^[^%-]+") or esTarget
	end
	return cachedESName
end

local function IsEarthShieldUnit(unit)
	local name = CarrierName()
	if not name or not unit or not UnitExists(unit) then return false end
	return UnitName(unit) == name
end

-- Which watched tokens show the carrier, kept instead of reading every token's
-- name on each of a raid's aura events (a new string for most raid members, and on
-- WoW: Forever a joined "First Surname"). It changes only with the roster, the
-- target, the focus, a name that arrives late, or the carrier: those mark it stale
-- (the watch below listens for them). All keys exist from the start.
local esCarrierTok, esTokStale = {}, {}
local esTokFor              -- the carrier name the map was built for
local esTokDirty = true     -- rebuild every token before the next use
local esAnyStale = false
-- Earth Shield's aura instance per token as last read (a number, false = none, -1 =
-- none seen but kept as on, below), valid while esInstGen[token] == esGen; raising
-- esGen forgets them all.
local esInstTok, esInstGen, esGen = {}, {}, 1
local esInstFor             -- the carrier those instances belong to
for _, u in ipairs(ES_UNITS) do
	esCarrierTok[u], esTokStale[u], esInstTok[u], esInstGen[u] = false, false, false, 0
end

local function TokenShowsCarrier(u, name)
	if not UnitExists(u) then return false end
	local n = UnitName(u)
	return not isSecretValue(n) and n == name
end

-- A token that still shows the same carrier keeps what is known about it; one that
-- changes (either way) forgets it; a different carrier forgets everything.
local function RefreshCarrierTokens(name)
	if name ~= esTokFor then esGen = esGen + 1 end
	local all = esTokDirty or name ~= esTokFor
	for i = 1, #ES_UNITS do
		local u = ES_UNITS[i]
		if all or esTokStale[u] then
			local shows = TokenShowsCarrier(u, name)
			if shows ~= esCarrierTok[u] then esCarrierTok[u], esInstGen[u] = shows, 0 end
			esTokStale[u] = false
		end
	end
	esTokFor, esTokDirty, esAnyStale = name, false, false
end

-- Earth Shield (any rank, anyone's) on `u`: hasES, instanceID, exact
local function ReadEarthShield(u)
	local unreadable = SPCompat and SPCompat.AurasUnreadable
	if unreadable and unreadable() then
		UnitBuff(u, 1)   -- as the scan's first read: the guard notes it and answers nothing
		return nil, nil, false   -- not allowed to look: unknown, not "gone"
	end
	local ok, inst = LookupAura(u, ES_IDS)
	if ok then return inst ~= nil, inst, true end
	local okScan, _, _, scanE = IndexedShieldScan(u, true)
	if okScan then return scanE ~= nil, scanE, true end
	for i = 1, 40 do
		local name, _, _, _, _, _, _, _, _, spellId = UnitBuff(u, i)
		if isSecretValue(name) or isSecretValue(spellId) then return nil, nil, false end
		if not name then break end
		if SPCompat.AuraMatches(name, spellId, ES_IDS) then return true, nil, false end
	end
	-- a look blocked part way through (WoW: Forever) vouches for nothing
	if unreadable and unreadable() then return nil, nil, false end
	return false, nil, false
end

local esAlertFor, esAlertText
local function EarthShieldAlertName(esTarget)
	if isSecretValue(esTarget) then return ES_NAME end
	if esTarget ~= esAlertFor then esAlertFor, esAlertText = esTarget, ES_NAME .. " (" .. esTarget .. ")" end
	return esAlertText
end

-- info: the UNIT_AURA payload when an aura event asks (nil = look regardless)
function SP:CheckEarthShieldState(unit, initializing, info)
	if Quiet() then initializing = true end   -- settling in: take note only
	-- a fresh baseline (login, switching ShamanPower back on) forgets what was known
	-- about every token, or a stale "no change" could skip the read that sees a fade
	if initializing then esGen = esGen + 1 end
	if SPCompat and SPCompat.combatDataSecret then esGen = esGen + 1 return end
	local sv = ShamanPowerExpiringAlertsDB
	if not sv.enabled or self:IsOff() or not sv.shields or not sv.shields.enabled or not sv.shields.earthShield then
		esGen = esGen + 1   -- not watching now: what is known about the tokens goes stale
		return
	end

	local esTarget = CarrierName()
	if not esTarget then return end
	if esTarget ~= esInstFor then esInstFor, esGen = esTarget, esGen + 1 end

	-- Check if ES is still on the target
	local targetUnit = nil

	-- The event handler passes the unit that changed (the carrier map vouches for it);
	-- otherwise find them in the group
	if unit and esCarrierTok[unit] and esTokFor == esTarget and not esTokDirty and not esTokStale[unit] then
		targetUnit = unit
	elseif unit and UnitExists(unit) and UnitName(unit) == esTarget then
		targetUnit = unit
	else
		for i = 1, #ES_SEARCH do
			local u = ES_SEARCH[i]
			if UnitExists(u) and UnitName(u) == esTarget then
				targetUnit = u
				break
			end
		end
		if not targetUnit and IsInRaid() then
			for i = 1, 40 do
				local u = RAID_UNITS[i]
				if UnitExists(u) and UnitName(u) == esTarget then
					targetUnit = u
					break
				end
			end
		end
	end
	-- Nobody we can see carries that name: keep the last known state rather than
	-- reporting a shield we simply cannot observe as expired
	if not targetUnit then return end

	-- This aura change adds no Earth Shield and removes none known on this token, and
	-- what is known agrees with the last answer: a read would say the same
	if info ~= nil and not initializing and esInstGen[targetUnit] == esGen
		and (esInstTok[targetUnit] ~= false) == (previousState.earthShieldActive and true or false)
		and not PayloadTouches(info, 3, nil, esInstTok[targetUnit], nil) then
		previousState.earthShieldTarget = esTarget
		return
	end

	local hasES, inst, exact = ReadEarthShield(targetUnit)
	-- WoW: Forever: the look ran into a secret: not known, nothing changes
	if hasES == nil or (SPCompat and SPCompat.combatDataSecret) then
		if esInstGen[targetUnit] ~= nil then esInstGen[targetUnit] = 0 end
		return
	end
	-- It was on and now reads gone while the game may be hiding it: kept as on until a
	-- readable look decides (restrictions lifting). An exact look is kept as -1 (none
	-- seen, kept as on): it agrees with "on" above and matches no removal, so aura
	-- events that touch no Earth Shield need no look meanwhile.
	if not hasES and previousState.earthShieldActive and not AbsenceKnown(ES_IDS) then
		previousState.earthShieldTarget = esTarget
		if esInstGen[targetUnit] ~= nil then
			if exact then
				esInstTok[targetUnit], esInstGen[targetUnit] = -1, esGen
			else
				esInstGen[targetUnit] = 0
			end
		end
		return
	end

	if hasES then ShieldBack("ES") end   -- (3.0.9.26) your Earth Shield on someone again: a held alert, a repeating sound, done
	if not initializing then
		if previousState.earthShieldActive and not hasES then
			Raise("earthshield", EarthShieldAlertName(esTarget), ShieldSpells.earthShield.icon, ElementColors.earth, nil, nil, "ES")
		end
	end

	previousState.earthShieldActive = hasES
	previousState.earthShieldTarget = esTarget
	if esInstGen[targetUnit] ~= nil then
		if exact then
			esInstTok[targetUnit], esInstGen[targetUnit] = inst or false, esGen
		else
			esInstGen[targetUnit] = 0
		end
	end
end

-- The Earth Shield watch's frames: aura changes on the watched tokens, and what
-- makes the carrier map stale
local function OnEarthShieldWatchEvent(_, event, unit, info)
	if event == "UNIT_AURA" then
		if type(unit) ~= "string" or isSecretValue(unit) or not ES_TOKENS[unit] then return end
		local name = CarrierName()
		if not name then return end
		-- a full update can mean the token shows someone else now (a new target whose
		-- aura event comes before its change event): look at that one token again
		local full = type(info) ~= "table" or isSecretValue(info) or info.isFullUpdate
		if isSecretValue(full) or full then esTokStale[unit], esAnyStale = true, true end
		if esTokDirty or esAnyStale or name ~= esTokFor then RefreshCarrierTokens(name) end
		if esCarrierTok[unit] then
			SP:CheckEarthShieldState(unit, false, info)
		end
	elseif event == "UNIT_NAME_UPDATE" then
		if type(unit) == "string" and not isSecretValue(unit) and ES_TOKENS[unit] then
			esTokStale[unit], esAnyStale = true, true
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		esTokStale.target, esAnyStale = true, true
	elseif event == "PLAYER_FOCUS_CHANGED" then
		esTokStale.focus, esAnyStale = true, true
	else   -- GROUP_ROSTER_UPDATE: the group tokens can all change hands
		esTokDirty = true
		-- The carrier may have moved to a token whose aura event (a fade among them)
		-- came before this one, when the map did not know that token yet: rebuild it
		-- now and read once on a token that newly shows the carrier. Tokens already
		-- known are not read again.
		local name = CarrierName()
		if name then
			RefreshCarrierTokens(name)
			for i = 1, #ES_UNITS do
				local u = ES_UNITS[i]
				if esCarrierTok[u] and esInstGen[u] ~= esGen then
					SP:CheckEarthShieldState(u, false)
					break
				end
			end
		end
	end
end

-- ============================================================================
-- Event Handling
-- ============================================================================

function SP:SetupExpiringAlertsEvents()
	if self.expiringAlertsEventsSetup then return end
	self.expiringAlertsEventsSetup = true

	local eventFrame = CreateFrame("Frame", "ShamanPowerExpiringAlertsEventFrame", UIParent)
	if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(eventFrame, "Expiring Alerts") end
	-- Your own buffs only (shields): the game filters, so the other 39 raid members'
	-- aura changes never reach this handler. Earth Shield's carrier has its own frame below.
	if eventFrame.RegisterUnitEvent then
		eventFrame:RegisterUnitEvent("UNIT_AURA", "player")
	else
		eventFrame:RegisterEvent("UNIT_AURA")
	end
	eventFrame:RegisterEvent("SPELLS_CHANGED")
	eventFrame:RegisterEvent("PLAYER_TOTEM_UPDATE")
	eventFrame:RegisterEvent("UNIT_INVENTORY_CHANGED")
	-- imbues applied, replaced or gone (Anniversary's own buff frame relies on it too)
	pcall(eventFrame.RegisterEvent, eventFrame, "WEAPON_ENCHANT_CHANGED")
	if mainlineWeaponChecks then
		eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	end
	eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	eventFrame:RegisterEvent("PLAYER_LOGOUT")          -- the imbue timer goes before the UI does

	-- Throttle updates
	local lastAuraUpdate = 0
	local pendingAuraUpdate = false

	local function DoAuraUpdate()
		pendingAuraUpdate = false
		SP:CheckShieldState(false)
	end

	local function RequestAuraUpdate()
		local now = GetTime()
		if now - lastAuraUpdate >= 0.1 then
			lastAuraUpdate = now
			DoAuraUpdate()
		elseif not pendingAuraUpdate then
			pendingAuraUpdate = true
			C_Timer.After(0.1, DoAuraUpdate)
		end
	end

	-- Earth Shield's carrier is another player. Only a shaman who knows Earth Shield
	-- listens to other units' aura changes at all, and then only for the tokens the
	-- check can match (group, target, focus; never nameplates or pets). The game
	-- filters them: RegisterUnitEvent takes two units per frame, so the tokens are
	-- spread over small frames and no other unit's aura change wakes this. Frame 1
	-- also hears what re-points the tokens (roster, target, focus); every frame hears
	-- its own tokens' late names.
	local esFrames = {}
	local function knowsEarthShield()
		if SP.ESTrackerUnavailable then return false end
		-- the same check the rest of the addon uses (ES button, options)
		if SP.HasEarthShield then return SP:HasEarthShield() and true or false end
		return IsSpellKnown and (IsSpellKnown(974) or IsSpellKnown(32593) or IsSpellKnown(32594)) or false
	end
	local esWatching = false
	local function refreshESWatch()
		local want = not SP:IsOff() and knowsEarthShield()
		if want and not esWatching then
			esTokDirty = true   -- tokens may have changed hands while nobody listened
			for i = 1, math.ceil(#ES_UNITS / 2) do
				local f = esFrames[i]
				if not f then
					f = CreateFrame("Frame")
					f:SetScript("OnEvent", OnEarthShieldWatchEvent)
					if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(f, "Expiring Alerts (Earth Shield)") end
					esFrames[i] = f
				end
				local a, b = ES_UNITS[2 * i - 1], ES_UNITS[2 * i]
				if f.RegisterUnitEvent then
					if b then
						f:RegisterUnitEvent("UNIT_AURA", a, b)
						f:RegisterUnitEvent("UNIT_NAME_UPDATE", a, b)
					else
						f:RegisterUnitEvent("UNIT_AURA", a)
						f:RegisterUnitEvent("UNIT_NAME_UPDATE", a)
					end
				elseif i == 1 then
					f:RegisterEvent("UNIT_AURA")   -- no unit filters on this client: one frame hears all (the handler checks the unit)
					f:RegisterEvent("UNIT_NAME_UPDATE")
				end
			end
			local f1 = esFrames[1]
			f1:RegisterEvent("GROUP_ROSTER_UPDATE")
			f1:RegisterEvent("PLAYER_TARGET_CHANGED")
			pcall(f1.RegisterEvent, f1, "PLAYER_FOCUS_CHANGED")
		elseif not want and esWatching then
			for i = 1, #esFrames do
				esFrames[i]:UnregisterEvent("UNIT_AURA")
				esFrames[i]:UnregisterEvent("UNIT_NAME_UPDATE")
			end
			local f1 = esFrames[1]
			if f1 then
				f1:UnregisterEvent("GROUP_ROSTER_UPDATE")
				f1:UnregisterEvent("PLAYER_TARGET_CHANGED")
				pcall(f1.UnregisterEvent, f1, "PLAYER_FOCUS_CHANGED")
			end
			esTokDirty = true   -- nobody keeps the map now
		end
		esWatching = want
	end
	refreshESWatch()

	local weaponCheckPending = false
	local function CheckWeaponsAfterCast()
		if not weaponCheckPending then return end
		weaponCheckPending = false
		SP:CheckWeaponEnchantState(false)
	end
	-- Is this spell a weapon imbue? Answered by name (as before) once per spell ID
	-- and kept, instead of a name lookup and a pass over the imbues on every cast.
	local imbueNames = {}
	for _, imbue in pairs(WeaponImbues) do imbueNames[imbue.name] = true end
	local imbueCast = {}   -- [spellID] = true / false

	eventFrame:SetScript("OnEvent", function(_, event, unit, arg2, arg3)
		-- ShamanPower switched off: nothing to watch (logout still tidies up)
		if event ~= "PLAYER_LOGOUT" and SP:IsOff() then
			shieldTracked = false   -- changes go unseen now; the next look reads
			return
		end
		if event == "UNIT_AURA" then
			if unit == "player" then
				-- arg2 is the aura payload: only a shield coming or going needs a look
				if not shieldTracked or PayloadTouches(arg2, 1, 2, shieldInstL, shieldInstW) then
					RequestAuraUpdate()
				end
			end
			-- The Earth Shield watch hears every token the carrier can be, the player
			-- included; this frame answers for it only while that watch is off.
			if not esWatching and IsEarthShieldUnit(unit) then
				SP:CheckEarthShieldState(unit, false, arg2)
			end
		elseif event == "PLAYER_TOTEM_UPDATE" then
			SP:CheckTotemState(false)
		elseif event == "UNIT_INVENTORY_CHANGED" then
			if (not mainlineWeaponChecks or not isSecretValue(unit)) and unit == "player" then
				SP:CheckWeaponEnchantState(false)
			end
		elseif event == "WEAPON_ENCHANT_CHANGED" then
			SP:CheckWeaponEnchantState(false)
		elseif mainlineWeaponChecks and event == "UNIT_SPELLCAST_SUCCEEDED" then
			local spellID = arg3
			if not isSecretValue(unit) and unit == "player" and not isSecretValue(spellID)
				and type(spellID) == "number" and not weaponCheckPending
				and _G.C_Spell and _G.C_Spell.GetSpellName then
				local isImbue = imbueCast[spellID]
				if isImbue == nil then
					local ok, name = pcall(_G.C_Spell.GetSpellName, spellID)
					if ok and not isSecretValue(name) and type(name) == "string" then
						isImbue = imbueNames[name] or false
						imbueCast[spellID] = isImbue
					end
				end
				if isImbue then
					-- Cast success can arrive before the enchant list changes.
					weaponCheckPending = true
					_G.C_Timer.After(0, CheckWeaponsAfterCast)
				end
			end
		elseif event == "SPELLS_CHANGED" then
			refreshESWatch()
		elseif event == "PLAYER_ENTERING_WORLD" then
			esTokDirty = true   -- a new zone: the tokens may show someone else
			refreshESWatch()
			SP:UpdateExpiringAlertsState()
		elseif event == "PLAYER_LOGOUT" then
			CancelWeaponExpiry()
			weaponCheckPending = false
		end
	end)

	self.expiringAlertsEventFrame = eventFrame

	-- Enable ShamanPower switched (out of combat): off drops the Earth Shield watch,
	-- the imbue timer and any alert still on screen; on takes a fresh baseline, so
	-- nothing that changed while off is announced.
	SP:OnOnOff(function(off)
		refreshESWatch()
		if off then
			CancelWeaponExpiry()
			ClearAlertQueue(SP.alertQueue)
			for i = #SP.activeAlerts, 1, -1 do
				SP:ReleaseAlertFrame(SP.activeAlerts[i])
				SP.activeAlerts[i] = nil
			end
			SP:ExpiringAlertHoldsCheck()   -- (3.0.9.26) and any repeating shield sound
		else
			SP:UpdateExpiringAlertsState()
		end
	end)
	-- (3.0.9.26) the module or a shield's alert switched on or off (every such switch sets the shield sounds up again:
	-- the page, the setup tour, /spalerts toggle, an alert's icon, Reset This Page): a held alert or a repeating sound
	-- that no longer applies stops
	if SP.UpdateShieldSounds then
		hooksecurefunc(SP, "UpdateShieldSounds", function() SP:ExpiringAlertHoldsCheck() end)
	end

	-- Weapon imbues on every client: the events above plus one timer at the
	-- imbue's expiry (CheckWeaponEnchantState), nothing polled while idle.

	-- Combat hides aura reads, so a shield that fell off during a fight goes
	-- unnoticed until the next buff change, which may be minutes away. Re-check
	-- the moment restrictions lift and report it then.
	if SPCompat and SPCompat.OnUnrestricted then
		SPCompat.OnUnrestricted(function()
			SP:CheckShieldState(false)
			-- the tank's Earth Shield, when it was on: decided now too, not at their next aura change
			if previousState.earthShieldActive then SP:CheckEarthShieldState(nil, false) end
			-- Re-baseline silently after secret totem slots become readable, so a
			-- later totem event cannot announce a stale in-combat expiration.
			SP:CheckTotemState(true)
			if mainlineWeaponChecks then SP:CheckWeaponEnchantState(false) end
		end)
	end
end

-- ============================================================================
-- Public API Functions
-- ============================================================================

function SP:ExpiringAlertsUpdate()
	self:UpdateExpiringAlertsState()
end

-- Put Your Usual Totem Back's text line (Totem Bar > Effects > Also Show a Text Alert,
-- ShamanPowerUsualTotem.lua): Test Alerts plays one too while it is on (3.0.8, A16 Q9)
function SP:ExpiringAlertsTestHasReminder()
	local o = self.opt
	return o ~= nil and o.usualTotemReminder == true and o.usualTotemAlert == true
end
local function ReminderTestLine()
	local names = SP.TotemNames and SP.TotemNames[4]
	if SP.GetTotemSpell and type(names) == "table" then
		for i in pairs(names) do
			if SP:GetTotemSpell(4, i) == 8512 then
				return "Put " .. SP:GetTotemName(4, i) .. " back", SP:GetTotemIcon(4, i)
			end
		end
	end
	return "Put " .. SPCompat.SpellLabel(8512, "Windfury Totem") .. " back", "Interface\\Icons\\Spell_Nature_Windfury"
end

function SP:ExpiringAlertsTest()
	-- Show test alerts for each type (each with its own sound: Earth's, Main Hand's)
	self:ShowExpiringAlert("shield", LS_NAME, ShieldSpells.lightningShield.icon, ElementColors.lightning)
	C_Timer.After(0.5, function()
		SP:ShowExpiringAlert("totem", SPCompat.SpellName(8143, "Tremor Totem") .. " Destroyed!", "Interface\\Icons\\Spell_Nature_TremorTotem", TotemElements[1].color, 1)
	end)
	C_Timer.After(1.0, function()
		SP:ShowExpiringAlert("imbue", WeaponImbues.windfury.name, WeaponImbues.windfury.icon, ElementColors.air, "mh")
	end)
	if self:ExpiringAlertsTestHasReminder() then
		C_Timer.After(1.5, function()
			local text, icon = ReminderTestLine()
			SP:ShowExpiringAlert("reminder", text, icon, SP:ExpiringAlertElementColor(4))
		end)
	end
end

function SP:ExpiringAlertsDemo(on)
	-- Setup-wizard preview: feed sample alerts through the REAL queue and
	-- animation pipeline, so style / duration / sizes / sounds all show.
	self:CreateExpiringAlertsFrame()
	local frame = self.expiringAlertsFrame
	if not frame then return end

	if on then
		if self.expiringAlertsDemoActive then return end   -- re-entrant: nothing to reset
		self.expiringAlertsDemoActive = true
		frame:Show()
		local sv = ShamanPowerExpiringAlertsDB
		local SCENE = {
			-- (each alert's own switch and its own choices, 3.0.8)
			{ type = "shield", cond = function() return sv.shields.enabled and sv.shields.lightning end,
			  name = LS_NAME, icon = ShieldSpells.lightningShield.icon, color = ElementColors.lightning,
			  story = "Your Lightning Shield just ran out" },
			{ type = "totem", cond = function() return (self:ExpiringAlertOn("earth")) and TotemOpt(1, "destroyed") end,
			  name = SPCompat.SpellName(8143, "Tremor Totem") .. " Destroyed!", icon = "Interface\\Icons\\Spell_Nature_TremorTotem", color = TotemElements[1].color,
			  story = "A mob killed your Tremor Totem", soundKey = 1 },
			{ type = "imbue", cond = function() return sv.weaponImbues.enabled and sv.weaponImbues.mainHand end,
			  name = "Weapon Imbue (MH)", icon = WeaponImbues.windfury.icon, color = ImbueAlertColor(sv),
			  story = "Windfury Weapon faded from your main hand", soundKey = "mh" },
			{ type = "imbue", cond = function() return sv.weaponImbues.enabled and sv.weaponImbues.offHand end,
			  name = "Weapon Imbue (OH)", icon = WeaponImbues.flametongue.icon, color = ImbueAlertColor(sv),
			  story = "Flametongue Weapon faded from your off hand", soundKey = "oh" },
			{ type = "shield", cond = function() return sv.shields.enabled and sv.shields.water end,
			  name = WS_NAME, icon = ShieldSpells.waterShield.icon, color = ElementColors.water,
			  story = "Your Water Shield just ran out" },
			{ type = "totem", cond = function() return (self:ExpiringAlertOn("water")) and TotemOpt(3, "expired") end,
			  name = SPCompat.SpellName(5675, "Mana Spring Totem") .. " Expired", icon = "Interface\\Icons\\Spell_Nature_ManaRegenTotem", color = TotemElements[3].color,
			  story = "Your Mana Spring Totem timed out", soundKey = 3 },
			{ type = "earthshield", cond = function() return sv.shields.enabled and sv.shields.earthShield and not (SPCompat and SPCompat.earthShieldExists == false) end,
			  name = ES_NAME .. " (Tank)", icon = ShieldSpells.earthShield.icon, color = ElementColors.earth,
			  story = "Earth Shield dropped off your tank" },
		}
		local idx = 0
		local function fire()
			if not self.expiringAlertsDemoActive then return end
			for _ = 1, #SCENE do
				idx = (idx % #SCENE) + 1
				local a = SCENE[idx]
				if a.cond() then
					self.expiringDemoStatus = a.story
					QueueAlert(self.alertQueue, a.type, a.name, a.icon, a.color, a.soundKey)
					self:ProcessAlertQueue()
					return
				end
			end
			self.expiringDemoStatus = "Nothing is switched on to alert about"
		end
		if self.expiringDemoTicker then self.expiringDemoTicker:Cancel() end
		self.expiringDemoTicker = C_Timer.NewTicker(3.0, fire)
		fire()
	else
		self.expiringAlertsDemoActive = false
		if self.expiringDemoTicker then self.expiringDemoTicker:Cancel(); self.expiringDemoTicker = nil end
		self.expiringDemoStatus = nil
		ClearAlertQueue(self.alertQueue)
		for i = #self.activeAlerts, 1, -1 do
			local f = self.activeAlerts[i]
			f.animGroup:Stop()
			self:ReleaseAlertFrame(f)
			self.activeAlerts[i] = nil
		end
	end
end

function SP:ExpiringAlertsReset()
	local sv = ShamanPowerExpiringAlertsDB
	sv.position = { point = "CENTER", x = 0, y = 150 }

	if self.expiringAlertsFrame then
		self.expiringAlertsFrame:ClearAllPoints()
		self.expiringAlertsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
	end
	if self.expiringAlertsPosFrame then
		self.expiringAlertsPosFrame:ClearAllPoints()
		self.expiringAlertsPosFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
	end

	SP:Print("Expiring Alerts position reset to default")
end

function SP:ExpiringAlertsShow()
	if self.expiringAlertsPosFrame then
		self.expiringAlertsPosFrame:Show()
	end
end

function SP:ExpiringAlertsHide()
	if self.expiringAlertsPosFrame then
		self.expiringAlertsPosFrame:Hide()
	end
end

function SP:UpdateExpiringAlertsAppearance()
	-- Update any active alert frames with new settings
	local sv = ShamanPowerExpiringAlertsDB

	for _, frame in ipairs(self.alertPool) do
		local outline = sv.fontOutline and "OUTLINE" or ""
		SP:SetSPFont(frame.text, "alerts", sv.textSize or 24, outline)
		frame.icon:SetSize(sv.iconSize or 32, sv.iconSize or 32)
	end
end

-- ============================================================================
-- Slash Commands
-- ============================================================================

SLASH_SPALERTS1 = "/spalerts"
SLASH_SPALERTS2 = "/expiringalerts"
SlashCmdList["SPALERTS"] = function(msg)
	msg = msg and msg:lower():trim() or ""

	if msg == "show" then
		SP:ExpiringAlertsShow()
		SP:Print("Expiring Alerts: Drag the box to move the alerts. Type /spalerts hide when done.")
	elseif msg == "hide" then
		SP:ExpiringAlertsHide()
		SP:Print("Expiring Alerts: Move box hidden.")
	elseif msg == "test" then
		SP:ExpiringAlertsTest()
	elseif msg == "reset" then
		SP:ExpiringAlertsReset()
	elseif msg == "toggle" then
		ShamanPowerExpiringAlertsDB.enabled = not ShamanPowerExpiringAlertsDB.enabled
		if SP.UpdateShieldSounds then SP:UpdateShieldSounds() end
		SP:Print("Expiring Alerts " .. (ShamanPowerExpiringAlertsDB.enabled and "on" or "off"))
	elseif msg == "sound" or msg == "sound solo" or msg == "sound all" then
		-- the shield-drop sound is the core's (ShamanPowerShieldSound.lua): its report
		if SP.ShieldSoundCommand then SP:ShieldSoundCommand(msg:match("^sound (%a+)$")) end
	else
		-- Open options
		if ShamanPowerConfig then
			ShamanPowerConfig:Open({ "fluffy", "expiringalerts_section" })
		else
			SP:Print("Expiring Alerts Commands:")
			SP:Print("  /spalerts - Open settings")
			SP:Print("  /spalerts show - Show a box to move the alerts")
			SP:Print("  /spalerts hide - Hide the move box")
			SP:Print("  /spalerts test - Show test alerts")
			SP:Print("  /spalerts reset - Reset position to default")
			SP:Print("  /spalerts toggle - Turn alerts on or off")
		end
	end
end

-- ============================================================================
-- Module Load
-- ============================================================================

-- Initialize on load
C_Timer.After(0.5, function()
	SP:InitExpiringAlerts()
end)

-- ============================================================================
-- Setup Wizard Preview
-- ============================================================================

if ShamanPower.RegisterPreview then
	ShamanPower:RegisterPreview("expiring", { frame = "ShamanPowerExpiringAlertsFrame", demo = "SP:ExpiringAlertsDemo", pad = 24,
		pane = { maxScale = 1.0 } })   -- settings-window pane only: life-size, the text is wider than the frame
end
