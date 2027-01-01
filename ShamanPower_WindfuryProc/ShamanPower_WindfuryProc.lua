-- ============================================================================
-- ShamanPower [Windfury Proc] (3.0.9.17, WoW: Forever only; asked on both Discords, mockup A111)
-- An alert on your screen each time Windfury procs on you: your weapon's Windfury Weapon or a Windfury Totem.
-- It shows for a moment (Time On Screen, from each proc) with its glow, and plays its sound. Its own module:
-- its own settings (ShamanPowerWindfuryProcDB), its own page (Alerts & Reminders > Windfury Proc), its own
-- font (Appearance > Fonts & Textures > Windfury Proc).
-- (3.0.9.20, A120) Keep A Fight Log: each fight's Windfury damage once it ends, ranked in the Windfury Log window
-- (its own per-character table ShamanPowerWindfuryLogDB; the section "The Windfury Log" below).
--
-- A proc is seen by its own spell ID: WoW: Forever names the spell in SPELL_UPDATE_COOLDOWN, a proc's own
-- spell too (the owner's test on a dummy, 11-17: 10610 Windfury Totem, 439440 Windfury Weapon). Casting
-- Windfury Weapon or dropping Windfury Totem has IDs of its own and never shows it. A hidden ID is never read.
-- ============================================================================

local SP = ShamanPower
if not SP then return end
if not (SPCompat and SPCompat.FOREVER) then return end   -- (WoW: Forever only)
SP.WindfuryProcLoaded = true

-- the procs' own spell IDs (WoW: Forever's spell data: each is a melee strike of its own, with no cast and no
-- cooldown). Seen in the owner's test: 439440 (Windfury Weapon) and 10610 (Windfury Totem, its top rank).
local WEAPON = { [439440] = true, [439441] = true, [8233] = true, [8236] = true, [10484] = true, [16361] = true, [16363] = true }
local TOTEM = { [8516] = true, [10608] = true, [10610] = true }
-- the icons: Windfury Weapon's and Windfury Totem's own (WoW: Forever's spell data, SpellMisc)
local ICON = { weapon = 136018, totem = 136114 }
local ICON_SPELL = { weapon = 8232, totem = 8512 }
local WORD = "WINDFURY!"
local SOUND_GAP = 1.0   -- at most one sound a second (a proc the game reports twice plays it once)
local GLOW_KEY = "windfury"
-- Windfury Weapon's internal cooldown: it cannot proc again for 1.5 seconds (WoW: Forever's spell data: every rank's
-- enchant equips 439431, whose proc has ProcCategoryRecovery 1500 ms, 20% chance). Windfury Totem has none (its
-- enchants' 20% chance on each hit, no recovery).
local WEAPON_ICD = 1.5

local defaults = {
	enabled = false,
	weapon = true,           -- Windfury Weapon Procs
	totem = true,            -- Windfury Totem Procs
	showICD = true,          -- Show Internal Cooldown (on Windfury Weapon's icon until it can proc again), and its look:
	icdSweep = "radial",     --   Sweep: "radial" (Clock Sweep), "vertical" (Color Fills In), "none"
	icdSweepDirection = "bottom",   -- Color Fills In: the color comes back from "bottom" or "top"
	icdBar = "none",         --   Progress Bar: "none", "below", "above" (the icon)
	icdBarHeight = 4,
	icdBarColor = { r = 0.3, g = 0.8, b = 1.0 },
	icdGray = false,         --   Gray Out The Icon while it can't proc
	icdCountdown = true,     --   Show Countdown (the seconds left, 1.2)
	icdCountdownPosition = "center",   -- "center", "top", "bottom", "below", "above"
	icdCountdownSize = 0,    --   0: sized to the icon
	icdCountdownColors = false,   -- Countdown Colors: Appearance's Cooldown Numbers colors (else white)
	showTime = 1.5,          -- Time On Screen (seconds, from each proc)
	displayMode = "icon",    -- "icon", "both" (Icon + Text), "text"
	iconSize = 64,
	opacity = 1,
	textSize = 24,
	showGlow = true,
	glowColor = { r = 1, g = 0.8, b = 0 },   -- WoW's gold
	-- glowShape: "default" (Square), "round", "proc" (Proc Glow); nil = Appearance > Themes' Glow Shape
	-- glowThick: Proc Glow's thickness (0 to 0.6 of the icon); nil = the shared Proc Glow Thickness
	playSound = true,
	soundName = "Raid Warning",
	-- soundTotemName: Windfury Totem Sound (3.0.9.26), the sound for a Windfury Totem proc; nil = Alert Sound's
	soundVolume = 100,
	-- (3.0.9.26, Xuei) Icon: "proc" (the proc's own icon), "wow" (iconWow, one picked in the icon picker), "own"
	-- (iconPicture, the name of one of Your Pictures: files in the ShamanPower_MyPictures folder, ShamanPowerMedia.lua)
	iconSource = "proc",
	position = { point = "CENTER", x = 0, y = 250 },   -- (above the alerts at 150)
	-- (3.0.9.20, A120) the Fight Log: its fights live in ShamanPowerWindfuryLogDB (one per character), these are settings
	fightLog = false,        -- Keep A Fight Log
	fightLogBest = true,     -- Show New Best Fight
	fightLogChat = false,    -- Print Each Fight In Chat
}
-- the support code (/sp support) reports only what differs from these
if SP.SUPPORT_MODULE_DEFAULTS then SP.SUPPORT_MODULE_DEFAULTS.ShamanPowerWindfuryProcDB = defaults end
SP.WindfuryProcDefaults = defaults

-- gen: each proc's own hide; soundAt: when each sound last played (by its name: Alert Sound and Windfury Totem Sound
-- each keep their own second apart, one sound for both keeps one, as before); shown: up now; demo: the preview's loop
local W = { gen = 0, soundAt = {} }
local frame

local function DB()
	local sv = ShamanPowerWindfuryProcDB
	if type(sv) ~= "table" then return nil end
	for k, v in pairs(defaults) do
		if sv[k] == nil then
			if type(v) == "table" then
				local t = {}
				for k2, v2 in pairs(v) do t[k2] = v2 end
				sv[k] = t
			else
				sv[k] = v
			end
		end
	end
	return sv
end

local function iconFor(which)
	local id = ICON_SPELL[which] or ICON_SPELL.weapon
	local t = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
	if t and not (issecretvalue and issecretvalue(t)) then return t end
	return ICON[which] or ICON.weapon
end

-- the alert's picture (3.0.9.26, Xuei on Discord 12-02: "custom images for the windfury proc icon"): Icon's pick, else
-- the proc's own icon. A WoW icon is trimmed like every icon; your own picture is drawn whole. A picture whose file
-- isn't there (or was removed from Your Pictures) falls back to the proc's own icon.
local function paintIcon(which)
	if not frame then return end
	local sv = DB()
	local tex, own
	if W.previewPic then   -- (Your Pictures > Show: that picture, once)
		tex = SP.CustomPicturePath and SP:CustomPicturePath(W.previewPic)
		own = tex ~= nil
	elseif sv and sv.iconSource == "wow" and sv.iconWow and not (issecretvalue and issecretvalue(sv.iconWow)) then
		tex = sv.iconWow
	elseif sv and sv.iconSource == "own" and sv.iconPicture and SP.CustomPicturePath then
		tex = SP:CustomPicturePath(sv.iconPicture)
		own = tex ~= nil
	end
	frame.icon:SetTexture(tex or iconFor(which))
	if own then
		frame.icon:SetTexCoord(0, 1, 0, 1)
	else
		frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
end

local function place()
	local sv = DB()
	if not (frame and sv) then return end
	local p = sv.position or defaults.position
	frame:ClearAllPoints()
	frame:SetPoint(p.point or "CENTER", UIParent, p.point or "CENTER", p.x or 0, p.y or 250)
end

-- its Glow Shape: its own pick (Square, Round, Proc Glow), else Appearance > Themes' Glow Shape, as a Ready
-- Reminder icon's is
local function shapeOf(sv) return sv.glowShape or (SP.opt and SP.opt.glowShape) or "default" end

local function glowOn()
	local sv = DB()
	if not (frame and sv) then return end
	if sv.showGlow and (sv.displayMode or "icon") ~= "text" then
		local c = sv.glowColor or defaults.glowColor
		local r, g, b = c.r or 1, c.g or 0.8, c.b or 0
		if shapeOf(sv) == "proc" and SP.ProcGlow_Start and SP.ProcGlowOptions then
			-- Proc Glow: the ring, in its Glow Color (white: the game's gold) at its Glow Thickness
			frame.pulse:Stop()
			frame.glow:Hide()
			local col = { r, g, b, 1 }
			if r > 0.98 and g > 0.98 and b > 0.98 then col = nil end
			SP.ProcGlow_Stop(frame, GLOW_KEY)
			SP.ProcGlow_Start(frame, SP:ProcGlowOptions(frame, col, GLOW_KEY, false, sv.glowThick))
		else
			-- Square or Round: the glow round the icon, breathing
			if SP.ProcGlow_Stop then SP.ProcGlow_Stop(frame, GLOW_KEY) end
			if SP.PaintGlowShape then SP:PaintGlowShape(frame.glow, shapeOf(sv)) end
			frame.glow:SetVertexColor(r, g, b)
			frame.glow:Show()
			frame.pulse:Play()
		end
	else
		frame.pulse:Stop()
		frame.glow:Hide()
		if SP.ProcGlow_Stop then SP.ProcGlow_Stop(frame, GLOW_KEY) end
	end
end

local function glowOff()
	if not frame then return end
	frame.pulse:Stop()
	frame.glow:Hide()
	if SP.ProcGlow_Stop then SP.ProcGlow_Stop(frame, GLOW_KEY) end
end

-- its look from the settings: size, opacity, what it shows, the word's font and size, the glow
local function look()
	local sv = DB()
	if not (frame and sv) then return end
	local size = sv.iconSize or 64
	frame:SetSize(size, size)
	frame:SetAlpha(sv.opacity or 1)
	local mode = sv.displayMode or "icon"
	frame.icon:SetShown(mode ~= "text")
	frame.text:SetShown(mode ~= "icon")
	-- the internal cooldown's parts, placed by their settings (the same places whether or not it runs, so the word
	-- under the icon never jumps)
	local icd = sv.showICD ~= false and sv.weapon ~= false
	local barAt = icd and sv.icdBar or "none"
	local countAt = icd and sv.icdCountdown ~= false and (sv.icdCountdownPosition or "center") or nil
	frame.sheet:ClearAllPoints()
	if sv.icdSweepDirection == "top" then   -- (the color comes back from the top: the sheet leaves toward the bottom)
		frame.sheet:SetPoint("BOTTOMLEFT", frame.icon, "BOTTOMLEFT", 0, 0); frame.sheet:SetPoint("BOTTOMRIGHT", frame.icon, "BOTTOMRIGHT", 0, 0)
	else
		frame.sheet:SetPoint("TOPLEFT", frame.icon, "TOPLEFT", 0, 0); frame.sheet:SetPoint("TOPRIGHT", frame.icon, "TOPRIGHT", 0, 0)
	end
	frame.bar:ClearAllPoints()
	frame.bar:SetHeight(sv.icdBarHeight or 4)
	if barAt == "above" then
		frame.bar:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 2); frame.bar:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 2)
	else
		frame.bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -2); frame.bar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -2)
	end
	local bc = sv.icdBarColor or defaults.icdBarColor
	frame.bar:SetStatusBarColor(bc.r or 0.3, bc.g or 0.8, bc.b or 1.0)
	local cs = sv.icdCountdownSize
	SP:SetSPFont(frame.count, "windfury", (cs and cs > 0) and cs or math.max(10, math.floor(size * 0.34)), "OUTLINE")
	frame.count:ClearAllPoints()
	local under = (barAt == "below") and frame.bar or frame   -- (what sits lowest under the icon so far)
	local over = (barAt == "above") and frame.bar or frame
	if countAt == "top" then frame.count:SetPoint("TOP", frame, "TOP", 0, -2)
	elseif countAt == "bottom" then frame.count:SetPoint("BOTTOM", frame, "BOTTOM", 0, 2)
	elseif countAt == "below" then frame.count:SetPoint("TOP", under, "BOTTOM", 0, -2); under = frame.count
	elseif countAt == "above" then frame.count:SetPoint("BOTTOM", over, "TOP", 0, 2)
	else frame.count:SetPoint("CENTER", frame, "CENTER", 0, 0) end
	frame.text:ClearAllPoints()
	if mode == "text" then
		frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
	else
		frame.text:SetPoint("TOP", under, "BOTTOM", 0, -5)
	end
	SP:SetSPFont(frame.text, "windfury", sv.textSize or 24, "OUTLINE")   -- (its own font: Appearance > Fonts & Textures)
	if W.shown then
		paintIcon(W.icon)   -- (Icon switched while it shows)
		glowOn()
		if W.sweep then W.sweep() end   -- (Show Internal Cooldown or Text Only switched while it shows)
	end
