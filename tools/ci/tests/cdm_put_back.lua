-- client: forever
-- (3.0.9.26, ResidentRedhead on Discord 12-09: "The base cooldown manager no longer comes up after uninstalling the
-- mod") Set Up The Cooldown Manager turned off puts back what its setup changed: the layout each spec used before
-- (ShamanPower's own stays in the list), the Cooldown Manager off again if the setup turned it on, the Tracked Buffs
-- bar's Edit Mode Visibility as it was. It asks first (its button reloads); with nothing of the player's changed the
-- switch just goes off, as before. A setup from before 3.0.9.26 kept only the whole string before: read for it.
local SP = ShamanPower
if not (SP.ShieldGoneSetup and SP.CdmPutBack and SP.CdmPutBackAsk and SP.CdmPutBackPlan and SP.db and SP.db.char) then
	skip("no Shield Charges Cooldown Manager setup here")
end
local c = SP.db.char
local keep = { notes = c.cdmPutBack, hide = SP.opt.cdmHideShieldIcon, declined = SP.opt.cdmShieldDeclined,
	backup = SP.opt.cdmLayoutBackup }
c.cdmPutBack = nil

-- the game's Edit Mode (as cdm_tracked_visible.lua): the Tracked Buffs bar on In Combat
local realE, realM = C_EditMode, EditModePresetLayoutManager
local realEnum = { s = Enum.EditModeSystem, i = Enum.EditModeCooldownViewerSystemIndices,
	v = Enum.EditModeCooldownViewerSetting, vis = Enum.CooldownViewerVisibleSetting, cat = Enum.CooldownViewerCategory }
Enum.EditModeSystem = { CooldownViewer = 20 }
Enum.EditModeCooldownViewerSystemIndices = { Essential = 1, Utility = 2, BuffIcon = 3, BuffBar = 4 }
Enum.EditModeCooldownViewerSetting = { IconSize = 3, VisibleSetting = 6, HideWhenInactive = 8 }
Enum.CooldownViewerVisibleSetting = { Always = 0, InCombat = 1, Hidden = 2 }
Enum.CooldownViewerCategory = { Essential = 0, Utility = 1, TrackedBuff = 2, TrackedBar = 3, HiddenActive = -1, HiddenPassive = -2 }
local ALWAYS, INCOMBAT = 0, 1
local editLayouts = { activeLayout = 3, layouts = { { layoutName = "Mine", systems = {
	{ system = 20, systemIndex = 3, settings = { { setting = 6, value = INCOMBAT } } } } } } }
C_EditMode = { GetLayouts = function() return editLayouts end, SaveLayouts = function(info) editLayouts = info end }
EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return { {}, {} } end }
local function barVis() return editLayouts.layouts[1].systems[1].settings[1].value end

-- the Cooldown Manager on / off
local cvar = "0"
local realCVar = C_CVar
C_CVar = { GetCVar = function(k) if k == "cooldownViewerEnabled" then return cvar end end,
	SetCVar = function(k, v) if k == "cooldownViewerEnabled" then cvar = tostring(v) end end }

-- a stand-in Cooldown Manager: the store kept as a table behind a key string (as cdm_layout.lua)
local LS_CID, LS_ID = 200311, 324
for _, set in ipairs(SP.ShieldAuraSets or {}) do if set.name == "Lightning Shield" and set.ids[1] then LS_ID = set.ids[1] end end
local store, saved, n = {}, nil, 0
local realC, realEnc, realKnows = C_CooldownViewer, C_EncodingUtil, SPCompat.KnowsSpellID
C_EncodingUtil = {
	SerializeCBOR = function(t) n = n + 1; store["k" .. n] = t; return "k" .. n end,
	CompressString = function(s) return s end, DecompressString = function(s) return s end,
	EncodeBase64 = function(s) return s end, DecodeBase64 = function(s) return s end,
	DeserializeCBOR = function(s) return store[s] end,
}
C_CooldownViewer = {
	IsCooldownViewerAvailable = function() return true end,
	GetLayoutData = function() return saved end,
	SetLayoutData = function(s) saved = s end,
	GetCooldownViewerCategorySet = function(cat) if cat == 2 then return { LS_CID, 31 } end if cat == 0 then return { 11 } end return {} end,
	GetCooldownViewerCooldownInfo = function(id) if id == LS_CID then return { spellID = LS_ID } end return { spellID = 1000 + id } end,
}
SPCompat.KnowsSpellID = function(id) return id == LS_ID end
__sim.W.fireEvent("SPELLS_CHANGED")
local spec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization and C_SpecializationInfo.GetSpecialization())
	or (GetSpecialization and GetSpecialization()) or 0
