-- ============================================================================
-- Hover keybind mode (like Bartender's): /sp bind, or General > Main.
--
-- Every ShamanPower button that can take a key gets a highlight with its
-- current key. Hover one and press a key (with Shift / Ctrl / Alt) to bind it;
-- Escape over a button clears its key, Escape anywhere else leaves (keeping the
-- changes). The bar at the top has Done (save) and Cancel (put every key back
-- the way it was when the mode opened).
--
-- Buttons that have one of the addon's own binding actions (Bindings.xml:
-- SHAMANPOWER_EARTH_TOTEM, SHAMANPOWER_CD_NS, ...) are bound to that action,
-- so the existing override-click setup (SetupKeybindings, the click swap) keeps
-- working exactly as with keys set in Blizzard's Key Bindings window. Flyout
-- totems have no action of their own; their buttons have stable global names
-- (ShamanPowerFlyout<element>Btn<index>, ShamanPowerShieldFlyout<i>,
-- ShamanPowerImbueFlyout<i>), so they get a CLICK binding on the mouse button
-- that casts.
--
-- Costs nothing outside the mode: every frame here is made the first time the
-- mode opens, and the only OnUpdate runs while it is open. Out of combat only;
-- a fight starting cancels it (every key put back) before the lockdown begins.
-- ============================================================================

local SP = ShamanPower
if not SP then return end

local GetSpellInfo = GetSpellInfo

local ACTIVE = false
local capture, topBar, topText, hoverLine   -- built on first use
local wheelRow               -- (3.0.9.26) the Totem Wheels row under the bar, made the first time the mode opens
local overlays = {}          -- [button frame] = overlay frame
local entries = {}           -- this session's bindable buttons: { frame, action, label }
local byFrame = {}           -- [button frame] = entry
local changed = {}           -- [key] = the action the key had when the mode opened ("" = none)
local hovered                -- entry under the mouse