end

local function build()
	if frame then return frame end
	local f = CreateFrame("Frame", "ShamanPowerWindfuryProcFrame", UIParent)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)   -- (never left off the screen, as the game keeps it)
	f:SetMovable(true)
	f:SetSize(64, 64)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.icon:SetTexture(iconFor("weapon"))
	f.text = f:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(f.text, "windfury", 24, "OUTLINE")
	f.text:SetText(WORD)
	f.text:SetTextColor(1, 0.8, 0)   -- (WoW's gold)
	f.glow = f:CreateTexture(nil, "OVERLAY", nil, 1)
	f.glow:SetPoint("TOPLEFT", -12, 12)
	f.glow:SetPoint("BOTTOMRIGHT", 12, -12)
	f.glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	f.glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	-- (its shape is painted by glowOn: its own Glow Shape, else the shared one)
	f.glow:Hide()
	f.pulse = f.glow:CreateAnimationGroup()
	f.pulse:SetLooping("REPEAT")
	local up = f.pulse:CreateAnimation("Alpha")
	up:SetFromAlpha(0.4); up:SetToAlpha(1); up:SetDuration(0.4); up:SetOrder(1)
	local down = f.pulse:CreateAnimation("Alpha")
	down:SetFromAlpha(1); down:SetToAlpha(0.4); down:SetDuration(0.4); down:SetOrder(2)
	-- Show Internal Cooldown: the game's own cooldown sweep over Windfury Weapon's icon (no numbers: 1.5 seconds)
	f.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
	f.cd:SetAllPoints(f.icon)
	f.cd:SetDrawEdge(false)
	if f.cd.SetHideCountdownNumbers then f.cd:SetHideCountdownNumbers(true) end
	f.cd.noCooldownCount = true   -- (OmniCC and the like: no numbers either)
	f.cd:EnableMouse(false)
	f.cd:Hide()
	-- Color Fills In: a gray sheet over the icon that gives way toward one edge as the cooldown runs
	f.sheet = f:CreateTexture(nil, "ARTWORK", nil, 2)
	f.sheet:SetColorTexture(0, 0, 0, 0.65)
	f.sheet:Hide()
	-- Progress Bar: a thin bar under (or over) the icon, draining with the cooldown (ShamanPower's bar texture)
	f.bar = CreateFrame("StatusBar", nil, f)
	if SP.SetSPStatusBarTexture then SP:SetSPStatusBarTexture(f.bar, "other", "Interface\\Buttons\\WHITE8X8")
	else f.bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8") end
	f.bar:SetMinMaxValues(0, 1); f.bar:SetValue(1)
	local barBg = f.bar:CreateTexture(nil, "BACKGROUND"); barBg:SetAllPoints(f.bar); barBg:SetColorTexture(0, 0, 0, 0.6)
	f.bar:EnableMouse(false)
	f.bar:Hide()
	-- Show Countdown: the seconds left, on a frame above the sweep (on the icon's own frame the sweep covers it)
	f.over = CreateFrame("Frame", nil, f)
	f.over:SetAllPoints(f)
	f.over:SetFrameLevel(f:GetFrameLevel() + 4)
	f.over:EnableMouse(false)
	f.count = f.over:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(f.count, "windfury", 20, "OUTLINE")
	f.count:SetTextColor(1, 1, 1)
	f.count:SetText("1.5")   -- (never empty: the word under it keeps its place)
	f.count:Hide()
	-- its spot, saved the way a drag saves it (Unlock UI runs this after moving it)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local sv = DB()
		local point, _, _, x, y = self:GetPoint(1)
		if sv and point then sv.position = { point = point, x = x, y = y } end
	end)
	f:EnableMouse(false)   -- (never in the way of a click: it moves in Unlock UI)
	f:Hide()
	frame = f
	place()
	look()
	return f
end

-- Show Internal Cooldown: the sweep over Windfury Weapon's icon while its cooldown runs (a totem proc's icon, Text
-- Only or the setting off: none)
-- (each part runs on our own numbers: the proc's moment and the 1.5 seconds, never a value read from the game)
local ticker = CreateFrame("Frame")
local function sweepOff()
	ticker:SetScript("OnUpdate", nil)
	if not (frame and W.sweeping) then return end
	W.sweeping = nil
	if frame.cd.Clear then frame.cd:Clear() end
	frame.cd:Hide()
	frame.sheet:Hide()
	frame.bar:Hide()
	frame.count:Hide()
	frame.icon:SetDesaturated(false)
end
-- each frame while it runs: the sheet, the bar and the number follow the time left; done: all of it goes
local function tick()
	local sv = DB()
	local left = W.icdAt and (W.icdAt + WEAPON_ICD - GetTime()) or 0
	if not (frame and sv) or left <= 0 then sweepOff() return end
	local share = left / WEAPON_ICD
	if frame.sheet:IsShown() then frame.sheet:SetHeight(math.max(0.01, frame.icon:GetHeight() * share)) end
	if frame.bar:IsShown() then frame.bar:SetValue(share) end
	if frame.count:IsShown() then
		frame.count:SetText(string.format("%.1f", left))
		if sv.icdCountdownColors and SP.CountdownColor then
			frame.count:SetTextColor(SP:CountdownColor(left, WEAPON_ICD, "cd"))
		else
			frame.count:SetTextColor(1, 1, 1)
		end
	end
end
local function sweep()
	local sv = DB()
	if not (frame and sv) then return end
	local left = W.icdAt and (W.icdAt + WEAPON_ICD - GetTime()) or 0
	if sv.showICD ~= false and W.icon == "weapon" and left > 0 and (sv.displayMode or "icon") ~= "text" then
		local style = sv.icdSweep or "radial"
		if style == "radial" then
			frame.cd:SetCooldown(W.icdAt, WEAPON_ICD)
			frame.cd:Show()
		else
			if frame.cd.Clear then frame.cd:Clear() end
			frame.cd:Hide()
		end
		frame.sheet:SetShown(style == "vertical")
		frame.bar:SetShown((sv.icdBar or "none") ~= "none")
		frame.count:SetShown(sv.icdCountdown ~= false)
		frame.icon:SetDesaturated(sv.icdGray == true)
		W.sweeping = true
		tick()
		ticker:SetScript("OnUpdate", tick)
	else
		sweepOff()
	end
end
W.sweep = sweep   -- (look() redraws it: a setting changed while it shows)

local function hide()
	W.shown = nil
	W.previewPic = nil
	glowOff()
	sweepOff()
	if frame then frame:Hide() end
end

-- a proc: shown (or kept up) for Time On Screen from this proc, its icon the proc's own, its sound; a Windfury
-- Weapon proc with Show Internal Cooldown: its sweep, and up at least until the sweep is done
local function fire(which, quiet)
	local sv = DB()
	if not sv then return end
	local f = build()
	if not quiet then W.previewPic = nil end   -- (a real proc or Test: the Icon setting's picture)
	W.icon = which
	if which == "weapon" then W.icdAt = GetTime() end
	paintIcon(which)
	if not W.shown then
		look()            -- (before it counts as shown: its glow starts once, below)
		W.shown = true
		f:Show()
		glowOn()
	end
	sweep()
	local hold = sv.showTime or 1.5
	if W.sweeping then hold = math.max(hold, WEAPON_ICD) end
	W.gen = W.gen + 1
	local gen = W.gen
	C_Timer.After(hold, function()
		if W.gen == gen and not W.demo and not W.unlocked then hide() end
	end)
	if not quiet and sv.playSound then
		-- (3.0.9.26, a CurseForge comment 12-25: "separate Windfury proc sounds for the weapon imbue and the totem")
		-- a totem proc: Windfury Totem Sound once one is picked, else Alert Sound, as before
		local name = sv.soundName or "Raid Warning"
		if which == "totem" and sv.soundTotemName then name = sv.soundTotemName end
		local now = GetTime()
		local last = W.soundAt[name]
		if not last or now - last >= SOUND_GAP then
			W.soundAt[name] = now
			SP:PlaySoundWithVolume(SP:GetSoundFile(name), sv.soundVolume or 100, true)
		end
	end
end

-- ---------------------------------------------------------------------------
-- The game's word of a proc: listened to only while it is on (and ShamanPower is)
-- ---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local function sync()
	local sv = DB()
	local on = sv and sv.enabled == true and not SP:IsOff()
	if on then
		ev:RegisterEvent("SPELL_UPDATE_COOLDOWN")
	else
		ev:UnregisterEvent("SPELL_UPDATE_COOLDOWN")
		if not W.demo and not W.unlocked then hide() end
	end
	if W.logSync then W.logSync() end   -- (the Fight Log listens for fights only while it's on, below)
end

ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, id)
	if event == "SPELL_UPDATE_COOLDOWN" then
		if type(id) ~= "number" or (issecretvalue and issecretvalue(id)) or W.demo or W.unlocked then return end
		local sv = DB()
		if not sv then return end
		if WEAPON[id] then
			if W.count then W.count("weapon") end   -- (the Fight Log counts every proc, shown or not)
			if sv.weapon ~= false then fire("weapon") end
		elseif TOTEM[id] then
			if W.count then W.count("totem") end
			if sv.totem ~= false then fire("totem") end
		end
	elseif event == "ADDON_LOADED" and id == "ShamanPower_WindfuryProc" then
		self:UnregisterEvent("ADDON_LOADED")
		if type(ShamanPowerWindfuryProcDB) ~= "table" then ShamanPowerWindfuryProcDB = {} end
		if type(ShamanPowerWindfuryLogDB) ~= "table" then ShamanPowerWindfuryLogDB = {} end
		DB()
		build()
		sync()
	end
end)
SP:OnOnOff(function() sync() end)   -- (Enable ShamanPower switched)

-- ---------------------------------------------------------------------------
-- The Windfury Log (3.0.9.20, mockup A120; asked on the Discord: miska 11-11, Imba 11-17, Marquardt 11-27)
-- Keep A Fight Log: when each fight ends, how much damage your Windfury Weapon and Windfury Totem procs did, how many
-- procs, and their share of your damage, ranked in the Windfury Log window (Top 10 and Recent).
-- The damage comes from WoW: Forever's own damage meter (C_DamageMeter): each spell's total for the fight, hidden in
-- combat and readable once it ends, also with the game's meter turned off (the owner's tests, 11-27: Windfury Weapon is
-- its own line, 439440, apart from melee; Windfury Totem 10610). A single hit's number stays hidden (UNIT_COMBAT's
-- amount is secret in combat, measured 11-27), so the log ranks whole fights. The procs are counted as the alert sees
-- them. Its own saved table, one per character (ShamanPowerWindfuryLogDB): a history, not a setting, so a profile
-- switch or an export never touches it.
-- Costs: nothing while it's off. On: a few events (combat start and end, target, boss), a count per proc, and one read
-- of the meter when a fight ends.
-- ---------------------------------------------------------------------------
local TOP_MAX, RECENT_MAX = 10, 20
local DOUBLE_GAP = 1.5   -- Double Windfury: a weapon and a totem proc within 1.5 seconds (the alert's Time On Screen)
local BEST_TIME = 3      -- NEW BEST FIGHT! stays up 3 seconds
local DOT = "  \194\183  "   -- ( · between parts of a line)
local fight              -- the fight going on: its procs, doubles, enemy, boss and zone (nil out of combat)
local showBest, redraw   -- (the NEW BEST FIGHT! moment and the window, below)

local function secret(v) return issecretvalue and issecretvalue(v) end

local function LOG()
	local L = ShamanPowerWindfuryLogDB
	if type(L) ~= "table" then return nil end
	if type(L.top) ~= "table" then L.top = {} end
	if type(L.recent) ~= "table" then L.recent = {} end
	return L
end

local function logOn()
	local sv = DB()
	return sv ~= nil and sv.enabled == true and sv.fightLog == true and not SP:IsOff()
end

local function num(n)
	n = math.floor((n or 0) + 0.5)
	if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
	local s, k = tostring(n), 1
	while k > 0 do s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") end
	return s
end

local function total(e) return (e.w or 0) + (e.tt or 0) end
local function copy(e) local c = {} for k, v in pairs(e) do c[k] = v end return c end

-- the enemy you're fighting: your target if you can attack it (a name the game hides is never read)
local function enemyName()
	local ok, name = pcall(function()
		if not UnitExists("target") then return nil end
		local can = UnitCanAttack("player", "target")
		if secret(can) or not can then return nil end
		local n = UnitName("target")
		if type(n) ~= "string" or secret(n) or n == "" then return nil end
		return n
	end)
	return ok and name or nil
end

local function zoneName()
	local z = GetRealZoneText and GetRealZoneText()
	if type(z) ~= "string" or secret(z) or z == "" then return nil end
	return z
end

-- a proc in a fight: counted once (the game can report one twice), and a Double Windfury when the other kind came within
-- 1.5 seconds (each proc pairs once)
local function count(which)
	if not fight then return end
	local now = GetTime()
	if which == "weapon" then
		if fight.lastW and now - fight.lastW < 0.05 then return end   -- (the same proc, reported twice)
		if fight.lastT and now - fight.lastT <= DOUBLE_GAP and fight.pairedT ~= fight.lastT then
			fight.d = fight.d + 1
			fight.pairedT, fight.pairedW = fight.lastT, now
		end
		fight.pw, fight.lastW = fight.pw + 1, now
	else
		if fight.lastT and now - fight.lastT < 0.05 then return end   -- (the same proc, reported twice)
		if fight.lastW and now - fight.lastW <= DOUBLE_GAP and fight.pairedW ~= fight.lastW then
			fight.d = fight.d + 1
			fight.pairedW, fight.pairedT = fight.lastW, now
		end
		fight.pt, fight.lastT = fight.pt + 1, now
	end
end
W.count = count

-- the fight that just ended, from the game's damage meter: Windfury Weapon's and Windfury Totem's damage and all of yours
-- (nil: no meter, or a number the game hides; nothing is guessed)
local function readMeter()
	local D = _G.C_DamageMeter   -- (WoW: Forever's own damage meter)
	if not (D and D.GetCombatSessionSourceFromType and UnitGUID) then return nil end
	local current = Enum and Enum.DamageMeterSessionType and Enum.DamageMeterSessionType.Current or 1
	local done = Enum and Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0
	local ok, src = pcall(D.GetCombatSessionSourceFromType, current, done, UnitGUID("player"))
	if not ok or type(src) ~= "table" then return nil end
	local yours = src.totalAmount
	if type(yours) ~= "number" or secret(yours) then return nil end
	local w, t = 0, 0
	local spells = src.combatSpells
	if type(spells) ~= "table" then return w, t, yours end
	for _, c in ipairs(spells) do
		local id, amount = c.spellID, c.totalAmount
		if secret(id) or secret(amount) then return nil end
		if type(amount) == "number" then
			if WEAPON[id] then w = w + amount elseif TOTEM[id] then t = t + amount end
		end
	end
	return w, t, yours
end

-- a fight with Windfury damage: into the totals, the bests, the Top 10 and Recent; NEW BEST FIGHT! when it beats the best,
-- a chat line when that's on
local function save(f, w, t, yours)
	local L = LOG()
	if not L or w + t <= 0 then return end
	L.n = (L.n or 0) + 1
	local e = { id = L.n, t = time(), name = f.boss or f.name, boss = f.boss and true or nil, zone = f.zone,
		w = w, tt = t, pw = f.pw, pt = f.pt, d = f.d,
		share = yours > 0 and math.floor((w + t) / yours * 100 + 0.5) or 0 }
	local before = L.top[1] and total(L.top[1]) or nil
	L.since = L.since or e.t
	L.fights = (L.fights or 0) + 1
	L.procsW, L.procsT = (L.procsW or 0) + f.pw, (L.procsT or 0) + f.pt
	L.dmgW, L.dmgT = (L.dmgW or 0) + w, (L.dmgT or 0) + t
	L.yours = (L.yours or 0) + yours
	L.doubles = (L.doubles or 0) + f.d
	if w > 0 and w > (L.bestW and L.bestW.w or 0) then L.bestW = copy(e) end
	if t > 0 and t > (L.bestT and L.bestT.tt or 0) then L.bestT = copy(e) end
	table.insert(L.top, copy(e))
	table.sort(L.top, function(a, b)
		if total(a) ~= total(b) then return total(a) > total(b) end
		return (a.id or 0) < (b.id or 0)
	end)
	for i = #L.top, TOP_MAX + 1, -1 do L.top[i] = nil end
	table.insert(L.recent, 1, copy(e))
	for i = #L.recent, RECENT_MAX + 1, -1 do L.recent[i] = nil end
	local sv = DB()
	if before and w + t > before and sv and sv.fightLogBest ~= false and showBest then showBest(e) end
	if sv and sv.fightLogChat == true then
		SP:Print(string.format("Windfury %s (%d procs, %d%% of your damage)", num(w + t), f.pw + f.pt, e.share))
	end
	if redraw then redraw() end
end

local function finish(f, retry)
	local w, t, yours = readMeter()
	if not w then return end
	if w + t <= 0 and f.pw + f.pt > 0 and not retry then
		-- procs seen but no Windfury damage in the meter yet: it can lag a moment, so once more a second later
		C_Timer.After(1, function() if not InCombatLockdown() then finish(f, true) end end)
		return
	end
	save(f, w, t, yours)
end

local logEv = CreateFrame("Frame")
local LOG_EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "ENCOUNTER_START", "ENCOUNTER_END" }
logEv:SetScript("OnEvent", function(_, event, _, name)
	if event == "PLAYER_REGEN_DISABLED" then
		fight = { pw = 0, pt = 0, d = 0, zone = zoneName(), name = enemyName(), boss = W.encounter }
	elseif event == "PLAYER_REGEN_ENABLED" then
		local f = fight
		fight = nil
		if f then finish(f) end
	elseif event == "PLAYER_TARGET_CHANGED" then
		if fight and not fight.name then fight.name = enemyName() end
	elseif event == "ENCOUNTER_START" or event == "ENCOUNTER_END" then
		-- the boss's name (ENCOUNTER_START can come just before combat does)
		local boss = (type(name) == "string" and not secret(name) and name ~= "") and name or nil
		if fight and boss and not fight.boss then fight.boss = boss end
		W.encounter = (event == "ENCOUNTER_START") and boss or nil
	end
end)
W.logSync = function()
	local on = logOn()
	for _, e in ipairs(LOG_EVENTS) do
		if on then logEv:RegisterEvent(e) else logEv:UnregisterEvent(e) end
	end
	if not on then fight = nil end
end

-- ---------------------------------------------------------------------------
-- NEW BEST FIGHT! (Show New Best Fight): for a moment where the Windfury Proc alert sits, its icon in its glow
-- ---------------------------------------------------------------------------
local bestFrame
local function buildBest()
	if bestFrame then return bestFrame end
	local f = CreateFrame("Frame", "ShamanPowerWindfuryBestFrame", UIParent)
	f:SetSize(48, 48)
	f:SetFrameStrata("HIGH")
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.glow = f:CreateTexture(nil, "OVERLAY", nil, 1)
	f.glow:SetPoint("TOPLEFT", -10, 10)
	f.glow:SetPoint("BOTTOMRIGHT", 10, -10)
	f.glow:SetTexture("Interface\\SpellActivationOverlay\\IconAlert")
	f.glow:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	f.big = f:CreateFontString(nil, "OVERLAY")
	f.big:SetPoint("TOPLEFT", f, "TOPRIGHT", 16, 2)
	f.small = f:CreateFontString(nil, "OVERLAY")
	f.small:SetPoint("TOPLEFT", f.big, "BOTTOMLEFT", 0, -4)
	f:EnableMouse(false)
	f:Hide()
	bestFrame = f
	return f
end
showBest = function(e)
	local sv = DB()
	if not sv then return end
	local f = buildBest()
	f:ClearAllPoints()
	f:SetPoint("CENTER", build(), "CENTER", -120, 0)
	f.icon:SetTexture(iconFor((e.tt or 0) > (e.w or 0) and "totem" or "weapon"))
	if SP.PaintGlowShape then SP:PaintGlowShape(f.glow, shapeOf(sv) == "proc" and "default" or shapeOf(sv)) end
	local c = sv.glowColor or defaults.glowColor
	f.glow:SetVertexColor(c.r or 1, c.g or 0.8, c.b or 0)
	SP:SetSPFont(f.big, "windfury", 26, "OUTLINE")
	f.big:SetTextColor(1, 0.82, 0)
	f.big:SetText("NEW BEST FIGHT!")
	SP:SetSPFont(f.small, "windfury", 15, "OUTLINE")
	f.small:SetTextColor(1, 1, 1)
	f.small:SetText(num(total(e)) .. " Windfury damage" .. (e.name and (DOT .. e.name) or ""))
	f:Show()
	W.bestGen = (W.bestGen or 0) + 1
	local gen = W.bestGen
	C_Timer.After(BEST_TIME, function() if W.bestGen == gen then f:Hide() end end)
end

-- ---------------------------------------------------------------------------
-- The Windfury Log window: ShamanPower's own window pieces (ShamanPowerDialog.lua), its header lit by Air
-- ---------------------------------------------------------------------------
local WIN_W, PAD, HEADER_H, ROW_H, ROWS = 680, 16, 46, 22, 10
local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0
local win
local view = { tab = "top", offset = 0 }
-- the list's columns: header, x (a left edge, or the right edge for numbers), justify
local COLS = {
	{ "#", 24, "LEFT" }, { "FIGHT", 50, "LEFT" }, { "WINDFURY", 346, "RIGHT" }, { "WEAPON", 412, "RIGHT" },
	{ "TOTEM", 470, "RIGHT" }, { "PROCS", 522, "RIGHT" }, { "SHARE", 574, "RIGHT" }, { "WHEN", 592, "LEFT" },
}
local FIGHT_RIGHT = 300   -- (the fight's name, boss tag and zone stay left of the numbers: "12,345" starts at ~304)

local function wtext(parent, font, justify)
	local t = parent:CreateFontString(nil, "OVERLAY")
	t:SetFontObject(SP.SPDialogFonts and SP.SPDialogFonts[font] or GameFontNormal)
	t:SetJustifyH(justify or "LEFT")
	return t
end
local function color(key, a) return SP:SPColor(key, a) end

local function when(t)
	if not t then return "" end
	local now = time()
	local diff = now - t
	if diff < 60 then return "Just now" end
	if diff < 3600 then return string.format("%d min ago", math.floor(diff / 60)) end
	local d, today = date("*t", t), date("*t", now)
	if d.year == today.year and d.yday == today.yday then return (date("%I:%M %p", t):gsub("^0", "")) end
	local y = date("*t", now - 86400)
	if d.year == y.year and d.yday == y.yday then return "Yesterday" end
	return (date("%b %d", t):gsub(" 0", " "))
end

local function header(f)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(f)
	bg:SetColorTexture(color("windowBg"))
	SP:SPMakeBorder(f, "border", 1.5)
	local head = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(HEADER_H)
	head:SetColorTexture(color("sidebarBg"))
	local er, eg, eb = 0.247, 0.663, 0.961
	if SP.BrandElementRGB then er, eg, eb = SP:BrandElementRGB("air") end
	if SP.BrandRadialLight then
		-- the band lit from its top left by Air, as the SP dialog's is by Spirit (its placeLight)
		local light = SP:BrandRadialLight(f, "BACKGROUND", 2)
		local lr, lg, lb = 27 / 255, 36 / 255, 51 / 255
		light:SetVertexColor(er * 0.26 + lr * 0.74, eg * 0.26 + lg * 0.74, eb * 0.26 + lb * 0.74, 1)
		local hx, hy = (1.2 / 1.6) * WIN_W * 1.16, 1.2 * HEADER_H * 1.16
		local px = 0.12 * WIN_W
		local x0, x1 = math.max(0, px - hx), math.min(WIN_W, px + hx)
		local y1 = math.min(HEADER_H, hy)
		light:ClearAllPoints()
		light:SetPoint("TOPLEFT", f, "TOPLEFT", x0, 0)
		light:SetSize(x1 - x0, y1)
		local left = px - hx
		light:SetTexCoord((x0 - left) / (2 * hx), (x1 - left) / (2 * hx), hy / (2 * hy), (y1 + hy) / (2 * hy))
	end
	local edge = f:CreateTexture(nil, "BORDER")
	edge:SetHeight(1)
	edge:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT"); edge:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT")
	edge:SetColorTexture(color("border"))
	local under = f:CreateTexture(nil, "ARTWORK")
	under:SetSize(44, 3)
	under:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 2 + PAD, 0)
	under:SetColorTexture(er, eg, eb, 1)
	if SP.CreateElementStripe then
		local stripe = SP:CreateElementStripe(f)
		stripe:SetPoint("TOPLEFT"); stripe:SetPoint("TOPRIGHT")
	end
	local title = wtext(f, "title")
	title:SetText("Windfury Log")
	title:SetPoint("TOPLEFT", f, "TOPLEFT", 2 + PAD, -9)
	local sub = wtext(f, "tiny")
	sub:SetText("YOUR FIGHTS, RANKED BY WINDFURY DAMAGE")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -2)
	local close = SP:CreateSPCloseButton(f, 22)
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -12)
	close:SetScript("OnClick", function() f:Hide() end)
