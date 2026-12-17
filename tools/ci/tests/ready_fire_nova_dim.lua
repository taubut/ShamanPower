-- client: both
-- (3.0.9.24, Soggy on Discord: "dimmed or not ready if you don't have a fire totem down"; the owner: "allow as option
-- dont force") Ready Reminders: Fire Nova's Dim While No Fire Totem Is Down (When Ready, off to start). On, the icon
-- takes the Dim look while you have no fire totem down, and its own look again when one is down.
local SP = ShamanPower
local W = __sim.W
local e
for _, x in ipairs(SP.ReadyReminderSpells or {}) do if x.key == "firenova" then e = x end end
if not (e and SP.ReadyReminderUsable(e)) then skip("no Fire Nova reminder here") end
local fire = false
local realInfo = SP.GetElementTotemInfo
local t0 = GetTime()
SP.GetElementTotemInfo = function(self, el)
	if el == 2 then
		if fire then return true, "Searing Totem", t0, 60, nil, 1 end
		return false
	end
	return realInfo(self, el)
end
SP:SetReadyRemindersEnabled(true)
SP:ReadyReminderSetSpell("firenova", true)
SP:UpdateReadyReminders(); __sim.advance(0.2)
local f = SP.readyReminderFrames.firenova
check("its frame is made", f ~= nil)
if not f then finish() return end
f:Show()
local function dimmed() local r = f.icon:GetVertexColor(); return r < 0.9 end

-- off to start: as always
SP:UpdateReadyReminders(); __sim.advance(0.1)
check("off to start: no dim with no fire totem", not dimmed() and f.noFireLook == nil)

-- on
SP:ReadyReminderSetIconOpt("firenova", "noFireDim", true)
SP:UpdateReadyReminders(); __sim.advance(0.1)
f:Show(); SP:UpdateReadyReminders()
check("on, no fire totem: dimmed", f.noFireLook == "dim" and dimmed())
fire = true
W.fireEvent("PLAYER_TOTEM_UPDATE", 1)
check("a fire totem down (the totem event): its own look again", f.noFireLook == nil and not dimmed())
fire = false
W.fireEvent("PLAYER_TOTEM_UPDATE", 1)
check("the fire totem gone: dimmed again", f.noFireLook == "dim")

-- off again
SP:ReadyReminderSetIconOpt("firenova", "noFireDim", nil)
SP:UpdateReadyReminders()
check("off again: not dimmed", f.noFireLook == nil and not dimmed())

SP.GetElementTotemInfo = realInfo
SP:ReadyReminderResetIcon("firenova")
SP:ReadyReminderSetSpell("firenova", false)
SP:UpdateReadyReminders()
finish()
