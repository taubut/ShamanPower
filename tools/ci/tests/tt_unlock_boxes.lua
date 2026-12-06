-- client: both
-- (3.0.9.22) Target Tracker in Unlock UI: Flame Shock, Frost Shock, Stormstrike and Purge each get their box
-- whenever their Show On Every Enemy's Nameplate is off, whatever else is set (Where Your Debuffs Show on your
-- target's nameplate, Hide This Icon, no debuff running). With it on, that spell has no box.
local SP = ShamanPower
if not (SP.TT_Set and SP.TT_Get and SP.TT_SetPage and SP.TargetTrackerDebuffsDemo) then skip("no Target Tracker here") end
local mods = {}
for _, m in ipairs(SP.UnlockModules or {}) do mods[m.key] = m end
check("Target Tracker's two boxes are in Unlock UI's list", mods.ttdebuffs ~= nil and mods.ttpurge ~= nil)
if not (mods.ttdebuffs and mods.ttpurge) then finish() end

local SPELLS = { "fs", "frs", "ss", "purge" }
local keep = { showOn = SP:TT_GetPage("showOn"), arrange = SP:TT_GetPage("arrange") }
for _, k in ipairs(SPELLS) do keep[k] = { plates = SP:TT_Get(k, "everyPlate"), shown = SP:TT_Get(k, "shown") } end

local function boxOn(m) local ok, r = pcall(m.enabled) return ok and r == true end
-- the debuffs' box as wide as these spells' stand-ins side by side
local function wideAs(keys)
	SP:TargetTrackerDebuffsDemo(true)
	local w = ShamanPowerTargetTrackerDebuffs:GetWidth()
	SP:TargetTrackerDebuffsDemo(false)
	local want, gap = 0, SP:TT_GetPage("spacing") or 6
	for i, k in ipairs(keys) do want = want + SP:TT_Get(k, "size") + (i > 1 and gap or 0) end
	return math.abs(w - want) < 0.5, ("%s wide, wanted %s"):format(tostring(w), tostring(want))
end

SP:TT_SetPage("showOn", "plate")   -- (the old box came only with Anywhere on Screen)
SP:TT_SetPage("arrange", "row")
for _, k in ipairs(SPELLS) do SP:TT_Set(k, "everyPlate", false) end
SP:TT_Set("fs", "shown", false)    -- Hide This Icon: still its box to move

check("every nameplate off: the debuffs' box", boxOn(mods.ttdebuffs))
check("every nameplate off: Purge's box", boxOn(mods.ttpurge))
check("all three stand-ins in it", wideAs({ "fs", "frs", "ss" }))

SP:TT_Set("fs", "everyPlate", true)
check("Flame Shock on every nameplate: the box has Frost Shock and Stormstrike only", wideAs({ "frs", "ss" }))
SP:TT_Set("frs", "everyPlate", true)
SP:TT_Set("ss", "everyPlate", true)
check("all three on every nameplate: no debuffs' box", not boxOn(mods.ttdebuffs))
SP:TT_Set("purge", "everyPlate", true)
check("Purge on every nameplate: no Purge box", not boxOn(mods.ttpurge))

-- put everything back
for _, k in ipairs(SPELLS) do
	SP:TT_Set(k, "everyPlate", keep[k].plates)
	SP:TT_Set(k, "shown", keep[k].shown)
end
SP:TT_SetPage("showOn", keep.showOn)
SP:TT_SetPage("arrange", keep.arrange)
finish()
