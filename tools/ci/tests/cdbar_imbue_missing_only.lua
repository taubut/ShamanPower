-- client: forever
-- (3.0.9.24, splash on Discord: "when it's applied hide it, when it's not applied show in full colour") Cooldown Bar:
-- the weapon imbue's Show has Only When Missing. Hidden while your weapon has the imbue (running out too), up in full
-- color when it's gone, so it can be clicked to put it back. Always and Only When Running Out as before.
local SP = ShamanPower
local W = __sim.W
local o = SP.opt
if not (Enum and Enum.WeaponSlot and C_Item and C_Item.GetWeaponEnchantInfo) then skip("no list read here") end
local keep = { bar = o.showCooldownBar, imb = o.cdbarShowImbues, read = C_Item.GetWeaponEnchantInfo,
	own = SP.opt.cdbarItem and SP.opt.cdbarItem[7] }
o.showCooldownBar, o.cdbarShowImbues = true, true
local ROCKBITER = 29
local hands = {}
C_Item.GetWeaponEnchantInfo = function(slot) return hands[slot] end
local function E(id, minutes) return { hasEnchant = true, enchantID = id, timeLeft = minutes * 60000, charges = 0 } end
local NONE = { hasEnchant = false, enchantID = 0 }
local function weapon(main)
	hands[Enum.WeaponSlot.MainHand], hands[Enum.WeaponSlot.OffHand] = main, { NONE }
	W.fireEvent("WEAPON_ENCHANT_CHANGED")
	SP:UpdateCooldownButtons(); __sim.advance(0.2); SP:UpdateCooldownButtons(); __sim.advance(0.1)
end
SP:RecreateCooldownBar(); __sim.advance(0.3)
local btn = SP:GetCooldownButtonByCooldownType(7)
if not btn then skip("no weapon imbue on the Cooldown Bar here") end
local function up() return not btn._roHidden end

-- the menu: Show has Only When Missing (the imbue only)
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.cdbarIcons
local function find(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local show = row and find(row.def.menu({ key = 7, name = "Weapon Imbue" }), "Show")
local pick = show and find(show.sub(), "Only When Missing")
check("the imbue's Show has Only When Missing", pick ~= nil)
local shieldShow = row and find(row.def.menu({ key = 1, name = "Shield" }), "Show")
check("the shield's Show doesn't", shieldShow and find(shieldShow.sub(), "Only When Missing") == nil)

-- Always (as before): up with the imbue on, gray when it's gone
weapon({ E(ROCKBITER, 25) })
check("Always, imbue on: up", up())
weapon({ NONE })
check("Always, imbue gone: up, gray as before", up() and btn.icon:IsDesaturated())

-- Only When Missing
if pick then pick.onClick() else SP:SetCdItemOpt(7, "missingOnly", true); SP:SetCdItemOpt(7, "runOutOnly", true) end
check("picked: saved", SP:CdItemOpt(7, "missingOnly") == true and SP:CdItemOpt(7, "runOutOnly") == true)
checkEq("picked: the menu says so", show.value(), "Only When Missing")
weapon({ E(ROCKBITER, 25) })
check("imbue on: hidden", not up())
weapon({ E(ROCKBITER, 0.5) })
check("imbue running out (still on the weapon): hidden", not up())
weapon({ NONE })
check("imbue gone: up", up())
check("imbue gone: full color", not btn.icon:IsDesaturated())
check("imbue gone: no dark cover", not (btn.darkOverlay and btn.darkOverlay:IsShown()))
weapon({ E(ROCKBITER, 25) })
check("imbue back on: hidden again", not up())

-- Only When Running Out: as before (the missing pick cleared)
local run = find(show.sub(), "Only When Running Out")
if run then run.onClick() end
check("Only When Running Out: Only When Missing cleared", SP:CdItemOpt(7, "missingOnly") == false)
weapon({ E(ROCKBITER, 0.5) })
check("Only When Running Out, running out: up", up())
weapon({ NONE })
check("Only When Running Out, gone: up and gray as before", up() and btn.icon:IsDesaturated())

-- put back
local always = find(show.sub(), "Always")
if always then always.onClick() end
if SP.opt.cdbarItem then SP.opt.cdbarItem[7] = keep.own end
C_Item.GetWeaponEnchantInfo = keep.read
W.fireEvent("WEAPON_ENCHANT_CHANGED")
o.showCooldownBar, o.cdbarShowImbues = keep.bar, keep.imb
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
