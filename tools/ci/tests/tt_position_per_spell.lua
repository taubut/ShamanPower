-- client: both
-- (3.0.9.22) Target Tracker: Where Your Debuffs Show is each debuff's own Position (its right-click menu, like
-- Purge's). A choice saved before goes to Flame Shock, Frost Shock and Stormstrike once; each one then shows in
-- the row of its own Position (Anywhere on Screen, your target's nameplate, under the target frame); the page's
-- dropdown is gone.
local SP = ShamanPower
if not (SP.TT_Get and SP.TT_Set and SP.TT_RowOf and SP.TargetTrackerRefresh and SP.TT_SetEnabled) then skip("no Target Tracker here") end
local DEBUFFS = { "fs", "frs", "ss" }
local sv = ShamanPower_TargetTracker
local keepOn = SP:TT_Enabled()
local keepPos = {}
for _, k in ipairs(DEBUFFS) do keepPos[k] = SP:TT_Get(k, "showOn") end

-- a saved Where Your Debuffs Show from before (or an old import): moved to the three, once
for _, k in ipairs(DEBUFFS) do SP:TT_Set(k, "showOn", "screen") end
sv.showOn = "frame"
SP:TargetTrackerRefresh()
for _, k in ipairs(DEBUFFS) do checkEq(k .. ": the old page choice moved to its own Position", SP:TT_Get(k, "showOn"), "frame") end
checkEq("the page's own is back at its start (moved only once)", sv.showOn, "spot")
SP:TT_Set("frs", "showOn", "screen")
SP:TargetTrackerRefresh()
checkEq("a Position set after the move stays", SP:TT_Get("frs", "showOn"), "screen")
-- one of them with its own Position already: the old page choice leaves it alone
SP:TT_Set("fs", "showOn", "plate")
SP:TT_Set("frs", "showOn", "screen")
SP:TT_Set("ss", "showOn", "screen")
sv.showOn = "frame"
SP:TargetTrackerRefresh()
checkEq("its own Position wins over the old page choice", SP:TT_Get("fs", "showOn"), "plate")
checkEq("the others take the old page choice", SP:TT_Get("ss", "showOn"), "frame")

-- each one in the row of its own Position
SP:TT_SetEnabled(true)
SP:TT_Set("fs", "showOn", "frame")
SP:TT_Set("frs", "showOn", "screen")
SP:TT_Set("ss", "showOn", "plate")
local rows, icons = {}, {}
for _, k in ipairs(DEBUFFS) do rows[k], icons[k] = SP:TT_RowOf(k) end
check("three rows, one for each Position", rows.fs and rows.frs and rows.ss and rows.fs ~= rows.frs and rows.frs ~= rows.ss
	and rows.fs ~= rows.ss and true or false)
checkEq("Anywhere on Screen: the spot you place (Unlock UI's box)", rows.frs, ShamanPowerTargetTrackerDebuffs)
for _, k in ipairs(DEBUFFS) do
	if icons[k] then checkEq(k .. ": its icon sits in its own row", icons[k]:GetParent(), rows[k]) end
end
local _, under = rows.fs:GetPoint(1)
check("Under The Target Frame: hangs off the target frame", under ~= nil and (under == TargetFrame or under == _G.TargetFrameSpellBar))
check("Your Target's Nameplate: the nameplate's smaller scale", rows.ss:GetScale() < 1 and rows.frs:GetScale() == 1)
-- the page asks for Flame Shock's (the setup tour's one choice) and sets all three
checkEq("the setup tour's choice reads Flame Shock's", SP:TT_GetPage("showOn"), "frame")
SP:TT_SetPage("showOn", "spot")
for _, k in ipairs(DEBUFFS) do checkEq(k .. ": the setup tour's choice sets it", SP:TT_Get(k, "showOn"), "screen") end

-- the page has no Where Your Debuffs Show any more
local found = false
local seen = {}
local function walk(t)
	if type(t) ~= "table" or seen[t] then return end
	seen[t] = true
	if t.name == "Where Your Debuffs Show" and t.type == "select" then found = true end
	for _, v in pairs(t) do walk(v) end
end
walk(SP.options)
check("no Where Your Debuffs Show on the page", not found)

-- put everything back
for _, k in ipairs(DEBUFFS) do SP:TT_Set(k, "showOn", keepPos[k]) end
SP:TT_SetEnabled(keepOn)
finish()
