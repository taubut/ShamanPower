-- ShamanPower_TotemWheel.lua (the Totem Wheel module: Settings > Bars > Totem Wheel)
-- (3.0.9.24, #42, Diex1000 on Discord: "Hold a key to open a wheel, release over a slot to use it. Each wheel holds
-- whatever the player puts in it.") 4 wheels, each with any totems the player puts on it (any element, up to 12; the
-- same totem on as many wheels as they like), its own name (Wheel 1 to Wheel 4 until renamed), Turn On (on), Cast On
-- Release (on) and Set As Main Totem (off). Hold the wheel's key: the ring opens at the cursor. Move toward a totem and
-- let go; let go near the middle and nothing happens. Its own module since A139 (the owner, 12-17: "this should all be a
-- new MODULE please too. Call it Totem Wheel"), with the look picked by picture (ShamanPower_Config/WheelIcons.lua):
-- Background Opacity, Pointing At A Totem (Blue Edge / Gray Out The Others), The Middle's Circle (Circle / No Circle /
-- Nothing), In The Middle (Logo + Name / Logo Only / Name Only), Icon Size. The settings page: WH.BuildPage, below.
--  * In a fight: letting go casts and / or sets the main totem, as a flyout pick does. A wheel's totems, their ranks
--    and its switches are fixed in a fight (attributes on secure buttons, pushed out of combat; a change made in a
--    fight lands when it ends).
--  * Each wheel is a hidden secure button (ShamanPowerWheel1..4), its key routed by SetupKeybindings
--    (SHAMANPOWER_WHEEL1..4, KeybindButtons), registered for both edges. A wrapped OnClick: on the key's press it
--    saves where the cursor is (UIParent's GetMousePosition, a fraction of the screen) and casts nothing; on the
--    release it works out the direction moved (atan2 in degrees, as WoW's secure functions have it), picks that
--    slot and sets the button's action from what was pushed for it. The ring itself is an ordinary frame (PreClick
--    shows it, PostClick hides it), drawn from the same numbers, so what lights is what fires.
--  * Set As Main Totem: the slot's action is a macro that clicks a helper of ours (SPWheelSet<e>_<i>: writes the
--    totem button's spell, as the flyout's SPFS does), and the flyout's SPFM helper when it exists (Blizzard's totem
--    bar, for Call of the Elements); PostClick then lands it on the Lua side as a flyout pick does.
--  * (3.0.9.26, Hot Dork on Discord 12-20: "Let us add unbounded additional totem wheels.") + Add a Wheel under the
--    last wheel: as many as the player wants (Wheel 5, Wheel 6 ...; their ids in opt.totemWheelsAdded, the lowest
--    free id first), each like Wheels 1-4, and Delete This Wheel in its menu. Bindings.xml is fixed, so their keys are
--    CLICK bindings on their buttons (ShamanPowerWheel5 ...), the way Keybind Mode binds flyout totems and Quick
--    Totems; Wheels 1-4 keep SHAMANPOWER_WHEEL1..4 exactly as before. Out of combat only (secure buttons).
--  * (3.0.9.26, Diex1000 on Discord 12-07: "optionally spells or items too") a wheel's slot is a totem ("e:i"), a
--    spell ("s:<its first rank's ID>") or an item ("i:<item ID>"); spells and items cast through the same secure
--    path, and Set As Main Totem leaves them out. A key is read by its start, so a later part (a rank) can follow.
-- Fields only, no file locals past these few (ShamanPower.lua's own limit does not reach here).

local SP = ShamanPower
if not SP then return end

local WH = { COUNT = 4, MAX = 12, DEAD = 20, buttons = {}, slots = {} }
SP.Wheels = WH

-- (3.0.9.26) every wheel, in order: Wheels 1-4 (COUNT, always there), then the added ones (opt.totemWheelsAdded,
-- ids 5 and up, kept in order). A fresh table each call: callers may loop over it while another call runs.
function WH.Ids()
	local out = {}
	for w = 1, WH.COUNT do out[w] = w end
	local added = SP.opt and SP.opt.totemWheelsAdded
	if type(added) == "table" then
		for _, id in ipairs(added) do
			if type(id) == "number" and id > WH.COUNT then out[#out + 1] = id end
		end
	end
	return out
end
function WH.IsAdded(w)
	local added = SP.opt and SP.opt.totemWheelsAdded
	if type(w) ~= "number" or w <= WH.COUNT or type(added) ~= "table" then return false end
	for _, id in ipairs(added) do if id == w then return true end end
	return false
end
-- the binding a wheel's key is on: Wheels 1-4 their Bindings.xml actions (WoW's Key Bindings window has them); an
-- added wheel a CLICK binding on its button, as Keybind Mode binds flyout totems and Quick Totems
function WH.Action(w)
	if w <= WH.COUNT then return "SHAMANPOWER_WHEEL" .. w end
	return "CLICK ShamanPowerWheel" .. w .. ":LeftButton"
end
-- + Add a Wheel: a new empty wheel under the others (the lowest free id from 5), out of combat. Returns its id.
function WH.AddWheel()
	if InCombatLockdown() or not SP.opt then return nil end
	local added = type(SP.opt.totemWheelsAdded) == "table" and SP.opt.totemWheelsAdded or {}
	local taken = {}
	for _, id in ipairs(added) do taken[id] = true end
	local id = WH.COUNT + 1
	while taken[id] do id = id + 1 end
	local at = #added + 1
	for k, other in ipairs(added) do if other > id then at = k break end end
	table.insert(added, at, id)
	SP.opt.totemWheelsAdded = added
	SP:EnsureProfileTable("totemWheels")
	SP.opt.totemWheels[id] = { totems = {} }   -- (fresh: nothing left over from a wheel deleted before)
	WH.Changed()
	return id
end
-- Delete This Wheel (added wheels only): its totems, spells and items come off with it, and its key is cleared
function WH.DeleteWheel(w)
	if InCombatLockdown() or not WH.IsAdded(w) then return false end
	local added = SP.opt.totemWheelsAdded
	for k = #added, 1, -1 do if added[k] == w then table.remove(added, k) end end
	if #added == 0 then SP.opt.totemWheelsAdded = nil end
	if type(SP.opt.totemWheels) == "table" then SP.opt.totemWheels[w] = nil end
	if SP.ClearActionKeys then SP:ClearActionKeys(WH.Action(w)) end
	WH.Changed()
	return true
end

-- the settings (profile): opt.totemWheels[w] = { on (nil = on), name, totems = { "e:i", ... }, cast (nil = on), main }
function WH.Cfg(w)
	SP:EnsureProfileTable("totemWheels")
	local t = SP.opt.totemWheels
	if type(t[w]) ~= "table" then t[w] = {} end
	if type(t[w].totems) ~= "table" then t[w].totems = {} end
	return t[w]
end
-- the look and the module's switch (profile): opt.totemWheel = { enabled (nil = on), opacity, point, circle, middle,
-- iconSize }; nil = the new player's picks (A139: See-Through, Gray Out The Others, Circle, Logo + Name, 40 px)
-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers, off to start: cdOn, cdStyle (Clock Sweep "radial", Vertical -
-- Grays Out "vertical", Vertical - Fills Back In "reverse", None "none"), cdDir (Sweep Direction; nil: as the Totem
-- Bar's), cdEdge (Clock Sweep Edge), cdText (Show Cooldown Time): the Totem Bar's own cooldown choices, the wheel's own
-- (3.0.9.26, @goatgoat944) tips (Show Tooltips) and names (Show Totem Names), both off to start
WH.LOOK = { opacity = 0.5, point = "gray", circle = "circle", middle = "logoname", iconSize = 40,
	cdOn = false, cdStyle = "radial", cdEdge = true, cdText = true, tips = false, names = false }
function WH.Look(k)
	local o = SP.opt and SP.opt.totemWheel
	local v
	if type(o) == "table" then v = o[k] end   -- (a saved false stays false)
	if v == nil then return WH.LOOK[k] end
	return v
end
-- the cooldown look the core draws with (ShamanPower:TotemCooldownLook); nil while Show Totem Cooldown Timers is off
function WH.CdLook()
	if WH.Look("cdOn") ~= true then return nil end
	return { style = WH.Look("cdStyle"), direction = WH.Look("cdDir"), edge = WH.Look("cdEdge") ~= false,
		text = WH.Look("cdText") ~= false }
end
function WH.SetLook(k, v)
	SP:EnsureProfileTable("totemWheel")
	if v == WH.LOOK[k] then v = nil end
	SP.opt.totemWheel[k] = v
	WH.LookChanged()
end
-- the module's switch (the Totem Wheel page's, in the sidebar): off, no wheel opens
function WH.ModuleOn()
	local o = SP.opt and SP.opt.totemWheel
	return not (type(o) == "table" and o.enabled == false)
end
function WH.On(w)
	if not WH.ModuleOn() then return false end
	local t = SP.opt and SP.opt.totemWheels
	local c = t and t[w]
	return not (type(c) == "table" and c.on == false)
