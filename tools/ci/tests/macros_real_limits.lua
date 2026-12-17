-- client: both
-- (3.0.9.24, the owner: "why did these macros create in 'general' we always create our other macros in the character
-- specific ones" / "make sure we use the real limits please") A new SP_ macro goes in the character's own list while it
-- has room, by the game's real limits: WoW: Forever keeps them in Constants.MacroConsts (30 per character, 120 account),
-- not as globals, and ShamanPower used to fall back to Classic's 18, so a character with 25 macros got new ones in
-- General. Only a full character list sends one to General. A macro the player made is never touched.
local SP = ShamanPower
if not (SP.CreateOrUpdateMacro and SPCompat.MAX_CHARACTER_MACROS) then skip("no macro maker here") end

-- the limits come from the game's constants table when it has one
local consts = rawget(_G, "Constants")
local mc = type(consts) == "table" and consts.MacroConsts or nil
if mc and mc.MAX_CHARACTER_MACROS then
	checkEq("the character limit is the game's own", SPCompat.MAX_CHARACTER_MACROS, mc.MAX_CHARACTER_MACROS)
	checkEq("the account limit is the game's own", SPCompat.MAX_ACCOUNT_MACROS, mc.MAX_ACCOUNT_MACROS)
else
	check("no constants table here: a number all the same", type(SPCompat.MAX_CHARACTER_MACROS) == "number")
end

-- the game's two lists, faked: account first, then the character's
local account, char = {}, {}
local made = {}
local real = { GetMacroIndexByName = GetMacroIndexByName, GetNumMacros = GetNumMacros, CreateMacro = CreateMacro,
	EditMacro = EditMacro }
local function find(name)
	for i, m in ipairs(account) do if m.name == name then return i end end
	for i, m in ipairs(char) do if m.name == name then return 120 + i end end
	return 0
end
GetMacroIndexByName = function(name) return find(name) end
GetNumMacros = function() return #account, #char end
CreateMacro = function(name, icon, body, perChar)
	local t = perChar and char or account
	local cap = perChar and SPCompat.MAX_CHARACTER_MACROS or SPCompat.MAX_ACCOUNT_MACROS
	if #t >= cap then return nil end
	t[#t + 1] = { name = name, body = body }
	made[name] = perChar and "character" or "General"
	return find(name)
end
EditMacro = function(i, name, icon, body)
	local m = (i > 120) and char[i - 120] or account[i]
	if m then m.body = body end
	return i
end
local keep = { c = SPCompat.MAX_CHARACTER_MACROS, a = SPCompat.MAX_ACCOUNT_MACROS, off = SP.db.char.noMacros }
SP.db.char.noMacros = nil
SPCompat.MAX_CHARACTER_MACROS, SPCompat.MAX_ACCOUNT_MACROS = 30, 120

-- the owner's character: 25 macros of their own, 2 in General
for i = 1, 25 do char[i] = { name = "Mine" .. i, body = "/say " .. i } end
account[1], account[2] = { name = "macro", body = "/say a" }, { name = "RXPTargeting", body = "/say b" }
checkEq("25 of 30 in the character's list: a new one is made", SP:CreateOrUpdateMacro("SP_Ancestors", 134400, "/cast X"), "created")
checkEq("... in the character's list, not General", made.SP_Ancestors, "character")

-- the character's list full (30): General
for i = #char + 1, 30 do char[i] = { name = "Fill" .. i, body = "/say f" } end
checkEq("the character's list full: still made", SP:CreateOrUpdateMacro("SP_Spirits", 134400, "/cast Y"), "created")
checkEq("... in General then", made.SP_Spirits, "General")

-- an existing SP_ macro is updated where it is; the player's own macros keep their text
checkEq("an SP_ macro already there: updated in place", SP:CreateOrUpdateMacro("SP_Ancestors", 134400, "/cast Z"), "updated")
local mine = true
for i = 1, 25 do if char[i].body ~= "/say " .. i then mine = false end end
check("the player's own macros are untouched", mine and account[1].body == "/say a" and account[2].body == "/say b")

for k, v in pairs(real) do _G[k] = v end
SPCompat.MAX_CHARACTER_MACROS, SPCompat.MAX_ACCOUNT_MACROS = keep.c, keep.a
SP.db.char.noMacros = keep.off
finish()
