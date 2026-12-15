-- ============================================================================
-- ShamanPower Ready Reminders: Clearcasting (3.0.9.14, WoW: Forever; a Discord ask, 11-15)
-- A Ready Reminder that shows a buff while it is on you, instead of a cooldown: Clearcasting
-- (16246), from the Elemental talent Elemental Focus (16164). It looks like every reminder (Size,
-- Opacity, Icon Shape, Background, Border, its name), plays its Effect (Glow, Pulse, both) while
-- the buff is on you, and its Sound when the buff comes.
--
-- In a fight the game hides your buffs from addons, so the game draws it: the reminder's look
-- hangs on the button of an AuraContainer slot filtered to the buff, which the game shows only
-- while the buff is on you. Out of a fight the buff is read: the reminder hides while it is not
-- on you (no hole in a row or the grid); in a fight it stays and the game decides what is drawn.
-- It is built out of combat (a setting changed in a fight lands after it). The settings
-- previews and Unlock UI draw it with frames of our own (Demo).
-- ============================================================================

local SP = ShamanPower
if not SP then return end
local API = SP.ReadyProcAPI   -- the Ready Reminders file's own helpers (it loads first, shamans only)
if not API then return end

local IconOpt, color, Buff = API.IconOpt, API.color, API.Buff
local secret = issecretvalue or function() return false end
local GLOW_FILE = "Interface\\SpellActivationOverlay\\IconAlert"
local Dir = _G.Enum and _G.Enum.StatusBarTimerDirection or {}

local P = { of = {} }   -- [reminder frame] = its state
SP.ReadyProcs = P

local function stateOf(f)
	local st = P.of[f]
	if not st then
		st = {}
		P.of[f] = st
		f.procSt = st
	end
	return st
end

