-- client: forever
-- (3.0.9.24, Turtle on Discord: "I can't seem to find the drop all button for Ancestors and Spirits"; the owner's pick:
-- SP_Ancestors and SP_Spirits, each casting its Call like the button) WoW: Forever, Show Extra Totem Bars: a macro for
-- each extra bar's Drop All, made only while that bar is switched on and the Call is learned, and removed with the
-- other ShamanPower macros.
local SP = ShamanPower
local A = __sim.A
if not (SP.UpdateSPMacros and SP.CallBarTicked and SP.MacroNames.Ancestors) then skip("no Call bar macros here") end
local bodies = {}
local real = SP.CreateOrUpdateMacro
SP.CreateOrUpdateMacro = function(_, name, icon, body) bodies[name] = body return "made" end
local keep = { noMacros = SP.db.char.noMacros, shown = SP.opt.callBarShown, known = {} }
for _, id in ipairs({ 66842, 66843, 66844 }) do keep.known[id] = A.known[id]; A.known[id] = true end
__sim.W.fireEvent("SPELLS_CHANGED")
SP.db.char.noMacros = nil
local mw = SP.MacrosWindowOpen
SP.MacrosWindowOpen = function() return false end
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}

SP.opt.callBarShown = nil
wipe(bodies); SP:UpdateSPMacros()
check("no extra bars on: no SP_Ancestors, no SP_Spirits", bodies.SP_Ancestors == nil and bodies.SP_Spirits == nil)

SP.opt.callBarShown = { [2] = true }
wipe(bodies); SP:UpdateSPMacros()
checkEq("Ancestors' bar on: SP_Ancestors casts Call of the Ancestors", bodies.SP_Ancestors, "#showtooltip\n/cast " .. GetSpellInfo(66843))
check("Spirits' bar off: no SP_Spirits", bodies.SP_Spirits == nil)
SP.opt.callBarShown = { [2] = true, [3] = true }
wipe(bodies); SP:UpdateSPMacros()
checkEq("both on: SP_Spirits casts Call of the Spirits", bodies.SP_Spirits, "#showtooltip\n/cast " .. GetSpellInfo(66844))

-- not learned: none
A.known[66843] = false
SPCompat.InvalidateSpellData()
wipe(bodies); SP:UpdateSPMacros()
check("Ancestors not learned: no SP_Ancestors", bodies.SP_Ancestors == nil)
A.known[66843] = true
SPCompat.InvalidateSpellData()

-- removed with the others
local all = {}
for _, n in ipairs(SP.MacroAllNames) do all[n] = true end
check("Remove ShamanPower Macros takes them too", all.SP_Ancestors and all.SP_Spirits)

SP.CreateOrUpdateMacro, SP.MacrosWindowOpen = real, mw
SP.db.char.noMacros, SP.opt.callBarShown = keep.noMacros, keep.shown
for id, v in pairs(keep.known) do A.known[id] = v end
SPCompat.InvalidateSpellData()
__sim.W.fireEvent("SPELLS_CHANGED")
finish()