local ELEMENT_NAMES = { "Earth", "Fire", "Water", "Air" }
local CD_ACTION = {}         -- cooldownType -> SHAMANPOWER_CD_* action (from the core's table)

local function isShaman() return select(2, UnitClass("player")) == "SHAMAN" end

-- WoW: Forever: controller buttons bind too (the normal UI with a pad): the catcher
-- also takes pad buttons (EnableGamePadButton, out of combat like the whole mode)
local PAD_KEYS = SPCompat and SPCompat.FOREVER and true or false
local PAD_SHORT = { PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y", PADDUP = "DUp", PADDDOWN = "DDn", PADDLEFT = "DLt",
	PADDRIGHT = "DRt", PADLSHOULDER = "LB", PADRSHOULDER = "RB", PADLTRIGGER = "LT", PADRTRIGGER = "RT", PADLSTICK = "L3",
	PADRSTICK = "R3", PADBACK = "Back", PADFORWARD = "Menu" }

local function shortKey(key)
	if not key then return nil end
	key = key:gsub("CTRL%-", "C-"):gsub("ALT%-", "A-"):gsub("SHIFT%-", "S-")
	key = key:gsub("META%-", "SUPER-")   -- (3.0.9.22, the owner 12-05: the Cmd / Super key reads SUPER)
	key = key:gsub("NUMPAD", "N"):gsub("BUTTON", "M"):gsub("MOUSEWHEELUP", "MWU"):gsub("MOUSEWHEELDOWN", "MWD")
	if PAD_KEYS then key = key:gsub("PAD[%u%d]+$", function(pad) return PAD_SHORT[pad] or pad:gsub("^PAD", "") end) end
	return key
end

-- ---------------------------------------------------------------------------
-- What can be bound
-- ---------------------------------------------------------------------------
local function add(frame, action, label)
	if not frame or byFrame[frame] then return end
	local e = { frame = frame, action = action, label = label }
	entries[#entries + 1] = e
	byFrame[frame] = e
end

-- The cast click of a flyout totem button (the other click assigns it).
local function flyoutCastButton()
	return SP.opt and SP.opt.swapFlyoutClickButtons and "RightButton" or "LeftButton"
end

local function collect()
	wipe(entries); wipe(byFrame)
	for bindingName, cdType in pairs(SP.CooldownBarKeybinds or {}) do CD_ACTION[cdType] = bindingName end

	-- totem bar: the four element buttons and Drop All
	for element = 1, 4 do
		add(_G["ShamanPowerTotemBtn" .. element], "SHAMANPOWER_" .. ELEMENT_NAMES[element]:upper() .. "_TOTEM",
			"Assigned " .. ELEMENT_NAMES[element] .. " totem")
	end
	add(_G["ShamanPowerAutoDropAll"], "SHAMANPOWER_DROPALL", "Drop All")
	-- (3.0.9.20) Compact's strip: Call of the Ancestors / Spirits, each on its own Call binding
	for _, b in ipairs(SP.AllCompactCallButtons and SP:AllCompactCallButtons() or {}) do
		if b:IsShown() and b.spBinding then add(b, b.spBinding, b.spLabel) end
	end
	-- (3.0.9.24) Show Extra Totem Bars: each bar's Drop All (its Call's key), totems and flyout totems
	for _, it in ipairs(SP.CallBarKeyButtons and SP:CallBarKeyButtons() or {}) do add(it[1], it[2], it[3]) end
	-- (3.0.9.26) the Reactive Totems Bar: each alert's own key, or in Cast the Totem a key on the button that casts it
	for _, it in ipairs(SP.ReactiveBarKeyButtons and SP:ReactiveBarKeyButtons() or {}) do add(it[1], it[2], it[3]) end
	add(_G["ShamanPowerEarthShieldBtn"], "SHAMANPOWER_EARTH_SHIELD", "Earth Shield")   -- (Compact: the Earth Shield line)
	-- Compact's Your Shield Line: its own binding action, so the core's override click presses the
	-- click that casts (SetupKeybindings, KeyMouseButton). Only while the line is on: off, its key does nothing
	local shieldLine = _G["ShamanPowerCompactShieldBtn"]
	if shieldLine and SP.CompactShieldLineActive and SP:CompactShieldLineActive() then
		add(shieldLine, "SHAMANPOWER_SHIELD_LINE", (shieldLine.spShieldName or "Your shield") .. " (Your Shield Line)")
	end

	-- cooldown bar (and Totemic Call when it sits on the totem bar): every type has a binding
	-- action (3.0.9.7: Shamanistic Rage, Elemental / Lightning Mastery, Rage of the Farseer and
	-- WoW: Forever's Totemic Call too). The button names follow the bar's order, so a key goes on
	-- the action, never a CLICK binding that would move with a reorder.
	for cdType, action in pairs(CD_ACTION) do
		local btn = SP.GetCooldownButtonByCooldownType and SP:GetCooldownButtonByCooldownType(cdType)
		if btn then add(btn, action, _G["BINDING_NAME_" .. action] or action) end
	end

	-- flyout totems (named buttons; the Empty button at index 0 is not a cast)
	local cast = flyoutCastButton()
	for element = 1, 4 do
		local flyout = SP.totemFlyouts and SP.totemFlyouts[element]
		for _, btn in ipairs(flyout and flyout.allButtons or {}) do
			local name = btn:GetName()
			if name and btn.totemIndex and btn.totemIndex > 0 then
				-- (3.0.9.26) a copy of a totem (Also Show): named with its rank, as it casts
				local spell = (btn.spCopyRank and btn:GetAttribute("mySpell")) or (btn.spellID and GetSpellInfo(btn.spellID)) or btn:GetAttribute("mySpell")
				add(btn, "CLICK " .. name .. ":" .. cast, spell or (ELEMENT_NAMES[element] .. " flyout totem"))
			end
		end
	end
	-- (3.0.9.14) Quick Totems: named buttons (ShamanPowerQuickTotem<element>_<spot>), a CLICK binding each. The key
	-- stays with the spot, whatever totem is picked for it later.
	local quick = SP.QuickTotemButtonList and SP:QuickTotemButtonList()
	for _, btn in ipairs(quick or {}) do
		local name = btn:GetName()
		if name and btn.spOn and btn:IsShown() then
			local spell = btn.spellID and GetSpellInfo(btn.spellID)
			add(btn, "CLICK " .. name .. ":LeftButton", (spell or (ELEMENT_NAMES[btn.element] .. " totem")) .. " (Quick Totem " .. (btn.spSlot or 1) .. ")")
		end
	end
	for k = 1, 2 do local flyout = SP[k == 1 and "shieldFlyout" or "weaponImbueFlyout"]   -- each optional flyout (ipairs over { nil, imbue } stopped at the missing shield one)
		for _, btn in ipairs(flyout and flyout.buttons or {}) do
			local name = btn:GetName()
			if name then
				local spell = btn.spellName or (btn.spellID and GetSpellInfo(btn.spellID))
				add(btn, "CLICK " .. name .. ":LeftButton", spell or name)
			end
		end
	end
	-- (3.0.9.26, mockup A151) each Totem Wheel's tile in the row under the bar: the wheel's own key action (Wheels 1-4
	-- their Bindings.xml actions, an added wheel a CLICK binding on its button), named by the wheel's name
	for _, t in ipairs(wheelRow and wheelRow.spOn and wheelRow.tiles or {}) do
		if t.spOn then
			add(t, t.spAction, t.spLabel)
			if byFrame[t] then byFrame[t].wheel = true end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Binding changes (every key touched is remembered for Cancel)
-- ---------------------------------------------------------------------------
local function remember(key)
	if changed[key] == nil then changed[key] = GetBindingAction(key) or "" end
end

local function clearAction(action)
	local keys = { GetBindingKey(action) }
	for _, key in ipairs(keys) do
		remember(key)
		SetBinding(key)
	end
end

local function bindKey(entry, key)
	local previous = GetBindingAction(key)
	clearAction(entry.action)          -- one key per button: the new key replaces the old
	remember(key)
	local ok
	if entry.action:find("^CLICK ") then
		local name, mouse = entry.action:match("^CLICK (.-):(.+)$")
		ok = SetBindingClick(key, name, mouse)
	else
		ok = SetBinding(key, entry.action)
	end
	if ok and previous and previous ~= "" and previous ~= entry.action then
		local was = GetBindingText and GetBindingText(previous, "BINDING_NAME_") or previous
		-- (3.0.9.26) an added Totem Wheel's CLICK action by the wheel's name
		local named = SP.KeyActionNames and SP.KeyActionNames[previous]
		if named then
			local okName, n = pcall(named)
			if okName and n then was = n end
		end
		-- (a wheel's tile opens its wheel: "does", as the wheels' key boxes say it)
		print("|cff0070ddShamanPower|r: " .. key .. " was " .. tostring(was) .. "; it now " .. (entry.wheel and "does" or "casts")
			.. " " .. entry.label .. ".")
	end
end

local function restore()
	for key, action in pairs(changed) do
		if action == "" then SetBinding(key) else SetBinding(key, action) end
	end
	wipe(changed)
end

-- ---------------------------------------------------------------------------
-- Overlays
-- ---------------------------------------------------------------------------
local function overlayFor(frame)
	local o = overlays[frame]
	if o then return o end
	o = CreateFrame("Frame", nil, UIParent)
	o:EnableMouse(false)   -- the button underneath keeps its hover (flyouts still open)
	o.bg = o:CreateTexture(nil, "OVERLAY")
	o.bg:SetAllPoints(o)
	o.edges = {}
	for i = 1, 4 do o.edges[i] = o:CreateTexture(nil, "OVERLAY", nil, 1) end
	o.edges[1]:SetPoint("TOPLEFT"); o.edges[1]:SetPoint("TOPRIGHT"); o.edges[1]:SetHeight(2)
	o.edges[2]:SetPoint("BOTTOMLEFT"); o.edges[2]:SetPoint("BOTTOMRIGHT"); o.edges[2]:SetHeight(2)
	o.edges[3]:SetPoint("TOPLEFT"); o.edges[3]:SetPoint("BOTTOMLEFT"); o.edges[3]:SetWidth(2)
	o.edges[4]:SetPoint("TOPRIGHT"); o.edges[4]:SetPoint("BOTTOMRIGHT"); o.edges[4]:SetWidth(2)
	o.key = o:CreateFontString(nil, "OVERLAY", nil, 2)
	SP:SetSPFont(o.key, "labels", 11, "OUTLINE")
	o.key:SetPoint("CENTER", o, "CENTER", 0, 0)
	o.key:SetTextColor(1, 1, 1)
	overlays[frame] = o
	return o
end

local function paintOverlay(e)
	local o = overlayFor(e.frame)
	local lit = (hovered == e)
	o.bg:SetColorTexture(SP:SPColor("accent", lit and 0.45 or 0.2))
	for _, t in ipairs(o.edges) do t:SetColorTexture(SP:SPColor("accent", lit and 1 or 0.55)) end
	o.key:SetText(shortKey((GetBindingKey(e.action))) or "")
end

local function refreshOverlays()
	for _, e in ipairs(entries) do
		local o = overlayFor(e.frame)
		if e.frame:IsVisible() then
			o:ClearAllPoints()
			o:SetAllPoints(e.frame)
			o:SetFrameStrata("TOOLTIP")
			if e.wheel then o:SetFrameLevel(e.frame:GetFrameLevel() + 2) end   -- (over its tile in the row, itself TOOLTIP)
			paintOverlay(e)
			o:Show()
		else
			o:Hide()
		end
	end
end

local function hideOverlays()
	for _, o in pairs(overlays) do o:Hide() end
end

-- ---------------------------------------------------------------------------
-- Hover and keys
-- ---------------------------------------------------------------------------
local function entryUnderMouse()
	local list = (GetMouseFoci and GetMouseFoci()) or { GetMouseFocus and GetMouseFocus() }
	for _, f in ipairs(list) do
		local depth = 0
		while f and depth < 6 do
			local e = byFrame[f]
			if e and f:IsVisible() then return e end
			f = f.GetParent and f:GetParent()
			depth = depth + 1
		end
	end
	return nil
end

local function setHoverLine()
	if hovered then
		local key = shortKey((GetBindingKey(hovered.action)))
		hoverLine:SetText(hovered.label .. (key and ("  |cffFFD100" .. key .. "|r") or "  |cff8a94a6(no key)|r"))
	else
		hoverLine:SetText("|cff8a94a6Hover a highlighted button|r")
	end
end

local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true, UNKNOWN = true }

-- the key with the modifiers held, in the game's order (ALT-CTRL-SHIFT-META-). (3.0.9.22, Suzy on Discord 11-30: a
-- Mac's Command key (META) was left out, so Cmd+1 bound plain 1)
local function chord(key)
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
		.. (IsMetaKeyDown and IsMetaKeyDown() and "META-" or "") .. key
end

local Leave   -- forward

local function onKey(_, key)
	if MODIFIER_KEYS[key] then return end
	if key == "ESCAPE" then
		if hovered then
			clearAction(hovered.action)
			refreshOverlays(); setHoverLine()
		else
			Leave(true)
		end
		return
	end
	if not hovered then return end
	bindKey(hovered, chord(key))
	refreshOverlays(); setHoverLine()
end

-- a controller button over a lit button: bound like a key (Shift / Ctrl / Alt too:
-- with the pad's trigger set to act as Shift, LT + A arrives as SHIFT-PAD1)
local function onPadButton(_, button)
	if not (hovered and type(button) == "string" and button:match("^PAD")) then return end
	bindKey(hovered, chord(button))
	refreshOverlays(); setHoverLine()
end

-- (3.0.9.20, pafcio on Discord 11-22: "binding for additional mouse buttons seems not working") a mouse's extra button
-- (Button4, Button5 ...) over a lit button: bound like a key (BUTTON4, SHIFT-BUTTON5 ...). Left, right and the middle
-- button are not keys here: they keep doing what they do on the bar (the middle one pops a button out)
local function onMouseButton(_, button)
	if not hovered or type(button) ~= "string" then return end
	local n = tonumber(button:match("^Button(%d+)$") or "")
	if not n or n < 4 then return end
	bindKey(hovered, chord("BUTTON" .. n))
	refreshOverlays(); setHoverLine()
end

-- ---------------------------------------------------------------------------
-- The mode
-- ---------------------------------------------------------------------------
-- Built whole, then published: if any part fails, nothing is left half made (the
-- next /sp bind starts over), so the key catcher never shows without its bar.
local function build()
	if capture then return end
	local cap = CreateFrame("Frame", "ShamanPowerKeybindCapture", UIParent)
	cap:SetAllPoints(UIParent)
	cap:SetFrameStrata("TOOLTIP")
	cap:EnableMouse(false)
	cap:Hide()
	cap:SetScript("OnKeyDown", onKey)
	if PAD_KEYS and cap.EnableGamePadButton then cap:SetScript("OnGamePadButtonDown", onPadButton) end
	-- (3.0.9.20) the mouse's extra buttons (onMouseButton): the catcher takes clicks but never the hover (the buttons
	-- under it keep theirs, flyouts still open) and passes each click on to what's under it. Its script first: a mouse
	-- script switches the frame's mouse on, so the two switches come after it
	if cap.SetMouseClickEnabled and cap.SetPropagateMouseClicks then
		cap:SetScript("OnMouseDown", onMouseButton)
		cap:SetMouseClickEnabled(true)
		if cap.SetMouseMotionEnabled then cap:SetMouseMotionEnabled(false) end
		cap:SetPropagateMouseClicks(true)
	end
	local acc = 0
	cap:SetScript("OnUpdate", function(_, elapsed)
		acc = acc + elapsed
		if acc < 0.05 then return end
		acc = 0
		local e = entryUnderMouse()
		if e ~= hovered then
			local old = hovered
			hovered = e
			if old then paintOverlay(old) end
			if e then paintOverlay(e) end
			setHoverLine()
		end
		-- flyouts open and close as the mouse moves: keep their highlights in step
		for _, en in ipairs(entries) do
			local o = overlays[en.frame]
			local vis = en.frame:IsVisible()
			if o and o:IsShown() ~= vis then refreshOverlays() break end
		end
	end)
	cap:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			SP.keybindReturnToConfig = nil   -- no settings window popping up as the fight starts
			Leave(false, "a fight started, so every key is back the way it was.")
		end
	end)

	-- The bar: Unlock UI's bar's sibling (ShamanPowerUnlock.lua): the settings window's
	-- soft edge, the four elements along its top, Fira Sans, and at its left the logo
	-- (static: no motion) beside the title; the words after them, Cancel and Done on
	-- the right as before. Without the brand file (an update the game has not loaded
	-- yet) there is no stripe and no logo.
	local bar = CreateFrame("Frame", "ShamanPowerKeybindBar", UIParent)
	bar:SetSize(620, 74)
	bar:SetPoint("TOP", UIParent, "TOP", 0, -40)
	bar:SetFrameStrata("TOOLTIP")
	bar:SetFrameLevel(50)
	bar:EnableMouse(true)
	bar:Hide()
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(bar)
	bg:SetColorTexture(SP:SPColor("windowBg", 0.95))
	SP:SPMakeBorder(bar, "border", 1.5)
	if SP.CreateElementStripe then
		local stripe = SP:CreateElementStripe(bar)
		stripe:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
		stripe:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
	end
	local x = 12
	if SP.CreateTotemGraphic then
		local logo = SP:CreateTotemGraphic(bar)
		logo:SetGraphicHeight(24)   -- Unlock UI's docked logo
		logo:SetPoint("LEFT", bar, "LEFT", x, 0)
		x = x + logo:GetWidth() + 8
	end
	local title = bar:CreateFontString(nil, "OVERLAY")
	title:SetFontObject(SP.SPDialogFonts.title)
	title:SetPoint("LEFT", bar, "LEFT", x, 0)
	title:SetText("Keybind Mode")
	x = x + math.ceil(title:GetStringWidth()) + 14
	-- the words: three lines of them, like before (the bar keeps its old size,
	-- never narrower than its old 620, so nothing new is covered at the top)
	local text = bar:CreateFontString(nil, "OVERLAY")
	text:SetFontObject(SP.SPDialogFonts.text)
	text:SetJustifyH("LEFT"); text:SetWordWrap(true)
	text:SetText("Hover a button and press a key" .. (PAD_KEYS and " or a controller button" or "")
		.. ". You can include Shift, Ctrl or Alt. Esc over a button clears its key."
		.. " Esc elsewhere saves your keys and closes Keybind Mode.")
	local textW = (text.GetUnboundedStringWidth and text:GetUnboundedStringWidth()) or text:GetStringWidth()
	bar:SetWidth(math.max(620, math.ceil(x + textW / 3 + 30 + 190)))
	text:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -10)
	text:SetPoint("RIGHT", bar, "RIGHT", -190, 0)
	local hover = bar:CreateFontString(nil, "OVERLAY")
	hover:SetFontObject(SP.SPDialogFonts.text)
	hover:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -6)
	hover:SetPoint("RIGHT", bar, "RIGHT", -190, 0)
	hover:SetJustifyH("LEFT"); hover:SetWordWrap(true)

	local done = SP:CreateSPButton(bar, "Done", 80, true)
	done:SetPoint("RIGHT", bar, "RIGHT", -12, 0)
	done:SetScript("OnClick", function() Leave(true) end)
	local cancel = SP:CreateSPButton(bar, "Cancel", 80, false)
	cancel:SetPoint("RIGHT", done, "LEFT", -8, 0)
	cancel:SetScript("OnClick", function() Leave(false) end)
	capture, topBar, topText, hoverLine = cap, bar, text, hover
