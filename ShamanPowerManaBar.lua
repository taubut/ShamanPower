-- ============================================================================
-- The Mana Bar (built 3.0.9.13 from mockup A106, held back; shipped in 3.0.9.20 with mockup A119;
-- OFF by default, so nobody who already has a mana bar from another addon suddenly has two):
-- your mana as a bar you place anywhere (Unlock UI).
--   Look: WoW's mana blue on a thin black border by default; one texture for the whole bar, any
--   bar texture ShamanPower can pull in (its own, or Appearance's Bar Texture), Mana Blue / Water /
--   any color, the empty part in a Background Color, a border (Thin Black, Dark, None, or any
--   border texture), its width and height.
--   Text: two texts, each Mana / Max, Mana, Max Mana, Percent, Mana and Percent, Mana Missing
--   or Regen per 5 Seconds, on any of eleven spots in or around the bar, nudged, sized,
--   colored, outlined.
--   Extras: Low Mana Color (on, under 25%), Next Cast Mark (while you cast, the mana the cast
--   will spend shows darker at the end of the fill, as on WoW's own player frame), the
--   Five-Second Rule (a gold line that runs out for 5 seconds after you spend mana), and ready
--   icons beside the bar: Mana Tide Totem and your best mana potion light up when they're ready
--   and your mana is under the line (50%). Everything past Low Mana Color is off until picked.
--   (A119's Mana Ticks, Next Tick and Regen per Tick were taken out 11-28: WoW: Forever hides your
--   mana even out of a fight and sends about ten mana updates a second, no tick to time; owner:
--   "dont include mana ticks if we cant get it working", then "turn ticks off on anniversary too".)
--
-- WoW: Forever hides your own mana from addons: UnitPower("player") is a secret value in a fight
-- (measured 2026-11-13) and out of one too (the owner's /run of 11-28); UnitPowerMax stays plain.
-- Nothing here compares or adds up a secret: the bar's value, the texts (BreakUpLargeNumbers,
-- SetFormattedText, C_StringUtil) and UnitPowerPercent / UnitPowerMissing take it as the game
-- allows; Low Mana Color is a color curve, Show Below Full Mana, a full bar's empty Mana Missing
-- and the ready icons' "under the line" are curves too, all evaluated by UnitPowerPercent.
-- Whenever the value is plain (Anniversary) the same things are worked out in plain Lua. Your
-- regen (GetManaRegen) is hidden in a fight there too, so Regen per 5 Seconds is blank in one.
--
-- Settings: Bars > Mana Bar. opt.manaBar: on, Show, size, spot, the two texts, the extras. The
-- looks are top-level opt.manaBar* keys, part of the themes (ShamanPowerTheme.lua LOOK.opt; the
-- Dark card gives it the Dark border). Moved in Unlock UI. Hidden by Appearance > Visibility's
-- In Town like the other displays (SP.TOWN_MODULES "mb").
-- ============================================================================

local SP = ShamanPower
if not SP then return end
if select(2, UnitClass("player")) ~= "SHAMAN" then return end

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
local secret = issecretvalue or function() return false end

-- everything this file keeps, in one table (few locals)
local MB = {
	W = 220, H = 16, POS = { anchor = "CENTER", x = 0, y = -200 },
	TEX = "Interface\\TargetingFrame\\UI-StatusBar",
	MANA = { r = 0, g = 0, b = 1 },                    -- WoW's mana blue (PowerBarColor.MANA)
	LOW = { r = 1, g = 0.5, b = 0.1 },
	BG = { r = 0.04, g = 0.05, b = 0.08, a = 0.8 },
	COST = { r = 0, g = 0, b = 0, a = 0.5 },           -- the Next Cast Mark: the fill's own color, darker
	FSR = 5,                                           -- the five-second rule
	GOLD = { 1, 0.82, 0 },
	READY_AT = 0.5,                                    -- the ready icons light up under 50% mana
	TIDE = 16190,                                      -- Mana Tide Totem (rank 1; SPCompat knows its ranks)
	TEXT = {   -- each text's defaults
		{ show = "curmax", spot = "center", x = 0, y = 0, outline = "OUTLINE" },
		{ show = "none", spot = "right", x = 0, y = 0, outline = "OUTLINE" },
	},
	-- where a text sits: its point, the bar's point, the gap that keeps it off the edge
	SPOTS = {
		{ key = "left",       label = "Inside, Left",      p = "LEFT",        rp = "LEFT",        x = 4,  y = 0,  j = "LEFT" },
		{ key = "center",     label = "Inside, Center",    p = "CENTER",      rp = "CENTER",      x = 0,  y = 0,  j = "CENTER" },
		{ key = "right",      label = "Inside, Right",     p = "RIGHT",       rp = "RIGHT",       x = -4, y = 0,  j = "RIGHT" },
		{ key = "aboveleft",  label = "Above, Left",       p = "BOTTOMLEFT",  rp = "TOPLEFT",     x = 0,  y = 2,  j = "LEFT" },
		{ key = "above",      label = "Above, Center",     p = "BOTTOM",      rp = "TOP",         x = 0,  y = 2,  j = "CENTER" },
		{ key = "aboveright", label = "Above, Right",      p = "BOTTOMRIGHT", rp = "TOPRIGHT",    x = 0,  y = 2,  j = "RIGHT" },
		{ key = "belowleft",  label = "Below, Left",       p = "TOPLEFT",     rp = "BOTTOMLEFT",  x = 0,  y = -2, j = "LEFT" },
		{ key = "below",      label = "Below, Center",     p = "TOP",         rp = "BOTTOM",      x = 0,  y = -2, j = "CENTER" },
		{ key = "belowright", label = "Below, Right",      p = "TOPRIGHT",    rp = "BOTTOMRIGHT", x = 0,  y = -2, j = "RIGHT" },
		{ key = "leftof",     label = "Left of the Bar",   p = "RIGHT",       rp = "LEFT",        x = -4, y = 0,  j = "RIGHT" },
		{ key = "rightof",    label = "Right of the Bar",  p = "LEFT",        rp = "RIGHT",       x = 4,  y = 0,  j = "LEFT" },
	},
	SHOWS = {
		{ key = "curmax",    label = "Mana / Max (4,820 / 6,100)" },
		{ key = "cur",       label = "Mana (4,820)" },
		{ key = "max",       label = "Max Mana (6,100)" },
		{ key = "pct",       label = "Percent (79%)" },
		{ key = "curpct",    label = "Mana and Percent (4,820 (79%))" },
		{ key = "missing",   label = "Mana Missing (-1,280)" },
		{ key = "regen5",    label = "Regen per 5 Seconds (+120 mp5)" },
		{ key = "none",      label = "Nothing" },
	},
	-- the mana potions, from the game's own data (ItemSparse, ItemEffect, SpellEffect: WoW: Forever and
	-- Anniversary, read 2026-11-28): what each gives back on average. The best one you carry and can use
	-- is the one shown; on a tie, the first here.
	POTIONS = {
		{ id = 31677, mana = 3200 },    -- Fel Mana Potion (400 every 3 seconds)
		{ id = 22832, mana = 2400 }, { id = 32948, mana = 2400 }, { id = 33935, mana = 2400 },   -- Super, Auchenai, Crystal
		{ id = 23823, mana = 2400 }, { id = 33093, mana = 2400 },   -- Mana Potion Injector
		{ id = 32902, mana = 2400 }, { id = 32903, mana = 2400 },   -- Bottled Nethergon Energy, Cenarion Mana Salve (one place each)
		{ id = 13444, mana = 1800 }, { id = 28101, mana = 1800 },   -- Major, Unstable
		{ id = 31840, mana = 1800 }, { id = 31841, mana = 1800 }, { id = 31854, mana = 1800 }, { id = 31855, mana = 1800 },   -- Major Combat
		{ id = 13443, mana = 1200 }, { id = 18841, mana = 1200 }, { id = 288897, mana = 1200 },   -- Superior, Combat, Superior (WoW: Forever)
		{ id = 17351, mana = 1120 }, { id = 6149, mana = 800 }, { id = 17352, mana = 640 }, { id = 3827, mana = 520 },
		{ id = 3385, mana = 320 }, { id = 287969, mana = 320 }, { id = 2455, mana = 160 }, { id = 287968, mana = 160 },
		{ id = 282013, pct = 0.2 },     -- Restored Mana Potion (WoW: Forever): 20% of your mana
	},
	spentAt = nil,   -- when you last spent mana (the five-second rule runs from here)
}
SP.MANA_BAR = MB

function MB.Opt()
	local o = SP.opt
	if not o then return {} end
	o.manaBar = o.manaBar or {}
	return o.manaBar
end
function MB.On()
	return SP.opt ~= nil and MB.Opt().enabled == true and not (SP.IsOff and SP:IsOff())
end
function SP:ManaBarOn() return MB.On() end
-- a text saved on Next Tick or Regen per Tick (taken out 11-28 with Mana Ticks: WoW: Forever hides
-- your mana even out of a fight, the owner's /run: issecretvalue(UnitPower"player") true out of
-- combat, and sends about ten mana updates a second, 14 seconds after a heal counted 11 11 10 11 10
-- 11 10 11 9 11 10 11 9 11, so no tick to time) shows the text's default
local GONE_SHOWS = { nexttick = true, regentick = true }
function MB.TextOpt(i, k)
	local t = MB.Opt()["text" .. i]
	local v = type(t) == "table" and t[k] or nil
	if k == "show" and GONE_SHOWS[v] then v = nil end
	if v == nil then v = MB.TEXT[i][k] end
	return v
end
function MB.SetTextOpt(i, k, v)
	local o = MB.Opt()
	o["text" .. i] = type(o["text" .. i]) == "table" and o["text" .. i] or {}
	o["text" .. i][k] = v
end
function MB.TextShows(show)
	return MB.TextOpt(1, "show") == show or MB.TextOpt(2, "show") == show
end
local function Look(k) return SP.opt and SP.opt[k] end
local function SpotOf(key) for _, s in ipairs(MB.SPOTS) do if s.key == key then return s end end return MB.SPOTS[2] end
local function Color(c, d)
	if type(c) == "table" then return c.r or c[1] or d.r, c.g or c[2] or d.g, c.b or c[3] or d.b, c.a or c[4] or d.a or 1 end
	return d.r, d.g, d.b, d.a or 1
end
local function plain(v) return v ~= nil and not secret(v) end

-- the bar's own color: WoW's mana blue, Water (Element Colors), or the player's
function MB.BarRGB()
	local mode = Look("manaBarColorMode")
	if mode == "custom" then return Color(Look("manaBarColor"), MB.MANA) end
	if mode == "water" then
		local c = SP.ElementColors and SP.ElementColors[3]   -- (Water, in the palette in use)
		if type(c) == "table" and c.r then return c.r, c.g, c.b end
		return 0.2, 0.5, 0.9
	end
	return MB.MANA.r, MB.MANA.g, MB.MANA.b
end

-- the fill's inside size (the border taken off): where the Next Cast Mark and the gold line go
function MB.Inner()
	local o = MB.Opt()
	local e = MB.edge or 1
	return math.max(1, (tonumber(o.width) or MB.W) - 2 * e), math.max(1, (tonumber(o.height) or MB.H) - 2 * e)
end

-- ---------------------------------------------------------------------------
-- Curves (the game evaluates them on a secret percentage; 0..1 in, as Blizzard's own CurveConstants)
-- ---------------------------------------------------------------------------
function MB.Curves()
	local CU = C_CurveUtil
	if not (CU and CU.CreateCurve and CreateColor) then return nil end
	local step = Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step or 1
	if not MB.pct then
		MB.pct = CU.CreateCurve()
		MB.pct:AddPoint(0, 0); MB.pct:AddPoint(1, 100)
		MB.notFull = CU.CreateCurve()   -- 1 below full mana, 0 at full (Show Below Full Mana, a full bar's empty Mana Missing)
		MB.notFull:SetType(step)
		MB.notFull:AddPoint(0, 1); MB.notFull:AddPoint(1, 0)
	end
	-- Low Mana Color: the low color under the line, the bar's own above it
	local at = tonumber(MB.Opt().lowAt) or 0.25
	local r, g, b = MB.BarRGB()
	local lr, lg, lb = Color(Look("manaBarLowColor"), MB.LOW)
	local sig = string.format("%.3f %.3f %.3f %.3f %.3f %.3f %.3f", at, r, g, b, lr, lg, lb)
	if MB.lowSig ~= sig then
		MB.lowSig = sig
		MB.low = CU.CreateColorCurve()
		MB.low:SetType(step)
		MB.low:AddPoint(0, CreateColor(lr, lg, lb, 1))
		MB.low:AddPoint(at, CreateColor(r, g, b, 1))
	end
	-- the ready icons: 1 under Light Up Under, 0 from there up
	local ra = tonumber(MB.Opt().readyAt) or MB.READY_AT
	if MB.underAt ~= ra then
		MB.underAt = ra
		MB.under = CU.CreateCurve()
		MB.under:SetType(step)
		MB.under:AddPoint(0, 1); MB.under:AddPoint(ra, 0)
	end
	return true
end

-- ---------------------------------------------------------------------------
-- The bar
-- ---------------------------------------------------------------------------
local function Font(fs, size, outline)
	local flags = (outline == "none") and "" or (outline or "OUTLINE")
	if SP.SetSPFont then SP:SetSPFont(fs, "timers", size, flags) else fs:SetFont(STANDARD_TEXT_FONT, size, flags) end
end

-- a ready icon: the dark picture underneath, the lit one (full color, glowing) over it
local function MakeIcon(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:EnableMouse(false)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetColorTexture(0, 0, 0, 1)
	b.bg:SetAllPoints()
	b.dark = b:CreateTexture(nil, "ARTWORK")
	b.dark:SetPoint("TOPLEFT", 1, -1); b.dark:SetPoint("BOTTOMRIGHT", -1, 1)
	b.dark:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.dark:SetDesaturated(true)
	b.dark:SetVertexColor(0.55, 0.55, 0.55)
	b.lit = CreateFrame("Frame", nil, b)
	b.lit:SetAllPoints()
	b.lit.icon = b.lit:CreateTexture(nil, "ARTWORK")
	b.lit.icon:SetPoint("TOPLEFT", 1, -1); b.lit.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.lit.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.lit.glow = b.lit:CreateTexture(nil, "OVERLAY")
	b.lit.glow:SetBlendMode("ADD")
	b.lit.glow:SetVertexColor(MB.GOLD[1], MB.GOLD[2], MB.GOLD[3], 1)
	if SP.ShapeGlow then SP:ShapeGlow(b.lit.glow, "alert") else b.lit.glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert") end
	b.lit:Hide()
	-- (3.0.9.24, denko) Show Time Left: the seconds while it cools down, over the dark picture
	b.timeHost = CreateFrame("Frame", nil, b)
	b.timeHost:SetAllPoints()
	b.timeHost:EnableMouse(false)
	b.time = b.timeHost:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(b.time, "timers", 12, "OUTLINE")   -- (a font before any text: the game refuses text on a string without one)
	b.time:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.time:SetTextColor(1, 1, 1)
	b:Hide()
	return b
end

function MB.Make()
	if MB.f then return MB.f end
	local f = CreateFrame("Frame", "ShamanPowerManaBar", UIParent)
	f:SetSize(MB.W, MB.H)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(false)   -- (it takes no clicks: Unlock UI's box moves it)
	if f.SetDontSavePosition then f:SetDontSavePosition(true) end
	f.bg = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	f.bar = CreateFrame("StatusBar", nil, f)
	f.bar:SetMinMaxValues(0, 1); f.bar:SetValue(1)
	if f.bar.SetClipsChildren then f.bar:SetClipsChildren(true) end   -- (the Next Cast Mark stops at the bar's left end)
	f.cost = CreateFrame("StatusBar", nil, f.bar)   -- Next Cast Mark: the mana the cast will spend, filled from the right
	f.cost:SetReverseFill(true)
	f.cost:SetMinMaxValues(0, 1); f.cost:SetValue(0)
	f.cost:SetFrameLevel(f.bar:GetFrameLevel() + 1)
	f.cost:Hide()
	f.edges = {}
	for i = 1, 4 do f.edges[i] = f:CreateTexture(nil, "BORDER", nil, 1); f.edges[i]:SetColorTexture(0, 0, 0, 1) end
	f.vig = {}
	for i = 1, 2 do f.vig[i] = f.bar:CreateTexture(nil, "OVERLAY", nil, 5); f.vig[i]:SetColorTexture(0, 0, 0, 1) end
	f.backdrop = CreateFrame("Frame", nil, f, "BackdropTemplate")
	f.backdrop:SetFrameLevel(f.bar:GetFrameLevel() + 1)
	f.over = CreateFrame("Frame", nil, f)   -- (texts and the gold line: over the fill and a border texture)
	f.over:SetAllPoints(f)
	f.over:SetFrameLevel(f.bar:GetFrameLevel() + 2)
	f.fsr = f.over:CreateTexture(nil, "OVERLAY", nil, 7)
	f.fsr:SetColorTexture(MB.GOLD[1], MB.GOLD[2], MB.GOLD[3], 1)
	f.fsr:Hide()
	f.text = {}
	for i = 1, 2 do f.text[i] = f.over:CreateFontString(nil, "OVERLAY"); Font(f.text[i], 11) end
	f.ready = CreateFrame("Frame", nil, f)   -- the ready icons beside the bar
	f.ready:SetSize(1, 1)
	f.icons = { MakeIcon(f.ready), MakeIcon(f.ready) }   -- [1] Mana Tide Totem, [2] the mana potion
	MB.f = f
	f:Hide()
	return f
end

-- (3.0.9.22, a player via the owner 12-06: "ROUNDED corners on the mana bar"; the owner: "add a real rounded shape
-- for the mana bar, so it has nice rounded corners, just let people toggle on or off what shape they want") Shape:
-- Square (as always) or Rounded. Rounded: every part of the bar takes the same corners through masks (Media/Textures/
-- Mask_Bar*, made by tools/make_bar_corners.py), each picture's edge carried on past it (CLAMP). In game (12-06) the
-- game took only three masks on a picture (the fourth corner stayed square), and dropped a picture's masks when the
-- bar was laid out again (the setting on, 0 masks on the fill). So: at most two masks on any picture, and after every
-- layout (and every fill change) each picture's masks are checked against the game's own list and put back.
--   the bar's inside (background, fill, vignette, Next Cast Mark, the gold line): one mask per end (Mask_BarEnd_L/R),
--     a square as high as the inside, rounding both corners there: radius MB.CORNER_Q of that height
--   Thin Black / Dark: each edge cut round at its own two corners (Mask_BarCorner_*), and in each corner a black
--     square cut to a quarter ring (its corner mask, and Mask_BarHole_* taking out the inside): the border's corners
--     around the inside's, the same center
-- A border texture draws its own corners; the bar inside it is rounded. A mask works only on its own frame's textures:
-- each frame its own masks, made the first time Rounded is picked.
local CORNERS = { "TL", "TR", "BL", "BR" }
local CORNER_AT = { TL = "TOPLEFT", TR = "TOPRIGHT", BL = "BOTTOMLEFT", BR = "BOTTOMRIGHT" }
local CORNER_IN = { TL = { 1, -1 }, TR = { -1, -1 }, BL = { 1, 1 }, BR = { -1, 1 } }
local EDGE_CORNERS = { { "TL", "TR" }, { "BL", "BR" }, { "TL", "BL" }, { "TR", "BR" } }   -- (f.edges: top, bottom, left, right)
local MASKS = "Interface\\AddOns\\ShamanPower\\Media\\Textures\\Mask_Bar"
MB.CORNER_Q = 0.35   -- (Mask_BarEnd_L/R are drawn for it: tools/make_bar_corners.py Q)
-- one mask of `host`, made once
local function Mask(host, key, file)
	host.spRound = host.spRound or {}
	local m = host.spRound[key]
	if not m then
		m = host:CreateMaskTexture()
		m:SetTexture(MASKS .. file, "CLAMP", "CLAMP")
		host.spRound[key] = m
	end
	return m
end
-- `host`'s two end masks on the ends of the bar's inside (f.bar), each as wide as the inside is high; the list kept
local function Ends(host, bar, hi)
	local l, r = Mask(host, "endL", "End_L"), Mask(host, "endR", "End_R")
	l:ClearAllPoints(); l:SetPoint("TOPLEFT", bar, "TOPLEFT"); l:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT"); l:SetWidth(hi)
	r:ClearAllPoints(); r:SetPoint("TOPRIGHT", bar, "TOPRIGHT"); r:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT"); r:SetWidth(hi)
	host.spRound.ends = host.spRound.ends or { l, r }
	return host.spRound.ends
end
-- the masks a texture should have (nil: none), checked against the game's own list
local function Keep(t, want)
	if not t then return end
	local had = t.spMasks
	if had and had ~= want then
		for _, m in ipairs(had) do pcall(t.RemoveMaskTexture, t, m) end
	end
	t.spMasks = want
	if not want then return end
	local n = t:GetNumMaskTextures()
	if secret(n) then return end
	for _, m in ipairs(want) do
		local on = false
		for i = 1, n do if t:GetMaskTexture(i) == m then on = true break end end
		if not on then t:AddMaskTexture(m) end
	end
end
function MB.Rounded() return Look("manaBarShape") == "rounded" end
-- the corners' radius inside the border (ri) and outside it (r)
function MB.Radius(h, e)
	local ri = MB.CORNER_Q * math.max(1, h - 2 * e)
	return ri + e, ri
end
-- the fill and the Next Cast Mark: the game redraws them on every change, their masks checked again
function MB.KeepFill(f)
	local t = f.bar:GetStatusBarTexture()
	if t and t.spMasks then Keep(t, t.spMasks) end
	t = f.cost:GetStatusBarTexture()
	if t and t.spMasks then Keep(t, t.spMasks) end
end
function MB.Shape(f, _, h, e)
	local on = MB.Rounded()
	local ring = on and e > 0
	local fill, cost = f.bar:GetStatusBarTexture(), f.cost:GetStatusBarTexture()
	local r, ri = MB.Radius(h, e)
	local hi = math.max(1, h - 2 * e)
	local inF, inBar, inCost, inOver
	if on then
		inF, inBar, inCost, inOver = Ends(f, f.bar, hi), Ends(f.bar, f.bar, hi), Ends(f.cost, f.bar, hi), Ends(f.over, f.bar, hi)
	end
	if ring then
		local R = f.spRound
		for _, c in ipairs(CORNERS) do
			local o, k, s = Mask(f, "outer" .. c, "Corner_" .. c), Mask(f, "hole" .. c, "Hole_" .. c), CORNER_IN[c]
			o:ClearAllPoints(); o:SetSize(2 * r, 2 * r); o:SetPoint(CORNER_AT[c], f, CORNER_AT[c], 0, 0)
			k:ClearAllPoints(); k:SetSize(ri, ri); k:SetPoint(CORNER_AT[c], f, CORNER_AT[c], s[1] * e, s[2] * e)
			R["ring" .. c] = R["ring" .. c] or { o, k }
		end
		if not R.edge then
			R.edge = {}
			for i, two in ipairs(EDGE_CORNERS) do R.edge[i] = { R["outer" .. two[1]], R["outer" .. two[2]] } end
		end
		f.ring = f.ring or {}
		for _, c in ipairs(CORNERS) do
			local t = f.ring[c]
			if not t then
				t = f:CreateTexture(nil, "BORDER", nil, 1)
				t:SetColorTexture(0, 0, 0, 1)
				f.ring[c] = t
			end
			t:ClearAllPoints()
			t:SetSize(r, r)
			t:SetPoint(CORNER_AT[c], f, CORNER_AT[c], 0, 0)
		end
	end
	-- (last, after every point is set: what the game dropped is put back)
	for _, c in ipairs(CORNERS) do
		local t = f.ring and f.ring[c]
		if t then
			t:SetShown(ring)
			Keep(t, ring and f.spRound["ring" .. c] or nil)
		end
	end
	for i = 1, 4 do Keep(f.edges[i], ring and f.spRound.edge[i] or nil) end
	Keep(f.bg, inF)
	Keep(fill, inBar)
	for i = 1, 2 do Keep(f.vig[i], inBar) end
	Keep(cost, inCost)
	Keep(f.fsr, inOver)
end

-- every look and layout setting onto the frame (a setting changed, a profile, a theme)
function MB.Layout()
	local f = MB.Make()
	local o = MB.Opt()
	local w, h = tonumber(o.width) or MB.W, tonumber(o.height) or MB.H
	f:SetSize(w, h)
	if not (o.pos and SP:ApplyPositionRecord(f, o.pos)) then SP:ApplyPositionRecord(f, MB.POS) end
	-- the border: Thin Black (1), Dark (3, with a vignette on the fill), None, or a border texture
	local border = Look("manaBarBorder") or "thin"
	local e = (border == "thin" and 1) or (border == "dark" and 3) or 0
	MB.edge = e
	for i = 1, 4 do f.edges[i]:ClearAllPoints() end
	f.edges[1]:SetPoint("TOPLEFT"); f.edges[1]:SetPoint("TOPRIGHT"); f.edges[1]:SetHeight(e)
	f.edges[2]:SetPoint("BOTTOMLEFT"); f.edges[2]:SetPoint("BOTTOMRIGHT"); f.edges[2]:SetHeight(e)
	f.edges[3]:SetPoint("TOPLEFT"); f.edges[3]:SetPoint("BOTTOMLEFT"); f.edges[3]:SetWidth(e)
	f.edges[4]:SetPoint("TOPRIGHT"); f.edges[4]:SetPoint("BOTTOMRIGHT"); f.edges[4]:SetWidth(e)
	for i = 1, 4 do f.edges[i]:SetShown(e > 0) end
	f.bar:ClearAllPoints()
	f.bar:SetPoint("TOPLEFT", e, -e); f.bar:SetPoint("BOTTOMRIGHT", -e, e)
	f.bg:ClearAllPoints()
	f.bg:SetPoint("TOPLEFT", e, -e); f.bg:SetPoint("BOTTOMRIGHT", -e, e)
	local vh = (h - 2 * e) * 0.3
	for i, top in ipairs({ true, false }) do
		local v = f.vig[i]
		v:ClearAllPoints(); v:SetHeight(math.max(1, vh))
		local clear, dark = { r = 0, g = 0, b = 0, a = 0 }, { r = 0, g = 0, b = 0, a = 0.55 }
		if top then v:SetPoint("TOPLEFT"); v:SetPoint("TOPRIGHT"); v:SetGradient("VERTICAL", clear, dark)
		else v:SetPoint("BOTTOMLEFT"); v:SetPoint("BOTTOMRIGHT"); v:SetGradient("VERTICAL", dark, clear) end
		v:SetShown(border == "dark")
	end
	local edgeFile = border == "texture" and LSM and Look("manaBarBorderTexture") and LSM:Fetch("border", Look("manaBarBorderTexture"), true)
	if edgeFile then
		local size = tonumber(o.borderSize) or 12
		f.backdrop:ClearAllPoints()
		f.backdrop:SetPoint("TOPLEFT", -size / 3, size / 3); f.backdrop:SetPoint("BOTTOMRIGHT", size / 3, -size / 3)
		f.backdrop:SetBackdrop({ edgeFile = edgeFile, edgeSize = size })
		f.backdrop:SetBackdropBorderColor(Color(Look("manaBarBorderColor"), { r = 1, g = 1, b = 1, a = 1 }))
		f.backdrop:Show()
	else
		f.backdrop:Hide()
	end
	-- one texture for the whole bar (owner 11-28: "have a single texture"): its own, else Appearance's
	-- Bar Texture, else WoW's status bar; the fill in the bar's color, the empty part in the Background Color
	local name = Look("manaBarTexture") or Look("barTexture")
	local path = name and LSM and LSM:Fetch("statusbar", name, true) or MB.TEX
	f.bar:SetStatusBarTexture(path)
	f.bg:SetTexture(path)
	f.bg:SetVertexColor(Color(Look("manaBarBgColor"), MB.BG))
	-- the Next Cast Mark: pinned to the fill's right edge, as wide as the fill can be, the same texture shaded dark
	local fill = f.bar:GetStatusBarTexture()
	f.cost:ClearAllPoints()
	if fill then
		f.cost:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
		f.cost:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	end
	local iw = MB.Inner()
	f.cost:SetWidth(iw)
	f.cost:SetStatusBarTexture(path)
	-- (3.0.9.24, denko: "make it easier to see") Next Cast Mark Color: its own color and opacity, else the dark as always
	f.cost:SetStatusBarColor(Color(MB.Opt().markColor, MB.COST))
	if not MB.Opt().mark then f.cost:Hide() end
	-- the texts
	for i = 1, 2 do
		local fs, s = f.text[i], SpotOf(MB.TextOpt(i, "spot"))
		local size = tonumber(MB.TextOpt(i, "size")) or math.max(9, math.floor(h * 0.7))
		Font(fs, size, MB.TextOpt(i, "outline"))
		fs:ClearAllPoints()
		fs:SetPoint(s.p, f, s.rp, s.x + (tonumber(MB.TextOpt(i, "x")) or 0), s.y + (tonumber(MB.TextOpt(i, "y")) or 0))
		fs:SetJustifyH(s.j)
		fs:SetTextColor(Color(MB.TextOpt(i, "color"), { r = 1, g = 1, b = 1, a = 1 }))
	end
	-- the five-second line: along the bottom of the fill
	f.fsr:ClearAllPoints()
	f.fsr:SetPoint("BOTTOMLEFT", f.bar, "BOTTOMLEFT", 0, 0)
	f.fsr:SetHeight(math.max(2, math.floor((h - 2 * e) * 0.18)))
	MB.Shape(f, w, h, e)
	MB.ReadyLayout()
	MB.lowSig = nil
end

-- Next Cast Mark (owner 11-28: "it should just mark every next cast where the mana will be drained
-- to", as WoW's own player frame shows it): while you cast, the mana the cast will spend shows
-- darker at the end of the fill. It is its own status bar, filled from the right and pinned to the
-- fill's right edge, so it follows your mana without a number being read or worked out: in a fight
-- on WoW: Forever the spell (and so its cost) can be a secret, and a status bar takes it as it is.
-- The bar clips it at its left end. Instant spells draw nothing (no cast to wait on), as on WoW's frame.
-- (The 11-13 build drew a line at one picked spell's cost, counted from empty mana.)
function MB.CastCost(spellID)
	if not secret(spellID) and type(spellID) ~= "number" then return nil end
	local get = C_Spell and C_Spell.GetSpellPowerCost   -- (both clients)
	if not get then return nil end
	local costs = get(spellID)
	if type(costs) ~= "table" then return nil end
	for _, c in ipairs(costs) do
		local t = c.type
		-- (a hidden power type: a shaman's spells cost mana only, so the first cost is the mana)
		if secret(t) or t == 0 or (plain(c.name) and c.name == "MANA") then return c.cost end
	end
	return nil
end
-- Only compare readable costs. A missing rank or a hidden cost is not a free cast.
local function callMana(id)
	if secret(id) or type(id) ~= "number" or id <= 0 then return end
	local ok, cost = pcall(MB.CastCost, id)
	if ok and not secret(cost) and type(cost) == "number" and cost >= 0 then return cost end
end

local function compareMoveCosts(self, now)
	local total = 0
	for element = 1, 4 do
		local have, name, start, duration = self:GetElementTotemInfo(element)
		if have then
			if not secret(start) and not secret(duration) and type(start) == "number" and type(duration) == "number" and duration > 0 then
				local expires = start + duration
				if expires > now then self._moveUntil = math.min(self._moveUntil, expires) end
			end
			local entry = self.shadowTotems[element]
			if not entry or entry.setPending or entry.name ~= name then return nil end
			local cost = callMana(entry.spellID)
			if not cost then return nil end
			total = total + cost
		end
	end
	if total == 0 then return false end
	local call = callMana(437009)
	-- Recall refunds a quarter. On a tie there is no saving.
	if not call then return nil end
	if call * 4 == total * 3 then return false end
	if call * 4 < total * 3 then return 437009 end
	return 36936
end

-- The cooldown bar and Ready Reminders ask for the same answer, sometimes four
-- times in one pass. Cache ties and empty slots too. Player auras can change costs.
function SP:TotemMoveSpell()
	local now = GetTime()
	local gen = self._totemInfoGen or 0
	local aura = self.auraGen and self.auraGen.player
	if self._moveGen == gen and self._moveAura == aura and now < self._moveUntil then
		return self._moveChoice
	end
	-- A missed update gets another look on demand, without a separate ticker.
	self._moveUntil = now + 2
	local choice = compareMoveCosts(self, now)
	if choice == nil then
		-- An unconfirmed drop or a hidden cost may settle on the next pass.
		self._moveUntil = math.min(self._moveUntil, now + 0.2)
	end
	self._moveGen, self._moveAura, self._moveChoice = gen, aura, choice or false
	return self._moveChoice
end

function MB.CastStart(spellID)
	local f = MB.f
	if not f then return end
	local cost   -- (no "and / or" on it: the cost may be a secret)
	if MB.Opt().mark then cost = MB.CastCost(spellID) end
	if not secret(cost) and (type(cost) ~= "number" or cost <= 0) then f.cost:Hide() return end
	f.cost:SetMinMaxValues(0, UnitPowerMax("player", 0))
	f.cost:SetValue(cost)
	f.cost:Show()
	if MB.Rounded() then MB.KeepFill(f) end   -- (Shape: the game may drop the fill's masks on a change)
end
function MB.CastStop()
	if MB.f then MB.f.cost:Hide() end
end

-- ---------------------------------------------------------------------------
-- The five-second rule
-- ---------------------------------------------------------------------------
function MB.InFsr(now) return MB.spentAt ~= nil and ((now or GetTime()) - MB.spentAt) < MB.FSR end

-- your regen per second, outside and inside the five-second rule (nil: the game hides it, a fight on WoW: Forever)
function MB.Regen()
	if not GetManaRegen then return nil end
	local base, casting = GetManaRegen()
	if not (plain(base) and plain(casting)) or type(base) ~= "number" or type(casting) ~= "number" then return nil end
	return base, casting
end

-- the gold line: runs out over the five seconds
function MB.FsrDraw(f, now, w)
	if MB.Opt().fsr ~= true or not MB.InFsr(now) then f.fsr:Hide() return end
	f.fsr:SetWidth(math.max(0.01, w * (MB.spentAt + MB.FSR - now) / MB.FSR))
	f.fsr:Show()
end

-- Regen per 5 Seconds: what comes back (less while the five-second rule runs)
function MB.LiveText(fs, show, now)
	local base, casting = MB.Regen()
	if not base then fs:SetText("") return end   -- (hidden in a fight on WoW: Forever)
	local per = MB.InFsr(now) and casting or base
	fs:SetFormattedText("+%d mp5", math.floor(per * 5 + 0.5))
end
local LIVE = { regen5 = true }

-- something moves: the gold line running, or Regen per 5 Seconds changing when it runs out
function MB.Running(now)
	return MB.InFsr(now) and (MB.Opt().fsr == true or MB.TextShows("regen5") or MB.CustomLive())
end
function MB.OnUpdate(_, elapsed)
	local f = MB.f
	if not f then return end
	local now = GetTime()
	MB.FsrDraw(f, now, (MB.Inner()))
	MB.acc = (MB.acc or 0) + (elapsed or 0)
	if MB.acc >= 0.1 or elapsed == nil then
		MB.acc = 0
		for i = 1, 2 do
			local c = MB.Custom(i)
			if c then
				if c.live then MB.CustomText(f.text[i], c, now) end
			else
				local show = MB.TextOpt(i, "show")
				if LIVE[show] then MB.LiveText(f.text[i], show, now) end
			end
		end
	end
	if not MB.Running(now) then
		f.over:SetScript("OnUpdate", nil)   -- (asleep until mana is spent)
		MB.awake = nil
	end
end
function MB.Wake()
	local f = MB.f
	if not (f and f:IsShown()) then return end
	if MB.Running() then
		if not MB.awake then MB.awake = true; f.over:SetScript("OnUpdate", MB.OnUpdate) end
		MB.OnUpdate(nil, nil)
	else
		MB.OnUpdate(nil, nil)   -- (one last drawing: lines away, texts as they are now)
	end
end

-- mana spent: the five-second rule starts
function MB.Spent()
	if not (MB.f and MB.f:IsShown()) then return end
	MB.spentAt = GetTime()
	MB.Wake()
end

-- ---------------------------------------------------------------------------
-- The ready icons: Mana Tide Totem and your best mana potion, beside the bar
-- ---------------------------------------------------------------------------
local function ItemCooldownReady(id)
	local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not get then return false end
	local start, dur, enable = get(id)
	if not (plain(start) and plain(dur) and plain(enable)) then return false end
	if enable == false or enable == 0 then return false end
	if type(dur) ~= "number" or dur <= 1.5 then return true end
	return (start + dur - GetTime()) <= 0
end
local function SpellCooldownReady(id)
	if SPCompat and SPCompat.CooldownRunning then
		return SPCompat.CooldownRunning(id, "now") == false   -- (false, "gcd" too: only the global cooldown)
	end
	local get = GetSpellCooldown
	if not get then return false end
	local start, dur, enable = get(id)
	if not (plain(start) and plain(dur) and plain(enable)) then return false end
	if enable == false or enable == 0 then return false end
	return type(dur) ~= "number" or dur <= 1.5 or (start + dur - GetTime()) <= 0
end

-- the best mana potion in your bags you can use (nil: none)
function MB.BestPotion()
	local count = GetItemCount or (C_Item and C_Item.GetItemCount)
	if not count then return nil end
	local usable = (C_Item and C_Item.IsUsableItem) or IsUsableItem
	local max = UnitPowerMax("player", 0)
	if not plain(max) or type(max) ~= "number" then max = 0 end
	local best, bestV
	for _, p in ipairs(MB.POTIONS) do
		local n = count(p.id)
		if plain(n) and type(n) == "number" and n > 0 then
			local ok = true
			if usable then
				local u = usable(p.id)
				if plain(u) and not u then ok = false end   -- (too low a level for it)
			end
			local v = p.mana or (p.pct or 0) * max
			if ok and (not bestV or v > bestV) then best, bestV = p.id, v end
		end
	end
	return best
end

-- (3.0.9.22, Bobjee on Discord 11-29: "above or below bar in addition to left or right") Icons Side: the icon's
-- point, the bar's point, the gap, and the way the row runs from there (1 rightward, -1 leftward, 0 centered)
MB.READY_SPOTS = {
	right      = { p = "LEFT",        rp = "RIGHT",       x = 6,  y = 0,  dir = 1 },
	left       = { p = "RIGHT",       rp = "LEFT",        x = -6, y = 0,  dir = -1 },
	aboveleft  = { p = "BOTTOMLEFT",  rp = "TOPLEFT",     x = 0,  y = 4,  dir = 1 },
	above      = { p = "BOTTOM",      rp = "TOP",         x = 0,  y = 4,  dir = 0 },
	aboveright = { p = "BOTTOMRIGHT", rp = "TOPRIGHT",    x = 0,  y = 4,  dir = -1 },
	belowleft  = { p = "TOPLEFT",     rp = "BOTTOMLEFT",  x = 0,  y = -4, dir = 1 },
	below      = { p = "TOP",         rp = "BOTTOM",      x = 0,  y = -4, dir = 0 },
	belowright = { p = "TOPRIGHT",    rp = "BOTTOMRIGHT", x = 0,  y = -4, dir = -1 },
}
-- the icons' size: with the bar's height
function MB.ReadySize()
	local h = tonumber(MB.Opt().height) or MB.H
	return math.max(16, math.min(48, h + 10))
end

-- where the icons sit (Left / Right of the bar) and how big (with the bar's height)
function MB.ReadyLayout()
	local f = MB.f
	if not f then return end
	local o = MB.Opt()
	local size = MB.ReadySize()
	f.ready:ClearAllPoints()
	if o.readySide == "left" then f.ready:SetPoint("RIGHT", f, "LEFT", -6, 0)
	else f.ready:SetPoint("LEFT", f, "RIGHT", 6, 0) end
	for _, b in ipairs(f.icons) do
		b:SetSize(size, size)
		b.lit.glow:ClearAllPoints()
		b.lit.glow:SetPoint("TOPLEFT", -size * 0.3, size * 0.3)
		b.lit.glow:SetPoint("BOTTOMRIGHT", size * 0.3, -size * 0.3)
	end
	MB.ReadyScan()
end

-- which icons show, their pictures, ready or not (cooldowns, bags: plain facts, never the mana)
function MB.ReadyScan()
	local f = MB.f
	if not f then return end
	local o = MB.Opt()
	local tide, potion = f.icons[1], f.icons[2]
	tide.want, potion.want = false, false
	if o.tide == true and SPCompat and SPCompat.KnowsSpellID and SPCompat.KnowsSpellID(MB.TIDE) then
		local id = SPCompat.HighestKnownRank and SPCompat.HighestKnownRank(MB.TIDE) or MB.TIDE
		local tex = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)) or (GetSpellTexture and GetSpellTexture(id))
		tide.want, tide.id, tide.tex = true, id, tex
		tide.isReady = SpellCooldownReady(id)
	end
	-- (the bags are looked through only when they changed, a level, max mana or a setting: not on every cooldown)
	if MB.potionDirty ~= false then MB.potionID, MB.potionDirty = MB.BestPotion(), false end
	local pid = o.potion == true and MB.potionID or nil
	if pid then
		local tex = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(pid)) or (GetItemIcon and GetItemIcon(pid))
		potion.want, potion.id, potion.tex = true, pid, tex
		potion.isReady = ItemCooldownReady(pid)
	end
	-- in a row from the bar outward (Mana Tide nearest); above or below it: from that corner, or centered
	local s = MB.READY_SPOTS[o.readySide or "right"] or MB.READY_SPOTS.right
	local n, i, cooling = (tide.want and 1 or 0) + (potion.want and 1 or 0), 0, false
	local step = MB.ReadySize() + 4
	for _, b in ipairs({ tide, potion }) do
		b:ClearAllPoints()
		if b.want then
			local off = (s.dir == 0) and (i - (n - 1) / 2) or (i * s.dir)
			b:SetPoint(s.p, f, s.rp, s.x + off * step, s.y)
			i = i + 1
			b.dark:SetTexture(b.tex or 134400)
			b.lit.icon:SetTexture(b.tex or 134400)
			b:Show()
			if not b.isReady then cooling = true end
		else
			b:Hide()
		end
	end
	MB.ReadyTimePaint(tide, true); MB.ReadyTimePaint(potion, false)
	-- something cooling: looked at again each second until it's ready (asleep otherwise)
	if cooling and f:IsShown() then
		if not MB.readyTicker and C_Timer and C_Timer.NewTicker then MB.readyTicker = C_Timer.NewTicker(1, function() MB.ReadyScan() end) end
	elseif MB.readyTicker then
		MB.readyTicker:Cancel(); MB.readyTicker = nil
	end
	MB.ReadyPaint()
end

-- (3.0.9.24, denko on Discord: "a countdown on mana tide / mana pots cooldown ... similar to action bar cooldowns")
-- Show Time Left: an icon's seconds while it cools down, as Ready Reminders write them (seconds, then "2m"). Mana
-- Tide on WoW: Forever: the game writes it from its duration object, so it counts in fights too; otherwise from the
-- readable cooldown, once a second (ReadyScan's ticker). A potion's cooldown the game hides in a fight: no number.
function MB.ReadyTimePaint(b, isSpell)
	local fs = b and b.time
	if not fs then return end
	local want = MB.Opt().readyTime == true and b.want and not b.isReady
	if not want then
		if SP.CountdownUnbind then SP:CountdownUnbind(fs) end
		fs:SetText("")
		return
	end
	SP:SetSPFont(fs, "timers", math.max(9, math.floor(MB.ReadySize() * 0.42 + 0.5)), "OUTLINE")
	if isSpell and C_Spell and C_Spell.GetSpellCooldownDuration and SP.CountdownBind then
		local ok, d = pcall(C_Spell.GetSpellCooldownDuration, b.id, true)
		if ok and d and SP:CountdownBind(fs, d, "ready") then return end
	end
	if SP.CountdownUnbind then SP:CountdownUnbind(fs) end
	local get = isSpell and GetSpellCooldown or ((C_Container and C_Container.GetItemCooldown) or GetItemCooldown)
	local start, dur = nil, nil
	if get then start, dur = get(b.id) end
	if not (plain(start) and plain(dur)) or type(start) ~= "number" or type(dur) ~= "number" or dur <= 1.5 then
		fs:SetText("")
		return
	end
	local left = start + dur - GetTime()
	if left <= 0 then fs:SetText("") return end
	fs:SetText(left >= 60 and (math.ceil(left / 60) .. "m") or tostring(math.ceil(left)))
end

-- lit or dark: ready, and under the line (a plain 0 / 1, or the game's curve on a secret mana value)
function MB.ReadyPaint(under)
	local f = MB.f
	if not f then return end
	if under ~= nil then MB.underV = under else under = MB.underV end
	local procOn = SP.ProcGlowOn and SP:ProcGlowOn()
	for _, b in ipairs(f.icons) do
		local lit = b.want and b.isReady
		if lit then
			b.lit:Show()
			b.lit:SetAlpha(under or 0)
			b.lit.glow:SetShown(not procOn)
			if procOn and not b.proc and SP.ProcGlowStart then SP:ProcGlowStart(b.lit, 1, 1, 1, "mb"); b.proc = true end
			if not procOn and b.proc then SP:ProcGlowStop(b.lit, "mb"); b.proc = nil end
		else
			if b.proc then SP:ProcGlowStop(b.lit, "mb"); b.proc = nil end
			b.lit:Hide()
		end
	end
end

-- ---------------------------------------------------------------------------
-- Painting
-- ---------------------------------------------------------------------------
-- one text: what it shows, from the value as the game hands it over (plain or secret)
local function Comma(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end
function MB.Text(fs, show, cur, max, pct, missing, hidden)
	if show == "none" then fs:Hide() return end
	fs:Show()
	fs:SetAlpha(1)
	if show == "curmax" then fs:SetFormattedText("%s / %s", Comma(cur), Comma(max))
	elseif show == "cur" then fs:SetText(Comma(cur))
	elseif show == "max" then fs:SetText(Comma(max))
	elseif show == "pct" then fs:SetFormattedText("%.0f%%", pct)
	elseif show == "curpct" then fs:SetFormattedText("%s (%.0f%%)", Comma(cur), pct)
	elseif show == "missing" then
		fs:SetFormattedText("-%s", Comma(missing))
		if hidden ~= nil then fs:SetAlpha(hidden) end   -- (nothing missing: no "-0")
	elseif LIVE[show] then
		MB.LiveText(fs, show, GetTime())
	end
end

-- (3.0.9.22, Didonko on Discord) Custom Text: the player's own text with {tokens}, shown in place of
-- Shows while its box has text (Shows stays as it is). Each token writes what its Shows choice writes,
-- the same way (MB.Text above): {mana} Mana, {max} Max Mana, {percent} Percent, {missing} Mana Missing
-- (and, as Mana Missing, the text fades out at full mana), {mp5} Regen per 5 Seconds.
do
	local CUSTOM = { mana = "%s", max = "%s", percent = "%.0f%%", missing = "-%s", mp5 = "%s" }
	local parsed = {}
	-- what the player typed, as it is: a % stays a %, a | stays a |
	local function Literal(s) return (s:gsub("%%", "%%%%"):gsub("|", "||")) end
	function MB.ParseCustom(s)
		local p = parsed[s]
		if p then return p end
		local fmt, kinds, pos = {}, {}, 1
		while true do
			local a, b, name = s:find("{(%w+)}", pos)
			if not a then break end
			local key = name:lower()
			if CUSTOM[key] and #kinds < 10 then
				fmt[#fmt + 1] = Literal(s:sub(pos, a - 1))
				fmt[#fmt + 1] = CUSTOM[key]
				kinds[#kinds + 1] = key
			else
				fmt[#fmt + 1] = Literal(s:sub(pos, b))   -- (not a token: as typed)
			end
			pos = b + 1
		end
		fmt[#fmt + 1] = Literal(s:sub(pos))
		p = { fmt = table.concat(fmt), kinds = kinds }
		for _, k in ipairs(kinds) do
			if k == "mp5" then p.live = true end
			if k == "missing" then p.missing = true end
		end
		parsed[s] = p
		return p
	end
end
-- a text's Custom Text, read (nil: its box is empty, Shows is used)
function MB.Custom(i)
	local s = MB.TextOpt(i, "custom")
	if type(s) ~= "string" or not s:find("%S") then return nil end
	return MB.ParseCustom(s)
end
-- {mp5} in a Custom Text: it changes while the five-second rule runs
function MB.CustomLive()
	for i = 1, 2 do
		local c = MB.Custom(i)
		if c and c.live then return true end
	end
	return false
end
-- {mp5}: as Regen per 5 Seconds ("+120 mp5"), blank while the game hides your regen (a fight on WoW: Forever)
function MB.Mp5Part(now)
	local base, casting = MB.Regen()
	if not base then return "" end
	local per = MB.InFsr(now) and casting or base
	return ("+%d mp5"):format(math.floor(per * 5 + 0.5))
end
-- a Custom Text, from the values of the last painting
function MB.CustomText(fs, p, now)
	local v = MB.last
	if not v then return end
	fs:Show()
	fs:SetAlpha(1)
	local args = {}
	for n, k in ipairs(p.kinds) do
		if k == "mana" then args[n] = Comma(v.cur)
		elseif k == "max" then args[n] = Comma(v.max)
		elseif k == "percent" then args[n] = v.pct
		elseif k == "missing" then args[n] = Comma(v.missing)
		else args[n] = MB.Mp5Part(now) end
	end
	fs:SetFormattedText(p.fmt, unpack(args, 1, #p.kinds))
	if p.missing and v.hidden ~= nil then fs:SetAlpha(v.hidden) end   -- (as Mana Missing: nothing at full mana)
end

-- the value onto the bar, the texts and the colors (every power change)
function MB.Paint()
	local f = MB.f
	if not (f and f:IsShown()) then return end
	local cur, max = UnitPower("player", 0), UnitPowerMax("player", 0)
	f.bar:SetMinMaxValues(0, max)
	f.bar:SetValue(cur)
	f.cost:SetMinMaxValues(0, max)
	if MB.Rounded() then MB.KeepFill(f) end   -- (Shape: the game may drop the fill's masks on a change)
	local o = MB.Opt()
	local show = o.show or "always"
	local lowOn = o.lowOff ~= true
	local r, g, b = MB.BarRGB()
	local alpha = SP.TownAlphaMul and SP:TownAlphaMul("mb") or 1
	local pct, missing, notFull, under
	if secret(cur) or secret(max) then
		-- a fight on WoW: Forever: the game works these out from the secret; nothing is compared here
		if MB.Curves() and UnitPowerPercent then
			pct = UnitPowerPercent("player", 0, false, MB.pct)
			notFull = UnitPowerPercent("player", 0, false, MB.notFull)
			under = UnitPowerPercent("player", 0, false, MB.under)
			if lowOn then
				local c = UnitPowerPercent("player", 0, false, MB.low)
				if c and c.GetRGB then r, g, b = c:GetRGB() end
			end
		end
		missing = UnitPowerMissing and UnitPowerMissing("player", 0) or 0
		f.bar:SetStatusBarColor(r, g, b)
		-- Show Below Full Mana (out of a fight; In Combat or Below Full Mana shows in one)
		if show == "missing" and notFull ~= nil then f:SetAlpha(notFull) else f:SetAlpha(alpha) end
	else
		local frac = (max and max > 0) and cur / max or 0
		pct, missing, notFull = frac * 100, (max or 0) - (cur or 0), (frac < 1) and 1 or 0
		if lowOn and frac < (tonumber(o.lowAt) or 0.25) then r, g, b = Color(Look("manaBarLowColor"), MB.LOW) end
		f.bar:SetStatusBarColor(r, g, b)
		local want = 1
		if (show == "missing" or (show == "either" and not MB.InFight())) and frac >= 1 then want = 0 end
		f:SetAlpha(want * alpha)
		under = (frac < (tonumber(o.readyAt) or MB.READY_AT)) and 1 or 0
	end
	MB.ReadyPaint(under)
	local last = MB.last or {}
	MB.last = last
	last.cur, last.max, last.pct, last.missing, last.hidden = cur, max, pct or 0, missing or 0, notFull
	local now = GetTime()
	for i = 1, 2 do
		local c = MB.Custom(i)
		if c then
			MB.CustomText(f.text[i], c, now)
		else
			MB.Text(f.text[i], MB.TextOpt(i, "show"), cur, max, pct or 0, missing or 0, notFull)
		end
	end
	MB.Wake()
end

-- in a fight: from the moment it starts (PLAYER_REGEN_DISABLED comes just before the lockdown)
function MB.InFight() return MB.fight == true or InCombatLockdown() end

-- on or off, shown or hidden: everything at once (a setting, a fight starting or ending, town)
function SP:UpdateManaBar()
	local f = MB.f
	if not MB.On() then
		if f then f:Hide(); f.over:SetScript("OnUpdate", nil) end
		MB.awake = nil
		if MB.readyTicker then MB.readyTicker:Cancel(); MB.readyTicker = nil end
		MB.Listen(false)
		return
	end
	f = MB.Make()
	MB.Layout()
	local show = MB.Opt().show or "always"
	local want = true
	if show == "combat" and not MB.InFight() then want = false end
	if SP.TownHides and SP:TownHides("mb") and not SP:TownFades() then want = false end
	if SP.IsMasterUnlocked and SP:IsMasterUnlocked() then want = true end   -- (its Unlock UI box)
	f:SetShown(want)
	if want then
		MB.ReadyScan()   -- (shown now: a cooling icon's once-a-second look starts)
	else
		f.over:SetScript("OnUpdate", nil); MB.awake = nil
		if MB.readyTicker then MB.readyTicker:Cancel(); MB.readyTicker = nil end
		f.cost:Hide()
	end
	MB.Listen(true)
	MB.Paint()
end

-- events: only while the bar is on (asleep otherwise); the cooldown and bag ones only with a ready icon on
local READY_EVENTS = { "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP" }
function MB.Listen(on)
	local ev = MB.ev
	if not ev then
		ev = CreateFrame("Frame")
		ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
			if event == "UNIT_POWER_FREQUENT" or event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
				if event == "UNIT_MAXPOWER" then MB.potionDirty = true; MB.ReadyScan() end
				MB.Paint()
			elseif event == "UNIT_SPELLCAST_START" then
				MB.CastStart(spellID)
			elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then
				MB.CastStop()
			elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
				-- a spell that costs mana (a spell the game hides in a fight: counted, nearly every shaman spell costs mana)
				if not secret(spellID) and type(spellID) == "number" then
					local costs = C_Spell and C_Spell.GetSpellPowerCost and C_Spell.GetSpellPowerCost(spellID)
					local spends = false
					for _, c in ipairs(type(costs) == "table" and costs or {}) do
						if (c.type == 0 or c.name == "MANA") and (secret(c.cost) or (tonumber(c.cost) or 0) > 0) then spends = true end
					end
					if not spends then return end
				end
				MB.Spent()
			elseif event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_LEVEL_UP" then
				if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_LEVEL_UP" then MB.potionDirty = true end
				MB.ReadyScan()
			elseif event == "SPELLS_CHANGED" or event == "PLAYER_REGEN_ENABLED" then
				if event == "PLAYER_REGEN_ENABLED" then MB.fight = false end
				SP:UpdateManaBar()
			elseif event == "PLAYER_REGEN_DISABLED" then
				MB.fight = true
				SP:UpdateManaBar()
			else
				SP:UpdateManaBar()
			end
		end)
		MB.ev = ev
	end
	if on ~= MB.listening then
		MB.listening = on
		if on then
			ev:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
			ev:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
			ev:RegisterUnitEvent("UNIT_MAXPOWER", "player")
			ev:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
			ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
			ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
			ev:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
			ev:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
			ev:RegisterEvent("SPELLS_CHANGED")
			ev:RegisterEvent("PLAYER_REGEN_DISABLED")
			ev:RegisterEvent("PLAYER_REGEN_ENABLED")
			ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		else
			ev:UnregisterAllEvents()
			MB.readyListening = nil
		end
	end
	local o = MB.Opt()
	local ready = on and (o.tide == true or o.potion == true) or false
	if ready ~= (MB.readyListening or false) then
		MB.readyListening = ready
		for _, e in ipairs(READY_EVENTS) do
			if ready then ev:RegisterEvent(e) else ev:UnregisterEvent(e) end
		end
	end
end

-- a setting changed: drawn again (and the texts and extras with it)
function SP:ManaBarChanged()
	MB.lowSig, MB.underAt, MB.potionDirty = nil, nil, true
	SP:UpdateManaBar()
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
	SP:UpdateManaBar()
	if SP.OnOnOff then SP:OnOnOff(function() SP:UpdateManaBar() end) end
	if SP.OnTownChange then SP:OnTownChange(function() SP:UpdateManaBar() end) end
	if SP.db and SP.db.RegisterCallback then
		local key = {}
		local function reload() SP:UpdateManaBar() end
		SP.db.RegisterCallback(key, "OnProfileChanged", reload)
		SP.db.RegisterCallback(key, "OnProfileCopied", reload)
		SP.db.RegisterCallback(key, "OnProfileReset", reload)
	end
	-- a texture, Element Colors or Glow Shape change (Appearance, a theme): drawn again
	for _, name in ipairs({ "RefreshTextures", "ApplyElementColors", "SetGlowShape" }) do
		if type(SP[name]) == "function" then hooksecurefunc(SP, name, function() if MB.On() then SP:ManaBarChanged() end end) end
	end
end)

-- ---------------------------------------------------------------------------
-- Unlock UI: its own box (Move the Mana Bar)
-- ---------------------------------------------------------------------------
if SP.RegisterPreview and SP.PreviewRegistry and not SP.PreviewRegistry.manabar then
	SP:RegisterPreview("manabar", { frame = "ShamanPowerManaBar" })
end
if SP.UnlockModules then
	table.insert(SP.UnlockModules, {
		key = "manabar", label = "Mana Bar",
		enabled = function() return MB.On() end,
		frames = function()
			if not MB.On() then return {} end
			local f = MB.Make()
			MB.Layout()
			f:Show()
			MB.Paint()
			f:SetAlpha(1)
			return { f }
		end,
		save = function() if MB.f then MB.Opt().pos = SP:SavePositionRecord(MB.f) end end,
		reset = function()
			MB.Opt().pos = nil
			if MB.f then SP:ApplyPositionRecord(MB.f, MB.POS) end
		end,
	})
end

-- ---------------------------------------------------------------------------
-- Settings: Bars > Mana Bar (fluffy.manabar_page)
-- ---------------------------------------------------------------------------
if SP.options and SP.options.args and SP.options.args.fluffy and SP.options.args.fluffy.args then
	local function Off() return not MB.On() end
	local function list(items, labelKey)
		local v, order = {}, {}
		for _, it in ipairs(items) do v[it.key] = it[labelKey or "label"]; order[#order + 1] = it.key end
		return v, order
	end
	local function opt(k, d) return function() local v = MB.Opt()[k]; if v == nil then return d end return v end end
	local function set(k) return function(_, v) MB.Opt()[k] = v; SP:ManaBarChanged() end end
	local function look(k, d) return function() local v = SP.opt[k]; if v == nil then return d end return v end end
	local function setLook(k, default) return function(_, v) if v == default then v = nil end SP.opt[k] = v; SP:ManaBarChanged() end end
	local function color(k, d) return function() return Color(SP.opt[k], d) end end
	local function setColor(k) return function(_, r, g, b, a) SP.opt[k] = { r = r, g = g, b = b, a = a }; SP:ManaBarChanged() end end
	local function lsm(kind, defLabel)
		return function()
			local v = { __default = defLabel }
			if LSM then for _, n in ipairs(LSM:List(kind)) do v[n] = n end end
			return v
		end
	end
	local function lsmSort(kind)
		return function()
			local order = { "__default" }
			if LSM then for _, n in ipairs(LSM:List(kind)) do order[#order + 1] = n end end
			return order
		end
	end
	local spotV, spotO = list(MB.SPOTS)
	local showV, showO = list(MB.SHOWS)
	local tideName = (SPCompat and SPCompat.SpellName and SPCompat.SpellName(MB.TIDE)) or "Mana Tide Totem"
	local a = {}
	a.intro = { type = "description", width = "full", fontSize = "medium",
		name = "Your mana as a bar. Off until you turn it on: if another addon already shows your mana, you won't get two."
			.. " Place it anywhere with Move the Mana Bar (or Unlock UI)." }
	a.enabled = { type = "toggle", width = "full", name = "Enable Mana Bar",
		desc = "Show the Mana Bar on your screen. Off by default.",
		get = function() return MB.Opt().enabled == true end,
		set = function(_, v) MB.Opt().enabled = v and true or nil; SP:ManaBarChanged() end }
	a.show = { type = "select", width = "full", name = "Show", disabled = Off,
		desc = "When it is on screen. Appearance > Visibility's In Town hides it too, when that is on.",
		values = { always = "Always", combat = "In Combat", missing = "Below Full Mana", either = "In Combat or Below Full Mana" },
		sorting = { "always", "combat", "missing", "either" },
		get = opt("show", "always"), set = function(_, v) MB.Opt().show = (v ~= "always") and v or nil; SP:ManaBarChanged() end }
	-- size
	a.width = { type = "range", name = "Width", min = 40, max = 800, step = 1, width = 1.0, disabled = Off,
		get = opt("width", MB.W), set = set("width") }
	a.height = { type = "range", name = "Height", min = 2, max = 60, step = 1, width = 1.0, disabled = Off,
		get = opt("height", MB.H), set = set("height") }
	-- look (the theme's: also on Appearance > Themes when a theme holds them)
	a.texture = { type = "select", name = "Texture", width = 1.0, disabled = Off,
		desc = "The bar's texture, for the fill and the empty part behind it: Appearance's Bar Texture (WoW's status bar if that has none), or its own. The list holds every bar texture ShamanPower can use.",
		values = lsm("statusbar", "Bar Texture (Appearance)"), sorting = lsmSort("statusbar"),
		get = look("manaBarTexture", "__default"), set = setLook("manaBarTexture", "__default") }
	a.colorMode = { type = "select", name = "Color", width = 1.0, disabled = Off,
		values = { mana = "WoW's Mana Blue", water = "Water (Element Colors)", custom = "Custom" }, sorting = { "mana", "water", "custom" },
		get = look("manaBarColorMode", "mana"), set = setLook("manaBarColorMode", "mana") }
	a.color = { type = "color", name = "Custom Color", width = 1.0, disabled = Off,
		hidden = function() return SP.opt.manaBarColorMode ~= "custom" end,
		get = color("manaBarColor", MB.MANA), set = setColor("manaBarColor") }
	a.bgColor = { type = "color", name = "Background Color", hasAlpha = true, width = 1.0, disabled = Off,
		desc = "The empty part of the bar: the bar's texture in this color.",
		get = color("manaBarBgColor", MB.BG), set = setColor("manaBarBgColor") }
	-- (3.0.9.22) Square as always, or Rounded corners (MB.Shape)
	a.shape = { type = "select", name = "Shape", width = 1.0, disabled = Off,
		desc = "Square, or Rounded: rounded corners on the whole bar, with Thin Black and Dark following them. A border"
			.. " texture draws its own corners, and the bar inside it is rounded.",
		values = { square = "Square", rounded = "Rounded" }, sorting = { "square", "rounded" },
		get = look("manaBarShape", "square"), set = setLook("manaBarShape", "square") }
	a.border = { type = "select", name = "Border", width = 1.0, disabled = Off,
		values = { thin = "Thin Black", dark = "Dark (as Dark Icons)", none = "None", texture = "A Border Texture" },
		sorting = { "thin", "dark", "none", "texture" },
		get = look("manaBarBorder", "thin"), set = setLook("manaBarBorder", "thin") }
	a.borderTexture = { type = "select", name = "Border Texture", width = 1.0, disabled = Off,
		hidden = function() return SP.opt.manaBarBorder ~= "texture" end,
		values = lsm("border", "Choose one"), sorting = lsmSort("border"),
		get = look("manaBarBorderTexture", "__default"), set = setLook("manaBarBorderTexture", "__default") }
	a.borderSize = { type = "range", name = "Border Size", min = 4, max = 32, step = 1, width = 1.0, disabled = Off,
		hidden = function() return SP.opt.manaBarBorder ~= "texture" end,
		get = opt("borderSize", 12), set = set("borderSize") }
	a.borderColor = { type = "color", name = "Border Color", hasAlpha = true, width = 1.0, disabled = Off,
		hidden = function() return SP.opt.manaBarBorder ~= "texture" end,
		get = color("manaBarBorderColor", { r = 1, g = 1, b = 1, a = 1 }), set = setColor("manaBarBorderColor") }
	-- the two texts
	local bands = {}
	for i = 1, 2 do
		local function tget(k) return function() return MB.TextOpt(i, k) end end
		local function tset(k) return function(_, v) MB.SetTextOpt(i, k, v); SP:ManaBarChanged() end end
		local function tOff() return Off() or (MB.TextOpt(i, "show") == "none" and not MB.Custom(i)) end
		a["t" .. i .. "show"] = { type = "select", name = "Shows", width = "full", disabled = Off,
			desc = "Regen per 5 Seconds shows what comes back (less while the Five-Second Rule runs). On WoW: Forever the game hides your regen in a fight, so it is blank there.",
			values = showV, sorting = showO, get = tget("show"), set = tset("show") }
		-- (3.0.9.22, Didonko on Discord) your own text, under Shows; Shows stays as it is
		a["t" .. i .. "custom"] = { type = "input", name = "Custom Text", width = "full", disabled = Off,
			desc = "Write your own text. While this box has text, it shows instead of Shows; empty it to use Shows again."
				.. "\n\n{mana} your mana (4,820)\n{max} your max mana (6,100)\n{percent} your mana in percent (79%)"
				.. "\n{missing} the mana you're missing (-1,280). As with Mana Missing, the text is hidden at full mana."
				.. "\n{mp5} your regen per 5 seconds (+120 mp5)"
				.. "\n\nExample: {mana} / {max} ({percent})\n\nOn WoW: Forever the game hides your regen in a fight, so {mp5} is blank there.",
			get = function() local s = MB.TextOpt(i, "custom"); return type(s) == "string" and s or "" end,
			set = function(_, v)
				MB.SetTextOpt(i, "custom", (type(v) == "string" and v:find("%S")) and v or nil)
				SP:ManaBarChanged()
			end }
		a["t" .. i .. "spot"] = { type = "select", name = "Spot", width = 1.0, disabled = tOff,
			desc = "Inside the bar (left, center, right), above or below it (left, center, right), or beside it.",
			values = spotV, sorting = spotO, get = tget("spot"), set = tset("spot") }
		a["t" .. i .. "size"] = { type = "range", name = "Size", min = 6, max = 32, step = 1, width = 1.0, disabled = tOff,
			desc = "The text's size. Until you set one it follows the bar's height.",
			get = function() return tonumber(MB.TextOpt(i, "size")) or math.max(9, math.floor((tonumber(MB.Opt().height) or MB.H) * 0.7)) end,
			set = tset("size") }
		a["t" .. i .. "x"] = { type = "range", name = "Move Left / Right", min = -100, max = 100, step = 1, width = 1.0, disabled = tOff,
			get = tget("x"), set = tset("x") }
		a["t" .. i .. "y"] = { type = "range", name = "Move Down / Up", min = -100, max = 100, step = 1, width = 1.0, disabled = tOff,
			get = tget("y"), set = tset("y") }
		a["t" .. i .. "color"] = { type = "color", name = "Color", width = 1.0, disabled = tOff,
			get = function() return Color(MB.TextOpt(i, "color"), { r = 1, g = 1, b = 1 }) end,
			set = function(_, r, g, b) MB.SetTextOpt(i, "color", { r = r, g = g, b = b }); SP:ManaBarChanged() end }
		a["t" .. i .. "outline"] = { type = "select", name = "Outline", width = 1.0, disabled = tOff,
			values = { none = "None", OUTLINE = "Outline", THICKOUTLINE = "Thick Outline" }, sorting = { "none", "OUTLINE", "THICKOUTLINE" },
			get = tget("outline"), set = tset("outline") }
		bands[i] = { header = "text" .. i .. "_header", name = (i == 1) and "Text" or "Second Text",
			keys = { "t" .. i .. "show", "t" .. i .. "custom", "t" .. i .. "spot", "t" .. i .. "size", "t" .. i .. "x", "t" .. i .. "y", "t" .. i .. "color", "t" .. i .. "outline" } }
	end
	-- the extras
	a.extras_desc = { type = "description", width = "full", name = "Things a shaman watches on a mana bar." }
	a.low = { type = "toggle", name = "Low Mana Color", width = 1.0, disabled = Off,
		desc = "The bar takes the Low Mana color while your mana is under the line. On by default.",
		get = function() return MB.Opt().lowOff ~= true end,
		set = function(_, v) MB.Opt().lowOff = (not v) and true or nil; SP:ManaBarChanged() end }
	a.lowAt = { type = "range", name = "Low Under", min = 0.05, max = 0.9, step = 0.01, isPercent = true, width = 1.0,
		disabled = function() return Off() or MB.Opt().lowOff == true end,
		get = opt("lowAt", 0.25), set = set("lowAt") }
	a.lowColor = { type = "color", name = "Low Mana", width = 1.0,
		disabled = function() return Off() or MB.Opt().lowOff == true end,
		get = color("manaBarLowColor", MB.LOW), set = setColor("manaBarLowColor") }
	a.mark = { type = "toggle", name = "Next Cast Mark", width = 1.0, disabled = Off,
		desc = "While you cast a spell, the mana it will spend shows darker at the end of the bar, as on WoW's own player frame. Instant spells show nothing.",
		get = function() local v = MB.Opt().mark; return v ~= nil and v ~= false end,
		set = function(_, v) MB.Opt().mark = v and true or nil; SP:ManaBarChanged() end }
	-- (3.0.9.24, denko on Discord: "make it easier to see the darkened mana cost") its color and opacity
	a.markColor = { type = "color", name = "Next Cast Mark Color", hasAlpha = true, width = 1.0,
		desc = "The mark's color. Raise its opacity, or pick a light color, to see it better.",
		disabled = function() local v = MB.Opt().mark; return Off() or v == nil or v == false end,
		get = function() return Color(MB.Opt().markColor, MB.COST) end,
		set = function(_, r, g, b, al) MB.Opt().markColor = { r = r, g = g, b = b, a = al }; SP:ManaBarChanged() end }
	a.fsr = { type = "toggle", name = "Five-Second Rule", width = 1.0, disabled = Off,
		desc = "After you spend mana, a gold line runs out along the bottom of the bar for 5 seconds: when it is gone, your full mana regeneration is back.",
		get = function() return MB.Opt().fsr == true end,
		set = function(_, v) MB.Opt().fsr = v and true or nil; SP:ManaBarChanged() end }
	a.ready_desc = { type = "description", width = "full",
		name = "Ready icons beside the bar: they light up when the spell or potion is ready and your mana is under the line." }
	a.tide = { type = "toggle", name = tideName .. " Ready", width = 1.0, disabled = Off,
		desc = "Shows " .. tideName .. " beside the bar once you've learned it. It lights up when it's ready and your mana is under the line; dark otherwise.",
		get = function() return MB.Opt().tide == true end,
		set = function(_, v) MB.Opt().tide = v and true or nil; SP:ManaBarChanged() end }
	a.potion = { type = "toggle", name = "Mana Potion Ready", width = 1.0, disabled = Off,
		desc = "Shows the best mana potion in your bags beside the bar. It lights up when it's ready and your mana is under the line; dark otherwise.",
		get = function() return MB.Opt().potion == true end,
		set = function(_, v) MB.Opt().potion = v and true or nil; SP:ManaBarChanged() end }
	local function readyOff() return Off() or not (MB.Opt().tide == true or MB.Opt().potion == true) end
	a.readyAt = { type = "range", name = "Light Up Under", min = 0.05, max = 0.95, step = 0.01, isPercent = true, width = 1.0,
		disabled = readyOff, get = opt("readyAt", MB.READY_AT), set = set("readyAt") }
	a.readySide = { type = "select", name = "Icons Side", width = 1.0, disabled = readyOff,
		values = { right = "Right of the Bar", left = "Left of the Bar", aboveleft = "Above, Left", above = "Above, Center",
			aboveright = "Above, Right", belowleft = "Below, Left", below = "Below, Center", belowright = "Below, Right" },
		sorting = { "right", "left", "aboveleft", "above", "aboveright", "belowleft", "below", "belowright" },
		get = opt("readySide", "right"), set = function(_, v) MB.Opt().readySide = (v ~= "right") and v or nil; SP:ManaBarChanged() end }
	-- (3.0.9.24, denko on Discord) the seconds left while they cool down; off to start
	a.readyTime = { type = "toggle", name = "Show Time Left", width = 1.0, disabled = readyOff,
		desc = "The time left on " .. tideName .. " and the potion while they cool down.",
		get = function() return MB.Opt().readyTime == true end,
		set = function(_, v) MB.Opt().readyTime = v and true or nil; SP:ManaBarChanged() end }
	-- position
	a.move = { type = "execute", name = "Move the Mana Bar", width = 1.25,
		desc = "Hides this window and draws a box around the Mana Bar on your screen. Drag it where you want it, then press Done to come back here.",
		disabled = function() return Off() or not SP.UnlockModuleFrames or InCombatLockdown() end,
		func = function() SP:UnlockModuleFrames("manabar") end }
	a.resetPos = { type = "execute", name = "Reset Position", width = 1.25,
		disabled = function() return Off() or InCombatLockdown() end,
		func = function() MB.Opt().pos = nil; SP:ManaBarChanged() end }
	local group = { type = "group", name = "Mana Bar", order = 12.5, args = a }
	SP.options.args.fluffy.args.manabar_page = group
	if SP.OrderSettingsBands then
		SP.OrderSettingsBands(group, {
			{ keys = { "intro", "enabled", "show" } },
			{ header = "size_header", name = "Size", keys = { "width", "height" } },
			{ header = "look_header", name = "Look", keys = { "texture", "colorMode", "color", "bgColor", "shape", "border",
				"borderTexture", "borderSize", "borderColor" } },
			bands[1], bands[2],
			{ header = "extras_header", name = "Shaman Extras", keys = { "extras_desc", "low", "lowAt", "lowColor", "mark", "markColor", "fsr",
				"ready_desc", "tide", "potion", "readyAt", "readySide", "readyTime" } },
			{ header = "position_header", name = "Position", keys = { "move", "resetPos" } },
		})
	end
end
