-- client: both
-- (3.0.9.20) three small asks from players, 2026-11-25:
--  * WoW: Forever: Totemic Call sits on the totem bar by default (it was on the Cooldown Bar since Anniversary;
--    a player couldn't find it). Its key follows it there (the binding goes to the button that shows it).
--    TBC Anniversary keeps the Cooldown Bar (with Earth Shield the bar's size doesn't count Totemic Call).
--  * The Totem Range Tracker and totem plates follow General > Show Tooltips (a player: their tooltips
--    showed with it off). The plate's hover highlight stays.
--  * Tremor Reminder's mob list, Add Target inside a dungeon (WoW: Forever hides enemy names there):
--    the chat line says the names don't work in there and the boss fights on the list do.
local SP = ShamanPower
local o = SP.opt

-- Totemic Call
local FOREVER = SPCompat.FOREVER == true
checkEq("the default: Totemic Call on the totem bar on WoW: Forever only", SHAMANPOWER_DEFAULT_VALUES.profile.totemicCallOnTotemBar, FOREVER)
local keepRecall, keepOwn = o.totemicCallOnTotemBar, SP.CdItemOwnOpt and SP:CdItemOwnOpt(2, "onTotemBar")
o.totemicCallOnTotemBar = SHAMANPOWER_DEFAULT_VALUES.profile.totemicCallOnTotemBar
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", nil) end
checkEq("a profile that never set it: where the default puts it", SP:CdItemOpt(2, "onTotemBar"), FOREVER)
if FOREVER then
	check("its key goes to the totem bar's button", SP:GetCooldownButtonByCooldownType(2) == _G.ShamanPowerAutoTotemicCall)
end
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", false) end
check("set to the Cooldown Bar: stays there", SP:CdItemOpt(2, "onTotemBar") == false)
if SP.SetCdItemOpt then SP:SetCdItemOpt(2, "onTotemBar", keepOwn) end
o.totemicCallOnTotemBar = keepRecall

-- tooltips: count what takes the tooltip
local owned = 0
local setOwner = GameTooltip.SetOwner
GameTooltip.SetOwner = function(self, ...) owned = owned + 1 return setOwner(self, ...) end
local keepTips = o.ShowTooltips

if SP.SPRangeLoaded and SP.SPRangeDemo then
	SP:InitSPRange()
	local keepTracked = {}
	for k, v in pairs(ShamanPower_RangeTracker.tracked) do keepTracked[k] = v end
	local id = SP.TrackableTotems[1] and SP.TrackableTotems[1].id
	for _, t in ipairs(SP.TrackableTotems) do ShamanPower_RangeTracker.tracked[t.id] = false end
	ShamanPower_RangeTracker.tracked[id] = true
	SP:SPRangeDemo(true)
	local frame = SP.spRangeFrame
	local btn = frame and frame.totemButtons and frame.totemButtons[id]
	check("the Range Tracker and a totem icon are here", frame ~= nil and btn ~= nil)
	local function hover()
		owned = 0
		frame:GetScript("OnEnter")(frame); frame:GetScript("OnLeave")(frame)
		btn:GetScript("OnEnter")(btn); btn:GetScript("OnLeave")(btn)
		return owned
	end
	o.ShowTooltips = false
	checkEq("Show Tooltips off: no Range Tracker tooltips", hover(), 0)
	o.ShowTooltips = true
	checkEq("Show Tooltips on: the tracker's and the icon's tooltips, as before", hover(), 2)
	SP:SPRangeDemo(false)
	for k, v in pairs(keepTracked) do ShamanPower_RangeTracker.tracked[k] = v end
end

if SP.CreateTotemPlateFrame then
	SP.totemPlateCache = SP.totemPlateCache or {}
	local plate = SP:CreateTotemPlateFrame(CreateFrame("Frame"))
	plate.totemInfo = { name = "Healing Stream Totem" }
	plate.isEnemy = false
	local function hoverPlate()
		owned = 0
		plate:GetScript("OnEnter")(plate)
		local lit = plate.highlight:GetAlpha()
		plate:GetScript("OnLeave")(plate)
		return owned, lit
	end
	o.ShowTooltips = false
	local n, lit = hoverPlate()
	checkEq("Show Tooltips off: no totem plate tooltip", n, 0)
	check("off: the plate still lights up on hover", lit and lit > 0)
	o.ShowTooltips = true
	n, lit = hoverPlate()
	checkEq("on: the plate's tooltip, as before", n, 1)
end
GameTooltip.SetOwner = setOwner
o.ShowTooltips = keepTips

-- Tremor Reminder's Add Target inside a dungeon
if SP.ShowMobList and SP.TremorReminderTargetName then
	SP:ShowMobList()
	local f = _G.ShamanPowerMobListFrame
	local tgt
	for _, c in ipairs({ f.body:GetChildren() }) do
		if c.text and c.text.GetText and c.text:GetText() == "Add target" then tgt = c end
	end
	check("the mob list's Add target button", tgt ~= nil)
	if tgt then
		local said = {}
		local keepPrint, keepName, keepInst = print, SP.TremorReminderTargetName, IsInInstance
		print = function(s) said[#said + 1] = tostring(s) end
		SP.TremorReminderTargetName = function() return nil, true end   -- the name hidden
		IsInInstance = function() return true, "party" end
		tgt:GetScript("OnClick")(tgt)
		check("in a dungeon: says names don't work in there", said[1] and said[1]:find("inside dungeons and raids", 1, true) ~= nil)
		check("and that the boss fights on its list do", said[1] and said[1]:find("boss fight on its list", 1, true) ~= nil)
		said = {}
		IsInInstance = function() return false, "none" end
		tgt:GetScript("OnClick")(tgt)
		check("outside: the line as before", said[1] and said[1]:find("the game is hiding its name", 1, true) ~= nil)
		print, SP.TremorReminderTargetName, IsInInstance = keepPrint, keepName, keepInst
	end
	SP:HideMobList()
end
finish()
