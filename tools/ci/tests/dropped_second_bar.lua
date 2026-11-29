-- client: both
-- (3.0.9.21, the owner from a player's ask: Dropped Totems in the middle of the screen and the Normal bar above the
-- action bars) Enable a Second Totem Bar: with Dropped Totems picked, the bar shows too in a style picked under
-- it (Second Bar Style), the dropped totems on their own spot (none yet: just above the bar; Unlock UI gives them
-- a box of their own). Show Alerts On: the Effects tab's looks on the dropped totems, the second bar or both;
-- visual only, no sound twice. Off again (or another style picked): Dropped Totems alone, as before.
local SP = ShamanPower
local o = SP.opt
if not (SP.SetSecondTotemBar and SP.SecondTotemBarStyle and SP.DroppedSecondBar) then skip("no second bar here") end
__sim.advance(0.3)
local keep = { style = SP:GetTotemBarStyle(), second = o.droppedSecondBar, secondStyle = o.droppedSecondStyle,
	alerts = o.droppedAlertsOn, pos = o.display.droppedPosition, layout = o.layout, dropAll = o.showDropAllButton,
	destroyed = o.totemCueDestroyed, expired = o.totemCueExpired, mark = o.totemCueDestroyedMark, stays = o.totemCueDestroyedMarkStays,
	look = o.totemCueLook }
o.droppedSecondBar, o.droppedSecondStyle, o.droppedAlertsOn, o.display.droppedPosition = false, "normal", "both", nil
o.showDropAllButton = true
o.totemCueLook = nil

-- the totems down, faked as the Dropped Totems test does
local realInfo = SP.GetElementTotemInfo
local down = {}
SP.GetElementTotemInfo = function(self, e)
	if down[e] then return true, "Totem", down[e], 120, "Interface\\Icons\\Spell_Nature_EarthBindTotem", e end
	return realInfo(self, e)
end
local function drop(e) down[e] = GetTime(); SP:WakeUpdateSubsystem("dropped"); __sim.advance(0.2) end
local function gone(e) down[e] = nil; SP:WakeUpdateSubsystem("dropped") end

local main = SP.options.args.settings.args.settings_show.args
local mode = SP.options.args.settings.args.settings_totemMode.args
local function hidden(opt) return type(opt.hidden) == "function" and opt.hidden() or opt.hidden == true end

-- Dropped Totems alone: the toggle shows under the picker, the rest waits for it
SP:SetTotemBarStyle("dropped"); __sim.advance(0.3)
if not SP:DroppedActive() then skip("Dropped Totems not active") end
check("Dropped picked: Enable a Second Totem Bar shows", main.second_bar and not hidden(main.second_bar))
check("and on Totem Bar > Style too", mode.style_second_bar ~= nil and not hidden(mode.style_second_bar))
check("its style and Show Alerts On wait for it", hidden(main.second_bar_style) and hidden(main.second_alerts))
check("alone: the bar's buttons are out of sight", not SP.totemButtons[1]:IsShown())
check("alone: Drop All set aside", o.showDropAllButton == false and o.droppedSaved ~= nil)

-- on: the bar in Normal, Dropped Totems beside it
main.second_bar.set(nil, true); __sim.advance(0.3)
check("on: the style still reads Dropped Totems", SP:GetTotemBarStyle() == "dropped" and o.droppedTotems == true)
check("on: the second bar is Normal", SP:SecondTotemBarStyle() == "normal" and SP:BarStyleKey() == "normal")
check("on: Dropped Totems runs beside it", SP:DroppedActive() and SP:DroppedSecondBar() and not SP:DroppedHidesBar())
check("on: the bar's buttons are back", SP.totemButtons[1]:IsShown())
check("on: Drop All back as it was", o.droppedSaved == nil and o.showDropAllButton == true)
check("on: the bar frame takes the mouse again", not SP.autoButton.spDroppedMouse)
check("on: its style and Show Alerts On show", not hidden(main.second_bar_style) and not hidden(main.second_alerts))
check("on: Dropped is not a choice for the second bar", main.second_bar_style.values().dropped == nil
	and main.second_bar_style.values().normal ~= nil)