end

local function fitBar()
	local h = 10 + topText:GetStringHeight() + 6 + hoverLine:GetStringHeight() + 12
	topBar:SetHeight(math.max(56, h))
end

-- (3.0.9.26, mockup A151, the owner's pick A) the TOTEM WHEELS row right under the bar, as wide as it, in its navy and
-- 1.5 px edge: a wheel is a hidden button that only shows while its key is held, so each wheel the player has (Wheels
-- 1-4 and any added with + Add a Wheel, in order) gets a tile here to point at: its first totem's icon (none yet: the
-- bar's empty-slot art), its name under it (wrapped, never cut). collect() makes each tile one more entry, so it lights,
-- binds, clears and restores exactly as any button. Made the first time the mode opens; no wheels (the Totem Wheel
-- module off or not loaded): no row. Shown and hidden with the bar.
local WHEEL_TILE, WHEEL_COL, WHEEL_PAD = 36, 66, 10
local function layoutWheelRow()
	local WH = SP.Wheels
	local on = WH and WH.Ids and WH.Action and WH.Name and WH.Cfg and true or false
	if on and WH.ModuleOn and not WH.ModuleOn() then on = false end
	if not on then
		if wheelRow then wheelRow.spOn = nil; wheelRow:Hide() end
		return
	end
	local row = wheelRow
	if not row then
		row = CreateFrame("Frame", "ShamanPowerKeybindWheels", UIParent)
		row:SetFrameStrata("TOOLTIP")
		row:SetFrameLevel(50)   -- (the bar's level)
		row:EnableMouse(true)
		row:Hide()
		local bg = row:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(row)
		bg:SetColorTexture(SP:SPColor("windowBg", 0.95))
		SP:SPMakeBorder(row, "border", 1.5)
		row.title = row:CreateFontString(nil, "OVERLAY")
		SP:SetSPFont(row.title, "labels", 10, "")
		row.title:SetTextColor(SP:SPColor("textDim"))
		row.title:SetText("TOTEM WHEELS")
		row.tiles = {}
		wheelRow = row
	end
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", topBar, "BOTTOMLEFT", 0, -4)
	row:SetPoint("TOPRIGHT", topBar, "BOTTOMRIGHT", 0, -4)
	local width = topBar:GetWidth()
	local x0 = 14 + math.ceil(row.title:GetStringWidth() or 0) + 16
	local x, y, lineH = x0, WHEEL_PAD, 0
	local ids = WH.Ids()
	local art = SP.FlyoutArrowArt
	for k, w in ipairs(ids) do
		local t = row.tiles[k]
		if not t then
			t = CreateFrame("Frame", nil, row)
			t:SetSize(WHEEL_TILE, WHEEL_TILE)
			t:EnableMouse(true)
			t:SetScript("OnMouseDown", function(_, button) onMouseButton(nil, button) end)   -- (a mouse's side buttons bind here too)
			t.icon = t:CreateTexture(nil, "ARTWORK")
			t.icon:SetAllPoints(t)
			t.name = row:CreateFontString(nil, "OVERLAY")
			SP:SetSPFont(t.name, "labels", 10, "")
			t.name:SetJustifyH("CENTER")
			t.name:SetWordWrap(true)
			if t.name.SetNonSpaceWrap then t.name:SetNonSpaceWrap(true) end   -- (a long word wraps too: never cut short)
			t.name:SetWidth(WHEEL_COL - 4)
			t.name:SetPoint("TOP", t, "BOTTOM", 0, -4)
			row.tiles[k] = t
		end
		local first = WH.Cfg(w).totems[1]
		if first and WH.KeyIcon then
			t.icon:SetTexture(WH.KeyIcon(first))
			t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		elseif art and art.empty then
			local c = art.empty[1]
			t.icon:SetTexture(art.texture)
			t.icon:SetTexCoord(c[1], c[2], c[3], c[4])
		end
		t.name:SetText(WH.Name(w))
		t.name:SetTextColor(SP:SPColor("text"))
		local nameH = math.ceil(t.name:GetStringHeight() or 0)
		local h = WHEEL_TILE + 4 + nameH
		-- the name is part of the tile: pointing at it lights the tile, as on the settings pages' icon rows
		local side = (WHEEL_COL - 4 - WHEEL_TILE) / 2
		if t.SetHitRectInsets then t:SetHitRectInsets(-side, -side, 0, -(4 + nameH)) end
		if x > x0 and x + WHEEL_COL > width - 12 then x, y, lineH = x0, y + lineH + 8, 0 end   -- (a new line of tiles)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", row, "TOPLEFT", x + (WHEEL_COL - WHEEL_TILE) / 2, -y)
		t.spAction, t.spLabel, t.spOn = WH.Action(w), WH.Name(w), true
		t:Show()
		t.name:Show()
		lineH = math.max(lineH, h)
		x = x + WHEEL_COL
	end
	for k = #ids + 1, #row.tiles do
		local t = row.tiles[k]
		t.spOn = nil
		t:Hide()
		t.name:Hide()
	end
	row.title:ClearAllPoints()
	row.title:SetPoint("LEFT", row, "TOPLEFT", 14, -(WHEEL_PAD + WHEEL_TILE / 2))
	row:SetHeight(y + lineH + WHEEL_PAD)
	row.spOn = true
end

-- Hide Out of Combat and Hide When No Totems really hide the totem bar, and the
-- mode is out of combat only: put back on screen what that rule hid (the same
-- pieces it shows) for the length of the mode, and keep the rule out of it
-- meanwhile (its 5 Hz check, a target change), or it hides the bar again
-- within a fifth of a second. On leaving, the rule decides again from scratch.
local barShown = false
local updateVisibility = SP.UpdateTotemBarVisibility
if updateVisibility then
	function SP:UpdateTotemBarVisibility(...)
		if ACTIVE then return end
		return updateVisibility(self, ...)
	end
end

local function showHiddenTotemBar()
	if not (SP.totemBarHidden and SP.autoButton and SP.opt) then return end
	if SP.UsingBlizzardTotemBar and SP:UsingBlizzardTotemBar() then return end
	if SP.TotemBarEnabled and not SP:TotemBarEnabled() then return end
	if SP.DisableUpdateSubsystem then SP:DisableUpdateSubsystem("totemVisibility") end   -- Leave turns it back on
	SP.totemBarHidden = false   -- what the rule says now; Grid and the Earth Shield button read it
	SP.autoButton:Show()
	for element = 1, 4 do
		local btn = SP.totemButtons and SP.totemButtons[element]
		if btn then btn:Show() end
	end
	local dropAll = _G["ShamanPowerAutoDropAll"]
	if dropAll and SP.opt.showDropAllButton ~= false then dropAll:Show() end
	local es = _G["ShamanPowerEarthShieldBtn"]
	if es and SP.HasEarthShield and SP:HasEarthShield() then es:Show() end
	-- Compact's Your Shield Line (a frame of its own, not a child of the bar), painted now: its
	-- update skips a hidden line
	local sh = _G["ShamanPowerCompactShieldBtn"]
	if sh and SP.CompactShieldLineActive and SP:CompactShieldLineActive() then
		sh:Show()
		if SP.UpdateCompactShield then SP:UpdateCompactShield() end
	end
	-- Grid draws its rows, their totem choices and the split hosts from that
	-- answer: lay them out again for a shown bar
	if SP.GridActive and SP:GridActive() and SP.RefreshGridStyle then SP:RefreshGridStyle() end
	barShown = true
end

function Leave(save, why)
	if not ACTIVE then return end
	ACTIVE = false
	if save then
		wipe(changed)
		SaveBindings(GetCurrentBindingSet())
	else
		restore()
	end
	hovered = nil
	capture:UnregisterEvent("PLAYER_REGEN_DISABLED")
	capture:EnableKeyboard(false)
	if PAD_KEYS and capture.EnableGamePadButton then capture:EnableGamePadButton(false) end
	capture:Hide()
	topBar:Hide()
	if wheelRow then wheelRow:Hide() end   -- (3.0.9.26: the Totem Wheels row)
	hideOverlays()
	-- a fight starting lands here before the lockdown, so the bar can still hide
	if barShown then
		barShown = false
		if SP.UpdateTotemBarVisibility then SP:UpdateTotemBarVisibility(true) end
	end
	-- a bar not in use here (Use When Solo / In a Party off) that a layout brought up while the mode was open
	if SP.TotemBarInUse and not SP:TotemBarInUse() and SP.SetTotemBarFramesShown then SP:SetTotemBarFramesShown(false) end
	if why then print("|cff0070ddShamanPower|r: Keybind Mode closed - " .. why) end
	-- the addon's override clicks and key labels follow the new bindings
	if SP.SetupKeybindings then SP:SetupKeybindings() end
	if SP.QueueKeybindTextRefresh then SP:QueueKeybindTextRefresh() end
	if SP.keybindReturnToConfig then
		SP.keybindReturnToConfig = nil
		-- the same page, tab and scroll it was hidden on (ShamanPowerUnlock.lua)
		if SP.ReopenSettingsWindow then
			SP:ReopenSettingsWindow()
		else
			local cfg = rawget(_G, "ShamanPowerConfig")
			if cfg and cfg.Open then pcall(cfg.Open, cfg) end
		end
	end
end

function SP:KeybindModeActive() return ACTIVE end

function SP:SetKeybindMode(on)
	if not on then Leave(true) return end
	if ACTIVE then return end
	if not isShaman() then print("|cff0070ddShamanPower|r: Keybind Mode is for shamans' totem and cooldown buttons.") return end
	if InCombatLockdown() then print("|cff0070ddShamanPower|r: Leave combat before opening Keybind Mode.") return end
	build()
	layoutWheelRow()   -- (3.0.9.26: its tiles are entries too; shown with the bar, below)
	collect()
	if #entries == 0 then print("|cff0070ddShamanPower|r: No ShamanPower buttons are available for keybinds. Is the Totem Bar shown?") return end
	ACTIVE = true
	wipe(changed)
	hovered = nil
	-- our own windows would sit on top of the buttons
	local cfg = _G["ShamanPowerConfigUIFrame"]
	if cfg and cfg:IsShown() then cfg:Hide(); SP.keybindReturnToConfig = true end
	showHiddenTotemBar()
	capture:RegisterEvent("PLAYER_REGEN_DISABLED")
	capture:Show()
	capture:EnableKeyboard(true)
	capture:SetPropagateKeyboardInput(false)
	if PAD_KEYS and capture.EnableGamePadButton then capture:EnableGamePadButton(true) end
	topBar:Show()
	if wheelRow and wheelRow.spOn then wheelRow:Show() end
	setHoverLine()
	fitBar()
	refreshOverlays()
end

function SP:ToggleKeybindMode() self:SetKeybindMode(not ACTIVE) end

-- (3.0.9.26) the wheels changed while the mode is open (a wheel added, deleted or renamed in settings, another
-- profile; ShamanPower_TotemWheel's WH.Changed calls this): the row and its entries made again, so a deleted wheel's
-- tile is gone and can never bind a key to a wheel that no longer exists
function SP:KeybindModeWheelsChanged()
	if not ACTIVE then return end
	-- a key that was on a wheel that's gone now: Cancel leaves it unbound (never back on a dead wheel, which the next
	-- + Add a Wheel would take over with its id)
	local WH = SP.Wheels
	if WH and WH.Ids then
		local live = {}
		for _, w in ipairs(WH.Ids()) do live["CLICK ShamanPowerWheel" .. w .. ":LeftButton"] = true end
		for key, action in pairs(changed) do
			if type(action) == "string" and action:match("^CLICK ShamanPowerWheel%d+:") and not live[action] then
				changed[key] = ""
			end
		end
	end
	layoutWheelRow()
	if wheelRow then wheelRow:SetShown(wheelRow.spOn and true or false) end
	collect()
	if hovered then hovered = byFrame[hovered.frame] end   -- (the same button's new entry; a tile gone: none)
	hideOverlays()
	refreshOverlays()
	setHoverLine()
end

-- ---------------------------------------------------------------------------
-- (3.0.9.20, the owner: "sounds awful to make a player go out of my settings to do that one bind", then "cant you just
-- make a fucking box the player can press into to set the key?", WoW's own Key Bindings as the look, one box) one
-- binding action's key from a key box on a settings row (General > Keybinds: Drop Moused-Over Totem; the box is
-- ShamanPower_Config Widgets.lua KeyBox). Click the box; the next key (Shift / Ctrl / Alt too) or controller button
-- binds it as Keybind Mode does (one key: it replaces the action's old keys) and saves. A mouse side button binds when
-- it's clicked on the box (the catcher never takes the mouse). Escape stops and leaves the key as it was; a right-click
-- on the box clears it. WoW's own Key Bindings window still sets it too. Out of combat only: a fight starting stops it,
-- and the box stops it whenever it goes away, so the keyboard is never left held.
-- ---------------------------------------------------------------------------
local asker, asking   -- the key catcher (made on first use); { action, done } while it waits for a key

local function stopAsking(bound)
	local a = asking
	asking = nil
	if asker then
		asker:UnregisterEvent("PLAYER_REGEN_DISABLED")
		if not InCombatLockdown() then
			asker:EnableKeyboard(false)
			if PAD_KEYS and asker.EnableGamePadButton then asker:EnableGamePadButton(false) end
		end
		asker:Hide()
	end
	if a and a.done then pcall(a.done, bound and true or false) end
end

local function settingsChanged()
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end

local function withMods(key) return chord(key) end

-- (3.0.9.26) a CLICK action's name for the chat line (an added Totem Wheel's: its own name); others: WoW's own
SP.KeyActionNames = SP.KeyActionNames or {}
local function actionName(action)
	local named = SP.KeyActionNames[action]
	if named then
		local ok, n = pcall(named)
		if ok and n then return n end
	end
	return _G["BINDING_NAME_" .. action] or action
end

-- one key for the action (as in Keybind Mode): the new key, then its old keys let go; saved. (3.0.9.26) A CLICK
-- action ("CLICK <button>:<mouse button>", an added Totem Wheel) binds as Keybind Mode's flyout keys do
function SP:BindActionKey(action, key)
	if InCombatLockdown() or type(action) ~= "string" or type(key) ~= "string" then return false end
	local old = { GetBindingKey(action) }
	local previous = GetBindingAction(key)
	local ok
	local clickName, clickMouse = action:match("^CLICK (.-):(.+)$")
	if clickName then ok = SetBindingClick(key, clickName, clickMouse) else ok = SetBinding(key, action) end
	if not ok then return false end
	for _, k in ipairs(old) do
		if k ~= key then SetBinding(k) end
	end
	SaveBindings(GetCurrentBindingSet())
	if previous and previous ~= "" and previous ~= action then
		local was = SP.KeyActionNames[previous] and actionName(previous)
			or (GetBindingText and GetBindingText(previous, "BINDING_NAME_")) or previous
		print("|cff0070ddShamanPower|r: " .. key .. " was " .. tostring(was) .. "; it now does "
			.. tostring(actionName(action)) .. ".")
	end
	settingsChanged()
	return true
end

-- the action's keys taken off; saved
function SP:ClearActionKeys(action)
	if InCombatLockdown() or type(action) ~= "string" then return false end
	local had = false
	for _, k in ipairs({ GetBindingKey(action) }) do SetBinding(k); had = true end
	if had then SaveBindings(GetCurrentBindingSet()) end
	settingsChanged()
	return had
end

local function askBind(key)
	local a = asking
	if not a then return end
	stopAsking(SP:BindActionKey(a.action, key))
end

local function askKey(_, key)
	if not asking or MODIFIER_KEYS[key] then return end
	if key == "ESCAPE" then stopAsking(false) return end
	askBind(withMods(key))
end

local function askPad(_, button)
	if asking and type(button) == "string" and button:match("^PAD") then askBind(withMods(button)) end
end

-- a mouse button clicked on the key box while it waits: its side buttons (Button4 and up) bind; left, right and
-- middle never do. True when it bound.
function SP:KeyCaptureMouse(button)
	if not asking or type(button) ~= "string" then return false end
	local n = tonumber(button:match("^Button(%d+)$") or "")
	if n and n >= 4 then askBind(withMods("BUTTON" .. n)) return true end
	return false
end

-- the action waiting for a key (nil: none)
function SP:KeyCaptureAction() return asking and asking.action or nil end

-- stop waiting (the key stays as it was)
function SP:KeyCaptureStop() if asking then stopAsking(false) end end

-- wait for the action's key; done(bound) when it ends: a key bound (true), or stopped (false)
function SP:KeyCaptureStart(action, done)
	if InCombatLockdown() then print("|cff0070ddShamanPower|r: Leave combat before setting a key.") return false end
	if type(action) ~= "string" then return false end
	if asking then stopAsking(false) end
	if not asker then
		asker = CreateFrame("Frame", "ShamanPowerKeyAsk", UIParent)
		asker:SetAllPoints(UIParent)
		asker:SetFrameStrata("TOOLTIP")
		asker:EnableMouse(false)
		asker:Hide()
		asker:SetScript("OnKeyDown", askKey)
		if PAD_KEYS and asker.EnableGamePadButton then asker:SetScript("OnGamePadButtonDown", askPad) end
		asker:SetScript("OnEvent", function() stopAsking(false) end)   -- (a fight starting: before the lockdown)
	end
	asking = { action = action, done = done }
	-- a typing box with the focus (the settings search) would take the key first
	local typing = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
	if typing and typing.ClearFocus then typing:ClearFocus() end
	asker:RegisterEvent("PLAYER_REGEN_DISABLED")
	asker:Show()
	asker:EnableKeyboard(true)
	asker:SetPropagateKeyboardInput(false)
	if PAD_KEYS and asker.EnableGamePadButton then asker:EnableGamePadButton(true) end
	return true
end

-- Flyout totems bound here have CLICK bindings: the core's key text shows them
-- (ButtonKeybindText, UpdateFlyoutKeybindText), in the order Keybind Shown picks.

SLASH_SPBIND1 = "/spbind"
SlashCmdList["SPBIND"] = function() SP:ToggleKeybindMode() end

-- General > Main: the button (next to Unlock UI)
do
	local settings = SP.options and SP.options.args and SP.options.args.settings
	local main = settings and settings.args and settings.args.settings_show
	if main and main.args then
		main.args.keybind_mode = {
			order = 0.25,
			type = "execute",
			name = "Keybind Mode (hover and press a key)",
			desc = "Set keys for the Totem Bar, Drop All, Cooldown Bar, flyout totems and Totem Wheels. Hover a highlighted button and press a key, with Shift, Ctrl or Alt if wanted. Escape over a button clears its key. Done saves; Cancel restores your previous keys. Out of combat only. Also: /sp bind",
			hidden = function() return not isShaman() end,
			func = function() SP:SetKeybindMode(true) end,
		}
	end
end

-- General > Keybinds: the same button first, above "Show Keybinds on Buttons",
-- where players look for anything about keys
do
	local vis = SP.options and SP.options.args and SP.options.args.settings
		and SP.options.args.settings.args.settings_keybinds
	if vis and vis.args then
		vis.args.keybind_mode = {
			order = 0.5,
			type = "execute",
			name = "Keybind Mode (hover and press a key)",
			desc = "Hide settings so you can set your keybinds. Hover a highlighted button and press a key. Done saves; Cancel restores your previous keys. Both return to settings. Also: /sp bind",
			hidden = function() return not isShaman() end,
			func = function() SP:SetKeybindMode(true) end,
		}
		-- (3.0.9.20) Drop Moused-Over Totem: its line is drawn as a key box (ShamanPower_Config Widgets.lua KeyBox), as in
		-- WoW's Key Bindings; the line's own text stays for the settings search
		if vis.args.flyout_hover_key then
			SP.OptionCustomRow = SP.OptionCustomRow or {}
			SP.OptionCustomRow[vis.args.flyout_hover_key] = "keybox_flyout_hover"
		end
		-- (3.0.9.24, #24) Rebind Middle-Click Pop-Out: the same key box
		if vis.args.popout_hover_key then
			SP.OptionCustomRow = SP.OptionCustomRow or {}
			SP.OptionCustomRow[vis.args.popout_hover_key] = "keybox_popout"
		end
		-- (3.0.9.24, #42) each Totem Wheel's key: the same key box
		for w = 1, 4 do
			local row = vis.args["wheel_key_" .. w]
			if row then
				SP.OptionCustomRow = SP.OptionCustomRow or {}
				SP.OptionCustomRow[row] = "keybox_wheel" .. w
			end
		end
	end
end
