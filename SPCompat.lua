-- ============================================================================
-- SPCompat.lua
-- WoW Forever / modern-client compatibility layer + beta diagnostics.
-- Loads FIRST and depends on nothing (not even the ShamanPower table), so the
-- error collector below catches load-time errors in every later file.
--
-- Three jobs:
--   1. POLYFILLS: define removed classic globals from their modern C_*
--      namespaces - only when the old global is MISSING, so on TBC Anniversary
--      (which still has both) this whole section is a no-op.
--   2. /sperrors: a built-in Lua error collector (no BugSack exists for
--      Forever). Errors persist in the ShamanPowerErrorLog SavedVariable.
--   3. /spdiag: the beta day-one probe battery - prints a copyable report and
--      stores it in the SavedVariable so it can be read from the WTF folder.
-- ============================================================================

-- The table is created here, before the polyfill section, because a couple of
-- the shims below hang functions off it. It is assigned again lower down
-- where the rest of its fields are set; that second line is a harmless no-op.
SPCompat = SPCompat or {}

-- Which client: WoW: Forever, or the classic family (TBC Anniversary). Forever said
-- WOW_PROJECT_MAINLINE (1) until its 2026-10-01 patch (build 70170) gave it an ID of
-- its own (WOW_PROJECT_CAMELOT, 18), which sent every "on Forever" test down the
-- Anniversary path (Forever defines only MAINLINE, CLASSIC and CAMELOT). Decided
-- once, here, as "not a classic client", so a new number cannot do that again: every
-- file tests SPCompat.FOREVER, never WOW_PROJECT_ID.
do
	local id = WOW_PROJECT_ID
	SPCompat.FOREVER = id ~= nil and id ~= (WOW_PROJECT_CLASSIC or 2) and id ~= (WOW_PROJECT_BURNING_CRUSADE_CLASSIC or 5)
		and id ~= (WOW_PROJECT_WRATH_CLASSIC or 11) and id ~= (WOW_PROJECT_CATACLYSM_CLASSIC or 14)
		and id ~= (WOW_PROJECT_MISTS_CLASSIC or 19)
end

-- Last-resort stub. If anything below this line throws, the rest of the file
-- never runs, and every caller that does SPCompat.SpellExists(id) would error
-- on a hot path. Defining it up front means a broken compat layer degrades to
-- "trust the name lookup" instead of thousands of errors a second.
if not SPCompat.SpellExists then
	function SPCompat.SpellExists(id) return GetSpellInfo and GetSpellInfo(id) ~= nil end
end

