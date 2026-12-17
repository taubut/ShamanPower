-- client: both
-- (3.0.9.24, a CurseForge ask: "can grounding totem be added as an option in the cooldown bar"; the owner: "it will be
-- added in an upcoming update") Grounding Totem on the Cooldown Bar, both games: item 14, its own switch in Cooldown
-- Bar > Items, its own key (SHAMANPOWER_CD_GROUNDING), a cooldown's settings in its right-click menu. Off until it is
-- turned on: an update puts nothing new on anyone's bar.
local SP = ShamanPower
local o = SP.opt
if not SPCompat.SpellExists(8177) then skip("no Grounding Totem in this game's data") end
__sim.advance(0.3)

local entry
for _, s in ipairs(SP.TrackedCooldowns) do if s[1] == 8177 then entry = s end end
check("Grounding Totem is a Cooldown Bar spell", entry ~= nil)
checkEq("item 14", entry and entry[5], 14)
checkEq("its switch", entry and entry[4], "cdbarShowGrounding")
checkEq("its name on the bar's lists", SP.CooldownTypeLabels[14], (GetSpellInfo(8177)))
checkEq("its key", SP.CooldownBarKeybinds.SHAMANPOWER_CD_GROUNDING, 14)
check("its key named in the Key Bindings window", type(BINDING_NAME_SHAMANPOWER_CD_GROUNDING) == "string"
	and BINDING_NAME_SHAMANPOWER_CD_GROUNDING:find((GetSpellInfo(8177)), 1, true) ~= nil, tostring(BINDING_NAME_SHAMANPOWER_CD_GROUNDING))

local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end
local keep = { show = o.cdbarShowGrounding, bar = o.showCooldownBar, order = o.cooldownBarOrder and { unpack(o.cooldownBarOrder) },
	items = copy(o.cdbarItem) }
local GROUNDING = (GetSpellInfo(8177))
o.showCooldownBar = true

-- off until it is turned on
checkEq("off to start (the defaults)", SP.db.defaults.profile.cdbarShowGrounding, false)
o.cdbarShowGrounding = false
SP:RecreateCooldownBar()
check("off: no Grounding button", SP:GetCooldownButtonByCooldownType(14) == nil)
local row = SP.options.args.fluffy.args.cdbar_items_section.args.cdbar_show_grounding
check("its switch is on the Cooldown Bar page", row ~= nil and not row.hidden())
checkEq("the switch reads off", row and row.get({}), false)

-- in the order, with a spot in the order list
local order = SP:GetCooldownBarOrder()
local has14 = false
for _, t in ipairs(order) do if t == 14 then has14 = true end end
check("the bar's order has Grounding", has14)
checkEq("the order list has a spot for it", SP:CooldownBarOrderChoices()[14], GROUNDING)
local orderSection = SP.options.args.fluffy.args.cdbar_order_section
check("the order page has a position for every item", orderSection and orderSection.args["cooldown_bar_order_" .. #order] ~= nil,
	tostring(#order))

-- on: a button that drops it
row.set({}, true)
local btn = SP:GetCooldownButtonByCooldownType(14)
check("on: a Grounding button", btn ~= nil)
checkEq("it casts Grounding Totem", btn and btn:GetAttribute("spell1"), GROUNDING)
checkEq("its spell", btn and btn.spellID, 8177)

-- its key presses its button
local pointed = {}
local realKey, realOverride = GetBindingKey, SetOverrideBindingClick
GetBindingKey = function(action) if action == "SHAMANPOWER_CD_GROUNDING" then return "SHIFT-7" end return nil end
SetOverrideBindingClick = function(_, _, key, name) pointed[key] = name end
SP:SetupKeybindings()
checkEq("its key presses its button", pointed["SHIFT-7"], btn and btn:GetName())
GetBindingKey, SetOverrideBindingClick = realKey, realOverride

-- its own settings are a cooldown's
check("its menu has a cooldown's settings", SP:CdItemApplies(14, "almostSecs") and SP:CdItemApplies(14, "cueReady")
	and SP:CdItemApplies(14, "timeOnIcon") and not SP:CdItemApplies(14, "chargeCount"))
SP:SetCdItemOpt(4, "almostSecs", 9)
SP:CopyCdItem(4, "all", "show")
checkEq("Copy To All: Grounding gets it", SP:CdItemOpt(14, "almostSecs"), 9)

-- Reset This Page (Cooldown Bar): Grounding back off (its start)
if SP.CooldownBarResetPage then
	local all = {}
	for k, v in pairs(o) do all[k] = copy(v) end
	o.cdbarShowGrounding = true
	SP.CooldownBarResetPage(SP)
	checkEq("Reset This Page: Grounding back off", o.cdbarShowGrounding, false)
	for k in pairs(o) do if all[k] == nil then o[k] = nil end end
	for k, v in pairs(all) do o[k] = v end
end

-- back as it was
o.cdbarItem = keep.items
if SP.CdItemChanged then SP:CdItemChanged(nil) end
o.cdbarShowGrounding, o.showCooldownBar, o.cooldownBarOrder = keep.show, keep.bar, keep.order
SP:RecreateCooldownBar()
SP:SetupKeybindings()
finish()
