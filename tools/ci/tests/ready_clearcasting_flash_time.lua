-- client: forever
-- (3.0.9.20) Clearcasting (a Ready Reminder that shows while the buff is on you):
--  * Kai on Discord 11-21: "When clearcasting procs, is there something similar to the ready flash reminder type popup":
--    it is on the Ready Flash tab now and flashes the moment it procs: out of a fight from the buff, in a fight from the
--    game's own button showing (the moment its Sound already used). No Flash Early for it (no cooldown).
--  * Rakii on Discord 11-22: "a timer option ... that you see how long the proc is there": Appearance > Time Left (off
--    to start): the seconds left in the middle, written by the game on its button (SetDurationText), in a fight too.
local SP = ShamanPower
local W = __sim.W
local e
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "clearcasting" then e = x end end
check("Clearcasting is in the catalog", e ~= nil and e.proc ~= nil)
if not (e and SP.ReadyProcs) then finish() return end

local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 16164 then return true end return KN(id) end
W.fireEvent("SPELLS_CHANGED")
local up = false
local get = C_UnitAuras.GetPlayerAuraBySpellID
C_UnitAuras.GetPlayerAuraBySpellID = function(id)
	if id == 16246 then return up and { spellId = 16246, applications = 0, expirationTime = GetTime() + 15, duration = 15 } or nil end
	return get and get(id)
end
-- what the game's button is handed for the time left
local AB = W.foreverClasses and W.foreverClasses.AuraButton and W.foreverClasses.AuraButton.methods
local handed, hadDT
if AB then
	hadDT = rawget(AB, "SetDurationText")
	AB.SetDurationText = function(_, fs, opts) handed = { fs = fs, opts = opts } end
end
local function pass() W.fireEvent("UNIT_AURA", "player", {}); SP:UpdateReadyReminders(); __sim.advance(0.3) end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("clearcasting", true)
pass()
local f = SP.readyReminderFrames.clearcasting
check("its reminder frame", f ~= nil)
if not f then finish() return end

-- ---- Time Left ----
check("Time Left is off to start", SP:ReadyReminderIconOpt("clearcasting", "procTime") ~= true)
check("off: nothing handed to the game", handed == nil)
SP:ReadyReminderSetIconOpt("clearcasting", "procTime", true)
SP:UpdateAllReadyReminderAppearance(); pass()
check("on: the time text handed to the game's button", handed ~= nil and handed.fs ~= nil)
check("a text of ours, with a font", handed and handed.fs and handed.fs.GetFont and handed.fs:GetFont() ~= nil)
-- the previews (Unlock UI): a sample time
SP:ShowAllReadyReminders(); __sim.advance(0.2)
local st = SP.ReadyProcs.of[f]
check("previews: a sample time on it", st and st.demoTime and st.demoTime:IsShown() and st.demoTime:GetText() == "12",
	tostring(st and st.demoTime and st.demoTime:GetText()))
SP:HideAllReadyReminders(); __sim.advance(0.2)
-- the menu: Appearance > Time Left
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = SP.ReadyIconsRow and SP.ReadyIconsRow.def.menu({ key = "clearcasting" })
local look = sub(menu, "Appearance")
check("Appearance > Time Left", look and look.sub and sub(look.sub(), "Time Left") ~= nil)
SP:ReadyReminderSetIconOpt("clearcasting", "procTime", nil)
SP:UpdateAllReadyReminderAppearance(); pass()

-- ---- the Ready Flash ----
local function flashing() local fl = _G.ShamanPowerReadyFlash; return fl ~= nil and fl.spPlaying == e end
local function settle() for _ = 1, 40 do __sim.advance(0.1) end end
SP:ReadyReminderSetIconOpt("clearcasting", "flash", true)
up = false; pass()
up = true; pass()
check("out of a fight: it flashes the moment it procs", flashing())
settle()
up = false; pass(); settle()
-- in a fight: the game's button showing is the moment
__sim.setCombat(true); pass()
st = SP.ReadyProcs.of[f]
check("in a fight: the game's button is there", st and st.button ~= nil)
if st and st.button then
	st.button:Hide(); __sim.advance(0.05)
	st.button:Show(); __sim.advance(0.05)
	check("in a fight: it flashes when the game shows it", flashing())
end
__sim.setCombat(false); pass(); settle()
-- off: no flash
SP:ReadyReminderSetIconOpt("clearcasting", "flash", nil)
up = false; pass()
up = true; pass()
check("Ready Flash off: no flash", not flashing())
up = false; pass()

-- the Ready Flash tab: Clearcasting in it, no Flash Early for it
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.readyFlashIcons
local inTab = false
if row then
	local out = {}
	row.def.list(out)
	for _, x in ipairs(out) do if x.key == "clearcasting" then inTab = true end end
	local items = row.def.menu(e)
	check("its Ready Flash menu: no Flash Early", sub(items, "Flash Early") == nil)
	local rf = sub(items, "Ready Flash")
	check("its Ready Flash menu says when it procs", rf and rf.words and rf.words:find("procs", 1, true) ~= nil)
	local es
	for _, x in ipairs(SP.ReadyReminderSpells) do if x.key == "earthshock" then es = x end end
	check("a spell keeps Flash Early", es and sub(row.def.menu(es), "Flash Early") ~= nil)
end
check("the Ready Flash tab has Clearcasting", inTab)

if AB then AB.SetDurationText = hadDT end
C_UnitAuras.GetPlayerAuraBySpellID = get
SPCompat.KnowsSpellID = KN
SP:ReadyReminderResetIcon("clearcasting")
SP:ReadyReminderSetSpell("clearcasting", false)
W.fireEvent("SPELLS_CHANGED")
finish()
