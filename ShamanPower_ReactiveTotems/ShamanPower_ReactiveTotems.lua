-- ============================================================================
-- ShamanPower [Reactive Totems] Module
-- Shows large totem icons when you have fear, disease, or poison debuffs
-- Each totem type has its own movable frame
-- ============================================================================

-- "First Surname" on WoW: Forever (SPCompat.UnitName); other clients unchanged
local UnitName = (SPCompat and SPCompat.UnitName) or UnitName
local SP = ShamanPower
local UnitDebuff = SPCompat and SPCompat.UnitDebuff or UnitDebuff   -- ShamanPower's own reader on Forever, never another addon's global
if not SP then
	print("|cff0070ddShamanPower [Reactive Totems]:|r ShamanPower is not loaded.")
	return
end

-- Only load for Shamans
local _, playerClass = UnitClass("player")
if playerClass ~= "SHAMAN" then
	return
end

-- Mark module as loaded
SP.ReactiveTotemsLoaded = true

-- SavedVariables
ShamanPower_ReactiveTotems = ShamanPower_ReactiveTotems or {}

-- ============================================================================
-- Reactive Totem Definitions
-- ============================================================================

SP.ReactiveTotems = {
	fear = {
		id = "fear",
		name = "Fear/Charm",
		debuffTypes = {"Fear", "Charm", "Horrify"},
		totemName = "Tremor Totem",
		totemSpellID = 8143,
		totemElement = 1,  -- Earth
		icon = "Interface\\Icons\\Spell_Nature_TremorTotem",
		color = {r = 0.8, g = 0.2, b = 0.8},  -- Purple
		defaultPos = { point = "CENTER", x = -80, y = 150 },
	},
	poison = {
		id = "poison",
		name = "Poison",
		debuffTypes = {"Poison"},
		totemName = "Poison Cleansing Totem",
		totemSpellID = 8166,
		totemElement = 3,  -- Water
		icon = "Interface\\Icons\\Spell_Nature_PoisonCleansingTotem",
		cureSpellID = 526, cureName = "Cure Poison", cureIcon = "Interface\\Icons\\Spell_Nature_NullifyPoison",   -- (shown until the totem is learned)
		color = {r = 0.2, g = 0.8, b = 0.2},  -- Green
		defaultPos = { point = "CENTER", x = 0, y = 150 },
	},
	disease = {
		id = "disease",
		name = "Disease",
		debuffTypes = {"Disease"},
		totemName = "Disease Cleansing Totem",
		totemSpellID = 8170,
		totemElement = 3,  -- Water
		icon = "Interface\\Icons\\Spell_Nature_DiseaseCleansingTotem",
		cureSpellID = 2870, cureName = "Cure Disease", cureIcon = "Interface\\Icons\\Spell_Nature_RemoveDisease",   -- (shown until the totem is learned)
		color = {r = 0.6, g = 0.4, b = 0.2},  -- Brown
		defaultPos = { point = "CENTER", x = 80, y = 150 },
	},
}
for _, data in pairs(SP.ReactiveTotems) do
	data.totemName = SPCompat.SpellLabel(data.totemSpellID, data.totemName)
	if data.cureSpellID then data.cureName = SPCompat.SpellLabel(data.cureSpellID, data.cureName) end
	-- what the alert shows (SetShown below): its totem until the spellbook says otherwise
	data.showSpellID, data.showName, data.showIcon = data.totemSpellID, data.totemName, data.icon
end

-- (3.0.9.20) What an alert shows: its totem, or the cure while only the cure is learned (Cure Poison
-- before Poison Cleansing Totem, Cure Disease before Disease Cleansing Totem), so it never names a totem
-- you don't have yet (a player at level 37 was told to drop Disease Cleansing Totem). Its icon, name and
-- key follow it; "is the totem already down" still asks about the totem (data.totemName). Worked out
-- again when the spellbook changes (SPELLS_CHANGED below).
local function SetShown(data)
	local cure = data.cureSpellID
	if cure and not SPCompat.KnowsSpellID(data.totemSpellID) and SPCompat.KnowsSpellID(cure) then
		data.showSpellID, data.showName, data.showIcon = cure, data.cureName, data.cureIcon
	else
		data.showSpellID, data.showName, data.showIcon = data.totemSpellID, data.totemName, data.icon
	end
end
-- true when any alert now shows something else
function SP:ReactiveShownUpdate()
	local changed = false
	for _, data in pairs(self.ReactiveTotems) do
		local was = data.showSpellID
		SetShown(data)
		if was ~= data.showSpellID then changed = true end
	end
	return changed
end

-- Theme (Appearance > Themes, spot mod.reactive): each alert's colour table above
-- is bound to the element of the totem that answers it (Tremor = Earth, the
-- cleansing totems = Water). The engine rewrites these tables in place and
-- puts today's colours back on Standard, so every paint site below reads them
-- as it always has. Looks only; nothing is written until a theme is picked.
if SP.ThemeBind then
	for _, id in ipairs({ "fear", "poison", "disease" }) do
		local data = SP.ReactiveTotems[id]
		SP:ThemeBind(data.color, "mod.reactive", tostring(data.totemElement))
	end
end

-- Existing fear/charm list, by spell ID. The bundled duration library provides
-- player spell ranks; localized-name matching also covers other NPC variants.
SP.FearSpells = {
	{ 5782, "Fear" }, { 6213, "Fear" }, { 6215, "Fear" },
	{ 5484, "Howl of Terror" }, { 17928, "Howl of Terror" },
	{ 6789, "Death Coil" }, { 17925, "Death Coil" }, { 17926, "Death Coil" },
	{ 6358, "Seduction" },
	{ 5246, "Intimidating Shout" }, { 20511, "Intimidating Shout" },
	{ 8122, "Psychic Scream" }, { 8124, "Psychic Scream" }, { 10888, "Psychic Scream" }, { 10890, "Psychic Scream" },
	-- The Forever spell catalog does not include 18431; retain the old English
	-- match when a client cannot resolve it, and recognize its named variants.
	{ 18431, "Bellowing Roar" }, { 22686, "Bellowing Roar" },
	{ 445498, "Bellowing Roar" }, { 1214028, "Bellowing Roar" },
	{ 6605, "Terrifying Screech" }, { 19372, "Ancient Hysteria" }, { 16508, "Intimidating Roar" },
}
SP.FearSpellNames = {}
SP.FearSpellIDSet = {}
for _, spell in ipairs(SP.FearSpells) do
	local id = spell[1]
	SP.FearSpellIDSet[id] = true
	local name = SPCompat.SpellName(id, spell[2])
	if name then SP.FearSpellNames[name] = true end
end

-- ============================================================================
-- Default Settings
-- ============================================================================

local defaultSettings = {
	enabled = true,
	locked = false,

	-- Global appearance (applies to all frames)
	iconSize = 64,
	scale = 1.0,
	opacity = 1.0,
	hideBorder = false,
	hideBackground = false,

	-- Text options
	showDebuffName = true,
	showTotemName = true,
	showDebuffIcon = false,       -- engine-drawn alerts: the debuff's own icon as a corner badge (opt-in)
	showSpellKeybind = false,     -- the key bound to the alert's own totem, under its name (opt-in)
	noKeyText = "none",           -- that totem has no key: "none" (show nothing) | "show" ("No Key Bound")
	fontSize = 14,
	fontOutline = true,
	textPos = "below",            -- (3.0.9.26) Text Position: below | inside | above the icon

	-- Effects
	showGlow = true,
	glowIntensity = 0.8,
	colorByDebuffType = true,

	-- Audio
	playSound = false,
	soundName = "Raid Warning",
	soundVolume = 100,

	-- Behavior
	clickToCast = true,
	onlyInInstance = false,       -- Only show alerts inside instances (dungeons/raids/PvP)
	onlyNearMe = false,           -- (3.0.9.26) Only Warn About People Near Me: a party member's alert only within your totems' reach
	onlyAboutMe = false,          -- (3.0.9.26) Only Warn About Me: your own fears, poisons and diseases only
	hideWhenTotemActive = true,   -- Hide alert when the relevant totem is already placed

	-- Per-totem tracking toggles
	trackFear = true,
	trackPoison = true,
	trackDisease = true,

	-- Per-totem positions (each totem can be moved independently)
	positions = {
		fear = { point = "CENTER", x = -80, y = 150 },
		poison = { point = "CENTER", x = 0, y = 150 },
		disease = { point = "CENTER", x = 80, y = 150 },
	},
}
-- the support code (/sp support) reports only what differs from these
if SP and SP.SUPPORT_MODULE_DEFAULTS then SP.SUPPORT_MODULE_DEFAULTS.ShamanPower_ReactiveTotems = defaultSettings end

-- ============================================================================
-- Each alert's own settings (3.0.8, the settings page's icon row: A16)
-- ============================================================================
-- Fear, Poison and Disease each have their own look, Spell Keybind, glow, sound (with
-- its own volume) and Hide While Its Totem Is Down: sv.alertOwn[id][name], EMPTY until
-- the player changes one, and until then the shared value it always used (sv[name]),
-- so an untouched profile looks and works exactly as before. Unlock UI's wheel over an
-- alert's box sets that alert's own Icon Size (Ctrl: Opacity).
local RT_OWN_NAMES = { "hideWhenTotemActive", "iconSize", "opacity", "fontSize", "fontOutline", "hideBackground", "hideBorder",
	"showDebuffName", "showDebuffIcon", "showTotemName", "showSpellKeybind", "noKeyText", "showGlow", "glowIntensity",
	"playSound", "soundName", "soundVolume", "textPos" }   -- (textPos: 3.0.9.26, Text Position)
local RT_OWN = {}
for _, name in ipairs(RT_OWN_NAMES) do RT_OWN[name] = true end
SP.ReactiveOwnNames = RT_OWN_NAMES
-- the alert's value as the code reads it: its own, else the shared one (nil = as today)
local function R(id, name)
	local sv = ShamanPower_ReactiveTotems
	local all = sv and sv.alertOwn
	local own = type(all) == "table" and id and all[id]
	if type(own) == "table" then
		local v = own[name]
		if v ~= nil then return v end
	end
	return sv and sv[name]
end
local function SameValue(a, b)
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-4 end
	return a == b
end
-- a value with today's default filled in (what the old rows showed)
local function WithDefault(name, v)
	if v == nil then v = defaultSettings[name] end
	return v
end
-- value, own: own = this alert has a value of its own that differs from the shared one
function SP:ReactiveOpt(id, name)
	if not RT_OWN[name] then return nil, false end
	local sv = ShamanPower_ReactiveTotems
	local shared = WithDefault(name, sv and sv[name])
	local v = WithDefault(name, R(id, name))
	return v, not SameValue(v, shared)
end
local function SetOwn(sv, id, name, v)
	if type(sv.alertOwn) ~= "table" then sv.alertOwn = {} end
	local own = sv.alertOwn[id]
	if type(own) ~= "table" then own = {}; sv.alertOwn[id] = own end
	own[name] = v
	if next(own) == nil then sv.alertOwn[id] = nil end
	if next(sv.alertOwn) == nil then sv.alertOwn = nil end