-- ---------------------------------------------------------------------------
-- 1. Polyfills (inert wherever the classic globals still exist)
-- ---------------------------------------------------------------------------
if not GetSpellInfo and C_Spell and C_Spell.GetSpellInfo then
	-- C_Spell.GetSpellInfo builds a NEW table on every call; the classic global
	-- it stands in for returned plain values and cost nothing. The addon calls
	-- GetSpellInfo(id) from its 10 Hz loops (every totem and flyout button, the
	-- cooldown model's name lookup, Ready Reminders), which on this client came to
	-- about 100 KB of garbage per second (measured with /spperf: progressBars
	-- 8 KB per call). A spell ID's info never changes, so it is kept: one table
	-- per distinct ID for the session instead of one per call.
	-- Only numeric IDs are kept. A NAME lookup answers "is this in my spellbook
	-- right now", which changes with training and respecs, and the addon uses it
	-- as exactly that test. A nil answer is never kept either (spell data can
	-- arrive late while the UI loads).
	local infoByID = {}
	function GetSpellInfo(spell)
		-- the classic global answers nil for nil; C_Spell.GetSpellInfo throws on it
		if spell == nil then return nil end
		local isID = type(spell) == "number"
		if isID then
			local c = infoByID[spell]
			if c then return c[1], "", c[2], c[3], c[4], c[5], c[6] end
		end
		local s = C_Spell.GetSpellInfo(spell)
		if not s then return nil end
		if isID then infoByID[spell] = { s.name, s.iconID, s.castTime, s.minRange, s.maxRange, s.spellID } end
		-- classic order: name, rank, icon, castTime, minRange, maxRange, spellID
		return s.name, "", s.iconID, s.castTime, s.minRange, s.maxRange, s.spellID
	end
end

if not GetSpellTexture and C_Spell and C_Spell.GetSpellTexture then
	function GetSpellTexture(spell)
		return C_Spell.GetSpellTexture(spell)
	end
end

if not GetSpellCooldown and C_Spell and C_Spell.GetSpellCooldown then
	-- C_Spell.GetSpellCooldown also builds a new table per call, and the loops ask
	-- ten times a second per spell. A cooldown's (start, duration) pair does not
	-- change between the client's own change notices, so the answer is kept until
	-- the next SPELL_UPDATE_COOLDOWN (or charges / spellbook / combat edge), with
	-- two safety nets: nothing is kept longer than five seconds, and a run that has
	-- ended by the clock is read again at once. Measured with /spperf: the two
	-- 10 Hz loops were at 1 KB per call from this alone.
	-- An answer with nothing in it that can run out is kept until that notice, past
	-- the five seconds: not on cooldown (start 0, duration 0), or on hold (isEnabled
	-- false: Nature's Swiftness until its buff is used reads start = now, duration
	-- 0). Either changes only with a SPELL_UPDATE_COOLDOWN, which empties the cache,
	-- so an idle spell is read once, not again every five seconds (it was the whole
	-- of Ready Reminders' idle garbage).
	-- In combat the numbers are secret values: they are kept and handed on like
	-- any other value, never compared or added here.
	local cdCache, cdStamp = {}, {}
	local CD_TTL = 5.0
	local function cooldownTable(spell)
		if spell == nil then return nil end
		local now = GetTime()
		local c = cdCache[spell]
		if c then
			local st, du, enabled = c.startTime, c.duration, c.isEnabled
			local plain = not (issecretvalue and (issecretvalue(st) or issecretvalue(du) or issecretvalue(enabled)))
			if plain and ((st == 0 and du == 0) or enabled == false) then return c end
		end
		if c ~= nil and (now - cdStamp[spell]) < CD_TTL then
			if c == false then return nil end
			local st, du = c.startTime, c.duration
			local secret = issecretvalue and (issecretvalue(st) or issecretvalue(du))
			if secret or type(st) ~= "number" or type(du) ~= "number" or st <= 0 or (st + du) > now then
				return c
			end
			-- ran out by the clock: fall through and read the new state
		end
		c = C_Spell.GetSpellCooldown(spell)
		cdCache[spell], cdStamp[spell] = c or false, now
		return c
	end
	SPCompat = SPCompat or {}
	SPCompat.CooldownTable = cooldownTable
	-- A read made now, kept for the readers after it. Ready Reminders reads the
	-- never-secret flags while it handles SPELL_UPDATE_COOLDOWN (where isOnGCD can be
	-- trusted); its next pass then finds this table instead of reading again.
	function SPCompat.CooldownTableNow(spell)
		if spell == nil then return nil end
		local c = C_Spell.GetSpellCooldown(spell)
		cdCache[spell], cdStamp[spell] = c or false, GetTime()
		return c
	end
	-- The game's own answer to "is this spell on a real cooldown" (longer than the
	-- global one), for the cooldown displays. isActive and isEnabled are never
	-- secret. isOnGCD is only right in a read made while SPELL_UPDATE_COOLDOWN is
	-- handled, so it is kept per spell from such a read (how = "event") until the
	-- next event read of that spell. A spell's own cooldown starts only with an event
	-- for it (its ID, or none = all), and the displays read each of their spells at
	-- those; what turns a spell active between them is the global cooldown. Seen
	-- inactive, a spell keeps "the global cooldown" for anything that starts without
	-- its own event. Readable numbers (out of combat) answer by themselves.
	-- Returns true (cooling), false (ready or on hold) or false, "gcd" (active, but
	-- only the global cooldown), or nil (unknown: the caller decides). how: nil = the
	-- kept table, "now" = a fresh read, "event" = a fresh read while the event is
	-- handled (one per spell per event). Fresh reads go into the cache, so the passes
	-- after them read nothing new.
	local gcdLatch, readSerial, cdSerial = {}, {}, 0
	local cdEventHooks = {}
	local function plainBool(v)
		if issecretvalue and issecretvalue(v) then return false end
		return type(v) == "boolean"
	end
	function SPCompat.CooldownRunning(spell, how)
		if spell == nil then return nil end
		local c, atEvent
		if how == "event" and readSerial[spell] ~= cdSerial then
			c = C_Spell.GetSpellCooldown(spell)
			cdCache[spell], cdStamp[spell] = c or false, GetTime()
			readSerial[spell], atEvent = cdSerial, true
		elseif how == "now" then
			c = SPCompat.CooldownTableNow(spell)
		else
			c = cooldownTable(spell)   -- (or read at this event already, for another button)
		end
		if type(c) ~= "table" then return nil end
		local active, enabled = c.isActive, c.isEnabled
		if not (plainBool(active) and plainBool(enabled)) then return nil end
		if not (active and enabled) then
			gcdLatch[spell] = true   -- nothing of its own runs
			return false
		end
		if atEvent then
			local g = c.isOnGCD
			if plainBool(g) then gcdLatch[spell] = g else gcdLatch[spell] = nil end
		end
		local st, du = c.startTime, c.duration
		if not (issecretvalue and (issecretvalue(st) or issecretvalue(du))) and type(du) == "number" then
			-- readable: the numbers say it, as they always did
			local cooling = du > 1.5
			gcdLatch[spell] = not cooling
			if cooling then return true end
			return false, "gcd"
		end
		local g = gcdLatch[spell]
		if g == nil then return nil end
		if g then return false, "gcd" end
		return true
	end
	-- Your own cast of a spell may start its own cooldown, and only the displays read at
	-- that SPELL_UPDATE_COOLDOWN would learn it: a totem's closed flyout and the Totem
	-- Rows' copies are not read there, so a totem cast from them kept "only the global
	-- cooldown" (seen inactive before) and showed no cooldown in a fight (interslice,
	-- 3.0.9.2). So a cast forgets what was kept for that spell, every rank (until it is
	-- read again the displays take the estimate from the cast, the shadow model), and the
	-- next SPELL_UPDATE_COOLDOWN reads it, whichever display is on screen.
	local castRead = {}
	function SPCompat.CooldownCastSeen(spell)
		if spell == nil or (issecretvalue and issecretvalue(spell)) then return end
		gcdLatch[spell], castRead[spell] = nil, true
		local name = GetSpellInfo(spell)
		if not name then return end
		for k in pairs(gcdLatch) do
			if GetSpellInfo(k) == name then gcdLatch[k], castRead[k] = nil, true end
		end
	end
	-- The spell the SPELL_UPDATE_COOLDOWN being handled names (nil = all cooldowns),
	-- and its base spell; for the hooks below.
	function SPCompat.CooldownEventSpell() return SPCompat._cdEventID, SPCompat._cdEventBase end
	-- Run on SPELL_UPDATE_COOLDOWN right after the cache is emptied, so their reads
	-- are the ones the passes after them find.
	function SPCompat.OnCooldownEvent(fn) cdEventHooks[#cdEventHooks + 1] = fn end
	do
		local f = CreateFrame("Frame")
		for _, ev in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
			pcall(f.RegisterEvent, f, ev)
		end
		local function plainID(v)
			if issecretvalue and issecretvalue(v) then return nil end
			if type(v) == "number" then return v end
			return nil
		end
		f:SetScript("OnEvent", function(_, event, spellID, baseSpellID)
			wipe(cdCache)
			if event == "SPELL_UPDATE_COOLDOWN" then
				cdSerial = cdSerial + 1
				-- a hidden or missing spell ID: all cooldowns
				local id = plainID(spellID)
				SPCompat._cdEventID, SPCompat._cdEventBase = id, id and plainID(baseSpellID)
				for spell in pairs(castRead) do   -- (your own casts since the last one: see CooldownCastSeen)
					castRead[spell] = nil
					SPCompat.CooldownRunning(spell, "event")
				end
				local report = geterrorhandler and geterrorhandler()   -- an error is reported, the others still run
				for i = 1, #cdEventHooks do
					if report then xpcall(cdEventHooks[i], report) else pcall(cdEventHooks[i]) end
				end
				SPCompat._cdEventID, SPCompat._cdEventBase = nil, nil
			elseif event == "PLAYER_ENTERING_WORLD" then
				wipe(gcdLatch); wipe(readSerial)   -- after a loading screen: nothing known
			end
		end)
	end

	function GetSpellCooldown(spell)
		local c = cooldownTable(spell)
		if not c then return 0, 0, 0 end
		-- classic order: start, duration, enabled (number), modRate
		return c.startTime, c.duration, c.isEnabled and 1 or 0, c.modRate
	end
end

do
	local function auraToClassic(a)
		if not a then return nil end
		-- classic order: name, icon, count, debuffType, duration, expirationTime,
		-- source, isStealable, nameplateShowPersonal, spellId, ...
		return a.name, a.icon, a.applications, a.dispelName, a.duration,
			a.expirationTime, a.sourceUnit, a.isStealable, a.nameplateShowPersonal,
			a.spellId, a.canApplyAura, a.isBossAura, a.isFromPlayerOrPlayerPet,
			a.nameplateShowAll, a.timeMod
	end
	if not UnitBuff and C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
		function UnitBuff(unit, index, filter)
			return auraToClassic(C_UnitAuras.GetBuffDataByIndex(unit, index, filter))
		end
	end
	if not UnitDebuff and C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex then
		function UnitDebuff(unit, index, filter)
			return auraToClassic(C_UnitAuras.GetDebuffDataByIndex(unit, index, filter))
		end
	end
	if not UnitAura and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
		function UnitAura(unit, index, filter)
			return auraToClassic(C_UnitAuras.GetAuraDataByIndex(unit, index, filter))
		end
	end

	-- ShamanPower's own buff reads. On Forever the game has no UnitBuff: the global
	-- name belongs to whichever addon defines it (the ones above only when nobody
	-- had), and another addon's may work differently. 2026-09-30 a player's
	-- readable Lightning Shield came back nil through the global, so the cooldown
	-- bar never saw the shield. ShamanPower's code reads through these instead; on
	-- Anniversary they are the game's own functions, exactly as before.
	local A = C_UnitAuras
	if SPCompat.FOREVER and A and A.GetBuffDataByIndex and A.GetDebuffDataByIndex and A.GetAuraDataByIndex then
		SPCompat.UnitBuff = function(unit, index, filter) return auraToClassic(A.GetBuffDataByIndex(unit, index, filter)) end
		SPCompat.UnitDebuff = function(unit, index, filter) return auraToClassic(A.GetDebuffDataByIndex(unit, index, filter)) end
		SPCompat.UnitAura = function(unit, index, filter) return auraToClassic(A.GetAuraDataByIndex(unit, index, filter)) end
	else
		SPCompat.UnitBuff, SPCompat.UnitDebuff, SPCompat.UnitAura = UnitBuff, UnitDebuff, UnitAura
	end
end

-- ---------------------------------------------------------------------------
-- Weapon imbues.
--
-- MEASURED on Forever beta 1.60.1.69913 with Rockbiter applied:
--   GetWeaponEnchantInfo()                        -> [1]=false [5]=false [9]=false
--   C_PaperDollInfo.GetTemporaryEnchantmentInfo(16) -> nothing
--   C_Item.GetWeaponEnchantInfo(0)                -> a LIST:
--        [1] = { hasEnchant = false, enchantID = 0, ... }
--        [2] = { hasEnchant = true,  enchantID = 29, timeLeft = 3542889,
--                charges = 0, enchantIconID = 136086, enchantType = 3 }
--
-- This client allows MORE THAN ONE enchant per weapon, so the read returns a
-- list. The legacy global only ever describes the first entry, which was empty,
-- so it reported "no enchant" while the imbue sat in the second. That is why
-- the cooldown bar imbue icon stayed grey with Rockbiter clearly active.
--
-- Blizzard's own buff frame uses the list form
-- (Blizzard_BuffFrame/BuffFrame.lua:749-756, iterating Enum.WeaponSlot and
-- testing enchant.hasEnchant), so that is the supported read.
--
-- Slot ids come from Enum.WeaponSlot (MainHand = 0, OffHand = 1, Ranged = 2),
-- NOT the old INVSLOT numbers 16/17.
--
-- Exposed as SPCompat.GetWeaponEnchantInfo rather than overwriting the global:
-- taking over a Blizzard global is what caused the party-frame taint error
-- earlier today, and there is no reason to repeat it.
-- ---------------------------------------------------------------------------
do
	local useList = (SPCompat.FOREVER)
		and C_Item and C_Item.GetWeaponEnchantInfo and Enum and Enum.WeaponSlot

	-- The list read builds fresh tables for both hands on every call. The cooldown
	-- bar's imbue button asked five times a second, which alone was ~16 KB/s of
	-- idle garbage (measured 2026-09-22). So: read once, keep the EXPIRY instead of
	-- the remaining time, and re-read only when an event says the enchants
	-- changed (or every REFRESH seconds as insurance).
	local REFRESH = 5
	local cache = { main = { has = false }, off = { has = false }, at = -REFRESH }
	local secret = issecretvalue or function() return false end

	-- (Endorian, 11-11) a weapon can hold an oil or a stone AND an imbue at once, and the list can
	-- have the oil first: the bar then showed the oil's time, and its unknown enchant as Windfury.
	-- The shaman imbue is the answer wherever it sits; with none, the first enchant, as before.
	local function readHand(slotID, t)
		t.has, t.expiresAt, t.charges, t.id = false, nil, nil, nil
		if slotID == nil then return end
		local ok, list = pcall(C_Item.GetWeaponEnchantInfo, slotID)
		if not ok or type(list) ~= "table" then return end
		local imbues = ShamanPower and ShamanPower.EnchantIDToImbue
		local pick
		for _, e in pairs(list) do
			if type(e) == "table" and e.hasEnchant == true then
				local id = e.enchantID
				if imbues and type(id) == "number" and not secret(id) and imbues[id] then pick = e break end
				pick = pick or e
			end
		end
		if not pick then return end
		t.has, t.charges, t.id = true, pick.charges, pick.enchantID
		-- timeLeft is milliseconds, same unit the classic tuple used
		if type(pick.timeLeft) == "number" and not secret(pick.timeLeft) then
			t.expiresAt = GetTime() * 1000 + pick.timeLeft
		end
	end

	local function refresh()
		cache.at = GetTime()
		readHand(Enum.WeaponSlot.MainHand, cache.main)
		readHand(Enum.WeaponSlot.OffHand, cache.off)
	end

	-- One hand's answer. An enchant past its cached expiry is reported gone until a
	-- read shows it renewed; the cache itself keeps it, so the next read still happens.
	local function hand(t)
		if not t.has then return false end
		if not t.expiresAt then return true, nil, t.charges, t.id end
		local ms = t.expiresAt - GetTime() * 1000
		if ms <= 0 then return false end
		return true, ms, t.charges, t.id
	end
	-- a cached enchant whose expiry has passed: gone, or renewed without an event
	-- (a totem's enchant); only a read can tell
	local function ranOut(t)
		return t.has and t.expiresAt and t.expiresAt <= GetTime() * 1000
	end

	function SPCompat.GetWeaponEnchantInfo()
		if useList then
			local m, o = cache.main, cache.off
			local age = GetTime() - cache.at
			-- re-read on the insurance clock, or at once (at most 4 times a second)
			-- when a cached enchant has run out; between those reads a finished
			-- enchant reads as gone (hand), never as still there
			if age >= REFRESH or (age >= 0.25 and (ranOut(m) or ranOut(o))) then refresh() end
			local mh, mLeft, mCharges, mID = hand(m)
			local oh, oLeft, oCharges, oID = hand(o)
			return mh, mLeft, mCharges, mID, oh, oLeft, oCharges, oID
		end
		if _G.GetWeaponEnchantInfo then return _G.GetWeaponEnchantInfo() end
		return false
	end

	if useList then
		local f = CreateFrame("Frame")
		pcall(f.RegisterEvent, f, "WEAPON_ENCHANT_CHANGED")
		f:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
		f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		f:RegisterEvent("PLAYER_ENTERING_WORLD")
		f:SetScript("OnEvent", function() cache.at = -REFRESH end)   -- the next read re-reads
		SPCompat._imbueEvents = f   -- /spperf stress measures it (registered below, with StressRegister)
	end
end

if not BOOKTYPE_SPELL then BOOKTYPE_SPELL = "spell" end
if not GetSpellBookItemName and C_SpellBook and C_SpellBook.GetSpellBookItemName then
	function GetSpellBookItemName(index, bookType)
		local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
		return C_SpellBook.GetSpellBookItemName(index, bank)
	end
end

-- IsSpellKnown / IsPlayerSpell / FindSpellBookSlotBySpellID only exist on the
-- Mainline line behind the loadDeprecationFallbacks CVar, so they can be nil.
-- The addon calls all three bare in core paths (learned-element checks, shield
-- detection, raid cooldown setup), where a nil would throw rather than return
-- false. These mirror Blizzard's own deprecated shims so behaviour matches the
-- client when the fallbacks are loaded.
do
	local function spellBank(isPet)
		local E = Enum and Enum.SpellBookSpellBank
		if not E then return isPet and 1 or 0 end
		return isPet and E.Pet or E.Player
	end

	if not IsPlayerSpell and C_SpellBook and C_SpellBook.IsSpellKnown then
		function IsPlayerSpell(spellID)
			return C_SpellBook.IsSpellKnown(spellID, spellBank(false))
		end
	end

	if not IsSpellKnown and C_SpellBook and C_SpellBook.IsSpellInSpellBook then
		function IsSpellKnown(spellID, isPet)
			return C_SpellBook.IsSpellInSpellBook(spellID, spellBank(isPet), false)
		end
	end

	if not IsSpellKnownOrOverridesKnown and C_SpellBook and C_SpellBook.IsSpellInSpellBook then
		function IsSpellKnownOrOverridesKnown(spellID, isPet)
			return C_SpellBook.IsSpellInSpellBook(spellID, spellBank(isPet), true)
		end
	end

	if not FindSpellBookSlotBySpellID and C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell then
		function FindSpellBookSlotBySpellID(spell, includeHidden)
			return (C_SpellBook.FindSpellBookSlotForSpell(spell, includeHidden and true or false))
		end
	end
end

if not GetAddOnMetadata and C_AddOns and C_AddOns.GetAddOnMetadata then
	GetAddOnMetadata = C_AddOns.GetAddOnMetadata
end
if not IsAddOnLoaded and C_AddOns and C_AddOns.IsAddOnLoaded then
	IsAddOnLoaded = C_AddOns.IsAddOnLoaded
end

if not GetItemInfo and C_Item and C_Item.GetItemInfo then
	GetItemInfo = C_Item.GetItemInfo
end
if not GetItemCount and C_Item and C_Item.GetItemCount then
	GetItemCount = C_Item.GetItemCount
end

-- IDs are stable across client languages; names returned by the game are not.
-- Keep English labels and saved keys separate from spellbook/aura identity.
do
	local function plain(value)
		return not (issecretvalue and issecretvalue(value))
	end
	local spellNames, knownIDs, auraFamilies, totemMatches, spellDataHooks = {}, {}, {}, {}, {}
	-- Both client builds translate higher Mana Spring ranks differently in ptBR.
	-- Keep this verified cast family separate from aura-effect spell families.
	local manaSpringRanks = { 5675, 10495, 10496, 10497 }
	local castFamilies = { [5675] = manaSpringRanks, [10495] = manaSpringRanks,
		[10496] = manaSpringRanks, [10497] = manaSpringRanks }
	if not SPCompat.FOREVER then
		manaSpringRanks[#manaSpringRanks + 1] = 25570
		castFamilies[25570] = manaSpringRanks
		-- esMX (TBC Anniversary) names Nature Resistance's rank 4 differently from ranks
		-- 1-3, so a cast by the first rank's name gave rank 3 (checked against every client
		-- language's game data, 2026-10-04). Only a language whose ranks differ uses this.
		local natureResRanks = { 10595, 10600, 10601, 25574 }
		for _, id in ipairs(natureResRanks) do castFamilies[id] = natureResRanks end
	end
	local totemCastNames, rankCastTexts = {}, {}
	SPCompat.SpellDataGeneration = 0
	function SPCompat.OnSpellDataChanged(callback)
		spellDataHooks[#spellDataHooks + 1] = callback
	end
	function SPCompat.InvalidateSpellData()
		for id in pairs(spellNames) do spellNames[id] = nil end
		for id in pairs(knownIDs) do knownIDs[id] = nil end
		for id in pairs(totemCastNames) do totemCastNames[id] = nil end
		for id in pairs(rankCastTexts) do rankCastTexts[id] = nil end
		SPCompat.SpellDataGeneration = SPCompat.SpellDataGeneration + 1
		for i = 1, #spellDataHooks do spellDataHooks[i]() end
	end
	-- This must also run on Anniversary, where the cooldown polyfill above is
	-- not installed. No spell data is read until a consumer actually needs it.
	if CreateFrame then
		local frame = CreateFrame("Frame")
		frame:RegisterEvent("SPELLS_CHANGED")
		frame:SetScript("OnEvent", SPCompat.InvalidateSpellData)
	end
	function SPCompat.SpellName(id, fallback)
		if not plain(id) or (type(id) ~= "number" and type(id) ~= "string") then return fallback end
		local name = spellNames[id]
		if name == nil then
			name = GetSpellInfo and GetSpellInfo(id)
			if not plain(name) or type(name) ~= "string" or name == "" then name = false end
			spellNames[id] = name -- misses are stable until the spellbook changes too
		end
		if name then return name end
		return fallback
	end
	-- Renamed on WoW: Forever by the November 2 notes: Elemental Mastery is Lightning Mastery,
	-- Totemic Projection is Totemic Call. Their labels are the game's own name, so they follow the
	-- game whether or not the rename has reached it yet; the new name when the game has none.
	local RENAMED = { [16166] = "Lightning Mastery", [437009] = "Totemic Call" }
	function SPCompat.SpellLabel(id, fallback)
		if plain(id) and RENAMED[id] then return SPCompat.SpellName(id, SPCompat.FOREVER and RENAMED[id] or fallback) end
		-- Preserve the existing short English captions; use game names elsewhere.
		local locale = GetLocale and GetLocale()
		if locale == "enUS" or locale == "enGB" or not locale then return fallback or SPCompat.SpellName(id) end
		return SPCompat.SpellName(id, fallback)
	end
	-- Every rank of every shaman spell a player can learn, by spell ID, read from each client's own game
	-- data (its SkillLineAbility, Spell and SpellEffect tables: Anniversary 2.5.6.69795, WoW: Forever
	-- 1.60.1.70205, read 2026-10-04). The two clients do not share one list: Forever stops at the level 60
	-- ranks and has spells of its own, so each client reads only its own. Only spells with more than one
	-- rank are listed; any other spell is its own single ID.
	local rankFamily = {}
	do
		local RANKS
		if SPCompat.FOREVER then
			RANKS = {
				{ 20608, 21169 },   -- Reincarnation: its passive and the resurrection it gives (both clients list both)
			{ 5730, 6390, 6391, 6392, 10427, 10428 },   -- Stoneclaw Totem
			{ 8071, 8154, 8155, 10406, 10407, 10408 },   -- Stoneskin Totem
			{ 8075, 8160, 8161, 10442, 25361 },   -- Strength of Earth Totem
			{ 8227, 8249, 10526, 16387 },   -- Flametongue Totem
			{ 8181, 10478, 10479 },   -- Frost Resistance Totem
			{ 8190, 10585, 10586, 10587 },   -- Magma Totem
			{ 3599, 6363, 6364, 6365, 10437, 10438 },   -- Searing Totem
			{ 8184, 10537, 10538 },   -- Fire Resistance Totem
			{ 5394, 6375, 6377, 10462, 10463 },   -- Healing Stream Totem
			{ 5675, 10495, 10496, 10497 },   -- Mana Spring Totem
			{ 16190, 17354, 17359, 1325256 },   -- Mana Tide Totem (rank 4 at 58 since the 10-15 patch; rank 2 moved to 38)
			{ 8835, 10627, 25359 },   -- Grace of Air Totem
			{ 10595, 10600, 10601 },   -- Nature Resistance Totem
			{ 8512, 10613, 10614 },   -- Windfury Totem
			{ 15107, 15111, 15112 },   -- Windwall Totem
			{ 2008, 20609, 20610, 20776, 20777 },   -- Ancestral Spirit
			{ 1064, 10622, 10623 },   -- Chain Heal
			{ 421, 930, 2860, 10605 },   -- Chain Lightning
			{ 8042, 8044, 8045, 8046, 10412, 10413, 10414 },   -- Earth Shock
			{ 16259, 16295 },   -- Enhancing Totems
			{ 408341, 408342, 408343, 408344, 408345 },   -- Fire Nova
			{ 8050, 8052, 8053, 10447, 10448, 29228 },   -- Flame Shock
			{ 8024, 8027, 8030, 16339, 16341, 16342 },   -- Flametongue Weapon
			{ 8056, 8058, 10472, 10473 },   -- Frost Shock
			{ 8033, 8038, 10456, 16355, 16356 },   -- Frostbrand Weapon
			{ 29189, 29191 },   -- Healing Grace
			{ 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 },   -- Healing Wave
			{ 29192, 29193 },   -- Improved Weapon Totems
			{ 8004, 8008, 8010, 10466, 10467, 10468 },   -- Lesser Healing Wave
			{ 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 },   -- Lightning Bolt
			{ 16579, 16580, 16581, 16582 },   -- Lightning Mastery
			{ 324, 325, 905, 945, 8134, 10431, 10432 },   -- Lightning Shield
			{ 16180, 16196, 16198 },   -- Nature's Guidance
			{ 370, 8012 },   -- Purge
			{ 408521, 1239242, 1239243 },   -- Riptide
			{ 8017, 8018, 8019, 10399, 16314, 16315, 16316 },   -- Rockbiter Weapon
			{ 16253, 16298, 16299, 16300, 16301 },   -- Shield Specialization
			{ 29082, 29084, 29086, 29087, 29088 },   -- Weapon Mastery
			{ 8232, 8235, 10486, 16362 },   -- Windfury Weapon
			}
		else
			RANKS = {
				{ 20608, 21169 },   -- Reincarnation: its passive and the resurrection it gives (both clients list both)
			{ 5730, 6390, 6391, 6392, 10427, 10428, 25525 },   -- Stoneclaw Totem
			{ 8071, 8154, 8155, 10406, 10407, 10408, 25508, 25509 },   -- Stoneskin Totem
			{ 8075, 8160, 8161, 10442, 25361, 25528 },   -- Strength of Earth Totem
			{ 1535, 8498, 8499, 11314, 11315, 25546, 25547 },   -- Fire Nova Totem
			{ 8227, 8249, 10526, 16387, 25557 },   -- Flametongue Totem
			{ 8181, 10478, 10479, 25560 },   -- Frost Resistance Totem
			{ 8190, 10585, 10586, 10587, 25552 },   -- Magma Totem
			{ 3599, 6363, 6364, 6365, 10437, 10438, 25533 },   -- Searing Totem
			{ 8184, 10537, 10538, 25563 },   -- Fire Resistance Totem
			{ 5394, 6375, 6377, 10462, 10463, 25567 },   -- Healing Stream Totem
			{ 5675, 10495, 10496, 10497, 25570 },   -- Mana Spring Totem
			{ 8835, 10627, 25359 },   -- Grace of Air Totem
			{ 10595, 10600, 10601, 25574 },   -- Nature Resistance Totem
			{ 8512, 10613, 10614, 25585, 25587 },   -- Windfury Totem
			{ 15107, 15111, 15112, 25577 },   -- Windwall Totem
			{ 16177, 16236, 16237 },   -- Ancestral Fortitude
			{ 16176, 16235, 16240 },   -- Ancestral Healing
			{ 17485, 17486, 17487, 17488, 17489 },   -- Ancestral Knowledge
			{ 2008, 20609, 20610, 20776, 20777 },   -- Ancestral Spirit
			{ 16254, 16271, 16272, 16273, 16274 },   -- Anticipation
			{ 16038, 16160, 16161 },   -- Call of Flame
			{ 16041, 16117, 16118, 16119, 16120 },   -- Call of Thunder
			{ 1064, 10622, 10623, 25422, 25423 },   -- Chain Heal
			{ 421, 930, 2860, 10605, 25439, 25442 },   -- Chain Lightning
			{ 16035, 16105, 16106, 16107, 16108 },   -- Concussion
			{ 16039, 16109, 16110, 16111, 16112 },   -- Convection
			{ 30816, 30818, 30819 },   -- Dual Wield Specialization
			{ 974, 32593, 32594 },   -- Earth Shield
			{ 8042, 8044, 8045, 8046, 10412, 10413, 10414, 25454 },   -- Earth Shock
			{ 16043, 16130 },   -- Earth's Grasp
			{ 30160, 29179, 29180 },   -- Elemental Devastation: Talent 1645; lower IDs 29177/29178 are triggered buffs
			{ 30672, 30673, 30674 },   -- Elemental Precision
			{ 30669, 30670, 30671 },   -- Elemental Shields
			{ 28996, 28997, 28998 },   -- Elemental Warding
			{ 16266, 29079, 29080 },   -- Elemental Weapons
			{ 16259, 16295 },   -- Enhancing Totems
			{ 29062, 29064, 29065 },   -- Eye of the Storm
			{ 8050, 8052, 8053, 10447, 10448, 29228, 25457 },   -- Flame Shock
			{ 8024, 8027, 8030, 16339, 16341, 16342, 25489 },   -- Flametongue Weapon
			{ 16256, 16281, 16282, 16283, 16284 },   -- Flurry
			{ 30864, 30865, 30866 },   -- Focused Mind
			{ 8056, 8058, 10472, 10473, 25464 },   -- Frost Shock
			{ 8033, 8038, 10456, 16355, 16356, 25500 },   -- Frostbrand Weapon
			{ 16258, 16293 },   -- Guardian Totems
			{ 16181, 16230, 16232, 16233, 16234 },   -- Healing Focus
			{ 29187, 29189, 29191 },   -- Healing Grace
			{ 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357, 25391, 25396 },   -- Healing Wave
			{ 29206, 29205, 29202 },   -- Healing Way
			{ 30872, 30873 },   -- Improved Chain Heal
			{ 16086, 16544 },   -- Improved Fire Totems
			{ 16262, 16287 },   -- Improved Ghost Wolf
			{ 16182, 16226, 16227, 16228, 16229 },   -- Improved Healing Wave
			{ 16261, 16290, 16291 },   -- Improved Lightning Shield
			{ 16184, 16209 },   -- Improved Reincarnation
			{ 29192, 29193 },   -- Improved Weapon Totems
			{ 8004, 8008, 8010, 10466, 10467, 10468, 25420 },   -- Lesser Healing Wave
			{ 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208, 25448, 25449 },   -- Lightning Bolt
			{ 16578, 16579, 16580, 16581, 16582 },   -- Lightning Mastery
			{ 30675, 30678, 30679, 30680, 30681 },   -- Lightning Overload
			{ 324, 325, 905, 945, 8134, 10431, 10432, 25469, 25472 },   -- Lightning Shield
			{ 30812, 30813, 30814 },   -- Mental Quickness
			{ 30867, 30868, 30869 },   -- Nature's Blessing
			{ 30881, 30883, 30884, 30885, 30886 },   -- Nature's Guardian
			{ 16180, 16196, 16198 },   -- Nature's Guidance
			{ 370, 8012 },   -- Purge
			{ 16178, 16210, 16211, 16212, 16213 },   -- Purification
			{ 16187, 16205, 16206, 16207, 16208 },   -- Restorative Totems
			{ 16040, 16113, 16114, 16115, 16116 },   -- Reverberation
			{ 8017, 8018, 8019, 10399, 16314, 16315, 16316, 25479, 25485 },   -- Rockbiter Weapon
			{ 16253, 16298, 16299, 16300, 16301 },   -- Shield Specialization
			{ 28999, 29000 },   -- Storm Reach
			{ 16255, 16302, 16303, 16304, 16305 },   -- Thundering Strikes
			{ 16179, 16214, 16215, 16216, 16217 },   -- Tidal Focus
			{ 16194, 16218, 16219, 16220, 16221 },   -- Tidal Mastery
			{ 16173, 16222, 16223, 16224, 16225 },   -- Totemic Focus
			{ 16252, 16306, 16307, 16308, 16309 },   -- Toughness
			{ 30802, 30808, 30809, 30810, 30811 },   -- Unleashed Rage: Talent 1689; IDs 30804..30807 are triggered buffs
			{ 30664, 30665, 30666, 30667, 30668 },   -- Unrelenting Storm
			{ 24398, 33736 },   -- Water Shield
			{ 29082, 29084, 29086, 29087, 29088 },   -- Weapon Mastery
			{ 8232, 8235, 10486, 16362, 25505 },   -- Windfury Weapon
			}
		end
		for _, ranks in ipairs(RANKS) do
			for i = 1, #ranks do rankFamily[ranks[i]] = ranks end
		end
	end
	-- every rank of a spell on this client, lowest first (nil: the spell has one rank)
	function SPCompat.SpellRanks(id)
		if not plain(id) or type(id) ~= "number" then return nil end
		return rankFamily[id]
	end
	local function knowsOneID(id)
		if not plain(id) or type(id) ~= "number" then return false end
		local ok, known
		if IsSpellKnown then
			ok, known = pcall(IsSpellKnown, id)
			if ok and plain(known) and known then return true end
		end
		if IsPlayerSpell then
			ok, known = pcall(IsPlayerSpell, id)
			if ok and plain(known) and known then return true end
		end
		return false
	end
	-- this exact spell ID (one rank) is known
	SPCompat.KnowsExactSpellID = knowsOneID
	-- Known = any rank of the spell is known, asked by spell ID only. Never by name: a name also matched
	-- other spells (Flametongue Totem through Flametongue Weapon, Nature Resistance Totem through the
	-- Tauren racial "Nature Resistance"), and Classic can know a higher rank without reporting rank 1.
	function SPCompat.KnowsSpellID(id)
		if not plain(id) or type(id) ~= "number" then return false end
		if knownIDs[id] ~= nil then return knownIDs[id] end
		local known = false
		local ranks = rankFamily[id]
		if ranks then
			for i = #ranks, 1, -1 do
				if knowsOneID(ranks[i]) then known = true; break end
			end
		else
			known = knowsOneID(id)
		end
		knownIDs[id] = known
		return known
	end
	-- The highest rank of a spell the player knows, by spell ID (this client's rank list): what a tooltip
	-- shows. A spell with one rank, or none known, is itself. (Tooltips were fed rank 1 and said so.)
	function SPCompat.HighestKnownRank(id)
		if not plain(id) or type(id) ~= "number" then return id end
		local ranks = rankFamily[id]
		if not ranks then return id end
		for i = #ranks, 1, -1 do
			if knowsOneID(ranks[i]) then return ranks[i] end
		end
		return id
	end
	local function auraFamily(ids)
		local family = auraFamilies[ids]
		if not family then
			family = { ids = {}, names = {}, nameSet = {}, generation = -1 }
			for _, id in ipairs(ids) do
				if plain(id) and type(id) == "number" then family.ids[id] = true end
			end
			auraFamilies[ids] = family
		end
		return family
	end
	local function namedAuraFamily(ids)
		local family = auraFamily(ids)
		if family.generation ~= SPCompat.SpellDataGeneration then
			family.name = nil
			for name in pairs(family.nameSet) do family.nameSet[name] = nil end
			for index = #family.names, 1, -1 do family.names[index] = nil end
			local locale = GetLocale and GetLocale()
			local english = not locale or locale == "enUS" or locale == "enGB"
			for _, id in ipairs(ids) do
				local name = SPCompat.SpellName(id)
				if name and not family.nameSet[name] then
					if not family.name then family.name = name end
					family.names[#family.names + 1], family.nameSet[name] = name, true
				end
				-- Translations can differ between ranks. English keeps its existing
				-- single-name lookup and spell API count.
				if english and name then break end
			end
			family.generation = SPCompat.SpellDataGeneration
		end
		return family
	end
	function SPCompat.AuraFamilyName(ids)
		if not plain(ids) then return nil end
		if type(ids) == "number" then return SPCompat.SpellName(ids) end
		if type(ids) ~= "table" then return nil end
		return namedAuraFamily(ids).name
	end
	function SPCompat.AuraFamilyNames(ids)
		if not plain(ids) or type(ids) ~= "table" then return nil end
		local family = namedAuraFamily(ids)
		return family.names, family.nameSet
	end
	function SPCompat.HasTotemCastAliases(id)
		if not plain(id) or type(id) ~= "number" or not castFamilies[id] then return false end
		local locale = GetLocale and GetLocale()
		if not locale or locale == "enUS" or locale == "enGB" then return false end
		return #namedAuraFamily(castFamilies[id]).names > 1
	end
	function SPCompat.TotemCastName(id, fallback)
		if not SPCompat.HasTotemCastAliases(id) then return SPCompat.SpellName(id, fallback) end
		local selected = totemCastNames[id]
		if selected == nil then
			selected = false
			local ranks = castFamilies[id]
			for index = #ranks, 1, -1 do
				local rank = ranks[index]
				if knowsOneID(rank) then
					selected = SPCompat.SpellName(rank) or false
					if selected then break end
				end
			end
			totemCastNames[id] = selected
		end
		if selected then return selected end
		return SPCompat.SpellName(id, fallback)
	end
	-- (3.0.9.17) A rank picked for a totem: Rank in its right-click menu on Totem Bar > Bar (a Discord ask,
	-- 11-19: Windfury and Searing Totem at rank 1 to save mana). ShamanPower sets SPCompat.TotemRankChoice
	-- (the totem's rank-1 spell ID -> the rank number picked; nil = Highest, as always). The rank cast is the
	-- one picked, or while it is not learned yet the closest lower one learned; picked at or above the highest
	-- rank you know, nothing changes. Returns that rank's spell ID and number, or nil (the highest).
	function SPCompat.TotemPickedRank(id)
		local choice = SPCompat.TotemRankChoice
		if not choice or not plain(id) or type(id) ~= "number" then return nil end
		local ranks = rankFamily[id]
		if not ranks then return nil end
		local want = choice(ranks[1])
		if type(want) ~= "number" or want < 1 then return nil end
		local top
		for i = #ranks, 1, -1 do
			if knowsOneID(ranks[i]) then top = i; break end
		end
		if not top or want >= top then return nil end
		for i = want, 1, -1 do
			if knowsOneID(ranks[i]) then return ranks[i], i end
		end
		-- none of the lower ranks reported: Classic may report only the highest rank you know
		return ranks[want], want
	end
	-- the text that casts one rank, as a macro's /cast takes it: "Searing Totem(Rank 1)", in the game's own words
	local getSubtext = rawget(_G, "GetSpellSubtext") or (C_Spell and C_Spell.GetSpellSubtext)
	local function rankCastText(rankID, number)
		local text = rankCastTexts[rankID]
		if text then return text end
		local name = SPCompat.SpellName(rankID)
		if not name then return nil end
		local sub
		if getSubtext then
			local ok, s = pcall(getSubtext, rankID)
			if ok and plain(s) and type(s) == "string" and s ~= "" then sub = s end
		end
		if not sub then
			local header = rawget(_G, "TRADESKILL_RANK_HEADER")
			local ok, s = pcall(string.format, type(header) == "string" and header or "Rank %d", number)
			sub = ok and s or ("Rank " .. number)
		end
		text = name .. "(" .. sub .. ")"
		rankCastTexts[rankID] = text
		return text
	end
	-- What a totem button, flyout, Drop All, macro or Quick Totem casts for a totem: its picked rank, else the
	-- name as before (the highest rank; TotemCastName where a language names its ranks apart). Casting only:
	-- what a totem is called on screen, and the keys found for it on your action bars, keep the plain name.
	function SPCompat.TotemCastSpell(id, fallback)
		local rankID, number = SPCompat.TotemPickedRank(id)
		if rankID then
			local text = rankCastText(rankID, number)
			if text then return text end
		end
		if SPCompat.HasTotemCastAliases(id) then return SPCompat.TotemCastName(id, fallback) end
		return SPCompat.SpellName(id, fallback)
	end
	-- the rank a totem's tooltip shows: the picked one, else the highest you know
	function SPCompat.TotemTooltipID(id)
		local rankID = SPCompat.TotemPickedRank(id)
		if rankID then return rankID end
		return SPCompat.HighestKnownRank(id)
	end
	-- (3.0.9.26, Vaxum) one fixed rank of a totem, whatever its Rank on the Totem Bar (a Totem Wheel spot's own
	-- Rank): that rank's spell ID, its number and the text that casts it; not learned yet, the closest lower rank you
	-- know, as a picked rank does. nil: the totem has one rank
	-- exact (a copy on the totem bar, Also Show in its Rank menu): that rank only, nil while it isn't learned (a
	-- copy casts the rank it is marked with, never another)
	function SPCompat.TotemRankCast(id, want, exact)
		if not plain(id) or type(id) ~= "number" or type(want) ~= "number" or want < 1 then return nil end
		local ranks = rankFamily[id]
		if not ranks then return nil end
		if exact then
			if not ranks[want] or not SPCompat.TotemRankKnown(id, want) then return nil end
			return ranks[want], want, rankCastText(ranks[want], want)
		end
		if want > #ranks then want = #ranks end
		local pick, n
		for i = want, 1, -1 do
			if knowsOneID(ranks[i]) then pick, n = ranks[i], i; break end
		end
		if not pick then pick, n = ranks[want], want end   -- (Classic may report only the highest rank you know)
		return pick, n, rankCastText(pick, n)
	end
	-- (3.0.9.26) that rank is learned: it, or a higher one (Classic may report only the highest rank you know).
	-- Kept with the known spells (under the rank's ID, negative), so the bar's updates ask the game once.
	function SPCompat.TotemRankKnown(id, rank)
		if not plain(id) or type(id) ~= "number" or type(rank) ~= "number" then return false end
		local ranks = rankFamily[id]
		local rankID = ranks and ranks[rank]
		if not rankID then return false end
		local cached = knownIDs[-rankID]
		if cached ~= nil then return cached end
		local known = false
		for i = #ranks, rank, -1 do
			if knowsOneID(ranks[i]) then known = true; break end
		end
		knownIDs[-rankID] = known
		return known
	end
	function SPCompat.AuraMatches(name, spellID, ids)
		if not plain(ids) then return false end
		local readableID = plain(spellID) and type(spellID) == "number"
		local readableName = plain(name) and type(name) == "string"
		if type(ids) == "number" then
			if readableID and spellID == ids then return true end
			return readableName and name == SPCompat.SpellName(ids) or false
		end
		if type(ids) ~= "table" then return false end
		if readableID and auraFamily(ids).ids[spellID] then return true end
		-- Cache every distinct translation once; some ranks have a different name.
		return readableName and namedAuraFamily(ids).nameSet[name] == true or false
	end
	local rankFormat, rankPattern
	local function rankMatch()
		local format = TRADESKILL_RANK_HEADER
		if type(format) ~= "string" then return nil end
		if format ~= rankFormat then
			rankFormat = format
			-- Escape the localized surrounding text, leaving the numeric slot.
			local before, after = format:match("^(.-)%%d(.*)$")
			if not before then before, after = format:match("^(.-)%%1%$d(.*)$") end
			if before then
				local function escape(s) return (s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")) end
				rankPattern = escape(before) .. "(%d+)" .. escape(after)
			else rankPattern = nil end
		end
		return rankPattern
	end
	function SPCompat.RankNumber(text)
		if not plain(text) or type(text) ~= "string" then return nil end
		local pattern = rankMatch()
		local rank = pattern and tonumber(text:match("^" .. pattern .. "$"))
		return rank or tonumber(text:match("(%d+)"))
	end
	function SPCompat.StripSpellRank(name)
		if not plain(name) or type(name) ~= "string" then return nil end
		local pattern = rankMatch()
		if pattern then name = name:gsub("%s*%(" .. pattern .. "%)$", ""):gsub("%s+" .. pattern .. "$", "") end
		-- Older/missing globals still have a numeric parenthesized rank suffix.
		return (name:gsub("%s*%([^%d%(%)]*%d+[^%d%(%)]*%)$", ""):gsub("%s+[IVX]+$", ""):gsub("%s+%d+$", ""))
	end
	function SPCompat.TotemNameMatches(name, spellID, fallback)
		if not plain(name) or type(name) ~= "string" or not plain(spellID) then return false end
		if not plain(fallback) or type(fallback) ~= "string" then fallback = nil end
		local key = spellID or false
		local cached = totemMatches[key]
		if not cached then cached = {}; totemMatches[key] = cached end
		if cached.generation ~= SPCompat.SpellDataGeneration or (not cached.resolved and cached.fallback ~= fallback) then
			local expected = SPCompat.SpellName(spellID)
			cached.resolved = expected ~= nil
			if not expected and fallback then
				expected = fallback
				if not expected:find("Totem", 1, true) then expected = expected .. " Totem" end
			end
			cached.expected = SPCompat.StripSpellRank(expected)
			if cached.expectedNames then
				for alias in pairs(cached.expectedNames) do cached.expectedNames[alias] = nil end
			end
			local locale = GetLocale and GetLocale()
			if castFamilies[spellID] and locale and locale ~= "enUS" and locale ~= "enGB" then
				cached.expectedNames = cached.expectedNames or {}
				local aliases = SPCompat.AuraFamilyNames(castFamilies[spellID])
				for index = 1, #aliases do
					cached.expectedNames[SPCompat.StripSpellRank(aliases[index])] = true
				end
			end
			cached.name, cached.generation, cached.fallback = nil, SPCompat.SpellDataGeneration, fallback
		end
		if not cached.expected then return false end
		if cached.name ~= name then
			local stripped = SPCompat.StripSpellRank(name)
			cached.name = name
			cached.matches = stripped == cached.expected
				or (cached.expectedNames and cached.expectedNames[stripped] == true) or false
		end
		return cached.matches
	end
end

-- Constants the classic FrameXML defines as globals and modern clients do not
-- (retail 12.1: MAX_*_MACROS gone - the macro code compared numbers against nil)
--
-- These MUST be written only when genuinely absent. `X = X or 4` is not a
-- conditional: Lua emits the SETGLOBAL either way, so it re-stores the same
-- value and the addon becomes the global's last writer. On a client with the
-- secrets regime armed that is a live grenade, because whoever last wrote a
-- global owns its taint and every function that READS it runs tainted.
--
-- MAX_PARTY_MEMBERS is the proven case: Blizzard sets it at
-- Blizzard_UnitFrame/Shared/PartyFrame.lua:1 and reads it back at :55 inside
-- PartyFrameMixin:InitializePartyMemberFrames. Taking it over meant that
-- function ran tainted, so when it reached UnitHealthMax("partypet1") on a
-- solo character and got a secret back, comparing it was blocked. One stray
-- assignment, four party frames that never finished initialising.
local function defaultGlobal(name, value)
	if rawget(_G, name) == nil then _G[name] = value end
end

-- (3.0.9.24, the owner: "make sure we use the real limits please") how many macros each list holds: the client's own
-- constants table first (WoW: Forever keeps them in Constants.MacroConsts: 120 account, 30 per character, not as
-- globals), then the globals, then the old Classic numbers. The old 18 sent new macros to General while a character
-- with 25 macros still had room.
do
	local consts = rawget(_G, "Constants")
	local mc = type(consts) == "table" and consts.MacroConsts or nil
	SPCompat.MAX_ACCOUNT_MACROS = (mc and mc.MAX_ACCOUNT_MACROS) or rawget(_G, "MAX_ACCOUNT_MACROS") or 120
	SPCompat.MAX_CHARACTER_MACROS = (mc and mc.MAX_CHARACTER_MACROS) or rawget(_G, "MAX_CHARACTER_MACROS") or 18
end
defaultGlobal("MAX_ACCOUNT_MACROS", SPCompat.MAX_ACCOUNT_MACROS)
defaultGlobal("MAX_CHARACTER_MACROS", SPCompat.MAX_CHARACTER_MACROS)
defaultGlobal("MAX_PARTY_MEMBERS", 4)
defaultGlobal("MAX_RAID_MEMBERS", 40)
defaultGlobal("LE_PARTY_CATEGORY_HOME", 1)
defaultGlobal("LE_PARTY_CATEGORY_INSTANCE", 2)

-- ---------------------------------------------------------------------------
-- 1b. Midnight "secret value" guards (retail 12.x, and Forever if it inherits
-- the combat restrictions). Observed on retail 12.1.0 in combat:
--   * GetTotemInfo returns SECRET booleans/numbers ("attempt to perform
--     boolean test on a secret boolean value")
--   * GetSpellCooldown start/duration are SECRET numbers
--   * C_UnitAuras.GetBuffDataByIndex THROWS "Auras cannot be accessed when
--     secret while tainted"
-- Addon code branches on all three, so the wrappers below turn secret data
-- into "nothing there" and raise SPCompat.combatDataSecret so modules that
-- alert on state changes (ExpiringAlerts) can stand down instead of firing
-- bogus "faded" alerts on the first pull. Every wrapper is a no-op on clients
-- without issecretvalue (the classic family today).
-- ---------------------------------------------------------------------------
SPCompat = SPCompat or {}
SPCompat.BUILD = "2026-09-19a"   -- bump when the diag tooling changes so a paste shows whether /reload happened

-- ---------------------------------------------------------------------------
-- Does a spell exist for this player, on this client?
--
-- GetSpellInfo returning a name is NOT that answer, and it is wrong in both
-- directions on the Forever line:
--
--   * Resolves but is unobtainable. Earth Shield 974 has a SpellName row but
--     no trainer entry and no talent node, so nothing can ever learn it.
--   * Real but does not resolve. That build ships ~540 encrypted SpellName
--     rows; Elemental Mastery 16166 is a live Elemental capstone whose name
--     comes back nil. Treating that as "absent" silently drops the spell.
--
-- So: consult the two hand-checked lists first (derived from the client's own
-- SkillLineAbility/Trait tables, which Lua cannot read), then the name, then
-- the spellbook by ID. The spellbook step needs no name at all, which is the
-- point: it is the only check that survives an encrypted string.
--
-- On the Classic line every real spell resolves by name, both lists are empty
-- there, and the second step always answers, so this returns exactly what a
-- bare GetSpellInfo check returns today.
-- ---------------------------------------------------------------------------
local UNOBTAINABLE = {}   -- has a name, but nothing can learn it
local REAL_UNNAMED = {}   -- no readable name, but genuinely castable

if SPCompat.FOREVER then
	-- Earth Shield: 974 has no SkillLineAbility row at all; 408514 has one but
	-- AcquireMethod 3 with no TraitDefinition and no Talent row, i.e. granted by
	-- nothing. (Water Shield 408510 is also AcquireMethod 3 but DOES have a
	-- TraitDefinition row, which is why it is real and these are not.)
	UNOBTAINABLE[974] = true
	UNOBTAINABLE[32593] = true
	UNOBTAINABLE[32594] = true
	UNOBTAINABLE[408514] = true

	-- Elemental Mastery 16166: back since the 10-15 patch (build 70425) as Elemental's
	-- 31-point talent (before that nothing granted it, and it sat on this list). Its name
	-- resolves in that build; the by-ID spellbook check below covers it either way.

	-- Tranquil Air Totem 25908: gone from WoW: Forever. Build 70425 still lists it under
	-- SkillLine 374, but with AcquireMethod 3 and no trait definition, i.e. granted by
	-- nothing (Earth Shield 408514's signature above), and its name stays encrypted.
	-- Hidden here: cycles and flyouts skip Air index 4, and saved assignments keep it.
	UNOBTAINABLE[25908] = true

	-- Lava Burst: taken out of WoW: Forever by the November 2 notes (Call of Thunder took its
	-- talent spot). Its rows may stay in the data, so every rank is hidden here: Ready Reminders,
	-- the trainer and the setup tour leave it out on their own.
	for _, id in ipairs({ 408490, 1238299, 1238300, 1326047 }) do UNOBTAINABLE[id] = true end
end

SPCompat.spellDenyList = UNOBTAINABLE
SPCompat.spellAllowList = REAL_UNNAMED

-- Cached because option `hidden` callbacks run on every settings redraw.
-- Wiped on SPELLS_CHANGED: the spellbook is empty while addons load, so any
-- answer worked out at load time would be answering before the data exists.
local spellExistsCache = {}

function SPCompat.SpellExists(id)
	if type(id) ~= "number" then return false end
	local hit = spellExistsCache[id]
	if hit ~= nil then return hit end

	local found
	if UNOBTAINABLE[id] then
		found = false
	elseif REAL_UNNAMED[id] then
		found = true
	elseif GetSpellInfo(id) then
		found = true
	else
		-- No readable name. Ask the spellbook by ID, which ignores strings.
		found = false
		if IsPlayerSpell and IsPlayerSpell(id) then found = true end
		if not found and IsSpellKnown and IsSpellKnown(id) then found = true end
	end

	spellExistsCache[id] = found
	return found
end

-- WoW: Forever: a talent's rank in your tree, by the spell the talent grants. The trait
-- tables' node IDs can move between builds; the spell ID does not, so a node is looked
-- up by the spell its definition names (a seed per spell from build 70425 is tried first
-- and checked). Cached per spell until the talents or the spellbook change. Anniversary:
-- nil (talents are plain known spells there, SPCompat.KnowsSpellID).
local talentNodeBySpell = {}   -- [spellID] = node ID, or false: not in the tree
local talentRankCache = {}     -- [spellID] = rank, or false: none
local TALENT_NODE_SEED = { [16038] = 104770, [1223031] = 104742, [16166] = 104758 }   -- Call of Flame, Improved Stormstrike, Elemental Mastery
local function secretValue(v) return issecretvalue and issecretvalue(v) or false end
local function TalentNodeSpell(cfg, nodeID)   -- the spell a node's active (else first) entry grants, and the node info
	local T = C_Traits
	local ok, info = pcall(T.GetNodeInfo, cfg, nodeID)
	if not ok or type(info) ~= "table" then return nil, nil end
	local entryID = (type(info.activeEntry) == "table" and info.activeEntry.entryID)
		or (type(info.entryIDs) == "table" and info.entryIDs[1]) or nil
	if secretValue(entryID) or type(entryID) ~= "number" then return nil, info end
	local ok2, entry = pcall(T.GetEntryInfo, cfg, entryID)
	local defID = ok2 and type(entry) == "table" and entry.definitionID or nil
	if secretValue(defID) or type(defID) ~= "number" then return nil, info end
	local ok3, def = pcall(T.GetDefinitionInfo, defID)
	local sid = ok3 and type(def) == "table" and def.spellID or nil
	if secretValue(sid) or type(sid) ~= "number" then return nil, info end
	return sid, info
end
function SPCompat.TalentRankBySpellID(spellID)
	if not SPCompat.FOREVER or type(spellID) ~= "number" then return nil end
	local hit = talentRankCache[spellID]
	if hit ~= nil then return hit or nil end
	local CT, T = C_ClassTalents, C_Traits
	if not (CT and CT.GetActiveConfigID and T and T.GetNodeInfo and T.GetEntryInfo and T.GetDefinitionInfo) then return nil end
	local ok, cfg = pcall(CT.GetActiveConfigID)
	if not ok or secretValue(cfg) or type(cfg) ~= "number" then return nil end   -- (not cached: the config can come later)
	local node = talentNodeBySpell[spellID]
	if node == nil then
		node = TALENT_NODE_SEED[spellID] or false
		if node and TalentNodeSpell(cfg, node) ~= spellID then node = false end   -- the seed moved: look it up
		if not node and T.GetTreeNodes and T.GetConfigInfo then
			local okc, cinfo = pcall(T.GetConfigInfo, cfg)
			local trees = okc and type(cinfo) == "table" and type(cinfo.treeIDs) == "table" and cinfo.treeIDs or {}
			for _, treeID in ipairs(trees) do
				local okn, nodes = pcall(T.GetTreeNodes, treeID)
				for _, n in ipairs(okn and type(nodes) == "table" and nodes or {}) do
					if TalentNodeSpell(cfg, n) == spellID then node = n; break end
				end
				if node then break end
			end
		end
		talentNodeBySpell[spellID] = node
	end
	local rank
	if node then
		local sid, info = TalentNodeSpell(cfg, node)
		if sid == spellID and info then
			rank = info.activeRank
			if secretValue(rank) or type(rank) ~= "number" then rank = info.ranksPurchased end
			if secretValue(rank) or type(rank) ~= "number" then rank = nil end
		end
	end
	talentRankCache[spellID] = rank or false
	return rank
end

function SPCompat.WipeSpellExistsCache()
	spellExistsCache = {}
	talentNodeBySpell, talentRankCache = {}, {}
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("SPELLS_CHANGED")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	pcall(f.RegisterEvent, f, "TRAIT_CONFIG_UPDATED")   -- (WoW: Forever: a talent changed)
	pcall(f.RegisterEvent, f, "PLAYER_TALENT_UPDATE")
	f:SetScript("OnEvent", SPCompat.WipeSpellExistsCache)
end

-- Kept as its own name because it gates a whole module, not one spell.
-- Derived from the deny list so there is a single source of truth.
SPCompat.earthShieldExists = not UNOBTAINABLE[408514]

-- Raid Cooldowns gates. The Forever line has no Bloodlust / Heroism
-- (2825 / 32182) and no Drums of Battle (35476): none of the three has a
-- SpellName row in 1.60.1 (checked against SpellName.db2), so only Mana Tide
-- calling is left there. Every other client answers true. Functions rather
-- than constants because SpellExists caches and is wiped once the spellbook
-- arrives.
function SPCompat.HasBloodlust()
	return SPCompat.SpellExists(2825) or SPCompat.SpellExists(32182)
end

function SPCompat.HasDrums()
	return SPCompat.SpellExists(35476)
end

-- "Bloodlust / Heroism, Mana Tide and Drums of Battle" for descriptions, with
-- the ones this client lacks left out. blName overrides the Bloodlust word
-- (a faction-specific name, say); conj is the final joiner ("and" by default).
function SPCompat.RaidCooldownNames(blName, conj)
	local parts = {}
	if SPCompat.HasBloodlust() then parts[#parts + 1] = blName or "Bloodlust / Heroism" end
	parts[#parts + 1] = "Mana Tide"
	if SPCompat.HasDrums() then parts[#parts + 1] = "Drums of Battle" end
	if #parts == 1 then return parts[1] end
	return table.concat(parts, ", ", 1, #parts - 1) .. " " .. (conj or "and") .. " " .. parts[#parts]
end

-- ---------------------------------------------------------------------------
-- Can this client compile secure handler snippets at all?
--
-- On Forever beta 1.60.1.69913 it cannot. Blizzard's RestrictedExecution.lua:22
-- does `local loadstring_untainted = loadstring_untainted`, and on this client
-- that capture yields nil, so every snippet body dies at its line 79 with
-- "attempt to call a nil value" on first use. It surfaces as a Lua error on
-- every mouseover of a button carrying an _onenter / _onleave snippet.
--
-- WHY it is nil is NOT known, and an earlier explanation in this comment was
-- wrong. Measured 2026-09-18: that Blizzard file is BYTE-IDENTICAL to retail's
-- (md5 18034e9c6a08c7d435ce2fafbf5e5bae) and the addon's TOC differs only by
-- adding `camelot` to AllowLoadGameType. The same ShamanPower snippets compile
-- on retail and give working in-combat flyouts there. `loadstring_untainted`
-- reads nil from chat on BOTH clients, so it is withdrawn from _G after load
-- either way and that test cannot tell them apart. The difference is engine
-- side, below anything readable from Lua.
--
-- An addon cannot repair an upvalue captured inside Blizzard's chunk, so the
-- only option is the plain-script fallback. Probe rather than hardcode a client
-- check: the moment it starts working, the secure path returns with no patch.
--
-- SecureHandlerExecute runs the same compile path synchronously, so a pcall
-- around a trivial body is a safe, complete test.
-- ---------------------------------------------------------------------------
local snippetsWork, snippetProbeErr

-- Manual override, persisted per session only: "on" forces the secure snippet
-- path regardless of what the probe thinks, "off" forces the fallback, nil
-- probes. The probe has been wrong before, and this client's snippets compile
-- on retail from a byte-identical Blizzard file, so the probe answering "no"
-- is not proof. /spflyout secure flips it without a code change.
-- PROVEN 2026-09-18, both directions, on build 1.60.1.69913:
--   * Blizzard's RestrictedExecution.lua here is BYTE-IDENTICAL to retail's
--     (md5 18034e9c6a08c7d435ce2fafbf5e5bae, and the addon's TOC differs only
--     by adding `camelot` to AllowLoadGameType), and the same ShamanPower
--     snippets compile and give working in-combat flyouts on retail.
--   * Forcing the secure path on here still throws "attempt to call a nil
--     value" at RestrictedExecution.lua:79 on the first mouseover, in and out
--     of combat. Its line 22 captured `loadstring_untainted` as nil.
-- So the Lua is the same and the engine is not providing that function to this
-- client. An addon cannot repair an upvalue captured inside Blizzard's chunk,
-- which is why the fallback exists at all.
-- 2026-09-26, build 1.60.1.70009: fixed on Forever. A snippet compiles and runs
-- (SecureHandlerExecute sets its marker attribute) although loadstring_untainted
-- still reads nil, so Blizzard no longer needs that global; the probe now decides.
-- /spflyout secure forces the secure path for the flyouts built after it (a
-- /reload builds them from the probe again).
SPCompat.snippetOverride = nil   -- probe decides; "on"/"off" via /spflyout

function SPCompat.SecureSnippetsWork()
	if SPCompat.snippetOverride == "on" then return true end
	if SPCompat.snippetOverride == "off" then return false end
	if snippetsWork ~= nil then return snippetsWork end
	-- The probe writes an attribute on a protected frame, which combat blocks
	-- for its own reasons. Answer "no" for now but do NOT cache it, so a reload
	-- mid-fight cannot bake in a false negative for the rest of the session.
	if InCombatLockdown and InCombatLockdown() then return false end
	if type(SecureHandlerExecute) ~= "function" or type(CreateFrame) ~= "function" then
		snippetsWork, snippetProbeErr = false, "SecureHandlerExecute missing"
		return false
	end
	-- Build 1.60.1.70009 (measured 2026-09-26): snippets run on Forever again
	-- while `loadstring_untainted` still reads nil there, so that global is no
	-- signal on any client (it reads nil on retail too, see above). The probe
	-- below decides everywhere. On a client where snippets are broken it fails
	-- once at load, and an error display that keeps the error handler for itself
	-- (BugSack) may show that one error; the marker check still gives the verdict.
	local okF, probe = pcall(CreateFrame, "Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	if not okF or not probe then
		snippetsWork, snippetProbeErr = false, "could not create a probe frame"
		return false
	end
	-- must be EXPLICITLY protected or SecureHandlerExecute refuses regardless
	local okP, _, explicit = pcall(probe.IsProtected, probe)
	if not okP or not explicit then
		snippetsWork, snippetProbeErr = false, "probe frame is not explicitly protected"
		return false
	end
	-- SecureHandlerExecute does NOT run the body inline. It ends with
	--     LOCAL_API_Frame:SetAttribute("_apiframe", frame)
	--     LOCAL_API_Frame:SetAttribute("_execute", body)
	-- so the compile happens inside an OnAttributeChanged handler that C
	-- invokes. An error in a script handler is reported to the error handler
	-- and does NOT propagate back out through the C call, so pcall here returns
	-- TRUE even when the snippet failed to compile. Relying on it made this
	-- probe answer "snippets work" every time.
	--
	-- Detect it the only way that actually observes the failure: install a
	-- recording error handler for the duration of the call. On Anniversary the
	-- marker attribute is corroboration, not the verdict, because a handle method
	-- could be restricted for unrelated reasons. On the Mainline family it is part
	-- of the verdict (see below).
	local failed, firstErr = false, nil
	local prev = geterrorhandler and geterrorhandler()
	if seterrorhandler then
		pcall(seterrorhandler, function(msg)
			failed = true
			firstErr = firstErr or tostring(msg)
		end)
	end

	pcall(probe.SetAttribute, probe, "spSnippetProbe", nil)
	local ok = pcall(SecureHandlerExecute, probe, "self:SetAttribute('spSnippetProbe', 1)")
	if seterrorhandler and prev then pcall(seterrorhandler, prev) end

	local okMark, marked = pcall(probe.GetAttribute, probe, "spSnippetProbe")
	SPCompat.snippetProbeMarked = okMark and marked or nil

	-- Mainline family: the marker must be set too. With an error display that
	-- keeps the error handler for itself, a failed compile never reaches our
	-- recording handler. Anniversary keeps its old verdict, unmeasured there.
	local markerOk = SPCompat.snippetProbeMarked or not SPCompat.FOREVER
	snippetsWork = (ok and not failed and markerOk) and true or false
	snippetProbeErr = (not snippetsWork) and (firstErr or "probe call refused") or nil
	return snippetsWork
end

function SPCompat.SecureSnippetError() return snippetProbeErr end
SPCompat.combatDataSecret = false
SPCompat.secretHits = { totem = 0, cooldown = 0, aura = 0 }
SPCompat.rawGetTotemInfo = GetTotemInfo   -- unwrapped, for the in-combat probes
-- Guarded versions of natives Blizzard's own UI calls (GetTotemInfo, GetSpellCooldown)
-- are exposed HERE and aliased by our files; the globals are never replaced,
-- because secure Blizzard code calling into addon code becomes tainted and
-- then cannot read its own secret values (BuffFrame errors in combat).
SPCompat.GetTotemInfo = GetTotemInfo
SPCompat.GetSpellCooldown = GetSpellCooldown
-- Character names. On WoW: Forever (regional unique names) a character is "First Surname",
-- and UnitName returns the two parts separately (name, surname) where other clients return
-- (name, realm); Blizzard's own NameUtil (Camelot) joins them with a space. Addon message
-- senders and the roster carry the whole "First Surname", so every name ShamanPower keys on
-- is built the same way, or the player shows up twice ("Srumar" and "Srumar Bagels") and
-- calls meant for them are not recognised. The second return is dropped there: on Forever
-- it is never a realm. Secret names pass through untouched. Other clients: unchanged.
local function regionalNames() return RegionalUniqueNamesEnabled ~= nil and RegionalUniqueNamesEnabled() end
function SPCompat.UnitName(unit)
	local name, second = UnitName(unit)
	if not regionalNames() then return name, second end
	if issecretvalue and (issecretvalue(name) or issecretvalue(second)) then return name, nil end
	if type(name) == "string" and type(second) == "string" and second ~= "" and not name:find(" ", 1, true) then
		return name .. " " .. second, nil
	end
	return name, nil
end
-- the roster's name, built the same way from the raidN unit
function SPCompat.GetRaidRosterInfo(index)
	if not regionalNames() then return GetRaidRosterInfo(index) end
	local name, rank, subgroup, level, class, fileName, zone, online, isDead, role, isML, combatRole = GetRaidRosterInfo(index)
	local full = SPCompat.UnitName("raid" .. index)
	if not (issecretvalue and issecretvalue(full)) and type(full) == "string" and full ~= "" then name = full end
	return name, rank, subgroup, level, class, fileName, zone, online, isDead, role, isML, combatRole
end
if not issecretvalue then
	function issecretvalue() return false end
end

-- Can this UNIT_AURA payload be read? Since WoW: Forever build 70170 (2026-10-01) its
-- fields can be secret in combat (isFullUpdate a secret boolean, the instance lists
-- secret tables), and testing one is a Lua error. false = treat it as a full update
-- (read the auras again), as a missing payload always was.
function SPCompat.AuraInfoReadable(info)
	if type(info) ~= "table" or issecretvalue(info) then return false end
	return not (issecretvalue(info.isFullUpdate) or issecretvalue(info.addedAuras)
		or issecretvalue(info.updatedAuraInstanceIDs) or issecretvalue(info.removedAuraInstanceIDs))
end

-- Probe helpers as globals so they survive /reload (the beta checklist and
-- /spdiag combat use them):
--   SPS(v)         true if v is a secret value (false wherever secrets don't exist)
--   SPV(v)         printable form; "<secret>" instead of touching a secret
--   SPC(name, ...) C_Secrets[name](...) or nil when the namespace/function is absent
--   SPR()          restriction state 0..5 (Combat Encounter M+ PvP Map Chat) as one string
--   SPK()          chat/addon-message lockdown flag (nil = API absent)
function SPS(v) return issecretvalue(v) and true or false end
function SPV(v) if SPS(v) then return "<secret>" end return tostring(v) end
function SPC(name, ...)
	local f = C_Secrets and C_Secrets[name]
	if not f then return nil end
	local ok, r = pcall(f, ...)
	if ok then return r end
	return "err"
end
function SPR()
	local R = C_RestrictedActions
	if not (R and R.IsAddOnRestrictionActive) then return "n/a" end
	local t = {}
	for i = 0, 5 do
		local ok, v = pcall(R.IsAddOnRestrictionActive, i)
		t[#t + 1] = i .. ":" .. (ok and SPV(v) or "err")
	end
	return table.concat(t, " ")
end
function SPK()
	local c = C_ChatInfo
	if c and c.InChatMessagingLockdown then
		local ok, v = pcall(c.InChatMessagingLockdown)
		return ok and v or nil
	end
	return nil
end

-- Called once the chat lockdown has lifted, so what was refused in it can be sent.
-- Checked 0.5 s and 2.5 s after any restriction lifts (ADDON_RESTRICTION_STATE_CHANGED,
-- Inactive; the forced cvars too) and 2.5 s after combat, since the lockdown may end
-- with an encounter rather than with its own Chat restriction. Only the secrets
-- regime checks; a callback with nothing to send does nothing.
local chatUnlockCallbacks = {}
function SPCompat.OnChatUnlocked(fn) chatUnlockCallbacks[#chatUnlockCallbacks + 1] = fn end
local function chatUnlocked()
	if SPK() == true then return end   -- locked again already
	for _, fn in ipairs(chatUnlockCallbacks) do pcall(fn) end
end

-- Install the guards only where the secret regime is real. Every current
-- Classic client exports issecretvalue/C_Secrets too (always false there), so
-- presence proves nothing - test BEHAVIOR: UnitHealth("player") is secret on
-- a restricted client even out of combat, and HasSecretRestrictions() is the
-- capability flag where it exists.
local function secretsRegimeActive()
	if type(rawget(_G, "issecretvalue")) ~= "function" then return false end
	local ok, v = pcall(issecretvalue, UnitHealth("player"))
	if ok and v == true then return true end
	if C_Secrets and C_Secrets.HasSecretRestrictions then
		local ok2, v2 = pcall(C_Secrets.HasSecretRestrictions)
		if ok2 and v2 == true then return true end
	end
	return false
end
SPCompat.secretsRegime = secretsRegimeActive()
if SPCompat.secretsRegime then
	local function hit(kind)
		SPCompat.combatDataSecret = true
		SPCompat.secretHits[kind] = SPCompat.secretHits[kind] + 1
	end

	if GetTotemInfo then
		local origGetTotemInfo = GetTotemInfo
		SPCompat.GetTotemInfo = function(slot)
			-- retail adds a 7th return: the spell ID of the totem in the slot
			local have, name, start, dur, icon, modRate, spellID = origGetTotemInfo(slot)
			if issecretvalue(have) or issecretvalue(name) or issecretvalue(start) or issecretvalue(dur) or issecretvalue(spellID) then
				hit("totem")
				return false, "", 0, 0, nil, 1, nil
			end
			return have, name, start, dur, icon, modRate, spellID
		end
	end

	-- Sanctioned pre-checks (no call, no throw) where the client offers them.
	local function aurasSecretNow()
		local f = C_Secrets and C_Secrets.ShouldAurasBeSecret
		if not f then return false end
		local ok, v = pcall(f)
		return ok and v == true
	end
	local function cooldownsSecretNow()
		local f = C_Secrets and C_Secrets.ShouldCooldownsBeSecret
		if not f then return false end
		local ok, v = pcall(f)
		return ok and v == true
	end
	local function anyRestrictionActive()
		local R = C_RestrictedActions
		if not (R and R.IsAddOnRestrictionActive) then return InCombatLockdown() end
		for i = 0, 3 do  -- Combat, Encounter, ChallengeMode, PvPMatch
			local ok, v = pcall(R.IsAddOnRestrictionActive, i)
			if ok and v == true then return true end
		end
		return false
	end
	SPCompat.AnyRestrictionActive = anyRestrictionActive

	-- Shadow cooldown model: cooldown numbers go secret in combat, but the
	-- player's own casts never do. A cast stamps the start time; the cooldown
	-- length is learned the first time it is seen readable (login, out of
	-- combat). While secret, a stamped spell whose never-secret isActive flag
	-- is still true reports (castTime, learnedDuration) - plain numbers, so the
	-- existing display code draws exactly what it draws out of combat.
	-- Keyed by spell NAME so ranks and table IDs meet.
	local shadowCD = {}
	SPCompat.shadowCooldowns = shadowCD
	local function cdKey(spell)
		if type(spell) == "number" then
			local name = GetSpellInfo and GetSpellInfo(spell)
			return name or spell
		end
		return spell
	end
	-- A cooldown's length is normally learned the first time it is seen readable,
	-- which left one hole: a spell whose first use of the session happens IN
	-- combat has no learned length, so the model answered "no cooldown" and the
	-- button looked ready for the whole 30 seconds (Stoneclaw Totem, measured).
	-- GetSpellBaseCooldown is spell data, not state: it returns plain numbers in
	-- and out of combat (measured: 30000, 1000 for 5730 both ways), so it fills
	-- that hole for any spell and rank with no table to maintain. It ignores
	-- talent reductions, so it is only a stand-in: a readable observation
	-- replaces it, and the never-secret isActive flag ends the display early if
	-- the real cooldown is shorter.
	local function baseDuration(id)
		if type(id) ~= "number" or not GetSpellBaseCooldown then return nil end
		local ok, ms = pcall(GetSpellBaseCooldown, id)
		if not ok or type(ms) ~= "number" or issecretvalue(ms) then return nil end
		if ms <= 2500 then return nil end   -- global cooldown only: not a real cooldown
		return ms / 1000
	end

	-- Earth, Flame and Frost Shock share one cooldown: casting one locks the other
	-- two just as long, but only the one cast has an event to stamp it, so the
	-- other two read "ready" in combat. By name, so every rank meets; the names
	-- are resolved once, on the first cast (spell data is loaded by then).
	local SHOCK_IDS = { 8042, 8050, 8056 }
	local shockNames   -- nil = not resolved yet, false = this client has no shock trio
	local function shockSiblings()
		if shockNames == nil then
			local set, list = {}, {}
			for _, id in ipairs(SHOCK_IDS) do
				local name = GetSpellInfo and GetSpellInfo(id)
				if name then set[name] = true; list[#list + 1] = name end
			end
			shockNames = (#list >= 2) and { set = set, list = list } or false
		end
		return shockNames or nil
	end

	function SPCompat.ShadowCooldownCast(spellID)
		if SPCompat.CooldownCastSeen then SPCompat.CooldownCastSeen(spellID) end   -- (the flags: read it at the next cooldown event)
		local key = cdKey(spellID)
		if not key then return end
		local e = shadowCD[key] or {}
		local now = GetTime()
		e.start, e.id = now, spellID
		if not e.duration then
			e.duration = baseDuration(spellID)
			e.seeded = e.duration and true or nil
		end
		shadowCD[key] = e
		local shocks = e.duration and shockSiblings()
		if shocks and shocks.set[key] then
			for _, other in ipairs(shocks.list) do
				if other ~= key then
					local s = shadowCD[other] or {}
					s.start = now
					if not s.duration then s.duration, s.seeded = e.duration, e.seeded end
					shadowCD[other] = s
				end
			end
		end
	end
	if GetSpellCooldown then
		local origGetSpellCooldown = GetSpellCooldown
		SPCompat.GetSpellCooldown = function(spell)
			local start, dur, enabled, modRate = origGetSpellCooldown(spell)
			if not (issecretvalue(start) or issecretvalue(dur)) then
				-- readable: learn/refresh the model from the truth
				local key = cdKey(spell)
				if key then
					if start and dur and start > 0 and dur > 2.5 then   -- > GCD: a real cooldown, not the global one
						local e = shadowCD[key] or {}
						e.start, e.duration = start, dur
						e.seeded = nil   -- the real, talent-adjusted length now
						shadowCD[key] = e
					elseif shadowCD[key] and (not dur or dur == 0) then
						shadowCD[key].start = nil   -- keep the learned length, forget the run
					end
				end
				return start, dur, enabled, modRate
			end
			hit("cooldown")
			local key = cdKey(spell)
			local e = key and shadowCD[key]
			if e and e.start and e.duration then
				local remaining = (e.start + e.duration) - GetTime()
				if remaining > 0 then
					-- confirm with the never-secret flag (a reset cooldown reads inactive)
					local active = true
					local id = e.id or (type(spell) == "number" and spell)
					if id and C_Spell and C_Spell.GetSpellCooldown then
						-- the kept table when there is one: a second fresh read per call is a second table
						local okc, cd = pcall(SPCompat.CooldownTable or C_Spell.GetSpellCooldown, id)
						if okc and type(cd) == "table" and cd.isActive == false then active = false end
					end
					if active then return e.start, e.duration, 1, 1 end
				end
			end
			return 0, 0, 1, 1
		end
	end

	-- Aura reads: the API throws rather than returning secrets. First failure
	-- in a combat marks auras blocked; further reads short-circuit until the
	-- player leaves combat, so the 40-slot scan loops stay cheap.
	local auraBlocked = false
	local function guarded(orig)
		return function(unit, index, filter)
			if aurasSecretNow() or (auraBlocked and anyRestrictionActive()) then
				if not auraBlocked then hit("aura") end
				auraBlocked = true
				return nil
			end
			local ok, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 = pcall(orig, unit, index, filter)
			if not ok then
				auraBlocked = true
				hit("aura")
				return nil
			end
			if issecretvalue(a1) then
				hit("aura")
				return nil
			end
			return a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12
		end
	end
	local function guardAura(name)
		if _G[name] then _G[name] = guarded(_G[name]) end
		-- ShamanPower's own reader (see the aura reads near the top): the same guard
		if SPCompat[name] then SPCompat[name] = guarded(SPCompat[name]) end
	end
	guardAura("UnitBuff")
	guardAura("UnitDebuff")
	guardAura("UnitAura")

	-- True while an empty aura read means "not allowed to look" rather than
	-- "nothing there". Anything that infers from a buff's absence (the totem
	-- range check) must switch to another source while this holds.
	function SPCompat.AurasUnreadable()
		return aurasSecretNow() or (auraBlocked and anyRestrictionActive())
	end

	local unrestrictedCallbacks = {}
	function SPCompat.OnUnrestricted(fn) unrestrictedCallbacks[#unrestrictedCallbacks + 1] = fn end
	local wasRestricted = false
	local function clearIfUnrestricted()
		if anyRestrictionActive() then
			wasRestricted = true
			return
		end
		auraBlocked = false
		SPCompat.combatDataSecret = false
		-- restrictions clear ~2 s after PLAYER_REGEN_ENABLED, and the state may
		-- still read active while the change event is dispatched; callers retry.
		-- State served from shadow models is re-read from the real API once.
		if wasRestricted then
			wasRestricted = false
			if SPCompat.Trace then SPCompat.Trace("UNRESTRICTED -> re-reading shadowed state (%d callbacks)", #unrestrictedCallbacks) end
			for _, fn in ipairs(unrestrictedCallbacks) do pcall(fn) end
		end
	end
	SPCompat.ClearIfUnrestricted = clearIfUnrestricted
	-- the totem/cooldown/aura guards observe restrictions too: remember it
	local origHit = hit
	hit = function(kind) wasRestricted = true; origHit(kind) end
	local regen = CreateFrame("Frame")
	regen:RegisterEvent("PLAYER_REGEN_ENABLED")
	pcall(regen.RegisterEvent, regen, "ADDON_RESTRICTION_STATE_CHANGED")   -- fires for the forced-cvar rehearsal too
	regen:SetScript("OnEvent", function(_, event, rtype, state)
		-- ADDON_RESTRICTION_STATE_CHANGED is dispatched BEFORE a restriction becomes
		-- active (state = Activating) and after one is deactivated (Inactive), and the
		-- client's docs say IsAddOnRestrictionActive always answers false during that
		-- dispatch. So the payload, not a query, decides: a restriction starting is
		-- remembered and nothing is cleared (asking would have said "all clear" at the
		-- very start of a fight and re-read the shadow models from an API about to go
		-- secret). A deactivation is not checked during its own dispatch either: the
		-- query would answer "none active" even with another restriction still on (a
		-- second forced cvar, the encounter while still in combat) and clear the secret
		-- flags too early. Only the deferred checks below can tell.
		if event == "ADDON_RESTRICTION_STATE_CHANGED" then
			if state ~= nil and state ~= 0 then
				wasRestricted = true
				return
			end
			C_Timer.After(0.5, chatUnlocked)
		else
			clearIfUnrestricted()
		end
		C_Timer.After(0.3, clearIfUnrestricted)
		C_Timer.After(2.5, clearIfUnrestricted)
		-- the lockdown can still read on at 0.5 s and then end out of combat (an M+
		-- run, a PvP match) with no event after it: look once more, as above
		C_Timer.After(2.5, chatUnlocked)
	end)
end

if not GetUnitName then
	function GetUnitName(unit, showServer)
		local name, realm = UnitName(unit)
		if showServer and realm and realm ~= "" then return name .. "-" .. realm end
		return name
	end
end

-- ---------------------------------------------------------------------------
-- 2. Error collector (/sperrors) - installs immediately so later files'
--    load-time errors are caught too
-- ---------------------------------------------------------------------------
local pending = {}          -- errors seen before the SavedVariable is loaded
local errlog = nil          -- becomes ShamanPowerErrorLog.errors after login

local function record(store, msg, explicitStack)
	local key = tostring(msg):match("^[^\n]*") or "?"
	local e = store[key]
	if e then
		e.count = e.count + 1
		e.last = date and date("%H:%M:%S") or ""
	else
		-- bounded: the log lives in a SavedVariable and only /sperrors clear empties it
		if (store.__n or 0) >= 200 then return end
		store[key] = {
			count = 1,
			first = date and date("%Y-%m-%d %H:%M:%S") or "",
			stack = explicitStack or (debugstack and debugstack(3, 8, 0)) or "",
		}
		store.__n = (store.__n or 0) + 1
	end
end

-- If BugGrabber (BugSack's engine, and anything using it) is present it OWNS
-- the error handler and neutralizes other seterrorhandler calls, so we take
-- its official callback instead and skip our own recorder to avoid double
-- counting. On the beta there is no BugGrabber, so our seterrorhandler is the
-- collector. usingBugGrabber flips true once its callback is wired.
local usingBugGrabber = false
local orig = geterrorhandler and geterrorhandler()
if seterrorhandler then
	seterrorhandler(function(msg)
		if not usingBugGrabber then pcall(record, errlog or pending, msg) end
		if orig then return orig(msg) end
	end)
end

-- A blocked or forbidden action does NOT raise a Lua error, so the handler
-- above never sees it. All the player gets is "Interface action failed because
-- of an AddOn", with no clue which call it was. These two events carry the
-- addon and the exact function name, so record them like errors and let
-- /sperrors answer the question directly.
do
	local blocked = CreateFrame("Frame")
	blocked:RegisterEvent("ADDON_ACTION_BLOCKED")
	blocked:RegisterEvent("ADDON_ACTION_FORBIDDEN")
	blocked:SetScript("OnEvent", function(_, event, addon, func)
		addon = tostring(addon or "?")
		func = tostring(func or "?")
		-- other addons' blocks are noise in our log
		if not addon:find("ShamanPower", 1, true) then return end
		local label = string.format("[%s] %s tried to call %s()",
			event == "ADDON_ACTION_FORBIDDEN" and "FORBIDDEN" or "BLOCKED", addon, func)
		pcall(record, errlog or pending, label, (debugstack and debugstack(2, 12, 0)) or "")
	end)
end

local function hookBugGrabber()
	local bg = _G.BugGrabber
	if not bg or not bg.RegisterCallback then return false end
	local ok = pcall(function()
		bg.RegisterCallback({}, "BugGrabber_BugGrabbed", function(_, err)
			pcall(record, errlog or pending, err and (err.message or err.stack) or "?", err and err.stack)
		end)
	end)
	return ok
end

local ef = CreateFrame("Frame")
ef:RegisterEvent("ADDON_LOADED")
ef:RegisterEvent("PLAYER_LOGIN")
ef:SetScript("OnEvent", function(self, event, addon)
	if event == "ADDON_LOADED" and addon == "ShamanPower" then
		-- Persistence probe. ShamanPowerErrorLog is a RAW SavedVariable, nothing
		-- to do with AceDB, so this separates "the client is not loading saved
		-- variables" from "our database layer is resetting the profile".
		-- bootCount only goes up if the previous session's table came back.
		SPCompat.svBefore = (ShamanPowerErrorLog ~= nil) and "table" or "nil"
		SPCompat.svBootWas = ShamanPowerErrorLog and ShamanPowerErrorLog.bootCount or nil
		SPCompat.svLastSession = ShamanPowerErrorLog and ShamanPowerErrorLog.session or nil

		ShamanPowerErrorLog = ShamanPowerErrorLog or {}
		ShamanPowerErrorLog.errors = ShamanPowerErrorLog.errors or {}
		ShamanPowerErrorLog.bootCount = (ShamanPowerErrorLog.bootCount or 0) + 1
		SPCompat.svBootNow = ShamanPowerErrorLog.bootCount
		-- keep the PREVIOUS session stamp visible next boot
		ShamanPowerErrorLog.prevSession = ShamanPowerErrorLog.session
		ShamanPowerErrorLog.session = date and date("%Y-%m-%d %H:%M:%S") or ""
		errlog = ShamanPowerErrorLog.errors
		for k, v in pairs(pending) do
			if k ~= "__n" then errlog[k] = errlog[k] or v end
		end
		pending = {}
	elseif event == "PLAYER_LOGIN" then
		usingBugGrabber = hookBugGrabber()   -- prefer BugGrabber where it exists
	end
end)

-- ---------------------------------------------------------------------------
-- Copyable output window (chat can't be copied from) - shared by /spdiag and
-- /sperrors. ShamanPower's own look: the palette, fonts, border and close X of
-- ShamanPowerDialog.lua, so it needs no ShamanPower_Config. That file loads
-- after this one, so they are looked up when the window is first shown. If it
-- or ShamanPower.lua failed to load - the very case /sperrors is for - the
-- window is drawn from the small copy below instead, so the stacks can still
-- be read and copied. No Blizzard template: the scroll bar is our own 4px
-- track and thumb, as in the settings window, and it only runs code while its
-- thumb is being dragged.
-- ---------------------------------------------------------------------------
local COPY_W, COPY_H, COPY_PAD, COPY_HEADER = 680, 440, 14, 46
-- the palette keys the window uses, the same values as ShamanPowerDialog.lua
local COPY_COLORS = {
	windowBg = { 0.055, 0.063, 0.078 }, sidebarBg = { 0.071, 0.082, 0.102 },
	border   = { 0.180, 0.204, 0.243 }, accent    = { 0.000, 0.439, 0.867 },
	accentHi = { 0.247, 0.663, 1.000 }, text      = { 0.902, 0.918, 0.941 },
	textDim  = { 0.541, 0.580, 0.651 }, textMute  = { 0.353, 0.392, 0.455 },
	warn     = { 0.900, 0.290, 0.290 },
}
-- -> color(key, alpha), makeBorder(frame, key, thickness), borderColor(frame, key),
--    fonts, closeButton(parent): ShamanPowerDialog.lua's, or the fallback copy
local function CopyWindowKit()
	local SP = rawget(_G, "ShamanPower")
	if type(SP) == "table" and SP.SPDialogFonts and SP.SPColor and SP.SPMakeBorder and SP.SPSetBorderColor and SP.CreateSPCloseButton then
		return function(key, alpha) return SP:SPColor(key, alpha) end,
			function(frame, key, thickness) SP:SPMakeBorder(frame, key, thickness) end,
			function(frame, key) SP:SPSetBorderColor(frame, key) end,
			SP.SPDialogFonts,
			function(parent) return SP:CreateSPCloseButton(parent, 22) end
	end
	local function color(key, alpha)
		local c = COPY_COLORS[key]
		return c[1], c[2], c[3], alpha or 1
	end
	local function makeBorder(frame, key, thickness)
		thickness = thickness or 1
		local e = {}
		for i = 1, 4 do
			e[i] = frame:CreateTexture(nil, "BORDER")
			e[i]:SetColorTexture(color(key))
		end
		e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(thickness)
		e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(thickness)
		e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(thickness)
		e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(thickness)
		frame.spEdges = e
	end
	local function borderColor(frame, key)
		for _, t in ipairs(frame.spEdges) do t:SetColorTexture(color(key)) end
	end
	local function font(name, size, key, path)
		local f = CreateFont(name)
		-- This error window can open before the shared font helpers are loaded.
		local locale = GetLocale and GetLocale()
		if locale == "ruRU" or locale == "koKR" or locale == "zhCN" or locale == "zhTW" then path = STANDARD_TEXT_FONT end
		f:SetFont(path or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "")
		f:SetShadowOffset(1, -1)
		f:SetShadowColor(0, 0, 0, 0.8)
		f:SetTextColor(color(key))
		return f
	end
	local fonts = {
		title = font("ShamanPowerCopyFontTitle", 16, "text"),
		text  = font("ShamanPowerCopyFontText", 12, "text"),
		dim   = font("ShamanPowerCopyFontDim", 11, "textDim"),
		tiny  = font("ShamanPowerCopyFontTiny", 10, "textMute", "Fonts\\ARIALN.TTF"),
	}
	local function closeButton(parent)
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(22, 22)
		makeBorder(b, "border")
		local x = b:CreateFontString(nil, "OVERLAY")
		x:SetFontObject(fonts.text)
		x:SetPoint("CENTER")
		x:SetText("X")
		x:SetTextColor(color("textDim"))
		b:SetScript("OnEnter", function(self) borderColor(self, "warn"); x:SetTextColor(color("warn")) end)
		b:SetScript("OnLeave", function(self) borderColor(self, "border"); x:SetTextColor(color("textDim")) end)
		return b
	end
	return color, makeBorder, borderColor, fonts, closeButton
end

local copyWin
local function ShowCopyWindow(title, text)
	-- (3.0.9.13) the Support Code runs the read-only probes and keeps what they would show here
	local cap = SPCompat.copyCapture
	if type(cap) == "table" then cap[#cap + 1] = { title = title, text = text } return end
	if not copyWin then
		local color, makeBorder, borderColor, fonts, closeButton = CopyWindowKit()
		local f = CreateFrame("Frame", "ShamanPowerCopyWindow", UIParent)
		f:SetSize(COPY_W, COPY_H)
		f:SetPoint("CENTER")
		-- above the setup tour and the settings window, under ShamanPower's own dialogs (level 200)
		f:SetFrameStrata("FULLSCREEN_DIALOG")
		f:SetFrameLevel(100)
		f:SetToplevel(true)
		f:SetClampedToScreen(true)
		f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints(); bg:SetColorTexture(color("windowBg"))
		makeBorder(f, "accent", 2)
		local header = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		header:SetPoint("TOPLEFT", 2, -2); header:SetPoint("TOPRIGHT", -2, -2); header:SetHeight(COPY_HEADER)
		header:SetColorTexture(color("sidebarBg"))
		-- the accent rule under the header: brightens to the right (SetGradient took colour objects from 10.0 on)
		local rule = f:CreateTexture(nil, "ARTWORK")
		rule:SetHeight(2)
		rule:SetPoint("TOPLEFT", 2, -(COPY_HEADER + 2)); rule:SetPoint("TOPRIGHT", -2, -(COPY_HEADER + 2))
		rule:SetColorTexture(1, 1, 1, 1)
		local ar, ag, ab = color("accentHi")
		if not (CreateColor and pcall(rule.SetGradient, rule, "HORIZONTAL", CreateColor(ar, ag, ab, 0), CreateColor(ar, ag, ab, 0.9))) then
			if rule.SetGradientAlpha then rule:SetGradientAlpha("HORIZONTAL", ar, ag, ab, 0, ar, ag, ab, 0.9) else rule:SetColorTexture(ar, ag, ab, 0.5) end
		end
		f.titleText = f:CreateFontString(nil, "OVERLAY")
		f.titleText:SetFontObject(fonts.title)
		f.titleText:SetPoint("LEFT", header, "LEFT", COPY_PAD, 6)
		local sub = f:CreateFontString(nil, "OVERLAY")
		sub:SetFontObject(fonts.tiny)
		sub:SetPoint("TOPLEFT", f.titleText, "BOTTOMLEFT", 1, -2)
		sub:SetText(strupper("chat cannot be copied - this box can"))
		local close = closeButton(f)
		close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -12)
		close:SetScript("OnClick", function() f:Hide() end)
		local hint = f:CreateFontString(nil, "OVERLAY")
		hint:SetFontObject(fonts.dim)
		hint:SetPoint("TOPLEFT", f, "TOPLEFT", COPY_PAD, -(COPY_HEADER + 4 + 10))
		hint:SetWidth(COPY_W - 2 * COPY_PAD); hint:SetJustifyH("LEFT"); hint:SetWordWrap(true)
		hint:SetText("All of it is selected: press |cffFFD100Ctrl+C|r to copy it. |cffFFD100Esc|r closes this window.")

		-- the box: the report scrolls inside it, the scroll bar sits at its right edge
		local box = CreateFrame("Frame", nil, f)
		box:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
		box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -COPY_PAD, COPY_PAD)
		local boxBg = box:CreateTexture(nil, "BACKGROUND")
		boxBg:SetAllPoints(); boxBg:SetColorTexture(color("sidebarBg"))
		makeBorder(box, "border")
		local sf = CreateFrame("ScrollFrame", nil, box)
		sf:SetPoint("TOPLEFT", 8, -6); sf:SetPoint("BOTTOMRIGHT", -16, 6)
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true)
		eb:SetFontObject(fonts.text)
		eb:SetAutoFocus(false)
		eb:SetWidth(COPY_W - 2 * COPY_PAD - 8 - 16)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		eb:SetScript("OnEditFocusGained", function(self) borderColor(box, "accent"); self:HighlightText() end)
		eb:SetScript("OnEditFocusLost", function() borderColor(box, "border") end)
		-- read-only: any user edit restores the report and re-selects it
		eb:SetScript("OnTextChanged", function(self, user)
			if user then self:SetText(self.spText or ""); self:HighlightText() end
		end)
		sf:SetScrollChild(eb)

		local track = CreateFrame("Button", nil, box)
		track:SetWidth(4)
		track:SetPoint("TOPRIGHT", sf, "TOPRIGHT", 10, -2)
		track:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", 10, 2)
		track:SetHitRectInsets(-6, -6, 0, 0)
		local trackBg = track:CreateTexture(nil, "BACKGROUND")
		trackBg:SetAllPoints(); trackBg:SetColorTexture(color("border", 0.5))
		local thumb = CreateFrame("Button", nil, track)
		thumb:SetWidth(4)
		thumb:SetHitRectInsets(-6, -6, 0, 0)
		local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
		thumbTex:SetAllPoints(); thumbTex:SetColorTexture(color("textMute"))
		track:Hide()
		local function update()
			local range, viewH = sf:GetVerticalScrollRange(), sf:GetHeight()
			if range <= 1 or viewH <= 0 then track:Hide() return end
			track:Show()
			local trackH = track:GetHeight()
			local thumbH = math.min(trackH, math.max(24, math.floor(trackH * viewH / (viewH + range))))
			thumb:SetHeight(thumbH)
			local frac = math.min(1, math.max(0, sf:GetVerticalScroll() / range))
			thumb:ClearAllPoints()
			thumb:SetPoint("TOP", track, "TOP", 0, -math.floor((trackH - thumbH) * frac))
		end
		local function scrollTo(v)
			sf:SetVerticalScroll(math.min(sf:GetVerticalScrollRange(), math.max(0, v)))
		end
		local function wheel(_, delta) scrollTo(sf:GetVerticalScroll() - delta * 40) end
		sf:SetScript("OnScrollRangeChanged", update)
		sf:SetScript("OnVerticalScroll", update)
		sf:SetScript("OnSizeChanged", update)
		sf:EnableMouseWheel(true)
		sf:SetScript("OnMouseWheel", wheel)
		track:EnableMouseWheel(true)
		track:SetScript("OnMouseWheel", wheel)
		local function cursorY()
			local _, y = GetCursorPosition()
			return y / track:GetEffectiveScale()
		end
		-- a click on the track pages toward it
		track:SetScript("OnClick", function()
			local y = cursorY()
			if y > thumb:GetTop() then scrollTo(sf:GetVerticalScroll() - sf:GetHeight())
			elseif y < thumb:GetBottom() then scrollTo(sf:GetVerticalScroll() + sf:GetHeight()) end
		end)
		-- the thumb follows the cursor while held: OnUpdate exists only during the drag
		local grab = 0
		local function release(self)
			self:SetScript("OnUpdate", nil)
			thumbTex:SetColorTexture(color(self:IsMouseOver() and "accent" or "textMute"))
		end
		local function drag(self)
			if not IsMouseButtonDown("LeftButton") then release(self) return end
			local travel = track:GetHeight() - self:GetHeight()
			if travel > 0 then scrollTo((track:GetTop() - (cursorY() + grab)) / travel * sf:GetVerticalScrollRange()) end
		end
		thumb:SetScript("OnMouseDown", function(self)
			grab = self:GetTop() - cursorY()
			thumbTex:SetColorTexture(color("accentHi"))
			self:SetScript("OnUpdate", drag)
		end)
		thumb:SetScript("OnMouseUp", release)
		thumb:SetScript("OnEnter", function(self) if not self:GetScript("OnUpdate") then thumbTex:SetColorTexture(color("accent")) end end)
		thumb:SetScript("OnLeave", function(self) if not self:GetScript("OnUpdate") then thumbTex:SetColorTexture(color("textMute")) end end)

		f.eb, f.scroll = eb, sf
		if UISpecialFrames then tinsert(UISpecialFrames, "ShamanPowerCopyWindow") end
		f:Hide()
		copyWin = f
	end
	copyWin.titleText:SetText(title or "ShamanPower")
	copyWin.eb.spText = text or ""
	copyWin.eb:SetText(text or "")
	copyWin.scroll:SetVerticalScroll(0)
	copyWin:Show()
	copyWin:Raise()
	copyWin.eb:SetCursorPosition(0)
	copyWin.eb:SetFocus()
	copyWin.eb:HighlightText()
end

SLASH_SPERRORS1 = "/sperrors"
SlashCmdList["SPERRORS"] = function(msg)
	local store = errlog or pending
	if msg and strtrim and strtrim(msg) == "clear" then
		if errlog then wipe(errlog) else pending = {} end
		print("|cff0070ddShamanPower|r: error log cleared")
		return
	end
	local n = 0
	for k, e in pairs(store) do
		if k ~= "__n" then
			n = n + 1
			print(string.format("|cffe5534b#%d x%d|r %s", n, e.count, k))
		end
	end
	if n == 0 then
		print("|cff0070ddShamanPower|r: no Lua errors recorded this session. |cff4cc776Clean.|r")
	else
		print(string.format("|cff0070ddShamanPower|r: %d distinct error(s). '/sperrors clear' resets.", n))
		local out = {}
		local i = 0
		for k, e in pairs(store) do
			if k ~= "__n" then
				i = i + 1
				out[#out + 1] = string.format("#%d  x%d  first %s\n%s\n%s", i, e.count, e.first or "?", k, e.stack or "")
			end
		end
		ShowCopyWindow(string.format("ShamanPower - %d Lua error(s)", n), table.concat(out, "\n----------------------------------------\n"))
	end
end

-- ---------------------------------------------------------------------------
-- 3. /spdiag - the day-one probe battery
-- ---------------------------------------------------------------------------
local function exists(v) return v ~= nil and "|cff4cc776yes|r" or "|cffe5534bNO|r" end

local SPELL_SWEEP = {
	{ 8512,  "Windfury Totem R1 (vanilla)" },
	{ 974,   "Earth Shield R1 (TBC)" },
	{ 32594, "Earth Shield R3 (TBC)" },
	{ 24398, "Water Shield (TBC id)" },
	{ 2825,  "Bloodlust" },
	{ 32182, "Heroism" },
	{ 36936, "Totemic Call" },
	{ 30706, "Totem of Wrath" },
	{ 3738,  "Wrath of Air" },
	{ 408510, "Water Shield (Forever talent id)" },
	{ 408490, "Lava Burst R1 (Forever)" },
	{ 408521, "Riptide R1 (Forever)" },
	{ 425336, "Rage of the Farseer (Forever)" },
	{ 437009, "Totemic Projection (Forever)" },
	{ 66842, "Call of the Elements" },
	{ 16190, "Mana Tide R1" },
	{ 8017,  "Rockbiter Weapon R1" },
	{ 51505, "Lava Burst (wrath id)" },
	{ 61295, "Riptide (wrath id)" },
}

-- ---------------------------------------------------------------------------
-- /spflyout: trace enter/leave/show/hide/click on the totem buttons, their
-- flyout buttons and the active-totem overlays. The secure enter/leave
-- templates only run _onleave for a MOTION leave that followed a MOTION
-- enter, so the `motion` flag and the `_entered` attribute are logged with
-- every event, plus what the client thinks is under the cursor.
--   /spflyout on     install the hooks (once per session)
--   /spflyout        open the trace + a snapshot of the current flyout state
--   /spflyout clear  empty the trace
-- ---------------------------------------------------------------------------
local flyoutTrace = {}
local function traceLine(fmt, ...)
	flyoutTrace[#flyoutTrace + 1] = string.format("%.2f  " .. fmt, GetTime(), ...)
	if #flyoutTrace > 500 then table.remove(flyoutTrace, 1) end
end
local function fociNames()
	local list = (GetMouseFoci and GetMouseFoci()) or { GetMouseFocus and GetMouseFocus() }
	local names = {}
	for _, f in ipairs(list) do
		names[#names + 1] = (f.GetName and f:GetName()) or (f.GetDebugName and f:GetDebugName()) or "?"
	end
	return #names > 0 and table.concat(names, ",") or "none"
end
local function frameLabel(f)
	return (f.GetName and f:GetName()) or (f.GetDebugName and f:GetDebugName()) or tostring(f)
end
local function traceHook(f)
	if f.spFlyoutTraced then return end
	f.spFlyoutTraced = true
	local label = frameLabel(f)
	local function entered(self) return tostring(self.GetAttribute and self:GetAttribute("_entered")) end
	f:HookScript("OnEnter", function(self, motion)
		traceLine("%s ENTER motion=%s _entered=%s foci=%s", label, tostring(motion), entered(self), fociNames())
	end)
	f:HookScript("OnLeave", function(self, motion)
		local parent = self:GetParent()
		-- what the secure parent-leave snippet would see: shown siblings (not self) under the cursor
		local blockers = {}
		if parent and parent ~= UIParent and parent.GetChildren then
			for _, c in ipairs({ parent:GetChildren() }) do
				pcall(function()
					if c ~= self and not (c.IsForbidden and c:IsForbidden()) and c:IsShown() and c:IsMouseOver() then
						blockers[#blockers + 1] = string.format("%s(%s lvl%d %dx%d %s)", frameLabel(c), c:GetObjectType(), c:GetFrameLevel(),
							math.floor(c:GetWidth() + 0.5), math.floor(c:GetHeight() + 0.5), c:GetAttribute("_onleave") and "protocol" or "decoration")
					end
				end)
			end
		end
		traceLine("%s LEAVE motion=%s _entered=%s overSelf=%s overParent=%s foci=%s blockers=%s", label, tostring(motion),
			entered(self), tostring(self:IsMouseOver()), tostring(parent and parent:IsMouseOver()), fociNames(),
			#blockers > 0 and table.concat(blockers, ",") or "none")
	end)
	f:HookScript("OnShow", function(self) traceLine("%s SHOW over=%s", label, tostring(self:IsMouseOver())) end)
	f:HookScript("OnHide", function(self) traceLine("%s HIDE over=%s", label, tostring(self:IsMouseOver())) end)
	if f.RegisterForClicks then
		f:HookScript("OnMouseDown", function(self, button) traceLine("%s MOUSEDOWN %s", label, tostring(button)) end)
		f:HookScript("OnMouseUp", function(self, button) traceLine("%s MOUSEUP %s", label, tostring(button)) end)
		f:HookScript("OnClick", function(self, button, down) traceLine("%s CLICK %s down=%s", label, tostring(button), tostring(down)) end)
	end
end
local function installFlyoutTrace()
	local SP = ShamanPower
	if not SP or not SP.totemButtons then return 0 end
	local n = 0
	for element = 1, 4 do
		local btn = SP.totemButtons[element]
		if btn then traceHook(btn); n = n + 1 end
		local flyout = SP.totemFlyouts and SP.totemFlyouts[element]
		for _, fb in ipairs((flyout and (flyout.allButtons or flyout.buttons)) or {}) do traceHook(fb); n = n + 1 end
		local ov = _G["ShamanPowerActiveOverlay" .. element]
		if ov then traceHook(ov); n = n + 1 end
	end
	return n
end
local function flyoutSnapshot(out)
	local SP = ShamanPower
	if not SP or not SP.totemButtons then out[#out + 1] = "ShamanPower not loaded"; return end
	out[#out + 1] = "cursor over: " .. fociNames() .. "   InCombatLockdown=" .. tostring(InCombatLockdown())
	for element = 1, 4 do
		local btn = SP.totemButtons[element]
		if btn then
			out[#out + 1] = string.format("[%d] %s shown=%s over=%s level=%d _entered=%s", element, frameLabel(btn),
				tostring(btn:IsShown()), tostring(btn:IsMouseOver()), btn:GetFrameLevel(), tostring(btn:GetAttribute("_entered")))
			local flyout = SP.totemFlyouts and SP.totemFlyouts[element]
			for _, fb in ipairs((flyout and (flyout.allButtons or flyout.buttons)) or {}) do
				if fb:IsShown() then
					out[#out + 1] = string.format("      flyout %s SHOWN over=%s level=%d _entered=%s isCurrentAssignment=%s flyoutHidden=%s",
						frameLabel(fb), tostring(fb:IsMouseOver()), fb:GetFrameLevel(), tostring(fb:GetAttribute("_entered")),
						tostring(fb:GetAttribute("isCurrentAssignment")), tostring(fb:GetAttribute("flyoutHidden")))
				end
			end
			local ov = _G["ShamanPowerActiveOverlay" .. element]
			if ov then
				out[#out + 1] = string.format("      overlay shown=%s over=%s level=%d mouse=%s", tostring(ov:IsShown()),
					tostring(ov:IsMouseOver()), ov:GetFrameLevel(), tostring(ov:IsMouseEnabled()))
			end
		end
	end
end
SLASH_SPFLYOUT1 = "/spflyout"
SlashCmdList["SPFLYOUT"] = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "on" then
		local n = installFlyoutTrace()
		print(string.format("|cff0070ddShamanPower:|r flyout trace hooked %d frames. Reproduce the problem, then /spflyout", n))
		return
	elseif msg == "clear" then
		flyoutTrace = {}
		print("|cff0070ddShamanPower:|r flyout trace cleared")
		return
	elseif msg == "secure" or msg == "fallback" or msg == "auto" then
		SPCompat.snippetOverride = (msg == "secure" and "on") or (msg == "fallback" and "off") or nil
		local what = (msg == "secure" and "SECURE snippets (combat flyouts, retail path)")
			or (msg == "fallback" and "plain-script fallback (out of combat only)")
			or "auto (probe decides)"
		print("|cff0070ddShamanPower:|r flyout mode -> " .. what)
		-- Rebuild immediately rather than asking for a reload: the override is
		-- session-only and SavedVariables are not persisting on this build, so
		-- a reload would throw the setting away before it could be tested.
		if InCombatLockdown() then
			print("|cff0070ddShamanPower:|r leave combat first, then run this again.")
		elseif ShamanPower and ShamanPower.RecreateTotemFlyouts then
			local ok, err = pcall(ShamanPower.RecreateTotemFlyouts, ShamanPower)
			print(ok and "|cff0070ddShamanPower:|r flyouts rebuilt. Pull something and test."
				or ("|cff0070ddShamanPower:|r rebuild failed: " .. tostring(err)))
		end
		return
	end
	local out = { string.format("=== ShamanPower flyout trace (compat build %s, leave snippet %s) ===", SPCompat.BUILD or "?",
		(ShamanPower and ShamanPower.totemButtons and ShamanPower.totemButtons[1] and ShamanPower.totemFlyouts and ShamanPower.totemFlyouts[1]
			and ShamanPower.totemFlyouts[1].allButtons and ShamanPower.totemFlyouts[1].allButtons[1]
			and tostring(ShamanPower.totemFlyouts[1].allButtons[1]:GetAttribute("_onleave")):find('spFlyoutProtocol', 1, true)) and "MAINLINE" or "CLASSIC"),
		"--- snapshot now ---" }
	flyoutSnapshot(out)
	out[#out + 1] = "--- events (oldest first) ---"
	if #flyoutTrace == 0 then out[#out + 1] = "(empty - run /spflyout on first, then hover/click a flyout)" end
	for _, l in ipairs(flyoutTrace) do out[#out + 1] = l end
	ShowCopyWindow("ShamanPower flyout trace", table.concat(out, "\n"))
end

-- ---------------------------------------------------------------------------
-- /spdiag combat: the in-combat probe set in one command. Every value goes
-- through SPV so nothing secret is printed or saved. Run it while a mob is
-- alive (and again during a boss / in a group) - it tells us which reads are
-- secret on THIS client and whether the engine timer path accepts them.
-- ---------------------------------------------------------------------------
local function SPDiagCombat()
	local out = {}
	local function say(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
	local function try(fn, ...)
		local ok, r = pcall(fn, ...)
		if ok then return r end
		return "err: " .. tostring(r)
	end
	say("=== ShamanPower in-combat probes  %s ===", date and date("%Y-%m-%d %H:%M:%S") or "")
	do
		local okc, forced = pcall(GetCVar, "addonCombatRestrictionsForced")
		say("InCombatLockdown %s   restrictions (0=Combat 1=Encounter 2=M+ 3=PvP 4=Map 5=Chat): %s   chatlock %s   addonCombatRestrictionsForced=%s",
			tostring(InCombatLockdown()), SPR(), tostring(SPK()), okc and tostring(forced) or "n/a")
	end
	say("HasSecretRestrictions %s   ShouldAurasBeSecret %s   ShouldCooldownsBeSecret %s   secretsRegime(load) %s",
		tostring(SPC("HasSecretRestrictions")), tostring(SPC("ShouldAurasBeSecret")), tostring(SPC("ShouldCooldownsBeSecret")), tostring(SPCompat.secretsRegime))

	say("--- own totem slots (raw GetTotemInfo; <secret> = value is secret) ---")
	local raw = SPCompat.rawGetTotemInfo or GetTotemInfo
	for s = 1, 4 do
		local ok, h, n, st, d, i, m, id = pcall(raw, s)
		say("slot %d: ok=%s have=%s name=%s start=%s dur=%s spellID=%s slotSecret=%s", s, tostring(ok), SPV(h), SPV(n), SPV(st), SPV(d), SPV(id), tostring(SPC("ShouldTotemSlotBeSecret", s)))
	end

	say("--- auras ---")
	if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
		for _, id in ipairs({ 324, 24398, 408510, 974 }) do
			local nm = SPCompat.SpellName(id)
			if nm then
				local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", nm, "HELPFUL")
				local count, exp = "-", "-"
				if ok and not issecretvalue(a) and type(a) == "table" then count, exp = try(function() return SPV(a.applications) end), try(function() return SPV(a.expirationTime) end) end
				local found = ok and not issecretvalue(a) and a ~= nil
				say("by name %s: ok=%s found=%s count=%s exp=%s", nm, tostring(ok), tostring(found), count, exp)
			end
		end
	else
		say("by name: C_UnitAuras.GetAuraDataBySpellName absent")
	end
	if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
		for _, u in ipairs({ "player", "party1" }) do
			local ok, r = pcall(C_UnitAuras.GetBuffDataByIndex, u, 1)
			say("by index %s slot 1: ok=%s -> %s", u, tostring(ok), ok and type(r) or tostring(r))
		end
	end
	do
		local ok, name = pcall(SPCompat.UnitBuff, "player", 1)
		say("UnitBuff(player,1) via the compat layer: ok=%s name=%s", tostring(ok), SPV(name))
	end

	say("--- cooldowns (2484 Earthbind = GCD reference, 20608 Reincarnation, 8512 Windfury Totem) ---")
	if C_Spell and C_Spell.GetSpellCooldown then
		for _, id in ipairs({ 2484, 20608, 8512 }) do
			local ok, c = pcall(C_Spell.GetSpellCooldown, id)
			if ok and type(c) == "table" then
				say("%d: start=%s dur=%s isActive=%s isOnGCD=%s isEnabled=%s", id, SPV(c.startTime), SPV(c.duration), SPV(c.isActive), SPV(c.isOnGCD), SPV(c.isEnabled))
			else
				say("%d: ok=%s -> %s", id, tostring(ok), tostring(c))
			end
		end
	else
		local ok, st, d = pcall(GetSpellCooldown, 2484)
		say("2484 via GetSpellCooldown: ok=%s start=%s dur=%s", tostring(ok), SPV(st), SPV(d))
	end

	say("--- weapon imbue ---")
	do
		local ok, h, e, ch, id = pcall(GetWeaponEnchantInfo)
		say("GetWeaponEnchantInfo: ok=%s has=%s expMs=%s charges=%s enchantID=%s   C_PaperDollInfo.GetTemporaryEnchantmentInfo %s",
			tostring(ok), SPV(h), SPV(e), SPV(ch), SPV(id), tostring(C_PaperDollInfo and type(C_PaperDollInfo.GetTemporaryEnchantmentInfo)))
	end

	say("--- engine timer path with a live totem (needs a totem in slot 1) ---")
	do
		local gtd = rawget(_G, "GetTotemDuration")
		if gtd then
			local ok, d = pcall(gtd, 1)
			local swipe = "n/a"
			if ok and d then
				SPProbeCD = SPProbeCD or CreateFrame("Cooldown", "SPProbeCD", UIParent, "CooldownFrameTemplate")
				SPProbeCD:SetPoint("CENTER")
				SPProbeCD:SetSize(48, 48)
				SPProbeCD:Show()
				local ok2, err2 = pcall(function() SPProbeCD:SetCooldownFromDurationObject(d) end)
				swipe = ok2 and "48px swipe drawn at screen center (hide with /spdiag hideswipe)" or ("setter error: " .. tostring(err2))
			end
			say("GetTotemDuration(1): ok=%s type=%s   SetCooldownFromDurationObject: %s", tostring(ok), type(d), swipe)
		else
			say("GetTotemDuration absent")
		end
	end

	say("--- identity ---")
	say("target: guidSecret=%s name=%s idSecret=%s | party1: name=%s class=%s idSecret=%s",
		tostring(SPS(UnitGUID("target"))), SPV(UnitName("target")), tostring(SPC("ShouldUnitIdentityBeSecret", "target")),
		SPV(UnitName("party1")), SPV((UnitClass("party1"))), tostring(SPC("ShouldUnitIdentityBeSecret", "party1")))

	say("--- addon comm ---")
	if IsInGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
		pcall(C_ChatInfo.RegisterAddonMessagePrefix, "SHPWRDIAG")
		local ok, r = pcall(C_ChatInfo.SendAddonMessage, "SHPWRDIAG", "ping", IsInRaid() and "RAID" or "PARTY")
		say("SendAddonMessage(grouped): ok=%s result=%s   (0/true = sent, 11 = AddOnMessageLockdown)", tostring(ok), SPV(r))
	else
		say("SendAddonMessage: skipped (not in a group)")
	end
	say("secret-value guard hits this session: totem %d cooldown %d aura %d", SPCompat.secretHits.totem, SPCompat.secretHits.cooldown, SPCompat.secretHits.aura)

	ShamanPowerErrorLog = ShamanPowerErrorLog or {}
	ShamanPowerErrorLog.diagCombat = table.concat(out, "\n")
	ShowCopyWindow("ShamanPower in-combat probes", ShamanPowerErrorLog.diagCombat)
end

-- ---------------------------------------------------------------------------
-- /spdiag frames: can an addon read Blizzard's own buff/raid-frame icons to
-- infer auras in combat? Prints what IsShown / GetTexture / count / spellID
-- look like from tainted code on the player BuffFrame and the first party and
-- raid member frames. Run with /spdiag force on (own buffs up), and again in a
-- group for the party/raid frames.
-- ---------------------------------------------------------------------------
local function SPDiagFrames()
	local out = {}
	local function say(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
	local function field(f, k)
		local ok, v = pcall(function() return f[k] end)
		if not ok then return "err" end
		return SPV(v)
	end
	local function method(f, m, ...)
		local fn = f and f[m]
		if not fn then return "-" end
		local ok, v = pcall(fn, f, ...)
		if not ok then return "err: " .. tostring(v) end
		return SPV(v)
	end
	local function scanButtons(label, list, iconKey, countKey)
		if type(list) ~= "table" then say("%s: no button table", label) return end
		local n = 0
		for i, b in pairs(list) do
			if type(b) == "table" and b.IsShown then
				n = n + 1
				if n <= 6 then
					local icon = b[iconKey] or b.Icon or b.icon
					local count = b[countKey] or b.Count or b.count
					say("  %s[%s]: IsShown=%s  icon.GetTexture=%s  count.GetText=%s  auraInstanceID=%s  spellID=%s  frameType=%s",
						label, tostring(i), method(b, "IsShown"), icon and method(icon, "GetTexture") or "-",
						count and method(count, "GetText") or "-", field(b, "auraInstanceID"), field(b, "spellID"), method(b, "GetObjectType"))
				end
			end
		end
		say("%s: %d button frames%s", label, n, n > 6 and " (first 6 shown)" or "")
	end
	say("=== ShamanPower frame-read probes  %s ===", date and date("%Y-%m-%d %H:%M:%S") or "")
	say("restrictions: %s   addonCombatRestrictionsForced=%s   ShouldAurasBeSecret=%s", SPR(),
		(function() local ok, v = pcall(GetCVar, "addonCombatRestrictionsForced") return ok and tostring(v) or "n/a" end)(), tostring(SPC("ShouldAurasBeSecret")))
	say("--- player BuffFrame ---")
	local bf = rawget(_G, "BuffFrame")
	if bf then
		say("BuffFrame type=%s  IsShown=%s  auraFrames=%s  AuraContainer=%s", method(bf, "GetObjectType"), method(bf, "IsShown"),
			type(bf.auraFrames), type(bf.AuraContainer))
		scanButtons("BuffFrame.auraFrames", bf.auraFrames, "Icon", "Count")
		if bf.AuraContainer then scanButtons("BuffFrame.AuraContainer children", { bf.AuraContainer:GetChildren() }, "Icon", "Count") end
	else
		say("BuffFrame global absent")
	end
	say("--- party / raid member frames (need a group) ---")
	for _, name in ipairs({ "CompactPartyFrameMember1", "CompactRaidFrame1", "PartyFrame" }) do
		local f = rawget(_G, name)
		if f then
			say("%s: type=%s IsShown=%s unit=%s buffFrames=%s auraContainer=%s", name, method(f, "GetObjectType"), method(f, "IsShown"),
				field(f, "unit"), type(f.buffFrames), type(f.AuraContainer or f.auraContainer))
			scanButtons(name .. ".buffFrames", f.buffFrames, "icon", "count")
			local ac = f.AuraContainer or f.auraContainer
			if ac and ac.GetChildren then scanButtons(name .. ".AuraContainer children", { ac:GetChildren() }, "Icon", "Count") end
		else
			say("%s: absent", name)
		end
	end
	say("--- engine AuraContainer made by us (what the sanctioned path exposes) ---")
	do
		local ok, ac = pcall(CreateFrame, "AuraContainer", "SPProbeAuraContainer", UIParent)
		if ok and ac then
			say("created: type=%s  methods: SetUnit=%s AddAuraGroup=%s GetChildren=%s", method(ac, "GetObjectType"),
				type(ac.SetUnit), type(ac.AddAuraGroup), type(ac.GetChildren))
			if ac.SetUnit then pcall(ac.SetUnit, ac, "player") end
			local kids = ac.GetChildren and { ac:GetChildren() } or {}
			say("children after SetUnit(player): %d (engine-managed buttons are expected to be invisible to Lua)", #kids)
			ac:Hide()
		else
			say("AuraContainer: %s", tostring(ac))
		end
	end
	ShamanPowerErrorLog = ShamanPowerErrorLog or {}
	ShamanPowerErrorLog.diagFrames = table.concat(out, "\n")
	ShowCopyWindow("ShamanPower frame-read probes", ShamanPowerErrorLog.diagFrames)
end

-- ---------------------------------------------------------------------------
-- /sptrace: log the non-secret event stream the Forever design would rely on
-- (own casts, PLAYER_TOTEM_UPDATE, restriction/encounter changes, SHPWR
-- comms). Secret fields print as <secret>.
--   /sptrace on | off | clear | (no arg = open the log)
-- ---------------------------------------------------------------------------
local eventTrace = {}
local eventTraceFrame
local eventTraceOn = false   -- nothing is formatted or kept until /sptrace on
local function traceEvent(fmt, ...)
	if not eventTraceOn then return end
	eventTrace[#eventTrace + 1] = string.format("%.3f  " .. fmt, GetTime(), ...)
	if #eventTrace > 500 then table.remove(eventTrace, 1) end
end
SPCompat.Trace = traceEvent   -- other files log into /sptrace through this
function SPCompat.TraceOn() return eventTraceOn end   -- lets a caller skip building costly arguments
SLASH_SPTRACE1 = "/sptrace"
SlashCmdList["SPTRACE"] = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "on" then
		if not eventTraceFrame then
			eventTraceFrame = CreateFrame("Frame")
			eventTraceFrame:SetScript("OnEvent", function(_, e, a, b, c, d)
				if e == "UNIT_SPELLCAST_SUCCEEDED" then
					if a == "player" then traceEvent("%s unit=%s spellID=%s name=%s", e, SPV(a), SPV(c), SPV((GetSpellInfo and not SPS(c)) and GetSpellInfo(c) or "?")) end
				elseif e == "UNIT_SPELLCAST_SENT" then
					if a == "player" then traceEvent("%s unit=%s target=%s spellID=%s", e, SPV(a), SPV(b), SPV(d)) end
				elseif e == "CHAT_MSG_ADDON" then
					if not SPS(a) and (a == "SHPWR" or a == "SHPWRDIAG") then
						traceEvent("%s prefix=%s msg=%s chan=%s sender=%s", e, SPV(a), SPV(b), SPV(c), SPV(d))
					end
				else
					traceEvent("%s %s %s %s", e, SPV(a), SPV(b), SPV(c))
				end
			end)
		end
		for _, e in ipairs({ "PLAYER_TOTEM_UPDATE", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_SENT", "ADDON_RESTRICTION_STATE_CHANGED",
			"ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CHAT_MSG_ADDON" }) do
			pcall(eventTraceFrame.RegisterEvent, eventTraceFrame, e)
		end
		eventTraceOn = true
		print("|cff0070ddShamanPower:|r event trace on (own casts, totem updates, restriction/encounter changes, SHPWR comms). /sptrace to view, /sptrace off to stop")
	elseif msg == "off" then
		if eventTraceFrame then eventTraceFrame:UnregisterAllEvents() end
		eventTraceOn = false
		print("|cff0070ddShamanPower:|r event trace off")
	elseif msg == "clear" then
		eventTrace = {}
		print("|cff0070ddShamanPower:|r event trace cleared")
	else
		local text = #eventTrace > 0 and table.concat(eventTrace, "\n") or "(empty - /sptrace on first, then drop totems / pull a mob)"
		ShowCopyWindow("ShamanPower event trace", "=== ShamanPower event trace (oldest first) ===\n" .. text)
	end
end

SLASH_SPDIAG1 = "/spdiag"
SlashCmdList["SPDIAG"] = function(msg)
	msg = strtrim(msg or ""):lower()
	if msg == "combat" then return SPDiagCombat() end
	if msg == "frames" then return SPDiagFrames() end
	if msg == "sets" then
		local lines = (ShamanPower and ShamanPower.TotemSetsDiag and ShamanPower:TotemSetsDiag())
			or { "totem sets module not loaded on this client (it ships in the Mainline TOC only)" }
		return ShowCopyWindow("ShamanPower totem sets probe", table.concat(lines, "\n"))
	end
	if msg == "names" then
		-- WoW: Forever names can be "First Last": what the game reports, and what
		-- ShamanPower keys and sends for them
		local SP = ShamanPower
		local lines = {}
		local function add(fmt, ...) lines[#lines + 1] = string.format(fmt, ...) end
		local function q(v) if v == nil then return "nil" end return "'" .. tostring(v) .. "'" end
		local n1, r1 = UnitName("player")
		add("UnitName('player')          = %s, realm %s", q(n1), q(r1))
		add("GetUnitName('player', true) = %s", q(GetUnitName and GetUnitName("player", true)))
		if UnitFullName then local a, b = UnitFullName("player"); add("UnitFullName('player')      = %s, %s", q(a), q(b)) end
		add("GetRealmName() = %s   GetNormalizedRealmName() = %s", q(GetRealmName and GetRealmName()), q(GetNormalizedRealmName and GetNormalizedRealmName()))
		add("ShamanPower.player = %s   ShamanPower.realm = %s", q(SP and SP.player), q(SP and SP.realm))
		local units = {}
		if IsInRaid() then for i = 1, GetNumGroupMembers() do units[#units + 1] = "raid" .. i end
		else for i = 1, 4 do units[#units + 1] = "party" .. i end end
		for _, u in ipairs(units) do
			if UnitExists(u) then
				local n, r = UnitName(u)
				local full = GetUnitName and GetUnitName(u, true)
				add("%-7s UnitName %s realm %s | GetUnitName %s | key %s", u, q(n), q(r), q(full),
					q(SP and SP.RemoveRealmName and full and SP:RemoveRealmName(full)))
			end
		end
		if SP and SP.player then
			local me = SP.player
			local sample = "ASSIGN " .. me .. " 1 3"
			add("sample %s -> name %s", q(sample), q(string.match(sample, "^ASSIGN (.+) (%d+) (%d+)$")))
			if SP.EncodeESAssign then
				local es = SP:EncodeESAssign(me, "Tank Person")
				local a2, b2 = SP:DecodeESAssign(es, me)
				add("sample %s -> shaman %s target %s", q(es), q(a2), q(b2))
			end
		end
		-- the keys real traffic produced: a sender whose key differs from the roster
		-- key above is the one whose assignments and leader checks fail
		local function keys(t)
			local out = {}
			if type(t) == "table" then for k in pairs(t) do out[#out + 1] = q(k) end end
			table.sort(out)
			return #out > 0 and table.concat(out, ", ") or "none"
		end
		local seen = SP and SP.seenSenderKeys
		if seen and next(seen) then
			for key, received in pairs(seen) do
				add("message sender: key %s (arrived as %s)  leader %s  shaman data %s", q(key), q(received),
					tostring(SP.CheckLeader and SP:CheckLeader(key)), tostring(SP.AllShamans and SP.AllShamans[key] ~= nil))
			end
		else
			add("message senders: none seen this session")
		end
		add("shaman data keys (AllShamans): %s", keys(SP and SP.AllShamans))
		add("Windfury report keys: %s", keys(SP and SP.WindfuryRangeData))
		return ShowCopyWindow("ShamanPower names", table.concat(lines, "\n"))
	end
	if msg == "ready" then
		local lines = (ShamanPower and ShamanPower.ReadyRemindersDiag and ShamanPower:ReadyRemindersDiag())
			or { "Ready Reminders module not loaded" }
		return ShowCopyWindow("ShamanPower ready reminders probe", table.concat(lines, "\n"))
	end
	if msg == "auratest" or msg == "auratest off" then
		-- Which slot filter shape matches a SECRET aura? Four engine containers at
		-- screen center, each with a different filter, each showing an icon+count
		-- when it matches. Run out of restriction (all should show something), then
		-- under the restriction: the ones that still show name the working shape.
		if msg == "auratest off" then
			for i = 1, 4 do local c = _G["SPAuraTest" .. i] if c then c:Hide() end end
			return
		end
		if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer") end
		local ids = ShamanPower and ShamanPower.ShieldAuraSpellIDs or { 324, 24398, 52127, 192106 }
		local idsMap = {}
		for _, id in ipairs(ids) do idsMap[id] = true end
		local modes = {
			{ label = "ids list", filter = "HELPFUL|PLAYER", cf = { includeSpellIDs = ids } },
			{ label = "ids map",  filter = "HELPFUL|PLAYER", cf = { includeSpellIDs = idsMap } },
			{ label = "no ids",   filter = "HELPFUL|PLAYER" },
			{ label = "HELPFUL",  filter = "HELPFUL" },
		}
		local out = {}
		for i, m in ipairs(modes) do
			local name = "SPAuraTest" .. i
			local c = _G[name]
			if not c then
				local ok, cc = pcall(CreateFrame, "AuraContainer", name, UIParent, "CustomAuraContainerTemplate")
				if not ok then out[#out + 1] = name .. " create failed: " .. tostring(cc) break end
				c = cc
				c:SetSize(48, 48)
				c:SetPoint("CENTER", UIParent, "CENTER", (i - 2.5) * 64, 140)
				local bg = c:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(c); bg:SetColorTexture(0, 0, 0, 0.5)
				local lbl = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); lbl:SetPoint("TOP", c, "BOTTOM", 0, -2); lbl:SetText(m.label)
				local opts = {
					initializeFrame = function(b)
						b:ClearAllPoints(); b:SetAllPoints(c)
						local icon = b:CreateTexture(nil, "ARTWORK"); icon:SetAllPoints(b); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						pcall(b.SetIcon, b, icon)
						local carrier = CreateFrame("Frame", nil, b); carrier:SetAllPoints(b)
						local count = carrier:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
						pcall(b.SetApplicationCount, b, count, {})
					end,
				}
				if m.cf then opts.candidateFilters = m.cf end
				local okA, err = pcall(c.AddAuraSlot, c, "t", m.filter, opts)
				out[#out + 1] = string.format("%s (%s): AddAuraSlot=%s%s", name, m.label, tostring(okA), okA and "" or (" " .. tostring(err)))
				pcall(c.SetUnit, c, "player")
				pcall(c.UpdateAllAuras, c)
			end
			c:Show()
		end
		print("|cff0070ddShamanPower:|r " .. table.concat(out, " | "))
		print("|cff0070ddShamanPower:|r four aura test squares above screen center (labels under them). /spdiag auratest off hides them.")
		return
	end
	if msg == "sbtest" then
		-- Does a StatusBar CUT its texture at the fill line or SQUEEZE it? Two 64px
		-- bars at screen center wearing the Bloodlust icon at 50%: cut = half an
		-- icon, squeeze = a whole icon flattened into half the bar.
		local tex = "Interface\\Icons\\Spell_Nature_BloodLust"
		for i, orient in ipairs({ "VERTICAL", "HORIZONTAL" }) do
			local name = "SPProbeSB" .. i
			local sb = _G[name] or CreateFrame("StatusBar", name, UIParent)
			sb:SetSize(64, 64)
			sb:SetPoint("CENTER", UIParent, "CENTER", (i - 1) * 90 - 45, 0)
			sb:SetStatusBarTexture(tex)
			sb:SetOrientation(orient)
			sb:SetReverseFill(orient == "VERTICAL")
			sb:SetMinMaxValues(0, 1)
			sb:SetValue(0.5)
			local bg = sb.bg or sb:CreateTexture(nil, "BACKGROUND")
			bg:SetAllPoints(sb); bg:SetColorTexture(0, 0, 0, 0.6); sb.bg = bg
			sb:Show()
		end
		print("|cff0070ddShamanPower:|r two StatusBars at screen center (vertical from top, horizontal) at 50%. Screenshot them; /spdiag sbtest off hides them.")
		return
	end
	if msg == "sbtest off" then
		for i = 1, 2 do local sb = _G["SPProbeSB" .. i] if sb then sb:Hide() end end
		return
	end
	if msg == "cdbar" then
		local out = {}
		local function say(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
		local SP = ShamanPower
		say("=== ShamanPower cooldown bar under restriction  %s ===", date and date("%H:%M:%S") or "")
		say("restrictions %s   regime=%s   AnyRestrictionActive=%s   GetSpellCooldownDuration=%s   SetCooldownFromDurationObject=%s",
			SPR(), tostring(SPCompat.secretsRegime), tostring(SPCompat.AnyRestrictionActive and SPCompat.AnyRestrictionActive()),
			tostring(C_Spell and type(C_Spell.GetSpellCooldownDuration)), tostring(type(CreateFrame("Cooldown").SetCooldownFromDurationObject)))
		say("cdbarSweepStyle=%s  showSweep opt=%s  showBars opt=%s", tostring(SP.opt.cdbarSweepStyle), tostring(SP.opt.cdbarShowSweep), tostring(SP.opt.cdbarShowProgressBars))
		for key, e in pairs(SPCompat.shadowCooldowns or {}) do
			say("shadow cooldown [%s]: start=%s duration=%s remaining=%s", tostring(key), tostring(e.start), tostring(e.duration),
				(e.start and e.duration) and string.format("%.1f", (e.start + e.duration) - GetTime()) or "-")
		end
		for i, btn in ipairs(SP.cooldownButtons or {}) do
			if btn.spellType == "cooldown" then
				local ok, cd = pcall(C_Spell.GetSpellCooldown, btn.spellID)
				local okd, dur = pcall(C_Spell.GetSpellCooldownDuration, btn.spellID)
				local w = btn.cooldown
				local wStart, wDur = "-", "-"
				if w and w.GetCooldownTimes then local okt, s, d = pcall(w.GetCooldownTimes, w) if okt then wStart, wDur = SPV(s), SPV(d) end end
				say("[%d] %s (%s): shown=%s  isActive=%s isOnGCD=%s isEnabled=%s  durationObj=%s  _engineCDSpell=%s  widget: shown=%s times=%s/%s hideNumbers=%s",
					i, tostring(btn.spellName or (GetSpellInfo and GetSpellInfo(btn.spellID))), tostring(btn.spellID), tostring(btn:IsShown()),
					ok and type(cd) == "table" and SPV(cd.isActive) or ("err " .. tostring(cd)), ok and type(cd) == "table" and SPV(cd.isOnGCD) or "-",
					ok and type(cd) == "table" and SPV(cd.isEnabled) or "-", okd and type(dur) or ("err " .. tostring(dur)), tostring(btn._engineCDSpell),
					tostring(w and w:IsShown()), wStart, wDur, tostring(w and w.GetHideCountdownNumbers and w:GetHideCountdownNumbers()))
			end
		end
		local sb = SP.shieldButton
		if sb then
			local c = sb.chargeContainer
			local s = SP.shadowShield
			say("shield button: container=%s shown=%s unit=%s   cache: has=%s charges=%s engineCount=%s   model: %s", tostring(c ~= nil),
				tostring(c and c:IsShown()), tostring(c and c.GetUnit and c:GetUnit()), tostring(SP.shieldCache and SP.shieldCache.hasShield),
				tostring(SP.shieldCache and SP.shieldCache.shieldCharges), tostring(SP.shieldCache and SP.shieldCache.engineCount),
				s and string.format("%s charges=%s remaining=%.0f", tostring(s.name), tostring(s.charges), (s.start + s.duration) - GetTime()) or "-")
			if c then
				local kids = { c:GetChildren() }
				say("  container children=%d (sizes/positions of engine containers are secret and not printed)", #kids)
				for i, k in ipairs(kids) do
					local okS, shown = pcall(k.IsShown, k)
					local okT, typ = pcall(k.GetObjectType, k)
					local okF, forb = pcall(k.IsForbidden, k)
					say("  child %d: type=%s shown=%s forbidden=%s regions=%s", i, okT and tostring(typ) or "?", okS and SPV(shown) or ("err " .. tostring(shown)),
						okF and tostring(forb) or "?", (function() local okR, n = pcall(function() return select("#", k:GetRegions()) end) return okR and tostring(n) or "?" end)())
				end
			end
		end
		do
			local f = SP.shieldChargeFrames or {}
			local pf, ef = f.player, f.earth
			local tok = SP.EarthShieldTargetToken and SP:EarthShieldTargetToken() or "n/a"
			if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
				local parts = {}
				for _, id in ipairs({ 974, 24398, 408510, 324 }) do
					local nm = SPCompat.SpellName(id)
					if nm then
						local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", nm, "HELPFUL")
						parts[#parts + 1] = string.format("%s=%s", nm, (ok and not issecretvalue(a) and type(a) == "table") and (SPV(a.spellId) .. " x" .. SPV(a.applications) .. " src=" .. SPV(a.sourceUnit)) or "none")
					end
				end
				say("own shield auras by name (readable only): %s", table.concat(parts, "  "))
			end
			say("earth shield tracking: target=%s guid=%s charges=%s token=%s  esSpellName=%s", tostring(SP.esTrackedTarget), tostring(SP.esTrackedTargetGUID),
				tostring(SP.esTrackedCharges), tostring(tok), tostring(SP.GetESSpellName and SP:GetESSpellName()))
			say("charge displays: player frame shown=%s engine=%s engineShown=%s unit=%s | earth frame shown=%s engine=%s engineShown=%s unit=%s",
				tostring(pf and pf:IsShown()), tostring(pf and pf.engine ~= nil), tostring(pf and pf.engine and pf.engine:IsShown()), tostring(pf and pf.engineUnit),
				tostring(ef and ef:IsShown()), tostring(ef and ef.engine ~= nil), tostring(ef and ef.engine and ef.engine:IsShown()), tostring(ef and ef.engineUnit))
		end
		ShowCopyWindow("ShamanPower cooldown bar probe", table.concat(out, "\n"))
		return
	end
	if msg == "popout" then
		-- Pop-out frame geometry vs the saved position record (drift diagnosis)
		local out = {}
		local function say(fmt, ...) out[#out + 1] = string.format(fmt, ...) end
		local SP = ShamanPower
		local ok, pw, ph = pcall(GetPhysicalScreenSize)
		say("=== ShamanPower pop-out geometry  %s ===", date and date("%H:%M:%S") or "")
		say("UIParent %.0fx%.0f  effScale %.4f   physical %sx%s   poppedOutDefaultScale=%s",
			UIParent:GetWidth(), UIParent:GetHeight(), UIParent:GetEffectiveScale(), tostring(ok and pw), tostring(ok and ph),
			tostring(SP and SP.opt and SP.opt.poppedOutDefaultScale))
		local frames = SP and SP.poppedOutFrames or {}
		local any = false
		for key, f in pairs(frames) do
			any = true
			local cx, cy = f:GetCenter()
			local s = f:GetScale()
			local pt, rel, rp, x, y = f:GetPoint()
			say("[%s] shown=%s scale=%.3f eff=%.4f size=%.0fx%.0f clamped=%s", key, tostring(f:IsShown()), s, f:GetEffectiveScale(),
				f:GetWidth(), f:GetHeight(), tostring(f:IsClampedToScreen()))
			say("    center raw=(%.1f,%.1f) in UIParent units=(%.1f,%.1f)   point=%s rel=%s %s x=%.1f y=%.1f",
				cx or 0, cy or 0, (cx or 0) * s, (cy or 0) * s, tostring(pt), rel and (rel.GetName and rel:GetName() or "?") or "nil", tostring(rp), x or 0, y or 0)
			local rec = SP.opt and SP.opt.poppedOutPositions and SP.opt.poppedOutPositions[key]
			if rec and rec.anchor then
				say("    saved record: anchor=%s x=%.1f y=%.1f", rec.anchor, rec.x or 0, rec.y or 0)
			elseif rec then
				say("    saved LEGACY: point=%s relPoint=%s x=%.1f y=%.1f", tostring(rec.point), tostring(rec.relPoint), rec.x or 0, rec.y or 0)
			else
				say("    saved: none")
			end
			local st = SP.opt and SP.opt.poppedOutSettings and SP.opt.poppedOutSettings[key]
			say("    settings: scale=%s opacity=%s hideFrame=%s", tostring(st and st.scale), tostring(st and st.opacity), tostring(st and st.hideFrame))
		end
		if not any then say("(no pop-out frames)") end
		ShowCopyWindow("ShamanPower pop-out geometry", table.concat(out, "\n"))
		return
	end
	if msg == "hideswipe" then if SPProbeCD then SPProbeCD:Hide() end return end
	if msg == "force" or msg == "force 1" or msg == "force on" or msg == "force 0" or msg == "force off" then
		-- The forced-restriction cvar must be set from the chat line, not from addon
		-- code: a tainted cvar write taints every Blizzard frame that later reads
		-- the restriction state (BuffFrame errors on secret counts for the rest of
		-- the session). So print the untainted command instead of calling SetCVar.
		local on = not (msg == "force 0" or msg == "force off")
		local okv, v = pcall(GetCVar, "addonCombatRestrictionsForced")
		print(string.format("|cff0070ddShamanPower:|r addonCombatRestrictionsForced is %s. Type this yourself (untainted):  |cffffd100/console addonCombatRestrictionsForced %s|r   then /spdiag combat%s",
			okv and tostring(v) or "?", on and "1" or "0", on and "" or "   (a /reload afterwards clears any taint left from earlier runs)"))
		if not on and SPCompat.ClearIfUnrestricted then C_Timer.After(0, SPCompat.ClearIfUnrestricted) end
		return
	end
	local out = {}
	local function say(fmt, ...)
		local line = select("#", ...) > 0 and string.format(fmt, ...) or fmt
		out[#out + 1] = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		print("|cff3fa9f5SPDiag|r " .. line)
	end

	local v, build, bdate, iface = GetBuildInfo()
	say("=== ShamanPower beta diagnostics (compat build %s) ===", SPCompat.BUILD or "?")
	say("version %s build %s (%s)  interface |cffffd100%s|r", tostring(v), tostring(build), tostring(bdate), tostring(iface))
	local projects = {}
	for k, val in pairs(_G) do
		if type(k) == "string" and k:find("^WOW_PROJECT") then projects[#projects + 1] = k .. "=" .. tostring(val) end
	end
	table.sort(projects)
	say("projects: %s", table.concat(projects, "  "))
	say("player %s  realm '%s'  locale %s", tostring(UnitName("player")), tostring(GetNormalizedRealmName and GetNormalizedRealmName() or "?"), tostring(GetLocale()))

	say("--- API surface (old globals / modern namespaces) ---")
	say("GetSpellInfo %s  UnitBuff %s  GetSpellCooldown %s  GetSpellBookItemName %s", exists(rawget(_G, "GetSpellInfo")), exists(rawget(_G, "UnitBuff")), exists(rawget(_G, "GetSpellCooldown")), exists(rawget(_G, "GetSpellBookItemName")))
	say("C_Spell %s  C_UnitAuras %s  C_SpellBook %s  C_AddOns %s  C_Item %s  C_NamePlate %s", exists(C_Spell), exists(C_UnitAuras), exists(C_SpellBook), exists(C_AddOns), exists(C_Item), exists(C_NamePlate))
	say("GetTotemInfo %s  GetWeaponEnchantInfo %s  GetNumTalentTabs %s  CastSequence-macros: CreateMacro %s", exists(rawget(_G, "GetTotemInfo")), exists(rawget(_G, "GetWeaponEnchantInfo")), exists(rawget(_G, "GetNumTalentTabs")), exists(rawget(_G, "CreateMacro")))
	say("InterfaceOptions_AddCategory %s  Settings.RegisterAddOnCategory %s  FauxScrollFrame_Update %s", exists(rawget(_G, "InterfaceOptions_AddCategory")), exists(Settings and Settings.RegisterAddOnCategory), exists(rawget(_G, "FauxScrollFrame_Update")))
	local okC, cv = pcall(GetCVar, "ActionButtonUseKeyDown")
	say("ActionButtonUseKeyDown cvar = %s (secure buttons register AnyUp+AnyDown and let the template pick)", okC and tostring(cv) or "absent")

	say("--- day-one unknowns (these decide whether today's fixes were load-bearing) ---")
	local okD, dv = pcall(GetCVarBool, "loadDeprecationFallbacks")
	say("loadDeprecationFallbacks = %s  -> if false, the spellbook globals below are OUR shims, not Blizzard's",
		okD and tostring(dv) or "absent")
	say("IsSpellKnown %s  IsPlayerSpell %s  IsSpellKnownOrOverridesKnown %s  FindSpellBookSlotBySpellID %s",
		exists(rawget(_G, "IsSpellKnown")), exists(rawget(_G, "IsPlayerSpell")),
		exists(rawget(_G, "IsSpellKnownOrOverridesKnown")), exists(rawget(_G, "FindSpellBookSlotBySpellID")))
	say("C_SpellBook.IsSpellKnown %s  .IsSpellInSpellBook %s  .FindSpellBookSlotForSpell %s",
		exists(C_SpellBook and C_SpellBook.IsSpellKnown), exists(C_SpellBook and C_SpellBook.IsSpellInSpellBook),
		exists(C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell))

	-- SpellExists vs a bare name lookup. Any row where they disagree is a spell
	-- the old code got wrong: "name nil / exists yes" was being dropped,
	-- "name ok / exists no" was being offered but is unobtainable.
	say("SpellExists vs GetSpellInfo (disagreement is the whole point of the helper):")
	for _, e in ipairs({
		{ 974,    "Earth Shield r1" },      { 408514, "Earth Shield fvr" },
		{ 408510, "Water Shield fvr" },     { 24398,  "Water Shield tbc" },
		{ 16166,  "Elemental Mastery" },    { 25908,  "Tranquil Air" },
		{ 425336, "Rage of Farseer" },      { 437009, "Totemic Projection" },
		{ 30706,  "Totem of Wrath" },       { 16190,  "Mana Tide" },
	}) do
		local nm = GetSpellInfo(e[1])
		local ex = SPCompat.SpellExists(e[1])
		say("  %-20s %-7d name=%-18s exists=%s%s", e[2], e[1], tostring(nm), tostring(ex),
			((nm ~= nil) ~= (ex == true)) and "   |cffffd100<- differs|r" or "")
	end

	say("earthShieldExists = %s   ESTrackerUnavailable = %s   ESTrackerLoaded = %s",
		tostring(SPCompat.earthShieldExists), tostring(ShamanPower and ShamanPower.ESTrackerUnavailable),
		tostring(ShamanPower and ShamanPower.ESTrackerLoaded))
	local tds = ShamanPower and ShamanPower.TotemDestroySupported and ShamanPower:TotemDestroySupported()
	say("TotemDestroySupported = %s  DestroyTotem %s  (this feature has never run in game - verify it)",
		tostring(tds), exists(rawget(_G, "DestroyTotem")))

	-- Saved-variable persistence. bootCount rising across reloads means saved
	-- variables ARE coming back and any "my settings reset" is our problem;
	-- stuck at 1 means the client is not loading them and no addon can help.
	say("--- saved variables ---")
	say("raw SV at ADDON_LOADED = %s   bootCount %s -> %s   last session %s",
		tostring(SPCompat.svBefore), tostring(SPCompat.svBootWas), tostring(SPCompat.svBootNow),
		tostring(SPCompat.svLastSession))
	local dbOK = ShamanPower and ShamanPower.db and ShamanPower.db.profile
	say("AceDB profile '%s'   setupDone %s   global.lastSeenVersion %s",
		tostring(ShamanPower and ShamanPower.db and ShamanPower.db:GetCurrentProfile()),
		tostring(dbOK and ShamanPower.db.profile.setupDone),
		tostring(ShamanPower and ShamanPower.db and ShamanPower.db.global and ShamanPower.db.global.lastSeenVersion))
	if SPCompat.svBootNow == 1 and SPCompat.svBefore == "nil" then
		say("  |cffe5534bbootCount is 1 and the table was absent: saved variables did NOT load.|r")
		say("  Reload once and run this again - if it is still 1, nothing addon-side can fix it.")
	end

	local snip = SPCompat.SecureSnippetsWork()
	say("secure snippets compile = %s  (probe marker %s)%s", tostring(snip), tostring(SPCompat.snippetProbeMarked),
		snip and "" or ("   |cffe5534bflyout hover/secure show-hide is OFF|r  (" .. tostring(SPCompat.SecureSnippetError()) .. ")"))
	if not snip then
		say("  ^ RestrictedExecution.lua:22 captured loadstring_untainted as nil, so every snippet")
		say("    body dies at its line 79. Cause unknown and engine-side: that Blizzard file is")
		say("    byte-identical to retail's, where the same snippets compile and in-combat flyouts")
		say("    work. Flyouts fall back to plain scripts, out of combat only. /spflyout secure")
		say("    forces the secure path back on to re-test after a client patch.")
	end

	say("--- Midnight restriction probes ---")
	say("namespaces present (shared client exports these EVERYWHERE - presence alone is NOT a restriction):")
	say("  issecretvalue %s  C_Secrets %s  C_RestrictedActions %s  InChatMessagingLockdown %s", exists(rawget(_G, "issecretvalue")), exists(rawget(_G, "C_Secrets")), exists(rawget(_G, "C_RestrictedActions")), exists(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown))
	local secretBehavior = "n/a"
	if rawget(_G, "issecretvalue") then
		local okS, vS = pcall(issecretvalue, UnitHealth("player"))
		secretBehavior = okS and tostring(vS) or ("err: " .. tostring(vS))
	end
	local lockBehavior = "n/a"
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		local okL, vL = pcall(C_ChatInfo.InChatMessagingLockdown)
		lockBehavior = okL and tostring(vL) or ("err: " .. tostring(vL))
	end
	say("BEHAVIOR (this is the real test): issecretvalue(UnitHealth) = |cffffd100%s|r (false = nothing is secret)   InChatMessagingLockdown() = |cffffd100%s|r (false/nil = comms open)", secretBehavior, lockBehavior)
	-- Registering the combat log is a forbidden protected action on this client
	-- in AND out of combat (measured: the ADDON_ACTION_FORBIDDEN popup, not a Lua
	-- error, so pcall reports "ok"). This diagnostic used to try it whenever no
	-- restriction was active, and so popped the dialog itself. Report the
	-- client's own answer instead of provoking it.
	local okR, restricted = pcall(function() return C_CombatLog and C_CombatLog.IsCombatLogRestricted and C_CombatLog.IsCombatLogRestricted() end)
	say("Combat log: C_CombatLog.IsCombatLogRestricted() = |cffffd100%s|r  (true = closed; registering CLEU is a forbidden action here, so it is not attempted)", okR and tostring(restricted) or ("err: " .. tostring(restricted)))
	say("secrets regime detected at load = |cffffd100%s|r   C_Secrets.HasSecretRestrictions() = %s   restrictions now (0=Combat 1=Encounter 2=M+ 3=PvP 4=Map 5=Chat): %s",
		tostring(SPCompat.secretsRegime), tostring(SPC("HasSecretRestrictions")), SPR())
	do
		-- Forever = Mainline game type "Camelot" (Meorawr): find whatever the client exposes to tell game types apart
		local hits = {}
		for k, v in pairs(_G) do
			if type(k) == "string" and (k:find("CAMELOT") or k:find("Camelot") or k:find("GAME_TYPE") or k:find("GameType")) then
				hits[#hits + 1] = k .. "=" .. tostring(type(v) == "table" and "table" or v)
			end
		end
		if Enum then
			for k, v in pairs(Enum) do
				if type(k) == "string" and (k:find("GameType") or k:find("GameMode") or k:find("GameRule") or k:find("Camelot")) then
					local keys = {}
					if type(v) == "table" then for kk in pairs(v) do keys[#keys + 1] = tostring(kk) end end
					table.sort(keys)
					hits[#hits + 1] = "Enum." .. k .. "{" .. table.concat(keys, ",") .. "}"
				end
			end
		end
		local gr = rawget(_G, "C_GameRules")
		local grFns = {}
		if type(gr) == "table" then for k in pairs(gr) do grFns[#grFns + 1] = tostring(k) end table.sort(grFns) end
		say("game-type probes: %s", #hits > 0 and table.concat(hits, "  ") or "no CAMELOT/GameType/GameMode/GameRule globals or enums")
		say("  C_GameRules: %s", #grFns > 0 and table.concat(grFns, ", ") or "absent")
		if type(gr) == "table" then
			local function call(n) local f = gr[n]; if not f then return "n/a" end local ok, v = pcall(f) return ok and tostring(v) or ("err: " .. tostring(v)) end
			local modes = {}
			if Enum and type(Enum.GameMode) == "table" then
				for k, v in pairs(Enum.GameMode) do if type(v) == "number" then modes[#modes + 1] = k .. "=" .. v end end
				table.sort(modes)
			end
			say("  active game mode: GetActiveGameMode()=%s  IsStandard()=%s  IsPlunderstorm()=%s   Enum.GameMode: %s",
				call("GetActiveGameMode"), call("IsStandard"), call("IsPlunderstorm"), table.concat(modes, " "))
		end
	end
	say("totem slot secrecy flags (ShouldTotemSlotBeSecret 1-4): %s %s %s %s", tostring(SPC("ShouldTotemSlotBeSecret", 1)),
		tostring(SPC("ShouldTotemSlotBeSecret", 2)), tostring(SPC("ShouldTotemSlotBeSecret", 3)), tostring(SPC("ShouldTotemSlotBeSecret", 4)))
	do
		local cdf = CreateFrame("Cooldown")
		local sbf = CreateFrame("StatusBar")
		local okAC = pcall(CreateFrame, "AuraContainer")
		say("engine timer pipeline (secret-safe display path): GetTotemDuration %s  Cooldown:SetCooldownFromDurationObject %s  StatusBar:SetTimerDuration %s  C_Spell.GetSpellCooldownDuration %s",
			exists(rawget(_G, "GetTotemDuration")), exists(cdf.SetCooldownFromDurationObject), exists(sbf.SetTimerDuration),
			exists(C_Spell and C_Spell.GetSpellCooldownDuration))
		say("  C_DurationUtil.CreateDurationTextBinding %s  C_CurveUtil %s  SetAlphaFromBoolean %s  AuraContainer frame type %s",
			exists(C_DurationUtil and C_DurationUtil.CreateDurationTextBinding), exists(rawget(_G, "C_CurveUtil")),
			exists(UIParent.SetAlphaFromBoolean), okAC and "|cff4cc776yes|r" or "|cffe5534bNO|r")
		local function cvar(n) local okc, v = pcall(GetCVar, n) return okc and tostring(v) or "err" end
		say("forced-restriction test cvars (nil = absent): addonCombatRestrictionsForced %s  addonEncounterRestrictionsForced %s  addonChatRestrictionsForced %s",
			cvar("addonCombatRestrictionsForced"), cvar("addonEncounterRestrictionsForced"), cvar("addonChatRestrictionsForced"))
	end
	if C_Secrets and C_Secrets.GetSpellAuraSecrecy then
		local mainline = SPCompat.FOREVER
		local ids = { 324, mainline and 408510 or 24398, mainline and 408514 or 974,
			8512, 8143, 3599, 2484, 5675, 8075, 20608, 2825, 16190 }
		local parts = {}
		for _, id in ipairs(ids) do
			parts[#parts + 1] = string.format("%d:a%s/c%s", id, tostring(SPC("GetSpellAuraSecrecy", id)), tostring(SPC("GetSpellCooldownSecrecy", id)))
		end
		say("per-spell secrecy flags (0=NeverSecret 1=AlwaysSecret 2=Contextual; a=aura c=cooldown) LS WS ES WF Tremor Searing Earthbind ManaSpring SoE Reinc BL MT: %s", table.concat(parts, "  "))
	end

	say("secret-value guards this session: totem %d  cooldown %d  aura %d  (combatDataSecret=%s; counts only grow in combat on a restricted client)",
		SPCompat.secretHits.totem, SPCompat.secretHits.cooldown, SPCompat.secretHits.aura, tostring(SPCompat.combatDataSecret))

	say("--- Spell data sweep (name = in game data; nil = absent) ---")
	for _, row in ipairs(SPELL_SWEEP) do
		local name = GetSpellInfo and GetSpellInfo(row[1])
		say("%d %s -> %s", row[1], row[2], name and ("|cff4cc776" .. name .. "|r") or "|cffe5534bnil|r")
	end

	say("--- Totems (drop some first for real data) ---")
	if GetTotemInfo then
		for slot = 1, 4 do
			local have, name, start, dur = GetTotemInfo(slot)
			say("slot %d: %s %s dur %s", slot, SPV(have), SPV(name), SPV(dur))
		end
		if ShamanPower and ShamanPower.GetElementTotemInfo then
			local names = { "Earth", "Fire", "Water", "Air" }
			for element = 1, 4 do
				local have, name, _, _, _, slot = ShamanPower:GetElementTotemInfo(element)
				say("resolver %s: %s %s (slot %s)", names[element], tostring(have), tostring(name), tostring(slot))
			end
			say("dynamicTotemSlots (cast-order fill detected) = %s", tostring(ShamanPower.dynamicTotemSlots))
			if ShamanPower.shadowTotems then
				local parts = {}
				for element = 1, 4 do
					local e = ShamanPower.shadowTotems[element]
					parts[#parts + 1] = string.format("%s=%s", names[element], e and string.format("%s slot%s %.0fs/%ds", tostring(e.name), tostring(e.slot), GetTime() - (e.startTime or 0), e.duration or 0) or "-")
				end
				say("shadow totem model (own casts; used while totems are secret): %s", table.concat(parts, "  "))
			end
		end
	end

	-- Keep the client's tooltip text intact for diagnostics. English-only labels
	-- cannot tell us whether a translated tooltip contains an element requirement.
	do
		local lines, how = {}, "n/a"
		if C_TooltipInfo and C_TooltipInfo.GetSpellByID then
			local okT, data = pcall(C_TooltipInfo.GetSpellByID, 8512)   -- Windfury Totem R1
			if okT and data and data.lines then
				how = "C_TooltipInfo"
				for _, l in ipairs(data.lines) do
					local txt = l.leftText
					if type(txt) ~= "string" or (issecretvalue and issecretvalue(txt)) then
						txt = l.args and l.args[2] and l.args[2].stringVal
					end
					if type(txt) == "string" and not (issecretvalue and issecretvalue(txt)) and txt ~= "" then lines[#lines + 1] = txt end
				end
			end
		end
		if #lines == 0 and GameTooltip and GameTooltip.SetSpellByID then
			how = "GameTooltip scan"
			local tt = _G["ShamanPowerDiagTooltip"] or CreateFrame("GameTooltip", "ShamanPowerDiagTooltip", UIParent, "GameTooltipTemplate")
			tt:SetOwner(UIParent, "ANCHOR_NONE")
			pcall(tt.SetSpellByID, tt, 8512)
			for i = 1, tt:NumLines() do
				local fs = _G["ShamanPowerDiagTooltipTextLeft" .. i]
				local txt = fs and fs:GetText()
				if type(txt) == "string" and not (issecretvalue and issecretvalue(txt)) and txt ~= "" then lines[#lines + 1] = txt end
			end
			tt:Hide()
		end
		say("totem tooltip (spell 8512, via %s): %d readable lines", how, #lines)
		for i, txt in ipairs(lines) do say("  %d: %s", i, txt) end
	end

	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		local res = C_ChatInfo.RegisterAddonMessagePrefix("SHPWRDIAG")
		local names = { [0] = "Success", [1] = "DuplicatePrefix (already registered - also fine)", [2] = "InvalidPrefix", [3] = "TooManyPrefixes" }
		local decoded = (res == true and "true (Success, classic bool)") or names[res] or tostring(res)
		say("addon message prefix register -> %s (|cffffd100%s|r)", tostring(res), decoded)
	end

	ShamanPowerErrorLog = ShamanPowerErrorLog or {}
	ShamanPowerErrorLog.diag = table.concat(out, "\n")
	ShowCopyWindow("ShamanPower Diagnostics", ShamanPowerErrorLog.diag)
	print("|cff3fa9f5SPDiag|r report opened in a copy window (also saved to ShamanPowerErrorLog - log out to flush to disk).")
end

-- ---------------------------------------------------------------------------
-- /spperf stress [seconds] - what would a 40-player raid cost ShamanPower?
-- A solo player cannot make 40 raid members change auras, cast and send
-- messages, so this driver injects that load, at raid-like rates, into
-- ShamanPower's OWN event handlers only: the handlers ShamanPower registered
-- through AceEvent (the core and its AceBucket buckets), and module event
-- frames that registered themselves with SPCompat.StressRegister. Blizzard's
-- frames are never called (that would taint them). Raid unit tokens do not
-- exist solo, so aura and unit reads come back empty: this measures dispatch
-- and filtering cost - exactly what event filtering changes - not the cost of
-- real aura contents. Costs nothing while it is not running.
-- ---------------------------------------------------------------------------
local stressFrames = setmetatable({}, { __mode = "k" })

-- A module calls this once for each frame that registers game events.
function SPCompat.StressRegister(frame, label)
	if frame then stressFrames[frame] = label or "frame" end
end
-- this file's own listener, made further up before StressRegister existed (the
-- /sptrace logger is left out on purpose: the pretend raid would fill its log)
if SPCompat._imbueEvents then SPCompat.StressRegister(SPCompat._imbueEvents, "core (imbue cache)") end

local STRESS_RATES = {        -- injected events per second
	aura = 400,                -- UNIT_AURA over raid1-40, party1-4, player, target, nameplate1-20
	castDone = 70,             -- UNIT_SPELLCAST_SUCCEEDED from raid members
	castSent = 30,             -- UNIT_SPELLCAST_SENT
	commSP = 10,               -- CHAT_MSG_ADDON "SHPWR" WFBUFF from 35 other ShamanPower users
	commOther = 8,             -- CHAT_MSG_ADDON from other addons (boss mods and the like)
	pet = 1,                   -- UNIT_PET
	roster = 4,                -- GROUP_ROSTER_UPDATE, first 3 seconds only (a raid forming)
}
local STRESS_UNIT_EVENTS = { UNIT_AURA = true, UNIT_SPELLCAST_SUCCEEDED = true, UNIT_SPELLCAST_SENT = true, UNIT_PET = true }

local function StartStress()
	local SP = ShamanPower
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	local registry = AceEvent and AceEvent.events and AceEvent.events.events
	local units = {}
	for i = 1, 40 do units[#units + 1] = "raid" .. i end
	for i = 1, 4 do units[#units + 1] = "party" .. i end
	units[#units + 1] = "player"; units[#units + 1] = "target"
	for i = 1, 20 do units[#units + 1] = "nameplate" .. i end
	local raidUnits = {}
	for i = 1, 40 do raidUnits[i] = "raid" .. i end
	local senders = {}
	for i = 1, 35 do senders[i] = "Stressraider" .. i .. "-Stress" end
	local auraInfo = { isFullUpdate = true }    -- shared and never changed: no garbage per event
	local CAST_GUID = "Cast-3-0-0-0-133-0000000000"

	local st = {
		counts = { aura = 0, castDone = 0, castSent = 0, commSP = 0, commOther = 0, pet = 0, roster = 0 },
		acc = { aura = 0, castDone = 0, castSent = 0, commSP = 0, commOther = 0, pet = 0, roster = 0 },
		idx = { aura = 0, cast = 0, comm = 0, pet = 0 },
		cost = {},             -- [receiver label] = { calls, ms, kb }
		errors = 0, firstError = nil, t = 0,
	}
	local targets = {}         -- reused for every event: { handler, self, label }
	local function timed(label, fn, a, event, ...)
		local c = st.cost[label]
		if not c then c = { calls = 0, ms = 0, kb = 0 }; st.cost[label] = c end
		local m0, t0 = collectgarbage("count"), debugprofilestop()
		local ok, err
		if a ~= nil then ok, err = pcall(fn, a, event, ...) else ok, err = pcall(fn, event, ...) end
		local dt, dm = debugprofilestop() - t0, collectgarbage("count") - m0
		c.calls, c.ms = c.calls + 1, c.ms + dt
		if dm > 0 then c.kb = c.kb + dm end
		if not ok then st.errors = st.errors + 1; st.firstError = st.firstError or (label .. ": " .. tostring(err)) end
	end
	local function deliver(event, unit, ...)
		local n = 0
		-- the core's AceEvent handlers and its AceBucket buckets (bucket.object is the addon)
		local list = registry and rawget(registry, event)
		if list then
			for obj, fn in pairs(list) do
				if obj == SP or (type(obj) == "table" and rawget(obj, "object") == SP) then
					n = n + 1
					local t = targets[n] or {}; targets[n] = t
					t[1], t[2], t[3] = fn, nil, (obj == SP) and "core (AceEvent)" or "core (bucket)"
				end
			end
		end
		-- module frames that registered for stress, with the unit filter the game would apply
		for frame, label in pairs(stressFrames) do
			local reg, u1, u2 = frame:IsEventRegistered(event)
			if reg and (not STRESS_UNIT_EVENTS[event] or (u1 == nil and u2 == nil) or u1 == unit or u2 == unit) then
				local h = frame:GetScript("OnEvent")
				if h then
					n = n + 1
					local t = targets[n] or {}; targets[n] = t
					t[1], t[2], t[3] = h, frame, label
				end
			end
		end
		for i = 1, n do
			local t = targets[i]
			timed(t[3], t[1], t[2], event, unit, ...)
		end
	end

	local MAX_PER_FRAME = 200
	local function due(kind, elapsed, rate)
		local a = st.acc[kind] + elapsed * rate
		local k = math.floor(a)
		if k > MAX_PER_FRAME then k = MAX_PER_FRAME end
		st.acc[kind] = a - k
		return k
	end
	-- its own frame (not one of the measured subsystems), made once and reused by every run
	SPCompat._stressDriver = SPCompat._stressDriver or CreateFrame("Frame")
	local driver = SPCompat._stressDriver
	driver:SetScript("OnUpdate", function(_, elapsed)
		st.t = st.t + elapsed
		local ix, c = st.idx, st.counts
		for _ = 1, due("aura", elapsed, STRESS_RATES.aura) do
			ix.aura = ix.aura % #units + 1
			deliver("UNIT_AURA", units[ix.aura], auraInfo)
			c.aura = c.aura + 1
		end
		for _ = 1, due("castDone", elapsed, STRESS_RATES.castDone) do
			ix.cast = ix.cast % 40 + 1
			deliver("UNIT_SPELLCAST_SUCCEEDED", raidUnits[ix.cast], CAST_GUID, 133)
			c.castDone = c.castDone + 1
		end
		for _ = 1, due("castSent", elapsed, STRESS_RATES.castSent) do
			ix.cast = ix.cast % 40 + 1
			deliver("UNIT_SPELLCAST_SENT", raidUnits[ix.cast], "", CAST_GUID, 133)
			c.castSent = c.castSent + 1
		end
		for _ = 1, due("commSP", elapsed, STRESS_RATES.commSP) do
			ix.comm = ix.comm % 35 + 1
			deliver("CHAT_MSG_ADDON", "SHPWR", (ix.comm % 3 == 0) and "WFBUFF 0" or "WFBUFF 1", "RAID", senders[ix.comm])
			c.commSP = c.commSP + 1
		end
		for _ = 1, due("commOther", elapsed, STRESS_RATES.commOther) do
			ix.comm = ix.comm % 35 + 1
			deliver("CHAT_MSG_ADDON", (ix.comm % 2 == 0) and "D5" or "BigWigs", "V^12345^stress", "RAID", senders[ix.comm])
			c.commOther = c.commOther + 1
		end
		for _ = 1, due("pet", elapsed, STRESS_RATES.pet) do
			ix.pet = ix.pet % 40 + 1
			deliver("UNIT_PET", raidUnits[ix.pet])
			c.pet = c.pet + 1
		end
		if st.t <= 3 then   -- a raid forming: a short burst of roster changes
			for _ = 1, due("roster", elapsed, STRESS_RATES.roster) do
				deliver("GROUP_ROSTER_UPDATE")
				c.roster = c.roster + 1
			end
		end
	end)

	function st:Stop()
		driver:SetScript("OnUpdate", nil)
		-- the fake senders' Windfury reports would otherwise sit there until they expire
		-- (and in the sender list /spdiag names prints)
		local function dropFakes(t)
			if type(t) ~= "table" then return end
			for name in pairs(t) do
				if type(name) == "string" and name:find("^Stressraider") then t[name] = nil end
			end
		end
		if SP then dropFakes(SP.WindfuryRangeData); dropFakes(SP.seenSenderKeys) end
	end

	function st:Report(window)
		local c = self.counts
		local total = 0
		for _, v in pairs(c) do total = total + v end
		print(string.format("  |cffffd200stress|r: %d events injected in %.1f s (aura %.0f/s, cast %.0f/s, comm %.0f/s [ShamanPower %d, other addons %d], roster %d, pet %d)",
			total, window, c.aura / window, (c.castDone + c.castSent) / window, (c.commSP + c.commOther) / window, c.commSP, c.commOther, c.roster, c.pet))
		print("  stress: measures dispatch and filtering cost; aura contents are empty solo (raid units do not exist).")
		print("  stress does NOT cover real raid token delivery (which unit events a real raid sends, and to which listeners) or other players (their clients, what they send and when).")
		print("  stress: listeners that did not register with it are not measured either, so this is not a 40-player sign-off.")
		local rows = {}
		for label, r in pairs(self.cost) do rows[#rows + 1] = { label = label, r = r } end
		table.sort(rows, function(a, b) return a.r.ms > b.r.ms end)
		local ms, kb = 0, 0
		print("  stress handler cost (injected events only, per receiver):")
		for _, row in ipairs(rows) do
			local r = row.r
			ms, kb = ms + r.ms, kb + r.kb
			print(string.format("    %-28s calls=%-6d %.2f ms (%.4f ms/call)  alloc %.1f KB", row.label, r.calls, r.ms, r.calls > 0 and r.ms / r.calls or 0, r.kb))
		end
		print(string.format("  stress total: %.2f ms = %.3f%% of the window, alloc %.1f KB (%.2f KB/s)", ms, ms / (window * 10), kb, kb / window))
		-- the same rows added up per module: a build that splits a module's listener
		-- into several frames ("core (AceEvent)" -> "core (auras)", "core (casts)" ...)
		-- moves work between rows, so compare these sums between builds, not rows
		local byModule, modules = {}, {}
		for _, row in ipairs(rows) do
			local m = row.label:match("^(.-) %(") or row.label
			local s = byModule[m]
			if not s then s = { name = m, calls = 0, ms = 0, kb = 0 }; byModule[m] = s; modules[#modules + 1] = s end
			s.calls, s.ms, s.kb = s.calls + row.r.calls, s.ms + row.r.ms, s.kb + row.r.kb
		end
		table.sort(modules, function(a, b) return a.ms > b.ms end)
		print("  stress per module (its rows added up; compare these between builds):")
		for _, s in ipairs(modules) do
			print(string.format("    %-28s calls=%-6d %.2f ms  alloc %.1f KB", s.name, s.calls, s.ms, s.kb))
		end
		-- the combat log is not injected (it cannot be faked safely): say who listens to it
		local clog = 0
		for frame in pairs(stressFrames) do if frame:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED") then clog = clog + 1 end end
		local clist = registry and rawget(registry, "COMBAT_LOG_EVENT_UNFILTERED")
		if clist then for obj in pairs(clist) do if obj == SP then clog = clog + 1 end end end
		print(string.format("  stress: %d ShamanPower handler(s) listen to the combat log right now (not injected; a raid fight sends ~1500 events/s).", clog))
		if self.errors > 0 then
			print(string.format("  |cffff4040stress: %d handler error(s)|r - first: %s", self.errors, tostring(self.firstError)))
		end
	end

	return st
end

-- ---------------------------------------------------------------------------
-- /spperf [seconds]  - where does the time and the garbage go?
-- Wraps every subsystem of the central update loop for a few seconds and reports
-- calls, milliseconds and kilobytes allocated per subsystem, the addon's memory
-- growth over the window, and the client's own profiler numbers when it has them.
-- Costs nothing while it is not running.
-- ---------------------------------------------------------------------------
SLASH_SPPERF1 = "/spperf"
SlashCmdList["SPPERF"] = function(msg)
	local SP = ShamanPower
	local us = SP and SP.updateSystem
	if not (us and us.subsystems) then print("spperf: no update system") return end
	if SP._perfRunning then print("spperf: already running") return end
	local stressMode = false
	msg = strtrim(strlower(msg or ""))
	if msg:find("^stress") then stressMode = true; msg = msg:gsub("^stress%s*", "") end
	if stressMode and IsInGroup() then
		-- refused before anything is wrapped: the fake roster changes run the real
		-- roster code, which would send real ShamanPower messages to your group
		print("|cff00ccffspperf|r stress runs solo only: leave your group first (the pretend raid would send real messages to it).")
		return
	end
	local secs = tonumber(msg) or 10
	if secs < 2 then secs = 2 elseif secs > 120 then secs = 120 end
	SP._perfRunning = true

	local stats, originals = {}, {}
	for name, sys in pairs(us.subsystems) do
		local cb = sys.callback
		local st = { calls = 0, ms = 0, kb = 0, enabled = sys.enabled, asleep = sys.asleep, interval = sys.interval }
		stats[name], originals[name] = st, cb
		sys.callback = function()
			local m0, t0 = collectgarbage("count"), debugprofilestop()
			cb()
			local dt, dm = debugprofilestop() - t0, collectgarbage("count") - m0
			st.ms = st.ms + dt
			if dm > 0 then st.kb = st.kb + dm end   -- a negative delta is a GC step, not an allocation
			st.calls = st.calls + 1
		end
	end

	-- the methods those loops spend their time in (wrapped on the addon table, so only
	-- calls made as SP:Method() are seen; nested time is counted in both caller and callee)
	local FUNCS = { "GetElementTotemInfo", "GetActivePulsingTotem", "UpdatePulseGlow", "UpdatePoppedOutPulse", "UpdateTotemProgressBars",
		"UpdatePoppedOutProgressBars", "UpdateActiveTotemOverlays", "UpdateTotemCooldowns", "UpdateTotemBarOpacity", "UpdateDynamicTotemIcons",
		"UpdateCompactTotems", "UpdateReadyReminders", "UpdateCooldownButtons", "UpdateShieldChargeDisplays", "UpdatePartyRangeDots",
		"UpdatePlayerTotemRange", "UpdateRangeCounters" }
	-- plus every event handler (AceEvent calls SP[EVENT_NAME], looked up at call time)
	for key, value in pairs(SP) do
		if type(key) == "string" and type(value) == "function" and key:find("^[A-Z][A-Z0-9_]+$") then FUNCS[#FUNCS + 1] = key end
	end
	local fstats, forig = {}, {}
	for _, fname in ipairs(FUNCS) do
		local fn = rawget(SP, fname)
		if type(fn) == "function" then
			local st = { calls = 0, ms = 0, kb = 0 }
			fstats[fname], forig[fname] = st, fn
			SP[fname] = function(...)
				local m0, t0 = collectgarbage("count"), debugprofilestop()
				local a, b, c, d, e, f, g, h = fn(...)
				local dt, dm = debugprofilestop() - t0, collectgarbage("count") - m0
				st.ms = st.ms + dt; st.calls = st.calls + 1
				if dm > 0 then st.kb = st.kb + dm end
				return a, b, c, d, e, f, g, h
			end
		end
	end

	local addons = {}
	local n = (C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)()
	local getInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
	for i = 1, n do
		local name = getInfo(i)
		if type(name) == "string" and name:find("^ShamanPower") then addons[#addons + 1] = name end
	end
	UpdateAddOnMemoryUsage()
	local mem0 = {}
	for _, a in ipairs(addons) do mem0[a] = GetAddOnMemoryUsage(a) end
	local lua0, t0 = collectgarbage("count"), GetTime()
	local pass0 = us.pass or 0
	print(string.format("|cff00ccffspperf|r measuring for %d s ... (combat=%s)", secs, tostring(InCombatLockdown())))
	local stress
	if stressMode then
		if InCombatLockdown() then print("|cff00ccffspperf|r stress in combat: real events add to the numbers, so they will be noisier.") end
		print("|cff00ccffspperf|r stress: pretending to be in a 40-player raid (auras, casts, addon messages, a roster change burst) ...")
		stress = StartStress()
	end

	C_Timer.After(secs, function()
		for name, sys in pairs(us.subsystems) do
			if originals[name] then sys.callback = originals[name] end
		end
		for fname, fn in pairs(forig) do SP[fname] = fn end
		if stress then stress:Stop() end
		SP._perfRunning = nil
		-- every line goes to chat and to the saved report list (ShamanPowerDB.global.perfLog,
		-- the last 20 runs), so a run can be read back from the saved variables after a reload
		local lines = {}
		local function say(text)
			print(text)
			lines[#lines + 1] = (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
		end
		local window = GetTime() - t0
		UpdateAddOnMemoryUsage()   -- before the report below builds its own strings
		local memNow, luaNow = {}, collectgarbage("count")
		for _, a in ipairs(addons) do memNow[a] = GetAddOnMemoryUsage(a) end
		local rows = {}
		for name, st in pairs(stats) do rows[#rows + 1] = { name = name, st = st } end
		table.sort(rows, function(a, b) return a.st.ms > b.st.ms end)
		say(string.format("|cff00ccffspperf|r %.1f s window. Subsystems (central update loop;"
			.. " zz = on, asleep until its events wake it):", window))
		local totalMs, totalKb = 0, 0
		for _, r in ipairs(rows) do
			local st = r.st
			totalMs, totalKb = totalMs + st.ms, totalKb + st.kb
			say(string.format("  %-16s %s every %.2fs  calls=%d  %.2f ms total (%.3f ms/call)  alloc %.1f KB (%.2f KB/s)",
				r.name, st.enabled and (st.asleep and "zz " or "ON ") or "off", st.interval or 0, st.calls, st.ms,
				st.calls > 0 and st.ms / st.calls or 0, st.kb, st.kb / window))
		end
		say(string.format("  subsystems total: %.2f ms = %.3f%% of the window, alloc %.1f KB (%.2f KB/s)", totalMs, totalMs / (window * 10), totalKb, totalKb / window))
		-- the loop's frame stops (no OnUpdate at all) while every subsystem is off or asleep
		say(string.format("  update loop ran on %d frames (%.1f a second; the game drew %.0f a second)",
			(us.pass or 0) - pass0, ((us.pass or 0) - pass0) / window, GetFramerate and GetFramerate() or 0))
		local frows = {}
		for fname, st in pairs(fstats) do if st.calls > 0 then frows[#frows + 1] = { name = fname, st = st } end end
		table.sort(frows, function(a, b) return a.st.ms > b.st.ms end)
		say("  Methods (time includes whatever they call):")
		for _, r in ipairs(frows) do
			say(string.format("    %-28s calls=%-5d %.2f ms (%.4f ms/call)  alloc %.1f KB", r.name, r.st.calls, r.st.ms, r.st.ms / r.st.calls, r.st.kb))
		end
		for _, a in ipairs(addons) do
			local now = memNow[a]
			local grew = now - (mem0[a] or now)
			if math.abs(grew) > 0.5 or a == "ShamanPower" then
				say(string.format("  memory %-32s %.0f KB  (%+.1f KB over the window, %+.2f KB/s)", a, now, grew, grew / window))
			end
		end
		say(string.format("  whole Lua heap: %+.1f KB over the window", luaNow - lua0))
		if C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric then
			local M = Enum.AddOnProfilerMetric
			for _, a in ipairs(addons) do
				local ok, recent = pcall(C_AddOnProfiler.GetAddOnMetric, a, M.RecentAverageTime)
				local ok2, peak = pcall(C_AddOnProfiler.GetAddOnMetric, a, M.PeakTime)
				local ok3, session = pcall(C_AddOnProfiler.GetAddOnMetric, a, M.SessionAverageTime)
				if ok and type(recent) == "number" and (recent > 0.005 or a == "ShamanPower") then
					say(string.format("  client profiler %-28s recent %.3f ms/frame  session %.3f  peak %.2f", a, recent, ok3 and session or 0, ok2 and peak or 0))
				end
			end
		end
		if stress then stress:Report(window) end
		say("|cff00ccffspperf|r done. Anything NOT in the subsystem list (event handlers, module OnUpdates) shows only in the memory / client profiler lines.")
		local g = SP.db and SP.db.global
		if type(g) == "table" then
			g.perfLog = type(g.perfLog) == "table" and g.perfLog or {}
			table.insert(g.perfLog, { at = date and date("%Y-%m-%d %H:%M:%S") or "", secs = secs, stress = stress and true or nil,
				combat = InCombatLockdown() and true or nil, group = (IsInRaid() and "raid") or (IsInGroup() and "party") or "solo",
				project = WOW_PROJECT_ID, lines = lines })
			while #g.perfLog > 20 do table.remove(g.perfLog, 1) end
		end
	end)
end
