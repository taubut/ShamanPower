-- client: both
-- (3.0.9.22) Ready Reminders' Weapon Imbue with a weightstone or an oil on the weapon (a report 12-01: "If you have a
-- Weightstone applied to your weapon, and the imbue fades - it isn't showing"). Only a shaman imbue counts as on: a
-- stone or an oil alone is no imbue, so the reminder shows; a stone with the imbue is the imbue, hidden. An enchant
-- the game hides (a fight on WoW: Forever) counts as before.
local SP = ShamanPower
local W = __sim.W
if not (SP.EnchantIsImbue and SP.ReadyReminderSpells and SP.UpdateReadyReminders) then skip("no Ready Reminders here") end
local e
for _, x in ipairs(SP.ReadyReminderSpells) do if x.key == "imbue" then e = x end end
check("Weapon Imbue is in the catalog", e ~= nil and e.imbue == true)
if not e then finish() end

local STONE, OIL, ROCKBITER, WINDFURY = 1703, 2627, 29, 284   -- (Dense Weightstone, Wizard Oil: no imbues)
-- the helper
check("a Windfury enchant is an imbue", SP:EnchantIsImbue(true, WINDFURY))
check("Rockbiter's enchant is an imbue", SP:EnchantIsImbue(true, ROCKBITER))
check("a weightstone is no imbue", not SP:EnchantIsImbue(true, STONE))
check("an oil is no imbue", not SP:EnchantIsImbue(true, OIL))
check("nothing on the weapon is no imbue", not SP:EnchantIsImbue(false, nil))
check("an enchant with no ID counts, as before", SP:EnchantIsImbue(true, nil))

-- the weapon, as the game would answer: [hand] = { {enchantID, minutes}, ... } (WoW: Forever lists each enchant;
-- the Classic line's one read shows only one per weapon)
local hands = { main = nil, off = nil }
local listRead = SPCompat.FOREVER and Enum and Enum.WeaponSlot and C_Item and C_Item.GetWeaponEnchantInfo
local realList, realGlobal = C_Item and C_Item.GetWeaponEnchantInfo, GetWeaponEnchantInfo
if listRead then
	C_Item.GetWeaponEnchantInfo = function(slot)
		local h = (slot == Enum.WeaponSlot.MainHand and hands.main) or (slot == Enum.WeaponSlot.OffHand and hands.off) or nil
		local list = {}
		for _, x in ipairs(h or {}) do list[#list + 1] = { hasEnchant = true, enchantID = x[1], timeLeft = x[2] * 60000, charges = 0 } end
		if #list == 0 then list[1] = { hasEnchant = false, enchantID = 0 } end
		return list
	end
else
	GetWeaponEnchantInfo = function()
		local m, o = hands.main and hands.main[1], hands.off and hands.off[1]
		return m ~= nil, m and m[2] * 60000, 0, m and m[1], o ~= nil, o and o[2] * 60000, 0, o and o[1]
	end
end

-- an imbue known (the sim knows no spells)
local KN = SPCompat.KnowsSpellID
local imbueIDs = {}
for _, id in ipairs(e.ids) do imbueIDs[id] = true end
SPCompat.KnowsSpellID = function(id) if imbueIDs[id] then return true end return KN(id) end
W.fireEvent("SPELLS_CHANGED")
local keepOn = SP.ReadyReminderOn(e)
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("imbue", true)

local function weapon(main)
	hands.main = main
	W.fireEvent("WEAPON_ENCHANT_CHANGED")
	W.fireEvent("UNIT_INVENTORY_CHANGED", "player")
	__sim.advance(0.5)
	SP:UpdateReadyReminders()
	__sim.advance(0.1)
end

weapon({ { WINDFURY, 40 } })
local f = SP.readyReminderFrames and SP.readyReminderFrames.imbue
check("its reminder frame is made", f ~= nil)
if f then
	check("Windfury on: hidden", not f:IsShown())
	weapon(nil)
	check("nothing on the weapon: shown", f:IsShown())
	weapon({ { STONE, 30 } })
	check("a weightstone alone (the imbue faded): shown", f:IsShown())
	weapon({ { OIL, 30 } })
	check("an oil alone: shown", f:IsShown())
	if listRead then
		weapon({ { STONE, 30 }, { WINDFURY, 40 } })
		check("a weightstone with Windfury (WoW: Forever, both at once): hidden", not f:IsShown())
		weapon({ { WINDFURY, 40 }, { OIL, 30 } })
		check("Windfury with an oil after it: hidden", not f:IsShown())
	end
	weapon({ { ROCKBITER, 40 } })
	check("Rockbiter on again: hidden", not f:IsShown())
end

-- put everything back
SPCompat.KnowsSpellID = KN
if listRead then C_Item.GetWeaponEnchantInfo = realList else GetWeaponEnchantInfo = realGlobal end
W.fireEvent("WEAPON_ENCHANT_CHANGED")
SP:ReadyReminderSetSpell("imbue", keepOn)
W.fireEvent("SPELLS_CHANGED")
finish()
