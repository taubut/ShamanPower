-- client: both
-- How Frame Buff Indicators learn that a party or raid frame was handed another player, and that nothing of ours is
-- ever put on the game's frames or reaches a nameplate.
-- (3.0.9.20, the owner's BugSack, 11-20 and 11-22) 3.0.9.19 watched each frame with HookScript("OnAttributeChanged"),
-- and Blizzard's private auras keep that script on the same frames for themselves: "Container frame already has an
-- OnAttributeChanged script", then "AddOn 'ShamanPower_HealingTracker' tried to call the protected function
-- 'GetAllPrivateAuras()'". Now the game's own code that hands the frames their players is followed with hooksecurefunc:
-- CompactPartyFrame:RefreshMembers, CompactRaidFrameContainer:LayoutFrames, CompactRaidGroup_UpdateUnits.
-- (3.0.9.18, denko on Discord, 11-19) none of these is reached by a nameplate, unlike the shared CompactUnitFrame_SetUnit.
local SP = ShamanPower
local H = SP.HealingTrackerState
if not (SP.HealingTrackerLoaded and H and H.hooked) then skip("no Frame Buff Indicators here") end
local sv = ShamanPowerHealingTrackerDB
local keepEnabled = sv.enabled

local function cuf(name, unit)
	local f = _G[name] or CreateFrame("Button", name, UIParent)
	_G[name] = f
	f:SetSize(72, 36)
	f:SetPoint("CENTER")
	f.unit = unit
	f:Show()
	return f
end
-- what Forever's CompactUnitFrame_SetUnit does to the frame (Blizzard_UnitFrame/Shared/CompactUnitFrame.lua)
local function setUnit(f, unit)
	f.unit = unit
	f.displayedUnit = unit
	f:SetAttribute("unit", unit)
end

local p3 = cuf("CompactPartyFrameMember3", "party2")
local r5 = cuf("CompactRaidFrame5", "raid5")
local g2m4 = cuf("CompactRaidGroup2Member4", "raid9")
local plate = cuf("NamePlate1UnitFrame", "nameplate1")   -- (a nameplate's frame, as the game names one)

-- the game's three, as Forever has them (each sets units on its own frames, then the hook runs after it)
local nextUnit = {}
CompactPartyFrame = CompactPartyFrame or CreateFrame("Frame", "CompactPartyFrame", UIParent)
function CompactPartyFrame:RefreshMembers()
	if nextUnit.party then setUnit(p3, nextUnit.party) end
end
CompactRaidFrameContainer = CompactRaidFrameContainer or CreateFrame("Frame", "CompactRaidFrameContainer", UIParent)
function CompactRaidFrameContainer:LayoutFrames()
	if nextUnit.raid then setUnit(r5, nextUnit.raid) end
end
local group2 = CreateFrame("Frame", "CompactRaidGroup2", UIParent)
function CompactRaidGroup_UpdateUnits(frame)
	if frame == group2 and nextUnit.group then setUnit(g2m4, nextUnit.group) end
end
local origParty, origRaid, origGroups = CompactPartyFrame.RefreshMembers, CompactRaidFrameContainer.LayoutFrames,
	CompactRaidGroup_UpdateUnits

-- off (never turned on): nothing of the game's is followed
sv.enabled = false
SP:UpdateHealingTracker()
check("off: the game's code isn't followed", next(H.hooked) == nil)
check("off: party frame untouched", CompactPartyFrame.RefreshMembers == origParty)

sv.enabled = true
SP:UpdateHealingTracker()
check("on: the party frames' RefreshMembers followed", H.hooked.party == true and CompactPartyFrame.RefreshMembers ~= origParty)
check("on: the raid frames' LayoutFrames followed", H.hooked.raid == true and CompactRaidFrameContainer.LayoutFrames ~= origRaid)
check("on: CompactRaidGroup_UpdateUnits followed", H.hooked.groups == true and CompactRaidGroup_UpdateUnits ~= origGroups)

-- nothing put on the game's frames: Blizzard's private auras check this exact script is free before taking it
-- (Blizzard_PrivateAurasUI: "Container frame already has an OnAttributeChanged script")
check("a party frame: its OnAttributeChanged is free", p3:GetScript("OnAttributeChanged") == nil)
check("a raid frame: its OnAttributeChanged is free", r5:GetScript("OnAttributeChanged") == nil)
check("a raid group frame: its OnAttributeChanged is free", g2m4:GetScript("OnAttributeChanged") == nil)
check("a nameplate's frame: nothing put on it", H.recs[plate] == nil and plate:GetScript("OnAttributeChanged") == nil)

local function parts(f)
	local rec = H.recs[f]
	return rec and rec.parts.riptide, rec and rec.parts.ancestral
end
local rip, anc = parts(p3)
check("the party frame has its icons", rip ~= nil and anc ~= nil)
checkEq("bound to its player", rip and rip.unit, "party2")

-- the game hands each kind of frame another player through its own code: bound to them after it
nextUnit.party = "party4"
CompactPartyFrame:RefreshMembers()
__sim.advance(0.3)
checkEq("party frame handed another player: bound to them (Riptide)", rip and rip.unit, "party4")
checkEq("(Ancestral Healing too)", anc and anc.unit, "party4")

local rr = parts(r5)
nextUnit.raid = "raid12"
CompactRaidFrameContainer:LayoutFrames()
__sim.advance(0.3)
checkEq("raid frame (one list) handed another player: bound to them", rr and rr.unit, "raid12")

local gr = parts(g2m4)
nextUnit.group = "raid3"
CompactRaidGroup_UpdateUnits(group2)
__sim.advance(0.3)
checkEq("raid group frame handed another player: bound to them", gr and gr.unit, "raid3")

-- still nothing on the game's frames after all that
check("after: party frame's OnAttributeChanged still free", p3:GetScript("OnAttributeChanged") == nil)
check("after: raid frame's OnAttributeChanged still free", r5:GetScript("OnAttributeChanged") == nil)

-- each followed once, however often the update runs
local hookedParty = CompactPartyFrame.RefreshMembers
SP:UpdateHealingTracker()
SP:UpdateHealingTracker()
check("followed once, not again per update", CompactPartyFrame.RefreshMembers == hookedParty)

-- a nameplate going through the game's own SetUnit: nothing of ours runs or is given to it
setUnit(plate, "nameplate2")
__sim.advance(0.3)
check("a nameplate's frame: still nothing put on it", H.recs[plate] == nil)

-- put back
nextUnit.party = "party2"
CompactPartyFrame:RefreshMembers()
sv.enabled = keepEnabled
SP:UpdateHealingTracker()
__sim.advance(0.3)
finish()
