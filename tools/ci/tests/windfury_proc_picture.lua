-- client: both
-- (3.0.9.26, Xuei on Discord 12-02: "curious as if theres a way to add custom images for the windfury proc icon when
-- it hits") Windfury Proc > Appearance > Icon: The Proc's Icon (today's, the start), A WoW Icon (Pick an Icon: the
-- icon picker), or Your Own Picture: picture files from the player's own folder, ShamanPower_MyPictures, each added
-- by its file name under the name they choose, the way General > Custom Sounds adds sounds. The proc shows the pick
-- for both procs; a picture whose file isn't there, or that was removed, falls back to the proc's own icon. The
-- pictures' list itself (ShamanPowerMedia.lua) is on both clients; the Windfury Proc page only on WoW: Forever.
local SP = ShamanPower
local DIR = "Interface\\AddOns\\ShamanPower_MyPictures\\"

-- what WoW knows is there: our own list, so the test decides
local known, asked = {}, 0
local realKnown = C_UIFileAsset and C_UIFileAsset.IsKnownFile
if C_UIFileAsset then
	C_UIFileAsset.IsKnownFile = function(path) asked = asked + 1 return known[path] == true end
end
local g = SP.db.global
local keepPictures = g.customPictures
g.customPictures = {}

-- the file name the player types
checkEq("folder", SP.CUSTOM_PICTURE_DIR, DIR)
checkEq("a plain file name", SP:CustomPictureFile("  wolf.tga "), "wolf.tga")
checkEq("a whole pasted path: the part inside the folder",
	SP:CustomPictureFile("C:\\Games\\World of Warcraft\\_forever_\\Interface\\AddOns\\ShamanPower_MyPictures\\wolves\\grey.tga"), "wolves\\grey.tga")
checkEq("forward slashes and quotes too", SP:CustomPictureFile("\"D:/WoW/Interface/AddOns/ShamanPower_MyPictures/wolf.blp\""), "wolf.blp")
checkEq("the name it goes by: the file's own, no folder, no ending", SP:CustomPictureDefaultName("wolves\\grey.tga"), "grey")

-- adding
local ok, why = SP:AddCustomPicture("", "")
check("no file name: refused, and says why", ok == false and type(why) == "string" and why:find("file name") ~= nil)
known[DIR .. "wolf.tga"] = true
local st
ok, st = SP:AddCustomPicture("wolf", "")
check("a name with no ending: found as .tga", ok == true and st == "found")
checkEq("named after the file", g.customPictures[1] and g.customPictures[1].name, "wolf")
checkEq("its path", SP:CustomPicturePath("wolf"), DIR .. "wolf.tga")
ok, why = SP:AddCustomPicture("wolf.tga", "WOLF")
check("a name already used (any case): refused", ok == false and why:find("already") ~= nil)
known[DIR .. "storm.blp"] = true
ok, st = SP:AddCustomPicture("storm", "Big Storm")
check("a name with no ending: found as .blp", ok == true and st == "found" and SP:CustomPicturePath("Big Storm") == DIR .. "storm.blp")
ok, st = SP:AddCustomPicture("gone.tga", "Gone")
check("a file that isn't there: added, said missing", ok == true and st == "missing")
check("a missing file has no path (the proc keeps its own icon)", SP:CustomPicturePath("Gone") == nil)
check("no such picture: no path", SP:CustomPicturePath("Nope") == nil)
-- only .tga and .blp: other picture types aren't proven to draw (never a blank square on a proc)
known[DIR .. "cat.png"] = true
ok, why = SP:AddCustomPicture("cat.png", "Cat")
check("a .png: refused, says to save it as .tga", ok == false and why:find("%.tga and %.blp") ~= nil and why:find("Save it as %.tga") ~= nil)
ok, why = SP:AddCustomPicture("cat.JPG", "")
check("a .jpg (any case): refused", ok == false)
-- a file that can't be checked (no way to ask): never shown
local keepAsk = C_UIFileAsset and C_UIFileAsset.IsKnownFile
if C_UIFileAsset then C_UIFileAsset.IsKnownFile = nil end
ok, st = SP:AddCustomPicture("maybe.tga", "Maybe")
check("can't be checked: added as unknown", ok == true and st == "unknown")
check("can't be checked: no path (the proc keeps its own icon)", SP:CustomPicturePath("Maybe") == nil)
if C_UIFileAsset then C_UIFileAsset.IsKnownFile = keepAsk end
table.remove(g.customPictures)   -- (Maybe off the list again)

