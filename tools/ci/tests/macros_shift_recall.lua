-- client: both
-- (3.0.9.24, Mravci on CurseForge: a Shift-key Totemic Recall in the totem castsequence macro) Totem Bar > Macros:
-- SP_DropAll Macro: Hold Shift to Recall Totems (off to start). On, SP_DropAll casts Totemic Recall while Shift is held,
-- and the sequence only without Shift. Off, SP_DropAll as always.
local SP = ShamanPower
if not (SP.UpdateSPMacros and GetSpellInfo(36936)) then skip("no macros or no Totemic Recall here") end
local bodies = {}
local real = SP.CreateOrUpdateMacro
SP.CreateOrUpdateMacro = function(_, name, icon, body) bodies[name] = body return "made" end
local keepNoMacros, keepOpt = SP.db.char.noMacros, SP.opt.dropAllShiftRecall
SP.db.char.noMacros = nil
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
local a = ShamanPower_Assignments[SP.player]
local keepA = { a[1], a[2], a[3], a[4] }
for e = 1, 4 do
	for i in pairs(SP.Totems[e]) do if SP:KnowsTotem(e, i) then a[e] = i break end end
end
local RECALL = GetSpellInfo(36936)
local mw = SP.MacrosWindowOpen
SP.MacrosWindowOpen = function() return false end

-- the switch
local opt
local function find(t)
	if type(t) ~= "table" or opt then return end
	if t.type == "toggle" and type(t.name) == "string" and t.name:find("SP_DropAll Macro: Hold Shift to Recall Totems", 1, true) then opt = t return end
	for _, v in pairs(t.args or {}) do find(v) end
end
find(SP.options)
check("the switch is on Totem Bar > Macros", opt ~= nil)
check("off to start", opt and opt.get() == false)

SP:UpdateSPMacros()
local off = bodies[SP.MacroNames.DropAll]
check("off: SP_DropAll as always", off and off:find("/castsequence ", 1, true) and not off:find("[mod:shift]", 1, true), tostring(off))

if opt then opt.set(nil, true) else SP.opt.dropAllShiftRecall = true; SP:UpdateSPMacros() end
local on = bodies[SP.MacroNames.DropAll]
check("on: Shift casts Totemic Recall", on and on:find("/cast [mod:shift] " .. RECALL, 1, true) ~= nil, tostring(on))
check("on: the sequence only without Shift", on and on:find("/castsequence [nomod:shift] ", 1, true) ~= nil)
check("on: the totems are still in it", on and off and on:find(off:match("/castsequence (.*)$"), 1, true) ~= nil)
check("on: under the macro's 255 letters", on and #on <= 255, tostring(on and #on))

if opt then opt.set(nil, false) else SP.opt.dropAllShiftRecall = nil; SP:UpdateSPMacros() end
checkEq("off again: as always", bodies[SP.MacroNames.DropAll], off)
check("off again: nothing saved", SP.opt.dropAllShiftRecall == nil)

SP.CreateOrUpdateMacro, SP.MacrosWindowOpen = real, mw
SP.db.char.noMacros, SP.opt.dropAllShiftRecall = keepNoMacros, keepOpt
for e = 1, 4 do a[e] = keepA[e] end
finish()
