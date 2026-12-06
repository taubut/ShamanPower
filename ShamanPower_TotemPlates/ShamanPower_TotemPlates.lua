-- ============================================================================
-- ShamanPower Totem Plates Module
-- Replaces totem nameplates with clean, recognizable icons
-- ============================================================================

local SP = ShamanPower
if not SP then return end

-- Mark module as loaded
SP.TotemPlatesLoaded = true

-- ============================================================================
-- Storage
-- ============================================================================

SP.activeTotemPlates = {}      -- unitId -> nameplate
SP.totemPlateCache = {}        -- Recycled frames
SP.detectedNameplateAddon = "Blizzard"

-- Theme (Appearance > Themes, spot mod.plates-colors): the enemy / friendly border.
-- nil on Standard: the colours set where a plate is filled stay exactly as they are.
local function ThemePlateBorder(frame)
    if not SP.ThemeColor then return end
    local r, g, b = SP:ThemeColor("mod.plates-colors", frame.isEnemy and "enemy" or "friendly")
    if r then frame:SetBackdropBorderColor(r, g, b, 1) end
end

-- ============================================================================
-- Totem Data: NPC IDs to Totem Info Mapping
-- Based on TotemPlates Constants_shared.lua
-- ============================================================================

-- Spell IDs for getting icons dynamically
local TOTEM_SPELL_IDS = {
    -- Fire Totems
    ["Searing Totem"] = 3599,
    ["Magma Totem"] = 8190,
    ["Fire Nova Totem"] = 1535,
    ["Flametongue Totem"] = 8227,
    ["Frost Resistance Totem"] = 8181,
    ["Fire Elemental Totem"] = 2894,
    ["Totem of Wrath"] = 30706,

    -- Water Totems
    ["Healing Stream Totem"] = 5394,
    ["Mana Tide Totem"] = 16190,
    ["Mana Spring Totem"] = 5675,
    ["Poison Cleansing Totem"] = 8166,
    ["Disease Cleansing Totem"] = 8170,
    ["Fire Resistance Totem"] = 8184,

    -- Earth Totems
    ["Tremor Totem"] = 8143,
    ["Earthbind Totem"] = 2484,
    ["Stoneclaw Totem"] = 5730,
    ["Stoneskin Totem"] = 8071,
    ["Strength of Earth Totem"] = 8075,
    ["Earth Elemental Totem"] = 2062,

    -- Air Totems
    ["Grounding Totem"] = 8177,
    ["Windfury Totem"] = 8512,
    ["Grace of Air Totem"] = 8835,
    ["Wrath of Air Totem"] = 3738,
    ["Tranquil Air Totem"] = 25908,
    ["Nature Resistance Totem"] = 10595,
    ["Windwall Totem"] = 15107,
    ["Sentry Totem"] = 6495,
}

-- Get icon texture for a totem
local function GetTotemIcon(totemName)
    local spellID = TOTEM_SPELL_IDS[totemName]
    if spellID then
        local _, _, icon = GetSpellInfo(spellID)
        return icon
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Totem pulse intervals (in seconds) - how often the totem "ticks"
-- Only totems that pulse have entries here
local TOTEM_PULSE_INTERVALS = {
    -- Earth Totems
    ["Tremor Totem"] = (SPCompat.FOREVER) and 4 or 3,   -- removes fear/charm/sleep: every 3 sec, 4 on WoW: Forever (Spell data)
    ["Earthbind Totem"] = 3,        -- Pulses every 3 sec to apply slow
    ["Stoneclaw Totem"] = 2,        -- Taunts every 2 sec

    -- Water Totems
    ["Healing Stream Totem"] = 2,   -- Heals every 2 sec
    ["Mana Spring Totem"] = 2,      -- Restores mana every 2 sec
    ["Mana Tide Totem"] = 3,        -- Pulses every 3 sec (12 sec duration, 4 ticks)
    ["Poison Cleansing Totem"] = 5, -- Cleanses every 5 sec
    ["Disease Cleansing Totem"] = 5, -- Cleanses every 5 sec

    -- Fire Totems
    ["Searing Totem"] = 2.2,        -- Attacks every ~2.2 sec
    ["Magma Totem"] = 2,            -- Pulses every 2 sec
    ["Fire Nova Totem"] = 4,        -- Explodes after delay (shows countdown)
}

-- Totem priority colors (how important to kill in PvP)
-- High priority = brighter/more visible colors
local TOTEM_COLORS = {
    -- High Priority (PvP important)
    ["Tremor Totem"] = {r = 1.0, g = 0.9, b = 0.1},       -- Yellow (breaks fear!)
    ["Grounding Totem"] = {r = 0.0, g = 0.5, b = 0.9},    -- Blue (absorbs spells!)
    ["Mana Tide Totem"] = {r = 0.1, g = 0.9, b = 0.2},    -- Bright green (huge mana!)
    ["Windfury Totem"] = {r = 0.96, g = 0.0, b = 0.07},   -- Red (melee damage!)
    ["Earthbind Totem"] = {r = 0.6, g = 0.4, b = 0.2},    -- Brown (slows!)
    ["Poison Cleansing Totem"] = {r = 0.4, g = 0.9, b = 0.4}, -- Light green
    ["Disease Cleansing Totem"] = {r = 0.4, g = 0.9, b = 0.4}, -- Light green

    -- Medium Priority
    ["Healing Stream Totem"] = {r = 0.2, g = 0.6, b = 1.0}, -- Water blue
    ["Mana Spring Totem"] = {r = 0.2, g = 0.6, b = 1.0},    -- Water blue
    ["Totem of Wrath"] = {r = 1.0, g = 0.4, b = 0.1},       -- Orange
    ["Wrath of Air Totem"] = {r = 0.8, g = 0.8, b = 1.0},   -- Light purple

    -- Lower Priority
    ["Searing Totem"] = {r = 1.0, g = 0.4, b = 0.1},        -- Orange-red
    ["Magma Totem"] = {r = 1.0, g = 0.3, b = 0.0},          -- Deep orange
    ["Fire Nova Totem"] = {r = 1.0, g = 0.2, b = 0.0},      -- Red-orange
    ["Flametongue Totem"] = {r = 1.0, g = 0.5, b = 0.2},    -- Light orange
    ["Frost Resistance Totem"] = {r = 0.5, g = 0.7, b = 1.0}, -- Ice blue
    ["Fire Resistance Totem"] = {r = 1.0, g = 0.6, b = 0.4}, -- Salmon
    ["Nature Resistance Totem"] = {r = 0.4, g = 0.8, b = 0.4}, -- Nature green
    ["Stoneclaw Totem"] = {r = 0.5, g = 0.4, b = 0.3},       -- Brown
    ["Stoneskin Totem"] = {r = 0.6, g = 0.5, b = 0.4},       -- Light brown
    ["Strength of Earth Totem"] = {r = 0.5, g = 0.3, b = 0.1}, -- Dark brown
    ["Grace of Air Totem"] = {r = 0.7, g = 0.7, b = 0.9},    -- Light blue
    ["Tranquil Air Totem"] = {r = 0.6, g = 0.6, b = 0.8},    -- Pale blue
    ["Windwall Totem"] = {r = 0.7, g = 0.8, b = 0.9},        -- Wind blue
    ["Sentry Totem"] = {r = 0.5, g = 0.5, b = 0.5},          -- Gray
    ["Fire Elemental Totem"] = {r = 1.0, g = 0.3, b = 0.0},  -- Fire
    ["Earth Elemental Totem"] = {r = 0.4, g = 0.3, b = 0.2}, -- Earth
}