end
-- v: the alert's own value (nil: back on the shared one); the alert is drawn again.
-- In a fight these refuse, as the settings page does (on WoW: Forever the game draws the
-- alerts then, and a change waits for the fight's end): nothing is saved or drawn.
function SP:SetReactiveOpt(id, name, v)
	local sv = ShamanPower_ReactiveTotems
	if not (sv and RT_OWN[name] and self.ReactiveTotems[id]) then return end
	if InCombatLockdown() then return end
	SetOwn(sv, id, name, v)
	self:ReactiveOptChanged(id, name)
end
-- several at once (Paste, Copy To): own[name] = values[name] (nil: the shared one) for
-- each of names, then the alert is drawn again once
function SP:SetReactiveOpts(id, values, names)
	local sv = ShamanPower_ReactiveTotems
	if not (sv and self.ReactiveTotems[id]) then return end
	if InCombatLockdown() then return end
	local keys, look, hide = false, false, false
	for _, name in ipairs(names) do
		if RT_OWN[name] then
			SetOwn(sv, id, name, values[name])
			if name == "showSpellKeybind" or name == "noKeyText" then keys = true
			elseif name == "hideWhenTotemActive" then hide = true
			elseif name ~= "playSound" and name ~= "soundName" and name ~= "soundVolume" then look = true end
		end
	end
	if keys then self:ReactiveOptChanged(id, "showSpellKeybind") elseif look then self:ReactiveOptChanged(id, "iconSize") end
	if hide then self:ReactiveOptChanged(id, "hideWhenTotemActive") end
end
-- an alert's own value as saved (nil: it uses the shared one), for Copy Settings
function SP:ReactiveOwnRaw(id, name)
	local sv = ShamanPower_ReactiveTotems
	local own = sv and type(sv.alertOwn) == "table" and sv.alertOwn[id]
	if type(own) ~= "table" then return nil end
	return own[name]
end
-- The game-drawn alerts (WoW: Forever) are built again once a change settles: a slider
-- dragged or the wheel turned in Unlock UI makes one rebuild, not one per step.
local rebuildAt, rebuildWaiting = 0, false
local function RebuildWhenSettled()
	local wait = rebuildAt - GetTime()
	if wait > 0.02 then C_Timer.After(wait, RebuildWhenSettled) return end
	rebuildWaiting = false
	if SP.reactiveEngineBuilt then SP:RebuildReactiveEngine() end
end
function SP:QueueReactiveRebuild()
	if not self.reactiveEngineBuilt then return end
	rebuildAt = GetTime() + 0.4
	if not rebuildWaiting then
		rebuildWaiting = true
		C_Timer.After(0.4, RebuildWhenSettled)
	end
end
-- a setting of one alert (or, id nil, of all) changed: what it touches is drawn again
function SP:ReactiveOptChanged(id, name)
	if name == "showSpellKeybind" then
		-- a fresh key scan: its hook works the keys out and updates the alerts
		if self.UpdateButtonKeybindText then self:UpdateButtonKeybindText() end
		self:RefreshReactiveKeys()
		self:UpdateReactiveFrameAppearance(id, true)
		self:QueueReactiveRebuild()
	elseif name == "noKeyText" then
		-- only the key captions: never the general appearance update, which in a fight on
		-- WoW: Forever showed the alerts' empty boxes
		self:RefreshReactiveKeyCaptions()
	elseif name == "hideWhenTotemActive" then
		self:UpdateReactiveTotems()
		self:ApplyReactiveEngineVisibility()
	elseif name == "playSound" or name == "soundName" or name == "soundVolume" then
		return
	else
		self:UpdateReactiveFrameAppearance(id, true)
		self:QueueReactiveRebuild()
	end
end
-- the blue corner: any value of its own that differs from the shared one
function SP:ReactiveOwnChanged(id)
	for _, name in ipairs(RT_OWN_NAMES) do
		local _, own = self:ReactiveOpt(id, name)
		if own then return true end
	end
	return false
end
-- Reset This Alert: back on the shared values (refused in a fight, as a change is)
function SP:ResetReactiveAlert(id)
	local sv = ShamanPower_ReactiveTotems
	if not (sv and type(sv.alertOwn) == "table") then return end
	if InCombatLockdown() then return end
	local had = sv.alertOwn[id]
	sv.alertOwn[id] = nil
	if next(sv.alertOwn) == nil then sv.alertOwn = nil end
	if type(had) == "table" then
		if had.showSpellKeybind ~= nil then self:ReactiveOptChanged(id, "showSpellKeybind") end
		self:ReactiveOptChanged(id, "iconSize")
		self:ReactiveOptChanged(id, "hideWhenTotemActive")
	end
end
-- the alert on / off: today's Track Fear/Charm, Track Poison, Track Disease
local RT_TRACK = { fear = "trackFear", poison = "trackPoison", disease = "trackDisease" }
function SP:ReactiveAlertOn(id)
	local sv = ShamanPower_ReactiveTotems
	return not (sv and sv[RT_TRACK[id]] == false)
end
function SP:SetReactiveAlertOn(id, on)
	local sv = ShamanPower_ReactiveTotems
	if not (sv and RT_TRACK[id]) then return end
	sv[RT_TRACK[id]] = on and true or false
	self:UpdateReactiveTotems()
	self:ApplyReactiveEngineVisibility()
end
-- (3.0.9.26, Didonko's ask on Discord 12-17: a Hyjal boss's disease must not be cured, and its alert
-- flashed the whole fight) a key for each alert, Key Bindings > ShamanPower Reactive Totems
-- (Bindings.xml): the same switch as the alert's icon in the settings, in a fight too. Only the alert's
-- shown state changes, as it does whenever a debuff comes or goes; nothing is built again. A chat line
-- says which way it went. The settings page asks to be told (SP:ReactiveAlertWatch) so its icons follow.
local rtWatchers, rtWatchQueued = {}, false
local function RunReactiveWatchers()
	rtWatchQueued = false
	for i = 1, #rtWatchers do
		local ok, err = pcall(rtWatchers[i])
		if not ok then geterrorhandler()(err) end
	end
end
function SP.ReactiveAlertWatch(_, fn)
	if type(fn) == "function" then rtWatchers[#rtWatchers + 1] = fn end
end
local RT_KEY_TITLE = { fear = "Fear", poison = "Poison", disease = "Disease" }
function SP:ToggleReactiveAlert(id)
	if not RT_TRACK[id] then return end
	local on = not self:ReactiveAlertOn(id)
	self:SetReactiveAlertOn(id, on)
	local sv = ShamanPower_ReactiveTotems
	local line = "|cff0070ddShamanPower|r: " .. RT_KEY_TITLE[id] .. " alert "
		.. (on and "|cff2ECC71on|r." or "|cff8A94A6off|r. Press the key again to turn it back on.")   -- (the style guide's on / textDim)
	if on and not (sv and sv.enabled) then line = line .. " Reactive Totems itself is off in the settings." end
	print(line)
	if #rtWatchers > 0 and not rtWatchQueued then
		rtWatchQueued = true
		C_Timer.After(0, RunReactiveWatchers)
	end
end
-- any alert with this on (Show Spell Keybind, Play Sound)
function SP:ReactiveAnyOpt(name)
	for id in pairs(self.ReactiveTotems) do
		if R(id, name) then return true end
	end
	return false
end
-- the core's key scan does its second pass while any alert shows its key (ShamanPower.lua)
function SP:ReactiveAnyKeybind() return self:ReactiveAnyOpt("showSpellKeybind") end
-- an alert's own sound, at its own volume (Test Sound, Test All Frames)
function SP:PlayReactiveSound(id)
	self:PlaySoundWithVolume(self:GetSoundFile(R(id, "soundName") or "Raid Warning"), R(id, "soundVolume"), true)
end
-- Unlock UI: the wheel over an alert's box is that alert's own Icon Size, Ctrl + wheel its Opacity
function SP:ReactiveBoxAccess(name, frame)
	local id = frame and frame.totemId
	if not (id and self.ReactiveTotems[id] and ShamanPower_ReactiveTotems) then return nil end
	if name == "opacity" then
		return function() return (SP:ReactiveOpt(id, "opacity")) end,
			function(v) SP:SetReactiveOpt(id, "opacity", v) end, 0.2, 1.0, 0.1, true
	end
	return function() return (SP:ReactiveOpt(id, "iconSize")) end,
		function(v) SP:SetReactiveOpt(id, "iconSize", v) end, 32, 256, 4, false
end
-- the defaults (Reset This Page)
function SP:ReactiveTotemsDefaults() return defaultSettings end

-- Appearance > Themes (ShamanPowerTheme.lua, the theme cards): each alert's own looks are part
-- of a theme, the way the Cooldown Bar's per-item looks are: "default" = the alert follows
-- the page's shared value, a value = its own. A theme card (every default first) puts every
-- alert back on the shared looks; a saved or shared theme brings each alert's own back.
-- Looks only: Spell Keybind, Hide While Its Totem Is Down and the sound are never part of
-- a theme. (ShamanPowerTheme.lua Cards.ADDED holds the same keys' "default" for a theme saved
-- before; Reset This Page keeps these, so the theme stays as it is.)
local RT_THEME_LOOKS = { "iconSize", "opacity", "fontSize", "fontOutline", "hideBackground", "hideBorder",
	"showDebuffName", "showDebuffIcon", "showTotemName" }   -- (the glow is an effect: never a theme's)
SP.ReactiveThemeLooks = RT_THEME_LOOKS
if SP.ThemeSpotSettings then
	local RANGE = { iconSize = { 32, 256 }, opacity = { 0.2, 1 }, fontSize = { 8, 24 }, glowIntensity = { 0.2, 1 } }
	local WHAT = { iconSize = "Icon Size", opacity = "Opacity", fontSize = "Text Size", fontOutline = "Outline",
		hideBackground = "Background", hideBorder = "Border", showDebuffName = "Debuff Text", showDebuffIcon = "Debuff Icon",
		showTotemName = "Totem Name", showGlow = "Glow", glowIntensity = "Glow Intensity" }
	local TITLE = { fear = "Fear", poison = "Poison", disease = "Disease" }
	local MAY_BE_NUMBER, MAY_BE_BOOLEAN = { number = true }, { boolean = true }   -- (an alert's own value: Cards.FitsEntry)
	local entries = {}
	for _, name in ipairs(RT_THEME_LOOKS) do
		local range = RANGE[name]
		for _, id in ipairs({ "fear", "poison", "disease" }) do
			entries[#entries + 1] = {
				key = name .. "." .. id, label = "Reactive Totems: " .. TITLE[id] .. " " .. WHAT[name],
				mayBe = range and MAY_BE_NUMBER or MAY_BE_BOOLEAN,
				-- Keep inheritance: restoring a theme must not turn the shared value into the alert's own
				get = function()
					local v = SP:ReactiveOwnRaw(id, name)
					if v == nil then return "default" end
					return v
				end,
				set = function(v)
					if v == "default" then
						SP:SetReactiveOpt(id, name, nil)
					elseif range then
						if type(v) == "number" and v >= range[1] and v <= range[2] then SP:SetReactiveOpt(id, name, v) end
					elseif type(v) == "boolean" then
						SP:SetReactiveOpt(id, name, v)
					end
				end,
			}
		end
	end
	SP:ThemeSpotSettings("mod.reactive", entries)
end

-- ============================================================================
-- Initialization
-- ============================================================================

function SP:InitReactiveTotems()
	-- One-time merge of the old separate Scale into Size (iconSize).
	local db = ShamanPower_ReactiveTotems
	if db and db.scale and math.abs(db.scale - 1) > 0.001 then
		db.iconSize = math.floor((db.iconSize or 64) * db.scale + 0.5)
		db.scale = 1.0
	end
	local sv = ShamanPower_ReactiveTotems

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

	-- Ensure positions table exists for each totem
	if not sv.positions then sv.positions = {} end
	for totemId, totemData in pairs(self.ReactiveTotems) do
		if not sv.positions[totemId] then
			sv.positions[totemId] = {
				point = totemData.defaultPos.point,
				x = totemData.defaultPos.x,
				y = totemData.defaultPos.y
			}
		end
	end
end

-- ============================================================================
-- Frame Creation (one frame per totem type)
-- ============================================================================

SP.reactiveFrames = {}  -- [totemId] = frame

function SP:CreateReactiveTotemFrame(totemId)
	if self.reactiveFrames[totemId] then return self.reactiveFrames[totemId] end

	local sv = ShamanPower_ReactiveTotems
	local totemData = self.ReactiveTotems[totemId]
	if not totemData then return nil end
	SetShown(totemData)   -- (3.0.9.20) its totem, or the cure while only the cure is learned

	local size = R(totemId, "iconSize") or 64
	local pos = sv.positions[totemId] or totemData.defaultPos

	-- Main frame - regular button (no click-to-cast due to combat restrictions)
	local frame = CreateFrame("Button", "ShamanPowerReactive_" .. totemId, UIParent, "BackdropTemplate")
	frame:SetSize(size, size)
	frame:SetPoint(pos.point or "CENTER", UIParent, pos.point or "CENTER", pos.x or 0, pos.y or 150)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:SetClampedToScreen(true)
	frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	frame.totemId = totemId
	frame.totemData = totemData

	-- Background
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0, 0, 0, 0.6)
	frame.bg = bg

	-- Icon
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 3, -3)
	icon:SetPoint("BOTTOMRIGHT", -3, 3)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	icon:SetTexture(totemData.showIcon or totemData.icon)
	frame.icon = icon

	-- Border
	local borderFrame = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	borderFrame:SetPoint("TOPLEFT", -2, 2)
	borderFrame:SetPoint("BOTTOMRIGHT", 2, -2)
	borderFrame:SetBackdrop({
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 2,
	})
	local c = totemData.color
	borderFrame:SetBackdropBorderColor(c.r, c.g, c.b, 1)
	frame.borderFrame = borderFrame

	-- Glow
	local glow = frame:CreateTexture(nil, "OVERLAY", nil, 1)
	glow:SetPoint("TOPLEFT", -12, 12)
	glow:SetPoint("BOTTOMRIGHT", 12, -12)
	glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	if SP.ShapeGlow then SP:ShapeGlow(glow, "alert") end   -- Glow Shape
	glow:SetAlpha(0)
	glow:SetBlendMode("ADD")
	glow:SetVertexColor(c.r, c.g, c.b)
	frame.glow = glow
	frame.glowRGB = { c.r, c.g, c.b }   -- (Proc Glow takes its color from here)

	-- Animation
	local ag = glow:CreateAnimationGroup()
	ag:SetLooping("REPEAT")

	local fadeIn = ag:CreateAnimation("Alpha")
	fadeIn:SetFromAlpha(0.2)
	fadeIn:SetToAlpha(R(totemId, "glowIntensity") or 0.8)
	fadeIn:SetDuration(0.4)
	fadeIn:SetOrder(1)

	local fadeOut = ag:CreateAnimation("Alpha")
	fadeOut:SetFromAlpha(R(totemId, "glowIntensity") or 0.8)
	fadeOut:SetToAlpha(0.2)
	fadeOut:SetDuration(0.4)
	fadeOut:SetOrder(2)

	frame.glowAnim = ag

	-- Debuff name text
	local debuffText = frame:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(debuffText, "alerts", R(totemId, "fontSize") or 14, R(totemId, "fontOutline") and "OUTLINE" or "")
	debuffText:SetPoint("TOP", frame, "BOTTOM", 0, -4)
	debuffText:SetTextColor(c.r, c.g, c.b)
	debuffText:SetShadowColor(0, 0, 0, 1)
	debuffText:SetShadowOffset(1, -1)
	frame.debuffText = debuffText

	-- Totem name text
	local totemText = frame:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(totemText, "alerts", (R(totemId, "fontSize") or 14) - 2, R(totemId, "fontOutline") and "OUTLINE" or "")
	totemText:SetPoint("TOP", debuffText, "BOTTOM", 0, -2)
	totemText:SetText(totemData.showName or totemData.totemName)
	totemText:SetTextColor(1, 0.82, 0)
	totemText:SetShadowColor(0, 0, 0, 1)
	totemText:SetShadowOffset(1, -1)
	frame.totemText = totemText

	-- Drag handling - use ALT+drag to move (so left-click can cast)
	frame:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" and IsAltKeyDown() and not ShamanPower_ReactiveTotems.locked then
			self:StartMoving()
			self.isMoving = true
		end
	end)

	frame:SetScript("OnMouseUp", function(self, button)
		if self.isMoving then
			self:StopMovingOrSizing()
			self.isMoving = false
			local point, _, _, x, y = self:GetPoint()
			ShamanPower_ReactiveTotems.positions[self.totemId] = { point = point, x = x, y = y }
		end
	end)

	-- Tooltip
	frame:SetScript("OnEnter", function(self)
		if SP.opt and SP.opt.ShowTooltips then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(self.totemData.name .. " Alert", 1, 0.82, 0)
			GameTooltip:AddLine(" ")
			if self.currentDebuffName then
				GameTooltip:AddLine("Debuff: " .. self.currentDebuffName, c.r, c.g, c.b)
			end
			if not ShamanPower_ReactiveTotems.locked then
				GameTooltip:AddLine(" ")
				-- (3.0.9.17) the right-click settings only while the alerts are being placed
				local placing = SP.reactivePositioningMode or (SP.IsMasterUnlocked and SP:IsMasterUnlocked())
				GameTooltip:AddLine(placing and "ALT+drag to move | Right-click for options" or "ALT+drag to move", 0.5, 0.5, 0.5)
			end
			GameTooltip:Show()
		end
	end)

	frame:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	-- Click handlers
	frame:SetScript("OnClick", function(self, button)
		-- (3.0.9.17, the owner) its settings only while the alerts are being placed (Show All (Position), Unlock UI):
		-- outside it a right-click does nothing (it opened the settings in the middle of play)
		if button == "RightButton" and (SP.reactivePositioningMode or (SP.IsMasterUnlocked and SP:IsMasterUnlocked())) then
			-- Open Look & Feel settings
			if ShamanPowerConfig then
				ShamanPowerConfig:Open({ "fluffy", "reactivetotems_section" })
			end
		end
	end)

	frame:SetAlpha(R(totemId, "opacity") or 1.0)
	frame:Hide()

	self.reactiveFrames[totemId] = frame
	self:UpdateReactiveFrameAppearance(totemId)
	return frame
end

-- Create all frames
function SP:CreateAllReactiveFrames()
	for totemId, _ in pairs(self.ReactiveTotems) do
		self:CreateReactiveTotemFrame(totemId)
	end
end

-- (3.0.9.26, fogell on Discord suggestions 12-27: "the text from reactive totems goes underneath and overlaps with my
-- action bars. if there was a way we could move that text to be contained within the reactive totem icon, that would be
-- sick"; A146, the owner: all three) Text Position, each alert's own (Appearance, under Totem Name): Below the Icon
-- (today's layout, the start), Inside the Icon (both lines on the icon, centered, outlined, wrapped to its width and
-- smaller: 11 and 10 at the default Text Size 14, following Text Size), Above the Icon (the same two lines over it).
local function TextPos(id)
	local p = R(id, "textPos")
	if p == "inside" or p == "above" then return p end
	return "below"
end
SP.ReactiveTextPos = TextPos
-- the debuff text's and the totem name's sizes inside the icon
local function InsideSizes(fontSize) return math.max(6, fontSize - 3), math.max(6, fontSize - 4) end
SP.ReactiveInsideSizes = InsideSizes
function SP:ReactiveTextLayout(frame, id)
	local d, n = frame.debuffText, frame.totemText
	if not (d and n) then return end
	local fontSize = R(id, "fontSize") or 14
	local outline = R(id, "fontOutline") and "OUTLINE" or ""
	local pos = TextPos(id)
	d:ClearAllPoints(); n:ClearAllPoints()
	if pos == "inside" then
		local ds, ns = InsideSizes(fontSize)
		SP:SetSPFont(d, "alerts", ds, "OUTLINE")
		SP:SetSPFont(n, "alerts", ns, "OUTLINE")
		local w = math.max(8, (R(id, "iconSize") or 64) - 6)
		d:SetWidth(w); n:SetWidth(w)
		d:SetWordWrap(true); n:SetWordWrap(true)
		d:SetJustifyH("CENTER"); n:SetJustifyH("CENTER")
		d:SetPoint("BOTTOM", frame, "CENTER", 0, 1)
		n:SetPoint("TOP", frame, "CENTER", 0, -1)
		return
	end
	SP:SetSPFont(d, "alerts", fontSize, outline)
	SP:SetSPFont(n, "alerts", fontSize - 2, outline)
	d:SetWidth(0); n:SetWidth(0)
	if pos == "above" then
		-- the totem name just over the icon (over its key, when one shows: ReactiveHostKeyCaption), the debuff text over that
		n:SetPoint("BOTTOM", frame, "TOP", 0, 4)
		if R(id, "showTotemName") then d:SetPoint("BOTTOM", n, "TOP", 0, 2) else d:SetPoint("BOTTOM", frame, "TOP", 0, 4) end
	else
		d:SetPoint("TOP", frame, "BOTTOM", 0, -4)
		n:SetPoint("TOP", d, "BOTTOM", 0, -2)
	end
end

-- Update appearance for one or all frames (noEngine: the game-drawn copies are rebuilt
-- by the caller, once its change settles)
function SP:UpdateReactiveFrameAppearance(totemId, noEngine)

	local function updateFrame(id)
		local frame = self.reactiveFrames[id]
		if not frame then return end
		-- The host's own art (background, border, names) shows only while the host is the
		-- alert. While the game draws the alerts (WoW: Forever, the engine's displays live)
		-- it stays hidden whatever changed, until the rebuild that follows lands
		-- (SetReactiveHostMode); size, opacity and fonts are taken at once.
		local host = not (self.ReactiveEngineLive and self:ReactiveEngineLive())

		local size = R(id, "iconSize") or 64
		frame:SetSize(size, size)
		frame:SetAlpha(R(id, "opacity") or 1.0)

		-- Background
		if host and not R(id, "hideBackground") then
			frame.bg:Show()
		else
			frame.bg:Hide()
		end

		-- Border
		if host and not R(id, "hideBorder") then
			frame.borderFrame:Show()
		else
			frame.borderFrame:Hide()
		end

		-- Font, and where the text sits (Text Position, 3.0.9.26)
		self:ReactiveTextLayout(frame, id)

		-- Text visibility
		if host and R(id, "showDebuffName") then
			frame.debuffText:Show()
		else
			frame.debuffText:Hide()
		end

		if host and R(id, "showTotemName") then
			frame.totemText:Show()
		else
			frame.totemText:Hide()
		end

		self:ReactiveHostKeyCaption(frame, id)
	end

	if totemId then
		updateFrame(totemId)
	else
		for id, _ in pairs(self.ReactiveTotems) do
			updateFrame(id)
		end
	end
	if self.reactiveEngineBuilt and not noEngine then self:RebuildReactiveEngine() end   -- engine copies of the art (no-op unless it changed)
end

-- ============================================================================
-- Spell keybind under the alert (Show Spell Keybind, off to start)
-- ============================================================================
-- Each alert can show the key that casts ITS totem ("Tremor Totem" / "Shift-2"),
-- under the totem's name. Only a key bound to that exact spell counts: the spell
-- on the action bars (the core's key scan, the same one the bar buttons show) or
-- the flyout button that casts it in Keybind Mode, in Keybind Shown's order
-- (General > Keybinds). Never an element button's key: the Earth button casts
-- whichever Earth totem is assigned (Stoneskin, Strength of Earth...).
-- The text is worked out out of combat, from the scan, and handed to the alert
-- as a plain string: on WoW: Forever the game draws the alert in fights and the
-- caption with it, so a key that changes in a fight shows after the fight (the
-- engine displays are rebuilt then, as for any other change to their art).

local KEY_MODS = { CTRL = "Ctrl", ALT = "Alt", SHIFT = "Shift", META = "Cmd" }
local KEY_NAMES = {
	SPACE = "Space", TAB = "Tab", ENTER = "Enter", ESCAPE = "Esc", BACKSPACE = "Backspace",
	CAPSLOCK = "Caps Lock", INSERT = "Insert", DELETE = "Delete", HOME = "Home", END = "End",
	PAGEUP = "Page Up", PAGEDOWN = "Page Down", UP = "Up", DOWN = "Down", LEFT = "Left", RIGHT = "Right",
	MOUSEWHEELUP = "Wheel Up", MOUSEWHEELDOWN = "Wheel Down", PRINTSCREEN = "Print Screen",
	NUMLOCK = "Num Lock", SCROLLLOCK = "Scroll Lock", PAUSE = "Pause",
	NUMPADPLUS = "Numpad+", NUMPADMINUS = "Numpad-", NUMPADMULTIPLY = "Numpad*", NUMPADDIVIDE = "Numpad/",
	NUMPADDECIMAL = "Numpad.", NUMPADENTER = "Numpad Enter", NUMPADEQUALS = "Numpad=",
}

-- A binding ("CTRL-SHIFT-BUTTON4") in words ("Ctrl-Shift-Mouse4"); other languages
-- get the game's own key names.
local function KeyWords(key)
	if type(key) ~= "string" or key == "" then return nil end
	local locale = GetLocale and GetLocale()
	if locale and locale ~= "enUS" and locale ~= "enGB" and GetBindingText then
		local text = GetBindingText(key)
		if type(text) == "string" and text ~= "" then return text end
	end
	local parts, rest = {}, key
	while true do
		local mod, after = rest:match("^(%u+)%-(.+)$")
		if not (mod and KEY_MODS[mod]) then break end
		parts[#parts + 1] = KEY_MODS[mod]
		rest = after
	end
	local word = KEY_NAMES[rest]
	if not word then
		local n = rest:match("^BUTTON(%d+)$")
		if n then
			word = "Mouse" .. n
		else
			n = rest:match("^NUMPAD(%d)$")
			if n then
				word = "Numpad" .. n
			elseif #rest > 1 and rest:match("^%u+$") then
				word = rest:sub(1, 1) .. rest:sub(2):lower()
			else
				word = rest
			end
		end
	end
	parts[#parts + 1] = word
	return table.concat(parts, "-")
end

-- The raw key bound to this alert's own totem, or nil. The action bar key comes
-- from the core's exact-key pass (actionBarExactKeybinds, scanned while Show Spell
-- Keybind is on), which passes over ShamanPower's own SP_ macros: SP_Earth or
-- SP_DropAll cast whichever totem comes next, never this totem for sure.
local function ReactiveSpellKey(data)
	-- (3.0.9.20) the key of what the alert shows: the cure's while only the cure is learned
	local id = data.showSpellID or data.totemSpellID
	local name = (id == data.totemSpellID and SPCompat.TotemCastName and SPCompat.TotemCastName(id)) or SPCompat.SpellName(id)
	if not name then return nil end
	local mode = SP.opt and SP.opt.keybindSource
	local exact = SP.actionBarExactKeybinds
	local barKey = (mode ~= "sponly") and exact and exact[name] or nil
	local spKey = SP.FlyoutSpellClickKey and SP:FlyoutSpellClickKey(name, data.totemElement) or nil
	if mode == "sp" or mode == "sponly" then return spKey or barKey end
	return barKey or spKey
end

-- [totemId] = the key in words, false (learned, no key) or nil (not learned / not worked out)
local reactiveKeyWords = {}

local measureFS
local function TextWidth(text, size, outline)
	if not measureFS then
		measureFS = UIParent:CreateFontString(nil, "OVERLAY")
		measureFS:Hide()
	end
	SP:SetSPFont(measureFS, "alerts", size, outline)
	measureFS:SetText(text)
	return (measureFS.GetUnboundedStringWidth and measureFS:GetUnboundedStringWidth()) or measureFS:GetStringWidth() or 0
end

-- Lines no wider than one and a half icons or the totem's name (whichever is
-- wider), broken only after a "-", so a long key wraps between its parts
-- ("Ctrl-Shift-" / "Mouse4", "Alt-Ctrl-Shift-" / "Wheel Down") instead of running
-- wide. A part is never split ("Wheel Down" stays one line, as does "No Key
-- Bound"), and nothing is ever cut short.
local function WrapCaption(text, data)
	local id = data.id
	local size, outline = (R(id, "fontSize") or 14) - 2, R(id, "fontOutline") and "OUTLINE" or ""
	local limit = math.max((R(id, "iconSize") or 64) * 1.5, TextWidth(data.showName or data.totemName or "", size, outline))
	if TextWidth(text, size, outline) <= limit + 0.5 then return text end
	local tokens, cur = {}, ""
	for ch in text:gmatch(".") do
		cur = cur .. ch
		if ch == "-" and cur:find("[^%-%s]") then
			tokens[#tokens + 1] = cur
			cur = ""
		end
	end
	if cur ~= "" then
		if cur:find("[^%-%s]") or #tokens == 0 then tokens[#tokens + 1] = cur else tokens[#tokens] = tokens[#tokens] .. cur end
	end
	local lines, line = {}, ""
	for _, t in ipairs(tokens) do
		local try = line .. t
		if line ~= "" and TextWidth((try:gsub("%s+$", "")), size, outline) > limit + 0.5 then
			lines[#lines + 1] = (line:gsub("%s+$", ""))
			line = t
		else
			line = try
		end
	end
	if line ~= "" then lines[#lines + 1] = (line:gsub("%s+$", "")) end
	return table.concat(lines, "\n")
end

-- What the alert shows under the totem's name: text ("" = nothing), and true for
-- a key (white, like the time left) or false for "No Key Bound" (WoW's gray).
function SP:ReactiveKeyCaption(totemId)
	local sv = ShamanPower_ReactiveTotems
	local data = self.ReactiveTotems[totemId]
	if not (sv and data and R(totemId, "showSpellKeybind")) then return "", false end
	local words = reactiveKeyWords[totemId]
	if words then return WrapCaption(words, data), true end
	if words == false and R(totemId, "noKeyText") == "show" then return WrapCaption("No Key Bound", data), false end
	return "", false
end

local function KeyCaptionColor(isKey)
	if isKey then return 1, 1, 1 end
	local c = GRAY_FONT_COLOR
	if c and c.GetRGB then return c:GetRGB() end
	return 0.5, 0.5, 0.5
end

-- The host frame's copy (TBC Anniversary's alerts; the test, Show All and preview
-- on both clients): directly under the totem's name, or under what is shown.
function SP:ReactiveHostKeyCaption(frame, totemId)
	local text, isKey = self:ReactiveKeyCaption(totemId)
	local fs = frame.keyText
	local pos = TextPos(totemId)
	if text == "" then
		if fs then fs:SetText(""); fs:Hide() end
		if pos == "above" then self:ReactiveTextLayout(frame, totemId) end   -- (3.0.9.26: the name back on the icon's edge)
		return
	end
	if not fs then
		fs = frame:CreateFontString(nil, "OVERLAY")
		fs:SetShadowColor(0, 0, 0, 1)
		fs:SetShadowOffset(1, -1)
		fs:SetJustifyH("CENTER")
		frame.keyText = fs
	end
	SP:SetSPFont(fs, "alerts", (R(totemId, "fontSize") or 14) - 2, R(totemId, "fontOutline") and "OUTLINE" or "")
	fs:ClearAllPoints()
	if pos == "above" then
		-- (3.0.9.26, Text Position) just over the icon, the totem name over it (as the game-drawn alerts have it)
		fs:SetPoint("BOTTOM", frame, "TOP", 0, 3)
		frame.totemText:ClearAllPoints()
		frame.totemText:SetPoint("BOTTOM", fs, "TOP", 0, 2)
		if not R(totemId, "showTotemName") then
			frame.debuffText:ClearAllPoints()
			frame.debuffText:SetPoint("BOTTOM", fs, "TOP", 0, 2)
		end
	elseif pos == "inside" then
		fs:SetPoint("BOTTOM", frame, "TOP", 0, 3)   -- (Text Position Inside: the key over the icon, as the game-drawn alerts have it; nothing under it)
	elseif R(totemId, "showTotemName") then
		fs:SetPoint("TOP", frame.totemText, "BOTTOM", 0, -2)
	elseif R(totemId, "showDebuffName") then
		fs:SetPoint("TOP", frame.debuffText, "BOTTOM", 0, -2)
	else
		fs:SetPoint("TOP", frame, "BOTTOM", 0, -4)
	end
	fs:SetTextColor(KeyCaptionColor(isKey))
	fs:SetText(text)
	fs:SetShown(not self:ReactiveEngineLive())
end

-- Work the keys out again (after the core's key scan, or a setting changed): the
-- host frames take the new text at once, the engine displays are rebuilt where
-- their caption changed (RebuildReactiveEngine waits for the end of a fight).
-- Nothing at all while Show Spell Keybind is off.
function SP:RefreshReactiveKeys()
	local sv = ShamanPower_ReactiveTotems
	if not (sv and self.ReactiveTotems) then return end
	local on = self:ReactiveAnyKeybind()   -- (any alert that shows its key: 3.0.8, each alert its own)
	if not on and not self.reactiveKeysShown then return end
	self.reactiveKeysShown = on or nil
	local changed = false
	for totemId, data in pairs(self.ReactiveTotems) do
		local words
		if on and R(totemId, "showSpellKeybind") and SPCompat.KnowsSpellID(data.showSpellID or data.totemSpellID) then
			words = KeyWords(ReactiveSpellKey(data)) or false
		end
		if reactiveKeyWords[totemId] ~= words then
			reactiveKeyWords[totemId] = words
			changed = true
		end
	end
	self:ReactiveKeyEventsOn(on)
	if not changed then return end
	self:RefreshReactiveKeyCaptions()
	-- the settings page lists the keys found (Reactive Totems > Spell Keybind)
	local reg = on and LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end

-- The captions again (the keys changed, or When No Key Is Bound did): each host's
-- copy at once (hidden while the game draws the alerts), and the game-drawn alerts
-- rebuilt, which waits for the end of a fight. Only the captions: the general
-- appearance update would show the hosts' own art (background, border, names)
-- with nothing in it, in a fight on WoW: Forever, until the rebuild.
function SP:RefreshReactiveKeyCaptions()
	for totemId, frame in pairs(self.reactiveFrames) do self:ReactiveHostKeyCaption(frame, totemId) end
	if self.reactiveEngineBuilt then self:RebuildReactiveEngine() end
end

-- One alert's key now, in words (its menu's Key Now)
function SP:ReactiveKeyNow(totemId)
	local words = reactiveKeyWords[totemId]
	if words then return words end
	if words == false then return "No Key Bound" end
	local data = self.ReactiveTotems[totemId]
	if data and not SPCompat.KnowsSpellID(data.showSpellID or data.totemSpellID) then return "Not Learned Yet" end
	return "No Key Bound"
end

-- For the settings page and /spreactive status: what each alert's totem has now.
function SP:ReactiveKeyStatus(sep)
	local parts = {}
	for _, totemId in ipairs({ "fear", "poison", "disease" }) do
		local data = self.ReactiveTotems[totemId]
		local words = reactiveKeyWords[totemId]
		local shown
		if words then
			shown = words
		elseif words == false then
			shown = "no key bound"
		else
			shown = "not learned yet"
		end
		parts[#parts + 1] = (data and (data.showName or data.totemName) or totemId) .. ": " .. shown   -- (the cure's, while it shows)
	end
	return table.concat(parts, sep or "   ")
end

-- The bar and binding events that can move a key, heard only while the feature
-- is on (the core hears them itself only while the bar buttons show keys).
-- Each one queues the core's coalesced key scan; the scan's hook below does the rest.
function SP:ReactiveKeyEventsOn(on)
	local f = self.reactiveKeyEvents
	if not f then
		if not on then return end
		f = CreateFrame("Frame")
		f:SetScript("OnEvent", function()
			if SP:IsOff() then return end
			if SP.QueueKeybindTextRefresh then SP:QueueKeybindTextRefresh() end
		end)
		self.reactiveKeyEvents = f
	end
	if on == (f.spOn or false) then return end
	f.spOn = on
	for _, event in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "SPELLS_CHANGED" }) do
		if on then f:RegisterEvent(event) else f:UnregisterEvent(event) end
	end
end

-- Every key scan the core runs (logins, bindings, bars, Keybind Mode, Keybind Shown)
-- ends in UpdateButtonKeybindText: the keys are worked out again from its fresh scan.
if type(SP.UpdateButtonKeybindText) == "function" then
	hooksecurefunc(SP, "UpdateButtonKeybindText", function() SP:RefreshReactiveKeys() end)
end

-- ============================================================================
-- Debuff Detection
-- ============================================================================

function SP:IsKnownFearDebuff(debuffName, spellID)
	if not issecretvalue(spellID) and spellID and self.FearSpellIDSet[spellID] then return true end
	if issecretvalue(debuffName) or not debuffName then return false end
	return self.FearSpellNames[debuffName] or false
end

-- The scan's answer lives in tables made once and refilled (a scan used to make
-- two to five new tables). Callers read it straight away and keep only strings.
local SCAN_UNITS = { "player", "party1", "party2", "party3", "party4" }
local SCAN_NONE = {}   -- (read-only)
local scanFound = {}
local scanHit = { fear = {}, poison = {}, disease = {} }
local function Hit(kind, name, icon, unit)
	local h = scanHit[kind]
	h.debuffName, h.debuffIcon, h.unit = name, icon, unit
	return h
end

-- An alert is for what you can do about it: Tremor Totem for fear, and for poison and disease the cleansing
-- totem or the spell that cures it (Cure Poison, Cure Disease). Until one of them is learned the alert
-- stays quiet, in a fight too. Read once for each alert, and again when the spellbook changes.
local REACTIVE_ANSWERS = {
	fear = { 8143 },            -- Tremor Totem
	poison = { 8166, 526 },     -- Poison Cleansing Totem, Cure Poison
	disease = { 8170, 2870 },   -- Disease Cleansing Totem, Cure Disease
}
local reactiveAnswer = {}
function SP:ReactiveCanAnswer(totemId)
	local known = reactiveAnswer[totemId]
	if known ~= nil then return known end
	known = false
	for _, id in ipairs(REACTIVE_ANSWERS[totemId] or {}) do
		if SPCompat.KnowsSpellID(id) then known = true break end   -- by spell ID, any rank
	end
	reactiveAnswer[totemId] = known
	return known
end
local learnFrame = CreateFrame("Frame")
learnFrame:RegisterEvent("SPELLS_CHANGED")
-- (3.0.9.20) the totem just learned takes the cure's place on its alert: the drawn alerts take the
-- new icon, name and key (the game-drawn ones are built again, after a fight if in one)
function SP:ReactiveShownRefresh()
	if not self:ReactiveShownUpdate() then return end
	for totemId, frame in pairs(self.reactiveFrames or {}) do
		local data = self.ReactiveTotems[totemId]
		if data and frame.icon then frame.icon:SetTexture(data.showIcon) end
		if data and frame.totemText then frame.totemText:SetText(data.showName) end
	end
	if self.RefreshReactiveKeys then self:RefreshReactiveKeys() end
	if self.reactiveEngineBuilt and self.RebuildReactiveEngine then self:RebuildReactiveEngine() end
end
learnFrame:SetScript("OnEvent", function()
	wipe(reactiveAnswer)
	SP:ReactiveShownRefresh()
	if SP.reactiveEventsSetup then SP:UpdateReactiveTotemDisplay() end   -- (an alert shown for a spell no longer known goes; one just learned can show)
end)

-- ============================================================================
-- Who the alerts are for (3.0.9.26): Only Warn About People Near Me / Only Warn About Me
-- ============================================================================
-- A CurseForge comment 12-25, sayanel (Discord help 12-19: "In a BG the cleansing totem alert pops all the time even
-- if I'm super far away from the target") and Didonko (Discord 12-17); the owner picked both, in the Behavior band
-- next to Only Alert in Dungeons, Raids, and Battlegrounds, both off to start. They cover the drawn alerts, the
-- game-drawn ones (WoW: Forever), the sound and the Reactive Totems Bar's light. Your own alerts always show.
-- "Near" is within reach of the alert's totem (the game's spell data: Tremor Totem 30 yards on both games; Poison and
-- Disease Cleansing Totem 30 on WoW: Forever, 20 on TBC Anniversary), measured from you, readable in fights out in
-- the world (the core's totem range reads it the same way). Inside dungeons and raids the game gives out no
-- positions: there it is a 30-yard spell's range from you (Water Breathing, then Water Walking: 30 yards on both
-- games, no cooldown of their own). Anything the game won't say counts as near, so no alert is ever lost.
local NEAR = {
	reach = { fear = 30, poison = SPCompat.FOREVER and 30 or 20, disease = SPCompat.FOREVER and 30 or 20 },
	spells = { 131, 546 },
	ids = { "fear", "poison", "disease" },
	sig = nil,     -- what the watch saw last (one number)
	watching = false,
	-- the last answer per unit and alert: someone standing right at the edge doesn't flicker (2 yards each way)
	was = { party1 = {}, party2 = {}, party3 = {}, party4 = {} },
	MARGIN = 2,
}
local function NearPos(unit)
	if not UnitPosition then return nil end
	local ok, y, x, _, map = pcall(UnitPosition, unit)
	if not ok or issecretvalue(x) or issecretvalue(y) or issecretvalue(map) then return nil end
	if type(x) ~= "number" or type(y) ~= "number" then return nil end
	return x, y, map
end
-- one look at a unit: its distance squared from you (plain), or no distance and the answer without one (false: far,
-- true: near or the game won't say). px, py, pmap: your own position, read once by the caller.
local function NearMeasure(unit, px, py, pmap)
	-- out of sight (the game draws nobody past about 100 yards): far
	local okv, visible = pcall(UnitIsVisible, unit)
	if okv and not issecretvalue(visible) and not visible then return nil, false end
	local ux, uy, umap = NearPos(unit)
	if px and ux and pmap == umap then
		local dx, dy = px - ux, py - uy
		return dx * dx + dy * dy
	end
	local fn = (C_Spell and C_Spell.IsSpellInRange) or rawget(_G, "IsSpellInRange")
	if fn then
		for _, sid in ipairs(NEAR.spells) do
			local name = GetSpellInfo(sid)
			local ok, v = pcall(fn, name or sid, unit)
			if ok and not issecretvalue(v) and v ~= nil then return nil, (v == true or v == 1) end
		end
	end
	return nil, true
end
-- the answer for one alert from a look (a distance gets the edge margin, by the last answer)
local function NearDecide(unit, id, d2, answer)
	local was = NEAR.was[unit]
	if not d2 then
		if was then was[id] = answer end
		return answer
	end
	local r = NEAR.reach[id] or 30
	local last = was and was[id]
	if last == true then r = r + NEAR.MARGIN elseif last == false then r = r - NEAR.MARGIN end
	local near = d2 <= r * r
	if was then was[id] = near end
	return near
end
-- true / false: within reach of the alert's totem (id) from you; an answer the game keeps to itself counts as near
function SP:ReactiveUnitNear(unit, id)
	if unit == "player" then return true end
	local px, py, pmap = NearPos("player")
	local d2, answer = NearMeasure(unit, px, py, pmap)
	return NearDecide(unit, id, d2, answer)
end
-- may this unit's alert (id) show, by the two switches?
function SP:ReactiveUnitWanted(unit, id)
	if unit == "player" then return true end
	local sv = ShamanPower_ReactiveTotems
	if not sv then return true end
	if sv.onlyAboutMe then return false end
	if sv.onlyNearMe then return self:ReactiveUnitNear(unit, id) end
	return true
end

-- The watch: who is near changes as people move, with no event for it. Twice a second, only while it matters: Only
-- Warn About People Near Me on, someone in your party, and a party member carrying something an alert is about (the
-- scan saw it), or a fight on WoW: Forever, where the game draws the alerts and keeps the debuffs to itself.
local function NearWatchNeeded()
	local sv = ShamanPower_ReactiveTotems
	if not (sv and sv.enabled and sv.onlyNearMe and not sv.onlyAboutMe) or SP:IsOff() then return false end
	-- where no alert can show: Only Alert in Dungeons, Raids, and Battlegrounds outside one, or every alert untracked
	if sv.onlyInInstance and not IsInInstance() then return false end
	if sv.trackFear == false and sv.trackPoison == false and sv.trackDisease == false then return false end
	if not (UnitExists("party1") or UnitExists("party2") or UnitExists("party3") or UnitExists("party4")) then return false end
	if SP.reactivePartyHit then return true end
	if SP.reactiveEngineBuilt and (InCombatLockdown() or (SPCompat.AurasUnreadable and SPCompat.AurasUnreadable())) then return true end
	return false
end
local function NearWatchPass()
	if not NearWatchNeeded() then SP:ReactiveNearSync() return end
	-- your position once, each party member's once, then each alert's reach
	local px, py, pmap = NearPos("player")
	local sig, bit = 0, 1
	for i = 2, #SCAN_UNITS do
		local unit = SCAN_UNITS[i]
		local d2, answer = nil, false
		local exists = UnitExists(unit)
		if exists then d2, answer = NearMeasure(unit, px, py, pmap) end
		for _, id in ipairs(NEAR.ids) do
			if exists and NearDecide(unit, id, d2, answer) then sig = sig + bit end
			bit = bit * 2
		end
	end
	if sig == NEAR.sig then return end
	NEAR.sig = sig
	if SP.reactiveEngineBuilt then
		SP:ApplyReactiveEngineVisibility()
		if SP.ApplyReactiveBarLights then SP:ApplyReactiveBarLights() end
	end
	if SP.reactiveEventsSetup then SP:UpdateReactiveTotemDisplay() end
end
function SP:ReactiveNearSync()
	local need = NearWatchNeeded()
	if need == NEAR.watching or not self.RegisterUpdateSubsystem then return end
	NEAR.watching = need
	if not NEAR.registered then
		NEAR.registered = true
		self:RegisterUpdateSubsystem("reactiveNear", 0.5, NearWatchPass)
	end
	if need then
		NEAR.sig = nil
		self:EnableUpdateSubsystem("reactiveNear")
	else
		self:DisableUpdateSubsystem("reactiveNear")
	end
end
function SP:ReactiveNearWatching() return NEAR.watching end
-- the party changed: nobody's last answer carries over to whoever is in that slot now
function SP:ReactiveNearForget()
	for _, w in pairs(NEAR.was) do wipe(w) end
end

-- the scan's end: what it found, and whether a party member carries anything an alert is about (near or not: the watch)
local function ScanEnd(found, anyFound, partyHit)
	SP.reactiveAnyFound = anyFound
	SP.reactivePartyHit = partyHit
	SP:ReactiveNearSync()
	return found
end

function SP:ScanForReactiveDebuffs()
	local sv = ShamanPower_ReactiveTotems
	if not sv or not sv.enabled then return ScanEnd(SCAN_NONE, false, false) end

	if sv.onlyInInstance then
		local inInstance = IsInInstance()
		if not inInstance then return ScanEnd(SCAN_NONE, false, false) end
	end

	local found = scanFound
	found.fear, found.poison, found.disease = nil, nil, nil
	local wantFear = sv.trackFear and self:ReactiveCanAnswer("fear")
	local wantPoison = sv.trackPoison and self:ReactiveCanAnswer("poison")
	local wantDisease = sv.trackDisease and self:ReactiveCanAnswer("disease")
	if not (wantFear or wantPoison or wantDisease) then return ScanEnd(SCAN_NONE, false, false) end
	local aboutMe = sv.onlyAboutMe
	local partyHit = false

	-- Scan player and party members only (totems are party-wide, not raid-wide)
	for _, unit in ipairs(SCAN_UNITS) do
		if UnitExists(unit) and not UnitIsDeadOrGhost(unit) and (unit == "player" or not aboutMe) then
			for i = 1, 40 do
				local name, icon, _, debuffType, _, _, _, _, _, spellID = UnitDebuff(unit, i)
				if issecretvalue(name) or issecretvalue(spellID) or issecretvalue(debuffType) then break end
				if not name then break end

				-- Fear/Charm
				if wantFear and not found.fear then
					if debuffType == "Fear" or debuffType == "Charm" or debuffType == "Horrify"
						or self:IsKnownFearDebuff(name, spellID) then
						if unit ~= "player" then partyHit = true end
						if self:ReactiveUnitWanted(unit, "fear") then found.fear = Hit("fear", name, icon, unit) end
					end
				end

				-- Poison
				if wantPoison and not found.poison and debuffType == "Poison" then
					if unit ~= "player" then partyHit = true end
					if self:ReactiveUnitWanted(unit, "poison") then found.poison = Hit("poison", name, icon, unit) end
				end

				-- Disease
				if wantDisease and not found.disease and debuffType == "Disease" then
					if unit ~= "player" then partyHit = true end
					if self:ReactiveUnitWanted(unit, "disease") then found.disease = Hit("disease", name, icon, unit) end
				end

				-- Early exit if we found all types
				if (found.fear or not wantFear) and (found.poison or not wantPoison) and (found.disease or not wantDisease) then
					return ScanEnd(found, true, partyHit)
				end
			end
		end
	end

	return ScanEnd(found, (found.fear or found.poison or found.disease) and true or false, partyHit)
end

-- ============================================================================
-- Display Updates
-- ============================================================================

-- Totem state by addon element (1 Earth, 2 Fire, 3 Water, 4 Air). The core's
-- resolver handles clients that fill slots in cast order; otherwise the fixed
-- slot map applies (WoW slot 1 is Fire, slot 2 is Earth).
local function ElementTotemInfo(element)
	if ShamanPower.GetElementTotemInfo then return ShamanPower:GetElementTotemInfo(element) end
	return GetTotemInfo(ShamanPower.ElementToSlot[element])
end

function SP:UpdateReactiveTotemDisplay()
	-- Skip updates during positioning mode
	if self.reactivePositioningMode then return end

	-- Setup-wizard preview: don't let live scans overwrite the sample data.
	if self.reactiveDemoActive then return end

	local sv = ShamanPower_ReactiveTotems
	if self:ReactiveEngineLive() then
		-- The engine draws the alerts (below). The host frames are anchors only,
		-- and the sound is the one thing left to the scan, while it can read.
		self:SetReactiveHostMode()
		self:ApplyReactiveEngineVisibility()
		local readable = not (SPCompat and SPCompat.AurasUnreadable and SPCompat.AurasUnreadable())
		-- (3.0.9.26) Only Warn About People Near Me: whether a party member carries anything (the scan) starts the watch
		if sv and sv.enabled and sv.onlyNearMe and readable and not self:IsOff() and not self:ReactiveAnyOpt("playSound") then
			self:ScanForReactiveDebuffs()
		else
			self:ReactiveNearSync()
		end
		if sv and sv.enabled and self:ReactiveAnyOpt("playSound") and not self:IsOff() and readable then
			local found = self:ScanForReactiveDebuffs()
			for totemId, frame in pairs(self.reactiveFrames) do
				local hit = found[totemId]
				if hit and totemId == "fear" and hit.unit ~= "player" then hit = nil end   -- Tremor: you only, as drawn
				-- (3.0.9.13) its totem is down and Hide When Totem Active hides the alert: no sound either (the
				-- alert's own check, ReactiveShouldShow; a player heard it with the alert hidden)
				if hit and R(totemId, "hideWhenTotemActive") then
					local data = self.ReactiveTotems[totemId]
					local element = data and data.totemElement
					if element then
						local haveTotem, totemName = ElementTotemInfo(element)
						if not issecretvalue(haveTotem) and not issecretvalue(totemName) and haveTotem
							and SPCompat.TotemNameMatches(totemName, data.totemSpellID, data.totemName) then
							hit = nil
						end
					end
				end
				if hit then
					if not frame.soundPlayed and R(totemId, "playSound") then
						self:PlayReactiveSound(totemId)
						frame.soundPlayed = true
					end
				else
					frame.soundPlayed = nil
				end
			end
		end
		return
	end
	if not sv or not sv.enabled or self:IsOff() then
		self:ReactiveNearSync()   -- (3.0.9.26) the watch stops
		-- Hide all frames
		for id, frame in pairs(self.reactiveFrames) do
			frame:Hide()
			if self.ReactiveBarScanLit then self:ReactiveBarScanLit(id, nil) end   -- (3.0.9.26) the bar's light too
		end
		return
	end

	local found = self:ScanForReactiveDebuffs()

	-- Update each totem frame based on whether that debuff type is present
	for totemId, totemData in pairs(self.ReactiveTotems) do
		local frame = self.reactiveFrames[totemId]
		if not frame then
			frame = self:CreateReactiveTotemFrame(totemId)
		end

		local debuffData = found[totemId]

		-- Check if relevant totem is already active
		if debuffData and R(totemId, "hideWhenTotemActive") then
			local element = totemData.totemElement
			if element then
				local haveTotem, totemName = ElementTotemInfo(element)
				if not issecretvalue(haveTotem) and not issecretvalue(totemName) and haveTotem
					and SPCompat.TotemNameMatches(totemName, totemData.totemSpellID, totemData.totemName) then
					debuffData = nil
				end
			end
		end
		-- (3.0.9.26) the Reactive Totems Bar's light (Cast the Totem) follows the alert
		if self.ReactiveBarScanLit then self:ReactiveBarScanLit(totemId, debuffData) end

		if debuffData then
			-- Show unit name and debuff name (the text only rewritten when it changes)
			local unitName = UnitName(debuffData.unit) or debuffData.unit
			if frame.currentDebuffName ~= debuffData.debuffName or frame.currentUnit ~= debuffData.unit
				or frame.currentUnitName ~= unitName then
				if debuffData.unit == "player" then
					frame.debuffText:SetText(debuffData.debuffName)
				else
					frame.debuffText:SetText(unitName .. ": " .. debuffData.debuffName)
				end
			end
			frame.currentDebuffName = debuffData.debuffName
			frame.currentUnit = debuffData.unit
			frame.currentUnitName = unitName

			-- Glow
			if R(totemId, "showGlow") then
				frame.glow:Show()
				frame.glowAnim:Play()
				SP:ProcGlowStart(frame, frame.glowRGB[1], frame.glowRGB[2], frame.glowRGB[3], "rt")
			else
				frame.glow:Hide()
				frame.glowAnim:Stop()
				SP:ProcGlowStop(frame, "rt")
			end

			-- Sound (only once per debuff application)
			if R(totemId, "playSound") and not frame.soundPlayed then
				self:PlayReactiveSound(totemId)
				frame.soundPlayed = true
			end

			frame:Show()
		else
			-- Hide this totem's frame
			frame.glowAnim:Stop()
			frame.glow:Hide()
			SP:ProcGlowStop(frame, "rt")
			frame.currentDebuffName = nil
			frame.soundPlayed = nil
			frame:Hide()
		end
	end
end

-- ============================================================================
-- Engine-drawn alerts (secrets regime: Forever / retail)
-- ============================================================================
-- In combat the scan above reads nothing (party debuffs are blocked), which is
-- the only time a cleansing call matters. An AuraContainer bound to each unit
-- (player, party1-4) shows its own copy of the alert art whenever that unit
-- carries a matching debuff and hides it the moment the debuff is gone, in
-- combat, with no reads: poison and disease by dispel type (a filter the
-- client does not tie to spell identity), fear by the client's CROWD_CONTROL
-- class. That class covers every crowd-control effect and the client offers
-- no fear-only filter, so the Tremor alert is built for you only and shown only
-- while your loss-of-control list says fear, charm or sleep (another player's is
-- secret, so their roots and stuns would read as fears). The debuff's own icon and time left are painted by the engine;
-- the unit's name is static text set when the display is built (party names
-- are public out of combat). The sound cannot come from the engine (a sound
-- registration is per spell ID), so it plays only while the scan can read.
-- Built out of combat only; a rebuild asked for in a fight waits for regen.
SP.reactiveEngine = {}     -- [totemId][unitIndex] = { container = frame, key = string }
local reactivePending = false
local REACTIVE_UNITS = { "player", "party1", "party2", "party3", "party4" }
local REACTIVE_TRACK = { fear = "trackFear", poison = "trackPoison", disease = "trackDisease" }

local function ReactiveEngineAvailable()
	return SPCompat ~= nil and SPCompat.secretsRegime == true and C_AddOns ~= nil and C_AddOns.LoadAddOn ~= nil
end

-- true while the engine's displays are the live alerts
function SP:ReactiveEngineLive()
	return self.reactiveEngineBuilt == true and not self.reactivePositioningMode and not self.reactiveDemoActive
		and not self.reactiveTestActive
end

-- Everything about the art the display was built with; a change rebuilds it.
-- (each alert its own, 3.0.8)
local function ReactiveAppearanceKey(id)
	return table.concat({ tostring(R(id, "iconSize") or 64), tostring(R(id, "hideBackground") and 1 or 0), tostring(R(id, "hideBorder") and 1 or 0),
		tostring(R(id, "showGlow") ~= false and 1 or 0), tostring(R(id, "glowIntensity") or 0.8), tostring(R(id, "fontSize") or 14),
		tostring(R(id, "fontOutline") and 1 or 0), tostring(R(id, "showDebuffName") ~= false and 1 or 0), tostring(R(id, "showTotemName") ~= false and 1 or 0),
		tostring(R(id, "showDebuffIcon") and 1 or 0), tostring(R(id, "textPos") or "below"),   -- (3.0.9.26: Text Position)
		tostring(SP.ReactiveTotems[id] and SP.ReactiveTotems[id].showSpellID) }, "|")   -- (3.0.9.20) the totem or the cure
end

local function ReactiveShouldShow(totemId)
	local sv = ShamanPower_ReactiveTotems
	if not sv or not sv.enabled or SP:IsOff() then return false end
	if SP.reactivePositioningMode or SP.reactiveDemoActive then return false end
	if sv[REACTIVE_TRACK[totemId]] == false then return false end
	if not SP:ReactiveCanAnswer(totemId) then return false end   -- nothing learned that answers it
	if sv.onlyInInstance and not IsInInstance() then return false end
	if R(totemId, "hideWhenTotemActive") then
		local data = SP.ReactiveTotems[totemId]
		local haveTotem, totemName = ElementTotemInfo(data.totemElement)
		if not issecretvalue(haveTotem) and not issecretvalue(totemName) and haveTotem
			and SPCompat.TotemNameMatches(totemName, data.totemSpellID, data.totemName) then
			return false
		end
	end
	return true
end

-- Your Tremor alert: CROWD_CONTROL also covers roots, stuns and more, but for you the
-- game says what kind of control it is, in combat too (the player's loss-of-control
-- list is secret only for other units). It shows for fear, charm or sleep (and
-- horror, as the scan counts it); anything unreadable shows it, as before.
-- (3.0.9.7) Build 70790 hides your own kind too, out in the world as well (the owner's
-- probe 11-06: every root read SECRET), so every root showed it. Its priority stays
-- readable: fear and sheep read 5 (full loss of control), a root 1 (measured 10-02). A
-- hidden kind shows it at 5 or more only; sheep and stuns still do (nothing readable tells
-- them from fear).
local TREMOR_LOC_TYPES = { FEAR = true, FEAR_MECHANIC = true, CHARM = true, POSSESS = true }
local function PlayerTremorBreakable()
	local L = C_LossOfControl
	if not (L and L.GetActiveLossOfControlDataCount and L.GetActiveLossOfControlData) then return true end
	local n = L.GetActiveLossOfControlDataCount()
	if issecretvalue(n) or type(n) ~= "number" then return true end
	local sleep, horror = _G.LOSS_OF_CONTROL_DISPLAY_SLEEP, _G.LOSS_OF_CONTROL_DISPLAY_HORROR
	for i = 1, n do
		local d = L.GetActiveLossOfControlData(i)
		if d then
			local t, text = d.locType, d.displayText
			if issecretvalue(t) or issecretvalue(text) then
				local p = d.priority
				if issecretvalue(p) or type(p) ~= "number" or p >= 5 then return true end
			elseif TREMOR_LOC_TYPES[t] or (text ~= nil and (text == sleep or text == horror)) then
				return true
			end
		end
	end
	return false
end

function SP:ApplyReactiveEngineVisibility()
	if not self.reactiveEngineBuilt then return end
	for totemId, list in pairs(self.reactiveEngine) do
		local show = ReactiveShouldShow(totemId)
		for i, slot in pairs(list) do
			local c = slot.container
			local on = show
			if on and i == 1 and totemId == "fear" then on = PlayerTremorBreakable() end   -- slot 1 is you
			if on and i > 1 and c then on = self:ReactiveUnitWanted(REACTIVE_UNITS[i], totemId) end   -- (3.0.9.26) Only Warn About Me / People Near Me
			if c and c:IsShown() ~= on then c:SetShown(on) end
		end
	end
end

-- In engine mode the host frame is an anchor: its own art shows only for
-- positioning and the wizard demo; the engine's copies are the live alerts.
function SP:SetReactiveHostMode()
	if not self.reactiveEngineBuilt then return end
	local live = self:ReactiveEngineLive()
	for id, frame in pairs(self.reactiveFrames) do
		if live then
			frame.bg:Hide(); frame.icon:Hide(); frame.borderFrame:Hide()
			frame.glow:Hide(); frame.glowAnim:Stop(); SP:ProcGlowStop(frame, "rt")
			frame.debuffText:Hide(); frame.totemText:Hide()
			if frame.keyText then frame.keyText:Hide() end
			frame:EnableMouse(false)
			frame:SetAlpha(R(id, "opacity") or 1.0)
			frame:Show()
		elseif not frame.icon:IsShown() then
			frame.icon:Show()
			frame.bg:SetShown(not R(id, "hideBackground"))
			frame.borderFrame:SetShown(not R(id, "hideBorder"))
			frame.debuffText:SetShown(R(id, "showDebuffName") and true or false)
			frame.totemText:SetShown(R(id, "showTotemName") and true or false)
			if frame.keyText then frame.keyText:SetShown((frame.keyText:GetText() or "") ~= "") end
			frame:EnableMouse(true)
		end
	end
end

local reactiveLog = {}   -- one line per display built or refused, for /spreactive status

local function BuildReactiveContainer(totemId, unitIndex, host)
	local data = SP.ReactiveTotems[totemId]
	local unit = REACTIVE_UNITS[unitIndex]
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
	if not ok or not container then
		reactiveLog[#reactiveLog + 1] = totemId .. "/" .. unit .. " create: " .. tostring(container)
		if SPCompat.Trace then SPCompat.Trace("REACTIVE container %s/%s create failed: %s", totemId, unit, tostring(container)) end
		return nil
	end
	container:SetAllPoints(host)
	container:SetFrameLevel(host:GetFrameLevel() + 5)
	local filter, options = "HARMFUL", {}
	if totemId == "fear" then
		filter = "HARMFUL|CROWD_CONTROL"
	elseif totemId == "poison" then
		options.candidateFilters = { includeDispelTypes = { Poison = true } }
	else
		options.candidateFilters = { includeDispelTypes = { Disease = true } }
	end
	-- decided now, drawn by the engine later
	local size = R(totemId, "iconSize") or 64
	local c = data.color
	local fontSize = R(totemId, "fontSize") or 14
	local outline = R(totemId, "fontOutline") and "OUTLINE" or ""
	local hideBackground, hideBorder, showGlow = R(totemId, "hideBackground"), R(totemId, "hideBorder"), R(totemId, "showGlow")
	local glowIntensity, showDebuffIcon = R(totemId, "glowIntensity"), R(totemId, "showDebuffIcon")
	local showDebuffName, showTotemName = R(totemId, "showDebuffName"), R(totemId, "showTotemName")
	local label = (unit == "player") and "You" or (UnitName(unit) or unit)
	local lr, lg, lb = c.r, c.g, c.b
	local _, class = UnitClass(unit)
	if class and RAID_CLASS_COLORS[class] then
		lr, lg, lb = RAID_CLASS_COLORS[class].r, RAID_CLASS_COLORS[class].g, RAID_CLASS_COLORS[class].b
	end
	local caption, captionIsKey = SP:ReactiveKeyCaption(totemId)   -- Show Spell Keybind ("" = none)
	local kr, kg, kb = KeyCaptionColor(captionIsKey)
	-- (3.0.9.26) Text Position: Below (today), Above, or Inside (smaller, outlined, the totem name wrapped to the icon)
	local textPos = TextPos(totemId)
	local whoSize, totemSize, textOutline = fontSize, fontSize - 2, outline
	if textPos == "inside" then
		whoSize, totemSize = InsideSizes(fontSize)
		textOutline = "OUTLINE"
	end
	options.initializeFrame = function(button)
		button:ClearAllPoints()
		button:SetAllPoints(host)
		if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end
		if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, false) end
		if not hideBackground then
			local bg = button:CreateTexture(nil, "BACKGROUND")
			bg:SetAllPoints(button)
			bg:SetColorTexture(0, 0, 0, 0.6)
		end
		local icon = button:CreateTexture(nil, "ARTWORK")
		icon:SetPoint("TOPLEFT", 3, -3)
		icon:SetPoint("BOTTOMRIGHT", -3, 3)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icon:SetTexture(data.showIcon or data.icon)
		if not hideBorder then
			local border = CreateFrame("Frame", nil, button, "BackdropTemplate")
			border:SetPoint("TOPLEFT", -2, 2)
			border:SetPoint("BOTTOMRIGHT", 2, -2)
			border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
			border:SetBackdropBorderColor(c.r, c.g, c.b, 1)
		end
		if showGlow ~= false then
			local glow = button:CreateTexture(nil, "OVERLAY", nil, 1)
			glow:SetPoint("TOPLEFT", -12, 12)
			glow:SetPoint("BOTTOMRIGHT", 12, -12)
			glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
			glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
			if SP.ShapeGlow then SP:ShapeGlow(glow, "alert") end   -- Glow Shape
			glow:SetBlendMode("ADD")
			glow:SetVertexColor(c.r, c.g, c.b)
			glow:SetAlpha(0.2)
			local ag = glow:CreateAnimationGroup()
			ag:SetLooping("REPEAT")
			local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.2); a1:SetToAlpha(glowIntensity or 0.8); a1:SetDuration(0.4); a1:SetOrder(1)
			local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(glowIntensity or 0.8); a2:SetToAlpha(0.2); a2:SetDuration(0.4); a2:SetOrder(2)
			ag:Play()
		end
		-- the debuff itself: its icon as a badge hanging off the corner, painted
		-- by the engine; a dark edge keeps it from reading as a copy of the totem.
		-- Opt-in: off, the badge is still registered (the engine wants an icon
		-- region) but stays invisible.
		local badge = CreateFrame("Frame", nil, button)
		if not showDebuffIcon then badge:SetAlpha(0) end
		local dsize = math.floor(size * 0.4)
		badge:SetSize(dsize, dsize)
		badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 6, -6)
		badge:SetFrameLevel(button:GetFrameLevel() + 3)
		local edge = badge:CreateTexture(nil, "BACKGROUND")
		edge:SetPoint("TOPLEFT", -2, 2)
		edge:SetPoint("BOTTOMRIGHT", 2, -2)
		edge:SetColorTexture(0, 0, 0, 1)
		local debuff = badge:CreateTexture(nil, "ARTWORK")
		debuff:SetAllPoints(badge)
		debuff:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		pcall(button.SetIcon, button, debuff)
		-- who and how long: one row per unit, so several alerts read as a list
		local carrier = CreateFrame("Frame", nil, button)
		carrier:SetAllPoints(button)
		local who
		if showDebuffName ~= false then
			who = carrier:CreateFontString(nil, "OVERLAY")
			SP:SetSPFont(who, "alerts", whoSize, textOutline)
			SP:SPFontGameOwned(who)   -- (on the game's button: a font change waits out fights and hidden auras)
			if textPos == "inside" then
				who:SetPoint("BOTTOM", button, "CENTER", 0, 1 + (unitIndex - 1) * (whoSize + 2))
			elseif textPos == "below" then
				who:SetPoint("TOP", button, "BOTTOM", 0, -4 - (unitIndex - 1) * (fontSize + 2))
			end   -- (Above: placed over the totem name, below)
			who:SetTextColor(lr, lg, lb)
			who:SetShadowColor(0, 0, 0, 1)
			who:SetShadowOffset(1, -1)
			who:SetText(label)
			local left = carrier:CreateFontString(nil, "OVERLAY")
			SP:SetSPFont(left, "alerts", whoSize, textOutline)
			SP:SPFontGameOwned(left)
			left:SetPoint("LEFT", who, "RIGHT", 4, 0)
			left:SetTextColor(1, 1, 1)
			left:SetShadowColor(0, 0, 0, 1)
			left:SetShadowOffset(1, -1)
			pcall(button.SetDurationText, button, left, {})
		end
		-- the key that casts this totem (Show Spell Keybind), directly under its
		-- name: the name moves up to make room. Plain text, set now.
		local keyLine
		if caption ~= "" then
			keyLine = carrier:CreateFontString(nil, "OVERLAY")
			SP:SetSPFont(keyLine, "alerts", fontSize - 2, outline)
			SP:SPFontGameOwned(keyLine)
			keyLine:SetPoint("BOTTOM", button, "TOP", 0, 3)   -- (every Text Position: over the icon, never under it)
			keyLine:SetJustifyH("CENTER")
			keyLine:SetTextColor(kr, kg, kb)
			keyLine:SetShadowColor(0, 0, 0, 1)
			keyLine:SetShadowOffset(1, -1)
			keyLine:SetText(caption)
		end
		local totem
		if showTotemName ~= false then
			totem = carrier:CreateFontString(nil, "OVERLAY")
			SP:SetSPFont(totem, "alerts", totemSize, textOutline)
			SP:SPFontGameOwned(totem)
			if textPos == "inside" then
				-- wrapped to the icon, never cut off
				totem:SetWidth(math.max(8, size - 6))
				totem:SetWordWrap(true)
				totem:SetJustifyH("CENTER")
				totem:SetPoint("TOP", button, "CENTER", 0, -1)
			elseif keyLine then
				totem:SetPoint("BOTTOM", keyLine, "TOP", 0, 2)
			else
				totem:SetPoint("BOTTOM", button, "TOP", 0, 3)
			end
			totem:SetText(data.showName or data.totemName)
			totem:SetTextColor(1, 0.82, 0)
			totem:SetShadowColor(0, 0, 0, 1)
			totem:SetShadowOffset(1, -1)
		end
		-- Above: who and how long over all of it, one row per unit going up
		if who and textPos == "above" then
			local base = totem or keyLine
			if base then
				who:SetPoint("BOTTOM", base, "TOP", 0, 2 + (unitIndex - 1) * (fontSize + 2))
			else
				who:SetPoint("BOTTOM", button, "TOP", 0, 3 + (unitIndex - 1) * (fontSize + 2))
			end
		end
	end
	local okAdd, err = pcall(container.AddAuraSlot, container, "alert", filter, options)
	if not okAdd then
		reactiveLog[#reactiveLog + 1] = totemId .. "/" .. unit .. " slot: " .. tostring(err)
		if SPCompat.Trace then SPCompat.Trace("REACTIVE AddAuraSlot %s/%s failed: %s", totemId, unit, tostring(err)) end
		container:Hide()
		return nil
	end
	local okU, errU = pcall(container.SetUnit, container, unit)
	local okE, errE = pcall(container.SetEnabled, container, true)
	local okA, errA = pcall(container.UpdateAllAuras, container)
	reactiveLog[#reactiveLog + 1] = ("%s/%s ok (unit %s, enable %s, update %s)"):format(totemId, unit,
		okU and "ok" or tostring(errU), okE and "ok" or tostring(errE), okA and "ok" or tostring(errA))
	container:Hide()   -- ApplyReactiveEngineVisibility decides
	return container
end

-- /spreactive status: what the engine displays are doing, for testing on the beta.
function SP:ReactiveEngineReport()
	local sv = ShamanPower_ReactiveTotems
	self:Print(("Reactive engine: available=%s built=%s live=%s combat=%s enabled=%s instanceOnly=%s hideWhenTotem=%s"):format(
		tostring(ReactiveEngineAvailable()), tostring(self.reactiveEngineBuilt), tostring(self:ReactiveEngineLive()),
		tostring(InCombatLockdown()), tostring(sv and sv.enabled), tostring(sv and sv.onlyInInstance), tostring(sv and sv.hideWhenTotemActive)))
	-- (3.0.9.26) Only Warn About People Near Me / About Me, and each party member's answer now
	local near = {}
	for i = 2, #REACTIVE_UNITS do
		local u = REACTIVE_UNITS[i]
		if UnitExists(u) then near[#near + 1] = u .. "=" .. (self:ReactiveUnitNear(u, "poison") and "near" or "far") end
	end
	self:Print(("  nearMe=%s aboutMe=%s watching=%s  %s"):format(tostring(sv and sv.onlyNearMe), tostring(sv and sv.onlyAboutMe),
		tostring(self:ReactiveNearWatching()), table.concat(near, " ")))
	self:Print(("  look: size=%s glow=%s debuffName=%s totemName=%s font=%s border=%s background=%s"):format(
		tostring(sv and sv.iconSize), tostring(sv and sv.showGlow), tostring(sv and sv.showDebuffName), tostring(sv and sv.showTotemName),
		tostring(sv and sv.fontSize), tostring(not (sv and sv.hideBorder)), tostring(not (sv and sv.hideBackground))))
	if sv and sv.showSpellKeybind then
		self:Print(("  keys (%s): %s"):format(sv.noKeyText == "show" and "No Key Bound shown" or "nothing when unbound", self:ReactiveKeyStatus()))
	end
	for totemId in pairs(self.ReactiveTotems) do
		local host = self.reactiveFrames[totemId]
		local parts = {}
		for i, unit in ipairs(REACTIVE_UNITS) do
			local slot = self.reactiveEngine[totemId] and self.reactiveEngine[totemId][i]
			local c = slot and slot.container
			parts[#parts + 1] = unit .. "=" .. (c and (c:IsShown() and "shown" or "hidden") or "-")
		end
		self:Print(("  %s: shouldShow=%s host=%s track=%s  %s"):format(totemId, tostring(ReactiveShouldShow(totemId)),
			host and (host:IsShown() and "shown" or "hidden") or "none", tostring(sv and sv[REACTIVE_TRACK[totemId]]), table.concat(parts, " ")))
	end
	self:Print("  built: " .. (#reactiveLog > 0 and table.concat(reactiveLog, "; ") or "(nothing built yet)"))
end

-- Build, or rebuild where a unit's name / class or the art changed. Cheap when
-- nothing changed (one key per display), so options and roster code call it freely.
function SP:RebuildReactiveEngine()
	if not ReactiveEngineAvailable() then return end
	if self:IsOff() then return end   -- ShamanPower switched off: built when it comes back on
	if InCombatLockdown() then reactivePending = true return end
	reactivePending = false
	pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
	local built = false
	for totemId in pairs(self.ReactiveTotems) do
		local host = self.reactiveFrames[totemId] or self:CreateReactiveTotemFrame(totemId)
		local look = ReactiveAppearanceKey(totemId)
		if host then
			self.reactiveEngine[totemId] = self.reactiveEngine[totemId] or {}
			local list = self.reactiveEngine[totemId]
			local caption = self:ReactiveKeyCaption(totemId)   -- its key changed: this totem's displays are built again
			for i, unit in ipairs(REACTIVE_UNITS) do
				local exists = UnitExists(unit)
				local _, class = UnitClass(unit)
				local key = (exists and ((UnitName(unit) or "?") .. "/" .. tostring(class)) or "-") .. "|" .. look
				if caption ~= "" then key = key .. "|" .. caption end
				local slot = list[i]
				if not slot or slot.key ~= key then
					if slot and slot.container then
						pcall(slot.container.SetEnabled, slot.container, false)
						slot.container:Hide()
					end
					local wanted = totemId ~= "fear" or i == 1   -- Tremor: you only (see above)
					list[i] = { container = exists and wanted and BuildReactiveContainer(totemId, i, host) or nil, key = key }
				end
				if list[i].container then built = true end
			end
		end
	end
	self.reactiveEngineBuilt = built or nil
	self:SetReactiveHostMode()
	self:ApplyReactiveEngineVisibility()
end

function SP:ReactiveEngineRegen()
	if reactivePending then self:RebuildReactiveEngine() end
end

-- ============================================================================
-- Event Handling
-- ============================================================================

function SP:SetupReactiveTotemsEvents()
	if self.reactiveEventsSetup then return end
	self.reactiveEventsSetup = true

	local eventFrame = CreateFrame("Frame", "ShamanPowerReactiveEventFrame", UIParent)
	if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(eventFrame, "Reactive Totems") end
	-- UNIT_AURA for player + party1-4 only (totems are party-wide): the game filters,
	-- so a raid's other members and nameplates never reach the handler. Two units
	-- per frame, the count every client accepts. Old clients: all units, filtered below.
	local auraFrames = {}
	if eventFrame.RegisterUnitEvent then
		for _, units in ipairs({ { "player", "party1" }, { "party2", "party3" }, { "party4" } }) do
			local f = CreateFrame("Frame")
			-- same row as eventFrame: the stress baseline counted UNIT_AURA there
			if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(f, "Reactive Totems") end
			f:RegisterUnitEvent("UNIT_AURA", units[1], units[2])
			auraFrames[#auraFrames + 1] = f
		end
	else
		eventFrame:RegisterEvent("UNIT_AURA")
	end
	eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
	eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
	eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	eventFrame:RegisterEvent("PLAYER_TOTEM_UPDATE")
	eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")   -- engine displays rebuilt after a fight if asked for in one
	eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")  -- (3.0.9.26) Only Warn About People Near Me: the watch, in a fight
	-- your Tremor alert follows your loss-of-control list (PlayerTremorBreakable)
	if SPCompat and SPCompat.secretsRegime and C_LossOfControl and eventFrame.RegisterUnitEvent then
		local loc = CreateFrame("Frame")
		loc:RegisterUnitEvent("LOSS_OF_CONTROL_ADDED", "player")
		loc:RegisterUnitEvent("LOSS_OF_CONTROL_UPDATE", "player")
		loc:RegisterEvent("PLAYER_CONTROL_GAINED")
		loc:SetScript("OnEvent", function() if SP.reactiveEngineBuilt then SP:ApplyReactiveEngineVisibility() end end)
	end

	-- Throttle updates to max 20 per second (0.05s between updates)
	local lastUpdate = 0
	local pendingUpdate = false

	local function DoUpdate()
		pendingUpdate = false
		SP:UpdateReactiveTotemDisplay()
	end

	local function RequestUpdate()
		local now = GetTime()
		if now - lastUpdate >= 0.05 then
			lastUpdate = now
			DoUpdate()
		elseif not pendingUpdate then
			pendingUpdate = true
			C_Timer.After(0.05, DoUpdate)
		end
	end

	-- An aura change can change an answer only if it ADDS a harmful aura (a new
	-- fear, poison or disease), or REMOVES something while an alert is up (maybe
	-- that debuff ending). Buffs coming, going and refreshing - most of a party's
	-- aura traffic - and any aura's time or stacks changing skip the scan. A full
	-- update, a client with no update info, or contents the game hides: scan as
	-- always. Nothing hidden is ever tested.
	local secret = issecretvalue or function() return false end
	local function AuraChangeMatters(info)
		if not info or secret(info) or secret(info.isFullUpdate) or info.isFullUpdate then return true end
		local added = info.addedAuras
		if secret(added) then return true end
		if added then
			for i = 1, #added do
				local a = added[i]
				if secret(a) then return true end
				local harmful = a.isHarmful
				if secret(harmful) or harmful ~= false then return true end   -- (unknown counts as harmful)
			end
		end
		local removed = info.removedAuraInstanceIDs
		if secret(removed) then return true end
		if removed and (SP.reactiveAnyFound ~= false or SP.reactivePartyHit) then   -- (3.0.9.26: or a far party member's, unshown)
			if #removed > 0 then return true end
		end
		return false
	end

	local function OnPartyAura(_, _, _, info)
		if SP:IsOff() then return end   -- ShamanPower switched off
		local sv = ShamanPower_ReactiveTotems
		if not sv or not sv.enabled then return end   -- switching it on updates at once
		-- engine mode: aura changes are the engine's business; the scan only serves the sound
		-- (3.0.9.26: and Only Warn About People Near Me's, whose watch starts on what it finds)
		if SP:ReactiveEngineLive() and not SP:ReactiveAnyOpt("playSound") and not sv.onlyNearMe then return end
		if not AuraChangeMatters(info) then return end
		RequestUpdate()
	end
	-- the filtered frames only ever hear player and party1-4 (whatever token the
	-- game names them by), so they need no token check
	for _, f in ipairs(auraFrames) do f:SetScript("OnEvent", OnPartyAura) end

	-- A raid or battleground forming fires dozens of GROUP_ROSTER_UPDATEs, and
	-- every slot that changed builds new engine displays: rebuild once, 0.3 s
	-- after the last one. One timer at a time: when it fires with newer events
	-- behind it, it waits again for the rest of their 0.3 s (a storm that never
	-- pauses still rebuilds every 5 s).
	local rebuildQueued, rebuildFirst, rebuildLast = false, 0, 0
	local function RebuildSettled()
		local now = GetTime()
		local wait = rebuildLast + 0.3 - now
		if wait > 0.01 and now - rebuildFirst < 5 then C_Timer.After(wait, RebuildSettled) return end
		rebuildQueued = false
		SP:RebuildReactiveEngine()
		RequestUpdate()
	end

	local function OnReactiveEvent(self, event, unit)
		-- ShamanPower switched off: nothing to scan or build (the switch-on handler catches up)
		if SP:IsOff() then return end
		if event == "UNIT_AURA" then
			-- Unfiltered fallback: only player and party units (totems are party-wide only)
			if unit == "player" or unit == "party1" or unit == "party2" or unit == "party3" or unit == "party4" then
				OnPartyAura()
			end
		elseif event == "PLAYER_REGEN_DISABLED" then
			SP:ReactiveNearSync()
		elseif event == "PLAYER_REGEN_ENABLED" then
			SP:ReactiveEngineRegen()
			if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.onlyNearMe then RequestUpdate() end   -- (3.0.9.26: the watch, after the fight)
		elseif event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE"
			or event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_TOTEM_UPDATE" then
			if event == "GROUP_ROSTER_UPDATE" then SP:ReactiveNearForget() end   -- (3.0.9.26, Only Warn About People Near Me)
			if event ~= "PLAYER_TOTEM_UPDATE" and ReactiveEngineAvailable() then   -- names / classes may have changed
				rebuildLast = GetTime()
				if not rebuildQueued then
					rebuildQueued, rebuildFirst = true, rebuildLast
					C_Timer.After(0.3, RebuildSettled)
				end
			end
			RequestUpdate()
		end
	end
	eventFrame:SetScript("OnEvent", OnReactiveEvent)

	self.reactiveEventFrame = eventFrame
end

-- ============================================================================
-- Configuration UI
-- ============================================================================

-- The module's old Blizzard-template configuration window is retired: every
-- setting it held is on the Reactive Totems page of the settings window, with
-- the Test / Show All / Reset actions. /spreactive and the old entry points land
-- on that page.
function SP:ShowReactiveTotemsConfig()
	self:OpenConfigWindow({ "fluffy", "reactivetotems_section" })
end

-- Test all alerts
function SP:TestReactiveAlerts()
	self.reactiveTestActive = true
	self:SetReactiveHostMode()
	self:ApplyReactiveEngineVisibility()

	for totemId, totemData in pairs(self.ReactiveTotems) do
		local frame = self.reactiveFrames[totemId]
		if not frame then
			frame = self:CreateReactiveTotemFrame(totemId)
		end

		frame.debuffText:SetText("Test " .. totemData.name)
		frame.currentDebuffName = "Test " .. totemData.name

		if R(totemId, "showGlow") then
			frame.glow:Show()
			frame.glowAnim:Play()
			SP:ProcGlowStart(frame, frame.glowRGB[1], frame.glowRGB[2], frame.glowRGB[3], "rt")
		end

		frame:Show()
	end

	-- each alert's own sound (3.0.8), one after another; the same sound only once (as before:
	-- one sound while they all share it)
	local played, n = {}, 0
	for _, id in ipairs({ "fear", "poison", "disease" }) do
		if R(id, "playSound") then
			local key = tostring(R(id, "soundName") or "Raid Warning") .. "|" .. tostring(R(id, "soundVolume"))
			if not played[key] then
				played[key] = true
				if n == 0 then
					self:PlayReactiveSound(id)
				else
					C_Timer.After(n * 0.7, function() SP:PlayReactiveSound(id) end)
				end
				n = n + 1
			end
		end
	end

	-- Hide after 3 seconds
	C_Timer.After(3, function()
		for totemId, frame in pairs(SP.reactiveFrames) do
			frame.glowAnim:Stop()
			frame.glow:Hide()
			SP:ProcGlowStop(frame, "rt")
			frame:Hide()
		end
		SP.reactiveTestActive = nil
		SP:SetReactiveHostMode()
		SP:ApplyReactiveEngineVisibility()
	end)
end

-- Show all frames for positioning (disables click-to-cast so user can drag freely)
function SP:ShowAllReactiveFrames()
	self.reactivePositioningMode = true
	self:SetReactiveHostMode()
	self:ApplyReactiveEngineVisibility()

	for totemId, totemData in pairs(self.ReactiveTotems) do
		local frame = self.reactiveFrames[totemId]
		if not frame then
			frame = self:CreateReactiveTotemFrame(totemId)
		end

		-- Disable click-to-cast during positioning
		frame:SetAttribute("type1", nil)
		frame:SetAttribute("spell1", nil)

		frame.debuffText:SetText(totemData.name)
		frame.glow:Hide()
		frame.glowAnim:Stop()
		SP:ProcGlowStop(frame, "rt")
		frame:Show()
	end

	SP:Print("Positioning mode: ALT+drag the alerts, then press Hide All on the Reactive Totems settings page (or /spreactive hide).")
end

-- Hide all frames and restore click-to-cast
function SP:HideAllReactiveFrames()
	local sv = ShamanPower_ReactiveTotems
	self.reactivePositioningMode = false
	if self.SettingsTestDone then self:SettingsTestDone() end   -- back to the settings page that started positioning

	for totemId, frame in pairs(self.reactiveFrames) do
		frame:Hide()

		-- Restore click-to-cast if enabled
		if sv.clickToCast then
			frame:SetAttribute("type1", "spell")
			frame:SetAttribute("spell1", SPCompat.SpellName(frame.totemData.totemSpellID) or frame.totemData.totemSpellID)
		end
	end

	self:SetReactiveHostMode()
	self:ApplyReactiveEngineVisibility()
	SP:Print("Finished moving Reactive Totems.")
end

-- Reset positions
function SP:ResetReactivePositions()
	local sv = ShamanPower_ReactiveTotems

	for totemId, totemData in pairs(self.ReactiveTotems) do
		sv.positions[totemId] = {
			point = totemData.defaultPos.point,
			x = totemData.defaultPos.x,
			y = totemData.defaultPos.y
		}

		local frame = self.reactiveFrames[totemId]
		if frame then
			frame:ClearAllPoints()
			frame:SetPoint(totemData.defaultPos.point, UIParent, totemData.defaultPos.point,
				totemData.defaultPos.x, totemData.defaultPos.y)
		end
	end

	SP:Print("Reactive Totems positions reset to defaults")
end

-- ============================================================================
-- Slash Commands
-- ============================================================================

SLASH_SPREACTIVE1 = "/spreactive"
SLASH_SPREACTIVE2 = "/reactivetotem"
SlashCmdList["SPREACTIVE"] = function(msg)
	msg = msg and msg:lower():trim() or ""

	if msg == "toggle" then
		ShamanPower_ReactiveTotems.enabled = not ShamanPower_ReactiveTotems.enabled
		SP:UpdateReactiveTotemDisplay()
		SP:Print("Reactive Totems " .. (ShamanPower_ReactiveTotems.enabled and "on" or "off"))
	elseif msg == "test" then
		SP:TestReactiveAlerts()
	elseif msg == "reset" then
		SP:ResetReactivePositions()
	elseif msg == "status" then
		SP:ReactiveEngineReport()
	elseif msg == "rebuild" then
		wipe(reactiveLog)
		for _, list in pairs(SP.reactiveEngine) do
			for _, slot in pairs(list) do slot.key = "" end   -- force every display to be built again
		end
		SP:RebuildReactiveEngine()
		SP:ReactiveEngineReport()
	elseif msg == "show" then
		SP:ShowAllReactiveFrames()
	elseif msg == "hide" then
		SP:HideAllReactiveFrames()
	else
		-- Open ShamanPower options to Look & Feel > Reactive Totems using AceConfigDialog
		if ShamanPowerConfig then
			ShamanPowerConfig:Open({ "fluffy", "reactivetotems_section" })
		else
			SP:Print("Type /sp to open ShamanPower settings, then go to Look & Feel > Reactive Totems")
		end
	end
end

-- ============================================================================
-- Bridge Functions (called by ShamanPowerOptions.lua)
-- ============================================================================

-- Called when enabled or tracking settings change
function SP:UpdateReactiveTotems()
	self:UpdateReactiveTotemDisplay()
end

-- Called when appearance settings change
function SP:UpdateReactiveTotemAppearance()
	self:UpdateReactiveFrameAppearance()
end

-- Called by Test All button in options
function SP:TestReactiveTotems()
	self:TestReactiveAlerts()
end

-- Called by Reset Positions button in options
function SP:ResetReactiveTotemPositions()
	self:ResetReactivePositions()
end

-- One alert back on its default spot (Unlock UI: that box's Reset)
function SP:ResetReactiveTotemPosition(frame)
	local sv = ShamanPower_ReactiveTotems
	for totemId, totemData in pairs(self.ReactiveTotems) do
		if self.reactiveFrames[totemId] == frame then
			local d = totemData.defaultPos
			sv.positions[totemId] = { point = d.point, x = d.x, y = d.y }
			frame:ClearAllPoints()
			frame:SetPoint(d.point, UIParent, d.point, d.x, d.y)
			return
		end
	end
	self:ResetReactivePositions()   -- (not one of its alerts: all of them, as before)
end

-- Called by Show All button in options (bridge function)
-- Note: ShowAllReactiveFrames is defined above, this just ensures consistent naming

-- Called by Hide All button in options (bridge function)
-- Note: HideAllReactiveFrames is defined above, this just ensures consistent naming

-- ============================================================================
-- Setup Wizard Preview (frame borrowed by ShamanPowerPreview.lua)
-- ============================================================================

-- Which reactive totem to showcase in the wizard preview (Tremor Totem).
local PREVIEW_TOTEM = "fear"

-- Fill the reactive totem frame with believable sample data for the wizard.
-- Reuses the same render the test/live paths use (debuffText + glow); only the
-- data is faked. Unlike TestReactiveAlerts this plays no sound and never
-- auto-expires, and it does NOT call frame:Show() itself -- the preview harness
-- shows the frame, so the frame's real (hidden) state is preserved for a clean
-- restore. reactiveDemoActive guards UpdateReactiveTotemDisplay meanwhile.
function SP:ReactiveDemo(on)
	local sv = ShamanPower_ReactiveTotems
	self.reactiveFrames = self.reactiveFrames or {}
	for id in pairs(self.ReactiveTotems) do
		if not self.reactiveFrames[id] then self:CreateReactiveTotemFrame(id) end
	end

	-- The live alert's debuff badge is drawn by the game; the preview draws its own
	-- copy (same corner, same size, same dark edge) with a sample debuff icon.
	local DEMO_DEBUFF_ICON = {
		fear = "Interface\\Icons\\Ability_GolemThunderClap",    -- Intimidating Shout
		poison = "Interface\\Icons\\Ability_Rogue_DualWeild",   -- Deadly Poison
		disease = "Interface\\Icons\\Spell_Shadow_CallofBone",  -- Plague
	}
	local function demoBadge(frame, id)
		local b = frame.spDemoBadge
		if not b then
			b = CreateFrame("Frame", nil, frame)
			local edge = b:CreateTexture(nil, "BACKGROUND")
			edge:SetPoint("TOPLEFT", -2, 2); edge:SetPoint("BOTTOMRIGHT", 2, -2)
			edge:SetColorTexture(0, 0, 0, 1)
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetAllPoints(b); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			frame.spDemoBadge = b
		end
		local dsize = math.floor(frame:GetWidth() * 0.4)
		b:SetSize(dsize, dsize)
		b:ClearAllPoints(); b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 6, -6)
		b:SetFrameLevel(frame:GetFrameLevel() + 6)
		b.icon:SetTexture(DEMO_DEBUFF_ICON[id])
		b:Show()
	end

	local function clearAll()
		for id, frame in pairs(self.reactiveFrames) do
			if frame.spDemoBadge then frame.spDemoBadge:Hide() end
			frame.glowAnim:Stop(); frame.glow:Hide()
			frame.debuffText:SetText(""); frame.currentDebuffName = nil; frame.soundPlayed = nil
			frame:Hide()
		end
	end

	if on then
		if self.reactiveDemoActive then
			self:UpdateReactiveFrameAppearance()   -- re-entrant: options changed
			return
		end
		self.reactiveDemoActive = true
		self:SetReactiveHostMode()
		self:ApplyReactiveEngineVisibility()
		self:UpdateReactiveFrameAppearance()

		-- A short raid scene, looped: each beat is { totem, "who: debuff", seconds }.
		local SCENE = {
			SPCompat and SPCompat.FOREVER   -- on WoW: Forever the Fear alert is yours only
				and { "fear", "You: Intimidating Shout", 4.0, story = "You got feared - drop Tremor Totem" }
				or { "fear", "Tank: Intimidating Shout", 4.0, story = "The tank got feared - drop Tremor Totem" },
			{ nil,       nil,                        1.5, story = "Tremor is down, fear broken" },
			{ "poison",  "Rogue: Deadly Poison",     4.0, story = "Rogue is poisoned - drop Poison Cleansing Totem" },
			{ nil,       nil,                        1.5, story = "Cleansed" },
			{ "disease", "Priest: Plague",           4.0, story = "Priest is diseased - drop Disease Cleansing Totem" },
			{ nil,       nil,                        2.0, story = "All clear" },
		}
		local track = { fear = "trackFear", poison = "trackPoison", disease = "trackDisease" }
		local beat, left = 0, 0
		local function apply(b)
			clearAll()
			local id, text = b[1], b[2]
			self.reactiveDemoStatus = b.story
			if id and sv[track[id]] ~= false then
				local frame = self.reactiveFrames[id]
				frame.debuffText:SetText(text); frame.currentDebuffName = text
				if R(id, "showGlow") ~= false then frame.glow:Show(); frame.glowAnim:Play() end
				if R(id, "showDebuffIcon") then demoBadge(frame, id) end
				if R(id, "playSound") then self:PlayReactiveSound(id) end
				frame:Show()
			elseif id then
				self.reactiveDemoStatus = b.story .. "  (tracking for this debuff is off)"
			end
		end
		if self.reactiveDemoTicker then self.reactiveDemoTicker:Cancel() end
		self.reactiveDemoTicker = C_Timer.NewTicker(0.25, function()
			if not self.reactiveDemoActive then return end
			left = left - 0.25
			if left <= 0 then
				beat = (beat % #SCENE) + 1
				left = SCENE[beat][3]
				apply(SCENE[beat])
			end
		end)
	else
		self.reactiveDemoActive = false
		if self.reactiveDemoTicker then self.reactiveDemoTicker:Cancel(); self.reactiveDemoTicker = nil end
		self.reactiveDemoStatus = nil
		clearAll()
		-- Hand control back to the real scan (frames hide when no debuff).
		self:UpdateReactiveTotemDisplay()
	end
end

-- ============================================================================
-- Module Initialization
-- ============================================================================

function SP:InitializeReactiveTotems()
	self:InitReactiveTotems()
	self:CreateAllReactiveFrames()
	self:SetupReactiveTotemsEvents()
	-- Show Spell Keybind: the keys before the first build (the core's own scan
	-- after login comes later and updates them through its hook)
	if self:ReactiveAnyKeybind() and self.ScanActionBarKeybinds then self:ScanActionBarKeybinds() end
	self:RefreshReactiveKeys()
	self:RebuildReactiveEngine()
	self:UpdateReactiveTotemDisplay()
end

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		C_Timer.After(0.5, function()
			SP:InitializeReactiveTotems()
		end)
	end
end)

-- Enable ShamanPower switched (out of combat): off hides every alert; on builds
-- the engine displays (the group may have changed meanwhile) and scans again.
SP:OnOnOff(function(off)
	if not SP.reactiveEventsSetup then return end   -- not set up yet: login does it
	if not off then SP:RebuildReactiveEngine() end
	SP:UpdateReactiveTotemDisplay()
end)

-- ============================================================================
-- Theme changed (Appearance > Themes): the colour tables are already rewritten;
-- repaint what was drawn with the old colours. Nothing runs unless an alert
-- colour actually moved.
-- ============================================================================

if SP.OnThemeChanged then
	local seen = {}   -- totemId -> the colour last painted
	for id, data in pairs(SP.ReactiveTotems) do
		local c = data.color
		seen[id] = { c.r, c.g, c.b }
	end
	-- WoW: Forever: the game-drawn alerts took their colours when they were
	-- built; rebuild them (RebuildReactiveEngine waits for the end of combat)
	local function rebuildEngine()
		local engine = SP.reactiveEngine
		if not (SP.reactiveEngineBuilt and engine) then return end
		for _, list in pairs(engine) do
			for _, slot in pairs(list) do slot.key = nil end
		end
		SP:RebuildReactiveEngine()
	end
	SP:OnThemeChanged(function()
		local moved = false
		for id, data in pairs(SP.ReactiveTotems) do
			local c, s = data.color, seen[id]
			if s and (s[1] ~= c.r or s[2] ~= c.g or s[3] ~= c.b) then
				s[1], s[2], s[3] = c.r, c.g, c.b
				moved = true
			end
		end
		if not moved then return end
		for _, frame in pairs(SP.reactiveFrames) do
			local c = frame.totemData and frame.totemData.color
			if c then
				frame.borderFrame:SetBackdropBorderColor(c.r, c.g, c.b, 1)
				frame.glow:SetVertexColor(c.r, c.g, c.b)
				frame.debuffText:SetTextColor(c.r, c.g, c.b)
			end
		end
		if SPCompat.FOREVER and SP.reactiveEngineBuilt and SP.ThemeRepaintSoon then
			SP:ThemeRepaintSoon("reactiveEngine", rebuildEngine)
		end
	end)
end

-- ============================================================================
-- Setup Wizard Preview Registration
-- ============================================================================

if ShamanPower.RegisterPreview then
	ShamanPower:RegisterPreview("reactive", {
		frames = {
			function() SP.reactiveFrames = SP.reactiveFrames or {}; return SP.reactiveFrames.fear or SP:CreateReactiveTotemFrame("fear") end,
			function() return SP.reactiveFrames.poison or SP:CreateReactiveTotemFrame("poison") end,
			function() return SP.reactiveFrames.disease or SP:CreateReactiveTotemFrame("disease") end,
		},
		demo = "SP:ReactiveDemo",
		pad = 24,
		pane = { overlap = true },   -- settings-window pane only: the scene lights one alert at a time, so one centred spot
	})
end

-- ============================================================================
-- Reactive Totems Bar (3.0.9.26, sheet A140; Didonko's ask on Discord 12-17, the owner's picks 12-26)
-- ============================================================================
-- A small bar with a button for each alert you can answer (its totem, or the cure until the totem is learned; no
-- button for one you can't, as the Call Bars). Settings > Reactive Totems > Reactive Totems Bar: Show Reactive Totems
-- Bar (off to start), What a Click Does, Layout, Icon Size.
--   Turn the Alert Off or On (to start): a click flips the alert's own switch (SP:ToggleReactiveAlert: the same as
--   its key and its icon on the page). An alert that's off is gray and half as bright, as on the page.
--   Cast the Totem (the owner, 12-26): a left-click casts it, a right-click flips the alert, and while someone needs
--   it the icon lights up in that alert's own look (its menu on the page: Color, Its Color, Pulse, Glow, Border,
--   Debuff Icon). On WoW: Forever the game draws the light: an AuraContainer per unit over the button, as the alerts
--   are drawn, with no reads in a fight (the Tremor light is yours only, as its alert). Elsewhere the scan lights it,
--   as it shows the alerts. The light follows the alert's switch: an alert that's off never lights.
-- It shows while Reactive Totems is on (inside instances only while Only Alert Inside Instances is ticked) and never
-- pops in or out in a fight: its buttons are secure (they cast), so it is laid out, shown and moved out of combat (a
-- change in a fight waits for its end; the gray off look and the light still change at once). It starts above the
-- totem bar and follows it; Unlock UI gives it a box of its own, and its spot is kept once moved. Each button shows
-- its key as the bars do (Keybind Shown): the alert's key (Key Bindings > ShamanPower Reactive Totems), or in Cast
-- the Totem the totem's own key (the action bars, or a key set on the button in Keybind Mode).
local BAR_IDS = { "fear", "poison", "disease" }
local BAR_TITLE = { fear = "Fear", poison = "Poison", disease = "Disease" }
local BAR_BINDING = { fear = "SHAMANPOWER_REACTIVE_FEAR", poison = "SHAMANPOWER_REACTIVE_POISON", disease = "SHAMANPOWER_REACTIVE_DISEASE" }
local BAR_BTN, BAR_PAD, BAR_GAP = 26, 4, 12          -- the totem bar's button and padding (as the Call Bars)
local BAR_LIT_DEFAULTS = { color = true, pulse = true, glow = false, border = false, debuffIcon = false }
-- Its Color: WoW's own green to start (GREEN_FONT_COLOR, #19FF19 on both games)
local BAR_LIT_RGB = { r = 0.1, g = 1, b = 0.1 }
do
	local g = rawget(_G, "GREEN_FONT_COLOR")
	if type(g) == "table" and type(g.r) == "number" and type(g.g) == "number" and type(g.b) == "number" then
		BAR_LIT_RGB = { r = g.r, g = g.g, b = g.b }
	end
end
local BAR_ANCHORS = { "CENTER", "TOP", "BOTTOM", "LEFT", "RIGHT", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local LSM_BAR = LibStub and LibStub("LibSharedMedia-3.0", true)
local bar                    -- the frame, made the first time it is turned on
local barPending = false     -- a layout asked for in a fight: done when it ends
local barQueued = false
local barEngine = {}         -- [id][unitIndex] = { container = frame, key = string } (WoW: Forever, Cast the Totem)

local function BarDB()
	local sv = ShamanPower_ReactiveTotems
	if type(sv) ~= "table" then return nil end
	if type(sv.bar) ~= "table" then sv.bar = {} end
	return sv.bar
end
-- the bar's settings (sv.bar): on, click ("switch" / "cast"), layout, size, spot
function SP:ReactiveBarOpt(name)
	local sv = ShamanPower_ReactiveTotems
	local v
	if type(sv) == "table" and type(sv.bar) == "table" then v = sv.bar[name] end
	if v ~= nil then return v end
	if name == "click" then return "switch" end
	if name == "layout" then return "horizontal" end
	if name == "size" then return BAR_BTN end
	if name == "on" then return false end
	return nil
end
function SP:SetReactiveBarOpt(name, value)
	local b = BarDB()
	if not b then return end
	b[name] = value
	self:ReactiveBarRefresh()
end
-- each alert's light in Cast the Totem (sv.barLit[id]): color, rgb, pulse, glow, border, debuffIcon
function SP:ReactiveBarLitOpt(id, name)
	local sv = ShamanPower_ReactiveTotems
	local v
	if type(sv) == "table" and type(sv.barLit) == "table" and type(sv.barLit[id]) == "table" then v = sv.barLit[id][name] end
	if v ~= nil then return v end
	if name == "rgb" then return BAR_LIT_RGB end
	return BAR_LIT_DEFAULTS[name]
end
function SP:SetReactiveBarLitOpt(id, name, value)
	local sv = ShamanPower_ReactiveTotems
	if type(sv) ~= "table" or not BAR_TITLE[id] then return end
	if type(sv.barLit) ~= "table" then sv.barLit = {} end
	if type(sv.barLit[id]) ~= "table" then sv.barLit[id] = {} end
	sv.barLit[id][name] = value
	self:ReactiveBarRefresh()
end
-- Reset This Page: every alert's light back to how it starts
function SP:ResetReactiveBarLights()
	local sv = ShamanPower_ReactiveTotems
	if type(sv) ~= "table" then return end
	sv.barLit = nil
	self:ReactiveBarRefresh()
end
-- how each light starts (a copy: Appearance > Themes and ShamanPowerTheme.lua Cards.ADDED read it)
function SP:ReactiveBarLitDefault(name)
	if name == "rgb" then return { r = BAR_LIT_RGB.r, g = BAR_LIT_RGB.g, b = BAR_LIT_RGB.b } end
	return BAR_LIT_DEFAULTS[name]
end
-- Appearance > Themes (spot mod.reactive, as each alert's own looks above): each alert's light on the bar is part of a
-- saved or shared theme, the Custom card names it, and a theme card puts it back on how it starts: Its Color, Color,
-- Border, Debuff Icon. Pulse and Glow are effects: never a theme's (as the alerts' own glow). ShamanPowerTheme.lua
-- Cards.ADDED holds the same keys for a theme saved before 3.0.9.26.
if SP.ThemeSpotSettings then
	local WHAT = { rgb = "Its Color", color = "Color", border = "Border", debuffIcon = "Debuff Icon" }
	local entries = {}
	for _, name in ipairs({ "rgb", "color", "border", "debuffIcon" }) do
		for _, id in ipairs(BAR_IDS) do
			entries[#entries + 1] = {
				key = "barLit." .. name .. "." .. id, label = "Reactive Totems Bar: " .. BAR_TITLE[id] .. " " .. WHAT[name],
				get = function()
					local v = SP:ReactiveBarLitOpt(id, name)
					if name == "rgb" then return { r = v.r, g = v.g, b = v.b } end
					return v and true or false
				end,
				set = function(v)
					if name == "rgb" then
						if type(v) == "table" and type(v.r) == "number" and type(v.g) == "number" and type(v.b) == "number" then
							SP:SetReactiveBarLitOpt(id, "rgb", { r = v.r, g = v.g, b = v.b })
						end
					elseif type(v) == "boolean" then
						SP:SetReactiveBarLitOpt(id, name, v)
					end
				end,
			}
		end
	end
	SP:ThemeSpotSettings("mod.reactive", entries)
end

local function BarOn()
	local sv = ShamanPower_ReactiveTotems
	return type(sv) == "table" and sv.enabled and SP:ReactiveBarOpt("on") == true and not SP:IsOff() or false
end
local function BarWanted()
	if not BarOn() then return false end
	if ShamanPower_ReactiveTotems.onlyInInstance and not IsInInstance() then return false end
	return true
end
local function CastMode() return SP:ReactiveBarOpt("click") == "cast" end
function SP:ReactiveBarCasts() return CastMode() end

-- what a button casts: the totem (its picked rank, as the totem bar), or the cure while only the cure is learned
local function CastSpellFor(id)
	local data = SP.ReactiveTotems[id]
	if not data then return nil end
	local sid = data.showSpellID or data.totemSpellID
	local name = GetSpellInfo(sid) or data.showName
	if sid == data.totemSpellID and SPCompat.TotemCastSpell then return SPCompat.TotemCastSpell(sid, name), name end
	return name, name
end

-- ---- Its spot (as the Call Bars keep theirs: UIParent units against the nearest of UIParent's points) --------------
local function AnchorAt(name, w, h)
	local x = name:find("LEFT") and 0 or (name:find("RIGHT") and w or w / 2)
	local y = name:find("TOP") and h or (name:find("BOTTOM") and 0 or h / 2)
	return x, y
end
local function PlaceAt(f, rec)
	local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, rec.anchor, (rec.x or 0) * k, (rec.y or 0) * k)
end
local function SpotNow(f)
	local point, rel, relPoint, x, y = f:GetPoint(1)
	if not (point and rel and rel.GetLeft and rel:GetLeft()) then return nil end
	local res = rel:GetEffectiveScale()
	local rl, rr, rb, rt = rel:GetLeft() * res, rel:GetRight() * res, rel:GetBottom() * res, rel:GetTop() * res
	local rx = relPoint:find("LEFT") and rl or (relPoint:find("RIGHT") and rr or (rl + rr) / 2)
	local ry = relPoint:find("TOP") and rt or (relPoint:find("BOTTOM") and rb or (rb + rt) / 2)
	local fes = f:GetEffectiveScale()
	local w, h = f:GetWidth() * fes, f:GetHeight() * fes
	local px = point:find("LEFT") and w / 2 or (point:find("RIGHT") and -w / 2 or 0)
	local py = point:find("TOP") and -h / 2 or (point:find("BOTTOM") and h / 2 or 0)
	local ues = UIParent:GetEffectiveScale()
	local cx, cy = (rx + (x or 0) * fes + px) / ues, (ry + (y or 0) * fes + py) / ues
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local best, bestD, bx, by
	for _, a in ipairs(BAR_ANCHORS) do
		local ax, ay = AnchorAt(a, W, H)
		local dd = (cx - ax) ^ 2 + (cy - ay) ^ 2
		if not bestD or dd < bestD then best, bestD, bx, by = a, dd, ax, ay end
	end
	return { anchor = best, x = cx - bx, y = cy - by }
end
-- until it is moved: above the totem bar, following it
local function BarPlace()
	local rec = SP:ReactiveBarOpt("spot")
	if type(rec) == "table" and rec.anchor then
		PlaceAt(bar, rec)
		return
	end
	bar:ClearAllPoints()
	local main = SP.autoButton
	if main then
		bar:SetPoint("BOTTOMLEFT", main, "TOPLEFT", 0, BAR_GAP)
	else
		bar:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
	end
end
function SP:SaveReactiveBarSpot()
	if InCombatLockdown() or not bar then return end
	local rec = SpotNow(bar)
	local b = BarDB()
	if not (rec and b) then return end
	b.spot = rec
	PlaceAt(bar, rec)
end
function SP:ResetReactiveBarSpot()
	local b = BarDB()
	if b then b.spot = nil end
	self:ReactiveBarRefresh()
end

-- ---- The light (Cast the Totem): its pieces on `host` (the game's aura button, or the bar's own layer) -------------
local function LitKey(id, size)
	local c = SP:ReactiveBarLitOpt(id, "rgb")
	return table.concat({ tostring(size), tostring(SP:ReactiveBarLitOpt(id, "color") and 1 or 0),
		tostring(SP:ReactiveBarLitOpt(id, "pulse") and 1 or 0), tostring(SP:ReactiveBarLitOpt(id, "glow") and 1 or 0),
		tostring(SP:ReactiveBarLitOpt(id, "border") and 1 or 0), tostring(SP:ReactiveBarLitOpt(id, "debuffIcon") and 1 or 0),
		tostring(c.r), tostring(c.g), tostring(c.b) }, "|")
end
-- returns the debuff icon's texture (the game paints it on its own button; the scan sets it)
local function LitArt(id, host, size)
	local c = SP:ReactiveBarLitOpt(id, "rgb")
	local r, g, b = c.r or 0.2, c.g or 1, c.b or 0.2
	local color, pulse = SP:ReactiveBarLitOpt(id, "color"), SP:ReactiveBarLitOpt(id, "pulse")
	-- Color: the icon washed in its color; Pulse alone: a white wash that comes and goes
	if color or pulse then
		local wash = host:CreateTexture(nil, "OVERLAY")
		wash:SetAllPoints(host)
		if color then wash:SetColorTexture(r, g, b, 0.55) else wash:SetColorTexture(1, 1, 1, 0.45) end
		wash:SetBlendMode("ADD")
		SP:ShapeIconTexture(wash, wash, "totem")
		if pulse then
			local ag = wash:CreateAnimationGroup()
			ag:SetLooping("REPEAT")
			local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(1); a1:SetToAlpha(0.15); a1:SetDuration(0.45); a1:SetOrder(1)
			local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(0.15); a2:SetToAlpha(1); a2:SetDuration(0.45); a2:SetOrder(2)
			ag:Play()
		end
	end
	if SP:ReactiveBarLitOpt(id, "border") then
		local edge = CreateFrame("Frame", nil, host, "BackdropTemplate")
		edge:SetPoint("TOPLEFT", -2, 2)
		edge:SetPoint("BOTTOMRIGHT", 2, -2)
		edge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
		edge:SetBackdropBorderColor(r, g, b, 1)
		edge:EnableMouse(false)
	end
	if SP:ReactiveBarLitOpt(id, "glow") then
		local out = math.floor(size * 0.45 + 0.5)
		local glow = host:CreateTexture(nil, "OVERLAY", nil, 1)
		glow:SetPoint("TOPLEFT", -out, out)
		glow:SetPoint("BOTTOMRIGHT", out, -out)
		glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
		glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
		if SP.ShapeGlow then SP:ShapeGlow(glow, "alert") end
		glow:SetBlendMode("ADD")
		glow:SetVertexColor(r, g, b)
		glow:SetAlpha(0.3)
		local ag = glow:CreateAnimationGroup()
		ag:SetLooping("REPEAT")
		local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.3); a1:SetToAlpha(0.9); a1:SetDuration(0.4); a1:SetOrder(1)
		local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(0.9); a2:SetToAlpha(0.3); a2:SetDuration(0.4); a2:SetOrder(2)
		ag:Play()
	end
	-- Debuff Icon: the debuff's own icon in the corner (always made: the game wants an icon region; off, invisible)
	local badge = CreateFrame("Frame", nil, host)
	local dsize = math.max(8, math.floor(size * 0.45 + 0.5))
	badge:SetSize(dsize, dsize)
	badge:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 3, -3)
	badge:SetFrameLevel(host:GetFrameLevel() + 3)
	badge:EnableMouse(false)
	if not SP:ReactiveBarLitOpt(id, "debuffIcon") then badge:SetAlpha(0) end
	local dark = badge:CreateTexture(nil, "BACKGROUND")   -- the 2px black edge the alerts' debuff icon has
	dark:SetPoint("TOPLEFT", -2, 2)
	dark:SetPoint("BOTTOMRIGHT", 2, -2)
	dark:SetColorTexture(0, 0, 0, 1)
	local debuff = badge:CreateTexture(nil, "ARTWORK")
	debuff:SetAllPoints(badge)
	debuff:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return debuff
end

-- WoW: Forever: one game-drawn light per unit (player, party1-4; Tremor: you only), built out of combat
local function BuildBarContainer(id, unitIndex, host, size)
	local unit = REACTIVE_UNITS[unitIndex]
	local ok, container = pcall(CreateFrame, "AuraContainer", nil, host, "CustomAuraContainerTemplate")
	if not ok or not container then return nil end
	container:SetAllPoints(host)
	container:SetFrameLevel(host:GetFrameLevel() + 1)
	local filter, options = "HARMFUL", {}
	if id == "fear" then
		filter = "HARMFUL|CROWD_CONTROL"
	elseif id == "poison" then
		options.candidateFilters = { includeDispelTypes = { Poison = true } }
	else
		options.candidateFilters = { includeDispelTypes = { Disease = true } }
	end
	options.initializeFrame = function(button)
		button:ClearAllPoints()
		button:SetAllPoints(host)
		if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end
		if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, false) end
		local debuff = LitArt(id, button, size)
		pcall(button.SetIcon, button, debuff)
	end
	if not pcall(container.AddAuraSlot, container, "alert", filter, options) then
		container:Hide()
		return nil
	end
	pcall(container.SetUnit, container, unit)
	pcall(container.SetEnabled, container, true)
	pcall(container.UpdateAllAuras, container)
	container:Hide()   -- SP:ApplyReactiveBarLights decides
	return container
end

local function BuildBarLights()
	if not bar or InCombatLockdown() then return end
	local cast = CastMode() and bar:IsShown()
	if ReactiveEngineAvailable() then
		pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
		for _, id in ipairs(BAR_IDS) do
			barEngine[id] = barEngine[id] or {}
			local list, b = barEngine[id], bar.buttons[id]
			local size = b:GetWidth()
			local look = LitKey(id, size)
			for i, unit in ipairs(REACTIVE_UNITS) do
				local wanted = cast and b:IsShown() and UnitExists(unit) and (id ~= "fear" or i == 1)
				local key = wanted and look or "-"
				local slot = list[i]
				if not slot or slot.key ~= key then
					if slot and slot.container then
						pcall(slot.container.SetEnabled, slot.container, false)
						slot.container:Hide()
					end
					list[i] = { key = key, container = wanted and BuildBarContainer(id, i, b.spLit, size) or nil }
				end
			end
		end
		return
	end
	-- the scan's light: our own pieces, made again when the look changes
	for _, id in ipairs(BAR_IDS) do
		local b = bar.buttons[id]
		local look = LitKey(id, b:GetWidth())
		if b.spLitKey ~= look then
			if b.spLitArt then b.spLitArt:Hide() end
			local art = CreateFrame("Frame", nil, b.spLit)
			art:SetAllPoints(b.spLit)
			art:EnableMouse(false)
			art.spDebuff = LitArt(id, art, b:GetWidth())
			art:Hide()
			b.spLitArt, b.spLitKey = art, look
		end
		if not cast then b.spLitArt:Hide() end
	end
end

-- the game-drawn lights shown or hidden (the alerts' own rule, in a fight too)
function SP:ApplyReactiveBarLights()
	local cast = bar and bar:IsShown() and CastMode() or false
	for id, list in pairs(barEngine) do
		local show = cast and ReactiveShouldShow(id) or false
		for i, slot in pairs(list) do
			local on = show
			if on and i == 1 and id == "fear" then on = PlayerTremorBreakable() end
			local c = slot.container
			if on and i > 1 and c then on = SP:ReactiveUnitWanted(REACTIVE_UNITS[i], id) end   -- (3.0.9.26) as the alerts
			if c and c:IsShown() ~= on then c:SetShown(on) end
		end
	end
end
-- the scan's light for one alert (hit: what the alert shows, or nil)
function SP:ReactiveBarScanLit(id, hit)
	local b = bar and bar.buttons[id]
	local art = b and b.spLitArt
	if not art then return end
	local on = hit ~= nil and bar:IsShown() and b:IsShown() and CastMode()
	if on and art.spDebuff and hit.debuffIcon then art.spDebuff:SetTexture(hit.debuffIcon) end
	art:SetShown(on and true or false)
end

-- ---- The bar ------------------------------------------------------------------------------------------------------
local function BarTip(b)
	if not (SP.opt and SP.opt.ShowTooltips) then return end
	local id = b.spId
	local data = SP.ReactiveTotems[id]
	local name = data.showName or data.totemName
	local on = SP:ReactiveAlertOn(id)
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	-- the bars' click lines: the click in green (the main one) or yellow, what it does in white
	if CastMode() then
		GameTooltip:AddLine(name, 1, 1, 1)
		GameTooltip:AddLine("|cff00ff00Left-click:|r Cast totem", 1, 1, 1)
		if on then
			GameTooltip:AddLine("|cffffcc00Right-click:|r Turn the " .. BAR_TITLE[id] .. " alert off", 1, 1, 1)
		else
			GameTooltip:AddLine("|cffffcc00Right-click:|r Turn the " .. BAR_TITLE[id] .. " alert back on (it's off)", 1, 1, 1)
		end
	else
		GameTooltip:AddLine(BAR_TITLE[id] .. " Alert (" .. name .. ")", 1, 1, 1)
		GameTooltip:AddLine(on and "|cff00ff00Click:|r Turn it off" or "|cff00ff00Click:|r Turn it back on (it's off)", 1, 1, 1)
	end
	GameTooltip:Show()
end

-- an alert that's off: gray and half as bright (the Reactive Totems page's off)
local function BarPaint()
	if not bar then return end
	for _, id in ipairs(BAR_IDS) do
		local b = bar.buttons[id]
		local on = SP:ReactiveAlertOn(id)
		b.icon:SetDesaturated(not on)
		local s = on and 1 or 0.5
		b.icon:SetVertexColor(s, s, s)
		if GameTooltip:IsOwned(b) then BarTip(b) end
	end
end

-- Keybind Shown (opt.showButtonKeybinds): the alert's key, or in Cast the Totem the totem's own
local function BarKeys()
	if not bar then return end
	local show = SP.opt and SP.opt.showButtonKeybinds
	for _, id in ipairs(BAR_IDS) do
		local b = bar.buttons[id]
		local text
		if show and b:IsShown() then
			if CastMode() then
				text = SP:ButtonKeybindText(b.spSpellName, "CLICK " .. b:GetName() .. ":LeftButton")
			else
				text = SP:ButtonKeybindText(nil, BAR_BINDING[id])
			end
		end
		b.keybindText:SetText(text or "")
		b.keybindText:SetShown(text ~= nil and text ~= "")
	end
end

local function NewBarButton(id)
	local b = CreateFrame("Button", "ShamanPowerReactiveBar_" .. id, bar, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b.spId = id
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(b)
	b.icon = icon
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b)
	hl:SetColorTexture(1, 1, 1, 0.3)
	hl:SetBlendMode("ADD")
	b:SetScript("OnEnter", BarTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- Turn the Alert Off or On: any click flips it; Cast the Totem: the right-click (the left one casts). Once a click
	-- (the down and the up both reach here).
	b:HookScript("OnClick", function(self, button, down)
		if down then return end
		if button == "RightButton" or (button == "LeftButton" and not CastMode()) then
			SP:ToggleReactiveAlert(self.spId)
		end
	end)
	-- the light's layer over the icon, and the key over that: never in the way of a click
	local lit = CreateFrame("Frame", nil, bar)
	lit:SetAllPoints(b)
	lit:SetFrameLevel(b:GetFrameLevel() + 2)
	lit:EnableMouse(false)
	b.spLit = lit
	local top = CreateFrame("Frame", nil, bar)
	top:SetAllPoints(b)
	top:SetFrameLevel(b:GetFrameLevel() + 12)
	top:EnableMouse(false)
	local key = top:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(key, "labels", 9, "OUTLINE", "Fonts\\ARIALN.TTF")
	key:SetPoint("TOPRIGHT", b, "TOPRIGHT", 1, 0)
	key:SetTextColor(0.9, 0.9, 0.9, 1)
	key:Hide()
	b.keybindText = key
	return b
end

local function CreateBar()
	bar = CreateFrame("Frame", "ShamanPowerReactiveBar", UIParent, "BackdropTemplate")
	bar:SetClampedToScreen(true)
	bar:SetFrameStrata("MEDIUM")
	bar:EnableMouse(false)
	bar:Hide()
	bar.buttons = {}
	for _, id in ipairs(BAR_IDS) do bar.buttons[id] = NewBarButton(id) end
end

-- the totem bar's panel (its background, border, their colors and Frame Edges) and icon shape, as the Call Bars
local function BarDress()
	local o, main = SP.opt, SP.autoButton
	local framed = LSM_BAR and o and not o.hideTotemBarFrame and main and main.GetBackdrop and main:GetBackdrop() ~= nil
	if framed then
		local r, g, b, a = main:GetBackdropColor()
		local er, eg, eb, ea = main:GetBackdropBorderColor()
		local sig = tostring(o.skin) .. ":" .. tostring(o.border) .. ":" .. table.concat({ r or 1, g or 1, b or 1, a or 1, er or 1, eg or 1, eb or 1, ea or 1 }, ",")
		if bar.spPanelSig ~= sig then
			bar.spPanelSig = sig
			bar:SetBackdrop({ bgFile = LSM_BAR:Fetch("background", o.skin), edgeFile = LSM_BAR:Fetch("border", o.border), tile = false,
				tileSize = 8, edgeSize = 8, insets = { left = 0, right = 0, top = 0, bottom = 0 } })
			bar:SetBackdropColor(r or 1, g or 1, b or 1, a or 1)
			bar:SetBackdropBorderColor(er or 1, eg or 1, eb or 1, ea or 1)
			if not bar.spEdged and SP.EdgeFrame then bar.spEdged = true; SP:EdgeFrame(bar) end
		end
	elseif bar.spPanelSig then
		bar.spPanelSig = nil
		bar:SetBackdrop(nil)
	end
	for _, id in ipairs(BAR_IDS) do SP:ShapeIconTexture(bar.buttons[id].icon, bar.buttons[id].icon, "totem") end
end

-- the buttons laid out (only the alerts you can answer), their casts set; out of combat
local function BarLayout()
	local size = math.floor(tonumber(SP:ReactiveBarOpt("size")) or BAR_BTN)
	local vertical = SP:ReactiveBarOpt("layout") == "vertical"
	local cast = CastMode()
	local n = 0
	for _, id in ipairs(BAR_IDS) do
		local b = bar.buttons[id]
		if SP:ReactiveCanAnswer(id) then
			n = n + 1
			b:SetSize(size, size)
			b:ClearAllPoints()
			local off = BAR_PAD + (n - 1) * (size + BAR_PAD)
			if vertical then b:SetPoint("TOP", bar, "TOP", 0, -off) else b:SetPoint("LEFT", bar, "LEFT", off, 0) end
			local data = SP.ReactiveTotems[id]
			b.icon:SetTexture(data.showIcon or data.icon)
			if cast then
				local spell, name = CastSpellFor(id)
				b:SetAttribute("type1", "spell")
				b:SetAttribute("spell1", spell)
				b.spSpellName = name
			else
				b:SetAttribute("type1", nil)
				b:SetAttribute("spell1", nil)
				b.spSpellName = nil
			end
			SP:SetSPFont(b.keybindText, "labels", math.max(7, math.floor(size * 9 / BAR_BTN + 0.5)), "OUTLINE", "Fonts\\ARIALN.TTF")
			b:Show()
		else
			b:SetAttribute("type1", nil)
			b:SetAttribute("spell1", nil)
			b:Hide()
		end
	end
	local long = n * size + math.max(n - 1, 0) * BAR_PAD + 2 * BAR_PAD
	if vertical then bar:SetSize(size + 2 * BAR_PAD, long) else bar:SetSize(long, size + 2 * BAR_PAD) end
	bar.spCount = n
end

-- the lights built (out of combat: in a fight they wait for its end), shown as the alerts' rule says, and the
-- scan's light (not WoW: Forever) set at once rather than at the next debuff change
local litAt, litWaiting = 0, false
local function LitSettled()
	local wait = litAt - GetTime()
	if wait > 0.02 then C_Timer.After(wait, LitSettled) return end
	litWaiting = false
	if not bar then return end
	if InCombatLockdown() then barPending = true return end
	BuildBarLights()
	SP:ApplyReactiveBarLights()
	if not ReactiveEngineAvailable() and SP.reactiveEventsSetup then SP:UpdateReactiveTotemDisplay() end
end

-- Everything again: layout, look, spot, keys, shown, lights. In a fight only what may change there (the off look,
-- the keys' text, the lights); the rest when it ends.
function SP:ReactiveBarRefresh()
	if not bar then
		if not BarOn() or InCombatLockdown() then
			if BarOn() then barPending = true end
			return
		end
		CreateBar()
	end
	if InCombatLockdown() then
		barPending = true
		BarPaint()
		BarKeys()
		self:ApplyReactiveBarLights()
		return
	end
	barPending = false
	BarLayout()
	BarDress()
	BarPlace()
	bar:SetShown(BarWanted() and (bar.spCount or 0) > 0)
	BarPaint()
	BarKeys()
	self:ApplyReactiveBarLights()
	-- the lights are built again once the settings settle (a color or size drag would build them on every step,
	-- and the game's displays are never freed: as the alerts' own rebuild waits, QueueReactiveRebuild)
	litAt = GetTime() + 0.4
	if not litWaiting then
		litWaiting = true
		C_Timer.After(0.4, LitSettled)
	end
end
local function BarQueue()
	if barQueued then return end
	barQueued = true
	C_Timer.After(0, function()
		barQueued = false
		SP:ReactiveBarRefresh()
	end)
end
SP.ReactiveBarQueue = BarQueue

-- Keybind Mode (ShamanPowerKeybindMode.lua): each shown button and the key it takes. Turn the Alert Off or On: the
-- alert's own binding (Key Bindings > ShamanPower Reactive Totems); Cast the Totem: a key on the button itself, as
-- Quick Totems have. { button, binding action, name in Keybind Mode }
function SP:ReactiveBarKeyButtons()
	local out = {}
	if not (bar and bar:IsShown()) then return out end
	for _, id in ipairs(BAR_IDS) do
		local b = bar.buttons[id]
		if b:IsShown() then
			if CastMode() then
				out[#out + 1] = { b, "CLICK " .. b:GetName() .. ":LeftButton", (b.spSpellName or BAR_TITLE[id]) .. " (Reactive Totems Bar)" }
			else
				out[#out + 1] = { b, BAR_BINDING[id], "Turn the " .. BAR_TITLE[id] .. " Alert Off or On (Reactive Totems Bar)" }
			end
		end
	end
	return out
end

-- Unlock UI: a box of its own (a module there needs a preview registration under the same key)
if SP.RegisterPreview and SP.PreviewRegistry and not SP.PreviewRegistry.reactivebar then
	SP:RegisterPreview("reactivebar", { frame = "ShamanPowerReactiveBar" })
end
if SP.UnlockModules then
	table.insert(SP.UnlockModules, {
		key = "reactivebar", label = "Reactive Totems Bar",
		enabled = function() return BarOn() and bar ~= nil and (bar.spCount or 0) > 0 end,
		frames = function()
			if BarOn() and bar and (bar.spCount or 0) > 0 then return { bar } end
			return {}
		end,
		save = function() SP:SaveReactiveBarSpot() end,
		reset = function() SP:ResetReactiveBarSpot() end,
	})
end

-- what redraws it: an alert switched (its off look), Reactive Totems' settings, ShamanPower on / off, the spellbook,
-- the totem bar's look, the keys, the group (the game-drawn lights are per unit), a zone, a fight's end
hooksecurefunc(SP, "SetReactiveAlertOn", function() BarPaint() end)
hooksecurefunc(SP, "ApplyReactiveEngineVisibility", function() SP:ApplyReactiveBarLights() end)
for _, name in ipairs({ "UpdateReactiveTotems", "ReactiveShownRefresh", "ApplyOnOff", "ApplySkin", "UpdateTotemBarFrame",
	"RefreshIconShapes", "RebuildReactiveEngine" }) do
	if type(SP[name]) == "function" then hooksecurefunc(SP, name, BarQueue) end
end
if type(SP.UpdateButtonKeybindText) == "function" then hooksecurefunc(SP, "UpdateButtonKeybindText", function() BarKeys() end) end
do
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "UPDATE_BINDINGS",
		"GROUP_ROSTER_UPDATE" }) do
		ev:RegisterEvent(e)
	end
	ev:SetScript("OnEvent", function(_, event)
		if event == "UPDATE_BINDINGS" then BarKeys() return end
		if event == "PLAYER_REGEN_ENABLED" and not barPending then return end
		if event ~= "PLAYER_REGEN_ENABLED" and not (bar or BarOn()) then return end
		BarQueue()
	end)
end
