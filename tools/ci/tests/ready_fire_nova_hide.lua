-- client: both
-- (3.0.9.26, Joonetic on Discord 12-18: "I see an option to dim it when fire totem is dropped but not to completely
-- hide") Ready Reminders: Fire Nova's Only Show While a Fire Totem Is Down (its menu, When Ready, right under Dim While
-- No Fire Totem Is Down; off to start). WoW: Forever only (Fire Nova needs a fire totem there; on TBC Anniversary the
-- reminder is Fire Nova Totem, itself a fire totem: no row, never hidden). On, the icon is hidden while no fire totem is
-- down, in fights too; it comes back with no Ready sound when one goes down; a hidden answer keeps the last one.
local SP = ShamanPower
local W = __sim.W
local e
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "firenova" then e = x end end
if not (e and SP.ReadyReminderUsable(e)) then skip("no Fire Nova reminder here") end
local fire, secretNow = false, false
local realInfo = SP.GetElementTotemInfo
local t0 = GetTime()
SP.GetElementTotemInfo = function(self, el)
	if el == 2 then
		if secretNow then return __sim.secret("haveTotem") end
		if fire then return true, "Searing Totem", t0, 60, nil, 1 end
		return false
	end
	return realInfo(self, el)
end
local sounds = 0
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() sounds = sounds + 1 end
local function pass() SP:UpdateReadyReminders(); __sim.advance(0.3); SP:UpdateReadyReminders() end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("firenova", true)
SP:ReadyReminderSetShow("firenova", "ready")
SP:ReadyReminderSetIconOpt("firenova", "soundOnReady", true)
pass()
local f = SP.readyReminderFrames.firenova
check("its frame is made", f ~= nil)
if not f then SP.GetElementTotemInfo = realInfo SP.PlaySoundWithVolume = realPlay finish() return end

-- the menu: the row right under Dim, on WoW: Forever only
local Row = SP.ReadyIconsRow
if Row then
	local grp
	for _, it in ipairs(Row.def.menu({ key = "firenova" })) do if it.text == "When Ready" and it.sub then grp = it end end
	local rows = grp and grp.sub() or {}
	local dimAt, hideAt
	for i, it in ipairs(rows) do
		if it.text == "Dim While No Fire Totem Is Down" then dimAt = i end
		if it.text == "Only Show While a Fire Totem Is Down" then hideAt = i end
	end
	check("menu: Dim While No Fire Totem Is Down is there", dimAt ~= nil)
	if SPCompat.FOREVER then
		check("menu: Only Show While a Fire Totem Is Down, right under Dim", hideAt ~= nil and hideAt == (dimAt or -1) + 1)
	else
		check("menu (TBC Anniversary): no Only Show While a Fire Totem Is Down", hideAt == nil)
	end
end

-- off to start: shown with no fire totem, as always
check("off to start", SP:ReadyReminderIconOpt("firenova", "noFireHide") ~= true)
pass()
check("off: shown with no fire totem down", f:IsShown())

SP:ReadyReminderSetIconOpt("firenova", "noFireHide", true)
pass()
if not SPCompat.FOREVER then
	check("TBC Anniversary: never hidden, even if set", f:IsShown())
else
	check("on, no fire totem: hidden", not f:IsShown())
	local before = sounds
	fire = true
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("a fire totem down: shown", f:IsShown())
	check("coming back for the totem: no Ready sound", sounds == before)
	fire = false
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("the fire totem gone: hidden again", not f:IsShown())

	-- in a fight
	__sim.setCombat(true)
	pass()
	check("in a fight, no fire totem: hidden", not f:IsShown())
	fire = true
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("in a fight, a fire totem down: shown", f:IsShown())
	-- the game keeps the answer hidden: the last one stays
	secretNow = true
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("a hidden answer: as it was (shown)", f:IsShown())
	secretNow, fire = false, false
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("in a fight, the totem gone: hidden", not f:IsShown())
	secretNow = true
	W.fireEvent("PLAYER_TOTEM_UPDATE", 1); pass()
	check("a hidden answer: as it was (hidden)", not f:IsShown())
	secretNow = false
	__sim.setCombat(false)

	-- placing the icons: always there to drag
	SP:ShowAllReadyReminders()
	check("Move the Icons: shown to place it", f:IsShown())
	SP:HideAllReadyReminders()
	pass()
	check("after placing: hidden again with no fire totem", not f:IsShown())
end

-- off again: as before
SP:ReadyReminderSetIconOpt("firenova", "noFireHide", nil)
pass()
check("off again: shown with no fire totem", f:IsShown())

SP.GetElementTotemInfo = realInfo
SP.PlaySoundWithVolume = realPlay
SP:ReadyReminderResetIcon("firenova")
SP:ReadyReminderSetSpell("firenova", false)
SP:UpdateReadyReminders()
finish()
