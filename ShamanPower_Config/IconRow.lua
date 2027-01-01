-- ShamanPower_Config :: IconRow
-- The icon row and its right-click menu, shared by the icon pages (A13 on, 2026-10-07):
-- the look Ready Reminders' Spells row (ReadyIcons.lua) and Target Tracker's (TTIcons.lua)
-- drew first, made once so every later page draws the same thing. 36 px icons on thin
-- plates (#05070A), 4 px apart, wrapping to the card's width, a caption under them.
-- Not learned: gray and dark; hidden: gray and dim; a small accentHi corner marks an
-- item with settings of its own; hover: the plate's edge in accent; its menu open: a
-- 2 px accentHi outline. Up to three textures per item, shown as slices (Combined
-- Shocks, the shield, the weapon imbue). Left-click: the page's toggle. Right-click:
-- the item's menu in ns.ContextMenu. Drag (when the page gives `move`): the item lifts
-- (its place goes empty), an accentHi line shows where it lands, letting go moves it.
-- Ready Reminders and Target Tracker keep their own copies (unchanged, pixel for pixel).
--
-- local row = ns.IconRow.New(def); ns.CustomRows.<key> = row
-- def = {
--   caption  = "text" or function() return text end,
--   list     = function(out) fill out with the items, in order (each { key = ..., name = ... }) end,
--   textures = function(item, out) return n end,     up to three textures into out
--   texCoords = function(item, i) return l, r, t, b end,   (optional) texture i is a piece of an atlas:
--                                                     these coordinates instead of the icon's usual crop
--   cornerMark = function(item) return text end,      (optional, 3.0.9.26) a short mark in the icon's bottom-right
--                                                     corner (a totem's copy: R1), as the bar draws it
--   overlay  = function(item) return word end,        (optional) a short word drawn over the icon, outlined
--                                                     (EARTH over the empty totem art); nil: nothing
--   shown    = function(item) return on end,
--   learned  = function(item) return known end,       (nil: every item counts as learned)
--   hasOwn   = function(item) return own end,         (nil: no corner)
--   tooltip  = function(item) return body end,       (nil: the shared one)
--   hint     = "Click: ...\nRight-click: ...",
--   toggle   = function(item) end,                    left-click
--   menu     = function(item) return { menu item, ... } end,   ns.ContextMenu items
--   move     = function(item, index) end,             drag: the item to place `index` (optional)
--   locked   = function() return true end,            (optional) no drag right now (a fight)
--   beside   = function() return text end,            (optional) a few lines right of the icons (a summary),
--                                                     drawn again with the icons; under them when there's no room
--   label    = function(item) return text, bright end, (optional, A17 Loadouts) a name under each icon: it wraps,
--                                                     never cut short; bright: in text, else textDim. The icons
--                                                     then sit in tiles `tileWidth` wide, the icon centered over
--                                                     its name; a line of tiles is as tall as its tallest name
--   tileWidth = 76,                                   (optional, with label) a tile's width
--   mark     = function(item) return on end,         (optional, A17 Loadouts) a 3 px green (`on`) bar under the
--                                                     icon: the one in use
--   add      = { name = "New", tip = "...", hint = "Click: ...",
--                shown = function() return true end, click = function() end },
--                                                     (optional, A17 Loadouts) a "+" tile after the items (its name
--                                                     under it when the row has labels); a click runs add.click
--                                                     (refused while locked); never dragged, a drag lands before it
--   (none of label / tileWidth / mark / add given: the row is exactly as before)
--   (optional, A15 Totem Bar; each one left out = the row exactly as before)
--   gapBefore = function(item) return px end,         extra room before this item on its line (a step apart)
--   group    = function(item) return key end,         items of one group share a line; a new group starts a new line
--   groupLabel = function(holder, key) end,           draws a group's label into holder (a frame groupLabelWidth wide,
--                                                     one plate tall, at the start of its first line; made once, reused)
--   groupLabelWidth = px,                             the label's room at the start of every line (default 0)
--   groupGap = px,                                    extra room between two groups' lines (default 0)
--   addGroup = key,                                   (with group and add) the + tile goes at the end of this
--                                                     group's line(s), not on a line of its own under the groups
--   (with label: grouped tiles are tileWidth apart and as tall as the tallest name, as the plain row's;
--    3.0.9.5 Auto Loadout Groups)
--   under    = function(item, out) return n end,      n colors ({ r, g, b }) into out: a 2 px line under the plate in
--                                                     n equal parts (0: none); the row keeps room for it
--   movable  = function(item) return can end,         (with move) only these drag, and only among themselves
--   snapGap  = function(item, gap) return gap end,    (with move, optional) the gap the lifted item may land in
--                                                     (gap: before list item gap; n + 1 = after the last)
--   crossGroups = true,                               (with group and move) a drag may land on another group's
--                                                     line (Ready Reminders' rows); without it a grouped row's
--                                                     drag stays in the item's own group (the totems by element)
--   dropTargets = function() return { row, ... } end, (optional, with move) other icon rows a drag can land on
--                                                     (3.0.9, Ready Reminders' rows): over one, the lifted copy
--                                                     follows the cursor there and that row shows the line
--   dropOut  = function(item, target, cx, cy) end,   (with dropTargets) a drop on one of them: cx, cy in the
--                                                     target's frame (top left, y down, as its SlotXY)
--   dragOutOnly = true,                               (with move) this row's own order never changes: no line
--                                                     in it while dragging, a drag only lands on a dropTarget
--   menuElement = function(item) return "fire" end,   the item menu's element (ns.ContextMenu spec.element)
--   (optional, A18; each left out = the behavior above)
--   (its step between the elements is A15's gapBefore: 14 px before an item whose element differs)
--   clickMenu  = true,                                a left-click opens the menu too (items with no on / off;
--                                                     `toggle` is not used)
--   openLocked = true,                                while `locked` the menu still opens (the page grays its
--                                                     lines and says why); a fight's start repaints an open
--                                                     menu instead of closing it, its end repaints it again
--   empty    = "text" or function() return text end, no items: an empty plate with this hint beside it
--   menu = nil                                        no menu: a right-click does nothing
--   (optional, 3.0.9.12; left out = the wheel scrolls the page, as before)
--   wheel    = function(item, delta) return done end, the mouse wheel over an item (delta < 0: down). Only once
--                                                     the pointer has rested on it WHEEL_REST and the page has not
--                                                     scrolled for WHEEL_AFTER_SCROLL: a page scroll passing over
--                                                     the icons never changes one. Not done (false), or not yet:
--                                                     the page scrolls as it would anywhere else
-- }
-- row:Render(body, x, y, width, onChanged) / row:Release()   (ns.CustomRows)
-- row:Changed(keepMenu)  row:Repaint()  row:OpenMenu(key, path)  row:ShowDrag(key, gap, lineY)
--
-- Menu rows (ns.IconRow.Menu): Choice, OnOff, Slider, Group; each value read by the
-- page's own get (value, own: own = the item's own value, drawn in accentHi).
local _, ns = ...
local Core = ns.Core
local SP = ShamanPower
if not (Core and SP) then return end

local floor, max, ceil, min = math.floor, math.max, math.ceil, math.min

local ICON         = 36    -- the icon
local PLATE        = 40    -- its plate, 2 px round it
local PITCH        = 44    -- plate to plate: 4 px apart
local PAD_X        = 12    -- the settings rows' inner padding (plus a card's inset: Widgets.CARD_INSET)
local PAD_TOP      = 10
local CAPTION_GAP  = 10
local PAD_BOTTOM   = 12
local ROW_GAP      = 6     -- the settings rows' gap (Widgets.ROW_GAP)
local CORNER       = 11
local HIDDEN_SHADE = 0.5   -- hidden: gray and half as bright
local NOT_LEARNED_SHADE = 0.3   -- not learned yet: gray and dark
local LIFTED_ALPHA = 0.55  -- a dragged item's empty place
local DRAG_LIFT    = 8     -- the lifted copy sits this much above the row
-- def.label / def.mark / def.add (the Loadouts row): tiles with a name under each icon
local TILE_W       = 76    -- a tile (def.tileWidth): the plate centered in it, the name wrapped to its width
local NAME_GAP     = 9     -- plate to name (room for the mark)
local MARK_GAP     = 2     -- plate to the mark
local MARK_H       = 3
local LABEL_LINE_GAP = 10  -- a line of tiles to the next
local PLUS_LEN     = 16    -- the + tile's cross
local UNDER_GAP    = 3     -- def.under: the 2 px line this far under the plate
local UNDER_ROOM   = 5     -- and the room the row keeps for it
-- def.wheel (the owner, 11-12): a wheel over an item changes it only when the pointer was put there (it has
-- rested on it this long) and the page is not being scrolled (no scroll for this long); otherwise the page scrolls
local WHEEL_REST         = 0.25
local WHEEL_AFTER_SCROLL = 0.5

local IconRow = {}
ns.IconRow = IconRow

local function Report(err) geterrorhandler()(err) end
local function Call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok then Report(a) return nil end
	return a, b
end
local function Call4(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if not ok then Report(a) return nil end
	return a, b, c, d
end

-- ---------------------------------------------------------------------------
-- A plate (the button)
-- ---------------------------------------------------------------------------
local function NewPlate(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(PLATE, PLATE)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local plate = SP.Brand and SP.Brand.plate or { 5 / 255, 7 / 255, 10 / 255 }   -- #05070A, the totem boxes' plate
	b.plate = b:CreateTexture(nil, "BACKGROUND")
	b.plate:SetAllPoints(b)
	b.plate:SetColorTexture(plate[1], plate[2], plate[3], 1)
	b.icons = {}
	for i = 1, 3 do   -- one icon, or slices
		local t = b:CreateTexture(nil, "ARTWORK")
		t:Hide()
		b.icons[i] = t
	end
	-- hover: the plate's edge turns accent, as a control's border does
	b.hoverEdge = CreateFrame("Frame", nil, b)
	b.hoverEdge:SetAllPoints(b)
	b.hoverEdge:SetFrameLevel(b:GetFrameLevel() + 1)
	Core:MakeBorder(b.hoverEdge, "accent", 1)
	b.hoverEdge:Hide()
	-- its menu is open (or it is the lifted copy of a drag): a 2 px accentHi outline
	b.openEdge = CreateFrame("Frame", nil, b)
	b.openEdge:SetAllPoints(b)
	b.openEdge:SetFrameLevel(b:GetFrameLevel() + 2)
	Core:MakeBorder(b.openEdge, "accentHi", 2)
	b.openEdge:Hide()
	-- settings of its own: an accentHi square in the plate's top right corner, edged in plate black
	b.corner = CreateFrame("Frame", nil, b)
	b.corner:SetSize(CORNER, CORNER)
	b.corner:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	b.corner:SetFrameLevel(b:GetFrameLevel() + 3)
	local edge = b.corner:CreateTexture(nil, "ARTWORK")
	edge:SetAllPoints(b.corner)
	edge:SetColorTexture(plate[1], plate[2], plate[3], 1)
	local fill = b.corner:CreateTexture(nil, "OVERLAY")
	fill:SetPoint("TOPLEFT", b.corner, "TOPLEFT", 1, -1)
	fill:SetPoint("BOTTOMRIGHT", b.corner, "BOTTOMRIGHT", -1, 1)
	fill:SetColorTexture(Core:Color("accentHi"))
	b.corner:Hide()
	return b
end

-- the textures, as one icon or side by side slices, in the item's shade
local function PaintIcons(b, tex, n, on, learned)
	local shade = 1
	if not learned then shade = NOT_LEARNED_SHADE elseif not on then shade = HIDDEN_SHADE end
	local def = b.row and b.row.def
	for i = 1, 3 do
		local t = b.icons[i]
		if i <= n then
			t:ClearAllPoints()
			t:SetSize(ICON / n, ICON)
			t:SetPoint("TOPLEFT", b, "TOPLEFT", 2 + (i - 1) * ICON / n, -2)
			t:SetTexture(tex[i])
			local l, r, tp, bt
			if def and def.texCoords then l, r, tp, bt = Call4(def.texCoords, b.item, i) end
			if l then t:SetTexCoord(l, r, tp, bt)   -- a piece of an atlas
			else t:SetTexCoord(0.08 + 0.84 * (i - 1) / n, 0.08 + 0.84 * i / n, 0.08, 0.92) end
			t:SetDesaturated(not (on and learned))
			t:SetVertexColor(shade, shade, shade)
			t:Show()
		else
			t:Hide()
		end
	end
	-- def.overlay: a word over the icon, outlined so it reads on any art, dimmed with the icon
	local word = def and def.overlay and Call(def.overlay, b.item) or nil
	if word and word ~= "" then
		local o = b.overlay
		if not o then
			o = b:CreateFontString(nil, "OVERLAY")
			local path = Core.fonts.tiny:GetFont()
			o:SetFont(path, 9, "OUTLINE")
			o:SetPoint("CENTER", b, "CENTER", 0, 0)
			o:SetJustifyH("CENTER")
			b.overlay = o
		end
		o:SetText(word)
		o:SetTextColor(Core:ColorIf(on and learned, "text", "textDim"))
		o:Show()
	elseif b.overlay then
		b.overlay:Hide()
	end
	-- def.cornerMark (3.0.9.26): a short mark in the icon's bottom-right corner (a totem's copy: R1, R2...), white with
	-- a black outline in the bar's label font at the bar's size for this icon (SP:CopyMarkSize), as the bar draws it
	-- (every settings page's R1: Totem Bar > Bar and the Totem Wheel); dimmed with the icon
	local mark = def and def.cornerMark and Call(def.cornerMark, b.item) or nil
	if mark and mark ~= "" then
		local m = b.cornerMark
		if not m then
			m = b:CreateFontString(nil, "OVERLAY")
			m:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
			m:SetJustifyH("RIGHT")
			m:SetShadowOffset(0, 0)
			b.cornerMark = m
		end
		SP:SetSPFont(m, "labels", SP.CopyMarkSize and SP:CopyMarkSize(ICON) or 13, "OUTLINE", "Fonts\\ARIALN.TTF")
		m:SetText(mark)
		m:SetTextColor(Core:ColorIf(on and learned, "white", "textDim"))
		m:Show()
	elseif b.cornerMark then
		b.cornerMark:Hide()
	end
end

-- ---------------------------------------------------------------------------
-- The row
-- ---------------------------------------------------------------------------
local Proto = {}
local MT = { __index = Proto }

-- rows whose page locks in a fight (def.locked): a fight's start closes their menu and drops a drag
local lockedRows = {}
function IconRow.New(def)
	local row = setmetatable({ def = def, buttons = {}, list = {}, byKey = {}, tex = {}, scratch = {} }, MT)
	if def.locked then lockedRows[#lockedRows + 1] = row end
	return row
end

-- locked now (a fight): says why (def.onLocked) and answers true
function Proto:RefuseLocked()
	local def = self.def
	if not (def.locked and Call(def.locked)) then return false end
	Call(def.onLocked)
	return true
end

-- the menu's items, each change refused while locked (a menu left open into a fight, a key
-- pressed in it): its click, its slider and its submenu's items
local function Guard(row, items)
	if type(items) ~= "table" then return items end
	for _, it in ipairs(items) do
		if type(it) == "table" and not it.spGuarded then
			it.spGuarded = true
			local click = it.onClick
			if click then
				it.onClick = function(...)
					if row:RefuseLocked() then return false end
					return click(...)
				end
			end
			local sl = it.slider
			if sl and sl.set then
				local set = sl.set
				sl.set = function(...)
					if row:RefuseLocked() then return end
					return set(...)
				end
			end
			local sub = it.sub
			if sub then it.sub = function(...) return Guard(row, sub(...)) end end
		end
	end
	return items
end

local function CaptionText(def)
	local c = def.caption
	if type(c) == "function" then c = Call(c) end
	return c or ""
end

local function Learned(def, item)
	if not def.learned then return true end
	return Call(def.learned, item) and true or false
end

local function TooltipBody(row, item)
	local def = row.def
	if def.tooltip then return Call(def.tooltip, item) end
	if not Learned(def, item) then return "You haven't learned this yet. You can still set it up." end
	if def.hasOwn and Call(def.hasOwn, item) then return "It has settings of its own (right-click to see them)." end
	return "It uses the default settings (right-click to change them)."
end

-- def.under: the 2 px line under the plate, in its parts (dimmer while the item is gray)
function Proto:PaintUnder(b, item, lit)
	local cols = self.underCols
	if not cols then cols = {}; self.underCols = cols end
	local n = Call(self.def.under, item, cols) or 0
	local lines = b.underLines
	if not lines then lines = {}; b.underLines = lines end
	for i = 1, max(n, #lines) do
		local t = lines[i]
		if i <= n and type(cols[i]) == "table" then
			if not t then
				t = b:CreateTexture(nil, "ARTWORK")
				lines[i] = t
			end
			t:ClearAllPoints()
			t:SetSize(PLATE / n, 2)
			t:SetPoint("TOPLEFT", b, "BOTTOMLEFT", (i - 1) * PLATE / n, -UNDER_GAP)
			local c = cols[i]
			t:SetColorTexture(c[1] or 1, c[2] or 1, c[3] or 1, lit and 1 or 0.4)
			t:Show()
		elseif t then
			t:Hide()
		end
	end
end

function Proto:PaintButton(b)
	local item = b.item
	if not item then return end
	local def = self.def
	local on = Call(def.shown, item) and true or false
	local learned = Learned(def, item)
	local n = Call(def.textures, item, self.tex) or 0
	PaintIcons(b, self.tex, n, on, learned)
	if def.under then self:PaintUnder(b, item, on and learned) end
	b.corner:SetShown((def.hasOwn and Call(def.hasOwn, item)) and true or false)
	b.openEdge:SetShown(self.openKey == item.key)
	if b.label then
		local text, bright = Call(def.label, item)
		b.label:SetText(text or "")
		b.label:SetTextColor(Core:ColorIf(bright, "text", "textDim"))
		b.label:Show()
	end
	if b.mark then b.mark:SetShown((def.mark and Call(def.mark, item)) and true or false) end
	Core:AttachTooltip(b, item.name, TooltipBody(self, item), def.hint)
	if self.liftKey == item.key then self:PaintLifted(b) else b:SetAlpha(1) end
end

local BESIDE_GAP = 14     -- icons to the summary beside them
local BESIDE_MIN = 180    -- narrower than this: the summary goes under the icons

local function BesideText(def)
	local t = Call(def.beside)
	if type(t) ~= "string" then return "" end
	return t
end

function Proto:Repaint()
	if self.frame and self.frame.beside and self.def.beside then self.frame.beside:SetText(BesideText(self.def)) end
	for _, b in ipairs(self.buttons) do
		if b:IsShown() then self:PaintButton(b) end
	end
	if self.ghost and self.ghost:IsShown() and self.ghost.item then
		local def = self.def
		local n = Call(def.textures, self.ghost.item, self.tex) or 0
		PaintIcons(self.ghost, self.tex, n, Call(def.shown, self.ghost.item) and true or false, Learned(def, self.ghost.item))
	end
end

function Proto:ListChanged()
	local s = self.scratch
	wipe(s)
	Call(self.def.list, s)
	if #s ~= #self.list then return true end
	local laidGroups = self.def.group and self.laidGroups
	for i = 1, #s do
		if s[i].key ~= self.list[i].key then return true end
		if self.def.label and s[i].name ~= self.list[i].name then return true end   -- (a name under it: its height)
		-- (3.0.9.20) the same order, but an item in another group: laid out again. Ready Reminders' Grid with
		-- every spell hidden: the first spell shown kept its place in the list, so it stayed under Not Shown
		-- until the page was opened again (a player's report)
		if laidGroups and Call(self.def.group, s[i]) ~= laidGroups[i] then return true end
	end
	return false
end

-- a setting changed here: the icons repainted now, then the page (the preview).
-- keepMenu: the menu stays open, even if the page lays itself out again (it opens
-- again on the same rows)
function Proto:Changed(keepMenu)
	self:Repaint()
	local fn = self.onChanged
	if not fn then return end
	self.writing = keepMenu and true or false
	local ok, err = pcall(fn)
	self.writing = false
	if not ok then Report(err) end
end

-- a setting changed somewhere else (a profile, the setup tour): drawn again
function Proto:OnSettingsChanged()
	if not (self.frame and self.frame:IsVisible()) then return end
	if self:ListChanged() then
		local cfg = _G.ShamanPowerConfig
		if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
		return
	end
	self:Repaint()
	if self.openKey and ns.ContextMenu:IsOpen() then ns.ContextMenu:Refresh() end
end

-- path: the submenus to open again (after the page laid itself out)
function Proto:OpenMenu(key, path)
	local b = self.byKey[key]
	if not (b and b.item and b:IsVisible()) then return end
	if not self.def.menu then return end   -- (a row with no menu: clicks only)
	if not self.def.openLocked and self:RefuseLocked() then return end
	local item = b.item
	local icons = {}
	local n = Call(self.def.textures, item, self.tex) or 0
	for i = 1, n do icons[i] = self.tex[i] end
	self.openKey = key
	self:PaintButton(b)
	local row = self
	local coords   -- (def.texCoords: the header draws the same piece of the atlas)
	if self.def.texCoords then
		for i = 1, n do
			local l, r, t, bt = Call4(self.def.texCoords, item, i)
			if l then coords = coords or {}; coords[i] = { l, r, t, bt } end
		end
	end
	ns.ContextMenu:Open(b, {
		header = { text = item.name, icons = icons, texCoords = coords },
		element = self.def.menuElement and Call(self.def.menuElement, item) or nil,
		items = function()
			local items = Call(row.def.menu, item) or {}
			if row.def.locked then Guard(row, items) end
			return items
		end,
		onClose = function()
			if row.openKey == key then row.openKey = nil end
			row:Repaint()
		end,
	})
	if path and #path > 0 then ns.ContextMenu:ShowPath(path) end
end

-- ---------------------------------------------------------------------------
-- Drag: the item lifted, its place empty, a line where it lands
-- ---------------------------------------------------------------------------
-- where an index's plate sits in the row frame (top left, y down)
function Proto:SlotXY(i)
	local sx = self.slotX   -- (a laid-out row: gapBefore / group / under)
	if sx and sx[i] then return sx[i], self.slotY[i] end
	local per = self.perRow or 1
	local pitch, lineH = self.pitch or PITCH, self.lineH or PITCH
	return self.padX + (self.lead or 0) + ((i - 1) % per) * pitch, PAD_TOP + floor((i - 1) / per) * lineH
end

-- def.movable: the places a drag can land, the run of items that move (the rest keep theirs)
function Proto:MovableSpan()
	local def = self.def
	if not def.movable then return 1, #self.list + 1 end
	local first, last
	for i, item in ipairs(self.list) do
		if Call(def.movable, item) then
			first = first or i
			last = i
		end
	end
	if not first then return 1, 1 end
	return first, last + 1
end

function Proto:PaintLifted(b)
	for i = 1, 3 do b.icons[i]:Hide() end
	for _, t in ipairs(b.underLines or {}) do t:Hide() end
	b.corner:Hide()
	if b.label then b.label:Hide() end
	if b.mark then b.mark:Hide() end
	b:SetAlpha(LIFTED_ALPHA)
end

-- where the line for a place sits: at the left of it (after the last plate for the end).
-- lineY (a laid-out row, from GapAt): the line the cursor is on. A place between two lines is
-- both the end of the one and the start of the other: lineY says which to draw
function Proto:LineXY(gap, lineY)
	local n = #self.list
	local lx, ly
	local half = ((self.pitch or PITCH) - PLATE) / 2
	local startsLine = self.slotX and gap > 1 and gap <= n and self.slotY[gap] ~= self.slotY[gap - 1]
		and lineY ~= nil and lineY ~= self.slotY[gap - 1]
	if self.slotX and gap > 1 and not startsLine then
		-- (a laid-out row: right after the item before it, so a step apart doesn't move the line)
		lx, ly = self:SlotXY(gap - 1)
		local p = (self.def.label and self.pitch) or PITCH   -- (labeled tiles: half way to the next tile)
		lx = lx + PLATE + (p - PLATE) / 2 - 1
	elseif gap <= n then
		lx, ly = self:SlotXY(gap)
		lx = lx - half - 1
	else
		lx, ly = self:SlotXY(n)
		lx = lx + PLATE + half - 1
	end
	return lx, ly
end

-- the line where a drag lands: this row's own, or another row's lifted item over this one (dropTargets)
function Proto:ShowLine(gap, lineY)
	local f = self.frame
	if not f then return end
	gap = max(1, min(#self.list + 1, gap or 1))
	local lx, ly = self:LineXY(gap, lineY)
	local ins = self.insert
	if not ins then
		ins = f:CreateTexture(nil, "OVERLAY", nil, 7)
		ins:SetColorTexture(Core:Color("accentHi"))
		self.insert = ins
	end
	ins:ClearAllPoints()
	ins:SetSize(2, PLATE + 8)
	ins:SetPoint("TOPLEFT", f, "TOPLEFT", lx, -(ly - 4))
	ins:Show()
end

function Proto:HideLine()
	if self.insert then self.insert:Hide() end
end

-- the other rows a drag from this one can land on (def.dropTargets), none without it
local NO_TARGETS = {}
function Proto:DropTargets()
	local t = self.def.dropTargets and Call(self.def.dropTargets)
	return type(t) == "table" and t or NO_TARGETS
end

-- gap: the place it lands, 1 .. #list + 1 (before that item; #list + 1 = the end); lineY: the
-- line it is on (GapAt's second answer; nil: by the index alone).
-- x, y: the lifted copy's top left in the row frame (nil: over the line, as a still picture).
-- over: the other row the cursor is on (dropTargets): the copy sits above its plates, no line here
function Proto:ShowDrag(key, gap, lineY, x, y, over)
	local f = self.frame
	local from = self.byKey[key]
	if not (f and from and from.item) then return end
	local n = #self.list
	gap = max(1, min(n + 1, gap or 1))
	self.liftKey, self.dragGap = key, gap
	self:PaintButton(from)
	local g = self.ghost
	if not g then
		g = NewPlate(f)
		g:EnableMouse(false)
		self.ghost = g
	end
	g:SetParent(f)
	local level = f:GetFrameLevel() + 20
	if over and over.frame then level = max(level, over.frame:GetFrameLevel() + 20) end
	g:SetFrameLevel(level)
	g.item = from.item
	local def = self.def
	local cnt = Call(def.textures, from.item, self.tex) or 0
	PaintIcons(g, self.tex, cnt, Call(def.shown, from.item) and true or false, Learned(def, from.item))
	g.openEdge:Show()
	g.corner:Hide()
	local lx, ly = self:LineXY(gap, lineY)
	if not x then x, y = lx - PITCH / 2 + 10, ly - DRAG_LIFT end
	g:ClearAllPoints()
	g:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
	g:Show()
	-- the line: where it lands in this row; none while it is over another row, or when this
	-- row's own order never changes (dragOutOnly)
	if over or def.dragOutOnly then self:HideLine() else self:ShowLine(gap, lineY) end
end

function Proto:EndDrag()
	local key = self.liftKey
	self.liftKey, self.dragGap = nil, nil
	if self.ghost then self.ghost:Hide(); self.ghost.item = nil end
	self:HideLine()
	if self.over then self.over:HideLine() end
	self.over = nil
	if self.dragFrame then self.dragFrame:SetScript("OnUpdate", nil) end
	local b = key and self.byKey[key]
	if b then self:PaintButton(b) end
end

-- the cursor over the row frame: the place it would land, and (a laid-out row) the line it is on
function Proto:GapAt(cx, cy)
	local n = #self.list
	local gap, lineY
	if self.slotX then
		-- a laid-out row: the line nearest the cursor, then the first plate whose middle is right of it;
		-- a grouped row (the totems by element): only the lines of the lifted item's own group, unless
		-- a drag may cross groups (crossGroups: Ready Reminders' rows)
		local def = self.def
		local lg
		if def.group and self.liftKey and not def.crossGroups then
			for _, item in ipairs(self.list) do
				if item.key == self.liftKey then lg = Call(def.group, item) break end
			end
		end
		local best
		for i = 1, n do
			if lg == nil or Call(def.group, self.list[i]) == lg then
				local d = math.abs(cy - (self.slotY[i] + PLATE / 2))
				if not best or d < best then best, lineY = d, self.slotY[i] end
			end
		end
		local lastOnLine
		for i = 1, n do
			if self.slotY[i] == lineY then
				lastOnLine = i
				if not gap and cx < self.slotX[i] + PLATE / 2 then gap = i end
			end
		end
		gap = gap or ((lastOnLine or n) + 1)
	else
		local per = self.perRow or 1
		local pitch = self.pitch or PITCH
		local line = max(0, floor((cy - PAD_TOP) / (self.lineH or PITCH)))
		local col = floor((cx - self.padX - (self.lead or 0) + (pitch - PLATE) / 2 + pitch / 2) / pitch)
		col = max(0, min(per, col))
		gap = line * per + col + 1
	end
	local lo, hi = 1, n + 1
	if self.def.movable then lo, hi = self:MovableSpan() end
	gap = max(lo, min(hi, gap))
	-- def.snapGap: where the lifted item may land, by the page's own rule (3.0.9.14: Drop All before or after the totems)
	if self.def.snapGap and self.liftKey then
		for _, item in ipairs(self.list) do
			if item.key == self.liftKey then gap = Call(self.def.snapGap, item, gap) or gap break end
		end
	end
	return gap, lineY
end

-- the cursor in a frame's coordinates (top left, y down), and whether it is inside the frame
local function CursorIn(f)
	local scale = f:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	cx, cy = cx / scale, cy / scale
	local l, t = f:GetLeft() or 0, f:GetTop() or 0
	local x, y = cx - l, t - cy
	local inside = f:IsShown() and x >= 0 and y >= 0 and x <= (f:GetWidth() or 0) and y <= (f:GetHeight() or 0)
	return x, y, inside
end

function Proto:CursorInFrame()
	local x, y = CursorIn(self.frame)
	return x, y
end

-- the other row the cursor is over (def.dropTargets), and the cursor in its frame; nil over this
-- row or over none of them
function Proto:DropTargetAt()
	local targets = self:DropTargets()
	if #targets == 0 then return nil end
	local _, _, here = CursorIn(self.frame)
	if here then return nil end
	for _, t in ipairs(targets) do
		if t ~= self and t.frame then
			local x, y, over = CursorIn(t.frame)
			if over then return t, x, y end
		end
	end
	return nil
end

function Proto:StartDrag(b)
	local def = self.def
	if not (def.move and b.item) then return end
	if def.movable and not Call(def.movable, b.item) then return end
	if self:RefuseLocked() then return end
	if ns.ContextMenu:IsOpen() then ns.ContextMenu:Close() end
	local key = b.item.key
	b.dragging = true
	self.liftKey = key   -- (GapAt keeps a grouped row's drag in the item's own group from the first frame)
	local row = self
	local df = self.dragFrame
	if not df then df = CreateFrame("Frame", nil, self.frame); self.dragFrame = df end
	-- only while the mouse holds an item (nothing runs otherwise)
	df:SetScript("OnUpdate", function()
		local cx, cy = row:CursorInFrame()
		-- over another row (dropTargets): the copy follows the cursor there, that row shows the line
		local t, tx, ty = row:DropTargetAt()
		if row.over and row.over ~= t then row.over:HideLine() end
		row.over = t
		if t then
			row:ShowDrag(key, row.dragGap, nil, cx - PLATE / 2, cy - PLATE / 2, t)
			t:ShowLine(t:GapAt(tx, ty))
		else
			local gap, lineY = row:GapAt(cx, cy)
			row:ShowDrag(key, gap, lineY, cx - PLATE / 2, cy - PLATE / 2)
		end
	end)
	local cx, cy = self:CursorInFrame()
	local gap, lineY = self:GapAt(cx, cy)
	self:ShowDrag(key, gap, lineY, cx - PLATE / 2, cy - PLATE / 2)
end

function Proto:StopDrag(b)
	if not b.dragging then return end
	local key, gap = self.liftKey, self.dragGap
	local target, tx, ty = self:DropTargetAt()
	self:EndDrag()
	-- (the click that ends a drag is not a click on the item)
	C_Timer.After(0, function() b.dragging = nil end)
	if not (key and gap) then return end
	local def = self.def
	if self:RefuseLocked() then return end
	local from
	for i, item in ipairs(self.list) do if item.key == key then from = i break end end
	if not from then return end
	-- a drop on another row (dropTargets): the page's dropOut, then both rows drawn again
	if target then
		if def.dropOut then
			Call(def.dropOut, self.list[from], target, tx, ty)
			self:Changed(false)
			target:Changed(false)
			local cfg = _G.ShamanPowerConfig
			if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
		end
		return
	end
	if def.dragOutOnly then return end
	local to = gap
	if to > from then to = to - 1 end
	-- the same place in the list is no move, unless the def decides by where the cursor is
	-- (Ready Reminders' rows: the line under the cursor, which the list order does not say)
	if to == from and not (def.moveAlways and Call(def.moveAlways)) then return end
	Call(def.move, self.list[from], to)
	self:Changed(false)
	-- the new order: the row is laid out again in it (the page keeps its scroll); without
	-- this the icons stayed in the old order until the page was opened again
	if self:ListChanged() then
		local cfg = _G.ShamanPowerConfig
		if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
	end
end

-- ---------------------------------------------------------------------------
-- Clicks
-- ---------------------------------------------------------------------------
local function ButtonClick(b, button)
	local row, item = b.row, b.item
	if not (row and item) or b.dragging then return end
	-- the icon screens (IconScreen.lua, held for 3.1.0 and not loaded until then): the item's own screen
	if button == "LeftButton" and ns.IconScreen and ns.IconScreen:Wants(row) then
		ns.IconScreen:Open(row, item.key)
		return
	end
	if button == "RightButton" or row.def.clickMenu then
		row:OpenMenu(item.key)
		return
	end
	if row:RefuseLocked() then return end
	Call(row.def.toggle, item)
	row:Changed(false)
end

-- def.label: a name under the plate (wraps to the tile's width); def.mark: the green bar under it
local function AddLabel(b)
	if b.label then return end
	local fs = b:CreateFontString(nil, "OVERLAY")
	fs:SetFontObject(Core.fonts.rowDim)
	fs:SetJustifyH("CENTER")
	fs:SetJustifyV("TOP")
	fs:SetWordWrap(true)
	if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end   -- (a long word wraps too: never cut short)
	fs:SetPoint("TOP", b, "BOTTOM", 0, -NAME_GAP)
	b.label = fs
end
local function AddMark(b)
	if b.mark then return end
	local t = b:CreateTexture(nil, "OVERLAY")
	t:SetColorTexture(Core:Color("on"))
	t:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -MARK_GAP)
	t:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -MARK_GAP)
	t:SetHeight(MARK_H)
	t:Hide()
	b.mark = t
end

-- def.wheel: the page's scroll frame round a row, and when it last scrolled (one clock for every row)
local pageScrolledAt = 0
local function PageScroll(f)
	local p = f and f:GetParent()
	while p do
		if p.IsObjectType and p:IsObjectType("ScrollFrame") and p:GetScript("OnMouseWheel") then return p end
		p = p:GetParent()
	end
end
local function WatchPageScroll(sc)
	if not sc or sc.spIconRowWheel then return end
	sc.spIconRowWheel = true
	sc:HookScript("OnMouseWheel", function() pageScrolledAt = GetTime() end)
end
local function ButtonWheel(b, delta)
	local row, item = b.row, b.item
	local def = row and row.def
	local now = GetTime()
	if item and def and def.wheel and not row.liftKey and b.spEnterAt and now - b.spEnterAt >= WHEEL_REST
		and now - pageScrolledAt >= WHEEL_AFTER_SCROLL then
		local ok, done = pcall(def.wheel, item, delta)
		if not ok then Report(done) end
		if ok and done then
			row:Changed(false)
			Core:RefreshTooltipFor(b)   -- (it names the new one)
			return
		end
	end
	-- not now, or not this item's: the page scrolls, as the wheel does everywhere else on it
	local sc = PageScroll(b)
	local fn = sc and sc:GetScript("OnMouseWheel")
	if fn then
		pageScrolledAt = now
		fn(sc, delta)
	end
end

function Proto:NewButton(parent)
	local b = NewPlate(parent)
	b.row = self
	b:SetScript("OnClick", ButtonClick)
	b:SetScript("OnEnter", function(s) s.hoverEdge:Show(); s.spEnterAt = s.spEnterAt or GetTime() end)
	b:SetScript("OnLeave", function(s) s.hoverEdge:Hide(); s.spEnterAt = nil end)
	if self.def.wheel then b:SetScript("OnMouseWheel", ButtonWheel) end
	if self.def.move then
		b:RegisterForDrag("LeftButton")
		b:SetScript("OnDragStart", function(s) s.row:StartDrag(s) end)
		b:SetScript("OnDragStop", function(s) s.row:StopDrag(s) end)
	end
	if self.def.label then AddLabel(b) end
	if self.def.mark then AddMark(b) end
	return b
end

-- def.add: the "+" tile after the items (a 1 px edge, an accentHi cross, its name under it)
local function AddClick(b, button)
	local row = b.row
	if not row or button ~= "LeftButton" then return end
	if row:RefuseLocked() then return end
	local add = row.def.add
	if add then Call(add.click) end
	row:Changed(false)
end

function Proto:NewAddButton(parent)
	local b = NewPlate(parent)
	b.row = self
	b.edge = CreateFrame("Frame", nil, b)
	b.edge:SetAllPoints(b)
	Core:MakeBorder(b.edge, "border", 1)
	for i = 1, 2 do   -- (the plate's own icon textures, as the cross)
		local t = b.icons[i]
		t:SetColorTexture(Core:Color("accentHi"))
		t:ClearAllPoints()
		t:SetPoint("CENTER", b, "CENTER", 0, 0)
		t:Show()
	end
	b.icons[1]:SetSize(PLUS_LEN, 2)
	b.icons[2]:SetSize(2, PLUS_LEN)
	b:SetScript("OnClick", AddClick)
	b:SetScript("OnEnter", function(s) s.hoverEdge:Show() end)
	b:SetScript("OnLeave", function(s) s.hoverEdge:Hide() end)
	if self.def.label then AddLabel(b) end
	return b
end

-- ---------------------------------------------------------------------------
-- ns.CustomRows: drawn by Window.lua's page packer, released on every redraw
-- ---------------------------------------------------------------------------
local function OpenQueued(row)
	local q = row.queued
	row.queued = nil
	if q then row:OpenMenu(q.key, q.path) end
end

-- def.gapBefore / group / under: each item's place worked out here (SlotXY reads it). Returns
-- the icons' height, or nil for a plain row (placed by index, exactly as before)
function Proto:LayOut(f, list, width, padX)
	local def = self.def
	if not (def.gapBefore or def.group or def.under) then
		self.slotX, self.slotY = nil, nil
		return nil
	end
	local sx, sy = self.slotX or {}, self.slotY or {}
	wipe(sx); wipe(sy)
	self.slotX, self.slotY = sx, sy
	local laidGroups = self.laidGroups or {}   -- (3.0.9.20) each item's group as laid out: ListChanged compares
	wipe(laidGroups)
	self.laidGroups = laidGroups
	local lead = def.group and (tonumber(def.groupLabelWidth) or 0) or 0
	local groupGap = def.group and (tonumber(def.groupGap) or 0) or 0
	local step = PITCH + (def.under and UNDER_ROOM or 0)
	-- labeled tiles (the Loadouts row's groups): a tile's width apart, a line as tall as its names
	-- (Render lays the row out again once the names are measured: self.lineH)
	local tile = def.label and (self.pitch or PITCH) or nil
	if tile then step = self.lineH or (PLATE + NAME_GAP + 28 + LABEL_LINE_GAP) end
	local tileLead = tile and (self.lead or 0) or 0
	local room = max(PLATE, width - padX * 2 - lead)
	local addKey, addDone = self.addShown and def.addGroup, false
	local labels = self.groupLabels
	if not labels then labels = {}; self.groupLabels = labels end
	local used = 0
	local yy, xx, n, prev = PAD_TOP, 0, 0, nil
	local count = #list
	-- def.addGroup: the + tile at the end of that group's line(s)
	local function PlaceAdd()
		if n > 0 and xx + (tile or PLATE) > room then yy = yy + step; xx, n = 0, 0 end
		-- nothing else in the row (no loadouts, no groups): no label beside it, so it starts at the left edge
		sx[count + 1], sy[count + 1] = padX + (count == 0 and 0 or lead + tileLead) + xx, yy
		xx = xx + (tile or PITCH)
		n = n + 1
		addDone = true
	end
	for i, item in ipairs(list) do
		local g = def.group and Call(def.group, item)
		laidGroups[i] = g
		local newGroup = def.group and (i == 1 or g ~= prev)
		if newGroup and addKey and not addDone and i > 1 and prev == addKey then PlaceAdd() end
		local gap = (n > 0 and def.gapBefore) and (tonumber(Call(def.gapBefore, item)) or 0) or 0
		if i > 1 and (newGroup or (n > 0 and xx + gap + (tile or PLATE) > room)) then
			yy = yy + step + (newGroup and groupGap or 0)
			xx, n, gap = 0, 0, 0
		end
		if newGroup and def.groupLabel then
			used = used + 1
			local h = labels[used]
			if not h then h = CreateFrame("Frame", nil, f); labels[used] = h end
			h:SetParent(f)
			h:SetSize(max(1, lead), PLATE)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", f, "TOPLEFT", padX, -yy)
			h:Show()
			Call(def.groupLabel, h, g)
		end
		prev = g
		xx = xx + gap
		sx[i], sy[i] = padX + lead + tileLead + xx, yy
		xx = xx + (tile or PITCH)
		n = n + 1
	end
	if addKey and not addDone and (prev == addKey or count == 0) then PlaceAdd() end
	-- def.add's tile: under the groups on a line of its own (a row of lines), else after the last item
	if self.addShown and not addDone then
		if def.group then
			if count > 0 then yy = yy + step + groupGap end
			sx[count + 1], sy[count + 1] = padX + lead, yy
		else
			if n > 0 and xx + PLATE > room then yy = yy + step; xx = 0 end
			sx[count + 1], sy[count + 1] = padX + lead + xx, yy
		end
	end
	for i = used + 1, #labels do labels[i]:Hide() end
	if tile then return (yy - PAD_TOP) + step - LABEL_LINE_GAP end
	return (yy - PAD_TOP) + PLATE + (def.under and UNDER_ROOM or 0)
end

function Proto:Render(body, x, y, width, onChanged)
	self.onChanged = onChanged
	-- the menu closes with the settings window (hooked once: never SetScript on it)
	if not self.hooked and _G.ShamanPowerConfigUIFrame then
		self.hooked = true
		local row = self
		_G.ShamanPowerConfigUIFrame:HookScript("OnHide", function()
			row.reopen = nil
			if row.liftKey then row:EndDrag() end
			if row.openKey and ns.ContextMenu:IsOpen() then ns.ContextMenu:Close() end
		end)
	end

	local f = self.frame
	if not f then
		f = CreateFrame("Frame", nil, body)
		f.caption = f:CreateFontString(nil, "OVERLAY")
		f.caption:SetFontObject(Core.fonts.caption)
		f.caption:SetJustifyH("LEFT")
		f.caption:SetWordWrap(true)
		f.spNoCull = true
		self.frame = f
	end
	f:SetParent(body)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", body, "TOPLEFT", x or 0, -(y or 0))
	f:SetWidth(width)
	f:Show()
	if self.def.wheel then WatchPageScroll(PageScroll(f)) end   -- (def.wheel: when the page last scrolled)

	local list = self.list
	wipe(list)
	Call(self.def.list, list)
	wipe(self.byKey)
	local def = self.def
	local padX = PAD_X + (ns.Widgets and tonumber(ns.Widgets.CARD_INSET) or 0)   -- in line with the rows' labels
	-- def.label: tiles (the plate centered, its name under it); otherwise plates 4 px apart
	local labeled = def.label and true or false
	local pitch = labeled and (tonumber(def.tileWidth) or TILE_W) or PITCH
	local lead = labeled and floor((pitch - PLATE) / 2) or 0
	local add = def.add
	local addShown = (add and (add.shown == nil or Call(add.shown))) and true or false
	local slots = #list + (addShown and 1 or 0)
	local perRow
	if labeled then
		perRow = max(1, floor((width - padX * 2) / pitch))
	else
		perRow = max(1, floor((width - padX * 2 + (PITCH - PLATE)) / PITCH))
	end
	self.padX, self.perRow, self.pitch, self.lead = padX, perRow, pitch, lead
	self.addShown = addShown
	local laid = self:LayOut(f, list, width, padX)   -- (gapBefore / group / under: each item's own place)
	for i, item in ipairs(list) do
		local b = self.buttons[i] or self:NewButton(f)
		self.buttons[i] = b
		b.item = item
		self.byKey[item.key] = b
	end
	for i = #list + 1, #self.buttons do
		local b = self.buttons[i]
		b.item = nil
		b:Hide()
	end
	local ab = self.addButton
	if addShown and not ab then
		ab = self:NewAddButton(f)
		self.addButton = ab
	end
	-- the names first (a line of tiles is as tall as its tallest name)
	local nameH = 0
	if labeled then
		for i, item in ipairs(list) do
			local b = self.buttons[i]
			b.label:SetWidth(pitch - 4)
			b.label:SetText((Call(def.label, item)) or "")
			nameH = max(nameH, b.label:GetStringHeight() or 0)
		end
		if addShown then
			ab.label:SetWidth(pitch - 4)
			ab.label:SetText(add.name or "")
			nameH = max(nameH, ab.label:GetStringHeight() or 0)
		end
		nameH = ceil(nameH)
		self.lineH = PLATE + NAME_GAP + nameH + LABEL_LINE_GAP
		if def.group then laid = self:LayOut(f, list, width, padX) end   -- (grouped tiles: again, at the names' height)
	else
		self.lineH = PITCH
	end
	for i in ipairs(list) do
		local b = self.buttons[i]
		b:ClearAllPoints()
		local bx, by = self:SlotXY(i)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", bx, -by)
		-- the name is part of the tile: a click or a hover on it is one on the icon
		if labeled and b.SetHitRectInsets then b:SetHitRectInsets(0, 0, 0, -(NAME_GAP + nameH)) end
		b:Show()
	end
	if ab then
		if addShown then
			ab:ClearAllPoints()
			local bx, by = self:SlotXY(#list + 1)
			ab:SetPoint("TOPLEFT", f, "TOPLEFT", bx, -by)
			if ab.label then
				ab.label:SetTextColor(Core:Color("textDim"))
				if ab.SetHitRectInsets then ab:SetHitRectInsets(0, 0, 0, -(NAME_GAP + nameH)) end
			end
			Core:AttachTooltip(ab, add.name, add.tip, add.hint)
			ab:Show()
		else
			Core:HideTooltipFor(ab)
			ab:Hide()
		end
	end
	local iconsH = laid
	if iconsH then
		-- (a laid-out row: SlotXY placed each item above)
	elseif labeled then
		iconsH = max(1, ceil(slots / perRow)) * self.lineH - LABEL_LINE_GAP
	else
		iconsH = max(1, ceil(slots / perRow)) * PITCH - (PITCH - PLATE)
	end
	-- def.empty: no items, an empty plate with the hint beside it
	if f.empty then f.empty:Hide(); f.hint:Hide() end
	if self.def.empty and #list == 0 then
		if not f.empty then
			f.empty = CreateFrame("Frame", nil, f)
			f.empty:SetSize(PLATE, PLATE)
			local plate = SP.Brand and SP.Brand.plate or { 5 / 255, 7 / 255, 10 / 255 }
			local t = f.empty:CreateTexture(nil, "BACKGROUND")
			t:SetAllPoints(f.empty)
			t:SetColorTexture(plate[1], plate[2], plate[3], 0.6)
			Core:MakeBorder(f.empty, "border", 1)
			f.hint = f:CreateFontString(nil, "OVERLAY")
			f.hint:SetFontObject(Core.fonts.rowDim)
			f.hint:SetJustifyH("LEFT")
			f.hint:SetWordWrap(true)
		end
		f.empty:ClearAllPoints()
		f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", padX, -PAD_TOP)
		f.empty:Show()
		local hint = self.def.empty
		if type(hint) == "function" then hint = Call(hint) end
		f.hint:SetWidth(max(60, width - padX * 2 - PLATE - BESIDE_GAP))
		f.hint:SetText(hint or "")
		local hh = ceil(f.hint:GetStringHeight())
		f.hint:ClearAllPoints()
		f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", padX + PLATE + BESIDE_GAP, -(PAD_TOP + max(0, floor((PLATE - hh) / 2))))
		f.hint:Show()
		iconsH = max(PLATE, hh)
	end
	-- the summary beside the icons (def.beside): right of the last one when it fits, else under them
	if self.def.beside then
		if not f.beside then
			f.beside = f:CreateFontString(nil, "OVERLAY")
			f.beside:SetFontObject(Core.fonts.rowDim)
			f.beside:SetJustifyH("LEFT")
			f.beside:SetJustifyV("TOP")
			f.beside:SetWordWrap(true)
			f.beside:SetSpacing(3)
		end
		local b = f.beside
		b:SetText(BesideText(self.def))
		b:ClearAllPoints()
		local left = padX + lead + (min(slots, perRow) - 1) * pitch + PLATE + BESIDE_GAP
		if not laid and slots <= perRow and width - padX - left >= BESIDE_MIN then
			b:SetWidth(width - padX - left)
			local bh = ceil(b:GetStringHeight())
			b:SetPoint("TOPLEFT", f, "TOPLEFT", left, -(PAD_TOP + max(0, floor((iconsH - bh) / 2))))
			iconsH = max(iconsH, bh)
		else
			b:SetWidth(width - padX * 2)
			b:SetPoint("TOPLEFT", f, "TOPLEFT", padX, -(PAD_TOP + iconsH + CAPTION_GAP))
			iconsH = iconsH + CAPTION_GAP + ceil(b:GetStringHeight())
		end
		b:Show()
	elseif f.beside then
		f.beside:Hide()
	end
	f.caption:ClearAllPoints()
	f.caption:SetPoint("TOPLEFT", f, "TOPLEFT", padX, -(PAD_TOP + iconsH + CAPTION_GAP))
	f.caption:SetWidth(width - padX * 2)
	f.caption:SetText(CaptionText(self.def))
	local h = PAD_TOP + iconsH + CAPTION_GAP + ceil(f.caption:GetStringHeight()) + PAD_BOTTOM
	f:SetHeight(h)
	self:Repaint()

	-- a menu to open: asked for (OpenMenu from elsewhere), or open before the page laid
	-- itself out after one of its own choices. Next frame: the icons are placed.
	local r = self.reopen
	self.reopen = nil
	if r and (not r.at or GetTime() - r.at < 2) and self.byKey[r.key] then
		self.queued = r
		local row = self
		C_Timer.After(0, function() OpenQueued(row) end)
	end
	return f, h + ROW_GAP
end

function Proto:Release()
	if self.liftKey then self:EndDrag() end
	if self.openKey and ns.ContextMenu:IsOpen() then
		-- a redraw made by one of the menu's own choices: open it again when drawn
		if self.writing then self.reopen = { key = self.openKey, path = ns.ContextMenu:OpenPath() } end
		ns.ContextMenu:Close()
	elseif self.queued then
		self.reopen = self.queued   -- drawn twice in one go: it still opens after the second
	end
	self.openKey, self.queued = nil, nil
	if self.frame then self.frame:Hide() end
	for _, b in ipairs(self.buttons) do
		Core:HideTooltipFor(b)
		b.hoverEdge:Hide()
	end
	if self.addButton then
		Core:HideTooltipFor(self.addButton)
		self.addButton.hoverEdge:Hide()
	end
end

-- open an item's menu once the page is drawn (the page is opened by the caller)
function Proto:QueueMenu(key, path)
	self.reopen = { key = key, at = GetTime(), path = path }
end

-- a fight starts: the locked rows' menus close and a drag in progress is dropped (made at load).
-- A row with def.openLocked keeps its menu open and draws it again (gray, saying why) once the
-- lock is on, and again when the fight ends
do
	local function RepaintOpen()
		for _, row in ipairs(lockedRows) do
			if row.def.openLocked and row.openKey and ns.ContextMenu:IsOpen() then ns.ContextMenu:Refresh() end
		end
	end
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_REGEN_DISABLED")
	w:RegisterEvent("PLAYER_REGEN_ENABLED")
	w:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			RepaintOpen()
			return
		end
		local later = false
		for _, row in ipairs(lockedRows) do
			if row.liftKey then
				local b = row.byKey[row.liftKey]
				row:EndDrag()
				if b then b.dragging = nil end
			end
			if row.openKey and ns.ContextMenu:IsOpen() then
				if row.def.openLocked then later = true else ns.ContextMenu:Close() end
			end
		end
		-- (the lock is on from the next frame: the event comes just before it)
		if later then C_Timer.After(0, RepaintOpen) end
	end)
end

-- ---------------------------------------------------------------------------
-- Menu rows: the value column shows the item's value (accentHi when it is its own)
-- ---------------------------------------------------------------------------
local Menu = {}
IconRow.Menu = Menu

local function OnOffText(v) if v then return "On" end return "Off" end
function Menu.LabelOf(list, v)
	for _, c in ipairs(list) do if c[1] == v then return c[2] end end
	return list[1] and list[1][2] or ""
end

-- get() -> value, own;  set(v) -> keep the menu open (true) or close it
-- 3.0.9: `pic` / `words` are picture hints for the icon's own screen (IconScreen.lua): a list
-- entry's 4th field is that choice's picture, `pic` the fallback; the menus ignore them
function Menu.Choice(text, list, get, set, tip, pic)
	return {
		text = text, tip = tip, pic = pic,
		value = function()
			local v, own = get()
			return Menu.LabelOf(list, v), own and true or false
		end,
		sub = function()
			local cur = get()
			local items = {}
			for _, c in ipairs(list) do
				local v = c[1]
				items[#items + 1] = { text = c[2], selected = cur == v, tip = c[3], pic = c[4], onClick = function() return set(v) end }
			end
			return items
		end,
	}
end

-- pic: the picture when ON (the screen shows the plain icon, its check corner off, when OFF)
function Menu.OnOff(text, get, set, tip, pic)
	local e = Menu.Choice(text, { { true, "On" }, { false, "Off" } },
		function() local v, own = get(); return v and true or false, own end, set, tip)
	e.pic = pic
	return e
end

function Menu.Slider(text, lo, hi, step, get, set, format, isPercent, tip, pic)
	return {
		text = text, tip = tip, pic = pic,
		slider = {
			min = lo, max = hi, step = step, isPercent = isPercent,
			get = function() return (get()) end,
			set = set,
			format = format,
		},
	}
end

-- words: a short line after the card's title on the icon's screen
function Menu.Group(text, rows, tip, value, words)
	return { text = text, tip = tip, value = value, words = words, sub = function() return rows() end }
end

Menu.OnOffText = OnOffText
