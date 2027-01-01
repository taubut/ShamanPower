-- ShamanPower_Config :: WheelIcons
-- (3.0.9.24, A139) Settings > Bars > Totem Wheel, drawn as Ready Reminders' Icons tab is (the owner, 12-17: "we need it
-- more like how ready reminders works, where we show the 3 or 4 wheels that players can use. add ALL the totems to the
-- bottom and let players drag them to the wheels. AND ALLOW THE SAME TOTEM ON MULTIPLE WHEELS!!!"; "MAKE IT EASY TO
-- USE!!! INCLUDE IMAGES AND THINGS IF NEEDED SO THE PLAYER CAN JUST SELECT WHAT THEY WANT!"):
--   * YOUR WHEELS (wheelRows): the four wheels, one line each: its name and key on the left (click: its menu), its
--     totems in the order they go round the ring. Drag along a wheel: its place; onto another wheel: moved there; down
--     to All Your Totems: off that wheel.
--   * ALL YOUR TOTEMS (wheelPool): every totem by element. Drag one up onto a wheel: it stays here too, so the same
--     totem goes on as many wheels as the player likes. A green line under it: it's on a wheel.
--   * LOOK (wheelLook): picked by picture, each card a small wheel drawn from the ring's own pieces.
--   * (3.0.9.26, Hot Dork) + Add a Wheel under the last wheel, as Ready Reminders' + Add a Row; an added wheel's menu
--     has Delete This Wheel, as a row's has Delete Row. Its key box: Keys (SP.TotemWheelKeyBoxes, below).
--   * (3.0.9.26, Diex1000) YOUR SPELLS (wheelSpells) and YOUR ITEMS (wheelItems) under All Your Totems: the same rows,
--     dragged onto the wheels the same way (NewPool, below).
-- The settings and the ring are the Totem Wheel module's (ShamanPower_TotemWheel: SP.Wheels).
local _, ns = ...
local Core = ns.Core
local SP = ShamanPower
if not (Core and SP and ns.IconRow) then return end

local SEP = { separator = true }
local Menu = ns.IconRow.Menu
local GUTTER = 98     -- the line names' room, as Ready Reminders' rows have it
local PLATE = 40      -- the icon row's plate (IconRow.lua)
local ELEM = { "Earth", "Fire", "Water", "Air" }
local function WH() return SP.Wheels end
-- (3.0.9.26) a slot's key: a totem, a spell or an item (the module reads it: SP.Wheels.ParseKey)
local function TotemIcon(key) return WH().KeyIcon(key) end
local function TotemName(key) return WH().KeyName(key) end
local function Knows(key) return WH().KeyReady(key) end
local function IsItem(key) return WH().ParseKey(key) == "item" end

local Row, Pool, Spells, Items
local function Redraw()
	if Row then Row:Changed(false) end
	if Pool then Pool:Changed(false) end
	if Spells then Spells:Changed(false) end
	if Items then Items:Changed(false) end
end

-- a wheel's rename box (Ready Reminders' row rename, the same dialog)
local function NameBox(w)
	local name = WH().Name(w)
	return SP:ShowSPDialog({
		key = "totemWheelName",
		title = "Rename wheel",
		text = "A new name for " .. name .. ". It shows beside the wheel here, in the wheel's middle and on its key.",
		input = { text = name, maxLetters = 24 },
		buttons = {
			{ text = "Rename", onClick = function(dialog)
				local v = dialog and dialog.GetInput and dialog:GetInput() or ""
				v = tostring(v or ""):match("^%s*(.-)%s*$") or ""
				WH().Cfg(w).name = (v ~= "" and v ~= ("Wheel " .. w)) and v or nil
				WH().Changed()
				Redraw()
			end },
			{ text = "Cancel" },
		},
	})