if not SPCompat.FOREVER then
	check("Anniversary: no Windfury Proc page", SP.options.args.fluffy.args.windfuryproc_section == nil)
	g.customPictures = keepPictures
	if C_UIFileAsset then C_UIFileAsset.IsKnownFile = realKnown end
	finish()
	return
end

local W = __sim.W
local sv = ShamanPowerWindfuryProcDB
check("the module is loaded", SP.WindfuryProcLoaded == true and type(sv) == "table")
if type(sv) ~= "table" then finish() return end
local keep = {}
for k, v in pairs(sv) do keep[k] = v end
local f = _G.ShamanPowerWindfuryProcFrame
local args = SP.options.args.fluffy.args.windfuryproc_section.args
local function setting(key, ...) args[key].set(nil, ...) end
local function proc(id) W.fireEvent("SPELL_UPDATE_COOLDOWN", id) end
local function tex(id) return C_Spell.GetSpellTexture(id) end
local function trimmed() local l, _, t = f.icon:GetTexCoord() return math.abs(l - 0.08) < 0.001 and math.abs(t - 0.08) < 0.001 end
local function whole() local l, _, t = f.icon:GetTexCoord() return l == 0 and t == 0 end
local realPlay = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() end

-- the row: Appearance, right under Display Mode
local row = args.wf_icon_source
check("Icon is on the page", row ~= nil)
if not row then finish() return end
checkEq("its name", row.name, "Icon")
check("under Display Mode, above Icon Size", row.order > args.wf_display_mode.order and row.order < args.wf_icon_size.order)
checkEq("its choices", row.values.proc .. "|" .. row.values.wow .. "|" .. row.values.own, "The Proc's Icon|A WoW Icon|Your Own Picture")
checkEq("starts on the proc's own icon", row.get(), "proc")
check("Pick an Icon hidden to start", args.wf_icon_wow.hidden() == true)
local function picRowsHidden()
	for _, k in ipairs({ "wf_icon_picture", "wf_header_pic_folder", "wf_pic_about", "wf_pic_path", "wf_pic_copy", "wf_pic_restart",
		"wf_header_pic_add", "new_pic_file", "new_pic_name", "new_pic_go", "wf_header_pic_yours" }) do
		if args[k].hidden() ~= true then return false, k end
	end
	return true
end
local function picRowsShown()
	for _, k in ipairs({ "wf_icon_picture", "wf_header_pic_folder", "wf_pic_about", "wf_pic_path", "wf_pic_copy", "wf_pic_restart",
		"wf_header_pic_add", "new_pic_file", "new_pic_name", "new_pic_go", "wf_header_pic_yours" }) do
		if args[k].hidden() ~= false then return false, k end
	end
	return true
end
check("Picture and the folder rows hidden to start", picRowsHidden())
-- no child groups: three would turn the page into tabs
local groups = 0
for _, a in pairs(args) do if type(a) == "table" and a.type == "group" then groups = groups + 1 end end
checkEq("no child groups on the page", groups, 0)

-- today's look, untouched
setting("wf_enabled", true)
proc(439440)
check("The Proc's Icon: Windfury Weapon's icon, trimmed", f.icon:GetTexture() == tex(8232) and trimmed())
__sim.advance(2)
proc(10610)
check("The Proc's Icon: Windfury Totem's icon", f.icon:GetTexture() == tex(8512))
__sim.advance(2)