end

-- a best-fight card: the icon, BEST FIGHT in gold, what and where; this Windfury's numbers over all fights beside it
local CARD_W, CARD_H, CARD_Y = (WIN_W - PAD * 2 - 12) / 2, 132, -(HEADER_H + 14)
local function card(f, i, label, which)
	local c = CreateFrame("Frame", nil, f)
	c:SetSize(CARD_W, CARD_H)
	c:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + (i - 1) * (CARD_W + 12), CARD_Y)
	local b = c:CreateTexture(nil, "BACKGROUND", nil, 2)
	b:SetAllPoints(c)
	b:SetColorTexture(color("rowBg"))
	SP:SPMakeBorder(c, "borderSoft", 1)
	local ic = c:CreateTexture(nil, "ARTWORK")
	ic:SetSize(34, 34)
	ic:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -12)
	ic:SetTexture(iconFor(which))
	ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local name = wtext(c, "group")
	name:SetText(label)
	name:SetPoint("TOPLEFT", ic, "TOPRIGHT", 10, -3)
	local cap = wtext(c, "tiny")
	cap:SetText("BEST FIGHT")
	cap:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
	c.best = c:CreateFontString(nil, "OVERLAY")
	c.best:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -54)
	c.where = wtext(c, "dim")
	c.where:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -94)
	c.where:SetWidth(166)
	c.where:SetWordWrap(true)
	local sep = c:CreateTexture(nil, "ARTWORK")
	sep:SetColorTexture(color("borderSoft"))
	sep:SetWidth(1)
	sep:SetPoint("TOPLEFT", c, "TOPLEFT", 184, -12); sep:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 184, 12)
	local all = wtext(c, "tiny")
	all:SetText("ALL FIGHTS")
	all:SetPoint("TOPLEFT", c, "TOPLEFT", 196, -16)
	c.vals = {}
	for r, label2 in ipairs({ "Per Proc", "Procs", "Share" }) do
		local y = -38 - (r - 1) * 26
		local l = wtext(c, "dim")
		l:SetText(label2)
		l:SetPoint("TOPLEFT", c, "TOPLEFT", 196, y)
		local v = wtext(c, "text", "RIGHT")
		v:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, y)
		c.vals[r] = v
	end
	return c
