-- client: both
-- (3.0.9.26, mockup A151, the owner's pick A: "do A where it shows them in the row like that") Keybind Mode: a TOTEM
-- WHEELS row right under its bar, one tile per wheel (Wheels 1-4 and any added with + Add a Wheel): the wheel's first
-- totem's icon (none: the bar's empty-slot art), its name under it, Keybind Mode's own overlay with its key. Hover it
-- and press a key: bound like any button (Wheels 1-4 their Bindings.xml actions, an added wheel a CLICK binding), one
-- key per wheel, Esc over it clears, Cancel puts every key back, Done saves. No wheels: no row. Nothing is made before
-- Keybind Mode opens.
local SP = ShamanPower
local WH = SP.Wheels
if not (SP.SetKeybindMode and SP.KeybindModeActive and WH and WH.AddWheel and WH.Action) then skip("no Keybind Mode or wheels here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook, keepAdded = SP.opt.totemWheels, SP.opt.totemWheel, SP.opt.totemWheelsAdded
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}
SP.db.profile.totemWheelsAdded = nil
WH.Changed()

-- nothing made before the mode opens
check("no row before Keybind Mode opens", _G.ShamanPowerKeybindWheels == nil)

-- WoW's binding store (the sim's does nothing), and the chat lines
local was = { set = SetBinding, setClick = SetBindingClick, save = SaveBindings, key = GetBindingKey,
	action = GetBindingAction, print = print }
local bound, saved, said = {}, 0, {}
SetBinding = function(key, action)
	if key then if action == nil or action == "" then bound[key] = nil else bound[key] = action end end
	return true
