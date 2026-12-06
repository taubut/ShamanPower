-- client: both
-- (3.0.9.22) Out Of The Way always wins: while it holds (a city or inn, out of a fight, no enemy targeted), its own
-- Hide or Fade decides for the totem bar and the cooldown bar, over their Auto-Hide (Hide Out of Combat, Hide When
-- No Totems, their Hide or Fade). Out of town, or in a fight, the Auto-Hide is back as before. (bronka 11-30: Out Of
-- The Way on Hide, Totem Bar Auto-Hide on Fade at 10%, and the bar showed at 10% in a city)
local SP = ShamanPower
local o = SP.opt
if not (o and SP.TownRefresh and SP.UpdateTotemBarVisibility and SP.autoButton) then skip("no totem bar or Out Of The Way here") end
__sim.advance(0.5)

local KEYS = { "hideInTown", "townWhere", "townHow", "townModules", "hideOutOfCombat", "hideWhenNoTotems", "fadeInsteadOfHide",
	"fadeOpacity", "showWithTarget", "totemBarOpacity", "totemBarFullOpacityWhenActive", "cdbarHideOutOfCombat",
	"cdbarFadeInsteadOfHide", "cdbarFadeOpacity", "cdbarShowWithTarget", "cooldownBarOpacity", "cooldownBarFullOpacityWhenActive" }
local keep = {}
for _, k in ipairs(KEYS) do keep[k] = o[k] end
local keepResting = IsResting

local resting = true
IsResting = function() return resting end

local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.011 end
local function apply()
	SP:TownRefresh(true)
	SP:UpdateTotemBarVisibility(true)
	if SP.RefreshCooldownBarVisibility then SP:RefreshCooldownBarVisibility() end
	__sim.advance(0.3)
end

-- the totem bar ------------------------------------------------------------------------------------------
o.hideInTown, o.townWhere, o.townModules = true, "town", nil
o.hideOutOfCombat, o.hideWhenNoTotems, o.showWithTarget = true, nil, nil
o.fadeInsteadOfHide, o.fadeOpacity = true, 0.1
o.totemBarOpacity, o.totemBarFullOpacityWhenActive = 1.0, nil

-- bronka's setup: Auto-Hide on Fade at 10%, Out Of The Way on Hide
o.townHow = "hide"
resting = true; apply()
check("in town: Out Of The Way holds", SP:InTown() == true)
check("Auto-Hide Fade + Out Of The Way Hide, in a city: the totem bar is hidden", not SP.autoButton:IsShown())
resting = false; apply()
check("out of town: Out Of The Way lets go", SP:InTown() == false)
check("out of town: the Auto-Hide fade is back (shown)", SP.autoButton:IsShown())
check("out of town: at the Faded Opacity", near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))
__sim.setCombat(true); __sim.advance(0.3)
check("in a fight: the totem bar at full", SP.autoButton:IsShown() and near(SP.autoButton:GetAlpha(), 1.0), tostring(SP.autoButton:GetAlpha()))
__sim.setCombat(false); __sim.advance(0.3)
resting = true; apply()
check("back in town after the fight: hidden again", not SP.autoButton:IsShown())

-- Auto-Hide on Hide, Out Of The Way on Fade: town fades (shown), out of town hides
o.fadeInsteadOfHide, o.townHow = nil, "fade"
resting = true; apply()
check("Auto-Hide Hide + Out Of The Way Fade, in a city: the totem bar shows", SP.autoButton:IsShown())
check("Auto-Hide Hide + Out Of The Way Fade, in a city: faded", near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))
resting = false; apply()
check("Auto-Hide Hide, out of town: hidden", not SP.autoButton:IsShown())

-- Hide When No Totems (no totems down in the sim) on Fade, Out Of The Way on Hide: hidden in town
o.hideOutOfCombat, o.hideWhenNoTotems, o.fadeInsteadOfHide, o.townHow = nil, true, true, "hide"
resting = true; apply()
check("Hide When No Totems Fade + Out Of The Way Hide, in a city: hidden", not SP.autoButton:IsShown())
resting = false; apply()
check("Hide When No Totems Fade, out of town: faded", SP.autoButton:IsShown() and near(SP.autoButton:GetAlpha(), 0.1), tostring(SP.autoButton:GetAlpha()))

-- Out Of The Way's own line for the totem bar off: the Auto-Hide alone, as before
o.hideOutOfCombat, o.hideWhenNoTotems = true, nil
o.townModules = { tb = false }
resting = true; apply()
check("the totem bar's Out Of The Way line off: the Auto-Hide fade, in a city too", SP.autoButton:IsShown() and near(SP.autoButton:GetAlpha(), 0.1))
o.townModules = nil

-- the cooldown bar ---------------------------------------------------------------------------------------
local bar = SP.cooldownBar
if bar and SP.ApplyCooldownBarVisibility and SP.cooldownButtons and #SP.cooldownButtons > 0 and o.showCooldownBar then
	o.hideOutOfCombat = nil
	o.cooldownBarOpacity, o.cooldownBarFullOpacityWhenActive = 1.0, nil
	o.cdbarHideOutOfCombat, o.cdbarShowWithTarget, o.cdbarFadeOpacity = true, nil, 0.2

	-- Auto-Hide Fade + Out Of The Way Hide: hidden in town, the Auto-Hide's fade out of it
	o.cdbarFadeInsteadOfHide, o.townHow = true, "hide"
	resting = true; apply()
	check("cooldown bar, Auto-Hide Fade + Out Of The Way Hide, in a city: hidden", not bar:IsShown())
	resting = false; apply()
	check("cooldown bar, out of town: the Auto-Hide fade", bar:IsShown() and near(bar:GetAlpha(), 0.2), tostring(bar:GetAlpha()))

	-- Auto-Hide Hide + Out Of The Way Fade: shown faded in town, hidden out of it
	o.cdbarFadeInsteadOfHide, o.townHow = nil, "fade"
	resting = true; apply()
	check("cooldown bar, Auto-Hide Hide + Out Of The Way Fade, in a city: shown", bar:IsShown())
	check("cooldown bar, in a city: at Out Of The Way's fade", near(bar:GetAlpha(), 0.1), tostring(bar:GetAlpha()))
	resting = false; apply()
	check("cooldown bar, Auto-Hide Hide, out of town: hidden", not bar:IsShown())

	-- both on Fade: Out Of The Way's fade alone in town, never the two multiplied
	o.cdbarFadeInsteadOfHide, o.townHow = true, "fade"
	resting = true; apply()
	check("cooldown bar, both Fade, in a city: Out Of The Way's fade only", bar:IsShown() and near(bar:GetAlpha(), 0.1), tostring(bar:GetAlpha()))
	resting = false; apply()
	check("cooldown bar, both Fade, out of town: the Auto-Hide's fade", bar:IsShown() and near(bar:GetAlpha(), 0.2), tostring(bar:GetAlpha()))

	-- a fight: shown at full
	o.cdbarFadeInsteadOfHide, o.townHow = nil, "hide"
	resting = true; apply()
	__sim.setCombat(true); __sim.advance(0.3)
	check("cooldown bar, in a fight: shown at full", bar:IsShown() and near(bar:GetAlpha(), 1.0), tostring(bar:GetAlpha()))
	__sim.setCombat(false); __sim.advance(0.3)
	apply()
	check("cooldown bar, back in town after the fight: hidden", not bar:IsShown())
end

-- put everything back
IsResting = keepResting
for _, k in ipairs(KEYS) do o[k] = keep[k] end
apply()
finish()