end
-- a wheel's own settings: its name, Turn On and what letting go does (its name's click, a totem's right-click)
local function WheelMenuItems(w)
	local W = WH()
	local t = {}
	t[#t + 1] = { text = "Rename...", tip = "Rename this wheel.", onClick = function() NameBox(w); return false end }
	t[#t + 1] = Menu.OnOff("Turn On", function() return W.On(w) end,
		function(v) if v then W.Cfg(w).on = nil else W.Cfg(w).on = false end; W.Changed(); Redraw(); return true end,
		"Off: its key does nothing.")
	t[#t + 1] = Menu.OnOff("Cast On Release", function() return W.CastOn(w) end,
		function(v) if v then W.Cfg(w).cast = nil else W.Cfg(w).cast = false end; W.Changed(); return true end,
		"Letting go over a totem drops it.")
	t[#t + 1] = Menu.OnOff("Set As Main Totem", function() return W.MainOn(w) end,
		function(v) W.Cfg(w).main = v and true or nil; W.Changed(); return true end,
		"Letting go over a totem makes it that element's totem on your totem bar.")
	t[#t + 1] = SEP
	t[#t + 1] = { text = "Take Every Totem Off", disabled = #W.Cfg(w).totems == 0,
		onClick = function() W.ClearWheel(w); Redraw(); return false end }
	-- (3.0.9.26) a wheel added with + Add a Wheel goes the way a Ready Reminders row does (Wheels 1-4 stay: their
	-- keys are in WoW's Key Bindings; Turn On turns one off)
	if W.IsAdded and W.IsAdded(w) then
		t[#t + 1] = { text = "Delete This Wheel", tip = "The wheel and its key go. Its totems, spells and items stay in the"
			.. " lists below.",
			onClick = function()
				if InCombatLockdown() then
					print("|cff0070ddShamanPower|r: |cffe64a4aThe wheels can't change in combat - try again after the fight.|r")
					return false
				end
				W.DeleteWheel(w); Redraw(); return false
			end }
	end
	return t
end
local function WheelMenu(w, holder)
	ns.ContextMenu:Open(holder, { header = { text = WH().Name(w) }, items = function() return WheelMenuItems(w) end })
end
local function Label(holder, text, sub)
	if not holder.nameText then
		holder.nameText = holder:CreateFontString(nil, "OVERLAY")
		holder.nameText:SetFontObject(Core.fonts.section)
		holder.nameText:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -8)
		holder.nameText:SetJustifyH("LEFT")
		holder.nameText:SetWidth(GUTTER - 6)
		holder.nameText:SetWordWrap(true)   -- (3.0.9.26: a long name or spellbook tab wraps, never cut)
		holder.keyText = holder:CreateFontString(nil, "OVERLAY")
		holder.keyText:SetFontObject(Core.fonts.small)
		holder.keyText:SetPoint("TOPLEFT", holder.nameText, "BOTTOMLEFT", 0, -3)
		holder.keyText:SetJustifyH("LEFT")
	end
	holder.nameText:SetText(text)
	holder.keyText:SetText(sub or "")
end

-- where a drop lands on Your Wheels: the wheel whose line is nearest the cursor, and the place on it (cx, cy in the
-- row's frame, top left, y down, as its SlotXY)
local function DropAt(cx, cy, skipKey)
	local sx, sy, list = Row.slotX, Row.slotY, Row.list
	if not (sx and sy and list) then return nil end
	local lineY, best
	for i = 1, #list do
		local d = math.abs(cy - (sy[i] + PLATE / 2))
		if not best or d < best then best, lineY = d, sy[i] end
	end
	if lineY == nil then return nil end
	local w, at = nil, 1
	for i = 1, #list do
		if sy[i] == lineY then
			local x = list[i]
			w = w or x.w
			if not x.isEmpty and x.key ~= skipKey and cx >= sx[i] + PLATE / 2 then at = at + 1 end
		end
	end
	return w, at
end

-- (3.0.9.26, Vaxum on Discord 12-29: "the right-click options don't allow picking a rank at all"; mockup A147) a
-- totem spot's Rank, for that spot on that wheel only: Highest (the totem's own Rank from its Totem Bar menu, as
-- before) or one of the ranks you know. Built like the Totem Bar menu's Rank (TotemBarIcons.lua RankRow).
local function RankRow(item)
	local W = WH()
	local kind, e, i = W.ParseKey(item.tk)
	if kind ~= "totem" then return nil end
	local ranks, top = W.TotemRanks(e, i)
	if not ranks or top < 1 then return nil end
	local function set(n)
		W.SetSpotRank(item.w, item.pos, n)
		if InCombatLockdown() then print("|cff0070ddShamanPower|r: The new rank is used once the fight ends.") end
		Redraw()
		return false
	end
	return {
		text = "Rank",
		tip = "The rank this spot casts, on this wheel only. Highest: the totem's own Rank (its Totem Bar menu). Put the"
			.. " totem on the wheel again for a second spot at another rank.",
		words = "cast a lower rank to save mana",
		pic = { kind = "none" },
		value = function()
			local cur = W.SpotRank(item.w, item.pos)
			if cur then return "Rank " .. cur, true end
			return "Highest", false
		end,
		sub = function()
			local cur = W.SpotRank(item.w, item.pos)
			-- what Highest casts now: the totem's own Rank (Totem Bar menu), else the highest you know
			local own = top
			local id = SP:GetTotemSpell(e, i)
			if id and SPCompat.TotemPickedRank then own = select(2, SPCompat.TotemPickedRank(id)) or top end
			local list = { { text = "Highest", selected = cur == nil,
				value = function() return "Rank " .. own, false end,
				tip = "The totem's own Rank, from its Totem Bar menu (the highest you know unless you picked one there).",
				onClick = function() return set(nil) end }, SEP }
			for n = 1, top do
				list[#list + 1] = { text = "Rank " .. n, selected = cur == n, onClick = function() return set(n) end }
			end
			return list
		end,
	}
end

-- ---------------------------------------------------------------------------
-- YOUR WHEELS
-- ---------------------------------------------------------------------------
Row = ns.IconRow.New({
	caption = "|cff3FA9F5DRAG|r a totem along its wheel to change its place on the ring (the first sits at the top), onto"
		.. " another wheel to move it, or down to All Your Totems to take it off. |cff3FA9F5CLICK|r a wheel's name for its"
		.. " name and what letting go does. |cff3FA9F5RIGHT-CLICK|r a totem for its settings. Each wheel's key: Keys,"
		.. " below.",
	hint = "Drag: its place, another wheel, or off\nRight-click: its settings",
	list = function(out)
		local W = WH()
		if not W then return end
		for _, w in ipairs(W.Ids()) do
			local totems = W.Cfg(w).totems
			-- (3.0.9.26) by spot: the same totem may be on a wheel twice, at two ranks
			for pos, key in ipairs(totems) do
				local rank = W.KeyRankCast(key)   -- (the rank it casts: R1 as on the ring)
				out[#out + 1] = { key = w .. "|" .. pos .. "|" .. key, w = w, pos = pos, tk = key, rank = rank,
					name = TotemName(key) .. (rank and (" (Rank " .. rank .. ")") or "") }
			end
			if #totems == 0 then out[#out + 1] = { key = "empty" .. w, w = w, isEmpty = true, name = W.Name(w) } end
		end
	end,
	textures = function(item, out)
		if item.isEmpty then return 0 end
		out[1] = TotemIcon(item.tk)
		return 1
	end,
	shown = function(item) return WH().On(item.w) end,
	learned = function(item) if item.isEmpty then return true end return Knows(item.tk) end,
	tooltip = function(item)
		local W = WH()
		if item.isEmpty then return W.Name(item.w) .. " has no totems yet: drag some up from All Your Totems." end
		local t = item.name .. ": on " .. W.Name(item.w) .. "."
		if not W.On(item.w) then t = t .. " " .. W.Name(item.w) .. " is turned off (click its name)." end
		if not Knows(item.tk) then
			if IsItem(item.tk) then t = t .. " It isn't in your bags right now: it shows on the wheel once it is."
			else t = t .. " You haven't learned it yet: it shows on the wheel once you do." end
		end
		return t
	end,
	group = function(item) return item.w end,
	groupLabelWidth = GUTTER,
	groupGap = 6,
	groupLabel = function(holder, w)
		local W = WH()
		local k = GetBindingKey(W.Action(w))
		Label(holder, W.Name(w), k and ("|cffFFD100" .. k .. "|r") or "|cffffa040No key|r")
		holder.spWheel = w
		if not holder.spClick then
			holder.spClick = true
			holder:EnableMouse(true)
			holder:SetScript("OnMouseUp", function(h) if h.spWheel then WheelMenu(h.spWheel, h) end end)
			Core:AttachTooltip(holder, "This wheel", "Its name, Turn On, Cast On Release, Set As Main Totem.", "Click: its settings")
		end
	end,
	-- (3.0.9.26, Vaxum) a spot at a fixed rank: R1 in its icon's corner (mockup A147), as Totem Bar > Bar marks a copy
	cornerMark = function(item) if item.rank then return "R" .. item.rank end return nil end,
	menu = function(item)
		if item.isEmpty then return WheelMenuItems(item.w) end
		local name = WH().Name(item.w)
		local r = { { text = "Take It Off " .. name, onClick = function() WH().RemoveSpot(item.w, item.pos); Redraw(); return false end } }
		local rank = RankRow(item)
		if rank then r[#r + 1] = rank end
		r[#r + 1] = SEP
		r[#r + 1] = { text = name, label = true }
		for _, x in ipairs(WheelMenuItems(item.w)) do r[#r + 1] = x end
		return r
	end,
	moveAlways = function() return true end,   -- (a drop onto an empty wheel lands where the list order calls "no move")
	move = function(item)
		if item.isEmpty or InCombatLockdown() then return end
		local cx, cy = Row:CursorInFrame()
		if not (cx and cy) then return end
		local w, at = DropAt(cx, cy, item.key)   -- (its own place not counted: it comes off first)
		if not w then return end
		if not WH().MoveSpot(item.w, item.pos, w, at) then
			print("|cff0070ddShamanPower|r: " .. WH().Name(w) .. " is full (12 totems).")
		end
		Redraw()
	end,
	movable = function(item) return not item.isEmpty end,
	crossGroups = true,
	-- (3.0.9.26) down onto any of the lists under the wheels (All Your Totems, Your Spells, Your Items): off the wheel
	dropTargets = function() return { Pool, Spells, Items } end,
	dropOut = function(item, target)
		if not (target == Pool or target == Spells or target == Items) or item.isEmpty or InCombatLockdown() then return end
		WH().RemoveSpot(item.w, item.pos)
		Redraw()
	end,
	locked = function() return InCombatLockdown() end,
	onLocked = function()
		print("|cff0070ddShamanPower|r: |cffe64a4aThe wheels can't change in combat - try again after the fight.|r")
	end,
	-- (3.0.9.26, Hot Dork: "Let us add unbounded additional totem wheels.") the + tile under the last wheel, as
	-- Ready Reminders' Add a Row
	add = {
		name = "Add a Wheel",
		tip = "A new empty wheel under the others. Put totems on it: drag them up onto it, or pick it in a totem's Put It"
			.. " On. Give it a key under Keys.",
		hint = "Click: add a wheel",
		click = function() if WH() then WH().AddWheel() end end,
	},
})
ns.CustomRows.wheelRows = Row

-- ---------------------------------------------------------------------------
-- ALL YOUR TOTEMS
-- ---------------------------------------------------------------------------
-- (3.0.9.26) one of the lists under the wheels (All Your Totems, Your Spells, Your Items): drag up onto a wheel,
-- right-click for Put It On; spec = { caption, hint, list, group, groupLabel, notReady, empty }
local function NewPool(spec)
	return ns.IconRow.New({
		caption = spec.caption,
		hint = "Drag: onto a wheel\nRight-click: put it on a wheel",
		empty = spec.empty,
		list = spec.list,
		textures = function(item, out) out[1] = TotemIcon(item.tk); return 1 end,
		shown = function() return true end,
		learned = function(item) return Knows(item.tk) end,
		mark = function(item) return WH().OnWheels(item.tk) > 0 end,
		tooltip = function(item)
			local n = WH().OnWheels(item.tk)
			local t = item.name .. ": " .. (n == 0 and "on no wheel yet." or ("on " .. n .. (n == 1 and " wheel." or " wheels.")))
			if not Knows(item.tk) then t = t .. spec.notReady end
			return t
		end,
		menu = function(item)
			local W = WH()
			local r = { { text = "Put It On", label = true } }
			for _, w in ipairs(W.Ids()) do
				local has = W.HasTotem(w, item.tk)
				r[#r + 1] = { text = W.Name(w), selected = has, onClick = function()
					if not has and #W.Cfg(w).totems >= W.MAX then
						print("|cff0070ddShamanPower|r: " .. W.Name(w) .. " is full (12 totems).")
						return false
					end
					W.SetTotem(w, item.tk, not has)
					Redraw()
					return false
				end }
			end
			return r
		end,
		move = function() end,
		dragOutOnly = true,
		dropTargets = function() return { Row } end,
		dropOut = function(item, target, cx, cy)
			if target ~= Row or InCombatLockdown() then return end
			local w, at = DropAt(cx, cy)
			if not w then return end
			-- (3.0.9.26) a totem: always a new spot (drag it up again for a second one, at its own Rank); a spell or
			-- an item already on that wheel moves to the new place, as a totem did before
			local W = WH()
			local done
			if W.ParseKey(item.tk) == "totem" then done = W.AddSpot(w, item.tk, at)
			else done = W.PlaceTotem(w, item.tk, at, nil) end
			if not done then
				print("|cff0070ddShamanPower|r: " .. WH().Name(w) .. " is full (12 totems).")
			end
			Redraw()
		end,
		group = spec.group,
		groupLabelWidth = GUTTER,
		groupLabel = spec.groupLabel,
		locked = function() return InCombatLockdown() end,
		onLocked = function()
			print("|cff0070ddShamanPower|r: |cffe64a4aThe wheels can't change in combat - try again after the fight.|r")
		end,
	})
end

Pool = NewPool({
	caption = "|cff3FA9F5DRAG|r a totem up onto a wheel. It stays here too, so the same totem can go on as many wheels as"
		.. " you like. A |cff3FD07Agreen line|r under a totem: it's on a wheel. |cff3FA9F5RIGHT-CLICK|r it to put it on"
		.. " a wheel from a list.",
	list = function(out)
		local W = WH()
		if not W then return end
		for _, t in ipairs(W.AllTotems()) do out[#out + 1] = { key = "pool|" .. t.key, tk = t.key, e = t.e, name = t.name } end
	end,
	notReady = " You haven't learned it yet.",
	group = function(item) return item.e end,
	groupLabel = function(holder, e) Label(holder, string.upper(ELEM[e] or ""), nil) end,
})
ns.CustomRows.wheelPool = Pool

-- ---------------------------------------------------------------------------
-- (3.0.9.26, Diex1000 on Discord 12-07: "optionally spells or items too") YOUR SPELLS: your shaman spells by their
-- spellbook tab (not passives, not totems); YOUR ITEMS: what you carry that has a use, your trinkets first
-- ---------------------------------------------------------------------------
Spells = NewPool({
	caption = "|cff3FA9F5DRAG|r a spell up onto a wheel. It stays here too, so the same spell can go on as many wheels as"
		.. " you like. A |cff3FD07Agreen line|r under a spell: it's on a wheel. |cff3FA9F5RIGHT-CLICK|r it to put it on"
		.. " a wheel from a list.",
	empty = "No spells to put on a wheel yet.",
	list = function(out)
		local W = WH()
		if not (W and W.AllSpells) then return end
		for _, s in ipairs(W.AllSpells()) do
			out[#out + 1] = { key = "spell|" .. s.key, tk = s.key, tab = s.tab or "", name = s.name }
		end
	end,
	notReady = " You haven't learned it yet.",
	group = function(item) return item.tab end,
	groupLabel = function(holder, tab) Label(holder, string.upper(tab or ""), nil) end,
})
ns.CustomRows.wheelSpells = Spells

local ITEM_GROUPS = { equipped = "EQUIPPED", bags = "BAGS" }
Items = NewPool({
	caption = "|cff3FA9F5DRAG|r an item up onto a wheel: anything you carry that has a use, such as potions, your trinkets"
		.. " or your hearthstone. It stays here too, so the same item can go on as many wheels as you like. A"
		.. " |cff3FD07Agreen line|r under an item: it's on a wheel. |cff3FA9F5RIGHT-CLICK|r it to put it on a wheel"
		.. " from a list.",
	empty = "Nothing in your bags has a use right now. Potions, trinkets and the like show here.",
	list = function(out)
		local W = WH()
		if not (W and W.AllItems) then return end
		for _, it in ipairs(W.AllItems()) do
			out[#out + 1] = { key = "item|" .. it.key, tk = it.key, where = it.equipped and "equipped" or "bags",
				name = it.name }
		end
	end,
	notReady = " It isn't in your bags right now.",
	group = function(item) return item.where end,
	groupLabel = function(holder, where) Label(holder, ITEM_GROUPS[where] or "", nil) end,
})
ns.CustomRows.wheelItems = Items
SP.TotemWheelRows = { wheels = Row, pool = Pool, spells = Spells, items = Items }   -- (the tests reach the rows here)

-- (3.0.9.26) an added wheel's key box (Keys, and General > Keybinds), as Wheels 1-4 have (Widgets.lua KEYBOXES);
-- the module calls this whenever its wheels change
function SP.TotemWheelKeyBoxes()
	local W = WH()
	if not (W and W.Ids and ns.KeyBoxRow) then return end
	for _, w in ipairs(W.Ids()) do
		if w > W.COUNT then
			ns.KeyBoxRow("wheel" .. w, { action = W.Action(w),
				label = function() return W.Name(w) end,
				tip = "Hold this key to open the wheel, move toward a totem and let go. Its totems: Bars > Totem Wheel." })
		end
	end
end
SP.TotemWheelKeyBoxes()

-- (3.0.9.26) Your Spells and Your Items follow what you learn and carry: drawn again while they're on screen, out of
-- a fight (nothing runs while the page is closed)
do
	local watch = CreateFrame("Frame")
	watch:RegisterEvent("SPELLS_CHANGED")
	watch:RegisterEvent("BAG_UPDATE_DELAYED")
	watch:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	watch:SetScript("OnEvent", function()
		if InCombatLockdown() then return end
		local shown = (Spells.frame and Spells.frame:IsVisible()) or (Items.frame and Items.frame:IsVisible())
		if shown then Redraw() end
	end)
end

-- ---------------------------------------------------------------------------
-- LOOK: picked by picture. Each card is a small wheel drawn from the ring's own pieces (the dark disc, the totems,
-- the blue middle circle, the brand kit's logo), as that choice looks with the player's other picks.
-- ---------------------------------------------------------------------------
local CIRCLE_TEX = "Interface\\Common\\CommonMaskCircle"
local BG_PRESETS = { solid = 0.92, see = 0.5, none = 0 }
local GROUPS = {
	{ key = "bg", label = "BACKGROUND", choices = {
		{ "solid", "Solid", "The dark background at full strength." },
		{ "see", "See-Through", "The background at half strength: the world shows through." },
		{ "none", "None", "No background: only the totems and the middle over the world." } } },
	{ key = "point", label = "POINTING AT A TOTEM", choices = {
		{ "edge", "Blue Edge", "The totem you point at gets the blue edge." },
		{ "gray", "Gray Out The Others", "The totem you point at keeps its color; every other totem turns gray and fades back." } } },
	{ key = "circle", label = "THE MIDDLE'S CIRCLE", choices = {
		{ "circle", "Circle", "The blue ring and its dark fill in the middle." },
		{ "nocircle", "No Circle", "No ring and no fill: what's in the middle sits straight over the world." },
		{ "nothing", "Nothing", "An empty middle: only the ring of totems." } } },
	{ key = "middle", label = "IN THE MIDDLE", choices = {
		{ "logoname", "Logo + Name", "The ShamanPower logo, the wheel's name under it (the totem's while you point at one)." },
		{ "logo", "Logo Only", "Just the ShamanPower logo." },
		{ "name", "Name Only", "The wheel's name (the totem's while you point at one)." } } },
	-- (3.0.9.26, @goatgoat944 on YouTube 12-29: "tool tips on the totem wheels when selecting or atleast an option to
	-- name the totems"; mockup A148) both off to start
	{ key = "tips", label = "TOOLTIPS", choices = {
		{ "off", "No Tooltips", "Only the name in the middle while you point at a totem, as before." },
		{ "on", "Show Tooltips", "The game's own tooltip beside the totem you point at: the one its totem bar button shows." } } },
	{ key = "names", label = "TOTEM NAMES", choices = {
		{ "off", "No Names", "Just the icons round the ring, as before." },
		{ "on", "Show Totem Names", "Every totem's name under its icon, so you can read them all at once." } } },
}
local ONOFF = { tips = true, names = true }   -- (these two groups store on / off)
local CARD_W, PIC, CARD_H = 168, 128, 162
local function BgKey()
	local op = tonumber(WH().Look("opacity")) or 0.5
	for k, v in pairs(BG_PRESETS) do if math.abs(op - v) < 0.01 then return k end end
	return nil   -- (a slider value between the pictures: none of them marked)
end
-- the totems a card shows: the first wheel's (or any wheel's), else the first six you have
local function CardTotems()
	local W = WH()
	for _, w in ipairs(W.Ids()) do
		local t = W.Cfg(w).totems
		if #t > 0 then return t, W.Name(w) end
	end
	local out = {}
	for _, t in ipairs(W.AllTotems()) do if #out < 6 then out[#out + 1] = t.key end end
	return out, W.Name(1)
end

-- one small wheel, made once per card and painted on each draw
local function MakeMini(parent)
	local m = CreateFrame("Frame", nil, parent)
	m:SetSize(PIC, PIC)
	m.disc = m:CreateTexture(nil, "BACKGROUND")
	m.disc:SetAllPoints(m)
	m.disc:SetTexture(CIRCLE_TEX)
	m.icons = {}
	for k = 1, 6 do
		local b = CreateFrame("Frame", nil, m)
		b.edge = b:CreateTexture(nil, "BACKGROUND")
		b.edge:SetPoint("TOPLEFT", -1, 1); b.edge:SetPoint("BOTTOMRIGHT", 1, -1)
		b.tex = b:CreateTexture(nil, "ARTWORK")
		b.tex:SetAllPoints(b)
		b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		m.icons[k] = b
	end
	m.mid = CreateFrame("Frame", nil, m)
	m.mid:SetSize(PIC * 0.46, PIC * 0.46)
	m.mid:SetPoint("CENTER")
	m.ring = m.mid:CreateTexture(nil, "BORDER")
	m.ring:SetAllPoints(m.mid)
	m.ring:SetTexture(CIRCLE_TEX)
	m.fill = m.mid:CreateTexture(nil, "ARTWORK")
	m.fill:SetPoint("TOPLEFT", 2, -2); m.fill:SetPoint("BOTTOMRIGHT", -2, 2)
	m.fill:SetTexture(CIRCLE_TEX)
	m.fill:SetVertexColor(0.06, 0.09, 0.15, 1)
	if SP.CreateTotemBuild then
		m.logo = SP:CreateTotemBuild(m.mid)
		m.logo:SetGraphicHeight(PIC * 0.15)
		m.logo:SetFrameLevel(m.mid:GetFrameLevel() + 3)
	end
	m.name = m.mid:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(m.name, "labels", math.max(10, math.floor(PIC * 0.08)), "")
	m.name:SetWidth(PIC * 0.6)
	m.name:SetWordWrap(false)
	-- (3.0.9.26, mockup A148) Show Totem Names: a name under each icon, as the ring's (smaller); Show Tooltips: a small
	-- picture of the game's tooltip by the totem pointed at (its title in white, its words in the tooltip's gold)
	for _, b in ipairs(m.icons) do
		b.label = b:CreateFontString(nil, "OVERLAY")
		SP:SetSPFont(b.label, "labels", 7, "OUTLINE")
		b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
		b.label:SetJustifyH("CENTER")
		b.label:SetWordWrap(true)
	end
	m.tip = CreateFrame("Frame", nil, m)
	m.tip:SetSize(48, 24)
	m.tip:SetFrameLevel(m:GetFrameLevel() + 8)
	local tbg = m.tip:CreateTexture(nil, "BACKGROUND")
	tbg:SetAllPoints(m.tip)
	tbg:SetColorTexture(0, 0, 0, 0.9)
	Core:MakeBorder(m.tip, "border", 1)
	m.tip.lines = {}
	for li, spec in ipairs({ { 30, 1, 1, 1 }, { 40, 1, 0.82, 0 }, { 34, 1, 0.82, 0 } }) do
		local t = m.tip:CreateTexture(nil, "ARTWORK")
		t:SetSize(spec[1], 2)
		t:SetPoint("TOPLEFT", m.tip, "TOPLEFT", 4, -4 - (li - 1) * 6)
		t:SetColorTexture(spec[2], spec[3], spec[4], 1)
	end
	return m
end
local function PaintMini(m, bgA, point, circle, middle, showName, tips, names)
	local W = WH()
	local blue = W.BLUE
	m.disc:SetVertexColor(0.06, 0.09, 0.15, bgA)
	m.disc:SetShown(bgA > 0)
	local list, wheelName = CardTotems()
	local n = math.min(names and 4 or 6, #list)   -- (names: four, so they have room, as the ring makes room)
	local r, ic = PIC * 0.36, PIC * 0.2
	if names then r, ic = PIC * 0.38, PIC * 0.16 end
	for k, b in ipairs(m.icons) do
		if k <= n then
			local th = math.rad(90 - (k - 1) * 360 / n)
			if names then th = math.rad(45 - (k - 1) * 360 / n) end   -- (on the diagonals: the names clear the middle)
			b:SetSize(ic, ic)
			b:ClearAllPoints()
			b:SetPoint("CENTER", m, "CENTER", r * math.cos(th), r * math.sin(th))
			b.tex:SetTexture(TotemIcon(list[k]))
			local on = (k == 2)
			if on then b.edge:SetColorTexture(blue[1], blue[2], blue[3], 1) else b.edge:SetColorTexture(0, 0, 0, 1) end
			local dim = point == "gray" and not on
			b.tex:SetDesaturated(dim and true or false)
			if dim then b.tex:SetVertexColor(0.7, 0.7, 0.7) else b.tex:SetVertexColor(1, 1, 1) end
			b:SetAlpha(dim and 0.6 or 1)
			b.label:SetWidth(ic + 22)
			b.label:SetText(TotemName(list[k]))
			if on then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(0.85, 0.85, 0.85) end
			b.label:SetShown(names and true or false)
			b:Show()
		else
			b:Hide()
		end
	end
	m.tip:ClearAllPoints()
	if n >= 2 then m.tip:SetPoint("BOTTOM", m.icons[2], "TOP", 0, 3) end
	m.tip:SetShown((tips and n >= 2) and true or false)
	m.ring:SetVertexColor(blue[1], blue[2], blue[3], 1)
	m.ring:SetShown(circle == "circle")
	m.fill:SetShown(circle == "circle")
	local logo = circle ~= "nothing" and (middle == "logoname" or middle == "logo")
	local named = showName and circle ~= "nothing" and (middle == "logoname" or middle == "name")
	if m.logo then
		m.logo:ClearAllPoints()
		m.logo:SetPoint("CENTER", m.mid, "CENTER", 0, named and PIC * 0.05 or 0)
		m.logo:SetShown(logo and true or false)
	end
	m.name:ClearAllPoints()
	m.name:SetPoint("CENTER", m.mid, "CENTER", 0, (named and logo) and -PIC * 0.07 or 0)
	m.name:SetText(wheelName)
	m.name:SetShown(named and true or false)
end

local Look = {}
function Look:Build(body)
	local f = CreateFrame("Frame", nil, body)
	f.cards = {}
	f.labels = {}
	local gy = 10
	for gi, g in ipairs(GROUPS) do
		local lab = f:CreateFontString(nil, "OVERLAY")
		lab:SetFontObject(Core.fonts.strip)
		lab:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -gy - 4)
		lab:SetWidth(GUTTER + 40)
		lab:SetJustifyH("LEFT")
		lab:SetText(g.label)
		f.labels[gi] = lab
		local cx = GUTTER + 52
		for ci, c in ipairs(g.choices) do
			local card = CreateFrame("Button", nil, f)
			card:SetSize(CARD_W, CARD_H)
			card:SetPoint("TOPLEFT", f, "TOPLEFT", cx, -gy)
			local plate = card:CreateTexture(nil, "BACKGROUND")
			plate:SetAllPoints(card)
			plate:SetColorTexture(0.02, 0.03, 0.04, 1)
			Core:MakeBorder(card, "borderSoft", 1)
			card.sel = CreateFrame("Frame", nil, card)
			card.sel:SetAllPoints(card)
			card.sel:SetFrameLevel(card:GetFrameLevel() + 6)
			Core:MakeBorder(card.sel, "accentHi", 2)
			card.mark = card.sel:CreateTexture(nil, "OVERLAY")
			card.mark:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 2, 2)
			card.mark:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -2, 2)
			card.mark:SetHeight(3)
			card.mark:SetColorTexture(0.25, 0.82, 0.48, 1)
			-- a patch of the world behind the wheel, so the background's strength shows
			local world = card:CreateTexture(nil, "BORDER")
			world:SetPoint("TOP", card, "TOP", 0, -6)
			world:SetSize(PIC + 8, PIC)
			world:SetColorTexture(0.42, 0.40, 0.36, 1)
			card.mini = MakeMini(card)
			card.mini:SetPoint("TOP", card, "TOP", 0, -6)
			card.text = card:CreateFontString(nil, "OVERLAY")
			card.text:SetFontObject(Core.fonts.rowDim)   -- (its font first: Paint switches it for the one picked)
			card.text:SetPoint("BOTTOM", card, "BOTTOM", 0, 8)
			card.text:SetText(c[2])
			card.group, card.choice = g.key, c[1]
			Core:AttachTooltip(card, c[2], c[3], "Click: pick it")
			card:SetScript("OnClick", function(self)
				if self.off then return end
				local W = WH()
				if self.group == "bg" then W.SetLook("opacity", BG_PRESETS[self.choice])
				elseif ONOFF[self.group] then W.SetLook(self.group, self.choice == "on")
				else W.SetLook(self.group, self.choice) end
				Look:Paint()
			end)
			f.cards[#f.cards + 1] = card
			cx = cx + CARD_W + 10
		end
		gy = gy + CARD_H + 16
	end
	f.height = gy
	self.frame = f
end
function Look:Paint()
	local f = self.frame
	if not f then return end
	local W = WH()
	local cur = { bg = BgKey(), point = W.Look("point"), circle = W.Look("circle"), middle = W.Look("middle") }
	if W.Look("tips") == true then cur.tips = "on" else cur.tips = "off" end
	if W.Look("names") == true then cur.names = "on" else cur.names = "off" end
	local op = tonumber(W.Look("opacity")) or 0.5
	for _, card in ipairs(f.cards) do
		local g, c = card.group, card.choice
		local bgA = op
		if g == "bg" then bgA = BG_PRESETS[c] end
		local point = (g == "point") and c or cur.point
		local circle = (g == "circle") and c or cur.circle
		local middle = (g == "middle") and c or cur.middle
		-- (3.0.9.26) each of the two new groups' pictures shows only its own choice
		local tips = g == "tips" and c == "on"
		local names = g == "names" and c == "on"
		PaintMini(card.mini, bgA, point, circle, middle, g == "middle" or g == "circle" or g == "tips" or g == "names",
			tips, names)
		local sel = cur[g] == c
		card.sel:SetShown(sel)
		card.text:SetFontObject(sel and Core.fonts.row or Core.fonts.rowDim)
		-- In The Middle has nothing to show with Nothing above it
		card.off = (g == "middle" and cur.circle == "nothing") or nil
		card:SetAlpha(card.off and 0.4 or 1)
	end
end
function Look:Render(body, x, y, width)
	if not (SP.Wheels and SP.Wheels.Look) then return nil, 0 end
	if not self.frame then self:Build(body) end
	local f = self.frame
	f:SetParent(body)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
	f:SetSize(width, f.height)
	self:Paint()
	f:Show()
	-- repainted with the page's rows after any change on it (Background Opacity: its picture marked, the discs)
	body._spRefreshers = body._spRefreshers or {}
	table.insert(body._spRefreshers, function() if f:IsShown() then Look:Paint() end end)
	return f, f.height
end
function Look:Release()
	if self.frame then self.frame:Hide() end
end
ns.CustomRows.wheelLook = Look
SP.TotemWheelLookRow = Look   -- (the tests reach it here)

-- ---------------------------------------------------------------------------
-- (3.0.9.24, the owner 12-17) SHOW TOTEM COOLDOWN TIMERS: the Cooldown Style picked by picture, the Totem Bar's choices
-- (Clock Sweep, Vertical - Grays Out, Vertical - Fills Back In) and None (the time only). Each card is a still picture
-- of a totem with a cooldown (Earthbind) part way through it, with the player's Sweep Direction, Clock Sweep Edge and
-- Show Cooldown Time (the owner 12-17: no animation).
-- ---------------------------------------------------------------------------
local CD_STYLES = {
	{ "radial", "Clock Sweep", "The classic clock sweep: dark, clearing round the icon as the cooldown runs out." },
	{ "vertical", "Vertical - Grays Out", "The icon starts in color and gray covers it as the cooldown runs out." },
	{ "reverse", "Vertical - Fills Back In", "The icon starts gray and its color comes back as the cooldown runs out." },
	{ "none", "None", "No sweep: just the time left on the totem." },
}
local CD_W, CD_H, CD_ICON, CD_GAP = 128, 128, 64, 8   -- (four cards: as wide as Look's three)
local EARTHBIND = 2484
local function CdCardIcon()
	local W = WH()
	local first
	for _, t in ipairs(W.AllTotems()) do
		if t.id == EARTHBIND then return t.icon end
		first = first or t.icon
	end
	return first
end
local CdLook = {}
function CdLook:Build(body)
	local f = CreateFrame("Frame", nil, body)
	f.cards = {}
	local lab = f:CreateFontString(nil, "OVERLAY")
	lab:SetFontObject(Core.fonts.strip)
	lab:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -14)
	lab:SetWidth(GUTTER + 40)
	lab:SetJustifyH("LEFT")
	lab:SetText("COOLDOWN STYLE")
	local cx = GUTTER + 52
	for _, c in ipairs(CD_STYLES) do
		local card = CreateFrame("Button", nil, f)
		card:SetSize(CD_W, CD_H)
		card:SetPoint("TOPLEFT", f, "TOPLEFT", cx, -10)
		local plate = card:CreateTexture(nil, "BACKGROUND")
		plate:SetAllPoints(card)
		plate:SetColorTexture(0.02, 0.03, 0.04, 1)
		Core:MakeBorder(card, "borderSoft", 1)
		card.sel = CreateFrame("Frame", nil, card)
		card.sel:SetAllPoints(card)
		card.sel:SetFrameLevel(card:GetFrameLevel() + 8)
		Core:MakeBorder(card.sel, "accentHi", 2)
		local ic = CreateFrame("Frame", nil, card)
		ic:SetSize(CD_ICON, CD_ICON)
		ic:SetPoint("TOP", card, "TOP", 0, -16)
		ic.edge = ic:CreateTexture(nil, "BACKGROUND")
		ic.edge:SetPoint("TOPLEFT", -1, 1); ic.edge:SetPoint("BOTTOMRIGHT", 1, -1)
		ic.edge:SetColorTexture(0, 0, 0, 1)
		ic.tex = ic:CreateTexture(nil, "ARTWORK")
		ic.tex:SetAllPoints(ic)
		ic.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- the still picture's pieces (owner 12-17: no animation, a picture of what it does)
		-- Clock Sweep: a quarter gone (top right clear), the other three dark, the edge at three o'clock
		local half = CD_ICON / 2
		ic.quads = {}
		for qi, at in ipairs({ "TOPLEFT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			local q = ic:CreateTexture(nil, "ARTWORK", nil, 2)
			q:SetSize(half, half)
			q:SetPoint(at, ic, at, 0, 0)
			q:SetColorTexture(0, 0, 0, 0.75)
			ic.quads[qi] = q
		end
		ic.hand = ic:CreateTexture(nil, "ARTWORK", nil, 3)
		ic.hand:SetSize(half, 2)
		ic.hand:SetPoint("LEFT", ic, "CENTER", 0, 0)
		ic.hand:SetColorTexture(1, 0.92, 0.6, 0.95)
		-- Vertical: the icon's gray copy over part of it
		ic.gray = ic:CreateTexture(nil, "ARTWORK", nil, 1)
		ic.gray:SetDesaturated(true)
		ic.gray:SetVertexColor(0.5, 0.5, 0.5)
		-- the time left, in the totem bar's cooldown font
		ic.num = ic:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		if SP.AdoptSPFont then SP:AdoptSPFont(ic.num, "timers") end
		if SP.SizeTotemCooldownText then SP:SizeTotemCooldownText(ic.num) end
		ic.num:SetPoint("CENTER", ic, "CENTER", 0, 0)
		ic.num:SetTextColor(1, 1, 1)
		ic.num:SetShadowOffset(1, -1)
		ic.num:SetText("9.0")
		card.ic = ic
		card.text = card:CreateFontString(nil, "OVERLAY")
		card.text:SetFontObject(Core.fonts.rowDim)
		card.text:SetPoint("BOTTOM", card, "BOTTOM", 0, 8)
		card.text:SetWidth(CD_W - 10)
		card.text:SetWordWrap(true)
		card.text:SetJustifyH("CENTER")
		card.text:SetText((c[2]:gsub(" %- ", " -\n", 1)))   -- (Vertical - on a line of its own, its kind under it)
		card.choice = c[1]
		Core:AttachTooltip(card, c[2], c[3], "Click: pick it")
		card:SetScript("OnClick", function(self)
			if self.off then return end
			WH().SetLook("cdStyle", self.choice)
			CdLook:Paint()
		end)
		f.cards[#f.cards + 1] = card
		cx = cx + CD_W + CD_GAP
	end
	f.height = CD_H + 20
	self.frame = f
end
-- one card's still picture, with the player's Sweep Direction, Clock Sweep Edge and Show Cooldown Time: a cooldown
-- 40% through (Grays Out: a third of the icon gray; Fills Back In: two thirds gray, the color coming back)
local function PaintCdPicture(ic, style, icon)
	local W = WH()
	local dir, edge, text = W.Look("cdDir"), W.Look("cdEdge") ~= false, W.Look("cdText") ~= false
	ic.tex:SetTexture(icon)
	local radial = style == "radial"
	for _, q in ipairs(ic.quads) do q:SetShown(radial) end
	ic.hand:SetShown(radial and edge)
	local grayFrac = (style == "vertical" and 1 / 3) or (style == "reverse" and 2 / 3) or nil
	if grayFrac then
		local fromTop = true
		if SP.SweepGrayFromTop then fromTop = SP:SweepGrayFromTop(style, dir) end
		local h = CD_ICON * grayFrac
		ic.gray:SetTexture(icon)
		ic.gray:ClearAllPoints()
		local at = fromTop and "TOP" or "BOTTOM"
		ic.gray:SetPoint(at .. "LEFT", ic, at .. "LEFT", 0, 0)
		ic.gray:SetPoint(at .. "RIGHT", ic, at .. "RIGHT", 0, 0)
		ic.gray:SetHeight(h)
		if fromTop then ic.gray:SetTexCoord(0.08, 0.92, 0.08, 0.08 + grayFrac * 0.84)
		else ic.gray:SetTexCoord(0.08, 0.92, 0.92 - grayFrac * 0.84, 0.92) end
		ic.gray:Show()
	else
		ic.gray:Hide()
	end
	ic.num:SetShown(text)
end
function CdLook:Paint()
	local f = self.frame
	if not f then return end
	local W = WH()
	local cur, on = W.Look("cdStyle"), W.Look("cdOn") == true
	local icon = CdCardIcon()
	for _, card in ipairs(f.cards) do
		PaintCdPicture(card.ic, card.choice, icon)
		local sel = on and cur == card.choice
		card.sel:SetShown(sel and true or false)
		card.text:SetFontObject(sel and Core.fonts.row or Core.fonts.rowDim)
		-- Show Totem Cooldown Timers off: the pictures there, grayed back, not picked
		card.off = (not on) or nil
		card:SetAlpha(on and 1 or 0.4)
	end
end
function CdLook:Render(body, x, y, width)
	if not (SP.Wheels and SP.Wheels.Look and SP.Wheels.CdLook) then return nil, 0 end
	if not self.frame then self:Build(body) end
	local f = self.frame
	f:SetParent(body)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
	f:SetSize(width, f.height)
	self:Paint()
	f:Show()
	-- repainted with the page's rows after any change on it (the switch above: the pictures come on, and pick)
	body._spRefreshers = body._spRefreshers or {}
	table.insert(body._spRefreshers, function() if f:IsShown() then CdLook:Paint() end end)
	return f, f.height
end
function CdLook:Release()
	if self.frame then self.frame:Hide() end
end
ns.CustomRows.wheelCdLook = CdLook
SP.TotemWheelCdLookRow = CdLook   -- (the tests reach it here)
