-- client: both
-- (3.0.9.22, Didonko on Discord; the owner 12-06: "IN THE END I WANT THE DROP DOWN MENUS TO BE THE EXACT SAME AS NOW
-- ... ADD THESE CUSTOM BOXES UNDER THAT AREA") The Mana Bar's Custom Text: a box under each text's Shows. While it has
-- text, that text shows instead of Shows, its {tokens} filled in: {mana} {max} {percent} {missing} {mp5}, each written
-- as its Shows choice writes it (owner 12-06: "USE THE SAME FUCKING CODE YOU WERE USING FOR THE SHOW DROP DOWNS");
-- with {missing}, the text fades out at full mana as Mana Missing does, on WoW: Forever too (a secret value there).
local SP = ShamanPower
local MB = SP.MANA_BAR
if not (MB and SP.UpdateManaBar) then skip("no Mana Bar here (not a shaman?)") end

local was = { power = UnitPower, max = UnitPowerMax, pct = UnitPowerPercent, missing = UnitPowerMissing, mb = SP.opt.manaBar,
	regen = GetManaRegen, su = C_StringUtil }
local cur, max = 8000, 8000
UnitPower = function() return cur end
UnitPowerMax = function() return max end
GetManaRegen = function() return 4, 1 end   -- (20 mp5; 5 while the five-second rule runs)

SP.opt.manaBar = { enabled = true }
SP:UpdateManaBar()
local f = MB.f
check("the bar shows", f and f:IsShown())
if not (f and f:IsShown()) then finish() return end

-- the page: Shows as it was, the box right under it, in both texts
local page = SP.options.args.fluffy.args.manabar_page
local rows = page and page.args or {}
for i = 1, 2 do
	local show, box = rows["t" .. i .. "show"], rows["t" .. i .. "custom"]
	check("text " .. i .. ": Shows is still there", show and show.type == "select" and show.name == "Shows")
	local n = 0
	for _ in pairs(show and show.values or {}) do n = n + 1 end
	checkEq("text " .. i .. ": Shows keeps all its choices", n, #MB.SHOWS)
	check("text " .. i .. ": a Custom Text box", box and box.type == "input" and box.name == "Custom Text")
	checkEq("text " .. i .. ": empty to start", box and box.get(), "")
end
checkEq("text 1 unchanged while its box is empty", f.text[1]:GetText(), "8000 / 8000")

local function type1(s) rows.t1custom.set(nil, s) end

-- the tokens
cur = 1200
type1("{mana} / {max} ({percent})")
checkEq("saved in the profile", SP.opt.manaBar.text1.custom, "{mana} / {max} ({percent})")
checkEq("Shows itself untouched", MB.TextOpt(1, "show"), "curmax")
checkEq("{mana} / {max} ({percent})", f.text[1]:GetText(), "1200 / 8000 (15%)")
type1("{missing}")
checkEq("{missing}", f.text[1]:GetText(), "-6800")
checkEq("{missing}: shown while mana is missing", f.text[1]:GetAlpha(), 1)
type1("{mana} {missing}")
checkEq("{mana} {missing}, down 6800", f.text[1]:GetText(), "1200 -6800")
cur = 8000
MB.Paint()
checkEq("with {missing} at full mana: the text fades out, as Mana Missing", f.text[1]:GetAlpha(), 0)
SP.opt.manaBar.text2 = { show = "missing" }
MB.Paint()
checkEq("(Mana Missing itself at full mana: the same)", f.text[2]:GetAlpha(), 0)
SP.opt.manaBar.text2 = nil
cur = 1200
MB.Paint()
checkEq("down again: back", f.text[1]:GetAlpha(), 1)
cur = 8000
type1("{FOO} {Mana} 100% done")
checkEq("not a token: as typed; any case", f.text[1]:GetText(), "{FOO} 8000 100% done")
checkEq("no {missing}: no fade at full mana", f.text[1]:GetAlpha(), 1)
type1("Mana")
checkEq("no token at all: the words", f.text[1]:GetText(), "Mana")

-- {mp5}: as Regen per 5 Seconds, live with the five-second rule
type1("{mp5}")
checkEq("{mp5}", f.text[1]:GetText(), "+20 mp5")
MB.Spent()
checkEq("{mp5} in the five-second rule", f.text[1]:GetText(), "+5 mp5")
check("{mp5}: it keeps drawing while the rule runs", MB.Running() == true)
__sim.advance(6)
MB.OnUpdate(nil, 0.2)
checkEq("{mp5} after the rule", f.text[1]:GetText(), "+20 mp5")
SP.opt.manaBar.text2 = { show = "regen5" }
MB.Paint()
checkEq("(Regen per 5 Seconds itself: the same)", f.text[2]:GetText(), "+20 mp5")
SP.opt.manaBar.text2 = nil
MB.spentAt = nil

-- empty again: Shows
type1("   ")
checkEq("only spaces: nothing saved", SP.opt.manaBar.text1.custom, nil)
checkEq("only spaces: Shows again", f.text[1]:GetText(), "8000 / 8000")

-- the second text: Shows says Nothing, the box wins, and its spot, size etc. can be set
check("second text: Nothing, hidden", not f.text[2]:IsShown())
local spotOff = rows.t2spot.disabled
check("second text: Nothing: Spot grayed", spotOff() == true)
rows.t2custom.set(nil, "{percent}")
check("second text: the box shows it over Nothing", f.text[2]:IsShown() and f.text[2]:GetText() == "100%", tostring(f.text[2]:GetText()))
check("second text: Spot can be set", spotOff() == false)
rows.t2custom.set(nil, "")
check("second text: emptied, Nothing again", not f.text[2]:IsShown())

-- WoW: Forever: your mana is a secret value, in a fight and out of one
local CU = C_CurveUtil
if SPCompat.FOREVER and issecretvalue and CU and CU.CreateCurve then
	-- (as mana_bar.lua: the game's Step is 1, the sim stubs an Enum it doesn't know)
	local wasCurveType = rawget(Enum, "LuaCurveType")
	rawset(Enum, "LuaCurveType", { Linear = 0, Step = 1, Cosine = 2, Cubic = 3 })
	MB.pct, MB.lowSig, MB.underAt = nil, nil, nil
	local secretMana, secretMissing = __sim.secret("mana"), __sim.secret("missing")
	local p = 1200 / 8000
	UnitPower = function() return secretMana end
	UnitPowerPercent = function(_, _, _, curve) if curve then return curve:Evaluate(p) end return p end
	UnitPowerMissing = function() return secretMissing end
	type1("{mana} / {max} {missing}")
	local ok, err = pcall(MB.Paint)
	check("secret mana: no error", ok, tostring(err))
	checkEq("secret mana: drawn by the game, as the Shows choices", f.text[1]:GetText(), "<secret mana> / 8000 -<secret missing>")
	checkEq("secret mana, mana missing: shown", f.text[1]:GetAlpha(), 1)
	p = 1
	MB.Paint()
	checkEq("secret mana at full: the text fades out through the game's curve, as Mana Missing", f.text[1]:GetAlpha(), 0)
	p = 1200 / 8000
	type1("{mp5}")
	GetManaRegen = function() return __sim.secret("regen"), __sim.secret("regen") end
	ok, err = pcall(MB.Paint)
	check("{mp5} while the game hides your regen: no error, blank", ok and f.text[1]:GetText() == "", tostring(err) .. " " .. tostring(f.text[1]:GetText()))
	rawset(Enum, "LuaCurveType", wasCurveType)
	MB.pct, MB.lowSig, MB.underAt = nil, nil, nil
end

UnitPower, UnitPowerMax, UnitPowerPercent, UnitPowerMissing = was.power, was.max, was.pct, was.missing
GetManaRegen, C_StringUtil = was.regen, was.su
SP.opt.manaBar = was.mb
SP:UpdateManaBar()
finish()
