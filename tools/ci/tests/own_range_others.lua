-- client: forever
-- regime: secrets
-- (3.0.9.22, denko on Discord 11-28: out of range of his own Windfury Totem but buffed by another shaman's, the icon
-- grayed in fights) a totem's Count Other Shamans' Totems (its Out of Range menu): in a fight the game's slot over its
-- icon takes that totem's aura from any shaman, so the color stays. Off (the default): your own aura only, as before.
-- Only that totem's slot changes; Apply to All Totems (the bar's own setting) turns it on for every totem.
local SP = ShamanPower
local o = SP.opt
local WF, GOA = SP.Totems[4][1], SP.Totems[4][2]   -- Windfury Totem, Grace of Air Totem
local keepOwn, keepBar = o.totemOwn, o.totemRangeOthers
SP:RebuildOwnRangeEngine()
local function slot(i) local e = SP.ownRangeEngine[4] return e and e.main and e.main.slots[i] end
if not (slot(1) and slot(2)) then skip("no game-drawn slots for Windfury and Grace of Air here") end

checkEq("off: Windfury's slot takes your own aura only", slot(1).spFilter, "HELPFUL|PLAYER")
checkEq("off: Grace of Air's too", slot(2).spFilter, "HELPFUL|PLAYER")

o.totemOwn = { [WF] = { totemRangeOthers = true } }
SP:RebuildOwnRangeEngine()
checkEq("on for Windfury: its slot takes any shaman's aura", slot(1).spFilter, "HELPFUL")
checkEq("Grace of Air's stays your own", slot(2).spFilter, "HELPFUL|PLAYER")
check("the slots sit over the Air button still", SP.ownRangeEngine[4].main.host == SP.totemButtons[4])

o.totemOwn = nil
o.totemRangeOthers = true
SP:RebuildOwnRangeEngine()
checkEq("the bar's own (Apply to All Totems): Windfury any shaman's", slot(1).spFilter, "HELPFUL")
checkEq("the bar's own: Grace of Air any shaman's", slot(2).spFilter, "HELPFUL")
o.totemOwn = { [GOA] = { totemRangeOthers = false } }
SP:RebuildOwnRangeEngine()
checkEq("a totem's own Off wins over the bar's", slot(2).spFilter, "HELPFUL|PLAYER")

o.totemOwn, o.totemRangeOthers = keepOwn, keepBar
SP:RebuildOwnRangeEngine()
checkEq("put back: your own aura only", slot(1).spFilter, "HELPFUL|PLAYER")
finish()
