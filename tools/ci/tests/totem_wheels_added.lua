-- client: both
-- (3.0.9.26, Hot Dork on Discord 12-20: "Let us add unbounded additional totem wheels.") + Add a Wheel under the last
-- wheel on the Totem Wheel page (Ready Reminders' + Add a Row): as many as the player wants, each with its own name,
-- Turn On / Cast On Release / Set As Main Totem and its own key (a CLICK binding on its button: Bindings.xml is fixed),
-- Delete This Wheel in an added wheel's menu. Wheels 1-4 and their SHAMANPOWER_WHEEL1..4 keys stay exactly as they were.
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.AddWheel and WH.Ids and WH.Action and SP.TotemWheelRows) then skip("no Totem Wheel module here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook, keepAdded = SP.opt.totemWheels, SP.opt.totemWheel, SP.opt.totemWheelsAdded
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}
SP.db.profile.totemWheelsAdded = nil
WH.Changed()

-- WoW's binding store, as the game keeps it (the sim's does nothing)
local was = { set = SetBinding, setClick = SetBindingClick, save = SaveBindings, key = GetBindingKey,
	action = GetBindingAction }
local bound = {}
SetBinding = function(key, action) if key then bound[key] = action end return true end
SetBindingClick = function(key, name, mouse) if key then bound[key] = "CLICK " .. tostring(name) .. ":" .. tostring(mouse) end return true end
SaveBindings = function() end
GetBindingKey = function(action)
	local out = {}
	for k, a in pairs(bound) do if a == action then out[#out + 1] = k end end
	table.sort(out)
	return unpack(out)
end
GetBindingAction = function(key) return bound[key] or "" end

local picks = {}
for _, t in ipairs(WH.AllTotems()) do
	if SP:KnowsTotem(t.e, t.i) and #picks < 3 then picks[#picks + 1] = t end
end
if #picks < 3 then skip("fewer than 3 known totems here") end

-- today: Wheels 1-4, their Bindings.xml keys
checkEq("four wheels to start", #WH.Ids(), 4)
checkEq("no wheel added to start", SP.opt.totemWheelsAdded, nil)
for w = 1, 4 do
	checkEq("Wheel " .. w .. ": its Bindings.xml action", WH.Action(w), "SHAMANPOWER_WHEEL" .. w)
	checkEq("Wheel " .. w .. ": routed to its button as before", SP.KeybindButtons["SHAMANPOWER_WHEEL" .. w], "ShamanPowerWheel" .. w)
end
check("nothing in Bindings for a fifth wheel", SP.KeybindButtons.SHAMANPOWER_WHEEL5 == nil)
WH.PlaceTotem(1, picks[1].key)
WH.Push()
checkEq("Wheel 1 works as before", _G.ShamanPowerWheel1:GetAttribute("sp-n"), 1)

-- the + tile
local rows = SP.TotemWheelRows
local add = rows.wheels.def.add
check("Your Wheels has the + tile", add ~= nil)
checkEq("it's Add a Wheel", add and add.name, "Add a Wheel")
check("it shows (no shown rule: always)", add and add.shown == nil)
add.click()
local ids = WH.Ids()
checkEq("a fifth wheel", #ids, 5)
checkEq("its id: 5", ids[5], 5)
checkEq("its name: Wheel 5", WH.Name(5), "Wheel 5")
check("on, Cast On Release on, Set As Main Totem off (as Wheels 1-4 start)", WH.On(5) and WH.CastOn(5) and not WH.MainOn(5))
checkEq("empty", #WH.Cfg(5).totems, 0)
checkEq("its key: a CLICK binding on its button", WH.Action(5), "CLICK ShamanPowerWheel5:LeftButton")

-- it works like the others
WH.PlaceTotem(5, picks[2].key)
WH.PlaceTotem(5, picks[3].key)
local b5 = _G.ShamanPowerWheel5
check("its secure button", b5 ~= nil)
if not b5 then finish() return end
checkEq("its two totems", b5:GetAttribute("sp-n"), 2)
checkEq("slot 1 casts", b5:GetAttribute("sp-type1"), "spell")
check("both edges of the key, acts on the release", b5:GetAttribute("useOnKeyDown") == false)
WH.Cfg(5).main = true
WH.Push()
checkEq("Set As Main Totem on it: a macro", b5:GetAttribute("sp-type1"), "macro")
WH.Cfg(5).main = nil
WH.Push()

-- the page: its line on Your Wheels, its key box under Keys and in General > Keybinds
local items = {}
rows.wheels.def.list(items)
local on5 = 0
for _, it in ipairs(items) do if it.w == 5 and not it.isEmpty then on5 = on5 + 1 end end
checkEq("Your Wheels: Wheel 5's totems", on5, 2)
local page = SP.options.args.fluffy.args.totemwheel_page
check("Keys: Wheel 5's key row", page.args.key5 ~= nil and SP.OptionCustomRow[page.args.key5] == "keybox_wheel5")
check("Keys: under Wheel 4's", page.args.key5 and page.args.key5.order > page.args.key4.order
	and page.args.key5.order < page.args.intro.order)
local kb = SP.options.args.settings.args.settings_keybinds.args
check("General > Keybinds: its key box too", kb.wheel_key_5 ~= nil and SP.OptionCustomRow[kb.wheel_key_5] == "keybox_wheel5")
check("General > Keybinds: after Wheel 4's", kb.wheel_key_5 and kb.wheel_key_5.order > kb.wheel_key_4.order
	and kb.wheel_key_5.order < kb.flyout_number_keys.order)

-- its key (the key box: Keybind Mode's BindActionKey)
check("a key for Wheel 5", SP:BindActionKey(WH.Action(5), "SHIFT-Q"))
checkEq("bound as a CLICK on its button", bound["SHIFT-Q"], "CLICK ShamanPowerWheel5:LeftButton")
checkEq("its key reads back", (GetBindingKey(WH.Action(5))), "SHIFT-Q")
check("Wheel 1's key: still its named binding", SP:BindActionKey("SHAMANPOWER_WHEEL1", "Q") and bound.Q == "SHAMANPOWER_WHEEL1")
check("Wheel 5's key names it in chat", SP.KeyActionNames and SP.KeyActionNames[WH.Action(5)]
	and SP.KeyActionNames[WH.Action(5)]() == "Wheel 5")

-- renamed, a second one
WH.Cfg(5).name = "Oh No"
checkEq("renamed", WH.Name(5), "Oh No")
add.click()
checkEq("a sixth wheel", WH.Ids()[6], 6)
checkEq("Wheel 6", WH.Name(6), "Wheel 6")
WH.PlaceTotem(6, picks[1].key)
checkEq("the same totem on Wheel 1 and Wheel 6", WH.OnWheels(picks[1].key), 2)

-- Put It On lists every wheel
local poolItems = {}
rows.pool.def.list(poolItems)
local menu = rows.pool.def.menu(poolItems[1])
checkEq("Put It On: a line per wheel (6) under its heading", #menu, 7)

-- Delete This Wheel: only on an added wheel's menu
local function hasDelete(w)
	for _, it in ipairs(rows.wheels.def.menu({ isEmpty = true, w = w })) do
		if it.text == "Delete This Wheel" then return it end
	end
	return nil
end
check("Wheel 1's menu: no Delete This Wheel", hasDelete(1) == nil)
local del5 = hasDelete(5)
check("Wheel 5's menu: Delete This Wheel", del5 ~= nil)

-- a fight: nothing added or deleted
__sim.setCombat(true)
checkEq("in a fight: + Add a Wheel does nothing", WH.AddWheel(), nil)
check("in a fight: Delete does nothing", not WH.DeleteWheel(6) and #WH.Ids() == 6)
__sim.setCombat(false)
__sim.advance(0.1)

-- ShamanPower switched off: an added wheel's CLICK key still reaches its button, so it has nothing to pick then
local keepOff = SP._appliedOff
SP._appliedOff = true
WH.Push()
checkEq("ShamanPower off: Wheel 6 picks nothing", _G.ShamanPowerWheel6:GetAttribute("sp-n"), 0)
checkEq("ShamanPower off: Wheel 1 as before (its key is an override, cleared)", _G.ShamanPowerWheel1:GetAttribute("sp-n"), 1)
SP._appliedOff = keepOff
WH.Push()
checkEq("on again: Wheel 6 back", _G.ShamanPowerWheel6:GetAttribute("sp-n"), 1)
-- the module off
SP:SetTotemWheelModuleOn(false)
checkEq("the module off: Wheel 6 picks nothing", _G.ShamanPowerWheel6:GetAttribute("sp-n"), 0)
SP:SetTotemWheelModuleOn(true)

-- Reset Page Settings: names and switches back, the wheels and their totems stay
WH.Cfg(6).cast = false
SP:TotemWheelResetPage()
checkEq("reset: Wheel 5's name back", WH.Name(5), "Wheel 5")
check("reset: Wheel 6's Cast On Release back on", WH.CastOn(6))
checkEq("reset: the added wheels stay", #WH.Ids(), 6)
checkEq("reset: their totems stay", #WH.Cfg(5).totems, 2)

-- delete Wheel 5: gone, its key cleared, its button picks nothing
del5 = hasDelete(5)
del5.onClick()
ids = WH.Ids()
checkEq("deleted: five wheels", #ids, 5)
checkEq("Wheel 6 is still there", ids[5], 6)
checkEq("its settings gone", SP.opt.totemWheels[5], nil)
checkEq("its key cleared", bound["SHIFT-Q"], nil)
checkEq("Wheel 1's key untouched", bound.Q, "SHAMANPOWER_WHEEL1")
checkEq("its button picks nothing", b5:GetAttribute("sp-n"), 0)
check("its key rows gone", page.args.key5 == nil and kb.wheel_key_5 == nil)
-- the next one takes the free id, fresh
add.click()
checkEq("added again: id 5", WH.Ids()[5], 5)
check("fresh: no totems, its own name", #WH.Cfg(5).totems == 0 and WH.Name(5) == "Wheel 5")

-- another profile without added wheels: just Wheels 1-4, and their rows go
SP.db.profile.totemWheelsAdded = nil
-- (review N7) through the real profile-change path: the module's hook on OnProfileChanged does the rest
local ok, err = pcall(SP.OnProfileChanged, SP)
check("the profile change ran", ok, err)
checkEq("no added wheels: four", #WH.Ids(), 4)
check("no added wheels: no extra key rows", page.args.key6 == nil and kb.wheel_key_6 == nil)
checkEq("Wheel 6's button picks nothing", _G.ShamanPowerWheel6:GetAttribute("sp-n"), 0)

SetBinding, SetBindingClick, SaveBindings, GetBindingKey, GetBindingAction = was.set, was.setClick, was.save, was.key, was.action
SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
SP.db.profile.totemWheelsAdded = keepAdded
WH.Changed()
finish()
