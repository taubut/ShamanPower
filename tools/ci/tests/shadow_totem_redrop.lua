-- client: forever
-- regime: secrets
-- (3.0.9.24) WoW: Forever in a fight, where the game hides totem data and ShamanPower follows its own casts and the
-- slot updates. Two Discord reports:
--   Roblock: the destroyed red X / crack stayed on totems that were down. A slot update that came BEFORE its cast
--   left the mark on (the element read empty then), and a "gone" verdict half a second later painted it again when
--   the new totem had landed in another slot.
--   denko: "Poison Cleansing Totem ... instantly says it" went, the moment it was dropped. Two slot updates in the
--   same frame for one drop retired the totem just placed.
-- A totem killed for real (an update with no cast, or one a moment after it landed) is still announced.
local SP = ShamanPower
local W = __sim.W
if not (SPCompat.secretsRegime and SP.ShadowTotemCast and SP.ShadowTotemSlotUpdate) then skip("no secrets regime here") end
local E = 3   -- Water
local slot = SP.ElementToSlot and SP.ElementToSlot[E] or E
local ids = {}
for i in pairs(SP.Totems[E]) do
	local id = SP:GetTotemSpell(E, i)
	if id and SP:TotemCastElement(id) == E and #ids < 2 then ids[#ids + 1] = id end
end
if #ids < 2 then skip("not two Water totems here") end
local OLD, NEW = ids[1], ids[2]
local otherSlot = (slot == 1) and 2 or 1

local keep = { arr = SPCompat.AnyRestrictionActive, gone = SP.OnShadowTotemGone, clear = SP.TotemMarkClear, endCue = SP.TotemEndCue }
SPCompat.AnyRestrictionActive = function() return true end   -- a fight
local gone, cleared = {}, {}
SP.OnShadowTotemGone = function(_, element, entry, why) gone[#gone + 1] = { element = element, name = entry and entry.name, why = why } end
SP.TotemEndCue = function() end
SP.TotemMarkClear = function(_, element) cleared[element] = (cleared[element] or 0) + 1 end

local function cast(id) W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", id) end
local function upd(s) W.fireEvent("PLAYER_TOTEM_UPDATE", s) end
local function settle() __sim.advance(1.2) end
local function reset()
	settle()
	for e = 1, 4 do SP.shadowTotems[e] = nil end
	wipe(gone); wipe(cleared)
end
-- the old totem down in its slot, the way a normal drop leaves it
local function oldDown()
	reset()
	cast(OLD); upd(slot); settle()
	wipe(gone); wipe(cleared)
	check("setup: the old totem is down in its slot", SP.shadowTotems[E] and SP.shadowTotems[E].slot == slot)
end
local NEWNAME = SP:CanonicalTotemName((GetSpellInfo(NEW)), NEW)
local function newDown() local x = SP.shadowTotems[E]; return x ~= nil and x.name == NEWNAME end

-- denko: cast, then two updates for its slot in the same frame
oldDown()
cast(NEW); upd(slot); upd(slot); settle()
check("two updates in one frame: the new totem is still down", newDown())
checkEq("two updates in one frame: nothing announced", #gone, 0)

-- Roblock (a): the update first (the old one retired), its cast in the same frame
oldDown()
upd(slot); cast(NEW); settle()
check("update first, then the cast: the new totem is down", newDown())
checkEq("update first: nothing announced", #gone, 0)
check("update first: the red X / crack taken off", (cleared[E] or 0) >= 1)
-- the slot was empty before
reset()
upd(slot); cast(NEW); settle()
check("empty slot, update first: the totem is down", newDown())
check("empty slot, update first: the red X / crack taken off", (cleared[E] or 0) >= 1)

-- Roblock (b): the old slot empties, the new totem lands in another slot (cast order), then its cast
oldDown()
upd(slot); upd(otherSlot); cast(NEW); settle()
check("landed in another slot: the new totem is down", newDown())
checkEq("landed in another slot: the old one not called destroyed", #gone, 0)

-- still announced: a real kill
oldDown()
upd(slot); settle()
checkEq("an update with no cast: the old totem announced as gone", #gone, 1)
check("an update with no cast: it's the old totem", gone[1] and gone[1].element == E)
-- killed a moment after it landed
oldDown()
cast(NEW); upd(slot); __sim.advance(0.3); upd(slot); settle()
checkEq("killed 0.3 s after it landed: announced", #gone, 1)
check("killed as it landed: the new totem", gone[1] and gone[1].name == NEWNAME, tostring(gone[1] and gone[1].name))

reset()
SPCompat.AnyRestrictionActive, SP.OnShadowTotemGone, SP.TotemMarkClear, SP.TotemEndCue = keep.arr, keep.gone, keep.clear, keep.endCue
finish()