-- A WoW Icon
setting("wf_icon_source", "wow")
check("A WoW Icon: Pick an Icon shows", args.wf_icon_wow.hidden() == false)
proc(439440)
check("A WoW Icon, none picked yet: the proc's own icon", f.icon:GetTexture() == tex(8232))
__sim.advance(2)
local realPicker = SP.OpenIconPicker
local pickerCurrent
SP.OpenIconPicker = function(_, cur, cb) pickerCurrent = cur and cur.icon cb(135990) end
args.wf_icon_wow.func()
checkEq("picked: saved", sv.iconWow, 135990)
args.wf_icon_wow.func()
checkEq("the picker opens on the icon picked before", pickerCurrent, 135990)
SP.OpenIconPicker = realPicker
proc(439440)
check("a weapon proc: the picked icon, trimmed like every icon", f.icon:GetTexture() == 135990 and trimmed())
__sim.advance(2)
proc(10610)
check("a totem proc: the picked icon too", f.icon:GetTexture() == 135990)
__sim.advance(2)

-- Your Own Picture
setting("wf_icon_source", "own")
check("Your Own Picture: Picture and the folder rows show", picRowsShown())
check("Pick an Icon hidden again", args.wf_icon_wow.hidden() == true)
local values = args.wf_icon_picture.values()
check("Picture lists your pictures by their names", values.wolf == "wolf" and values["Big Storm"] == "Big Storm" and values.Gone == "Gone")
proc(439440)
check("none picked yet: the proc's own icon", f.icon:GetTexture() == tex(8232) and trimmed())
__sim.advance(2)
setting("wf_icon_picture", "wolf")
proc(439440)
check("a weapon proc: your picture, drawn whole", f.icon:GetTexture() == DIR .. "wolf.tga" and whole())
__sim.advance(2)
proc(10610)
check("a totem proc: your picture too", f.icon:GetTexture() == DIR .. "wolf.tga")
-- switched while it shows: at once
setting("wf_icon_source", "proc")
check("switched while it shows: the proc's icon at once", f.icon:GetTexture() == tex(8512) and trimmed())
setting("wf_icon_source", "own")
check("and back: your picture at once", f.icon:GetTexture() == DIR .. "wolf.tga" and whole())
__sim.advance(2)

-- in a fight: the path is only looked up, never asked of the game
asked = 0
__sim.setCombat(true)
proc(439440)
check("in a fight: your picture", f.icon:GetTexture() == DIR .. "wolf.tga")
checkEq("in a fight: the game isn't asked about the file", asked, 0)
__sim.advance(2)
__sim.setCombat(false)

-- a picture whose file isn't there: the proc's own icon
setting("wf_icon_picture", "Gone")
proc(439440)
check("its file isn't there: the proc's own icon", f.icon:GetTexture() == tex(8232) and trimmed())
__sim.advance(2)

