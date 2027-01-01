-- ShamanPower_Config :: ReadyIcons
-- Ready Reminders' settings page (D40, 2026-10-02): the Spells row and, for players
-- updating, the "settings moved" notice. The Spells row shows every Ready Reminder
-- spell this game version has, learned or not (not learned: dark), in the list's
-- order, as 36 px spell icons on thin plates. A hidden one is gray and dim; a small
-- accentHi corner marks an icon with settings of its own. Left-click: show or hide
-- it. Right-click: EVERY setting of that spell, in ns.ContextMenu, in the order every
-- icon menu shares (3.0.9, G's menu review): the icon itself (Hide / Show), when it
-- shows, how it looks (Appearance, While On Cooldown, its buff), what it does at its
-- moments (When Ready, When The Cooldown Resets, Out of Range, Sound), where it sits
-- (On Row), Copy / Paste / Reset, then its tests; sliders in the rows (D41 A), each
-- group ending in Copy <Group> To All Icons. An icon that
-- never set a value uses the saved default (the old page's value), so nothing on
-- screen changed on the update; Reset This Icon goes back to those.
--
-- SP:ReadyReminderOpenIconMenu(key): the settings window on the Ready Reminders
-- page, with that icon's menu open once the row is drawn (right-click an icon on
-- screen while Move the Icons is on, or a Ready Reminder box in Unlock UI). The menu hangs from the icon, so
-- it moves with the window.
local _, ns = ...
local Core = ns.Core
local SP = ShamanPower
if not (Core and SP and ns.IconRow) then return end

local floor, max, ceil = math.floor, math.max, math.ceil

local ICON         = 36    -- the spell icon
local PLATE        = 40    -- its plate, 2 px round it
local PITCH        = 44    -- plate to plate: 4 px apart
local PAD_X        = 12    -- the settings rows' inner padding (plus a card's inset: Widgets.CARD_INSET)
local PAD_TOP      = 10
local CAPTION_GAP  = 10
local PAD_BOTTOM   = 12
local ROW_GAP      = 6     -- the settings rows' gap (Widgets.ROW_GAP)
local CORNER       = 11
local HIDDEN_SHADE = 0.5   -- a hidden icon: gray and half as bright
-- (the words that say what to do in the settings' blue, so a player sees them first)
local CAPTION = "|cff3FA9F5CLICK|r a spell to show or hide it. |cff3FA9F5RIGHT-CLICK|r it for its settings. |cff3FA9F5Dark|r spells aren't learned yet."
local NOT_LEARNED_SHADE = 0.3   -- a spell not learned yet: gray and dark

local Row        -- the Spells row: the shared icon row (ns.IconRow), made at the end of this file
local Unplaced   -- Rows placement: the spells on no row, a row of their own under it

-- 3.0.9 picture hints (IconScreen.lua, sheet A30): `pic` on a menu row or a choice says what the
-- icon looks like with it, `words` is a card's one line; the right-click menu ignores both. The
-- kinds that never change are these shared tables; one with the icon's own color or picture is
-- built with the menu (Pic.Color, Pic.Glow, Pic.Icon, Pic.Spell, Pic.With: below Opt).
local Pic = {
	NONE = { kind = "none" }, PLAIN = { kind = "plain" }, HIDDEN = { kind = "hidden" }, GRAY = { kind = "gray" },
	FADED = { kind = "faded" }, SOUND = { kind = "sound" }, FLASH = { kind = "flash" }, PULSE = { kind = "pulse" },
	SIZE = { kind = "size" }, OPACITY = { kind = "opacity" }, EDGE = { kind = "edge" }, BAR = { kind = "bar" },
	TINT = { kind = "tint" },
	SWEEP = { kind = "sweep", frac = 0.6, text = "4" },         -- the cooldown sweep with its countdown
	SWEEP_ONLY = { kind = "sweep", frac = 0.75, text = "9" },   -- (another moment of it, beside SWEEP)
	NUMBER = { kind = "number", text = "4" },                    -- the countdown text
	RESET_WORD = { kind = "word", text = "RESET" },
}

-- ---------------------------------------------------------------------------
-- Labels
-- ---------------------------------------------------------------------------
local SHOW_CHOICES = {
	{ "ready", "Only When Ready" }, { "cooldown", "Only While On Cooldown" },
	{ "always_bright", "Always" }, { "always", "Always (Dim on Cooldown)" },
}
-- (3.0.9.20) Only When Ready: Show Early, seconds before it's ready (a list: picking one brings in While On Cooldown at once)
local EARLY_CHOICES = { { 0, "Off" }, { 1, "1 sec" }, { 2, "2 sec" }, { 3, "3 sec" }, { 4, "4 sec" }, { 5, "5 sec" }, { 10, "10 sec" } }
local EFFECT_CHOICES = { { "glow", "Glow" }, { "pulse", "Pulse" }, { "both", "Glow + Pulse" }, { "none", "None" } }
-- (3.0.9.2, A55) Maelstrom Weapon: its stacks' look, when it shows, its time left
local STACK_LOOKS = { { "number", "Icon + Stack Number" }, { "bar", "Charge Bar" }, { "baronly", "Charge Bar Only" },
	{ "numberonly", "Number Only" },   -- (3.0.9.14, a player's ask: the count alone, no icon or bar)
	{ "wings", "Wings" }, { "fill", "Fill" }, { "iconfill", "Fill The Icon" }, { "storm", "Storm Glow" } }
local STACK_SHOWS = { { "stacks", "While You Have Stacks" }, { "five", "Only At 5 Stacks" }, { "always", "Always (0 Too, Dimmed)" } }
local STACK_LEFTS = { { "off", "Off" }, { "number", "Number" }, { "drain", "Drain" } }
local SWEEP_CHOICES = {
	{ "radial", "Clock Sweep", nil, Pic.SWEEP },
	{ "vertical", "Color Fills In", nil, Pic.NONE },   -- (the sweep picture is the radial one)
	{ "none", "None", nil, Pic.PLAIN },
}
local SWEEP_DIRECTION_CHOICES = { { "top", "From The Top" }, { "bottom", "From The Bottom" } }
local BAR_CHOICES = { { "none", "None" }, { "below", "Below The Icon" }, { "above", "Above The Icon" } }
local TEXTPOS_CHOICES = { { "center", "Center" }, { "top", "Top" }, { "bottom", "Bottom" }, { "below", "Below The Icon" }, { "above", "Above The Icon" } }
local RANGE_CHOICES = { { "red", "Red Tint" }, { "gray", "Gray" }, { "dim", "Dim" } }
local ANIM_CHOICES = { { "grow", "Grow and Fade" }, { "pop", "Pop" }, { "fade", "Fade Only" } }
local SHOCK_CHOICES = { { "cycle", "Switch Between Shocks" }, { "split", "All Three in One Icon" }, { "one", "One Shock" } }
local PICK_CHOICES = {
	{ "earthshock", SPCompat.SpellLabel(8042, "Earth Shock") },
	{ "flameshock", SPCompat.SpellLabel(8050, "Flame Shock") },
	{ "frostshock", SPCompat.SpellLabel(8056, "Frost Shock") },
}

local function OnOff(v) if v then return "On" end return "Off" end
local function LabelOf(list, v)
	for _, c in ipairs(list) do if c[1] == v then return c[2] end end
	return list[1][2]
end
local function Color3(c, dr, dg, db)
	if type(c) == "table" then return c.r or c[1] or dr, c.g or c[2] or dg, c.b or c[3] or db end
	return dr, dg, db
end
local function Secs(v, zero)
	v = tonumber(v) or 0
	if v <= 0 and zero then return zero end
	if v == math.floor(v) then return string.format("%d sec", v) end
	return string.format("%.1f sec", v)
end

-- what the icon uses now (its own value, else the saved default)
local function Opt(key, opt) return SP:ReadyReminderIconOpt(key, opt) end
-- (3.0.9.2) Maelstrom Weapon in Wings or Fill: three icons wide, on a spot of its own
local function Wide(entry) return entry ~= nil and entry.stacks ~= nil and SP.ReadyStacks ~= nil and SP.ReadyStacks.Wide(entry) end

-- ---------------------------------------------------------------------------
-- The icons
-- ---------------------------------------------------------------------------
local texOut = {}   -- reused: the textures of the icon being painted

-- (3.0.9) the picture hints that carry the icon's own values
-- a color as the swatch reads it: plain numbers from the icon's setting, nothing allocated
function Pic.Color(key, opt, dr, dg, db)
	return function() return Color3(Opt(key, opt), dr, dg, db) end
end
-- the icon's own glow shape (an icon that never picked one shows Appearance > Themes' Glow Shape)
function Pic.Shape(key) return Opt(key, "glowShape") or (SP.opt and SP.opt.glowShape) or "default" end
-- the icon's glow: its own shape (or the one given) in its Glow Color; pulse: with its pulse (Glow + Pulse)
function Pic.Glow(key, shape, pulse)
	local p = { kind = "glow", shape = shape or Pic.Shape(key), color = Pic.Color(key, "glowColor", 0.3, 0.8, 1.0) }
	if pulse then p.pulse = true end
	return p
end
-- the icon when ready, as its Ready Effect draws it (a glow, a pulse, both, or nothing)
function Pic.Ready(key)
	local fx = Opt(key, "readyEffect") or "glow"
	if fx == "none" then return Pic.PLAIN end
	if fx == "pulse" then return Pic.PULSE end
	return Pic.Glow(key, nil, fx == "both")
end
-- a spell's icon by its Ready Reminder key (this client's spell ID, as the Spells row draws it)
function Pic.Icon(key)
	local n = SP:ReadyReminderIconTextures(key, texOut)
	if n > 0 then return texOut[1] end
	return nil
end
-- a spell's own icon by ID (the buff's picture, the one the engine puts on its button; SPCompat
-- gives WoW: Forever this global)
function Pic.Spell(id)
	if not id then return nil end
	return GetSpellTexture(id)
end
-- the list with each value's picture in its 4th field (ChoiceRow copies it to the choice)
function Pic.With(list, pics)
	local out = {}
	for i, c in ipairs(list) do out[i] = { c[1], c[2], c[3], pics[c[1]] } end
	return out
end

local function TooltipBody(entry)
	if not SP.ReadyReminderKnown(entry) then return "You haven't learned this yet. You can still set it up." end
	if SP:ReadyReminderHasOwn(entry.key) then return "It has settings of its own (right-click to see them)." end
	return "It uses the default settings (right-click to change them)."
end

