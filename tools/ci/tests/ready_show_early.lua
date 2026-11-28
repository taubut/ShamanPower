-- client: both
-- (3.0.9.20) Show Early (the owner: "say i wanna know when like riptide has like 3 seconds left on CD"): an
-- Only When Ready icon comes up its seconds before the spell is ready, as a cooling icon looks (dim, its
-- countdown), and lights up when it's ready. Off (the default): it comes up when it's ready, as before.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not (SP.ReadyReminderSetIconOpt and A.cooldowns) then skip("no Ready Reminders here") end
SP:SetReadyRemindersEnabled(true)
local ES = 8042
SP:ReadyReminderSetSpell("earthshock", true)
SP:ReadyReminderSetShow("earthshock", "ready")
SP:UpdateReadyReminders(); __sim.advance(0.2)
local f = _G.ShamanPowerReady_earthshock
check("Earth Shock's icon made", f ~= nil)
if not f then finish() return end

-- on screen: shown and not see-through (Only When Ready keeps a cooling icon at alpha 0 on WoW: Forever)
local function onScreen() return f:IsShown() and f:GetEffectiveAlpha() > 0.05 end
local function cast()
	A.cooldowns["Earth Shock"] = { GetTime(), 6 }
	W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-ES", ES)
	W.fireEvent("SPELL_UPDATE_COOLDOWN")
	SP:UpdateReadyReminders()
end
-- the next 8 seconds: when it came on screen (seconds after the cast), and how it looked then
local function watch()
	local at, alpha
	for i = 1, 80 do
		__sim.advance(0.1)
		if i % 10 == 0 then W.fireEvent("SPELL_UPDATE_COOLDOWN") end
		if not at and onScreen() then at, alpha = i / 10, f:GetAlpha() end
	end
	return at, alpha
end

-- Off: as before
cast()
local at = watch()
check("Show Early off: on screen when it's ready (about 6 seconds)", at ~= nil and at >= 5.5 and at <= 7.5, at)

-- 3 seconds
__sim.advance(2)
SP:ReadyReminderSetIconOpt("earthshock", "showEarly", 3)
cast()
local at2, alpha2 = watch()
check("Show Early 3: on screen about 3 seconds before it's ready", at2 ~= nil and at2 >= 2.5 and at2 <= 3.6, at2)
check("dimmed while it's still cooling (Opacity While On Cooldown)", alpha2 ~= nil and alpha2 < 0.9, alpha2)
check("lit up once ready", onScreen() and f:GetAlpha() > 0.9, f:GetAlpha())
check("takes the mouse once on screen (its right-click menu)", f:IsMouseEnabled())

-- hidden again for the first seconds of the next cooldown
cast()
__sim.advance(1)
check("Show Early 3: hidden while more than 3 seconds are left", not onScreen())
watch()

-- Only While On Cooldown and Always ignore it
SP:ReadyReminderSetShow("earthshock", "cooldown")
cast()
__sim.advance(1)
check("Only While On Cooldown: still on screen at once", onScreen())
watch()

-- put back
SP:ReadyReminderSetIconOpt("earthshock", "showEarly", nil)
SP:ReadyReminderSetShow("earthshock", "ready")
A.cooldowns["Earth Shock"] = nil
SP:UpdateReadyReminders(); __sim.advance(0.2)
finish()
