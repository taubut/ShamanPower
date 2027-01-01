-- client: both
-- (3.0.9.26, sandoichi on CurseForge 12-26: "using tiny icons theme and the Ready Reminders icons don't seem to show
-- oom effects when enabled (like fade to blue). They always look ready") Ready Reminders' When Out of Mana under the
-- ShamanPower Minimal theme: the icon is a flat box there (Show Icons As, Small icon and the rest), so the tint has to
-- reach what the box draws, or the icon always looks ready. Standard keeps today's tinted icon.
local SP = ShamanPower
local W = __sim.W
if not (SP.SetThemeGlobal and SP.SetThemeField) then skip("no themes here") end
local realUsable = C_Spell.IsSpellUsable
local noMana = false
C_Spell.IsSpellUsable = function() return not noMana, noMana end
local realPrint = print
print = function() end
local function settle() __sim.advance(0.3) end
local function near(a, b) return a and math.abs(a - b) < 0.03 end
local function isBlue(r, g, b) return near(r, 0.45) and near(g, 0.45) and near(b, 1) end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:ReadyReminderSetShow("earthshock", "always_bright")
SP:ReadyReminderSetIconOpt("earthshock", "oomTint", true)
SP:UpdateReadyReminders(); settle()
local f = SP.readyReminderFrames and SP.readyReminderFrames.earthshock
if not (f and f:IsShown()) then print = realPrint C_Spell.IsSpellUsable = realUsable skip("Earth Shock's icon not on screen here") end

-- the textures the theme drew over the icon (on the icon's own frame, shown, not the icon itself)
local function themeTextures()
	local out = {}
	for _, r in ipairs({ f:GetRegions() }) do
		if r ~= f.icon and r.GetObjectType and r:GetObjectType() == "Texture" and r:IsShown() then out[#out + 1] = r end
	end
	return out
end
-- the Small icon: a shown texture carrying the icon's own picture, smaller than the icon
local function miniTex()
	local file = f.icon:GetTexture()
	local w = f.icon:GetWidth()
	for _, t in ipairs(themeTextures()) do
		if t:GetTexture() == file and t:GetWidth() < w - 4 then return t end
	end
	return nil
end
-- the faint icon (Letters + faint icon, One-color icon): a shown texture with the icon's picture, as big as the box
local function tintTex()
	local file = f.icon:GetTexture()
	local w = f.icon:GetWidth()
	for _, t in ipairs(themeTextures()) do
		if t:GetTexture() == file and t:GetWidth() >= w - 4 then return t end
	end
	return nil
end

for _, mode in ipairs({ "mini", "tint", "both" }) do
	SP:SetThemeGlobal("minimal")
	SP:SetThemeField("showAs", mode)
	noMana = false
	W.fireEvent("SPELL_UPDATE_USABLE"); settle()
	local t = (mode == "mini") and miniTex() or tintTex()
	check(mode .. ": the theme draws its box over the icon", t ~= nil)
	if t then
		local r0, g0, b0 = t:GetVertexColor()
		check(mode .. ": with the mana, not the out-of-mana blue", not isBlue(r0, g0, b0))
		noMana = true
		W.fireEvent("SPELL_UPDATE_USABLE"); settle()
		t = (mode == "mini") and miniTex() or tintTex()
		local r1, g1, b1 = 0, 0, 0
		if t then r1, g1, b1 = t:GetVertexColor() end
		if mode == "mini" then
			check("mini: out of mana, the small icon is the out-of-mana blue", t ~= nil and isBlue(r1, g1, b1), tostring(r1) .. "," .. tostring(g1) .. "," .. tostring(b1))
		else
			-- the faint icon is one color (the element's); out of mana it takes the blue
			check(mode .. ": out of mana, the faint icon turns blue", t ~= nil and b1 > r1 + 0.2, tostring(r1) .. "," .. tostring(g1) .. "," .. tostring(b1))
		end
		noMana = false
		W.fireEvent("SPELL_UPDATE_USABLE"); settle()
		t = (mode == "mini") and miniTex() or tintTex()
		local r2, g2, b2
		if t then r2, g2, b2 = t:GetVertexColor() end
		check(mode .. ": the mana back, its own look again", t ~= nil and near(r2, r0) and near(g2, g0) and near(b2, b0))
	end
end

-- Standard: the real icon takes the tint, as always
SP:SetThemeGlobal("standard")
noMana = true
W.fireEvent("SPELL_UPDATE_USABLE"); settle()
check("Standard: the icon is the out-of-mana blue", isBlue(f.icon:GetVertexColor()))
noMana = false
W.fireEvent("SPELL_UPDATE_USABLE"); settle()
local r, g, b = f.icon:GetVertexColor()
check("Standard: white again", r > 0.95 and g > 0.95 and b > 0.95)

SP:ReadyReminderResetIcon("earthshock")
SP:ReadyReminderSetSpell("earthshock", false)
SP:UpdateReadyReminders()
C_Spell.IsSpellUsable = realUsable
print = realPrint
finish()