local TAG = (select(3, UnitClass("player")) or 0) * 10 + (tonumber(spec) or 0)
local function seed(data) n = n + 1; store["k" .. n] = data; saved = "1|k" .. n; return saved end
local function now() return store[(saved or ""):gsub("^1|", "")] end
local function activeName() local d = now(); local id = d[2][TAG]; return id and d[4][id] or "default", id end

-- the player's own layout "Mine" (ID 1) in use; the Cooldown Manager off; the bar on In Combat
seed({ [1] = 5, [2] = { [TAG] = 1 }, [3] = { [TAG] = { [1] = { [2] = { [0] = { 11 } } } } }, [4] = { [1] = "Mine" } })
local ok, why = SP:ShieldGoneSetup()
check("the setup works: " .. tostring(why), ok)
checkEq("ShamanPower's layout in use", (activeName()), "ShamanPower")
checkEq("the setup turned the Cooldown Manager on", cvar, "1")
checkEq("the setup put the bar on Always", barVis(), ALWAYS)
local pb = c.cdmPutBack or {}
checkEq("kept: the layout before (Mine)", pb.layout and pb.layout[TAG], 1)
check("kept: the Cooldown Manager was off", pb.viewerOff == true)
checkEq("kept: the bar was In Combat", pb.tracked, INCOMBAT)
SP:ShieldGoneSetup()
checkEq("set up again: still Mine kept (not ShamanPower's own)", c.cdmPutBack.layout[TAG], 1)

-- the switch turned off: the question first, nothing changed until its button
local function findArg(t)
	if type(t) ~= "table" then return nil end
	if t.shieldcharges_cdm then return t.shieldcharges_cdm end
	for _, v in pairs(t) do if type(v) == "table" then local r = findArg(v.args or (v ~= t and nil)) if r then return r end end end
end
local sw = findArg(SP.options and SP.options.args)
local asked
local realDialog = SP.ShowSPDialog
SP.ShowSPDialog = function(_, spec2) asked = spec2 end
local reloads = 0
local realUI = C_UI
C_UI = { Reload = function() reloads = reloads + 1 end }
if sw then
	sw.set(nil, false)
	check("off: the question", asked ~= nil and asked.key == "cdmPutBack")
	check("the question names the layout", asked and asked.text:find("Mine", 1, true) ~= nil)
	check("the question says the Cooldown Manager goes off", asked and asked.text:find("off again", 1, true) ~= nil)
	check("the question says the bar goes back to In Combat", asked and asked.text:find("back to In Combat", 1, true) ~= nil)
	check("asked: nothing changed yet", SP.opt.cdmHideShieldIcon == true and (activeName()) == "ShamanPower")
	-- Cancel: the switch stays on
	asked.buttons[2].onClick()
	check("Cancel: still set up", SP.opt.cdmHideShieldIcon == true and (activeName()) == "ShamanPower" and cvar == "1")
	-- Put It Back and Reload
	asked.buttons[1].onClick()
	checkEq("put back: Mine in use again", (activeName()), "Mine")
	check("put back: ShamanPower's layout stays in the list", now()[4][2] == "ShamanPower" or now()[4][3] == "ShamanPower")
	checkEq("put back: the Cooldown Manager off again", cvar, "0")
	checkEq("put back: the bar on In Combat again", barVis(), INCOMBAT)
	check("put back: WoW's shield icon shown (the switch off)", SP.opt.cdmHideShieldIcon == false)
	check("put back: the shield question isn't asked again", SP.opt.cdmShieldDeclined == true)
	checkEq("put back: one reload", reloads, 1)
	check("put back: nothing left to put back", SP.CdmPutBackPlan() == nil)
	-- the switch off again with nothing of the player's changed: it just goes off, as before
	asked = nil
	SP.opt.cdmHideShieldIcon = true
	sw.set(nil, false)
	check("nothing to put back: no question, the switch off", asked == nil and SP.opt.cdmHideShieldIcon == false)
