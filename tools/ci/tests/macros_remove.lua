-- client: both
-- (3.0.9.21, bronka on Discord 11-26: "Every time I log in, the addon creates SP_ macros" / "it's erasing the macros
-- that I'm setting up") 1) ShamanPower never makes, changes or deletes a macro while WoW's Macros window is open (its
-- saved place in the list would shift and the player's edit land on another macro): the work runs when it closes.
-- 2) Totem Bar > Macros > Remove ShamanPower Macros deletes every ShamanPower macro on this character and stops making
-- them, until Create or Update Macros.
local SP = ShamanPower
if not (SP.RemoveSPMacros and SP.UpdateSPMacros) then skip("no macro removal here") end

-- the game's macro lists, faked: per-character list sorted by name, like WoW's
local list, writes = {}, 0
local real = { GetMacroIndexByName = GetMacroIndexByName, GetNumMacros = GetNumMacros, CreateMacro = CreateMacro,
	EditMacro = EditMacro, DeleteMacro = DeleteMacro, GetMacroBody = GetMacroBody }
local function find(name) for i, m in ipairs(list) do if m.name == name then return i end end return 0 end
GetMacroIndexByName = function(name) return find(name) end
GetNumMacros = function() return 0, #list end
CreateMacro = function(name, icon, body) writes = writes + 1; list[#list + 1] = { name = name, body = body }
	table.sort(list, function(a, b) return a.name < b.name end); return find(name) end
EditMacro = function(i, name, icon, body) writes = writes + 1; if list[i] then list[i].body = body end return i end
DeleteMacro = function(i) writes = writes + 1; table.remove(list, i) end
GetMacroBody = function(i) return list[i] and list[i].body end
local function restore() for k, v in pairs(real) do _G[k] = v end end
local function has(name) return find(name) > 0 end
local function spCount() local n = 0 for _, m in ipairs(list) do if m.name:find("^SP_") or m.name == "AC EarthShield" then n = n + 1 end end return n end

-- assignments so every macro has something to cast
ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
local keepNoMacros = SP.db.char.noMacros
SP.db.char.noMacros = nil

-- the player's own macro sits in the list
list[1] = { name = "MyMacro", body = "/say hi" }
SP:UpdateSPMacros()
check("normally the SP_ macros are made", has("SP_Earth") and has("SP_DropAll") and has("SP_Recall"))
check("the player's macro is left alone", has("MyMacro") and list[find("MyMacro")].body == "/say hi")

-- WoW's Macros window open: nothing is touched; it all happens when it closes
local mf = CreateFrame("Frame", "MacroFrame", UIParent)
mf:Show()
for i = #list, 1, -1 do if list[i].name:find("^SP_") then table.remove(list, i) end end
writes = 0
SP:UpdateSPMacros()
SP:CreateEarthShieldMacro()
check("Macros window open: no macro made or changed", writes == 0 and not has("SP_Earth"))
check("and it waits for the window", SP.macroUpdatePending == true)
mf:Hide()
__sim.advance(0.4)
check("the window closed: the macros are made then", has("SP_Earth") and has("SP_Fire") and has("SP_DropAll"))

-- Remove ShamanPower Macros
local opt = SP.options.args.buttons.args.macros_section.args
check("Totem Bar > Macros has Remove ShamanPower Macros", opt.remove_macros ~= nil and opt.remove_macros.type == "execute")
check("its note hides while macros are on", opt.macros_off_note.hidden() == true)
list[#list + 1] = { name = "AC EarthShield", body = "x" }
table.sort(list, function(a, b) return a.name < b.name end)
local n = SP:RemoveSPMacros()
check("every ShamanPower macro deleted", spCount() == 0, tostring(spCount()))
check("the count says so", type(n) == "number" and n >= 7, tostring(n))
check("the player's macro stays", has("MyMacro") and list[find("MyMacro")].body == "/say hi")
check("this character is marked: no macros", SP:MacrosOff() == true and SP.db.char.noMacros == true)
check("the note shows", opt.macros_off_note.hidden() == false)

-- none made again: an update, the Earth Shield macro, a totem assigned
writes = 0
SP:UpdateSPMacros()
SP:CreateEarthShieldMacro()
if SP.RefreshTotemCasts then SP:RefreshTotemCasts() end
check("after Remove: nothing made again", writes == 0 and spCount() == 0, "writes " .. writes)

-- Create or Update Macros turns them back on
opt.create_macros.func()
check("Create or Update Macros: back on", SP:MacrosOff() == false and has("SP_Earth") and has("SP_Recall"))

-- Remove while the Macros window is open: waits for it to close
mf:Show()
writes = 0
check("Remove with the window open: it waits", SP:RemoveSPMacros() == nil and writes == 0 and has("SP_Earth"))
mf:Hide()
__sim.advance(0.4)
check("the window closed: removed then", spCount() == 0)

-- Remove in a fight: waits for it to end
opt.create_macros.func()
__sim.setCombat(true)
check("Remove in a fight: it waits", SP:RemoveSPMacros() == nil and has("SP_Earth"))
__sim.setCombat(false)
__sim.W.fireEvent("PLAYER_REGEN_ENABLED")
__sim.advance(0.2)
check("the fight ended: removed then", spCount() == 0)

SP.db.char.noMacros = keepNoMacros
restore()
finish()
