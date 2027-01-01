-- client: both
-- (3.0.9.26, corrado on Discord 12-08 and 12-15: "persistent sound or message") Each shield alert's menu in Expiring
-- Alerts: Stay Until Your Shield Is Back (the FADED! line stands still until a shield is on you again) and Repeat the
-- Sound Until It's Back (its Sound When Shield Ends again every few seconds until then). Both off to start: the alert
-- scrolls away and nothing repeats, as before. Both stop the moment the shield is back: Lightning or Water Shield (the
-- Cooldown Manager's word in a fight on WoW: Forever, ExpiringAlertShieldHook), Earth Shield on someone again.
local SP = ShamanPower
local ea = ShamanPowerExpiringAlertsDB
if not (SP.ExpiringAlertsLoaded and type(ea) == "table" and SP.ExpiringAlertShieldHook and SP.ExpiringAlertHoldState
	and SP.SetExpiringAlertOpt and SP.ExpiringAlertHoldsCheck) then
	skip("no Expiring Alerts here")
end
local o = SP.opt
if type(ea.shields) ~= "table" then ea.shields = {} end
local keep = { enabled = ea.enabled, lightning = ea.shields.lightning, water = ea.shields.water, group = ea.shields.enabled,
	own = ea.alertOwn, sound = o.shieldDropSound, ls = o.shieldDropSoundLS, ws = o.shieldDropSoundWS, dur = ea.duration }
ea.enabled, ea.alertOwn, ea.duration = true, nil, 2.5
SP:SetExpiringAlertOn("LS", true)
SP:SetExpiringAlertOn("WS", true)
o.shieldDropSound, o.shieldDropSoundLS, o.shieldDropSoundWS = true, nil, nil
-- (turning Stay / Repeat on asks for the Cooldown Manager on WoW: Forever: counted, not shown)
local cdmAsked = 0
local realAuto = SP.ShieldCdmAuto
SP.ShieldCdmAuto = function() cdmAsked = cdmAsked + 1 end
local played = 0
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() played = played + 1 end
__sim.advance(3)   -- (past the quiet look after login and loading screens)

local function up(w) SP:ExpiringAlertShieldHook(w, true); __sim.advance(0.6) end
local function gone(w) SP:ExpiringAlertShieldHook(w, false); __sim.advance(0.1) end
local function shown(text)
	for _, f in ipairs(SP.activeAlerts) do
		if f:IsShown() and f.text and f.text:GetText() == text then return f end
	end
end
local LS_TEXT = SPCompat.SpellLabel(324, "Lightning Shield") .. " FADED!"

-- off to start: as before
checkEq("Stay off to start", (SP:ExpiringAlertOpt("LS", "stay")), false)
checkEq("Repeat off to start", (SP:ExpiringAlertOpt("LS", "repeatSound")), false)
up(1); gone(1)
check("off: the alert shows", shown(LS_TEXT) ~= nil, SP.activeAlerts[1] and SP.activeAlerts[1].text:GetText())
local held = SP:ExpiringAlertHoldState("LS")
check("off: not held", not held)
__sim.advance(4)
check("off: it scrolls away as before", #SP.activeAlerts == 0)
played = 0
__sim.advance(10)
checkEq("off: nothing repeats", played, 0)

-- Stay Until Your Shield Is Back
SP:SetExpiringAlertOpt("LS", "stay", true)
if SPCompat.FOREVER then checkEq("Forever: turning Stay on offers the Cooldown Manager setup", cdmAsked, 1) end
up(1); gone(1)
held = SP:ExpiringAlertHoldState("LS")
check("Stay: held", held)
__sim.advance(20)
local hf = SP.activeAlerts[1]
check("Stay: still on screen 20 seconds later", hf ~= nil and hf:IsShown() and hf.spHeld == "LS")
check("Stay: at full (the page's Opacity), not faded", hf ~= nil and math.abs(hf:GetAlpha() - (ea.opacity or 100) / 100) < 0.01)
-- other alerts meanwhile: they take the lines below it, never its line
SP:ShowExpiringAlert("totem", "Searing Totem Destroyed!", nil, nil, 2)
__sim.advance(0.1)
local other = SP.activeAlerts[2]
check("another alert takes the next line", other ~= nil and other.spSlot == 1 and hf.spSlot == 0)
local okOff, ox, oy = pcall(function() return other.moveAnim:GetOffset() end)
check("and fades where it is (it doesn't scroll across the held one)", not okOff or (ox == 0 and oy == 0), tostring(ox) .. "," .. tostring(oy))
__sim.advance(4)
SP:ShowExpiringAlert("totem", "Searing Totem Destroyed!", nil, nil, 2)
__sim.advance(0.1)
check("after it went, the next one again takes the free line, not the held one's", SP.activeAlerts[2] ~= nil and SP.activeAlerts[2].spSlot == 1)
__sim.advance(4)
-- back: Water Shield cast (you have a shield on again)
up(2)
held = SP:ExpiringAlertHoldState("LS")
check("Water Shield on: the held Lightning Shield alert goes at once", not held and not hf:IsShown())
checkEq("nothing left on screen", #SP.activeAlerts, 0)
-- (swapped back to Lightning Shield: the game drops Water Shield as it does)
up(1); SP:ExpiringAlertShieldHook(2, false); __sim.advance(4)
check("Water Shield swapped away while Lightning Shield is on: nothing held", not (SP:ExpiringAlertHoldState("WS")))
-- turned off while held: it goes
up(1); gone(1)
check("held again", (SP:ExpiringAlertHoldState("LS")))
SP:SetExpiringAlertOpt("LS", "stay", nil)
check("Stay turned off while held: it goes", not (SP:ExpiringAlertHoldState("LS")) and #SP.activeAlerts == 0)
up(1)

-- Repeat the Sound Until It's Back
SP:SetExpiringAlertOpt("LS", "repeatSound", true)
played = 0
gone(1)
local _, isGone, rep = SP:ExpiringAlertHoldState("LS")
check("Repeat: gone and repeating", isGone and rep)
__sim.advance(SP.ExpiringAlertRepeatGap + 0.1)
checkEq("Repeat: the sound again after the gap", played, 1)
__sim.advance(SP.ExpiringAlertRepeatGap)
checkEq("and again", played, 2)
-- dead: quiet until alive
local realDead = UnitIsDeadOrGhost
UnitIsDeadOrGhost = function() return true end
__sim.advance(SP.ExpiringAlertRepeatGap * 2)
checkEq("dead: no repeats", played, 2)
UnitIsDeadOrGhost = realDead
__sim.advance(SP.ExpiringAlertRepeatGap)
checkEq("alive again: it repeats", played, 3)
up(1)
_, isGone, rep = SP:ExpiringAlertHoldState("LS")
check("back: the repeat stops at once", not isGone and not rep)
__sim.advance(10)
checkEq("back: no more sounds", played, 3)
-- the alert turned off while repeating: it stops
gone(1)
check("repeating again", (select(3, SP:ExpiringAlertHoldState("LS"))))
SP:SetExpiringAlertOn("LS", false)
check("the alert turned off: the repeat stops", not (select(3, SP:ExpiringAlertHoldState("LS"))))
SP:SetExpiringAlertOn("LS", true)
up(1)
-- no Sound When Shield Ends: nothing to repeat
o.shieldDropSound = false
SP:UpdateShieldSounds()
gone(1)
check("sound off: nothing repeats", not (select(3, SP:ExpiringAlertHoldState("LS"))))
o.shieldDropSound = true
up(1)
-- the module turned off while repeating and held
SP:SetExpiringAlertOpt("LS", "stay", true)
gone(1)
ea.enabled = false
SP:UpdateShieldSounds()   -- (every on / off switch of the module calls it)
local h3, _, r3 = SP:ExpiringAlertHoldState("LS")
local stillHeld = false
for _, a in ipairs(SP.activeAlerts) do if a.spHeld then stillHeld = true end end
-- (alerts already scrolling finish their scroll, as before)
check("Expiring Alerts turned off: the held alert and the repeat stop", not h3 and not r3 and not stillHeld)
ea.enabled = true
up(1)

-- (the review's case) a swap: Water Shield replaced by Lightning Shield is today's alert alone, never held or repeated
SP:SetExpiringAlertOpt("WS", "stay", true)
SP:SetExpiringAlertOpt("WS", "repeatSound", true)
up(2)
-- the Cooldown Manager's order 1: Lightning Shield up, then Water Shield gone
SP:ExpiringAlertShieldHook(1, true); __sim.advance(0.05)
SP:ExpiringAlertShieldHook(2, false); __sim.advance(0.6)
played = 0
__sim.advance(10)
local sh, _, sr = SP:ExpiringAlertHoldState("WS")
check("swap (Lightning Shield up first): Water Shield's alert not held, nothing repeats", not sh and not sr and played == 0,
	tostring(sh) .. "/" .. tostring(sr) .. "/" .. played)
local stillHeld2 = false
for _, a in ipairs(SP.activeAlerts) do if a.spHeld then stillHeld2 = true end end
check("swap: no held line on screen", not stillHeld2)
-- order 2: Water Shield gone, then Lightning Shield up: let go at once
up(2)
SP:ExpiringAlertShieldHook(2, false); __sim.advance(0.05)
SP:ExpiringAlertShieldHook(1, true); __sim.advance(0.05)
played = 0
__sim.advance(10)
sh, _, sr = SP:ExpiringAlertHoldState("WS")
check("swap (Water Shield gone first): let go the moment Lightning Shield is up", not sh and not sr and played == 0)
SP:SetExpiringAlertOpt("WS", "stay", nil)
SP:SetExpiringAlertOpt("WS", "repeatSound", nil)
up(1)

-- Anniversary: out of a fight the alert reads the shield itself (the fade from the aura read)
if not SPCompat.FOREVER then
	SP:SetExpiringAlertOpt("LS", "stay", true)
	up(1)
	SP:CheckShieldState(false)   -- (the sim has no shield on you: it reads gone)
	check("Anniversary, the aura read: held", (SP:ExpiringAlertHoldState("LS")))
	up(1)
	check("back: let go", not (SP:ExpiringAlertHoldState("LS")))
end

-- the menu: Stay under Alert Text, Repeat under Sound; Repeat grayed (and why) with no sound; Copy Settings To carries both
local function sub(items, text) for _, x in ipairs(items or {}) do if x.text == text and not x.label then return x end end end
local function indexOf(items, text) for i, x in ipairs(items or {}) do if x.text == text and not x.label then return i end end end
local row = SP.ExpiringAlertsRow
if row and row.def and row.def.menu then
	SP:SetExpiringAlertOpt("LS", "stay", nil)
	SP:SetExpiringAlertOpt("LS", "repeatSound", nil)
	local it = { key = "LS", kind = "shield", which = 1, spell = 324, name = SPCompat.SpellLabel(324, "Lightning Shield") }
	local menu = row.def.menu(it)
	local stay, rep = sub(menu, "Stay Until Your Shield Is Back"), sub(menu, "Repeat the Sound Until It's Back")
	check("the menu: Stay Until Your Shield Is Back, right under Alert Text",
		stay ~= nil and indexOf(menu, "Stay Until Your Shield Is Back") == indexOf(menu, "Alert Text") + 1)
	check("the menu: Repeat the Sound Until It's Back, right under Sound",
		rep ~= nil and indexOf(menu, "Repeat the Sound Until It's Back") == indexOf(menu, "Sound") + 1)
	check("both say Off to start", stay and rep and select(1, stay.value()) == "Off" and select(1, rep.value()) == "Off")
	local on = stay and stay.sub and sub(stay.sub(), "On")
	if on then on.onClick() end
	checkEq("Stay turned on through the menu", (SP:ExpiringAlertOpt("LS", "stay")), true)
	on = rep and rep.sub and sub(rep.sub(), "On")
	if on then on.onClick() end
	checkEq("Repeat turned on through the menu", (SP:ExpiringAlertOpt("LS", "repeatSound")), true)
	o.shieldDropSound = false
	SP:UpdateShieldSounds()
	rep = sub(row.def.menu(it), "Repeat the Sound Until It's Back")
	check("no Sound When Shield Ends: Repeat grayed, saying why", rep and rep.disabled and rep.tip:find("Sound When Shield Ends", 1, true) ~= nil)
	o.shieldDropSound = true
	SP:UpdateShieldSounds()
	SP:SetExpiringAlertOpt("WS", "stay", nil)
	SP:SetExpiringAlertOpt("WS", "repeatSound", nil)
	local copyTo = sub(row.def.menu(it), "Copy Settings To...")
	local toWater
	for _, x in ipairs(copyTo and copyTo.sub and copyTo.sub() or {}) do
		if type(x.text) == "string" and x.text:find(SPCompat.SpellLabel(52127, "Water Shield"), 1, true) then toWater = x end
	end
	if toWater then toWater.onClick() end
	check("Copy Settings To Water Shield: its Stay and Repeat too",
		SP:ExpiringAlertOpt("WS", "stay") == true and SP:ExpiringAlertOpt("WS", "repeatSound") == true)
	local reset = sub(row.def.menu(it), "Reset This Alert")
	check("Reset This Alert is there (settings of its own)", reset ~= nil and not reset.disabled)
	if reset then reset.onClick() end
	check("Reset This Alert: Stay and Repeat off again", SP:ExpiringAlertOpt("LS", "stay") == false and SP:ExpiringAlertOpt("LS", "repeatSound") == false)
	SP:SetExpiringAlertOpt("WS", "stay", nil)
	SP:SetExpiringAlertOpt("WS", "repeatSound", nil)
end
-- the test alert (Test Alerts) never holds
SP:SetExpiringAlertOpt("LS", "stay", true)
SP:ExpiringAlertsTest()
__sim.advance(5)
check("Test Alerts: never held", not (SP:ExpiringAlertHoldState("LS")))

-- put back
SP:SetExpiringAlertOpt("LS", "stay", nil)
SP:SetExpiringAlertOpt("LS", "repeatSound", nil)
__sim.advance(5)
SP.PlaySoundWithVolume, SP.ShieldCdmAuto = realPlay, realAuto
ea.enabled, ea.alertOwn, ea.duration = keep.enabled, keep.own, keep.dur
ea.shields.lightning, ea.shields.water, ea.shields.enabled = keep.lightning, keep.water, keep.group
o.shieldDropSound, o.shieldDropSoundLS, o.shieldDropSoundWS = keep.sound, keep.ls, keep.ws
SP:UpdateShieldSounds()
finish()
