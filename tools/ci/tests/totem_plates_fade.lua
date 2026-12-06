-- client: both
-- (3.0.9.22) Totem Plates on WoW's own nameplates: on WoW: Forever the plate under a totem's icon goes to opacity 0,
-- never Hide / Show (those run Blizzard's OnHide / OnShow as ShamanPower's code and taint the frame: a support code
-- 12-02, CompactUnitFrame.lua:698 2359 times). Blizzard's opacity reset (CompactUnitFrame_UpdateCenterStatusIcon)
-- is undone while the icon is up, and left alone once it's gone. Anniversary: Hide / Show as before.
local SP = ShamanPower
if not (SP.OnTotemPlateUnitAdded and SP.OnTotemPlateUnitRemoved and SP.ToggleNameplateAddon) then skip("no Totem Plates here") end
SP:EnsureProfileTable("totemPlates")
local s = SP.opt.totemPlates
local keepEnabled, keepEnemy = s.enabled, s.showEnemy
s.enabled, s.showEnemy = true, nil
local keepAddon = SP.detectedNameplateAddon
SP.detectedNameplateAddon = "Blizzard"

-- Blizzard's opacity reset, as the game has it (its range fade): defined here when the sim has none
local hadReset = CompactUnitFrame_UpdateCenterStatusIcon
if not hadReset then CompactUnitFrame_UpdateCenterStatusIcon = function(frame) frame:SetAlpha(1) end end

-- one nameplate with WoW's UnitFrame in it; Hide / Show counted
local UNIT = "nameplate7"
local plate = CreateFrame("Frame", nil, UIParent)
plate.namePlateUnitToken = UNIT
local uf = CreateFrame("Frame", nil, plate)
plate.UnitFrame = uf
uf.unit = UNIT
local hides, shows = 0, 0
local realHide, realShow = uf.Hide, uf.Show
uf.Hide = function(f) hides = hides + 1; return realHide(f) end
uf.Show = function(f) shows = shows + 1; return realShow(f) end

-- the game: a Searing Totem (npc 2523) on that plate, an enemy
local keepPlateFor, keepGUID, keepEnemyFn = C_NamePlate.GetNamePlateForUnit, UnitGUID, UnitIsEnemy
local guid = "Creature-0-0-0-0-2523-0000000001"
C_NamePlate.GetNamePlateForUnit = function(u) if u == UNIT then return plate end return keepPlateFor(u) end
UnitGUID = function(u) if u == UNIT then return guid end return keepGUID(u) end
UnitIsEnemy = function(a, b) if b == UNIT then return true end return keepEnemyFn(a, b) end

local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end

SP:OnTotemPlateUnitAdded(UNIT)
check("the totem's icon is up", plate.totemPlateFrame ~= nil and plate.totemPlateFrame:IsShown())
if SPCompat.FOREVER then
	checkEq("WoW: Forever: WoW's frame never hidden", hides, 0)
	check("WoW: Forever: WoW's frame at opacity 0", near(uf:GetAlpha(), 0), tostring(uf:GetAlpha()))
	CompactUnitFrame_UpdateCenterStatusIcon(uf)
	check("Blizzard's opacity reset is undone while the icon is up", near(uf:GetAlpha(), 0), tostring(uf:GetAlpha()))
	SP:OnTotemPlateUnitRemoved(UNIT)
	checkEq("the totem gone: WoW's frame never shown by us", shows, 0)
	check("the totem gone: WoW's frame back at full", near(uf:GetAlpha(), 1), tostring(uf:GetAlpha()))
	-- the same plate handed to a mob: Blizzard's reset stands
	guid = "Creature-0-0-0-0-3100-0000000002"
	uf:SetAlpha(0.5)
	CompactUnitFrame_UpdateCenterStatusIcon(uf)
	check("a plate that is no totem: Blizzard's opacity stands", near(uf:GetAlpha(), 1), tostring(uf:GetAlpha()))
	SP:OnTotemPlateUnitAdded(UNIT)
	check("a mob's plate: no icon, WoW's frame left alone", plate.totemPlateFrame == nil and near(uf:GetAlpha(), 1) and hides == 0)
	-- another nameplate addon: as before (its own frame, not Blizzard's)
	guid = "Creature-0-0-0-0-2523-0000000003"
	SP.detectedNameplateAddon = "Plater"
	plate.unitFrame = uf
	SP:OnTotemPlateUnitAdded(UNIT)
	checkEq("another nameplate addon's frame: hidden as before", hides, 1)
	SP:OnTotemPlateUnitRemoved(UNIT)
	checkEq("another nameplate addon's frame: shown as before", shows, 1)
	plate.unitFrame = nil
	SP.detectedNameplateAddon = "Blizzard"
else
	checkEq("Anniversary: WoW's frame hidden as before", hides, 1)
	SP:OnTotemPlateUnitRemoved(UNIT)
	checkEq("Anniversary: shown again as before", shows, 1)
end

-- put everything back
if SP.activeTotemPlates[UNIT] then SP:OnTotemPlateUnitRemoved(UNIT) end
C_NamePlate.GetNamePlateForUnit, UnitGUID, UnitIsEnemy = keepPlateFor, keepGUID, keepEnemyFn
if not hadReset then CompactUnitFrame_UpdateCenterStatusIcon = nil end
SP.detectedNameplateAddon = keepAddon
s.enabled, s.showEnemy = keepEnabled, keepEnemy
plate:Hide()
finish()
