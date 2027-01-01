-- client: both
-- (3.0.9.26, Hot Dork's report on Discord 12-19) The Cooldown Bar's shield and imbue buttons, like the totem bar's:
--   * their tooltip is the totem bar's: the spell's own tooltip (its description), then each click in the totem
--     bar's gray, then the pop-out line;
--   * Cooldown Bar > Clicks: Right-Click Removes Your Shield (both clients), Right-Click Removes Your Weapon Imbue (TBC
--     Anniversary only: WoW: Forever's way to take an imbue off doesn't see shaman imbues) and Flyouts Click Like the
--     Totem Flyouts (left-click only casts, right-click only puts it on the button). Each off to start: off, the
--     buttons' and flyouts' clicks are as before.
local SP = ShamanPower
local o = SP.opt
if not (SP.CreateShieldFlyout and SP.CreateWeaponImbueFlyout and SP.ShieldButtonTooltip) then skip("no Cooldown Bar flyouts here") end
__sim.advance(0.5)
local keep = { rs = o.cdbarRightClickRemovesShield, ri = o.cdbarRightClickRemovesImbue, lt = o.cdbarFlyoutsClickLikeTotems,
	frc = o.flyoutRequiresClick, other = o.cdbarShieldRightClickOther, swap = o.swapFlyoutClickButtons, pref = o.preferredImbue, tips = o.ShowTooltips,
	bar = o.showCooldownBar }
o.showCooldownBar, o.ShowTooltips = true, true
-- hover flyouts (the sim's snippet probe answers no, which means arrows)
SPCompat.snippetOverride = "on"
SP._blizzardArrows = false
local hover = not SP:FlyoutBoxMode()
SP:RecreateCooldownBar(); __sim.advance(0.3)
local sb, ib = SP.shieldButton, SP.weaponImbueButton
if not (sb and ib) then skip("no shield or imbue button in the sim") end

-- the settings rows, on the page's Clicks band, off to start
local page = SP.options.args.fluffy.args.cdbar_page
local args = page and page.args or {}
for _, k in ipairs({ "cdbar_remove_shield", "cdbar_remove_imbue", "cdbar_flyouts_like_totems" }) do
	check(k .. ": on the page", args[k] ~= nil)
	check(k .. ": off to start", args[k] and args[k].get({}) == false)
end
checkEq("the shield's row", args.cdbar_remove_shield and args.cdbar_remove_shield.name, "Right-Click Removes Your Shield")
checkEq("the imbue's row", args.cdbar_remove_imbue and args.cdbar_remove_imbue.name, "Right-Click Removes Your Weapon Imbue")
checkEq("the flyouts' row", args.cdbar_flyouts_like_totems and args.cdbar_flyouts_like_totems.name, "Flyouts Click Like the Totem Flyouts")
check("the imbue's row: TBC Anniversary only", (args.cdbar_remove_imbue and args.cdbar_remove_imbue.hidden()) == (SPCompat.FOREVER and true or false))
local function orderOf(k) return args[k] and args[k].order or -1 end
check("in the Clicks band, after Highlight On Mouseover", orderOf("cdbar_remove_shield") > orderOf("cdbar_mouseover_highlight")
	and orderOf("cdbar_flyouts_like_totems") > orderOf("cdbar_remove_shield")
	and orderOf("cdbar_flyouts_like_totems") < orderOf("cdbar_show_progress_bars"))

-- the tooltips: record what the tooltip is given
local rec
local real = { SetSpellByID = GameTooltip.SetSpellByID, AddLine = GameTooltip.AddLine, SetText = GameTooltip.SetText }
GameTooltip.SetSpellByID = function(self, id, ...) rec.spell = id return real.SetSpellByID(self, id, ...) end
GameTooltip.SetText = function(self, t, ...) rec.title = t return real.SetText(self, t, ...) end
GameTooltip.AddLine = function(self, t, r, g, b, ...)
	rec.lines[#rec.lines + 1] = { t = t, r = r }
	return real.AddLine(self, t, r, g, b, ...)
end
local function tip(btn)
	rec = { lines = {} }
	if btn == sb then SP:ShieldButtonTooltip(btn) else SP:ImbueButtonTooltip(btn) end
	GameTooltip:Hide()
	return rec
end
local function has(r, text)
	for _, l in ipairs(r.lines) do if type(l.t) == "string" and l.t:find(text, 1, true) then return l end end
end
local cur = SP:ShieldIndexOfName(sb:GetAttribute("spell1")) or SP:AssignedShieldIndex()
local curName = SPCompat.SpellName(SP.ShieldSpells[cur][1])
local r = tip(sb)
check("shield tooltip: the spell's own (its description)", r.spell ~= nil and r.title == nil, tostring(r.spell))
local castLine = has(r, " Cast " .. curName)
check("shield tooltip: the cast click", castLine ~= nil)
checkEq("shield tooltip: in the totem bar's gray", castLine and castLine.r, 0.7)
check("shield tooltip: what is up now, as before", has(r, "No shield active") or has(r, "Active: "))
if o.enableMiddleClickPopOut ~= false then check("shield tooltip: the pop-out line", has(r, ":|r Pop out") ~= nil) end
r = tip(ib)
check("imbue tooltip: the spell's own (its description)", r.spell ~= nil and r.title == nil, tostring(r.spell))
local ap = has(r, " Apply to Main Hand")
check("imbue tooltip: the cast click", ap ~= nil)
checkEq("imbue tooltip: in the totem bar's gray", ap and ap.r, 0.7)
check("imbue tooltip: each hand, as before", has(r, "Main Hand: ") ~= nil)

-- off: the clicks as before
local function flyBtn(fl, key, i) for _, b in ipairs(fl and fl.buttons or {}) do if b[key] == i then return b end end end
local twoShields = SP.shieldFlyout and SP:KnownShieldCount() >= 2
local removeMacro = SP:ShieldRemoveMacro() or ""
check("off: the shield's right-click doesn't remove", sb:GetAttribute("macrotext2") ~= removeMacro)
if twoShields then
	local fb = SP.shieldFlyout.buttons[1]
	check("off: the shield flyout's left-click puts it on the button", (fb:GetAttribute("macrotext1") or ""):find("/click SPFSS", 1, true) ~= nil)
end
local fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
if fi then
	check("off: the imbue flyout's right-click casts on the off hand", (fi:GetAttribute("macrotext2") or ""):find("/use 17", 1, true) ~= nil)
end
check("off: the imbue's right-click isn't a remove", ib:GetAttribute("type2") ~= "cancelaura")

-- Right-Click Removes Your Shield
args.cdbar_remove_shield.set({}, true); __sim.advance(0.3)
sb = SP.shieldButton
checkEq("remove shield: saved", o.cdbarRightClickRemovesShield, true)
checkEq("remove shield: the right-click is the remove", sb:GetAttribute("macrotext2"), removeMacro)
for _, d in ipairs(SP.ShieldSpells) do
	local n = SPCompat.SpellName(d[1])
	if n then check("remove shield: takes " .. n .. " off", removeMacro:find("/cancelaura " .. n, 1, true) ~= nil) end
end
checkEq("remove shield: the left-click still casts", sb:GetAttribute("spell1"), SPCompat.SpellName(SP.ShieldSpells[SP:AssignedShieldIndex()][1]))
check("remove shield: flipped only with Swap Left and Right Click", (sb.spClickFlipped and true or false) == SP:ClicksSwapped())
check("remove shield: the tooltip says so", has(tip(sb), " Remove your shield") ~= nil)
-- before Right-Click Casts Your Other Shield
o.cdbarShieldRightClickOther = true
SP:ApplyShieldButtonClicks()
checkEq("remove shield: takes the right-click before the other shield", sb:GetAttribute("macrotext2"), removeMacro)
check("remove shield: the flyout's picks don't write the other-shield macro", not sb.spShieldOther)
o.cdbarShieldRightClickOther = keep.other
SP:ApplyShieldButtonClicks()
-- Flyout Requires Right-Click: the flyout keeps the right-click, shift+right-click removes (as the totem bar's
-- Shift+Right-Click Pulls That Totem Back); with no shield flyout (one shield known) the right-click still removes
if hover and twoShields then
	o.flyoutRequiresClick = true
	SP:ApplyShieldButtonClicks()
	check("remove shield, flyout on right-click: the right-click is the flyout's", sb:GetAttribute("macrotext2") ~= removeMacro)
	checkEq("remove shield, flyout on right-click: shift+right-click removes", sb:GetAttribute("shift-macrotext2"), removeMacro)
	checkEq("remove shield, flyout on right-click: the flyout leaves the shifted click alone", sb:GetAttribute("shiftpullback"), true)
	local r2 = tip(sb)
	check("remove shield, flyout on right-click: the tooltip says shift+right-click", has(r2, "Shift+right-click:|r Remove your shield") ~= nil)
	check("remove shield, flyout on right-click: and the flyout's right-click", has(r2, "Right-click:|r Show flyout") ~= nil)
	local fl = SP.shieldFlyout
	SP.shieldFlyout = nil   -- (one shield known: no flyout)
	SP:ApplyShieldButtonClicks()
	checkEq("remove shield, flyout on right-click, no shield flyout: the right-click removes", sb:GetAttribute("macrotext2"), removeMacro)
	check("remove shield, no shield flyout: no shifted remove", sb:GetAttribute("shift-macrotext2") == nil and sb:GetAttribute("shiftpullback") == nil)
	SP.shieldFlyout = fl
	o.flyoutRequiresClick = keep.frc
	SP:ApplyShieldButtonClicks()
	check("remove shield, flyout back to hover: no shifted remove left", sb:GetAttribute("shift-macrotext2") == nil)
end
args.cdbar_remove_shield.set({}, false); __sim.advance(0.3)
sb = SP.shieldButton
check("remove shield off: as before", sb:GetAttribute("macrotext2") ~= removeMacro and o.cdbarRightClickRemovesShield ~= true
	and sb:GetAttribute("shift-macrotext2") == nil)

-- Right-Click Removes Your Weapon Imbue (TBC Anniversary only)
args.cdbar_remove_imbue.set({}, true); __sim.advance(0.3)
ib = SP.weaponImbueButton
if SPCompat.FOREVER then
	check("remove imbue: nothing on WoW: Forever", ib:GetAttribute("type2") ~= "cancelaura" and not SP:ImbueRemoveClickActive())
else
	checkEq("remove imbue: right-click removes", ib:GetAttribute("type2"), "cancelaura")
	checkEq("remove imbue: the main hand's", ib:GetAttribute("target-slot2"), 16)
	checkEq("remove imbue: shift+right-click", ib:GetAttribute("shift-type2"), "cancelaura")
	checkEq("remove imbue: the off hand's", ib:GetAttribute("shift-target-slot2"), 17)
	check("remove imbue: the left-click still casts", (ib:GetAttribute("macrotext1") or ""):find("/use 16", 1, true) ~= nil)
	check("remove imbue: the tooltip says so", has(tip(ib), " Remove your main hand's imbue") ~= nil)
	-- a pick puts the casts back on the button: the remove stays
	SP:AssignImbue("main", SP:DefaultImbueIndex())
	checkEq("remove imbue: kept after a pick", ib:GetAttribute("type2"), "cancelaura")
	-- Flyout Requires Right-Click with an imbue flyout: shift+right-click takes the main hand's off
	if hover and SP.weaponImbueFlyout then
		o.flyoutRequiresClick = true
		SP:UpdateCooldownBarFlyoutEnabled()
		check("remove imbue, flyout on right-click: the right-click is the flyout's", ib:GetAttribute("type2") == nil)
		checkEq("remove imbue, flyout on right-click: shift+right-click removes", ib:GetAttribute("shift-type2"), "cancelaura")
		checkEq("remove imbue, flyout on right-click: the main hand's", ib:GetAttribute("shift-target-slot2"), 16)
		checkEq("remove imbue, flyout on right-click: the flyout leaves the shifted click alone", ib:GetAttribute("shiftpullback"), true)
		check("remove imbue, flyout on right-click: the tooltip says so", has(tip(ib), "Shift+right-click:|r Remove your main hand's imbue") ~= nil)
		o.flyoutRequiresClick = keep.frc
		SP:UpdateCooldownBarFlyoutEnabled()
		checkEq("remove imbue, flyout back to hover: the right-click removes again", ib:GetAttribute("type2"), "cancelaura")
		check("remove imbue, flyout back to hover: no shiftpullback left", ib:GetAttribute("shiftpullback") == nil)
	end
end
args.cdbar_remove_imbue.set({}, false); __sim.advance(0.3)
ib = SP.weaponImbueButton
check("remove imbue off: as before", ib:GetAttribute("type2") == "macro" and ib:GetAttribute("target-slot2") == nil)

-- Flyouts Click Like the Totem Flyouts
args.cdbar_flyouts_like_totems.set({}, true); __sim.advance(0.3)
if twoShields and SP.shieldFlyout then
	local fb = SP.shieldFlyout.buttons[1]
	local m1 = fb:GetAttribute("macrotext1") or ""
	check("like totems: the shield's left-click only casts", m1:find("/cast " .. fb.spellName, 1, true) ~= nil
		and m1:find("SPFSS", 1, true) == nil, m1)
	check("like totems: the shield's right-click puts it on the button", (fb:GetAttribute("macrotext2") or ""):find("/click SPFSS", 1, true) ~= nil)
	check("like totems: no cast on the right-click", (fb:GetAttribute("macrotext2") or ""):find("/cast", 1, true) == nil)
end
fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
if fi then
	local idx = fi.imbueIndex
	local m1 = fi:GetAttribute("macrotext1") or ""
	check("like totems: the imbue's left-click casts on the main hand", m1:find(fi.spellName, 1, true) ~= nil and m1:find("/use 16", 1, true) ~= nil)
	if hover then check("like totems: the imbue's right-click casts nothing", fi:GetAttribute("type2") == nil) end
	-- a left-click picks nothing; a right-click picks it for the main hand
	o.preferredImbue = (idx == 1) and 2 or 1
	local before = o.preferredImbue
	for _, b in ipairs(SP.weaponImbueFlyout.buttons) do b:Show() end
	fi:Click("LeftButton", true); fi:Click("LeftButton", false)
	checkEq("like totems: left-click leaves the button's imbue", o.preferredImbue, before)
	fi = SP.weaponImbueFlyout and flyBtn(SP.weaponImbueFlyout, "imbueIndex", idx)
	if fi then
		for _, b in ipairs(SP.weaponImbueFlyout.buttons) do b:Show() end
		fi:Click("RightButton", true); fi:Click("RightButton", false)
		checkEq("like totems: right-click makes it the button's", o.preferredImbue, idx)
	end
	fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
	rec = { lines = {} }
	if fi then
		local enter = fi:GetScript("OnEnter")
		if enter then enter(fi) end
		check("like totems: the flyout's tooltip says so", has(rec, " Make it the button's imbue (no cast)") ~= nil)
		GameTooltip:Hide()
	end
end
-- arrows: the imbue's pick-only right-click closes the flyout, as a totem's pick does
SPCompat.snippetOverride = "off"
if SP:FlyoutBoxMode() then
	SP:RecreateCooldownBar(); __sim.advance(0.3)
	local bi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.box and SP.weaponImbueFlyout.buttons[1]
	if bi then
		checkEq("like totems, arrows: the imbue's right-click only closes", bi:GetAttribute("macrotext2"), "/click SPFCI\n/click SPFRI")
		check("like totems, arrows: the left-click casts", (bi:GetAttribute("macrotext1") or ""):find("/use 16", 1, true) ~= nil)
	end
end
SPCompat.snippetOverride = "on"
SP:RecreateCooldownBar(); __sim.advance(0.3)

-- TBC Anniversary, Swap Left and Right Click in Flyouts on: like the totem flyouts there, right-click casts and
-- left-click picks (the clicks traded by their attributes, as UpdateFlyoutClickBehavior trades a totem's)
if not SPCompat.FOREVER then
	o.swapFlyoutClickButtons = true
	SP:UpdateFlyoutClickBehavior(); __sim.advance(0.3)
	if twoShields and SP.shieldFlyout then
		local fb = SP.shieldFlyout.buttons[1]
		local m2, m1 = fb:GetAttribute("macrotext2") or "", fb:GetAttribute("macrotext1") or ""
		check("like totems, swapped: the shield's right-click only casts", m2:find("/cast " .. fb.spellName, 1, true) ~= nil
			and m2:find("SPFSS", 1, true) == nil, m2)
		check("like totems, swapped: the shield's left-click puts it on the button, no cast", m1:find("/click SPFSS", 1, true) ~= nil
			and m1:find("/cast", 1, true) == nil, m1)
		rec = { lines = {} }
		local onBtn = SP:ShieldIndexOfName(SP.shieldButton:GetAttribute("spell1"))
		for _, b in ipairs(SP.shieldFlyout.buttons) do if b.shieldIndex ~= onBtn then fb = b end end   -- (not the button's own)
		SP:ShieldFlyoutTooltipLines(fb)
		check("like totems, swapped: the shield flyout's tooltip labels the right-click the cast",
			has(rec, "Right-click:|r Cast it (the button keeps its shield)") ~= nil)
	end
	fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
	if fi then
		local idx = fi.imbueIndex
		check("like totems, swapped: the imbue's right-click casts on the main hand", (fi:GetAttribute("macrotext2") or ""):find("/use 16", 1, true) ~= nil)
		if hover then check("like totems, swapped: the imbue's left-click casts nothing", fi:GetAttribute("type1") == nil) end
		o.preferredImbue = (idx == 1) and 2 or 1
		local before = o.preferredImbue
		for _, b in ipairs(SP.weaponImbueFlyout.buttons) do b:Show() end
		fi:Click("RightButton", true); fi:Click("RightButton", false)
		checkEq("like totems, swapped: right-click leaves the button's imbue", o.preferredImbue, before)
		fi = flyBtn(SP.weaponImbueFlyout, "imbueIndex", idx)
		if fi then
			for _, b in ipairs(SP.weaponImbueFlyout.buttons) do b:Show() end
			fi:Click("LeftButton", true); fi:Click("LeftButton", false)
			checkEq("like totems, swapped: left-click makes it the button's", o.preferredImbue, idx)
		end
		fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
		rec = { lines = {} }
		if fi then
			fi:GetScript("OnEnter")(fi)
			check("like totems, swapped: the imbue flyout's tooltip labels the left-click the pick",
				has(rec, "Left-click:|r Make it the button's imbue (no cast)") ~= nil)
			GameTooltip:Hide()
		end
	end
	o.swapFlyoutClickButtons = false
	SP:UpdateFlyoutClickBehavior(); __sim.advance(0.3)
end

-- WoW: Forever, Swap Left and Right Click + Flyout Requires Right-Click: the imbue button's tooltip has one line for
-- the right-click (the flipped button casts on it, and the flyout opens on it), none for the left-click
if SPCompat.FOREVER and hover and SP.weaponImbueFlyout then
	o.swapFlyoutClickButtons, o.flyoutRequiresClick = true, true
	SP:ApplyClickSwap(); SP:UpdateCooldownBarFlyoutEnabled()
	local r3 = tip(SP.weaponImbueButton)
	local rights, lefts = 0, 0
	for _, l in ipairs(r3.lines) do
		if type(l.t) == "string" and l.t:find("Right-click:|r", 1, true) and not l.t:find("Shift", 1, true) then rights = rights + 1 end
		if type(l.t) == "string" and l.t:find("Left-click:|r", 1, true) then lefts = lefts + 1 end
	end
	checkEq("Swap + Flyout Requires Right-Click: one right-click line", rights, 1)
	checkEq("Swap + Flyout Requires Right-Click: no left-click line", lefts, 0)
	check("Swap + Flyout Requires Right-Click: it casts and shows the flyout", has(r3, "Right-click:|r Apply to Main Hand and show flyout") ~= nil)
	o.swapFlyoutClickButtons, o.flyoutRequiresClick = keep.swap, keep.frc
	SP:ApplyClickSwap(); SP:UpdateCooldownBarFlyoutEnabled()
end

args.cdbar_flyouts_like_totems.set({}, false); __sim.advance(0.3)
fi = SP.weaponImbueFlyout and SP.weaponImbueFlyout.buttons[1]
if fi then check("like totems off: the imbue's right-click casts on the off hand again", (fi:GetAttribute("macrotext2") or ""):find("/use 17", 1, true) ~= nil) end
if twoShields and SP.shieldFlyout then
	check("like totems off: the shield's left-click puts it on the button again", (SP.shieldFlyout.buttons[1]:GetAttribute("macrotext1") or ""):find("/click SPFSS", 1, true) ~= nil)
end

-- put back
GameTooltip.SetSpellByID, GameTooltip.AddLine, GameTooltip.SetText = real.SetSpellByID, real.AddLine, real.SetText
o.cdbarRightClickRemovesShield, o.cdbarRightClickRemovesImbue, o.cdbarFlyoutsClickLikeTotems = keep.rs, keep.ri, keep.lt
o.flyoutRequiresClick, o.cdbarShieldRightClickOther, o.preferredImbue, o.ShowTooltips = keep.frc, keep.other, keep.pref, keep.tips
o.showCooldownBar, o.swapFlyoutClickButtons = keep.bar, keep.swap
SP:RecreateCooldownBar(); __sim.advance(0.3)
finish()