end
SetBindingClick = function(key, name, mouse) if key then bound[key] = "CLICK " .. tostring(name) .. ":" .. tostring(mouse) end return true end
SaveBindings = function() saved = saved + 1 end
GetBindingKey = function(action)
	local out = {}
	for k, a in pairs(bound) do if a == action then out[#out + 1] = k end end
	table.sort(out)
	return unpack(out)
end
GetBindingAction = function(key) return bound[key] or "" end
print = function(s) said[#said + 1] = tostring(s) end

-- a totem on Wheel 1, an added wheel (renamed), Wheel 2 empty
local first
for _, t in ipairs(WH.AllTotems()) do if SP:KnowsTotem(t.e, t.i) then first = t break end end
if first then WH.PlaceTotem(1, first.key) end
local w5 = WH.AddWheel()
WH.Cfg(w5).name = "Fire AoE"
bound.Q = "SHAMANPOWER_WHEEL2"   -- (Wheel 2 already has Q)

SP:SetKeybindMode(true)
__sim.advance(0.1)
check("Keybind Mode is open", SP:KeybindModeActive())
local row = _G.ShamanPowerKeybindWheels
check("the TOTEM WHEELS row", row ~= nil and row:IsShown())
if not (row and SP:KeybindModeActive()) then
	SetBinding, SetBindingClick, SaveBindings, GetBindingKey, GetBindingAction, print =
		was.set, was.setClick, was.save, was.key, was.action, was.print
	finish() return
end
local bar = _G.ShamanPowerKeybindBar
check("right under the bar, as wide", math.abs(row:GetTop() - (bar:GetBottom() - 4)) < 1
	and math.abs(row:GetWidth() - bar:GetWidth()) < 1)
checkEq("its label", row.title:GetText(), "TOTEM WHEELS")
local tiles = {}
for _, t in ipairs(row.tiles) do if t:IsShown() then tiles[#tiles + 1] = t end end
checkEq("one tile per wheel (4 + the added one)", #tiles, 5)
checkEq("in wheel order: the added one last", tiles[5] and tiles[5].spLabel, "Fire AoE")
checkEq("its name under it", tiles[5] and tiles[5].name:GetText(), "Fire AoE")
checkEq("Wheel 1's key action", tiles[1].spAction, "SHAMANPOWER_WHEEL1")
checkEq("the added wheel's: a CLICK on its button", tiles[5].spAction, "CLICK ShamanPowerWheel" .. w5 .. ":LeftButton")
if first then
	checkEq("Wheel 1's tile: its first totem's icon", tiles[1].icon:GetTexture(), WH.KeyIcon(first.key))
end
check("an empty wheel's tile: the bar's empty-slot art (never a question mark)",
	tiles[2].icon:GetTexture() == SP.FlyoutArrowArt.texture)
for _, t in ipairs(tiles) do
	check(t.spLabel .. ": its name wraps a long word too (never cut)", t.name:CanNonSpaceWrap() == true)
	local l, r, _, b = t:GetHitRectInsets()
	check(t.spLabel .. ": pointing at its name lights the tile too", l < 0 and r < 0 and b <= -(4 + t.name:GetStringHeight() - 0.5))
end

-- hover Wheel 2: the bar's line names it with its key
__sim.W.hovered = tiles[2]
__sim.advance(0.1)
local line
for _, r in ipairs({ bar:GetRegions() }) do
	if r.GetObjectType and r:GetObjectType() == "FontString" and tostring(r:GetText() or ""):find("Wheel 2", 1, true) then line = r:GetText() end
end
check("hover: the bar names Wheel 2 and its key", line and line:find("Wheel 2", 1, true) and line:find("Q", 1, true), line)
-- a key over the added wheel's tile
local cap = _G.ShamanPowerKeybindCapture
local press = cap and cap:GetScript("OnKeyDown")
__sim.W.hovered = tiles[5]
__sim.advance(0.1)
for _, r in ipairs({ bar:GetRegions() }) do
	if r.GetObjectType and r:GetObjectType() == "FontString" and tostring(r:GetText() or ""):find("Fire AoE", 1, true) then line = r:GetText() end
end
check("hover: an added wheel with no key says so", line and line:find("Fire AoE", 1, true) and line:find("(no key)", 1, true), line)
press(cap, "F")
checkEq("F over the added wheel: its CLICK binding", bound.F, "CLICK ShamanPowerWheel" .. w5 .. ":LeftButton")
press(cap, "G")
check("one key per wheel: G replaces F", bound.G == "CLICK ShamanPowerWheel" .. w5 .. ":LeftButton" and bound.F == nil)
-- Q (Wheel 2's) onto Wheel 1: Wheel 2 lets it go, the chat line names both
__sim.W.hovered = tiles[1]
__sim.advance(0.1)
said = {}
press(cap, "Q")
checkEq("Q over Wheel 1: its Bindings.xml action", bound.Q, "SHAMANPOWER_WHEEL1")
check("the chat line: it now does Wheel 1", said[1] and said[1]:find("it now does Wheel 1", 1, true), said[1])
-- the overlay: Keybind Mode's own, lit, the key in the middle, over the tile
local o
for _, f in ipairs({ UIParent:GetChildren() }) do
	if f.key and f.edges and f:IsShown() and f:GetLeft() and math.abs(f:GetLeft() - tiles[1]:GetLeft()) < 0.5
		and math.abs(f:GetTop() - tiles[1]:GetTop()) < 0.5 then o = f end
end
check("Keybind Mode's overlay on the tile", o ~= nil)
check("above the tile", o and o:GetFrameLevel() > tiles[1]:GetFrameLevel())
checkEq("the key in it", o and o.key:GetText(), "Q")
-- Esc over it clears its key
press(cap, "ESCAPE")
check("Esc over Wheel 1: its key cleared", bound.Q == nil and SP:KeybindModeActive())
-- Cancel puts every key back (Q was Wheel 2's, the added wheel had none)
SP:SetKeybindMode(true)
local cancel
for _, k in ipairs({ bar:GetChildren() }) do
	if k.GetObjectType and k:GetObjectType() == "Button" then
		for _, r in ipairs({ k:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" and r:GetText() == "Cancel" then cancel = k end
		end
	end
end
check("Cancel on the bar", cancel ~= nil)
if cancel then cancel:GetScript("OnClick")(cancel) end
__sim.advance(0.1)
check("Cancel: closed, the row hidden", not SP:KeybindModeActive() and not row:IsShown())
checkEq("Cancel: Q back on Wheel 2", bound.Q, "SHAMANPOWER_WHEEL2")
check("Cancel: the added wheel's keys gone again", bound.F == nil and bound.G == nil)

-- (review 4) a key moving off a renamed Wheel 1-4 names it by the player's name
WH.Cfg(2).name = "Healing"
WH.Changed()
SP:SetKeybindMode(true)
__sim.advance(0.1)
__sim.W.hovered = tiles[1]
__sim.advance(0.1)
said = {}
press(cap, "Q")
check("the chat line names the renamed wheel it came off", said[1] and said[1]:find("was Healing", 1, true), said[1])
SP:SetKeybindMode(false)
WH.Cfg(2).name = nil
__sim.advance(0.1)

-- (review 1/2) a 24-letter name with no space wraps (never cut) and the row grows; nothing overlaps
WH.Cfg(w5).name = "EarthbindTremorGrounding"
WH.Changed()
SP:SetKeybindMode(true)
__sim.advance(0.1)
local t5 = row.tiles[5]
local hBefore = row:GetHeight()
check("the long name in full", t5.name:GetText() == "EarthbindTremorGrounding")
check("it wraps (more than one line)", t5.name:GetStringHeight() > 14)
check("inside its column", t5.name:GetStringWidth() <= t5.name:GetWidth() + 0.5 or t5.name:CanNonSpaceWrap())
check("the row holds it", row:GetBottom() <= t5.name:GetBottom() - 4)
local t4 = row.tiles[4]
check("no overlap with the next name", t4.name:GetRight() <= t5.name:GetLeft() + 0.5)
SP:SetKeybindMode(false)
__sim.advance(0.1)

-- (review 3) a wheel deleted while the mode is open: its tile goes at once, its key can't be set any more
WH.Cfg(w5).name = "Fire AoE"
SP:SetKeybindMode(true)
__sim.advance(0.1)
__sim.W.hovered = row.tiles[5]
__sim.advance(0.1)
WH.DeleteWheel(w5)
__sim.advance(0.1)
local shownTiles = 0
for _, t in ipairs(row.tiles) do if t:IsShown() then shownTiles = shownTiles + 1 end end
checkEq("deleted mid-mode: its tile gone", shownTiles, 4)
bound.Z = nil
press(cap, "Z")
check("its key can't be bound any more", bound.Z == nil)
local w6 = WH.AddWheel()
__sim.advance(0.1)
shownTiles = 0
for _, t in ipairs(row.tiles) do if t:IsShown() then shownTiles = shownTiles + 1 end end
checkEq("added mid-mode: its tile comes", shownTiles, 5)
SP:SetKeybindMode(false)
__sim.advance(0.1)
WH.DeleteWheel(w6)

-- (re-review) a wheel's key moved off it in the mode, the wheel deleted in settings, then Cancel: the key is left
-- unbound, never put back on the dead wheel (whose id the next + Add a Wheel takes)
local w7 = WH.AddWheel()
local dead = "CLICK ShamanPowerWheel" .. w7 .. ":LeftButton"
bound.G = dead
SP:SetKeybindMode(true)
__sim.advance(0.1)
__sim.W.hovered = row.tiles[1]
__sim.advance(0.1)
press(cap, "G")
checkEq("G moved onto Wheel 1", bound.G, "SHAMANPOWER_WHEEL1")
WH.DeleteWheel(w7)
__sim.advance(0.1)
SP:SetKeybindMode(true)
for _, k in ipairs({ bar:GetChildren() }) do
	if k.GetObjectType and k:GetObjectType() == "Button" then
		for _, r in ipairs({ k:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "FontString" and r:GetText() == "Cancel" then k:GetScript("OnClick")(k) end
		end
	end
end
__sim.advance(0.1)
check("Cancel: G not back on the deleted wheel", bound.G ~= dead)
check("Cancel: G off Wheel 1 again (it had no key)", bound.G == nil)
local w8 = WH.AddWheel()
check("the next added wheel (same id) starts with no key", GetBindingKey(WH.Action(w8)) == nil)
WH.DeleteWheel(w8)

-- Done saves
SP:SetKeybindMode(true)
__sim.advance(0.1)
__sim.W.hovered = tiles[3]
__sim.advance(0.1)
local before = saved
press(cap, "SHIFT-3")
SP:SetKeybindMode(false)
__sim.advance(0.1)
check("Done: saved", saved > before and bound["SHIFT-3"] == "SHAMANPOWER_WHEEL3")
check("Done: the row hidden", not row:IsShown())

-- the Totem Wheel module off: no row
SP:SetTotemWheelModuleOn(false)
SP:SetKeybindMode(true)
__sim.advance(0.1)
check("no wheels: no row", SP:KeybindModeActive() and not row:IsShown())
SP:SetKeybindMode(false)
SP:SetTotemWheelModuleOn(true)
__sim.W.hovered = nil

SetBinding, SetBindingClick, SaveBindings, GetBindingKey, GetBindingAction, print =
	was.set, was.setClick, was.save, was.key, was.action, was.print
SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
SP.db.profile.totemWheelsAdded = keepAdded
WH.Changed()
finish()
