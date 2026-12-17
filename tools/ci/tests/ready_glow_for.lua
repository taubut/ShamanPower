-- client: both
-- (3.0.9.24, Sunnier on Discord: "flash once when ready (if its reset or just off cd)... similar to current glowing, but
-- with customizable duration") Ready Reminders: each icon's When Ready has Glow For (Seconds). 0 (the start): the glow
-- the whole time it's ready, as always. Above 0: the glow plays that long, then stops, and plays again the next time
-- the spell comes off cooldown. (Earth Shock cast and cooling, as ready_flash_short_cd.lua does it.)
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.ReadyReminderSetIconOpt and A.cooldowns) then skip("no Ready Reminders here") end
local ES = 8042
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:UpdateReadyReminders(); __sim.advance(0.2)
local f = SP.readyReminderFrames.earthshock
check("Earth Shock's frame is made", f ~= nil)
if not f then finish() return end
local function cast()
	A.cooldowns["Earth Shock"] = { GetTime(), 6 }
	W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-ES", ES)
	W.fireEvent("SPELL_UPDATE_COOLDOWN")
	SP:UpdateReadyReminders()
end
-- seconds pass; the cooldown event now and then, as the game sends it
local function wait(s)
	for i = 1, math.floor(s * 10 + 0.5) do
		__sim.advance(0.1)
		if i % 5 == 0 then W.fireEvent("SPELL_UPDATE_COOLDOWN"); SP:UpdateReadyReminders() end
	end
end

-- 0 (the start): glows the whole time it's ready
SP:UpdateReadyReminders()
check("unset: ready and glowing", f.glowShown == true)
wait(4)
check("unset, 4 seconds on: still glowing, as always", f.glowShown == true)

-- 2 seconds
SP:ReadyReminderSetIconOpt("earthshock", "glowFor", 2)
cast()
wait(1)
check("cooling: no glow", not f.glowShown)
wait(5.6)   -- (ready about now)
check("ready again: glowing", f.glowShown == true)
wait(2.5)
check("past 2 seconds: the glow stopped", not f.glowShown)
wait(3)
check("still ready a while later: no glow again", not f.glowShown)
cast()
wait(7)
check("off cooldown again (Only When Ready: it hid while cooling): it glows again", f.glowShown == true)

-- Show: Always (the icon stays up while it cools): the same
SP:ReadyReminderSetIconOpt("earthshock", "mode", "always")
SP:UpdateReadyReminders(); wait(3)
check("Show Always: the glow spent while ready", not f.glowShown)
cast(); wait(1)
check("Show Always, cooling: no glow", not f.glowShown)
wait(6)
check("Show Always, off cooldown again: it glows again", f.glowShown == true)
SP:ReadyReminderSetIconOpt("earthshock", "mode", nil)
wait(2.5)
check("and stops again", not f.glowShown)

-- back to 0
SP:ReadyReminderSetIconOpt("earthshock", "glowFor", nil)
SP:UpdateReadyReminders()
wait(3)
check("back to 0: glows the whole time", f.glowShown == true)

A.cooldowns["Earth Shock"] = nil
SP:ReadyReminderResetIcon("earthshock")
SP:UpdateReadyReminders()
finish()
