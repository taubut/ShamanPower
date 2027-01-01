-- client: both
-- (3.0.9.26, Pui on Discord 12-28: "add items to cooldown bar, like serenity field or second wind") The Cooldown Bar's
-- Items row has a + (as Ready Reminders' Custom Reminders): your own item or spell by name or ID. Each is a real item
-- of the bar: its own icon, its cooldown, a click that uses the item (by its ID) or casts the spell (by its name),
-- written out of a fight like every item's; it moves, hides and has its menu, with Remove From the Cooldown Bar.
-- None to start: nothing changes for anyone.
local SP = ShamanPower
local o = SP.opt
if not (SP.CdbarCustomAdd and SP.CooldownBarRow) then skip("no custom Cooldown Bar items here") end
__sim.advance(0.5)
local keep = { bar = o.showCooldownBar, list = o.cdbarCustom, order = o.cooldownBarOrder, items = o.cdbarItem,
	know = SPCompat.KnowsSpellID, pk = rawget(_G, "PlayerKnowsSpellByID"), exists = SPCompat.SpellExists }
o.showCooldownBar = true

-- the game's answers for one item (ITEM) and one spell (SPELL), the rest as the sim has them
local ITEM, SPELL, NOITEM = 33447, 8042, 999999   -- (a potion's ID; Earth Shock)
local have, cdStart, cdDur, cdSecret = 1, 0, 0, false
local stubs = {}
local function stub(tbl, key, fn)
	if tbl and tbl[key] then stubs[#stubs + 1] = { tbl, key, tbl[key] }; tbl[key] = fn end
end
local function instant(id) if id == NOITEM then return nil end return id, "", "", "", 4321, 0, 0 end
local function count(id) if id == ITEM then return have end return 0 end
local function cooldown(id)
	if id ~= ITEM then return 0, 0, 1 end
	if cdSecret then return nil end   -- (as a hidden value would: nothing readable)
	return cdStart, cdDur, 1
end
local function itemName(id) if id == ITEM then return "Super Healing Potion" end return nil end
stub(_G, "GetItemInfoInstant", instant); stub(C_Item, "GetItemInfoInstant", instant)
stub(_G, "GetItemCount", count); stub(C_Item, "GetItemCount", count)
stub(_G, "GetItemCooldown", cooldown); stub(C_Container, "GetItemCooldown", cooldown)
stub(C_Item, "GetItemNameByID", itemName)
stub(C_Item, "GetItemIconByID", function(id) if id == ITEM then return 4321 end return 134400 end)
SPCompat.KnowsSpellID = function(id) if id == SPELL then return true end return keep.know(id) end
if keep.pk then PlayerKnowsSpellByID = function(id) if id == SPELL then return true end return keep.pk(id) end end
local spellName = SPCompat.SpellName(SPELL)
if not spellName then skip("no Earth Shock in this sim") end

-- none to start
o.cdbarCustom = nil
SP:RecreateCooldownBar(); __sim.advance(0.3)
local function customInOrder()
	for _, t in ipairs(SP:GetCooldownBarOrder()) do if t >= SP.CDBAR_CUSTOM_FIRST then return true end end
	return false
end
check("none to start: nothing of your own on the bar", not customInOrder())
local row = SP.CooldownBarRow
check("the Items row has the +", row.def.add ~= nil and row.def.add.shown() == true)
checkEq("the + is named", row.def.add and row.def.add.name, "Add an Item or Spell")
local function btnOf(ct)
	for _, b in ipairs(SP.cooldownButtons or {}) do if b.cooldownType == ct then return b end end
end

-- what won't do: the box says why
local ok, why = SP:CdbarCustomAdd("item", "Nothing By This Name")
check("an unknown item name: refused", ok == false and type(why) == "string" and why:find("no item by that name", 1, true) ~= nil, why)
ok, why = SP:CdbarCustomAdd("item", tostring(NOITEM))
check("an unknown item ID: refused", ok == false and why == "There's no item with that ID.", why)
ok, why = SP:CdbarCustomAdd("spell", "Nothing By This Name")
check("an unknown spell name: refused", ok == false and type(why) == "string" and why:find("no spell you know", 1, true) ~= nil, why)
ok, why = SP:CdbarCustomAdd("spell", "")
check("nothing typed: refused", ok == false and why ~= nil)
ok, why = SP:CdbarCustomAdd("spell", "324")
check("one of the bar's own (Lightning Shield): refused", ok == false and type(why) == "string" and why:find("one of the Cooldown Bar's own", 1, true) ~= nil, why)
check("nothing saved for what was refused", o.cdbarCustom == nil)

-- an item by its ID
local ctItem
ok, ctItem = SP:CdbarCustomAdd("item", " " .. ITEM .. " ")
check("an item by ID: added", ok == true and type(ctItem) == "number" and ctItem >= SP.CDBAR_CUSTOM_FIRST)
__sim.advance(0.3)
local bi = btnOf(ctItem)
check("the item: a button on the bar", bi ~= nil)
if bi then
	checkEq("the item: used by its ID", bi:GetAttribute("macrotext1"), "/use item:" .. ITEM)
	checkEq("the item: a macro click", bi:GetAttribute("type1"), "macro")
	checkEq("the item: its own icon", bi.icon:GetTexture(), 4321)
	check("the item: in the bar's order", customInOrder())
	-- its cooldown
	cdStart, cdDur = GetTime() - 10, 60
	SP:UpdateCooldownButtons(); __sim.advance(0.2)
	local s, d = SP:CdbarCustomItemCooldown(bi)
	check("the item's cooldown: the game's", s == cdStart and d == cdDur)
	cdSecret = true
	s, d = SP:CdbarCustomItemCooldown(bi)
	check("the item's cooldown, hidden by the game: the last it said", s == cdStart and d == cdDur)
	cdSecret, cdStart, cdDur = false, 0, 0
	-- none left: grayed, still there
	have = 0
	SP:UpdateCooldownButtons(); __sim.advance(0.2)
	check("none in your bags: grayed", bi.icon:IsDesaturated())
	have = 1
	SP:UpdateCooldownButtons(); __sim.advance(0.2)
	check("one in your bags: in color", not bi.icon:IsDesaturated())
end
ok, why = SP:CdbarCustomAdd("item", tostring(ITEM))
check("the same item again: refused", ok == false and why ~= nil)

-- a spell by its name
local ctSpell
ok, ctSpell = SP:CdbarCustomAdd("spell", spellName)
check("a spell by name: added", ok == true and ctSpell ~= ctItem, tostring(ctSpell))
__sim.advance(0.3)
local bs = btnOf(ctSpell)
check("the spell: a button on the bar", bs ~= nil)
if bs then
	checkEq("the spell: cast by its name", bs:GetAttribute("spell1"), spellName)
	checkEq("the spell: a spell click", bs:GetAttribute("type1"), "spell")
end

-- the row: both there, by their names; the menu has Remove; Hide hides it
local list = {}
row.def.list(list)
local names = {}
for _, it in ipairs(list) do names[it.key] = it.name end
checkEq("the row: the item by its name", names[ctItem], "Super Healing Potion")
checkEq("the row: the spell by its name", names[ctSpell], spellName)
check("the row: the item learned (in your bags)", row.def.learned({ key = ctItem }) == true)
local function find(items, text) for _, it in ipairs(items or {}) do if it.text == text and not it.label then return it end end end
local menu = row.def.menu({ key = ctItem, name = names[ctItem] })
check("its menu: Remove From the Cooldown Bar", find(menu, "Remove From the Cooldown Bar") ~= nil)
check("its menu: Hide This Icon", find(menu, "Hide This Icon") ~= nil)
check("a built-in item's menu: no Remove", find(row.def.menu({ key = 3, name = "Reincarnation" }), "Remove From the Cooldown Bar") == nil)
row.def.toggle({ key = ctItem }); __sim.advance(0.3)
check("hidden: saved", SP:CdbarCustomOf(ctItem).hidden == true)
bi = btnOf(ctItem)
check("hidden: off the bar", bi == nil or bi.isHiddenInOptions == true)
row.def.toggle({ key = ctItem }); __sim.advance(0.3)
check("shown again", not SP:CdbarCustomOf(ctItem).hidden)
-- moved: first on the bar
row.def.move({ key = ctSpell }, 1); __sim.advance(0.3)
checkEq("moved: first in the order", SP:GetCooldownBarOrder()[1], ctSpell)
-- its own setting (a cooldown's: Show When Almost Ready)
SP:SetCdItemOpt(ctItem, "runOutOnly", true)
check("its own settings: as a cooldown's", SP:CdItemApplies(ctItem, "runOutOnly") and SP:CdItemOpt(ctItem, "runOutOnly") == true)

-- Reset This Page: yours are left exactly as they are, as Ready Reminders' reset leaves Custom Reminders
SP:CdbarCustomSetShown(ctSpell, false)
SP.CooldownBarResetPage(SP); __sim.advance(0.3)
check("reset: yours stay", SP:CdbarCustomOf(ctItem) ~= nil and SP:CdbarCustomOf(ctSpell) ~= nil)
check("reset: a hidden one stays hidden", SP:CdbarCustomOf(ctSpell).hidden == true)
check("reset: their own values stay", SP:CdItemOpt(ctItem, "runOutOnly") == true)
SP:CdbarCustomSetShown(ctSpell, true)

-- remove
SP:SetCdItemOpt(ctItem, "runOutOnly", true)
o.cooldownBarOrder = SP:GetCooldownBarOrder()
SP:CdbarCustomRemove(ctItem); __sim.advance(0.3)
check("removed: gone from the list", SP:CdbarCustomOf(ctItem) == nil)
check("removed: its button gone", btnOf(ctItem) == nil)
check("removed: its settings gone", not (o.cdbarItem and o.cdbarItem[ctItem]))
local inOrder = false
for _, t in ipairs(o.cooldownBarOrder or {}) do if t == ctItem then inOrder = true end end
check("removed: its place gone", not inOrder)
SP:CdbarCustomRemove(ctSpell); __sim.advance(0.3)
check("both removed: nothing left saved", o.cdbarCustom == nil)

-- put back
for i = #stubs, 1, -1 do local s = stubs[i]; s[1][s[2]] = s[3] end
SPCompat.KnowsSpellID = keep.know
if keep.pk then PlayerKnowsSpellByID = keep.pk end
o.cdbarCustom, o.cooldownBarOrder, o.cdbarItem, o.showCooldownBar = keep.list, keep.order, keep.items, keep.bar
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
