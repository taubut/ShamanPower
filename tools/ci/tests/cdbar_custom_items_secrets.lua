-- client: forever
-- regime: secrets
-- (3.0.9.26, Pui on Discord 12-28) Your own item and spell on the Cooldown Bar in a WoW: Forever fight, where the game
-- hands secret values: the item's cooldown, its count and the spell's cooldown read as secrets. The bar's pass runs
-- with no error, never compares a secret, keeps the item's last readable run, and doesn't gray the item for a count
-- it can't read.
local SP = ShamanPower
local o = SP.opt
if not (SP.CdbarCustomAdd and issecretvalue) then skip("no custom Cooldown Bar items or no secrets here") end
__sim.advance(0.5)
local keep = { bar = o.showCooldownBar, list = o.cdbarCustom, order = o.cooldownBarOrder, items = o.cdbarItem,
	know = SPCompat.KnowsSpellID, pk = rawget(_G, "PlayerKnowsSpellByID") }
o.showCooldownBar = true

local ITEM, SPELL = 33447, 8042
local fight, cdStart, cdDur = false, 0, 0
local stubs = {}
local function stub(tbl, key, fn)
	if tbl and tbl[key] then stubs[#stubs + 1] = { tbl, key, tbl[key] }; tbl[key] = fn end
end
local function cooldown(id)
	if id ~= ITEM then return 0, 0, 1 end
	if fight then return __sim.secret("start"), __sim.secret("duration"), __sim.secret("enable") end
	return cdStart, cdDur, 1
end
local function count(id)
	if fight then return __sim.secret("count") end
	if id == ITEM then return 2 end
	return 0
end
stub(_G, "GetItemCooldown", cooldown); stub(C_Container, "GetItemCooldown", cooldown)
stub(_G, "GetItemCount", count); stub(C_Item, "GetItemCount", count)
stub(C_Item, "GetItemNameByID", function(id) if id == ITEM then return "Super Healing Potion" end return nil end)
local realSpellCD = C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown = function(id)
	if fight and id == SPELL then
		return { startTime = __sim.secret("s"), duration = __sim.secret("d"), isEnabled = true, isActive = true, isOnGCD = false, modRate = 1 }
	end
	return realSpellCD(id)
end
SPCompat.KnowsSpellID = function(id) if id == SPELL then return true end return keep.know(id) end
if keep.pk then PlayerKnowsSpellByID = function(id) if id == SPELL then return true end return keep.pk(id) end end
if not SPCompat.SpellName(SPELL) then skip("no Earth Shock in this sim") end

o.cdbarCustom = nil
local ok1, ctItem = SP:CdbarCustomAdd("item", tostring(ITEM))
local ok2, ctSpell = SP:CdbarCustomAdd("spell", tostring(SPELL))
check("added an item and a spell", ok1 and ok2)
__sim.advance(0.3)
local function btnOf(ct) for _, b in ipairs(SP.cooldownButtons or {}) do if b.cooldownType == ct then return b end end end
local bi, bs = btnOf(ctItem), btnOf(ctSpell)
if not (bi and bs) then skip("no buttons for them in the sim") end

-- out of the fight: a readable run of the item's cooldown
cdStart, cdDur = GetTime() - 5, 120
SP:UpdateCooldownButtons(); __sim.advance(0.2)
check("before the fight: the item reads its run", (bi.spItemLast or {})[2] == 120)

-- the fight: every read secret
local errs = {}
local geh = geterrorhandler
geterrorhandler = function() return function(e) errs[#errs + 1] = tostring(e) end end
__sim.setCombat(true); __sim.advance(0.2)
fight = true
for _ = 1, 3 do
	local ok, err = pcall(SP.UpdateCooldownButtons, SP)
	if not ok then errs[#errs + 1] = tostring(err) end
	__sim.advance(0.25)
end
check("in the fight: the bar's pass hands nothing an error", #errs == 0, errs[1])
local s, d = SP:CdbarCustomItemCooldown(bi)
check("in the fight: the item keeps its last readable run", s == cdStart and d == cdDur)
check("in the fight: the run is plain numbers", not issecretvalue(s) and not issecretvalue(d))
check("in the fight: a hidden count doesn't gray the item", SP:CdbarCustomHasItem(ITEM) == true and not bi.icon:IsDesaturated())
local ok3, err3 = pcall(SP.RunOutCooldown, SP, bi, true, 30)
check("in the fight: Running Out reads the item with no error", ok3, tostring(err3))

-- after it
fight = false
__sim.setCombat(false); __sim.advance(0.5)
geterrorhandler = geh
SP:UpdateCooldownButtons(); __sim.advance(0.2)
check("after the fight: the item reads the game again", (bi.spItemLast or {})[1] == cdStart)

-- put back
for i = #stubs, 1, -1 do local st = stubs[i]; st[1][st[2]] = st[3] end
C_Spell.GetSpellCooldown = realSpellCD
SPCompat.KnowsSpellID = keep.know
if keep.pk then PlayerKnowsSpellByID = keep.pk end
o.cdbarCustom, o.cooldownBarOrder, o.cdbarItem, o.showCooldownBar = keep.list, keep.order, keep.items, keep.bar
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
