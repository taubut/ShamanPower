-- client: forever
-- (3.0.9.24, the owner: "move the icon in the settings JUST LIKE HOW TOTEMIC RECALL works") WoW: Forever's Totemic Call
-- (Cooldown Bar item 11) with Bar = Totem Bar: its icon leaves the Cooldown Bar's Items row and sits on Totem Bar > Bar's
-- Buttons row after Drop All, or after Totemic Recall when that is there too, with its Cooldown Bar menu; the settings
-- search follows it; Compact keeps it on the Cooldown Bar page (the button stays on the Cooldown Bar there); Bar back =
-- back on the Cooldown Bar page.
local SP = ShamanPower
local BTN, CD = SP.TotemBarRows and SP.TotemBarRows.buttons, SP.CooldownBarRow
if not (BTN and CD and SP.CallOnTotemBarPage and SP.CdItemOpt and SP.CooldownTypeExists and SP:CooldownTypeExists(11)) then
	skip("no Totemic Call rows here")
end
local keepCall = SP.CdItemOwnOpt and SP:CdItemOwnOpt(11, "onTotemBar")
local keepRecall = SP.CdItemOwnOpt and SP:CdItemOwnOpt(2, "onTotemBar")
local keepOrder = SP.opt.cooldownBarOrder and { unpack(SP.opt.cooldownBarOrder) }
local keepShown = SP.opt.cdbarShowTotemicProjection

local function keys(row)
	local out = {}
	row.def.list(out)
	local k = {}
	for i, it in ipairs(out) do k[i] = it.key end
	return k
end
local function has(list, key) for i, k in ipairs(list) do if k == key then return i end end end
local function onTotemBar(t, v) SP:SetCdItemOpt(t, "onTotemBar", v); SP:RecreateCooldownBar(); __sim.advance(0.2) end
local function descOf(path)
	local n = SP.options
	for k in path:gmatch("[^.]+") do n = n and n.args and n.args[k] end
	local d = n and n.desc
	if type(d) == "function" then d = d() end
	return string.lower(d or "")
end
local function tbDescOf()
	local d = descOf("buttons.auto_button.tb_buttons")
	if d ~= "" then return d end
	for k, g in pairs(SP.options.args.buttons.args.auto_button.args) do
		if type(g) == "table" and g.args and g.args.tb_buttons then return descOf("buttons.auto_button." .. k .. ".tb_buttons") end
	end
	return ""
end
local function cdDesc() return descOf("fluffy.cdbar_page.cdbarIcons") end

-- on the Cooldown Bar (as it comes), Recall there too
onTotemBar(2, false)
onTotemBar(11, false)
check("on the Cooldown Bar: not on the Totem Bar page", not SP:CallOnTotemBarPage())
check("on the Cooldown Bar: in its Items row", has(keys(CD), 11) ~= nil)
check("on the Cooldown Bar: not in the Totem Bar's Buttons row", has(keys(BTN), "totemiccall") == nil)
check("search: the Cooldown Bar's Items row finds Totemic Call", cdDesc():find("totemic call", 1, true) ~= nil)

-- Bar: Totem Bar, Recall still on the Cooldown Bar: right after Drop All
onTotemBar(11, true)
local b = keys(BTN)
check("on the totem bar: in the Totem Bar's Buttons row", has(b, "totemiccall") ~= nil)
check("on the totem bar (Recall on the Cooldown Bar): right after Drop All", has(b, "totemiccall") == (has(b, "dropall") or -1) + 1)
check("on the totem bar: not in the Cooldown Bar's Items row", has(keys(CD), 11) == nil)
check("Totemic Recall stays in the Cooldown Bar's Items row", has(keys(CD), 2) ~= nil)
check("search: the Totem Bar page finds Totemic Call", tbDescOf():find("totemic call", 1, true) ~= nil)
check("search: the Cooldown Bar's Items row doesn't find Totemic Call", cdDesc() ~= "" and cdDesc():find("totemic call", 1, true) == nil)
check("search: the Cooldown Bar's Items row still finds Totemic Recall", cdDesc():find("totemic recall", 1, true) ~= nil)

-- Recall on the totem bar too: Call right after it
onTotemBar(2, true)
b = keys(BTN)
check("with Totemic Recall there too: right after Recall", has(b, "totemiccall") == (has(b, "recall") or -1) + 1)
check("with Totemic Recall there too: both off the Items row", has(keys(CD), 11) == nil and has(keys(CD), 2) == nil)

-- its menu, icon and click on the Totem Bar page: the Cooldown Bar page's own
local item = { key = "totemiccall", name = "Totemic Call" }
local menu = BTN.def.menu(item)
local bar
for _, m in ipairs(menu) do if m.text == "Bar" then bar = m end end
check("its menu from the Totem Bar page: the Cooldown Bar menu (Show, Bar, Keys ...)", #menu > 8 and bar ~= nil)
check("its icon: Totemic Call's", BTN.def.textures(item, {}) == 1)
local before = BTN.def.shown(item)
BTN.def.toggle(item)
check("a click on the Totem Bar page hides / shows it (the bar's own switch)", (SP.opt.cdbarShowTotemicProjection ~= false) ~= before)
BTN.def.toggle(item)

-- dragging on the Cooldown Bar while both are away: each keeps its saved place
local order = SP:GetCooldownBarOrder()
local recallAt, callAt = has(order, 2), has(order, 11)
local cdKeys = keys(CD)
if #cdKeys >= 3 then
	CD.def.move({ key = cdKeys[1] }, 3)
	__sim.advance(0.2)
	local after = SP:GetCooldownBarOrder()
	check("a drag on the Cooldown Bar page keeps Recall's and Call's places", has(after, 2) == recallAt and has(after, 11) == callAt,
		tostring(has(after, 2)) .. "/" .. tostring(recallAt) .. " " .. tostring(has(after, 11)) .. "/" .. tostring(callAt))
	check("the dragged item lands where it was dropped", keys(CD)[3] == cdKeys[1])
end

-- Compact: the button stays on the Cooldown Bar, so its icon does too
if SP.CompactActive then
	local realC = SP.CompactActive
	SP.CompactActive = function() return true end
	check("Compact: on the Cooldown Bar page", not SP:CallOnTotemBarPage() and has(keys(CD), 11) ~= nil)
	check("Compact: not on the Totem Bar page", has(keys(BTN), "totemiccall") == nil)
	SP.CompactActive = realC
end

-- Bar: Cooldown Bar from the Totem Bar page: the choice's own setter
local sub = bar and (type(bar.sub) == "function" and bar.sub() or bar.sub) or {}
local toCd
for _, o in ipairs(sub) do if o.text == "Cooldown Bar" then toCd = o end end
check("Bar has Cooldown Bar", toCd ~= nil)
if toCd and toCd.onClick then
	toCd.onClick()
	__sim.advance(0.5)
	check("Bar: Cooldown Bar: back on the Cooldown Bar page", not SP:CallOnTotemBarPage() and has(keys(CD), 11) ~= nil)
	check("Bar: Cooldown Bar: off the Totem Bar page", has(keys(BTN), "totemiccall") == nil)
end

-- put back
SP:SetCdItemOpt(11, "onTotemBar", keepCall)
SP:SetCdItemOpt(2, "onTotemBar", keepRecall)
SP.opt.cooldownBarOrder = keepOrder
SP.opt.cdbarShowTotemicProjection = keepShown
SP:RecreateCooldownBar()
finish()
