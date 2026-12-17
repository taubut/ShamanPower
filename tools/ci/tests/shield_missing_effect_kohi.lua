-- client: both
-- (3.0.9.24, Kohi on Discord 12-07: "It works well while shields are active but this 'while shield is missing' doesn't
-- seem to work. Those blue bars just disappear.") Kohi's Lightning Shield, as in the screenshot: Show While Shield Is
-- Active, the icon off, the charge bar on, While Shield Is Missing > Effect Glow + Pulse. The shield goes: with a
-- Missing Effect picked the display stays and plays it (the owner's fix, #25 / #48), as Show Always does; with no
-- Effect, While Shield Is Active still hides it.
local SP = ShamanPower
local W = __sim.W
if not (SP.CreateShieldChargeDisplays and SP.SetShieldOpt and SP.UpdateShieldChargeDisplays) then skip("no Shield Charges here") end
SP:EnsureProfileTable("shieldChargeDisplay")
if not (SP.shieldChargeFrames and SP.shieldChargeFrames.player) then SP:CreateShieldChargeDisplays() end
local f = SP.shieldChargeFrames.player
check("the Lightning Shield display", f ~= nil)
if not f then finish() end

local LS = {}
for _, id in ipairs(SP.ShieldAuraSets[1].ids) do LS[id] = true end
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if LS[id] then return true end return KN(id) end
local up = false
local FAM = SPCompat.AuraFamilyName
SPCompat.AuraFamilyName = function() return nil end
local A = C_UnitAuras
local byID, byIndex = A.GetPlayerAuraBySpellID, A.GetBuffDataByIndex
local AURA = { name = "Lightning Shield", spellId = 10432, applications = 3, icon = 136051, duration = 600, auraInstanceID = 77,
	sourceUnit = "player", isHelpful = true }
A.GetPlayerAuraBySpellID = function(id) if up and id == 10432 then AURA.expirationTime = GetTime() + 500 return AURA end return nil end
A.GetBuffDataByIndex = function(unit, i) if up and unit == "player" and i == 1 then AURA.expirationTime = GetTime() + 500 return AURA end return nil end
W.fireEvent("SPELLS_CHANGED")
local function pass()
	if SPCompat.FOREVER then
		W.fireEvent("UNIT_AURA", "player", { isFullUpdate = true })
	else
		SP.shieldCache = { hasShield = up, rawCount = up and 3 or nil, shieldID = up and 324 or nil, shieldCharges = up and 3 or 0,
			shieldDuration = up and 600 or 0, shieldExpiration = up and (GetTime() + 500) or 0, shieldName = up and "Lightning Shield" or nil }
		SP._shieldCheckedGen = SP.auraGen and SP.auraGen.player or 0
	end
	__sim.advance(0.2)
	SP:UpdateShieldChargeDisplays()
end
local function barEffect()
	local cb = f.chargeBar
	return cb ~= nil and cb.goneHost ~= nil and cb.goneHost.on == true
end
local function seen() return f:IsShown() and f.chargeBar ~= nil and f.chargeBar:IsVisible() end

-- Kohi's settings
SP:SetShieldOpt("LS", "enabled", true)
SP:SetShieldOpt("LS", "show", nil)          -- While Shield Is Active (the start)
SP:SetShieldOpt("LS", "icon", false)
SP:SetShieldOpt("LS", "bar", true)
SP:SetShieldOpt("LS", "goneEffect", "both")
checkEq("Kohi's Show", SP:ShieldOpt("LS", "show"), "up")

up = true; pass()
check("Kohi, shield on: the bar on screen", seen())
up = false; pass()
local kohiShown, kohiFx = seen(), barEffect()
-- (the owner's pick, card #25: with a Missing Effect picked, the display stays while the shield is missing)
check("Kohi: the shield gone, the bar stays and plays its Glow + Pulse", kohiShown and kohiFx,
	"display shown " .. tostring(f:IsShown()) .. ", bar effect " .. tostring(kohiFx))
-- no Effect picked: While Shield Is Active hides it when the shield goes, as before
SP:SetShieldOpt("LS", "goneEffect", "none")
up = true; pass()
up = false; pass()
check("no Effect: the shield gone hides the display, as before", not seen() and not barEffect(),
	"display shown " .. tostring(f:IsShown()) .. ", bar effect " .. tostring(barEffect()))
SP:SetShieldOpt("LS", "goneEffect", "both")

-- the same Effect with Show Always (Gray While Shield Is Missing)
SP:SetShieldOpt("LS", "show", "always")
up = true; pass()
up = false; pass()
check("Show Always, shield gone: the bar and its Glow + Pulse on screen", seen() and barEffect(),
	"display shown " .. tostring(f:IsShown()) .. ", bar effect " .. tostring(barEffect()))

-- in a fight on WoW: Forever only the Cooldown Manager's word says it went (shield_only_missing.lua's stand-in)
local CV, BV = C_CooldownViewer, _G.BuffIconCooldownViewer
if SPCompat.FOREVER then
	local realR = SP.ShieldChargesRestricted
	SP.ShieldChargesRestricted = function() return true end
	local item = { id = 200311 }
	function item:GetCooldownID() return self.id end
	function item:TriggerAuraAppliedAlert() end
	function item:TriggerAuraRemovedAlert() end
	function item:OnAuraInstanceInfoSet() end
	function item:SetAlpha() end
	local viewer = { itemFramePool = { EnumerateActive = function() return pairs({ [item] = true }) end } }
	function viewer:RefreshLayout() end
	C_CooldownViewer = { GetCooldownViewerCooldownInfo = function(id) if id == 200311 then return { spellID = 324 } end end }
	_G.BuffIconCooldownViewer = viewer
	if SP.BindShieldGoneHooks then SP.BindShieldGoneHooks() end
	__sim.setCombat(true)
	item:TriggerAuraAppliedAlert(); SP:UpdateShieldChargeDisplays()
	item:TriggerAuraRemovedAlert(); __sim.advance(0.05); SP:UpdateShieldChargeDisplays()
	check("Show Always, in a fight, the Cooldown Manager says it went: the bar and its Glow + Pulse", seen() and barEffect(),
		"display shown " .. tostring(f:IsShown()) .. ", bar effect " .. tostring(barEffect()))
	SP:SetShieldOpt("LS", "show", nil)
	item:TriggerAuraAppliedAlert(); SP:UpdateShieldChargeDisplays()
	item:TriggerAuraRemovedAlert(); __sim.advance(0.05); SP:UpdateShieldChargeDisplays()
	check("Kohi, in a fight: the bar stays and plays its Glow + Pulse", seen() and barEffect(),
		"display shown " .. tostring(f:IsShown()) .. ", bar seen " .. tostring(seen()) .. ", bar effect " .. tostring(barEffect())
		.. ", bar value " .. tostring(f.chargeBar and f.chargeBar:GetValue()) .. ", engine " .. tostring(f.engine and f.engine:IsShown()))
	__sim.setCombat(false)
	SP.ShieldChargesRestricted = realR
	C_CooldownViewer, _G.BuffIconCooldownViewer = CV, BV
end

-- put back
SP:SetShieldOpt("LS", "show", nil)
SP:SetShieldOpt("LS", "goneEffect", nil)
SP:SetShieldOpt("LS", "bar", nil)
A.GetPlayerAuraBySpellID, A.GetBuffDataByIndex = byID, byIndex
SPCompat.AuraFamilyName, SPCompat.KnowsSpellID = FAM, KN
up = false; pass()
finish()
