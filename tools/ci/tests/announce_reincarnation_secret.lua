-- client: forever
-- regime: secrets
-- (3.0.9.26, review of gegelaspi12's Reincarnation line) WoW: Forever, after a loading screen or a /reload: the
-- cooldown numbers are hidden and ShamanPower has no record of the cast, so the shim reads 0 and the game's flag
-- has no answer. That must never say "ready": the flag is read again 1.6 s later (a dead player casts nothing, so
-- only a real cooldown is still active then), and a still-unknown state is "not ready". One line per death.
local SP = ShamanPower
local W = __sim.W
if not SP.UpdateAnnounceEvents then skip("no Cooldown Announce here (not a shaman)") end
local a = SP.opt.announce or {}
SP.opt.announce = a
local keep = { on = a.reincarnation, name = a.withName, inGroup = IsInGroup, inRaid = IsInRaid,
	send = C_ChatInfo.SendChatMessage, lock = C_ChatInfo.InChatMessagingLockdown, count = GetItemCount,
	kn = SPCompat.KnowsSpellID, cd = C_Spell.GetSpellCooldown }
local d = SP.SUPPORT_PROFILE_DEFAULTS.announce
a.reincarnation, a.withName = true, false
a.deathReadyText, a.deathCooldownText, a.deathNotReadyText = d.deathReadyText, d.deathCooldownText, d.deathNotReadyText
IsInGroup = function(cat) return cat ~= LE_PARTY_CATEGORY_INSTANCE end
IsInRaid = function() return false end
local sent = {}
C_ChatInfo.SendChatMessage = function(msg) sent[#sent + 1] = msg end
C_ChatInfo.InChatMessagingLockdown = function() return false end
GetItemCount = function(id, ...) if id == 17030 then return 3 end return keep.count(id, ...) end
SPCompat.KnowsSpellID = function(id) if id == 20608 then return true end return keep.kn(id) end
SP:UpdateAnnounceEvents()
local name = GetSpellInfo(20608) or "Reincarnation"

-- Reincarnation used 20 minutes ago (before a /reload): 40 min left; a fight hides the numbers
local hidden, ends, gcdUntil = true, GetTime() + 2400, 0
C_Spell.GetSpellCooldown = function(spell)
	local own = GetTime() < ends
	local active = own or GetTime() < gcdUntil
	local st, du = own and (ends - 3600) or 0, own and 3600 or 0
	if hidden then st, du = __sim.secret("start"), __sim.secret("duration") end
	return { startTime = st, duration = du, isEnabled = true, isActive = active, isOnGCD = false, modRate = 1 }
end
local function die()
	local n = #sent
	W.fireEvent("PLAYER_DEAD"); __sim.advance(0.05)
	local now = #sent - n
	__sim.advance(2.0)
	return now, #sent - n, sent[#sent]
end

W.fireEvent("PLAYER_ENTERING_WORLD"); __sim.advance(0.05)
check("(the flag has no answer here)", SPCompat.CooldownRunning(20608, "now") == nil)
local atOnce, total, last = die()
checkEq("unknown: nothing said at once", atOnce, 0)
checkEq("one line for the death", total, 1)
checkEq("40 min left, hidden, no record: not ready (never ready)", last, name .. " is not ready.")

-- ready, but the death came on the global cooldown: the second read says ready
ends, gcdUntil = GetTime() - 1, GetTime() + 1.0
W.fireEvent("PLAYER_ENTERING_WORLD"); __sim.advance(0.05)
atOnce, total, last = die()
checkEq("on the global cooldown: one line", total, 1)
checkEq("on the global cooldown: ready once it is over", last, name .. " is ready.")

-- ready, numbers hidden: the flag says so at once
W.fireEvent("PLAYER_ENTERING_WORLD"); __sim.advance(0.05)
atOnce, total, last = die()
checkEq("ready, hidden: said at once", atOnce, 1)
checkEq("ready, hidden: ready", last, name .. " is ready.")

-- out of the fight the numbers show: the minutes
hidden, ends = false, GetTime() + 2400
W.fireEvent("SPELL_UPDATE_COOLDOWN"); __sim.advance(0.05)
atOnce, total, last = die()
checkEq("readable: one line", total, 1)
checkEq("readable: the minutes", last, name .. " ready in 40 min.")

IsInGroup, IsInRaid, C_ChatInfo.SendChatMessage, C_ChatInfo.InChatMessagingLockdown = keep.inGroup, keep.inRaid, keep.send, keep.lock
GetItemCount, SPCompat.KnowsSpellID, C_Spell.GetSpellCooldown = keep.count, keep.kn, keep.cd
a.reincarnation, a.withName = keep.on, keep.name
W.fireEvent("SPELL_UPDATE_COOLDOWN"); __sim.advance(0.05)
SP:UpdateAnnounceEvents()
finish()
