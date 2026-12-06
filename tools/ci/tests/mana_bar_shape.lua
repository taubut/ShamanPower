-- client: both
-- (3.0.9.22, a player via the owner 12-06: "ROUNDED corners on the mana bar"; the owner: "add a real rounded shape for
-- the mana bar, so it has nice rounded corners, just let people toggle on or off what shape they want") Bars > Mana Bar
-- > Look: Shape, Square (as always) or Rounded. In game (12-06) the game took only three masks on a picture and dropped
-- them when the bar was laid out again, so: no picture has more than two masks (the inside: one per end; each border
-- edge: its own two corners; each border corner: its corner and the hole), and after every layout and every fill
-- change the masks the game dropped are put back. A border texture keeps its own corners. Square again: every mask
-- given back, the rings gone.
local SP = ShamanPower
local MB = SP.MANA_BAR
if not (MB and SP.UpdateManaBar and MB.Shape) then skip("no Mana Bar here (not a shaman?)") end

local was = { power = UnitPower, max = UnitPowerMax, mb = SP.opt.manaBar, shape = SP.opt.manaBarShape, border = SP.opt.manaBarBorder }
local cur = 4200
UnitPower = function() return cur end
UnitPowerMax = function() return 6100 end
SP.opt.manaBar = { enabled = true, width = 220, height = 16 }
SP.opt.manaBarShape, SP.opt.manaBarBorder = nil, nil
SP:UpdateManaBar()
local f = MB.f
check("the bar shows", f and f:IsShown())
if not (f and f:IsShown()) then finish() return end

-- the page: Look > Shape, Square to start
local rows = SP.options.args.fluffy.args.manabar_page.args
local row = rows.shape
check("Look: a Shape row", row and row.type == "select" and row.name == "Shape")
check("Square and Rounded", row and row.values.square == "Square" and row.values.rounded == "Rounded")
checkEq("Square to start", row and row.get(), "square")

local function n(t) return t and t:GetNumMaskTextures() or 0 end
local function parts()
	return { bg = f.bg, fill = f.bar:GetStatusBarTexture(), vig1 = f.vig[1], vig2 = f.vig[2],
		cost = f.cost:GetStatusBarTexture(), gold = f.fsr }
end
local function all()
	local out = parts()
	for i = 1, 4 do out["edge" .. i] = f.edges[i] end
	for _, c in ipairs({ "TL", "TR", "BL", "BR" }) do if f.ring and f.ring[c] then out["ring" .. c] = f.ring[c] end end
	return out
end
local function most()
	local m = 0
	for _, t in pairs(all()) do m = math.max(m, n(t)) end
	return m
end
check("Square: no masks on any part", most() == 0)

-- Rounded, with Thin Black
row.set(nil, "rounded")
checkEq("saved as the bar's look", SP.opt.manaBarShape, "rounded")
for name, t in pairs(parts()) do checkEq("Rounded: " .. name .. ": one mask per end", n(t), 2) end
for i = 1, 4 do checkEq("Thin Black: edge " .. i .. " cut at its own two corners", n(f.edges[i]), 2) end
check("no picture takes more than two masks (the game takes three at most)", most() <= 2, most())
local r, ri = MB.Radius(16, 1)
check("the inside's corners: radius 0.35 of its height", math.abs(ri - 0.35 * 14) < 0.001, ri)
check("the border's corners: the same center, 1 px out", math.abs(r - ri - 1) < 0.001)
local endL = f.bar.spRound and f.bar.spRound.endL
check("the end mask: as wide as the inside is high", endL and math.abs(endL:GetWidth() - 14) < 0.01, endL and endL:GetWidth())
check("the end picture, carried on past the end", endL and tostring(endL:GetTexture()):find("Mask_BarEnd_L", 1, true) ~= nil)
for _, c in ipairs({ "TL", "TR", "BL", "BR" }) do
	local q = f.ring and f.ring[c]
	check("Thin Black: a quarter ring in the " .. c .. " corner", q and q:IsShown() and n(q) == 2 and math.abs(q:GetWidth() - r) < 0.01)
end

-- the game drops the masks when the bar is laid out again: put back
local function dropAll()
	for _, t in pairs(all()) do
		for i = t:GetNumMaskTextures(), 1, -1 do t:RemoveMaskTexture(t:GetMaskTexture(i)) end
	end
end
dropAll()
SP:ManaBarChanged()
for name, t in pairs(all()) do
	if t:IsShown() or name:find("ring") == nil then checkEq("dropped by the game, laid out again: " .. name .. " has its masks back", n(t), 2) end
end
check("put back once each, never twice", most() == 2)
-- and on a fill change
local fill = f.bar:GetStatusBarTexture()
for i = fill:GetNumMaskTextures(), 1, -1 do fill:RemoveMaskTexture(fill:GetMaskTexture(i)) end
cur = 3000
MB.Paint()
checkEq("dropped on a mana change: the fill's masks back", n(fill), 2)

-- Dark: a thicker ring, the inside's corners around the same centers
SP.opt.manaBarBorder = "dark"
SP:ManaBarChanged()
check("Dark: the end mask follows the smaller inside", math.abs(endL:GetWidth() - 10) < 0.01, endL:GetWidth())
check("Dark: the rings show", f.ring.TL:IsShown())
checkEq("Dark: its vignette rounded too", n(f.vig[1]), 2)
check("Dark: still two masks at most", most() <= 2)

-- None: no ring, the whole bar rounded
SP.opt.manaBarBorder = "none"
SP:ManaBarChanged()
check("None: no rings", not f.ring.TL:IsShown())
checkEq("None: the edges give their masks back", n(f.edges[1]), 0)
checkEq("None: the rings give theirs back", n(f.ring.TL), 0)
check("None: the ends as high as the bar", math.abs(endL:GetWidth() - 16) < 0.01)
checkEq("None: the fill still rounded", n(f.bar:GetStatusBarTexture()), 2)

-- a border texture: its own corners, the bar inside rounded
SP.opt.manaBarBorder = "texture"
SP:ManaBarChanged()
check("Border texture: no rings", not f.ring.TL:IsShown())
checkEq("Border texture: the bar inside rounded", n(f.bg), 2)

-- Square again: everything given back
SP.opt.manaBarBorder = nil
row.set(nil, "square")
checkEq("Square again: nothing saved", SP.opt.manaBarShape, nil)
check("Square again: no masks on any part", most() == 0, most())
check("Square again: no rings", not f.ring.TL:IsShown())
dropAll()
MB.Paint()
checkEq("Square: a fill change puts nothing on", n(f.bar:GetStatusBarTexture()), 0)

UnitPower, UnitPowerMax = was.power, was.max
SP.opt.manaBar, SP.opt.manaBarShape, SP.opt.manaBarBorder = was.mb, was.shape, was.border
SP:UpdateManaBar()
finish()