-- NPC ID to Totem Name mapping
-- Comprehensive list from TotemPlates Constants
local npcIdToTotemName = {
    -- ========================================
    -- FIRE TOTEMS
    -- ========================================

    -- Searing Totem (all ranks)
    [2523] = "Searing Totem",
    [3902] = "Searing Totem",
    [3903] = "Searing Totem",
    [3904] = "Searing Totem",
    [7400] = "Searing Totem",
    [7402] = "Searing Totem",
    [15480] = "Searing Totem",

    -- Magma Totem (all ranks)
    [5929] = "Magma Totem",
    [7464] = "Magma Totem",
    [7465] = "Magma Totem",
    [7466] = "Magma Totem",
    [15484] = "Magma Totem",

    -- Fire Nova Totem (all ranks)
    [5879] = "Fire Nova Totem",
    [6110] = "Fire Nova Totem",
    [6111] = "Fire Nova Totem",
    [7844] = "Fire Nova Totem",
    [7845] = "Fire Nova Totem",
    [15482] = "Fire Nova Totem",
    [15483] = "Fire Nova Totem",

    -- Flametongue Totem (all ranks)
    [5950] = "Flametongue Totem",
    [6012] = "Flametongue Totem",
    [7423] = "Flametongue Totem",
    [10557] = "Flametongue Totem",
    [15485] = "Flametongue Totem",

    -- Frost Resistance Totem (all ranks)
    [5926] = "Frost Resistance Totem",  -- Rank 1
    [7412] = "Frost Resistance Totem",  -- Rank 2
    [7413] = "Frost Resistance Totem",  -- Rank 3
    [15486] = "Frost Resistance Totem", -- Rank 4 (TBC)

    -- Fire Elemental Totem
    [15439] = "Fire Elemental Totem",

    -- Totem of Wrath
    [17539] = "Totem of Wrath",

    -- ========================================
    -- WATER TOTEMS
    -- ========================================

    -- Healing Stream Totem (all ranks)
    [3527] = "Healing Stream Totem",
    [3906] = "Healing Stream Totem",
    [3907] = "Healing Stream Totem",
    [3908] = "Healing Stream Totem",
    [3909] = "Healing Stream Totem",
    [15488] = "Healing Stream Totem",

    -- Mana Tide Totem
    [10467] = "Mana Tide Totem",
    [11100] = "Mana Tide Totem",
    [11101] = "Mana Tide Totem",
    [277993] = "Mana Tide Totem",   -- rank 4 (WoW: Forever, the 10-15 patch)
    [17061] = "Mana Tide Totem",

    -- Mana Spring Totem (all ranks)
    [3573] = "Mana Spring Totem",
    [7414] = "Mana Spring Totem",
    [7415] = "Mana Spring Totem",
    [7416] = "Mana Spring Totem",
    [15489] = "Mana Spring Totem",

    -- Poison Cleansing Totem
    [5923] = "Poison Cleansing Totem",

    -- Disease Cleansing Totem
    [5924] = "Disease Cleansing Totem",

    -- Fire Resistance Totem (all ranks)
    [5927] = "Fire Resistance Totem",
    [7424] = "Fire Resistance Totem",
    [7425] = "Fire Resistance Totem",
    [15487] = "Fire Resistance Totem",

    -- ========================================
    -- EARTH TOTEMS
    -- ========================================

    -- Tremor Totem
    [5913] = "Tremor Totem",

    -- Earthbind Totem
    [2630] = "Earthbind Totem",

    -- Stoneclaw Totem (all ranks)
    [3579] = "Stoneclaw Totem",
    [3911] = "Stoneclaw Totem",
    [3912] = "Stoneclaw Totem",
    [3913] = "Stoneclaw Totem",
    [7398] = "Stoneclaw Totem",
    [7399] = "Stoneclaw Totem",
    [15478] = "Stoneclaw Totem",

    -- Stoneskin Totem (all ranks)
    [5873] = "Stoneskin Totem",
    [5919] = "Stoneskin Totem",
    [5920] = "Stoneskin Totem",
    [7366] = "Stoneskin Totem",
    [7367] = "Stoneskin Totem",
    [7368] = "Stoneskin Totem",
    [15470] = "Stoneskin Totem",
    [15474] = "Stoneskin Totem",

    -- Strength of Earth Totem (all ranks)
    [5874] = "Strength of Earth Totem",
    [5921] = "Strength of Earth Totem",
    [5922] = "Strength of Earth Totem",
    [7403] = "Strength of Earth Totem",
    [15464] = "Strength of Earth Totem",
    [15479] = "Strength of Earth Totem",

    -- Earth Elemental Totem
    [15430] = "Earth Elemental Totem",

    -- ========================================
    -- AIR TOTEMS
    -- ========================================

    -- Grounding Totem
    [5925] = "Grounding Totem",

    -- Windfury Totem (all ranks)
    [6112] = "Windfury Totem",   -- Rank 1
    [7483] = "Windfury Totem",   -- Rank 2
    [7484] = "Windfury Totem",   -- Rank 3
    [15496] = "Windfury Totem",  -- Rank 4 (TBC)
    [15497] = "Windfury Totem",  -- Rank 5 (TBC)

    -- Grace of Air Totem (all ranks)
    [7486] = "Grace of Air Totem",
    [7487] = "Grace of Air Totem",
    [15463] = "Grace of Air Totem",

    -- Wrath of Air Totem
    [15447] = "Wrath of Air Totem",

    -- Tranquil Air Totem
    [15803] = "Tranquil Air Totem",

    -- Nature Resistance Totem (all ranks)
    [7467] = "Nature Resistance Totem",
    [7468] = "Nature Resistance Totem",
    [7469] = "Nature Resistance Totem",
    [15490] = "Nature Resistance Totem",

    -- Windwall Totem (all ranks)
    [9687] = "Windwall Totem",
    [9688] = "Windwall Totem",
    [9689] = "Windwall Totem",
    [15492] = "Windwall Totem",

    -- Sentry Totem
    [3968] = "Sentry Totem",
}

-- Build totem data with icons and colors
local totemData = {}
for npcId, totemName in pairs(npcIdToTotemName) do
    if not totemData[totemName] then
        totemData[totemName] = {
            name = totemName,
            displayName = SPCompat.SpellLabel(TOTEM_SPELL_IDS[totemName], totemName),
            texture = GetTotemIcon(totemName),
            color = TOTEM_COLORS[totemName] or {r = 0.5, g = 0.5, b = 0.5},
            npcIds = {}
        }
    end
    table.insert(totemData[totemName].npcIds, npcId)
end

-- Rebuild reverse lookup with full data
local npcIdToTotem = {}
for name, data in pairs(totemData) do
    for _, npcId in ipairs(data.npcIds) do
        npcIdToTotem[npcId] = data
    end
end

