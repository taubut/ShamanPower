-- client: both
-- (3.0.9.26, Hot Dork 12-20: "leaving 'hide when no totems are down' unchecked is not the same thing as having 'show
-- when totems are down'") Out Of The Way: three more switches under Where, each off to start. Show When I Target
-- Anyone and Show While One of My Totems Is Down end the rule the way an enemy target does (every display it covers
-- comes back); Show When I Mouse Over Them brings the faded display under the mouse back to full (Fade only: a
-- hidden frame gets no OnEnter).
local SP = ShamanPower
local o = SP.opt
local W = __sim.W
if not (o and SP.TownRefresh and SP.UpdateTotemBarVisibility and SP.autoButton and SP.TownHovered) then skip("no totem bar or Out Of The Way here") end
__sim.advance(0.5)

local KEYS = { "hideInTown", "townWhere", "townHow", "townModules", "townShowAnyTarget", "townShowMouseover", "townShowTotems",
	"hideOutOfCombat", "hideWhenNoTotems", "fadeInsteadOfHide", "fadeOpacity", "showWithTarget", "totemBarOpacity",
	"totemBarFullOpacityWhenActive", "cdbarHideOutOfCombat", "cdbarFadeInsteadOfHide", "cooldownBarOpacity",
	"cooldownBarFullOpacityWhenActive" }
local keep = {}
for _, k in ipairs(KEYS) do keep[k] = o[k] end

-- the world: resting in a city, a target (or none), totems (or none)
local resting, tgt, totem = true, nil, false
local real = { IsResting = IsResting, UnitExists = UnitExists, UnitCanAttack = UnitCanAttack, UnitIsDeadOrGhost = UnitIsDeadOrGhost,
	info = SP.GetElementTotemInfo }
IsResting = function() return resting end
UnitExists = function(u) if u == "target" then return tgt ~= nil end return real.UnitExists(u) end
UnitCanAttack = function(a, b) if b == "target" then return tgt == "enemy" end return real.UnitCanAttack(a, b) end
UnitIsDeadOrGhost = function(u) if u == "target" then return false end return real.UnitIsDeadOrGhost(u) end
local t0 = GetTime()
SP.GetElementTotemInfo = function(self, el)
	if el == 2 and totem then return true, "Searing Totem", t0, 60, nil, 1 end
	if el == 2 then return false end
	return real.info(self, el)
end

local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.011 end
local function apply()
	SP:TownRefresh(true)
	SP:UpdateTotemBarVisibility(true)
	if SP.RefreshCooldownBarVisibility then SP:RefreshCooldownBarVisibility() end
	__sim.advance(0.3)
end

o.hideInTown, o.townWhere, o.townModules, o.townHow = true, "town", nil, "hide"
o.hideOutOfCombat, o.hideWhenNoTotems, o.showWithTarget, o.fadeInsteadOfHide = nil, nil, nil, nil
o.fadeOpacity, o.totemBarOpacity, o.totemBarFullOpacityWhenActive = 0.1, 1.0, nil

-- off to start -------------------------------------------------------------------------------------------
check("Show When I Target Anyone off to start", keep.townShowAnyTarget == nil)
check("Show When I Mouse Over Them off to start", keep.townShowMouseover == nil)
check("Show While One of My Totems Is Down off to start", keep.townShowTotems == nil)
o.townShowAnyTarget, o.townShowMouseover, o.townShowTotems = nil, nil, nil
resting, tgt, totem = true, "friend", true
apply()
check("all off: a friend targeted and a totem down, Out Of The Way still holds (as before)", SP:InTown() == true)
check("all off: the totem bar is hidden in town", not SP.autoButton:IsShown())
tgt = "enemy"; apply()
check("all off: an enemy targeted still lets go (as before)", SP:InTown() == false)
tgt, totem = nil, false

-- Show When I Target Anyone ---------------------------------------------------------------------------------
o.townShowAnyTarget = true
apply()
check("Target Anyone, no target: holds", SP:InTown() == true)
tgt = "friend"
W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.3)
check("Target Anyone, a friend targeted (the target event): lets go", SP:InTown() == false)
check("Target Anyone, a friend targeted: the totem bar is back", SP.autoButton:IsShown())
tgt = "self"
W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.3)
check("Target Anyone, yourself targeted: lets go", SP:InTown() == false)
tgt = nil
W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.3)
check("Target Anyone, the target cleared: holds again", SP:InTown() == true)
check("Target Anyone, the target cleared: the totem bar hidden again", not SP.autoButton:IsShown())
o.hideInTown = nil; tgt = "friend"; apply()
check("Out Of The Way off: nothing holds whatever the new switches say", SP:InTown() == false)
o.hideInTown, tgt = true, nil
o.townShowAnyTarget = nil

