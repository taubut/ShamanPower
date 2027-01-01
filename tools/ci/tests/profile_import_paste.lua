-- client: both
-- (3.0.9.26, Remthugga on Discord forever-general 12-03 / 12-04: "is anyone else having a hard time importing a
-- profile, it wont let me paste", with a long shared profile code) Profiles > Import as New Profile: the paste box
-- is one line tall until it holds text, so a click anywhere in its frame puts the cursor in it (before, after a
-- click in the name box, a click in the big empty box went nowhere and Ctrl+V landed in the name box). A code with
-- line breaks or spaces in it (copied out of chat, a phone or a text file) still imports. What Export gives, Import
-- takes back.
local SP = ShamanPower
local db = SP.db
if not (SP.ShowImportDialog and SP.ShowExportDialog and SP.DecodeShare) then skip("no Profiles import here") end
local start = db:GetCurrentProfile()
local made = {}

-- A code at least as long as the one Remthugga tried (15,106 letters): this profile plus filler that doesn't
-- compress. (That code has players' names in it, so it never goes in the repo: `--pre-lua
-- '__sim.importCode = "SP1:..."'` runs this test with it.)
local seed = 12345
local function rnd(n) seed = (seed * 16807) % 2147483647 return seed % n end
local LETTERS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local filler = {}
for i = 1, 900 do
	local t = {}
	for j = 1, 24 do local k = rnd(52) + 1 t[j] = LETTERS:sub(k, k) end
	filler[i] = table.concat(t)
end
SP.opt.spciImportFiller = filler
local code = __sim.importCode or SP:ExportCurrentProfile()
SP.opt.spciImportFiller = nil
check("(a code as long as the one Remthugga tried)", type(code) == "string" and #code >= 15106, code and #code)

-- the box
SP:ShowImportDialog()
__sim.advance(0.1)
local dlg = _G.ShamanPowerImportDialog
local edit, scroll = dlg and dlg.edit, dlg and dlg.scroll
check("the Import dialog opens", dlg and dlg:IsShown() and edit ~= nil)
if not edit then finish() return end
check("it opens ready to paste", edit:HasFocus())

-- the name box takes the cursor, then a click in the big empty part of the code box brings it back there
edit:ClearFocus()
dlg.nameBox:SetFocus()
check("(the cursor is in the name box)", not edit:HasFocus())
local down = scroll:GetScript("OnMouseDown")
check("the code box's frame takes a click", scroll:IsMouseEnabled() and down ~= nil)
if down then down(scroll, "LeftButton") end
check("a click anywhere in the code box: the cursor is in it, ready for Ctrl+V", edit:HasFocus())
dlg.nameBox:ClearFocus()

-- the long code, pasted and imported with the dialog's own button
edit:Insert(code)
local payload = SP:DecodeShare(edit:GetText())
check("it decodes", type(payload) == "table" and type(payload.profile) == "table")
dlg.nameBox:SetText("SPCI Long")
__sim.click("Import", dlg)
__sim.advance(0.5)
local now = db:GetCurrentProfile()
made[#made + 1] = now
check("imported: the new profile is in use", now:find("^SPCI Long") ~= nil, now)
if payload and payload.profile then
	local same, diff = 0, {}
	for k, v in pairs(payload.profile) do
		if type(v) ~= "table" then
			if SP.opt[k] == v then same = same + 1 else diff[#diff + 1] = k end
		end
	end
	check("every plain setting in the code is in the profile", #diff == 0 and same > 0, table.concat(diff, ", "))
end
-- the same code with line breaks every 80 letters and spaces around (copied from a wrapped chat line or a phone)
local wrapped = "  " .. code:gsub("(" .. ("."):rep(80) .. ")", "%1\r\n") .. " \n"
check("with line breaks: it decodes", SP:DecodeShare(wrapped) ~= nil)
local ok2, name2 = SP:ImportShare(wrapped, "newProfile", "SPCI Long Wrapped")
__sim.advance(0.3)
if name2 then made[#made + 1] = name2 end
check("with line breaks: it imports", ok2 == true, tostring(name2))
if dlg:IsShown() then dlg:Hide() end
if _G.ShamanPowerReloadPrompt then _G.ShamanPowerReloadPrompt:Hide() end

-- Export gives what Import takes back: the long profile just imported, out and in again
local out = SP:ExportCurrentProfile()
check("Export gives a code", type(out) == "string" and out:sub(1, 4) == "SP1:")
SP:ShowExportDialog(out, "copy this code")
__sim.advance(0.1)
local ex = _G.ShamanPowerExportDialog
if ex then ex:Hide() end
local before = SP:DecodeShare(out)
local ok3, name3 = SP:ImportShare(ex and ex.edit:GetText() or out, "newProfile", "SPCI Round Trip")
__sim.advance(0.3)
if name3 then made[#made + 1] = name3 end
check("Export -> Import: it imports", ok3 == true, tostring(name3))
local after = ok3 and SP:DecodeShare(SP:ExportCurrentProfile())
if before and after then
	local diff = {}
	for k, v in pairs(before.profile) do
		if type(v) ~= "table" and after.profile[k] ~= v then diff[#diff + 1] = k end
	end
	check("Export -> Import: the same settings come back", #diff == 0, table.concat(diff, ", "))
end

-- a bad paste still says why
local okBad, why = SP:ImportShare("hello", "newProfile", "SPCI Bad")
check("not a code: refused, with the reason", okBad == nil and tostring(why):find("not a ShamanPower setup code", 1, true) ~= nil, tostring(why))
local okCut, why2 = SP:ImportShare(out:sub(1, math.floor(#out / 2)), "newProfile", "SPCI Cut")
check("half a code: refused, with the reason", okCut == nil and tostring(why2):find("damaged or incomplete", 1, true) ~= nil, tostring(why2))

-- put back
db:SetProfile(start)
__sim.advance(0.3)
for _, n in ipairs(made) do pcall(db.DeleteProfile, db, n, true) end
finish()