-- ============================================================================
-- 3.0.9.1 (sheet A54): each totem's own plate settings, the plate's look and where plates show.
-- opt.totemPlates.totems[key] = { important, glowStyle ("shape" = Glow Shape, "default", "round",
-- "proc"), glowColor, size }; a hidden plate stays opt.totemPlates.perTotem[key] = false as before.
-- opt.totemPlates: iconPosition ("above" | "left" | "right"), borderSize (0-6, 2 as today's edge),
-- offsetX / offsetY, onlyPvP (arenas and battlegrounds), hideInRaid (on to start).
-- ============================================================================
local SPELL_TO_TOTEM = {}
for name, id in pairs(TOTEM_SPELL_IDS) do SPELL_TO_TOTEM[id] = name end
local function PlateKey(name) return "totem_" .. name:gsub(" ", "_"):lower() end
-- a totem's settings key (and its English name) from its rank-1 spell: the icon row lists totems by that spell
function SP:TotemPlateKeyForSpell(spellID)
    local name = SPELL_TO_TOTEM[spellID]
    if not name then return nil end
    return PlateKey(name), name
end
local function Settings()
    SP:EnsureProfileTable("totemPlates")
    return SP.opt.totemPlates
end
function SP:TotemPlateOwn(key, make)
    local s = Settings()
    s.totems = s.totems or {}
    if make and not s.totems[key] then s.totems[key] = {} end
    return s.totems[key]
end
function SP:TotemPlateHidden(key)
    local s = Settings()
    return s.perTotem ~= nil and s.perTotem[key] == false
end
function SP:SetTotemPlateHidden(key, hidden)
    local s = Settings()
    s.perTotem = s.perTotem or {}
    if hidden then s.perTotem[key] = false else s.perTotem[key] = nil end
    self:RefreshTotemPlatesLook()
end
function SP:TotemPlateImportant(key)
    local o = self:TotemPlateOwn(key)
    return o ~= nil and o.important == true
end
function SP:SetTotemPlateOwn(key, name, value)
    local o = self:TotemPlateOwn(key, true)
    o[name] = value
    if not next(o) then Settings().totems[key] = nil end
    self:RefreshTotemPlatesLook()
end
-- Copy Important To: this totem's Important, Glow Style and Glow Color onto another totem, or all
function SP:CopyTotemPlateImportant(from, to)
    local src = self:TotemPlateOwn(from) or {}
    local s = Settings()
    s.totems = s.totems or {}
    for id in pairs(SPELL_TO_TOTEM) do
        local key = self:TotemPlateKeyForSpell(id)
        if key and key ~= from and (to == "all" or to == key) then
            local o = s.totems[key] or {}
            o.important, o.glowStyle = src.important, src.glowStyle
            o.glowColor = src.glowColor and { r = src.glowColor.r, g = src.glowColor.g, b = src.glowColor.b } or nil
            if next(o) then s.totems[key] = o else s.totems[key] = nil end
        end
    end
    self:RefreshTotemPlatesLook()
end
function SP:ResetTotemPlate(key)
    local s = Settings()
    if s.totems then s.totems[key] = nil end
    if s.perTotem then s.perTotem[key] = nil end
    self:RefreshTotemPlatesLook()
end

-- Where plates show: Hide in Raids (on to start), Only in Arenas and Battlegrounds
function SP:TotemPlatesAllowedHere()
    local s = self.opt and self.opt.totemPlates
    if not s then return true end
    if s.hideInRaid ~= false and IsInRaid and IsInRaid() then return false end
    if s.onlyPvP then
        local _, kind = IsInInstance()
        return kind == "arena" or kind == "pvp"
    end
    return true
end

-- The plate's look: its own size, Border Size, Icon Position with the offsets, and the Important glow
local PLATE_GLOW_KEY = "tpImportant"
local function PlateSizeFor(s, key)
    local o = key and s.totems and s.totems[key]
    return (o and o.size) or s.iconSize or 40
end
local function PlateGlowTexture(frame)
    local g = frame.spGlow
    if g then return g end
    g = frame:CreateTexture(nil, "OVERLAY", nil, 1)
    g:SetPoint("TOPLEFT", frame, "TOPLEFT", -10, 10)
    g:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 10, -10)
    g:SetBlendMode("ADD")
    g:Hide()
    local ag = g:CreateAnimationGroup()
    ag:SetLooping("REPEAT")
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.35); a1:SetToAlpha(1); a1:SetDuration(0.6); a1:SetOrder(1)
    local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(1); a2:SetToAlpha(0.35); a2:SetDuration(0.6); a2:SetOrder(2)
    g.anim = ag
    frame.spGlow = g
    return g
