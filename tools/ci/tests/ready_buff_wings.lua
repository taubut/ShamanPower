-- client: forever
-- (3.0.9.22, Lixins on Discord 11-29: the Stormstrike buff "like maelstrom did", the owner: "the fully made wings look")
-- Stormstrike's Improved Stormstrike Buff > Buff Display > Wings: Maelstrom Weapon's whole emblem while the buff is on
-- you (it never builds up), placed as its own icon is (Position, Size, its own spot), the time in its middle. Only that
-- buff offers it. Picking another look puts the emblem away and the icon back.
local SP = ShamanPower
local Buff = SP.ReadyProcAPI and SP.ReadyProcAPI.Buff
if not (Buff and SP.ReadyReminderBuffInfo and Buff.WINGS_FILE) then skip("no Ready Reminders buffs here") end
local entry
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "stormstrike" then entry = x end end
if not (entry and entry.buff) then skip("no Stormstrike buff here") end

local info = SP:ReadyReminderBuffInfo("stormstrike")
check("Improved Stormstrike's Buff Display offers Wings", info and info.wings == true)
local other = SP:ReadyReminderBuffInfo("farseer") or SP:ReadyReminderBuffInfo("elemastery")
check("another spell's buff doesn't", other and not other.wings)

local wasOn = SP:ReadyReminderPageOpt("enabled")
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetIconOpt("stormstrike", "iconSize", 48)
SP:ReadyReminderSetIconOpt("stormstrike", "buffLook", "wings")
Buff.Layout(entry)
local B = Buff.of.stormstrike
check("Wings: laid out", B ~= nil and B.look == "wings")
if not B then finish() return end
local h = B.frame
check("the emblem's box: 150 x 75 at a 48 icon", math.abs(h:GetWidth() - 150) < 1 and math.abs(h:GetHeight() - 75) < 1,
	tostring(h:GetWidth()) .. " x " .. tostring(h:GetHeight()))
checkEq("above its icon to start", B.side, "above")
local P = B.P
check("the emblem, whole", P and P.wings and P.wings:IsShown() and P.wings:GetTexture() == Buff.WINGS_FILE)
check("no icon, backing or edge with it", P and P.icon:GetAlpha() == 0 and not P.bg:IsShown())
-- Size: as its own icon's
SP:ReadyReminderSetIconOpt("stormstrike", "buffOwnSize", 0.5)
Buff.Layout(entry)
check("Size 50%: half the box", math.abs(h:GetWidth() - 75) < 1 and math.abs(h:GetHeight() - 38) < 1)
SP:ReadyReminderSetIconOpt("stormstrike", "buffOwnSize", nil)
-- its own spot: Unlock UI's box is the emblem's
SP:ReadyReminderSetIconOpt("stormstrike", "buffSide", "spot")
Buff.Layout(entry)
local inSpot = false
for _, k in ipairs(Buff.SpotKeys({})) do if k == "stormstrike" then inSpot = true end end
check("Separate Position: a box in Unlock UI", inSpot)
local p = Buff.Proxy("stormstrike")
check("the box: the emblem's size and picture", p and math.abs(p:GetWidth() - 150) < 1 and math.abs(p:GetHeight() - 75) < 1
	and p.icon:GetTexture() == Buff.WINGS_FILE)
SP:ReadyReminderSetIconOpt("stormstrike", "buffSide", nil)
-- back to Separate Icon: the emblem goes, the icon is back
SP:ReadyReminderSetIconOpt("stormstrike", "buffLook", "own")
Buff.Layout(entry)
check("Separate Icon again: no emblem, the icon back", not P.wings:IsShown() and P.icon:GetAlpha() == 1)
check("a square again", math.abs(h:GetWidth() - h:GetHeight()) < 1)
-- a buff without Wings never takes it (a saved value from elsewhere)
local fe
for _, x in ipairs(SP.ReadyReminderSpells) do if x.buff and not x.buff.wings and x.key ~= "stormstrike" then fe = x break end end
if fe then
	SP:ReadyReminderSetIconOpt(fe.key, "buffLook", "wings")
	Buff.Layout(fe)
	local FB = Buff.of[fe.key]
	check(fe.key .. ": Wings saved there shows nothing", FB == nil or FB.look == "off")
	SP:ReadyReminderSetIconOpt(fe.key, "buffLook", nil)
	Buff.Layout(fe)
end
-- the menu: Buff Display has Wings, with Position and Size
local function sub(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = SP.ReadyIconsRow and SP.ReadyIconsRow.def.menu({ key = "stormstrike" })
local group = sub(menu, (info and info.name or "Improved Stormstrike") .. " Buff")
local rows = group and group.sub and group.sub() or {}
local disp = sub(rows, "Buff Display")
local choices = disp and disp.sub and disp.sub() or {}
check("Buff Display: Wings", sub(choices, "Wings") ~= nil)
SP:ReadyReminderSetIconOpt("stormstrike", "buffLook", "wings")
rows = group and group.sub and group.sub() or {}
check("Wings: Position and Size", sub(rows, "Position") ~= nil and sub(rows, "Size") ~= nil)

SP:ReadyReminderResetIcon("stormstrike")
Buff.Layout(entry)

-- (3.0.9.24, a CurseForge ask: Elemental Mastery's 15-second buff) Lightning Mastery's Buff Display has Wings too
local em
for _, x in ipairs(SP.ReadyReminderSpells) do if x.key == "elemastery" then em = x end end
if em and em.buff then
	local wasID = em.clientID
	em.clientID = 16166   -- (the sim's spell data has no 16166; the game's has it)
	local emInfo = SP:ReadyReminderBuffInfo("elemastery")
	check("Lightning Mastery's Buff Display offers Wings", emInfo and emInfo.wings == true)
	SP:ReadyReminderSetIconOpt("elemastery", "buffLook", "wings")
	Buff.Layout(em)
	local EB = Buff.of.elemastery
	check("Lightning Mastery: Wings laid out, the emblem shown", EB ~= nil and EB.look == "wings" and EB.P and EB.P.wings:IsShown())
	local emMenu = SP.ReadyIconsRow.def.menu({ key = "elemastery" })
	local emGroup = sub(emMenu, (emInfo and emInfo.name or "Lightning Mastery") .. " Buff")
	local emRows = emGroup and emGroup.sub and emGroup.sub() or {}
	local emDisp = sub(emRows, "Buff Display")
	check("its menu: Buff Display has Wings", sub(emDisp and emDisp.sub and emDisp.sub() or {}, "Wings") ~= nil)
	SP:ReadyReminderResetIcon("elemastery")
	Buff.Layout(em)
	em.clientID = wasID
end
SP:SetReadyRemindersEnabled(wasOn ~= false)
finish()
