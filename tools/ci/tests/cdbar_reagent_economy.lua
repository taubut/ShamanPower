-- client: both
-- (3.0.9.24, sAks on CurseForge: "Reagent Economy ... grayed out Reincarnation icon and shown Ankh count (which is
-- always 0)") WoW: Forever's Legacy Perk Reagent Economy (1225503) means Reincarnation needs no Ankh. With it the
-- Cooldown Bar doesn't gray Reincarnation, doesn't count Ankhs, and Only When Running Out doesn't keep it up for
-- having none. Without it (and on Anniversary) as always.
local SP = ShamanPower
local o = SP.opt
local keep = { bar = o.showCooldownBar, show = o.cdbarShowReincarnation, count = GetItemCount, kn = SPCompat.KnowsSpellID }
o.showCooldownBar, o.cdbarShowReincarnation = true, true
SP:RecreateCooldownBar(); __sim.advance(0.3)
local btn = SP:GetCooldownButtonByCooldownType(3)
if not btn then skip("no Reincarnation on the Cooldown Bar here") end
local ownCount = SP:CdItemOwnOpt(3, "ankhCount")
SP:SetCdItemOpt(3, "ankhCount", true)
GetItemCount = function(id, ...) if id == 17030 then return 0 end return keep.count(id, ...) end
local perk = false
SPCompat.KnowsSpellID = function(id) if id == 1225503 then return perk end return keep.kn(id) end
local function pass() SP._ankhAuraAt = nil; SP:UpdateCooldownButtons(); __sim.advance(0.1) end

pass()
check("no perk, no Ankh: Reincarnation gray, as always", btn.icon:IsDesaturated())
check("no perk: the Ankh count shows 0", btn.ankhCountText and btn.ankhCountText:IsShown() and btn.ankhCountText:GetText() == "0")

perk = true
pass()
if SPCompat.FOREVER then
	check("Reagent Economy: not gray", not btn.icon:IsDesaturated())
	check("Reagent Economy: no Ankh count", not (btn.ankhCountText and btn.ankhCountText:IsShown()))
	check("Reagent Economy: Only When Running Out doesn't keep it up for no Ankh", SP:AnkhNotNeeded() == true)
else
	check("Anniversary: no such perk, gray as always", btn.icon:IsDesaturated())
	check("Anniversary: AnkhNotNeeded is false", SP:AnkhNotNeeded() == false)
end

GetItemCount, SPCompat.KnowsSpellID = keep.count, keep.kn
SP:SetCdItemOpt(3, "ankhCount", ownCount)
o.showCooldownBar, o.cdbarShowReincarnation = keep.bar, keep.show
SP._ankhAuraAt, SP._ankhAura = nil, nil
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
