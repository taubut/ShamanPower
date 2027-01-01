-- ============================================================================
-- Cooldown Announce: tell the group when you use Mana Tide (or Bloodlust /
-- Heroism where the game has them), warn them shortly before it is back, answer
-- "tide?" in group chat with the time left, show the Mana Tide call on your
-- own screen when a group member asks for it, and, when you die, say whether
-- Reincarnation is ready.
--
-- Everything is event driven: one C_Timer per cast for the "ready soon" line,
-- nothing polls. Every chat send is optional, off by default, and never fires
-- while the game has chat messaging locked down. Shamans only.
--
-- WoW: Forever hides party / raid chat from addons while
-- C_ChatInfo.InChatMessagingLockdown() is true (the event payload is secret),
-- and SendChatMessage is restricted then too: both are checked before use.
-- ============================================================================

-- "First Surname" on WoW: Forever (SPCompat.UnitName); other clients unchanged
local UnitName = (SPCompat and SPCompat.UnitName) or UnitName
local SP = ShamanPower
if not SP then return end
if select(2, UnitClass("player")) ~= "SHAMAN" then return end

local FOREVER = (SPCompat.FOREVER)
local GetCD = (SPCompat and SPCompat.GetSpellCooldown) or GetSpellCooldown
local secret = issecretvalue or function() return false end

-- (3.0.9.20, denko on Discord 11-22: "the Mana Tide announcer in party chat, sometimes it just wont say anything") The
-- last few announcements and what became of each (sent, or why not), for the support code (ShamanPowerSupportCode.lua
-- Z.state), and how many of your casts came with the spell hidden (then nothing can tell which spell it was). Plain
-- values only. An announcement the game kept out of group chat is said in your own chat (blocked, below).
local LOG_MAX = 8
SP.AnnounceLog = SP.AnnounceLog or { list = {}, hidden = 0 }
local function logAnnounce(kind, spellName, result, detail)
	local L = SP.AnnounceLog.list
	local _, inst = IsInInstance()
	L[#L + 1] = { at = math.floor(GetTime()), kind = kind, spell = spellName, result = result,
		detail = detail and tostring(detail):sub(1, 120) or nil, combat = InCombatLockdown() and true or nil, inst = inst }
	while #L > LOG_MAX do table.remove(L, 1) end
end

-- The cooldowns we speak about, by name (every rank shares it). Bloodlust and
-- Heroism only where the client has them.
local SPELLS = {
	{ key = "manatide",  id = 16190, opt = "manaTide" },
	{ key = "bloodlust", id = 2825,  opt = "bloodlust", lust = true },
	{ key = "heroism",   id = 32182, opt = "bloodlust", lust = true },
}
local function hasLust()
	if SPCompat and SPCompat.HasBloodlust then return SPCompat.HasBloodlust() end
	return not FOREVER
end
local byName = {}
for _, s in ipairs(SPELLS) do
	s.name = GetSpellInfo(s.id)
	if s.name then byName[s.name] = s end
end
local MANA_TIDE = SPELLS[1]

local DEFAULTS = {
	announceUse = false,
	useText = "{spell} used!",
	announceSoon = false,
	soonSeconds = 30,
	soonText = "{spell} ready in {sec} s.",
	withName = false,
	channel = "group",
	manaTide = true,
	bloodlust = true,
	reply = false,
	triggers = "tide, mana tide, mtt",
	replyReadyText = "{spell} is ready.",
	replyCooldownText = "{spell} ready in {sec} s.",
	replyThrottle = 10,
	localCall = false,
	reincarnation = false,
	deathReadyText = "{spell} is ready.",
	deathCooldownText = "{spell} ready in {time}.",
	deathNotReadyText = "{spell} is not ready.",
}
-- the support code (/sp support) reports only what differs from these
SP.SUPPORT_PROFILE_DEFAULTS = SP.SUPPORT_PROFILE_DEFAULTS or {}
SP.SUPPORT_PROFILE_DEFAULTS.announce = DEFAULTS

