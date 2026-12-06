-- client: both
-- (3.0.9.22, Lixins on Discord 11-27: other players' pets got health-bar nameplates once Totem Plates was on) WoW:
-- Forever counts totems as minions. Totem Plates' Hide Minion Nameplates turns WoW's own (hidden) pet
-- and guardian nameplate options off and keeps totems' on; off again: pets and guardians back. It reads WoW's options
-- each time (never a profile's), and changes nothing in a fight. Forever only: Anniversary never had the problem.
local SP = ShamanPower
if not (SP.TotemPlatesLoaded and SP.SetTotemPlatesOnlyTotems) then skip("no Totem Plates here") end
local CV = { nameplateShowFriendlyPlayerPets = "1", nameplateShowFriendlyPlayerGuardians = "1",
	nameplateShowFriendlyPlayerTotems = "0", nameplateShowFriendlyPlayerMinions = "1" }
local was = { get = GetCVar, set = SetCVar, cget = C_CVar and C_CVar.GetCVar, cset = C_CVar and C_CVar.SetCVar, lock = InCombatLockdown }
local function get(n) return CV[n] end
local function set(n, v) if CV[n] ~= nil then CV[n] = tostring(v) end return true end
GetCVar, SetCVar = get, set
if C_CVar then C_CVar.GetCVar, C_CVar.SetCVar = get, set end
local function restore()
	GetCVar, SetCVar, InCombatLockdown = was.get, was.set, was.lock
	if C_CVar then C_CVar.GetCVar, C_CVar.SetCVar = was.cget, was.cset end
end
local opt = SP.options.args.fluffy.args.totemplates_section
opt = opt and opt.args and opt.args.totemplates_only_totems
if not opt then
	-- (the page may sit elsewhere in the tree)
	local seen = {}
	local function walk(t) if type(t) ~= "table" or seen[t] or opt then return end seen[t] = true
		if t.totemplates_only_totems then opt = t.totemplates_only_totems return end
		for _, v in pairs(t) do walk(v) end end
	walk(SP.options)
end
check("the setting is on the Totem Plates page", opt ~= nil)
if not opt then restore() finish() return end

if not SPCompat.FOREVER then
	check("Anniversary: not shown (never had the problem)", opt.hidden() == true)
	restore() finish() return
end

check("WoW: Forever: shown", opt.hidden() == false)
check("off while WoW shows pets and guardians", opt.get() == false)
opt.set(nil, true)
checkEq("on: pets' nameplates off", CV.nameplateShowFriendlyPlayerPets, "0")
checkEq("on: guardians' off", CV.nameplateShowFriendlyPlayerGuardians, "0")
checkEq("on: totems' on", CV.nameplateShowFriendlyPlayerTotems, "1")
checkEq("Minions left as it was", CV.nameplateShowFriendlyPlayerMinions, "1")
check("reads as on", opt.get() == true)
opt.set(nil, false)
check("off: pets and guardians back", CV.nameplateShowFriendlyPlayerPets == "1" and CV.nameplateShowFriendlyPlayerGuardians == "1")
checkEq("off: totems stay on", CV.nameplateShowFriendlyPlayerTotems, "1")
-- in a fight: nothing changes
InCombatLockdown = function() return true end
check("in a fight: greyed out", opt.disabled() == true)
check("in a fight: refused", SP:SetTotemPlatesOnlyTotems(true) == false and CV.nameplateShowFriendlyPlayerPets == "1")
InCombatLockdown = was.lock
-- a client without those options: not shown
CV.nameplateShowFriendlyPlayerGuardians = nil
check("no such option in the game: not shown", opt.hidden() == true)
restore()
finish()