-- Show While One of My Totems Is Down -----------------------------------------------------------------------
o.townShowTotems = true
apply()
check("Totems Down, none down: holds", SP:InTown() == true)
totem = true
if SP.InvalidateTotemInfo then SP:InvalidateTotemInfo() end
W.fireEvent("PLAYER_TOTEM_UPDATE", 1); __sim.advance(0.1)
check("Totems Down, a totem dropped (the totem event, a frame later): lets go", SP:InTown() == false)
check("Totems Down, a totem down: the totem bar is back", SP.autoButton:IsShown())
totem = false
if SP.InvalidateTotemInfo then SP:InvalidateTotemInfo() end
W.fireEvent("PLAYER_TOTEM_UPDATE", 1); __sim.advance(0.1)
check("Totems Down, the totem gone: holds again", SP:InTown() == true)
check("Totems Down, the totem gone: the totem bar hidden again", not SP.autoButton:IsShown())
o.townShowTotems = nil
totem = true
if SP.InvalidateTotemInfo then SP:InvalidateTotemInfo() end
W.fireEvent("PLAYER_TOTEM_UPDATE", 1); __sim.advance(0.1)
check("Totems Down off: a totem down changes nothing", SP:InTown() == true)
totem = false
if SP.InvalidateTotemInfo then SP:InvalidateTotemInfo() end

-- Show When I Mouse Over Them ---------------------------------------------------------------------------------
local btn
for e = 1, 4 do local b = SP.totemButtons and SP.totemButtons[e]; if b and not btn then btn = b end end
o.townShowMouseover = true
o.townHow = "fade"
apply()
check("Mouse Over, Fade: holds and fades the totem bar", SP:InTown() == true and SP.autoButton:IsShown()
	and near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))
-- the frames are walked once, not on every event: a target change only decides show or fade
do
	local walks, realGrid = 0, SP.GridFadeFrames
	SP.GridFadeFrames = function(self, add) walks = walks + 1; if realGrid then return realGrid(self, add) end end
	tgt = "friend"; W.fireEvent("PLAYER_TARGET_CHANGED"); tgt = nil; W.fireEvent("PLAYER_TARGET_CHANGED"); __sim.advance(0.2)
	checkEq("Mouse Over: target changes walk no frames", walks, 0)
	SP:TownHoverFramesChanged(); SP:TownHoverFramesChanged(); __sim.advance(0.1)
	checkEq("Mouse Over: frames rebuilt (twice) are walked once, a frame later", walks, 1)
	if SP.UpdateCooldownBar then SP:UpdateCooldownBar(); __sim.advance(0.1) end
	check("Mouse Over: a bar rebuilt is walked again", walks == 2 or not SP.UpdateCooldownBar, tostring(walks))
	SP.GridFadeFrames = realGrid