local function cfg()
	local o = SP.opt
	if not o then return DEFAULTS end
	if not o.announce then o.announce = {} end
	local a = o.announce
	for k, v in pairs(DEFAULTS) do
		if a[k] == nil then a[k] = v end
	end
	return a
end

local function fill(text, spell, sec, timeText)
	text = tostring(text or "")
	text = text:gsub("{spell}", spell or "")
	text = text:gsub("{sec}", sec and tostring(sec) or "")
	text = text:gsub("{time}", timeText or "")
	return text
end

-- {time}: "42 min", or "50 s" in the last minute (rounded up, so it never says 0)
local function timeText(sec)
	sec = math.ceil(sec)
	if sec >= 60 then return math.ceil(sec / 60) .. " min" end
	return sec .. " s"
end

-- Include My Character's Name: the group announcements start with it ("Srumar: ...")
local function withName(text)
	if not cfg().withName then return text end
	local me = UnitName("player")
	if type(me) ~= "string" or secret(me) or me == "" then return text end
	return me .. ": " .. text
end

-- ---------------------------------------------------------------------------
-- Chat out
-- ---------------------------------------------------------------------------
local function chatLocked()
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
		local ok, locked = pcall(C_ChatInfo.InChatMessagingLockdown)
		if ok and locked == true then return true end
	end
	return false
end

local function groupChannel()
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid() then return "RAID" end
	if IsInGroup() then return "PARTY" end
	return nil
end

