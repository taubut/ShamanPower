-- client: both
-- (3.0.9.24, #38, MozartXD on Discord: his totem buffs on friendly nameplates when out in the world) Party Buff Tracker
-- > Nameplate Buffs (off to start): your totems' buffs as icons on each friendly player's nameplate, above the name,
-- left or right of the bar (the player picks). Only friendly players; out in the world only. WoW: Forever: a
-- game-drawn container per plate (the sim has a stand-in); Anniversary: the plate's buffs read here.
local SP = ShamanPower
local PB = SP.PlateBuffs
if not (PB and SP.PlateBuffsChanged) then skip("no Nameplate Buffs here") end
local o = SP.opt
SP:EnsureProfileTable("plateBuffs")
local keep = { enabled = o.plateBuffs.enabled, position = o.plateBuffs.position, size = o.plateBuffs.size }

checkEq("off to start", SP.db.defaults.profile.plateBuffs.enabled, false)
checkEq("above the name to start", SP.db.defaults.profile.plateBuffs.position, "above")

-- a friendly player's plate and an enemy's, as the game hands them over
local function plateFor()
	local plate = CreateFrame("Frame", nil, UIParent)
	plate:SetSize(120, 40)
	plate:SetPoint("CENTER")
	local uf = CreateFrame("Frame", nil, plate)
	uf:SetAllPoints(plate)
	uf.HealthBarsContainer = CreateFrame("Frame", nil, uf)
	uf.HealthBarsContainer:SetSize(100, 10)
	uf.HealthBarsContainer:SetPoint("CENTER")
	uf.name = uf:CreateFontString(nil, "OVERLAY")
	uf.name:SetFontObject(GameFontNormal)
	uf.name:SetPoint("BOTTOM", uf.HealthBarsContainer, "TOP", 0, 2)
	uf.name:SetText("Party Member")
	plate.UnitFrame = uf
	return plate
end
local plates = { nameplate1 = plateFor(), nameplate2 = plateFor() }
local friend = { nameplate1 = true, nameplate2 = false }
local realN, realP, realF, realU, realI = C_NamePlate, UnitIsPlayer, UnitIsFriend, UnitIsUnit, IsInInstance
C_NamePlate = { GetNamePlateForUnit = function(u) return plates[u] end, GetNamePlates = function() return {} end }
UnitIsPlayer = function(u) if plates[u] then return true end return realP(u) end
UnitIsFriend = function(a, u) if plates[u] then return friend[u] end return realF(a, u) end
UnitIsUnit = function(a, b) if plates[a] or plates[b] then return false end return realU(a, b) end
local inside = false
IsInInstance = function() return inside, inside and "party" or "none" end
-- the plate's buffs (the read path): Strength of Earth from your totem
local soe
for _, set in pairs(SP.TotemBuffIDSets or {}) do for id in pairs(set) do soe = soe or id end end
local realBuff = PB.Buff
PB.Buff = function(unit, i, filter)
	if unit == "nameplate1" and i == 1 and filter == "PLAYER" then return "Strength of Earth", 136023, 0, nil, 0, 0, "player", nil, nil, soe end
	return nil
end
local W = __sim.W

-- off: nothing
W.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
check("off: nothing on the plate", PB.used.nameplate1 == nil)

-- on
o.plateBuffs.enabled = true
SP:PlateBuffsChanged("show")
W.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
local e = PB.used.nameplate1
check("on: the friendly player's plate has its row", e ~= nil and e.holder:IsShown())
if e then
	if e.c then
		check("WoW: Forever: the game's container draws it", e.c ~= nil)
	else
		check("the totem buff's icon on it", e.icons and e.icons[1] and e.icons[1]:IsShown())
		checkEq("its picture", e.icons[1] and e.icons[1].tex:GetTexture(), 136023)
	end
	local p, rel, rp = e.holder:GetPoint(1)
	check("above the name", p == "BOTTOM" and rel == plates.nameplate1.UnitFrame.name and rp == "TOP", tostring(p) .. " " .. tostring(rp))
end
W.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate2")
check("an enemy's plate: nothing", PB.used.nameplate2 == nil)

-- the position
o.plateBuffs.position = "left"
SP:PlateBuffsChanged("position")
e = PB.used.nameplate1
if e then
	local p, rel, rp = e.holder:GetPoint(1)
	check("Left Of The Bar", p == "RIGHT" and rel == plates.nameplate1.UnitFrame.HealthBarsContainer and rp == "LEFT")
end
o.plateBuffs.position = "right"
SP:PlateBuffsChanged("position")
e = PB.used.nameplate1
if e then
	local p, rel, rp = e.holder:GetPoint(1)
	check("Right Of The Bar", p == "LEFT" and rel == plates.nameplate1.UnitFrame.HealthBarsContainer and rp == "RIGHT")
end

-- the plate goes
W.fireEvent("NAME_PLATE_UNIT_REMOVED", "nameplate1")
check("the plate gone: its row put away", PB.used.nameplate1 == nil and e and not e.holder:IsShown())

-- in a dungeon: nothing
W.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
inside = true
W.fireEvent("ZONE_CHANGED_NEW_AREA")
check("in a dungeon: gone", PB.used.nameplate1 == nil)
W.fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
check("in a dungeon: no new rows", PB.used.nameplate1 == nil)
inside = false
W.fireEvent("ZONE_CHANGED_NEW_AREA")

-- off again
o.plateBuffs.enabled = false
SP:PlateBuffsChanged("show")
check("off again: nothing", next(PB.used) == nil)

-- the settings page
local page = SP.options.args.fluffy.args.platebuffs_section
check("its page", page ~= nil and page.args.platebuffs_enabled ~= nil and page.args.platebuffs_position ~= nil and page.args.platebuffs_size ~= nil)

PB.Buff = realBuff
C_NamePlate, UnitIsPlayer, UnitIsFriend, UnitIsUnit, IsInInstance = realN, realP, realF, realU, realI
o.plateBuffs.enabled, o.plateBuffs.position, o.plateBuffs.size = keep.enabled, keep.position, keep.size
SP:PlateBuffsChanged("show")
finish()