local function iconFile(e)
	local id = e.proc.buff
	local t = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
	return t or (GetSpellTexture and GetSpellTexture(id)) or e.proc.icon or 136170   -- (Spell_Shadow_ManaBurn: Clearcasting's own)
end

-- everything its look is built from: a change means a new build (rare: a menu click)
local function signature(e)
	local s = IconOpt(e, "iconSize") or 48
	local bc = IconOpt(e, "borderColor")
	local gc = IconOpt(e, "glowColor")
	return table.concat({ s, tostring(IconOpt(e, "iconShape")), tostring(SP.IconShapeOf and SP:IconShapeOf("ready")),
		tostring(IconOpt(e, "hideBackground")), tostring(IconOpt(e, "hideBorder")), tostring(IconOpt(e, "darkEdge")),
		tostring(bc and (bc.r or bc[1])) .. tostring(bc and (bc.g or bc[2])) .. tostring(bc and (bc.b or bc[3])),
		tostring(IconOpt(e, "readyEffect") or "glow"), tostring(IconOpt(e, "glowShape") or (SP.opt and SP.opt.glowShape)),
		tostring(gc and (gc.r or gc[1])) .. tostring(gc and (gc.g or gc[2])) .. tostring(gc and (gc.b or gc[3])),
		tostring(IconOpt(e, "glowThick")),   -- (3.0.9.16: Proc Glow's Glow Thickness)
		tostring(IconOpt(e, "procLook")), tostring(IconOpt(e, "procTime")),   -- (3.0.9.20: Time Left)
		tostring(IconOpt(e, "barStyle")), tostring(IconOpt(e, "barHeight")),   -- (3.0.9.22: Progress Bar)
		tostring(SP.opt and SP.opt.barGradient),
		(function() local c = IconOpt(e, "barColor") return tostring(c and (c.r or c[1])) .. tostring(c and (c.g or c[2])) .. tostring(c and (c.b or c[3])) end)() }, "|")
end

-- the reminder's look on `host` (the game's button, or a frame of ours): backing, icon, edge,
-- and the Effect (a glow breathing round it, the icon breathing in size), all shown with the host
-- Mirrored Clearcasting arcs. Keep the timer and bar on the existing buff host.
-- Aura33 contains several groups of drops. The S.H.O.C.K arcs use an
-- off-center crop, mirrored before the 175 degree texture rotation.
local function arcCoords(t, side)
	local angle = math.rad(175)
	local c, s = math.cos(angle), math.sin(angle)
	local x = -side * math.sqrt(0.5) / 1.38
	local y = math.sqrt(0.5) / 1.41
	local function uv(u, v)
		return 1 + c * u - s * v, 0.2 + s * u + c * v
	end
	local a, b = uv(-x, -y)
	local d, e = uv(-x, y)
	local f, g = uv(x, -y)
	local h, i = uv(x, y)
	t:SetTexCoord(a, b, d, e, f, g, h, i)
end

local function drawArcs(host, e, s)
	local effect = IconOpt(e, "readyEffect") or "glow"
	local glow = effect == "glow" or effect == "both"
	for side = -1, 1, 2 do
		for i = 1, glow and 2 or 1 do
			local t = host:CreateTexture(nil, "ARTWORK")
			t:SetTexture("Interface\\AddOns\\ForeverAuras\\PowerAurasMedia\\Auras\\Aura33", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			t:SetSize(s * 3.065, s * 3.5)
			t:SetPoint("CENTER", host, "CENTER", side * s * 1.75, 0)
			arcCoords(t, side)
			if i == 2 then
				t:SetBlendMode("ADD")
				t:SetVertexColor(0, 0.44, 0.87, 0.65)
			else
				t:SetVertexColor(0.41, 0.8, 0.94, 0.55)
			end
			if effect == "pulse" or effect == "both" then
				local ag = t:CreateAnimationGroup()
				ag:SetLooping("BOUNCE")
				local a = ag:CreateAnimation("Alpha")
				a:SetFromAlpha(0.45); a:SetToAlpha(1); a:SetDuration(0.55)
				ag:Play()
			end
		end
	end
end

local function draw(host, e)
	local s = IconOpt(e, "iconSize") or 48
	local parts = Buff.NewParts(host)
	local arc = IconOpt(e, "procLook") == "arc"
	local hideBg = arc or IconOpt(e, "hideBackground") == true
	local ed = (s >= 24) and 2 or 1
	local pin = (IconOpt(e, "darkEdge") == false) and 0 or ed   -- (3.0.9.20) Dark Edge off: the picture to the edge
	parts.bg:SetColorTexture(0, 0, 0, 0.6); parts.bg:SetShown(not hideBg)
	parts.icon:ClearAllPoints()
	parts.icon:SetPoint("TOPLEFT", parts.art, "TOPLEFT", pin, -pin); parts.icon:SetPoint("BOTTOMRIGHT", parts.art, "BOTTOMRIGHT", -pin, pin)
	parts.icon:SetTexture(iconFile(e)); parts.icon:SetShown(not arc)
	local own = IconOpt(e, "iconShape")
	Buff.Shape(parts, own)
	local r, g, b = color(IconOpt(e, "borderColor"), 0.2, 0.7, 1.0)
	Buff.Edges(parts, ed, ed, r, g, b, not hideBg and not IconOpt(e, "hideBorder"), own)
	-- (3.0.9.20, Rakii on Discord 11-22: "a timer option... that you see how long the proc is there") Time Left: the
	-- seconds the buff has left, in the middle (the game writes them on its button: buildEngine hands the text over)
	if IconOpt(e, "procTime") then
		SP:SetSPFont(parts.time, "alerts", math.max(8, math.floor(s * 0.34 + 0.5)), "OUTLINE")
		parts.time:ClearAllPoints()
		parts.time:SetPoint("CENTER", parts.art, "CENTER", 0, 0)
		parts.time:Show()
	else
		parts.time:Hide()
	end
	-- (3.0.9.22, uran0 on Discord 12-02: "I would like a timer bar instead of the icon with timer") Progress Bar: the time
	-- the buff has left, draining below or above the icon, as a spell's bar does while on cooldown (the game drains it on
	-- its button: buildEngine hands the bar over)
	local bs = IconOpt(e, "barStyle")
	if bs == "below" or bs == "above" then
		local bar = CreateFrame("StatusBar", nil, host)
		SP:SetSPStatusBarTexture(bar, "other", "Interface\\Buttons\\WHITE8X8")
		bar:SetMinMaxValues(0, 1); bar:SetValue(1)
		bar:SetHeight(IconOpt(e, "barHeight") or 4)
		if bs == "above" then
			bar:SetPoint("BOTTOMLEFT", host, "TOPLEFT", 0, 2); bar:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, 2)
		else
			bar:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 0, -2); bar:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", 0, -2)
		end
		bar:SetStatusBarColor(color(IconOpt(e, "barColor"), 0.3, 0.8, 1.0))
		local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(bar); bg:SetColorTexture(0, 0, 0, 0.6)
		bar:EnableMouse(false)
		parts.bar = bar
	end
	if arc then
		drawArcs(parts.art, e, s)
	else
		parts.glow, parts.pulse = P.Effect(host, e, s, pin, iconFile(e), parts.art:GetFrameLevel())
	end
	return parts
end

