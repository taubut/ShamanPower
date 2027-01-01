-- client: both
-- (3.0.9.26, Crewser004 on CurseForge 12-23: "the volume adjustment does not work") the speaker beside each sound in
-- an Expiring Alerts menu's Sound list played it at 100 whatever the Volume said, so the Volume seemed to do nothing.
-- Now it plays at the volume the alert plays at, as Test Sound does: totems and imbues at the page's Alert Volume, a
-- shield at Shield Sound Volume (Earth Shield at the Alert Volume), a Reactive Totems alert at its own Volume.
local SP = ShamanPower
local ea = ShamanPowerExpiringAlertsDB
local row = SP.ExpiringAlertsRow
if not (SP.ExpiringAlertsLoaded and type(ea) == "table" and row and row.def and row.def.menu and row.def.list) then
	skip("Expiring Alerts or its settings row isn't loaded here")
end

local keep = { vol = ea.soundVolume, own = ea.alertOwn, totems = ea.totems, imbues = ea.imbues,
	shieldVol = SP.opt.shieldSoundVolume, ls = SP.opt.shieldDropSoundLS, play = SP.PlaySoundWithVolume }
local heard
SP.PlaySoundWithVolume = function(_, _, vol) heard = vol end

local function sub(items, text) for _, x in ipairs(items or {}) do if x.text == text and not x.label then return x end end end
local items = {}
row.def.list(items)
local function item(key) for _, it in ipairs(items) do if it.key == key then return it end end end
-- the speaker of the first sound in that alert's Sound list: the volume it played at
local function speaker(key)
	local menu = row.def.menu(item(key))
	local group = sub(menu, "Sound")
	local list = group and group.sub and sub(group.sub(), "Sound")
	local first = list and list.sub and list.sub()[1]
	if not (first and first.preview) then return "no list" end
	heard = nil
	first.preview()
	return heard
end

-- totems: the page's Alert Volume
SP:SetExpiringAlertOpt("fire", "sound", true)
ea.soundVolume = 35
checkEq("Fire Totems: the speaker at the Alert Volume", speaker("fire"), 35)
ea.soundVolume = 0
checkEq("Alert Volume 0: the speaker at 0 (silent), not 100", speaker("fire"), 0)
ea.soundVolume = 100
checkEq("Alert Volume 100: at 100, as before", speaker("fire"), 100)

-- imbues: the same Alert Volume
SP:SetExpiringAlertOpt("mh", "sound", true)
ea.soundVolume = 60
checkEq("Main Hand: the speaker at the Alert Volume", speaker("mh"), 60)

-- shields: Shield Sound Volume, as their Test Sound
SP:SetShieldSoundOpt(1, "sound", true)
SP.opt.shieldSoundVolume = 45
checkEq("Lightning Shield: the speaker at Shield Sound Volume", speaker("LS"), 45)
SP.opt.shieldSoundVolume = nil
ea.soundVolume = 70
checkEq("Lightning Shield, no Shield Sound Volume of its own: the Alert Volume", speaker("LS"), 70)

-- Earth Shield on your target (Anniversary only): the Alert Volume, even with a Shield Sound Volume of your own
if item("ES") then
	SP:SetShieldSoundOpt(3, "sound", true)
	SP.opt.shieldSoundVolume = 45
	ea.soundVolume = 25
	checkEq("Earth Shield: the speaker at the Alert Volume, as its Test Sound", speaker("ES"), 25)
	SP.opt.shieldSoundVolume = nil
else
	check("WoW: Forever: no Earth Shield alert", SPCompat.FOREVER == true)
end

-- Reactive Totems: that alert's own Volume
local rt = SP.ReactiveTotemsRow
local rsv = rawget(_G, "ShamanPower_ReactiveTotems")
if rt and rt.def and SP.ReactiveTotemsLoaded and type(rsv) == "table" then
	local keepOwn = rsv.alertOwn
	local rItems = {}
	rt.def.list(rItems)
	local fear
	for _, it in ipairs(rItems) do if it.key == "fear" then fear = it end end
	SP:SetReactiveOpt("fear", "playSound", true)
	SP:SetReactiveOpt("fear", "soundVolume", 55)
	local menu = fear and rt.def.menu(fear)
	local group = sub(menu, "Sound")
	local list = group and group.sub and sub(group.sub(), "Sound")
	local first = list and list.sub and list.sub()[1]
	heard = nil
	if first and first.preview then first.preview() end
	checkEq("Reactive Totems, Fear: the speaker at its own Volume", heard, 55)
	rsv.alertOwn = keepOwn
else
	check("Reactive Totems' settings row is loaded", false)
end

-- put back
SP.PlaySoundWithVolume = keep.play
ea.soundVolume, ea.alertOwn, ea.totems, ea.imbues = keep.vol, keep.own, keep.totems, keep.imbues
SP.opt.shieldSoundVolume, SP.opt.shieldDropSoundLS = keep.shieldVol, keep.ls
finish()
