-- ShamanPower_Config :: TotemBarIcons
-- The Totem Bar's Bar tab as an icon page (A15, 2026-10-07), on the shared icon row
-- (IconRow.lua). Two rows:
--   Buttons: the bar's buttons as they sit on it: the four elements in the bar's order
--     (each shows its assigned totem, its element's 2 px line under it), then Drop All
--     (the real Drop All icon, the four lines under it) and, on TBC Anniversary, Earth
--     Shield. Click: on or off the bar. Right-click: its menu (an element: its Drop All
--     place / Not Dropped and its keys; Drop All: the whole drop order, Blizzard Totem
--     Sets on WoW: Forever, its key; Earth Shield: its Flyout, Players In The Flyout,
--     Running Out). Drag an element: its place on the bar (opt.totemBarOrder).
--   Totems: a line per element, every totem this game has, in the flyout's order.
--     Click: in or out of its element's flyout. Right-click: Pulse Bar, Pulse Flash (the
--     9 that pulse), Counts As Temporary (Put Your Usual Totem Back), its key, Copy /
--     Paste / Copy To, Hide From The Flyout, Reset This Totem.
-- No new saved keys: every value is today's setting (Show Earth Totem ..., Show Drop All
-- Button, totemBarOrder, dropOrder and the Excludes, flyoutTotems, the pulse lists,
-- (3.0.9.14: dropAllFirst, Drop All dragged to the start; quickTotemPicks, a totem's Quick Totem spot)
-- (3.0.9.17: totemRank, the rank a totem is cast at: Rank in its menu, SP:SetTotemRank)
-- usualTotemTemp, the Earth Shield flyout and its filter, the Blizzard Totem Sets
-- switches) and Earth Shield's own Running Out slot (ShamanPowerCdItems.lua type 12).
-- The pulse lists keep their old form: a totem turned Off turns its "Only Show ... for
-- Specific Totems" switch on (a list ticked while that switch was off did nothing and
-- starts afresh), the last one turned On again turns it off.
local _, ns = ...
local Core = ns.Core
local SP = ShamanPower
if not (Core and SP and ns.IconRow) then return end

local Menu = ns.IconRow.Menu
local Slider = Menu.Slider
local SEP = { separator = true }
local FOREVER = SPCompat and SPCompat.FOREVER

local ELEM = { "Earth", "Fire", "Water", "Air" }
local EKEY = { "earth", "fire", "water", "air" }
local SHOW_KEY = { "totemBarShowEarth", "totemBarShowFire", "totemBarShowWater", "totemBarShowAir" }
local EXCLUDE_KEY = { "excludeEarthFromDropAll", "excludeFireFromDropAll", "excludeWaterFromDropAll", "excludeAirFromDropAll" }
local ORD = { "1st", "2nd", "3rd", "4th" }
local BIND_BUTTON = { "SHAMANPOWER_EARTH_TOTEM", "SHAMANPOWER_FIRE_TOTEM", "SHAMANPOWER_WATER_TOTEM", "SHAMANPOWER_AIR_TOTEM" }
local BIND_FLYOUT = { "SHAMANPOWER_FLYOUT_EARTH", "SHAMANPOWER_FLYOUT_FIRE", "SHAMANPOWER_FLYOUT_WATER", "SHAMANPOWER_FLYOUT_AIR" }
local DROPALL, ES, RECALL, TCALL = "dropall", "es", "recall", "totemiccall"
-- Totemic Recall (its Bar choice: Totem Bar): its icon sits after Drop All here, with the Cooldown Bar
-- page's own menu for it (CdbarIcons.lua ns.CdbarRecall); on the Cooldown Bar it is on that page instead
local function RecallHere() return ns.CdbarRecall ~= nil and SP.RecallOnTotemBarPage ~= nil and SP:RecallOnTotemBarPage() end
-- (3.0.9.24, the owner) WoW: Forever's Totemic Call the same way, after Totemic Recall (CdbarIcons.lua ns.CdbarCall)
local function CallHere() return ns.CdbarCall ~= nil and SP.CallOnTotemBarPage ~= nil and SP:CallOnTotemBarPage() end
-- the Cooldown Bar item a Buttons row key stands for (Totemic Recall, Totemic Call); nil for the rest
local function CdbarItem(k)
	if k == RECALL then return ns.CdbarRecall end
	if k == TCALL then return ns.CdbarCall end
	return nil
end
local ES_SLOT = 12          -- Earth Shield's own Running Out settings (ShamanPowerCdItems.lua)
local COTE = 66842          -- Call of the Elements: the Drop All button's icon with Blizzard's totem sets
local GENERIC_DROPALL = 136024

local BTN_CAPTION = "|cff3FA9F5CLICK|r a button to show or hide it on the bar. |cff3FA9F5RIGHT-CLICK|r it for its settings."
	.. " |cff3FA9F5DRAG|r an element to move it on the bar, or Drop All, Totemic Recall or Totemic Call to the start or end."
	.. " |cff3FA9F5MOUSE WHEEL|r over"
	.. " an element to change its totem."
	.. " |cff3FA9F5Dark|r: not learned yet."
local BTN_CAPTION_NATIVE = "|cff3FA9F5RIGHT-CLICK|r Drop All for its drop order and Blizzard Totem Sets. You use Blizzard's"
	.. " Totem Bar (Totem Bar > Style), so its own buttons are on screen instead of ShamanPower's."
local TOT_CAPTION = "|cff3FA9F5CLICK|r a totem to show or hide it in its flyout. |cff3FA9F5RIGHT-CLICK|r it for its settings."
	.. " |cff3FA9F5DRAG|r it along its line to change the order they fly out in."
	.. " |cff3FA9F5Dark|r totems aren't learned yet: set them up now, they show once learned."
local TOT_CAPTION_NATIVE = "|cff3FA9F5RIGHT-CLICK|r a totem for its settings. Blizzard's Totem Bar shows its own flyouts,"
	.. " so a click here doesn't change them."

local function O() return SP.opt end
local function Run(fn, ...)
	if type(SP[fn]) ~= "function" then return end
	local ok, err = pcall(SP[fn], SP, ...)
	if not ok then geterrorhandler()(err) end
end
local function Say(text) print("|cff0070ddShamanPower|r: " .. text) end

local function SpellTexture(id)
	if not id then return nil end
	if C_Spell and C_Spell.GetSpellTexture then
		local t = C_Spell.GetSpellTexture(id)
		if t then return t end
	end
	if GetSpellTexture then
		local t = GetSpellTexture(id)
		if t then return t end
	end
	return (select(3, GetSpellInfo(id)))
end

-- Blizzard's Totem Bar in place of ShamanPower's (WoW: Forever, Totem Bar > Style): its own
-- buttons and flyouts are on screen, so only Drop All and the totems' menus mean something
local function Native()
	if not (FOREVER and SP.HasTotemBar and SP:HasTotemBar()) then return false end
	return O().useBlizzardTotemBar == true
end
local function HasESButton() return not (SPCompat and SPCompat.earthShieldExists == false) end

local function KeyText(binding)
	local key = binding and GetBindingKey and GetBindingKey(binding)
	if not key then return "Not Set" end
	if key:find("META-", 1, true) then return (key:gsub("META%-", "SUPER-")) end   -- (3.0.9.22, the owner: SUPER)
	return (GetBindingText and GetBindingText(key, "KEY_")) or key
end
local function KeybindMode() Run("SetKeybindMode", true) end

