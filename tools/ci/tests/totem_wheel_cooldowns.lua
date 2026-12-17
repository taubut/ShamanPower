-- client: both
-- (3.0.9.24, the owner 12-17: "would be awesome to see CD timers on the totems AS AN OPTION to turn on ... like ALL other
-- spots we show CD's ... number, radial, color fill back in, color grey out") Totem Wheel > Show Totem Cooldown Timers,
-- off to start: each totem's cooldown on the ring, drawn by the core as the flyouts' are (PaintTotemCooldownLook, the
-- engine's on WoW: Forever), with the wheel's own Cooldown Style (Clock Sweep, Vertical - Grays Out, Vertical - Fills
-- Back In, None), Sweep Direction, Clock Sweep Edge and Show Cooldown Time. The Totem Bar keeps its own settings.
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.CdLook and SP.PaintTotemCooldownLook and SP.TotemWheelCdLookRow) then skip("no Show Totem Cooldown Timers here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook = SP.opt.totemWheels, SP.opt.totemWheel
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}

local picks = {}
for _, t in ipairs(WH.AllTotems()) do
	if SP:KnowsTotem(t.e, t.i) and #picks < 3 then picks[#picks + 1] = t end
end
if #picks < 3 then skip("fewer than 3 known totems here") end
for _, t in ipairs(picks) do WH.PlaceTotem(1, t.key) end
WH.Push()

-- off to start
check("off to start", WH.Look("cdOn") == false and WH.CdLook() == nil)
local real = SP.PaintTotemCooldownLook
local calls = {}
SP.PaintTotemCooldownLook = function(self, btn, spellID, look) calls[#calls + 1] = { btn = btn, id = spellID, look = look } end
WH.Open(1)
checkEq("off: the ring draws no cooldowns", #calls, 0)
WH.Close()
-- on: every totem on the ring, its own spell, the wheel's look
WH.SetLook("cdOn", true)
WH.Open(1)
checkEq("on: each totem on the ring asked", #calls, 3)
check("its own spell", calls[1] and calls[1].id == WH.slots[1][1].id)
check("the wheel's look: Clock Sweep, the edge, the time", calls[1] and calls[1].look.style == "radial"
	and calls[1].look.edge == true and calls[1].look.text == true)
WH.Close()
SP.PaintTotemCooldownLook = real

-- a saved off stays off (the look's own reading)
WH.SetLook("cdText", false)
check("Show Cooldown Time off: read as off", WH.Look("cdText") == false and WH.CdLook().text == false)
WH.SetLook("cdText", true)

-- drawn: each style on a ring icon, as the core draws a flyout's (plain numbers here: 8 of 10 seconds left)
WH.Open(1)
local b = WH.ring.icons[1]
local function draw(style, text)
	return SP:PaintTotemCooldownLook(b, nil, { style = style, text = text ~= false, edge = true }, GetTime() - 2, 10)
end
check("Clock Sweep: drawn", draw("radial"))
check("Clock Sweep: the time on the totem", b.cooldownText:IsShown() and (b.cooldownText:GetText() or ""):find("^%d") ~= nil,
	tostring(b.cooldownText:GetText()))
check("Clock Sweep: no gray bar", not (b.cdSweep and b.cdSweep:IsShown()))
draw("vertical")
check("Vertical - Grays Out: the gray copy", b.cdSweep and b.cdSweep:IsShown())
draw("reverse")
check("Vertical - Fills Back In: the gray copy", b.cdSweep and b.cdSweep:IsShown())
draw("none")
check("None: no sweep, the time only", not (b.cdSweep and b.cdSweep:IsShown()) and b.cooldownText:IsShown())
draw("radial", false)
check("Show Cooldown Time off: no number", not b.cooldownText:IsShown())
check("past its end: taken off", not SP:PaintTotemCooldownLook(b, nil, { style = "radial" }, GetTime() - 20, 10)
	and not b.cooldownText:IsShown())
WH.Close()

-- the Totem Bar keeps its own settings (no look given)
local o = SP.opt
local keepSweep = o.totemCooldownSweep
o.totemCooldownSweep = "vertical"
check("the Totem Bar: its own Cooldown Style", (SP:TotemCooldownLook(nil)) == "vertical")
check("the wheel's: its own", (SP:TotemCooldownLook(WH.CdLook())) == "radial")
o.totemCooldownSweep = keepSweep

-- WoW: Forever: the engine draws it, handed the wheel's look
if SP:EngineCooldownsOn() then
	local realFeed, got = SP.FeedEngineCooldown, nil
	SP.FeedEngineCooldown = function(self, btn, spellID, running, look) got = look end
	SP:PaintTotemCooldownLook(b, picks[1].id or WH.slots[1][1].id, WH.CdLook())
	check("WoW: Forever: the engine gets the wheel's look", got and got.style == "radial")
	SP.FeedEngineCooldown = realFeed
end

-- the live preview: only a totem with a real cooldown shows one (the owner 12-17: "why does the preview show it on
-- stoneskin which has no CD?"); gone with the preview. (The sim has no spell data: GetSpellBaseCooldown answers 0 for
-- all. The game's own numbers here: Earthbind 15 s, every other totem the global cooldown, as a no-cooldown totem has.)
local realBase = GetSpellBaseCooldown
GetSpellBaseCooldown = function(id) if id == 2484 then return 15000, 1500 end return 0, 1500 end
local ebKey, plainKey
for _, t in ipairs(WH.AllTotems()) do
	if SP:KnowsTotem(t.e, t.i) then
		if t.id == 2484 then ebKey = t.key
		elseif not WH.BaseCooldown(t.id) and not plainKey then plainKey = t.key end
	end
end
if ebKey and plainKey and WH.BaseCooldown(2484) then
	WH.Cfg(1).totems = { plainKey, ebKey }
	WH.Push()
	SP:TotemWheelDemo(true)
	local f = WH.ring
	local onPlain = f.icons[1].cooldownText:IsShown()
	check("the live preview: no cooldown on a totem without one", not onPlain)
	check("the live preview: Earthbind's, its own length", f.icons[2].cooldownText:IsShown() and f.demoIcon == f.icons[2])
	SP:TotemWheelDemo(false)
	check("and gone with the preview", not f.icons[2].cooldownText:IsShown() and not f.icons[2].spCd)
	WH.Cfg(1).totems = {}
	for _, t in ipairs(picks) do WH.PlaceTotem(1, t.key) end
else
	check("Earthbind and a totem without a cooldown, to show the preview with", false)
end
GetSpellBaseCooldown = realBase

-- the page: the rows, the pictures, Reset Page Settings
local page = SP.options.args.fluffy.args.totemwheel_page
local A = page.args
check("its rows", A.cdOn and A.cdLook and A.cdDir and A.cdEdge and A.cdText)
check("Sweep Direction: only with a vertical style", A.cdDir.hidden() and not A.cdEdge.hidden())
local body = CreateFrame("Frame", nil, UIParent)
body:SetSize(900, 400)
local Row = SP.TotemWheelCdLookRow
-- the owner 12-17: turned on, the pictures stayed grayed and took no clicks. The switch's change runs the page's
-- refresh (Widgets:RefreshAll(body): body._spRefreshers); the pictures join it
WH.SetLook("cdOn", false)
local rf = Row:Render(body, 0, 0, 900)
checkEq("four pictures", rf and #rf.cards, 4)
check("off: the pictures grayed back", rf.cards[1]:GetAlpha() < 0.5 and rf.cards[1].off)
WH.SetLook("cdOn", true)
for _, fn in ipairs(body._spRefreshers or {}) do fn() end
check("turned on: the page's refresh brings the pictures on", rf.cards[1]:GetAlpha() == 1 and not rf.cards[1].off)
check("and the picked one marked", rf.cards[1].sel:IsShown())
-- still pictures (no cooldown code): what each style does
local function pic(choice) for _, card in ipairs(rf.cards) do if card.choice == choice then return card.ic end end end
check("Clock Sweep's picture: the dark sweep and its edge", pic("radial").quads[1]:IsShown() and pic("radial").hand:IsShown())
check("Grays Out's picture: a third gray", pic("vertical").gray:IsShown()
	and math.abs(pic("vertical").gray:GetHeight() - 64 / 3) < 1)
check("Fills Back In's picture: two thirds gray", pic("reverse").gray:IsShown()
	and math.abs(pic("reverse").gray:GetHeight() - 128 / 3) < 1)
check("None's picture: the time only", not pic("none").gray:IsShown() and not pic("none").quads[1]:IsShown()
	and pic("none").num:IsShown())
WH.SetLook("cdEdge", false); Row:Paint()
check("Clock Sweep Edge off: the picture's edge goes", not pic("radial").hand:IsShown())
WH.SetLook("cdText", false); Row:Paint()
check("Show Cooldown Time off: no number in the pictures", not pic("none").num:IsShown())
WH.SetLook("cdEdge", true); WH.SetLook("cdText", true); Row:Paint()
local vert
for _, card in ipairs(rf.cards) do if card.choice == "vertical" then vert = card end end
vert:Click()
checkEq("Vertical - Grays Out's picture picks it", WH.Look("cdStyle"), "vertical")
check("Sweep Direction shows now", not A.cdDir.hidden() and A.cdEdge.hidden())
WH.SetLook("cdOn", false)
Row:Paint()
local none
for _, card in ipairs(rf.cards) do if card.choice == "none" then none = card end end
none:Click()
checkEq("Show Totem Cooldown Timers off: the pictures pick nothing", WH.Look("cdStyle"), "vertical")
WH.SetLook("cdOn", true)
SP:TotemWheelResetPage()
check("Reset Page Settings: off again, Clock Sweep", WH.Look("cdOn") == false and WH.Look("cdStyle") == "radial")
Row:Release()

SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
WH.Push()
finish()