end
-- the Important glow: the Glow Shape (or the totem's own style) in its color; Proc Glow is WeakAuras'
-- on the frame, as Ready Reminders do it. off: both gone.
function SP:TotemPlateGlow(frame, on, own)
    local tex = frame.spGlow
    if not on then
        if tex then tex.anim:Stop(); tex:Hide() end
        if frame.spProcGlow then self:ProcGlowStop(frame, PLATE_GLOW_KEY); frame.spProcGlow = nil end
        return
    end
    local style = (own and own.glowStyle) or "shape"
    if style == "shape" then style = (self.opt and self.opt.glowShape) or "default" end
    local c = own and own.glowColor
    local r, g, b = 1, 0.2, 0.2
    if type(c) == "table" then r, g, b = c.r or c[1] or r, c.g or c[2] or g, c.b or c[3] or b end
    if style == "proc" and SP.ProcGlow_Start and self.ProcGlowOptions then
        if tex then tex.anim:Stop(); tex:Hide() end
        local col = { r, g, b, 1 }
        if r > 0.98 and g > 0.98 and b > 0.98 then col = nil end   -- (white: the game's gold)
        SP.ProcGlow_Start(frame, self:ProcGlowOptions(frame, col, PLATE_GLOW_KEY, frame.spProcGlow and true or false))
        frame.spProcGlow = true
        return
    end
    if frame.spProcGlow then self:ProcGlowStop(frame, PLATE_GLOW_KEY); frame.spProcGlow = nil end
    tex = PlateGlowTexture(frame)
    if self.PaintGlowShape then self:PaintGlowShape(tex, style) end
    tex:SetVertexColor(r, g, b)
    tex:Show()
    tex.anim:Play()
end
function SP:ApplyTotemPlateLook(frame, host)
    local s = self.opt.totemPlates or {}
    local info = frame.totemInfo
    local key = info and info.settingsKey
    if not key and info and info.name then
        key = PlateKey(info.name)
        info.settingsKey = key
    end
    local size = PlateSizeFor(s, key)
    frame:SetSize(size, size)
    -- Border Size: the plate's edge (today's edge at 2; 0 is none)
    local edge = tonumber(s.borderSize)
    if edge == nil then edge = 2 end
    local want = (edge <= 0) and 0 or (4 + edge * 2)
    if frame.spEdge ~= want then
        frame.spEdge = want
        if want > 0 then
            frame:SetBackdrop({ bgFile = nil, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = want, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        end
    end
    if want > 0 then
        if frame.isEnemy then frame:SetBackdropBorderColor(0.82, 0.15, 0.08, 1) else frame:SetBackdropBorderColor(0.08, 0.82, 0.09, 1) end
        ThemePlateBorder(frame)
    else
        frame:SetBackdropBorderColor(0, 0, 0, 0)
    end
    -- Icon Position and the offsets, on the plate it belongs to
    if host then
        local pos, dx, dy = s.iconPosition or "above", tonumber(s.offsetX) or 0, tonumber(s.offsetY) or 0
        frame:ClearAllPoints()
        if pos == "left" then frame:SetPoint("RIGHT", host, "LEFT", -4 + dx, dy)
        elseif pos == "right" then frame:SetPoint("LEFT", host, "RIGHT", 4 + dx, dy)
        else frame:SetPoint("CENTER", host, "CENTER", dx, dy) end
    end
    local o = key and s.totems and s.totems[key]
    self:TotemPlateGlow(frame, o ~= nil and o.important == true, o)
end
-- A look or where setting changed: every plate on screen takes it (given back and taken again:
-- the hidden ones go, the others come back with the new look); the preview is filled again
function SP:RefreshTotemPlatesLook()
    local units = {}
    for unitId, nameplate in pairs(self.activeTotemPlates) do
        if not (type(unitId) == "string" and unitId:find("^demo")) and nameplate.totemPlateFrame then units[#units + 1] = unitId end
    end
    for _, unitId in ipairs(units) do
        self:OnTotemPlateUnitRemoved(unitId)
        if UnitExists(unitId) then self:OnTotemPlateUnitAdded(unitId) end
    end
    if self.totemPlatesDemoActive then self:TotemPlatesDemo(true) end
end

-- ============================================================================
-- Nameplate Addon Detection
-- ============================================================================

function SP:DetectNameplateAddon()
    local IsAddOnLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded

    if IsAddOnLoaded("Plater") then
        self.detectedNameplateAddon = "Plater"
    elseif IsAddOnLoaded("Kui_Nameplates") then
        self.detectedNameplateAddon = "Kui_Nameplates"
    elseif IsAddOnLoaded("ElvUI") then
        local E = _G.ElvUI and unpack(_G.ElvUI) or nil
        if E and E.private and E.private.nameplates and E.private.nameplates.enable then
            self.detectedNameplateAddon = "ElvUI"
        else
            self.detectedNameplateAddon = "Blizzard"
        end
    elseif IsAddOnLoaded("TidyPlates_ThreatPlates") then
        self.detectedNameplateAddon = "TidyPlates_ThreatPlates"
    elseif IsAddOnLoaded("TidyPlates") then
        self.detectedNameplateAddon = "TidyPlates"
    elseif IsAddOnLoaded("NeatPlates") then
        self.detectedNameplateAddon = "NeatPlates"
    else
        self.detectedNameplateAddon = "Blizzard"
    end
end

-- ============================================================================
-- Get Addon Frame for Nameplate
-- ============================================================================

function SP:GetNameplateAddonFrame(nameplate)
    local addon = self.detectedNameplateAddon

    if addon == "Blizzard" then
        return nameplate.UnitFrame
    elseif addon == "Plater" then
        return nameplate.unitFrame
    elseif addon == "ElvUI" then
        return nameplate.unitFrame
    elseif addon == "Kui_Nameplates" then
        return nameplate.kui
    elseif addon == "TidyPlates_ThreatPlates" then
        return nameplate.TPFrame
    elseif addon == "TidyPlates" then
        return nameplate.extended
    elseif addon == "NeatPlates" then
        return nameplate.extended
    end

    return nameplate.UnitFrame
end

-- ============================================================================
-- Toggle Addon Nameplate Visibility
-- ============================================================================

-- (3.0.9.22) WoW: Forever with WoW's own nameplates: the plate under a totem's icon goes to opacity 0 instead of
-- Hide / Show. Hiding or showing WoW's frame from here runs Blizzard's own OnHide / OnShow as ShamanPower's code,
-- and what they keep on that frame is then "tainted by ShamanPower"; WoW reuses the frame for later nameplates,
-- where its health colour update errored (a support code 12-02: CompactUnitFrame.lua:698 2359 times in a flight,
-- TargetUnit() and FocusUnit() blocked). Opacity runs none of Blizzard's code. Blizzard sets the frame's opacity
-- again in CompactUnitFrame_UpdateCenterStatusIcon (its range fade, also on every new unit), so it goes back to 0
-- right after that while the plate still carries one of our icons (hooksecurefunc: Blizzard's call stays its own).
local fadedPlates = {}   -- WoW's UnitFrame -> the nameplate holding it, while we keep it at opacity 0
local fadeHooked = false

local function FadeOnly(frame)
    return SPCompat.FOREVER and SP.detectedNameplateAddon == "Blizzard" and type(frame.SetAlpha) == "function"
end

local function HookFade()
    if fadeHooked or type(CompactUnitFrame_UpdateCenterStatusIcon) ~= "function" then return end
    fadeHooked = true
    hooksecurefunc("CompactUnitFrame_UpdateCenterStatusIcon", function(frame)
        local nameplate = fadedPlates[frame]
        if nameplate and nameplate.UnitFrame == frame and SP.activeTotemPlates[frame.unit] == nameplate then
            frame:SetAlpha(0)
        end
    end)
end

function SP:ToggleNameplateAddon(nameplate, show)
    local frame = self:GetNameplateAddonFrame(nameplate)
    if not frame then return end

    if FadeOnly(frame) then
        if show then
            -- only a plate we faded goes back (WoW's own frame is never touched otherwise)
            if fadedPlates[frame] then
                fadedPlates[frame] = nil
                frame:SetAlpha(1)
            end
        else
            HookFade()
            fadedPlates[frame] = nameplate
            frame:SetAlpha(0)
        end
        return
    end

    if show then
        if frame.UpdateAllElements then
            frame:Show()
            pcall(function()
                frame:UpdateAllElements("NAME_PLATE_UNIT_ADDED")
            end)
        else
            frame:Show()
        end
    else
        if frame.UpdateAllElements then
            pcall(function()
                frame:UpdateAllElements("NAME_PLATE_UNIT_REMOVED")
            end)
        end
        frame:Hide()
    end
end

-- ============================================================================
-- Create Totem Plate Frame
-- ============================================================================

function SP:CreateTotemPlateFrame(nameplate)
    local settings = self.opt.totemPlates or {}
    local size = settings.iconSize or 40

    -- Reuse cached frame or create new
    local frame
    if #self.totemPlateCache > 0 then
        frame = table.remove(self.totemPlateCache)
        -- a cached frame hangs off nothing, so a font or texture change skipped it:
        -- re-apply both (no-ops when nothing changed; pulseText's timer does its own)
        SP:SetSPFont(frame.name, "labels", 10, "OUTLINE")
        SP:SetSPStatusBarTexture(frame.pulseBar, "pulse", "Interface\\TargetingFrame\\UI-StatusBar")
    else
        frame = CreateFrame("Frame", nil, nil, "BackdropTemplate")
        frame:SetFrameLevel(1)
        frame:SetIgnoreParentAlpha(true)

        -- Background for border effect
        frame:SetBackdrop({
            bgFile = nil,
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 8,
            insets = { left = 2, right = 2, top = 2, bottom = 2 }
        })

        -- Icon texture
        frame.icon = frame:CreateTexture(nil, "ARTWORK")
        frame.icon:SetPoint("TOPLEFT", 2, -2)
        frame.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)  -- Remove icon borders

        -- Cooldown overlay (for pulse timer)
        frame.cooldown = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
        frame.cooldown:SetAllPoints(frame.icon)
        frame.cooldown:SetDrawEdge(false)
        frame.cooldown:SetDrawSwipe(true)
        frame.cooldown:SetHideCountdownNumbers(true)
        frame.cooldown:Hide()

        -- Pulse timer text (shows countdown to next pulse)
        frame.pulseText = frame:CreateFontString(nil, "OVERLAY")
        SP:SetSPFont(frame.pulseText, "labels", 14, "OUTLINE")
        frame.pulseText:SetPoint("CENTER", frame, "CENTER", 0, 0)
        frame.pulseText:SetTextColor(1, 1, 1, 1)
        frame.pulseText:Hide()

        -- Pulse bar (visual indicator)
        frame.pulseBar = CreateFrame("StatusBar", nil, frame)
        frame.pulseBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
        frame.pulseBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        frame.pulseBar:SetHeight(4)
        SP:SetSPStatusBarTexture(frame.pulseBar, "pulse", "Interface\\TargetingFrame\\UI-StatusBar")
        frame.pulseBar:SetStatusBarColor(1, 1, 1, 0.9)
        frame.pulseBar:SetMinMaxValues(0, 1)
        frame.pulseBar:SetValue(1)
        frame.pulseBar:Hide()

        -- Pulse bar background
        frame.pulseBarBg = frame.pulseBar:CreateTexture(nil, "BACKGROUND")
        frame.pulseBarBg:SetAllPoints()
        frame.pulseBarBg:SetColorTexture(0, 0, 0, 0.5)

        -- Optional name text
        frame.name = frame:CreateFontString(nil, "OVERLAY")
        SP:SetSPFont(frame.name, "labels", 10, "OUTLINE")
        frame.name:SetPoint("TOP", frame, "BOTTOM", 0, -2)

        -- Selection highlight
        frame.highlight = frame:CreateTexture(nil, "OVERLAY")
        frame.highlight:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
        frame.highlight:SetBlendMode("ADD")
        frame.highlight:SetAlpha(0)
        frame.highlight:SetPoint("TOPLEFT", 4, -4)
        frame.highlight:SetPoint("BOTTOMRIGHT", -4, 4)

        -- Enable mouse for tooltip hover
        frame:EnableMouse(true)

        -- Tooltip on hover
        frame:SetScript("OnEnter", function(self)
            if self.totemInfo then
                self.highlight:SetAlpha(0.3)
                if not (SP.opt and SP.opt.ShowTooltips) then return end   -- (3.0.9.20) General > Show Tooltips
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.totemInfo.displayName or self.totemInfo.name, 1, 1, 1)
                if self.isEnemy then
                    GameTooltip:AddLine("Enemy Totem", 1, 0.2, 0.2)
                else
                    GameTooltip:AddLine("Friendly Totem", 0.2, 1, 0.2)
                end
                GameTooltip:Show()
            end
        end)

        frame:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            self.highlight:SetAlpha(0)
        end)
    end

    frame:SetSize(size, size)
    frame:SetParent(nameplate)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", nameplate, "CENTER", 0, 0)

    return frame
end

-- ============================================================================
-- Update Totem Plate Highlights (for target selection)
-- ============================================================================

-- Restricted clients: unit identity (name/GUID) is secret on instanced maps.
-- Ask the client before touching it so nothing here ever branches on a secret.
local function SPIdentitySecret(unit)
	if C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret then
		local ok, v = pcall(C_Secrets.ShouldUnitIdentityBeSecret, unit)
		if not ok or (issecretvalue and issecretvalue(v)) or v == true then return true end
	end
	if issecretvalue and issecretvalue((UnitGUID(unit))) then return true end
	return false
end

function SP:UpdateTotemPlateHighlights()
    local settings = self.opt.totemPlates
    if not settings or not settings.enabled or self:IsOff() then return end
    if SPIdentitySecret("target") then return end
    local targetGUID = UnitGUID("target")
    if issecretvalue and issecretvalue(targetGUID) then return end

    for unitId, nameplate in pairs(self.activeTotemPlates) do
        local frame = nameplate.totemPlateFrame
        if frame and frame:IsShown() then
            local unitGUID = UnitGUID(unitId)
            if not (issecretvalue and issecretvalue(unitGUID)) and unitGUID and unitGUID == targetGUID then
                frame.highlight:SetAlpha(0.5)
            else
                frame.highlight:SetAlpha(0)
            end
        end
    end
end

-- ============================================================================
-- Main Event Handler - OnUnitAdded
-- ============================================================================

function SP:OnTotemPlateUnitAdded(unitId)
    local settings = self.opt.totemPlates
    if not settings or not settings.enabled or self:IsOff() then return end
    if not self:TotemPlatesAllowedHere() then return end   -- (A54) Hide in Raids / Only in Arenas and Battlegrounds
    if SPIdentitySecret(unitId) then return end   -- instanced map on a restricted client: Blizzard's own totem plates apply

    local nameplate = C_NamePlate.GetNamePlateForUnit(unitId)
    if not nameplate then return end

    -- Parse GUID to get NPC ID. Players' and pets' plates (most plates in PvP)
    -- are ruled out by the prefix before any string is split.
    local guid = UnitGUID(unitId)
    if (issecretvalue and issecretvalue(guid)) or not guid then return end
    if not strfind(guid, "^Creature%-") then return end

    local npcId = tonumber((select(6, strsplit("-", guid))))
    local totemInfo = npcIdToTotem[npcId]
    if not totemInfo then return end  -- Not a totem

    -- Check if this specific totem is enabled (the key is built once per totem type)
    local totemKey = totemInfo.settingsKey
    if not totemKey then
        totemKey = "totem_" .. totemInfo.name:gsub(" ", "_"):lower()
        totemInfo.settingsKey = totemKey
    end
    if settings.perTotem and settings.perTotem[totemKey] == false then
        self:ToggleNameplateAddon(nameplate, true)
        return
    end

    -- Check friendly/enemy filter
    local isEnemy = UnitIsEnemy("player", unitId)
    if isEnemy and settings.showEnemy == false then
        self:ToggleNameplateAddon(nameplate, true)
        return
    end
    if not isEnemy and settings.showFriendly == false then
        self:ToggleNameplateAddon(nameplate, true)
        return
    end

    -- Create/reuse totem plate frame
    local frame = self:CreateTotemPlateFrame(nameplate)
    frame.unitId = unitId
    frame.totemInfo = totemInfo
    frame.isEnemy = isEnemy

    -- Set icon
    frame.icon:SetTexture(totemInfo.texture)

    -- Set border color (red for enemy, green for friendly)
    if isEnemy then
        frame:SetBackdropBorderColor(0.82, 0.15, 0.08, 1)
    else
        frame:SetBackdropBorderColor(0.08, 0.82, 0.09, 1)
    end
    ThemePlateBorder(frame)   -- the theme's colours (nothing on Standard)
    self:ApplyTotemPlateLook(frame, nameplate)   -- (A54) its own size, Border Size, Icon Position, the Important glow

    -- Set alpha
    frame:SetAlpha(settings.alpha or 0.9)

    -- Optional name
    if settings.showName then
        frame.name:SetText(totemInfo.displayName)
        frame.name:Show()
    else
        frame.name:Hide()
    end

    -- Start pulse timer if this totem pulses
    local pulseInterval = TOTEM_PULSE_INTERVALS[totemInfo.name]
    if pulseInterval and settings.showPulseTimer ~= false then
        self:StartPulseTimer(frame, pulseInterval)
    else
        self:StopPulseTimer(frame)
    end

    -- Hide the underlying nameplate
    self:ToggleNameplateAddon(nameplate, false)

    nameplate.totemPlateFrame = frame
    frame:Show()

    self.activeTotemPlates[unitId] = nameplate

    -- Update highlights if this is our target
    self:UpdateTotemPlateHighlights()
end

-- ============================================================================
-- Main Event Handler - OnUnitRemoved
-- ============================================================================

function SP:OnTotemPlateUnitRemoved(unitId)
    local nameplate = self.activeTotemPlates[unitId]
    if not nameplate then return end

    if nameplate.totemPlateFrame then
        -- Stop pulse timer before recycling
        self:StopPulseTimer(nameplate.totemPlateFrame)
        self:TotemPlateGlow(nameplate.totemPlateFrame, false)   -- (A54)

        nameplate.totemPlateFrame:Hide()
        nameplate.totemPlateFrame:SetParent(nil)
        nameplate.totemPlateFrame:ClearAllPoints()
        table.insert(self.totemPlateCache, nameplate.totemPlateFrame)
        nameplate.totemPlateFrame = nil
    end

    self:ToggleNameplateAddon(nameplate, true)
    self.activeTotemPlates[unitId] = nil
end

-- ============================================================================
-- Update All Totem Plate Sizes
-- ============================================================================

function SP:UpdateTotemPlatesSize()
    local settings = self.opt.totemPlates or {}
    local size = settings.iconSize or 40

    for unitId, nameplate in pairs(self.activeTotemPlates) do
        local frame = nameplate.totemPlateFrame
        if frame then
            local own = frame.totemInfo and frame.totemInfo.settingsKey and settings.totems and settings.totems[frame.totemInfo.settingsKey]
            local n = (own and own.size) or size   -- (A54) its own size wins
            frame:SetSize(n, n)
        end
    end
end

-- ============================================================================
-- Pulse Timer Functions
-- ============================================================================

local PULSE_TICK = 1 / 30   -- a 4 px bar over a 2-5 s pulse looks the same at 30 updates a second

local function PulseOnUpdate(self, elapsed)
    self.pulseTick = (self.pulseTick or 0) + elapsed
    if self.pulseTick < PULSE_TICK then return end
    self.pulseTick = 0
    SP:UpdatePulseTimer(self)
end

-- green -> yellow -> red by the share of the pulse left
local function PulseBand(pct)
    if pct > 0.5 then return 1 elseif pct > 0.25 then return 2 end
    return 3
end

-- Start pulse timer for a totem plate frame
function SP:StartPulseTimer(frame, pulseInterval)
    if not pulseInterval or pulseInterval <= 0 then return end

    local settings = self.opt.totemPlates or {}
    if settings.showPulseTimer == false then return end

    frame.pulseInterval = pulseInterval
    frame.pulseStartTime = GetTime()
    frame.lastPulseTime = GetTime()
    -- Your own totem: its real drop time, so the countdown matches the totem bar's. The plate
    -- appears a frame or more after the drop (a recycled plate later still), and a clock started
    -- then runs that much behind the bar's. Another shaman's totem keeps the plate's own clock:
    -- the game does not say when it was dropped.
    local start = self:OwnTotemPlateStart(frame)
    if start then
        frame.pulseStartTime = start
        frame.lastPulseTime = start + math.floor((GetTime() - start) / pulseInterval) * pulseInterval
        -- the swipe starts from this cycle's real beginning too (its updater re-arms at a cycle's start)
        if settings.showPulseCooldown and frame.cooldown then
            frame.cooldown:SetCooldown(frame.lastPulseTime, pulseInterval)
            frame.cooldown:Show()
        end
    end

    -- Apply current size settings
    local textSize = settings.pulseTextSize or 14
    local barHeight = settings.pulseBarHeight or 4

    if frame.pulseText then
        SP:SetSPFont(frame.pulseText, "labels", textSize, "OUTLINE")
    end
    if frame.pulseBar then
        frame.pulseBar:SetHeight(barHeight)
    end

    -- Show pulse elements based on settings
    if settings.showPulseText ~= false then
        frame.pulseText:Show()
    end
    if settings.showPulseBar ~= false then
        frame.pulseBar:Show()
    end

    -- One shared handler for every plate (no new closure per plate), throttled
    -- to ~30 updates a second; the text and colours only change when what they
    -- show changes (see UpdatePulseTimer).
    frame.pulseTick = 0
    frame.pulseShownTenth, frame.pulseTextBand, frame.pulseBarBand = nil, nil, nil
    frame:SetScript("OnUpdate", PulseOnUpdate)
    SP:UpdatePulseTimer(frame)
end

-- The drop time of the totem on this plate when the game says the unit is yours (GetTotemInfo
-- knows it); nil for another shaman's, or when the game hides the owner (then the plate keeps
-- its own clock: a name match could be another shaman's totem of the same name). Which of your
-- four it is comes from the plate's own totem identity: its spell, so its element.
function SP:OwnTotemPlateStart(frame)
    local unit, info = frame.unitId, frame.totemInfo
    if not unit or not info or not self.GetElementTotemInfo or not UnitIsOwnerOrControllerOfUnit then return nil end
    local owned = UnitIsOwnerOrControllerOfUnit("player", unit)
    if (issecretvalue and issecretvalue(owned)) or owned ~= true then return nil end
    local spellID = TOTEM_SPELL_IDS[info.name]
    local element = spellID and self.TotemCastElement and self:TotemCastElement(spellID)
    if not element then return nil end
    local have, _, s = self:GetElementTotemInfo(element)
    if have ~= true or (issecretvalue and issecretvalue(s)) or type(s) ~= "number" or s <= 0 then return nil end
    return s
end

-- Stop pulse timer for a totem plate frame
function SP:StopPulseTimer(frame)
    frame.pulseInterval = nil
    frame.pulseStartTime = nil
    frame.lastPulseTime = nil
    frame.pulseShownTenth, frame.pulseTextBand, frame.pulseBarBand = nil, nil, nil   -- a recycled plate starts clean

    if frame.pulseText then
        frame.pulseText:Hide()
    end
    if frame.pulseBar then
        frame.pulseBar:Hide()
    end
    if frame.cooldown then
        frame.cooldown:Hide()
    end

    frame:SetScript("OnUpdate", nil)
end

-- Update pulse timer display
function SP:UpdatePulseTimer(frame)
    if not frame.pulseInterval then return end

    local settings = self.opt.totemPlates or {}
    local now = GetTime()
    local elapsed = now - frame.lastPulseTime
    local remaining = frame.pulseInterval - elapsed

    -- A new cycle: step on by whole intervals from the last pulse (starting over
    -- at "now" lost a frame's worth every cycle and drifted off the real pulses)
    if remaining <= 0 then
        frame.lastPulseTime = frame.lastPulseTime + math.floor(elapsed / frame.pulseInterval) * frame.pulseInterval
        remaining = frame.pulseInterval - (now - frame.lastPulseTime)
    end

    local pct = remaining / frame.pulseInterval
    local band = PulseBand(pct)

    -- Update pulse text: a new string only when the shown tenth changes
    if settings.showPulseText ~= false and frame.pulseText then
        local tenth = math.floor(remaining * 10 + 0.5)
        if tenth ~= frame.pulseShownTenth then
            frame.pulseShownTenth = tenth
            frame.pulseText:SetText(string.format("%.1f", tenth / 10))
        end
        -- Color based on urgency (green -> yellow -> red), only when it changes
        if band ~= frame.pulseTextBand then
            frame.pulseTextBand = band
            if band == 1 then
                frame.pulseText:SetTextColor(1, 1, 1, 1)  -- White
            elseif band == 2 then
                frame.pulseText:SetTextColor(1, 1, 0, 1)  -- Yellow
            else
                frame.pulseText:SetTextColor(1, 0.3, 0.3, 1)  -- Red
            end
        end
    end

    -- Update pulse bar
    if settings.showPulseBar ~= false and frame.pulseBar then
        frame.pulseBar:SetValue(pct)

        -- Color the bar based on progress, only when the band changes
        if band ~= frame.pulseBarBand then
            frame.pulseBarBand = band
            if band == 1 then
                frame.pulseBar:SetStatusBarColor(1, 1, 1, 0.9)  -- White
            elseif band == 2 then
                frame.pulseBar:SetStatusBarColor(1, 1, 0, 0.9)  -- Yellow
            else
                frame.pulseBar:SetStatusBarColor(1, 0.3, 0.3, 0.9)  -- Red
            end
        end
    end

    -- Update cooldown swipe (optional visual)
    if settings.showPulseCooldown and frame.cooldown then
        -- Only set cooldown once per cycle
        if elapsed < 0.1 then
            frame.cooldown:SetCooldown(frame.lastPulseTime, frame.pulseInterval)
            frame.cooldown:Show()
        end
    end
end

-- Update pulse timer settings for all active plates
function SP:UpdateTotemPlatesPulseSettings()
    local settings = self.opt.totemPlates or {}
    local textSize = settings.pulseTextSize or 14
    local barHeight = settings.pulseBarHeight or 4

    for unitId, nameplate in pairs(self.activeTotemPlates) do
        local frame = nameplate.totemPlateFrame
        if frame then
            -- Update font size
            if frame.pulseText then
                SP:SetSPFont(frame.pulseText, "labels", textSize, "OUTLINE")
            end

            -- Update bar height
            if frame.pulseBar then
                frame.pulseBar:SetHeight(barHeight)
            end

            if frame.pulseInterval then
                -- Update visibility based on new settings
                if settings.showPulseText ~= false then
                    frame.pulseText:Show()
                else
                    frame.pulseText:Hide()
                end

                if settings.showPulseBar ~= false then
                    frame.pulseBar:Show()
                else
                    frame.pulseBar:Hide()
                end

                if not settings.showPulseCooldown and frame.cooldown then
                    frame.cooldown:Hide()
                end

                -- If all pulse options are disabled, stop the timer
                if settings.showPulseTimer == false then
                    self:StopPulseTimer(frame)
                end
            end
        end
    end
end

-- ============================================================================
-- Event Frame Setup
-- ============================================================================

function SP:SetupTotemPlatesEvents()
    if self.totemPlatesEventFrame then return end

    local frame = CreateFrame("Frame")
    if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(frame, "Totem Plates") end
    frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")      -- (A54) Hide in Raids
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")    -- (A54) Only in Arenas and Battlegrounds

    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "NAME_PLATE_UNIT_ADDED" then
            SP:OnTotemPlateUnitAdded(...)
        elseif event == "NAME_PLATE_UNIT_REMOVED" then
            SP:OnTotemPlateUnitRemoved(...)
        elseif event == "PLAYER_TARGET_CHANGED" then
            if not SP:IsOff() then SP:UpdateTotemPlateHighlights() end   -- switched off: no plates to mark
        elseif event == "PLAYER_ENTERING_WORLD" then
            SP.activeTotemPlates = {}
        elseif event == "GROUP_ROSTER_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" then
            if not SP:IsOff() then SP:RefreshTotemPlatesLook() end   -- (A54) Hide in Raids / Only in Arenas and Battlegrounds
        end
    end)

    self.totemPlatesEventFrame = frame
end

function SP:EnableTotemPlatesEvents()
    if self.totemPlatesEventFrame then
        self.totemPlatesEventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        self.totemPlatesEventFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    end

    -- Enable CVars for totem nameplates (only out of combat)
    if SetCVar and not InCombatLockdown() then
        pcall(function()
            SetCVar("nameplateShowEnemyTotems", "1")
            SetCVar("nameplateShowFriendlyTotems", "1")
        end)
    end
end

function SP:DisableTotemPlatesEvents()
    if self.totemPlatesEventFrame then
        self.totemPlatesEventFrame:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
        self.totemPlatesEventFrame:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    end

    -- Clean up active plates
    for unitId, _ in pairs(self.activeTotemPlates) do
        self:OnTotemPlateUnitRemoved(unitId)
    end
end

-- ============================================================================
-- WoW's own nameplate options that Totem Plates needs
-- ============================================================================
-- A totem only gets an icon where WoW draws it a nameplate. Your own and other
-- friendly totems need WoW's friendly player nameplates (Shift+V) and the Minions
-- option under them; enemy totems need enemy nameplates (V) and their Minions. With
-- one off, WoW shows just the totem's floating name. Both clients name them the same
-- on their Options > Gameplay > Nameplates page (Blizzard_SettingsDefinitions_Frame,
-- Nameplates.lua). A client without one of them answers nil and is left alone.
local NAMEPLATE_NEEDS = {
    friendly = { "nameplateShowFriendlyPlayers", "nameplateShowFriendlyPlayerMinions" },
    enemy = { "nameplateShowEnemies", "nameplateShowEnemyMinions" },
}
local function ReadNameplateCVar(name)
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    if not get then return nil end
    local ok, v = pcall(get, name)
    if ok then return v end
end

-- What WoW's options leave out on one side ("friendly" or "enemy"): nil when nothing,
-- "players" when the side's nameplates are off, "minions" when only its Minions are.
function SP:TotemPlatesNameplateGap(side)
    local names = NAMEPLATE_NEEDS[side]
    if not names then return nil end
    if ReadNameplateCVar(names[1]) == "0" then return "players" end
    if ReadNameplateCVar(names[2]) == "0" then return "minions" end
    return nil
end

-- The settings page's "Turn On Friendly Nameplates" button, and only that: WoW's
-- friendly player nameplates and their Minions, each option on its own, out of combat
-- only (as turning Totem Plates on sets its options). Returns false in a fight.
function SP:TurnOnFriendlyNameplates()
    if InCombatLockdown() then return false end
    local set = SetCVar or (C_CVar and C_CVar.SetCVar)
    if not set then return false end
    for _, name in ipairs(NAMEPLATE_NEEDS.friendly) do
        if ReadNameplateCVar(name) ~= nil then pcall(set, name, "1") end
    end
    return true
end

-- (3.0.9.22, Lixins on Discord 11-27: other players' pets got health-bar nameplates once Totem Plates was on) WoW:
-- Forever counts totems as minions, so the Minions option friendly totem plates need also brings up the pets and
-- guardians. The game keeps an option for each under it (in the client, 12-04; its Options page shows only Minions):
-- pets and guardians off, totems on. They are WoW's options, not a profile's: read from WoW each time, set only on a
-- click, out of combat (as Turn On Friendly Nameplates).
local MINION_PARTS = { pets = "nameplateShowFriendlyPlayerPets", guardians = "nameplateShowFriendlyPlayerGuardians",
    totems = "nameplateShowFriendlyPlayerTotems" }
function SP:TotemPlatesOnlyTotemsAvailable()
    return ReadNameplateCVar(MINION_PARTS.pets) ~= nil and ReadNameplateCVar(MINION_PARTS.guardians) ~= nil
        and ReadNameplateCVar(MINION_PARTS.totems) ~= nil
end
function SP:TotemPlatesOnlyTotems()
    return ReadNameplateCVar(MINION_PARTS.pets) == "0" and ReadNameplateCVar(MINION_PARTS.guardians) == "0"
end
-- false: not now (a fight) or not on this client
function SP:SetTotemPlatesOnlyTotems(on)
    if InCombatLockdown() or not self:TotemPlatesOnlyTotemsAvailable() then return false end
    local set = SetCVar or (C_CVar and C_CVar.SetCVar)
    if not set then return false end
    pcall(set, MINION_PARTS.pets, on and "0" or "1")
    pcall(set, MINION_PARTS.guardians, on and "0" or "1")
    if on then pcall(set, MINION_PARTS.totems, "1") end
    return true
end

-- ============================================================================
-- Toggle Function
-- ============================================================================

function SP:ToggleTotemPlates()
    self:EnsureProfileTable("totemPlates")
    local enabled = self.opt.totemPlates.enabled and not (self.WindfuryOnly and self:WindfuryOnly()) and not self:IsOff()

    if enabled then
        self:SetupTotemPlatesEvents()
        self:EnableTotemPlatesEvents()

        -- Scan existing nameplates
        local nameplates = C_NamePlate.GetNamePlates()
        if nameplates then
            for _, nameplate in ipairs(nameplates) do
                local unitId = nameplate.namePlateUnitToken
                if unitId then
                    self:OnTotemPlateUnitAdded(unitId)
                end
            end
        end
    else
        self:DisableTotemPlatesEvents()
    end
end

-- ============================================================================
-- Initialize Function
-- ============================================================================

-- 3.0.9.1 (A54): Hide in Raids starts on, but a player who already had Totem Plates on keeps
-- plates in raids as before: set off for them, once. The flag lives in the profile, so a
-- profile switched to later gets its own pass (OnProfileChanged calls this too).
function SP:TotemPlatesCarryOver()
    self:EnsureProfileTable("totemPlates")
    local s = self.opt.totemPlates
    if not s.hideInRaidSet3091 then
        s.hideInRaidSet3091 = true
        if s.enabled and s.hideInRaid == nil then s.hideInRaid = false end
    end
end

function SP:InitializeTotemPlates()
    self:EnsureProfileTable("totemPlates")
    self:DetectNameplateAddon()
    self:TotemPlatesCarryOver()

    if self.opt.totemPlates.enabled and not (self.WindfuryOnly and self:WindfuryOnly()) and not self:IsOff() then
        self:SetupTotemPlatesEvents()
        self:EnableTotemPlatesEvents()
    end
end

-- ============================================================================
-- Setup Wizard Preview
-- Real plate frames (CreateTotemPlateFrame / StartPulseTimer) on mock
-- nameplates, registered in activeTotemPlates so the module's own size and
-- pulse updaters drive the preview exactly like live plates.
-- ============================================================================
-- npc = creature id (fallback model); element picks the faction model below
local DEMO_PLATES = {
    { name = "Tremor Totem",      enemy = true,  x = -120, y = 180, npc = 5913,  element = "earth" },
    { name = "Grounding Totem",   enemy = true,  x = 0,    y = 180, npc = 5925,  element = "air" },
    { name = "Windfury Totem",    enemy = true,  x = 120,  y = 180, npc = 15497, element = "air" },
    { name = "Mana Spring Totem", enemy = false, x = 0,    y = -60, npc = 15489, element = "water" },
}
-- Totem models differ by faction in TBC: Draenei have their own set, the
-- Horde races share the classic one. Display IDs (from the Draenei quest
-- totems 19636-19639 and the classic totem creatures).
local DEMO_MODELS = {
    draenei = { earth = 19073, fire = 19074, water = 19075, air = 19071 },
    horde   = { earth = 4588,  fire = 4589,  water = 4587,  air = 4590 },
}
-- A client without the Draenei race (WoW: Forever) has no Draenei totem
-- models either: those display IDs load as nothing, so every totem gets the
-- classic model there.
local function HasDraeneiModels()
    if C_CreatureInfo and C_CreatureInfo.GetRaceInfo then
        local ok, info = pcall(C_CreatureInfo.GetRaceInfo, 11)   -- 11 = Draenei
        return ok and info ~= nil
    end
    return true
end

-- WoW: Forever (Mainline family) gives each shaman race its own totem models.
-- The preview follows: the player's race for their totem, a rival's for the
-- enemy ones, by model file (SetModel with the FileDataID; these all exist in
-- that client's data). Races without a set of their own (Tauren) fall back to
-- the classic totem display below. Anniversary keeps its faction split.
local RACE_TOTEM_MODELS = {
    Orc      = { air = 329291, earth = 329292, fire = 329293, water = 329294 },
    Troll    = { air = 328323, earth = 328324, fire = 328325, water = 328326 },
    Dwarf    = { air = 328197, earth = 328198, fire = 328199, water = 328200 },
    Goblin   = { air = 365458, earth = 365271, fire = 364737, water = 365615 },
    Draenei  = { air = 126004, earth = 126005, fire = 126006, water = 126007 },
    Pandaren = { air = 608631, earth = 608634, fire = 608637, water = 608640 },
}
local function ApplyRaceModel(m, d)
    if not (SPCompat.FOREVER) then return false end
    local _, race = UnitRace("player")
    local alliance = UnitFactionGroup("player") == "Alliance"
    local set = d.enemy and RACE_TOTEM_MODELS[alliance and "Orc" or "Dwarf"] or RACE_TOTEM_MODELS[race or ""]
    local fdid = set and set[d.element]
    if not fdid then return false end
    local ok = pcall(m.SetModel, m, fdid)
    if not ok then return false end
    pcall(m.SetCamDistanceScale, m, 1.8)
    pcall(m.SetPosition, m, 0, 0, 0)
    pcall(m.SetFacing, m, 0.35)
    m.bodyTop = 70
    return true
end

local function ApplyDemoModel(m, d)
    if ApplyRaceModel(m, d) then return end
    local alliance = UnitFactionGroup("player") == "Alliance"
    local set = (d.enemy ~= alliance) and "draenei" or "horde"   -- enemy of Alliance = Horde look, etc.
    if set == "draenei" and not HasDraeneiModels() then set = "horde" end
    local id = DEMO_MODELS[set][d.element]
    if id then m:SetDisplayInfo(id) else m:SetCreature(d.npc) end
    -- the classic totem's beam makes it much taller than the Draenei crystal:
    -- pull its camera further back so the base stays inside the frame
    pcall(m.SetCamDistanceScale, m, (set == "draenei") and 1.6 or 2.0)
    pcall(m.SetPosition, m, 0, 0, 0)
    pcall(m.SetFacing, m, 0.35)
    -- how tall the totem body is inside the model frame (px from its bottom),
    -- so the plate can sit just above the head like a real nameplate
    m.bodyTop = (set == "draenei") and 84 or 60
end

function SP:TotemPlatesDemo(on)
    self:EnsureProfileTable("totemPlates")
    local settings = self.opt.totemPlates
    if not self.totemPlatesDemoFrame then
        local c = CreateFrame("Frame", "ShamanPowerTotemPlatesDemo", UIParent)
        c:SetSize(400, 470)
        c:SetPoint("CENTER")
        c:Hide()
        c.plates = {}
        for i, d in ipairs(DEMO_PLATES) do
            -- the real totem, standing where it would in the world
            local m = CreateFrame("PlayerModel", nil, c)
            m:SetSize(130, 160)
            m:SetPoint("TOP", c, "CENTER", d.x, d.y)
            ApplyDemoModel(m, d)
            -- the nameplate hugs the totem body; the beam rises through it
            local np = CreateFrame("Frame", nil, c)
            np:SetSize(120, 40)
            np:SetPoint("CENTER", m, "BOTTOM", 0, (m.bodyTop or 72) + 26)
            np:SetFrameLevel(m:GetFrameLevel() + 5)
            np.demo = d
            np.model = m
            c.plates[i] = np
        end
        self.totemPlatesDemoFrame = c
    end
    local c = self.totemPlatesDemoFrame

    -- The settings window's preview pane is tall and narrow: there the four
    -- plates sit two by two on a narrower frame (so the pane can draw them
    -- larger). The wizard's row layout is left exactly as it is.
    local paneLayout = self.previewPaneActive and true or false
    if on and c.paneLayout ~= paneLayout then
        c.paneLayout = paneLayout
        local PANE_POS = { { -70, 210 }, { 70, 210 }, { -70, -10 }, { 70, -10 } }
        c:SetSize(paneLayout and 290 or 400, 470)
        for i, np in ipairs(c.plates) do
            local d = np.demo
            local x, y = d.x, d.y
            if paneLayout and PANE_POS[i] then x, y = PANE_POS[i][1], PANE_POS[i][2] end
            np.model:ClearAllPoints()
            np.model:SetPoint("TOP", c, "CENTER", x, y)
        end
    end

    local function fill(np)
        local d = np.demo
        local frame = np.totemPlateFrame
        if not frame then
            frame = self:CreateTotemPlateFrame(np)
            np.totemPlateFrame = frame
        end
        local hidden = (d.enemy and settings.showEnemy == false) or (not d.enemy and settings.showFriendly == false)
            or (settings.enabled == false)
        frame.totemInfo = { name = d.name, displayName = SPCompat.SpellLabel(TOTEM_SPELL_IDS[d.name], d.name), texture = GetTotemIcon(d.name) }
        frame.isEnemy = d.enemy
        frame.icon:SetTexture(GetTotemIcon(d.name))
        if d.enemy then
            frame:SetBackdropBorderColor(0.82, 0.15, 0.08, 1)
        else
            frame:SetBackdropBorderColor(0.08, 0.82, 0.09, 1)
        end
        ThemePlateBorder(frame)
        frame:SetSize(settings.iconSize or 40, settings.iconSize or 40)
        self:ApplyTotemPlateLook(frame, np)   -- (A54) its own size, Border Size, Icon Position, the Important glow
        frame:SetAlpha(settings.alpha or 0.9)
        -- plate sits just above the totem body whatever the icon size
        if np.model then
            np:ClearAllPoints()
            np:SetPoint("CENTER", np.model, "BOTTOM", 0, (np.model.bodyTop or 72) + 6 + ((settings.iconSize or 40) / 2) + (settings.showName and 12 or 0))
            frame:SetFrameLevel(np:GetFrameLevel() + 2)   -- draw over the beam
        end
        if settings.showName then
            frame.name:SetText(frame.totemInfo.displayName)
            frame.name:Show()
        else
            frame.name:Hide()
        end
        local pulseInterval = TOTEM_PULSE_INTERVALS[d.name]
        if pulseInterval and settings.showPulseTimer ~= false then
            if not frame.pulseInterval then self:StartPulseTimer(frame, pulseInterval) end
        else
            self:StopPulseTimer(frame)
        end
        frame:SetShown(not hidden)
    end

    if on then
        self.totemPlatesDemoActive = true
        for i, np in ipairs(c.plates) do
            -- a PlayerModel forgets its model once hidden or re-parented (the
            -- preview harness does both when it hands the frame back): set it again
            if np.model then ApplyDemoModel(np.model, np.demo) end
            fill(np)
            self.activeTotemPlates["demo" .. i] = np
        end
        c:Show()
    else
        self.totemPlatesDemoActive = false
        for i, np in ipairs(c.plates) do
            local frame = np.totemPlateFrame
            if frame then
                self:StopPulseTimer(frame)
                frame:Hide()
                frame:SetParent(nil)
                frame:ClearAllPoints()
                table.insert(self.totemPlateCache, frame)
                np.totemPlateFrame = nil
            end
            self.activeTotemPlates["demo" .. i] = nil
        end
        c:Hide()
    end
end

if ShamanPower.RegisterPreview then
    ShamanPower:RegisterPreview("totemplates", { frame = "ShamanPowerTotemPlatesDemo", demo = "SP:TotemPlatesDemo", pad = 24 , pane = { maxScale = 1.5 } })   -- pane hint: settings window only
end

-- Enable ShamanPower switched: off gives every totem its own nameplate back;
-- on replaces them again if Totem Plates is on in the settings
SP:OnOnOff(function() SP:ToggleTotemPlates() end)

-- Theme changed (Appearance > Themes): repaint the plates on screen (today's
-- colours on Standard). Nothing runs otherwise.
if SP.OnThemeChanged then
    SP:OnThemeChanged(function()
        for _, nameplate in pairs(SP.activeTotemPlates) do
            local frame = nameplate.totemPlateFrame
            if frame then
                if frame.isEnemy then
                    frame:SetBackdropBorderColor(0.82, 0.15, 0.08, 1)
                else
                    frame:SetBackdropBorderColor(0.08, 0.82, 0.09, 1)
                end
                ThemePlateBorder(frame)
                SP:ApplyTotemPlateLook(frame, nameplate.totemPlateFrame and nameplate)   -- (A54: Border Size 0, the Glow Shape)
            end
        end
    end)
end
