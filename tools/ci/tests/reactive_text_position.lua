-- client: both
-- (3.0.9.26, fogell on Discord suggestions 12-27: "if there was a way we could move that text to be contained within the
-- reactive totem icon, that would be sick"; A146, the owner: all three) Reactive Totems: Text Position, each alert's
-- own (its menu > Appearance, right under Totem Name): Below the Icon (today's layout, the start), Inside the Icon (both
-- lines on the icon, centered, outlined, wrapped to it, 11 and 10 at Text Size 14, following Text Size), Above the Icon
-- (the same two lines over it). Copy Appearance To All Alerts carries it; Reset This Alert clears it.
local SP = ShamanPower
local sv = ShamanPower_ReactiveTotems
if not (sv and SP.ReactiveTextLayout and SP.SetReactiveOpt) then skip("no Reactive Totems here") end
local keepOwn, keepSize = sv.alertOwn, sv.fontSize
sv.alertOwn = nil

local f = SP.reactiveFrames.poison or SP:CreateReactiveTotemFrame("poison")
local d, n = f.debuffText, f.totemText
local function pt(fs)
	local p, rel, rp, x, y = fs:GetPoint(1)
	return p, rel, rp, x, y
end
local function anchored(fs, p, rel, rp)
	local a, b, c = pt(fs)
	return a == p and b == rel and c == rp
end
local function size(fs) local _, s = fs:GetFont() return s and math.floor(s + 0.5) end
local function flags(fs) local _, _, fl = fs:GetFont() return fl or "" end

-- the menu: right under Totem Name, three choices
local ns = __sim.A.addons["shamanpower_config"] and __sim.A.addons["shamanpower_config"].ns
local Row = ns and ns.ReactiveTotemsRow
local function lookRows(id)
	if not (Row and Row.def and Row.def.menu and Row.def.list) then return {} end
	local items, item = {}, nil
	Row.def.list(items)
	for _, x in ipairs(items) do if x.key == id then item = x end end
	if not item then return {} end
	for _, it in ipairs(Row.def.menu(item)) do
		if it.text == "Appearance" and it.sub then return it.sub() end
	end
	return {}
end
local rows = lookRows("poison")
local at, nameAt, tp
for i, it in ipairs(rows) do
	if it.text == "Totem Name" then nameAt = i end
	if it.text == "Text Position" then at, tp = i, it end
end
check("menu: Text Position right under Totem Name", at ~= nil and nameAt ~= nil and at == nameAt + 1)
if tp and tp.sub then
	local labels = {}
	for _, c in ipairs(tp.sub()) do labels[#labels + 1] = c.text end
	checkEq("its choices", table.concat(labels, ", "), "Below the Icon, Inside the Icon, Above the Icon")
	checkEq("it reads Below the Icon to start", (tp.value()), "Below the Icon")
	-- a pick in the menu saves it
	for _, c in ipairs(tp.sub()) do if c.text == "Above the Icon" then c.onClick() end end
	checkEq("picked in the menu: saved", SP:ReactiveOpt("poison", "textPos"), "above")
	SP:SetReactiveOpt("poison", "textPos", nil)
else
	check("its choices", false, "no submenu")
end

-- Below the Icon: today's layout, the start
checkEq("the start", SP:ReactiveOpt("poison", "textPos"), "below")
SP:UpdateReactiveFrameAppearance("poison")
check("Below: the debuff text under the icon", anchored(d, "TOP", f, "BOTTOM"))
check("Below: the totem name under the debuff text", anchored(n, "TOP", d, "BOTTOM"))
checkEq("Below: the debuff text at Text Size", size(d), 14)
checkEq("Below: the totem name 2 smaller", size(n), 12)

-- Above the Icon
SP:SetReactiveOpt("poison", "textPos", "above")
check("Above: the totem name just over the icon", anchored(n, "BOTTOM", f, "TOP"))
check("Above: the debuff text over the totem name", anchored(d, "BOTTOM", n, "TOP"))
checkEq("Above: the same sizes", tostring(size(d)) .. "/" .. tostring(size(n)), "14/12")

-- Inside the Icon
SP:SetReactiveOpt("poison", "textPos", "inside")
check("Inside: the debuff text just above the middle", anchored(d, "BOTTOM", f, "CENTER"))
check("Inside: the totem name just below the middle", anchored(n, "TOP", f, "CENTER"))
checkEq("Inside: smaller (11 and 10 at Text Size 14)", tostring(size(d)) .. "/" .. tostring(size(n)), "11/10")
check("Inside: outlined", flags(d):find("OUTLINE") ~= nil and flags(n):find("OUTLINE") ~= nil)
local w = (SP:ReactiveOpt("poison", "iconSize") or 64) - 6
check("Inside: wrapped to the icon's width less a margin", math.abs((d:GetWidth() or 0) - w) < 1 and math.abs((n:GetWidth() or 0) - w) < 1)
check("Inside: never cut off (it wraps)", d:CanWordWrap() ~= false and n:CanWordWrap() ~= false)
-- Show Spell Keybind's line: over the icon when the text is inside (never under it, onto the bars beneath)
local realCap = SP.ReactiveKeyCaption
SP.ReactiveKeyCaption = function() return "F5", true end
SP:ReactiveHostKeyCaption(f, "poison")
check("Inside: the key line sits over the icon", f.keyText ~= nil and anchored(f.keyText, "BOTTOM", f, "TOP"))
SP:SetReactiveOpt("poison", "textPos", "above")
SP:ReactiveHostKeyCaption(f, "poison")
check("Above: the key just over the icon, the totem name over it", anchored(f.keyText, "BOTTOM", f, "TOP") and anchored(n, "BOTTOM", f.keyText, "TOP"))
SP.ReactiveKeyCaption = realCap
SP:SetReactiveOpt("poison", "textPos", "inside")
SP:ReactiveHostKeyCaption(f, "poison")
SP:SetReactiveOpt("poison", "fontSize", 18)
checkEq("Inside: Text Size still changes it", tostring(size(d)) .. "/" .. tostring(size(n)), "15/14")
SP:SetReactiveOpt("poison", "fontSize", nil)

-- Copy Appearance To All Alerts carries it
local copy
for _, it in ipairs(lookRows("poison")) do if it.text == "Copy Appearance To All Alerts" then copy = it end end
check("Copy Appearance To All Alerts is there", copy ~= nil)
if copy then
	copy.onClick()
	checkEq("Copy Appearance: Fear takes Inside", SP:ReactiveOpt("fear", "textPos"), "inside")
	checkEq("Copy Appearance: Disease takes Inside", SP:ReactiveOpt("disease", "textPos"), "inside")
end

-- Reset This Alert clears it
SP:ResetReactiveAlert("fear")
checkEq("Reset This Alert: Fear back to Below", SP:ReactiveOpt("fear", "textPos"), "below")

-- back to Below: exactly today's layout again
SP:SetReactiveOpt("poison", "textPos", "below")
check("back to Below: under the icon again", anchored(d, "TOP", f, "BOTTOM") and anchored(n, "TOP", d, "BOTTOM"))
checkEq("back to Below: today's sizes", tostring(size(d)) .. "/" .. tostring(size(n)), "14/12")

sv.alertOwn, sv.fontSize = keepOwn, keepSize
SP:UpdateReactiveFrameAppearance()
finish()