else
	skip("no Set Up The Cooldown Manager switch found")
end

-- a setup from before 3.0.9.26: nothing kept but the whole string before (Mine in use in it)
c.cdmPutBack = nil
local before = seed({ [1] = 5, [2] = { [TAG] = 1 }, [3] = { [TAG] = { [1] = {}, [2] = {} } }, [4] = { [1] = "Mine", [2] = "ShamanPower" } })
SP.opt.cdmLayoutBackup = before
seed({ [1] = 5, [2] = { [TAG] = 2 }, [3] = { [TAG] = { [1] = {}, [2] = {} } }, [4] = { [1] = "Mine", [2] = "ShamanPower" } })
local plan = SP.CdmPutBackPlan()
checkEq("an older setup: Mine read from the string before", plan and plan.tags[TAG], 1)
-- the layout it used is gone: WoW's default one
seed({ [1] = 5, [2] = { [TAG] = 2 }, [3] = { [TAG] = { [2] = {} } }, [4] = { [2] = "ShamanPower" } })
plan = SP.CdmPutBackPlan()
checkEq("the old layout is gone: WoW's default layout (ID 0)", plan and plan.tags[TAG], 0)
SP.opt.cdmHideShieldIcon = true
-- (the review's B2) the game stores WoW's default layout as ID 0; no entry would hand the spec its first layout,
-- ShamanPower's, so 0 is written, never left out
check("put back to the default: 0 written for the spec", SP:CdmPutBack() and now()[2][TAG] == 0, tostring(now()[2][TAG]))

-- (the review's B2) the usual case: no layout of the player's own before the setup (no entry for the spec)
c.cdmPutBack = nil
SP.opt.cdmLayoutBackup = nil
seed({ [1] = 5, [2] = {}, [3] = {}, [4] = {} })
check("no layout before: the setup works", (SP:ShieldGoneSetup()))
checkEq("no layout before: kept as WoW's default (0)", c.cdmPutBack and c.cdmPutBack.layout[TAG], 0)
check("put back: WoW's default layout in use (0), not ShamanPower's", SP:CdmPutBack() and now()[2][TAG] == 0, tostring(now()[2][TAG]))
local saidName = false
seed({ [1] = 5, [2] = { [TAG] = 7 }, [3] = { [TAG] = { [7] = {} } }, [4] = { [7] = "ShamanPower" } })
c.cdmPutBack = { layout = { [TAG] = 0 } }
plan = SP.CdmPutBackPlan()
for _, nm in ipairs(plan and plan.names or {}) do if nm == "WoW's default layout" then saidName = true end end
check("the question names it WoW's default layout", saidName)

-- in a fight: refused, nothing changed
seed({ [1] = 5, [2] = { [TAG] = 2 }, [3] = { [TAG] = { [1] = {}, [2] = {} } }, [4] = { [1] = "Mine", [2] = "ShamanPower" } })
SP.opt.cdmHideShieldIcon = true
asked = nil
__sim.setCombat(true)
check("in a fight: the switch stays (refused)", SP:CdmPutBackAsk() == true and asked == nil and SP.opt.cdmHideShieldIcon == true)
check("in a fight: CdmPutBack refuses", not SP:CdmPutBack() and (activeName()) == "ShamanPower")
__sim.setCombat(false)

-- put back
SP.ShowSPDialog, C_UI = realDialog, realUI
C_CooldownViewer, C_EncodingUtil, SPCompat.KnowsSpellID, C_CVar = realC, realEnc, realKnows, realCVar
C_EditMode, EditModePresetLayoutManager = realE, realM
Enum.EditModeSystem, Enum.EditModeCooldownViewerSystemIndices = realEnum.s, realEnum.i
Enum.EditModeCooldownViewerSetting, Enum.CooldownViewerVisibleSetting = realEnum.v, realEnum.vis
Enum.CooldownViewerCategory = realEnum.cat
c.cdmPutBack = keep.notes
SP.opt.cdmHideShieldIcon, SP.opt.cdmShieldDeclined, SP.opt.cdmLayoutBackup = keep.hide, keep.declined, keep.backup
__sim.W.fireEvent("SPELLS_CHANGED")
finish()
