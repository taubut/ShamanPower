-- client: forever
-- regime: secrets
-- (3.0.9.24, the owner's recording 12-17) WoW: Forever in a fight, where the game hides totem data: a totem dropped, its
-- slot update, then a SECOND update for the same slot 0.06 s later with the totem still standing (after the fight the
-- game still showed it, same start time). ShamanPower took that second update as the totem going and raised
-- "Grounding Totem Destroyed!" (on any totem). Blizzard's totem frame still lists each standing totem by slot in a fight
-- (measured: "true 4 4+ 3+ 1+ 2+"), so ShamanPower asks it first: a slot it lists keeps its totem and nothing is raised;
-- a slot it no longer lists is a real kill and is announced as before; no frame to ask: as before.
local SP = ShamanPower
local W = __sim.W
if not (SPCompat.secretsRegime and SP.ShadowTotemCast and SP.ShadowTotemSlotUpdate and SP.TotemFrameHasSlot) then
	skip("no secrets regime here")
end

-- 1. TotemFrameHasSlot reads Blizzard's totem frame (a stand-in with the game's shape: a pool whose active buttons
-- carry .slot)
do
	local realTF = rawget(_G, "TotemFrame")
	local function btn(slot, shown) return { slot = slot, IsShown = function() return shown end } end
	local objects = { [btn(4, true)] = true, [btn(3, true)] = true, [btn(2, false)] = true }
	local registered = true
	rawset(_G, "TotemFrame", {
		totemPool = { EnumerateActive = function() return pairs(objects) end },
		IsEventRegistered = function(_, ev) return registered and ev == "PLAYER_TOTEM_UPDATE" end,
	})
	checkEq("the frame lists slot 4: a totem there", SP:TotemFrameHasSlot(4), true)
	checkEq("slot 1 not listed: none there", SP:TotemFrameHasSlot(1), false)
	checkEq("slot 2's button hidden: none there", SP:TotemFrameHasSlot(2), false)
	registered = false
	checkEq("its updates switched off (another addon): not known", SP:TotemFrameHasSlot(4), nil)
	rawset(_G, "TotemFrame", nil)
	checkEq("no totem frame: not known", SP:TotemFrameHasSlot(4), nil)
	rawset(_G, "TotemFrame", realTF)
end

-- 2. the in-fight record
local E = 4   -- Air (Grounding Totem in the recording)
local slot = SP.ElementToSlot and SP.ElementToSlot[E] or E
local ids = {}
for i in pairs(SP.Totems[E]) do
	local id = SP:GetTotemSpell(E, i)
	if id and SP:TotemCastElement(id) == E and #ids < 2 then ids[#ids + 1] = id end
end
if #ids < 2 then skip("not two Air totems here") end
local OLD, NEW = ids[1], ids[2]

local keep = { arr = SPCompat.AnyRestrictionActive, gone = SP.OnShadowTotemGone, endCue = SP.TotemEndCue, has = SP.TotemFrameHasSlot }
SPCompat.AnyRestrictionActive = function() return true end   -- a fight
local gone = {}
SP.OnShadowTotemGone = function(_, element, entry, why) gone[#gone + 1] = { element = element, name = entry and entry.name, why = why } end
SP.TotemEndCue = function() end
local frameSays   -- what Blizzard's totem frame says about the slot: true, false, or nil (not known)
SP.TotemFrameHasSlot = function(_, s) if s == slot then return frameSays end return nil end

local function cast(id) W.fireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", id) end
local function upd() W.fireEvent("PLAYER_TOTEM_UPDATE", slot) end
local function settle() __sim.advance(1.2) end
local function oldDown()
	settle()
	for e = 1, 4 do SP.shadowTotems[e] = nil end
	frameSays = true
	cast(OLD); upd(); settle()
	wipe(gone)
end
local NEWNAME = SP:CanonicalTotemName((GetSpellInfo(NEW)), NEW)
local OLDNAME = SP:CanonicalTotemName((GetSpellInfo(OLD)), OLD)
local function down(name) local x = SP.shadowTotems[E]; return x ~= nil and x.name == name end

-- the recording: cast, its update, a second update 0.06 s later; the frame still lists the slot
oldDown()
cast(NEW); upd(); __sim.advance(0.06); upd()
check("a second update 0.06 s later, the slot still listed: the new totem stays down at once", down(NEWNAME))
settle()
check("... and after the wait too", down(NEWNAME))
checkEq("... nothing announced", #gone, 0)

-- the same with nothing to ask (no frame): as before 3.0.9.24, it is announced
oldDown()
frameSays = nil
cast(NEW); upd(); __sim.advance(0.06); upd(); settle()
checkEq("no frame to ask: announced as before", #gone, 1)

-- a real kill: the frame no longer lists the slot
oldDown()
frameSays = false
upd(); settle()
checkEq("killed (the slot not listed): announced", #gone, 1)
check("killed: the totem is off the record", SP.shadowTotems[E] == nil)

-- a real kill where the frame still listed it at the update (it had not caught up yet) and not half a second later
oldDown()
frameSays = true
upd()
check("listed at the update: still on the record for now", down(OLDNAME))
frameSays = false
settle()
checkEq("not listed half a second later: announced", #gone, 1)
check("... and off the record", SP.shadowTotems[E] == nil)

-- the other way round: not listed at the update (the frame caught up later) and listed half a second later
oldDown()
frameSays = false
upd()
check("not listed at the update: off the record for now", SP.shadowTotems[E] == nil)
frameSays = true
settle()
check("listed half a second later: back on the record", down(OLDNAME))
checkEq("... nothing announced", #gone, 0)

SPCompat.AnyRestrictionActive, SP.OnShadowTotemGone, SP.TotemEndCue, SP.TotemFrameHasSlot = keep.arr, keep.gone, keep.endCue, keep.has
for e = 1, 4 do SP.shadowTotems[e] = nil end
finish()