-- a choice from a list ({ value, label } or "-" for a separator); get() -> value, own; set(v) keeps it open
-- 3.0.9: a list entry's 4th field is that choice's picture on the icon's own screen (IconScreen.lua),
-- `pic` the fallback (an On / Off row: its ON picture); the menus ignore them
local function Choice(text, list, get, set, tip, disabled, pic)
	return {
		text = text, tip = tip, disabled = disabled, pic = pic,
		value = function()
			local v, own = get()
			for _, c in ipairs(list) do
				if type(c) == "table" and c[1] == v then return c[2], own and true or false end
			end
			return "", false
		end,
		sub = function()
			local cur = get()
			local items = {}
			for _, c in ipairs(list) do
				if c == "-" then
					items[#items + 1] = SEP
				else
					local v = c[1]
					items[#items + 1] = { text = c[2], selected = cur == v, tip = c[3], pic = c[4],
						onClick = function() return set(v) end }
				end
			end
			return items
		end,
	}
end

-- ---------------------------------------------------------------------------
-- The bar's buttons
-- ---------------------------------------------------------------------------
local function ElementShown(e) return O()[SHOW_KEY[e]] ~= false end
local function ElementLearned(e) return not SP.IsElementLearned or SP:IsElementLearned(e) end

local function ValidOrder(t)
	if type(t) ~= "table" then return nil end
	local seen = {}
	for i = 1, 4 do
		local e = t[i]
		if type(e) ~= "number" or e < 1 or e > 4 or seen[e] then return nil end
		seen[e] = true
	end
	return t
end
local function CopyOrder(t)
	t = ValidOrder(t) or { 1, 2, 3, 4 }
	return { t[1], t[2], t[3], t[4] }
end
local function BarOrder() return CopyOrder(O().totemBarOrder) end
local function DropOrder() return CopyOrder(O().dropOrder) end
local function IsDefaultOrder(t) return t[1] == 1 and t[2] == 2 and t[3] == 3 and t[4] == 4 end

local function AssignedIcon(e)
	local idx = SP.AssignedIndex and SP:AssignedIndex(e) or 0
	if idx and idx > 0 and SP.GetTotemIcon then return SP:GetTotemIcon(e, idx) end
	return SP.ElementIcons and SP.ElementIcons[e] or 134400
end
local function AssignedEmpty(e)
	local idx = SP.AssignedIndex and SP:AssignedIndex(e) or 0
	return not idx or idx == 0
end

-- (the owner, 11-12) what this page lists or steps through for an element: only the totems you have learned
-- (never Empty, never one you don't have)
local function LearnedTotems(e)
	local out = {}
	for i = 1, (SP.GetTotemIndexLimit and SP:GetTotemIndexLimit(e) or 0) do
		if (not SP.TotemExistsOnClient or SP:TotemExistsOnClient(e, i)) and (not SP.KnowsTotem or SP:KnowsTotem(e, i)) then
			out[#out + 1] = i
		end
	end
	return out
end
-- (the owner, 11-12) the mouse wheel steps through Empty too while Show Empty Choice in Flyouts is on (WoW:
-- Forever, where that setting is); first, as in the flyouts
local function WheelTotems(e)
	local out = LearnedTotems(e)
	if SPCompat and SPCompat.FOREVER and O().flyoutShowEmpty ~= false then table.insert(out, 1, 0) end
	return out
end
-- the next learned totem (delta < 0) or the one before; from one not in the list: the first or the last
local function StepTotem(list, cur, delta)
	if #list == 0 then return nil end
	local at = delta < 0 and 0 or #list + 1
	for i, idx in ipairs(list) do if idx == cur then at = i break end end
	at = at + (delta < 0 and 1 or -1)
	if at > #list then at = 1 elseif at < 1 then at = #list end
	return list[at]
end

-- Drop All: an element's place among the elements it drops (nil: Not Dropped). (3.0.9.26, the owner: "can we make
-- DIFFERENT drop orders?") call: whose order. Call of the Ancestors or Call of the Spirits (2, 3) once it has its own
-- (opt.callDropOrders[call] = { order, skip }, ShamanPower:DropAllOrder); nil, Call of the Elements, or a Call still
-- following it: Drop All's own order and its Not Dropped switches, as before
local function CallOwnOrder(call)
	if call ~= 2 and call ~= 3 then return nil end
	local all = O().callDropOrders
	local t = type(all) == "table" and all[call]
	return (type(t) == "table" and ValidOrder(t.order)) and t or nil
end
local function Excluded(e, call)
	local own = CallOwnOrder(call)
	if own then return (type(own.skip) == "table" and own.skip[e]) and true or false end
	return O()[EXCLUDE_KEY[e]] and true or false
end
local function DropOrderOf(call)
	local own = CallOwnOrder(call)
	return own and CopyOrder(own.order) or DropOrder()
end
local function DroppedCount(call)
	local n = 0
	for e = 1, 4 do if not Excluded(e, call) then n = n + 1 end end
	return n
end
local function DropPlace(e, call)
	if Excluded(e, call) then return nil end
	local p = 0
	for _, x in ipairs(DropOrderOf(call)) do
		if not Excluded(x, call) then
			p = p + 1
			if x == e then return p end
		end
	end
	return nil
end
local function ElementOwn(e, call)
	if Excluded(e, call) then return true end
	return DropOrderOf(call)[e] ~= e
end
-- a Call still following Call of the Elements gets its own copy of that order (and its Not Dropped) the first time it
-- is changed
local function OwnOrderFor(call)
	local o = O()
	if type(o.callDropOrders) ~= "table" then o.callDropOrders = {} end
	local t = CallOwnOrder(call)
	if not t then
		local skip = {}
		for e = 1, 4 do if o[EXCLUDE_KEY[e]] then skip[e] = true end end
		t = { order = DropOrder(), skip = skip }
		o.callDropOrders[call] = t
	end
	if type(t.skip) ~= "table" then t.skip = {} end
	return t
end
-- a Call's own order changed: every Drop All, key and macro that drops its totems follows (the extra bars, the Call
-- keys and the Call flyout's lists through UpdateDropAllButton's own hooks)
local function CallOrderChanged()
	Run("UpdateDropAllButton")
	if not InCombatLockdown() then Run("UpdateSPMacros") end
end
-- back to following Call of the Elements' order
local function FollowElements(call)
	local all = O().callDropOrders
	if type(all) == "table" then
		all[call] = nil
		if next(all) == nil then O().callDropOrders = nil end
	end
	CallOrderChanged()
end

-- the element to `place` among the dropped ones; picked while Not Dropped: dropped again, and
-- where it was when that is already the place asked for
local function SetDropPlace(e, place, call)
	if InCombatLockdown() then return end
	local own = (call == 2 or call == 3) and OwnOrderFor(call) or nil
	local order = DropOrderOf(call)
	local from
	for i, x in ipairs(order) do if x == e then from = i break end end
	local rank = 1
	for i = 1, from - 1 do if not Excluded(order[i], call) then rank = rank + 1 end end
	if rank ~= place then
		table.remove(order, from)
		local dropped = {}
		for i, x in ipairs(order) do if not Excluded(x, call) then dropped[#dropped + 1] = i end end
		local at
		if place <= #dropped then
			at = dropped[place]
		elseif #dropped > 0 then
			at = dropped[#dropped] + 1
		else
			at = from
		end
		table.insert(order, math.max(1, math.min(#order + 1, at)), e)
		if own then
			own.order = order
		else
			O().dropOrder = order
			Run("LoadoutOrderChanged")   -- (3.0.9.9) the loadout in use keeps it (Loadouts Remember the Totem Bar and Drop Order)
		end
	end
	if own then
		own.skip[e] = nil
		CallOrderChanged()
	elseif Excluded(e) then
		SP:SetDropAllExclude(e, false)   -- (the active loadout keeps it too; the button and macros follow)
	else
		Run("UpdateDropAllButton")
	end
end
local function SetNotDropped(e, call)
	if InCombatLockdown() or Excluded(e, call) then return end
	if call == 2 or call == 3 then
		OwnOrderFor(call).skip[e] = true
		CallOrderChanged()
		return
	end
	SP:SetDropAllExclude(e, true)
end

local function SetsBar() return (FOREVER and SP.HasTotemBar and SP:HasTotemBar()) and true or false end
local function SetsKnown() return (SP.HasTotemSets and SP:HasTotemSets()) and true or false end
local function SetsOwnDropAll() return SetsKnown() and O().dropAllUsesTotemSets ~= false end

-- what the real Drop All button shows: Call of the Elements with Blizzard's totem sets (dark until
-- it is learned), else the button's own icon (the next totem it drops)
local function DropAllIcon()
	local own = SP.DropAllOwnIcon and SP:DropAllOwnIcon()
	if own then return own end
	if SetsBar() and (not SetsKnown() or O().dropAllUsesTotemSets ~= false) then
		return SpellTexture(COTE) or GENERIC_DROPALL
	end
	local btn = _G.ShamanPowerAutoDropAll
	local icon = btn and (btn.icon or _G.ShamanPowerAutoDropAllIcon)
	local t = icon and icon.GetTexture and icon:GetTexture()
	return t or GENERIC_DROPALL
end
local function DropAllLearned()
	if SetsBar() then return SetsKnown() end
	for e = 1, 4 do if ElementLearned(e) then return true end end
	return false
end
local function DropAllOwn()
	if SP.DropAllOwnIcon and SP:DropAllOwnIcon() then return true end
	for e = 1, 4 do if Excluded(e) then return true end end
	if not IsDefaultOrder(DropOrder()) then return true end
	if type(O().callDropOrders) == "table" and next(O().callDropOrders) then return true end   -- (3.0.9.26: a Call's own order)
	if SetsBar() then
		local o = O()
		if o.dropAllUsesTotemSets == false or o.totemSetsSyncAssignments == false or o.totemSetsAdoptFromBar == false then return true end
	end
	return false
end

-- Earth Shield (TBC Anniversary: its button at the end of the bar)
local ROLES = { { "TANK", "Tanks" }, { "HEALER", "Healers" }, { "DAMAGER", "Damage" } }
local CLASSES = { { "WARRIOR", "Warriors" }, { "PALADIN", "Paladins" }, { "HUNTER", "Hunters" }, { "ROGUE", "Rogues" },
	{ "PRIEST", "Priests" }, { "SHAMAN", "Shamans" }, { "MAGE", "Mages" }, { "WARLOCK", "Warlocks" }, { "DRUID", "Druids" } }
local function ESName() return (SPCompat and SPCompat.SpellLabel and SPCompat.SpellLabel(974, "Earth Shield")) or "Earth Shield" end
local function ESLearned() return (SP.HasEarthShield and SP:HasEarthShield()) and true or false end
local function Picked(tbl, k)
	local t = O()[tbl]
	return (type(t) == "table" and t[k]) and true or false
end
local function AnyPicked()
	for _, tbl in ipairs({ "esFlyoutRoles", "esFlyoutClasses" }) do
		local t = O()[tbl]
		if type(t) == "table" and next(t) then return true end
	end
	return false
end
local function ClassText(c)
	local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c[1]]
	if col and col.colorStr then return "|c" .. col.colorStr .. c[2] .. "|r" end
	return c[2]
end
local function WhoText()
	local names = {}
	for _, r in ipairs(ROLES) do if Picked("esFlyoutRoles", r[1]) then names[#names + 1] = r[2] end end
	for _, c in ipairs(CLASSES) do if Picked("esFlyoutClasses", c[1]) then names[#names + 1] = c[2] end end
	if #names == 0 then return "Everyone" end
	if #names > 2 then return #names .. " Picked" end
	return table.concat(names, ", ")
end
local function ESOwn()
	if AnyPicked() then return true end
	return (SP.CdItemHasOwn and SP:CdItemHasOwn(ES_SLOT)) and true or false
end
-- Earth Shield's Running Out back to how it came (off, Turns red, 60 sec): no value of its own
-- where the fallback already reads that, else that value as its own
local ES_RUNOUT_DEFAULT = { runOutSecs = 60, cueRunning = false, cueRunningStyle = "red" }
local function ResetESRunOut()
	if not (SP.SetCdItemOpt and SP.CdItemOpt) then return end
	for name, def in pairs(ES_RUNOUT_DEFAULT) do
		if SP:CdItemOwnOpt(ES_SLOT, name) ~= nil then SP:SetCdItemOpt(ES_SLOT, name, nil) end
		if SP:CdItemOpt(ES_SLOT, name) ~= def then SP:SetCdItemOpt(ES_SLOT, name, def) end
	end
end
local function ResetES()
	local o = O()
	o.totemBarShowEarthShield = true
	o.enableESFlyout = false
	o.esFlyoutRoles, o.esFlyoutClasses = nil, nil
	ResetESRunOut()
	Run("UpdateEarthShieldButton")
	Run("CreateEarthShieldFlyout", true)
end

-- ---------------------------------------------------------------------------
-- The totems
-- ---------------------------------------------------------------------------
local PULSE_KEY   -- [rank-1 spell] = its ShamanPower.PulsingTotems key
local function PulseKey(id)
	if not PULSE_KEY then
		PULSE_KEY = {}
		for k, d in pairs(SP.PulsingTotems or {}) do
			if type(d) == "table" and d.spellID then PULSE_KEY[d.spellID] = k end
		end
	end
	return PULSE_KEY[id]
end
local function PartOn(listKey, onlyKey, key)
	local o = O()
	return not (o[onlyKey] and type(o[listKey]) == "table" and o[listKey][key])
end
local function PulseBarOn(key) return PartOn("pulseTotemsOff", "pulseOnlySome", key) end
local function PulseFlashOn(key) return PartOn("pulseFlashTotemsOff", "pulseFlashOnlySome", key) end
-- one totem's pulse bar or flash on / off, in the lists' own form (see the top)
local function SetPart(listKey, onlyKey, key, on)
	local o = O()
	if on then
		if type(o[listKey]) == "table" then o[listKey][key] = nil end
		if o[onlyKey] and not (type(o[listKey]) == "table" and next(o[listKey])) then
			o[onlyKey], o[listKey] = nil, nil
		end
	else
		if not o[onlyKey] then o[listKey] = nil end
		o[onlyKey] = true
		if type(o[listKey]) ~= "table" then o[listKey] = {} end
		o[listKey][key] = true
	end
end
local function SetPulseBar(key, on) SetPart("pulseTotemsOff", "pulseOnlySome", key, on) end
local function SetPulseFlash(key, on) SetPart("pulseFlashTotemsOff", "pulseFlashOnlySome", key, on) end

local TEMP_CHOICE
local function TempApplies(id)
	if not TEMP_CHOICE then
		TEMP_CHOICE = {}
		for _, base in ipairs(SP.USUAL_TOTEM_CHOICES or {}) do TEMP_CHOICE[base] = true end
	end
	return (TEMP_CHOICE[id] and SP.UsualTotemChoiceExists and SP:UsualTotemChoiceExists(id)) and true or false
end
local function TempOn(id) return (SP.UsualTotemIsTemporary and SP:UsualTotemIsTemporary(id)) and true or false end
local function TempDefault(id) return (SP.UsualTotemTempDefault and SP:UsualTotemTempDefault(id)) and true or false end
local function SetTemp(id, v)
	if SP.SetUsualTotemTemporary then SP:SetUsualTotemTemporary(id, v) end
end

local function FlyKey(e, idx) return EKEY[e] .. "_" .. idx end
local function InFlyout(item)
	local f = O().flyoutTotems
	return f == nil or f[FlyKey(item.e, item.idx)] ~= false
end
local function SetInFlyout(item, v)
	local o = O()
	if type(o.flyoutTotems) ~= "table" then o.flyoutTotems = {} end
	o.flyoutTotems[FlyKey(item.e, item.idx)] = v and true or false
	if not InCombatLockdown() then Run("RecreateTotemFlyouts"); Run("SetupKeybindings") end   -- its key follows
end

local function TotemOwn(item)
	if item.copy then return false end   -- (3.0.9.26: a copy's settings are its totem's)
	local pk = PulseKey(item.key)
	if pk and not (PulseBarOn(pk) and PulseFlashOn(pk)) then return true end
	if TempApplies(item.key) and TempOn(item.key) ~= TempDefault(item.key) then return true end
	local own = SP.opt and type(SP.opt.totemOwn) == "table" and SP.opt.totemOwn[item.key]   -- (3.0.9.2) its own effects
	if type(own) == "table" and next(own) ~= nil then return true end
	if SP.TotemRankChoice and SP:TotemRankChoice(item.key) then return true end   -- (3.0.9.17) a rank picked
	if SP.HasTotemCopies and SP:HasTotemCopies(item.key) then return true end   -- (3.0.9.26) Also Show
	return false
end

-- every totem this game has, element by element, in the flyout's order
local TOTEMS = {}
local function Totems()
	if TOTEMS[1] then return TOTEMS end
	for e = 1, 4 do
		local t = SP.Totems and SP.Totems[e] or {}
		-- in the flyout's order (3.0.9: the player's, dragged here; else the game's)
		local order
		if SP.FlyoutOrder then order = SP:FlyoutOrder(e) end
		if not order then
			order = {}
			local last = SP.GetTotemIndexLimit and SP:GetTotemIndexLimit(e) or 10
			for idx = 1, math.max(last, 10) do if t[idx] then order[#order + 1] = idx end end
		end
		for _, idx in ipairs(order) do
			local id = t[idx]
			-- (3.0.9.26) a copy (Also Show in its totem's Rank menu): a tile of its own, keyed by its totem and rank
			local base, rank
			if not id and SP.TotemCopyParts then
				base, rank = SP:TotemCopyParts(idx)
				id = base and t[base]
			end
			if id and (not (SPCompat and SPCompat.SpellExists) or SPCompat.SpellExists(id)) then
				local name = SP.GetTotemName and SP:GetTotemName(e, base or idx) or tostring(id)
				if rank then
					TOTEMS[#TOTEMS + 1] = { key = id .. ":" .. rank, id = id, copy = true, rank = rank, e = e, idx = idx,
						name = name .. " (Rank " .. rank .. ")", baseName = name }
				else
					TOTEMS[#TOTEMS + 1] = { key = id, e = e, idx = idx, name = name }
				end
			end
		end
	end
	return TOTEMS
end
local function TotemsChanged() wipe(TOTEMS) end   -- (the order changed: listed again)
-- (3.0.9.26) a copy shown or taken out (Also Show), or another profile's copies: listed again too
if type(SP.RefreshTotemCasts) == "function" then hooksecurefunc(SP, "RefreshTotemCasts", TotemsChanged) end
local function TotemLearned(item) return not SP.KnowsTotem or SP:KnowsTotem(item.e, item.idx) end
local function TotemIcon(item)
	local id = item.id or item.key   -- (3.0.9.26: a copy's totem)
	return SpellTexture(id) or (SP.GetTotemIcon and SP:GetTotemIcon(item.e, SP:TotemBaseIndex(item.idx))) or 134400
end

-- (3.0.9.22, Dumb on Discord 12-02: "move the empty totem to the end of queue") the Empty choice on each element's
-- line while Show Empty Choice in Flyouts is on (WoW: Forever): dragged to its place in the flyout as a totem is (a 0
-- in the saved order, SP:FlyoutEmptyPlace), clicked or right-clicked to hide it from that flyout (owner, 12-04)
local function EmptyListed() return FOREVER and O().flyoutShowEmpty ~= false and not Native() end
local EMPTY = {}
local function EmptyItem(e)
	local it = EMPTY[e]
	if not it then it = { key = "empty" .. e, e = e, idx = 0, name = "Empty", empty = true }; EMPTY[e] = it end
	return it
end
-- the totems line by line in the flyout's order, Empty at its place on each line (first unless moved)
local function FlyList()
	local list = Totems()
	if not EmptyListed() then return list end
	local out = {}
	for e = 1, 4 do
		local saved = type(O().flyoutOrder) == "table" and O().flyoutOrder[e]
		local before, moved = {}, false
		if type(saved) == "table" then
			for _, idx in ipairs(saved) do
				if idx == 0 then moved = true break end
				before[idx] = true
			end
		end
		if not moved then before = {} end
		local placed = false
		for _, t in ipairs(list) do
			if t.e == e then
				if not placed and not before[t.idx] then out[#out + 1] = EmptyItem(e); placed = true end
				out[#out + 1] = t
			end
		end
		if not placed then out[#out + 1] = EmptyItem(e) end
	end
	return out
end

-- ---------------------------------------------------------------------------
-- The rows (made below; the menus call them)
-- ---------------------------------------------------------------------------
local BtnRow, TotRow
local function Changed(row) row:Changed(true) return true end

-- (3.0.9) the flyout order: a totem's new place among its element's totems (position: 1 = first).
-- The flyouts are built again in it, the row lists it again; the menu stays open on the totem.
local function SetTotemPlace(item, position)
	local order = {}
	for _, t in ipairs(FlyList()) do
		if t.e == item.e and t.key ~= item.key then order[#order + 1] = t.idx end
	end
	if position < 1 then position = 1 elseif position > #order + 1 then position = #order + 1 end
	table.insert(order, position, item.idx)
	-- (3.0.9.22) Empty not on the line (Show Empty Choice in Flyouts off): its place kept for when it's back
	if not EmptyListed() then
		local saved = type(O().flyoutOrder) == "table" and O().flyoutOrder[item.e]
		for i, idx in ipairs(type(saved) == "table" and saved or {}) do
			if idx == 0 then table.insert(order, math.min(i, #order + 1), 0) break end
		end
	end
	SP:SetFlyoutOrder(item.e, order)
end
local function OrderChanged()
	TotemsChanged()
	if not InCombatLockdown() then Run("RecreateTotemFlyouts") end
	if TotRow:ListChanged() then
		-- the row drawn again in the new order; the menu opens again on the totem (Release keeps it
		-- while the row is writing)
		TotRow.writing = true
		local cfg = _G.ShamanPowerConfig
		if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
		TotRow.writing = false
		return true
	end
	return Changed(TotRow)
end
-- a totem dragged along its line (IconRow's move: `to` is its place in the whole list): its place in
-- its element's order; a drop past the element's line lands at that end
local function MoveTotem(item, to)
	local first, last
	for i, t in ipairs(FlyList()) do
		if t.e == item.e then first = first or i; last = i end
	end
	if not first then return end
	if to < first then to = first elseif to > last then to = last end
	SetTotemPlace(item, to - first + 1)
	TotemsChanged()
	if not InCombatLockdown() then Run("RecreateTotemFlyouts") end
end
-- where a totem sits in its element's order, and how many there are
local function TotemPlace(item)
	local pos, n = 1, 0
	for _, t in ipairs(FlyList()) do
		if t.e == item.e then
			n = n + 1
			if t.key == item.key then pos = n end
		end
	end
	return pos, n
end

local function LockedSay()
	Say("|cffe64a4aThe Totem Bar's settings can't change in combat - try again after the fight.|r")
end

-- (3.0.9.26) a Call's name (Call of the Elements, the Ancestors, the Spirits) and its macro's
local CALL_SPELL, CALL_WORD = { 66842, 66843, 66844 }, { "Elements", "Ancestors", "Spirits" }
local function CallNameOf(call) return (GetSpellInfo(CALL_SPELL[call])) or ("Call of the " .. CALL_WORD[call]) end

-- Drop All's place, one element's row (the same setting in Drop All's menu > Drop Order). (3.0.9.26) call 2 or 3: that
-- Call's own order
local function DropAllTip(e, call)
	if call == 2 or call == 3 then
		local name = CallNameOf(call)
		local t = "Its place when " .. name .. "'s totems drop one per click: your bar's Drop All while it is on " .. name
			.. ", its extra totem bar's Drop All, its key and the SP_" .. CALL_WORD[call] .. " macro. Skip: they leave "
			.. ELEM[e] .. " out."
		if not CallOwnOrder(call) then t = t .. "\n\nIt follows Call of the Elements' order until you change it here." end
		if SetsOwnDropAll() then
			t = t .. "\n\n|cffffa040\"Drop All Casts Call of the Elements\" is on, so " .. name .. " drops all four totems at"
				.. " once and this order is not used.|r"
		end
		return t
	end
	local t = "Its place when Drop All drops your totems, one per click. Not Dropped: Drop All leaves " .. ELEM[e]
		.. " out (your own " .. ELEM[e] .. " button still casts it). The same setting as Drop All's menu > Drop Order."
	if AssignedEmpty(e) then
		t = t .. "\n\n|cffffa040" .. ELEM[e] .. " is set to Empty, so Drop All already skips it. This setting applies once you"
			.. " assign " .. ((e == 1 or e == 4) and "an " or "a ") .. ELEM[e] .. " totem.|r"
	end
	if SetsOwnDropAll() then
		t = t .. "\n\n|cffffa040\"Drop All Casts Call of the Elements\" is on, and that spell drops all four totems at once, so"
			.. " the place is not used by the button. It still orders the SP_DropAll macro.|r"
	end
	if SetsBar() then
		if O().totemSetsSyncAssignments == false then
			t = t .. "\n\nNot Dropped: \"Call of the Elements Follows My Assignments\" is off, so Blizzard's totem bar is left"
				.. " alone: whatever sits in its " .. ELEM[e] .. " slot is still dropped by Call of the Elements."
		else
			t = t .. "\n\nNot Dropped: Call of the Elements drops whatever Blizzard's totem bar holds, so its " .. ELEM[e]
				.. " slot is kept empty."
		end
	end
	return t
end
local function DropPlaceRow(row, e, text, icon, call)
	local n = DroppedCount(call) + (Excluded(e, call) and 1 or 0)
	local list = {}
	-- the pictures: its place as a number on the icon; Not Dropped: the icon grayed (Drop All skips it)
	for p = 1, n do list[#list + 1] = { p, ORD[p], nil, { kind = "number", text = tostring(p) } } end
	list[#list + 1] = "-"
	list[#list + 1] = { "not", "Skip", nil, { kind = "gray" } }
	local r = Choice(text, list, function()
		return DropPlace(e, call) or "not", ElementOwn(e, call)
	end, function(v)
		if v == "not" then SetNotDropped(e, call) else SetDropPlace(e, v, call) end
		return Changed(row)
	end, DropAllTip(e, call))
	r.icon = icon
	return r
end

-- (3.0.9.26) a row's icon: the totem that Call drops for the element (your bar's Call: your assignments)
local function OrderIcon(e, call)
	if (call == 2 or call == 3) and SP.CallPage and SP:CallPage() ~= call and SP.CallTotems then
		local t = SP:CallTotems(call)
		local idx = type(t) == "table" and t[e] or 0
		if idx and idx > 0 and SP.GetTotemIcon then return SP:GetTotemIcon(e, idx) end
		return SP.ElementIcons and SP.ElementIcons[e] or 134400
	end
	return AssignedIcon(e)
end

-- Drop All's Drop Order, for a Call (3.0.9.26, the owner: "if they click ANCESTORS in the settings they can right click
-- that drop all icon and set a different drop order"): in Drop All's menu it is the Call your bar is on (the line Drop
-- All sits on), and each Call's own right-click menu has its own (your bar can't go on another Call without Call Flyout
-- on Drop All). Call of the Ancestors and Call of the Spirits follow Call of the Elements' order until changed.
local function CallsShown() return (FOREVER and SP.HasTotemBar and SP:HasTotemBar() and not Native()) and true or false end
local function DropOrderRow(call)
	local sub2 = call == 2 or call == 3
	local tip = "The order Drop All drops your totems in, one per click, and which ones it leaves out. The same setting as each"
		.. " element's menu > Drop All." .. (SetsOwnDropAll() and ("\n\n|cffffa040\"Drop All Casts Call of the Elements\" is"
		.. " on, and that spell drops all four totems at once, so the order is not used by the button. It still orders the"
		.. " SP_DropAll macro.|r") or "")
	if sub2 then
		local name = CallNameOf(call)
		tip = "The order " .. name .. "'s totems drop in, one per click, and which ones are left out: your bar's Drop All while"
			.. " it is on " .. name .. ", its extra totem bar's Drop All, its key and the SP_" .. CALL_WORD[call] .. " macro. It"
			.. " follows Call of the Elements' order until you change it here." .. (SetsOwnDropAll() and ("\n\n|cffffa040\"Drop"
			.. " All Casts Call of the Elements\" is on, so " .. name .. " drops all four totems at once and this order is not"
			.. " used.|r") or "")
	elseif call == 1 and CallsShown() then
		tip = tip .. "\n\nCall of the Ancestors and Call of the Spirits follow this order until you give them their own (your"
			.. " bar on that Call, or its own right-click menu)."
	end
	return { text = "Drop Order", value = function()
			if sub2 and not CallOwnOrder(call) then return "Same As Elements", false end
			local n = DroppedCount(call)
			return (n == 4) and "All Four" or (n .. " Of 4"), sub2 or DropAllOwn()
		end,
		tip = tip,
		words = "the drop order, and the ones left out",
		sub = function()
			local o = {}
			if call and CallsShown() then o[#o + 1] = { text = CallNameOf(call), label = true } end
			for e = 1, 4 do o[#o + 1] = DropPlaceRow(BtnRow, e, ELEM[e], OrderIcon(e, call), call) end
			if sub2 then
				o[#o + 1] = SEP
				o[#o + 1] = { text = "Same As Call of the Elements", selected = not CallOwnOrder(call),
					tip = CallNameOf(call) .. " drops its totems in Call of the Elements' order, leaving out the same ones.",
					onClick = function()
						if InCombatLockdown() then return end
						FollowElements(call)
						return Changed(BtnRow)
					end }
			end
			return o
		end }
end

-- words: its card's line on the icon's own screen
local function Keybind(rows, words) return { text = "Keys", words = words, sub = function() return rows() end } end
local function KeyRows(button, flyout)
	local r = {}
	if button then r[#r + 1] = { text = "Cast Key", value = function() return KeyText(button), false end } end
	if flyout then r[#r + 1] = { text = button and "Flyout Key" or "Cast Key", value = function() return KeyText(flyout), false end } end
	r[#r + 1] = SEP
	r[#r + 1] = { text = "Open Keybind Mode...", tip = "Opens Keybind Mode: press the key you want on it.", onClick = KeybindMode }
	return r
end

-- (3.0.9.26) call: the Call whose line the totem is on (its place in that Call's drop order; nil: Drop All's own)
local function ElementMenu(e, call)
	local r = {}
	-- the button itself
	local on = ElementShown(e)
	r[#r + 1] = { text = on and "Hide This Icon" or "Show This Icon", onClick = function()
		O()[SHOW_KEY[e]] = not on
		Run("UpdateMiniTotemBar")
		BtnRow:Changed(false)
	end }
	r[#r + 1] = SEP
	-- what it does
	local place = DropPlaceRow(BtnRow, e, "Drop All", nil, call)
	place.words = "its place in Drop All, or left out of it"
	r[#r + 1] = place
	r[#r + 1] = SEP
	-- its keys
	r[#r + 1] = Keybind(function() return KeyRows(BIND_BUTTON[e], BIND_FLYOUT[e]) end, "its button key and its flyout key")
	r[#r + 1] = SEP
	-- reset
	r[#r + 1] = { text = "Reset This Button", disabled = not (ElementOwn(e, call) or not on),
		tip = "Shows this button again and puts it back in its own place in Drop All (" .. ORD[e] .. " of the four).",
		onClick = function()
			O()[SHOW_KEY[e]] = true
			local own = CallOwnOrder(call)
			local order = DropOrderOf(call)
			for i, x in ipairs(order) do if x == e then table.remove(order, i) break end end
			table.insert(order, e, e)
			if own then
				-- (3.0.9.26) a Call's own order: its own place there, dropped again
				own.order = order
				if own.skip then own.skip[e] = nil end
				CallOrderChanged()
			else
				O().dropOrder = order
				Run("LoadoutOrderChanged")   -- (3.0.9.9) the loadout in use keeps it
				if Excluded(e) then SP:SetDropAllExclude(e, false) else Run("UpdateDropAllButton") end
			end
			Run("UpdateMiniTotemBar")
			BtnRow:Changed(false)
		end }
	return r
end

local function SetsRow(text, key, tip, needsKnown, apply, pic)
	local dis = needsKnown and not SetsKnown()
	if dis then tip = tip .. "\n\n|cffffa040Once you know Call of the Elements.|r" end
	return Choice(text, { { true, "On" }, { false, "Off" } }, function()
		local v = O()[key] ~= false
		return v, not v
	end, function(v)
		O()[key] = v
		if apply then apply(v) end
		return Changed(BtnRow)
	end, tip, dis or nil, pic)
end

local function DropAllMenu()
	local r = {}
	local native = Native()
	-- the button itself
	if not native then
		local on = O().showDropAllButton ~= false
		r[#r + 1] = { text = on and "Hide This Icon" or "Show This Icon", onClick = function()
			O().showDropAllButton = not on
			Run("UpdateMiniTotemBar")
			BtnRow:Changed(false)
		end }
		r[#r + 1] = SEP
	end
	-- what it does
	if SetsBar() then r[#r + 1] = { text = "Behavior", label = true } end
	-- (3.0.9.26) the drop order of the Call your bar is on: Drop All sits on its line
	r[#r + 1] = DropOrderRow((CallsShown() and SP.CallPage) and SP:CallPage() or nil)
	if SetsBar() then
		r[#r + 1] = { text = "Blizzard Totem Sets", tip = "WoW: Forever's totem sets: Call of the Elements drops the four totems"
			.. " Blizzard's totem bar holds.", words = "Drop All with Blizzard's sets", sub = function()
			-- the pictures: On, the button shows Call of the Elements; no picture says the two that keep Blizzard's bar in step
			return {
				SetsRow("Drop All Casts Call of the Elements", "dropAllUsesTotemSets", "With totem sets available, Drop All casts"
					.. " Call of the Elements instead of one totem per click. Shift casts Call of the Ancestors. Ctrl casts Call of"
					.. " the Spirits. Right-click casts Totemic Recall. The SP_DropAll macro still drops one totem per press."
					-- (3.0.9.26, A158-A160) off: every Drop All one per click, the Calls' too
					.. "\n\nOff: every Drop All drops one totem per click, the Calls' too: the Call your bar is on (Call Flyout"
					.. " on Drop All), each extra totem bar's, and the Call of the Ancestors and Call of the Spirits keys."
					.. (O().showDropAllButton == false and "\n\n|cffffa040\"Show Drop All Button\" is off, so there is no button"
					.. " for this to change.|r" or ""), true,
					function() if not InCombatLockdown() then Run("UpdateDropAllButton") end end,
					{ kind = "swap", icon = SpellTexture(COTE) or GENERIC_DROPALL }),
				SetsRow("Call of the Elements Follows My Assignments", "totemSetsSyncAssignments", "Whenever your totem"
					.. " assignments change, the four totems in Call of the Elements are updated to match (out of combat). Use"
					.. " /spl set 2 <loadout> and /spl set 3 <loadout> to fill Call of the Ancestors and Call of the Spirits from"
					.. " saved loadouts.", true,
					function(v) if v and not InCombatLockdown() then Run("SyncTotemSetFromAssignments") end end, { kind = "none" }),
				SetsRow("My Assignments Follow Blizzard's Totem Bar", "totemSetsAdoptFromBar", "Pick a totem on Blizzard's own"
					.. " totem bar and the matching ShamanPower assignment follows it (clearing a slot there clears the assignment here)."
					.. " Elements kept out of Drop All are left alone. Out of combat; a change made during a fight is picked up"
					.. " when it ends.", false,
					function(v) if v then Run("AdoptTotemBarAssignments") end end, { kind = "none" }),
			}
		end }
		-- (3.0.9.26, A161; the owner: "make the flyout for this SHIFT+CLICK if they want" / "OR also RIGHT CLICK") how the
		-- Call flyout on Drop All opens. Not picked: as the totem flyouts open (Flyout Requires Right-Click), as before
		local flyOff = O().dropAllCallFlyout ~= true
		r[#r + 1] = Choice("Open Call Flyout", {
			{ "hover", "Hover", "Opens when your mouse is over Drop All." },
			{ "right", "Right-Click", "Opens when you right-click Drop All. A left-click drops as usual. With Drop All Casts"
				.. " Call of the Elements on, a right-click no longer casts Totemic Recall." },
			{ "shift", "Shift+Click", "Opens when you Shift+Click Drop All. A plain click drops as usual. With Drop All Casts"
				.. " Call of the Elements on, Shift no longer casts Call of the Ancestors: pick it in the flyout. A Drop All key"
				.. " with Shift in it still drops, unless your mouse is over Drop All when you press it." },
		}, function()
			return SP.CallFlyoutOpens and SP:CallFlyoutOpens() or "hover", O().dropAllCallFlyoutOpen ~= nil
		end, function(v)
			O().dropAllCallFlyoutOpen = v
			Run("UpdateDropAllButton")   -- (the Call flyout follows, out of a fight)
			return Changed(BtnRow)
		end, "How the Call flyout on Drop All opens: Hover, Right-Click or Shift+Click. Until you pick one it opens the way"
			.. " your totem flyouts do (on right-click with Flyout Requires Right-Click on)."
			.. (flyOff and "\n\n|cffffa040Call Flyout on Drop All is off, so there is no Call flyout for this to open.|r" or ""),
			flyOff, { kind = "none" })
	end
	r[#r + 1] = SEP
	-- how it looks. Icon (a player's request): the button's usual icon, or one picked in the icon picker
	local ownIcon = SP.DropAllOwnIcon and SP:DropAllOwnIcon()
	-- Next Totem's picture while an icon is picked: the icon the button shows without one (Call of the
	-- Elements with Blizzard's totem sets, else the first totem in its drop order)
	local function usualIcon()
		if SetsBar() and (not SetsKnown() or O().dropAllUsesTotemSets ~= false) then
			return SpellTexture(COTE) or GENERIC_DROPALL
		end
		for _, e in ipairs(DropOrder()) do
			if not Excluded(e) then return AssignedIcon(e) end
		end
		return GENERIC_DROPALL
	end
	local function pick()
		SP:OpenIconPicker({ icon = SP:DropAllOwnIcon() }, function(selected)
			if BtnRow:RefuseLocked() then return end   -- (the picker was open when a fight started)
			O().dropAllIcon = selected
			if not InCombatLockdown() then Run("UpdateDropAllButton") end
			BtnRow:Changed(false)
		end)
		return false   -- the menu closes; the picker is open
	end
	r[#r + 1] = { text = "Icon", icon = ownIcon, words = "what the button shows",
		value = function() return ownIcon and "Picked" or "Next Totem", ownIcon and true or false end,
		tip = "What the button shows. Next Totem: the icon of the totem it drops next (Call of the Elements when it casts that)."
			.. " Pick an Icon: one icon you choose, which stays put.",
		sub = function()
			-- the pictures: the button as usual (its usual icon while one is picked); the picked icon, else PICK
			local nextPic, pickPic = { kind = "plain" }, { kind = "word", text = "PICK" }
			if ownIcon then nextPic, pickPic = { kind = "swap", icon = usualIcon() }, { kind = "swap", icon = ownIcon } end
			return {
				{ text = "Next Totem", selected = not ownIcon, pic = nextPic, onClick = function()
					O().dropAllIcon = nil
					if not InCombatLockdown() then Run("UpdateDropAllButton") end
					BtnRow:Changed(false)
				end },
				{ text = ownIcon and "Pick Another Icon..." or "Pick an Icon...", selected = ownIcon and true or false, icon = ownIcon,
					pic = pickPic, onClick = pick },
			}
		end }
	-- (3.0.9.26, A158-A160; the owner's name and corner) the Call a Drop All drops, small in its bottom-right corner
	-- (ShamanPowerTotemSets.lua SP:PaintCallCorner), off to start: every Drop All's, your bar's and the extra bars'
	if SetsBar() then
		r[#r + 1] = Choice("Show Call Icon In Corner", { { true, "On" }, { false, "Off" } }, function()
			local v = O().dropAllCallCorner == true
			return v, v
		end, function(v)
			O().dropAllCallCorner = v or nil
			Run("UpdateDropAllButton")   -- (its corner, and the extra bars' through their own refresh)
			return Changed(BtnRow)
		end, "The Call a Drop All drops, small in the bottom-right corner of its icon: Call of the Elements, Call of the"
			.. " Ancestors or Call of the Spirits. For every Drop All: your bar's and each extra totem bar's. It shows while"
			.. " Drop All drops one totem per click (Drop All Casts Call of the Elements off) and your Calls are in use (Call"
			.. " Flyout on Drop All, or Show Extra Totem Bars).", nil, { kind = "none" })
		-- (3.0.9.26, the owner) the Call your bar is on, edged in blue in the Call flyout: off to start
		r[#r + 1] = Choice("Highlight My Call", { { true, "On" }, { false, "Off" } }, function()
			local v = O().dropAllCallLit == true
			return v, v
		end, function(v)
			O().dropAllCallLit = v or nil
			Run("UpdateDropAllButton")   -- (the Call flyout follows)
			return Changed(BtnRow)
		end, "A blue edge on the Call your bar is on, in the Call flyout on Drop All. It shows while Drop All drops one"
			.. " totem per click (Drop All Casts Call of the Elements off): the flyout then shows all three Calls.", nil,
			{ kind = "none" })
	end
	-- Start Over After (a Discord ask, 3.0.9.1): the sequence's reset time, the button's and SP_DropAll's alike
	r[#r + 1] = Slider("Start Over After", 0, 60, 1, function() return O().dropAllResetSeconds or 15 end,
		function(v)
			O().dropAllResetSeconds = v
			Run("UpdateDropAllButton")
			if not InCombatLockdown() then Run("UpdateSPMacros") end
		end,
		function(v) if (v or 0) <= 0 then return "Never" end return v .. " s" end, false,
		"How long after a press the button (and the SP_DropAll macro) waits before the sequence starts over at its"
		.. " first totem. Never: it only moves on when you cast. Leaving a fight starts it over either way.")
	r[#r + 1] = SEP
	-- its key
	r[#r + 1] = Keybind(function() return KeyRows("SHAMANPOWER_DROPALL") end, "the key that presses it")
	r[#r + 1] = SEP
	-- reset
	r[#r + 1] = { text = "Reset This Button", disabled = not (DropAllOwn() or O().showDropAllButton == false or O().dropAllResetSeconds ~= nil
			or O().dropAllCallCorner ~= nil or O().dropAllCallLit ~= nil or O().dropAllCallFlyoutOpen ~= nil),
		tip = "Back to how it came: on the bar with its usual icon, dropping Earth, Fire, Water, Air in that order"
			.. (SetsBar() and ", the Blizzard Totem Sets switches on." or "."),
		onClick = function()
			local o = O()
			o.showDropAllButton = true
			o.dropAllIcon = nil
			o.dropAllResetSeconds = nil
			o.dropAllCallCorner = nil   -- (3.0.9.26: Show Call Icon In Corner, off)
			o.dropAllCallLit = nil      -- (3.0.9.26: Highlight My Call, off)
			o.dropAllCallFlyoutOpen = nil   -- (3.0.9.26: Open Call Flyout, as the totem flyouts open)
			o.callDropOrders = nil          -- (3.0.9.26: every Call following Call of the Elements' order again)
			o.dropOrder = { 1, 2, 3, 4 }
			Run("LoadoutOrderChanged")   -- (3.0.9.9) the loadout in use keeps it
			if SetsBar() then o.dropAllUsesTotemSets, o.totemSetsSyncAssignments, o.totemSetsAdoptFromBar = nil, nil, nil end
			for e = 1, 4 do if Excluded(e) then SP:SetDropAllExclude(e, false) end end
			Run("UpdateDropAllButton")
			Run("UpdateMiniTotemBar")
			BtnRow:Changed(false)
		end }
	return r
end

-- Signature Moves (Cooldown Bar > Effects) plays the look's own move: the other styles wait
local function SignatureOn()
	local o = O()
	return (o.cdbarCueSignature and (o.cdbarCueLook or "standard") ~= "standard") and true or false
end
-- (the 4th field: each style's picture on the icon's own screen, in WoW's red and the Running Out orange)
local RUNNING_STYLES = {
	{ "off", "Off", nil, { kind = "plain" } },
	{ "red", "Turns red", nil, { kind = "tint", color = { 1, 0.125, 0.125 } } },
	{ "pulse", "Pulse", nil, { kind = "dark", alpha = 0.4 } },
	{ "glow", "Glow", nil, { kind = "glow", color = { 1, 0.6, 0.1 } } },
	{ "drain", "Shrinking Border", nil, { kind = "edge", color = { 1, 0.6, 0.1 } } },
	{ "underbar", "Bar Below Icon", nil, { kind = "bar", frac = 0.4, color = { 1, 0.6, 0.1 } } },
}
local function ESGet(name)
	if not SP.CdItemOpt then return nil, false end
	return SP:CdItemOpt(ES_SLOT, name), SP:CdItemOwnOpt(ES_SLOT, name) ~= nil
end
local function ESSet(name, v) if SP.SetCdItemOpt then SP:SetCdItemOpt(ES_SLOT, name, v) end end
local function ESRunningRow()
	local function cur()
		local on, own1 = ESGet("cueRunning")
		local st, own2 = ESGet("cueRunningStyle")
		if not on then return "off", own1 end
		return st or "red", own1 or own2
	end
	return {
		text = "Running Out",
		words = "what it plays over its last seconds",
		tip = "Over its last seconds (Running Out At), or on its last 2 charges, the Earth Shield button plays this until you"
			.. " cast it again. Off to start.",
		value = function()
			local v, own = cur()
			return Menu.LabelOf(RUNNING_STYLES, v), own and true or false
		end,
		sub = function()
			local now = cur()
			local sig = SignatureOn() and (ESGet("cueRunningStyle") or "red") or nil
			local items = {}
			for _, c in ipairs(RUNNING_STYLES) do
				local v = c[1]
				items[#items + 1] = { text = c[2], selected = now == v, disabled = (sig and v ~= "off" and v ~= sig) or nil,
					pic = c[4], onClick = function()
						if v == "off" then
							ESSet("cueRunning", false)
						elseif SignatureOn() then
							ESSet("cueRunning", true)
						else
							ESSet("cueRunningStyle", v)
							ESSet("cueRunning", true)
						end
						return Changed(BtnRow)
					end }
			end
			return items
		end,
	}
end

local function EarthShieldMenu()
	local r = {}
	local flyOn = O().enableESFlyout ~= false
	-- the button itself
	local on = O().totemBarShowEarthShield ~= false
	r[#r + 1] = { text = on and "Hide This Icon" or "Show This Icon", onClick = function()
		O().totemBarShowEarthShield = not on
		Run("UpdateEarthShieldButton")
		BtnRow:Changed(false)
	end }
	r[#r + 1] = SEP
	-- what it does
	r[#r + 1] = { text = "Behavior", label = true }
	-- (no picture says a flyout: its card is the switch alone)
	local fly = Choice("Flyout", { { true, "On" }, { false, "Off" } }, function()
		return O().enableESFlyout ~= false, false
	end, function(v)
		O().enableESFlyout = v
		if not InCombatLockdown() then Run("UpdateEarthShieldButton") end
		return Changed(BtnRow)
	end, "A flyout on the Earth Shield button to choose its target. How flyouts open is on Totem Bar > Clicks.",
		nil, { kind = "none" })
	fly.words = "a flyout on the button to choose its target"
	r[#r + 1] = fly
	r[#r + 1] = { text = "Players In The Flyout", subMaxHeight = 420, disabled = (not flyOn) or nil,
		words = "who the flyout shows",
		value = function() return WhoText(), AnyPicked() end,
		tip = "Only these players show in the flyout: a player shows if any picked role or class matches them. Nothing picked: everyone."
			.. " Your assigned target always shows. Roles use the group roles (raid Main Tanks count as Tanks)."
			.. ((not flyOn) and "\n\n|cffffa040The flyout is off: turn Flyout on first.|r" or ""),
		sub = function()
			local o = {}
			local function pick(tbl, k, text, pic)
				local on = Picked(tbl, k)
				o[#o + 1] = { text = text, selected = on, pic = pic, onClick = function()
					if SP.EnsureProfileTable then SP:EnsureProfileTable(tbl) end
					if type(O()[tbl]) ~= "table" then O()[tbl] = {} end
					O()[tbl][k] = (not on) or nil
					if not InCombatLockdown() then Run("CreateEarthShieldFlyout", true) end
					return Changed(BtnRow)
				end }
			end
			-- the pictures: a class as its class icon; no picture says a role
			for _, x in ipairs(ROLES) do pick("esFlyoutRoles", x[1], x[2], { kind = "none" }) end
			o[#o + 1] = SEP
			for _, c in ipairs(CLASSES) do
				pick("esFlyoutClasses", c[1], ClassText(c), { kind = "swap", icon = "Interface\\Icons\\ClassIcon_" .. c[1] })
			end
			o[#o + 1] = SEP
			o[#o + 1] = { text = "Show Everyone", disabled = (not AnyPicked()) or nil, onClick = function()
				O().esFlyoutRoles, O().esFlyoutClasses = nil, nil
				if not InCombatLockdown() then Run("CreateEarthShieldFlyout", true) end
				return Changed(BtnRow)
			end }
			return o
		end }
	r[#r + 1] = SEP
	-- what it plays over its last seconds
	r[#r + 1] = { text = "Effects & Sound", label = true }
	r[#r + 1] = ESRunningRow()
	r[#r + 1] = Slider("Running Out (Seconds Left)", 10, 300, 5, function() return (ESGet("runOutSecs")) or 60 end,
		function(v) ESSet("runOutSecs", v); BtnRow:Repaint() end,
		function(v) return string.format("%d sec", tonumber(v) or 0) end, false,
		"When Earth Shield counts as running out, for Running Out. It also counts on its last 2 charges.")
	r[#r + 1] = SEP
	-- its key
	r[#r + 1] = Keybind(function() return KeyRows("SHAMANPOWER_EARTH_SHIELD") end, "the key that presses it")
	r[#r + 1] = SEP
	-- reset
	r[#r + 1] = { text = "Reset This Button", disabled = not (ESOwn() or flyOn or not on),
		tip = "Back to how it came: on the bar, no flyout, everyone in the flyout, Running Out off.",
		onClick = function()
			ResetES()
			BtnRow:Changed(false)
		end }
	return r
end

-- ---------------------------------------------------------------------------
-- A totem's menu
-- ---------------------------------------------------------------------------
local function CompactOn()
	if Native() then return false end
	return (SP.CompactActive and SP:CompactActive()) and true or false
end
local function PulseOffWhy(flash)
	local o = O()
	if o.pulseBarPosition == "none" then   -- (nil: on, its default)
		return "Pulse bars are off: Totem Bar > Duration Bars > Pulse Bar Position."
	end
	if flash and o.pulseFlashOpacity == 0 then
		return "The pulse flash is off: Totem Bar > Duration Bars > Pulse Flash Opacity is at 0%."
	end
	if CompactOn() then return "Compact draws its own pulse. This setting applies to the other styles." end
	return nil
end

-- ---------------------------------------------------------------------------
-- (3.0.9.2) Each totem's own effects, in its menu: what it set there lives in opt.totemOwn[its
-- spell] under the bar's own keys; anything it didn't set is the bar's own setting, as it was
-- (ShamanPowerCues.lua SP:TotemCueOpt). Apply to All Totems makes this totem's the bar's own
-- (every totem follows them); Apply to All <Element> Totems puts them on that element's totems.
-- ---------------------------------------------------------------------------
local FX = {
	destroyed = { "totemCueDestroyed", "totemCueDestroyedStyle", "totemCueDestroyedMark", "totemCueDestroyedMarkStays" },
	expired = { "totemCueExpired", "totemCueExpiredStyle" },
	expiring = { "totemCueExpiring", "totemCueExpiringStyle", "totemCueExpiringSecs" },
	range = { "totemRangeLook", "totemRangeGlowShape", "totemRangeGlowColor", "totemRangeOthers" },
	look = { "totemCueLook", "totemCueSignature" },
	usual = { "usualTotemReminder", "usualTotemStyle", "usualTotemLabel", "usualTotemAlert" },
}
local FX_ALL = {}
for _, g in pairs(FX) do for _, k in ipairs(g) do FX_ALL[#FX_ALL + 1] = k end end
local FX_FALLBACK = { totemCueDestroyedStyle = "shake", totemCueExpiredStyle = "pop", totemCueExpiringStyle = "pulse",
	totemCueExpiringSecs = 5, totemRangeLook = "gray", totemCueLook = "standard", usualTotemStyle = "glow", usualTotemLabel = true }
local LOOKS = { { "standard", "Standard" }, { "elemental", "Elemental" }, { "signal", "Signal" } }
-- (Red, Red + Glow: 3.0.9.24, Joonetic on Discord: "turn red instead of greyed out")
local RANGE_LOOKS = { { "gray", "Gray (as always)" }, { "red", "Red" }, { "glow", "Glow" }, { "both", "Gray + Glow" },
	{ "redboth", "Red + Glow" }, { "none", "Nothing" } }
local function CopyV(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = x end
	return t
end
local function TOwn(id, create)
	local o = O()
	if type(o.totemOwn) ~= "table" then
		if not create then return nil end
		o.totemOwn = {}
	end
	local t = o.totemOwn[id]
	if type(t) ~= "table" and create then t = {}; o.totemOwn[id] = t end
	return t
end
local function TPrune(id)
	local o = O()
	local t = type(o.totemOwn) == "table" and o.totemOwn[id]
	if type(t) == "table" and next(t) == nil then o.totemOwn[id] = nil end
end
-- value (the bar's own, or its default, when the totem has none), own
local function TGet(id, k)
	local own = TOwn(id)
	if own and own[k] ~= nil then return own[k], true end
	local v = O()[k]
	if v == nil then v = FX_FALLBACK[k] end
	return v, false
end
local function FxApplied()
	Run("ApplyCueSettings")
	Run("ApplyUsualTotemSettings")
	if SP.UpdatePlayerTotemRange then Run("UpdatePlayerTotemRange") end
end
local function TSet(id, k, v)
	TOwn(id, true)[k] = v
	TPrune(id)
	FxApplied()
	return Changed(TotRow)
end
-- the style list each effect has on Totem Bar > Effects (the same choices, the Effects Look's too)
local function StyleList(key)
	local a = SP.options and SP.options.args.fluffy.args.totembar_effects_section
	local opt = a and a.args[key]
	local values, order = opt and opt.values, opt and opt.sorting
	if type(values) == "function" then values = values() end
	if type(order) == "function" then order = order() end
	local list = {}
	for _, k in ipairs(order or {}) do if values and values[k] then list[#list + 1] = { k, values[k] } end end
	return list
end
local function OnOffRowT(id, text, k, tip, isTrue)
	return Choice(text, { { true, "On" }, { false, "Off" } }, function()
		local v, own = TGet(id, k)
		if isTrue then v = v == true else v = v and true or false end
		return v, own
	end, function(v) return TSet(id, k, v) end, tip)
end
local function ApplyRows(item, keys)
	local id, e = item.key, item.e
	return {
		{ text = "Apply to All Totems", tip = "Every totem takes these settings of this one (they become the bar's own).",
			onClick = function()
				local o = O()
				for _, k in ipairs(keys) do o[k] = CopyV((TGet(id, k))) end
				if type(o.totemOwn) == "table" then
					for sid, own in pairs(o.totemOwn) do
						if type(own) == "table" then
							for _, k in ipairs(keys) do own[k] = nil end
							if next(own) == nil then o.totemOwn[sid] = nil end
						end
					end
				end
				FxApplied()
				TotRow:Changed(false)
			end },
		{ text = "Apply to All " .. ELEM[e] .. " Totems", tip = "Every " .. ELEM[e] .. " totem takes these settings of this one.",
			onClick = function()
				for _, t in ipairs(Totems()) do
					if t.e == e and t.key ~= id and not t.copy then   -- (3.0.9.26: a copy has its totem's)
						local own = TOwn(t.key, true)
						for _, k in ipairs(keys) do
							local v, mine = TGet(id, k)
							if mine then own[k] = CopyV(v) else own[k] = nil end
						end
						TPrune(t.key)
					end
				end
				FxApplied()
				TotRow:Changed(false)
			end },
	}
end
local function Join(a, b) for _, x in ipairs(b) do a[#a + 1] = x end return a end
local function FxGroups(item)
	local id = item.key
	local out = {}
	-- the look its effects play in (Standard, Elemental, Signal) and Signature Moves: was Totem Bar > Effects
	out[#out + 1] = Menu.Group("Effects Look", function()
		local look = TGet(id, "totemCueLook")
		local t = {
			Choice("Look", LOOKS, function() return TGet(id, "totemCueLook") end, function(v) return TSet(id, "totemCueLook", v) end,
				"Standard: the original look. Elemental: a ring and glow in the element's color, with cracked stone for a destroyed totem."
				.. " Signal: a thin border and a bar along the bottom, with a red slash and corner flag for a destroyed totem."),
			OnOffRowT(id, "Signature Moves", "totemCueSignature", "Each effect plays the look's own animation (Elemental: Crumble,"
				.. " Shrinking Ring, Shrinking Border. Signal: Blinking Border, Shrinking Underline, Bar Below Icon) instead of its"
				.. " Style. Needs a look other than Standard.", true),
			SEP,
		}
		if look == "standard" then t[2].disabled = true end
		return Join(t, ApplyRows(item, FX.look))
	end, nil, nil, "the look its effects play in")
	out[#out + 1] = Menu.Group("When Destroyed", function()
		local t = {
			OnOffRowT(id, "Effect", "totemCueDestroyed", "When this totem is killed before its time, its button plays the style below in red. Your own right-click dismiss, Totemic Call and dying do not count."),
			Choice("Style", StyleList("totemCueDestroyedStyle"), function() return TGet(id, "totemCueDestroyedStyle") end,
				function(v) return TSet(id, "totemCueDestroyedStyle", v) end),
			OnOffRowT(id, "Red X Until Recast", "totemCueDestroyedMark", "A red X on the button when it's destroyed, until you drop that element again (5 seconds at most).", true),
		}
		if TGet(id, "totemCueDestroyedMark") == true then
			t[#t + 1] = OnOffRowT(id, "Keep the Red X Until Recast", "totemCueDestroyedMarkStays", "The X stays until you drop that element again, instead of fading after 5 seconds.")
		end
		t[#t + 1] = SEP
		return Join(t, ApplyRows(item, FX.destroyed))
	end, nil, nil, "killed before its time")
	out[#out + 1] = Menu.Group("When It Expires", function()
		local t = {
			OnOffRowT(id, "Effect", "totemCueExpired", "When this totem runs out, its button plays the style below in white."),
			Choice("Style", StyleList("totemCueExpiredStyle"), function() return TGet(id, "totemCueExpiredStyle") end,
				function(v) return TSet(id, "totemCueExpiredStyle", v) end),
			SEP,
		}
		return Join(t, ApplyRows(item, FX.expired))
	end, nil, nil, "it runs out")
	out[#out + 1] = Menu.Group("Expiring Soon", function()
		local t = {
			OnOffRowT(id, "Effect", "totemCueExpiring", "Over this totem's last seconds its button plays the style below, until it runs out or you drop it again."),
			Choice("Style", StyleList("totemCueExpiringStyle"), function() return TGet(id, "totemCueExpiringStyle") end,
				function(v) return TSet(id, "totemCueExpiringStyle", v) end),
			Slider("Warn Before It Ends (Seconds)", 3, 15, 1, function() return (TGet(id, "totemCueExpiringSecs")) end,
				function(v) TOwn(id, true).totemCueExpiringSecs = v; FxApplied() end),
			SEP,
		}
		return Join(t, ApplyRows(item, FX.expiring))
	end, nil, nil, "its last seconds")
	out[#out + 1] = Menu.Group("Out of Range", function()
		local t = { Choice("Look", RANGE_LOOKS, function() return TGet(id, "totemRangeLook") end,
			function(v) return TSet(id, "totemRangeLook", v) end,
			"How its button looks while you're out of its range: gray as it always was, red, a glow, gray or red with a glow, or nothing.") }
		local look = TGet(id, "totemRangeLook")
		local tinted = look == "gray" or look == "both" or look == "red" or look == "redboth"
		-- (3.0.9.22, denko on Discord 11-28; WoW: Forever) in a fight its gray goes by any shaman's totem of this kind,
		-- not only yours (ShamanPower_PartyRange OwnRangeAny). Out of a fight, and on Anniversary, it always did.
		if FOREVER then
			local others = OnOffRowT(id, "Count Other Shamans' Totems", "totemRangeOthers", "In a fight, its button stays in"
				.. " color while you have this totem's buff from another shaman too, not only from yours. Out of a fight it"
				.. " already does. Needs the Gray or Red look.", true)
			if not tinted then others.disabled = true end
			t[#t + 1] = others
		end
		if look == "glow" or look == "both" or look == "redboth" then
			if SP.GlowShapeValues then
				local map, order = SP:GlowShapeValues()
				local list = {}
				for _, k in ipairs(order or {}) do list[#list + 1] = { k, map[k] } end
				t[#t + 1] = Choice("Glow Shape", list, function()
					local v, own = TGet(id, "totemRangeGlowShape")
					return v or (O().glowShape or "default"), own
				end, function(v) return TSet(id, "totemRangeGlowShape", v) end, "The glow's shape. Proc Glow is the game's ring.")
			end
			local c = TGet(id, "totemRangeGlowColor") or SP.TOTEM_RANGE_GLOW_DEFAULT or { r = 1, g = 0.3, b = 0.3 }
			t[#t + 1] = { text = "Glow Color", swatch = { c.r or 1, c.g or 0.3, c.b or 0.3 }, onClick = function()
				if not SP.OpenColorPicker then return false end
				local _, own = TGet(id, "totemRangeGlowColor")
				local before = own and CopyV((TGet(id, "totemRangeGlowColor"))) or nil
				SP:OpenColorPicker({ r = c.r or 1, g = c.g or 0.3, b = c.b or 0.3, hasAlpha = false, title = item.name .. " Out of Range Glow Color",
					onChange = function(r, g, b) TOwn(id, true).totemRangeGlowColor = { r = r, g = g, b = b }; FxApplied(); TotRow:Changed(false) end,
					onCancel = function() TOwn(id, true).totemRangeGlowColor = before; TPrune(id); FxApplied(); TotRow:Changed(false) end })
				return false
			end }
		end
		t[#t + 1] = SEP
		return Join(t, ApplyRows(item, FX.range))
	end, nil, nil, "you're out of its range")
	-- Put Your Usual Totem Back (was Totem Bar > Effects): a temporary totem's reminder when it ends
	if TempApplies(id) then
		out[#out + 1] = Menu.Group("Put Your Usual Totem Back", function()
			local t = {
				OnOffRowT(id, "Remind Me", "usualTotemReminder", "When this totem ends (while it counts as temporary), its"
					.. " element's button lights up until you drop your usual totem (the one assigned on your bar) again.", true),
				Choice("Reminder Style", { { "glow", "Glow" }, { "pulse", "Pulse" } }, function()
					local v, own = TGet(id, "usualTotemStyle")
					return v == "pulse" and "pulse" or "glow", own
				end, function(v) return TSet(id, "usualTotemStyle", v) end,
					"Glow: the button's edges glow gold. Pulse: the icon pulses darker. Both follow this totem's Effects Look."),
				OnOffRowT(id, "Show BACK on the Button", "usualTotemLabel", "BACK along the bottom of the button. A Compact line says"
					.. " Put Windfury back, with your own totem's name."),
				OnOffRowT(id, "Also Show a Text Alert", "usualTotemAlert", "A line like Put Windfury back in the Expiring Alerts text,"
					.. " at its spot and size. No sound.", true),
				{ text = "Test Usual Totem Reminder", tip = "Shows this reminder for 5 seconds on its element's button.",
					onClick = function() if SP.TestUsualTotemReminder then SP:TestUsualTotemReminder(id) end return true end },
				SEP,
			}
			return Join(t, ApplyRows(item, FX.usual))
		end, nil, nil, "when it ends, back to your usual totem")
	end
	return out
end
SP.TotemOwnFxKeys = FX_ALL   -- (Copy / Paste and Reset This Totem carry them; ShamanPowerTheme the color)

local function TotemSnapshot(item)
	local snap = { from = item.key, name = item.name }
	local pk = PulseKey(item.key)
	if pk then
		snap.bar = PulseBarOn(pk)
		snap.flash = PulseFlashOn(pk)
	end
	if TempApplies(item.key) then snap.temp = TempOn(item.key) end
	local own = TOwn(item.key)
	if own then snap.fx = CopyV(own) end   -- (3.0.9.2) its own effects
	return snap
end
local function PasteTotem(snap, item)
	if not snap or snap.from == item.key then return end
	local pk = PulseKey(item.key)
	if pk then
		if snap.bar ~= nil then SetPulseBar(pk, snap.bar) end
		if snap.flash ~= nil then SetPulseFlash(pk, snap.flash) end
	end
	if snap.temp ~= nil and TempApplies(item.key) then SetTemp(item.key, snap.temp) end
	-- (3.0.9.2) its own effects, exactly: what the source took from the bar, this one does too
	local o = O()
	if snap.fx then
		if type(o.totemOwn) ~= "table" then o.totemOwn = {} end
		o.totemOwn[item.key] = CopyV(snap.fx)
	elseif type(o.totemOwn) == "table" then
		o.totemOwn[item.key] = nil
	end
	FxApplied()
end
local function CopyTo(item, element)
	local snap = TotemSnapshot(item)
	for _, t in ipairs(Totems()) do
		if t.key ~= item.key and not t.copy and (not element or t.e == element) then PasteTotem(snap, t) end   -- (3.0.9.26: not a copy)
	end
end


local function FlyoutBinding(item)
	local cast = O().swapFlyoutClickButtons and "RightButton" or "LeftButton"
	return "CLICK ShamanPowerFlyout" .. item.e .. "Btn" .. item.idx .. ":" .. cast
end

-- (3.0.9.17) Rank: the rank every place ShamanPower casts this totem uses (opt.totemRank, SP:SetTotemRank;
-- a Discord ask: Windfury and Searing Totem at rank 1 to save mana). 0 = Highest, as always.
local function TotemRanks(item)
	local ranks = SPCompat and SPCompat.SpellRanks and SPCompat.SpellRanks(item.key)
	return (ranks and #ranks > 1 and SP.SetTotemRank) and ranks or nil
end
local function RankOf(item) return (SP.TotemRankChoice and SP:TotemRankChoice(item.key)) or 0 end
local function RankOwn(item) return RankOf(item) ~= 0 end
local function RankTop(ranks)   -- the highest rank you know (0: none yet)
	for n = #ranks, 1, -1 do
		if SPCompat.KnowsExactSpellID and SPCompat.KnowsExactSpellID(ranks[n]) then return n end
	end
	return 0
end
local function SetRank(item, n)
	SP:SetTotemRank(item.key, n)
	if InCombatLockdown() then Say("The new rank is used once the fight ends.") end
	return Changed(TotRow)
end
-- (3.0.9.26, Vaxum on Discord 12-28 and 12-29, mockup A147) Also Show, under the choices: one more of this totem at
-- each rank picked there (several at once; none to start), in its flyout and on this row, marked R1, R2...
-- (SP:SetTotemCopy). Each rank you know is listed, and one picked but not learned here (a profile shared with another
-- character), so it can be let go.
local function CopyRanks(item) return (SP.TotemCopyRanks and SP:TotemCopyRanks(item.key)) or {} end
local function CopyText(list)
	local t = {}
	for i, n in ipairs(list) do t[i] = "R" .. n end
	return table.concat(t, ", ")
end
local function RankRow(item, ranks)
	return {
		text = "Rank",
		tip = "The rank the bar, its flyout, Drop All, Quick Totems and the SP_ macros cast (an Also Show rank picked as"
			.. " your totem casts its own rank). A lower rank costs less mana."
			.. " A rank you haven't learned yet casts the closest lower one you know."
			.. (SP.SetTotemCopy and ("\n\nAlso Show: one more " .. item.name .. " in its flyout for each rank picked there,"
			.. " always cast at that rank and marked with it (R1 for Rank 1).") or ""),
		words = "cast a lower rank to save mana",
		pic = { kind = "none" },
		value = function()
			local n = RankOf(item)
			local copies = CopyRanks(item)
			local text = n == 0 and "Highest" or ("Rank " .. n)
			if #copies > 0 then text = text .. " + " .. CopyText(copies) end
			return text, n ~= 0 or #copies > 0
		end,
		sub = function()
			local cur, top = RankOf(item), RankTop(ranks)
			local items = {}
			items[1] = { text = "Highest", selected = cur == 0,
				value = function() return top > 0 and ("Rank " .. top) or "", false end,
				tip = "The highest rank you know. A rank you learn later is used right away.",
				onClick = function() return SetRank(item, 0) end }
			items[2] = SEP
			for n = 1, #ranks do
				local learned = n <= top
				items[#items + 1] = { text = "Rank " .. n, selected = cur == n,
					value = (not learned) and function() return "not learned", false end or nil,
					tip = (not learned) and "Not learned yet. Until it is, the closest lower rank you know is cast." or nil,
					onClick = function() return SetRank(item, n) end }
			end
			if SP.SetTotemCopy then
				local shown = {}
				for _, n in ipairs(CopyRanks(item)) do shown[n] = true end
				items[#items + 1] = SEP
				items[#items + 1] = { text = "Also Show", label = true }
				for n = 1, #ranks do
					local learned = n <= top
					if learned or shown[n] then
						items[#items + 1] = { text = "Rank " .. n, selected = shown[n] or false,
							value = (not learned) and function() return "not learned", false end or nil,
							tip = learned and ("One more " .. item.name .. " in your " .. ELEM[item.e] .. " flyout, always cast at"
								.. " Rank " .. n .. " and marked R" .. n .. ". Pick it as your " .. ELEM[item.e] .. " totem like any"
								.. " other. Click it again to take it out."
								-- (WoW: Forever) the game's Call drops its own totem set: never a copy's rank
								.. (FOREVER and ("\n\nDrop All set to cast Call of the Elements drops the game's own totem"
								.. " set, so it can't use a copy's rank.") or ""))
								or "Not learned yet, so it isn't in your flyout. Click it to take it out.",
							onClick = function()
								SP:SetTotemCopy(item.key, n, not shown[n])
								return OrderChanged()
							end }
					end
				end
			end
			return items
		end,
	}
end

-- (3.0.9.22) the Empty choice's menu: in its flyout, or not (owner, 12-04: "let people turn it off")
local function EmptyMenu(item)
	local on = InFlyout(item)
	return { { text = on and "Hide From The Flyout" or "Show In The Flyout", onClick = function()
		SetInFlyout(item, not on)
		TotRow:Changed(false)
	end } }
end

-- (3.0.9.26) a copy's menu: in its flyout or not, its totem's Rank (Also Show takes it out), its place and its key.
-- Its effects, pulse and the rest are its totem's (the same totem, the same buff).
local function CopyMenu(item)
	local r = {}
	local base = { key = item.id, e = item.e, idx = SP:TotemBaseIndex(item.idx), name = item.baseName }
	if not Native() then
		local on = InFlyout(item)
		r[#r + 1] = { text = on and "Hide From The Flyout" or "Show In The Flyout", onClick = function()
			SetInFlyout(item, not on)
			TotRow:Changed(false)
		end }
	end
	local ranks = TotemRanks(base)
	if ranks then r[#r + 1] = RankRow(base, ranks) end
	r[#r + 1] = SEP
	local pos, n = TotemPlace(item)
	if not Native() then
		r[#r + 1] = { text = "Position & Keys", label = true }
		r[#r + 1] = { text = "Earlier in Flyout", disabled = (pos <= 1) or nil,
			tip = "One place earlier in its flyout. Drag it along its line on the row for any place.",
			onClick = function() SetTotemPlace(item, pos - 1) return OrderChanged() end }
		r[#r + 1] = { text = "Later in Flyout", disabled = (pos >= n) or nil,
			tip = "One place later in its flyout. Drag it along its line on the row for any place.",
			onClick = function() SetTotemPlace(item, pos + 1) return OrderChanged() end }
	end
	r[#r + 1] = Keybind(function() return KeyRows(nil, FlyoutBinding(item)) end, "the key that casts it from its flyout")
	return r
end

local function TotemMenu(item)
	if item.empty then return EmptyMenu(item) end
	if item.copy then return CopyMenu(item) end
	local r = {}
	local id = item.key
	local pk = PulseKey(id)
	-- the totem itself (in its flyout, or not)
	if not Native() then
		local on = InFlyout(item)
		r[#r + 1] = { text = on and "Hide From The Flyout" or "Show In The Flyout", onClick = function()
			SetInFlyout(item, not on)
			TotRow:Changed(false)
		end }
		-- (3.0.9.14, A109) Quick Totems: this totem in one of its element's two quick spots (ShamanPowerQuickTotems.lua)
		if SP.SetQuickTotemSlot then
			local off = not O().quickTotems
			r[#r + 1] = Choice("Quick Totem", {
				{ 0, "Not a Quick Totem" },
				{ 1, "Quick Totem 1", "The first spot: the left corner (the top one on a bar that runs up and down)." },
				{ 2, "Quick Totem 2", "The second spot: the right corner (the bottom one on a bar that runs up and down)." },
			}, function()
				local v = SP:QuickTotemSlotOf(item.e, item.idx)
				return v, v ~= 0
			end, function(v)
				if InCombatLockdown() then Say("Quick Totems change out of combat.") return true end
				SP:SetQuickTotemSlot(item.e, item.idx, v)
				return Changed(TotRow)
			end, "A small button at the corner of the " .. ELEM[item.e] .. " button that drops this totem in one click. Each"
				.. " element has two spots: a new pick takes the spot over." .. (off and (" |cffffa040Show Quick Totems (below on this"
				.. " page) is off.|r") or ""), nil, { kind = "none" })
		end
		-- (3.0.9.17) its rank: only a totem with more than one rank in this game
		local ranks = TotemRanks(item)
		if ranks then r[#r + 1] = RankRow(item, ranks) end
		r[#r + 1] = SEP
	end
	-- what it does
	if TempApplies(id) then
		local temp = Choice("Treat as Temporary", { { true, "On" }, { false, "Off" } }, function()
			local v = TempOn(id)
			return v, v ~= TempDefault(id)
		end, function(v) SetTemp(id, v) return Changed(TotRow) end,
			"When it ends, Put Your Usual Totem Back (below) asks for your usual " .. ELEM[item.e] .. " totem. Turn"
				.. " it off for a totem you keep down on purpose.", nil, { kind = "none" })   -- (the words say it)
		temp.words = "then back to your usual totem"
		r[#r + 1] = temp
	end
	if TempApplies(id) then r[#r + 1] = SEP end
	-- its effects (3.0.9.2: each totem's own) and its pulse: the bar and the flash
	r[#r + 1] = { text = "Effects & Sound", label = true }
	Join(r, FxGroups(item))
	if pk then
		local why = PulseOffWhy(false)
		-- the pictures: the bar in Pulse Bar Color (the theme's, else white); the flash in Pulse Flash Color
		local bar = Choice("Pulse Bar", { { true, "On" }, { false, "Off" } }, function()
			local v = PulseBarOn(pk)
			return v, not v
		end, function(v) SetPulseBar(pk, v) return Changed(TotRow) end,
			why and ("|cffffa040" .. why .. "|r") or ("The bar that shows the time to this totem's next pulse (and its pulse"
				.. " time). Turned off: this totem gets neither."), why and true or nil,
			{ kind = "bar", frac = 0.6, color = function()
				local c = O().pulseBarColor
				if c then return c.r or 1, c.g or 1, c.b or 1 end
				local tr, tg, tb = SP:ThemeColor("tb.pulse", item.e)
				if tr then return tr, tg, tb end
				return 1, 1, 1
			end })
		bar.words = "the bar that counts down to its next pulse"
		r[#r + 1] = bar
		local whyF = PulseOffWhy(true)
		local flash = Choice("Pulse Flash", { { true, "On" }, { false, "Off" } }, function()
			local v = PulseFlashOn(pk)
			return v, not v
		end, function(v) SetPulseFlash(pk, v) return Changed(TotRow) end,
			whyF and ("|cffffa040" .. whyF .. "|r") or "The flash on the button each time this totem pulses.", whyF and true or nil,
			{ kind = "glow", color = function()
				local c = O().pulseFlashColor
				if c then return c.r or 0.4, c.g or 1, c.b or 0.4 end
				return 0.4, 1, 0.4
			end })
		flash.words = "the flash on the button each time it pulses"
		r[#r + 1] = flash
	end
	r[#r + 1] = SEP
	-- where it sits in its flyout, and its key (one group: Position & Keys)
	local pk2 = {}
	if not Native() then
		-- (3.0.9) its place in the flyout, for whoever would rather click than drag it on the row
		local pos, n = TotemPlace(item)
		pk2[#pk2 + 1] = { text = "Earlier in Flyout", disabled = (pos <= 1) or nil,
			tip = "One place earlier in its flyout. Drag it along its line on the row for any place.",
			onClick = function() SetTotemPlace(item, pos - 1) return OrderChanged() end }
		pk2[#pk2 + 1] = { text = "Later in Flyout", disabled = (pos >= n) or nil,
			tip = "One place later in its flyout. Drag it along its line on the row for any place.",
			onClick = function() SetTotemPlace(item, pos + 1) return OrderChanged() end }
	end
	pk2[#pk2 + 1] = Keybind(function() return KeyRows(nil, FlyoutBinding(item)) end,
		"the key that casts it from its flyout")
	if #pk2 > 1 then r[#r + 1] = { text = "Position & Keys", label = true } end
	for _, x in ipairs(pk2) do r[#r + 1] = x end
	r[#r + 1] = SEP
	-- copy and reset
	r[#r + 1] = { text = "Copy & Reset", label = true }
	do   -- (3.0.9.2: every totem has its own effects to copy now)
		r[#r + 1] = { text = "Copy Settings", onClick = function()
			TotRow.clip = TotemSnapshot(item)
			return true
		end }
		local clip = TotRow.clip
		r[#r + 1] = { text = clip and ("Paste Settings  (from " .. clip.name .. ")") or "Paste Settings",
			disabled = (not clip or clip.from == id) or nil,
			onClick = function()
				PasteTotem(TotRow.clip, item)
				return Changed(TotRow)
			end }
		r[#r + 1] = { text = "Copy Settings To...", tip = "Its effects, and Pulse Bar, Pulse Flash and Treat as Temporary onto the"
			.. " totems that have those settings.", words = "the same settings onto other totems",
			sub = function()
			local o = {}
			for e = 1, 4 do
				o[#o + 1] = { text = "All " .. ELEM[e] .. " Totems", icon = AssignedIcon(e), onClick = function()
					CopyTo(item, e)
					TotRow:Changed(false)
				end }
			end
			o[#o + 1] = SEP
			o[#o + 1] = { text = "All Totems", onClick = function()
				CopyTo(item, nil)
				TotRow:Changed(false)
			end }
			return o
		end }
	end
	if not Native() then
		r[#r + 1] = { text = "Reset Flyout Order", disabled = (not SP.FlyoutOrderIsUsual or SP:FlyoutOrderIsUsual(item.e)) or nil,
			tip = "The " .. ELEM[item.e] .. " flyout back in the game's order.",
			onClick = function() SP:SetFlyoutOrder(item.e, nil) return OrderChanged() end }
	end
	r[#r + 1] = { text = "Reset This Totem", disabled = not (TotemOwn(item) or TOwn(id) or not InFlyout(item)),
		tip = "Back to how it came: in its flyout" .. (pk and ", Pulse Bar and Pulse Flash on" or "")
			.. (TempApplies(id) and (", Counts As Temporary " .. (TempDefault(id) and "on" or "off")) or "")
			.. (TotemRanks(item) and ", its highest rank, no other rank shown (Also Show)" or "") .. ".",
		onClick = function()
			if not InFlyout(item) then SetInFlyout(item, true) end
			if pk then SetPulseBar(pk, true); SetPulseFlash(pk, true) end
			if TempApplies(id) then SetTemp(id, TempDefault(id)) end
			if type(O().totemOwn) == "table" then O().totemOwn[id] = nil; FxApplied() end   -- (3.0.9.2) its own effects
			if RankOwn(item) then SP:SetTotemRank(id, nil) end   -- (3.0.9.17) its highest rank again
			local copies = CopyRanks(item)   -- (3.0.9.26) its copies (Also Show) go: the row lists it again
			for _, n in ipairs(copies) do SP:SetTotemCopy(id, n, false) end
			if #copies > 0 then return OrderChanged() end
			TotRow:Changed(false)
		end }
	-- its test (3.0.9.2: was Totem Bar > Effects' Test button)
	r[#r + 1] = SEP
	r[#r + 1] = { text = "Test This Totem's Effects", tip = "Plays this totem's own Destroyed (and its red X), Expired and"
		.. " Expiring Soon on its element's button, one after the other.",
		onClick = function() if SP.TestTotemCuesFor then SP:TestTotemCuesFor(id, item.e) end return true end }
	return r
end

-- ---------------------------------------------------------------------------
-- The Buttons row
-- ---------------------------------------------------------------------------
local UNDER = { {}, {}, {}, {} }   -- the colors handed to the row (filled per call, never new tables)
local function FillUnder(i, e)
	local c = UNDER[i]
	c[1], c[2], c[3] = SP:BrandElementRGB(EKEY[e])
	return c
end
local function BtnLearned(item)
	local k = item.key
	if k == DROPALL then return DropAllLearned() end
	if k == ES then return ESLearned() end
	if CdbarItem(k) then return CdbarItem(k).learned() end
	return ElementLearned(k)
end
local function BtnShown(item)
	local k = item.key
	if k == DROPALL then return O().showDropAllButton ~= false end
	if k == ES then return O().totemBarShowEarthShield ~= false end
	if CdbarItem(k) then return CdbarItem(k).shown() end
	return ElementShown(k)
end
-- (3.0.9.14 Drop All; 3.0.9.24, the owner: "make it so both totemic recall and totemic call can be dragged around the same
-- way the drop all button can be") each one dragged to the start or the end of the bar, its own setting; the ones at the
-- start go before the elements in this order (ShamanPower.lua TotemBarExtrasLead)
local EXTRA_FIRST = { [DROPALL] = "dropAllFirst", [RECALL] = "recallFirst", [TCALL] = "callFirst", order = { DROPALL, RECALL, TCALL } }
-- the ones at the start (first = true) or at the end into out, in that order (call: the Call line they sit on)
local function AddExtras(out, first, call)
	for _, k in ipairs(EXTRA_FIRST.order) do
		local here = (k == DROPALL) or (k == RECALL and RecallHere()) or (k == TCALL and CallHere())
		if here and ((O()[EXTRA_FIRST[k]] == true and not Native()) == first) then
			out[#out + 1] = { key = k, name = (k == DROPALL) and "Drop All" or CdbarItem(k).name(), call = call }
		end
	end
end

BtnRow = ns.IconRow.New({
	caption = function() return Native() and BTN_CAPTION_NATIVE or BTN_CAPTION end,
	hint = "Click: show or hide it on the bar\nRight-click: its settings\nDrag an element: its place on the bar"
		.. "\nDrag Drop All, Totemic Recall or Totemic Call: the start or the end of the bar"
		.. "\nMouse wheel over an element: its totem",
	-- (the owner, 11-12) the mouse wheel over an element: its next totem (down) or the one before (up), as the
	-- Totem Assignments window's cells do, through the same calls (PerformCycle). IconRow waits for the pointer
	-- to rest on the icon first, so a page scroll passing over the row never changes a totem
	wheel = function(item, delta)
		local e = item.key
		if type(e) ~= "number" or e < 1 or e > 4 or Native() then return false end
		if InCombatLockdown() then
			if UIErrorsFrame then UIErrorsFrame:AddMessage("Can't change assignments in combat", 1, 0.25, 0.25) end
			return true
		end
		-- (only the totems you have learned; never Empty)
		local cur = SP.AssignedIndex and SP:AssignedIndex(e) or 0
		local nxt = StepTotem(WheelTotems(e), cur, delta)
		if nxt and nxt ~= cur then SP:ApplyAssignment(e, nxt) end
		return true
	end,
	list = function(out)
		-- (3.0.9.14 Drop All; 3.0.9.24 Totemic Recall and Totemic Call) the ones dragged to the start: before the
		-- elements, as on the bar; the rest after them
		AddExtras(out, true)
		if not Native() then
			for _, e in ipairs(BarOrder()) do out[#out + 1] = { key = e, name = ELEM[e] } end
		end
		AddExtras(out, false)
		if HasESButton() and not Native() then out[#out + 1] = { key = ES, name = ESName() } end
	end,
	textures = function(item, out)
		local k = item.key
		if k == DROPALL then out[1] = DropAllIcon()
		elseif k == ES then out[1] = SpellTexture(SP.EarthShield and SP.EarthShield.rank1 or 974) or 136089
		elseif CdbarItem(k) then out[1] = CdbarItem(k).icon() or 134400
		else out[1] = AssignedIcon(k) end
		return 1
	end,
	shown = BtnShown,
	learned = BtnLearned,
	-- (3.0.9.26) an element whose main totem is a copy (Also Show): its R1, as on the bar's button
	cornerMark = function(item)
		local k = item.key
		if type(k) ~= "number" or not ELEM[k] or not SP.TotemCopyParts then return nil end
		local rank = select(2, SP:TotemCopyParts(SP:AssignedChoice(k)))
		if rank then return "R" .. rank end
		return nil
	end,
	hasOwn = function(item)
		local k = item.key
		if k == DROPALL then return DropAllOwn() end
		if k == ES then return ESOwn() end
		if CdbarItem(k) then return CdbarItem(k).hasOwn() end
		return ElementOwn(k)
	end,
	tooltip = function(item)
		local k = item.key
		local t
		if k == DROPALL then
			t = SetsOwnDropAll() and "Drop All: casts Call of the Elements (the four totems Blizzard's totem bar holds)."
				or "Drop All: drops your assigned totems, one per click, in its drop order."
			if not DropAllLearned() then
				t = t .. (SetsBar() and " You don't know Call of the Elements yet: until then it drops one totem per click."
					or " It shows once you have learned a totem.")
			end
		elseif k == ES then
			t = ESName() .. ": casts it on your assigned target."
			if not ESLearned() then t = t .. " You haven't learned it yet. You can still set it up." end
		elseif CdbarItem(k) then
			t = item.name .. ": on your totem bar (its Bar setting). Drag it to the start or the end of the bar. Right-click"
				.. " it for its settings, the same ones it has on the Cooldown Bar page; Bar: Cooldown Bar puts it back there."
			if not BtnLearned(item) then t = t .. " You haven't learned it yet. You can still set it up." end
		else
			local idx = SP.AssignedIndex and SP:AssignedIndex(k) or 0
			t = "Your " .. ELEM[k] .. " button: " .. ((idx and idx > 0 and SP.GetTotemName) and SP:GetTotemName(k, idx)
				or "no totem assigned (Empty)") .. "."
			-- (3.0.9.26) its main totem is a copy (Also Show): at that rank
			local rank
			if SP.TotemCopyParts then rank = select(2, SP:TotemCopyParts(SP:AssignedChoice(k))) end
			if rank then t = t:sub(1, -2) .. ", at Rank " .. rank .. "." end
			if not ElementLearned(k) then
				t = t .. " You haven't learned " .. ((k == 1 or k == 4) and "an " or "a ") .. ELEM[k] .. " totem yet. You can"
					.. " still set it up; Only Show Learned Elements decides whether the bar shows it before then."
			end
		end
		if not BtnShown(item) then t = t .. "\n\nHidden: not on the bar (click to show it)." end
		return t
	end,
	toggle = function(item)
		local k = item.key
		if Native() then
			Say("You use Blizzard's Totem Bar (Totem Bar > Style), so ShamanPower's own buttons aren't on screen.")
			return
		end
		if k == DROPALL then
			O().showDropAllButton = not BtnShown(item)
			Run("UpdateMiniTotemBar")
		elseif k == ES then
			O().totemBarShowEarthShield = not BtnShown(item)
			Run("UpdateEarthShieldButton")
		elseif CdbarItem(k) then
			CdbarItem(k).toggle()   -- (the Cooldown Bar page's own switch: both bars follow)
		else
			O()[SHOW_KEY[k]] = not ElementShown(k)
			Run("UpdateMiniTotemBar")
		end
		Run("SetupKeybindings")   -- its key follows (Keybinds Still Work Even If Icon Is Turned Off)
	end,
	menu = function(item)
		local k = item.key
		if k == DROPALL then return DropAllMenu() end
		if k == ES then return EarthShieldMenu() end
		if CdbarItem(k) then return CdbarItem(k).menu(BtnRow, item) end
		return ElementMenu(k, item.call)   -- (3.0.9.26: on a Call's line, its place in that Call's drop order)
	end,
	move = function(item, index)
		if InCombatLockdown() then return end
		-- (3.0.9.14, Dibul's ask) Drop All: the start or the end of the bar (index: its place among the elements,
		-- 1 = before them; the row's move below counts it so). (3.0.9.24, the owner) Totemic Recall and Totemic Call too.
		if EXTRA_FIRST[item.key] then
			if Native() then return end
			O()[EXTRA_FIRST[item.key]] = (index <= 1) or nil
			Run("UpdateMiniTotemBar")
			return
		end
		if type(item.key) ~= "number" then return end
		local order = BarOrder()
		local from
		for i, x in ipairs(order) do if x == item.key then from = i break end end
		if not from then return end
		table.remove(order, from)
		table.insert(order, math.max(1, math.min(#order + 1, index)), item.key)
		O().totemBarOrder = order
		Run("UpdateMiniTotemBar")
		Run("LoadoutOrderChanged")   -- (3.0.9.9) the loadout in use keeps it (Loadouts Remember the Totem Bar and Drop Order)
	end,
	movable = function(item) return type(item.key) == "number" or (EXTRA_FIRST[item.key] ~= nil and not Native()) end,
	-- an element lands among the elements; Drop All, Totemic Recall, Totemic Call before or after them, the nearer end
	-- (the separator stays between)
	snapGap = function(item, gap)
		local first, last
		for i, it in ipairs(BtnRow.list or {}) do
			if type(it.key) == "number" then first = first or i; last = i end
		end
		if not first then return gap end
		if EXTRA_FIRST[item.key] then
			if gap - first <= (last + 1) - gap then return first end   -- (the start: right before the first element)
			return last + 1
		end
		if gap < first then return first end
		if gap > last + 1 then return last + 1 end
		return gap
	end,
	-- the step between the elements and Drop All / Totemic Recall / Totemic Call, on whichever side they are
	gapBefore = function(item)
		local list = BtnRow.list or {}
		local prev
		for i, it in ipairs(list) do
			if it == item or (it.key == item.key and it.call == item.call) then prev = list[i - 1] break end
		end
		if not prev then return 0 end
		if type(item.key) == "number" and EXTRA_FIRST[prev.key] then return 14 end   -- (the first element after them)
		if EXTRA_FIRST[item.key] and type(prev.key) == "number" then return 14 end   -- (the first of them after the elements)
		return 0
	end,
	under = function(item, out)
		local k = item.key
		if k == ES or CdbarItem(k) then return 0 end
		if k == DROPALL then
			for e = 1, 4 do out[e] = FillUnder(e, e) end
			return 4
		end
		out[1] = FillUnder(1, k)
		return 1
	end,
	menuElement = function(item) if type(item.key) == "number" then return EKEY[item.key] end return nil end,
	locked = function() return InCombatLockdown() end,
	onLocked = LockedSay,
})

-- ---------------------------------------------------------------------------
-- The Totems rows (one line per element)
-- ---------------------------------------------------------------------------
local LABEL_W = 70
TotRow = ns.IconRow.New({
	caption = function() return Native() and TOT_CAPTION_NATIVE or TOT_CAPTION end,
	hint = "Click: show or hide it in its flyout\nRight-click: its settings\nDrag: its place in the flyout",
	list = function(out)
		for _, t in ipairs(FlyList()) do out[#out + 1] = t end   -- (3.0.9.22: Empty on each line too, FlyList)
	end,
	-- (3.0.9) dragged along its element's line: its place in the flyout order (not with Blizzard's
	-- Totem Bar, whose flyouts are its own)
	movable = function() return not Native() end,
	move = MoveTotem,
	textures = function(item, out)
		if item.empty then out[1] = SP.FlyoutArrowArt and SP.FlyoutArrowArt.texture or 134400 return 1 end
		out[1] = TotemIcon(item) return 1
	end,
	-- (3.0.9.22) Empty: the faded totem Blizzard's bar shows for an empty slot, as in the flyout
	texCoords = function(item)
		local c = item.empty and SP.FlyoutArrowArt and SP.FlyoutArrowArt.empty and SP.FlyoutArrowArt.empty[item.e]
		if c then return c[1], c[2], c[3], c[4] end
	end,
	shown = function(item) return Native() or InFlyout(item) end,
	learned = function(item) return item.empty or TotemLearned(item) end,
	hasOwn = function(item) return not item.empty and TotemOwn(item) end,
	cornerMark = function(item) if item.copy then return "R" .. item.rank end end,   -- (3.0.9.26) a copy's R1, as on the bar
	tooltip = function(item)
		if item.empty then
			return "Empty: leave " .. ELEM[item.e] .. " with no totem assigned. " .. (InFlyout(item) and ("In your " .. ELEM[item.e]
				.. " flyout.") or ("Hidden from your " .. ELEM[item.e] .. " flyout."))
		end
		local t = Native() and ("A " .. ELEM[item.e] .. " totem.")
			or (InFlyout(item) and ("In your " .. ELEM[item.e] .. " flyout.") or ("Hidden from your " .. ELEM[item.e] .. " flyout."))
		-- (3.0.9.26) a copy: what it is and where it comes from
		if item.copy then
			t = item.baseName .. ", always cast at Rank " .. item.rank .. " (Also Show, in its Rank menu). " .. t
			if not TotemLearned(item) then t = t .. " You haven't learned Rank " .. item.rank .. " yet: it shows once learned." end
			return t
		end
		if not TotemLearned(item) then t = t .. " You haven't learned it yet: set it up now, it shows once learned." end
		if TotemOwn(item) then t = t .. "\n\nIt has settings of its own (right-click to see them)." end
		return t
	end,
	toggle = function(item)
		if Native() then
			Say("You use Blizzard's Totem Bar (Totem Bar > Style): its own flyouts are on screen, so this changes nothing there.")
			return
		end
		SetInFlyout(item, not InFlyout(item))
	end,
	menu = TotemMenu,
	group = function(item) return item.e end,
	groupLabelWidth = LABEL_W,
	groupGap = 2,
	groupLabel = function(holder, e)
		if not holder.box then
			holder.box = SP:CreateElementBox(holder, 10, EKEY[e])
			holder.box:SetPoint("LEFT", holder, "LEFT", 0, 0)
			holder.text = holder:CreateFontString(nil, "OVERLAY")
			holder.text:SetFontObject(Core.fonts.section)
			holder.text:SetPoint("LEFT", holder.box, "RIGHT", 7, 0)
			holder.text:SetJustifyH("LEFT")
		end
		holder.box:SetElement(EKEY[e])
		holder.text:SetText(ELEM[e]:upper())
	end,
	menuElement = function(item) return EKEY[item.e] end,
	locked = function() return InCombatLockdown() end,
	onLocked = LockedSay,
})

-- ---------------------------------------------------------------------------
-- (3.0.9.12, A98) WoW: Forever: the Buttons row as three lines, one per Call (Elements, Ancestors,
-- Spirits). Each starts with its Call's icon (click: your bar goes on it; the green line: the one it is
-- on), then that Call's four totems: click one to pick another in a short list, or the mouse wheel for the
-- next one / the one before. Drop All (and Totemic Recall when it is here) stay at the end of the Elements
-- line. The Call your bar is on holds your assignments, so its four totems are today's buttons (their
-- menus, Show / Hide This Icon, the drag that orders the bar); the other two hold what the game's Call
-- holds (or its linked loadout), and a Call not learned yet keeps what is picked for it until it is
-- (ShamanPowerTotemSets.lua: CallTotems, SetCallTotem). Anniversary, Blizzard's Totem Bar style, or a
-- character with no totem bar yet: the row exactly as before. The fields that make the lines (group,
-- its label and gap, the hint) are set when the row lists its items, so the plain row never has them.
-- ---------------------------------------------------------------------------
local Calls = {
	SUMMON = { 66842, 66843, 66844 },
	LABEL = { "Elements", "Ancestors", "Spirits" },
	LEVEL = { [2] = 30, [3] = 40 },
}
function Calls.On() return SetsBar() and not Native() and SP.CallTotems ~= nil end
function Calls.Known(c)
	if c == 1 then return SetsKnown() end
	local k = SP.KnownTotemSetPages and SP:KnownTotemSetPages()
	return (k and k[c]) and true or false
end
function Calls.Name(c) return (GetSpellInfo(Calls.SUMMON[c])) or ("Call of the " .. Calls.LABEL[c]) end
function Calls.Totems(c)
	local t, early = SP:CallTotems(c)
	return t or {}, early
end
function Calls.Bar(c) return SP.CallPage and SP:CallPage() == c end
-- your bar can be on another Call only while Call Flyout on Drop All is on: without it the bar goes back to Elements at
-- once (ShamanPowerTotemSets.lua RefreshCallFlyout). (3.0.9.26, A158-A160) Drop All casting the Calls or not: with one
-- per click it drops that Call's totems one at a time.
function Calls.CanSwitch() return O().dropAllCallFlyout == true end
function Calls.Set(c, e, idx)
	if InCombatLockdown() then
		if UIErrorsFrame then UIErrorsFrame:AddMessage("Can't change totems in combat", 1, 0.25, 0.25) end
		return
	end
	if not SP:SetCallTotem(c, e, idx) then
		Say(Calls.Name(c) .. " can't take that totem yet: learn it first.")
	end
	BtnRow:Changed(false)
end
-- the totems a line's mouse wheel steps through: the ones you have learned, and Empty first while Show Empty
-- Choice in Flyouts is on (WheelTotems)
function Calls.Choices(c, e)
	return WheelTotems(e)
end
function Calls.Picker(item)
	local c, e = item.call, item.e
	local cur = Calls.Index(item)
	local r = { { text = Calls.Name(c), label = true } }
	for _, i in ipairs(LearnedTotems(e)) do
		r[#r + 1] = { text = SP:GetTotemName(e, i), icon = SP.GetTotemIcon and SP:GetTotemIcon(e, i), selected = cur == i,
			onClick = function() Calls.Set(c, e, i) end }
	end
	return r
end
-- the totem a line shows for an element: what that Call's slot holds (the Call your bar is on: your
-- assignments). Only Drop All's own icon decides what is dropped; a slot takes any totem
function Calls.Index(item)
	-- (a line is always its own Call's totems, also in the moment after a Call click when your bar is on the
	-- new Call and the page hasn't moved your buttons yet: the Call your bar is on holds your assignments)
	local e = item.e or item.key
	if not item.call then return SP.AssignedIndex and SP:AssignedIndex(e) or 0 end
	return Calls.Totems(item.call)[e] or 0
end
-- nothing there (a slot the game's Call holds empty): on WoW: Forever the bar's own empty-totem art, the faded
-- totem of Blizzard's totem bar in the element's color (ShowEmptySlotArt); the Classic line keeps its look
function Calls.EmptyArt(e)
	local art = SPCompat and SPCompat.FOREVER and SP.FlyoutArrowArt
	local c = art and art.empty and art.empty[e]
	if c then return art.texture, c end
	return SP.ElementIcons and SP.ElementIcons[e] or 134400, nil
end
function Calls.Icon(item)
	local idx = Calls.Index(item)
	if idx > 0 and SP.GetTotemIcon then return SP:GetTotemIcon(item.e, idx) end
	return (Calls.EmptyArt(item.e))
end
local CALLS_CAPTION = "|cff3FA9F5CLICK|r a totem to pick another for its Call, or a Call to put your bar on it (the green"
	.. " line: the one it is on). |cff3FA9F5MOUSE WHEEL|r over a totem: the next one. |cff3FA9F5RIGHT-CLICK|r for"
	.. " settings. |cff3FA9F5DRAG|r a totem of your bar's Call to move it on the bar, or Drop All, Totemic Recall or"
	.. " Totemic Call to the start or end."
	.. " |cff3FA9F5Dark|r: not learned yet (you can set it up now)."
local CALLS_HINT = "Click a totem: pick another\nClick a Call: your bar goes on it\nMouse wheel over a totem: the next one"
	.. "\nRight-click: its settings"
do
	local def = BtnRow.def
	local plainHint = def.hint
	local base = {}
	for _, k in ipairs({ "list", "textures", "shown", "learned", "hasOwn", "tooltip", "toggle", "menu", "move",
		"movable", "under", "menuElement", "wheel", "caption" }) do base[k] = def[k] end
	local function Group(item) return item.call end
	local function GroupLabel(holder, key)
		if not holder.text then
			holder.text = holder:CreateFontString(nil, "OVERLAY")
			holder.text:SetFontObject(Core.fonts.section)
			holder.text:SetPoint("LEFT", holder, "LEFT", 0, 0)
			holder.text:SetJustifyH("LEFT")
		end
		holder.text:SetText(strupper(Calls.LABEL[key] or ""))
		holder.text:SetTextColor(Core:Color("text"))
	end
	local function Mark(item) return item.isCall and Calls.Bar(item.call) or false end
	def.list = function(out)
		if not Calls.On() then
			def.group, def.groupLabel, def.groupLabelWidth, def.groupGap, def.mark, def.hint = nil, nil, nil, nil, nil, plainHint
			return base.list(out)
		end
		def.group, def.groupLabel, def.groupLabelWidth, def.groupGap = Group, GroupLabel, 98, 10
		def.mark, def.hint = Mark, CALLS_HINT
		for c = 1, 3 do
			out[#out + 1] = { key = "call" .. c, call = c, isCall = true, name = Calls.Name(c) }
			for _, e in ipairs(BarOrder()) do
				-- your bar's Call: today's buttons (key = the element); another Call: its own items
				if Calls.Bar(c) and e == BarOrder()[1] then
					AddExtras(out, true, c)   -- (3.0.9.14 Drop All, 3.0.9.24 Totemic Recall, Totemic Call: dragged to the start)
				end
				if Calls.Bar(c) then out[#out + 1] = { key = e, name = ELEM[e], call = c, e = e }
				else out[#out + 1] = { key = "c" .. c .. "e" .. e, name = ELEM[e], call = c, e = e } end
			end
			-- (the owner, 11-12) Drop All and Totemic Recall sit at the end of the line your bar is on
			if Calls.Bar(c) then AddExtras(out, false, c) end
		end
	end
	local function Other(item) return item.e and type(item.key) ~= "number" end   -- a totem of a Call your bar is not on
	local function ElemOf(item)
		if item.isCall then return nil end
		if item.e then return item.e end
		if type(item.key) == "number" and ELEM[item.key] then return item.key end
	end
	-- an element with nothing in it: the faded totem, never an element's spell icon (Seal of Fire reads as Fire Nova)
	local function EmptyCoords(item)
		local e = ElemOf(item)
		if not e or Calls.Index(item) ~= 0 then return nil end
		local _, c = Calls.EmptyArt(e)
		return c
	end
	def.textures = function(item, out)
		if item.isCall then out[1] = SpellTexture(Calls.SUMMON[item.call]) or 136024; return 1 end
		if EmptyCoords(item) then out[1] = SP.FlyoutArrowArt.texture; return 1 end
		if Calls.On() and item.call and item.e then out[1] = Calls.Icon(item); return 1 end
		return base.textures(item, out)
	end
	def.texCoords = function(item, i)
		local c = i == 1 and EmptyCoords(item)
		if c then return c[1], c[2], c[3], c[4] end
	end
	def.shown = function(item)
		if item.isCall or Other(item) then return true end
		return base.shown(item)
	end
	def.learned = function(item)
		if item.isCall then return Calls.Known(item.call) end
		if Other(item) then
			if not Calls.Known(item.call) then return false end
			local idx = Calls.Totems(item.call)[item.e] or 0
			return idx == 0 or not SP.KnowsTotem or SP:KnowsTotem(item.e, idx)
		end
		return base.learned(item)
	end
	def.hasOwn = function(item)
		if item.isCall then return false end
		if Other(item) then return base.hasOwn({ key = item.e }) end
		return base.hasOwn(item)
	end
	def.tooltip = function(item)
		if not Calls.On() then return base.tooltip(item) end
		local c = item.call
		if item.isCall then
			if Calls.Bar(c) then return Calls.Name(c) .. ": your bar is on this Call. Its totems are your four buttons." end
			if not Calls.Known(c) then
				return Calls.Name(c) .. ": " .. (Calls.LEVEL[c] and ("you learn it at level " .. Calls.LEVEL[c] .. ".")
					or "not learned yet.") .. " You can pick its totems now: they go into it when you learn it."
			end
			if not Calls.CanSwitch() then
				return Calls.Name(c) .. ": its totems are this line. To put your bar on it, turn on Call Flyout on Drop All"
					.. " (just under the Calls)."
			end
			return Calls.Name(c) .. ": click to put your bar on it. Your four buttons switch to its totems."
		end
		if Other(item) then
			local totems, early = Calls.Totems(c)
			local idx = totems[item.e] or 0
			local t = Calls.Name(c) .. ", its " .. item.name .. " totem: "
				.. ((idx > 0 and SP:GetTotemName(item.e, idx)) or "Empty") .. "."
			if early then
				t = t .. " It goes into the Call when you learn it" .. (Calls.LEVEL[c] and (" (level " .. Calls.LEVEL[c] .. ")") or "") .. "."
			end
			return t
		end
		local t = base.tooltip(item)
		if item.e then t = (t or "") .. "\n\n" .. Calls.Name(c) .. " (your bar is on it): this button is its " .. item.name .. " totem." end
		return t
	end
	def.toggle = function(item)
		if not Calls.On() then return base.toggle(item) end
		if item.isCall then
			local c = item.call
			if Calls.Bar(c) then return end
			if not Calls.Known(c) then
				Say(Calls.LEVEL[c] and ("You learn " .. Calls.Name(c) .. " at level " .. Calls.LEVEL[c] .. ".")
					or ("You haven't learned " .. Calls.Name(c) .. " yet."))
				return
			end
			if not Calls.CanSwitch() then
				Say("Turn on Call Flyout on Drop All (just under the Calls) to put your bar on another Call.")
				return
			end
			if not SP:SelectCall(c) then Say("The game can't say what " .. Calls.Name(c) .. " holds yet. Try again in a moment.") end
			-- your four buttons move to that Call's line: the page lays the row out again
			C_Timer.After(0, function()
				if BtnRow:ListChanged() then
					local cfg = _G.ShamanPowerConfig
					if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
				end
			end)
			return
		end
		if item.e then
			if ns.ContextMenu:IsOpen() then ns.ContextMenu:Close() end   -- (first: closing one ends any picker)
			BtnRow.picking = item.key
			BtnRow:OpenMenu(item.key)
			return
		end
		return base.toggle(item)
	end
	def.menu = function(item)
		if Calls.On() and item.e and BtnRow.picking == item.key then return Calls.Picker(item) end
		if item.isCall then
			local c = item.call
			local r
			if Calls.Bar(c) then
				r = { { text = "Your Bar Is On This Call", disabled = true } }
			else
				r = { { text = "Put Your Bar On It", disabled = not (Calls.Known(c) and Calls.CanSwitch()),
					onClick = function() def.toggle(item) end } }
			end
			-- (3.0.9.26, the owner) its own drop order here too: your bar can't go on another Call without Call Flyout
			-- on Drop All (Show Extra Totem Bars, the Call keys)
			r[#r + 1] = SEP
			r[#r + 1] = DropOrderRow(c)
			return r
		end
		if Other(item) then return base.menu({ key = item.e, call = item.call }) end
		return base.menu(item)
	end
	def.menuElement = function(item)
		if item.e then return EKEY[item.e] end
		return base.menuElement and base.menuElement(item) or nil
	end
	def.under = function(item, out)
		if item.isCall then return 0 end
		if Other(item) then return base.under({ key = item.e }, out) end
		return base.under(item, out)
	end
	def.wheel = function(item, delta)
		if not (Calls.On() and item.e and item.call) then return base.wheel(item, delta) end
		-- the line's own Call, always: the Call your bar is on now (not when the page was laid out) is your
		-- buttons; any other Call, its own slot
		if Calls.Bar(item.call) then return base.wheel({ key = item.e }, delta) end
		if InCombatLockdown() then
			if UIErrorsFrame then UIErrorsFrame:AddMessage("Can't change totems in combat", 1, 0.25, 0.25) end
			return true
		end
		local cur = Calls.Totems(item.call)[item.e] or 0
		local nxt = StepTotem(Calls.Choices(item.call, item.e), cur, delta)
		if nxt and nxt ~= cur then SP:SetCallTotem(item.call, item.e, nxt) end
		return true
	end
	-- a drag moves the bar's own totems along their line: the place on that line, not in the whole row
	def.move = function(item, index)
		if Calls.On() and item.call then
			local first
			for i, it in ipairs(BtnRow.list) do if it.call == item.call and it.e then first = i break end end
			if first then index = index - first + 1 end
		else
			-- (3.0.9.14) the plain row: Drop All before the elements is not one of their places
			for _, it in ipairs(BtnRow.list or {}) do
				if type(it.key) == "number" then break end
				if it ~= item then index = index - 1 end
			end
		end
		return base.move(item, index)
	end
	def.caption = function()
		if Calls.On() then return CALLS_CAPTION end
		return base.caption()
	end
	-- the picker is the row's menu on a left-click; any menu closing ends it (a right-click opens the settings)
	hooksecurefunc(ns.ContextMenu, "Close", function() BtnRow.picking = nil end)
	-- your bar put on another Call anywhere (Drop All's flyout, a key): your buttons move to its line here too
	local function Relayout()
		if not (BtnRow.list and BtnRow.byKey) then return end
		local shown = false
		for _, b in pairs(BtnRow.byKey) do if b.IsVisible and b:IsVisible() then shown = true break end end
		if shown and BtnRow:ListChanged() then
			local cfg = _G.ShamanPowerConfig
			if cfg and cfg.RefreshCurrent then cfg:RefreshCurrent() end
		end
	end
	for _, name in ipairs({ "SelectCall", "CallFlyoutPicked" }) do
		if type(SP[name]) == "function" then hooksecurefunc(SP, name, function() C_Timer.After(0, Relayout) end) end
	end
end

ns.CustomRows.tbButtons = BtnRow
ns.CustomRows.tbTotems = TotRow
ns.TotemBarRows = { buttons = BtnRow, totems = TotRow }
SP.TotemBarRows = ns.TotemBarRows   -- (the test round and the renderer reach the rows here)

-- SP:TotemBarOpenItemMenu(kind, key, path): the settings window on Totem Bar > Bar with that
-- button's ("button": 1-4, "dropall", "es") or totem's ("totem": its rank-1 spell) menu open
function SP.TotemBarOpenItemMenu(_, kind, key, path)
	local cfg = _G.ShamanPowerConfig
	if not (cfg and cfg.Open) then return end
	local row = (kind == "totem") and TotRow or BtnRow
	row:QueueMenu(key, path)
	cfg:Open({ "buttons", "auto_button" })
end

-- ---------------------------------------------------------------------------
-- Reset This Page (Window.lua, after the page's own rows): what the two rows and their menus
-- hold, back to how it came: every button on the bar in its own place, Drop All's order and
-- its Excludes, the Blizzard Totem Sets switches, every totem in its flyout with its pulse bar
-- and flash on, Counts As Temporary as it came, the Earth Shield flyout off with nobody picked
-- and its Running Out off. Where the bar sits stays (as on every page); none of this is a look
-- a theme holds.
-- ---------------------------------------------------------------------------
function SP.TotemBarResetPage(sp)
	if InCombatLockdown() or not sp.opt then return end
	local o = sp.opt
	for e = 1, 4 do o[SHOW_KEY[e]] = true end
	o.showDropAllButton = true
	o.totemBarOrder = { 1, 2, 3, 4 }
	o.dropAllFirst = nil     -- (3.0.9.14) Drop All back at the end of the bar
	o.recallFirst, o.callFirst = nil, nil   -- (3.0.9.24) Totemic Recall and Totemic Call too
	o.quickTotemPicks = nil  -- (3.0.9.14) no totem in a Quick Totem spot (their switches are this page's rows)
	local ranked = o.totemRank ~= nil or o.totemCopies ~= nil
	o.totemRank = nil        -- (3.0.9.17) every totem at its highest rank again
	if sp.ClearTotemCopies then sp:ClearTotemCopies() end   -- (3.0.9.26) and no copies (Also Show)
	o.dropOrder = { 1, 2, 3, 4 }
	o.callDropOrders = nil   -- (3.0.9.26) every Call following Call of the Elements' order again
	-- (3.0.9.26) Drop All's Show Call Icon In Corner, Highlight My Call and Open Call Flyout, as they came
	o.dropAllCallCorner, o.dropAllCallLit, o.dropAllCallFlyoutOpen = nil, nil, nil
	o.dropAllUsesTotemSets, o.totemSetsSyncAssignments, o.totemSetsAdoptFromBar = nil, nil, nil
	for e = 1, 4 do if Excluded(e) and sp.SetDropAllExclude then sp:SetDropAllExclude(e, false) end end
	o.flyoutTotems = nil
	o.flyoutOrder = nil   -- (3.0.9) the flyouts back in the game's order
	TotemsChanged()
	o.pulseOnlySome, o.pulseTotemsOff, o.pulseFlashOnlySome, o.pulseFlashTotemsOff = nil, nil, nil, nil
	o.usualTotemTemp = nil
	o.dropAllIcon = nil   -- (a picked Drop All icon goes too: the button rotates again)
	ResetES()
	for _, fn in ipairs({ "UpdateMiniTotemBar", "UpdateDropAllButton", "RecreateTotemFlyouts", "ApplyUsualTotemSettings", "QuickTotemsChanged" }) do
		Run(fn)
	end
	if ranked then Run("RefreshTotemCasts") end   -- (the macros and the rest of the casts too)
end
