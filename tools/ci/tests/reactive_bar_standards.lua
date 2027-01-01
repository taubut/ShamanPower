-- client: both
-- (3.0.9.26, the owner 12-26: "we have standards that MUST be upheld") the Reactive Totems Bar against the style
-- guide and the brand guidelines: Its Color starts as WoW's own green (GREEN_FONT_COLOR); the alert keys' chat line
-- uses the style guide's on / textDim; the tooltips are the bars' click lines (the click in green or yellow, what it
-- does in white); the size row is "Icon Size" as every module's; each alert's light (Its Color, Color, Border, Debuff
-- Icon) is part of a theme (Appearance > Themes, spot mod.reactive), Pulse and Glow are effects and never a theme's.
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveBarRefresh and SP.ReactiveBarLitDefault) then skip("no Reactive Totems Bar") end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, bar = sv.bar, barLit = sv.barLit, tips = SP.opt.ShowTooltips }
sv.enabled, sv.onlyInInstance = true, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
sv.bar, sv.barLit = nil, nil
SP.opt.ShowTooltips = true
local realCan = SP.ReactiveCanAnswer
SP.ReactiveCanAnswer = function() return true end
local realPrint = print
local said = {}
print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
local function settle() __sim.advance(0.6) end

-- Its Color: WoW's own green
local g = rawget(_G, "GREEN_FONT_COLOR")
local gr, gg, gb = 0.1, 1, 0.1
if type(g) == "table" and type(g.r) == "number" then gr, gg, gb = g.r, g.g, g.b end
local c = SP:ReactiveBarLitOpt("poison", "rgb")
check("Its Color starts as WoW's green (GREEN_FONT_COLOR)", math.abs(c.r - gr) < 0.002 and math.abs(c.g - gg) < 0.002
	and math.abs(c.b - gb) < 0.002)
local d = SP:ReactiveBarLitDefault("rgb")
d.r = 0.5
checkEq("the default handed out is a copy", SP:ReactiveBarLitOpt("poison", "rgb").r == 0.5, false)

-- the alert key's chat line: the style guide's colors
local wasOn = SP:ReactiveAlertOn("poison")
if not wasOn then SP:ToggleReactiveAlert("poison") end
said = {}
SP:ToggleReactiveAlert("poison")
local off = said[1] or ""
check("off: the style guide's textDim", off:find("|cff8A94A6off|r", 1, true) ~= nil)
said = {}
SP:ToggleReactiveAlert("poison")
local on = said[1] or ""
check("on: the style guide's on green", on:find("|cff2ECC71on|r", 1, true) ~= nil)
check("no off-palette greens or grays", not (off .. on):lower():find("40ff40", 1, true) and not (off .. on):lower():find("8090a0", 1, true))
check("the chat prefix is the logo blue", on:find("|cff0070ddShamanPower|r: ", 1, true) == 1)

-- the tooltips: the bars' click lines
SP:SetReactiveBarOpt("on", true)
settle()
local P = _G.ShamanPowerReactiveBar_poison
check("the bar's Poison button is made", P ~= nil)
local lines = {}
local realAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(self, text, ...) lines[#lines + 1] = tostring(text) return realAdd(self, text, ...) end
local function tip()
	lines = {}
	local enter = P and P:GetScript("OnEnter")
	if enter then enter(P) end
	return table.concat(lines, "\n")
end
local t = tip()
check("Turn the Alert Off or On: a green Click line", t:find("|cff00ff00Click:|r Turn it off", 1, true) ~= nil)
SP:ToggleReactiveAlert("poison")
t = tip()
check("off: the Click line turns it back on", t:find("|cff00ff00Click:|r Turn it back on", 1, true) ~= nil)
SP:ToggleReactiveAlert("poison")
SP:SetReactiveBarOpt("click", "cast")
settle()
t = tip()
check("Cast the Totem: a green Left-click line", t:find("|cff00ff00Left-click:|r Cast totem", 1, true) ~= nil)
check("Cast the Totem: a yellow Right-click line", t:find("|cffffcc00Right-click:|r Turn the Poison alert off", 1, true) ~= nil)
check("no whole gold sentences", not t:find("Left-click: cast it", 1, true))
GameTooltip.AddLine = realAdd
if GameTooltip.Hide then GameTooltip:Hide() end

-- the size row says Icon Size, as every module's
local found
local function walk(tbl, depth)
	if found or type(tbl) ~= "table" or depth > 12 then return end
	for k, v in pairs(tbl) do
		if k == "reactive_bar_size" and type(v) == "table" then found = v return end
		if type(v) == "table" then walk(v, depth + 1) end
	end
end
walk(SP.options, 0)
check("the size row is in the settings", found ~= nil)
checkEq("the size row says Icon Size", found and found.name, "Icon Size")

-- Appearance > Themes: each alert's light is part of a theme; Pulse and Glow are not
if SP.ThemeFlatSnapshot then
	settle()
	local flat = SP:ThemeFlatSnapshot()
	for _, name in ipairs({ "rgb", "color", "border", "debuffIcon" }) do
		check("a theme holds the Poison light's " .. name, flat["e.mod.reactive.barLit." .. name .. ".poison"] ~= nil)
	end
	checkEq("a theme never holds Pulse (an effect)", flat["e.mod.reactive.barLit.pulse.poison"], nil)
	checkEq("a theme never holds Glow (an effect)", flat["e.mod.reactive.barLit.glow.poison"], nil)
	SP:SetReactiveBarLitOpt("poison", "rgb", { r = 1, g = 0, b = 0 })
	SP:SetReactiveBarLitOpt("poison", "border", true)
	flat = SP:ThemeFlatSnapshot()
	local fc = flat["e.mod.reactive.barLit.rgb.poison"]
	check("a theme holds the color picked", type(fc) == "table" and fc.r == 1 and fc.g == 0 and fc.b == 0)
	checkEq("a theme holds Border picked", flat["e.mod.reactive.barLit.border.poison"], true)
else
	skip("no theme engine")
end

SP.ReactiveCanAnswer = realCan
print = realPrint
sv.enabled, sv.onlyInInstance = keep.enabled, keep.onlyInInstance
sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
sv.bar, sv.barLit = keep.bar, keep.barLit
SP.opt.ShowTooltips = keep.tips
SP:ReactiveBarRefresh()
finish()