-- The Effect (a glow breathing round the icon, the icon breathing in size) on `host`, in the icon's own Effect, Glow
-- Shape, Glow Color and Glow Thickness: frames made on `host` (never moved in: the game refuses that on its aura
-- button), shown with it. `file` is the pulse's picture; `level` the icon's frame level. (3.0.9.20: shared, Lightning
-- Bolt's Only At 5 Maelstrom Stacks draws its Effect on a bar the game shows at 5 stacks: ShamanPower_ReadyStacks.lua)
function P.Effect(host, e, s, pin, file, level)
	local glowF, pulseF
	local fx = IconOpt(e, "readyEffect") or "glow"
	local gr, gg, gb = color(IconOpt(e, "glowColor"), 0.3, 0.8, 1.0)
	local shape = IconOpt(e, "glowShape") or (SP.opt and SP.opt.glowShape) or "default"
	if (fx == "glow" or fx == "both") and shape == "proc" and SP.ProcGlow_Plain and SP.ProcGlowOptions then
		-- (3.0.9.16) Proc Glow: the ring, in the Glow Color and at the Glow Thickness its menu offers (it drew the
		-- square glow before). Made on a frame of ours the size of the icon, never a pooled one moved in: the game
		-- refuses that on its aura button (the 3.0.9.15 Maelstrom fix)
		local c = { gr, gg, gb, 1 }
		if gr > 0.98 and gg > 0.98 and gb > 0.98 then c = nil end   -- (white: the game's gold)
		local gf = CreateFrame("Frame", nil, host)
		gf:SetSize(s, s); gf:SetPoint("CENTER", host, "CENTER", 0, 0)
		gf:SetFrameLevel(level + 2); gf:EnableMouse(false)
		SP.ProcGlow_Plain(gf, SP:ProcGlowOptions(gf, c, "rp", true, IconOpt(e, "glowThick") or SP.PROC_GLOW_OUT or 0.2))
		glowF = gf
	elseif fx == "glow" or fx == "both" then
		local gf = CreateFrame("Frame", nil, host)
		gf:SetAllPoints(host); gf:SetFrameLevel(level + 2); gf:EnableMouse(false)
		local t = gf:CreateTexture(nil, "OVERLAY", nil, 1)
		t:SetPoint("TOPLEFT", host, "TOPLEFT", -10, 10); t:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 10, -10)
		t:SetTexture(GLOW_FILE)
		t:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
		if shape ~= "proc" and SP.PaintGlowShape then SP:PaintGlowShape(t, shape) end
		t:SetBlendMode("ADD")
		t:SetVertexColor(gr, gg, gb)
		local ag = gf:CreateAnimationGroup(); ag:SetLooping("REPEAT")
		local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0.15); a1:SetToAlpha(0.8); a1:SetDuration(0.5); a1:SetOrder(1)
		local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(0.8); a2:SetToAlpha(0.15); a2:SetDuration(0.5); a2:SetOrder(2)
		ag:Play()
		glowF = gf
	end
	if fx == "pulse" or fx == "both" then
		local pf = CreateFrame("Frame", nil, host)
		pf:SetAllPoints(host); pf:SetFrameLevel(level + 1); pf:EnableMouse(false)
		local t = pf:CreateTexture(nil, "ARTWORK")
		t:SetPoint("TOPLEFT", pf, "TOPLEFT", pin, -pin); t:SetPoint("BOTTOMRIGHT", pf, "BOTTOMRIGHT", -pin, pin)
		t:SetTexture(file); t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		if SP.ShapeIconTexture then SP:ShapeIconTexture(t, t, "ready") end
		local ag = pf:CreateAnimationGroup(); ag:SetLooping("REPEAT")
		local p1 = ag:CreateAnimation("Scale"); p1:SetScale(1.12, 1.12); p1:SetDuration(0.45); p1:SetOrder(1)
		local p2 = ag:CreateAnimation("Scale"); p2:SetScale(1 / 1.12, 1 / 1.12); p2:SetDuration(0.45); p2:SetOrder(2)
		ag:Play()
		pulseF = pf
	end
	return glowF, pulseF
end

-- ---------------------------------------------------------------------------
-- The game's parts (WoW: Forever): one AuraContainer slot on the buff, built out of combat
-- ---------------------------------------------------------------------------
local function engineOK() return Buff.Engine() and true or false end

local function dropEngine(st)
	local c = st.c
	if not c then return end
	pcall(c.SetEnabled, c, false)
	pcall(c.SetUnit, c, "none")
	c:Hide()
	if st.holder then st.holder:Hide() end
	st.c, st.holder, st.button = nil, nil, nil
end

