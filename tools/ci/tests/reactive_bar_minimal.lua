-- client: both
-- (3.0.9.26, A144, the owner's picks "recommended": 1 yes, 2 B) the Reactive Totems Bar under the ShamanPower Minimal
-- theme: its buttons are flat boxes on the alerts' own Themes row (mod.reactive-boxes), with the totem's letters; an
-- alert that's off gets the theme's dark box (letters in a mid shade, never the dimmed box's cream letters); back on, the
-- box is as before; Standard puts today's icons back (no letters).
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveBarRefresh and SP.SetThemeGlobal) then skip("no Reactive Totems Bar or no themes") end

local keep = { enabled = sv.enabled, onlyInInstance = sv.onlyInInstance, f = sv.trackFear, p = sv.trackPoison,
	d = sv.trackDisease, bar = sv.bar, barLit = sv.barLit }
sv.enabled, sv.onlyInInstance = true, false
sv.trackFear, sv.trackPoison, sv.trackDisease = true, true, true
sv.bar, sv.barLit = nil, nil
local realCan = SP.ReactiveCanAnswer
SP.ReactiveCanAnswer = function() return true end
local realPrint = print
print = function() end
local function settle() __sim.advance(0.6) end

-- the letters the theme drew on a button (a shown font string with text), or nil
local function letters(b)
	if not b then return nil end
	for _, r in ipairs({ b:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsShown() then
			local t = r:GetText()
			if t and t:match("^%u%u%u?$") then return r end
		end
	end
	return nil
end
local function rgb(fs) local r, g, b = fs:GetTextColor() return r, g, b end
local function same(a1, a2, a3, b1, b2, b3) return math.abs(a1 - b1) < 0.01 and math.abs(a2 - b2) < 0.01 and math.abs(a3 - b3) < 0.01 end

SP:SetThemeGlobal("minimal")
settle()
SP:SetReactiveBarOpt("on", true)
settle()
local P, F, D = _G.ShamanPowerReactiveBar_poison, _G.ShamanPowerReactiveBar_fear, _G.ShamanPowerReactiveBar_disease
check("the bar's buttons are made", P ~= nil and F ~= nil and D ~= nil)
local pl = letters(P)
check("Minimal: Poison is a box with letters", pl ~= nil)
check("Minimal: Tremor is a box with letters", letters(F) ~= nil)
check("Minimal: Disease is a box with letters", letters(D) ~= nil)
if not pl then
	SP:SetThemeGlobal("standard")
	print = realPrint SP.ReactiveCanAnswer = realCan finish() return
end
checkEq("Poison's letters", pl:GetText(), "PC")
local r1, g1, b1 = rgb(pl)

-- off: the dark box (B), never the dimmed box's cream letters (A)
SP:SetReactiveAlertOn("poison", false)
settle()
pl = letters(P)
check("off: still a box with letters", pl ~= nil)
if pl then
	local r2, g2, b2 = rgb(pl)
	check("off: the letters change", not same(r1, g1, b1, r2, g2, b2))
	check("off: not the dimmed box's cream letters", not same(r2, g2, b2, 0.957, 0.937, 0.902))
	check("off: the letters are darker (a mid shade)", (r2 + g2 + b2) < (0.957 + 0.937 + 0.902))
end
check("off: the other alerts keep their look", letters(D) ~= nil)

SP:SetReactiveAlertOn("poison", true)
settle()
pl = letters(P)
check("back on: as before", pl ~= nil and same(r1, g1, b1, rgb(pl)))

-- Standard: today's icons, no letters
SP:SetThemeGlobal("standard")
settle()
checkEq("Standard: no letters on Poison", letters(P), nil)
checkEq("Standard: the icon shows", P.icon:IsShown() and (P.icon:GetAlpha() or 0) > 0, true)

SP.ReactiveCanAnswer = realCan
print = realPrint
sv.enabled, sv.onlyInInstance = keep.enabled, keep.onlyInInstance
sv.trackFear, sv.trackPoison, sv.trackDisease = keep.f, keep.p, keep.d
sv.bar, sv.barLit = keep.bar, keep.barLit
SP:ReactiveBarRefresh()
finish()
