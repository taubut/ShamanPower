-- client: both
-- (3.0.9.26, gegelaspi12 on CurseForge 12-20: "a chat line when you die saying whether Reincarnation is ready, like the
-- Mana Tide line") Cooldown Announce > Announce Reincarnation When I Die, right under Mana Tide, off to start. When you
-- die, one line in group chat: ready, ready in N min / s, or not ready (no Ankh, or the game hides the time). It uses the
-- page's Chat Channel and Include My Character's Name, and a line the game keeps out of group chat is said in your own
-- chat, as the Mana Tide line does.
local SP = ShamanPower
local W, A = __sim.W, __sim.A
if not SP.UpdateAnnounceEvents then skip("no Cooldown Announce here (not a shaman)") end
local a = SP.opt.announce or {}
SP.opt.announce = a
local keep = { on = a.reincarnation, name = a.withName, use = a.announceUse, soon = a.announceSoon,
	inGroup = IsInGroup, inRaid = IsInRaid, send = C_ChatInfo.SendChatMessage, lock = C_ChatInfo.InChatMessagingLockdown,
	count = GetItemCount, kn = SPCompat.KnowsSpellID, running = SPCompat.CooldownRunning }

local defaults = SP.SUPPORT_PROFILE_DEFAULTS and SP.SUPPORT_PROFILE_DEFAULTS.announce
check("off to start", defaults and defaults.reincarnation == false)
checkEq("ready message, to start", defaults and defaults.deathReadyText, "{spell} is ready.")
checkEq("cooling down message, to start", defaults and defaults.deathCooldownText, "{spell} ready in {time}.")
checkEq("not ready message, to start", defaults and defaults.deathNotReadyText, "{spell} is not ready.")

local group = true
IsInGroup = function(cat) return group and cat ~= LE_PARTY_CATEGORY_INSTANCE end
IsInRaid = function() return false end
local sent = {}
C_ChatInfo.SendChatMessage = function(msg, channel) sent[#sent + 1] = { msg = msg, channel = channel } end
local locked = false
C_ChatInfo.InChatMessagingLockdown = function() return locked end
local said = {}
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, msg, ...) said[#said + 1] = tostring(msg) return add(self, msg, ...) end
local ankhs, knows, perk = 3, true, false
GetItemCount = function(id, ...) if id == 17030 then return ankhs end return keep.count(id, ...) end
SPCompat.KnowsSpellID = function(id)
	if id == 20608 then return knows end
	if id == 1225503 then return perk end
	return keep.kn(id)
end
local name = GetSpellInfo(20608) or "Reincarnation"
local function cooling(sec)
	A.cooldowns[name] = sec and { GetTime() - (3600 - sec), 3600 } or nil
	W.fireEvent("SPELL_UPDATE_COOLDOWN"); __sim.advance(0.05)   -- (the game says so; Forever's kept reads start over)
end
local function die()
	local n = #sent
	SP._ankhAuraAt, SP._ankhAura = nil, nil
	W.fireEvent("PLAYER_DEAD"); __sim.advance(0.05)
	if #sent > n then return sent[#sent].msg, sent[#sent].channel end
	return nil
end
a.announceUse, a.announceSoon, a.withName = false, false, false

-- off: nothing
a.reincarnation = false
SP:UpdateAnnounceEvents()
cooling(nil)
checkEq("off: nothing is said when you die", die(), nil)

-- on
a.reincarnation = true
a.deathReadyText, a.deathCooldownText, a.deathNotReadyText = defaults.deathReadyText, defaults.deathCooldownText, defaults.deathNotReadyText
SP:UpdateAnnounceEvents()
local msg, channel = die()
checkEq("ready", msg, name .. " is ready.")
checkEq("to the group", channel, "PARTY")
check("kept for the support code", SP.AnnounceLog.list[#SP.AnnounceLog.list].kind == "death")

cooling(2520)
checkEq("cooling down: minutes", die(), name .. " ready in 42 min.")
cooling(50)
checkEq("cooling down: seconds in the last minute", die(), name .. " ready in 50 s.")
a.deathCooldownText = "{spell} back in {sec} s"
cooling(130)
checkEq("{sec} works too", die(), name .. " back in 130 s")
a.deathCooldownText = defaults.deathCooldownText
cooling(nil)

-- no Ankh
ankhs = 0
checkEq("no Ankh: not ready", die(), name .. " is not ready.")
cooling(2520)
checkEq("no Ankh beats the time", die(), name .. " is not ready.")
cooling(nil)
perk = true
if SPCompat.FOREVER then
	checkEq("Reagent Economy: no Ankh needed", die(), name .. " is ready.")
else
	checkEq("Anniversary: no such perk", die(), name .. " is not ready.")
end
perk, ankhs = false, 3

-- the game hides the time (WoW: Forever in a boss fight, and no record of the cast): the flag says cooling, the
-- shim's time says 0. Never "ready" from that.
SPCompat.CooldownRunning = function(spell) if spell == 20608 then return true end return nil end
checkEq("time hidden: not ready, no time", die(), name .. " is not ready.")
SPCompat.CooldownRunning = function(spell) if spell == 20608 then return false end return nil end
checkEq("the flag says ready: ready", die(), name .. " is ready.")
SPCompat.CooldownRunning = keep.running

-- your name in front, as the Mana Tide lines
a.withName = true
local withMe = die()
check("Include My Character's Name", withMe and withMe:find(": " .. name .. " is ready.", 1, true) ~= nil, tostring(withMe))
a.withName = false

-- the game's chat lockdown: not sent, said in your own chat
locked = true
local n0 = #said
checkEq("chat locked: nothing sent", die(), nil)
local line = said[#said]
check("chat locked: said in your own chat", #said > n0 and line and line:find("Your " .. name .. " announcement didn't go out", 1, true) ~= nil, tostring(line))
locked = false

-- solo: no group chat, nothing said anywhere
group = false
n0 = #said
checkEq("solo: nothing sent", die(), nil)
checkEq("solo: nothing in your own chat", #said, n0)
group = true

-- Reincarnation not learned yet: nothing
knows = false
checkEq("not learned: nothing", die(), nil)
knows = true

-- Test Messages shows the three lines
n0 = #said
SP:PreviewAnnounceMessages()
local all = table.concat(said, "\n", n0 + 1)
check("Test Messages: ready line", all:find(name .. " is ready.", 1, true) ~= nil)
check("Test Messages: cooling down line", all:find(name .. " ready in 42 min.", 1, true) ~= nil)
check("Test Messages: not ready line", all:find(name .. " is not ready.", 1, true) ~= nil)

-- the page: right under Mana Tide, the name and channel rows follow it
local args = SP.options.args.fluffy.args.announce_section.args
local r = args.reincarnation
check("the row is there", r and r.type == "toggle" and r.name == "Announce Reincarnation When I Die")
check("right under Mana Tide", r and r.order > args.manaTide.order and r.order > args.bloodlust.order and r.order < args.hdr_reply.order)
a.announceUse, a.announceSoon, a.reincarnation = false, false, true
check("Chat Channel is on with only this line on", not args.channel.disabled())
check("Include My Character's Name too", not args.withName.disabled())
check("Mana Tide Totem stays tied to its own lines", args.manaTide.disabled())
check("messages on with it", not args.deathReadyText.disabled() and not args.deathCooldownText.disabled() and not args.deathNotReadyText.disabled())
a.reincarnation = false
check("messages grayed with it off", args.deathReadyText.disabled() and args.deathCooldownText.disabled() and args.deathNotReadyText.disabled())

-- put back
IsInGroup, IsInRaid, C_ChatInfo.SendChatMessage, C_ChatInfo.InChatMessagingLockdown = keep.inGroup, keep.inRaid, keep.send, keep.lock
GetItemCount, SPCompat.KnowsSpellID, SPCompat.CooldownRunning = keep.count, keep.kn, keep.running
DEFAULT_CHAT_FRAME.AddMessage = add
a.reincarnation, a.withName, a.announceUse, a.announceSoon = keep.on, keep.name, keep.use, keep.soon
A.cooldowns[name] = nil
SP:UpdateAnnounceEvents()
finish()