end

local function rowTooltip(row)
	local e = row.entry
	if not (e and GameTooltip) then return end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:AddLine(e.name or e.zone or "A fight", 1, 1, 1)
	if e.name and e.zone then GameTooltip:AddLine(e.zone, 0.7, 0.7, 0.7) end
	if e.t then GameTooltip:AddLine(date("%b %d, %I:%M %p", e.t), 0.7, 0.7, 0.7) end
	GameTooltip:AddDoubleLine("Windfury Weapon", num(e.w) .. " (" .. (e.pw or 0) .. " procs)", 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine("Windfury Totem", num(e.tt) .. " (" .. (e.pt or 0) .. " procs)", 0.8, 0.8, 0.8, 1, 1, 1)
	if (e.d or 0) > 0 then GameTooltip:AddDoubleLine("Double Windfury", tostring(e.d), 0.8, 0.8, 0.8, 1, 1, 1) end
	GameTooltip:AddDoubleLine("Share of your damage", (e.share or 0) .. "%", 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:Show()
end

local function buildWindow()
	if win then return win end
	local f = CreateFrame("Frame", "ShamanPowerWindfuryLogFrame", UIParent)
	f:SetSize(WIN_W, 560)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	f:SetFrameStrata("DIALOG")   -- (over the settings window, HIGH)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ShamanPowerWindfuryLogFrame") end   -- (Escape)
	header(f)
	f.cards = { card(f, 1, "WINDFURY WEAPON", "weapon"), card(f, 2, "WINDFURY TOTEM", "totem") }

	local stripY = CARD_Y - CARD_H - 10
	local strip = f:CreateTexture(nil, "BACKGROUND", nil, 3)
	strip:SetColorTexture(color("contentBg"))
	strip:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, stripY)
	strip:SetSize(WIN_W - PAD * 2, 28)
	f.allLine = wtext(f, "dim")
	f.allLine:SetPoint("LEFT", strip, "LEFT", 12, 0)
	f.since = wtext(f, "tiny", "RIGHT")
	f.since:SetPoint("RIGHT", strip, "RIGHT", -12, 0)

	local tabY = stripY - 28 - 14
	f.topBtn = SP:CreateSPButton(f, "Top 10", 76, true)
	f.topBtn:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, tabY)
	f.topBtn:SetScript("OnClick", function() view.tab, view.offset = "top", 0; redraw() end)
	f.recBtn = SP:CreateSPButton(f, "Recent", 76, false)
	f.recBtn:SetPoint("LEFT", f.topBtn, "RIGHT", 6, 0)
	f.recBtn:SetScript("OnClick", function() view.tab, view.offset = "recent", 0; redraw() end)
	f.how = wtext(f, "dim", "RIGHT")
	f.how:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, tabY - 13)

	local hdrY = tabY - 26 - 12
	for _, cdef in ipairs(COLS) do
		local h = wtext(f, "tiny", cdef[3])
		h:SetText(cdef[1])
		if cdef[3] == "RIGHT" then h:SetPoint("TOPRIGHT", f, "TOPLEFT", cdef[2], hdrY)
		else h:SetPoint("TOPLEFT", f, "TOPLEFT", cdef[2], hdrY) end
	end
	local hline = f:CreateTexture(nil, "ARTWORK")
	hline:SetColorTexture(color("border"))
	hline:SetHeight(1)
	hline:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, hdrY - 16); hline:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, hdrY - 16)

	local rowY = hdrY - 20
	f.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, f)
		r:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, rowY - (i - 1) * ROW_H)
		r:SetSize(WIN_W - PAD * 2, ROW_H)
		r.bg = r:CreateTexture(nil, "BACKGROUND", nil, 3)
		r.bg:SetAllPoints(r)
		r.bg:SetColorTexture(color("rowBg", 0.6))
		r.bg:SetShown(i % 2 == 1)
		local mid = -5
		r.rank = wtext(r, "text"); r.rank:SetPoint("TOPLEFT", f, "TOPLEFT", COLS[1][2], rowY - (i - 1) * ROW_H + mid)
		r.name = wtext(r, "text"); r.name:SetPoint("TOPLEFT", f, "TOPLEFT", COLS[2][2], rowY - (i - 1) * ROW_H + mid)
		r.name:SetWordWrap(false)
		r.boss = wtext(r, "tiny"); r.boss:SetText("BOSS"); r.boss:SetTextColor(GOLD_R, GOLD_G, GOLD_B)
		r.boss:SetPoint("LEFT", r.name, "RIGHT", 6, 0)
		r.zone = wtext(r, "tiny"); r.zone:SetTextColor(color("textMute"))
		r.zone:SetWordWrap(false)
		r.v = {}
		for k = 1, 5 do
			local t = wtext(r, k == 1 and "text" or "dim", "RIGHT")
			t:SetPoint("TOPRIGHT", f, "TOPLEFT", COLS[k + 2][2], rowY - (i - 1) * ROW_H + mid)
			r.v[k] = t
		end
		r.when = wtext(r, "dim"); r.when:SetPoint("TOPLEFT", f, "TOPLEFT", COLS[8][2], rowY - (i - 1) * ROW_H + mid)
		r:EnableMouse(true)
		r:SetScript("OnEnter", rowTooltip)
		r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		f.rows[i] = r
	end
	local listTop, listH = rowY, ROWS * ROW_H
	f.empty = wtext(f, "dim", "CENTER")
	f.empty:SetPoint("TOP", f, "TOP", 0, listTop - listH / 2 + 8)
	f.empty:SetWidth(WIN_W - PAD * 6)
	f.empty:SetWordWrap(true)
	-- Recent holds 20: the mouse wheel moves the list, and a thin bar at the right shows where you are
	f.track = f:CreateTexture(nil, "ARTWORK")
	f.track:SetColorTexture(color("borderSoft"))
	f.track:SetWidth(3)
	f.track:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD + 6, listTop)
	f.track:SetHeight(listH)
	f.thumb = f:CreateTexture(nil, "ARTWORK", nil, 1)
	f.thumb:SetColorTexture(color("accentHi"))
	f.thumb:SetWidth(3)
	f.listTop, f.listH = listTop, listH
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta)
		local L = LOG()
		local list = L and (view.tab == "recent" and L.recent or L.top) or {}
		local most = math.max(0, #list - ROWS)
		view.offset = math.max(0, math.min(most, view.offset - delta))
		redraw()
	end)

	local footY = listTop - listH - 10
	local fl = f:CreateTexture(nil, "ARTWORK")
	fl:SetColorTexture(color("borderSoft"))
	fl:SetHeight(1)
	fl:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, footY); fl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, footY)
	local note = wtext(f, "dim")
	note:SetText("A fight's numbers come in when it ends: WoW: Forever hides them during the fight. Pulls you chain without"
		.. " leaving combat count as one fight.")
	note:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 2, footY - 10)
	note:SetWidth(WIN_W - PAD * 2 - 4)
	note:SetWordWrap(true)
	f:SetHeight(-(footY - 10) + note:GetStringHeight() + 14)
	f:SetScript("OnShow", function() redraw() end)
	win = f
	return f
