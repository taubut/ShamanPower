-- client: both
-- (3.0.9.26, Diex1000 on Discord 12-07: "Each wheel holds whatever the player puts in it: totems from one element or
-- mixed, and optionally spells or items too.") Your Spells and Your Items under All Your Totems on the Totem Wheel
-- page, dragged onto a wheel the same way. On the ring they look and work like totems: letting go over one casts the
-- spell / uses the item through the same secure button (in fights too); Set As Main Totem leaves them out. A slot's
-- saved key: "e:i" (a totem, as before), "s:<id>" (a spell), "i:<id>" (an item); read by its start, so a later part
-- (a rank) can follow.
local SP = ShamanPower
local WH = SP.Wheels
if not (WH and WH.AllSpells and WH.AllItems and WH.ParseKey and SP.TotemWheelRows) then skip("no Totem Wheel module here") end
SP:EnsureProfileTable("totemWheels")
SP:EnsureProfileTable("totemWheel")
local keepWheels, keepLook, keepAdded = SP.opt.totemWheels, SP.opt.totemWheel, SP.opt.totemWheelsAdded
SP.db.profile.totemWheels = {}
SP.db.profile.totemWheel = {}
SP.db.profile.totemWheelsAdded = nil

-- the bags and the trinket slots (the sim's are empty): a hearthstone, two potions, cloth (no use), one trinket on
local BAG = { 6948, 13444, 13446, 2589 }
local NAMES = { [6948] = "Hearthstone", [13444] = "Major Mana Potion", [13446] = "Major Healing Potion",
	[2589] = "Linen Cloth", [18820] = "Talisman of Ephemeral Power" }
local USE = { [6948] = true, [13444] = true, [13446] = true, [18820] = true }
local count = { [6948] = 1, [13444] = 5, [13446] = 3, [2589] = 20 }
local CI = C_Item or {}
local was = { n = C_Container.GetContainerNumSlots, id = C_Container.GetContainerItemID, spell = CI.GetItemSpell,
	name = CI.GetItemNameByID, icon = CI.GetItemIconByID, count = CI.GetItemCount, eq = CI.IsEquippedItem,
	inv = GetInventoryItemID, gSpell = rawget(_G, "GetItemSpell"), gCount = rawget(_G, "GetItemCount") }
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and #BAG or 0 end
C_Container.GetContainerItemID = function(bag, slot) return bag == 0 and BAG[slot] or nil end
CI.GetItemSpell = function(id) if USE[id] then return "Use", 1 end end
CI.GetItemNameByID = function(id) return NAMES[id] end
CI.GetItemIconByID = function() return 134400 end
CI.GetItemCount = function(id) return count[id] or 0 end
CI.IsEquippedItem = function(id) return id == 18820 end
GetInventoryItemID = function(_, slot) if slot == 13 then return 18820 end end
if was.gSpell then GetItemSpell = CI.GetItemSpell end
if was.gCount then GetItemCount = CI.GetItemCount end

-- the saved keys
local k, a, b = WH.ParseKey("2:3")
check("a totem key, as before", k == "totem" and a == 2 and b == 3)
k, a, b = WH.ParseKey("2:3:r2")
check("a totem key with more after it (a rank, later): still that totem", k == "totem" and a == 2 and b == 3)
k, a = WH.ParseKey("s:403")
check("a spell key", k == "spell" and a == 403)
k, a = WH.ParseKey("i:6948")
check("an item key", k == "item" and a == 6948)
check("anything else: nothing", WH.ParseKey("x") == nil)

-- Your Spells
local spells = WH.AllSpells()
check("Your Spells: some", #spells > 0)
local totemNames, dup, allKeys, bad = {}, false, {}, nil
for _, t in ipairs(WH.AllTotems()) do totemNames[t.name] = true end
for _, s in ipairs(spells) do
	if allKeys[s.key] then dup = true end
	allKeys[s.key] = true
	if totemNames[s.name] then bad = s.name end
	if not s.key:match("^s:%d+$") then bad = s.key end
end
check("no totems in it (they're All Your Totems)", bad == nil, bad)
check("each spell once", not dup)
-- a spell with ranks stands under its first rank
local ranked
for _, s in ipairs(spells) do
	local r = SPCompat.SpellRanks and SPCompat.SpellRanks(s.id)
	if r and #r > 1 then ranked = { s, r } break end
end
if ranked then
	checkEq("a spell with ranks: its first rank's key", ranked[1].key, "s:" .. ranked[2][1])
	checkEq("any rank gives the same key", WH.SpellKey(ranked[2][#ranked[2]]), "s:" .. ranked[2][1])
end
-- passives stay out
local keepPassive = rawget(_G, "IsPassiveSpell")
local keepBook = C_SpellBook.GetSpellBookItemInfo
if keepPassive then IsPassiveSpell = function() return true end end
C_SpellBook.GetSpellBookItemInfo = function(...)
	local info = keepBook(...)
	if info then info.isPassive = true end
	return info
end
checkEq("every spell passive: none listed", #WH.AllSpells(), 0)
if keepPassive then IsPassiveSpell = keepPassive end
C_SpellBook.GetSpellBookItemInfo = keepBook

-- (review S2) the General tab: your race's abilities only (Ready Reminders' racials, or "Racial" in the spellbook),
-- never Attack, a profession or a passive
do
	local GEN = {
		{ 20554, "Berserking", "Racial", false },   -- (in Ready Reminders' racials)
		{ 99991, "Made Up Racial", "Racial", false },   -- (only its subtext says so)
		{ 6603, "Attack", "", false },
		{ 3273, "First Aid", "Apprentice", false },
		{ 99992, "Made Up Racial Passive", "Racial Passive", true },
	}
	local OFF = 5000
	local keep = { info = rawget(_G, "GetSpellBookItemInfo"), name = rawget(_G, "GetSpellBookItemName"),
		tab = rawget(_G, "GetSpellTabInfo"), passive = rawget(_G, "IsPassiveSpell"),
		line = C_SpellBook.GetSpellBookSkillLineInfo, cinfo = C_SpellBook.GetSpellBookItemInfo }
	local function gen(slot) return GEN[slot - OFF] end
	C_SpellBook.GetSpellBookSkillLineInfo = function(i)
		if i == 1 then return { name = "General", itemIndexOffset = OFF, numSpellBookItems = #GEN } end
		return keep.line(i)
	end
	C_SpellBook.GetSpellBookItemInfo = function(slot, bank)
		local g = gen(slot)
		if g then return { spellID = g[1], name = g[2], subName = g[3], isPassive = g[4], itemType = 1, isOffSpec = false } end
		return keep.cinfo(slot, bank)
	end
	if keep.tab then
		GetSpellTabInfo = function(i) if i == 1 then return "General", 136243, OFF, #GEN end return keep.tab(i) end
		GetSpellBookItemInfo = function(slot, b) local g = gen(slot) if g then return "SPELL", g[1] end return keep.info(slot, b) end
		GetSpellBookItemName = function(slot, b) local g = gen(slot) if g then return g[2], g[3], g[1] end return keep.name(slot, b) end
		IsPassiveSpell = function(slot, b) local g = gen(slot) if g then return g[4] end return keep.passive and keep.passive(slot, b) end
	end
	local got = {}
	for _, s in ipairs(WH.AllSpells()) do got[s.name] = s.tab end
	checkEq("General: Berserking (a racial in Ready Reminders' list)", got["Berserking"], "General")
	checkEq("General: a spell the spellbook calls Racial", got["Made Up Racial"], "General")
	check("General: no Attack", got["Attack"] == nil)
	check("General: no profession (First Aid)", got["First Aid"] == nil)
	check("General: no racial passive", got["Made Up Racial Passive"] == nil)
	check("the shaman tabs still there", #WH.AllSpells() > 2)
	C_SpellBook.GetSpellBookSkillLineInfo, C_SpellBook.GetSpellBookItemInfo = keep.line, keep.cinfo
	if keep.tab then
		GetSpellTabInfo, GetSpellBookItemInfo, GetSpellBookItemName, IsPassiveSpell = keep.tab, keep.info, keep.name, keep.passive
	end
end

-- Your Items: your trinket first, then the bags; only things with a use
local items = WH.AllItems()
checkEq("Your Items: the trinket and three with a use", #items, 4)
check("the equipped trinket first", items[1] and items[1].id == 18820 and items[1].equipped)
local cloth = false
for _, it in ipairs(items) do if it.id == 2589 then cloth = true end end
check("cloth (no use) left out", not cloth)
check("an item's key", items[2] and items[2].key == "i:" .. items[2].id)

-- the page's rows
local rows = SP.TotemWheelRows
check("the page has Your Spells and Your Items", rows.spells ~= nil and rows.items ~= nil)
local page = SP.options.args.fluffy.args.totemwheel_page
check("their bands, under All Your Totems", page.args.spells_header and page.args.items_header
	and page.args.pool_header.order < page.args.spells_header.order
	and page.args.spells_header.order < page.args.items_header.order
	and page.args.items_header.order < page.args.look_header.order)
checkEq("Your Spells' band name", page.args.spells_header.name, "Your Spells")
checkEq("Your Items' band name", page.args.items_header.name, "Your Items")
local list = {}
rows.spells.def.list(list)
checkEq("Your Spells: every spell", #list, #spells)
list = {}
rows.items.def.list(list)
checkEq("Your Items: every item", #list, #items)
checkEq("Your Items: the trinket's line", rows.items.def.group(list[1]), "equipped")
checkEq("Your Items: a bag item's line", rows.items.def.group(list[2]), "bags")

-- onto a wheel with a totem: the totem, a spell, an item
local totem
for _, t in ipairs(WH.AllTotems()) do if SP:KnowsTotem(t.e, t.i) then totem = t break end end
if not totem then skip("no known totem here") end
local spell = spells[1]
local potion = "i:13444"
check("the totem on", WH.PlaceTotem(1, totem.key))
check("the spell on", WH.PlaceTotem(1, spell.key))
check("the potion on", WH.PlaceTotem(1, potion))
check("Your Spells' green line", rows.spells.def.mark({ tk = spell.key }) == true)
check("Your Items' green line", rows.items.def.mark({ tk = potion }) == true)
local menu = rows.spells.def.menu({ tk = spell.key, name = spell.name })
check("Put It On: Wheel 1 marked", menu[2] and menu[2].selected == true)
WH.Push()
local b = _G.ShamanPowerWheel1
checkEq("three slots", b:GetAttribute("sp-n"), 3)
checkEq("the spell: cast like a totem", b:GetAttribute("sp-type2"), "spell")
checkEq("by its name", b:GetAttribute("sp-spell2"), WH.slots[1][2].cast)
checkEq("the potion: used", b:GetAttribute("sp-type3"), "item")
checkEq("which item", b:GetAttribute("sp-item3"), "item:13444")
-- Set As Main Totem: the totem only
WH.Cfg(1).main = true
WH.Push()
checkEq("Set As Main Totem: the totem's macro", b:GetAttribute("sp-type1"), "macro")
checkEq("Set As Main Totem: the spell still a plain cast", b:GetAttribute("sp-type2"), "spell")
checkEq("Set As Main Totem: the potion still used", b:GetAttribute("sp-type3"), "item")
check("no macro for the spell or the potion", b:GetAttribute("sp-macro2") == nil and b:GetAttribute("sp-macro3") == nil)
-- Cast On Release off: letting go does nothing for them
WH.Cfg(1).cast = false
WH.Push()
check("Cast On Release off: the spell does nothing", b:GetAttribute("sp-type2") == nil)
check("Cast On Release off: the potion does nothing", b:GetAttribute("sp-type3") == nil)
WH.Cfg(1).cast, WH.Cfg(1).main = nil, nil
WH.Push()

-- the secure release over the potion (slot 3 of 3: down-left)
local attrs = {}
local mouse = { 0.5, 0.5 }
local ui = { GetMousePosition = function() return mouse[1], mouse[2] end }
local h = {
	GetAttribute = function(_, key) if attrs[key] ~= nil then return attrs[key] end return b:GetAttribute(key) end,
	SetAttribute = function(_, key, v) attrs[key] = v end,
	GetFrameRef = function(_, key) if key == "ui" then return ui end end,
}
attrs["sp-w"], attrs["sp-h"] = 1000, 600
local function press(down)
	local f = loadstring(WH.PRE)
	setfenv(f, { self = h, down = down, floor = math.floor, atan2 = function(y, x) return math.deg(math.atan2(y, x)) end })
	return pcall(f)
end
mouse[1], mouse[2] = 0.5, 0.5
press(true)
check("the press: no item yet", attrs.item == nil and attrs.type == nil)
mouse[1], mouse[2] = 0.4, 0.45
press(false)
checkEq("let go over the potion: slot 3", attrs["sp-picked"], 3)
checkEq("it uses an item", attrs.type, "item")
checkEq("the potion", attrs.item, "item:13444")
mouse[1], mouse[2] = 0.5, 0.5
press(true)
check("the next press clears it", attrs.item == nil)
mouse[1], mouse[2] = 0.62, 0.5
press(false)
check("over the spell: a cast, no item", attrs.type == "spell" and attrs.item == nil)
-- Set As Main Totem on and the spell picked: nothing lands on the totem bar
WH.Cfg(1).main = true
WH.Push()
local before = ShamanPower_Assignments[SP.player] and ShamanPower_Assignments[SP.player][totem.e]
b:SetAttribute("sp-picked", 3)
b:GetScript("PostClick")(b, "LeftButton", false)
check("let go over the potion: no main totem set", (ShamanPower_Assignments[SP.player] and ShamanPower_Assignments[SP.player][totem.e]) == before)
b:SetAttribute("sp-picked", nil)
WH.Cfg(1).main = nil
WH.Push()

-- the ring: the spell and the potion as totems are
WH.Open(1)
local shown = 0
for _, ic in ipairs(WH.ring.icons) do if ic:IsShown() then shown = shown + 1 end end
checkEq("the ring: three icons", shown, 3)
WH.Paint(WH.ring, 3)
checkEq("pointing at the potion: its name in the middle", WH.ring.name:GetText(), "Major Mana Potion")
WH.SetLook("cdOn", true)
local ok = pcall(WH.Cooldowns, WH.ring)
check("cooldown timers with a spell and an item on the ring: no error", ok)
WH.SetLook("cdOn", nil)
WH.Close()

-- (review S3) the potion's cooldown on the ring with Show Totem Cooldown Timers on, read as Ready Reminders reads an
-- item's: plain numbers drawn; a hidden value (WoW: Forever in a fight) never compared, the last one kept
do
	local SECRET = {}
	local cdNow = { GetTime() - 10, 120, 1 }
	local keepGet, keepCGet, keepSecret = rawget(_G, "GetItemCooldown"), C_Container.GetItemCooldown, rawget(_G, "issecretvalue")
	local function getCd(id) if id == 13444 then return cdNow[1], cdNow[2], cdNow[3] end return 0, 0, 1 end
	C_Container.GetItemCooldown = getCd
	if keepGet then GetItemCooldown = getCd end
	issecretvalue = function(v) return v == SECRET end
	WH.SetLook("cdOn", true)
	WH.Open(1)
	local ic = WH.ring.icons[3]
	WH.CooldownsFresh(WH.ring); WH.Cooldowns(WH.ring)
	check("the potion's cooldown drawn on the ring", ic.spCd == true)
	check("its time shown", ic.cooldownText and ic.cooldownText:IsShown())
	cdNow[1], cdNow[2] = SECRET, SECRET
	local ok = pcall(WH.Cooldowns, WH.ring)
	check("a hidden value: no error (never compared)", ok)
	check("a hidden value: the last cooldown still drawn", ic.spCd == true)
	cdNow[1], cdNow[2] = 0, 0
	WH.Cooldowns(WH.ring)
	check("no cooldown: nothing drawn", not ic.spCd)
	WH.SetLook("cdOn", false)
	WH.Cooldowns(WH.ring)
	check("timers off: nothing drawn", not ic.spCd)
	WH.Close()
	C_Container.GetItemCooldown = keepCGet
	if keepGet then GetItemCooldown = keepGet end
	issecretvalue = keepSecret
	WH.SetLook("cdOn", nil)
end

-- the potion used up: off the ring (its place kept on the page), back when you have it again
count[13444] = 0
check("Your Wheels: the potion dark (not in your bags)", not rows.wheels.def.learned({ tk = potion }))
local tip = rows.wheels.def.tooltip({ w = 1, tk = potion, name = "Major Mana Potion" })
check("its tooltip says so", tip:find("isn't in your bags", 1, true) ~= nil, tip)
__sim.W.fireEvent("BAG_UPDATE_DELAYED")
checkEq("the bags changed: two slots", b:GetAttribute("sp-n"), 2)
check("still on the wheel's page line", WH.HasTotem(1, potion))
count[13444] = 2
__sim.W.fireEvent("BAG_UPDATE_DELAYED")
checkEq("back again: three", b:GetAttribute("sp-n"), 3)
-- in a fight: it waits for the end
__sim.setCombat(true)
count[13444] = 0
__sim.W.fireEvent("BAG_UPDATE_DELAYED")
checkEq("in a fight: as it was", b:GetAttribute("sp-n"), 3)
__sim.setCombat(false)
__sim.advance(0.1)
checkEq("after the fight: pushed", b:GetAttribute("sp-n"), 2)
count[13444] = 5

-- dragged down onto Your Spells: off the wheel
local function posOf(key) for p, x in ipairs(WH.Cfg(1).totems) do if x == key then return p end end end
rows.wheels.def.dropOut({ w = 1, pos = posOf(spell.key), tk = spell.key }, rows.spells)
check("dragged down: the spell off Wheel 1", not WH.HasTotem(1, spell.key))
rows.wheels.def.dropOut({ w = 1, pos = posOf(potion), tk = potion }, rows.items)
check("dragged down: the potion off Wheel 1", not WH.HasTotem(1, potion))
check("the totem stays", WH.HasTotem(1, totem.key))

C_Container.GetContainerNumSlots, C_Container.GetContainerItemID = was.n, was.id
CI.GetItemSpell, CI.GetItemNameByID, CI.GetItemIconByID, CI.GetItemCount, CI.IsEquippedItem =
	was.spell, was.name, was.icon, was.count, was.eq
GetInventoryItemID = was.inv
if was.gSpell then GetItemSpell = was.gSpell end
if was.gCount then GetItemCount = was.gCount end
SP.db.profile.totemWheels = keepWheels
SP.db.profile.totemWheel = keepLook
SP.db.profile.totemWheelsAdded = keepAdded
WH.Changed()
finish()