-- Add a Picture, from the page
args.new_pic_file.set(nil, "fox.tga")
args.new_pic_name.set(nil, "Fox")
known[DIR .. "fox.tga"] = true
args.new_pic_go.func()
checkEq("Add Picture: added under its name", g.customPictures[#g.customPictures].name, "Fox")
checkEq("Add Picture: it's the one shown now", sv.iconPicture, "Fox")
check("Add Picture: says so", args.wf_pic_said.hidden() == false and args.wf_pic_said.name():find("Added Fox") ~= nil)
check("Add Picture: the boxes empty again", args.new_pic_file.get() == "" and args.new_pic_name.get() == "")
args.new_pic_go.func()
check("Add Picture with nothing typed: says why", args.wf_pic_said.name():find("file name") ~= nil)
args.new_pic_file.set(nil, "fox.tga")
args.new_pic_name.set(nil, "fox")
args.new_pic_go.func()
check("the same name again: says why", args.wf_pic_said.name():find("already") ~= nil)
args.new_pic_file.set(nil, "")
args.new_pic_name.set(nil, "")
args.new_pic_file.set(nil, "cat.png")
args.new_pic_go.func()
check("a .png from the page: refused, says to save it as .tga", args.wf_pic_said.name():find("Save it as %.tga") ~= nil)
args.new_pic_file.set(nil, "")
check("the File Name help names the picture types", args.new_pic_file.desc:find("%.tga or %.blp") ~= nil)
setting("wf_icon_picture", "Fox")
proc(439440)
check("the added picture shows", f.icon:GetTexture() == DIR .. "fox.tga")
__sim.advance(2)

-- Your Pictures: each with Remove, under their own heading, in the list's order
local foxAt
for i, e in ipairs(g.customPictures) do if e.name == "Fox" then foxAt = i end end
local line, show, remove = args["wf_pic_p" .. foxAt], args["wf_pic_s" .. foxAt], args["wf_pic_r" .. foxAt]
check("Your Pictures lists each picture", line ~= nil and show ~= nil and remove ~= nil)
check("under Your Pictures, above Glow Effect: line, Show, Remove", line.order > args.wf_header_pic_yours.order
	and show.order > line.order and remove.order > show.order and remove.order < args.wf_header_glow.order)
check("Show and Remove side by side, as Custom Sounds' Play and Remove", show.width == 0.75 and remove.width == 0.75)
check("Show only for a picture that's found", show.disabled() == false and args["wf_pic_s3"].disabled() == true)
setting("wf_icon_picture", "wolf")
local before = 0
SP.PlaySoundWithVolume = function() before = before + 1 end
show.func()
check("Show: the alert with that picture, whatever is picked", f:IsShown() and f.icon:GetTexture() == DIR .. "fox.tga" and whole())
checkEq("Show: no sound", before, 0)
__sim.advance(2)
check("Show: gone after Time On Screen", not f:IsShown())
proc(439440)
check("then a proc: the picked picture again", f.icon:GetTexture() == DIR .. "wolf.tga")
__sim.advance(2)
SP.PlaySoundWithVolume = function() end
setting("wf_icon_picture", "Fox")
check("its line: name, file and Found", line.name():find("Fox %(fox%.tga%)") ~= nil and line.name():find("Found") ~= nil)
check("a missing one says so", args["wf_pic_p3"].name():find("Not found") ~= nil)
remove.func()
check("Remove: the list's rows follow", args["wf_pic_p" .. #g.customPictures] ~= nil and args["wf_pic_p" .. (#g.customPictures + 1)] == nil)
check("Remove: off the list", SP:CustomPicturePath("Fox") == nil)
proc(439440)
check("removed while shown on the proc: the proc's own icon", f.icon:GetTexture() == tex(8232))
__sim.advance(2)

-- the next login: a file gone from the folder is missing
setting("wf_icon_picture", "wolf")
known[DIR .. "wolf.tga"] = nil
SP:CheckCustomPictures()
proc(439440)
check("file gone at the next login: the proc's own icon", f.icon:GetTexture() == tex(8232))
__sim.advance(2)

-- Text Only: no icon, so Icon is grayed out
check("Icon Only: Icon can be changed", row.disabled() == false)
setting("wf_display_mode", "text")
check("Text Only: Icon grayed out", row.disabled() == true)
setting("wf_display_mode", "icon")

-- the page still draws with every row shown
local okOpen, err = pcall(ShamanPowerConfig.Open, ShamanPowerConfig, { "fluffy", "windfuryproc_section" })
__sim.advance(0.3)
check("the page opens", okOpen, tostring(err))
if ShamanPowerConfigUIFrame then ShamanPowerConfigUIFrame:Hide() end

-- put back
SP.PlaySoundWithVolume = realPlay
wipe(sv); for k, v in pairs(keep) do sv[k] = v end
SP:UpdateWindfuryProcAppearance()
g.customPictures = keepPictures
if C_UIFileAsset then C_UIFileAsset.IsKnownFile = realKnown end
finish()
