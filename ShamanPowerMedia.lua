-- ============================================================================
-- Fonts and sounds that ship with ShamanPower, registered with LibSharedMedia
-- so they appear in every font and sound list (ShamanPower's and any other
-- addon's that reads LibSharedMedia). Fonts: SIL Open Font License, see
-- Media/Fonts. Sounds: made for ShamanPower.
-- ============================================================================

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if not LSM then return end

local FONTS = "Interface\\AddOns\\ShamanPower\\Media\\Fonts\\"
local SOUNDS = "Interface\\AddOns\\ShamanPower\\Media\\Sounds\\"
-- LibSharedMedia offers only faces that contain this client's alphabet.
-- Fira Sans and Russo One also contain Cyrillic; none contain Chinese or Korean.
local LATIN = LSM.LOCALE_BIT_western
local CYRILLIC = LATIN + LSM.LOCALE_BIT_ruRU

for name, file in pairs({
	["Barlow Condensed"]     = "BarlowCondensed-SemiBold.ttf",
	["Bebas Neue"]           = "BebasNeue-Regular.ttf",
	["Black Ops One"]        = "BlackOpsOne-Regular.ttf",
	["Chakra Petch"]         = "ChakraPetch-SemiBold.ttf",
	["Fira Sans"]            = "FiraSans-SemiBold.ttf",
	["Oxanium"]              = "Oxanium-SemiBold.ttf",
	["Rajdhani"]             = "Rajdhani-SemiBold.ttf",
	["Russo One"]            = "RussoOne-Regular.ttf",
	["Saira Semi Condensed"] = "SairaSemiCondensed-SemiBold.ttf",
	["Teko"]                 = "Teko-Medium.ttf",
}) do
	local mask = LATIN
	if name == "Fira Sans" or name == "Russo One" then mask = CYRILLIC end
	LSM:Register("font", name, FONTS .. file, mask)
end

-- Bar textures from WeakAuras (Media/Textures). The first four carry the names
-- WeakAuras registers them under, so a player running both sees each once.
local TEXTURES = "Interface\\AddOns\\ShamanPower\\Media\\Textures\\"
for name, file in pairs({
	["Clean"]          = "Statusbar_Clean.blp",
	["Stripes"]        = "Statusbar_Stripes.blp",
	["Thick Stripes"]  = "Statusbar_Stripes_Thick.blp",
	["Thin Stripes"]   = "Statusbar_Stripes_Thin.blp",
	["Diagonal Stripes"] = "stripe-bar.tga",
	["Striped"]        = "StripedTexture.tga",
}) do
	LSM:Register("statusbar", name, TEXTURES .. file)
end

for name, file in pairs({
	["ShamanPower: Totem Chime"] = "ShamanPower-Totem-Chime.ogg",
	["ShamanPower: Shield Pop"]  = "ShamanPower-Shield-Pop.ogg",
	["ShamanPower: Ready Ping"]  = "ShamanPower-Ready-Ping.ogg",
	["ShamanPower: War Horn"]    = "ShamanPower-War-Horn.ogg",
	["ShamanPower: Water Drop"]  = "ShamanPower-Water-Drop.ogg",
	["ShamanPower: Earth Thud"]  = "ShamanPower-Earth-Thud.ogg",
	["ShamanPower: Thunder"]     = "ShamanPower-Thunder.ogg",
}) do
	LSM:Register("sound", name, SOUNDS .. file)
end

-- ============================================================================
-- (3.0.9.20, LuVaN, Dibul and others on Discord) Custom Sounds: the player's own sound files, from a folder of their
-- own beside ShamanPower's (an update replaces ShamanPower's folder; theirs is never touched), each added once under
-- the name they choose (General > Custom Sounds, ShamanPowerOptions.lua). Each goes into LibSharedMedia under that
-- name, so every sound list has it and it plays the way every other sound there does (GetSoundFile ->
-- PlaySoundWithVolume). Kept account-wide (db.global.customSounds = { { file = , name = }, ... }): the folder is the
-- same for every character.
-- WoW lets an addon neither list a folder nor tell a file is there by its path (GetFileIDFromPath is nil for
-- these: measured on Forever 11-25), and it sees a file only from the game's next start. Starting a file and
-- stopping it straight away tells one that's there from one that isn't, without a sound (measured 11-25: nothing
-- heard, PlaySoundFile answered true and a handle; a missing file answers nil).
-- ============================================================================
local SP = ShamanPower
SP.CUSTOM_SOUND_DIR = "Interface\\AddOns\\ShamanPower_MySounds\\"
local EXTS = { ".ogg", ".mp3" }

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- what the player typed (a file name, a name without .ogg, or the whole path from Explorer) -> the file name inside
-- the folder (subfolders kept, "\" between them)
function SP:CustomSoundFile(typed)
	local f = trim(typed):gsub("/", "\\"):gsub("^\"", ""):gsub("\"$", "")
	local at = f:lower():find("shamanpower_mysounds\\", 1, true)
	if at then f = f:sub(at + #"shamanpower_mysounds\\") end
	return (f:gsub("^\\+", ""))
end

-- the name it goes by when none is typed: the file's own name, without folders or .ogg/.mp3
function SP:CustomSoundDefaultName(file)
	local base = tostring(file or ""):match("([^\\]+)$") or ""
	return (base:gsub("%.[oO][gG][gG]$", ""):gsub("%.[mM][pP]3$", ""))
end

-- true: the file is there; false: it isn't; nil: can't tell (all game sound off: nothing plays, so nothing answers)
-- WoW: Forever asks the game straight out (C_UIFileAsset.IsKnownFile: measured 11-25 on the owner's client, true for
-- a file in ShamanPower_MySounds, false for a missing one); it's also what LibSharedMedia's Forever copy asks before
-- it takes a sound. Elsewhere (not measured there) the file is started and stopped at once.
local fileAsset = _G.C_UIFileAsset
local isKnown = SPCompat and SPCompat.FOREVER and fileAsset and fileAsset.IsKnownFile
local function probe(path)
	if isKnown then
		local ok, known = pcall(isKnown, path)
		return ok and known == true
	end
	if GetCVar and GetCVar("Sound_EnableAllSound") == "0" then return nil end
	local ok, willPlay, handle = pcall(PlaySoundFile, path, "Master")
	if not ok then return false end
	if handle and StopSound then StopSound(handle) end
	return willPlay and true or false
end

-- the full path of an entry's file and whether it's there (a name typed without .ogg or .mp3 tries both)
function SP:CustomSoundFind(file)
	local base = SP.CUSTOM_SOUND_DIR .. file
	local lower = file:lower()
	if lower:sub(-4) == ".ogg" or lower:sub(-4) == ".mp3" then return base, probe(base) end
	local unknown
	for _, ext in ipairs(EXTS) do
		local found = probe(base .. ext)
		if found then return base .. ext, true end
		if found == nil then unknown = true end
	end
	if unknown then return base .. EXTS[1], nil end   -- (game sound off: can't tell)
	return base .. EXTS[1], false
end

local function list()
	local g = SP.db and SP.db.global
	if not g then return nil end
	g.customSounds = g.customSounds or {}
	return g.customSounds
end
function SP:CustomSounds() return list() or {} end

-- each entry's state this session: "found", "missing", "unknown" (sound off), "taken" (another addon's sound has that
-- name), "reload" (this name held another file of yours earlier this session: the new one from the next /reload)
SP.customSoundState = SP.customSoundState or {}
local ours = {}   -- name -> path, what this session put into LibSharedMedia

local function register(e)
	local path, found = SP:CustomSoundFind(e.file)
	local state
	if found == false then
		state = "missing"
	else
		local have = LSM:Fetch("sound", e.name, true)
		if have == nil then
			LSM:Register("sound", e.name, path)
			ours[e.name] = path
			state = found and "found" or "unknown"
		elseif have == path and ours[e.name] then
			state = found and "found" or "unknown"
		elseif ours[e.name] then
			state = "reload"
		else
			state = "taken"
		end
	end
	SP.customSoundState[e.name] = state
	return state
end

function SP:RegisterCustomSounds()
	local L = list()
	if not L then return end
	for _, e in ipairs(L) do
		if type(e) == "table" and type(e.file) == "string" and type(e.name) == "string" then register(e) end
	end
end

-- Add Sound: true, its state; or false and why (said in the player's words)
function SP:AddCustomSound(typedFile, typedName)
	local L = list()
	if not L then return false, "Your settings aren't loaded yet." end
	local file = self:CustomSoundFile(typedFile)
	if file == "" then return false, "Type the sound's file name first, like airhorn.ogg." end
	local name = trim(typedName)
	if name == "" then name = self:CustomSoundDefaultName(file) end
	if name == "" then return false, "Type a name for the sound." end
	for _, e in ipairs(L) do
		if e.name:lower() == name:lower() then return false, "You already have a sound called " .. e.name .. "." end
	end
	if LSM:Fetch("sound", name, true) ~= nil and not ours[name] then
		return false, "Another sound is already called " .. name .. ". Pick another name."
	end
	local e = { file = file, name = name }
	L[#L + 1] = e
	return true, register(e)
end

-- Remove: gone from the list; the sound lists let go of it at the next /reload (a sound can't be taken back out
-- of them before that)
function SP:RemoveCustomSound(index)
	local L = list()
	local e = L and L[index]
	if not e then return false end
	table.remove(L, index)
	SP.customSoundState[e.name] = nil
	return true
end

-- ============================================================================
-- (3.0.9.26, Xuei on Discord 12-02: "custom images for the windfury proc icon") Your Pictures: the player's own picture
-- files, the way Custom Sounds works: a folder of their own beside ShamanPower's (ShamanPower_MyPictures; an update
-- never touches it), each added once by its file name under the name they choose (Windfury Proc's page, Icon: Your
-- Own Picture, ShamanPowerOptions.lua). Kept account-wide (db.global.customPictures = { { file = , name = }, ... }).
-- The game draws .tga and .blp pictures from an addon folder (ShamanPower's own pictures are .tga); it sees a new
-- file only from the game's next start. C_UIFileAsset.IsKnownFile says whether a file is there (both clients' API;
-- measured on Forever for sounds 11-25); it never reads the picture, so a file it can't draw would still count as
-- there: only .tga and .blp are taken (other picture types are not proven to draw: never a blank square on a proc),
-- and a picture is shown only once its file is found.
-- ============================================================================
SP.CUSTOM_PICTURE_DIR = "Interface\\AddOns\\ShamanPower_MyPictures\\"
local PICTURE_EXTS = { ".tga", ".blp" }
local OTHER_PICTURES = { png = true, jpg = true, jpeg = true, bmp = true, gif = true, webp = true, dds = true, tif = true, tiff = true }

-- what the player typed (a file name, a name without .tga, or the whole path from Explorer) -> the file name inside
-- the folder (subfolders kept, "\" between them)
function SP:CustomPictureFile(typed)
	local f = trim(typed):gsub("/", "\\"):gsub("^\"", ""):gsub("\"$", "")
	local at = f:lower():find("shamanpower_mypictures\\", 1, true)
	if at then f = f:sub(at + #"shamanpower_mypictures\\") end
	return (f:gsub("^\\+", ""))
end

-- the name it goes by when none is typed: the file's own name, without folders or its ending (.tga, .blp ...)
function SP:CustomPictureDefaultName(file)
	local base = tostring(file or ""):match("([^\\]+)$") or ""
	return (base:gsub("%.%w+$", ""))
end

-- true: the file is there; false: it isn't; nil: can't tell (no way to ask on this client)
local function pictureKnown(path)
	if not (fileAsset and fileAsset.IsKnownFile) then return nil end
	local ok, known = pcall(fileAsset.IsKnownFile, path)
	if not ok then return nil end
	return known == true
end

-- the file's ending, lower case: "tga" / "blp"; "other" (a picture type that isn't taken); nil (none, or not a picture's)
local function pictureEnding(file)
	local ext = tostring(file or ""):match("%.(%w+)$")
	ext = ext and ext:lower()
	if ext == "tga" or ext == "blp" then return ext end
	if ext and OTHER_PICTURES[ext] then return "other" end
	return nil
end

-- the full path of an entry's file and whether it's there (a name typed with no ending tries .tga, then .blp)
function SP:CustomPictureFind(file)
	local base = SP.CUSTOM_PICTURE_DIR .. file
	local ending = pictureEnding(file)
	if ending == "other" then return base, false end
	if ending then return base, pictureKnown(base) end
	local unknown
	for _, ext in ipairs(PICTURE_EXTS) do
		local found = pictureKnown(base .. ext)
		if found then return base .. ext, true end
		if found == nil then unknown = true end
	end
	if unknown then return base .. PICTURE_EXTS[1], nil end
	return base .. PICTURE_EXTS[1], false
end

local function pictures()
	local g = SP.db and SP.db.global
	if not g then return nil end
	g.customPictures = g.customPictures or {}
	return g.customPictures
end
function SP:CustomPictures() return pictures() or {} end

-- each picture's state this session ("found", "missing", "unknown": can't tell) and its full path, by name; read
-- once at login and when one is added, so a proc in a fight only looks it up
SP.customPictureState = SP.customPictureState or {}
local picturePath = {}

local function checkPicture(e)
	local path, found = SP:CustomPictureFind(e.file)
	local state = "unknown"
	if found == true then state = "found" elseif found == false then state = "missing" end
	SP.customPictureState[e.name] = state
	picturePath[e.name] = path
	return state
end

function SP:CheckCustomPictures()
	local L = pictures()
	if not L then return end
	for _, e in ipairs(L) do
		if type(e) == "table" and type(e.file) == "string" and type(e.name) == "string" then checkPicture(e) end
	end
end

-- a picture's full path by its name; nil: no such picture, or its file isn't found (never a blank square)
function SP:CustomPicturePath(name)
	if type(name) ~= "string" then return nil end
	if SP.customPictureState[name] ~= "found" then return nil end
	return picturePath[name]
end

-- Add Picture: true, its state; or false and why (said in the player's words)
function SP:AddCustomPicture(typedFile, typedName)
	local L = pictures()
	if not L then return false, "Your settings aren't loaded yet." end
	local file = self:CustomPictureFile(typedFile)
	if file == "" then return false, "Type the picture's file name first, like wolf.tga." end
	if pictureEnding(file) == "other" then
		return false, "ShamanPower takes .tga and .blp pictures. Save it as .tga and add it again."
	end
	local name = trim(typedName)
	if name == "" then name = self:CustomPictureDefaultName(file) end
	if name == "" then return false, "Type a name for the picture." end
	for _, e in ipairs(L) do
		if type(e) == "table" and type(e.name) == "string" and e.name:lower() == name:lower() then
			return false, "You already have a picture called " .. e.name .. "."
		end
	end
	local e = { file = file, name = name }
	L[#L + 1] = e
	return true, checkPicture(e)
end

-- Remove: gone from the list (the file in the folder stays)
function SP:RemoveCustomPicture(index)
	local L = pictures()
	local e = L and L[index]
	if not e then return false end
	table.remove(L, index)
	SP.customPictureState[e.name] = nil
	picturePath[e.name] = nil
	return true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	SP:RegisterCustomSounds()
	SP:CheckCustomPictures()
end)
