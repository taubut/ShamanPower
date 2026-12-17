-- client: both
-- (3.0.9.24, #43; the owner to Kohi on Discord: "default that on as soon as somebody turns on anything with shield
-- charges") On WoW: Forever a While Shield Is Missing Effect, Show Only When Missing, or Shield Sound Volume under 100
-- (Lightning or Water Shield) turns on Set Up The Cooldown Manager: at once when the Cooldown Manager has your shields
-- already, else its setup window, once per session. Earth Shield, Effect None, other Show choices, a fight: nothing.
-- Anniversary: nothing (no Cooldown Manager).
local SP = ShamanPower
if not (SP.SetShieldOpt and SP.ShieldCdmAuto and SP.SetShieldSoundVolume) then skip("no Shield Charges here") end
SP:EnsureProfileTable("shieldChargeDisplay")
local o = SP.opt
local keep = { icon = o.cdmHideShieldIcon, vol = o.shieldSoundVolume, declined = o.cdmShieldDeclined }
local asked = 0
local dlg = SP.ShowSPDialog
SP.ShowSPDialog = function(self, d) if type(d) == "table" and d.key == "cdmShield" then asked = asked + 1 return end return dlg(self, d) end
local ready = false
local realReady = SP.ShieldGoneCdmReady
SP.ShieldGoneCdmReady = function() return ready end

if not SPCompat.FOREVER then
	o.cdmHideShieldIcon = false
	SP:SetShieldOpt("LS", "goneEffect", "glow")
	SP:SetShieldOpt("LS", "show", "missing")
	SP:SetShieldSoundVolume(40)
	check("Anniversary: the switch stays as it was", o.cdmHideShieldIcon == false)
	checkEq("Anniversary: no window", asked, 0)
else
	-- the Cooldown Manager has your shields already: on at once, no window
	o.cdmHideShieldIcon = false
	ready = true
	SP:SetShieldOpt("LS", "goneEffect", "both")
	check("Missing Effect picked, shields in the Cooldown Manager: the switch on", o.cdmHideShieldIcon == true)
	checkEq("no window", asked, 0)
	o.cdmHideShieldIcon = false
	SP:SetShieldSoundVolume(60)
	check("Shield Sound Volume under 100: the switch on", o.cdmHideShieldIcon == true)
	o.cdmHideShieldIcon = false
	SP:SetShieldOpt("WS", "show", "fightsMissing")
	check("Show In Combat, Only When Missing: the switch on", o.cdmHideShieldIcon == true)

	-- nothing that needs it: as it was
	o.cdmHideShieldIcon = false
	SP:SetShieldOpt("LS", "goneEffect", "none")
	SP:SetShieldOpt("LS", "show", "always")
	SP:SetShieldOpt("ES", "goneEffect", "glow")
	SP:SetShieldSoundVolume(100)
	check("Effect None, Show Always, Earth Shield, Volume 100: the switch stays off", o.cdmHideShieldIcon == false)
	__sim.setCombat(true)
	SP:SetShieldOpt("LS", "goneEffect", "pulse")
	check("in a fight: the switch stays off", o.cdmHideShieldIcon == false)
	__sim.setCombat(false)

	-- not in the Cooldown Manager yet: the setup window, once per session
	ready = false
	SP:SetShieldOpt("LS", "goneEffect", "glow")
	checkEq("not in the Cooldown Manager: the setup window", asked, 1)
	check("the switch waits for the window's reload", o.cdmHideShieldIcon == false)
	SP:SetShieldOpt("WS", "show", "missing")
	SP:SetShieldSoundVolume(30)
	checkEq("again this session: no second window", asked, 1)
end

-- put back
SP.ShowSPDialog = dlg
SP.ShieldGoneCdmReady = realReady
for _, w in ipairs({ "LS", "WS", "ES" }) do SP:SetShieldOpt(w, "goneEffect", nil); SP:SetShieldOpt(w, "show", nil) end
o.cdmHideShieldIcon, o.shieldSoundVolume, o.cdmShieldDeclined = keep.icon, keep.vol, keep.declined
finish()
