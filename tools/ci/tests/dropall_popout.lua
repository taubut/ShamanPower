-- client: both
-- (3.0.9.20) Drop All popped out (middle-click on it): the button shows in its own frame. The bar's layout
-- hid it as "not on the bar", so the pop-out was an empty dark box with only its title and gear (eisn's
-- report, 11-21; in every release back to 3.0.9.10 in the sim). The Dropped Totems style leaves it alone too,
-- as it does a popped-out element. Back on the bar: on the bar again.
local SP = ShamanPower
local o = SP.opt
__sim.advance(0.5)
local da = _G.ShamanPowerAutoDropAll
if not (da and SP.PopOutDropAll and SP.ReturnPopOutToBar) then skip("no Drop All here") end
local keepDropped = o.droppedTotems
if SP:IsDropAllPoppedOut() then SP:ReturnPopOutToBar("dropall"); __sim.advance(0.2) end
check("on the bar: shown", da:IsVisible())

SP:PopOutDropAll()
__sim.advance(0.3)
local pop = SP.poppedOutFrames and SP.poppedOutFrames.dropall
check("popped out: its own frame", pop ~= nil and da:GetParent() == pop)
check("popped out: the button shows in it", da:IsVisible())
SP:UpdateMiniTotemBar(); __sim.advance(0.3)
check("the bar laid out again: still shows", da:IsVisible())

-- the Dropped Totems style: the bar's extras go, a popped-out Drop All stays
o.droppedTotems = true
SP:ApplyDroppedTotems(); __sim.advance(0.3)
if SP:DroppedActive() then
	check("Dropped Totems on: the popped-out Drop All still shows", da:IsVisible())
end
o.droppedTotems = keepDropped
SP:ApplyDroppedTotems(); __sim.advance(0.3)
check("Dropped Totems off again: still shows", da:IsVisible())

-- back on the bar
SP:ReturnPopOutToBar("dropall")
__sim.advance(0.3)
SP:UpdateMiniTotemBar(); __sim.advance(0.3)
check("back on the bar: not popped out", not SP:IsDropAllPoppedOut())
check("back on the bar: shown there", da:IsVisible() and da:GetParent() ~= pop)
finish()
