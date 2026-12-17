-- client: forever
-- (3.0.9.24, 하랑 on Discord: "The Maelstrom sound at 5 stacks was silent until I moved Maelstrom Weapon into Tracked
-- Buffs myself"; the owner's pick, #5: add it to their layout) Maelstrom Weapon goes into Tracked Buffs in the Cooldown
-- Manager layout the player is using, theirs or ShamanPower's. Nothing else in their layout changes, it stays the one in
-- use, and no ShamanPower layout is made. With no layout in use, ShamanPower's, as before.
local SP = ShamanPower
if not (SP.CdmMaelstromSet and SP.CdmMaelstromAsk) then skip("no Cooldown Manager layout here") end

local MW_CID, MW_ID = 200560, 408498
local store, saved, n = {}, nil, 0
local realC, realE, realCat, realSI = C_CooldownViewer, C_EncodingUtil, Enum.CooldownViewerCategory, C_SpecializationInfo
local KN, SE = SPCompat.KnowsSpellID, SPCompat.SpellExists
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
	GetCooldownViewerCategorySet = function() return {} end,
	GetCooldownViewerCooldownInfo = function(id)
		if id == MW_CID then return { spellID = MW_ID, linkedSpellIDs = { 408505 } } end
		return { spellID = 1000 + id }
	end,
}
Enum.CooldownViewerCategory = { Essential = 0, Utility = 1, TrackedBuff = 2, TrackedBar = 3, HiddenActive = -1, HiddenPassive = -2 }
C_SpecializationInfo = { GetSpecialization = function() return 2 end }
SPCompat.KnowsSpellID = function(id) if id == MW_ID then return true end return KN and KN(id) end
SPCompat.SpellExists = function(id) if id == MW_ID then return true end return SE(id) end
local TAG = select(3, UnitClass("player")) * 10 + 2

-- a saved store: the player's own layout 7 in use (a cooldown shown, a buff tracked, Maelstrom out of sight), and
-- (in the second part) a ShamanPower layout 8 not in use
local function seed(active, withSP)
	local layouts = { [7] = { [1] = {}, [2] = { [0] = { 11 }, [2] = { 31 }, [-2] = { MW_CID } } } }
	local names = { [7] = "My Layout" }
	if withSP then
		layouts[8] = { [1] = {}, [2] = { [2] = { 200311 }, [-2] = { MW_CID } } }
		names[8] = "ShamanPower"
	end
	store.seed = { [1] = 5, [2] = { [TAG] = active }, [3] = { [TAG] = layouts }, [4] = names }
	saved = "1|seed"
end
local function now() return store[(saved or ""):gsub("^1|", "")] end
local function where(lid, cid)
	for cat, ids in pairs(now()[3][TAG][lid][2] or {}) do for _, x in ipairs(ids) do if x == cid then return cat end end end
end
local dlgText
local dlg = SP.ShowSPDialog
SP.ShowSPDialog = function(self, d) if type(d) == "table" and d.key == "cdmMaelstrom" then dlgText = d.text return end return dlg(self, d) end

-- their own layout in use
seed(7, false)
dlgText = nil
SP:CdmMaelstromAsk()
check("the popup asks", dlgText ~= nil)
check("it says: into the layout you use, nothing else changes", dlgText and dlgText:find("layout you use", 1, true) ~= nil
	and dlgText:find("Adds a ShamanPower layout", 1, true) == nil, tostring(dlgText))
local ok, why = SP:CdmMaelstromSet(true)
check("written: " .. tostring(why), ok)
checkEq("Maelstrom in Tracked Buffs in their layout", where(7, MW_CID), 2)
checkEq("their cooldown where it was", where(7, 11), 0)
checkEq("their tracked buff where it was", where(7, 31), 2)
checkEq("their layout still the one in use", now()[2][TAG], 7)
local made = false
for _, name in pairs(now()[4]) do if name == "ShamanPower" then made = true end end
check("no ShamanPower layout made", not made)
dlgText = nil
SP:CdmMaelstromAsk()
check("tracked now: no popup again", dlgText == nil)

-- their own in use, a ShamanPower layout saved too: theirs gets it (before: ShamanPower's, which they don't use)
seed(7, true)
SP:CdmMaelstromSet(true)
checkEq("their layout: Maelstrom tracked", where(7, MW_CID), 2)
checkEq("ShamanPower's (not in use): as it was", where(8, MW_CID), -2)

-- ShamanPower's in use: ShamanPower's, as before
seed(8, true)
SP:CdmMaelstromSet(true)
checkEq("ShamanPower's in use: tracked there", where(8, MW_CID), 2)
checkEq("theirs (not in use): as it was", where(7, MW_CID), -2)

-- put back
SP.ShowSPDialog = dlg
C_CooldownViewer, C_EncodingUtil, Enum.CooldownViewerCategory, C_SpecializationInfo = realC, realE, realCat, realSI
SPCompat.KnowsSpellID, SPCompat.SpellExists = KN, SE
finish()
