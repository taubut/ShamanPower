-- client: both
-- (3.0.9.24, a Discord report: "I cannot keybind 'Drop All' totems") The Dropped Totems style puts Drop All away by
-- itself (Show Drop All Button off, the player's own choice kept to give back later). Its key still works there, as
-- the element keys do. Drop All turned off by the player still blocks the key (unless Keybinds Still Work ... >
-- Totem Bar is on), as before.
local SP = ShamanPower
local o = SP.opt
if not (SP.SetTotemBarStyle and SP.DroppedActive) then skip("no Dropped Totems here") end
__sim.advance(0.3)
local keep = { style = SP:GetTotemBarStyle(), dropAll = o.showDropAllButton, kw = o.keybindsWorkWhenOff, kt = o.keysOffTotemBar }
local keys = { SHAMANPOWER_DROPALL = "SHIFT-2", SHAMANPOWER_EARTH_TOTEM = "SHIFT-1" }
local pointed = {}
local realKey, realOverride = GetBindingKey, SetOverrideBindingClick
GetBindingKey = function(action) return keys[action] end
SetOverrideBindingClick = function(_, _, key, name) pointed[key] = name end
local function setup() wipe(pointed); SP:SetupKeybindings() end
o.keybindsWorkWhenOff = nil   -- (keys with their icon off do nothing: the case that blocked it)

-- Drop All shown, the normal bar: its key casts
o.showDropAllButton = nil
setup()
checkEq("normal bar: Drop All's key casts", pointed["SHIFT-2"], "ShamanPowerAutoDropAll")

-- Dropped Totems: Drop All put away by the style, its key still casts
SP:SetTotemBarStyle("dropped"); __sim.advance(0.3)
if not SP:DroppedActive() then skip("Dropped Totems not active") end
check("Dropped Totems put Drop All away", o.showDropAllButton == false and type(o.droppedSaved) == "table")
setup()
checkEq("Dropped Totems: Drop All's key still casts", pointed["SHIFT-2"], "ShamanPowerAutoDropAll")
checkEq("Dropped Totems: Earth's key still casts", pointed["SHIFT-1"], "ShamanPowerTotemBtn1")

-- the player had Drop All off before the style: still blocked
o.droppedSaved.dropAll = false
setup()
check("Drop All off by the player: its key does nothing (as before)", pointed["SHIFT-2"] == nil)
o.droppedSaved.dropAll = "nil"

-- back to the normal bar
SP:SetTotemBarStyle(keep.style); __sim.advance(0.3)
setup()
checkEq("back on the normal bar: Drop All's key casts", pointed["SHIFT-2"], "ShamanPowerAutoDropAll")

GetBindingKey, SetOverrideBindingClick = realKey, realOverride
o.showDropAllButton, o.keybindsWorkWhenOff, o.keysOffTotemBar = keep.dropAll, keep.kw, keep.kt
SP:SetupKeybindings()
finish()
