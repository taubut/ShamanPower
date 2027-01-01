-- client: forever
-- regime: secrets
-- (3.0.9.26, sandoichi on CurseForge 12-26) When Out of Mana on the ShamanPower Minimal theme's flat boxes, in a fight on
-- WoW: Forever: the game's answer is hidden there, so it goes straight to the box's colors (SetVertexColorFromBoolean),
-- never looked at: the Small icon takes the out-of-mana blue (false: its own white), and with Letters only the box takes
-- the dimmed color (false: its own).
local SP = ShamanPower
local W = __sim.W
if not (SP.SetThemeGlobal and SP.SetThemeField) then skip("no themes here") end
local realUsable = C_Spell.IsSpellUsable
local hidden = false
C_Spell.IsSpellUsable = function()
	if hidden then return __sim.secret("usable"), __sim.secret("noMana") end
	return true, false
end
local realPrint = print
print = function() end
local function settle() __sim.advance(0.3) end

SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("earthshock", true)
SP:ReadyReminderSetShow("earthshock", "always_bright")
SP:ReadyReminderSetIconOpt("earthshock", "oomTint", true)
SP:SetThemeGlobal("minimal")
SP:SetThemeField("showAs", "mini")
SP:UpdateReadyReminders(); settle()
local f = SP.readyReminderFrames and SP.readyReminderFrames.earthshock
if not (f and f:IsShown()) then print = realPrint C_Spell.IsSpellUsable = realUsable skip("Earth Shock's icon not on screen here") end

-- every texture the theme drew on the icon's frame gets a spy for the hidden-answer paint (not the icon itself: its own
-- tint was always painted this way)
local calls = {}
for _, r in ipairs({ f:GetRegions() }) do
	if r ~= f.icon and r.GetObjectType and r:GetObjectType() == "Texture" then
		r.SetVertexColorFromBoolean = function(self, v, cTrue, cFalse)
			local tr, tg, tb = cTrue:GetRGB()
			local fr, fg, fb = cFalse:GetRGB()
			calls[#calls + 1] = { tex = self, v = v, t = { tr, tg, tb }, f = { fr, fg, fb } }
		end
	end
end
local function near(a, b) return a and math.abs(a - b) < 0.03 end
local function last(pred)
	for i = #calls, 1, -1 do if pred(calls[i]) then return calls[i] end end
	return nil
end

hidden = true
__sim.setCombat(true)
W.fireEvent("SPELL_UPDATE_USABLE"); settle()
local c = last(function(x) return near(x.t[1], 0.45) and near(x.t[2], 0.45) and near(x.t[3], 1) and near(x.f[1], 1) and near(x.f[3], 1) end)
check("Small icon, hidden answer: painted from it, blue or its own white", c ~= nil, #calls)
check("the hidden answer is handed on, never looked at", c ~= nil and type(c.v) == "userdata")

-- Letters only: the box itself, dimmed or its own color
calls = {}
SP:SetThemeField("showAs", "letters")
settle()
W.fireEvent("SPELL_UPDATE_USABLE"); settle()
local box = last(function(x) return x.t[1] < x.f[1] and x.t[2] < x.f[2] and not near(x.t[3], 1) end)
check("Letters, hidden answer: the box dims from it", box ~= nil, #calls)

__sim.setCombat(false)
hidden = false
W.fireEvent("SPELL_UPDATE_USABLE"); settle()
SP:SetThemeGlobal("standard")
SP:ReadyReminderResetIcon("earthshock")
SP:ReadyReminderSetSpell("earthshock", false)
SP:UpdateReadyReminders()
C_Spell.IsSpellUsable = realUsable
print = realPrint
finish()
