-- client: both
-- (3.0.9.26, found while building Show the Global Cooldown; the owner: "yes fix it") The totem bar's global cooldown
-- sweep went missing for 15 s after every Earthbind Totem: it timed the sweep from Earthbind's cooldown, and Earthbind
-- has a 15 s cooldown of its own (more than 2 s: "not a global cooldown", so no sweep). It reads Healing Wave (Rank 1)
-- now, which has no cooldown of its own on either game: after Earthbind, the next totem's sweep shows the global
-- cooldown. The look and the rest of the timing are as before.
local SP = ShamanPower
local W = __sim.W
local EARTHBIND, SEARING = 2484, 3599
SP:SetupGCDSwipes()
local cd = SP.gcdCooldowns and SP.gcdCooldowns[2]
local btn = SP.totemButtons and SP.totemButtons[2]
if not (cd and btn) then skip("no fire button or no GCD swipe here") end
if btn.compactLayoutOn then skip("Compact lines have no GCD swipe") end

local function set(id, name, start, len)
	if start then
		__sim.A.cooldowns[id] = { start, len }
		__sim.A.cooldowns[name] = { start, len }
	else
		__sim.A.cooldowns[id], __sim.A.cooldowns[name] = nil, nil
	end
end
local function sweep(id)
	cd:Clear()
	W.fireEvent("SPELL_UPDATE_COOLDOWN")   -- (the cooldown cache emptied, as in game)
	SP:TriggerGCDSwipe(id)
	local s, ms = cd:GetCooldownTimes()
	if not s or s == 0 or not ms or ms == 0 then return nil end
	return ms / 1000
end

-- Earthbind just cast: its own 15 s cooldown runs, and a 1.0 s global cooldown with it
local now = GetTime()
set(EARTHBIND, "Earthbind Totem", now, 15)
set(331, "Healing Wave", now, 1.0)
checkEq("Earthbind cast: its sweep shows the global cooldown", sweep(EARTHBIND), 1.0)

-- a few seconds later, Earthbind still cooling: the next totem's global cooldown
__sim.advance(3)
now = GetTime()
set(331, "Healing Wave", now, 1.0)
checkEq("the next totem, Earthbind still on its 15 s cooldown: the sweep shows the global cooldown", sweep(SEARING), 1.0)

-- no change otherwise: a longer cooldown on the reference is still not a global cooldown
set(331, "Healing Wave", GetTime(), 8)
checkEq("a read longer than 2 s: no sweep, as before", sweep(SEARING), nil)

set(EARTHBIND, "Earthbind Totem", nil)
set(331, "Healing Wave", nil)
W.fireEvent("SPELL_UPDATE_COOLDOWN")
cd:Clear()
finish()