end
if btn then
	__sim.hover(btn); __sim.advance(0.3)
	check("Mouse Over: the bar under the mouse is at full", SP:TownHovered("tb") and near(SP.autoButton:GetAlpha(), 1.0),
		tostring(SP.autoButton:GetAlpha()))
	check("Mouse Over: the rule still holds (the bar's own rules do not take over)", SP:InTown() == true)
	-- across to the next button within the wait: no blink
	local other = SP.autoButton
	__sim.unhover(); __sim.hover(other); __sim.advance(0.4)
	check("Mouse Over: on to another part of the bar, still full", near(SP.autoButton:GetAlpha(), 1.0), tostring(SP.autoButton:GetAlpha()))
	-- across into a flyout (its buttons hang under their totem button)
	local fly
	for e = 1, 4 do
		local fl = SP.totemFlyouts and SP.totemFlyouts[e]
		if not fly and fl and fl.buttons and fl.buttons[1] then fly = fl.buttons[1] end
	end
	if fly then
		if not fly:IsMouseEnabled() then fly:EnableMouse(true) end   -- (as when the flyout is open)
		SP:TownHoverFramesChanged(); __sim.advance(0.1)                 -- (hooked as the flyouts are made)
		__sim.unhover(); __sim.hover(fly); __sim.advance(0.4)
		check("Mouse Over: across into a flyout, the bar stays full", SP:TownHovered("tb") and near(SP.autoButton:GetAlpha(), 1.0),
			tostring(SP.autoButton:GetAlpha()))
	else
		check("a flyout button to hover", false)
	end
	__sim.unhover(); __sim.advance(0.1)
	check("Mouse Over: just left, still full during the short wait", near(SP.autoButton:GetAlpha(), 1.0))
	__sim.advance(0.4)
	check("Mouse Over: left, faded again", not SP:TownHovered("tb") and near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))

	-- the totem bar's own Hide Out of Combat on Hide: under the mouse it stays up (never hidden under the mouse)
	o.hideOutOfCombat, o.fadeInsteadOfHide = true, nil
	apply()
	__sim.hover(btn); __sim.advance(0.3)
	check("Mouse Over + Auto-Hide on Hide: shown at full under the mouse", SP.autoButton:IsShown() and near(SP.autoButton:GetAlpha(), 1.0),
		tostring(SP.autoButton:GetAlpha()))
	__sim.unhover(); __sim.advance(0.5)
	check("Mouse Over + Auto-Hide on Hide: left, back to Out Of The Way's fade", SP.autoButton:IsShown() and near(SP.autoButton:GetAlpha(), 0.1))
	o.hideOutOfCombat = nil

	-- Hide: a hidden display can't be moused over
	o.townHow = "hide"
	apply()
	__sim.hover(btn); __sim.advance(0.3)
	check("Mouse Over on Hide: nothing comes back", not SP:TownHovered("tb") and not SP.autoButton:IsShown())
	__sim.unhover(); __sim.advance(0.5)
	o.townHow = "fade"

	-- switched off: no hover
	o.townShowMouseover = nil
	apply()
	__sim.hover(btn); __sim.advance(0.3)
	check("Mouse Over off: the bar stays faded under the mouse", near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))
	__sim.unhover(); __sim.advance(0.5)
	o.townShowMouseover = true

	-- the cooldown bar: its own display (the totem bar stays faded)
	local bar = SP.cooldownBar
	local cbtn = SP.cooldownButtons and SP.cooldownButtons[1]
	if bar and cbtn and o.showCooldownBar and bar:IsShown() then
		o.cooldownBarOpacity, o.cooldownBarFullOpacityWhenActive = 1.0, nil
		apply()
		check("cooldown bar, Fade in town: faded", near(bar:GetAlpha(), 0.1), tostring(bar:GetAlpha()))
		__sim.hover(cbtn); __sim.advance(0.3)
		check("cooldown bar under the mouse: at full", near(bar:GetAlpha(), 1.0), tostring(bar:GetAlpha()))
		check("cooldown bar under the mouse: the totem bar stays faded", near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))
		__sim.unhover(); __sim.advance(0.5)
		check("cooldown bar, mouse gone: faded again", near(bar:GetAlpha(), 0.1), tostring(bar:GetAlpha()))
	end

	-- a fight: the rule lets go, nothing is left hovered
	__sim.hover(btn); __sim.advance(0.3)
	__sim.setCombat(true); __sim.advance(0.3)
	check("in a fight: Out Of The Way lets go, no hover kept", SP:InTown() == false and not SP:TownHovered("tb"))
	__sim.setCombat(false); __sim.advance(0.3)
	__sim.unhover(); __sim.advance(0.5)
	apply()
	check("after the fight, mouse gone: faded in town again", SP:InTown() == true and near(SP.autoButton:GetAlpha(), 0.1))
else
	check("a totem bar button to hover", false)
end

-- put everything back
IsResting, UnitExists, UnitCanAttack, UnitIsDeadOrGhost = real.IsResting, real.UnitExists, real.UnitCanAttack, real.UnitIsDeadOrGhost
SP.GetElementTotemInfo = real.info
if SP.InvalidateTotemInfo then SP:InvalidateTotemInfo() end
for _, k in ipairs(KEYS) do o[k] = keep[k] end
apply()
finish()