end
function WH.Name(w)
	local t = SP.opt and SP.opt.totemWheels
	local c = t and t[w]
	local n = type(c) == "table" and c.name or nil
	if type(n) == "string" and n ~= "" then return n end
	return "Wheel " .. w
end
function WH.CastOn(w) return WH.Cfg(w).cast ~= false end
function WH.MainOn(w) return WH.Cfg(w).main == true end

-- every totem the player can put in a wheel: { e, i, id, name, icon }, by element then the totem list's order
function WH.AllTotems()
	local out = {}
	for e = 1, 4 do
		local list = SP.Totems and SP.Totems[e]
		if list then
			local idx = {}
			for i in pairs(list) do if type(i) == "number" and i > 0 then idx[#idx + 1] = i end end
			table.sort(idx)
			for _, i in ipairs(idx) do
				local id = SP:GetTotemSpell(e, i)
				local name = id and GetSpellInfo(id)
				if name then
					local icon = SP.GetTotemIcon and SP:GetTotemIcon(e, i) or (select(3, GetSpellInfo(id)))
					out[#out + 1] = { e = e, i = i, id = id, name = name, icon = icon, key = e .. ":" .. i }
				end
			end
		end
	end
	return out
end
-- (3.0.9.26) what a slot's saved key is: "totem", element, place in the totem list ("e:i"); "spell", its first
-- rank's ID ("s:<id>"); "item", its ID ("i:<id>"). Read by its start: a later part after these (a rank) is allowed.
function WH.ParseKey(key)
	key = tostring(key)
	local e, i = string.match(key, "^(%d):(%d+)")
	if e then
		-- (3.0.9.26, Vaxum) a spot at a fixed rank: "e:i:r<N>"; none: the totem's own Rank, as before
		local r = string.match(key, "^%d:%d+:r(%d+)")
		return "totem", tonumber(e), tonumber(i), tonumber(r)
	end
	local id = string.match(key, "^s:(%d+)")
	if id then return "spell", tonumber(id) end
	id = string.match(key, "^i:(%d+)")
	if id then return "item", tonumber(id) end
	return nil
end
-- (3.0.9.26, Vaxum) a totem spot's key without its rank ("e:i"), and with one (nil / 0: Highest, the totem's own Rank)
function WH.BaseKey(key)
	local kind, e, i = WH.ParseKey(key)
	if kind == "totem" then return e .. ":" .. i end
	return tostring(key)
end
function WH.RankKey(key, n)
	local base = WH.BaseKey(key)
	if WH.ParseKey(base) ~= "totem" or not n or n == 0 then return base end
	return base .. ":r" .. n
end
-- a totem's ranks on this client (lowest first; nil: it has one), and the highest you know (0: none yet)
function WH.TotemRanks(e, i)
	local id = SP:GetTotemSpell(e, i)
	local ranks = id and SPCompat.SpellRanks and SPCompat.SpellRanks(id)
	if not (ranks and #ranks > 1) then return nil, 0 end
	local top = 0
	for n = #ranks, 1, -1 do
		if SPCompat.KnowsExactSpellID and SPCompat.KnowsExactSpellID(ranks[n]) then top = n break end
	end
	return ranks, top
end
-- a spell's family stands under its first rank (a new rank learned later is the same spell on the wheel)
function WH.SpellKey(id)
	local ranks = SPCompat.SpellRanks and SPCompat.SpellRanks(id)
	return "s:" .. tostring((ranks and ranks[1]) or id)
end
function WH.KnowsSpell(id)
	if SPCompat.KnowsSpellID then return SPCompat.KnowsSpellID(id) and true or false end
	return IsPlayerSpell and IsPlayerSpell(id) and true or false
end
-- its name: the game's, else the spellbook's (WoW: Forever hides some spells' names from GetSpellInfo)
function WH.SpellName(id)
	local name = SPCompat.SpellName and SPCompat.SpellName(id) or (GetSpellInfo and GetSpellInfo(id))
	if name then return name end
	local slot = FindSpellBookSlotBySpellID and FindSpellBookSlotBySpellID(SPCompat.HighestKnownRank and SPCompat.HighestKnownRank(id) or id)
	if slot and GetSpellBookItemName then return (GetSpellBookItemName(slot, BOOKTYPE_SPELL or "spell")) end
	return nil
end
function WH.SpellIcon(id)
	local get = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
	return (get and get(id)) or 134400
end
-- items: the game's calls on either client
function WH.ItemCall(name, ...)
	local fn = (C_Item and C_Item[name]) or rawget(_G, name)
	if fn then return fn(...) end
	return nil
end
function WH.ItemName(id)
	return WH.ItemCall("GetItemNameByID", id) or (WH.ItemCall("GetItemInfo", id))
end
function WH.ItemIcon(id)
	local icon = WH.ItemCall("GetItemIconByID", id)
	if not icon and rawget(_G, "GetItemIcon") then icon = GetItemIcon(id) end
	return icon or 134400
end
function WH.HasItem(id)
	if (tonumber(WH.ItemCall("GetItemCount", id)) or 0) > 0 then return true end
	return WH.ItemCall("IsEquippedItem", id) and true or false
end
-- (3.0.9.26) a General-tab spell that is your race's ability: in Ready Reminders' racials (each client's own data,
-- by race) or called "Racial" by the spellbook (its subtext, both clients; a racial passive is a passive, left out
-- before this). Attack, professions and tracking are neither.
function WH.IsRacial(id, sub)
	if id == 6603 then return false end   -- (Attack)
	local list = SP.ReadyReminderSpells
	if type(list) == "table" then
		local key = WH.SpellKey(id)
		for _, e in ipairs(list) do
			if e.races then
				for _, rid in ipairs(e.ids or {}) do
					if rid == id or WH.SpellKey(rid) == key then return true end
				end
			end
		end
	end
	return type(sub) == "string" and string.find(string.lower(sub), "racial", 1, true) ~= nil
end
-- (3.0.9.26) Your Spells: your shaman spells, as the spellbook lists them (not passives, not totems: those are All
-- Your Totems), by its tab, one per spell (the highest rank's icon). { key, id, name, icon, tab }
function WH.AllSpells()
	local out, seen, totems = {}, {}, {}
	for e = 1, 4 do
		for i in pairs(SP.Totems and SP.Totems[e] or {}) do
			local id = type(i) == "number" and i > 0 and SP:GetTotemSpell(e, i)
			if id then
				totems[WH.SpellKey(id)] = true
				local name = WH.SpellName(id)
				if name then totems[name] = true end
			end
		end
	end
	-- (3.0.9.26, the coordinator) the first tab (General) gives only your race's abilities: professions, Attack and
	-- passives stay out
	local function take(id, name, tab, passive, general, sub)
		if not (id and name) or passive or totems[name] or totems[WH.SpellKey(id)] or seen[name] then return end
		if general and not WH.IsRacial(id, sub) then return end
		seen[name] = true
		out[#out + 1] = { key = WH.SpellKey(id), id = id, name = name, icon = WH.SpellIcon(id), tab = tab }
	end
	local book = BOOKTYPE_SPELL or "spell"
	-- (Anniversary's spellbook calls; WoW: Forever's are C_SpellBook's, below)
	local numTabs, tabInfo = rawget(_G, "GetNumSpellTabs"), rawget(_G, "GetSpellTabInfo")
	local itemInfo, isPassive = rawget(_G, "GetSpellBookItemInfo"), rawget(_G, "IsPassiveSpell")
	local modern = SPCompat.FOREVER and C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
		and C_SpellBook.GetSpellBookItemInfo
	if not modern and numTabs and tabInfo and itemInfo then
		for tab = 1, numTabs() do
			local tabName, _, offset, n = tabInfo(tab)
			-- the highest rank comes last: read each tab from its end so the name keeps that rank
			for slot = (offset or 0) + (n or 0), (offset or 0) + 1, -1 do
				local kind, id = itemInfo(slot, book)
				if kind == "SPELL" and id then
					local name, sub
					if GetSpellBookItemName then name, sub = GetSpellBookItemName(slot, book) end
					name = name or WH.SpellName(id)
					local passive = isPassive and isPassive(slot, book)
					take(id, name, tabName, passive, tab == 1, sub)
				end
			end
		end
	elseif C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo then
		local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
		local spellType = (Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell) or 1
		for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local li = C_SpellBook.GetSpellBookSkillLineInfo(line)
			if li and not li.isGuild and not li.shouldHide then
				local offset, n = li.itemIndexOffset or 0, li.numSpellBookItems or 0
				for slot = offset + n, offset + 1, -1 do
					local info = C_SpellBook.GetSpellBookItemInfo(slot, bank)
					if info and info.itemType == spellType and not info.isOffSpec then
						take(info.spellID, info.name, li.name, info.isPassive, line == 1, info.subName)
					end
				end
			end
		end
	end
	-- each tab in the spellbook's own order (read from the end above)
	local byTab, order = {}, {}
	for _, s in ipairs(out) do
		if not byTab[s.tab or ""] then byTab[s.tab or ""] = {}; order[#order + 1] = s.tab or "" end
		table.insert(byTab[s.tab or ""], 1, s)
	end
	local sorted = {}
	for _, tab in ipairs(order) do for _, s in ipairs(byTab[tab]) do sorted[#sorted + 1] = s end end
	return sorted
end
-- (3.0.9.26) Your Items: what you carry that has a use (a potion, a trinket, a hearthstone): your equipped trinkets
-- first, then your bags. { key, id, name, icon, equipped }
function WH.AllItems()
	local out, seen = {}, {}
	local function take(id, equipped)
		if not id or seen[id] or not WH.ItemCall("GetItemSpell", id) then return end
		-- a trinket in your bags: using it would put it on, so only the ones you wear (EQUIPPED) are listed
		if not equipped and WH.ItemCall("IsEquippableItem", id) then return end
		seen[id] = true
		out[#out + 1] = { key = "i:" .. id, id = id, name = WH.ItemName(id) or ("Item " .. id), icon = WH.ItemIcon(id),
			equipped = equipped }
	end
	if GetInventoryItemID then
		for slot = 13, 14 do take(GetInventoryItemID("player", slot), true) end   -- (the two trinket slots)
	end
	local C = C_Container
	local numSlots = (C and C.GetContainerNumSlots) or rawget(_G, "GetContainerNumSlots")
	local itemID = (C and C.GetContainerItemID) or rawget(_G, "GetContainerItemID")
	if numSlots then
		for bag = 0, rawget(_G, "NUM_BAG_SLOTS") or 4 do
			for slot = 1, numSlots(bag) or 0 do
				local id
				if itemID then id = itemID(bag, slot)
				elseif C and C.GetContainerItemInfo then
					local info = C.GetContainerItemInfo(bag, slot)
					id = type(info) == "table" and info.itemID or nil
				end
				take(id, false)
			end
		end
	end
	return out
end
-- any slot's key: its name, its icon, and whether it can go on the ring now (a totem or spell you know, an item
-- you have)
function WH.KeyName(key)
	local kind, a, b = WH.ParseKey(key)
	if kind == "totem" then return (SP.GetTotemName and SP:GetTotemName(a, b)) or "Totem" end
	if kind == "spell" then return WH.SpellName(a) or "Spell" end
	if kind == "item" then return WH.ItemName(a) or "Item" end
	return "Totem"
end
function WH.KeyIcon(key)
	local kind, a, b = WH.ParseKey(key)
	if kind == "totem" then return (SP.GetTotemIcon and SP:GetTotemIcon(a, b)) or 134400 end
	if kind == "spell" then return WH.SpellIcon(SPCompat.HighestKnownRank and SPCompat.HighestKnownRank(a) or a) end
	if kind == "item" then return WH.ItemIcon(a) end
	return 134400
end
function WH.KeyReady(key)
	local kind, a, b = WH.ParseKey(key)
	if kind == "totem" then return SP.KnowsTotem and SP:KnowsTotem(a, b) and true or false end
	if kind == "spell" then return WH.KnowsSpell(a) end
	if kind == "item" then return WH.HasItem(a) end
	return false
end
-- a wheel's slots: its totems and spells the player knows and its items they have, in the order picked
function WH.Slots(w)
	local list = {}
	for _, key in ipairs(WH.Cfg(w).totems) do
		if #list >= WH.MAX then break end
		local kind, e, i, rank = WH.ParseKey(key)
		if kind == "totem" and SP:KnowsTotem(e, i) then
			local id = SP:GetTotemSpell(e, i)
			local name = id and GetSpellInfo(id)
			if name then
				local cast = (SPCompat.TotemCastSpell and SPCompat.TotemCastSpell(id, name)) or name
				local s = { e = e, i = i, id = id, name = name, cast = cast,
					icon = (SP.GetTotemIcon and SP:GetTotemIcon(e, i)) or (select(3, GetSpellInfo(id))) }
				-- (3.0.9.26, Vaxum) a spot at a fixed rank casts that rank; Set As Main Totem still sets the totem
				-- itself (mainCast: as the totem bar casts it)
				if rank and SPCompat.TotemRankCast then
					-- (the rank really cast: a rank not learned yet casts the closest lower one, and says so)
					local rid, rn, text = SPCompat.TotemRankCast(id, rank)
					if rid and text then
						s.mainCast, s.cast, s.id, s.rank = cast, text, rid, rn or rank
						s.title = name .. " (Rank " .. (rn or rank) .. ")"
					end
				end
				list[#list + 1] = s
			end
		elseif kind == "spell" and WH.KnowsSpell(e) then
			local name = WH.SpellName(e)
			if name then
				local id = SPCompat.HighestKnownRank and SPCompat.HighestKnownRank(e) or e
				list[#list + 1] = { kind = "spell", id = id, name = name, cast = name, icon = WH.SpellIcon(id) }
			end
		elseif kind == "item" and WH.HasItem(e) then
			list[#list + 1] = { kind = "item", item = e, name = WH.ItemName(e) or "", use = "item:" .. e,
				icon = WH.ItemIcon(e) }
		end
	end
	return list
end
-- (3.0.9.26) a totem at any rank counts as on the wheel
function WH.HasTotem(w, key)
	local base = WH.BaseKey(key)
	for _, k in ipairs(WH.Cfg(w).totems) do if WH.BaseKey(k) == base then return true end end
	return false
end
-- add (on) or take out a totem: the settings page's click (Put It On). Off: every spot of it, at any rank
function WH.SetTotem(w, key, on)
	local list = WH.Cfg(w).totems
	local base = WH.BaseKey(key)
	local had = false
	for k = #list, 1, -1 do
		if WH.BaseKey(list[k]) == base then had = true; if not on then table.remove(list, k) end end
	end
	if on and not had and #list < WH.MAX then list[#list + 1] = key end
	WH.Changed()
end
-- (3.0.9.26, Vaxum) by spot, so the same totem can be on a wheel twice (each spot with its own Rank):
-- a new spot at place `at` (nil: the end), dragged up from a list; false when the wheel is full
function WH.AddSpot(w, key, at)
	local list = WH.Cfg(w).totems
	if #list >= WH.MAX then return false end
	at = math.max(1, math.min(tonumber(at) or (#list + 1), #list + 1))
	table.insert(list, at, key)
	WH.Changed()
	return true
end
-- spot `pos` of wheel `from` to place `at` of wheel `to` (at counts the places without it); false: `to` is full
function WH.MoveSpot(from, pos, to, at)
	local src = WH.Cfg(from).totems
	local key = src[pos]
	if not key then return false end
	local list = WH.Cfg(to).totems
	-- onto another wheel that already has it (the same rank): one spot there, as before (only a drag up from the
	-- lists below adds a second spot)
	local same
	if to ~= from then
		for k = 1, #list do if list[k] == key then same = k break end end
		if not same and #list >= WH.MAX then return false end
	end
	table.remove(src, pos)
	if same then
		table.remove(list, same)
		if at and same < at then at = at - 1 end
	end
	at = math.max(1, math.min(tonumber(at) or (#list + 1), #list + 1))
	table.insert(list, at, key)
	WH.Changed()
	return true
end
function WH.RemoveSpot(w, pos)
	local list = WH.Cfg(w).totems
	if not list[pos] then return end
	table.remove(list, pos)
	WH.Changed()
end
-- the rank a key's spot really casts (its Rank, or the closest lower one you know); nil: Highest
function WH.KeyRankCast(key)
	local kind, e, i, rank = WH.ParseKey(key)
	if kind ~= "totem" or not rank then return nil end
	local id = SP:GetTotemSpell(e, i)
	local n
	if id and SPCompat.TotemRankCast then n = select(2, SPCompat.TotemRankCast(id, rank)) end
	return n or rank
end
-- a totem spot's Rank: n (1..) or nil / 0 for Highest (the totem's own Rank)
function WH.SpotRank(w, pos)
	local _, _, _, r = WH.ParseKey(WH.Cfg(w).totems[pos])
	return r
end
function WH.SetSpotRank(w, pos, n)
	local list = WH.Cfg(w).totems
	if not list[pos] or WH.ParseKey(list[pos]) ~= "totem" then return end
	list[pos] = WH.RankKey(list[pos], n)
	WH.Changed()
end
-- (A139) a totem onto wheel w at place `at` (nil: the end): a drag up from All Your Totems, or along / onto a wheel
-- (from: the wheel it came off, for a move). A wheel holds a totem once; full (WH.MAX): not added. Returns true if done.
function WH.PlaceTotem(w, key, at, from)
	if from and from ~= w then
		local src = WH.Cfg(from).totems
		for k = #src, 1, -1 do if src[k] == key then table.remove(src, k) end end
	end
	local list = WH.Cfg(w).totems
	local was
	for k = #list, 1, -1 do if list[k] == key then was = k; table.remove(list, k) end end
	if not was and #list >= WH.MAX then
		if from and from ~= w then table.insert(WH.Cfg(from).totems, key) end   -- (full: it stays where it was)
		WH.Changed()
		return false
	end
	at = math.max(1, math.min(tonumber(at) or (#list + 1), #list + 1))
	table.insert(list, at, key)
	WH.Changed()
	return true
end
-- every totem off wheel w (its Take Every Totem Off)
function WH.ClearWheel(w)
	WH.Cfg(w).totems = {}
	WH.Changed()
end
-- how many wheels a totem is on (All Your Totems' green line)
function WH.OnWheels(key)
	local n = 0
	for _, w in ipairs(WH.Ids()) do
		if WH.HasTotem(w, key) then n = n + 1 end
	end
	return n
end

-- ---------------------------------------------------------------------------
-- The secure side
-- ---------------------------------------------------------------------------
-- key press: where the cursor is, and nothing to cast. Release: the slot in the direction moved, its action.
WH.PRE = [[
	if down then
		local ui = self:GetFrameRef("ui")
		local x, y
		if ui then x, y = ui:GetMousePosition() end
		self:SetAttribute("sp-ox", x)
		self:SetAttribute("sp-oy", y)
		self:SetAttribute("sp-picked", nil)
		self:SetAttribute("type", nil)
		self:SetAttribute("spell", nil)
		self:SetAttribute("macrotext", nil)
		self:SetAttribute("item", nil)
		return
	end
	self:SetAttribute("type", nil)
	self:SetAttribute("spell", nil)
	self:SetAttribute("macrotext", nil)
	self:SetAttribute("item", nil)
	self:SetAttribute("sp-picked", nil)
	local n = self:GetAttribute("sp-n") or 0
	local ox, oy = self:GetAttribute("sp-ox"), self:GetAttribute("sp-oy")
	local ui = self:GetFrameRef("ui")
	local x, y
	if ui then x, y = ui:GetMousePosition() end
	if n == 0 or not (ox and oy and x and y) then return end
	local dx = (x - ox) * (self:GetAttribute("sp-w") or 1)
	local dy = (y - oy) * (self:GetAttribute("sp-h") or 1)
	local dead = self:GetAttribute("sp-dead") or 20
	if dx * dx + dy * dy < dead * dead then return end
	local a = (90 - atan2(dy, dx)) % 360
	local step = 360 / n
	local k = floor((a + step / 2) / step) % n + 1
	self:SetAttribute("sp-picked", k)
	local t = self:GetAttribute("sp-type" .. k)
	if t == "spell" then
		self:SetAttribute("spell", self:GetAttribute("sp-spell" .. k))
		self:SetAttribute("type", "spell")
	elseif t == "macro" then
		self:SetAttribute("macrotext", self:GetAttribute("sp-macro" .. k))
		self:SetAttribute("type", "macro")
	elseif t == "item" then
		self:SetAttribute("item", self:GetAttribute("sp-item" .. k))
		self:SetAttribute("type", "item")
	end
]]
WH.POST = [[
	if not down then self:SetAttribute("type", nil) end
]]

function WH.Header()
	if WH.header then return WH.header end
	WH.header = CreateFrame("Frame", "ShamanPowerWheelHeader", UIParent, "SecureHandlerBaseTemplate")
	return WH.header
end
-- a wheel's button (out of combat, once)
function WH.Button(w)
	local b = WH.buttons[w]
	if b or InCombatLockdown() then return b end
	b = CreateFrame("Button", "ShamanPowerWheel" .. w, UIParent, "SecureActionButtonTemplate")
	b:SetSize(1, 1)
	b:SetPoint("CENTER")
	b:Hide()
	b:RegisterForClicks("AnyDown", "AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b.spWheel = w
	-- self:GetFrameRef("ui") in the snippet: the game's own call turns UIParent into a handle for it
	local setRef = rawget(_G, "SecureHandlerSetFrameRef")
	if setRef then setRef(b, "ui", UIParent) end
	WH.Header():WrapScript(b, "OnClick", WH.PRE, WH.POST)
	b:SetScript("PreClick", function(self, _, down) if down then WH.Open(self.spWheel) end end)
	b:SetScript("PostClick", function(self, _, down)
		if down then return end
		WH.Close()
		local k = self:GetAttribute("sp-picked")
		local slot = k and WH.slots[self.spWheel] and WH.slots[self.spWheel][k]
		if slot and slot.e and WH.MainOn(self.spWheel) then WH.Land(slot.e, slot.i) end   -- (totems only)
	end)
	WH.buttons[w] = b
	return b
end
-- Set As Main Totem's helper: writes the totem bar button's spell (the "attribute" action), as the flyout's SPFS
function WH.SetHelper(e, i, cast)
	local name = "SPWheelSet" .. e .. "_" .. i
	local totemBtn = _G["ShamanPowerAutoTotem" .. e]
	if not totemBtn or InCombatLockdown() then return _G[name] and name or nil end
	local h = _G[name] or CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	h:SetSize(1, 1)
	h:SetPoint("CENTER")
	h:Hide()
	h:RegisterForClicks("AnyUp", "AnyDown")
	h:SetAttribute("useOnKeyDown", false)
	h:SetAttribute("type", "attribute")
	h:SetAttribute("attribute-frame", totemBtn)
	h:SetAttribute("attribute-name", "spell1")
	h:SetAttribute("attribute-value", cast)
	return name
end
-- each slot's action onto its wheel's button (out of combat)
function WH.Push()
	if InCombatLockdown() then WH.pending = true return end
	WH.pending = nil
	local live, hasItems = {}, false
	for _, w in ipairs(WH.Ids()) do
		live[w] = true
		-- an added wheel's key is a CLICK binding, so it still reaches the button with ShamanPower switched off
		-- (that clears only the override keys Wheels 1-4 use): nothing to pick then
		local on = WH.On(w) and not (w > WH.COUNT and SP.IsOff and SP:IsOff())
		local list = on and WH.Slots(w) or {}
		WH.slots[w] = list
		local b = WH.Button(w)
		if b then
			b:SetAttribute("sp-n", #list)
			b:SetAttribute("sp-w", UIParent:GetWidth())
			b:SetAttribute("sp-h", UIParent:GetHeight())
			b:SetAttribute("sp-dead", WH.DEAD)
			local cast, main = WH.CastOn(w), WH.MainOn(w)
			for k = 1, WH.MAX do
				local s = list[k]
				local t, spell, macro, item
				if s and s.kind == "item" then
					hasItems = true
					if cast then t, item = "item", s.use end
				elseif s and s.kind == "spell" then
					if cast then t, spell = "spell", s.cast end   -- (Set As Main Totem: totems only)
				elseif s and main then
					local lines = {}
					local set = WH.SetHelper(s.e, s.i, s.mainCast or s.cast)   -- (a fixed-rank spot: the totem itself)
					if set then lines[#lines + 1] = "/click " .. set end
					if _G["SPFM" .. s.e .. "_" .. s.i] then lines[#lines + 1] = "/click SPFM" .. s.e .. "_" .. s.i end
					if cast then lines[#lines + 1] = "/cast " .. s.cast end
					if #lines > 0 then t, macro = "macro", table.concat(lines, "\n") end
				elseif s and cast then
					t, spell = "spell", s.cast
				end
				b:SetAttribute("sp-type" .. k, t)
				b:SetAttribute("sp-spell" .. k, spell)
				b:SetAttribute("sp-macro" .. k, macro)
				b:SetAttribute("sp-item" .. k, item)
			end
		end
		for _, key in ipairs(WH.Cfg(w).totems) do
			if WH.ParseKey(key) == "item" then hasItems = true end
		end
	end
	-- a deleted wheel's button (or one from another profile) picks nothing
	for w, b in pairs(WH.buttons) do
		if not live[w] then
			WH.slots[w] = {}
			b:SetAttribute("sp-n", 0)
		end
	end
	WH.hasItems = hasItems
	WH.itemSig = hasItems and WH.ItemSig() or nil
end
-- which of the wheels' items you have right now: the ring is pushed again (out of combat) only when that changes
function WH.ItemSig()
	local bits = {}
	for _, w in ipairs(WH.Ids()) do
		for _, key in ipairs(WH.Cfg(w).totems) do
			local kind, id = WH.ParseKey(key)
			if kind == "item" then bits[#bits + 1] = WH.HasItem(id) and "1" or "0" end
		end
	end
	return table.concat(bits)
end
-- Set As Main Totem on the Lua side, as a flyout pick (ShamanPower.lua, the flyout buttons' PostClick)
function WH.Land(e, i)
	if InCombatLockdown() then
		local totemBtn = SP.totemButtons and SP.totemButtons[e]
		local icons = SP.TotemIcons and SP.TotemIcons[e]
		if totemBtn and totemBtn.icon and icons and icons[i] then
			totemBtn.icon:SetTexture(icons[i])
			if SP.ShowEmptySlotArt then SP:ShowEmptySlotArt(e, false) end
		end
		SP.pendingAssignments = SP.pendingAssignments or {}
		SP.pendingAssignments[e] = i
		if SP.MarkAssignedInFlyout then SP:MarkAssignedInFlyout(e) end
		if SP.UpdateActiveTotemOverlays then SP:UpdateActiveTotemOverlays() end
		return
	end
	ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
	ShamanPower_Assignments[SP.player][e] = i
	SP:UpdateMiniTotemBar()
	SP:UpdateDropAllButton()
	SP:UpdateSPMacros()
	SP:SendMessage("ASSIGN " .. SP.player .. " " .. e .. " " .. i)
	if SP.UpdateFlyoutVisibility then SP:UpdateFlyoutVisibility(e) end
end

-- ---------------------------------------------------------------------------
-- The ring (an ordinary frame: shown and hidden in fights too)
-- ---------------------------------------------------------------------------
WH.BLUE = { 0.247, 0.663, 0.961 }
WH.ICON, WH.GAP = 40, 18
function WH.Ring()
	if WH.ring then return WH.ring end
	local f = CreateFrame("Frame", "ShamanPowerWheelRing", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetSize(10, 10)
	f:Hide()
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints(f)
	f.bg:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.bg:SetVertexColor(0.06, 0.09, 0.15, 0.92)
	f.mid = CreateFrame("Frame", nil, f)
	f.mid:SetSize(110, 110)
	f.mid:SetPoint("CENTER")
	f.midRing = f.mid:CreateTexture(nil, "BORDER")
	f.midRing:SetAllPoints(f.mid)
	f.midRing:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.midRing:SetVertexColor(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1)
	f.midFill = f.mid:CreateTexture(nil, "ARTWORK")
	f.midFill:SetPoint("TOPLEFT", 3, -3)
	f.midFill:SetPoint("BOTTOMRIGHT", -3, 3)
	f.midFill:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.midFill:SetVertexColor(0.06, 0.09, 0.15, 1)
	-- (A139) the ShamanPower logo, the brand kit's own (as the settings window's), still
	if SP.CreateTotemBuild then
		f.logo = SP:CreateTotemBuild(f.mid)
		f.logo:SetGraphicHeight(40)
		f.logo:SetFrameLevel(f.mid:GetFrameLevel() + 3)
	end
	f.name = f.mid:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(f.name, "labels", 14, "")
	f.name:SetWidth(100)
	f.name:SetWordWrap(true)
	f.line = f:CreateLine(nil, "ARTWORK")
	f.line:SetThickness(3)
	f.line:SetColorTexture(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1)
	f.icons = {}
	f:SetScript("OnUpdate", function(self) WH.Track(self) end)
	f:SetScript("OnHide", function() WH.HideTip() end)   -- (3.0.9.26: Show Tooltips' tooltip never outlives the ring)
	WH.ring = f
	return f
end
function WH.Open(w)
	local list = WH.slots[w]
	if not (list and #list > 0) then return end
	if WH.demoOn then return end   -- (the settings window's live preview has the ring: the key still casts)
	local f = WH.Ring()
	local scale = UIParent:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	f.ox, f.oy = cx / scale, cy / scale
	f.openedAt = GetTime()
	WH.Layout(f, w, list)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", f.ox, f.oy)
	f:Show()
	WH.CooldownsFresh(f)
	WH.Cooldowns(f)   -- (Show Totem Cooldown Timers: drawn on the first frame)
end
-- the ring for wheel w's slots (list): its size, the totems round it, the look (the live preview draws it too)
function WH.Layout(f, w, list)
	f.w, f.list, f.picked = w, list, nil
	WH.ICON = math.max(24, math.min(64, tonumber(WH.Look("iconSize")) or 40))   -- (A139: Icon Size)
	local n = #list
	-- (3.0.9.26, @goatgoat944; mockup A148) Show Totem Names: each spot's name under its icon (size 10, the labels
	-- font, outlined), wrapped a little wider than the icon, never cut; measured first so the ring makes room
	local named = WH.Look("names") == true
	local labelW = WH.ICON + 24
	local labelH = 0
	if named then
		-- as wide as the longest single word ("Flametongue"), so a word is never broken
		if not f.measure then f.measure = f:CreateFontString(nil, "OVERLAY"); f.measure:Hide() end
		SP:SetSPFont(f.measure, "labels", 10, "OUTLINE")
		for k = 1, n do
			for word in string.gmatch(list[k].name or "", "%S+") do
				f.measure:SetText(word)
				labelW = math.max(labelW, math.ceil(f.measure:GetStringWidth() or 0) + 6)
			end
		end
	end
	for k = 1, math.max(n, #f.icons) do
		local b = f.icons[k]
		if k <= n then
			if not b then
				b = CreateFrame("Frame", nil, f)
				b:SetSize(WH.ICON, WH.ICON)
				b.edge = b:CreateTexture(nil, "BACKGROUND")
				b.edge:SetPoint("TOPLEFT", -2, 2)
				b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
				b.tex = b:CreateTexture(nil, "ARTWORK")
				b.tex:SetAllPoints(b)
				b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				WH.MakeCooldown(b)
				f.icons[k] = b
			end
			b.tex:SetTexture(list[k].icon)
			WH.RankMark(b, list[k].rank)
			if named then
				if not b.label then
					b.label = b:CreateFontString(nil, "OVERLAY")
					b.label:SetPoint("TOP", b, "BOTTOM", 0, -3)
					b.label:SetJustifyH("CENTER")
					b.label:SetWordWrap(true)
				end
				SP:SetSPFont(b.label, "labels", 10, "OUTLINE")
				b.label:SetWidth(labelW)
				b.label:SetText(list[k].name or "")   -- (a fixed-rank spot: its plain name; the middle says the rank)
				b.label:Show()
				labelH = math.max(labelH, math.ceil(b.label:GetStringHeight() or 0))
			elseif b.label then
				b.label:Hide()
			end
			b:Show()
		elseif b then
			b:Hide()
		end
	end
	local r = math.max(90, (n * (WH.ICON + WH.GAP)) / (2 * math.pi))
	if named and n > 0 then
		-- grown until every spot's name is clear of the middle's circle, of the other names and of the other icons
		local tries = 0
		while not WH.NamesFit(r, n, labelW, labelH) and tries < 400 do r, tries = r + 2, tries + 1 end
	end
	local size = 2 * (r + WH.ICON / 2 + 16 + (named and (labelH + 3) or 0))
	f:SetSize(size, size)
	local step = 360 / n
	for k = 1, n do
		local b = f.icons[k]
		local theta = math.rad(90 - (k - 1) * step)
		b:ClearAllPoints()
		b:SetPoint("CENTER", f, "CENTER", r * math.cos(theta), r * math.sin(theta))
	end
	WH.ApplyLook(f)
	f.line:Hide()
	WH.Paint(f, nil)
end
-- (A139) the look the page's pictures pick: the background's strength, the middle's circle (Circle: the blue ring and
-- its fill; No Circle: the logo and name on their own; Nothing: an empty middle), what is in the middle (Logo + Name,
-- Logo Only, Name Only)
function WH.ApplyLook(f)
	local op = tonumber(WH.Look("opacity")) or 0.5
	f.bg:SetVertexColor(0.06, 0.09, 0.15, op)
	f.bg:SetShown(op > 0)
	local circle, middle = WH.Look("circle"), WH.Look("middle")
	f.midRing:SetShown(circle == "circle")
	f.midFill:SetShown(circle == "circle")
	local logo = circle ~= "nothing" and (middle == "logoname" or middle == "logo")
	local named = circle ~= "nothing" and (middle == "logoname" or middle == "name")
	f.named = named
	if f.logo then
		f.logo:ClearAllPoints()
		f.logo:SetPoint("CENTER", f.mid, "CENTER", 0, named and 10 or 0)
		f.logo:SetShown(logo and true or false)
	end
	f.name:ClearAllPoints()
	if logo and f.logo then
		f.name:SetPoint("TOP", f.logo, "BOTTOM", 0, -5)
		SP:SetSPFont(f.name, "labels", 12, "")
	else
		f.name:SetPoint("CENTER", f.mid, "CENTER", 0, 0)
		SP:SetSPFont(f.name, "labels", 14, "")
	end
	f.name:SetShown(named and true or false)
end
-- (3.0.9.26) Show Totem Names at radius r: each spot's name box (lw x lh, hung under its icon) stays clear of the
-- middle's circle (110 across, plus 6), of every other name and of every other icon (as big as when pointed at)
WH.MID_CLEAR = 55 + 6
function WH.NamesFit(r, n, lw, lh)
	local half, gap = (WH.ICON + 8) / 2, 2
	local step = 2 * math.pi / n
	for a = 1, n do
		local ta = math.pi / 2 - (a - 1) * step
		local ax, ay = r * math.cos(ta), r * math.sin(ta)
		local l1, b1, r1, t1 = ax - lw / 2, ay - half - 3 - lh, ax + lw / 2, ay - WH.ICON / 2 - 3
		-- the middle: the box's nearest point to the center
		local nx = math.max(l1, math.min(0, r1))
		local ny = math.max(b1, math.min(0, t1))
		if nx * nx + ny * ny < WH.MID_CLEAR * WH.MID_CLEAR then return false end
		for c = 1, n do
			if c ~= a then
				local tc = math.pi / 2 - (c - 1) * step
				local cx, cy = r * math.cos(tc), r * math.sin(tc)
				-- its icon
				if l1 < cx + half + gap and cx - half - gap < r1 and b1 < cy + half + gap and cy - half - gap < t1 then
					return false
				end
				-- its name
				local l2, b2, r2, t2 = cx - lw / 2, cy - half - 3 - lh, cx + lw / 2, cy - WH.ICON / 2 - 3
				if l1 < r2 + gap and l2 - gap < r1 and b1 < t2 + gap and b2 - gap < t1 then return false end
			end
		end
	end
	return true
end
-- (3.0.9.26, Vaxum; mockup A147) a spot at a fixed rank: R1 (R2 ...) in white, black outline, in the icon's
-- bottom-right corner, in the bar's labels font, over its cooldown; Highest: no mark, as today. The totem bar's own
-- mark (SP:PaintCopyMark, the one every R1 in game uses), on a frame over the spot's cooldown
function WH.RankMark(b, rank)
	if rank and not b.spCopyMarkHost then
		local hold = CreateFrame("Frame", nil, b)
		hold:SetAllPoints(b)
		hold:SetFrameLevel((b.cooldown and b.cooldown:GetFrameLevel() or b:GetFrameLevel()) + 3)
		b.spCopyMarkHost = hold
	end
	SP:PaintCopyMark(b, rank)
	b.rankText = b.spCopyMark
end
function WH.Close()
	if WH.ring then WH.ring:Hide() end
end
-- the slot the cursor points at, as the secure side works it out (nil: in the middle)
function WH.PickAt(ox, oy, x, y, n)
	if n == 0 then return nil end
	local dx, dy = x - ox, y - oy
	if dx * dx + dy * dy < WH.DEAD * WH.DEAD then return nil end
	local a = (90 - math.deg(math.atan2(dy, dx))) % 360
	local step = 360 / n
	return math.floor((a + step / 2) / step) % n + 1
end
function WH.Paint(f, k)
	-- (A139) Gray Out The Others: while one is pointed at, every other totem gray and faded back
	local gray = k and WH.Look("point") == "gray"
	for i, b in ipairs(f.icons) do
		if i == k then b.edge:SetColorTexture(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1); b:SetSize(WH.ICON + 8, WH.ICON + 8)
		else b.edge:SetColorTexture(0, 0, 0, 1); b:SetSize(WH.ICON, WH.ICON) end
		local dim = gray and i ~= k
		b.tex:SetDesaturated(dim and true or false)
		if dim then b.tex:SetVertexColor(0.7, 0.7, 0.7) else b.tex:SetVertexColor(1, 1, 1) end
		b:SetAlpha(dim and 0.6 or 1)
		-- (3.0.9.26) Show Totem Names: the one pointed at in white, the others light gray
		if b.label then
			if i == k then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(0.85, 0.85, 0.85) end
		end
	end
	if k and f.list[k] then
		f.name:SetText(f.list[k].title or f.list[k].name)   -- (a fixed-rank spot: "Searing Totem (Rank 1)")
		f.line:SetStartPoint("CENTER", f.mid)
		f.line:SetEndPoint("CENTER", f.icons[k])
		f.line:Show()
	else
		f.name:SetText(WH.Name(f.w))
		f.line:Hide()
	end
	WH.Tip(f, k)
end
-- (3.0.9.26, @goatgoat944; mockup A148) Show Tooltips: the game's own tooltip for the spot pointed at, beside its
-- icon, the one its totem bar button shows. Set only when the spot pointed at changes (Paint), gone in the middle, on
-- letting go and whenever the ring hides; never in the settings' live preview. Reads only: in fights too.
function WH.Tip(f, k)
	local s = k and f.list and f.list[k]
	local b = k and f.icons[k]
	if not (s and b and WH.Look("tips") == true and f:IsShown() and not WH.demoOn) then
		WH.HideTip()
		return
	end
	-- beside it, away from the ring: a spot on the left half opens it to the left, so the ring stays in sight
	local x = math.cos(math.rad(90 - (k - 1) * 360 / math.max(1, #f.list)))
	if x < -0.01 then GameTooltip:SetOwner(b, "ANCHOR_LEFT") else GameTooltip:SetOwner(b, "ANCHOR_RIGHT") end
	if s.kind == "item" then
		GameTooltip:SetItemByID(s.item)
	elseif s.e and not s.rank then
		GameTooltip:SetSpellByID(SPCompat.TotemTooltipID and SPCompat.TotemTooltipID(s.id) or s.id)   -- (its picked rank)
	else
		GameTooltip:SetSpellByID(s.id)   -- (a spell: its highest rank; a fixed-rank spot: that rank)
	end
	GameTooltip:Show()
	WH.tipOwner = b
end
function WH.HideTip()
	local o = WH.tipOwner
	WH.tipOwner = nil
	if o and GameTooltip:GetOwner() == o then GameTooltip:Hide() end
end
function WH.Track(f)
	-- a key let go where the game never told us (a loading screen, the window losing focus): put away
	if GetTime() - (f.openedAt or 0) > 30 then f:Hide() return end
	local scale = UIParent:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local k = WH.PickAt(f.ox, f.oy, x / scale, y / scale, #f.list)
	if k ~= f.picked then
		f.picked = k
		WH.Paint(f, k)
	end
	-- Show Totem Cooldown Timers: ten times a second, as the totem bar's cooldown pass
	local now = GetTime()
	if now >= (f.cdAt or 0) then
		f.cdAt = now + 0.1
		WH.Cooldowns(f)
	end
end

-- ---------------------------------------------------------------------------
-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers: each totem's cooldown on the ring, drawn by the core the
-- way the flyouts' are (ShamanPower:PaintTotemCooldownLook): on WoW: Forever the game's own cooldown widget, so it
-- works in fights; the wheel's own style, direction, edge and time (WH.CdLook)
-- ---------------------------------------------------------------------------
-- an icon's cooldown pieces, as a flyout button's: the Cooldown widget (its child: the engine's end signal finds the
-- icon by it), the time's text above it, .icon for the core's sweeps
function WH.MakeCooldown(b)
	b.icon = b.tex
	-- square, as the ring's icons are: the Totem Bar's Icon Shape stays off the sweeps drawn on them
	if SP.SetIconShapeOwn then SP:SetIconShapeOwn(b.tex, "default") end
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(b.tex)
	cd:SetDrawSwipe(true)
	cd:SetSwipeColor(0, 0, 0, 0.8)
	if cd.SetDrawBling then cd:SetDrawBling(false) end
	cd:SetHideCountdownNumbers(true)
	b.cooldown = cd
	local hold = CreateFrame("Frame", nil, b)
	hold:SetAllPoints(b)
	hold:SetFrameLevel(cd:GetFrameLevel() + 1)
	if SP.KeepAboveCooldown then SP:KeepAboveCooldown(b, hold, 2) end
	local t = hold:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	if SP.AdoptSPFont then SP:AdoptSPFont(t, "timers") end
	if SP.SizeTotemCooldownText then SP:SizeTotemCooldownText(t) end
	t:SetPoint("CENTER", b, "CENTER", 0, 0)
	local c = SP.opt and SP.opt.totemCooldownTextColor
	t:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
	t:SetShadowOffset(1, -1)
	t:Hide()
	b.cooldownText = t
end
-- an icon's cooldown taken off
function WH.ClearCooldown(b)
	if not b.spCd then return end
	b.spCd = nil
	if SP.ClearTotemCooldownVisual then SP:ClearTotemCooldownVisual(b) end
	b.cooldownText:Hide()
end
-- the ring opening (fresh): the game's widgets styled for the wheel's Show Cooldown Time, every icon asked afresh
function WH.CooldownsFresh(f)
	local look = WH.CdLook()
	for _, b in ipairs(f.icons) do
		b._engineCDKey = nil
		if look and SP.StyleEngineCooldown then SP:StyleEngineCooldown(b.cooldown, look) end
	end
	f.cdAt = nil
end
function WH.Cooldowns(f)
	local look = WH.CdLook()
	local list = f.list or {}
	for k, b in ipairs(f.icons) do
		local s = list[k]
		if look and s and s.id and b:IsShown() and SP.PaintTotemCooldownLook then
			SP:PaintTotemCooldownLook(b, s.id, look)
			b.spCd = true
		elseif look and s and s.kind == "item" and b:IsShown() and SP.PaintTotemCooldownLook then
			-- (3.0.9.26) an item: its cooldown drawn the same way, from the game's item cooldown
			local start, dur = WH.ItemCooldown(s.item)
			if start and dur > 1.5 and start + dur > GetTime() then
				SP:PaintTotemCooldownLook(b, nil, look, start, dur)
				b.spCd = true
			else
				WH.ClearCooldown(b)
			end
		else
			WH.ClearCooldown(b)
		end
	end
end
-- an item's cooldown start, duration, read as Ready Reminders' Item Cooldown reads it: the game's when it says (plain
-- numbers), else the last run it said (WoW: Forever may hide it in a fight: a hidden value is never compared or kept)
WH.itemCd = {}
function WH.ItemCooldown(id)
	local get = (C_Container and C_Container.GetItemCooldown) or rawget(_G, "GetItemCooldown")
	if get and id then
		local ok, start, dur, enable = pcall(get, id)
		local secret = issecretvalue
		if ok and not (secret and (secret(start) or secret(dur) or secret(enable)))
			and type(start) == "number" and type(dur) == "number" and enable ~= false and enable ~= 0 then
			local last = WH.itemCd[id]
			if not last then last = {}; WH.itemCd[id] = last end
			last[1], last[2] = start, dur
			return start, dur
		end
	end
	local last = WH.itemCd[id]
	if last then return last[1], last[2] end
	return nil, nil
end
-- a totem's own cooldown in seconds (nil: none; the global cooldown is not one)
function WH.BaseCooldown(id)
	if not (id and GetSpellBaseCooldown) then return nil end
	local ok, sec = pcall(function()
		local ms = GetSpellBaseCooldown(id)
		if type(ms) == "number" and ms > 1500 then return ms / 1000 end
	end)
	if ok then return sec end
	return nil
end
-- the live preview: with Show Totem Cooldown Timers on, the wheel's totem with the shortest real cooldown (Earthbind,
-- Grounding ...) shows it running over and over, its own length, as the player's choices draw it. A wheel with no
-- totem that has a cooldown: none (a totem with none never shows one; the page's pictures show the styles)
function WH.DemoCooldowns(f)
	for _, b in ipairs(f.icons) do WH.ClearCooldown(b) end
	local look = WH.CdLook()
	local b, len
	for k, s in ipairs(f.list or {}) do
		local cd = WH.BaseCooldown(s.id)
		if cd and f.icons[k] and (not len or cd < len) then b, len = f.icons[k], cd end
	end
	if not (look and b and SP.PaintTotemCooldownLook) then f:SetScript("OnUpdate", nil) return end
	f.demoCdStart, f.demoIcon = GetTime(), b
	local function paint(self)
		local now = GetTime()
		if now - self.demoCdStart >= len then self.demoCdStart = now end
		SP:PaintTotemCooldownLook(b, nil, look, self.demoCdStart, len)
		b.spCd = true
	end
	local tick = 0
	f:SetScript("OnUpdate", function(self, el)
		tick = tick + (el or 0)
		if tick < 0.05 then return end
		tick = 0
		paint(self)
	end)
	paint(f)
end

-- ---------------------------------------------------------------------------
-- Keys and changes
-- ---------------------------------------------------------------------------
for w = 1, WH.COUNT do
	SP.KeybindButtons["SHAMANPOWER_WHEEL" .. w] = "ShamanPowerWheel" .. w
end
function WH.Changed()
	WH.Push()
	if SP.SetupKeybindings then SP:SetupKeybindings() end
	if WH.SyncOptions then WH.SyncOptions() end
	if SP.KeybindModeWheelsChanged then SP:KeybindModeWheelsChanged() end   -- (Keybind Mode open: its wheel tiles again)
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:RegisterEvent("SPELLS_CHANGED")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:RegisterEvent("UI_SCALE_CHANGED")
	f:RegisterEvent("DISPLAY_SIZE_CHANGED")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	-- (3.0.9.26) an item on a wheel used up or picked up: only with an item on a wheel, only when what you have changed
	f:RegisterEvent("BAG_UPDATE_DELAYED")
	f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	f:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_LOGIN" and WH.SyncOptions then WH.SyncOptions() end   -- (the added wheels' key rows)
		if event == "PLAYER_ENTERING_WORLD" then WH.Close() end
		if event == "PLAYER_REGEN_ENABLED" and not WH.pending then return end
		if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
			if not WH.hasItems then return end
			if not InCombatLockdown() and WH.ItemSig() == WH.itemSig then return end
		end
		if InCombatLockdown() then WH.pending = true return end
		WH.Push()
	end)
end
-- (3.0.9.26) ShamanPower switched off or on (an added wheel's key: Push), another profile (its own added wheels,
-- their key rows)
if SP.OnOnOff then SP:OnOnOff(function() WH.Push() end) end
if hooksecurefunc and SP.OnProfileChanged then hooksecurefunc(SP, "OnProfileChanged", function() WH.Changed() end) end
-- the flyouts made again (their SPFM helpers): the slots' macros again
if hooksecurefunc and SP.SetupTotemFlyouts then hooksecurefunc(SP, "SetupTotemFlyouts", function() WH.Push() end) end

-- ---------------------------------------------------------------------------
-- (A139) The look changed, the module's switch, Reset Page Settings
-- ---------------------------------------------------------------------------
-- a look change: the ring if it's open, the live preview, the page
function WH.LookChanged()
	local f = WH.ring
	if f and f:IsShown() and f.list and not WH.demoOn then
		local picked = f.picked
		WH.Layout(f, f.w, f.list)   -- (3.0.9.26: Show Totem Names changes the ring's size)
		f.picked = picked
		WH.ApplyLook(f); WH.Paint(f, f.picked)
		WH.CooldownsFresh(f); WH.Cooldowns(f)   -- (Show Totem Cooldown Timers' choices)
	end
	if WH.demoOn then SP:TotemWheelDemo(true) end
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end
function SP:TotemWheelModuleOn() return WH.ModuleOn() end
function SP:SetTotemWheelModuleOn(v)
	SP:EnsureProfileTable("totemWheel")
	if v then SP.opt.totemWheel.enabled = nil else SP.opt.totemWheel.enabled = false end
	if not v then WH.Close() end
	WH.Changed()
end
-- Reset Page Settings: the look, and each wheel's name and switches. The totems on the wheels and their keys stay
-- (the keys are WoW's own bindings), and so does the module's switch (the sidebar's).
function SP:TotemWheelResetPage()
	if InCombatLockdown() then return end
	SP:EnsureProfileTable("totemWheel")
	local t = SP.opt.totemWheel
	local keepOn = t.enabled
	for k in pairs(t) do t[k] = nil end
	t.enabled = keepOn
	for _, w in ipairs(WH.Ids()) do
		local c = WH.Cfg(w)
		c.name, c.on, c.cast, c.main = nil, nil, nil, nil
	end
	WH.Changed()
	WH.LookChanged()
end

-- ---------------------------------------------------------------------------
-- (A139) The live preview: the first wheel you've put totems on (none yet: your first six totems), as your look picks
-- draw it, pointing at its second totem; the ring itself, borrowed into the settings window's pane
-- ---------------------------------------------------------------------------
function SP:TotemWheelDemo(on)
	local f = WH.Ring()
	if not on then
		WH.demoOn = nil
		for _, b in ipairs(f.icons) do WH.ClearCooldown(b) end   -- (the preview's cooldown: never on the real ring)
		f:SetScript("OnUpdate", function(self) WH.Track(self) end)
		f:Hide()
		return
	end
	WH.demoOn = true
	local w, list = 1, nil
	for _, i in ipairs(WH.Ids()) do
		local s = WH.Slots(i)
		if #s > 0 then w, list = i, s break end
	end
	if not list then
		list = {}
		for _, t in ipairs(WH.AllTotems()) do
			if #list < 6 then list[#list + 1] = { e = t.e, i = t.i, id = t.id, name = t.name, icon = t.icon } end
		end
	end
	if #list == 0 then f:Hide() return end
	f:SetScript("OnUpdate", nil)
	WH.Layout(f, w, list)
	f.picked = math.min(2, #list)
	WH.Paint(f, f.picked)
	f:Show()
	WH.DemoCooldowns(f)   -- (Show Totem Cooldown Timers on: the totem pointed at, cooling down over and over)
end
if SP.RegisterPreview then
	SP:RegisterPreview("totemwheel", { frame = function() return WH.Ring() end, demo = "SP:TotemWheelDemo", pad = 24,
		pane = { maxScale = 1.6 } })
end

-- ---------------------------------------------------------------------------
-- (A139) Settings > Bars > Totem Wheel (fluffy.totemwheel_page). Your Wheels, All Your Totems and the look's pictures
-- are drawn by ShamanPower_Config/WheelIcons.lua (SP.OptionCustomRow, below); each wheel's key by the key box
-- (Widgets.lua KEYBOXES). The descriptions' text is what the settings search finds.
-- ---------------------------------------------------------------------------
if SP.options and SP.options.args and SP.options.args.fluffy and SP.options.args.fluffy.args then
	local a = {
		intro = { type = "description", width = "full", fontSize = "medium",
			name = "Hold a wheel's key: its totems open in a ring at your cursor. Move toward one and let go. Let go in the"
				.. " middle and nothing happens. Works in fights." },
		wheelRows = { type = "description", width = "full", name = " ",
			desc = "Your Wheels: Wheel 1, Wheel 2, Wheel 3, Wheel 4. Drag a totem along its wheel, onto another wheel, or"
				.. " down to take it off. Click a wheel's name: Rename, Turn On, Cast On Release, Set As Main Totem, Take Every"
				.. " Totem Off, Delete This Wheel. Add a Wheel." },
		wheelPool = { type = "description", width = "full", name = " ",
			desc = "All Your Totems: drag a totem up onto a wheel; the same totem on as many wheels as you like. Put It On." },
		-- (3.0.9.26, Diex1000) spells and items, dragged onto wheels the same way
		wheelSpells = { type = "description", width = "full", name = " ",
			desc = "Your Spells: drag a spell up onto a wheel; the same spell on as many wheels as you like. Put It On." },
		wheelItems = { type = "description", width = "full", name = " ",
			desc = "Your Items: drag an item up onto a wheel: potions, trinkets, anything in your bags with a use. Put It On." },
		wheelLook = { type = "description", width = "full", name = " ",
			desc = "Look: Background (Solid, See-Through, None), Pointing At A Totem (Blue Edge, Gray Out The Others), The"
				.. " Middle's Circle (Circle, No Circle, Nothing), In The Middle (Logo + Name, Logo Only, Name Only), Tooltips"
				.. " (No Tooltips, Show Tooltips), Totem Names (No Names, Show Totem Names)." },
		opacity = { type = "range", name = "Background Opacity", min = 0, max = 1, step = 0.05, isPercent = true,
			desc = "How dark the wheel's background is. The Background pictures above set it too.",
			get = function() return tonumber(WH.Look("opacity")) or 0.5 end,
			set = function(_, v) WH.SetLook("opacity", v) end },
		iconSize = { type = "range", name = "Icon Size", min = 24, max = 64, step = 1,
			desc = "How big the totems on the wheel are.",
			get = function() return tonumber(WH.Look("iconSize")) or 40 end,
			set = function(_, v) WH.SetLook("iconSize", v) end },
		-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers: the Totem Bar's cooldown choices, the wheel's own
		cdOn = { type = "toggle", width = "full", name = "Show Totem Cooldown Timers",
			desc = "Show each totem's cooldown on the wheel, so you can see what isn't ready yet.",
			get = function() return WH.Look("cdOn") == true end,
			set = function(_, v)
				WH.SetLook("cdOn", v and true or false)
				if v and WH.Look("cdText") ~= false and SP.EnableCountdownNumbers then SP:EnableCountdownNumbers() end
			end },
		cdLook = { type = "description", width = "full", name = " ",
			desc = "Cooldown Style: Clock Sweep, Vertical - Grays Out, Vertical - Fills Back In, None." },
		cdDir = { type = "select", name = "Sweep Direction",
			desc = "Where the gray (Grays Out) or color (Fills Back In) starts: From The Top or From The Bottom.",
			values = { top = "From The Top", bottom = "From The Bottom" }, sorting = { "top", "bottom" },
			hidden = function() local s = WH.Look("cdStyle") return s ~= "vertical" and s ~= "reverse" end,
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdDir") or (WH.Look("cdStyle") == "reverse" and "bottom" or "top") end,
			set = function(_, v) WH.SetLook("cdDir", v) end },
		cdEdge = { type = "toggle", width = "full", name = "Clock Sweep Edge",
			desc = "The bright line that travels around the icon with the Clock Sweep. Off for a plain dark sweep.",
			hidden = function() return WH.Look("cdStyle") ~= "radial" end,
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdEdge") ~= false end,
			set = function(_, v) WH.SetLook("cdEdge", v and true or false) end },
		cdText = { type = "toggle", width = "full", name = "Show Cooldown Time",
			desc = "Show the time left as a number on the totem. Off for just the sweep.",
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdText") ~= false end,
			set = function(_, v)
				WH.SetLook("cdText", v and true or false)
				if v and SP.EnableCountdownNumbers then SP:EnableCountdownNumbers() end
			end },
		cdNote = { type = "description", width = "full",
			name = "|cffffa040Turn on WoW's \"Show Numbers for Cooldowns\" setting to see the time left.|r",
			hidden = function()
				return not (WH.Look("cdOn") == true and WH.Look("cdText") ~= false and SP.EngineCooldownsOn
					and SP:EngineCooldownsOn() and SP.CountdownNumbersEnabled and not SP:CountdownNumbersEnabled())
			end },
	}
	for w = 1, WH.COUNT do
		a["key" .. w] = { type = "description", width = "full", fontSize = "medium",
			name = function()
				local k = GetBindingKey("SHAMANPOWER_WHEEL" .. w)
				return WH.Name(w) .. (k and ("  |cffFFD100" .. k .. "|r") or "")
			end }
	end
	local group = { type = "group", name = "Totem Wheel", order = 12.6, args = a }
	SP.options.args.fluffy.args.totemwheel_page = group
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[a.wheelRows] = "wheelRows"
	SP.OptionCustomRow[a.wheelPool] = "wheelPool"
	SP.OptionCustomRow[a.wheelSpells] = "wheelSpells"
	SP.OptionCustomRow[a.wheelItems] = "wheelItems"
	SP.OptionCustomRow[a.wheelLook] = "wheelLook"
	SP.OptionCustomRow[a.cdLook] = "wheelCdLook"
	for w = 1, WH.COUNT do SP.OptionCustomRow[a["key" .. w]] = "keybox_wheel" .. w end
	if SP.OrderSettingsBands then
		SP.OrderSettingsBands(group, {
			{ header = "wheels_header", name = "Your Wheels", keys = { "wheelRows" } },
			{ header = "pool_header", name = "All Your Totems", keys = { "wheelPool" } },
			{ header = "spells_header", name = "Your Spells", keys = { "wheelSpells" } },
			{ header = "items_header", name = "Your Items", keys = { "wheelItems" } },
			{ header = "look_header", name = "Look", keys = { "wheelLook", "opacity", "iconSize" } },
			{ header = "cd_header", name = "Show Totem Cooldown Timers",
				keys = { "cdOn", "cdLook", "cdDir", "cdEdge", "cdText", "cdNote" } },
			{ header = "keys_header", name = "Keys", keys = { "key1", "key2", "key3", "key4" } },
			{ keys = { "intro" } },
		})
	end
	-- (3.0.9.26) an added wheel's key row, under Wheel 4's in Keys here and in General > Keybinds (the same key box,
	-- ShamanPower_Config Widgets.lua), made again whenever the wheels change (WH.Changed) or the profile does
	WH.keyRowsMade = {}
	function WH.SyncOptions()
		local kb = SP.options.args.settings and SP.options.args.settings.args
			and SP.options.args.settings.args.settings_keybinds
		local kargs = kb and kb.args
		local live = {}
		local n = 0
		SP.KeyActionNames = SP.KeyActionNames or {}
		for _, w in ipairs(WH.Ids()) do
			-- every wheel's key action by the player's name for it (the chat line when a key moves: Wheels 1-4 too)
			SP.KeyActionNames[WH.Action(w)] = function() return WH.Name(w) end
			if w > WH.COUNT then
				n = n + 1
				live[w] = true
				local row = a["key" .. w] or { type = "description", width = "full", fontSize = "medium",
					name = function()
						local k = GetBindingKey(WH.Action(w))
						return WH.Name(w) .. (k and ("  |cffFFD100" .. k .. "|r") or "")
					end }
				row.order = (tonumber(a.key4.order) or 0) + n
				a["key" .. w] = row
				SP.OptionCustomRow[row] = "keybox_wheel" .. w
				if kargs then
					local krow = kargs["wheel_key_" .. w] or { type = "description", width = "full", fontSize = "medium",
						name = function()
							local k = GetBindingKey(WH.Action(w))
							return WH.Name(w) .. (k and ("  |cffFFD100" .. k .. "|r") or "")
						end }
					-- (after Totem Wheel 4's row, before Number Keys In Open Flyouts)
					krow.order = 4.645 + n / 10000
					kargs["wheel_key_" .. w] = krow
					SP.OptionCustomRow[krow] = "keybox_wheel" .. w
				end
				WH.keyRowsMade[w] = true
				SP.KeyActionNames = SP.KeyActionNames or {}
				SP.KeyActionNames[WH.Action(w)] = function() return WH.Name(w) end
			end
		end
		-- a deleted wheel (or another profile's): its rows go
		for w in pairs(WH.keyRowsMade) do
			if not live[w] then
				if a["key" .. w] then SP.OptionCustomRow[a["key" .. w]] = nil; a["key" .. w] = nil end
				if kargs and kargs["wheel_key_" .. w] then
					SP.OptionCustomRow[kargs["wheel_key_" .. w]] = nil
					kargs["wheel_key_" .. w] = nil
				end
				-- (its key, if another profile or character still has it, reads plainly in the chat line)
				if SP.KeyActionNames then SP.KeyActionNames[WH.Action(w)] = function() return "an old Totem Wheel" end end
				WH.keyRowsMade[w] = nil
			end
		end
		-- the key boxes themselves (ShamanPower_Config, loaded before this module)
		if SP.TotemWheelKeyBoxes then SP.TotemWheelKeyBoxes() end
	end
	if SP.opt then WH.SyncOptions() end
end
