-- client: both
-- (3.0.9.20, denko on Discord 11-22: "the Mana Tide announcer in party chat, sometimes it just wont say anything")
-- Cooldown Announce: each announcement and what became of it (sent, or why not) is kept, the last 8, for the support
-- code; a cast that comes with its spell hidden is counted. An announcement the game keeps out of group chat (chat
-- lockdown, or the message turned down) is said in your own chat instead of going silently missing.
local SP = ShamanPower
local W = __sim.W
if not (SP.UpdateAnnounceEvents and SP.AnnounceLog) then
	check("announcements are logged", false)
	finish() return
end
local a = SP.opt.announce or {}
SP.opt.announce = a
local keep = { use = a.announceUse, manaTide = a.manaTide, inGroup = IsInGroup, inRaid = IsInRaid,
	send = C_ChatInfo.SendChatMessage, lock = C_ChatInfo.InChatMessagingLockdown }
a.announceUse, a.manaTide = true, true
IsInGroup = function(cat) return cat ~= LE_PARTY_CATEGORY_INSTANCE end   -- (a party, not an instance group)
IsInRaid = function() return false end
local sent = {}
C_ChatInfo.SendChatMessage = function(msg, channel) sent[#sent + 1] = { msg = msg, channel = channel } end
local locked = false
C_ChatInfo.InChatMessagingLockdown = function() return locked end
local said = {}
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, msg, ...) said[#said + 1] = tostring(msg) return add(self, msg, ...) end
SP:UpdateAnnounceEvents()
local L = SP.AnnounceLog.list
local function last() return L[#L] end
local function cast(id) W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", id); __sim.advance(0.05) end

-- sent: kept as sent, nothing said
local n0 = #said
cast(16190)
check("Mana Tide used: the announcement goes to the group", #sent == 1 and sent[1].channel == "PARTY")
check("kept: sent", last() and last().kind == "use" and last().result == "sent")
checkEq("nothing said in your own chat", #said - n0, 0)

-- the game's chat lockdown: not sent, kept as locked, and said in your own chat
locked = true
cast(16190)
checkEq("chat locked: nothing sent", #sent, 1)
check("kept: locked", last() and last().result == "locked")
check("said in your own chat", said[#said] and said[#said]:find("didn't go out", 1, true) ~= nil
	and said[#said]:find("during this fight", 1, true) ~= nil, tostring(said[#said]))
locked = false

-- the game turns the message down: kept with its error, said
C_ChatInfo.SendChatMessage = function() error("blocked by the game") end
cast(16190)
check("kept: refused, with the game's words", last() and last().result == "refused" and tostring(last().detail):find("blocked by the game", 1, true) ~= nil)
check("said: turned down", said[#said] and said[#said]:find("turned the chat message down", 1, true) ~= nil)
C_ChatInfo.SendChatMessage = function(msg, channel) sent[#sent + 1] = { msg = msg, channel = channel } end

-- a cast with its spell hidden: counted (which spell can't be told), nothing else
local h0 = SP.AnnounceLog.hidden or 0
local before = #L
if __sim.secret and SPCompat.FOREVER then   -- (Anniversary hides nothing)
	cast(__sim.secret("spellID"))
	checkEq("a hidden cast: counted", SP.AnnounceLog.hidden, h0 + 1)
	checkEq("a hidden cast: no log line", #L, before)
end

-- only the last 8
for _ = 1, 10 do cast(16190) end
checkEq("only the last 8 kept", #L, 8)

-- the support code carries them
local LS, LD = LibStub("LibSerialize", true), LibStub("LibDeflate", true)
if LS and LD then
	local ok, code = pcall(SP.BuildSupportCode, SP)
	local body = ok and code and code:match("^SPH1:(.+)$")
	local okD, p = false, nil
	if body then okD, p = LS:Deserialize(LD:DecompressDeflate(LD:DecodeForPrint(body))) end
	local ann = okD and p and p.z and p.z.state and p.z.state.ann
	check("the support code has them", ann ~= nil and type(ann.list) == "table", tostring(ann))
	if ann and ann.list then
		local any
		for _, x in pairs(ann.list) do any = x end
		check("each with what became of it", any and any.result ~= nil and any.kind ~= nil)
	end
end

DEFAULT_CHAT_FRAME.AddMessage = add
C_ChatInfo.SendChatMessage, C_ChatInfo.InChatMessagingLockdown = keep.send, keep.lock
IsInGroup, IsInRaid = keep.inGroup, keep.inRaid
a.announceUse, a.manaTide = keep.use, keep.manaTide
SP:UpdateAnnounceEvents()
finish()
