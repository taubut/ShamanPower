-- client: anniversary
-- (3.0.9.26, A149) TBC Anniversary has no Calls: the Call totems panel (ShamanPowerTotemSets.lua, Mainline TOC only)
-- is not there, and nothing of it is made, whatever Call Flyout on Drop All says.
local SP = ShamanPower
local was = SP.opt.dropAllCallFlyout
SP.opt.dropAllCallFlyout = true
if SP.UpdateDropAllButton then SP:UpdateDropAllButton() end
__sim.advance(0.3)
check("no Call flyout snippets", SP.CallFlyoutSnippets == nil)
check("no panel", SP.callTotemsPanel == nil and _G.ShamanPowerCallTotems == nil)
check("no right-click togglers", _G.SPCALLT1 == nil and _G.SPCALLT2 == nil and _G.SPCALLT3 == nil)
check("no Esc target", _G.ShamanPowerCallTotemsClose == nil)
SP.opt.dropAllCallFlyout = was
if SP.UpdateDropAllButton then SP:UpdateDropAllButton() end
__sim.advance(0.2)
finish()