-- true, "sent"; or false and why: "empty", "nogroup" (not in a group), "off", "locked" (the game's chat lockdown),
-- "noapi", "refused" (the game turned the message down; its error third)
local function send(msg, channel)
	if not msg or msg == "" then return false, "empty" end
	if not channel then return false, "nogroup" end
	if SP:IsOff() then return false, "off" end   -- switched off: a "ready soon" timer from before says nothing
	if chatLocked() then return false, "locked" end
	local fn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not fn then return false, "noapi" end
	local ok, err = pcall(fn, msg, channel)
	if not ok then return false, "refused", err end
	return true, "sent"
end

-- (3.0.9.20) the game kept an announcement out of group chat: said in your own chat, so it isn't silently missing
local function blocked(why, spellName)
	local what = "Your " .. (spellName or "cooldown") .. " announcement didn't go out: "
	if why == "locked" then
		SP:Print(what .. "the game doesn't let addons post in group chat during this fight.")
	elseif why == "refused" then
		SP:Print(what .. "the game turned the chat message down.")
	end
end

local function announceChannel()
	-- the game only lets addons /say inside instances; the group is the default
	if cfg().channel == "say" and IsInInstance() then return "SAY" end   -- outside, /say from an addon is blocked
	return groupChannel()
end

-- ---------------------------------------------------------------------------
-- Time left on a cooldown, as plain numbers: the compat shim answers from its
-- own cast record while the game hides cooldowns (combat on Forever).
-- ---------------------------------------------------------------------------
local function remainingOn(spellName)
	if not spellName or not GetCD then return nil end
	local ok, start, duration = pcall(GetCD, spellName)
	if not ok or type(start) ~= "number" or type(duration) ~= "number" then return nil end
	if secret(start) or secret(duration) then return nil end
	if start <= 0 or duration <= 2.5 then return 0 end   -- ready (a GCD is not a cooldown)
	local left = start + duration - GetTime()
	if left < 0 then left = 0 end
	return left
end

local function knows(spell)
	if not spell then return false end
	if spell == MANA_TIDE and SP.manaTideCallPractice then return true end   -- /sp calltest
	return SPCompat.KnowsSpellID(spell.id)
end

-- ---------------------------------------------------------------------------
-- Cast: "used" now, and one timer for "ready in N s"
-- ---------------------------------------------------------------------------
local soonGen = {}   -- [spell key] = generation; a newer cast cancels an older timer

local function baseLength(spellID)
	if not GetSpellBaseCooldown then return nil end
	local ok, ms = pcall(GetSpellBaseCooldown, spellID)
	if ok and type(ms) == "number" and not secret(ms) and ms > 2500 then return ms / 1000 end
	return nil
end

local function scheduleSoon(spell, castAt, spellID, gen, tries)
	local a = cfg()
	local lead = tonumber(a.soonSeconds) or 30
	local left = remainingOn(spell.name)
	if not left or left <= 0 then
		-- nothing readable yet (the cooldown lands just after the cast event): use the spell data
		local len = baseLength(spellID)
		if not len then return end
		left = castAt + len - GetTime()
	end
	if left <= lead + 1 then return end   -- a cooldown shorter than the warning: nothing to warn about
	C_Timer.After(left - lead, function()
		if soonGen[spell.key] ~= gen then return end
		local c = cfg()
		if not c.announceSoon then return end
		local now = remainingOn(spell.name)
		if now and now <= 0 then return end   -- reset early: it is already ready
		if now and now > lead + 1.5 and (tries or 0) < 3 then
			-- the real cooldown turned out longer than first read: try again at the right time
			scheduleSoon(spell, castAt, spellID, gen, (tries or 0) + 1)
			return
		end
		local sec = math.floor((now or lead) + 0.5)
		local ok, why, err = send(withName(fill(c.soonText, spell.name, sec)), announceChannel())
		logAnnounce("soon", spell.name, why, err)
		if not ok then blocked(why, spell.name) end
	end)
end

local function onCast(spellID)
	if SP:IsOff() then return end
	if secret(spellID) then   -- (3.0.9.20) counted: which spell it was can't be told
		local Lg = SP.AnnounceLog
		Lg.hidden = (Lg.hidden or 0) + 1
		Lg.hiddenAt = math.floor(GetTime())
		return
	end
	if type(spellID) ~= "number" then return end
	local name = GetSpellInfo(spellID)
	local spell = name and byName[name]
	if not spell then return end
	if spell.lust and not hasLust() then return end
	local a = cfg()
	if not a[spell.opt] then return end
	if a.announceUse then
		local ok, why, err = send(withName(fill(a.useText, spell.name)), announceChannel())
		logAnnounce("use", spell.name, why, err)
		if not ok then blocked(why, spell.name) end
	end
	if a.announceSoon then
		local castAt = GetTime()
		soonGen[spell.key] = (soonGen[spell.key] or 0) + 1
		local gen = soonGen[spell.key]
		-- a moment later, so the cooldown the cast started is readable (or recorded)
		C_Timer.After(0.3, function()
			if soonGen[spell.key] == gen then scheduleSoon(spell, castAt, spellID, gen, 0) end
		end)
	end
end

-- ---------------------------------------------------------------------------
-- (3.0.9.26, gegelaspi12 on CurseForge 12-20) Death: one line saying whether
-- Reincarnation is ready, or how long until it is
-- ---------------------------------------------------------------------------
local REINCARNATION, ANKH = 20608, 17030

-- "ready", "cooling" plus the seconds left, "notready" (no Ankh, or WoW: Forever hides how long is left), or "unknown".
-- Read like the Cooldown Bar reads it: the game's never-secret flag where it has one (SPCompat.CooldownRunning), the
-- time from the compat shim, which answers from its own record while the numbers are hidden. On WoW: Forever "ready"
-- comes only from the flag: the shim says 0 when it has no record (after a loading screen or a /reload), and the flag
-- has no answer while the numbers are hidden and the spell is active (its cooldown, or just the global one).
local function reincarnationState(name)
	if not SP:AnkhNotNeeded() and (GetItemCount(ANKH) or 0) == 0 then return "notready" end
	local running
	if SPCompat.CooldownRunning then
		local ok, r = pcall(SPCompat.CooldownRunning, REINCARNATION, "now")
		if ok and type(r) == "boolean" then running = r end
	end
	if running == false then return "ready" end
	local left = remainingOn(name)
	if left and left > 0 then return "cooling", left end
	if running == nil and not FOREVER and left == 0 then return "ready" end   -- Anniversary: plain numbers
	if running == nil and FOREVER then return "unknown" end
	return "notready"
end

local deathGen = 0
local function onDeath(again)
	if SP:IsOff() then return end
	local a = cfg()
	if not a.reincarnation then return end
	if not SPCompat.KnowsSpellID(REINCARNATION) then return end
	local name = GetSpellInfo(REINCARNATION) or "Reincarnation"
	local state, left = reincarnationState(name)
	if state == "unknown" and not again then
		-- maybe only the global cooldown: a dead player casts nothing, so 1.6 s later the flag says ready or cooling.
		-- One line per death: this read decides, and a still-unknown state is "not ready".
		deathGen = deathGen + 1
		local gen = deathGen
		C_Timer.After(1.6, function() if deathGen == gen then onDeath(true) end end)
		return
	end
	local msg
	if state == "ready" then
		msg = fill(a.deathReadyText, name)
	elseif state == "cooling" then
		msg = fill(a.deathCooldownText, name, math.ceil(left), timeText(left))
	else
		msg = fill(a.deathNotReadyText, name)
	end
	local ok, why, err = send(withName(msg), announceChannel())
	logAnnounce("death", name, why, err)
	if not ok then blocked(why, name) end
end

-- ---------------------------------------------------------------------------
-- Chat in: trigger words
-- ---------------------------------------------------------------------------
local CHAT_CHANNEL = {
	CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY",
	CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID",
	CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT", CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT",
}

local parsedFrom, parsedTriggers = nil, {}
local function triggers()
	local raw = cfg().triggers or ""
	if raw ~= parsedFrom then
		parsedFrom, parsedTriggers = raw, {}
		for part in raw:gmatch("[^,]+") do
			local word = strlower(strtrim(part))
			if word ~= "" then
				parsedTriggers[#parsedTriggers + 1] = word
			end
		end
	end
	return parsedTriggers
end

-- Lua's %w only recognizes ASCII. Read the entire neighboring UTF-8 character
-- so translated trigger words work, without splitting a multibyte character.
-- Keep the original ASCII behavior: punctuation and underscores are separators.
local function triggerWordAt(text, at)
	local byte = text:byte(at)
	if not byte then return false end
	while byte >= 128 and byte < 192 and at > 1 do
		at = at - 1; byte = text:byte(at)
	end
	if byte < 128 then return text:sub(at, at):match("%w") ~= nil end
	local length
	if byte >= 0xC2 and byte <= 0xDF then length = 2
	elseif byte >= 0xE0 and byte <= 0xEF then length = 3
	elseif byte >= 0xF0 and byte <= 0xF4 then length = 4 end
	if not length then return false end
	local value = byte - (length == 2 and 192 or length == 3 and 224 or 240)
	for i = 1, length - 1 do
		local tail = text:byte(at + i)
		if not tail or tail < 128 or tail >= 192 then return false end
		value = value * 64 + tail - 128
	end
	if (length == 3 and value < 0x800) or (length == 4 and value < 0x10000)
		or value > 0x10FFFF or (value >= 0xD800 and value <= 0xDFFF) then return false end
	-- Spaces, punctuation and symbols commonly surrounding localized chat words.
	return not (value <= 0xBF or value == 0xD7 or value == 0xF7 or value == 0x1680 or value == 0x180E
		or value >= 0x2000 and value <= 0x206F or value >= 0x20A0 and value <= 0x20CF
		or value >= 0x2190 and value <= 0x2BFF or value >= 0x2E00 and value <= 0x2E7F
		or value >= 0x3000 and value <= 0x303F or value >= 0xFE10 and value <= 0xFE1F
		or value >= 0xFE30 and value <= 0xFE6F or value == 0xFEFF
		or value >= 0xFF01 and value <= 0xFF0F or value >= 0xFF1A and value <= 0xFF20
		or value >= 0xFF3B and value <= 0xFF40 or value >= 0xFF5B and value <= 0xFF65
		or value >= 0x1F000 and value <= 0x1FAFF)
end

local function mentionsTrigger(text)
	local lower = strlower(text)
	for _, word in ipairs(triggers()) do
		local from = 1
		while true do
			local first, last = lower:find(word, from, true)
			if not first then break end
			-- Whole words only: "tide" matches "tide pls", not "tides" or "stride".
			if triggerWordAt(lower, first) and not triggerWordAt(lower, first - 1)
				and triggerWordAt(lower, last) and not triggerWordAt(lower, last + 1) then return true end
			from = first + 1
		end
	end
	return false
end

local lastReplyAt, lastCallAt = 0, 0

-- The on-screen call needs the Raid Cooldowns module (it draws the alert).
local function localCallOn(a)
	return a.localCall and SP.RaidCooldownsLoaded and SP.ShowManaTideAlert ~= nil
end

-- Another ShamanPower shaman's own lines ("Mana Tide Totem used!", a ready-in
-- reply) have "tide" in them but are not requests: answering them would call
-- Mana Tide on your screen and trade replies in raid chat after every
-- announce. Only a line that IS one of those messages (your wording or the
-- default one, any spell, any seconds) is skipped, so anyone, a shaman too,
-- can still ask.
local TEMPLATE_KEYS = { "useText", "soonText", "replyReadyText", "replyCooldownText" }
local builtFor, builtPatterns = {}, {}

local function escapePattern(s)
	return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function announcePatterns()
	local a = cfg()
	local stale = false
	for i, key in ipairs(TEMPLATE_KEYS) do
		if builtFor[i] ~= a[key] then stale = true; break end
	end
	if not stale then return builtPatterns end
	for i, key in ipairs(TEMPLATE_KEYS) do builtFor[i] = a[key] end
	builtPatterns = {}
	local seen = {}
	for _, source in ipairs({ a, DEFAULTS }) do
		for _, key in ipairs(TEMPLATE_KEYS) do
			local template = strtrim(tostring(source[key] or "")):lower()
			if template ~= "" then
				local escaped = escapePattern(template):gsub("{sec}", function() return "%d+" end)
				for _, spell in ipairs(SPELLS) do
					if spell.name then
						local name = escapePattern(spell.name:lower())
						local pattern = "^" .. escaped:gsub("{spell}", function() return name end) .. "$"
						if not seen[pattern] then
							seen[pattern] = true
							builtPatterns[#builtPatterns + 1] = pattern
						end
					end
				end
			end
		end
	end
	return builtPatterns
end

local function isAnnounceLine(text)
	local line = strtrim(text):lower()
	local named = line:match("^[^:]+:%s*(.+)$")   -- the same line with a name in front (Include My Character's Name)
	for _, pattern in ipairs(announcePatterns()) do
		if line:find(pattern) or (named and named:find(pattern)) then return true end
	end
	return false
end

-- /sptrace: why a group message did or did not get the tide reply / call
local function why(fmt, ...)
	if SPCompat and SPCompat.Trace then SPCompat.Trace("ANNOUNCE tide: " .. fmt, ...) end
end

local function onChat(event, text, sender)
	if SP:IsOff() then return why("ShamanPower is switched off") end
	local a = cfg()
	if not (a.reply or localCallOn(a)) then return why("reply and on-screen call both off") end
	if chatLocked() then return why("chat lockdown") end
	if type(text) ~= "string" or type(sender) ~= "string" or secret(text) or secret(sender) then
		return why("message or sender unreadable (secret %s/%s)", tostring(secret(text)), tostring(secret(sender)))
	end
	local short = strsplit("-", sender)
	if short == UnitName("player") then return why("own message") end   -- never answer yourself
	if not mentionsTrigger(text) then return why("no trigger word") end
	if isAnnounceLine(text) then return why("another shaman's announce line") end
	if not knows(MANA_TIDE) then return why("Mana Tide not known (/sp calltest fakes it)") end
	why("answering %s", tostring(short))
	local left = remainingOn(MANA_TIDE.name)
	local now = GetTime()
	if a.reply and now - lastReplyAt >= (tonumber(a.replyThrottle) or 10) then
		local msg
		if left and left > 0 then
			msg = fill(a.replyCooldownText, MANA_TIDE.name, math.ceil(left))
		else
			msg = fill(a.replyReadyText, MANA_TIDE.name)
		end
		local ok, sent, err = send(msg, CHAT_CHANNEL[event])
		logAnnounce("reply", MANA_TIDE.name, sent, err)
		if ok then lastReplyAt = now end
	end
	-- the Mana Tide call on your own screen, as if an assigned caller pressed the button
	if localCallOn(a) and (not left or left <= 0) and now - lastCallAt >= 5 then
		lastCallAt = now
		pcall(SP.ShowManaTideAlert, SP)
	end
end

-- ---------------------------------------------------------------------------
-- Events: registered only while a feature that needs them is on
-- ---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(ev, "Cooldown Announce") end
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
	if event == "UNIT_SPELLCAST_SUCCEEDED" then
		if a1 == "player" then onCast(a3) end
	elseif CHAT_CHANNEL[event] then
		onChat(event, a1, a2)
	elseif event == "PLAYER_DEAD" then
		onDeath()
	elseif event == "PLAYER_LOGIN" then
		SP:UpdateAnnounceEvents()
	end
end)
ev:RegisterEvent("PLAYER_LOGIN")

function SP:UpdateAnnounceEvents()
	local a = cfg()
	local on = not self:IsOff()   -- switched off: no events at all
	if on and (a.announceUse or a.announceSoon) then
		ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	else
		ev:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED")
	end
	for event in pairs(CHAT_CHANNEL) do
		if on and (a.reply or localCallOn(a)) then ev:RegisterEvent(event) else ev:UnregisterEvent(event) end
	end
	if on and a.reincarnation then ev:RegisterEvent("PLAYER_DEAD") else ev:UnregisterEvent("PLAYER_DEAD") end
end
SP:OnOnOff(function() SP:UpdateAnnounceEvents() end)

-- Shows every message with sample values in your own chat window only.
function SP:PreviewAnnounceMessages()
	local a = cfg()
	local mt = MANA_TIDE.name or "Mana Tide Totem"
	local lead = tonumber(a.soonSeconds) or 30
	local out = DEFAULT_CHAT_FRAME
	if not out then return end
	out:AddMessage("|cff0070ddShamanPower|r announce preview (only you see this):")
	out:AddMessage("  used: " .. withName(fill(a.useText, mt)))
	out:AddMessage("  ready soon: " .. withName(fill(a.soonText, mt, lead)))
	out:AddMessage("  reply, ready: " .. fill(a.replyReadyText, mt))
	out:AddMessage("  reply, cooling down: " .. fill(a.replyCooldownText, mt, 42))
	local rn = GetSpellInfo(REINCARNATION) or "Reincarnation"
	out:AddMessage("  died, Reincarnation ready: " .. withName(fill(a.deathReadyText, rn)))
	out:AddMessage("  died, cooling down: " .. withName(fill(a.deathCooldownText, rn, 2520, "42 min")))
	out:AddMessage("  died, not ready: " .. withName(fill(a.deathNotReadyText, rn)))
	local list = {}
	for part in (a.triggers or ""):gmatch("[^,]+") do local word = strtrim(part); if word ~= "" then list[#list + 1] = word end end
	out:AddMessage("  answers to: " .. (#list > 0 and table.concat(list, ", ") or "(no words set)"))
end

-- ---------------------------------------------------------------------------
-- Options: Modules > Cooldown Announce
-- ---------------------------------------------------------------------------
do
	local fluffy = SP.options and SP.options.args and SP.options.args.fluffy
	if fluffy and fluffy.args then
		local function get(key) return function() return cfg()[key] end end
		local function set(key) return function(_, v) cfg()[key] = v; SP:UpdateAnnounceEvents() end end
		local function textSet(key) return function(_, v)
			v = strtrim(v or "")
			if v == "" then v = DEFAULTS[key] end
			cfg()[key] = v
		end end
		local sendsOff = function() local a = cfg(); return not (a.announceUse or a.announceSoon) end
		-- the name and the channel go with the Reincarnation line too
		local nothingSent = function() local a = cfg(); return not (a.announceUse or a.announceSoon or a.reincarnation) end
		local reincarnationOff = function() return not cfg().reincarnation end
		fluffy.args.announce_section = {
			order = 18.5,
			name = "|cff0070ddCooldown Announce|r",
			type = "group",
			args = {
				forever_note = {
					order = 0.01, type = "description", width = "full",
					name = "|cffffa040Automatic replies may not work in dungeons and raids. Announcements stop while the game blocks chat.|r",
					hidden = function() return not FOREVER end,
				},
				desc = {
					order = 0.1, type = "description", width = "full",
					name = "Tell your group when you use Mana Tide" .. (hasLust() and " or Bloodlust / Heroism" or "") .. ", warn them shortly before it is back, and answer when someone asks for it in chat. When you die, tell them whether Reincarnation is ready. Everything here is off until you turn it on.",
				},
				hdr_announce = { order = 1, type = "header", name = "Announce to the Group" },
				announceUse = {
					order = 1.1, type = "toggle", width = "full", name = "Announce When I Use It",
					desc = "Say in group chat when you use one of the cooldowns below.",
					get = get("announceUse"), set = set("announceUse"),
				},
				useText = {
					order = 1.2, type = "input", width = "full", name = "Used Message",
					desc = "{spell} becomes the spell's name.",
					disabled = function() return not cfg().announceUse end,
					get = get("useText"), set = textSet("useText"),
				},
				announceSoon = {
					order = 1.3, type = "toggle", width = "full", name = "Announce Before It Is Ready",
					desc = "Tell your group a set number of seconds (Seconds Before) before the cooldown is ready. Works in combat when chat is available.",
					get = get("announceSoon"), set = set("announceSoon"),
				},
				soonSeconds = {
					order = 1.4, type = "range", name = "Seconds Before Ready", min = 5, max = 120, step = 5,
					disabled = function() return not cfg().announceSoon end,
					get = get("soonSeconds"), set = set("soonSeconds"),
				},
				soonText = {
					order = 1.5, type = "input", width = "full", name = "Ready Soon Message",
					desc = "{spell} becomes the spell's name, {sec} the seconds left.",
					disabled = function() return not cfg().announceSoon end,
					get = get("soonText"), set = textSet("soonText"),
				},
				withName = {
					order = 1.55, type = "toggle", width = "full", name = "Include My Character's Name",
					desc = function()
						local me = UnitName("player")
						if type(me) ~= "string" or secret(me) then me = "Thrall" end
						return "Puts your name in front of your announcements, like \"" .. me .. ": Mana Tide Totem used!\"."
					end,
					disabled = nothingSent,
					get = get("withName"), set = set("withName"),
				},
				channel = {
					order = 1.6, type = "select", name = "Chat Channel", width = 1.5,
					desc = "Group chat picks party, raid or instance chat by itself. The game only lets addons use /say inside instances.",
					values = { group = "Group chat", say = "Say (instances only)" },
					sorting = { "group", "say" },
					disabled = nothingSent,
					get = get("channel"), set = set("channel"),
				},
				manaTide = {
					order = 1.7, type = "toggle", name = "Mana Tide Totem", width = 1.2,
					disabled = sendsOff,
					get = get("manaTide"), set = set("manaTide"),
				},
				bloodlust = {
					order = 1.8, type = "toggle", name = "Bloodlust / Heroism", width = 1.2,
					hidden = function() return not hasLust() end,
					disabled = sendsOff,
					get = get("bloodlust"), set = set("bloodlust"),
				},
				reincarnation = {
					order = 1.85, type = "toggle", width = "full", name = "Announce Reincarnation When I Die",
					desc = "When you die, say in group chat whether Reincarnation is ready, or how long until it is. If the game keeps it out of group chat, a line in your own chat says so.",
					get = get("reincarnation"), set = set("reincarnation"),
				},
				deathReadyText = {
					order = 1.86, type = "input", width = "full", name = "Reincarnation Ready Message",
					desc = "{spell} becomes the spell's name.",
					disabled = reincarnationOff,
					get = get("deathReadyText"), set = textSet("deathReadyText"),
				},
				deathCooldownText = {
					order = 1.87, type = "input", width = "full", name = "Reincarnation Cooling Down Message",
					desc = "{spell} becomes the spell's name, {time} the time left (like 42 min), {sec} the seconds left.",
					disabled = reincarnationOff,
					get = get("deathCooldownText"), set = textSet("deathCooldownText"),
				},
				deathNotReadyText = {
					order = 1.88, type = "input", width = "full", name = "Reincarnation Not Ready Message",
					desc = function()
						local text = "Said when you have no Ankh"
						if FOREVER then text = text .. ", or when the game hides how long is left (some boss fights)" end
						return text .. ". {spell} becomes the spell's name."
					end,
					disabled = reincarnationOff,
					get = get("deathNotReadyText"), set = textSet("deathNotReadyText"),
				},
				hdr_reply = { order = 2, type = "header", name = "When Someone Asks" },
				reply = {
					order = 2.1, type = "toggle", width = "full", name = "Reply in Chat",
					desc = "Reply in the same chat when someone in your group uses a word below. Say whether Mana Tide is ready or how long is left. Wait between replies as set below. Ignore ShamanPower announcements and replies, but answer players asking for Mana Tide, including other shamans.",
					get = get("reply"), set = set("reply"),
				},
				localCall = {
					order = 2.2, type = "toggle", width = "full", name = "Show the Mana Tide Call on My Screen",
					desc = function()
						local text = "Show the Raid Cooldowns alert when anyone in your group asks for Mana Tide using a word below and it is ready. They do not need to be an assigned caller. Only you see the alert. Ignore ShamanPower announcements and replies."
						if not SP.RaidCooldownsLoaded then text = text .. "\n\n|cffffa040Turn on ShamanPower [Raid Cooldowns] in your AddOns list.|r" end
						return text
					end,
					disabled = function() return not SP.RaidCooldownsLoaded end,
					get = get("localCall"), set = set("localCall"),
				},
				triggers = {
					order = 2.3, type = "input", width = "full", name = "Words to Match",
					desc = "Separate words or phrases with commas. Capitalization doesn't matter: \"tide\" matches \"TIDE pls\" but not \"stride\".",
					disabled = function() local a = cfg(); return not (a.reply or localCallOn(a)) end,
					get = get("triggers"), set = textSet("triggers"),
				},
				replyReadyText = {
					order = 2.4, type = "input", width = "full", name = "Reply When Ready",
					desc = "{spell} becomes the spell's name.",
					disabled = function() return not cfg().reply end,
					get = get("replyReadyText"), set = textSet("replyReadyText"),
				},
				replyCooldownText = {
					order = 2.5, type = "input", width = "full", name = "Reply When Cooling Down",
					desc = "{spell} becomes the spell's name, {sec} the seconds left.",
					disabled = function() return not cfg().reply end,
					get = get("replyCooldownText"), set = textSet("replyCooldownText"),
				},
				replyThrottle = {
					order = 2.6, type = "range", name = "Seconds Between Replies", min = 5, max = 60, step = 1,
					disabled = function() return not cfg().reply end,
					get = get("replyThrottle"), set = set("replyThrottle"),
				},
				preview = {
					order = 3, type = "execute", width = "full", name = "Test Messages (Only You See Them)",
					desc = "Show example messages in your chat window. Nothing is sent to other players.",
					func = function() SP:PreviewAnnounceMessages() end,
				},
			},
		}
	end
end
