-- client: forever
-- (3.0.9.21, the owner: "I guess we missed adding Riptide to the cooldown bar a long time ago. We have shamanistic
-- rage and lightning mastery but not riptide") Riptide on the Cooldown Bar, WoW: Forever: item 13 (12 is Earth
-- Shield's settings slot), its own switch in Cooldown Bar > Items, its own key (SHAMANPOWER_CD_RIPTIDE), its own
-- settings in its right-click menu. Off until it is turned on: an update puts nothing new on anyone's bar.
local SP = ShamanPower
local o = SP.opt
if not SPCompat.SpellExists(408521) then skip("no Riptide in this game's data") end
__sim.advance(0.3)

local entry
for _, s in ipairs(SP.TrackedCooldowns) do if s[1] == 408521 then entry = s end end
check("Riptide is a Cooldown Bar spell", entry ~= nil)
checkEq("item 13", entry and entry[5], 13)
checkEq("its switch", entry and entry[4], "cdbarShowRiptide")
checkEq("its name on the bar's lists", SP.CooldownTypeLabels[13], (GetSpellInfo(408521)))
checkEq("its key", SP.CooldownBarKeybinds.SHAMANPOWER_CD_RIPTIDE, 13)
check("its key named in the Key Bindings window", type(BINDING_NAME_SHAMANPOWER_CD_RIPTIDE) == "string"
	and BINDING_NAME_SHAMANPOWER_CD_RIPTIDE:find((GetSpellInfo(408521)), 1, true) ~= nil, tostring(BINDING_NAME_SHAMANPOWER_CD_RIPTIDE))

local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end
local keep = { show = o.cdbarShowRiptide, bar = o.showCooldownBar, order = o.cooldownBarOrder and { unpack(o.cooldownBarOrder) },
	off = o.keybindsWorkWhenOff, items = copy(o.cdbarItem), own12 = SP:CdItemOwnOpt(12, "runOutSecs") }
local RIPTIDE = (GetSpellInfo(408521))
o.showCooldownBar = true

-- off until it is turned on
checkEq("off to start (the defaults)", SP.db.defaults.profile.cdbarShowRiptide, false)
checkEq("a profile that never set it: off", keep.show, false)
o.cdbarShowRiptide = false
SP:RecreateCooldownBar()
check("off: no Riptide button", SP:GetCooldownButtonByCooldownType(13) == nil)
local row = SP.options.args.fluffy.args.cdbar_items_section.args.cdbar_show_riptide
check("its switch is on the Cooldown Bar page", row ~= nil and not row.hidden())
checkEq("the switch reads off", row and row.get({}), false)

-- in the order: 13 is an item, 12 never is
local order = SP:GetCooldownBarOrder()
local has12, has13 = false, false
for _, t in ipairs(order) do if t == 12 then has12 = true end if t == 13 then has13 = true end end
check("the bar's order has Riptide", has13)
check("and never Earth Shield's slot", not has12)
checkEq("the order list has a spot for it", SP:CooldownBarOrderChoices()[13], RIPTIDE)

-- on: a button that casts it
row.set({}, true)
local btn = SP:GetCooldownButtonByCooldownType(13)
check("on: a Riptide button", btn ~= nil)
checkEq("it casts Riptide", btn and btn:GetAttribute("spell1"), RIPTIDE)
checkEq("its spell", btn and btn.spellID, 408521)
if btn and btn.icon and btn.icon.GetTexture then
	check("its icon is Riptide's", btn.icon:GetTexture() ~= nil)
end

-- its key presses its button, also after the bar's order is turned around
local pointed = {}
local realKey, realOverride = GetBindingKey, SetOverrideBindingClick
GetBindingKey = function(action) if action == "SHAMANPOWER_CD_RIPTIDE" then return "SHIFT-9" end return nil end
SetOverrideBindingClick = function(_, _, key, name) pointed[key] = name end
SP:SetupKeybindings()
checkEq("its key presses its button", pointed["SHIFT-9"], btn and btn:GetName())
local rev = {}
for i = #order, 1, -1 do rev[#rev + 1] = order[i] end
o.cooldownBarOrder = rev
SP:RecreateCooldownBar()
wipe(pointed)
SP:SetupKeybindings()
local moved = SP:GetCooldownButtonByCooldownType(13)
checkEq("order turned around: its key still presses Riptide", pointed["SHIFT-9"], moved and moved:GetName())

-- Keybinds Still Work Even If Icon Is Turned Off: the key casts it with the icon off
o.cdbarShowRiptide = false
o.keybindsWorkWhenOff = true
SP:RecreateCooldownBar()
local standIn = SP:KeyOnlyButton(13)
checkEq("icon off: its key's stand-in casts Riptide", standIn and standIn:GetAttribute("spell1"), RIPTIDE)
GetBindingKey, SetOverrideBindingClick = realKey, realOverride

-- not learned: no button even with its switch on
o.cdbarShowRiptide = true
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if id == 408521 or id == 1239242 or id == 1239243 then return false end return KN(id) end
SP:RecreateCooldownBar()
check("not learned: no Riptide button", SP:GetCooldownButtonByCooldownType(13) == nil)
SPCompat.KnowsSpellID = KN

-- its own settings: a cooldown's (the right-click menu), and Copy To All reaches it, never Earth Shield's slot
check("its menu has a cooldown's settings", SP:CdItemApplies(13, "almostSecs") and SP:CdItemApplies(13, "cueReady")
	and SP:CdItemApplies(13, "timeOnIcon") and not SP:CdItemApplies(13, "chargeCount"))
SP:SetCdItemOpt(4, "almostSecs", 9)
SP:CopyCdItem(4, "all", "show")
checkEq("Copy To All: Riptide gets it", SP:CdItemOpt(13, "almostSecs"), 9)
checkEq("Copy To All: Earth Shield's slot untouched", SP:CdItemOwnOpt(12, "runOutSecs"), keep.own12)

-- Reset This Page (Cooldown Bar): every item back on the bar, Riptide back off (its start)
if SP.CooldownBarResetPage then
	local all = {}
	for k, v in pairs(o) do all[k] = copy(v) end
	o.cdbarShowRiptide, o.cdbarShowNS = true, false
	SP.CooldownBarResetPage(SP)
	checkEq("Reset This Page: Riptide back off", o.cdbarShowRiptide, false)
	check("Reset This Page: the other items back on", o.cdbarShowNS ~= false)
	for k in pairs(o) do if all[k] == nil then o[k] = nil end end
	for k, v in pairs(all) do o[k] = v end
else
	check("(Reset This Page is the settings addon's: not loaded here)", true)
end

-- back as it was
o.cdbarItem = keep.items
if SP.CdItemChanged then SP:CdItemChanged(nil) end
o.cdbarShowRiptide, o.showCooldownBar, o.cooldownBarOrder, o.keybindsWorkWhenOff = keep.show, keep.bar, keep.order, keep.off
SP:RecreateCooldownBar()
SP:SetupKeybindings()
finish()
