-- client: both
-- (3.0.9.24, Raylan on Discord: "allowing a negative spacing value for the totem bar would make it cleaner ... right
-- now you have double the borders between the different totems") The totem bar's spacing (Button Spacing / Space
-- Between Icons) goes down to -6: below 0 the buttons overlap, so their borders meet. 0 and up as before.
local SP = ShamanPower
local o = SP.opt
local keep = { pad = o.totemBarPadding, dots = o.showPartyRangeDots, style = SP:GetTotemBarStyle() }
o.showPartyRangeDots = false
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)

-- the two sliders reach -6
-- (the totem bar's two; the Cooldown Bar page's own Space Between Icons, cdbar_spacing, stays at 0 and up)
local rows = {}
local function find(t, key)
	if type(t) ~= "table" then return end
	if t.type == "range" and (key == "totemBarPadding" or key == "tb_bar_spacing") then rows[#rows + 1] = t end
	for k, v in pairs(t.args or {}) do find(v, k) end
end
find(SP.options)
check("both spacing sliders found", #rows >= 2, tostring(#rows))
for _, r in ipairs(rows) do checkEq(r.name .. " goes down to -6", r.min, -6) end

local function step()
	local a, b = SP.totemButtons[1], SP.totemButtons[2]
	if not (a and b and a:IsShown() and b:IsShown()) then return nil end
	if SP:IsTotemBarHorizontal() then return math.abs(b:GetLeft() - a:GetLeft()) - a:GetWidth() end
	return math.abs(a:GetTop() - b:GetTop()) - a:GetHeight()
end
local function set(v) o.totemBarPadding = v; SP:UpdateRoster(); SP:UpdateMiniTotemBar(); __sim.advance(0.3) end

set(2)
local s2 = step()
if not s2 then skip("two totem buttons not on screen here") end
check("2: a 2 gap as before", math.abs(s2 - 2) < 0.01, tostring(s2))
set(-2)
check("-2: the buttons overlap by 2", math.abs(step() - (-2)) < 0.01, tostring(step()))
checkEq("-2: saved", SP:TotemBarSpacing(), -2)
set(-6)
check("-6: overlap by 6", math.abs(step() - (-6)) < 0.01, tostring(step()))
set(0)
check("0: touching", math.abs(step()) < 0.01, tostring(step()))

o.totemBarPadding, o.showPartyRangeDots = keep.pad, keep.dots
SP:SetTotemBarStyle(keep.style); SP:UpdateRoster(); SP:UpdateMiniTotemBar(); __sim.advance(0.3)
finish()
