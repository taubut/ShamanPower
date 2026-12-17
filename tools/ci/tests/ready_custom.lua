-- client: both
-- (3.0.9.24, the owner's ask 12-09, A123-A125) Custom Reminders on Ready Reminders, WoW: Forever only: a spell's
-- cooldown, a buff on you or an item's cooldown, added by its ID with the page's +. Each one is an entry in the list
-- the built-in reminders are in (so it works as they do); an ID that won't do is refused with the reason; Remove
-- Custom Reminder takes it and its settings away; a profile's own list comes with it. On the page: a CUSTOM REMINDERS
-- section right under Spells (above the switches), always there with its own +, and the custom ones out of the Spells row in
-- Free and Grid. The sim's spell data has no Astral Recall, Insight or Clearcasting: added here as the game has them.
local SP = ShamanPower
local A, W = __sim.A, __sim.W
if not SPCompat.FOREVER then
	check("Anniversary: no Custom Reminders", SP.ReadyCustom == nil or not SP.ReadyCustom.Any())
	finish()
end
local C = SP.ReadyCustom
check("Forever: Custom Reminders loaded", C ~= nil)
SP:SetReadyRemindersEnabled(true)
A.spells[556] = { name = "Astral Recall", sub = "", icon = 136010, level = 1 }
A.known[556] = true
A.byName["astral recall"] = 556
A.spells[18820] = { name = "Insight", sub = "", icon = 135863, level = 1 }
A.byName["insight"] = 18820
A.spells[16246] = { name = "Clearcasting", sub = "", icon = 136170, level = 1 }
W.fireEvent("SPELLS_CHANGED")
local function customs()
	local out = {}
	for _, e in ipairs(SP.ReadyReminderSpells) do if e.custom then out[#out + 1] = e.key end end
	return table.concat(out, ",")
end
check("none to start", customs() == "" and not C.Any())
-- (the owner, 12-09) the section is always there, with its own +; the Spells row and Not On A Row keep theirs as before
local opts0 = SP.options and SP.options.args and SP.options.args.fluffy and SP.options.args.fluffy.args.readyreminders_section
if opts0 then check("the section is there with none yet", not opts0.args.yourCustom.hidden()) end
local rows = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns.CustomRows
if rows and rows.readyCustom then
	check("the section's row has its own +", rows.readyCustom.def.add and rows.readyCustom.def.add.name == "Add Custom Reminder"
		and rows.readyCustom.def.add.shown() == true)
	check("the Spells row's + is still Add a Row", rows.readyIcons.def.add and rows.readyIcons.def.add.name == "Add a Row")
	check("Not On A Row has no +", rows.readyUnplaced.def.add == nil)
end

-- the three types
local ok, why = C.Add("spell", "556")
check("Spell Cooldown: Astral Recall added", ok == true and why == nil)
ok = C.Add("buff", " 18820 ")
check("Buff On You: Insight added (spaces round the ID are fine)", ok == true)
ok = C.Add("item", "9449")
check("Item Cooldown: the Pummeler added", ok == true)
check("all three in the list, in the order added", customs() == "customspell556,custombuff18820,customitem9449")
check("Any: one there", C.Any())
local sv = ShamanPower_ReadyReminders
check("saved with the rest of Ready Reminders", type(sv.custom) == "table" and #sv.custom == 3)
local byKey = {}
for _, e in ipairs(SP.ReadyReminderSpells) do byKey[e.key] = e end
local spell, buff, item = byKey.customspell556, byKey.custombuff18820, byKey.customitem9449
check("each one shown when added", SP.ReadyReminderOn(spell) and SP.ReadyReminderOn(buff) and SP.ReadyReminderOn(item))
check("the spell: its name, usable, known", spell.name == "Astral Recall" and SP.ReadyReminderUsable(spell) and SP.ReadyReminderKnown(spell))
check("the buff: read as Clearcasting is (its buff)", buff.proc and buff.proc.buff == 18820 and buff.proc.map[18820] == true)
check("the buff: shows whenever it's on you (nothing to learn)", SP.ReadyReminderKnown(buff))
check("the item: never dark on the page", SP.ReadyReminderKnown(item) == true)
check("the item: its icon", SP:ReadyReminderIconTextures(item.key, {}) == 1)

-- IDs that won't do: the box stays open with the reason
ok, why = C.Add("spell", "8042")
check("a built-in reminder already: Earth Shock", ok == false and why == "Earth Shock is already a reminder above: click it to show it.")
ok, why = C.Add("buff", "16246")
check("a built-in buff already: Clearcasting", ok == false and why == "Clearcasting is already a reminder above: click it to show it.")
ok, why = C.Add("buff", "18820")
check("added already", ok == false and why == "You already have a reminder for Insight.")
ok, why = C.Add("spell", "abc")
check("no number: a name, and no spell you know by it", ok == false and why == "There's no spell you know by that name.")
check("nothing added by a refusal", #sv.custom == 3)

-- the item: on screen only while it's on you or in your bags; its cooldown the game's, the last one kept in a fight
local count, cd = 0, { 0, 0, 1 }
local realCount, realCd = C_Item.GetItemCount, C_Container and C_Container.GetItemCooldown
C_Item.GetItemCount = function(id) if id == 9449 then return count end return realCount(id) end
C_Container = C_Container or {}
C_Container.GetItemCooldown = function(id) if id == 9449 then return cd[1], cd[2], cd[3] end return 0, 0, 1 end
check("not in your bags: not on screen", not C.HasItem(item))
count = 1
check("in your bags: on screen", C.HasItem(item))
local now = GetTime()
cd = { now - 10, 180, 1 }
local s, d = C.ItemCooldown(item)
check("its cooldown: the game's", s == now - 10 and d == 180)
local secret = issecretvalue
issecretvalue = function(v) return v == cd[1] or v == cd[2] end
s, d = C.ItemCooldown(item)
check("a hidden value in a fight: the last one read", s == now - 10 and d == 180)
issecretvalue = secret

-- the page: the custom ones in their own section, right under Spells and above the switches
local opts = SP.options and SP.options.args and SP.options.args.fluffy and SP.options.args.fluffy.args.readyreminders_section
if opts then
	local a = opts.args
	check("the section's order: after Spells, before the switches", a.customHeader and a.customHeader.order > a.yourUnplaced.order
		and a.yourCustom.order < a.enabled.order)
	check("Enable Ready Reminders still first of the switches", a.enabled.order < a.countdownColors.order)
	check("the section is there (with some)", not a.yourCustom.hidden())
end

-- Remove Custom Reminder: gone, with its settings
SP:ReadyReminderSetIconOpt(item.key, "iconSize", 60)
C.Remove(item.key)
check("removed: out of the list and the saved list", customs() == "customspell556,custombuff18820" and #sv.custom == 2)
check("removed: its settings too", sv.spells[item.key] == nil and sv.icons[item.key] == nil)
C_Item.GetItemCount = realCount
C_Container.GetItemCooldown = realCd

-- a profile with its own list: the list follows it
local mine = ShamanPower_ReadyReminders
ShamanPower_ReadyReminders = { custom = { { t = "item", id = 9449, name = "Manual Crowd Pummeler" } }, spells = {} }
SP:UpdateReadyReminders()
check("another profile: its own Custom Reminders", customs() == "customitem9449")
ShamanPower_ReadyReminders = mine
SP:UpdateReadyReminders()
check("back again: yours", customs() == "customspell556,custombuff18820")
for _, k in ipairs({ "customspell556", "custombuff18820" }) do C.Remove(k) end
check("the last one removed: none left", not C.Any())
if opts0 then check("the section still there with none", not opts0.args.yourCustom.hidden()) end

-- (the owner, 12-09) Buff On You by its name, any time (Plainsrunning: the racial 1259918 is a passive; the buff it
-- keeps on you is 1299038, Forever's data); an exact ID as before
A.spells[1299038] = { name = "Plainsrunning", sub = "", icon = 236717, level = 1 }
ok, why = C.Add("buff", "1299038")
check("an exact ID: as before", ok == true and customs() == "custombuff1299038")
for _, e in ipairs(SP.ReadyReminderSpells) do byKey[e.key] = e end
check("an exact ID: not by name", byKey.custombuff1299038 and not byKey.custombuff1299038.byName)
C.Remove("custombuff1299038")
ok, why = C.Add("buff", "plainsrunning")
check("by name, the buff not on you: added anyway", ok == true and customs() == "custombuffnplainsrunning")
local rec = sv.custom[#sv.custom]
check("by name: saved as typed until the game spells it", rec.byName == true and rec.name == "plainsrunning" and rec.ids == nil)
for _, e in ipairs(SP.ReadyReminderSpells) do byKey[e.key] = e end
local pn = byKey.custombuffnplainsrunning
check("by name: on the page (usable, known, shown)", SP.ReadyReminderUsable(pn) and SP.ReadyReminderKnown(pn) and SP.ReadyReminderOn(pn))
check("by name: no ID yet, the question mark for now", next(pn.proc.map) == nil and SP:ReadyReminderIconTextures(pn.key, {}) == 1)
ok, why = C.Add("buff", "Plainsrunning")
check("by name: added already (any capitals)", ok == false and why == "You already have a reminder for plainsrunning.")
ok, why = C.Add("buff", "clearcasting")
check("by name: a built-in reminder's buff", ok == false and why == "Clearcasting is already a reminder above: click it to show it.")
-- in a fight before it was ever seen: nothing the game can draw, so off screen
local f = SP:CreateReadyReminderFrame(pn)
f:Show()
SP.ReadyProcs.Pass(f, true)
check("by name, never seen: off screen in a fight", not f:IsShown())
-- out of a fight with the buff on: the game's spelling and its ID are learned and kept
local realByName, realByIndex = C_UnitAuras.GetAuraDataBySpellName, C_UnitAuras.GetAuraDataByIndex
local PR = { name = "Plainsrunning", spellId = 1299038, icon = 236717 }
C_UnitAuras.GetAuraDataBySpellName = function(unit, name) if unit == "player" and name == "Plainsrunning" then return PR end end
C_UnitAuras.GetAuraDataByIndex = function(unit, i) if unit == "player" and i == 1 then return PR end end
__sim.advance(2.1)   -- (typed in other capitals: a look through your buffs, every 2 s at most)
local seen = C.SeenByName(pn)
check("by name: seen on you", seen == true)
check("by name: its ID learned", pn.proc.map[1299038] == true and pn.proc.buff == 1299038)
check("by name: the game's spelling", pn.byName == "Plainsrunning" and pn.name == "Plainsrunning")
check("by name: kept in the saved list", rec.name == "Plainsrunning" and type(rec.ids) == "table" and rec.ids[1] == 1299038)
C_UnitAuras.GetAuraDataBySpellName = function() return nil end
check("by name: gone from you", C.SeenByName(pn) == false)
C_UnitAuras.GetAuraDataBySpellName, C_UnitAuras.GetAuraDataByIndex = realByName, realByIndex
-- a reload: the learned ID comes back with it
local again = C.Build(rec)
check("by name, after a reload: its ID kept", again and again.byName == "Plainsrunning" and again.proc.map[1299038] == true)
C.Remove(pn.key)
check("by name: removed", customs() == "" and #sv.custom == 0)

-- (the owner, 12-09) a Spell Cooldown and an Item Cooldown by name too: the ID found, then added by it as before
ok, why = C.Add("spell", "astral recall")
check("a spell by its name: added by its ID", ok == true and customs() == "customspell556" and sv.custom[1].id == 556)
ok, why = C.Add("spell", "Astral Recall")
check("a spell by its name: added already", ok == false and why == "You already have a reminder for Astral Recall.")
ok, why = C.Add("spell", "earth shock")
check("a spell by its name: a built-in reminder", ok == false and why == "Earth Shock is already a reminder above: click it to show it.")
ok, why = C.Add("spell", "no such spell")
check("a spell by a name you don't know", ok == false and why == "There's no spell you know by that name.")
C.Remove("customspell556")
-- an item: looked for in your bags and what you wear
local realSlots, realAt = C_Container.GetContainerNumSlots, C_Container.GetContainerItemID
local realWorn, realName = GetInventoryItemID, C_Item.GetItemNameByID
C_Item.GetItemNameByID = function(id)
	if id == 9449 then return "Manual Crowd Pummeler" elseif id == 6948 then return "Hearthstone" end
	return realName(id)
end
C_Container.GetContainerNumSlots = function(bag) if bag == 1 then return 4 end return 0 end
C_Container.GetContainerItemID = function(bag, slot) if bag == 1 and slot == 3 then return 6948 end return nil end
ok, why = C.Add("item", "manual crowd pummeler")
check("an item by a name, not on you", ok == false and why == "There's no item by that name in your bags or on you.")
GetInventoryItemID = function(unit, slot) if unit == "player" and slot == 16 then return 9449 end return nil end
ok = C.Add("item", "manual crowd pummeler")
check("an item worn, by its name (any capitals)", ok == true and customs() == "customitem9449")
ok = C.Add("item", "HEARTHSTONE")
check("an item in your bags, by its name", ok == true and customs() == "customitem9449,customitem6948")
ok, why = C.Add("item", "Hearthstone")
check("an item by its name: added already", ok == false and why == "You already have a reminder for Hearthstone.")
C_Container.GetContainerNumSlots, C_Container.GetContainerItemID = realSlots, realAt
GetInventoryItemID, C_Item.GetItemNameByID = realWorn, realName
for _, k in ipairs({ "customitem9449", "customitem6948" }) do C.Remove(k) end
check("by name: none left", customs() == "" and #sv.custom == 0)
finish()