local clicks = SP.options.args.settings.args.settings_totemClicks.args
local clickRow   -- (a row this client shows: some are WoW: Forever's only)
for _, opt in pairs(clicks) do
	if opt.type == "toggle" and not hidden(opt) then clickRow = opt break end
end
check("on: the Clicks tab's rows are back (the second bar has clicks)", clickRow ~= nil)

-- the dropped totems' spot: none saved, just above the bar
drop(1)
local c = _G.ShamanPowerDroppedTotems
check("a totem down: its picture shows", c and c:IsShown() and SP:DroppedHost(1) ~= nil)
local point, rel, relPoint = c:GetPoint(1)
check("no spot of their own yet: just above the bar", point == "BOTTOM" and rel == SP.autoButton and relPoint == "TOP")
check("still the bar frame's child (hides and fades with it)", c:GetParent() == SP.autoButton)
-- Unlock UI moved them: the spot is saved, against the screen
local k = UIParent:GetEffectiveScale() / c:GetEffectiveScale()
c:ClearAllPoints(); c:SetPoint("CENTER", UIParent, "CENTER", 120 * k, 60 * k)
SP:SaveDroppedPosition()
local rec = o.display.droppedPosition
check("moved: the spot is saved", rec and rec.anchor == "CENTER" and math.abs(rec.x - 120) < 1 and math.abs(rec.y - 60) < 1,
	rec and (rec.anchor .. " " .. rec.x .. "," .. rec.y) or "none")
SP:ApplyDroppedTotems(); __sim.advance(0.2)
point, rel, relPoint = c:GetPoint(1)
check("laid out again: on the saved spot", point == "CENTER" and rel == UIParent and relPoint == "CENTER")
SP:ResetDroppedPosition()
point, rel = c:GetPoint(1)
check("Reset: just above the bar again", o.display.droppedPosition == nil and point == "BOTTOM" and rel == SP.autoButton)

-- Unlock UI: a box of its own only with the second bar
local entry
for _, m in ipairs(SP.UnlockModules or {}) do if m.key == "droppedtotems" then entry = m end end
check("Unlock UI has a Dropped Totems box", entry ~= nil and entry.enabled() == true and entry.frames()[1] == c)

-- the bar takes the second bar's style: Square works, the frame is drawn
o.layout = "Square"
check("Square: the second bar can be square", SP:TotemBarSquare() == true)
o.layout = keep.layout

-- Show Alerts On, with the red X on (the Standard look)
o.totemCueDestroyed, o.totemCueExpired, o.totemCueDestroyedMark, o.totemCueDestroyedMarkStays = false, false, true, false
local btn = SP.totemButtons[1]
local function marked(f) return f and f.spCue and f.spCue.markHold and f.spCue.markHold:IsPlaying() or false end
local function clear(e) if SP.TotemMarkClear then SP:TotemMarkClear(e) end end
local function destroyedOn()
	clear(1)
	drop(1)
	local pic = SP:DroppedHost(1)
	gone(1)
	SP:TotemEndCue(1, "destroyed")
	return pic
end
if btn:IsVisible() then
	o.droppedAlertsOn = "both"
	local pic = destroyedOn()
	check("Both: the red X on the dropped totem", marked(pic))
	check("Both: and on the second bar's button", marked(btn))
	__sim.advance(6)
	o.droppedAlertsOn = "bar"
	pic = destroyedOn()
	check("Second Bar: on the bar's button", marked(btn))
	check("Second Bar: not on the dropped totem", not marked(pic))
	__sim.advance(6)
	o.droppedAlertsOn = "dropped"
	pic = destroyedOn()
	check("Dropped Totems: on the dropped totem", marked(pic))
	check("Dropped Totems: not on the bar's button", not marked(btn))
	__sim.advance(6)
else
	check("(the bar's buttons are not on screen in this sim: Show Alerts On is Run Checks' in game)", true)
end

-- visual only: no sound plays twice. Every sound call is counted while the same totem goes, alone and with Both
local sounds = 0
local realPS, realPSF = PlaySound, PlaySoundFile
local realCS = C_Sound and C_Sound.PlaySound
PlaySound = function(...) sounds = sounds + 1; return realPS and realPS(...) end
PlaySoundFile = function(...) sounds = sounds + 1; if realPSF then return realPSF(...) end return true end
if C_Sound and realCS then C_Sound.PlaySound = function(...) sounds = sounds + 1; return realCS(...) end end
o.totemCueDestroyed, o.totemCueExpired = true, true
local function oneRound()
	sounds = 0
	drop(2); gone(2)
	__sim.W.fireEvent("PLAYER_TOTEM_UPDATE", 2)
	SP:TotemEndCue(2, "expired")
	__sim.advance(3)
	drop(3); gone(3)
	SP:TotemEndCue(3, "destroyed")
	__sim.advance(6)
	return sounds
end
o.droppedAlertsOn = "both"
local withBoth = oneRound()
main.second_bar.set(nil, false); __sim.advance(0.3)
local alone = oneRound()
check("no sound plays twice: Both plays what Dropped Totems alone does", withBoth == alone, withBoth .. " vs " .. alone)
PlaySound, PlaySoundFile = realPS, realPSF
if C_Sound and realCS then C_Sound.PlaySound = realCS end

-- off again: Dropped Totems alone, as before
check("off: Dropped Totems alone again", SP:DroppedHidesBar() and not SP.totemButtons[1]:IsShown())
check("off: Drop All set aside again", o.showDropAllButton == false)
check("off: the Clicks tab steps aside again", not clickRow or hidden(clickRow))

-- the second bar's style: TotemTimers Style
main.second_bar.set(nil, true)
main.second_bar_style.set(nil, "totemtimers"); __sim.advance(0.3)
check("TotemTimers Style as the second bar", SP:SecondTotemBarStyle() == "totemtimers" and o.activeTotemAsMain == true and o.droppedTotems == true)
check("the Cooldown Bar's Same as the Totem Bar follows it", (SP:CdItemOpt(nil, "buttonStyle") or "mirror") ~= "mirror"
	or SP:CooldownBarStyle() == "totemtimers")
-- Compact: no looks of its own, so Show Alerts On steps aside and they stay on the dropped totems
main.second_bar_style.set(nil, "compact"); __sim.advance(0.3)
check("Compact as the second bar", SP:SecondTotemBarStyle() == "compact" and o.compactStyle == true and o.droppedTotems == true)
check("Compact: Show Alerts On hidden, alerts on the dropped totems", hidden(main.second_alerts) and SP:DroppedAlertsOn() == "dropped")

-- another style picked: the second bar is kept for when Dropped Totems comes back
SP:SetTotemBarStyle("normal"); __sim.advance(0.3)
check("Normal picked: Dropped Totems off", not SP:DroppedActive() and o.droppedTotems ~= true)
check("Normal picked: the toggle hides", hidden(main.second_bar))
SP:SetTotemBarStyle("dropped"); __sim.advance(0.3)
check("Dropped Totems again: its second bar comes back as it was", SP:SecondTotemBarStyle() == "compact" and SP:DroppedSecondBar())

-- the feature-use code knows it
local found
for _, f in ipairs(SP.SHARE_FEATURES or {}) do if f.key == "droppedSecondBar" then found = f end end
check("the Feature Use Code counts it", found ~= nil and found.get() == true)

-- back as it was
SP.GetElementTotemInfo = realInfo
o.droppedSecondBar, o.droppedSecondStyle, o.droppedAlertsOn, o.display.droppedPosition = keep.second, keep.secondStyle, keep.alerts, keep.pos
o.totemCueDestroyed, o.totemCueExpired, o.totemCueDestroyedMark, o.totemCueDestroyedMarkStays = keep.destroyed, keep.expired, keep.mark, keep.stays
o.totemCueLook = keep.look
SP:SetTotemBarStyle("normal")
SP:SetTotemBarStyle(keep.style)
if keep.style ~= "dropped" then o.showDropAllButton = keep.dropAll end
__sim.advance(0.3)
finish()
