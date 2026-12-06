-- client: forever
-- (3.0.9.22, uran0 on Discord 12-02: "I would like a timer bar instead of the icon with timer") Clearcasting's
-- Appearance > Progress Bar (off to start): the time it has left as a bar below or above the icon, the same bar (Bar
-- Height, Bar Color) a spell has While On Cooldown. The game drains it on its button (SetDurationBar, Remaining Time), in
-- a fight too; the previews show a sample.
local SP = ShamanPower
local W = __sim.W
local e
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "clearcasting" then e = x end end
if not (e and SP.ReadyProcs) then skip("no Clearcasting reminder here") end

local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 16164 then return true end return KN(id) end
W.fireEvent("SPELLS_CHANGED")
local up = true
local get = C_UnitAuras.GetPlayerAuraBySpellID
C_UnitAuras.GetPlayerAuraBySpellID = function(id)
	if id == 16246 then return up and { spellId = 16246, applications = 0, expirationTime = GetTime() + 15, duration = 15 } or nil end
	return get and get(id)
end
-- what the game's button is handed for the bar
local AB = W.foreverClasses and W.foreverClasses.AuraButton and W.foreverClasses.AuraButton.methods
local handed, hadDB
if AB then
	hadDB = rawget(AB, "SetDurationBar")
	AB.SetDurationBar = function(_, bar, opts) handed = { bar = bar, opts = opts } end
end
local function pass() W.fireEvent("UNIT_AURA", "player", {}); SP:UpdateReadyReminders(); __sim.advance(0.3) end
local function restore()
	if AB then AB.SetDurationBar = hadDB end
	C_UnitAuras.GetPlayerAuraBySpellID = get
	SPCompat.KnowsSpellID = KN
	SP:ReadyReminderResetIcon("clearcasting")
	SP:ReadyReminderSetSpell("clearcasting", false)
	W.fireEvent("SPELLS_CHANGED")
end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("clearcasting", true)
pass()
local f = SP.readyReminderFrames.clearcasting
check("its reminder frame", f ~= nil)
if not f then restore() finish() return end

check("Progress Bar is off to start", (SP:ReadyReminderIconOpt("clearcasting", "barStyle") or "none") == "none")
check("off: no bar handed to the game", handed == nil)

SP:ReadyReminderSetIconOpt("clearcasting", "barStyle", "below")
SP:ReadyReminderSetIconOpt("clearcasting", "barHeight", 6)
SP:ReadyReminderSetIconOpt("clearcasting", "barColor", { r = 1, g = 0.5, b = 0 })
SP:UpdateAllReadyReminderAppearance(); pass()
local bar = handed and handed.bar
check("Below The Icon: a bar handed to the game's button", bar ~= nil and bar.GetObjectType and bar:GetObjectType() == "StatusBar")
local Dir = Enum and Enum.StatusBarTimerDirection
check("it drains with the time left", handed and handed.opts and Dir and handed.opts.direction == Dir.RemainingTime)
if bar then
	local p, rel, rp, x, y = bar:GetPoint(1)
	check("under the icon", p == "TOPLEFT" and rp == "BOTTOMLEFT" and y == -2, tostring(p) .. " " .. tostring(rp) .. " " .. tostring(y))
	check("as wide as the icon", math.abs(bar:GetWidth() - f:GetWidth()) < 0.5, tostring(bar:GetWidth()) .. " vs " .. tostring(f:GetWidth()))
	check("Bar Height", math.abs(bar:GetHeight() - 6) < 0.01, tostring(bar:GetHeight()))
	local r, g, b = bar:GetStatusBarColor()
	check("Bar Color", math.abs(r - 1) < 0.01 and math.abs(g - 0.5) < 0.01 and b < 0.01)
end
-- its name (Show Name) under the bar, not over it
SP:ReadyReminderSetIconOpt("clearcasting", "showNames", true)
SP:UpdateAllReadyReminderAppearance(); pass()
do
	local _, _, _, _, ly = f.label:GetPoint(1)
	checkEq("Show Name: under the bar", ly, -(6 + 4))
end
SP:ReadyReminderSetIconOpt("clearcasting", "showNames", nil)
handed = nil
SP:ReadyReminderSetIconOpt("clearcasting", "barStyle", "above")
SP:UpdateAllReadyReminderAppearance(); pass()
bar = handed and handed.bar
if bar then
	local p, _, rp, _, y = bar:GetPoint(1)
	check("Above The Icon: over it", p == "BOTTOMLEFT" and rp == "TOPLEFT" and y == 2)
else
	check("Above The Icon: a bar handed to the game", false)
end
-- in a fight the game's button still has it
__sim.setCombat(true); pass()
local st = SP.ReadyProcs.of[f]
check("in a fight: handed over (the game drains it)", st and st.barHooked == true)
__sim.setCombat(false); pass()
-- the previews: a sample bar
SP:ShowAllReadyReminders(); __sim.advance(0.2)
st = SP.ReadyProcs.of[f]
check("previews: a sample bar", st and st.demoBar and st.demoBar:IsShown() and math.abs(st.demoBar:GetValue() - 0.8) < 0.01)
SP:HideAllReadyReminders(); __sim.advance(0.2)
-- the menu: Appearance > Progress Bar, its height and color only while it's on
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = SP.ReadyIconsRow and SP.ReadyIconsRow.def.menu({ key = "clearcasting" })
local look = sub(menu, "Appearance")
local rows = look and look.sub and look.sub() or {}
check("Appearance > Progress Bar", sub(rows, "Progress Bar") ~= nil)
check("with Bar Height and Bar Color while it's on", sub(rows, "Bar Height") ~= nil and sub(rows, "Bar Color") ~= nil)
SP:ReadyReminderSetIconOpt("clearcasting", "barStyle", "none")
rows = look and look.sub and look.sub() or {}
check("None: no Bar Height or Bar Color", sub(rows, "Bar Height") == nil and sub(rows, "Bar Color") == nil)
handed = nil
SP:UpdateAllReadyReminderAppearance(); pass()
check("None: no bar handed to the game", handed == nil)
restore()
finish()
