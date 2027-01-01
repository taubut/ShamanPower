-- client: both
-- (3.0.9.26, Hot Dork's report on Discord 12-19) The Cooldown Bar's shield and weapon imbue flyouts: a mouse click
-- acts on its release (the game's SecureActionButton_OnClick: a mouse press never acts), and the hover flyouts (and
-- the imbue's arrow box) closed on the press, so the release never reached the button: the shield flyout did nothing
-- (its pick and cast are the click's own macro), the imbue flyout picked (in Lua) and never cast, and the imbue
-- button's icon came at the bar's next pass. A click here is the client's: the press, then the release only while
-- the button is still on screen (the template's macro, then PostClick). An out-of-fight pick redraws the button's
-- icon at once.
local SP = ShamanPower
if not (SP.CreateShieldFlyout and SP.CreateWeaponImbueFlyout and SP.RebuildShieldFlyout) then skip("no Cooldown Bar flyouts here") end
__sim.advance(0.5)
-- hover flyouts (the sim's snippet probe answers no, which means arrows)
SPCompat.snippetOverride = "on"
SP._blizzardArrows = false
if SP:FlyoutBoxMode() then skip("no hover flyouts in the sim") end
SP:RebuildShieldFlyout()
SP:RebuildWeaponImbueFlyout()

local casts = {}
local function runMacro(text, flyout)
	for line in (text or ""):gmatch("[^\n]+") do
		local name = line:match("^/click (%S+)")
		local h = name and _G[name]
		if h and h:GetAttribute("type") == "attribute" then
			h:GetAttribute("attribute-frame"):SetAttribute(h:GetAttribute("attribute-name"), h:GetAttribute("attribute-value"))
		elseif name and name:match("^SPFU") then
			for _, b in ipairs(flyout.buttons) do b:Hide() end   -- (the re-sort closes the flyout)
		end
		local spell = line:match("^/cast (.+)")
		if spell then casts[#casts + 1] = spell end
	end
end
local function mouseClick(btn, mouse, flyout)
	btn:Click(mouse, true)
	if not btn:IsVisible() then return false end
	local n = (mouse == "LeftButton") and "1" or "2"
	if btn:GetAttribute("type" .. n) == "macro" then runMacro(btn:GetAttribute("macrotext" .. n), flyout) end
	btn:Click(mouse, false)
	return true
end
local function byIndex(fl, key, i)
	for _, b in ipairs(fl and fl.buttons or {}) do if b[key] == i then return b end end
end

-- the shield: left-click casts and puts it on the button, right-click only puts it there
local ran = false
if SP.shieldFlyout and SP:KnownShieldCount() >= 2 then
	ran = true
	SP:AssignShield(1)
	local fl = SP.shieldFlyout
	for _, b in ipairs(fl.buttons) do b:SetShown(b.shieldIndex ~= SP:AssignedShieldIndex()) end
	local ws = byIndex(fl, "shieldIndex", 2)
	check("shield: the press leaves the button there for its release", mouseClick(ws, "LeftButton", fl))
	checkEq("shield left-click: cast", casts[1], ws.spellName)
	checkEq("shield left-click: the button's shield", SP:AssignedShieldIndex(), 2)
	checkEq("shield left-click: the button casts it", SP.shieldButton:GetAttribute("spell1"), ws.spellName)
	checkEq("shield left-click: saved", SP.opt.preferredShield, 2)
	check("shield left-click: the flyout closed", not ws:IsShown())
	casts = {}
	fl = SP.shieldFlyout
	for _, b in ipairs(fl.buttons) do b:SetShown(b.shieldIndex ~= SP:AssignedShieldIndex()) end
	local ls = byIndex(fl, "shieldIndex", 1)
	mouseClick(ls, "RightButton", fl)
	checkEq("shield right-click: no cast", #casts, 0)
	checkEq("shield right-click: the button's shield", SP:AssignedShieldIndex(), 1)
	check("shield right-click: the flyout closed", not ls:IsShown())
end

-- the imbue: left-click casts on the main hand and makes it the main hand's, the button's icon at once
local fi = SP.weaponImbueFlyout
local ib = fi and fi.buttons[1]
if ib then
	ran = true
	casts = {}
	for _, b in ipairs(fi.buttons) do b:Show() end
	local idx = ib.imbueIndex
	check("imbue: the press leaves the button there for its release", mouseClick(ib, "LeftButton", fi))
	check("imbue left-click: cast on the main hand", casts[1] ~= nil and casts[1]:find(ib.spellName, 1, true) ~= nil, casts[1])
	checkEq("imbue left-click: the main hand's", SP.opt.preferredImbue, idx)
	checkEq("imbue left-click: the button's icon at once", SP.weaponImbueButton.icon:GetTexture(), SP.WeaponIcons[idx])
	check("imbue left-click: the flyout closed", not ib:IsShown())
	-- right-click: the off hand's cast (its macro runs on the release, as its tooltip says)
	fi = SP.weaponImbueFlyout
	ib = fi and fi.buttons[1]
	if ib then
		casts = {}
		for _, b in ipairs(fi.buttons) do b:Show() end
		check("imbue right-click: the press leaves the button there", mouseClick(ib, "RightButton", fi))
		check("imbue right-click: cast", casts[1] ~= nil and casts[1]:find(ib.spellName, 1, true) ~= nil, casts[1])
		check("imbue right-click: on the off hand", (ib:GetAttribute("macrotext2") or ""):find("/use 17", 1, true) ~= nil)
		check("imbue right-click: the flyout closed", not ib:IsShown())
	end
end

-- arrows (Blizzard-Style Flyout Arrows): the imbue flyout's box closed on the press too, the same lost release
SPCompat.snippetOverride = "off"
if SP:FlyoutBoxMode() then
	SP:RebuildWeaponImbueFlyout()
	fi = SP.weaponImbueFlyout
	ib = fi and fi.box and fi.buttons[1]
	if ib then
		ran = true
		casts = {}
		SP:FlyoutFallbackSetShown(fi.imbueButton, true)
		for _, b in ipairs(fi.buttons) do b:Show() end
		check("imbue arrows: the press leaves the button there for its release", mouseClick(ib, "LeftButton", fi))
		check("imbue arrows left-click: cast on the main hand", casts[1] ~= nil and casts[1]:find(ib.spellName, 1, true) ~= nil, casts[1])
		checkEq("imbue arrows left-click: the main hand's", SP.opt.preferredImbue, ib.imbueIndex)
		check("imbue arrows left-click: the flyout closed", not ib:IsVisible())
	end
end
if not ran then skip("no flyout with two choices in the sim") end
finish()
