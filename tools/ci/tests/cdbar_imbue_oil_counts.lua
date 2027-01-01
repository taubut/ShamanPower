-- client: both
-- (3.0.9.26, sAks on CurseForge 12-22: a healer using Mana Oil says the Cooldown Bar shows the weapon imbue as missing
-- when the oil is on) An enchant that is no shaman imbue read as the last imbue put on, else Windfury: with another
-- imbue assigned (Flametongue here) and no imbue picked since the last /reload, an oil alone grayed the button and
-- showed Windfury above it. The imbue's menu has Count Oils and Stones as Your Imbue under Show, off to start (off:
-- as before). On: an oil or a stone alone lights the button as the assigned imbue; nothing on the weapon still grays
-- it; a shaman imbue still reads by its own enchant; an enchant with 15 seconds or less left is a totem's (Windfury
-- Totem's), never an oil, as Running Out reads it, so it reads as before.
local SP = ShamanPower
local W = __sim.W
local o = SP.opt
local keep = { bar = o.showCooldownBar, imb = o.cdbarShowImbues, pref = o.preferredImbue, last = SP.lastMainHandImbue,
	own = o.cdbarItem and o.cdbarItem[7], know = SPCompat.KnowsSpellID, pk = rawget(_G, "PlayerKnowsSpellByID") }
o.showCooldownBar, o.cdbarShowImbues = true, true
local OIL, ROCKBITER, TOTEM = 2629, 29, 2639   -- (Brilliant Mana Oil's enchant: no imbue; TOTEM: another ID no imbue has)
local NAME = "Count Oils and Stones as Your Imbue"
check("Brilliant Mana Oil's enchant is no imbue", SP.EnchantIDToImbue[OIL] == nil and SP.EnchantIDToImbue[TOTEM] == nil)
local listRead = SPCompat.FOREVER and Enum and Enum.WeaponSlot and C_Item and C_Item.GetWeaponEnchantInfo
local realList, realGlobal = C_Item and C_Item.GetWeaponEnchantInfo, GetWeaponEnchantInfo
local cur
if listRead then
	C_Item.GetWeaponEnchantInfo = function(slot)
		if slot == Enum.WeaponSlot.MainHand and cur then return { { hasEnchant = true, enchantID = cur[1], timeLeft = cur[2] * 60000, charges = 0 } } end
		return { { hasEnchant = false, enchantID = 0 } }
	end
else
	GetWeaponEnchantInfo = function()
		if cur then return true, cur[2] * 60000, 0, cur[1], false, nil, 0, nil end
		return false, nil, 0, nil, false, nil, 0, nil
	end
end
-- every imbue known (the sim knows no spells)
local known = {}
for i = 1, 4 do known[SP.WeaponImbueSpells[i]] = true end
SPCompat.KnowsSpellID = function(id) if known[id] then return true end return keep.know(id) end
if keep.pk then PlayerKnowsSpellByID = function(id) if known[id] then return true end return keep.pk(id) end end
W.fireEvent("SPELLS_CHANGED")
SP:RecreateCooldownBar(); __sim.advance(0.3)
local btn = SP:GetCooldownButtonByCooldownType(7)
if not btn then skip("no weapon imbue on the Cooldown Bar here") end
local function weapon(e)
	cur = e
	W.fireEvent("WEAPON_ENCHANT_CHANGED")
	W.fireEvent("UNIT_INVENTORY_CHANGED", "player")
	__sim.advance(0.3)
	SP:UpdateCooldownButtons(); __sim.advance(0.2); SP:UpdateCooldownButtons(); __sim.advance(0.1)
end
local function gray() return btn.icon:IsDesaturated() and btn.darkOverlay:IsShown() end
local function above() return btn.spAbove ~= nil and btn.spAbove:IsShown() end

-- the menu: the imbue has it under Show (before Appearance), off to start; the shield doesn't
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local row = ns and ns.CustomRows and ns.CustomRows.cdbarIcons
local function find(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local items = row and row.def.menu({ key = 7, name = "Weapon Imbue" }) or {}
local line = find(items, NAME)
check("the imbue's menu has " .. NAME, line ~= nil)
local at, showAt, lookAt
for i, it in ipairs(items) do
	if it == line then at = i end
	if it.label and it.text == "Show" then showAt = i end
	if it.label and it.text == "Appearance" then lookAt = i end
end
check("it sits under Show", at and showAt and lookAt and at > showAt and at < lookAt)
check("the shield's menu doesn't", row and find(row.def.menu({ key = 1, name = "Shield" }), NAME) == nil)
check("off to start", SP:CdItemOpt(7, "oilCounts") == false and (not line or select(1, line.value()) == "Off"))

-- Flametongue assigned, no imbue picked since the last /reload
o.preferredImbue, SP.lastMainHandImbue = 2, nil
weapon({ ROCKBITER, 25 })
check("off, Rockbiter on (not the assigned one): gray, Rockbiter above, as before", gray() and above())
weapon({ OIL, 30 })
check("off, the oil alone: gray with Windfury above, as before", gray() and above())

-- on
local on = line and line.sub and find(line.sub(), "On")
if on then on.onClick() else SP:SetCdItemOpt(7, "oilCounts", true) end
check("picked: saved", SP:CdItemOpt(7, "oilCounts") == true)
weapon({ OIL, 30 })
check("on, the oil alone: lit", not btn.icon:IsDesaturated() and not btn.darkOverlay:IsShown())
check("on, the oil alone: nothing above (no Windfury)", not above())
check("on, the oil alone: the assigned imbue's icon", btn.icon:GetTexture() == SP.WeaponIcons[2])
weapon(nil)
check("on, nothing on the weapon: gray, as before", gray())
weapon({ ROCKBITER, 25 })
check("on, Rockbiter on: read as Rockbiter (gray, Rockbiter above), as before", gray() and above())
weapon({ TOTEM, 10 / 60 })
check("on, a 10-second enchant (a totem's, never an oil): gray with Windfury above, as before", gray() and above())

-- put back
SP:SetCdItemOpt(7, "oilCounts", nil)
if o.cdbarItem then o.cdbarItem[7] = keep.own end
if listRead then C_Item.GetWeaponEnchantInfo = realList else GetWeaponEnchantInfo = realGlobal end
SPCompat.KnowsSpellID = keep.know
if keep.pk then PlayerKnowsSpellByID = keep.pk end
o.preferredImbue, SP.lastMainHandImbue = keep.pref, keep.last
W.fireEvent("WEAPON_ENCHANT_CHANGED")
W.fireEvent("SPELLS_CHANGED")
o.showCooldownBar, o.cdbarShowImbues = keep.bar, keep.imb
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
