-- client: both
-- (3.0.9.24, #42, Diex1000 on Discord: "Hold a key to open a wheel, release over a slot to use it. Each wheel holds
-- whatever the player puts in it.") Totem Wheels (since A139 the Totem Wheel module: Settings > Bars > Totem Wheel):
-- 4, each with any totems (up to 12), on to start, Cast On Release (on to start) / Set As Main Totem (off to start).
-- Hold the key, move toward a totem, let go; let go in the middle and nothing happens. The secure release code runs
-- here against a stand-in (the sim runs none).
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.Push and WH.PRE) then skip("no Totem Wheels here") end
SP:EnsureProfileTable("totemWheels")
local keep = SP.opt.totemWheels
SP.db.profile.totemWheels = {}

-- three totems the player knows, any element
local picks = {}
for _, t in ipairs(WH.AllTotems()) do
	if SP:KnowsTotem(t.e, t.i) and #picks < 3 then picks[#picks + 1] = t end
end
if #picks < 3 then skip("fewer than 3 known totems here") end

checkEq("Totem Wheel 1's key, routed to its button", SP.KeybindButtons.SHAMANPOWER_WHEEL1, "ShamanPowerWheel1")
check("its name in WoW's Key Bindings", type(BINDING_NAME_SHAMANPOWER_WHEEL1) == "string")
check("on to start (A139: a wheel with no totems never opens anyway)", WH.On(1))

local c = WH.Cfg(1)
c.on = true
for _, t in ipairs(picks) do WH.SetTotem(1, t.key, true) end
WH.Push()
local b = _G.ShamanPowerWheel1
check("its secure button", b ~= nil)
if not b then finish() return end
checkEq("three slots", b:GetAttribute("sp-n"), 3)
check("Cast On Release on to start", WH.CastOn(1))
checkEq("slot 1 casts the first totem picked", b:GetAttribute("sp-type1"), "spell")
check("its spell", b:GetAttribute("sp-spell1") == WH.slots[1][1].cast)
check("the button takes both edges of the key, acts on the release", b:GetAttribute("useOnKeyDown") == false)

-- the secure code on a stand-in: the cursor in fractions of the screen (UIParent), 1000 x 600
local attrs = {}
local mouse = { 0.5, 0.5 }
local ui = { GetMousePosition = function() return mouse[1], mouse[2] end }
local h = {
	GetAttribute = function(_, k) if attrs[k] ~= nil then return attrs[k] end return b:GetAttribute(k) end,
	SetAttribute = function(_, k, v) attrs[k] = v end,
	GetFrameRef = function(_, k) if k == "ui" then return ui end end,
}
attrs["sp-w"], attrs["sp-h"] = 1000, 600
local function press(down)
	local f = loadstring(WH.PRE)
	setfenv(f, { self = h, down = down, floor = math.floor,
		atan2 = function(y, x) return math.deg(math.atan2(y, x)) end })
	local ok, err = pcall(f)
	if not ok then print("snippet: " .. tostring(err)) end
	return ok
end
local function wheel(x, y)
	mouse[1], mouse[2] = 0.5, 0.5
	press(true)
	local saved = attrs.type
	mouse[1], mouse[2] = x, y
	press(false)
	return attrs["sp-picked"], attrs.type, attrs.spell, saved
end
local k, t, spell, onPress = wheel(0.5, 0.6)   -- 60 up
checkEq("up: the top slot (1)", k, 1)
check("it casts that totem", t == "spell" and spell == WH.slots[1][1].cast)
check("the press itself casts nothing", onPress == nil)
k = wheel(0.62, 0.5)   -- 120 right: clockwise from the top, a third of the way round is slot 2
checkEq("right: slot 2", k, 2)
k = wheel(0.4, 0.45)   -- down and left
checkEq("down-left: slot 3", k, 3)
k, t = wheel(0.505, 0.505)   -- 5 and 3: inside the middle
check("let go in the middle: nothing", k == nil and t == nil)
-- the drawing works it out the same way
checkEq("the ring's own sum: up", WH.PickAt(500, 300, 500, 360, 3), 1)
checkEq("the ring's own sum: right", WH.PickAt(500, 300, 620, 300, 3), 2)
check("the ring's own sum: middle", WH.PickAt(500, 300, 505, 303, 3) == nil)

-- Set As Main Totem: a macro clicking the helper that writes the totem button's spell (and casting, still on)
c.main = true
WH.Push()
local m = b:GetAttribute("sp-macro1")
checkEq("Set As Main: slot 1 runs a macro", b:GetAttribute("sp-type1"), "macro")
check("it writes the totem button's spell", m and m:find("/click SPWheelSet" .. picks[1].e .. "_" .. picks[1].i, 1, true) ~= nil, tostring(m))
check("and casts it (Cast On Release on)", m and m:find("/cast " .. WH.slots[1][1].cast, 1, true) ~= nil)
local helper = _G["SPWheelSet" .. picks[1].e .. "_" .. picks[1].i]
check("the helper: the totem button's spell1", helper and helper:GetAttribute("type") == "attribute"
	and helper:GetAttribute("attribute-name") == "spell1" and helper:GetAttribute("attribute-value") == WH.slots[1][1].cast)
c.cast = false
WH.Push()
m = b:GetAttribute("sp-macro1")
check("Cast On Release off: no cast", m and not m:find("/cast", 1, true))
-- landing it (out of a fight): the saved pick
WH.Land(picks[2].e, picks[2].i)
checkEq("Set As Main lands the pick", ShamanPower_Assignments[SP.player][picks[2].e], picks[2].i)

-- the ring
WH.Open(1)
check("the ring opens", WH.ring and WH.ring:IsShown())
local shown = 0
for _, ic in ipairs(WH.ring.icons) do if ic:IsShown() then shown = shown + 1 end end
checkEq("one icon per totem", shown, 3)
WH.Close()
check("and closes", not WH.ring:IsShown())

-- the pages
local s = SP.options.args.settings.args
local page = SP.options.args.fluffy.args.totemwheel_page
check("Bars > Totem Wheel: its own page", page ~= nil and page.args.wheelRows ~= nil and page.args.wheelPool ~= nil)
check("no Totem Bar > Wheels tab any more", s.settings_totemWheels == nil)
check("General > Keybinds: its key box", s.settings_keybinds and s.settings_keybinds.args.wheel_key_1 ~= nil)

-- a wheel turned off: no slots
c.on = false
WH.Push()
checkEq("off: nothing to pick", b:GetAttribute("sp-n"), 0)

SP.db.profile.totemWheels = keep
WH.Push()
finish()
