-- client: forever
-- regime: secrets
-- (3.0.9.26, the owner's ask; A155) Totems in Ready Reminders in a fight on WoW: Forever, where the game hides the totem
-- slots (SecretWhenTotemSlotSecret) and the cooldowns. The totem is read as the totem bar reads it: the model built from
-- your own casts (plain numbers), so its time left counts in a fight; a hidden answer keeps the last one. Its cooldown
-- goes the way a spell's does: the game's flags decide cooling or ready, its duration object draws it. Nothing here
-- compares or does math on a hidden value (the sim's hidden values throw on any use).
local SP = ShamanPower
local A, W = __sim.A, __sim.W
local T = SP.ReadyTotems
if not T then skip("no totems here") end
local magma, tide
for _, e in ipairs(T.list) do
	local n = SP.TotemNames[e.totem.element][e.totem.index]
	if e.totem.element == 2 and (n == "Magma" or n == "Searing") and SP.ReadyReminderKnown(e) then magma = magma or e end
	if e.totem.element == 3 and n == "Mana Tide" and SP.ReadyReminderUsable(e) then tide = e end
end
if not (magma and tide) then skip("no Magma / Mana Tide here") end
local realBase = GetSpellBaseCooldown
GetSpellBaseCooldown = function(id) if id == tide.ids[1] then return 300000, 1000 end return 0, 1000 end
T.Forget()
local OUR_SOUND = "ShamanPower: Ready Ping"
local ourFile = SP:GetSoundFile(OUR_SOUND)
local sounds = 0
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function(_, file) if file == ourFile then sounds = sounds + 1 end end
-- a fight: the game's restrictions on (the totem bar reads its model from your casts, never the hidden slots)
local realArr = SPCompat.AnyRestrictionActive
local function pass() SP:InvalidateTotemInfo(); SP:UpdateReadyReminders(); __sim.advance(0.25); SP:UpdateReadyReminders() end

SP:SetReadyRemindersEnabled(true)
for _, e in ipairs({ magma, tide }) do
	SP:ReadyReminderSetSpell(e.key, true)
	SP:ReadyReminderSetIconOpt(e.key, "soundOnReady", true)
	SP:ReadyReminderSetIconOpt(e.key, "soundName", OUR_SOUND)
end
pass()
local f = SP.readyReminderFrames[magma.key]
check("Magma's frame", f ~= nil)
if not f then GetSpellBaseCooldown, SP.PlaySoundWithVolume = realBase, realPlay finish() return end

-- in a fight: your own cast drops it; the model times it (plain numbers)
__sim.setCombat(true)
SPCompat.AnyRestrictionActive = function() return true end
local mid = magma.ids[1]
local castID = SPCompat.HighestKnownRank(mid) or mid
W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", castID)
pass()
check("in a fight, cast: on screen", f:IsShown())
local txt = f.count:GetText()
check("its time left, a plain number", type(txt) == "string" and not issecretvalue(txt) and tonumber(txt) ~= nil, tostring(txt))
__sim.advance(2); pass()
local txt2 = f.count:GetText()
check("counting down in the fight", tonumber(txt2) ~= nil and tonumber(txt2) < tonumber(txt or "0"), tostring(txt2))

-- a hidden answer from the totem bar's own read (it never gives one today: guarded all the same): the last one stays,
-- still counting (only the reminders' own pass sees it here; the totem bar's loops would not take one)
local realInfo = SP.GetElementTotemInfo
__sim.advance(1)
SP.GetElementTotemInfo = function(self, el)
	if el == 2 then return __sim.secret("have"), __sim.secret("name"), __sim.secret("s"), __sim.secret("d"), nil, __sim.secret("slot") end
	return realInfo(self, el)
end
local okPass, err = pcall(SP.UpdateReadyReminders, SP)
SP.GetElementTotemInfo = realInfo
check("a hidden answer: no error", okPass, err)
check("a hidden answer: still on screen", f:IsShown())
check("and still counting", tonumber(f.count:GetText()) ~= nil and tonumber(f.count:GetText()) < tonumber(txt2 or "0"))

-- Mana Tide (Then Its Cooldown) in a fight: down (the model), then gone with its cooldown running (the game's flags: cooling),
-- then the cooldown over (the flags: ready)
local water = { down = false, start = 0 }
SP.GetElementTotemInfo = function(self, el)
	if el == 3 then
		if water.down then return true, GetSpellInfo(tide.ids[1]), water.start, 12, nil, 3 end
		return false
	end
	return realInfo(self, el)
end
local realIndex = SP.GetActiveTotemIndex
SP.GetActiveTotemIndex = function(self, el)
	if el == 3 then return water.down and tide.totem.index or nil end
	return realIndex(self, el)
end
water.down, water.start = true, GetTime()
pass()
local tf = SP.readyReminderFrames[tide.key]
check("Mana Tide down in a fight: on screen", tf and tf:IsShown())
check("its time left", tf and tonumber(tf.count:GetText()) ~= nil)
-- its cooldown: hidden numbers, the never-hidden flags say cooling
local realCd, realDur = C_Spell.GetSpellCooldown, C_Spell.GetSpellCooldownDuration
local cooling = true
C_Spell.GetSpellCooldown = function(spell)
	local tname = GetSpellInfo(tide.ids[1])
	if spell == tide.ids[1] or spell == tname then
		return { startTime = __sim.secret("cs"), duration = __sim.secret("cd"), isEnabled = true, isActive = cooling, isOnGCD = false, modRate = 1 }
	end
	return realCd(spell)
end
C_Spell.GetSpellCooldownDuration = function(id)
	if id == tide.ids[1] then local d = C_DurationUtil.CreateDuration(); d:SetTimeFromStart(GetTime() - 12, 300); return d end
	return realDur and realDur(id)
end
W.fireEvent("SPELL_UPDATE_COOLDOWN")
local before = sounds
water.down = false
pass()
check("gone, its cooldown running (the game's flags): on screen", tf and tf:IsShown())
__sim.advance(0.6); pass()
checkEq("destroyed in a fight: its sound", sounds, before + 1)
check("still on screen while it cools", tf and tf:IsShown())
check("its Effect (it stays on screen)", tf and tf.glowShown == true)
cooling = false
W.fireEvent("SPELL_UPDATE_COOLDOWN")
pass(); pass()
check("the cooldown over (the game's flags): gone", tf and not tf:IsShown())

-- a Totemic Recall in a fight: nothing plays
water.down, water.start = true, GetTime()
pass()
before = sounds
SP._totemRecallAt = GetTime()
water.down = false
pass(); __sim.advance(0.6); pass()
checkEq("recalled in a fight: no sound", sounds, before)
SP._totemRecallAt = nil

SPCompat.AnyRestrictionActive = realArr
__sim.setCombat(false)
SP.GetElementTotemInfo, SP.GetActiveTotemIndex = realInfo, realIndex
C_Spell.GetSpellCooldown, C_Spell.GetSpellCooldownDuration = realCd, realDur
for e = 1, 4 do SP.shadowTotems[e] = nil end
for _, e in ipairs({ magma, tide }) do SP:ReadyReminderResetIcon(e.key); SP:ReadyReminderSetSpell(e.key, false) end
SP.PlaySoundWithVolume = realPlay
GetSpellBaseCooldown = realBase
T.Forget()
SP:UpdateReadyReminders()
finish()