-- every spell this game version has, in the page's order (learned or not)
local ordered = {}
local function Ordered()
	if SP.ReadyOrderedSpells then return SP:ReadyOrderedSpells(ordered) end
	wipe(ordered)
	for _, entry in ipairs(SP.ReadyReminderSpells) do ordered[#ordered + 1] = entry end
	return ordered
end
local function Known(out)
	wipe(out)
	for _, entry in ipairs(Ordered()) do
		if SP.ReadyReminderUsable(entry) then out[#out + 1] = entry end
	end
	return out
end

-- ---------------------------------------------------------------------------
-- The menu (D40): every setting of the spell, grouped
-- ---------------------------------------------------------------------------
-- a choice: saved as the icon's own, the menu stays open and is drawn again
local function Set(key, opt, value)
	SP:ReadyReminderSetIconOpt(key, opt, value)
	Row:Changed(true)
	return true
end
-- a slider's value: only saved (the icons and the open menu are drawn again by the
-- settings watcher, the preview follows); never a redraw of the page under a drag
local function SliderSet(key, opt, value)
	SP:ReadyReminderSetIconOpt(key, opt, value)
	Row:Repaint()
	local cfg = _G.ShamanPowerConfig
	if cfg and cfg.PreviewChanged then cfg:PreviewChanged() end
end

local function FirstTexture(entry)
	local n = SP:ReadyReminderIconTextures(entry.key, texOut)
	return n > 0 and texOut[1] or nil
end

-- 3.0.9: `pic` is a row's picture hint for the icon's own screen (IconScreen.lua), as on
-- ns.IconRow.Menu: a choice's is its list entry's 4th field, the row's the fallback; on an
-- On / Off row it is the ON picture, on a slider or a color row the live one; a group's
-- `words` is its card's line. The menus ignore them.
local function ChoiceRow(key, text, opt, list, fallback, pic)
	return {
		text = text, pic = pic,
		value = function() return LabelOf(list, Opt(key, opt) or fallback), false end,
		sub = function()
			local cur = Opt(key, opt) or fallback
			local items = {}
			for _, c in ipairs(list) do
				local v = c[1]
				items[#items + 1] = { text = c[2], selected = cur == v, pic = c[4],
					onClick = function() return Set(key, opt, v) end }
			end
			return items
		end,
	}
end
-- on / off: onByDefault = what an unset value means (Countdown Text and Gray Out are on)
local function OnOffRow(key, text, opt, onByDefault, pic)
	local function cur()
		local v = Opt(key, opt)
		if onByDefault then return v ~= false end
		return v == true
	end
	return {
		text = text, pic = pic,
		value = function() return OnOff(cur()), false end,
		sub = function()
			local on = cur()
			return {
				{ text = "On", selected = on, onClick = function() return Set(key, opt, true) end },
				{ text = "Off", selected = not on, onClick = function() return Set(key, opt, false) end },
			}
		end,
	}
end
-- (3.0.9.17, A116) Shield: Show is Only When Missing (as it was built, the default) or Always (the icon stays, its
-- charges on it: Show Charge Count, Count Position and Show Charge Bar come in under it)
local SHIELD_SHOWS = { { "missing", "Only When Missing" }, { "always", "Always" } }
local SHIELD_COUNT_POS = { { "corner", "Bottom Right" }, { "center", "Center" } }
local function ShieldShowRow(key)
	local row = ChoiceRow(key, "Show", "shieldShow", SHIELD_SHOWS, "missing")
	row.words = "when your shield's icon is on screen"
	row.tip = "Only When Missing: Shield shows while neither Lightning Shield nor Water Shield is on you and hides while one is."
		.. " Always: it stays on screen, with your shield's charges on it while one is on you. Its icon is the shield you had on last."
		.. ((SPCompat and SPCompat.FOREVER) and "\n\nIn a fight it shows the moment your shield is gone once ShamanPower's Cooldown Manager setup is done (Shield Charges > Set Up The Cooldown Manager). Without it, it shows when the fight ends." or "")
	return row
end
local function SliderRow(key, text, opt, lo, hi, step, fallback, format, isPercent, pic)
	return {
		text = text, pic = pic,
		slider = {
			min = lo, max = hi, step = step, isPercent = isPercent,
			get = function() return tonumber(Opt(key, opt)) or fallback end,
			set = function(v) SliderSet(key, opt, v) end,
			format = format,
		},
	}
end
-- (a click on the row opens the picker: no "Pick Color..." level in between)
local function ColorRow(key, entry, text, opt, dr, dg, db, pic)
	return {
		text = text, pic = pic,
		swatch = { Color3(Opt(key, opt), dr, dg, db) },
		onClick = function()
			if not SP.OpenColorPicker then return false end
			local before = SP:ReadyReminderOwnOpt(key, opt)
			local r, g, b = Color3(Opt(key, opt), dr, dg, db)
			SP:OpenColorPicker({
				r = r, g = g, b = b, hasAlpha = false, title = entry.name .. " " .. text,
				onChange = function(nr, ng, nb)
					SP:ReadyReminderSetIconOpt(key, opt, { r = nr, g = ng, b = nb })
					Row:Changed(false)
				end,
				-- Cancel: exactly as it was
				onCancel = function()
					SP:ReadyReminderSetIconOpt(key, opt, before)
					Row:Changed(false)
				end,
			})
			return false   -- the menu closes; the color picker is open
		end,
	}
end
-- a setting shared beyond this icon (it is also on Appearance > Themes): `scope` says how far it
-- reaches, in the label
local function SharedRow(text, values, getter, setter, scope)
	return {
		text = text .. " (" .. (scope or "All Icons") .. ")",
		value = function()
			local map = values()
			return (map and map[getter()]) or tostring(getter() or ""), false
		end,
		sub = function()
			local map, order = values()
			local cur = getter()
			local items = {}
			for _, k in ipairs(order or {}) do
				items[#items + 1] = { text = map[k], selected = cur == k, onClick = function()
					setter(k)
					if SP.UpdateAllReadyReminderAppearance then SP:UpdateAllReadyReminderAppearance() end
					Row:Changed(true)
					return true
				end }
			end
			return items
		end,
	}
end
-- the last line of a group: these settings of this spell on every other spell
local COPY_NAMES = { ["When Ready"] = "Ready Effects", ["At 5 Stacks"] = "Ready Effects", ["While Holding"] = "Weapon Effects", ["When It's Gone"] = "Missing Imbue Effects",
	["While On Cooldown"] = "Cooldown Appearance", ["When Out of Mana"] = "Out of Mana Effects",
	["When It Runs Out"] = "Ready Effects", ["While It's Not Down"] = "Cooldown Appearance" }   -- (3.0.9.26: a totem's, the same settings)
local function CopyGroupRow(key, group, opts)
	return { text = "Copy " .. (COPY_NAMES[group] or group) .. " To All Icons", onClick = function()
		SP:ReadyReminderCopyGroup(key, opts)
		Row:Changed(true)
		return true
	end }
end
local function Group(text, rows, words)
	return { text = text, words = words, sub = function() return rows() end }
end
-- (3.0.9.2) a group's settings onto one icon you pick (Copy <Group> To...), and onto the other
-- icons on this icon's row (Rows placement: Copy <Group> To This Row), as Copy Settings To... and
-- Copy Settings To This Row do with all of an icon's settings
local function CopyGroupPickRows(key, group, opts)
	local name = COPY_NAMES[group] or group
	local items, rows = {}, {}
	for _, e in ipairs(Ordered()) do
		if e.key ~= key and SP.ReadyReminderUsable(e) then
			items[#items + 1] = { text = e.name, icon = FirstTexture(e),
				onClick = function() SP:ReadyReminderCopyGroup(key, opts, { e.key }); Row:Changed(true) end }
		end
	end
	rows[#rows + 1] = { text = "Copy " .. name .. " To...", disabled = #items == 0, subMaxHeight = 420,
		words = "this icon's " .. name:lower() .. " on an icon you pick", sub = function() return items end }
	if SP.ReadyRowsOn and SP:ReadyRowsOn() then
		local ri = SP:ReadyRowOf(key)
		local r = ri and SP:ReadyRows()[ri]
		local rowName = r and (r.name or ("Row " .. ri)) or nil
		local mates = {}
		if r then
			local usable = {}
			for _, e in ipairs(Ordered()) do if SP.ReadyReminderUsable(e) then usable[e.key] = true end end
			for _, k in ipairs(r.spells) do if k ~= key and usable[k] then mates[#mates + 1] = k end end
		end
		rows[#rows + 1] = { text = "Copy " .. name .. " To This Row", disabled = #mates == 0,
			value = function() return rowName or "Not On A Row", false end,
			tip = rowName and ("Puts this icon's " .. name:lower() .. " on every other icon on " .. rowName .. ".")
				or "This icon is on no row. Put it on one (On Row, in this icon's menu) and this copies to that row.",
			onClick = function() SP:ReadyReminderCopyGroup(key, opts, mates); Row:Changed(true); return true end }
	end
	return rows
end

local LOOK_KEYS = { "iconSize", "opacity", "iconShape", "hideBackground", "darkEdge", "hideBorder", "borderColor", "showNames",
	"glowColor", "glowShape", "glowThick", "showKeybind", "keySize", "keyColor" }   -- (showKeybind, keySize, keyColor: 3.0.9.24)
local READY_KEYS = { "readyEffect", "glowCombatOnly", "wsGlow", "glowFor" }   -- (glowFor: 3.0.9.24)
local COOL_KEYS = { "dimOpacity", "desaturate", "sweepStyle", "sweepDirection", "barStyle", "barHeight", "barColor", "showCountdown",
	"textPosition", "textSize", "countdownUnder" }
local RANGE_KEYS = { "outOfRange", "rangeLook", "rangeColor" }
local SOUND_KEYS = { "soundOnReady", "soundName", "soundVolume" }
local FADE_KEYS = { "fadeInsteadOfHide", "fadeOpacity" }

local function AppearanceRows(key, entry)
	local t = {
		SliderRow(key, "Size", "iconSize", 24, 96, 2, 48, nil, nil, Pic.SIZE),
		SliderRow(key, "Opacity", "opacity", 0.2, 1, 0.05, 1, nil, true, Pic.OPACITY),
	}
	-- (3.0.9.2) Wings and Fill: Blizzard's picture alone, no icon, backing or border to set
	-- (3.0.9.14) Number Only: the count alone, no icon, backing or border either
	local numOnly = entry ~= nil and entry.stacks ~= nil and Opt(key, "stackLook") == "numberonly"
	local wide = Wide(entry) or numOnly
	if wide then
		local barOnly = Opt(key, "stackLook") == "baronly"
		t[#t + 1] = { text = (numOnly and "Number Only has no icon, background or border")
				or (barOnly and "Charge Bar Only has no icon, background or border") or "Wings and Fill have no icon, background or border", disabled = true,
			tip = numOnly and "This look is the stack count alone. Size sets how big the number is; Opacity still applies."
				or barOnly and "This look is the five-part bar alone. Size sets its width; its height is under Stacks > Bar Height."
				or "These looks are Blizzard's own Maelstrom picture alone. Size and Opacity still apply; pick another Look for the icon's settings." }
	end
	-- Icon Shape (3.0.9): this icon's own (a circle Earth Shock beside a square Stormstrike), else
	-- the shape every icon shares (Appearance > Themes); the first choice puts it back on the shared one
	if SP.IconShapeValues and SP.IconShapeOf and not wide then
		local function plain(label) return (label or ""):gsub(" %(default%)$", "") end
		t[#t + 1] = {
			text = "Icon Shape", pic = Pic.NONE,
			value = function()
				local map = SP:IconShapeValues()
				local own = SP:ReadyReminderOwnOpt(key, "iconShape")
				if own then return plain(map[own]) or tostring(own), true end
				return plain(map[SP:IconShapeOf("ready") or "default"]) .. " (all icons)", false
			end,
			tip = "This icon's shape: Square, Flat (the picture's own border removed), Rounded or Circle. Use Shared Shape: the shape every icon shares, set on Appearance > Themes.",
			sub = function()
				local map, order = SP:IconShapeValues()
				local own = SP:ReadyReminderOwnOpt(key, "iconShape")
				local shared = SP:IconShapeOf("ready") or "default"
				local list = {
					{ text = "Use Shared Shape  (" .. plain(map[shared]) .. ")", selected = own == nil,
					  onClick = function() return Set(key, "iconShape", nil) end },
					{ separator = true },
				}
				for _, k in ipairs(order or {}) do
					list[#list + 1] = { text = plain(map[k]), selected = own == k, onClick = function() return Set(key, "iconShape", k) end }
				end
				return list
			end,
		}
	end
	if not wide then t[#t + 1] = {
		text = "Background",
		value = function() if Opt(key, "hideBackground") then return "Hide", false end return "Show", false end,
		sub = function()
			local hidden = Opt(key, "hideBackground") and true or false
			return {
				{ text = "Show", selected = not hidden, pic = Pic.PLAIN,
				  onClick = function() return Set(key, "hideBackground", false) end },
				{ text = "Hide Both", selected = hidden, pic = Pic.NONE,
				  onClick = function() return Set(key, "hideBackground", true) end },
			}
		end,
	} end
	-- (3.0.9.20, GitHub #34) the thin dark edge round the picture: off, the picture fills the icon, so icons
	-- side by side at Spacing 0 touch
	if not wide then t[#t + 1] = {
		text = "Dark Edge",
		tip = "A thin dark edge round the picture, inside the icon. Off: the picture fills the whole icon, so icons side by side at Spacing 0 touch.",
		value = function() if Opt(key, "darkEdge") == false then return "Off", false end return "On", false end,
		sub = function()
			local off = Opt(key, "darkEdge") == false
			return {
				{ text = "On", selected = not off, pic = Pic.PLAIN, onClick = function() return Set(key, "darkEdge", true) end },
				{ text = "Off", selected = off, pic = Pic.NONE, onClick = function() return Set(key, "darkEdge", false) end },
			}
		end,
	} end
	local bg = not Opt(key, "hideBackground") and not wide
	if bg then
		t[#t + 1] = {
			text = "Border",
			value = function() if Opt(key, "hideBorder") then return "Hide", false end return "Show", false end,
			sub = function()
				local hidden = Opt(key, "hideBorder") and true or false
				return {
					{ text = "Show", selected = not hidden,
					  pic = { kind = "edge", color = Pic.Color(key, "borderColor", 0.2, 0.7, 1.0) },
					  onClick = function() return Set(key, "hideBorder", false) end },
					{ text = "Hide", selected = hidden, pic = Pic.NONE, onClick = function() return Set(key, "hideBorder", true) end },
				}
			end,
		}
	end
	if bg and not Opt(key, "hideBorder") then
		local shape = SP.IconShapeOf and SP:IconShapeOf("ready")
		if (shape == "rounded" or shape == "circle") and SP.SetIconBordersSquare then
			t[#t + 1] = SharedRow("Keep Borders Square", function() return { [true] = "On", [false] = "Off" }, { true, false } end,
				function() return SP.opt and SP.opt.iconBordersSquare == true end, function(v) SP:SetIconBordersSquare(v) end, "Every Bar")
			t[#t].pic = Pic.NONE   -- (square or round corners: no picture kind draws them)
			t[#t].tip = "Keep borders square around rounded or circular icons. This changes all bars and Ready Reminders. The same setting is on General → Themes."
		end
		t[#t + 1] = ColorRow(key, entry, "Border Color", "borderColor", 0.2, 0.7, 1.0, Pic.EDGE)
	end
	-- (the name under the icon, which no picture kind draws; a Weapon Set's is its set's word)
	if entry.weaponSet then
		local w = OnOffRow(key, "Show Weapon Set Name", "wsWord", true, { kind = "word", text = "SHIELD" })
		w.tip = "Shield, Two-Hander, Two Weapons or One-Hander under the icon."
		t[#t + 1] = w
	else
		t[#t + 1] = OnOffRow(key, "Show Name", "showNames", nil, Pic.NONE)
	end
	-- (3.0.9.24, Darpriper on Discord) Show Keybind: the key from your action bars, top right (off to start). The owner:
	-- on every icon that has a key (Combined Shocks, Shield, Weapon Imbue, a Custom Reminder's item too), not on a buff
	-- or the Weapon Set (ShamanPower_ReadyReminders.lua R.Keys.has)
	if SP.ReadyHasKeybind and SP.ReadyHasKeybind(entry) then
		local k = OnOffRow(key, "Show Keybind", "showKeybind", nil, { kind = "number", text = "1" })
		k.tip = entry.combo and "The key of the shock it shows, from your action bars, in the icon's top-right corner."
			or "The key it has on your action bars, in the icon's top-right corner."
		t[#t + 1] = k
		-- (3.0.9.24, the owner 12-17: "keybind color and size please? its very small") while it's on; unset: as before
		if Opt(key, "showKeybind") == true then
			local auto = SP.ReadyKeybindAutoSize and SP.ReadyKeybindAutoSize(entry) or 12
			local ks = SliderRow(key, "Keybind Size", "keySize", 8, 36, 1, auto)
			ks.tip = "How big the key is."
			t[#t + 1] = ks
			local kc = ColorRow(key, entry, "Keybind Color", "keyColor", 0.9, 0.9, 0.9)
			kc.tip = "The key's color."
			t[#t + 1] = kc
		end
		t[#t + 1] = { text = "Copy Show Keybind To All Icons", onClick = function()
			SP:ReadyReminderCopyGroup(key, { "showKeybind", "keySize", "keyColor" })
			Row:Changed(true)
			return true
		end }
	end
	-- (3.0.9.20, Rakii on Discord 11-22) Clearcasting: the seconds it has left on the icon (off to start)
	if entry.proc then
		local tl = OnOffRow(key, "Time Left", "procTime", nil, { kind = "number", text = "12" })
		tl.tip = "The seconds Clearcasting has left, in the middle of the icon. In a fight on WoW: Forever the game counts them."
		t[#t + 1] = tl
	end
	-- (3.0.9.26) a totem's time left as the same bar (off to start); its number is under Time Left
	if entry.proc or entry.totem then
		-- (3.0.9.22, uran0 on Discord 12-02: "I would like a timer bar") its time left as a bar (off to start), the
		-- same Progress Bar a spell has While On Cooldown
		local pb = ChoiceRow(key, "Progress Bar", "barStyle", Pic.With(BAR_CHOICES, { none = Pic.PLAIN,
			below = { kind = "bar", frac = 0.6, color = Pic.Color(key, "barColor", 0.3, 0.8, 1.0) }, above = Pic.NONE }), "none")
		pb.tip = entry.totem and "The time the totem has left, as a bar draining below or above the icon. While its cooldown shows, the cooldown."
			or "The time Clearcasting has left, as a bar draining below or above the icon. In a fight on WoW: Forever the game drains it."
		t[#t + 1] = pb
		if (Opt(key, "barStyle") or "none") ~= "none" then
			t[#t + 1] = SliderRow(key, "Bar Height", "barHeight", 2, 12, 1, 4)
			t[#t + 1] = ColorRow(key, entry, "Bar Color", "barColor", 0.3, 0.8, 1.0, Pic.BAR)
		end
	end
	-- the glow's look (its moment is under When Ready): shape, color, thickness; an icon that
	-- never picked a shape shows Appearance > Themes' Glow Shape
	t[#t + 1] = { separator = true }
	local fx = Opt(key, "readyEffect") or "glow"
	if fx == "glow" or fx == "both" then
		if SP.GlowShapeValues and not wide then   -- (Wings / Fill: the emblem itself glows)
			local map, order = SP:GlowShapeValues()
			local choices = {}
			for _, k in ipairs(order or {}) do choices[#choices + 1] = { k, map[k], nil, Pic.Glow(key, k) } end
			local shared = SP.opt and SP.opt.glowShape or "default"
			t[#t + 1] = ChoiceRow(key, "Glow Shape", "glowShape", choices, shared)
		end
		t[#t + 1] = ColorRow(key, entry, "Glow Color", "glowColor", 0.3, 0.8, 1.0, { kind = "glow", shape = Pic.Shape(key) })
		if SP.GlowShapeValues and not wide and (Opt(key, "glowShape") or (SP.opt and SP.opt.glowShape) or "default") == "proc" and SP.ProcGlowOut then
			local row = SliderRow(key, "Glow Thickness", "glowThick", 0, 0.6, 0.01, SP.PROC_GLOW_OUT or 0.2, nil, true,
				{ kind = "thick", shape = "proc", color = Pic.Color(key, "glowColor", 0.3, 0.8, 1.0) })
			row.tip = "How thick the Proc Glow ring is. It grows outward from the icon's edge."
			t[#t + 1] = row
		end
	else
		local moment = entry.weaponSet and "While Holding" or (entry.imbue or entry.shield) and "When It's Gone" or entry.stacks and "At 5 Stacks"
			or entry.proc and "When It Procs" or entry.totem and "When It Runs Out" or "When Ready"
		t[#t + 1] = { text = "No glow yet: pick one under " .. moment .. " > Effect", disabled = true,
			tip = "This icon's effect has no glow, so there is no glow look to set. Pick Glow or Glow + Pulse under " .. moment .. " > Effect." }
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = CopyGroupRow(key, "Appearance", LOOK_KEYS)
	for _, r in ipairs(CopyGroupPickRows(key, "Appearance", LOOK_KEYS)) do t[#t + 1] = r end
	return t
end

local HOLD_CHOICES = {
	{ "never", "No Glow", nil, Pic.PLAIN },
	{ "shield", "A Shield", nil, { kind = "word", text = "SHIELD" } },
	{ "2h", "Two-Handed Weapon", nil, { kind = "word", text = "2-HAND" } },
	{ "dual", "Two Weapons", nil, { kind = "word", text = "DUAL" } },
	{ "one", "One-Handed Weapon Only", nil, { kind = "word", text = "1-HAND" } },
}
local function ReadyRows(key, entry, groupName)
	local fx = Opt(key, "readyEffect") or "glow"
	-- (Pulse: the icon's own grow-and-shrink, caught mid-grow)
	local t = { ChoiceRow(key, "Effect", "readyEffect", Pic.With(EFFECT_CHOICES,
		{ glow = Pic.Glow(key), pulse = Pic.PULSE, both = Pic.Glow(key, nil, true), none = Pic.PLAIN }), "glow") }
	t[1].tip = "What the icon does at that moment: a glow (its shape and color are under Appearance), a pulse, both, or nothing."
	if entry.stacks then
		t[1].tip = "What it does at 5 stacks, while they last: a glow, a pulse, both, or nothing. On Wings and Fill the emblem itself glows or pulses."
	elseif entry.totem then   -- (3.0.9.26)
		t[1].tip = "What the icon does the moment the totem runs out: a glow (its shape and color are under Appearance), a pulse, both, or nothing,"
			.. " for Glow For's seconds. It shows only while the icon stays on screen: Then Its Cooldown, or Always."
	end
	if entry.weaponSet then   -- (A28) the set whose hold plays the effect
		local g = ChoiceRow(key, "Glow While Holding", "wsGlow", HOLD_CHOICES, "never")
		g.tip = "Use this effect while these weapons are equipped."
		t[#t + 1] = g
	end
	if fx == "glow" or fx == "both" then
		local co = OnOffRow(key, "Glow Only In Combat", "glowCombatOnly", nil, Pic.Glow(key))
		co.tip = "Out of a fight the icon shows with no glow; the glow comes in a fight."
		t[#t + 1] = co
	end
	-- (3.0.9.26) a totem's When It Runs Out is a moment: Glow For times its whole effect (a pulse too), 3 seconds to start
	if fx == "glow" or fx == "both" or (entry.totem and fx == "pulse") then
		-- (3.0.9.24, Sunnier on Discord: "flash once when ready... with customizable duration")
		local whole = entry.totem and "While Shown" or "While Ready"   -- (3.0.9.26: a totem's, after it runs out)
		local gf = SliderRow(key, "Glow For (Seconds)", "glowFor", 0, 30, 1, entry.totem and 3 or 0,
			function(v) v = tonumber(v) or 0; return v <= 0 and whole or string.format("%d sec", v) end)
		gf.tip = entry.totem and ("How long the effect plays once the totem runs out, then it stops. 0: the whole time the icon stays on"
				.. " screen after it runs out. It plays once per run-out: never again after a /reload or a loading screen.")
			or "How long the glow plays once it's ready, then it stops. 0: the whole time it's ready, as always."
		t[#t + 1] = gf
	end
	-- (3.0.9.20, Miklo on Discord 11-21) Lightning Bolt: its Effect only while Maelstrom Weapon makes it instant
	if entry.key == "lightningbolt" and SPCompat and SPCompat.FOREVER then
		local mw = OnOffRow(key, "Only At 5 Maelstrom Stacks", "mwFive", nil, Pic.Glow(key))
		mw.tip = "The Effect plays only while Maelstrom Weapon is at 5 stacks, when Lightning Bolt is instant and free. In fights too: the game shows it."
		t[#t + 1] = mw
		-- (3.0.9.22) the icon itself only then (the owner's name, 12-06)
		local mh = OnOffRow(key, "Only Show At 5 Maelstrom Stacks", "mwHide", nil, Pic.PLAIN)
		mh.tip = "The icon shows only while Maelstrom Weapon is at 5 stacks, when Lightning Bolt is instant and free. In fights too: the game shows it."
		t[#t + 1] = mh
	end
	-- (3.0.9.24, Soggy on Discord) Fire Nova: dimmed while no fire totem of yours is down; off to start
	if entry.key == "firenova" then
		local nf = OnOffRow(key, "Dim While No Fire Totem Is Down", "noFireDim", nil, Pic.PLAIN)
		nf.tip = "The icon is dimmed while you have no fire totem down. In fights too."
		t[#t + 1] = nf
		-- (3.0.9.26, Joonetic on Discord 12-18) hidden, not just dimmed; WoW: Forever, where Fire Nova needs a fire totem
		if SPCompat and SPCompat.FOREVER then
			local nh = OnOffRow(key, "Only Show While a Fire Totem Is Down", "noFireHide", nil, Pic.PLAIN)
			nh.tip = "The icon shows only while you have a fire totem down. In fights too."
			t[#t + 1] = nh
		end
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = CopyGroupRow(key, groupName or "When Ready", READY_KEYS)
	return t
end

-- A25: When The Cooldown Resets (Stormstrike on WoW: Forever, where a tank's dodge or parry resets
-- it): the icon's burst / word, the Ready Flash saying so, its own sound; each its own switch
local RESET_VISUALS = { { "none", "None" }, { "burst", "Glow Burst" }, { "word", "\"RESET\" Text" }, { "both", "Glow Burst and \"RESET\" Text" } }
local function ResetRows(key, entry)
	local vis = Opt(key, "resetVisual") or "none"
	local t = {}
	-- (Glow Burst + Word: one kind per picture, and the word alone is "RESET" Text's)
	local v = ChoiceRow(key, "Icon Effect", "resetVisual", Pic.With(RESET_VISUALS, {
		none = Pic.PLAIN, burst = { kind = "glow", shape = "proc", color = Pic.Color(key, "resetColor", 1, 0.82, 0) },
		word = Pic.RESET_WORD, both = Pic.NONE }), "none")
	v.tip = "What the icon does the moment its cooldown is reset (a dodge or parry as a tank). The burst is the Proc Glow ring, the word is RESET over the icon."
	t[#t + 1] = v
	if vis == "burst" or vis == "both" then
		t[#t + 1] = ColorRow(key, entry, "Burst Color", "resetColor", 1, 0.82, 0, { kind = "glow", shape = "proc" })
	end
	if vis ~= "none" then
		local l = SliderRow(key, "Show for (Seconds)", "resetLength", 0.5, 3, 0.1, 1.5, function(x) return Secs(x) end)
		l.tip = "How long the burst or the word stays before the ready look takes over."
		t[#t + 1] = l
	end
	local fl = OnOffRow(key, "Ready Flash", "resetFlash", nil, Pic.FLASH)
	fl.tip = "Your Ready Flash, in place of the plain ready one."
	t[#t + 1] = fl
	if Opt(key, "resetFlash") then
		local fw = OnOffRow(key, "Show Reset Message", "resetFlashWord", true, Pic.FLASH)
		fw.tip = "The flash says " .. entry.name .. " reset! under the icon. Off: just the icon."
		t[#t + 1] = fw
	end
	local so = OnOffRow(key, "Play Sound", "resetSound", nil, Pic.SOUND)
	so.tip = "Its own sound; the Ready sound stays quiet for a reset, so you never hear two."
	t[#t + 1] = so
	if Opt(key, "resetSound") then
		t[#t + 1] = {
			text = "Sound", subMaxHeight = 300, pic = Pic.SOUND,
			value = function() return tostring(Opt(key, "resetSoundName") or "ShamanPower: Ready Ping"), false end,
			sub = function()
				local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
				local names = lsm and lsm:List("sound")
				local cur = Opt(key, "resetSoundName") or "ShamanPower: Ready Ping"
				local items = {}
				for _, name in ipairs(type(names) == "table" and names or {}) do
					items[#items + 1] = { text = name, selected = name == cur,
						preview = function() SP:ReadyReminderPlaySound(name, key) end,
						onClick = function() return Set(key, "resetSoundName", name) end }
				end
				return items
			end,
		}
		t[#t + 1] = SliderRow(key, "Volume", "resetVolume", 0, 100, 1, 100, function(x) return string.format("%d%%", x or 0) end)
	end
	return t
end
-- (its Test sits in the menu's test section, at the bottom)
local function ResetConfigured(key)
	return (Opt(key, "resetVisual") or "none") ~= "none" or Opt(key, "resetFlash") or Opt(key, "resetSound")
end

-- A28: Weapon Set: the set whose hold plays the effect (HOLD_CHOICES, under While Holding), and
-- the swap switches, a group of their own (the word under the icon is Appearance's)
-- (the pictures: the word the icon shows for that set; four glows alike would not say which)
local function SwapRows(key, entry)
	local t = {}
	local so = OnOffRow(key, "Play Sound", "wsSound", nil, Pic.SOUND)
	so.tip = "The icon's Sound (its group below) plays the moment the set changes."
	t[#t + 1] = so
	local fl = OnOffRow(key, "Ready Flash", "wsFlash", nil, Pic.FLASH)
	fl.tip = "Your Ready Flash shows the new set the moment it changes."
	t[#t + 1] = fl
	return t
end

local function CoolRows(key, entry)
	-- (3.0.9.26) a totem, While It's Not Down: its look while dimmed; with a cooldown, the cooldown's sweep and countdown
	-- too (its Progress Bar is Appearance's, its number's place and size Time Left's)
	local totem = entry and entry.totem
	local cd = not totem or (SP.ReadyTotems and SP.ReadyTotems.HasCooldown(entry))
	local t = {
		SliderRow(key, "Opacity", "dimOpacity", 0.1, 1, 0.05, 0.35, nil, true, Pic.OPACITY),
		OnOffRow(key, "Gray Out The Icon", "desaturate", true, Pic.GRAY),
	}
	if cd then t[#t + 1] = ChoiceRow(key, "Sweep", "sweepStyle", SWEEP_CHOICES, "radial") end
	if cd and Opt(key, "sweepStyle") == "vertical" then
		t[#t + 1] = ChoiceRow(key, "Sweep Direction", "sweepDirection", SWEEP_DIRECTION_CHOICES, "bottom", Pic.NONE)
	end
	-- (Above The Icon: the bar picture only draws under the icon)
	if not totem then t[#t + 1] = ChoiceRow(key, "Progress Bar", "barStyle", Pic.With(BAR_CHOICES, { none = Pic.PLAIN,
		below = { kind = "bar", frac = 0.6, color = Pic.Color(key, "barColor", 0.3, 0.8, 1.0) }, above = Pic.NONE }), "none") end
	if not totem and (Opt(key, "barStyle") or "none") ~= "none" then
		t[#t + 1] = SliderRow(key, "Bar Height", "barHeight", 2, 12, 1, 4)
		t[#t + 1] = ColorRow(key, entry, "Bar Color", "barColor", 0.3, 0.8, 1.0, Pic.BAR)
		if SP.opt and SP.opt.barGradient and SP.GradientDirectionValues and SP.BarGradientDirection and SP.SetBarGradientDirection then
			t[#t + 1] = SharedRow("Bar Gradient", function() return SP:GradientDirectionValues("barGradient") end,
				function() return SP:BarGradientDirection("other") end, function(v) SP:SetBarGradientDirection("other", v) end, "Shared")
			t[#t].pic = Pic.NONE
			t[#t].tip = "One setting for these bars and every bar but the totem bar's, with Appearance > Themes."
		end
	end
	if cd then t[#t + 1] = OnOffRow(key, "Show Countdown", "showCountdown", true, Pic.NUMBER) end
	if cd and Opt(key, "showCountdown") ~= false then
		if not totem then
			t[#t + 1] = ChoiceRow(key, "Countdown Position", "textPosition", TEXTPOS_CHOICES, "center", Pic.NONE)
			t[#t + 1] = SliderRow(key, "Countdown Text Size", "textSize", 0, 40, 1, 0, function(v) if (v or 0) <= 0 then return "Auto" end return tostring(v) end)
		end
		t[#t + 1] = SliderRow(key, "Show Countdown Below", "countdownUnder", 0, 60, 1, 0, function(v) return Secs(v, "Always") end)
	end
	t[#t + 1] = { separator = true }
	-- (a totem: only what its group shows; its number's place and size and its bar are Time Left's and Appearance's)
	local keys = COOL_KEYS
	if totem then
		keys = cd and { "dimOpacity", "desaturate", "sweepStyle", "sweepDirection", "showCountdown", "countdownUnder" }
			or { "dimOpacity", "desaturate" }
	end
	t[#t + 1] = CopyGroupRow(key, totem and "While It's Not Down" or "While On Cooldown", keys)
	return t
end

-- (3.0.9.26, the owner's ask, A153-A155) a totem (ShamanPower_ReadyTotems.lua): its Show, and its Time Left (the number on
-- its icon while it's down). Where and Text Size are the countdown's own settings, so the cooldown's number sits there too
local TOTEM_SHOWS = { { "down", "While It's Down" }, { "cooldown", "While It's Down, Then Its Cooldown" },
	{ "always", "Always (Dim When It's Not Down)" } }
local TOTEM_WHERE = { { "center", "In The Middle" }, { "top", "At The Top" }, { "bottom", "At The Bottom" },
	{ "below", "Below The Icon" }, { "above", "Above The Icon" } }
local TOTEM_COLORS = { { "white", "White" }, { "fade", "Changes As It Runs Out" }, { "own", "Your Own Color" } }
local TOTEM_TENTHS = { { 0, "Off" }, { 3, "Under 3 sec" }, { 5, "Under 5 sec" } }
local TIME_KEYS = { "totemTime", "textPosition", "textSize", "totemColor", "totemColorOwn", "totemRed", "totemTenths" }
local function TotemShowRow(key, entry)
	local T = SP.ReadyTotems
	local cd = T and T.HasCooldown(entry)
	local function cur() return T and T.Show(entry) or "down" end
	local dim = tonumber(Opt(key, "dimOpacity")) or 0.35
	local pics = { down = { kind = "number", text = "14" }, cooldown = Pic.SWEEP, always = (dim < 1) and { kind = "faded", alpha = dim } or Pic.PLAIN }
	return { text = "Show", words = "while the totem is down",
		value = function() return LabelOf(TOTEM_SHOWS, cur()), false end,
		tip = "While It's Down: from the moment you drop it until it's gone, its time left in the middle. While It's Down, Then"
			.. " Its Cooldown: then its cooldown runs, dimmed, until you can drop it again (only totems with a cooldown)."
			.. " Always (Dim When It's Not Down): always on screen, dimmed while the totem isn't down.",
		sub = function()
			local now = cur()
			local items = {}
			for _, c in ipairs(TOTEM_SHOWS) do
				local v = c[1]
				if v ~= "cooldown" or cd then
					items[#items + 1] = { text = c[2], selected = now == v, pic = pics[v], onClick = function() return Set(key, "totemShow", v) end }
				end
			end
			return items
		end }
end
local function TimeLeftRows(key, entry)
	local t = {}
	local show = OnOffRow(key, "Show Time Left", "totemTime", true, { kind = "number", text = "14" })
	show.tip = "The seconds the totem has left, on its icon."
	t[#t + 1] = show
	local where = ChoiceRow(key, "Where", "textPosition", TOTEM_WHERE, "center", Pic.NONE)
	where.tip = "Where the number sits: on the icon, or just under or over it. Its cooldown's number sits there too."
	t[#t + 1] = where
	local size = SliderRow(key, "Text Size", "textSize", 0, 40, 1, 0, function(v) if (v or 0) <= 0 then return "Auto" end return tostring(v) end)
	size.tip = "Auto sizes it to the icon."
	t[#t + 1] = size
	if Opt(key, "totemTime") ~= false then
		local c = ChoiceRow(key, "Color", "totemColor", TOTEM_COLORS, "fade", Pic.NONE)
		c.tip = "Changes As It Runs Out: white, then yellow, then red as its time runs out (with Ready Reminders turned on under"
			.. " Appearance > Colors & Borders > Buff Timers: those colors). Your Own Color: the color you pick, the whole time."
		t[#t + 1] = c
		if (Opt(key, "totemColor") or "fade") == "own" then
			local own = ColorRow(key, entry, "Your Own Color", "totemColorOwn", 1, 1, 1)
			own.tip = "The number's color."
			t[#t + 1] = own
		end
		local red = SliderRow(key, "Red For The Last", "totemRed", 0, 10, 1, 5, function(v) return Secs(v, "Off") end)
		red.tip = "The number turns red for its last seconds."
		t[#t + 1] = red
		local tenths = ChoiceRow(key, "Tenths Of A Second", "totemTenths", TOTEM_TENTHS, 3, Pic.NONE)
		tenths.tip = "2.4 instead of 3 at the very end."
		t[#t + 1] = tenths
	end
	t[#t + 1] = { text = "Font & Outline", value = function() return "Fonts & Textures", false end,
		tip = "Its font and outline: Appearance > Fonts & Textures > Alerts and Reminders, shared with your other reminders' numbers.",
		onClick = function()
			local cfg = _G.ShamanPowerConfig
			if cfg and cfg.Open then cfg:Open({ "settings", "settings_fonts" }) end
			return false
		end }
	t[#t + 1] = { separator = true }
	t[#t + 1] = { text = "Copy Time Left To All Totems", onClick = function()
		local targets = {}
		for _, e in ipairs(Ordered()) do
			if e.totem and e.key ~= key and SP.ReadyReminderUsable(e) then targets[#targets + 1] = e.key end
		end
		SP:ReadyReminderCopyGroup(key, TIME_KEYS, targets)
		Row:Changed(true)
		return true
	end }
	return t
end

-- (3.0.9.2) When Out of Mana: while you can't afford the spell, the icon's tint (ShamanPower's
-- out-of-mana blue to start) and an effect of its own (a glow in its own shape and color, a pulse)
local OOM_KEYS = { "oomTint", "oomColor", "oomEffect", "oomGlowShape", "oomGlowColor" }
local function OomRows(key, entry)
	local tintPic = { kind = "tint", color = Pic.Color(key, "oomColor", 0.45, 0.45, 1.0) }
	local t = {}
	local tint = OnOffRow(key, "Tint The Icon", "oomTint", nil, tintPic)
	tint.tip = "While you don't have the mana for it, the icon takes the color below. While your target is out of range, the Out of Range look shows instead."
	t[#t + 1] = tint
	if Opt(key, "oomTint") then
		t[#t + 1] = ColorRow(key, entry, "Out of Mana Color", "oomColor", 0.45, 0.45, 1.0, Pic.TINT)
	end
	local glowPic = { kind = "glow", shape = Opt(key, "oomGlowShape") or Pic.Shape(key), color = Pic.Color(key, "oomGlowColor", 0.45, 0.45, 1.0) }
	local fx = Opt(key, "oomEffect") or "none"
	local e = ChoiceRow(key, "Effect", "oomEffect", Pic.With(EFFECT_CHOICES, { glow = glowPic, pulse = Pic.PULSE,
		both = { kind = "glow", shape = glowPic.shape, color = glowPic.color, pulse = true }, none = Pic.PLAIN }), "none")
	e.tip = "What the icon does while you don't have the mana for it: a glow, a pulse, both, or nothing."
	t[#t + 1] = e
	if fx == "glow" or fx == "both" then
		if SP.GlowShapeValues then
			local map, order = SP:GlowShapeValues()
			local choices = {}
			for _, k in ipairs(order or {}) do
				choices[#choices + 1] = { k, map[k], nil, { kind = "glow", shape = k, color = glowPic.color } }
			end
			local shape = ChoiceRow(key, "Glow Shape", "oomGlowShape", choices, Pic.Shape(key))
			shape.tip = "The out-of-mana glow's own shape. Until you pick one it uses this icon's Glow Shape."
			t[#t + 1] = shape
		end
		t[#t + 1] = ColorRow(key, entry, "Glow Color", "oomGlowColor", 0.45, 0.45, 1.0, glowPic)
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = CopyGroupRow(key, "When Out of Mana", OOM_KEYS)
	return t
end

local function RangeRows(key, entry)
	-- the pictures: each look; the switch shows the look the icon has
	local looks = { red = { kind = "tint", color = Pic.Color(key, "rangeColor", 0.64, 0.15, 0.15) },
		gray = Pic.GRAY, dim = Pic.FADED }
	local t = { OnOffRow(key, "Warn When Out of Range", "outOfRange", nil, looks[Opt(key, "rangeLook") or "red"] or looks.red) }
	if Opt(key, "outOfRange") then
		t[#t + 1] = ChoiceRow(key, "Warning Style", "rangeLook", Pic.With(RANGE_CHOICES, looks), "red")
		if (Opt(key, "rangeLook") or "red") == "red" then
			t[#t + 1] = ColorRow(key, entry, "Out of Range Color", "rangeColor", 0.64, 0.15, 0.15, Pic.TINT)
		end
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = CopyGroupRow(key, "Out of Range", RANGE_KEYS)
	return t
end

local function SoundRows(key, entry)
	-- Weapon Set (A28): no ready moment, so no Play Sound switch; the sound is what Sound On A Swap plays
	local ws = entry and entry.weaponSet
	local t = {}
	if not ws then t[1] = OnOffRow(key, "Play Sound", "soundOnReady", nil, Pic.SOUND) end
	if ws or Opt(key, "soundOnReady") then
		t[#t + 1] = {
			text = "Sound", subMaxHeight = 300, pic = Pic.SOUND,
			value = function() return tostring(Opt(key, "soundName") or "Raid Warning"), false end,
			sub = function()
				local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
				local names = lsm and lsm:List("sound")
				local cur = Opt(key, "soundName") or "Raid Warning"
				local items = {}
				for _, name in ipairs(type(names) == "table" and names or {}) do
					-- only the speaker button plays one; choosing or moving through the list is silent
					items[#items + 1] = { text = name, selected = name == cur,
						preview = function() SP:ReadyReminderPlaySound(name, key) end,
						onClick = function() return Set(key, "soundName", name) end }
				end
				return items
			end,
		}
		t[#t + 1] = SliderRow(key, "Volume", "soundVolume", 0, 100, 1, 100, function(v) return string.format("%d%%", v or 0) end)
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = CopyGroupRow(key, "Sound", SOUND_KEYS)
	return t
end

-- (3.0.9.2, A55) Maelstrom Weapon: the count on any look, the time left, the two colors. A row that
-- does nothing in this look stays, grayed, and says which looks it is for.
local function StackRows(key, entry)
	local look = Opt(key, "stackLook") or "number"
	local t = {}
	if look == "number" or look == "numberonly" then
		t[#t + 1] = { text = "Stack Number: always on in this look", disabled = true,
			tip = "Icon + Stack Number always shows the count. Turn Stack Number on here for the other looks." }
	else
		local n = OnOffRow(key, "Stack Number", "stackNumber")
		n.tip = "The count over the look, as Icon + Stack Number shows it: white, in Color At 5 Stacks at 5."
		t[#t + 1] = n
	end
	local bare = (look == "baronly" or look == "numberonly")   -- (no picture to drain: Off or Number)
	local left = ChoiceRow(key, "Time Left", "stackLeft", bare and { STACK_LEFTS[1], STACK_LEFTS[2] } or STACK_LEFTS, "off")
	left.tip = (look == "baronly") and "The buff's time left, as a number beside the bar."
		or (look == "numberonly") and "The buff's time left, as a smaller number under the count."
		or "The buff's time left: a number, or Drain: the look goes gray from the top as the time runs out."
	t[#t + 1] = left
	if look == "baronly" then   -- (Charge Bar Only: its height; Size sets its width)
		local bh = SliderRow(key, "Bar Height", "stackBarHeight", 0, 40, 1, 0, function(v) if (v or 0) <= 0 then return "Auto" end return tostring(v) end)
		bh.tip = "How tall the bar is. Auto: a third of Size. Size (Appearance) sets how wide it is."
		t[#t + 1] = bh
	end
	t[#t + 1] = { separator = true }
	if look == "bar" or look == "baronly" or look == "storm" then
		local c = ColorRow(key, entry, "Stack Color", "stackColor", 0.35, 0.65, 1.0)
		c.tip = (look == "storm") and "The Storm Glow's color below 5 stacks." or "The Charge Bar's color below 5 stacks."
		t[#t + 1] = c
	else
		t[#t + 1] = { text = "Stack Color: Charge Bar and Storm Glow only", disabled = true,
			tip = "Only the Charge Bar and the Storm Glow color the stacks below 5. The other looks show the spell's own picture." }
	end
	if look == "number" or look == "numberonly" or look == "bar" or look == "baronly" or Opt(key, "stackNumber") then
		local c5 = ColorRow(key, entry, "Color At 5 Stacks", "stackColor5", 1, 0.82, 0)
		c5.tip = "At 5 stacks the number turns this color" .. ((look == "bar" or look == "baronly") and ", and so does the Charge Bar." or ".")
		t[#t + 1] = c5
	else
		t[#t + 1] = { text = "Color At 5 Stacks: the number and the Charge Bar", disabled = true,
			tip = "It colors the number at 5 stacks (Icon + Stack Number, or Stack Number on) and the Charge Bar." }
	end
	return t
end

-- Combined Shocks: how its icon shows the three shocks (one setting for the icon)
local function ShockRows()
	local function choice(text, field, list, pic)
		return {
			text = text, pic = pic,
			value = function() return LabelOf(list, SP:ReadyReminderShockOpt(field)), false end,
			sub = function()
				local cur = SP:ReadyReminderShockOpt(field)
				local items = {}
				for _, c in ipairs(list) do
					local v = c[1]
					items[#items + 1] = { text = c[2], selected = cur == v, pic = c[4], onClick = function()
						SP:ReadyReminderSetShockOpt(field, v); Row:Changed(true); return true
					end }
				end
				return items
			end,
		}
	end
	local style = SP:ReadyReminderShockOpt("shockIcon")
	-- the pictures: one shock's icon in the plate (Cycle takes them in turn, One Shock the one picked);
	-- Split is the slices the Spells row draws
	local function shock(k) return { kind = "swap", icon = Pic.Icon(k) } end
	local picked = SP:ReadyReminderShockOpt("shockPick") or "earthshock"
	local t = { choice("Shock Icon", "shockIcon", Pic.With(SHOCK_CHOICES,
		{ cycle = shock("flameshock"), split = Pic.PLAIN, one = shock(picked) })) }
	if style == "one" then t[#t + 1] = choice("Shock", "shockPick", Pic.With(PICK_CHOICES,
		{ earthshock = shock("earthshock"), flameshock = shock("flameshock"), frostshock = shock("frostshock") })) end
	if style ~= "split" then
		t[#t + 1] = {
			text = "Keep Showing The Last Shock", pic = Pic.PLAIN,
			value = function() return OnOff(SP:ReadyReminderShockOpt("shockKeepLast")), false end,
			sub = function()
				local on = SP:ReadyReminderShockOpt("shockKeepLast") and true or false
				return {
					{ text = "On", selected = on, onClick = function() SP:ReadyReminderSetShockOpt("shockKeepLast", true); Row:Changed(true); return true end },
					{ text = "Off", selected = not on, onClick = function() SP:ReadyReminderSetShockOpt("shockKeepLast", false); Row:Changed(true); return true end },
				}
			end,
		}
	end
	return t
end

local function CopyItems(key)
	local items, others = {}, {}
	for _, e in ipairs(Ordered()) do   -- (every spell, on a row or not; never an empty row's plate)
		if e.key ~= key and SP.ReadyReminderUsable(e) then
			others[#others + 1] = e.key
			items[#items + 1] = { text = e.name, icon = FirstTexture(e),
				onClick = function() SP:ReadyReminderCopyIcon(key, e.key); Row:Changed(false) end }
		end
	end
	if #others > 0 then
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "All Icons",
			onClick = function() SP:ReadyReminderCopyIcon(key, others); Row:Changed(false) end }
	end
	return items
end

-- D51 Fade Instead of Hide: under Only In Combat (only while that is on, and not with
-- Show: Never), On / Off; while On its Faded Opacity slider; then Copy Fade To All Icons
local FADE_TIP = "Out of combat, this icon fades to the opacity below instead of hiding, so you can still see which spells are ready. In a fight it's back to full."
local FADED_OPACITY_TIP = "How visible the icon stays out of combat. 100% is how it looks in a fight."
local function FadeRow(key)
	local function on() return Opt(key, "fadeInsteadOfHide") == true end
	return {
		text = "Fade Instead of Hide", tip = FADE_TIP, words = "out of a fight it fades instead of hiding",
		pic = { kind = "faded", alpha = tonumber(Opt(key, "fadeOpacity")) or 0.4 },
		value = function() return OnOff(on()), false end,
		sub = function()
			local isOn = on()
			local t = {
				{ text = "On", selected = isOn, onClick = function() return Set(key, "fadeInsteadOfHide", true) end },
				{ text = "Off", selected = not isOn, onClick = function() return Set(key, "fadeInsteadOfHide", false) end },
			}
			if isOn then
				local opacity = SliderRow(key, "Faded Opacity", "fadeOpacity", 0.05, 0.9, 0.05, 0.4, nil, true, Pic.OPACITY)
				opacity.tip = FADED_OPACITY_TIP
				t[#t + 1] = opacity
			end
			t[#t + 1] = { separator = true }
			t[#t + 1] = CopyGroupRow(key, "Fade", FADE_KEYS)
			return t
		end,
	}
end

-- D52 Your buff on its icon: a group for a spell that puts a buff on you (in this game),
-- named after the buff, right under When Ready. Off to start. Show The Buff picks the
-- look; only the rows that do something in that look are there. Before the buff can come
-- up (the talent, the set bonus or the spell itself missing), a plain line says why first.
local BUFF_LOOK_CHOICES = { { "off", "Off" }, { "corner", "In the Corner" }, { "own", "Separate Icon" },
	{ "edge", "Border Around Icon" }, { "swap", "Replace Spell Icon" } }
local BUFF_LOOK_SHORT = { off = "Off", corner = "Corner", own = "Own Icon", edge = "Edge", swap = "Replaces", wings = "Wings" }
-- (3.0.9.22, Lixins on Discord 11-29) a buff that can show as Maelstrom Weapon's wings, whole (Improved Stormstrike)
local BUFF_WINGS = { "wings", "Wings" }
local function OwnLike(look) return look == "own" or look == "wings" end
local BUFF_CORNER_CHOICES = { { "tr", "Top Right" }, { "tl", "Top Left" }, { "br", "Bottom Right" }, { "bl", "Bottom Left" } }
local BUFF_SIDE_CHOICES = { { "above", "Above" }, { "below", "Below" }, { "left", "Left" }, { "right", "Right" },
	{ "spot", "Separate Position" } }
local BUFF_TIPS = {
	show = "Where the buff shows while it's on you. Replace Spell Icon: the buff's own picture takes this icon's place while it's on. It stays on screen while this icon hides between casts, except as an edge or a replacement (they need the icon) and in a grid (there a hidden icon's place goes to the next icon; Separate Position still stays). In a grid its own icon goes Separate Position, since next to this icon is the next icon. Off: nothing changes.",
	corner = "Which corner of this icon the buff sits in.",
	cornerSize = "How big the buff is, as a percentage of this icon's size.",
	side = "Where the buff's own icon goes: next to this icon, or Separate Position, anywhere on your screen (Move This Buff places it). In a separate position it shows even with this icon hidden.",
	ownSize = "How big the buff's icon is, as a percentage of this icon's size.",
	move = "Opens Unlock UI with just this buff's box. Drag it where you want it, then press Done.",
	edge = "The edge's color while the buff is on you. It starts as WoW's mana-bar blue.",
	time = "The seconds the buff has left.",
	gold = "The time turns WoW's gold for the buff's last seconds. Never: it stays white.",
}

-- Show: Never (Ready Flash only): the icon is never on screen, so the buff can only show In
-- Its Own Spot: the corner, the edge (it needs the icon) and the sides next to the icon are
-- left out of the choices, as Fade Instead of Hide is. A look saved before that cannot show
-- then gets a plain line saying why nothing shows.
local BUFF_NEVER_HIDES = { corner = true, edge = true, swap = true, above = true, below = true, left = true, right = true }
local function NeverChoices(list, cur)
	local out = {}
	for _, c in ipairs(list) do
		if not BUFF_NEVER_HIDES[c[1]] or c[1] == cur then out[#out + 1] = c end
	end
	return out
end
-- Grid: the icons sit side by side, so a buff beside its icon would land on the next icon:
-- its own icon goes only In Its Own Spot there (the corner and the edge stay).
local BUFF_GRID_HIDES = { above = true, below = true, left = true, right = true }
local function GridSides(list, cur)
	local out = {}
	for _, c in ipairs(list) do
		if not BUFF_GRID_HIDES[c[1]] or c[1] == cur then out[#out + 1] = c end
	end
	return out
end

local function BuffRows(key, entry)
	local info = SP.ReadyReminderBuffInfo and SP:ReadyReminderBuffInfo(key)
	if not info then return {} end
	local t = {}
	if not info.known then
		t[#t + 1] = { text = info.line1, disabled = true }
		t[#t + 1] = { text = info.line2, disabled = true }
		t[#t + 1] = { separator = true }
	end
	local look = Opt(key, "buffLook") or "off"
	-- the pictures: the buff's own icon in the corner or in this icon's place, the edge in its color
	-- (As Its Own Icon sits beside this icon: no picture kind draws that; nor Wings)
	local buffIcon = Pic.Spell(entry.buff and entry.buff.ids and entry.buff.ids[1]) or 136243
	local looks = { off = Pic.PLAIN, corner = { kind = "corner", icon = buffIcon }, own = Pic.NONE,
		edge = { kind = "edge", color = Pic.Color(key, "buffEdgeColor", 0, 0, 1) },
		swap = { kind = "swap", icon = buffIcon }, wings = Pic.NONE }
	-- (3.0.9.22) Wings, for a buff that has it
	local lookChoices = BUFF_LOOK_CHOICES
	if info.wings then
		lookChoices = {}
		for i, c in ipairs(BUFF_LOOK_CHOICES) do lookChoices[i] = c end
		lookChoices[#lookChoices + 1] = BUFF_WINGS
	end
	local never = SP:ReadyReminderShowOf(key) == "flash"
	local side = Opt(key, "buffSide") or "above"
	local grid = ShamanPower_ReadyReminders and ShamanPower_ReadyReminders.arrange == "grid"
	if never and (look == "corner" or look == "edge" or look == "swap" or (OwnLike(look) and side ~= "spot")) then
		t[#t + 1] = { text = "Show: Never keeps this icon off your screen:", disabled = true }
		t[#t + 1] = { text = "the buff shows only in a Separate Position.", disabled = true }
		t[#t + 1] = { separator = true }
	elseif grid and OwnLike(look) and side ~= "spot" then
		t[#t + 1] = { text = "There is no room beside icons in Grid.", disabled = true }
		t[#t + 1] = { text = "Use a separate position for the buff icon.", disabled = true }
		t[#t + 1] = { separator = true }
	end
	t[#t + 1] = {
		text = "Buff Display", tip = BUFF_TIPS.show,
		value = function()
			local cur = Opt(key, "buffLook") or "off"
			return LabelOf(lookChoices, cur), cur ~= "off"
		end,
		sub = function()
			local cur = Opt(key, "buffLook") or "off"
			local items = {}
			for _, c in ipairs(never and NeverChoices(lookChoices, cur) or lookChoices) do
				local v = c[1]
				items[#items + 1] = { text = c[2], selected = cur == v, pic = looks[v], onClick = function()
					-- Show: Never: its own icon (or Wings) goes In Its Own Spot (the one place it can show)
					if (never or grid) and OwnLike(v) and Opt(key, "buffSide") ~= "spot" then SP:ReadyReminderSetIconOpt(key, "buffSide", "spot") end
					return Set(key, "buffLook", v)
				end }
			end
			return items
		end,
	}
	local row
	if look == "corner" then
		-- (the corner picture draws top right only: the other corners say it in words)
		row = ChoiceRow(key, "Corner", "buffCorner", Pic.With(BUFF_CORNER_CHOICES, { tr = looks.corner }), "tr", Pic.NONE)
		row.tip = BUFF_TIPS.corner; t[#t + 1] = row
		row = SliderRow(key, "Size", "buffSize", 0.3, 0.7, 0.05, 0.45, nil, true); row.tip = BUFF_TIPS.cornerSize; t[#t + 1] = row
	elseif OwnLike(look) then   -- (3.0.9.22: Wings too)
		row = ChoiceRow(key, "Position", "buffSide", never and NeverChoices(BUFF_SIDE_CHOICES, side)
			or grid and GridSides(BUFF_SIDE_CHOICES, side) or BUFF_SIDE_CHOICES, "above", Pic.NONE)
		row.tip = BUFF_TIPS.side; t[#t + 1] = row
		row = SliderRow(key, "Size", "buffOwnSize", 0.3, 1, 0.05, 1, nil, true); row.tip = BUFF_TIPS.ownSize; t[#t + 1] = row
		if Opt(key, "buffSide") == "spot" and SP.ReadyReminderBuffMove then
			t[#t + 1] = { text = "Move This Buff", tip = BUFF_TIPS.move,
				onClick = function() SP:ReadyReminderBuffMove(key); return false end }
		end
	elseif look == "edge" then
		row = ColorRow(key, entry, "Border Color", "buffEdgeColor", 0, 0, 1, Pic.EDGE)
		row.tip = BUFF_TIPS.edge; t[#t + 1] = row
	end
	if look ~= "off" and info.timed then
		row = OnOffRow(key, "Time Left", "buffTime", true, { kind = "number", text = "12" })
		row.tip = BUFF_TIPS.time; t[#t + 1] = row
		if Opt(key, "buffTime") ~= false then
			row = SliderRow(key, "Time Left Size", "buffTimeSize", 0, 40, 1, 0, function(v) if (v or 0) <= 0 then return "Auto" end return tostring(v) end)
			row.tip = "How big the buff's time left is. Auto sizes it to the buff's look."
			t[#t + 1] = row
			row = SliderRow(key, "Turn Time Gold Below (Seconds)", "buffGoldUnder", 0, 10, 1, 3, function(v) return Secs(v, "Never") end)
			row.tip = BUFF_TIPS.gold
			t[#t + 1] = row
		end
	end
	return t
end

-- the group's row: the buff's name, and the look it shows in (Off to start)
local function BuffGroup(key, entry, info)
	return {
		text = info.name .. " Buff", words = "the buff it puts on you, while it's on you",
		tip = "Shows when the " .. info.name .. " buff is on you" .. (info.timed and ", with the time it has left" or "")
			.. ". Pick how under Show The Buff.",
		value = function()
			local look = Opt(key, "buffLook") or "off"
			local v = BUFF_LOOK_SHORT[look] or "Off"
			if look == "own" and Opt(key, "buffSide") == "spot" then v = "Own Spot" end   -- (Wings keeps its name)
			return v, look ~= "off"
		end,
		sub = function() return BuffRows(key, entry) end,
	}
end

-- (3.0.9.14, Snugs' ask on Discord) Show For: the specs this icon is for, ticked in a list that stays open;
-- nothing ticked: every spec (as before). A respec hides or shows it by itself (Ready Reminders' own check).
local SPEC_ROWS = { { "specElemental", "Elemental" }, { "specEnhancement", "Enhancement" }, { "specRestoration", "Restoration" } }
local function SpecRow(key)
	local function picked()
		local out = {}
		for _, sr in ipairs(SPEC_ROWS) do if Opt(key, sr[1]) then out[#out + 1] = sr[2] end end
		return out
	end
	local now = SP.ReadyReminderMySpec and SP:ReadyReminderMySpec()
	local nowName
	for _, sr in ipairs(SPEC_ROWS) do if sr[1] == now then nowName = sr[2] end end
	return { text = "Show For", words = "your specs: a respec hides or shows it by itself",
		value = function()
			local p = picked()
			if #p == 0 then return "Every Spec", false end
			return table.concat(p, ", "), true
		end,
		tip = "Tick the specs this icon is for. When you respec into another one it hides by itself, and comes back when"
			.. " you respec into one you ticked. Nothing ticked: every spec. "
			.. ((SPCompat and SPCompat.FOREVER)   -- (WoW: Forever: the spell book says it)
				and "Your spec comes from your talents: Rage of the Farseer is Enhancement, Lightning Mastery Elemental, Riptide Restoration"
				or "Your spec is the talent tree with the most points")
			.. (nowName and (" (right now: " .. nowName .. ").") or "; while that can't be told yet, it always shows."),
		sub = function()
			local list = {}
			for _, sr in ipairs(SPEC_ROWS) do
				local field = sr[1]
				list[#list + 1] = { text = sr[2], selected = Opt(key, field) == true, onClick = function()
					return Set(key, field, (not Opt(key, field)) and true or nil)
				end }
			end
			list[#list + 1] = { separator = true }
			list[#list + 1] = { text = "Every Spec (Nothing Ticked)", selected = #picked() == 0, onClick = function()
				for _, sr in ipairs(SPEC_ROWS) do SP:ReadyReminderSetIconOpt(key, sr[1], nil) end
				Row:Changed(true)
				return true
			end }
			return list
		end }
end

-- ---------------------------------------------------------------------------
-- (3.0.9.24, A123-A125) Custom Reminders, WoW: Forever (SP.ReadyCustom, in the module): the + (the end of the Custom
-- Reminders row, its own section, always there) opens the three types, then a box
-- for the name or ID. One that won't do keeps the box open with the reason in red. Remove Custom Reminder (an icon's menu)
-- asks first.
-- ---------------------------------------------------------------------------
local Custom = {
	ADD_TIP = "Add a reminder of your own: a spell's cooldown, a buff on you, or an item's cooldown.",
	TYPES = {
		{ "spell", "Spell Cooldown", "Shows when one of your spells is ready, like the reminders above. Type the spell's name or ID.",
			"Type the ID number or Spell Name." },
		{ "buff", "Buff On You", "Shows while a buff is on you: an enchant's proc, a trinket's buff. Type the buff's name or ID.",
			"Type the ID number or Buff Name." },
		{ "item", "Item Cooldown", "Shows when an item you have is ready to use again. Type the item's name or ID.",
			"Type the ID number or Item Name." },
	},
}
function Custom.On() return SPCompat and SPCompat.FOREVER and SP.ReadyCustom ~= nil end
-- the page laid out again (a new one in the section, one gone)
function Custom.Refresh()
	local cfg = _G.ShamanPowerConfig
	if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
end
-- the ID box for type t; typed and err: the box again, with what was typed and the reason it won't do
function Custom.Ask(t, typed, err)
	local def
	for _, d in ipairs(Custom.TYPES) do if d[1] == t then def = d end end
	if not def then return end
	SP:ShowSPDialog({
		key = "readyCustomAdd",
		title = "Add Custom Reminder",
		subtitle = def[2],
		width = 420,
		text = def[4] .. (err and ("\n\n|cffe8574a" .. err .. "|r") or ""),
		input = { text = typed or "", maxLetters = 60 },   -- (a name or an ID)
		buttons = {
			{ text = "Add", onClick = function(dialog)
				local v = dialog and dialog.GetInput and dialog:GetInput() or ""
				local ok, why = SP.ReadyCustom.Add(t, v)
				if ok then Custom.Refresh() return end
				if why then Custom.Ask(t, v, why) end
			end },
			{ text = "Cancel" },
		},
	})
end
-- the + : the three types
function Custom.Menu(anchor)
	if not (Custom.On() and anchor) then return end
	ns.ContextMenu:Open(anchor, { header = { text = "Add Custom Reminder" }, items = function()
		local t = {}
		for _, d in ipairs(Custom.TYPES) do
			t[#t + 1] = { text = d[2], tip = d[3], onClick = function() Custom.Ask(d[1]); return false end }
		end
		return t
	end })
end
-- the + tile's settings for a row (row: the row whose tile anchors the menu)
function Custom.AddTile(getRow)
	return { name = "Add Custom Reminder", tip = Custom.ADD_TIP, hint = "Click: add a custom reminder",
		click = function() local r = getRow(); Custom.Menu(r and r.addButton) end }
end
-- Remove Custom Reminder: it asks first
function Custom.Remove(key, name)
	SP:ShowSPDialog({
		key = "readyCustomRemove",
		title = "Remove Custom Reminder",
		text = "Remove " .. name .. "? Its settings go with it.",
		buttons = {
			{ text = "Remove", onClick = function() SP.ReadyCustom.Remove(key); Custom.Refresh() end },
			{ text = "Cancel" },
		},
	})
end

local function MenuItems(key)
	local entry
	for _, e in ipairs(Ordered()) do if e.key == key then entry = e break end end
	if not entry then return {} end
	local show = SP:ReadyReminderShowOf(key)
	local rowsOn = SP.ReadyRowsOn and SP:ReadyRowsOn()
	local items = {}
	-- the icon itself
	local on = SP.ReadyReminderOn(entry) and true or false
	items[#items + 1] = { text = "Show", label = true }
	items[#items + 1] = { text = on and "Hide This Icon" or "Show This Icon",
		onClick = function() SP:ReadyReminderSetSpell(key, not on); Row:Changed(false) end }
	-- when it shows
	if key == "recall" and SPCompat and SPCompat.FOREVER then
		local suggest = OnOffRow(key, "Suggest Totemic Recall", "suggestTotemicRecall", true)
		suggest.tip = "Mark Recall when ready and cheaper after the 25% refund. Only While On Cooldown also shows the ready icon while recommended."
		items[#items + 1] = suggest
	elseif key == "projection" and SPCompat and SPCompat.FOREVER then
		local suggest = OnOffRow(key, "Suggest Totemic Call", "suggestTotemicCall")
		suggest.tip = "Mark Call when ready and cheaper than recalling and replacing your totems. Only While On Cooldown also shows the ready icon while recommended."
		items[#items + 1] = suggest
	end
	if (key == "recall" or key == "projection") and SPCompat and SPCompat.FOREVER then
		items[#items + 1] = SharedRow("Recommendation Text", function()
			return { short = "Short", detailed = "Detailed", icon = "Off" }, { "short", "detailed", "icon" }
		end, function() return SP:ReadyReminderPageOpt("totemMoveText") or "short" end,
			function(v)
				if SP:ReadyReminderPageOpt("totemMoveBorder") == nil then
					SP:ReadyReminderSetPageOpt("totemMoveBorder", SP:ReadyReminderPageOpt("totemMoveText") == "icon")
				end
				SP:ReadyReminderSetPageOpt("totemMoveText", v)
			end, "Call and Recall")
		items[#items + 1] = SharedRow("Recommendation Border", function()
			return { [false] = "Off", [true] = "On" }, { false, true }
		end, function()
			local border = SP:ReadyReminderPageOpt("totemMoveBorder")
			if border == nil then return SP:ReadyReminderPageOpt("totemMoveText") == "icon" end
			return border
		end, function(v) SP:ReadyReminderSetPageOpt("totemMoveBorder", v) end, "Call and Recall")
	end
	local advice = (key == "projection" or key == "recall") and Opt(key, "moveAdvice")
	local stackShow
	if entry.stacks then   -- (3.0.9.2) Maelstrom Weapon: by its stacks
		stackShow = ChoiceRow(key, "Show", "stackShow", STACK_SHOWS, "stacks")
		stackShow.words = "when its stacks are on screen"
		stackShow.tip = "While You Have Stacks: from the first stack until you spend them. Only At 5 Stacks: only when your next spell is instant. Always: 0 stacks too, dimmed."
	end
	items[#items + 1] = stackShow or entry.weaponSet and { text = "Show", words = "always on screen: it shows what you hold",
		  value = function() return "Always", false end,
		  tip = "Weapon Set is always on screen: it shows what you hold. Only In Combat below hides it out of a fight." }
		or entry.totem and TotemShowRow(key, entry)   -- (3.0.9.26, A155)
		or entry.proc and { text = "Show", words = "while the buff is on you",   -- (3.0.9.14) Clearcasting
		  value = function() return "While It's On You", false end,
		  tip = entry.name .. " shows while the buff is on you and hides when it goes. Only In Combat below hides it out of a fight." }
		or entry.imbue and { text = "Show", words = "only while an imbue is missing",
		  value = function() return "Only When Missing", false end,
		  tip = "Weapon Imbue shows while an imbue is missing (the main hand; with two weapons, either hand) and hides while your imbues are on." }
		or entry.shield and ShieldShowRow(key)   -- (3.0.9.17, A116)
		or { text = "Show", words = "when the icon is on screen",
		  value = function() return LabelOf(SHOW_CHOICES, SP:ReadyReminderShowOf(key)), false end,
		  tip = advice and "Only While On Cooldown also shows the ready icon when this spell saves mana. The other choices keep their usual behavior." or "Only When Ready: the icon comes up when the spell is ready and goes while it cools. Only While On Cooldown: the other way round. While Ready And On Cooldown: always there, with the cooldown sweep and countdown over it; Dimmed: faded while it cools (While On Cooldown sets how).",
		  sub = function()
			local cur = SP:ReadyReminderShowOf(key)
			-- the pictures: the moment each shows (its Ready Effect, the cooldown sweep), dimmed as Opacity has it
			local dim = tonumber(Opt(key, "dimOpacity")) or 0.35
			local dimmed = Pic.PLAIN   -- (Opacity at 100%: nothing dims)
			if dim < 1 then dimmed = { kind = "faded", alpha = dim } end
			local pics = { ready = Pic.Ready(key), cooldown = Pic.SWEEP_ONLY, always_bright = Pic.SWEEP, always = dimmed }
			local list = {}
			for _, c in ipairs(SHOW_CHOICES) do
				local v = c[1]
				list[#list + 1] = { text = c[2], selected = cur == v, pic = pics[v], onClick = function()
					SP:ReadyReminderSetShow(key, v); Row:Changed(true); return true
				end }
			end
			return list
		  end }
	-- (3.0.9.20) Only When Ready: Show Early, right under Show (a spell with a cooldown of its own)
	local earlyOK = show == "ready" and not (entry.stacks or entry.weaponSet or entry.proc or entry.imbue or entry.shield or entry.totem)
	if earlyOK then
		local early = ChoiceRow(key, "Show Early", "showEarly", EARLY_CHOICES, 0)
		early.words = "seconds before it's ready"
		early.tip = "The icon comes up this many seconds before the spell is ready, with its countdown, looking as While On Cooldown sets it,"
			.. " then lights up the moment it's ready. Off: it comes up when it's ready."
		items[#items + 1] = early
	end
	-- (3.0.9.17, A116) Shield with Show: Always: the cooldown bar's charge count and charge bar on the icon
	if entry.shield and (Opt(key, "shieldShow") or "missing") == "always" then
		local count = OnOffRow(key, "Show Charge Count", "shieldCount", true, Pic.PLAIN)
		count.tip = "Your shield's charges as a number on the icon: green 3, yellow 2, red 1."
		items[#items + 1] = count
		if Opt(key, "shieldCount") ~= false then
			local pos = ChoiceRow(key, "Count Position", "shieldCountPos", SHIELD_COUNT_POS, "corner")
			pos.tip = "Bottom Right: small, over the charge bar, as on the cooldown bar. Center: large in the middle of the icon, as Shield Charges shows it."
			items[#items + 1] = pos
		end
		local bar = OnOffRow(key, "Show Charge Bar", "shieldBar", true, Pic.PLAIN)
		bar.tip = "A bar inside the icon along its bottom, one piece per charge, as on the cooldown bar."
		items[#items + 1] = bar
	end
	local combat = OnOffRow(key, "Only In Combat", "onlyInCombat", nil, Pic.PLAIN)   -- (on: the icon as a fight shows it)
	combat.words = "only in fights; out of one it hides, or fades"
	items[#items + 1] = combat
	-- right under Only In Combat: only does something while it is on, and the icon is ever on screen
	if Opt(key, "onlyInCombat") and show ~= "flash" then items[#items + 1] = FadeRow(key) end
	items[#items + 1] = SpecRow(key)   -- (3.0.9.14) Show For: its specs
	if entry.combo then
		items[#items + 1] = { separator = true }
		items[#items + 1] = Group("Shocks", function() return ShockRows() end, "how its one icon shows the three shocks")
	end
	items[#items + 1] = { separator = true }
	-- how it looks
	items[#items + 1] = { text = "Appearance", label = true }
	if entry.stacks then   -- (3.0.9.2) Maelstrom Weapon: its stacks' look
		local look = ChoiceRow(key, "Look", "stackLook", STACK_LOOKS, "number")
		look.words = "how the stacks show"
		look.tip = "How your stacks show: a number on the icon, a Charge Bar like Shield Charges, Blizzard's wings building up, the emblem or the icon filling a fifth per stack, or the icon's glow growing."
		items[#items + 1] = look
		items[#items + 1] = Group("Stacks", function() return StackRows(key, entry) end, "the number, the time left, the colors")
	end
	items[#items + 1] = Group("Appearance", function() return AppearanceRows(key, entry) end,
		"size, opacity, shape, background, border, name, the glow's look")
	if entry.totem then
		-- (3.0.9.26, A155) a totem: the number on its icon, then its look while it isn't down (when its Show keeps it up)
		items[#items + 1] = Group("Time Left", function() return TimeLeftRows(key, entry) end,
			"the number in the icon: where it sits, its size and color")
		if SP.ReadyTotems and SP.ReadyTotems.Show(entry) ~= "down" then
			items[#items + 1] = Group("While It's Not Down", function() return CoolRows(key, entry) end,
				"how it looks while the totem isn't down")
		end
	-- the cooling settings only do something while it shows on cooldown
	elseif not entry.weaponSet and (show == "cooldown" or show == "always" or show == "always_bright"
		or (earlyOK and (tonumber(Opt(key, "showEarly")) or 0) > 0)) then   -- (3.0.9.20) Show Early: its seconds look this way
		items[#items + 1] = Group("While On Cooldown", function() return CoolRows(key, entry) end,
			"how it looks while it's on cooldown")
	end
	-- D52: the buff this spell puts on you (only a spell that puts one on you, in this game)
	local buffInfo = SP.ReadyReminderBuffInfo and SP:ReadyReminderBuffInfo(key)
	if buffInfo then items[#items + 1] = BuffGroup(key, entry, buffInfo) end
	items[#items + 1] = { separator = true }
	-- what it does at its moments
	items[#items + 1] = { text = "Effects & Sound", label = true }
	local readyName = entry.weaponSet and "While Holding" or entry.imbue and "While Imbue Is Missing" or entry.shield and "While Shield Is Missing"
		or entry.stacks and "At 5 Stacks" or entry.proc and "When It Procs" or entry.totem and "When It Runs Out" or "When Ready"
	items[#items + 1] = Group(readyName, function() return ReadyRows(key, entry, readyName) end,
		entry.weaponSet and "the effect while you hold a set" or entry.imbue and "the effect while an imbue is missing"
		or entry.shield and "the effect while your shield is missing"
		or entry.stacks and "the effect at 5 stacks" or entry.proc and "the effect while it is on you"
		or entry.totem and "the effect the moment it runs out" or "the effect the moment it's ready")
	if entry.weaponSet then   -- (A28)
		items[#items + 1] = Group("On A Weapon Swap", function() return SwapRows(key, entry) end, "a sound, the Ready Flash")
	end
	-- A25: a spell whose cooldown resets (Stormstrike on WoW: Forever: a tank's dodge or parry)
	if entry.reset and SPCompat and SPCompat.FOREVER then
		items[#items + 1] = Group("When The Cooldown Resets", function() return ResetRows(key, entry) end,
			"a tank's dodge or parry resets it: burst, word, flash, sound")
	end
	-- (3.0.9.24) a Custom Reminder's item has neither: no target, no mana
	-- (3.0.9.26) a totem's icon is its time left: no target, and no mana to show
	if not entry.imbue and not entry.shield and not entry.weaponSet and not entry.stacks and not entry.proc and not entry.item and not entry.totem then
		items[#items + 1] = Group("Out of Range", function() return RangeRows(key, entry) end,
			"how it looks when your target is out of range")
	end
	if not entry.weaponSet and not entry.stacks and not entry.proc and not entry.shield and not entry.item and not entry.totem then   -- (3.0.9.2)
		items[#items + 1] = Group("When Out of Mana", function() return OomRows(key, entry) end,
			"how it looks while you can't afford it")
	end
	items[#items + 1] = Group("Sound", function() return SoundRows(key, entry) end,
		entry.weaponSet and "the sound a swap plays" or entry.imbue and "the sound when an imbue goes missing"
		or entry.shield and "the sound when your shield goes missing"
		or entry.stacks and "the sound at 5 stacks" or entry.proc and "the sound when it procs"
		or entry.totem and "the sound the moment it runs out" or "the sound the moment it's ready")
	items[#items + 1] = { separator = true }
	-- where it sits (Rows placement: the row it is on; Not On A Row: off your screen)
	-- (3.0.9.26: on the page, the ones on no row are the Spells and Totems lines under the rows: the tips point there)
	if rowsOn and Wide(entry) then   -- (3.0.9.2) Wings / Fill / Charge Bar Only: never on a row; its own spot or off
		items[#items + 1] = { text = "On Row", pic = Pic.NONE, words = "its own spot, or off your screen",
			value = function() return SP:ReadyOwnOff(key) and "Not On A Row" or "Its Own Spot", true end,
			tip = "Wings, Fill and Charge Bar Only are three icons wide, so they sit on a spot of their own, never on a row. Not On A Row: off your screen (on this page, drag it down to the Spells line under the rows, or back up).",
			sub = function()
				local off = SP:ReadyOwnOff(key)
				return {
					{ text = "Its Own Spot", selected = not off, onClick = function() SP:ReadySetOwnOff(key, false); Row:Changed(false); return false end },
					{ text = "Remove From Row", selected = off, pic = Pic.HIDDEN, onClick = function() SP:ReadySetOwnOff(key, true); Row:Changed(false); return false end },
				}
			end }
		items[#items + 1] = { separator = true }
	elseif rowsOn then
		items[#items + 1] = { text = "On Row", pic = Pic.NONE, words = "the row this icon sits on",
			value = function()
				local i = SP:ReadyRowOf(key)
				local r = i and SP:ReadyRows()[i]
				return r and (r.name or ("Row " .. i)) or "Not On A Row", i ~= nil
			end,
			tip = "The row this icon sits on. Not On A Row: off your screen until you put it on one (pick one here, or drag the icon onto a row on this page).",
			sub = function()
				local cur = SP:ReadyRowOf(key)
				local list = {}
				for i, r in ipairs(SP:ReadyRows()) do
					list[#list + 1] = { text = r.name or ("Row " .. i), selected = cur == i, onClick = function()
						SP:ReadyRowPlace(key, i, nil); Row:Changed(false); return false
					end }
				end
				list[#list + 1] = { text = "Remove From Row", selected = cur == nil, pic = Pic.HIDDEN, onClick = function()
					SP:ReadyRowRemove(key); Row:Changed(false); return false
				end }
				return list
			end }
		items[#items + 1] = { separator = true }
	end
	-- copy and reset
	items[#items + 1] = { text = "Copy & Reset", label = true }
	items[#items + 1] = { text = "Copy Settings", onClick = function()
		Row.clip = { from = key, name = entry.name, snap = SP:ReadyReminderOwnSnapshot(key) }
		return true
	end }
	local clip = Row.clip
	items[#items + 1] = { text = clip and ("Paste Settings  (from " .. clip.name .. ")") or "Paste Settings",
		disabled = not clip or clip.from == key,
		onClick = function()
			if not Row.clip then return true end
			SP:ReadyReminderPasteSnapshot(key, Row.clip.snap)
			Row:Changed(true)
			return true
		end }
	items[#items + 1] = { text = "Copy Settings To...", disabled = #Row.list < 2, subMaxHeight = 420,
		words = "put this icon's settings on another icon",
		sub = function() return CopyItems(key) end }
	-- Rows placement: this icon's settings onto the other icons on its row, one click (the owner,
	-- 3.0.9: a different look per row without copying icon by icon). Its own item, never inside
	-- Copy Settings To...; the row's name on the right, as On Row shows it
	if rowsOn then
		local ri = SP:ReadyRowOf(key)
		local r = ri and SP:ReadyRows()[ri]
		local rowName = r and (r.name or ("Row " .. ri)) or nil
		local mates = {}
		if r then
			local usable = {}
			for _, e in ipairs(Ordered()) do if SP.ReadyReminderUsable(e) then usable[e.key] = true end end
			for _, k in ipairs(r.spells) do
				if k ~= key and usable[k] then mates[#mates + 1] = k end
			end
		end
		items[#items + 1] = { text = "Copy Settings To This Row", disabled = #mates == 0,
			words = "this icon's settings on the rest of its row",
			value = function() return rowName or "Not On A Row", false end,
			tip = rowName and ("Puts this icon's settings on every other icon on " .. rowName .. ", so the whole row looks like this one.")
				or "This icon is on no row. Put it on one (On Row, above) and this copies its settings to that row.",
			onClick = function() SP:ReadyReminderCopyIcon(key, mates); Row:Changed(false) end }
	end
	items[#items + 1] = { text = "Reset This Icon", disabled = not SP:ReadyReminderHasOwn(key),
		onClick = function() SP:ReadyReminderResetIcon(key); Row:Changed(false) end }
	-- its tests
	local tests = {}
	if entry.weaponSet or Opt(key, "soundOnReady") then
		tests[#tests + 1] = { text = "Test Sound", onClick = function() SP:ReadyReminderPlaySound(nil, key); return true end }
	end
	if entry.stacks and SP.ReadyReminderStacksTest then   -- (3.0.9.2) its look, before your first stack
		tests[#tests + 1] = { text = "Test Icon", disabled = not on,
			tip = on and "Plays your look on the icon: the stacks count up from 1 to 5, then the icon goes back to your real stacks. Out of a fight."
				or "Show this icon first (Show This Icon, at the top of this menu).",
			onClick = function()
				if not SP:ReadyReminderStacksTest(key) then SP:Print("Test Icon works out of a fight.") end
				return true
			end }
	end
	if entry.reset and SPCompat and SPCompat.FOREVER and ResetConfigured(key) then
		tests[#tests + 1] = { text = "Test Cooldown Reset", tip = "Plays what you set under When The Cooldown Resets, once.",
			onClick = function() if SP.ReadyReminderResetTest then SP:ReadyReminderResetTest(key) end; return true end }
	end
	if #tests > 0 then
		items[#items + 1] = { separator = true }
		if #tests > 1 then items[#items + 1] = { text = "Test", label = true } end
		for _, t in ipairs(tests) do items[#items + 1] = t end
	end
	if entry.custom and Custom.On() then   -- (3.0.9.24) a Custom Reminder: at the bottom
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Remove Custom Reminder",
			tip = "Takes " .. entry.name .. " off your reminders and off the screen. Add it again any time.",
			onClick = function() Custom.Remove(key, entry.name); return false end }
	end
	return items
end

-- ---------------------------------------------------------------------------
-- The Spells row (3.0.8): the shared icon row (IconRow.lua), laid out by Placement.
--   Free: the spells in the page's order. Grid: the shown spells in the grid's own
--   shape (Icons Per Row, Spacing), the hidden ones on a NOT SHOWN line. Rows: one
--   line per row with its name (right-click it for the row's menu: Spacing,
--   Direction, Move This Row, Rename, Delete This Row; an empty row shows an empty
--   plate with that menu too), the + tile adds a row; the spells on no row sit in a
--   row of their own under it (Unplaced: a click puts one on the last row).
--   Drag: the order (Free and Grid: the grid fills in it, Reset Position lays Free
--   out in it), or onto a row and between rows (Rows). Rows, 3.0.9: a spell drags
--   from the Not On A Row row up onto a row, and from a row down to Not On A Row
--   (off your screen), the same as On Row in its menu.
-- ---------------------------------------------------------------------------
local GUTTER = 98   -- the row names' room (Grid and Rows)
local Menu = ns.IconRow.Menu
local SEP_ROW = { separator = true }
local function Mode()
	if SP.ReadyRowsOn and SP:ReadyRowsOn() then return "rows" end
	if SP.ReadyReminderPageOpt and SP:ReadyReminderPageOpt("arrange") == "grid" then return "grid" end
	return "free"
end
local function RowName(i)
	local r = SP:ReadyRows()[i]
	return (r and r.name) or ("Row " .. i)
end
local meta = {}         -- [key] = { group, gap }: each item's line and the room before it, set as the list is built
local known = {}
local placeholders = {} -- [row index] = the empty plate an empty row shows
local function Group(e) local m = meta[e.key]; return m and m.group or nil end
local function GapBefore(e) local m = meta[e.key]; return m and m.gap or 0 end

local function Caption()
	local mode = Mode()
	if mode == "grid" then
		local per = tonumber(SP:ReadyReminderPageOpt("gridColumns")) or 6
		local gap = tonumber(SP:ReadyReminderPageOpt("spacing")) or 8
		return "Your grid as it fills: " .. per .. " icons per row, " .. gap .. " px apart. |cff3FA9F5CLICK|r a spell to show or hide it."
			.. " |cff3FA9F5RIGHT-CLICK|r it for its settings. |cff3FA9F5DRAG|r a spell to change the order. |cff3FA9F5Dark|r spells aren't learned yet."
			.. " Under your grid: the spells and totems that aren't shown."   -- (3.0.9.26, A155)
	elseif mode == "rows" then
		-- (3.0.9.26) the ones on no row: the Spells and Totems lines under the rows (Not On A Row before)
		return "|cff3FA9F5DRAG|r a spell onto a row, between rows, or down to Spells or Totems below to take it off your screen. |cff3FA9F5CLICK|r a spell to show or hide it."
			.. " |cff3FA9F5RIGHT-CLICK|r a spell for its settings, a row's name for the row's. |cff3FA9F5Dark|r spells aren't learned yet."
	end
	return "|cff3FA9F5CLICK|r a spell to show or hide it. |cff3FA9F5RIGHT-CLICK|r it for its settings. |cff3FA9F5DRAG|r a spell to change the order."
		.. " |cff3FA9F5Dark|r spells aren't learned yet."
end

-- a row's name (the addon's own dialog)
local function NameBox(i)
	local name = RowName(i)
	return SP:ShowSPDialog({
		key = "readyRowName",
		title = "Rename row",
		text = "A new name for " .. name .. ". It shows beside the row here and on its box in Unlock UI.",
		input = { text = name, maxLetters = 24 },
		buttons = {
			{ text = "Rename", onClick = function(dialog)
				local v = dialog and dialog.GetInput and dialog:GetInput() or ""
				v = tostring(v or ""):match("^%s*(.-)%s*$") or ""
				SP:ReadyRowSet(i, "name", v ~= "" and v or nil)
				Row:Changed(false)
			end },
			{ text = "Cancel" },
		},
	})
end

-- the row's menu: right-click its name (or its empty plate)
local function RowMenuItems(i)
	local r = SP:ReadyRows()[i]
	if not r then return {} end
	local t = {}
	t[#t + 1] = { text = "Rename...", tip = "Rename this row.", onClick = function() NameBox(i); return false end }
	t[#t + 1] = SEP_ROW
	t[#t + 1] = { text = "Position & Keys", label = true }
	t[#t + 1] = Menu.Slider("Spacing", 0, 40, 1, function() return tonumber(r.spacing) or 8 end,
		function(v) SP:ReadyRowSet(i, "spacing", v); Row:Changed(true) end,
		function(v) return string.format("%d px", v) end, false,
		"The gap between this row's icons. 0 puts them side by side, touching. Each icon keeps a thin dark edge round"
			.. " its picture: turn an icon's Dark Edge off (right-click it) so the pictures meet.")
	t[#t + 1] = Menu.Choice("Direction", { { "row", "Row" }, { "column", "Column" } },
		function() return r.direction or "row", false end,
		function(v) SP:ReadyRowSet(i, "direction", v); Row:Changed(true); return true end,
		"A row runs right; a column runs down.", Pic.NONE)
	-- (3.0.9.20, Abaddon on Discord 11-21) the end that holds still as its icons come and go
	if SP.ReadyRowGrow then
		local col = r.direction == "column"
		t[#t + 1] = Menu.Choice("Anchor", col and { { "start", "Top" }, { "center", "Center" }, { "end", "Bottom" } }
			or { { "start", "Left" }, { "center", "Center" }, { "end", "Right" } },
			function() return SP:ReadyRowGrow(i), false end,
			function(v) SP:ReadyRowSetGrow(i, v); Row:Changed(true); return true end,
			"The end of the row that stays where you put it while its icons come and go. Center: the row grows both ways"
				.. " from its middle.", Pic.NONE)
	end
	t[#t + 1] = { text = "Move " .. (r.name or ("Row " .. i)), tip = "Unlocks only this row's box: drag it where you want it, then press Done.",
		onClick = function() SP:ReadyRowMove(i); return false end }
	t[#t + 1] = SEP_ROW
	t[#t + 1] = { text = "Delete Row and Hide Its Icons", tip = "Its spells and totems go to Spells and Totems under the rows (off your screen until you place them again).",
		onClick = function() SP:ReadyRowDelete(i); Row:Changed(false); return false end }
	return t
end
local function RowMenu(i, holder)
	if not SP:ReadyRows()[i] then return end
	ns.ContextMenu:Open(holder, { header = { text = RowName(i) }, items = function() return RowMenuItems(i) end })
end

-- (3.0.9.26, A154-A155) the ones not shown (Grid), on no row (Rows) and every one (Free): a Spells line, then a Totems line
local LABELS = { spells = "SPELLS", totems = "TOTEMS", own = "OWN SPOT" }
local ROW_TIP = "This row's own settings: its spacing, direction, spot and name."
local function GroupLabel(holder, key)
	if not holder.text then
		holder.text = holder:CreateFontString(nil, "OVERLAY")
		holder.text:SetFontObject(Core.fonts.section)
		holder.text:SetPoint("LEFT", holder, "LEFT", 0, 0)
		holder.text:SetJustifyH("LEFT")
		holder:EnableMouse(true)
		holder:SetScript("OnMouseUp", function(h) if h.spRowIndex then RowMenu(h.spRowIndex, h) end end)
	end
	local n = key and key:match("^row(%d+)$")
	n = n and tonumber(n) or nil
	holder.spRowIndex = n
	local text = n and RowName(n) or (key and LABELS[key]) or ""
	holder.text:SetText(text:upper())
	holder.text:SetTextColor(Core:Color(n and "text" or "textDim"))
	if n then
		Core:AttachTooltip(holder, RowName(n), ROW_TIP, "Click: this row's settings")
	else
		Core:HideTooltipFor(holder)
		holder:SetScript("OnEnter", nil); holder:SetScript("OnLeave", nil)
	end
end

local function ListItems(out)
	wipe(meta)
	local mode = Mode()
	Known(known)
	if mode ~= "rows" then   -- (3.0.9.24) Free and Grid: the Custom Reminders are in their own section, not here
		local n = 0
		for i = 1, #known do
			local e = known[i]
			if not e.custom then n = n + 1; known[n] = e end
		end
		for i = #known, n + 1, -1 do known[i] = nil end
	end
	-- (3.0.9.26, A155) Free: a Spells line, then a Totems line, each with its name in the gutter
	Row.def.groupLabelWidth = GUTTER
	if mode == "free" then
		for _, e in ipairs(known) do if not e.totem then out[#out + 1] = e; meta[e.key] = { group = "spells" } end end
		for _, e in ipairs(known) do if e.totem then out[#out + 1] = e; meta[e.key] = { group = "totems" } end end
		return
	end
	if mode == "grid" then
		local per = tonumber(SP:ReadyReminderPageOpt("gridColumns")) or 6
		if per < 1 then per = 1 end
		local gap = max(0, (tonumber(SP:ReadyReminderPageOpt("spacing")) or 8) - (PITCH - PLATE))
		local i = 0
		for _, e in ipairs(known) do
			if SP.ReadyReminderOn(e) and not Wide(e) then
				i = i + 1
				out[#out + 1] = e
				meta[e.key] = { group = "g" .. ceil(i / per), gap = ((i - 1) % per ~= 0) and gap or 0 }
			end
		end
		for _, e in ipairs(known) do   -- (3.0.9.2) Wings / Fill: its own spot, never in the grid
			if SP.ReadyReminderOn(e) and Wide(e) then out[#out + 1] = e; meta[e.key] = { group = "own" } end
		end
		-- (3.0.9.26, A155) under the grid, the ones not shown: a Spells line, then a Totems line
		for _, e in ipairs(known) do
			if not SP.ReadyReminderOn(e) and not e.totem then out[#out + 1] = e; meta[e.key] = { group = "spells" } end
		end
		for _, e in ipairs(known) do
			if not SP.ReadyReminderOn(e) and e.totem then out[#out + 1] = e; meta[e.key] = { group = "totems" } end
		end
		return
	end
	local byKey = {}
	for _, e in ipairs(known) do byKey[e.key] = e end
	for i, r in ipairs(SP:ReadyRows()) do
		local gap = max(0, (tonumber(r.spacing) or 8) - (PITCH - PLATE))
		local j = 0
		for _, key in ipairs(r.spells) do
			local e = byKey[key]
			if e and not Wide(e) then
				j = j + 1
				out[#out + 1] = e
				meta[key] = { group = "row" .. i, gap = (j > 1) and gap or 0 }
			end
		end
		if j == 0 then   -- an empty row: an empty plate, so the row has a line to drag onto
			local ph = placeholders[i]
			if not ph then ph = { key = "__row" .. i, empty = true, row = i }; placeholders[i] = ph end
			ph.name = RowName(i)
			out[#out + 1] = ph
			meta[ph.key] = { group = "row" .. i }
		end
	end
	for _, e in ipairs(known) do   -- (3.0.9.2) Wings / Fill: its own spot, on no row (dragged down: off your screen)
		if Wide(e) and not SP:ReadyOwnOff(e.key) then out[#out + 1] = e; meta[e.key] = { group = "own" } end
	end
end

-- Rows: a spell dropped at a spot in the Spells row (cx, cy in its frame) goes onto the row of
-- the line under the cursor, before the first icon on it whose middle is right of the cursor.
-- true when it landed on a row (a drop from this row, or from the Not On A Row row)
local function PlaceAt(e, cx, cy)
	local sx, sy, list = Row.slotX, Row.slotY, Row.list
	if not (sx and sy) then return false end
	local lineY, best
	for i = 1, #list do
		local d = math.abs(cy - (sy[i] + PLATE / 2))
		if not best or d < best then best, lineY = d, sy[i] end
	end
	if lineY == nil then return false end
	local rowIndex, at = nil, 1
	for i = 1, #list do
		if sy[i] == lineY then
			local x = list[i]
			local m = meta[x.key]
			local n = m and m.group and m.group:match("^row(%d+)$")
			if n then rowIndex = rowIndex or tonumber(n) end
			if x ~= e and not x.empty and cx >= sx[i] + PLATE / 2 then at = at + 1 end
		end
	end
	if not rowIndex then return false end
	SP:ReadyRowPlace(e.key, rowIndex, at)
	return true
end

-- a drop. Free and Grid: the order. Rows: onto the row under the cursor (PlaceAt)
local function Move(e, to)
	if e.empty then return end
	if Mode() == "rows" and Wide(e) then return end   -- (its own spot: it never goes onto a row)
	if Mode() ~= "rows" then
		local before, n = nil, 0
		for _, x in ipairs(Row.list) do
			if x ~= e then
				n = n + 1
				if n == to then before = x.key break end
			end
		end
		SP:ReadyOrderMove(e.key, before)
		return
	end
	PlaceAt(e, Row:CursorInFrame())
end

Row = ns.IconRow.New({
	caption = Caption,
	hint = "Click: show or hide it\nRight-click: its settings\nDrag: its order, onto a row, or off the rows",
	list = ListItems,
	moveAlways = function() return Mode() == "rows" end,   -- (a drop onto an empty row lands where the list order would call "no move")
	textures = function(e, out) if e.empty then return 0 end return SP:ReadyReminderIconTextures(e.key, out) end,
	shown = function(e) if e.empty then return false end return SP.ReadyReminderOn(e) and true or false end,
	learned = function(e) if e.empty then return true end return SP.ReadyReminderKnown(e) and true or false end,
	hasOwn = function(e) if e.empty then return false end return SP:ReadyReminderHasOwn(e.key) and true or false end,
	tooltip = function(e)
		if e.empty then return "An empty row. Drag a spell onto it, or pick this row in a spell's On Row. Right-click: the row's settings." end
		return TooltipBody(e)
	end,
	toggle = function(e) if e.empty then return end SP:ReadyReminderSetSpell(e.key, not SP.ReadyReminderOn(e)) end,
	menu = function(e) if e.empty then return RowMenuItems(e.row) end return MenuItems(e.key) end,
	move = Move,
	movable = function(e) return not e.empty and not (Wide(e) and Mode() == "grid") end,   -- (Wings / Fill: its own spot; in Rows, down to Not On A Row)
	crossGroups = true,   -- (a spell drags from one row to another; the line follows the cursor's row)
	-- Rows: a spell dragged down onto the Not On A Row row comes off its row (off your screen)
	dropTargets = function() if Mode() == "rows" and Unplaced then return { Unplaced } end end,
	dropOut = function(e, target)
		if target ~= Unplaced or e.empty then return end
		if Wide(e) then SP:ReadySetOwnOff(e.key, true) else SP:ReadyRowRemove(e.key) end   -- (Wings / Fill: off its own spot)
	end,
	gapBefore = GapBefore,
	group = Group,
	groupLabel = GroupLabel,
	groupLabelWidth = GUTTER,
	groupGap = 6,
	add = {
		name = "Add a Row",
		tip = "A new empty row under the others. Put spells on it: drag them onto it, or pick it in a spell's On Row.",
		hint = "Click: add a row",
		shown = function() return Mode() == "rows" end,
		click = function() SP:ReadyRowAdd() end,
	},
})
ns.CustomRows.readyIcons = Row
SP.ReadyIconsRow = Row   -- (the sp-ci tests open an icon's menu through it)

-- ===========================================================================
-- The Ready Flash tab's Spells row (A26): click a spell to flash it when ready (whether or
-- not it shows an icon), right-click it for what is truly per spell: on / off, Flash Early,
-- a spot of its own with its own Size, and a Test
-- ===========================================================================
local FlashRow
local flashList = {}
local function FSet(key, opt, value)
	SP:ReadyReminderSetIconOpt(key, opt, value)
	FlashRow:Changed(true)
	return true
end
local function FlashMenuItems(key, entry)
	local on = Opt(key, "flash") == true
	local own = SP:ReadyFlashHasOwnSpot(key)
	local proc = entry and entry.proc   -- (3.0.9.20, Kai) Clearcasting
	local t = {}
	t[#t + 1] = { text = "Show", label = true }
	t[#t + 1] = { text = "Ready Flash", pic = Pic.FLASH, words = proc and "a big flash of the icon the moment it procs"
		or "a big flash of the icon the moment it's ready",
		value = function() return OnOff(on), on end,
		sub = function() return {
			{ text = "On", selected = on, onClick = function() return FSet(key, "flash", true) end },
			{ text = "Off", selected = not on, onClick = function() return FSet(key, "flash", false) end },
		} end }
	-- when (a proc has no cooldown to flash ahead of)
	if not proc then
		t[#t + 1] = { text = "Flash Early", tip = "Flash this many seconds before the spell is ready. Use Page Setting follows Flash Early on this tab.",
			slider = { min = 0, max = 5, step = 0.5,
				get = function() return tonumber(SP:ReadyReminderOwnOpt(key, "flashEarly")) or 0 end,
				set = function(v) SP:ReadyReminderSetIconOpt(key, "flashEarly", v > 0 and v or nil); FlashRow:Repaint() end,
				format = function(v) return Secs(v, "Use Page Setting") end } }
	end
	t[#t + 1] = { separator = true }
	-- how it looks (its own spot has its own size; the shared spot's size is the tab's)
	if own then
		t[#t + 1] = SliderRow(key, "Size", "flashSize", 48, 200, 4,
			SP.ReadyReminderIconOpt and (tonumber(SP:ReadyReminderIconOpt(key, "flashSize")) or 96) or 96, nil, nil, Pic.SIZE)
		t[#t + 1] = { separator = true }
	end
	-- where
	if own then t[#t + 1] = { text = "Position & Keys", label = true } end
	t[#t + 1] = { text = "Position", pic = Pic.NONE, words = "where this spell's flash plays",
		value = function() return own and "Separate Position" or "Shared Position", own end,
		tip = "Where this spell's flash plays: the shared spot, or a spot of its own (Unlock UI opens with its box; drop it where you want it).",
		sub = function() return {
			{ text = "Shared Position", selected = not own, onClick = function() SP:ReadyFlashUseShared(key); FlashRow:Changed(true); return true end },
			{ text = "Separate Position", selected = own, onClick = function() if SP.ReadyFlashMoveSpell then SP:ReadyFlashMoveSpell(key) end; return false end },
		} end }
	if own then
		t[#t + 1] = { text = "Move This Flash", tip = "Open Unlock UI to move this spell's Ready Flash.",
			onClick = function() if SP.ReadyFlashMoveSpell then SP:ReadyFlashMoveSpell(key) end; return false end }
	end
	t[#t + 1] = { separator = true }
	t[#t + 1] = { text = "Test This Flash", onClick = function() if SP.ReadyFlashTest then SP:ReadyFlashTest(key) end; return true end }
	return t
end

FlashRow = ns.IconRow.New({
	caption = "|cff3FA9F5CLICK|r a spell to flash it when it is ready. |cff3FA9F5RIGHT-CLICK|r it for its own spot, its size there and Flash Early. |cff3FA9F5Dark|r spells aren't learned yet.",
	hint = "Click: flash it when ready\nRight-click: its own spot and more",
	-- (3.0.9.20, Kai on Discord 11-21: "When clearcasting procs, is there something similar to the ready flash")
	-- Clearcasting too: it flashes the moment it procs (ShamanPower_ReadyProcs.lua)
	-- (3.0.9.26) not the totems: their moment is When It Runs Out, in their own menus
	list = function(out) for _, e in ipairs(Known(flashList)) do if not e.stacks and not e.totem then out[#out + 1] = e end end end,
	textures = function(e, out) return SP:ReadyReminderIconTextures(e.key, out) end,
	shown = function(e) return Opt(e.key, "flash") == true end,
	learned = function(e) return SP.ReadyReminderKnown(e) and true or false end,
	hasOwn = function(e) return SP:ReadyFlashHasOwnSpot(e.key) and true or false end,
	tooltip = function(e)
		if not SP.ReadyReminderKnown(e) then return "You haven't learned this yet. You can still set it up." end
		if SP:ReadyFlashHasOwnSpot(e.key) then return "It flashes on a spot of its own (right-click to move it)." end
		return "It flashes on the shared spot (right-click for its own)."
	end,
	toggle = function(e) SP:ReadyReminderSetIconOpt(e.key, "flash", not (Opt(e.key, "flash") == true)) end,
	menu = function(e) return FlashMenuItems(e.key, e) end,
})
ns.CustomRows.readyFlashIcons = FlashRow

-- Rows placement: the spells on no row, off your screen, a row of their own under the Spells row
local unplacedList = {}
Unplaced = ns.IconRow.New({
	caption = "These spells and totems are on no row, so they are off your screen. |cff3FA9F5DRAG|r one onto a row, or |cff3FA9F5CLICK|r it to put it on the last row. |cff3FA9F5RIGHT-CLICK|r it for its settings.",
	hint = "Click: put it on the last row\nDrag: onto a row\nRight-click: its settings",
	-- (3.0.9.26, A154) two lines: SPELLS, then TOTEMS
	list = function(out)
		if Mode() ~= "rows" then return end
		local all = Known(unplacedList)
		for pass = 1, 2 do
			for _, e in ipairs(all) do
				if (pass == 2) == (e.totem ~= nil) then
					if Wide(e) then
						if SP:ReadyOwnOff(e.key) then out[#out + 1] = e end   -- (3.0.9.2: dragged off its own spot)
					elseif not SP:ReadyRowOf(e.key) then out[#out + 1] = e end
				end
			end
		end
	end,
	textures = function(e, out) return SP:ReadyReminderIconTextures(e.key, out) end,
	shown = function() return false end,
	learned = function(e) return SP.ReadyReminderKnown(e) and true or false end,
	hasOwn = function(e) return SP:ReadyReminderHasOwn(e.key) and true or false end,
	tooltip = function() return "Off your screen: it is on no row. Click to put it on the last row, or drag it onto one." end,
	toggle = function(e)
		if Wide(e) then SP:ReadySetOwnOff(e.key, false) else SP:ReadyRowPlace(e.key, nil, nil) end   -- (Wings / Fill: back on its own spot)
		if not SP.ReadyReminderOn(e) then SP:ReadyReminderSetSpell(e.key, true) end
	end,
	menu = function(e) return MenuItems(e.key) end,
	-- a drag up onto a row of the Spells row puts it there, and on screen, as a click does; the
	-- order within this row is the page's, so a drag never lands here
	move = function() end,
	dragOutOnly = true,
	dropTargets = function() return { Row } end,
	dropOut = function(e, target, cx, cy)
		if target ~= Row then return end
		if Wide(e) then SP:ReadySetOwnOff(e.key, false)   -- (Wings / Fill: back on its own spot, never a row)
		elseif not PlaceAt(e, cx, cy) then SP:ReadyRowPlace(e.key, nil, nil) end
		if not SP.ReadyReminderOn(e) then SP:ReadyReminderSetSpell(e.key, true) end
	end,
	group = function(e) return e.totem and "totems" or "spells" end,
	groupLabel = GroupLabel,
	groupLabelWidth = GUTTER,
	groupGap = 6,
	empty = "Every spell and totem is on a row.",
})
ns.CustomRows.readyUnplaced = Unplaced

-- (3.0.9.24, A123-A125) WoW: Forever: CUSTOM REMINDERS, right under Spells: the reminders you added, so you see the
-- ones you made apart from the built-in ones. They work as every reminder does: click, right-click, drag (Free and
-- Grid: their order; Rows: onto a row, or down to Not On A Row, as from Not On A Row). Free and Grid leave them out
-- of the Spells row; in Rows the rows are your screen, so they're on their rows there too.
local customList = {}
local CustomRow
CustomRow = ns.IconRow.New({
	hint = "Click: show or hide it\nRight-click: its settings\nDrag: its order, or onto a row",
	list = function(out)
		if not Custom.On() then return end
		for _, e in ipairs(Known(customList)) do if e.custom then out[#out + 1] = e end end
	end,
	textures = function(e, out) return SP:ReadyReminderIconTextures(e.key, out) end,
	shown = function(e) return SP.ReadyReminderOn(e) and true or false end,
	learned = function(e) return SP.ReadyReminderKnown(e) and true or false end,
	hasOwn = function(e) return SP:ReadyReminderHasOwn(e.key) and true or false end,
	tooltip = TooltipBody,
	toggle = function(e) SP:ReadyReminderSetSpell(e.key, not SP.ReadyReminderOn(e)) end,
	menu = function(e) return MenuItems(e.key) end,
	-- the order among them: before the one at `to` (none: the end)
	move = function(e, to)
		local before, n = nil, 0
		for _, x in ipairs(CustomRow.list) do
			if x ~= e then
				n = n + 1
				if n == to then before = x.key break end
			end
		end
		SP:ReadyOrderMove(e.key, before)
	end,
	-- Rows: up onto a row of the Spells row (and on screen, as from Not On A Row), or down to Not On A Row
	dropTargets = function() if Mode() == "rows" then return { Row, Unplaced } end end,
	dropOut = function(e, target, cx, cy)
		if target == Unplaced then SP:ReadyRowRemove(e.key) return end
		if target ~= Row then return end
		if not PlaceAt(e, cx, cy) then SP:ReadyRowPlace(e.key, nil, nil) end
		if not SP.ReadyReminderOn(e) then SP:ReadyReminderSetSpell(e.key, true) end
	end,
})
ns.CustomRows.readyCustom = CustomRow
-- its own + (the owner, 12-09: the section is always there, with its own +)
CustomRow.def.add = Custom.AddTile(function() return CustomRow end)
CustomRow.def.add.shown = function() return Custom.On() and true or false end
do
	local proto = getmetatable(Unplaced).__index
	-- not in Rows placement: the row draws nothing
	Unplaced.Render = function(self, ...)
		if Mode() ~= "rows" then
			if self.frame then self.frame:Hide() end
			return nil, 0
		end
		return proto.Render(self, ...)
	end
	-- the Spells row: the module's settings watcher repaints the rows (set up on the first draw)
	Row.Render = function(self, ...)
		if not (SP.ReadyReminderSpells and SP.ReadyReminderIconTextures and SP.ReadyReminderKnown) then return nil, 0 end
		if not self.watching and SP.ReadyReminderWatch then
			self.watching = true
			SP:ReadyReminderWatch(function() Row:OnSettingsChanged(); Unplaced:OnSettingsChanged(); CustomRow:OnSettingsChanged() end)
		end
		return proto.Render(self, ...)
	end
end

-- ---------------------------------------------------------------------------
-- Entry point: an icon's own settings from anywhere
-- ---------------------------------------------------------------------------
-- path (optional): the submenus to open in it, by row (the separators not counted)
function SP.ReadyReminderOpenIconMenu(_, key, path)
	local cfg = _G.ShamanPowerConfig
	if not (cfg and cfg.Open) then return end
	Row.reopen = { key = key, at = GetTime(), path = path }
	cfg:Open({ "fluffy", "readyreminders_section" })
end

-- ---------------------------------------------------------------------------
-- The "settings moved" notice at the top of the page (3.0.6 and 3.0.7, for players
-- who had Ready Reminders before): one line and Got it, which hides it for good
-- ---------------------------------------------------------------------------
local Notice = {}
ns.CustomRows.readyNotice = Notice
local NOTICE_TEXT = "Right-click a spell to change its Ready Reminders settings."

function Notice:Render(body, x, y, width)
	if not (SP.ReadyReminderNoticeShown and SP.ReadyReminderNoticeShown()) then return nil, 0 end
	local f = self.frame
	if not f then
		f = CreateFrame("Frame", nil, body)
		f.text = f:CreateFontString(nil, "OVERLAY")
		f.text:SetFontObject(Core.fonts.row)
		f.text:SetJustifyH("LEFT")
		f.text:SetWordWrap(true)
		f.btn = Core:MakeButton(f, "Got it", 90, true)
		f.btn:SetScript("OnClick", function()
			if SP.ReadyReminderNoticeDone then SP.ReadyReminderNoticeDone() end
			local cfg = _G.ShamanPowerConfig
			if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
		end)
		f.spNoCull = true   -- (redrawn by its own watcher, which skips a hidden row)
		self.frame = f
	end
	f:SetParent(body)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", body, "TOPLEFT", x or 0, -(y or 0))
	f:SetWidth(width)
	f:Show()
	local padX = PAD_X + (ns.Widgets and tonumber(ns.Widgets.CARD_INSET) or 0)
	local mid = PAD_TOP + 13
	f.btn:ClearAllPoints()
	f.btn:SetPoint("RIGHT", f, "TOPRIGHT", -padX, -mid)
	f.text:ClearAllPoints()
	f.text:SetPoint("LEFT", f, "TOPLEFT", padX, -mid)
	f.text:SetPoint("RIGHT", f.btn, "LEFT", -12, 0)
	f.text:SetText(NOTICE_TEXT)
	local h = PAD_TOP + max(26, ceil(f.text:GetStringHeight())) + PAD_BOTTOM
	f:SetHeight(h)
	return f, h + ROW_GAP
end

function Notice:Release()
	if self.frame then self.frame:Hide() end
end
