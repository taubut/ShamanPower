-- client: forever
-- (3.0.9.20, denko on Discord 11-23, with a video) "Water Shield FADED!" in a fight while the shield sat in his buffs
-- with all 3 charges, the moment two other buffs ran out. The Cooldown Manager hears your buffs and your target's and
-- finds a removed buff's items by its instance number alone, so a shield's item can say "removed" with the shield
-- still on; in the same pass the item takes the shield's aura again (OnAuraInstanceInfoSet). "Gone" now waits out
-- that pass: a removal answered by the aura coming back in it is no alert, no sound, no missing icon. A shield that
-- really goes is said one frame later, as before.
local SP = ShamanPower
if not (SP.CreateShieldChargeDisplays and SP.SetShieldOpt and SP.BindShieldGoneHooks and SP.ShieldChargesRestricted) then
	skip("no Shield Charges hook here")
end
SP:EnsureProfileTable("shieldChargeDisplay")
if not (SP.shieldChargeFrames and SP.shieldChargeFrames.player) then SP:CreateShieldChargeDisplays() end
local f = SP.shieldChargeFrames.player
local keep = { ws = SP:ShieldOpt("WS", "show"), wsOn = SP:ShieldOpt("WS", "enabled") }

-- Water Shield known, Only When Missing; the fight hides buffs, the Cooldown Manager's word decides
local WS = {}
for _, set in ipairs(SP.ShieldAuraSets or {}) do if set.name == "Water Shield" then for _, id in ipairs(set.ids) do WS[id] = true end end end
check("Water Shield's spell IDs", WS[408510] == true)
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if WS[id] then return true end return KN(id) end
__sim.W.fireEvent("SPELLS_CHANGED")
SP:SetShieldOpt("WS", "enabled", true)
SP:SetShieldOpt("WS", "show", "missing")
local realR = SP.ShieldChargesRestricted
SP.ShieldChargesRestricted = function() return true end

-- what the hook tells the others (Expiring Alerts' "FADED!", the drop sound)
local said = { gone = 0, up = 0, sound = 0, ready = 0 }
local realEA, realSound, realReady = SP.ExpiringAlertShieldHook, SP.ShieldSoundHook, SP.ReadyShieldHook
SP.ExpiringAlertShieldHook = function(_, w, up) if w == 2 then if up then said.up = said.up + 1 else said.gone = said.gone + 1 end end end
SP.ShieldSoundHook = function(_, w, up) if w == 2 and not up then said.sound = said.sound + 1 end end
SP.ReadyShieldHook = function(_, w, up) if w == 2 and not up then said.ready = said.ready + 1 end end   -- (Ready Reminders' Shield)

-- the Water Shield item of the game's Cooldown Manager (its methods as Blizzard_CooldownViewer has them)
local item = { id = 200411 }
function item:GetCooldownID() return self.id end
function item:TriggerAuraAppliedAlert() end
function item:TriggerAuraRemovedAlert() end
function item:OnAuraInstanceInfoSet() end
function item:SetAlpha() end
local viewer = { itemFramePool = { EnumerateActive = function() return pairs({ [item] = true }) end } }
function viewer:RefreshLayout() end
local CV, BV = C_CooldownViewer, _G.BuffIconCooldownViewer
C_CooldownViewer = { GetCooldownViewerCooldownInfo = function(id) if id == 200411 then return { spellID = 408510 } end end }
_G.BuffIconCooldownViewer = viewer
SP.BindShieldGoneHooks()
__sim.setCombat(true)
item:TriggerAuraAppliedAlert(); __sim.advance(0.1); SP:UpdateShieldChargeDisplays()
checkEq("in a fight, Water Shield on: nothing said gone", said.gone, 0)
said.gone, said.up, said.sound, said.ready = 0, 0, 0, 0

-- denko's case: "removed", then in the same pass the item takes the shield's aura again
item:TriggerAuraRemovedAlert()
item:OnAuraInstanceInfoSet(408510, 91)
__sim.advance(0.1); SP:UpdateShieldChargeDisplays()
checkEq("a removal the same pass takes back: no FADED alert", said.gone, 0)
checkEq("no drop sound", said.sound, 0)
checkEq("no missing shield reminder", said.ready, 0)

-- two removals in one pass, then back: still nothing
item:TriggerAuraRemovedAlert(); item:TriggerAuraRemovedAlert(); item:TriggerAuraAppliedAlert()
__sim.advance(0.1); SP:UpdateShieldChargeDisplays()
checkEq("removed twice and applied in one pass: no alert", said.gone, 0)

-- the shield really goes: said a frame later, once
item:TriggerAuraRemovedAlert()
checkEq("really gone: not said inside the pass", said.gone, 0)
__sim.advance(0.1); SP:UpdateShieldChargeDisplays()
checkEq("really gone: the FADED alert, once", said.gone, 1)
checkEq("really gone: the drop sound, once", said.sound, 1)
checkEq("really gone: the missing shield reminder, once", said.ready, 1)

-- cast again: back
said.up = 0
item:TriggerAuraAppliedAlert(); __sim.advance(0.1)
checkEq("cast again: said back", said.up, 1)

__sim.setCombat(false)
SP.ExpiringAlertShieldHook, SP.ShieldSoundHook, SP.ReadyShieldHook = realEA, realSound, realReady
SP.ShieldChargesRestricted = realR
C_CooldownViewer, _G.BuffIconCooldownViewer = CV, BV
SPCompat.KnowsSpellID = KN
SP:SetShieldOpt("WS", "show", keep.ws)
SP:SetShieldOpt("WS", "enabled", keep.wsOn)
SP:UpdateShieldChargeDisplays()
finish()