local function buildEngine(f, st, e)
	dropEngine(st)
	local holder = CreateFrame("Frame", nil, f)
	holder:SetAllPoints(f); holder:EnableMouse(false)
	holder:SetFrameLevel(f:GetFrameLevel() + 1)
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, holder, "CustomAuraContainerTemplate")
	if not (ok and c and type(c.AddAuraSlot) == "function") then st.failed = true return false end
	c:ClearAllPoints(); c:SetSize(1, 1); c:SetPoint("CENTER", f, "CENTER", 0, 0)
	c:SetFrameLevel(holder:GetFrameLevel() + 1)
	if c.SetEditModePreviewEnabled then pcall(c.SetEditModePreviewEnabled, c, false) end   -- (Edit Mode's made-up auras: never here)
	local made = false
	local okSlot = pcall(c.AddAuraSlot, c, "proc", "HELPFUL|PLAYER", {
		candidateFilters = { includeSpellIDs = e.proc.map },
		initializeFrame = function(button)
			button:ClearAllPoints()
			button:SetAllPoints(f)
			if button.SetMouseClickEnabled then pcall(button.SetMouseClickEnabled, button, false) end
			if button.SetMouseMotionEnabled then pcall(button.SetMouseMotionEnabled, button, false) end
			local host = CreateFrame("Frame", nil, button)
			host:SetAllPoints(f); host:EnableMouse(false)
			local parts = draw(host, e)
			-- (3.0.9.20) Time Left: the game counts the time down on its button, in a fight too
			if IconOpt(e, "procTime") and parts and parts.time then
				SP:SPFontGameOwned(parts.time)
				pcall(button.SetDurationText, button, parts.time, { textFormatter = Buff.Formatter(3) })
			end
			-- (3.0.9.22) Progress Bar: the game drains it with the time left, in a fight too
			if parts and parts.bar and Dir.RemainingTime then
				st.barHooked = pcall(button.SetDurationBar, button, parts.bar, { direction = Dir.RemainingTime }) and true or false
			end
			-- its Sound when it comes in a fight: a frame of ours on the game's button says when the button
			-- shows (a hook on the game's own button is refused). A refused hook is no error: then no sound in
			-- a fight (out of one the buff is read: P.Pass). (3.0.9.20, Kai) its Ready Flash too
			local mark = CreateFrame("Frame", nil, button)
			mark:SetAllPoints(f); mark:EnableMouse(false)
			st.soundHook = pcall(mark.HookScript, mark, "OnShow", function()
				if InCombatLockdown() then
					API.readySound(f)
					if API.readyFlash then API.readyFlash(f) end
				end
			end) and true or false
			st.button = button
			made = true
		end,
	})
	if not (okSlot and made) then
		pcall(c.SetEnabled, c, false); c:Hide()
		st.failed = true
		return false
	end
	pcall(c.SetUnit, c, "player")
	pcall(c.SetEnabled, c, true)
	if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
	st.c, st.holder, st.failed = c, holder, nil
	return true
end

local function ensureEngine(f, st, e)
	if st.c and st.engineSig == st.want then
		if not st.cOn then pcall(st.c.SetEnabled, st.c, true); st.cOn = true end
		return true
	end
	if InCombatLockdown() or (SP.GameAuraButtonsLocked and SP:GameAuraButtonsLocked()) then return st.c ~= nil end
	local ok = buildEngine(f, st, e)
	st.engineSig, st.cOn = st.want, ok
	return ok
end

-- ---------------------------------------------------------------------------
-- Our own frames: the previews and Unlock UI (the buff shown as if it were on you)
-- ---------------------------------------------------------------------------
local function demoParts(f, st, e)
	if st.demo and st.demoSig == st.want then return st.demo end
	if st.demo then st.demo:Hide() end
	local d = CreateFrame("Frame", nil, f)
	d:SetAllPoints(f); d:EnableMouse(false)
	d:SetFrameLevel(f:GetFrameLevel() + 3)
	local parts = draw(d, e)
	st.demo, st.demoSig = d, st.want
	st.demoTime = parts and parts.time   -- (3.0.9.20: Time Left, when it is on)
	st.demoBar = parts and parts.bar     -- (3.0.9.22: Progress Bar, when it is on)
	return d
end

-- ---------------------------------------------------------------------------
-- What the Ready Reminders file calls
-- ---------------------------------------------------------------------------
-- The reminder's own parts step aside: the buff's look draws it. Any setting, a theme, an import; in a
-- fight too (only the size and the parts' alpha change then).
function P.Appearance(f)
	local e = f.entry
	local st = stateOf(f)
	local s = IconOpt(e, "iconSize") or 48
	f:SetSize(s, s)
	f.bg:Hide(); f.icon:Hide(); f.border:Hide()
	if f.ring then f.ring:Hide() end
	f.cooldown:Hide(); f.overlay:Hide(); f.bar:Hide(); f.glow:Hide()
	f.count:SetText("")
	st.want = signature(e)
	if st.demo and st.demo:IsShown() and st.demoSig ~= st.want then demoParts(f, st, e):Show() end
end

-- out of a fight: is the buff on you? (nil: the game would not say)
local function present(e)
	local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	if not get then return nil end
	local ok, a = pcall(get, e.proc.buff)
	if not ok or secret(a) then return nil end
	return type(a) == "table"
end

-- each pass, while the reminder is in use
function P.Pass(f, inCombat)
	local e = f.entry
	local st = stateOf(f)
	if not st.want then P.Appearance(f) end
	if st.demo then st.demo:Hide() end
	local visible = true
	if engineOK() then
		ensureEngine(f, st, e)
		if not inCombat then
			local on = present(e)
			if on ~= nil then
				visible = on
				if on and st.was == false then   -- (in a fight: the mark's OnShow)
					API.readySound(f)
					if API.readyFlash then API.readyFlash(f) end   -- (3.0.9.20, Kai)
				end
				st.was = on
			end
		else
			st.was = nil   -- (hidden in a fight: the game's button says when it comes)
		end
	else
		-- (no game parts here: our own frames, from what can be read)
		local on = present(e)
		visible = on == true
		if on and st.was == false then
			API.readySound(f)
			if API.readyFlash then API.readyFlash(f) end   -- (3.0.9.20, Kai)
		end
		st.was = on
		if visible then
			demoParts(f, st, e):Show()
			-- (3.0.9.20) Time Left from the buff itself (read: no game parts here)
			local t, bar = st.demoTime, st.demoBar
			if (t and t:IsShown()) or bar then
				local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
				local ok, a = false, nil
				if get then ok, a = pcall(get, e.proc.buff) end
				local x = ok and type(a) == "table" and not secret(a) and a.expirationTime
				local left = type(x) == "number" and not secret(x) and x > 0 and (x - GetTime()) or nil
				if t and t:IsShown() then t:SetText(left and left > 0 and tostring(math.ceil(left)) or "") end
				-- (3.0.9.22) Progress Bar: the part of its time still left
				if bar then
					local d = ok and type(a) == "table" and a.duration
					bar:SetValue((left and type(d) == "number" and not secret(d) and d > 0) and math.max(0, math.min(1, left / d)) or 1)
				end
			end
		end
	end
	f.gridReady = visible
	if visible then
		if not f:IsShown() then f:Show() end
	elseif f:IsShown() then
		f:Hide()
	end
	if inCombat then API.mouseOff(f) else API.mouseBack(f) end   -- (in a fight the mouse goes through it)
	local a = IconOpt(e, "opacity") or 1
	f:SetAlpha(a * (f.fade or 1)); f.fadeBase = a
end

-- hidden out of combat by Only In Combat (or Hide In Town): its game parts made now, so the first fight has them
function P.Prepare(f)
	if InCombatLockdown() or not engineOK() then return end
	local st = stateOf(f)
	if not st.want then P.Appearance(f) end
	ensureEngine(f, st, f.entry)
end

-- off screen (switched off, the module off): the game's slot rests
function P.Idle(f)
	local st = f and P.of[f]
	if not st then return end
	if st.c and st.cOn then pcall(st.c.SetEnabled, st.c, false); st.cOn = false end
	st.was = nil
	if st.demo then st.demo:Hide() end
end

-- the previews, the setup tour and Unlock UI: its look as if the buff were on you
function P.Demo(f)
	local st = stateOf(f)
	if not st.want then P.Appearance(f) end
	demoParts(f, st, f.entry):Show()
	if st.demoTime and st.demoTime:IsShown() then st.demoTime:SetText("12") end   -- (3.0.9.20: Time Left, a sample)
	if st.demoBar then st.demoBar:SetValue(0.8) end   -- (3.0.9.22: Progress Bar, a sample: 12 of its 15 seconds)
	API.mouseBack(f)
	f.gridReady = true
end

-- the support code's line
function P.Diag(f)
	local st = f and P.of[f]
	return string.format("clearcasting engine=%s built=%s failed=%s sound-in-fight=%s",
		tostring(engineOK()), tostring(st ~= nil and st.c ~= nil), tostring(st and st.failed or false),
		tostring(st and st.soundHook))
end