end

local function fillCard(c, e, amount, dmg, procs, yours)
	SP:SetSPFont(c.best, "windfury", 34, "OUTLINE")
	c.best:SetTextColor(GOLD_R, GOLD_G, GOLD_B)
	if e then
		c.best:SetText(num(amount))
		c.where:SetText((e.name or e.zone or "") .. "\n" .. ((e.name and e.zone) and (e.zone .. DOT) or "") .. when(e.t))
	else
		c.best:SetText("-")
		c.where:SetText("No fights yet")
	end
	c.vals[1]:SetText((procs or 0) > 0 and num(dmg / procs) or "-")
	c.vals[2]:SetText(num(procs or 0))
	c.vals[3]:SetText((yours or 0) > 0 and (math.floor(dmg / yours * 100 + 0.5) .. "%") or "-")
end

redraw = function()
	if not (win and win:IsShown()) then return end
	local f, L, sv = win, LOG() or {}, DB()
	fillCard(f.cards[1], L.bestW, L.bestW and L.bestW.w, L.dmgW or 0, L.procsW or 0, L.yours or 0)
	fillCard(f.cards[2], L.bestT, L.bestT and L.bestT.tt, L.dmgT or 0, L.procsT or 0, L.yours or 0)
	local V = "|cffe6eaf0"
	f.allLine:SetText(V .. num(L.fights or 0) .. "|r fights" .. DOT .. V .. num((L.procsW or 0) + (L.procsT or 0)) .. "|r procs"
		.. DOT .. V .. num((L.dmgW or 0) + (L.dmgT or 0)) .. "|r Windfury damage" .. DOT .. "Double Windfury " .. V
		.. num(L.doubles or 0) .. "|r times")
	f.since:SetText(L.since and ("SINCE " .. date("%b %d", L.since):gsub(" 0", " "):upper()) or "")
	local recent = view.tab == "recent"
	f.topBtn:SetPrimary(not recent)
	f.recBtn:SetPrimary(recent)
	f.how:SetText(recent and "Your last 20 fights, newest first" or "Windfury Weapon + Windfury Totem, highest first")
	local list = (recent and L.recent or L.top) or {}
	local rankOf = {}
	for i, e in ipairs(L.top or {}) do if e.id then rankOf[e.id] = i end end
	view.offset = math.max(0, math.min(view.offset, math.max(0, #list - ROWS)))
	for i, r in ipairs(f.rows) do
		local idx = i + view.offset
		local e = list[idx]
		r.entry = e
		r:SetShown(e ~= nil)
		if e then
			local top1 = (not recent and idx == 1) or (recent and rankOf[e.id] == 1)
			if recent then
				r.rank:SetFontObject(SP.SPDialogFonts.dim)
				r.rank:SetText(rankOf[e.id] and ("#" .. rankOf[e.id]) or "")
			else
				r.rank:SetFontObject(SP.SPDialogFonts.text)
				r.rank:SetText(tostring(idx))
			end
			if top1 then r.rank:SetTextColor(GOLD_R, GOLD_G, GOLD_B) else r.rank:SetTextColor(color(recent and "textDim" or "text")) end
			r.name:SetText(e.name or e.zone or "A fight")
			r.boss:SetShown(e.boss == true)
			r.zone:ClearAllPoints()
			r.zone:SetPoint("LEFT", e.boss and r.boss or r.name, "RIGHT", 6, 0)
			r.zone:SetText((e.name and e.zone) or "")
			-- the zone only where it fits whole (never cut short): the row's tooltip always has it
			local used = r.name:GetStringWidth() + (e.boss and (6 + r.boss:GetStringWidth()) or 0) + 6 + r.zone:GetStringWidth()
			r.zone:SetShown(COLS[2][2] + used <= FIGHT_RIGHT)
			r.v[1]:SetText(num(total(e)))
			if top1 then r.v[1]:SetTextColor(GOLD_R, GOLD_G, GOLD_B) else r.v[1]:SetTextColor(color("text")) end
			r.v[2]:SetText((e.w or 0) > 0 and num(e.w) or "-")
			r.v[3]:SetText((e.tt or 0) > 0 and num(e.tt) or "-")
			r.v[4]:SetText(tostring((e.pw or 0) + (e.pt or 0)))
			r.v[5]:SetText((e.share or 0) .. "%")
			r.when:SetText(when(e.t))
		end
	end
	local empty
	if not (sv and sv.enabled == true) then
		empty = "Windfury Proc is off. Turn it on, then Keep A Fight Log, on its page: Alerts & Reminders > Windfury Proc."
	elseif sv.fightLog ~= true then
		empty = "Keep A Fight Log is off. Turn it on on the Windfury Proc page (Alerts & Reminders)."
	elseif #list == 0 then
		empty = "No fights yet. Each fight with Windfury damage shows here when it ends."
	end
	f.empty:SetText(empty or "")
	f.empty:SetShown(empty ~= nil and #list == 0)
	local more = #list > ROWS
	f.track:SetShown(more)
	f.thumb:SetShown(more)
	if more then
		local h = f.listH * ROWS / #list
		f.thumb:ClearAllPoints()
		f.thumb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD + 6, f.listTop - (f.listH - h) * view.offset / (#list - ROWS))
		f.thumb:SetHeight(h)
	end
end

-- Open Windfury Log (its button, its key): opens it, or closes it when it's up (open = true: always opens)
function SP:ToggleWindfuryLog(open)
	local f = buildWindow()
	if f:IsShown() and not open then f:Hide() return end
	view.tab, view.offset = "top", 0
	f:Show()
	f:Raise()
	redraw()
end

-- Reset Windfury Log (after its question): every fight on this character, gone
function SP:ResetWindfuryLog()
	local L = ShamanPowerWindfuryLogDB
	if type(L) == "table" then
		for k in pairs(L) do L[k] = nil end
	else
		ShamanPowerWindfuryLogDB = {}
	end
	redraw()
end

-- ---------------------------------------------------------------------------
-- What the settings, Unlock UI, the profile switch and the preview call
-- ---------------------------------------------------------------------------
-- a setting changed (or a profile switched): its look, its spot and whether it listens
function SP:UpdateWindfuryProcAppearance()
	if not DB() then return end
	build()
	place()
	look()
	sync()
end

-- Test Windfury Proc: one proc, as it shows in a fight, with its sound
function SP:WindfuryProcTest()
	if not DB() then return end
	fire("weapon")
end

-- (3.0.9.26) Your Pictures > Show: the alert once with that picture, as a proc shows it, without its sound
function SP:WindfuryProcShowPicture(name)
	if not DB() then return end
	W.previewPic = name
	fire("weapon", true)
end

-- back to where it starts
function SP:WindfuryProcReset()
	local sv = DB()
	if not sv then return end
	local p = defaults.position
	sv.position = { point = p.point, x = p.x, y = p.y }
	place()
end

-- the page's preview and Unlock UI: up the whole time in Unlock UI; in the preview, a weapon proc and a totem
-- proc in turn (quiet: Test Windfury Proc plays the sound)
function SP:WindfuryProcDemo(on)
	if not DB() then return end
	build()
	if W.ticker then W.ticker:Cancel(); W.ticker = nil end
	if not on then
		W.demo, W.unlocked = nil, nil
		hide()
		return
	end
	if self.IsMasterUnlocked and self:IsMasterUnlocked() then
		W.unlocked = true
		fire("weapon", true)
		return
	end
	W.demo = true
	local beat = 0
	local function step()
		beat = beat + 1
		local which = (beat % 2 == 1) and "weapon" or "totem"
		W.shown = nil
		fire(which, true)
		local hold = W.sweeping and math.max(DB().showTime or 1.5, WEAPON_ICD) or (DB().showTime or 1.5)
		C_Timer.After(hold, function() if W.demo then hide() end end)
	end
	step()
	W.ticker = C_Timer.NewTicker(math.max(DB().showTime or 1.5, WEAPON_ICD) + 1, function() if W.demo then step() end end)
end

if SP.RegisterPreview then
	SP:RegisterPreview("windfury", { frame = "ShamanPowerWindfuryProcFrame", demo = "SP:WindfuryProcDemo", pad = 24 })
end
