-- client: forever
-- (3.0.9.24, Joonetic on Discord: "How can I change the totem bar to turn red instead of greyed out when I'm out of
-- range of a dropped totem?"; the owner: "allow for both") A totem's Out of Range look (its right-click menu on
-- Totem Bar > Bar) has Red and Red + Glow beside Gray (as always). Red: the gray with a red film over the icon.
-- Gray stays the start. (Grounding: a totem with an aura on WoW: Forever, as grounding_range.lua uses.)
local SP = ShamanPower
local o = SP.opt
local W = __sim.W
local keep = { o.totemOwn }
local realInfo, realUB, realUnread = SP.GetElementTotemInfo, SPCompat.UnitBuff, SPCompat.AurasUnreadable
local buffName = SPCompat.SpellName(8178)
if not (buffName and SP.TotemRangeRedFilm) then skip("no Grounding aura here") end
local name = GetSpellInfo(8177)
local t0 = GetTime()
SP.GetElementTotemInfo = function(self, e) if e == 4 then return true, name, t0, 45, nil, 4 end return false end
local onMe = true
SPCompat.UnitBuff = function(unit, i) if onMe and i == 1 then return buffName end return nil end
SPCompat.AurasUnreadable = function() return false end
SP.totemBuffCache[4] = nil
SP:InvalidateTotemInfo()
local o2 = SP.opt
o2.activeTotemAsMain = true   -- (the active totem on the button itself)
local btn = SP.totemButtons[4]
local function pass() W.fireEvent("UNIT_AURA", "player", { isFullUpdate = true }); SP:UpdatePlayerTotemRange() end
local function film() return btn.spRangeRed ~= nil and btn.spRangeRed:IsShown() end
local function glowing() local g = SP.totemRangeGlows and SP.totemRangeGlows[4] return g ~= nil and g.on == true end

o.totemOwn = nil

-- Gray (as always): no film
onMe = false; pass()
check("unset, out of range: gray as always", btn.icon:IsDesaturated() and not film())

-- Red
o.totemOwn = { [8177] = { totemRangeLook = "red" } }
pass()
check("Red, out of range: grayed with the red film", btn.icon:IsDesaturated() and film())
check("Red: no glow", not glowing())
check("Red counts as tinted (the in-fight cover and Count Other Shamans' Totems use it)", SP:TotemRangeGrays(4))
onMe = true; pass()
check("Red, in range: no film, full color", not btn.icon:IsDesaturated() and not film())

-- Red + Glow
o.totemOwn = { [8177] = { totemRangeLook = "redboth" } }
onMe = false; pass()
check("Red + Glow, out of range: the film and the glow", film() and glowing())
onMe = true; pass()
check("Red + Glow, in range: neither", not film() and not glowing())

-- Glow alone: no film, no gray
o.totemOwn = { [8177] = { totemRangeLook = "glow" } }
onMe = false; pass()
check("Glow, out of range: no film, no gray", not film() and not btn.icon:IsDesaturated() and glowing())

SP.GetElementTotemInfo, SPCompat.UnitBuff, SPCompat.AurasUnreadable = realInfo, realUB, realUnread
o.totemOwn = keep[1]
o2.activeTotemAsMain = nil
SP.totemBuffCache[4] = nil
SP:InvalidateTotemInfo()
SP:UpdatePlayerTotemRange()
finish()
