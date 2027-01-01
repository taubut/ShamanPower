-- "First Surname" on WoW: Forever (SPCompat.UnitName); other clients unchanged
local UnitName = (SPCompat and SPCompat.UnitName) or UnitName
local L = LibStub("AceLocale-3.0"):GetLocale("ShamanPower")

local isShaman = select(2, UnitClass("player")) == "SHAMAN"

-- Presentation only: keep each option object and its callbacks while arranging
-- a page in bands. A heading disappears when every row in its band is hidden.
function ShamanPower.OrderSettingsBands(group, bands)
	local args, used = group.args, {}
	for index, band in ipairs(bands) do
		local base, members = index * 1000, {}
		for offset, key in ipairs(band.keys) do
			local option = args[key]
			if option then
				option.order = base + offset
				if band.names and band.names[key] then option.name = band.names[key] end
				used[key], members[#members + 1] = true, key
			end
		end
		if band.header then
			local header = args[band.header] or { type = "header" }
			local previous = header.hidden
			header.name, header.order = band.name or header.name, base
			header.hidden = function(info)
				local hidden = previous
				if type(hidden) == "function" then hidden = hidden(info) end
				if hidden then return true end
				for _, key in ipairs(members) do
					local option = args[key]
					if option then
						local value = option.hidden
						if type(value) == "function" then
							local childInfo = {}
							for k, v in pairs(info or {}) do childInfo[k] = v end
							childInfo[math.max(1, #childInfo)] = key
							childInfo.option, childInfo.type, childInfo.arg = option, option.type, option.arg
							value = value(childInfo)
						end
						if not value then return false end
					end
				end
				return true
			end
			args[band.header], used[band.header] = header, true
		end
	end
	-- Replaced headings are presentation, not settings. Keep unlisted controls
	-- at the end so a later contributor is never silently lost.
	for key, option in pairs(args) do
		if not used[key] then
			if option.type == "header" then
				args[key] = nil
			else
				local previous = type(option.order) == "number" and option.order or 0
				option.order = (#bands + 1) * 1000 + previous
			end
		end
	end
end

-- Shared args table for loadouts section (rebuilt in-place by RefreshLoadoutArgs)
local loadoutArgs = {}

-- Icon choices for custom loadout icons (element icons + common totems + "None" to reset)
-- ============================================================================
-- ICON PICKER POPUP (scrollable loadout icon choices)
-- Scrollable grid of icons for choosing a loadout icon
-- ============================================================================
local ICONS_PER_ROW = 6
local ICON_SIZE = 36
local ICON_SPACING = 4
local VISIBLE_ROWS = 12
local ROW_HEIGHT = ICON_SIZE + ICON_SPACING

local allIcons = {}
local filteredIcons = {}
local iconPickerFrame = nil
local currentCallback = nil
local selectedIconIndex = nil

local function BuildIconList()
	if #allIcons > 0 then return end

	-- Try WoW API first (returns hundreds of spell/item icons)
	local macroIcons = GetMacroIcons and GetMacroIcons()
	if macroIcons then
		for i = 1, #macroIcons do
			tinsert(allIcons, macroIcons[i])
		end
	end
	local itemIcons = GetMacroItemIcons and GetMacroItemIcons()
	if itemIcons then
		for i = 1, #itemIcons do
			tinsert(allIcons, itemIcons[i])
		end
	end

	-- Fallback: shaman and general-purpose icons when the macro icon APIs return none
	if #allIcons == 0 then
		local commonIcons = {
			"Interface\\Icons\\Spell_Nature_Lightning",
			"Interface\\Icons\\Spell_Nature_ChainLightning",
			"Interface\\Icons\\Spell_Fire_FlameShock",
			"Interface\\Icons\\Spell_Nature_EarthShock",
			"Interface\\Icons\\Spell_Frost_FrostShock2",
			"Interface\\Icons\\Spell_Nature_MagicImmunity",
			"Interface\\Icons\\Ability_Shaman_Stormstrike",
			"Interface\\Icons\\Spell_Nature_LightningShield",
			"Interface\\Icons\\Spell_Fire_Volcano",
			"Interface\\Icons\\Spell_Nature_HealingWaveGreater",
			"Interface\\Icons\\Spell_Nature_StoneSkinTotem",
			"Interface\\Icons\\Spell_Fire_SearingTotem",
			"Interface\\Icons\\Spell_Nature_ManaRegenTotem",
			"Interface\\Icons\\Spell_Nature_InvisibilityTotem",
			"Interface\\Icons\\Spell_Nature_Cyclone",
			"Interface\\Icons\\Spell_Nature_EarthBindTotem",
			"Interface\\Icons\\Spell_Nature_TremorTotem",
			"Interface\\Icons\\Spell_Fire_SelfDestruct",
			"Interface\\Icons\\Spell_Nature_GroundingTotem",
			"Interface\\Icons\\Spell_Nature_Purge",
			"Interface\\Icons\\Spell_Nature_SkinofEarth",
			"Interface\\Icons\\Spell_Nature_Bloodlust",
			"Interface\\Icons\\Spell_Nature_UnyeildingStamina",
			"Interface\\Icons\\Spell_FireResistanceTotem_01",
			"Interface\\Icons\\Spell_FrostResistanceTotem_01",
			"Interface\\Icons\\Spell_Nature_NatureResistanceTotem",
			"Interface\\Icons\\Spell_Nature_WispSplode",
			"Interface\\Icons\\Spell_Fire_TotemOfWrath",
			"Interface\\Icons\\Spell_Nature_ManaTide",
			"Interface\\Icons\\Spell_Shaman_TotemRecall",
			"Interface\\Icons\\Spell_Nature_EarthElemental_Totem",
			"Interface\\Icons\\Spell_Fire_SealOfFire",
			"Interface\\Icons\\Spell_Frost_SummonWaterElemental",
			"Interface\\Icons\\Spell_Nature_Windfury",
			"Interface\\Icons\\Spell_Nature_SlowingTotem",
			"Interface\\Icons\\Spell_Nature_Brilliance",
			"Interface\\Icons\\Spell_Fire_FlameTounge",
			"Interface\\Icons\\ClassIcon_Shaman",
			"Interface\\Icons\\ClassIcon_Warrior",
			"Interface\\Icons\\ClassIcon_Paladin",
			"Interface\\Icons\\ClassIcon_Hunter",
			"Interface\\Icons\\ClassIcon_Rogue",
			"Interface\\Icons\\ClassIcon_Priest",
			"Interface\\Icons\\ClassIcon_Mage",
			"Interface\\Icons\\ClassIcon_Warlock",
			"Interface\\Icons\\ClassIcon_Druid",
			"Interface\\Icons\\Ability_ThunderBolt",
			"Interface\\Icons\\Ability_DualWield",
			"Interface\\Icons\\Ability_Warrior_BattleShout",
			"Interface\\Icons\\Achievement_PVP_A_A",
			"Interface\\Icons\\Achievement_PVP_H_H",
			"Interface\\Icons\\INV_BannerPVP_01",
			"Interface\\Icons\\INV_BannerPVP_02",
			"Interface\\Icons\\Spell_Holy_PrayerOfHealing",
			"Interface\\Icons\\INV_Misc_Head_Dragon_01",
			"Interface\\Icons\\INV_Misc_QuestionMark",
			"Interface\\Icons\\INV_Shield_06",
			"Interface\\Icons\\INV_Hammer_04",
			"Interface\\Icons\\INV_Spear_04",
			"Interface\\Icons\\Spell_Holy_MindSooth",
			"Interface\\Icons\\Ability_Parry",
			"Interface\\Icons\\Achievement_Zone_Durotar",
			"Interface\\Icons\\Achievement_Zone_ElwynnForest",
		}
		for _, icon in ipairs(commonIcons) do
			tinsert(allIcons, icon)
		end
	end

	filteredIcons = allIcons
end

-- The Config dialog and the fallback use the same lazily built catalogue.
function ShamanPower.GetLoadoutIconChoices()
	BuildIconList()
	return allIcons
end

local function UpdateVisibleButtons()
	if not iconPickerFrame then return end

	local scrollFrame = iconPickerFrame.scrollFrame
	local offset = scrollFrame:GetVerticalScroll()
	local firstVisibleRow = math.floor(offset / ROW_HEIGHT)
	local firstIconIndex = firstVisibleRow * ICONS_PER_ROW + 1

	for i, btn in ipairs(iconPickerFrame.iconButtons) do
		local iconIndex = firstIconIndex + i - 1
		if iconIndex <= #filteredIcons then
			local iconPath = filteredIcons[iconIndex]
			btn.iconIndex = iconIndex
			btn.iconPath = iconPath
			btn.icon:SetTexture(iconPath)
			if iconIndex == selectedIconIndex then
				btn.border:Show()
			else
				btn.border:Hide()
			end
			btn:Show()
		else
			btn:Hide()
		end
	end
end

local function InitializeScrollFrame()
	if not iconPickerFrame then return end
	local scrollFrame = iconPickerFrame.scrollFrame
	local numRows = math.ceil(#filteredIcons / ICONS_PER_ROW)
	local totalHeight = numRows * ROW_HEIGHT
	FauxScrollFrame_Update(scrollFrame, numRows, VISIBLE_ROWS, ROW_HEIGHT)
	UpdateVisibleButtons()
end

local function CreateIconPickerFrame()
	if iconPickerFrame then return end

	local frameWidth = ICONS_PER_ROW * (ICON_SIZE + ICON_SPACING) + 50
	local frameHeight = VISIBLE_ROWS * ROW_HEIGHT + 110

	local frame = CreateFrame("Frame", "ShamanPower_IconPicker", UIParent, "BasicFrameTemplateWithInset")
	frame:SetSize(frameWidth, frameHeight)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()

	frame.TitleText:SetText("Choose an Icon")

	-- Currently selected icon display
	local selectedBG = frame:CreateTexture(nil, "BACKGROUND")
	selectedBG:SetSize(ICON_SIZE + 8, ICON_SIZE + 8)
	selectedBG:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -35)
	selectedBG:SetColorTexture(0.2, 0.2, 0.2, 1)

	local selectedIcon = frame:CreateTexture(nil, "ARTWORK")
	selectedIcon:SetSize(ICON_SIZE, ICON_SIZE)
	selectedIcon:SetPoint("CENTER", selectedBG, "CENTER")
	frame.selectedIcon = selectedIcon

	local selectedLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	selectedLabel:SetPoint("LEFT", selectedBG, "RIGHT", 10, 0)
	selectedLabel:SetText("Selected")

	-- Container for icons (clips content)
	local iconContainer = CreateFrame("Frame", nil, frame)
	iconContainer:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -80)
	iconContainer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -35, 45)
	iconContainer:SetClipsChildren(true)
	frame.iconContainer = iconContainer

	-- Scroll frame
	local scrollFrame = CreateFrame("ScrollFrame", "ShamanPower_IconPickerScroll", frame, "FauxScrollFrameTemplate")
	scrollFrame:SetPoint("TOPLEFT", iconContainer, "TOPLEFT", 0, 0)
	scrollFrame:SetPoint("BOTTOMRIGHT", iconContainer, "BOTTOMRIGHT", -18, 0)
	frame.scrollFrame = scrollFrame

	-- Create visible icon buttons (enough for visible area + 1 row buffer)
	local numVisibleButtons = ICONS_PER_ROW * (VISIBLE_ROWS + 1)
	frame.iconButtons = {}

	for i = 1, numVisibleButtons do
		local btn = CreateFrame("Button", nil, iconContainer)
		btn:SetSize(ICON_SIZE, ICON_SIZE)

		local row = math.floor((i - 1) / ICONS_PER_ROW)
		local col = (i - 1) % ICONS_PER_ROW
		btn:SetPoint("TOPLEFT", iconContainer, "TOPLEFT", col * (ICON_SIZE + ICON_SPACING), -row * ROW_HEIGHT)

		local icon = btn:CreateTexture(nil, "ARTWORK")
		icon:SetAllPoints()
		btn.icon = icon

		local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints()
		highlight:SetColorTexture(1, 1, 1, 0.3)

		local border = btn:CreateTexture(nil, "OVERLAY")
		border:SetSize(ICON_SIZE * 1.8, ICON_SIZE * 1.8)
		border:SetPoint("CENTER")
		border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		border:SetBlendMode("ADD")
		border:Hide()
		btn.border = border

		btn:SetScript("OnClick", function(self)
			selectedIconIndex = self.iconIndex
			frame.selectedIconPath = self.iconPath
			frame.selectedIcon:SetTexture(self.iconPath)
			for _, b in ipairs(frame.iconButtons) do
				if b.iconIndex == selectedIconIndex then
					b.border:Show()
				else
					b.border:Hide()
				end
			end
			-- Apply immediately so the selection is stored even if user doesn't click Okay
			if currentCallback and frame.selectedIconPath then
				currentCallback(frame.selectedIconPath)
			end
		end)

		btn:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			local path = self.iconPath
			local name
			if type(path) == "number" then
				name = tostring(path)
			elseif type(path) == "string" then
				name = path:match("Interface\\Icons\\(.+)") or path
			else
				name = "Unknown"
			end
			GameTooltip:SetText(name)
			GameTooltip:Show()
		end)

		btn:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)

		frame.iconButtons[i] = btn
	end

	-- Scroll handler
	scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function()
			UpdateVisibleButtons()
		end)
	end)

	-- Okay button
	local okayButton = CreateFrame("Button", nil, frame, "GameMenuButtonTemplate")
	okayButton:SetSize(80, 22)
	okayButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -5, 12)
	okayButton:SetText("Okay")
	okayButton:SetScript("OnClick", function()
		if currentCallback and frame.selectedIconPath then
			currentCallback(frame.selectedIconPath)
		end
		frame:Hide()
		ShamanPower:RefreshConfig()
	end)

	-- Cancel button
	local cancelButton = CreateFrame("Button", nil, frame, "GameMenuButtonTemplate")
	cancelButton:SetSize(80, 22)
	cancelButton:SetPoint("BOTTOMLEFT", frame, "BOTTOM", 5, 12)
	cancelButton:SetText("Cancel")
	cancelButton:SetScript("OnClick", function()
		frame:Hide()
	end)

	iconPickerFrame = frame
end

function ShamanPower:OpenIconPicker(loadoutIndex, callback)
	if self.OpenConfigIconPicker then
		if iconPickerFrame then iconPickerFrame:Hide() end
		return self:OpenConfigIconPicker(loadoutIndex, callback)
	end
	BuildIconList()
	CreateIconPickerFrame()

	currentCallback = callback
	selectedIconIndex = nil

	-- Set current icon if loadout has one
	local currentIcon
	if loadoutIndex then
		local set = ShamanPower_TotemLoadouts[loadoutIndex]
		currentIcon = set and set.icon
	else
		currentIcon = ShamanPower._newLoadoutIcon
	end
	if currentIcon then
		iconPickerFrame.selectedIconPath = currentIcon
		iconPickerFrame.selectedIcon:SetTexture(currentIcon)
		-- Find the index of the current icon
		for i, icon in ipairs(filteredIcons) do
			if icon == currentIcon then
				selectedIconIndex = i
				break
			end
		end
	else
		iconPickerFrame.selectedIconPath = nil
		iconPickerFrame.selectedIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
	end

	InitializeScrollFrame()
	-- Anchor to right side of config frame as a pop-out panel
	iconPickerFrame:ClearAllPoints()
	local configFrame = _G["ShamanPowerConfigUIFrame"]
	if configFrame and configFrame:IsShown() then
		iconPickerFrame:SetPoint("TOPLEFT", configFrame, "TOPRIGHT", -2, 0)
	else
		iconPickerFrame:SetPoint("CENTER")
	end
	iconPickerFrame:Show()
	iconPickerFrame:Raise()
end

local function HasLoadoutSetControls()
	return SPCompat.FOREVER and ShamanPower.HasTotemBar and ShamanPower:HasTotemBar()
end

local PlaceLoadoutBarOptions
-- Loadouts > Loadouts (A17, 3.0.8): the page text, then Saved Loadouts: a tile per saved
-- loadout and a + (ShamanPower_Config LoadoutIcons.lua draws the row: click a loadout to switch
-- to it, right-click it for its totems, Drop All, Blizzard totem set, name, icon and Delete, drag
-- it to change its place). Each loadout's 11 to 13 rows and Create New Loadout's 7 rows went into
-- that row (its menus and its + tile); the loadouts themselves are untouched. Show Loadout Bar,
-- Move and its hint are built here and moved to the Loadout Bar tab (PlaceLoadoutBarOptions).
-- What a search finds in the Saved Loadouts row (it draws itself, so this text is never shown):
-- every word its tiles and menus draw, and the old rows' names, so a search for a setting that
-- moved into a menu lands here.
local LOADOUTS_SEARCH = "Saved Loadouts: your saved totem loadouts, each with its icon and its name. Click a loadout to"
	.. " show or hide it (Hide This Loadout, Show This Loadout), right-click it to switch to it or change it, drag it onto"
	.. " a group (Everywhere, The Molten Core, Auto Loadout Groups, Auto-Switch, zone, raid, dungeon) or to change its"
	.. " place on the loadout bar. On Entry: the first loadout in a group. Search Loadouts. Make an Auto Loadout Group,"
	.. " Change Auto Loadout Group, Delete This Group. + saves a new loadout from the totems on your bar now (Create New Loadout, Create Loadout, Loadout"
	.. " Name). Switch To This Loadout. Edit totems: Earth, Fire, Water, Air. Drop All: Leave Out Earth, Leave Out Fire,"
	.. " Leave Out Water, Leave Out Air (Exclude, leave out of Drop All and Call of the Elements). Blizzard Totem Set: Set"
	.. " Page (Call of the Ancestors, Call of the Spirits, None), Send to Set Now. Rename, Icon, Delete This Loadout."
local function RefreshLoadoutArgs()
	-- Guard: ShamanPower_TotemLoadouts may not exist yet at file load time (SavedVariable)
	if not ShamanPower_TotemLoadouts then return end
	-- the Saved Loadouts row's node is kept: the settings window knows the row by it
	local iconsNode = loadoutArgs.loadoutIcons
	-- Wipe and rebuild - preserves the table reference
	wipe(loadoutArgs)

	loadoutArgs.loadouts_desc = {
		order = 0,
		type = "description",
		name = "Save as many totem loadouts as you like. Each remembers your 4 totems and which of them Drop All leaves out."
			.. " Typing |cffffd200/spl save <name>|r saves one, |cffffd200/spl <name>|r switches to it.",
	}
	loadoutArgs.loadouts_sets_note = {
		order = 0.5,
		type = "description",
		width = "full",
		-- a loadout's menu only lists the Call spells the character knows; say why it has none
		name = function()
			local known = ShamanPower.KnownTotemSetPages and ShamanPower:KnownTotemSetPages() or {}
			if known[2] or known[3] then
				return "Blizzard's totem sets: a loadout's menu > Blizzard Totem Set puts it on Call of the Ancestors or Call of the Spirits; its bar button then casts the whole set. Call of the Elements follows your assignments while Call of the Elements Follows My Assignments is on."
			end
			return "|cffffa040Blizzard's totem sets: each loadout can be put on Call of the Ancestors (learned at level 30) or Call of the Spirits (level 40) in its menu (right-click it > Blizzard Totem Set), once your character knows one of them. Call of the Elements follows your assignments while Call of the Elements Follows My Assignments is on.|r"
		end,
		hidden = function() return not HasLoadoutSetControls() end,
	}
	loadoutArgs.remember_order = {
		order = 0.7, type = "toggle", width = "full",
		name = "Loadouts Remember the Totem Bar and Drop Order",
		desc = "On: a loadout you save from now on also keeps the order of the four element buttons on the totem bar"
			.. " (Totem Bar Order: the 1st to 4th Position dropdowns) and the order Drop All drops them in (Drop Order),"
			.. " and switching to it puts both back. Change either while a loadout is in use and that loadout keeps the"
			.. " new one (a loadout saved before you turned this on gets them that way). Off: loadouts are your four"
			.. " totems and the Drop All excludes, and neither order changes with a switch.",
		get = function() return ShamanPower.opt.loadoutsRememberOrder == true end,
		set = function(info, val)
			if val then ShamanPower.opt.loadoutsRememberOrder = true else ShamanPower.opt.loadoutsRememberOrder = nil end
			ShamanPower:UpdateLoadoutBar()   -- (the tooltips say the order again, or stop saying it)
		end,
	}
	loadoutArgs.loadoutIcons = iconsNode or { type = "description", width = "full", name = " ", desc = LOADOUTS_SEARCH }
	-- Auto Loadout Groups (3.0.9.5, sheet A79): the button that makes a group, the Call loadout buttons
	-- (WoW: Forever) and the chat line, under the Saved Loadouts row
	loadoutArgs.make_group = {
		order = 0.81, type = "execute", width = "full",
		name = "Make an Auto Loadout Group",
		desc = "A group for a zone (The Molten Core) or a kind of place (Any Raid, Any Dungeon, Any Battleground or Arena,"
			.. " Outside). Then drag loadouts onto its row.",
		disabled = function() return InCombatLockdown() end,
		func = function() if ShamanPower.OpenLoadoutGroupWindow then ShamanPower:OpenLoadoutGroupWindow() end end,
	}
	loadoutArgs.make_group_desc = {
		order = 0.82, type = "description", width = "full",
		name = "A group is for a raid or another place, like The Molten Core. Drag your MC loadouts onto its row: they show"
			.. " in your flyout only in MC, and when you enter MC you're switched to the group's first loadout.",
	}
	local function CallShown(page)
		return HasLoadoutSetControls() and ShamanPower.CallLoadoutButtonShown and ShamanPower:CallLoadoutButtonShown(page) or false
	end
	local function AddCall(page)
		local ok, reason = ShamanPower:AddCallLoadout(page)
		if not ok and reason then ShamanPower:Print(reason) end
		ShamanPower:RefreshConfig()
	end
	loadoutArgs.call_ancestors = {
		order = 0.83, type = "execute", width = 1.5,
		name = "Add Call of the Ancestors Loadout",
		desc = "A loadout tied to Blizzard's Call of the Ancestors set, with the four totems the set holds now, first in Everywhere.",
		hidden = function() return not CallShown(2) end,
		disabled = function() return InCombatLockdown() end,
		func = function() AddCall(2) end,
	}
	loadoutArgs.call_spirits = {
		order = 0.84, type = "execute", width = 1.5,
		name = "Add Call of the Spirits Loadout",
		desc = "A loadout tied to Blizzard's Call of the Spirits set, with the four totems the set holds now, first in Everywhere.",
		hidden = function() return not CallShown(3) end,
		disabled = function() return InCombatLockdown() end,
		func = function() AddCall(3) end,
	}
	loadoutArgs.call_desc = {
		order = 0.85, type = "description", width = "full",
		name = "Each makes a loadout tied to that Blizzard totem set, with the four totems the set holds now, first in"
			.. " Everywhere. Its button comes back if that loadout is deleted or untied from the set.",
		hidden = function() return not (CallShown(2) or CallShown(3)) end,
	}
	loadoutArgs.loadout_chat = {
		order = 0.86, type = "toggle", width = "full",
		name = "Show Loadout Changes in My Chat",
		desc = "A line in your own chat window when your loadout changes: when you switch (\"Activated 'MC Trash'\") and when"
			.. " a group switches you (\"switched to loadout MC Trash (The Molten Core)\"). Only you see it.",
		get = function() return ShamanPower.opt.loadoutChat ~= false end,
		set = function(info, val) if val then ShamanPower.opt.loadoutChat = nil else ShamanPower.opt.loadoutChat = false end end,
	}
	-- (3.0.9.9) the same switch as Drop All's right-click menu > Blizzard Totem Sets on the Totem Bar screen, here
	-- with the other Call settings too (a Discord report: it could not be found)
	loadoutArgs.cote_sync = {
		order = 0.855, type = "toggle", width = "full",
		name = "Call of the Elements Follows My Assignments",
		desc = "Whenever your totem assignments change, the four totems in Call of the Elements are updated to match (out of"
			.. " combat). Use /spl set 2 <loadout> and /spl set 3 <loadout> to fill Call of the Ancestors and Call of the"
			.. " Spirits from saved loadouts. The same switch as Drop All's right-click menu > Blizzard Totem Sets on the"
			.. " Totem Bar screen.",
		hidden = function() return not HasLoadoutSetControls() end,
		get = function() return ShamanPower.opt.totemSetsSyncAssignments ~= false end,
		set = function(info, val)
			ShamanPower.opt.totemSetsSyncAssignments = val
			if val and not InCombatLockdown() and ShamanPower.SyncTotemSetFromAssignments then ShamanPower:SyncTotemSetFromAssignments() end
		end,
	}
	ShamanPower.OptionCustomRow = ShamanPower.OptionCustomRow or {}
	ShamanPower.OptionCustomRow[loadoutArgs.loadoutIcons] = "loadoutIcons"
	loadoutArgs.show_bar = {
		order = 1,
		type = "toggle",
		name = "Enable Loadout Bar",
		desc = "Show the loadout bar to switch totem loadouts quickly.",
		width = "full",
		get = function(info)
			return ShamanPower.opt.showLoadoutBar
		end,
		set = function(info, val)
			ShamanPower.opt.showLoadoutBar = val
			ShamanPower:UpdateLoadoutBar()
		end
	}
	loadoutArgs.move_bar = {
		order = 1.5, type = "execute", width = "full",
		name = "Move the Loadout Bar",
		desc = "Hides this window and draws a box around the loadout bar on your screen. Drag it where you want it, then press Done to come back here.",
		disabled = function()
			return not ShamanPower.opt.showLoadoutBar
				or not ShamanPower.UnlockModuleFrames or InCombatLockdown()
		end,
		func = function() ShamanPower:UnlockModuleFrames("loadoutbar") end,
	}
	loadoutArgs.move_hint = {
		order = 1.6, type = "description", width = "full",
		name = "Hold ALT and drag the loadout button to move the bar "
			.. "while ALT+drag is unlocked (Loadout Bar tab).",
	}
	if PlaceLoadoutBarOptions then PlaceLoadoutBarOptions() end
	ShamanPower.OrderSettingsBands({ args = loadoutArgs }, {
		-- the pictures first, the words and switches under them (the owner, 2026-10-17: every icon page)
		{ header = "loadouts_header", name = "Saved Loadouts", keys = { "loadoutIcons", "make_group", "make_group_desc",
			"call_ancestors", "call_spirits", "call_desc", "cote_sync", "loadout_chat" } },
		{ keys = { "loadouts_desc", "loadouts_sets_note", "remember_order" } },
	})
end

-- Initialize once (ShamanPower_TotemLoadouts won't exist yet at file load, so just build static part)
RefreshLoadoutArgs()

-- Expose so ShamanPower.lua can call it after SavedVariables are loaded
function ShamanPower:RefreshLoadoutArgs()
	RefreshLoadoutArgs()
end

-------------------------------------------------------------------
-- AceConfig
-------------------------------------------------------------------
-- Flyout icon size sliders. Each style has its own saved size and its slider
-- sits with that style's settings: the icon bar's in Appearance, the Compact
-- bar's with the Compact Style options, the cooldown bar's next to its scale.
-- "Why does this setting do nothing?" - append a note to a description while
-- some other setting or state is overriding it. WithNotes("base", cond1, "note1",
-- cond2, "note2", ...) returns a desc function; a cond is a function (or a value).
local function WithNotes(base, ...)
	local rules = { ... }
	return function()
		local text = type(base) == "function" and base() or base
		for i = 1, #rules, 2 do
			local cond = rules[i]
			if type(cond) == "function" then cond = cond() end
			if cond then text = text .. "\n\n|cffffa040" .. rules[i + 1] .. "|r" end
		end
		return text
	end
end
local function NativeTotemBarSelected()
	return HasLoadoutSetControls() and ShamanPower.opt and ShamanPower.opt.useBlizzardTotemBar == true
end
-- Totemic Recall set to sit on the totem bar (its Bar choice): its icon and settings are on Totem Bar > Bar
-- then (the Buttons row), and the settings search finds it there; with Blizzard's Totem Bar in use
-- ShamanPower's own bar isn't on screen, so it stays on the Cooldown Bar page
function ShamanPower:RecallOnTotemBarPage()
	if NativeTotemBarSelected() then return false end
	return self.CdItemOpt and self:CdItemOpt(2, "onTotemBar") and true or false
end
-- (3.0.9.24, #41, the owner: "move the icon in the settings JUST LIKE HOW TOTEMIC RECALL works") WoW: Forever's Totemic
-- Call (item 11) set to sit on the totem bar: the same, while a style that carries it is in use (ShamanPower.lua
-- TotemBarCall: not Compact, Grid or Dropped Totems, where it stays on the Cooldown Bar)
function ShamanPower:CallOnTotemBarPage()
	if not SPCompat.FOREVER or NativeTotemBarSelected() then return false end
	if not (self.CdItemOpt and self:CdItemOpt(11, "onTotemBar")) then return false end
	if (self.CompactActive and self:CompactActive()) or (self.GridActive and self:GridActive())
		or (self.DroppedActive and self:DroppedActive()) then
		return false
	end
	return true
end
local function CompactOn()
	if NativeTotemBarSelected() then return false end
	return ShamanPower.CompactActive and ShamanPower:CompactActive() or false
end
local function AvailableShieldNotes(describe)
	return function()
		local text = describe()
		if not ShamanPower.ESTrackerUnavailable then return text end
		return (text:gsub(" %(and the Earth Shield one%)", "")
			:gsub("so only the Earth Shield indicator uses this%.", "so no separate indicator is shown."))
	end
end
-- Totem Plates page: why a totem shows only its name. WoW draws no nameplate for it
-- while its own friendly / enemy nameplate options (or the Minions under them) are
-- off, so there is nothing to put the icon on. Read when the page is drawn; WoW's own
-- labels and keys, so the words match the player's Options page and language.
local function GameLabel(global, fallback)
	local v = _G[global]
	if type(v) == "string" and v ~= "" then return v end
	return fallback
end
local function BindingWord(action)
	local key = GetBindingKey and GetBindingKey(action)
	if type(key) ~= "string" or key == "" then return nil end
	if key:find("META-", 1, true) then return (key:gsub("META%-", "SUPER-")) end   -- (3.0.9.22, the owner: SUPER)
	return (GetBindingText and GetBindingText(key)) or key
end
local function TotemPlatesNameplateNote()
	local SP = ShamanPower
	local tp = SP.opt and SP.opt.totemPlates
	if not (SP.TotemPlatesLoaded and SP.TotemPlatesNameplateGap and tp and tp.enabled) then return nil end
	local where = GameLabel("SETTINGS_TITLE", "Options") .. " > " .. GameLabel("SETTING_GROUP_GAMEPLAY", "Gameplay")
		.. " > " .. GameLabel("NAMEPLATE_OPTIONS_LABEL", "Nameplates")
	local lines = {}
	if tp.showFriendly ~= false then
		local gap = SP:TotemPlatesNameplateGap("friendly")
		local option = GameLabel("UNIT_NAMEPLATES_SHOW_FRIENDS", "Friendly Player Nameplates")
		local key = BindingWord("FRIENDNAMEPLATES")
		if gap == "players" then
			lines[#lines + 1] = "Your own totems (and other friendly ones) show only their name: WoW's \"" .. option
				.. "\" option is off, so they have no nameplate to put an icon on. Turn it on with the button below, or in "
				.. where .. (key and (" (" .. key .. " switches it too)") or "") .. "."
		elseif gap == "minions" then
			lines[#lines + 1] = "Your own totems (and other friendly ones) show only their name: the \""
				.. GameLabel("UNIT_NAMEPLATES_SHOW_FRIENDLY_MINIONS", "Minions") .. "\" option under WoW's \"" .. option
				.. "\" is off, so totems have no nameplate. Turn it on with the button below, or in " .. where .. "."
		end
	end
	if tp.showEnemy ~= false then
		local gap = SP:TotemPlatesNameplateGap("enemy")
		local option = GameLabel("UNIT_NAMEPLATES_SHOW_ENEMIES", "Enemy Unit Nameplates")
		local key = BindingWord("NAMEPLATES")
		if gap == "players" then
			lines[#lines + 1] = "Enemy totems show only their name: WoW's \"" .. option .. "\" option is off. Turn it on in "
				.. where .. (key and (" (" .. key .. " switches it too)") or "") .. "."
		elseif gap == "minions" then
			lines[#lines + 1] = "Enemy totems show only their name: the \"" .. GameLabel("UNIT_NAMEPLATES_SHOW_ENEMY_MINIONS", "Minions")
				.. "\" option under WoW's \"" .. option .. "\" is off. Turn it on in " .. where .. "."
		end
	end
	if #lines == 0 then return nil end
	return "|cffffa040" .. table.concat(lines, "\n\n") .. "|r"
end

local function SetsOwnDropAll()
	return (ShamanPower.HasTotemSets and ShamanPower:HasTotemSets() and ShamanPower.opt.dropAllUsesTotemSets ~= false) and true or false
end
-- "Only Show Who's Missing" (party dots and Coverage): in fights on WoW: Forever the dots
-- that show only who is missing go by estimated range, so they promise no more than that
local MISSING_ONLY_DESC = SPCompat.FOREVER
	and "A dot in class color only for party members WITHOUT the totem's buff. Anyone who has it shows no dot. In fights on WoW: Forever the game hides buffs, so this then goes by estimated range: no dots means everyone looks close enough to your totem, not that their buffs were checked. Turn this off for dots that stay exact in fights."
	or "A dot in class color only for party members WITHOUT the totem's buff. Anyone who has it shows no dot, so no dots means everyone is covered."

-- The Textures and Status Colors sections only style the panel behind the totem
-- buttons. With "Hide Totem Bar Frame" on there is no panel, and the settings
-- looked broken (they did nothing, with no hint why). Say so, and grey them out.
local PANEL_HIDDEN_NOTE = "\n\n|cffffa040The totem bar's panel is hidden right now, so nothing here is visible."
	.. " Turn off \"Hide Background and Border\" (Appearance > Totem Bar) to see it.|r"
local function PanelHidden()
	return ShamanPower.opt and ShamanPower.opt.hideTotemBarFrame and true or false
end
-- Status Colors: the three colours tint the panel and grey out with it. Rows other
-- files add to that section (Mana Tint, ShamanPowerManaTint.lua) colour the buttons,
-- so the section itself is not greyed by a hidden panel (a group's disabled is
-- inherited by every row without its own).
local function StatusColorDisabled()
	return not isShaman or PanelHidden()
end

local function FlyoutSizeOption(order, width, key, default, name, desc, apply, extraDisabled)
	return {
		order = order,
		type = "range",
		name = name,
		desc = desc,
		width = width,
		min = 12,
		max = 56,
		step = 1,
		disabled = function(info)
			return not isShaman or (extraDisabled and extraDisabled()) or false
		end,
		get = function(info)
			return ShamanPower.opt[key] or default
		end,
		set = function(info, val)
			if InCombatLockdown() then
				print("|cff0070ddShamanPower:|r the flyout size cannot change in combat")
				return
			end
			ShamanPower.opt[key] = val
			ShamanPower[apply](ShamanPower)
		end
	}
end

-- Shield Charges: one look per shield (Lightning / Water / Earth Shield), shared
-- with Appearance > Themes. The module (ShamanPower_ShieldCharges) owns the logic.
local SC_LOOKS = {
	{ "bar", "Bar" }, { "glow", "Glowing Orbs" }, { "icon", "Shield Icon Orbs" }, { "flat", "Flat Orbs" }, { "storm", "Storm Orbs" },
}
local SC_EXTRA = {
	[2] = { { "tide", "Tide Orbs" }, { "bubble", "Bubble Orbs" }, { "foam", "Foam Orbs" } },
	[3] = { { "stone", "Stone Ring Orbs" }, { "leaf", "Leaf Wreath Orbs" }, { "spike", "Spiked Stone Orbs" } },
}
local SC_NAMES = { "Lightning Shield Look", "Water Shield Look", "Earth Shield Look" }
local function SCLook(which)
	return ShamanPower.GetShieldLook and ShamanPower:GetShieldLook(which) or "bar"
end
local function SCBarOn()
	local s = ShamanPower.opt.shieldChargeDisplay
	return s and s.showChargeBar and true or false
end
-- Earth Shield exists on Anniversary only (never on WoW: Forever)
local function SCShields() return (SPCompat.FOREVER) and 2 or 3 end
local function SCAnyLook(look)
	if not SCBarOn() then return false end
	for w = 1, SCShields() do if SCLook(w) == look then return true end end
	return false
end
local SC_STORM = { storm = true, tide = true, bubble = true, foam = true, stone = true, leaf = true, spike = true }
local function SCAnyOrbs()
	if not SCBarOn() then return false end
	for w = 1, SCShields() do if SCLook(w) ~= "bar" then return true end end
	return false
end
local function SCLookRow(which, order)
	return {
		hidden = function(info) return not SCBarOn() or which > SCShields() end,
		order = order,
		name = SC_NAMES[which],
		desc = "How this shield's charges look: the bar, or one orb per charge (Glowing, Shield Icon, Flat or one of the Storm looks). Works in combat. The same setting as on Appearance > Themes.",
		type = "select",
		width = 1.4,
		values = function()
			local v = {}
			for _, l in ipairs(SC_LOOKS) do v[l[1]] = l[2] end
			for _, l in ipairs(SC_EXTRA[which] or {}) do v[l[1]] = l[2] end
			return v
		end,
		sorting = function()
			local o = {}
			for _, l in ipairs(SC_LOOKS) do o[#o + 1] = l[1] end
			for _, l in ipairs(SC_EXTRA[which] or {}) do o[#o + 1] = l[1] end
			return o
		end,
		get = function(info) return SCLook(which) end,
		set = function(info, val) if ShamanPower.SetShieldLook then ShamanPower:SetShieldLook(which, val) end end,
	}
end
local SC_ANIM_KEY = { "orbAnim", "orbAnimWS", "orbAnimES" }
local function SCAnimRow(which, order, name, what)
	return {
		hidden = function(info) return not (SCBarOn() and which <= SCShields() and SC_STORM[SCLook(which)]) end,
		order = order,
		name = name,
		desc = what .. " Off by default. The animation may slightly reduce game performance.",
		type = "toggle",
		width = 1.0,
		get = function(info)
			local s = ShamanPower.opt.shieldChargeDisplay
			return s and s[SC_ANIM_KEY[which]] == true or false
		end,
		set = function(info, val)
			local s = ShamanPower.opt.shieldChargeDisplay
			if s then
				if val then s[SC_ANIM_KEY[which]] = true else s[SC_ANIM_KEY[which]] = nil end
				ShamanPower:ShieldLookChanged()
			end
		end,
	}
end

-- Sound When Your Shield Drops (ShamanPowerShieldSound.lua): ONE setting in the
-- profile, shown on Shield Charges and on Expiring Alerts > Sound: Shields. Both
-- pages build their rows here, so they read and write the same thing.
local function ShieldDropSoundOff()
	return not (ShamanPower.opt and ShamanPower.opt.shieldDropSound == true)
end
local function ShieldDropSoundToggle(order, width, desc)
	return {
		order = order,
		name = "Sound When Your Shield Drops",
		desc = desc,
		type = "toggle",
		width = width,
		get = function() return ShamanPower.opt.shieldDropSound == true end,
		set = function(_, val)
			if ShamanPower.SetShieldDropSound then ShamanPower:SetShieldDropSound(val) end
		end,
	}
end
local function ShieldDropSoundPicker(order, width)
	return {
		order = order,
		name = "Shield Drop Sound",
		desc = "Choose the sound for when your shield drops. Shield Charges and Expiring Alerts share this setting.",
		type = "select",
		dialogControl = "LSM30_Sound",
		values = AceGUIWidgetLSMlists.sound,
		width = width,
		disabled = ShieldDropSoundOff,
		get = function() return ShamanPower.opt.shieldDropSoundName or "Raid Warning" end,
		set = function(_, val)
			if ShamanPower.SetShieldDropSoundName then ShamanPower:SetShieldDropSoundName(val) end
		end,
	}
end
local function ShieldDropSoundTest(order)
	return {
		order = order,
		type = "execute",
		name = "Test Sound",
		desc = "Play the selected sound.",
		width = 0.7,
		disabled = ShieldDropSoundOff,
		func = function() if ShamanPower.TestShieldDropSound then ShamanPower:TestShieldDropSound() end end,
	}
end

ShamanPower.options = {
	name = "  " .. L["ShamanPower Classic"],
	type = "group",
	childGroups = "tab",
	args = {
		settings = {
			order = 1,
			name = _G.SETTINGS,
			desc = L["Change global settings"],
			type = "group",
			cmdHidden = true,
			args = {
				settings_show = {
					order = 1,
					name = L["Main ShamanPower Settings"],
					type = "group",
					inline = true,
					args = {
						globally = {
							order = 1,
							name = L["Enable ShamanPower"],
							desc = L["Turn ShamanPower on or off."],
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.enabled ~= false
							end,
							set = function(info, val)
								ShamanPower:SetOff(not val)
							end
						},
						showparty = {
							order = 2,
							name = L["Show Totem Bar in Groups"],
							desc = "Show the Totem Bar in a party or raid. The Cooldown Bar has its own settings.",
							type = "toggle",
							width = 1.0,
							disabled = function(info)
								return not isShaman   -- bar visibility: shaman only
							end,
							get = function(info)
								return ShamanPower.opt.ShowInParty
							end,
							set = function(info, val)
								ShamanPower.opt.ShowInParty = val
								ShamanPower:UpdateRoster()
								ShamanPower:UpdateLayout()   -- the bar up or down now (the roster pass does nothing while solo)
							end
						},
						showminimapicon = {
							order = 3,
							name = L["Show Minimap Icon"],
							desc = L["Show the ShamanPower button on the minimap."],
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.minimap.show
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("minimap")
								ShamanPower.opt.minimap.show = val
								ShamanPowerMinimapIcon_Toggle()
							end
						},
						showsingle = {
							order = 4,
							name = L["Show Totem Bar While Solo"],
							desc = "Show the Totem Bar while solo. The Cooldown Bar has its own settings.",
							type = "toggle",
							width = 1.0,
							disabled = function(info)
								return not isShaman   -- bar visibility: shaman only
							end,
							get = function(info)
								return ShamanPower.opt.ShowWhenSolo
							end,
							set = function(info, val)
								ShamanPower.opt.ShowWhenSolo = val
								ShamanPower:UpdateRoster()
								ShamanPower:UpdateLayout()   -- the bar up or down now (the roster pass does nothing while solo)
							end
						},
						showtooltips = {
							order = 5,
							name = L["Show Tooltips"],
							desc = L["Show details when you point at ShamanPower buttons."],
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.ShowTooltips
							end,
							set = function(info, val)
								ShamanPower.opt.ShowTooltips = val
								ShamanPower:UpdateRoster()
							end
						},
						-- the window motion of 3.0.6 (ShamanPower:UIAnimationsOn); the HUD's own
						-- effects (Ready Reminders, totem bar Effects, alerts) are not part of it.
						-- Hidden here: its switch sits in the settings sidebar under Keybind Mode
						-- (Window.lua's SIDEBAR_ACTIONS), which reads this option's get and set
						uiAnimations = {
							order = 1.6,
							name = "UI Animations",
							desc = "Off to start. On: the settings window drops in and flies away, Unlock UI's boxes rise into place, and Tuck Away glides. Off: they open, close and move at once. Ready Reminders, Totem Bar effects and alerts keep their own animations either way.",
							type = "toggle",
							width = "full",
							hidden = true,
							get = function()
								return ShamanPower:UIAnimationsOn()
							end,
							set = function(_, val)
								ShamanPower.opt.uiAnimations = val and true or nil
							end
						},
					}
				},
				-- settings_buffs removed (legacy)
				settings_totemMode = {
					order = 2,
					name = "Totem Bar Mode",
					type = "group",
					inline = true,
					args = {
						dynamicMode = {
							order = 1,
							name = "Dynamic Mode (PVP)",
							desc = "The Totem Bar shows whatever totem you have down for each element. No need to assign totems first: drop one and it becomes that element's button. Great for PvP. Turning this on turns Compact Style off. While Totem Twisting is on, the Air button is left alone.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.dynamicTotemMode
							end,
							set = function(info, val)
								if val and ShamanPower.opt.compactStyle and InCombatLockdown() then
									print("|cff0070ddShamanPower:|r Cannot change the totem bar style during combat")
									return
								end
								ShamanPower.opt.dynamicTotemMode = val
								if val and ShamanPower.opt.compactStyle then
									ShamanPower.opt.compactStyle = false
									ShamanPower:ApplyCompactStyle()
								end
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:FollowStyleSpot()   -- each style keeps its own spot
							end
						},
						dynamicModeDesc = {
							order = 2,
							name = "|cff888888Normal Mode: Right-click a totem in the flyout to assign it, then left-click to cast.\nDynamic Mode: Any totem you drop becomes the active button for that element.|r",
							type = "description",
							width = "full",
						},
						activeAsMainSpacer = {
							order = 3,
							type = "description",
							name = " ",
							width = "full",
						},
						activeTotemAsMain = {
							order = 4,
							name = "TotemTimers Style Display",
							desc = WithNotes("When you drop a different totem than assigned, show it on the main button and your assigned totem in the corner. By default, the dropped totem appears above the button. Turning this on turns Compact Style off.",
								function() return ShamanPower.opt.dynamicTotemMode end, "Dynamic Mode is on: whatever you drop becomes the assigned totem, so the dropped and assigned totems are never different and this display never appears."),
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.activeTotemAsMain
							end,
							set = function(info, val)
								if val and ShamanPower.opt.compactStyle and InCombatLockdown() then
									print("|cff0070ddShamanPower:|r Cannot change the totem bar style during combat")
									return
								end
								ShamanPower.opt.activeTotemAsMain = val
								if val and ShamanPower.opt.compactStyle then
									ShamanPower.opt.compactStyle = false
									ShamanPower:ApplyCompactStyle()
								end
								ShamanPower:UpdateActiveTotemOverlays()
								ShamanPower:FollowStyleSpot()   -- each style keeps its own spot
							end
						},
						singleTotemDesc = {
							order = 4.2,
							name = "|cff888888Single Totem: the button shows whatever totem is down, one per slot, but your assignments never change. A click always drops your assigned totem, and the button goes back to it the moment the dropped totem is gone. Right-click a totem in the flyout to change the assignment.|r",
							type = "description",
							width = "full",
						},
						rightClickCastsAssigned = {
							order = 4.5,
							name = "Right-Click Drops Corner Totem",
							desc = WithNotes("Right-click a totem button to drop the totem shown in its corner instead of casting Totemic Call. Handy for switching between the totem you have down and your assigned one.",
								function() return ShamanPower.RightClickDestroysTotems and ShamanPower:RightClickDestroysTotems() end, "\"Right-Click Pulls That Totem Back\" is on and takes the right-click first, so this does nothing right now.",
								function() return ShamanPower.opt.showTotemFlyouts and ShamanPower.FlyoutOpensOnRightClick and ShamanPower:FlyoutOpensOnRightClick() end, "\"Flyout Requires Right-Click\" is on and takes the right-click first, so this does nothing right now.",
								function() return ShamanPower.opt.dynamicTotemMode end, "Dynamic Mode is on: the corner totem is always the one that is already down."),
							type = "toggle",
							width = "full",
							hidden = function(info)
								-- Single Totem has no corner totem (and a click already drops the assigned one)
								return not ShamanPower.opt.activeTotemAsMain or ShamanPower.opt.activeAssignedCorner == false
							end,
							get = function(info)
								return ShamanPower.opt.rightClickCastsAssigned
							end,
							set = function(info, val)
								ShamanPower.opt.rightClickCastsAssigned = val
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						rightClickDestroysTotem = {
							order = 4.6,
							name = "Right-Click Pulls That Totem Back",
							desc = "Right-clicking a totem button destroys just that element's totem instead of casting Totemic Call. Shift+right-click still casts Totemic Call. If the flyout is set to open on right-click, the flyout keeps priority.",
							type = "toggle",
							width = "full",
							hidden = function(info)
								return not (ShamanPower.TotemDestroySupported and ShamanPower:TotemDestroySupported())
							end,
							-- one or the other: Flyout Requires Right-Click also wants the right-click
							-- (shift+right-click pulls the totem back there, the toggle under it)
							get = function(info)
								-- a profile saved with both on: the flyout already had the right-click, so this was off in practice
								if ShamanPower.opt.rightClickDestroysTotem and ShamanPower:FlyoutOpensOnRightClick() then
									ShamanPower.opt.rightClickDestroysTotem = nil
								end
								return ShamanPower.opt.rightClickDestroysTotem == true
							end,
							set = function(info, val)
								ShamanPower.opt.rightClickDestroysTotem = val
								if val and ShamanPower:FlyoutOpensOnRightClick() then ShamanPower.opt.flyoutRequiresClick = false end
								if not InCombatLockdown() then
									ShamanPower:UpdateMiniTotemBar()
									ShamanPower:UpdateTotemFlyoutEnabled()
								end
							end
						},
						compactSpacer = {
							order = 4.6,
							type = "description",
							name = " ",
							width = "full",
						},
						compactStyle = {
							order = 4.7,
							name = "Compact Style (lines instead of icons)",
							desc = "Each totem slot becomes an element-colored line. The totem's duration drains as an outline around the line (or the line itself drains), the pulse countdown refills inside it, and a tiny icon square can sit next to each line. Clicks, keybinds and flyouts work exactly as before. Cannot be combined with Dynamic Mode or TotemTimers Style: turning Compact on turns both of those off.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.compactStyle
							end,
							set = function(info, val)
								if InCombatLockdown() then
									-- ApplyCompactStyle refuses in combat; do not leave the saved value and the bar disagreeing
									print("|cff0070ddShamanPower:|r Cannot change the totem bar style during combat")
									return
								end
								ShamanPower.opt.compactStyle = val
								ShamanPower:ApplyCompactStyle()
								ShamanPower:FollowStyleSpot()
							end
						},
						compactOptions = {
							order = 4.8,
							type = "group",
							inline = true,
							name = "Compact Style",
							hidden = function(info)
								return not ShamanPower.opt.compactStyle
							end,
							args = {
								compactReset = {
									order = 99,
									type = "execute",
									name = "Reset Compact Style",
									desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
									func = function() ShamanPower:ConfirmResetSection("compact") end,
								},
								compactOrientation = {
									order = 1,
									type = "select",
									name = "Lines",
									desc = "Horizontal lines stack top to bottom; vertical lines sit side by side.",
									width = 1.2,
									values = { horizontal = "Horizontal (stacked)", vertical = "Vertical (side by side)" },
									get = function(info) return ShamanPower.opt.compactOrientation or "horizontal" end,
									set = function(info, val) ShamanPower.opt.compactOrientation = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactDurationMode = {
									order = 2,
									type = "select",
									name = "Duration Shown As",
									desc = "Auto uses the outline for horizontal lines and a draining line for vertical ones.",
									width = 1.2,
									values = { auto = "Auto", outline = "Shrinking Outline", fill = "Shrinking Line" },
									get = function(info) return ShamanPower.opt.compactDurationMode or "auto" end,
									set = function(info, val) ShamanPower.opt.compactDurationMode = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactLineTexture = {
									order = 2.5,
									type = "select",
									name = "Line Texture",
									desc = "Choose how the lines look. Each uses its element's color. Flat is a solid color."
										.. " Choose from ShamanPower's textures or those shared by your other addons"
										.. ".",
									width = 1.2,
									values = function() return ShamanPower:CompactLineTextureList() end,
									get = function(info) return ShamanPower.opt.compactLineTexture or ShamanPower.CompactLookDefaults.compactLineTexture end,
									set = function(info, val) ShamanPower.opt.compactLineTexture = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactIdleColor = {
									order = 2.6,
									type = "select",
									name = "Line Color Without a Totem",
									desc = "The inside of a line while no totem of that element is down."
										.. " Gray: the line only takes its color when a totem is out."
										.. " Element color: the line always shows its element, dimmed, and brightens when a totem is out.",
									width = 1.2,
									values = { grey = "Gray", element = "Element color (dimmed)" },
									get = function(info) return ShamanPower.opt.compactIdleColor or "grey" end,
									set = function(info, val) ShamanPower.opt.compactIdleColor = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactIdleOutline = {
									order = 2.7,
									type = "select",
									name = "Outline Without a Totem",
									desc = "The outline of a line while no totem of that element is down."
										.. " None: the outline only appears with a totem out (and drains with its duration)."
										.. " Element color: every line always wears an outline in its element's color"
										.. " (or your custom outline color), a little dimmer than a live totem's.",
									width = 1.2,
									values = { none = "None", element = "Element color" },
									get = function(info) return ShamanPower.opt.compactIdleOutline or ShamanPower.CompactLookDefaults.compactIdleOutline end,
									set = function(info, val) ShamanPower.opt.compactIdleOutline = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactLength = {
									order = 3,
									type = "range",
									name = "Line Length",
									min = 40, max = 300, step = 2,
									width = 1.2,
									get = function(info) return ShamanPower.opt.compactLength or 120 end,
									set = function(info, val) ShamanPower.opt.compactLength = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactThickness = {
									order = 4,
									type = "range",
									name = "Line Thickness",
									desc = "The pulse countdown text needs at least 14.",
									min = 4, max = 30, step = 1,
									width = 1.2,
									get = function(info) return ShamanPower:CompactOpts().T end,
									set = function(info, val) ShamanPower.opt.compactThickness = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactOutlineWidth = {
									order = 5,
									type = "range",
									name = "Outline Width",
									min = 1, max = 4, step = 1,
									width = 1.2,
									get = function(info) return ShamanPower.opt.compactOutlineWidth or 2 end,
									set = function(info, val) ShamanPower.opt.compactOutlineWidth = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactOutlineColorMode = {
									order = 5.5,
									type = "select",
									name = "Outline Color",
									width = 1.2,
									values = { element = "Element color", custom = "Custom" },
									get = function(info) return ShamanPower.opt.compactOutlineColorMode or "element" end,
									set = function(info, val) ShamanPower.opt.compactOutlineColorMode = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactOutlineColor = {
									order = 5.6,
									type = "color",
									name = "Custom Outline Color",
									width = 1.2,
									hidden = function(info) return (ShamanPower.opt.compactOutlineColorMode or "element") ~= "custom" end,
									get = function(info)
										local c = ShamanPower.opt.compactOutlineColor or {}
										return c.r or 1, c.g or 1, c.b or 1
									end,
									set = function(info, r, g, b)
										ShamanPower:EnsureProfileTable("compactOutlineColor")
										local c = ShamanPower.opt.compactOutlineColor
										c.r, c.g, c.b = r, g, b
										ShamanPower:ApplyCompactStyle()
									end,
								},
								compactIconSquares = {
									order = 6,
									type = "select",
									name = "Totem Icons",
									desc = "A tiny icon of the totem that is down (ghosted: the assigned totem when nothing is down). Left/right of a horizontal line, above/below a vertical one.",
									width = 1.2,
									values = function(info)
										if ShamanPower:CompactOpts().vertical then
											return { off = "Off", before = "Above the line", after = "Below the line" }
										end
										return { off = "Off", before = "Left of the line", after = "Right of the line" }
									end,
									sorting = { "off", "before", "after" },
									get = function(info)
										local v = ShamanPower.opt.compactIconSquares or ShamanPower.CompactLookDefaults.compactIconSquares
										if v == "above" then v = "before" elseif v == "below" then v = "after" end
										return v
									end,
									set = function(info, val) ShamanPower.opt.compactIconSquares = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactIconSize = {
									order = 7,
									type = "range",
									name = "Icon Size",
									min = 8, max = 24, step = 1,
									width = 1.2,
									hidden = function(info) return (ShamanPower.opt.compactIconSquares or ShamanPower.CompactLookDefaults.compactIconSquares) == "off" end,
									get = function(info) return ShamanPower.opt.compactIconSize or ShamanPower.CompactLookDefaults.compactIconSize end,
									set = function(info, val) ShamanPower.opt.compactIconSize = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactFlyoutSize = FlyoutSizeOption(7.5, 1.2, "compactFlyoutButtonSize", 15,
									"Icon Size",
									"How big the icons in the totem flyouts are while Compact style is on. The default is 15, the same as the icon squares, so a flyout sits neatly beside the lines instead of spilling over its neighbors (the icon bar uses 28, and keeps its own size in Appearance). The totem bar's scale still applies on top.",
									"ApplyTotemFlyoutButtonSize", function() return not ShamanPower.opt.showTotemFlyouts end),
								compactPulseBar = {
									order = 8,
									type = "toggle",
									name = "Pulse Refill In The Line",
									width = 1.2,
									get = function(info) return ShamanPower.opt.compactPulseBar ~= false end,
									set = function(info, val) ShamanPower.opt.compactPulseBar = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactPulseText = {
									order = 9,
									type = "toggle",
									name = "Show Time Until Next Pulse",
									desc = "Shown when the line is at least 14 px thick.",
									width = 1.2,
									get = function(info) return ShamanPower.opt.compactPulseText ~= false end,
									set = function(info, val) ShamanPower.opt.compactPulseText = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactShieldLine = {
									order = 9.5,
									type = "toggle",
									name = "Your Shield Line (Lightning / Water)",
									desc = "A 3-segment line at the start of the bar showing your Lightning or Water Shield charges. Click it to recast.",
									width = "full",
									get = function(info) return ShamanPower.opt.compactShieldLine and true or false end,
									set = function(info, val) ShamanPower.opt.compactShieldLine = val; ShamanPower:ApplyCompactStyle() end,
								},
								compactESLine = {
									hidden = function(info) return not ShamanPower:HasEarthShield() end,
									order = 9.6,
									type = "toggle",
									name = "Earth Shield Line",
									desc = "A segmented line at the end of the bar showing your Earth Shield charges (one segment per charge). Click it to recast. This is the Earth Shield button in Compact style, so it is the same setting as Totem Bar > Items > Show Earth Shield.",
									width = "full",
									get = function(info) return ShamanPower.opt.totemBarShowEarthShield ~= false end,
									set = function(info, val)
										ShamanPower.opt.totemBarShowEarthShield = val
										ShamanPower:UpdateEarthShieldButton()
										ShamanPower:ApplyCompactStyle()
									end,
								},
								compactNote = {
									order = 10,
									type = "description",
									width = "full",
									name = "|cff888888Compact style draws duration and pulse itself, so the Duration Bars page and the totem cooldown sweep do not apply while it is on. Button Spacing sets the gap between lines. Party dots and the range counter sit at the far end of each line.|r",
								},
							}
						},
						twistSpacer = {
							order = 5,
							type = "description",
							name = " ",
							width = "full",
						},
						enableTwisting = {
							order = 6,
							name = "Enable Totem Twisting",
							desc = function(info) return "Enable Air totem twisting (alternates between Windfury and " .. ShamanPower:GetTwistTotemName() .. "). This is the same option as the checkbox in /sp totems." end,
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.enableTotemTwisting
							end,
							set = function(info, val)
								ShamanPower.opt.enableTotemTwisting = val
								-- Sync to assignments table
								ShamanPower_TwistAssignments = ShamanPower_TwistAssignments or {}
								ShamanPower_TwistAssignments[ShamanPower.player] = val
								-- Send to other clients
								ShamanPower:SendMessage("TWIST " .. ShamanPower.player .. " " .. (val and "1" or "0"))
								-- Update UI
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:UpdateSPMacros()
								if val then
									ShamanPower:SetupTwistTimer()
								else
									ShamanPower:HideTwistTimer()
								end
							end
						},
						twistTotemSelect = {
							order = 6.5,
							name = "Twist Totem",
							desc = "Select which Air totem to alternate with Windfury when twisting",
							type = "select",
							width = 1.0,
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting
							end,
							values = function()
								local vals = {}
								-- 2=Grace of Air, 3=Wrath of Air, 4=Tranquil Air, 6=Nature Resistance
								for _, i in ipairs({2, 3, 4, 6}) do
									local id = ShamanPower.AirTotems[i]   -- nil where this client lacks the totem (pruned tables)
									local name = id and GetSpellInfo(id)
									if SPCompat.FOREVER then
										if not (SPCompat and SPCompat.SpellExists) or SPCompat.SpellExists(id) then
											vals[i] = name or ShamanPower.TotemNames[4][i]
										end
									elseif name then
										vals[i] = name
									end
								end
								return vals
							end,
							get = function(info)
								return ShamanPower.opt.twistTotem or 2
							end,
							set = function(info, val)
								ShamanPower.opt.twistTotem = val
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:UpdateSPMacros()
							end
						},
						twistTimerNoDecimals = {
							order = 7,
							name = "Whole Seconds on Twist Timer",
							desc = "Show whole seconds only on the twist countdown timer instead of decimal values (e.g., '8' instead of '8.3')",
							type = "toggle",
							width = "full",
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting
							end,
							get = function(info)
								return ShamanPower.opt.twistTimerNoDecimals
							end,
							set = function(info, val)
								ShamanPower.opt.twistTimerNoDecimals = val
							end
						},
						twistSoundEnabled = {
							order = 7.5,
							name = "Play Sound",
							desc = "Play a sound when the twist timer reaches the number of seconds chosen below.",
							type = "toggle",
							width = "full",
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting
							end,
							get = function(info)
								return ShamanPower.opt.twistSoundEnabled
							end,
							set = function(info, val)
								ShamanPower.opt.twistSoundEnabled = val
							end
						},
						twistSoundThreshold = {
							order = 7.6,
							name = "Play Sound With Seconds Left",
							desc = "Play the twist sound when this many seconds remain",
							type = "range",
							min = 0,
							max = 10,
							step = 1,
							width = "double",
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting or not ShamanPower.opt.twistSoundEnabled
							end,
							get = function(info)
								return ShamanPower.opt.twistSoundThreshold or 3
							end,
							set = function(info, val)
								ShamanPower.opt.twistSoundThreshold = val
							end
						},
						twistSoundPicker = {
							order = 7.7,
							name = "Sound",
							desc = "Choose which sound to play",
							type = "select",
							dialogControl = "LSM30_Sound",
							values = AceGUIWidgetLSMlists.sound,
							width = "double",
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting or not ShamanPower.opt.twistSoundEnabled
							end,
							get = function(info)
								return ShamanPower.opt.twistSoundName or "Raid Warning"
							end,
							set = function(info, val)
								ShamanPower.opt.twistSoundName = val
							end
						},
						twistSoundPicker_testsound = {
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting or not ShamanPower.opt.twistSoundEnabled
							end,
							order = 7.7 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							func = function()
								ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(ShamanPower.opt.twistSoundName or "Raid Warning"), ShamanPower.opt.twistSoundVolume or 100, true)
							end,
						},
						twistSoundVolume = {
							order = 7.8,
							name = "Volume",
							type = "range",
							min = 0,
							max = 100,
							step = 1,
							width = "double",
							hidden = function(info)
								return not ShamanPower.opt.enableTotemTwisting or not ShamanPower.opt.twistSoundEnabled
							end,
							get = function(info)
								return ShamanPower.opt.twistSoundVolume or 100
							end,
							set = function(info, val)
								ShamanPower.opt.twistSoundVolume = val
							end
						},
					}
				},
				settings_visibility = {
					order = 2.3,
					name = "Totem Bar Visibility",
					type = "group",
					inline = true,
					args = {
						hideOutOfCombat = {
							order = 1,
							name = "Hide Out of Combat",
							desc = "Hide the totem bar when not in combat",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.hideOutOfCombat == true
							end,
							set = function(info, val)
								ShamanPower.opt.hideOutOfCombat = val
								ShamanPower:UpdateTotemBarVisibility()
							end
						},
						hideWhenNoTotems = {
							order = 2,
							name = "Hide When No Totems",
							desc = "Hide the totem bar when no totems are currently placed",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.hideWhenNoTotems == true
							end,
							set = function(info, val)
								ShamanPower.opt.hideWhenNoTotems = val
								ShamanPower:UpdateTotemBarVisibility()
							end
						},
						-- Fade rules: soften the two hide options above (alpha only, so
						-- nothing here is ever blocked in combat).
						fadeInsteadOfHide = {
							order = 3,
							name = "Hide or Fade",
							desc = "When one of the hide rules above applies: Hide takes the totem bar away, Fade dims it to the Faded Opacity so you can still see and click it.",
							type = "select",
							values = { hide = "Hide", fade = "Fade" }, sorting = { "hide", "fade" },
							width = 1.0,
							disabled = function(info)
								return not (ShamanPower.opt.hideOutOfCombat or ShamanPower.opt.hideWhenNoTotems)
							end,
							get = function(info) return ShamanPower.opt.fadeInsteadOfHide == true and "fade" or "hide" end,
							set = function(info, val)
								ShamanPower.opt.fadeInsteadOfHide = (val == "fade") or nil
								ShamanPower:UpdateTotemBarVisibility(true)
							end
						},
						fadeOpacity = {
							order = 4,
							name = "Faded Opacity",
							desc = "How visible the totem bar stays while faded.",
							type = "range",
							min = 0, max = 0.9, step = 0.01, isPercent = true,
							width = 1.0,
							disabled = function(info)
								return ShamanPower.opt.fadeInsteadOfHide ~= true
									or not (ShamanPower.opt.hideOutOfCombat or ShamanPower.opt.hideWhenNoTotems)
							end,
							get = function(info) return ShamanPower.opt.fadeOpacity or 0.25 end,
							set = function(info, val)
								ShamanPower.opt.fadeOpacity = val
								ShamanPower:UpdateTotemBarVisibility(true)
							end
						},
						fadeSmooth = {
							order = 4.5,
							name = "Smooth Fade",
							desc = "Glide between faded and full over a fifth of a second instead of switching at once. Out of combat only: the bar is always at full the moment a fight starts.",
							type = "toggle",
							width = 1.0,
							disabled = function(info)
								return ShamanPower.opt.fadeInsteadOfHide ~= true
									or not (ShamanPower.opt.hideOutOfCombat or ShamanPower.opt.hideWhenNoTotems)
							end,
							get = function(info) return ShamanPower.opt.fadeSmooth ~= false end,
							set = function(info, val)
								if val then ShamanPower.opt.fadeSmooth = nil else ShamanPower.opt.fadeSmooth = false end
							end
						},
						showWithTarget = {
							order = 5,
							name = "Show When I Have a Target",
							desc = "Out of combat, bring the totem bar back while you target something you can attack, even when a hide option above applies.",
							type = "toggle",
							width = "full",
							disabled = function(info)
								return not (ShamanPower.opt.hideOutOfCombat or ShamanPower.opt.hideWhenNoTotems)
							end,
							get = function(info) return ShamanPower.opt.showWithTarget == true end,
							set = function(info, val)
								ShamanPower.opt.showWithTarget = val or nil
								ShamanPower:UpdateTotemBarVisibility(true)
							end
						},
						-- 3.0.9: the cooldown bar's Hide Out of Combat, beside the totem bar's (ShamanPowerCdBarVisibility.lua)
						cdbarHideOutOfCombat = {
							type = "toggle", width = 1.0, name = "Hide Out of Combat",
							desc = "Hide the cooldown bar when not in combat. The game brings it back the moment a fight starts and hides it"
							.. " again when the fight ends. Switched in a fight, it takes effect when the fight ends.",
							get = function() return ShamanPower.opt.cdbarHideOutOfCombat == true end,
							set = function(_, v)
								if v then ShamanPower.opt.cdbarHideOutOfCombat = true else ShamanPower.opt.cdbarHideOutOfCombat = nil end
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r Hide Out of Combat for the cooldown bar changes when the fight ends.") end
								ShamanPower:RefreshCooldownBarVisibility()
							end,
						},
						cdbarFadeInsteadOfHide = {
							type = "select",
							values = { hide = "Hide", fade = "Fade" }, sorting = { "hide", "fade" }, width = 1.0, name = "Hide or Fade",
							desc = "When Hide Out of Combat applies: Hide takes the cooldown bar away, Fade dims it to the Faded Opacity so you can still see and click it.",
							disabled = function() return ShamanPower.opt.cdbarHideOutOfCombat ~= true end,
							get = function() return ShamanPower.opt.cdbarFadeInsteadOfHide == true and "fade" or "hide" end,
							set = function(_, v)
								if v == "fade" then ShamanPower.opt.cdbarFadeInsteadOfHide = true else ShamanPower.opt.cdbarFadeInsteadOfHide = nil end
								ShamanPower:RefreshCooldownBarVisibility()
							end,
						},
						cdbarFadeOpacity = {
							type = "range", width = 1.0, name = "Faded Opacity",
							desc = "How visible the cooldown bar stays while faded.",
							min = 0, max = 0.9, step = 0.01, isPercent = true,
							disabled = function() return ShamanPower.opt.cdbarHideOutOfCombat ~= true or ShamanPower.opt.cdbarFadeInsteadOfHide ~= true end,
							get = function() return ShamanPower.opt.cdbarFadeOpacity or 0.25 end,
							set = function(_, v) ShamanPower.opt.cdbarFadeOpacity = v; ShamanPower:RefreshCooldownBarVisibility() end,
						},
						cdbarFadeSmooth = {
							type = "toggle", width = 1.0, name = "Smooth Fade",
							desc = "Glide between faded and full over a fifth of a second instead of switching at once. Out of combat only:"
							.. " the bar is always at full the moment a fight starts.",
							disabled = function() return ShamanPower.opt.cdbarHideOutOfCombat ~= true or ShamanPower.opt.cdbarFadeInsteadOfHide ~= true end,
							get = function() return ShamanPower.opt.cdbarFadeSmooth ~= false end,
							set = function(_, v) if v then ShamanPower.opt.cdbarFadeSmooth = nil else ShamanPower.opt.cdbarFadeSmooth = false end end,
						},
						cdbarShowWithTarget = {
							type = "toggle", width = "full", name = "Show When I Have a Target",
							desc = "Out of combat, bring the cooldown bar back while you target something you can attack, even with Hide Out of Combat on.",
							disabled = function() return ShamanPower.opt.cdbarHideOutOfCombat ~= true end,
							get = function() return ShamanPower.opt.cdbarShowWithTarget == true end,
							set = function(_, v)
								if v then ShamanPower.opt.cdbarShowWithTarget = true else ShamanPower.opt.cdbarShowWithTarget = nil end
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r Show When I Have a Target for the cooldown bar changes when the fight ends.") end
								ShamanPower:RefreshCooldownBarVisibility()
							end,
						},
					}
				},
				-- A27: Out Of The Way (ShamanPowerTown.lua): one switch, Where, Hide or Fade, one line per module
				settings_town = {
					order = 2.35,
					name = "Out Of The Way",
					type = "group",
					args = {
						hideInTown = {
							order = 1, type = "toggle", name = "Out Of The Way", width = 1.5,
							desc = "Out of a fight, not inside a dungeon, raid or battleground, and with no enemy targeted (red or yellow: anything you can attack), ShamanPower's displays get out of the way: in a city or an inn, or anywhere (Where, below). Any one of those brings them back at once, and so do the Show switches below: any target, the mouse over them, one of your totems down.",
							get = function() return ShamanPower.opt.hideInTown == true end,
							set = function(_, v)
								if v then ShamanPower.opt.hideInTown = true else ShamanPower.opt.hideInTown = nil end
								ShamanPower:TownRefresh(true)
							end,
						},
						townWhere = {
							order = 1.5, type = "select", name = "Where", width = 1.5,
							desc = "In A City Or Inn: only while you are resting there. Anywhere Outside A Fight: wherever you are, as long as you have no enemy targeted and are not in a fight or an instance. The Show switches below bring them back at more times.",
							values = { town = "In A City Or Inn", anywhere = "Anywhere Out of Combat" }, sorting = { "town", "anywhere" },
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() return ShamanPower.opt.townWhere or "town" end,
							set = function(_, v) ShamanPower.opt.townWhere = v; ShamanPower:TownRefresh(true) end,
						},
						-- (3.0.9.26, Hot Dork) three more times the displays come back, each its own switch, off to start
						townShowAnyTarget = {
							order = 1.6, type = "toggle", name = "Show When I Target Anyone", width = "full",
							desc = "Bring the displays back while you have anyone targeted: an enemy, a friend or yourself.",
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() return ShamanPower.opt.townShowAnyTarget == true end,
							set = function(_, v)
								if v then ShamanPower.opt.townShowAnyTarget = true else ShamanPower.opt.townShowAnyTarget = nil end
								ShamanPower:TownRefresh(true)
							end,
						},
						townShowMouseover = {
							order = 1.7, type = "toggle", name = "Show When I Mouse Over Them", width = "full",
							desc = function()
								-- (the Controller Bar is WoW: Forever's; the Earth Shield Tracker where Earth Shield is)
								local list = "the totem bar, the Cooldown Bar, the Loadout Bar"
								local ctl = SPCompat and SPCompat.FOREVER
								local es = not ShamanPower.ESTrackerUnavailable
								if ctl and es then list = list .. ", the Controller Bar and the Earth Shield Tracker"
								elseif ctl then list = list .. " and the Controller Bar"
								elseif es then list = list .. " and the Earth Shield Tracker"
								else list = "the totem bar, the Cooldown Bar and the Loadout Bar" end
								return "Bring a faded display back to full while the mouse is over it. Needs Hide or Fade set to Fade:"
									.. " a hidden display can't be moused over. Works on the displays you can click: " .. list .. "."
							end,
							disabled = function() return ShamanPower.opt.hideInTown ~= true or (ShamanPower.opt.townHow or "hide") ~= "fade" end,
							get = function() return ShamanPower.opt.townShowMouseover == true end,
							set = function(_, v)
								if v then ShamanPower.opt.townShowMouseover = true else ShamanPower.opt.townShowMouseover = nil end
								ShamanPower:TownRefresh(true)
							end,
						},
						townShowTotems = {
							order = 1.8, type = "toggle", name = "Show While One of My Totems Is Down", width = "full",
							desc = "Bring the displays back while any of your totems is down.",
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() return ShamanPower.opt.townShowTotems == true end,
							set = function(_, v)
								if v then ShamanPower.opt.townShowTotems = true else ShamanPower.opt.townShowTotems = nil end
								ShamanPower:TownRefresh(true)
							end,
						},
						townHow = {
							order = 2, type = "select", name = "Hide or Fade", width = 1.5,
							desc = "Hide: gone. Fade: dimmed to the Totem Bar Auto-Hide Faded Opacity above, still there.",
							values = { hide = "Hide", fade = "Fade" }, sorting = { "hide", "fade" },
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() return ShamanPower.opt.townHow or "hide" end,
							set = function(_, v) ShamanPower.opt.townHow = v; ShamanPower:TownRefresh(true) end,
						},
						townWhich = {
							order = 3, type = "description", width = "full",
							name = "What gets out of the way. Each is its own switch: turn one off and it stays on screen.",
						},
						townMod_rr = {
							order = 4.0, type = "toggle", name = "Ready Reminders", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.rr == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.rr = nil else o.townModules.rr = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_sc = {
							order = 4.1, type = "toggle", name = "Shield Charges", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.sc == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.sc = nil else o.townModules.sc = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_cd = {
							order = 4.2, type = "toggle", name = "Cooldown Bar", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.cd == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.cd = nil else o.townModules.cd = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_tb = {
							order = 4.3, type = "toggle", name = "Totem Bar (and its flyouts)", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.tb == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.tb = nil else o.townModules.tb = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_lb = {
							order = 4.4, type = "toggle", name = "Loadout Bar", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.lb == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.lb = nil else o.townModules.lb = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_ctl = {
							order = 4.5, type = "toggle", name = "Controller Bar", width = 1.0,
							hidden = function() return not (SPCompat and SPCompat.FOREVER) end,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.ctl == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.ctl = nil else o.townModules.ctl = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_ea = {
							order = 4.6, type = "toggle", name = "Expiring Alerts", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.ea == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.ea = nil else o.townModules.ea = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_es = {
							order = 4.7, type = "toggle", name = "Earth Shield Tracker", width = 1.0,
							hidden = function() return SPCompat and SPCompat.FOREVER end,   -- (no Earth Shield on WoW: Forever)
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.es == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.es = nil else o.townModules.es = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						townMod_pb = {
							order = 4.8, type = "toggle", name = "Party Buff Tracker", width = 1.0,
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.pb == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.pb = nil else o.townModules.pb = false end
								ShamanPower:TownRefresh(true)
							end,
						},
						-- (3.0.9.22) the Mana Bar (ShamanPowerManaBar.lua) followed the rule from the start but had no line to turn it off
						townMod_mb = {
							order = 4.9, type = "toggle", name = "Mana Bar", width = 1.0,
							hidden = function() return not ShamanPower.UpdateManaBar end,   -- (a shaman's: its file loads only for one)
							disabled = function() return ShamanPower.opt.hideInTown ~= true end,
							get = function() local m = ShamanPower.opt.townModules; return not (type(m) == "table" and m.mb == false) end,
							set = function(_, v)
								local o = ShamanPower.opt
								if type(o.townModules) ~= "table" then o.townModules = {} end
								if v then o.townModules.mb = nil else o.townModules.mb = false end
								ShamanPower:TownRefresh(true)
							end,
						},
					},
				},
				settings_popout = {
					order = 2.5,
					name = "Pop-Out Trackers",
					type = "group",
					inline = true,
					args = {
						enablePopOut = {
							order = 1,
							name = "Enable Middle-Click Pop-Out",
							desc = "Allow middle-clicking buttons to pop them out as standalone, movable trackers. Disable this if you accidentally trigger pop-outs.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.enableMiddleClickPopOut ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.enableMiddleClickPopOut = val
							end
						},
						lockPopOuts = {
							order = 1.5,
							name = "Prevent Dragging During Play",
							desc = "Pop-out trackers can no longer be dragged, including ALT-drag on the icon. Turn this off to rearrange them.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.poppedOutLocked and true or false
							end,
							set = function(info, val)
								ShamanPower:SetPopOutsLocked(val)
							end
						},
						popOutDesc = {
							order = 2,
							name = function()
								local shield = ShamanPower.ESTrackerUnavailable and "" or ", Earth Shield"
								return "|cff888888When enabled: Middle-click any totem button, cooldown bar item"
									.. shield .. ", or Drop All to pop it out.\nSHIFT+Middle-click the tracker"
									.. " for settings. ALT+drag to move.|r"
							end,
							type = "description",
							width = "full",
						}
					}
				},
				settings_frames = {
					order = 3,
					name = "Reset",
					type = "group",
					inline = true,
					args = {
						runSetup = {
							order = 0.5,
							type = "execute",
							name = "Run First-Time Setup",
							desc = "Open the guided setup again.",
							func = function() if ShamanPower.Wizard then ShamanPower.Wizard:Open() end end,
						},
						reset_center = {
							order = 1,
							name = "Center Both Bars",
							desc = "Put the totem bar in the middle of the screen and the cooldown bar straight under it: a rescue for bars lost off screen (same as /spcenter).",
							type = "execute",
							func = function()
								SlashCmdList["SPCENTER"]("")
							end
						},
						reset_defaults = {
							order = 2,
							name = "Reset Bar Appearance and Positions",
							desc = "Restores the totem bar's default size, texture, border and layout, resets the Totem Assignments window's size, and puts both bars back at their default positions.",
							type = "execute",
							func = function()
								ShamanPower:Reset()
								ShamanPower:UpdateRoster()
							end
						}
					}
				}
			}
		},
		buttons = {
			order = 2,
			name = L["Buttons"],
			desc = L["Change the button settings"],
			type = "group",
			childGroups = "tree",
			cmdHidden = true,
			args = {
				auto_button = {
					order = 3,
					name = "Mini Totem Bar",
					type = "group",
					disabled = function(info)
						return not isShaman
					end,
					args = {
						unlock_totem_bar = {
							order = 0.5,
							name = "Move the Totem Bar",
							desc = "Unlocks only the Totem Bar: drag its box where you want it, then press Done. It can't be done in a fight.",
							type = "execute",
							width = "full",
							func = function() ShamanPower:UnlockModuleFrames("totembar") end,
						},
						auto_desc = {
							order = 0,
							type = "description",
							name = "Configure the Mini Totem Bar - a compact bar of clickable totem buttons.",
						},
						auto_enable = {
							order = 1,
							type = "toggle",
							name = "Enable Mini Totem Bar",
							desc = "Turn the totem bar off entirely - for shamans who keybind their totems and only want the cooldown bar. The cooldown bar keeps working on its own.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.miniBar.autobutton
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("miniBar")
								ShamanPower.opt.miniBar.autobutton = val
								-- a cooldown bar attached to the totem bar would vanish with it
								if not val and ShamanPower.opt.cooldownBarLocked then
									ShamanPower.opt.cooldownBarLocked = nil
									ShamanPower:UpdateCooldownBarPosition(true)
								end
								ShamanPower:UpdateLayout()
								ShamanPower:UpdateRoster()
							end
						},
						show_dropall = {
							order = 2,
							type = "toggle",
							name = "Show Drop All Button",
							desc = "Show the Drop All button on the Totem Bar.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.showDropAllButton
							end,
							set = function(info, val)
								ShamanPower.opt.showDropAllButton = val
								if not InCombatLockdown() then
									ShamanPower:UpdateMiniTotemBar()
								end
							end
						},
						-- Totem sets (WoW: Forever only; hidden elsewhere)
						dropall_totem_sets = {
							order = 2.1,
							type = "toggle",
							name = "Drop All Casts Call of the Elements",
							desc = WithNotes("With totem sets available, Drop All casts Call of the Elements instead of one totem per click. Shift casts Call of the Ancestors. Ctrl casts Call of the Spirits. Right-click casts Totemic Recall. The SP_DropAll macro still drops one totem per press.",
								function() return ShamanPower.opt.showDropAllButton == false end, "\"Show Drop All Button\" is off, so there is no button for this to change."),
							width = "full",
							hidden = function() return not (ShamanPower.HasTotemSets and ShamanPower:HasTotemSets()) end,
							get = function(info) return ShamanPower.opt.dropAllUsesTotemSets ~= false end,
							set = function(info, val)
								ShamanPower.opt.dropAllUsesTotemSets = val
								if not InCombatLockdown() then ShamanPower:UpdateDropAllButton() end
							end
						},
						dropall_totem_sets_sync = {
							order = 2.2,
							type = "toggle",
							name = "Call of the Elements Follows My Assignments",
							desc = "Whenever your totem assignments change, the four totems in Call of the Elements are updated to match (out of combat). Use /spl set 2 <loadout> and /spl set 3 <loadout> to fill Call of the Ancestors and Call of the Spirits from saved loadouts.",
							width = "full",
							hidden = function() return not (ShamanPower.HasTotemSets and ShamanPower:HasTotemSets()) end,
							get = function(info) return ShamanPower.opt.totemSetsSyncAssignments ~= false end,
							set = function(info, val)
								ShamanPower.opt.totemSetsSyncAssignments = val
								if val and not InCombatLockdown() and ShamanPower.SyncTotemSetFromAssignments then ShamanPower:SyncTotemSetFromAssignments() end
							end
						},
						dropall_totem_sets_adopt = {
							order = 2.25,
							type = "toggle",
							name = "My Assignments Follow Blizzard's Totem Bar",
							desc = "Pick a totem on Blizzard's own totem bar and the matching ShamanPower button takes it (clearing a slot there un-assigns it here). Elements kept out of Drop All are left alone. Out of combat; a change made during a fight is picked up when it ends.",
							width = "full",
							hidden = function() return not (ShamanPower.HasTotemBar and ShamanPower:HasTotemBar()) end,
							get = function(info)
								return ShamanPower.opt.totemSetsAdoptFromBar ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemSetsAdoptFromBar = val
								if val and ShamanPower.AdoptTotemBarAssignments then ShamanPower:AdoptTotemBarAssignments() end
							end
						},
						show_cooldown_bar = {
							order = 2.05,
							type = "toggle",
							name = "Show Cooldown Bar",
							desc = "Show the Cooldown Bar for shields, Reincarnation, Nature's Swiftness and other spells.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.showCooldownBar
							end,
							set = function(info, val)
								ShamanPower.opt.showCooldownBar = val
								ShamanPower:UpdateCooldownBar()
							end
						},
						show_totem_flyouts = {
							order = 2.25,
							type = "toggle",
							name = "Show Totem Flyouts",
							desc = "Show flyout menus for quick totem picks (TotemTimers style). How they open is set under Totem Bar > Clicks.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.showTotemFlyouts
							end,
							set = function(info, val)
								ShamanPower.opt.showTotemFlyouts = val
								ShamanPower:UpdateTotemFlyoutEnabled()
							end
						},
						show_es_flyout = {
							order = 2.26,
							type = "toggle",
							name = "Show Earth Shield Flyout",
							desc = "Show a flyout on the Earth Shield button to choose its target.",
							width = "full",
							hidden = function(info)
								return not ShamanPower:HasEarthShield()
							end,
							get = function(info)
								return ShamanPower.opt.enableESFlyout ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.enableESFlyout = val
								if not InCombatLockdown() then
									ShamanPower:UpdateEarthShieldButton()
								end
							end
						},
						es_flyout_filter = {
							order = 2.27,
							type = "group",
							inline = true,
							name = "Earth Shield Flyout Filter",
							hidden = function(info)
								return not ShamanPower:HasEarthShield() or ShamanPower.opt.enableESFlyout == false
							end,
							args = {
								esf_desc = {
									order = 1,
									type = "description",
									width = "full",
									name = "|cff888888Only show these players in the Earth Shield flyout. Roles use the built-in group roles (raid Main Tanks count as Tanks). Selections combine: a player shows if their role OR class is picked. Nothing selected = everyone. Your assigned target is always shown.|r",
								},
								esf_role_TANK = {
									order = 2,
									type = "toggle",
									name = "Tanks",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutRoles and ShamanPower.opt.esFlyoutRoles.TANK or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutRoles")
										ShamanPower.opt.esFlyoutRoles.TANK = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_role_HEALER = {
									order = 3,
									type = "toggle",
									name = "Healers",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutRoles and ShamanPower.opt.esFlyoutRoles.HEALER or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutRoles")
										ShamanPower.opt.esFlyoutRoles.HEALER = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_role_DAMAGER = {
									order = 4,
									type = "toggle",
									name = "Damage",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutRoles and ShamanPower.opt.esFlyoutRoles.DAMAGER or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutRoles")
										ShamanPower.opt.esFlyoutRoles.DAMAGER = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_spacer = { order = 9, type = "description", name = " ", width = "full" },
								esf_class_WARRIOR = {
									order = 10,
									type = "toggle",
									name = "|cffC79C6EWarriors|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.WARRIOR or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.WARRIOR = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_PALADIN = {
									order = 11,
									type = "toggle",
									name = "|cffF58CBAPaladins|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.PALADIN or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.PALADIN = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_HUNTER = {
									order = 12,
									type = "toggle",
									name = "|cffABD473Hunters|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.HUNTER or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.HUNTER = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_ROGUE = {
									order = 13,
									type = "toggle",
									name = "|cffFFF569Rogues|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.ROGUE or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.ROGUE = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_PRIEST = {
									order = 14,
									type = "toggle",
									name = "|cffFFFFFFPriests|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.PRIEST or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.PRIEST = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_SHAMAN = {
									order = 15,
									type = "toggle",
									name = "|cff0070DEShamans|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.SHAMAN or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.SHAMAN = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_MAGE = {
									order = 16,
									type = "toggle",
									name = "|cff69CCF0Mages|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.MAGE or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.MAGE = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_WARLOCK = {
									order = 17,
									type = "toggle",
									name = "|cff9482C9Warlocks|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.WARLOCK or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.WARLOCK = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
								esf_class_DRUID = {
									order = 18,
									type = "toggle",
									name = "|cffFF7D0ADruids|r",
									width = 0.7,
									get = function(info) return ShamanPower.opt.esFlyoutClasses and ShamanPower.opt.esFlyoutClasses.DRUID or false end,
									set = function(info, val)
										ShamanPower:EnsureProfileTable("esFlyoutClasses")
										ShamanPower.opt.esFlyoutClasses.DRUID = val or nil
										ShamanPower:CreateEarthShieldFlyout(true)
									end,
								},
							}
						},
						drop_order_header = {
							order = 2.5,
							type = "header",
							name = "Drop Order",
						},
						drop_order_1 = {
							order = 2.6,
							type = "select",
							name = "1st Position",
							desc = WithNotes("First totem to drop",
								SetsOwnDropAll, "\"Drop All Casts Call of the Elements\" is on, and that spell drops all four totems at once, so the order is not used by the button. It still orders the SP_DropAll macro."),
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.dropOrder and ShamanPower.opt.dropOrder[1] or 1
							end,
							set = function(info, val)
								if not ShamanPower.opt.dropOrder then ShamanPower.opt.dropOrder = {1, 2, 3, 4} end
								-- Swap if duplicate
								for i = 2, 4 do
									if ShamanPower.opt.dropOrder[i] == val then
										ShamanPower.opt.dropOrder[i] = ShamanPower.opt.dropOrder[1]
										break
									end
								end
								ShamanPower.opt.dropOrder[1] = val
								ShamanPower:UpdateDropAllButton()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						drop_order_2 = {
							order = 2.7,
							type = "select",
							name = "2nd Position",
							desc = WithNotes("Second totem to drop",
								SetsOwnDropAll, "\"Drop All Casts Call of the Elements\" is on, and that spell drops all four totems at once, so the order is not used by the button. It still orders the SP_DropAll macro."),
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.dropOrder and ShamanPower.opt.dropOrder[2] or 2
							end,
							set = function(info, val)
								if not ShamanPower.opt.dropOrder then ShamanPower.opt.dropOrder = {1, 2, 3, 4} end
								-- Swap if duplicate
								for i = 1, 4 do
									if i ~= 2 and ShamanPower.opt.dropOrder[i] == val then
										ShamanPower.opt.dropOrder[i] = ShamanPower.opt.dropOrder[2]
										break
									end
								end
								ShamanPower.opt.dropOrder[2] = val
								ShamanPower:UpdateDropAllButton()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						drop_order_3 = {
							order = 2.8,
							type = "select",
							name = "3rd Position",
							desc = WithNotes("Third totem to drop",
								SetsOwnDropAll, "\"Drop All Casts Call of the Elements\" is on, and that spell drops all four totems at once, so the order is not used by the button. It still orders the SP_DropAll macro."),
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.dropOrder and ShamanPower.opt.dropOrder[3] or 3
							end,
							set = function(info, val)
								if not ShamanPower.opt.dropOrder then ShamanPower.opt.dropOrder = {1, 2, 3, 4} end
								-- Swap if duplicate
								for i = 1, 4 do
									if i ~= 3 and ShamanPower.opt.dropOrder[i] == val then
										ShamanPower.opt.dropOrder[i] = ShamanPower.opt.dropOrder[3]
										break
									end
								end
								ShamanPower.opt.dropOrder[3] = val
								ShamanPower:UpdateDropAllButton()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						drop_order_4 = {
							order = 2.9,
							type = "select",
							name = "4th Position",
							desc = WithNotes("Fourth totem to drop",
								SetsOwnDropAll, "\"Drop All Casts Call of the Elements\" is on, and that spell drops all four totems at once, so the order is not used by the button. It still orders the SP_DropAll macro."),
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.dropOrder and ShamanPower.opt.dropOrder[4] or 4
							end,
							set = function(info, val)
								if not ShamanPower.opt.dropOrder then ShamanPower.opt.dropOrder = {1, 2, 3, 4} end
								-- Swap if duplicate
								for i = 1, 3 do
									if ShamanPower.opt.dropOrder[i] == val then
										ShamanPower.opt.dropOrder[i] = ShamanPower.opt.dropOrder[4]
										break
									end
								end
								ShamanPower.opt.dropOrder[4] = val
								ShamanPower:UpdateDropAllButton()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						exclude_from_drop_all_header = {
							order = 2.901,
							type = "header",
							name = "Exclude from Drop All",
						},
						exclude_earth = {
							order = 2.902,
							type = "toggle",
							name = "Exclude Earth",
							desc = function()
								local d = "Exclude Earth totem from the Drop All button"
								if ShamanPower.HasTotemBar and ShamanPower:HasTotemBar() then
									if ShamanPower.opt.totemSetsSyncAssignments == false then
										d = d .. ".\n\n\"Call of the Elements Follows My Assignments\" is off, so Blizzard's totem bar is left alone: whatever sits in its Earth slot is still dropped by Call of the Elements. Turn that option on for this exclude to reach it."
									else
										d = d .. ".\n\nCall of the Elements drops whatever Blizzard's totem bar holds, so while this is on the Earth slot of that bar is kept empty. Your own Earth button still casts and assigns as usual."
									end
								end
								return d
							end,
							width = "full",
							get = function(info)
								return ShamanPower.opt.excludeEarthFromDropAll
							end,
							set = function(info, val)
								ShamanPower:SetDropAllExclude(1, val)   -- the active loadout keeps it too
							end
						},
						exclude_fire = {
							order = 2.903,
							type = "toggle",
							name = "Exclude Fire",
							desc = function()
								local d = "Exclude Fire totem from the Drop All button"
								if ShamanPower.HasTotemBar and ShamanPower:HasTotemBar() then
									if ShamanPower.opt.totemSetsSyncAssignments == false then
										d = d .. ".\n\n\"Call of the Elements Follows My Assignments\" is off, so Blizzard's totem bar is left alone: whatever sits in its Fire slot is still dropped by Call of the Elements. Turn that option on for this exclude to reach it."
									else
										d = d .. ".\n\nCall of the Elements drops whatever Blizzard's totem bar holds, so while this is on the Fire slot of that bar is kept empty. Your own Fire button still casts and assigns as usual."
									end
								end
								return d
							end,
							width = "full",
							get = function(info)
								return ShamanPower.opt.excludeFireFromDropAll
							end,
							set = function(info, val)
								ShamanPower:SetDropAllExclude(2, val)   -- the active loadout keeps it too
							end
						},
						exclude_water = {
							order = 2.904,
							type = "toggle",
							name = "Exclude Water",
							desc = function()
								local d = "Exclude Water totem from the Drop All button"
								if ShamanPower.HasTotemBar and ShamanPower:HasTotemBar() then
									if ShamanPower.opt.totemSetsSyncAssignments == false then
										d = d .. ".\n\n\"Call of the Elements Follows My Assignments\" is off, so Blizzard's totem bar is left alone: whatever sits in its Water slot is still dropped by Call of the Elements. Turn that option on for this exclude to reach it."
									else
										d = d .. ".\n\nCall of the Elements drops whatever Blizzard's totem bar holds, so while this is on the Water slot of that bar is kept empty. Your own Water button still casts and assigns as usual."
									end
								end
								return d
							end,
							width = "full",
							get = function(info)
								return ShamanPower.opt.excludeWaterFromDropAll
							end,
							set = function(info, val)
								ShamanPower:SetDropAllExclude(3, val)   -- the active loadout keeps it too
							end
						},
						exclude_air = {
							order = 2.905,
							type = "toggle",
							name = "Exclude Air",
							desc = function()
								local d = "Exclude Air totem from the Drop All button"
								if ShamanPower.HasTotemBar and ShamanPower:HasTotemBar() then
									if ShamanPower.opt.totemSetsSyncAssignments == false then
										d = d .. ".\n\n\"Call of the Elements Follows My Assignments\" is off, so Blizzard's totem bar is left alone: whatever sits in its Air slot is still dropped by Call of the Elements. Turn that option on for this exclude to reach it."
									else
										d = d .. ".\n\nCall of the Elements drops whatever Blizzard's totem bar holds, so while this is on the Air slot of that bar is kept empty. Your own Air button still casts and assigns as usual."
									end
								end
								return d
							end,
							width = "full",
							get = function(info)
								return ShamanPower.opt.excludeAirFromDropAll
							end,
							set = function(info, val)
								ShamanPower:SetDropAllExclude(4, val)   -- the active loadout keeps it too
							end
						},
						exclude_earth_empty_note = {
							order = 2.9025,
							type = "description",
							name = "|cffffa040Earth is set to Empty, so Drop All already skips it. This setting applies once you assign an Earth totem.|r",
							hidden = function()
								local a = ShamanPower_Assignments and ShamanPower.player and ShamanPower_Assignments[ShamanPower.player]
								return not (a and (a[1] or 0) == 0)
							end,
						},
						exclude_fire_empty_note = {
							order = 2.9035,
							type = "description",
							name = "|cffffa040Fire is set to Empty, so Drop All already skips it. This setting applies once you assign a Fire totem.|r",
							hidden = function()
								local a = ShamanPower_Assignments and ShamanPower.player and ShamanPower_Assignments[ShamanPower.player]
								return not (a and (a[2] or 0) == 0)
							end,
						},
						exclude_water_empty_note = {
							order = 2.9045,
							type = "description",
							name = "|cffffa040Water is set to Empty, so Drop All already skips it. This setting applies once you assign a Water totem.|r",
							hidden = function()
								local a = ShamanPower_Assignments and ShamanPower.player and ShamanPower_Assignments[ShamanPower.player]
								return not (a and (a[3] or 0) == 0)
							end,
						},
						exclude_air_empty_note = {
							order = 2.9055,
							type = "description",
							name = "|cffffa040Air is set to Empty, so Drop All already skips it. This setting applies once you assign an Air totem.|r",
							hidden = function()
								local a = ShamanPower_Assignments and ShamanPower.player and ShamanPower_Assignments[ShamanPower.player]
								return not (a and (a[4] or 0) == 0)
							end,
						},
					}
				},
				macros_section = {
					order = 3.5,
					name = "Macros",
					type = "group",
					disabled = function(info)
						return not isShaman
					end,
					args = {
						macros_desc = {
							order = 0,
							type = "description",
							name = "Create macros for your assigned totems. After creating them, open Esc > Macros and drag them to your action bar - they auto-update when you change assignments."
						},
						create_macros = {
							order = 1,
							type = "execute",
							name = "Create or Update Macros",
							desc = "Creates or updates the following macros:\nSP_Earth, SP_Fire, SP_Water, SP_Air - Cast assigned totem\nSP_DropAll - Cast all totems in sequence\nSP_Recall - Totemic Call"
								.. (SPCompat.FOREVER and "\nSP_Ancestors, SP_Spirits - Call of the Ancestors / Spirits, while that extra totem bar is on" or ""),
							width = 1.3,
							func = function()
								if InCombatLockdown() then
									print("ShamanPower: Cannot update macros in combat")
									return
								end
								-- (3.0.9.21) this turns ShamanPower's macros back on (Remove ShamanPower Macros turned them off)
								ShamanPower.db.char.noMacros = nil
								LibStub("AceConfigRegistry-3.0"):NotifyChange("ShamanPower")
								if ShamanPower:MacrosWindowOpen() then
									ShamanPower:UpdateSPMacros()   -- (waits for the window)
									print("ShamanPower: Macros will be made when you close the Macros window.")
									return
								end
								-- say so when the macro lists are full: before, this claimed success either way
								if not ShamanPower:ReportMacroResult(ShamanPower:UpdateSPMacros(), "click Create/Update Macros again") then return end
								print("ShamanPower: Macros created! Check your macro panel (Esc -> Macros)")
							end
						},
						-- (3.0.9.24, Mravci on CurseForge: a Shift-key Totemic Recall in the castsequence macro) off to start
						dropall_shift_recall = {
							order = 1.5,
							type = "toggle",
							width = "full",
							name = "SP_DropAll Macro: Hold Shift to Recall Totems",   -- (the owner's pick, 12-17)
							desc = "Hold Shift when you press your SP_DropAll macro to cast " .. SPCompat.SpellLabel(36936, "Totemic Recall")
								.. " instead of the next totem.",
							disabled = function() return ShamanPower:MacrosOff() end,
							get = function() return ShamanPower.opt.dropAllShiftRecall == true end,
							set = function(_, v)
								ShamanPower.opt.dropAllShiftRecall = v and true or nil
								ShamanPower:UpdateSPMacros()   -- (waits for a fight or the Macros window by itself)
							end,
						},
						-- (3.0.9.21, bronka on Discord: "how to get the addon to stop creating SP_ macros?") this character only
						macros_off_note = {
							order = 0.5,
							type = "description",
							name = "|cffffd200ShamanPower makes no macros on this character.|r Create or Update Macros turns them back on.",
							hidden = function() return not ShamanPower:MacrosOff() end,
						},
						remove_macros = {
							order = 2,
							type = "execute",
							name = "Remove ShamanPower Macros",
							desc = "Deletes ShamanPower's macros on this character, and ShamanPower stops making them. Create or Update Macros brings them back.",
							width = 1.3,
							func = function()
								ShamanPower:ShowSPDialog({
									key = "removeSPMacros",
									title = "Remove ShamanPower Macros?",
									text = "Deletes ShamanPower's macros on this character and stops making them. Create or Update Macros brings them back.",
									buttons = {
										{ text = "Remove", onClick = function()
											local n = ShamanPower:RemoveSPMacros()
											if n == nil then
												print("|cff0070ddShamanPower:|r ShamanPower's macros are removed when you close the Macros window (or the fight ends).")
											else
												print("|cff0070ddShamanPower:|r Removed " .. n .. " ShamanPower macro" .. (n == 1 and "" or "s") .. ". ShamanPower won't make them again on this character.")
											end
											LibStub("AceConfigRegistry-3.0"):NotifyChange("ShamanPower")
										end },
										{ text = "Cancel" },
									},
								})
							end,
						},
					}
				},
				loadouts_section = {
					order = 3.7,
					name = "Totem Loadouts",
					type = "group",
					disabled = function(info)
						return not isShaman
					end,
					args = loadoutArgs,
				},
			}
		},
		fluffy = {
			order = 3,
			name = "Look & Feel",
			desc = "UI customization options (requested by FluffyKable)",
			type = "group",
			childGroups = "tree",
			cmdHidden = true,
			args = {
				fluffy_header = {
					order = 0,
					type = "description",
					name = "    |cffffd200Fluffy Settings|r\n    UI customization options - dedicated to |cff0070deFluffyKable|r from the Shaman Discord.",
					fontSize = "medium",
				},
				layout_section = {
					order = 1,
					name = "Layout",
					type = "group",
					args = {
						layout_desc = {
							order = 0,
							type = "description",
							name = "Control the orientation of your bars and how flyout menus appear.",
						},
						element_color_palette = {
							order = 0.5,
							type = "select",
							name = "Element Colors",
							desc = "The color each element is drawn in: Compact lines, alerts, party counters"
								.. " and anything else colored by element."
								.. " ShamanPower classic has brown Earth and pale Air. Blizzard matches the game's own totem bar"
								.. " (and our flyout arrows): green Earth, orange Fire, blue Water, purple Air. Custom lets you pick all four.",
							width = 1.4,
							values = { classic = "ShamanPower classic (brown Earth)", blizzard = "Blizzard totem bar (green Earth)", custom = "Custom",
								shamanpower = "ShamanPower (the logo's colors)" },
							sorting = { "classic", "blizzard", "custom", "shamanpower" },
							get = function(info) return ShamanPower.opt.elementColorPalette or ShamanPower:DefaultElementPalette() end,
							set = function(info, val)
								if val == "custom" and not ShamanPower.opt.elementColorsCustom then
									-- start from whatever is showing now
									local t = {}
									for e = 1, 4 do local r, g, b = ShamanPower:ElementPaletteColor(e); t[e] = { r = r, g = g, b = b } end
									ShamanPower.opt.elementColorsCustom = t
								end
								ShamanPower.opt.elementColorPalette = val
								ShamanPower:ApplyElementColors()
							end,
						},
						element_color_1 = {
							order = 0.51,
							type = "color",
							name = "Earth",
							width = 0.6,
							hidden = function(info) return (ShamanPower.opt.elementColorPalette or ShamanPower:DefaultElementPalette()) ~= "custom" end,
							get = function(info) return ShamanPower:ElementPaletteColor(1) end,
							set = function(info, r, g, b)
								ShamanPower:EnsureProfileTable("elementColorsCustom")
								ShamanPower.opt.elementColorsCustom[1] = { r = r, g = g, b = b }
								ShamanPower:ApplyElementColors()
							end,
						},
						element_color_2 = {
							order = 0.52,
							type = "color",
							name = "Fire",
							width = 0.6,
							hidden = function(info) return (ShamanPower.opt.elementColorPalette or ShamanPower:DefaultElementPalette()) ~= "custom" end,
							get = function(info) return ShamanPower:ElementPaletteColor(2) end,
							set = function(info, r, g, b)
								ShamanPower:EnsureProfileTable("elementColorsCustom")
								ShamanPower.opt.elementColorsCustom[2] = { r = r, g = g, b = b }
								ShamanPower:ApplyElementColors()
							end,
						},
						element_color_3 = {
							order = 0.53,
							type = "color",
							name = "Water",
							width = 0.6,
							hidden = function(info) return (ShamanPower.opt.elementColorPalette or ShamanPower:DefaultElementPalette()) ~= "custom" end,
							get = function(info) return ShamanPower:ElementPaletteColor(3) end,
							set = function(info, r, g, b)
								ShamanPower:EnsureProfileTable("elementColorsCustom")
								ShamanPower.opt.elementColorsCustom[3] = { r = r, g = g, b = b }
								ShamanPower:ApplyElementColors()
							end,
						},
						element_color_4 = {
							order = 0.54,
							type = "color",
							name = "Air",
							width = 0.6,
							hidden = function(info) return (ShamanPower.opt.elementColorPalette or ShamanPower:DefaultElementPalette()) ~= "custom" end,
							get = function(info) return ShamanPower:ElementPaletteColor(4) end,
							set = function(info, r, g, b)
								ShamanPower:EnsureProfileTable("elementColorsCustom")
								ShamanPower.opt.elementColorsCustom[4] = { r = r, g = g, b = b }
								ShamanPower:ApplyElementColors()
							end,
						},
						element_color_reset = {
							order = 0.59,
							type = "execute",
							name = "Reset Element Colors",
							desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
							width = 1.0,
							hidden = function(info) return ShamanPower.opt.elementColorPalette == nil or ShamanPower.opt.elementColorPalette == ShamanPower:DefaultElementPalette() end,
							func = function() ShamanPower:ConfirmResetSection("colors") end,
						},
						layout = {
							order = 1,
							type = "select",
							width = 1.4,
							name = "Totem Bar Layout",
							desc = WithNotes("Choose the Totem Bar's direction. Square (2 x 2): your totems two by two in your Totem Order (first top left, second top right, third bottom left, fourth bottom right), with Drop All and Totemic Call beside them. The top row's flyouts open up and the bottom row's open down."
								.. " Square is for the icon styles: with Grid (every totem), Dropped Totems or Blizzard's Totem Bar the bar stays a row.",
								CompactOn, "Compact style is on: the bar's direction comes from Compact Style > Lines, and totem flyouts open from the end of the lines. This setting is not used for that."),
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.layout
							end,
							set = function(info, val)
								-- Don't change layout in combat
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r the bar layout cannot change during combat - try again after the fight."); return end

								-- Initialize cdbarLayout if not set, so changing totem bar doesn't affect CD bar
								if ShamanPower.opt.cdbarLayout == nil then
									ShamanPower.opt.cdbarLayout = ShamanPower.opt.layout
								end

								-- Save current autoButton screen position before layout change
								local oldLayout = ShamanPower.opt.layout
								local autoBtn = ShamanPower.autoButton
								local header = ShamanPower.Header
								local oldCenterX, oldCenterY
								if autoBtn and autoBtn:IsShown() then
									oldCenterX, oldCenterY = autoBtn:GetCenter()
								end

								-- Change the layout
								ShamanPower.opt.layout = val
								ShamanPower:UpdateLayout()
								ShamanPower:UpdateRoster()

								-- Restore position so autoButton stays in same screen location
								-- (one with no saved spot was just put back on its default one)
								if oldCenterX and oldCenterY and autoBtn and header and ShamanPower:TotemBarRecord() then
									local newCenterX, newCenterY = autoBtn:GetCenter()
									if newCenterX and newCenterY then
										-- Calculate the offset needed
										local deltaX = oldCenterX - newCenterX
										local deltaY = oldCenterY - newCenterY

										-- Move the main frame to compensate
										local frame = _G["ShamanPowerFrame"]
										if frame and not InCombatLockdown() then
											local point, relativeTo, relativePoint, xOfs, yOfs = frame:GetPoint()
											if point and xOfs and yOfs then
												frame:ClearAllPoints()
												frame:SetPoint(point, relativeTo, relativePoint, xOfs + deltaX, yOfs + deltaY)
												ShamanPower:SaveFramePosition(frame)
											end
										end
									end
								end

								-- Update cooldown bar position for new layout
								ShamanPower:UpdateCooldownBar()
							end,
							values = {
								["Horizontal"] = "Horizontal",
								["Vertical"] = "Vertical (Right)",
								["VerticalLeft"] = "Vertical (Left)",
								["Square"] = "Square (2 x 2)",   -- (3.0.9.20, mockup A121: isak's ask)
							},
							sorting = { "Horizontal", "Vertical", "VerticalLeft", "Square" },
						},
						totem_flyout_direction = {
							order = 1.2,
							type = "select",
							name = "Totem Flyout Direction",
							desc = "Direction totem flyouts appear when totem bar is horizontal",
							width = 1.0,
							hidden = function(info)
								-- Compact decides the bar's direction itself, so ask the bar, not opt.layout. Square (3.0.9.20):
								-- its flyouts open away from it (top row up, bottom row down), so nothing to pick
								return not ShamanPower.opt.showTotemFlyouts or not ShamanPower:IsTotemBarHorizontal()
									or ShamanPower:TotemBarSquare()
							end,
							values = {
								["auto"] = "Auto",
								["above"] = "Above",
								["below"] = "Below",
							},
							get = function(info)
								return ShamanPower.opt.totemFlyoutDirection or "auto"
							end,
							set = function(info, val)
								ShamanPower.opt.totemFlyoutDirection = val
								-- Update all totem flyouts (UpdateFlyoutVisibility handles positioning)
								for element = 1, 4 do
									if ShamanPower.totemFlyouts[element] then
										ShamanPower:UpdateFlyoutVisibility(element)
									end
								end
								-- Update ES flyout if it exists
								if ShamanPower.CreateEarthShieldFlyout then
									ShamanPower:CreateEarthShieldFlyout()
								end
							end,
						},
						activeOverlayDirection = {
							order = 1.3,
							type = "select",
							name = "Dropped Totem Indicator Position",
							desc = AvailableShieldNotes(WithNotes("Where the indicator for a dropped, non-assigned totem"
								.. " (and the Earth Shield one) extends from its button. Auto puts it above a horizontal bar"
								.. " and on the flyout side of a vertical one.",
								CompactOn, "Compact style is on: it has no separate dropped-totem indicator"
									.. " (the line is whatever is down), so this does nothing right now.",
								function() return not CompactOn() and ShamanPower.opt.activeTotemAsMain end, "TotemTimers Style or Single Totem is on: the dropped totem is shown on the button itself, so only the Earth Shield indicator uses this.",
								function() return not CompactOn() and ShamanPower.opt.dynamicTotemMode end,
								"Dynamic Mode is on: whatever you drop becomes the assigned totem,"
									.. " so there is never a separate dropped-totem indicator to place.")),
							width = 1.4,
							values = { auto = "Auto", above = "Above", below = "Below", left = "Left", right = "Right" },
							sorting = { "auto", "above", "below", "left", "right" },
							disabled = function(info)
								return CompactOn()
							end,
							get = function(info)
								return ShamanPower.opt.activeOverlayDirection or "auto"
							end,
							set = function(info, val)
								ShamanPower.opt.activeOverlayDirection = val
								ShamanPower:PositionActiveOverlays()
							end
						},
						-- (3.0.9.26, KoDu on Discord 12-02 and 12-23: the dropped totem's icon sat on the duration bar) the
						-- indicator further out from its button, the way it pops out; 0 (unset) = right next to it, as before
						activeOverlayDistance = {
							order = 1.35,
							type = "range",
							name = "Dropped Totem Indicator Distance",
							desc = AvailableShieldNotes(WithNotes("How far the indicator for a dropped, non-assigned totem"
								.. " (and the Earth Shield one) sits from its button, in pixels, the way Dropped Totem Indicator"
								.. " Position points. Move it out past a duration bar, its time or a pulse bar on that side."
								.. " At 0 it sits right next to its button.",
								CompactOn, "Compact style is on: it has no separate dropped-totem indicator"
									.. " (the line is whatever is down), so this does nothing right now.",
								function() return not CompactOn() and ShamanPower.opt.activeTotemAsMain end, "TotemTimers Style or Single Totem is on: the dropped totem is shown on the button itself, so only the Earth Shield indicator uses this.",
								function() return not CompactOn() and ShamanPower.opt.dynamicTotemMode end,
								"Dynamic Mode is on: whatever you drop becomes the assigned totem,"
									.. " so there is never a separate dropped-totem indicator to place.")),
							width = 1.4,
							min = 0, max = 60, step = 1,
							disabled = function(info)
								return CompactOn()
							end,
							get = function(info)
								return tonumber(ShamanPower.opt.activeOverlayDistance) or 0
							end,
							set = function(info, val)
								val = math.floor((tonumber(val) or 0) + 0.5)
								if val < 0 then val = 0 end
								ShamanPower.opt.activeOverlayDistance = val
								ShamanPower:PositionActiveOverlays()
							end
						},
						cdbarLayout = {
							order = 1.5,
							type = "select",
							width = 1.4,
							name = "Cooldown Bar Layout",
							desc = "Choose the Cooldown Bar's direction, separately from the Totem Bar.",
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cdbarLayout or ShamanPower.opt.layout
							end,
							set = function(info, val)
								-- Don't change layout in combat
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r the bar layout cannot change during combat - try again after the fight."); return end
								ShamanPower.opt.cdbarLayout = val
								ShamanPower:UpdateCooldownBarLayout()
								ShamanPower:UpdateCooldownBar()
								-- Re-layout the shield and weapon imbue flyouts for new direction
								if ShamanPower.LayoutShieldFlyout then
									ShamanPower:LayoutShieldFlyout()
								end
								if ShamanPower.LayoutWeaponImbueFlyout then
									ShamanPower:LayoutWeaponImbueFlyout()
								end
							end,
							values = {
								["Horizontal"] = "Horizontal",
								["Vertical"] = "Vertical (Right)",
								["VerticalLeft"] = "Vertical (Left)",
							}
						},
						cdbar_flyout_direction = {
							disabled = function(info) return not isShaman or not ShamanPower.opt.showCooldownBar end,
							order = 1.7,
							type = "select",
							name = "Cooldown Flyout Direction",
							desc = "Direction cooldown bar flyouts appear when cooldown bar is horizontal",
							width = 1.0,
							hidden = function(info)
								local cdLayout = ShamanPower.opt.cdbarLayout or ShamanPower.opt.layout
								return cdLayout ~= "Horizontal"
							end,
							values = {
								["auto"] = "Auto",
								["above"] = "Above",
								["below"] = "Below",
							},
							get = function(info)
								return ShamanPower.opt.cdbarFlyoutDirection or "auto"
							end,
							set = function(info, val)
								-- Don't move the flyouts in combat
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r the flyout direction cannot change during combat - try again after the fight."); return end
								ShamanPower.opt.cdbarFlyoutDirection = val
								-- Re-layout the shield and weapon imbue flyouts for new direction
								if ShamanPower.LayoutShieldFlyout then
									ShamanPower:LayoutShieldFlyout()
								end
								if ShamanPower.LayoutWeaponImbueFlyout then
									ShamanPower:LayoutWeaponImbueFlyout()
								end
							end,
						},
						swap_flyout_clicks = {
							order = 2,
							type = "toggle",
							name = "Swap Left and Right Click in Flyouts",
							desc = "Swap mouse buttons on totem flyout menus: Left-click assigns totem, Right-click casts (default is Left=cast, Right=assign)",
							-- Mainline clients get the full swap in Appearance instead (same saved setting)
							hidden = function(info)
								return (ShamanPower.ApplyClickSwap and SPCompat.FOREVER) and true or false
							end,
							width = "full",
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.swapFlyoutClickButtons
							end,
							set = function(info, val)
								if InCombatLockdown() then
									print("|cff0070ddShamanPower:|r the mouse buttons cannot be swapped in combat")
									return
								end
								ShamanPower.opt.swapFlyoutClickButtons = val
								-- Just update click attributes on existing buttons
								ShamanPower:UpdateFlyoutClickBehavior()
								ShamanPower:SetupKeybindings()   -- action bar keys sent to the new cast click
							end
						},
						shift_right_click_pulls_totem = {
							-- Totem Bar > Clicks, under Flyout Requires Right-Click (WoW: Forever)
							order = 3.05,
							type = "toggle",
							name = "Shift+Right-Click Pulls That Totem Back",
							desc = "While Flyout Requires Right-Click is on: right-click opens the flyout and shift+right-click pulls just that totem back. With Swap Left and Right Click on, it is left-click and shift+left-click.",
							width = "full",
							hidden = function(info)
								return not (ShamanPower.opt.flyoutRequiresClick and ShamanPower.TotemDestroySupported and ShamanPower:TotemDestroySupported())
									or ShamanPower:FlyoutBoxMode()
							end,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
							end,
							get = function(info)
								return ShamanPower.opt.shiftRightClickPullsTotem == true
							end,
							set = function(info, val)
								ShamanPower.opt.shiftRightClickPullsTotem = val or nil
								if not InCombatLockdown() then
									ShamanPower:UpdateMiniTotemBar()
									ShamanPower:UpdateTotemFlyoutEnabled()
								end
							end
						},
						flyout_requires_click = {
							order = 3,
							type = "toggle",
							name = "Flyout Requires Right-Click",
							desc = "Flyouts only appear when you right-click the button instead of on mouseover. Applies to both totem bar and cooldown bar (shield/imbue) flyouts. Right-click the flyout totem to assign it. Note: Disables right-click to destroy totems.",
							width = "full",
							-- retired where flyouts open from arrows ("Open Flyouts Only From the Arrow" replaces it)
							hidden = function(info)
								return (ShamanPower:FlyoutBoxMode()) and true or false
							end,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
							end,
							get = function(info)
								return ShamanPower.opt.flyoutRequiresClick
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutRequiresClick = val
								-- one or the other: the right-click opens the flyout now, so it no longer pulls the totem back
								if val then ShamanPower.opt.rightClickDestroysTotem = nil end
								if not InCombatLockdown() then ShamanPower:UpdateMiniTotemBar() end
								ShamanPower:UpdateTotemFlyoutEnabled()
							end
						},
						totem_flyout_button_size = FlyoutSizeOption(3.4, "full", "totemFlyoutButtonSize", 28,
							"Totem Flyout Icon Size (icon bar)",
							"How big the icons in the totem flyouts are while the totem bar shows icons. 28 is the classic size."
								.. " Compact has its own slider under Appearance > Flyouts. The totem bar's scale still applies on top.",
							"ApplyTotemFlyoutButtonSize", function() return not ShamanPower.opt.showTotemFlyouts end),
						flyout_combat_header = {
							order = 3.5,
							type = "header",
							name = "Flyouts (totem bar and cooldown bar)",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
						},
						flyout_style = {
							order = 5,
							type = "select",
							name = "Flyout Style",
							desc = "|cffffd100Icons only|r: show just the totem icons.\n|cffffd100Blizzard frame|r: add Blizzard's flyout background and border in the element's color, with a close tab at the far end.",
							width = "full",
							values = { icons = "Icons only", frame = "Blizzard frame" },
							sorting = { "icons", "frame" },
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								-- also governs the shield / imbue flyouts, so it stays usable with totem flyouts off
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.flyoutStyle or "icons"
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutStyle = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect after combat.")
									return
								end
								for _, entry in pairs(ShamanPower.boxFlyouts or {}) do pcall(entry.relayout) end
							end
						},
						flyout_frame_opacity = {
							order = 6,
							type = "range",
							name = "Background Opacity",
							desc = "How visible the Blizzard flyout's border and background are. Lower makes them more see-through.",
							min = 0.1, max = 1.0, step = 0.05,
							isPercent = true,
							width = "full",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
									or (ShamanPower.opt.flyoutStyle or "icons") ~= "frame"
							end,
							get = function(info)
								return ShamanPower.opt.flyoutFrameOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutFrameOpacity = val
								-- artwork only, so this is safe to apply at any time, even in combat
								for _, entry in pairs(ShamanPower.boxFlyouts or {}) do
									ShamanPower:DressFlyoutFrame(entry.flyout)
								end
							end
						},
						flyout_close_on_cast = {
							order = 4.5,
							type = "toggle",
							name = "Close Flyout After Casting From It",
							desc = "Clicking a totem, shield or imbue in a flyout casts it and closes the flyout in the same click. Turn it off to keep the flyout open until you close it yourself (handy for dropping several totems in a row).",
							width = "full",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								-- also governs the shield / imbue flyouts, so it stays usable with totem flyouts off
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.flyoutCloseOnCast ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutCloseOnCast = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect after combat.")
								end
								ShamanPower:ApplyFlyoutPickMacros()
							end
						},
						flyout_route_bar_keys = {
							order = 4.6,
							type = "toggle",
							name = "Action Bar Keys Also Close the Flyout",
							desc = "If a totem, shield or imbue in an open flyout is also on your action bars, pressing that keybind casts it and closes the flyout, even in combat.\n\nOnly for the plain spell on your action bar, not macros. Those action buttons will not show their press animation. Turn this off to leave your action bar keys alone.",
							width = "full",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
									or ShamanPower.opt.flyoutCloseOnCast == false
							end,
							get = function(info)
								return ShamanPower.opt.flyoutRouteBarKeys ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutRouteBarKeys = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect after combat.")
								end
								ShamanPower:SetupKeybindings()
							end
						},
						swap_all_clicks = {
							order = 3.6,
							type = "toggle",
							name = "Swap Left and Right Click",
							desc = "Flips the mouse on ShamanPower's buttons, so right-click is the main action everywhere.\n\nTotem buttons: right-click drops the totem, left-click does the other action (pull it back or Totemic Call, shift for the shifted one).\nTotem flyouts: right-click casts, left-click assigns.\nShield flyout: right-click casts and sets the default, left-click only sets it.\nWeapon imbues: right-click is the main hand, left-click the off hand.\nDrop All: right-click drops, left-click recalls.\n\nCooldown buttons with a single action work with either click. Your keybinds keep doing what they did.",
							width = "full",
							hidden = function(info)
								return not (ShamanPower.ApplyClickSwap and SPCompat.FOREVER)
							end,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.swapFlyoutClickButtons == true
							end,
							set = function(info, val)
								if InCombatLockdown() then
									print("|cff0070ddShamanPower:|r the mouse buttons cannot be swapped in combat")
									return
								end
								ShamanPower.opt.swapFlyoutClickButtons = val
								ShamanPower:UpdateFlyoutClickBehavior()   -- totem flyouts (rebuilt in box mode)
								ShamanPower:ApplyClickSwap()
								ShamanPower:SetupKeybindings()
								if ShamanPower.RouteFlyoutBarKeys then ShamanPower:RouteFlyoutBarKeys() end
							end
						},
						flyout_reset = {
							order = 6.9,
							type = "execute",
							name = "Reset Flyout Look and Behavior",
							desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							func = function() ShamanPower:ConfirmResetSection("flyouts") end,
						},
						flyout_blizzard_arrows = {
							order = 4.1,
							type = "toggle",
							name = "Blizzard-Style Flyout Arrows",
							desc = "Flyouts work like Blizzard's own totem bar: a small arrow tab on each button opens its flyout, by a click or a key (the ShamanPower Flyouts key bindings). Off: flyouts open when you hover, in combat too, as on Anniversary."
								.. "\n\n|cffffa040Reload to use the new flyout style.|r",
							width = "full",
							-- WoW: Forever, where secure snippets work (without them the arrows are the only way)
							hidden = function(info)
								return not SPCompat.FOREVER or not (SPCompat and SPCompat.SecureSnippetsWork and SPCompat.SecureSnippetsWork())
							end,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
							end,
							get = function(info)
								return ShamanPower.opt.flyoutBlizzardArrows and true or false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutBlizzardArrows = val or nil
								if (val and true or false) == ShamanPower:BlizzardStyleFlyouts() then return end   -- back to what is built
								ShamanPower:ShowSPDialog({
									key = "flyout_style_reload",
									title = "Reload to switch flyouts?",
									text = "Reload to use the new flyout style.",
									buttons = {
										{ text = "Reload Now", onClick = function() ReloadUI() end },
										{ text = "Later" },
									},
								})
							end
						},
						flyout_arrows_always = {
							order = 4.2,
							type = "toggle",
							name = "Always Show the Flyout Arrows",
							desc = "Keeps the small arrow tab on every button that has a flyout, out of combat as well. Off: the arrows only appear when a fight starts, and out of combat flyouts simply open when you hover.",
							width = "full",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								return not isShaman or ShamanPower.opt.flyoutArrowOnly == true
							end,
							get = function(info)
								return (ShamanPower.opt.flyoutArrowsAlways or ShamanPower.opt.flyoutArrowOnly) and true or false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutArrowsAlways = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect when the fight ends.")
									return
								end
								ShamanPower:RefreshFlyoutLayout()
							end
						},
						flyout_arrow_only = {
							order = 4.3,
							type = "toggle",
							name = "Open Flyouts Only From the Arrow or a Keybind",
							desc = "Open flyouts with their arrows or keybinds, in or out of combat. They stay open until you pick from them or press the arrow or key again. Hovering does not open them. The arrows are always shown.",
							width = "full",
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.flyoutArrowOnly == true
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutArrowOnly = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect when the fight ends.")
									return
								end
								ShamanPower:UpdateTotemFlyoutEnabled()
								ShamanPower:RefreshFlyoutLayout()
							end
						},
						flyout_show_empty = {
							order = 4.7,
							type = "toggle",
							name = "Show Empty Choice in Flyouts",
							desc = "Adds an Empty choice to each totem flyout, as on Blizzard's totem bar. Pick it, in or out of combat, to leave that element with no totem: Call of the Elements and Drop All skip it, and the button casts nothing until you pick a totem again.",
							width = "full",
							hidden = function(info)
								-- Call of the Elements only (WoW: Forever); Anniversary has no totem sets
								return not isShaman or not SPCompat.FOREVER
							end,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
							end,
							get = function(info)
								return ShamanPower.opt.flyoutShowEmpty ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutShowEmpty = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect after a /reload or your next login.")
									return
								end
								for element = 1, 4 do ShamanPower:RebuildTotemFlyout(element) end
							end
						},
						flyout_single_open = {
							order = 4,
							type = "toggle",
							name = "In Combat: Opening One Flyout Closes the Others",
							desc = "In combat, flyouts open from the arrow tab on each totem button. With this on, clicking an arrow closes any other open flyout, so only one is ever open. Turn it off to let several stay open until you pick a totem or close them.",
							width = "full",
							-- only meaningful where the arrow flyouts exist (clients whose secure snippets are broken)
							hidden = function(info)
								return not (ShamanPower:FlyoutBoxMode())
							end,
							disabled = function(info)
								-- also governs the shield / imbue flyouts, so it stays usable with totem flyouts off
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.flyoutSingleOpen ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.flyoutSingleOpen = val
								if InCombatLockdown() then
									print("|cff0070ddShamanPower|r: takes effect after combat.")
								end
								ShamanPower:ApplyFlyoutArrowMode()
							end
						},
					}
				},
				scale_section = {
					order = 2,
					name = "Scale",
					type = "group",
					args = {
						scale_reset = {
							order = 99,
							type = "execute",
							name = "Reset Scale Settings to Defaults",
							desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
							func = function() ShamanPower:ConfirmResetSection("scale") end,
						},
						scale_desc = {
							order = 0,
							type = "description",
							name = "Adjust the overall size of your bars and buttons.",
						},
						buffscale = {
							order = 1,
							name = "Totem Bar Scale",
							desc = "Adjust the size of the totem bar and main ShamanPower buttons",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.4,
							max = 3.0,
							step = 0.05,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.buffscale
							end,
							set = function(info, val)
								ShamanPower.opt.buffscale = val
								ShamanPower:UpdateLayout()
								ShamanPower:UpdateCooldownBarScale()
								ShamanPower:UpdateRoster()
							end
						},
						cooldownFlyoutButtonSize = FlyoutSizeOption(2.1, 1.5, "cooldownFlyoutButtonSize", 22,
							"Cooldown Bar Flyout Icon Size",
							"How big the icons in the shield and weapon imbue flyouts are. 22 is the classic size. The cooldown bar's scale still applies on top.",
							"ApplyCooldownFlyoutButtonSize", function() return not ShamanPower.opt.showCooldownBar end),
						cooldownBarScale = {
							order = 2,
							name = "Cooldown Bar Scale",
							desc = "Adjust the size of the cooldown tracker bar independently",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.4,
							max = 3.0,
							step = 0.05,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cooldownBarScale or 0.9
							end,
							set = function(info, val)
								ShamanPower.opt.cooldownBarScale = val
								ShamanPower:UpdateCooldownBarScale()
							end
						},
						assignmentsscale = {
							order = 3,
							name = L["Totem Assignments Scale"],
							desc = L["This allows you to adjust the overall size of the Totem Assignments Panel"],
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.4,
							max = 3.0,
							step = 0.05,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.configscale
							end,
							set = function(info, val)
								ShamanPower.opt.configscale = val
								ShamanPower:UpdateLayout()
								ShamanPower:UpdateRoster()
							end
						},
					}
				},
				opacity_section = {
					order = 3,
					name = "Opacity",
					type = "group",
					args = {
						opacity_reset = {
							order = 99,
							type = "execute",
							name = "Reset Opacity Settings to Defaults",
							desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
							func = function() ShamanPower:ConfirmResetSection("opacity") end,
						},
						opacity_desc = {
							order = 0,
							type = "description",
							name = "Control transparency of your bars. Use 'Full Opacity When Active' to highlight active totems/cooldowns.",
						},
						totemBarOpacity = {
							order = 1,
							name = "Totem Bar",
							desc = "Adjust the opacity/transparency of the totem bar",
							type = "range",
							width = 1.2,
							min = 0,
							max = 1.0,
							step = 0.05,
							isPercent = true,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.totemBarOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarOpacity = val
								ShamanPower:UpdateTotemBarOpacity()
							end
						},
						totemBarFullOpacityWhenActive = {
							order = 1.5,
							name = "Full Opacity When Totem Placed",
							desc = "Show a totem button at full opacity while a totem of that element is active, even if the opacity above is lower.",
							type = "toggle",
							width = "full",
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.totemBarFullOpacityWhenActive
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarFullOpacityWhenActive = val
								ShamanPower:UpdateTotemBarOpacity()
							end
						},
						-- Fade Elements With No Totem Down (a reviewer's ask, 3.0.9.1): one switch for the
						-- whole bar, never per totem. Gray stays for out of range.
						totemBarFadeNoTotem = {
							order = 1.6, type = "toggle", width = "full",
							name = "Fade Elements With No Totem Down",
							desc = "A button whose totem is not down fades to the opacity below. The elements you have down stay as they are.",
							disabled = function(info) return not isShaman end,
							get = function(info) return ShamanPower.opt.totemBarFadeNoTotem == true end,
							set = function(info, val)
								ShamanPower.opt.totemBarFadeNoTotem = val
								ShamanPower:UpdateTotemBarOpacity()
							end
						},
						totemBarFadeNoTotemOpacity = {
							order = 1.7, type = "range", width = 1.5,
							name = "Faded Opacity",
							desc = "How faint an element with no totem down is.",
							isPercent = true, min = 0.05, max = 0.9, step = 0.01,
							hidden = function(info) return not ShamanPower.opt.totemBarFadeNoTotem end,
							get = function(info) return ShamanPower.opt.totemBarFadeNoTotemOpacity or 0.4 end,
							set = function(info, val)
								ShamanPower.opt.totemBarFadeNoTotemOpacity = val
								ShamanPower:UpdateTotemBarOpacity()
							end
						},
						cooldownBarOpacity = {
							order = 2,
							name = "Cooldown Bar",
							desc = "Adjust the opacity/transparency of the cooldown bar",
							type = "range",
							width = 1.2,
							min = 0,
							max = 1.0,
							step = 0.05,
							isPercent = true,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cooldownBarOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.cooldownBarOpacity = val
								ShamanPower:UpdateCooldownBarOpacity()
							end
						},
						cooldownBarFullOpacityWhenActive = {
							order = 2.5,
							name = "Fully Visible While Active",
							desc = "Show cooldown buttons at full opacity when the buff is active or the ability is on cooldown",
							type = "toggle",
							width = "full",
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cooldownBarFullOpacityWhenActive
							end,
							set = function(info, val)
								ShamanPower.opt.cooldownBarFullOpacityWhenActive = val
								ShamanPower:UpdateCooldownBarOpacity()
							end
						},
						totemFlyoutOpacity = {
							order = 3,
							name = "Totem Flyouts",
							desc = "Adjust the opacity/transparency of the totem bar flyout menus",
							type = "range",
							width = 1.2,
							min = 0.1,
							max = 1.0,
							step = 0.05,
							isPercent = true,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showTotemFlyouts
							end,
							get = function(info)
								return ShamanPower.opt.totemFlyoutOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.totemFlyoutOpacity = val
								ShamanPower:UpdateTotemFlyoutOpacity()
							end
						},
						cooldownFlyoutOpacity = {
							order = 4,
							name = "Cooldown Bar Flyouts",
							desc = "Adjust the opacity/transparency of the cooldown bar flyout menus",
							type = "range",
							width = 1.2,
							min = 0.1,
							max = 1.0,
							step = 0.05,
							isPercent = true,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cooldownFlyoutOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.cooldownFlyoutOpacity = val
								ShamanPower:UpdateCooldownFlyoutOpacity()
							end
						},
					}
				},
				padding_section = {
					order = 4,
					name = "Button Padding",
					type = "group",
					args = {
						padding_reset = {
							order = 99,
							type = "execute",
							name = "Reset Button Padding to Defaults",
							desc = "Puts every setting in this section back to its default. Asks first. Positions are not changed.",
							func = function() ShamanPower:ConfirmResetSection("padding") end,
						},
						padding_desc = {
							order = 0,
							type = "description",
							name = "Adjust the spacing between buttons on your bars.",
						},
						totemBarPadding = {
							order = 1,
							name = "Totem Bar Padding",
							desc = "Adjust the spacing between totem bar buttons (in pixels). Below 0 the buttons overlap, so their borders meet.",
							type = "range",
							width = 1.5,
							min = -6,   -- (3.0.9.24, Raylan: below 0, no double borders between buttons)
							max = 20,
							step = 1,
							disabled = function(info)
								return not isShaman
							end,
							get = function(info)
								return ShamanPower.opt.totemBarPadding or 2
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarPadding = val
								-- (3.0.9.26, sayanel on Discord 12-18) laid out solo too: UpdateRoster lays the bar out only in a group
								ShamanPower:UpdateLayout()
								ShamanPower:UpdateRoster()
							end
						},
						cooldownBarPadding = {
							order = 2,
							name = "Cooldown Bar Padding",
							desc = "Adjust the spacing between cooldown bar buttons (in pixels)",
							type = "range",
							width = 1.5,
							min = 0,
							max = 20,
							step = 1,
							disabled = function(info)
								return not isShaman or not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.cooldownBarPadding or 2
							end,
							set = function(info, val)
								ShamanPower.opt.cooldownBarPadding = val
								ShamanPower:UpdateCooldownBar()
							end
						},
					}
				},
				visibility_section = {
					order = 5,
					name = "Frame Visibility",
					type = "group",
					args = {
						visibility_desc = {
							order = 0,
							type = "description",
							name = "Show or hide backgrounds, labels and drag handles.",
						},
						hide_totem_bar_frame = {
							order = 1,
							type = "toggle",
							name = "Hide Totem Bar Frame",
							desc = "Hide the background and border around the totem bar (show icons only)",
							width = 1.5,
							get = function(info)
								return ShamanPower.opt.hideTotemBarFrame
							end,
							set = function(info, val)
								ShamanPower.opt.hideTotemBarFrame = val
								ShamanPower:UpdateTotemBarFrame()
							end
						},
						hide_cooldown_bar_frame = {
							order = 2,
							type = "toggle",
							name = "Hide Cooldown Bar Frame",
							desc = "Hide the background and border around the cooldown bar (show icons only)",
							width = 1.5,
							disabled = function(info)
								return not ShamanPower.opt.showCooldownBar
							end,
							get = function(info)
								return ShamanPower.opt.hideCooldownBarFrame
							end,
							set = function(info, val)
								ShamanPower.opt.hideCooldownBarFrame = val
								ShamanPower:UpdateCooldownBarFrame()
							end
						},
						hide_earth_shield_text = {
							order = 3,
							type = "toggle",
							name = "Hide Earth Shield Text",
							desc = WithNotes("Hide the Earth Shield target name text below the button on the totem bar",
								CompactOn, "Compact style never shows the target name on the Earth Shield line, so this only matters on the icon bar."),
							hidden = function(info) return not ShamanPower:HasEarthShield() end,
							width = 1.5,
							get = function(info)
								return ShamanPower.opt.hideEarthShieldText
							end,
							set = function(info, val)
								ShamanPower.opt.hideEarthShieldText = val
								ShamanPower:UpdateEarthShieldButton()
							end
						},
						show_button_keybinds = {
							order = 4,
							type = "toggle",
							name = "Show Keybinds on Buttons",
							desc = "Display keybind text on buttons (top-right corner)",
							width = 1.5,
							get = function(info)
								return ShamanPower.opt.showButtonKeybinds
							end,
							set = function(info, val)
								ShamanPower.opt.showButtonKeybinds = val
								ShamanPower:UpdateButtonKeybindText()
								-- and again shortly after, in case the first pass ran before the
								-- spell names were available
								if val and ShamanPower.QueueKeybindTextRefresh then ShamanPower:QueueKeybindTextRefresh() end
							end
						},
						keybind_source = {
							order = 4.1,
							type = "select",
							name = "Key to Show",
							desc = "Which key the buttons show when a spell is bound in two places. Action Bar Key First: the key from your action bars, else ShamanPower's own. ShamanPower Key First: ShamanPower's own binding, else the action bar key. ShamanPower Key Only: only ShamanPower's own bindings (the flyout icons, which have none, then show no key).",
							width = 1.5,
							values = { actionbar = "Action Bar Key First", sp = "ShamanPower Key First", sponly = "ShamanPower Key Only" },
							sorting = { "actionbar", "sp", "sponly" },
							hidden = function() return not ShamanPower.opt.showButtonKeybinds end,
							get = function() return ShamanPower.opt.keybindSource or "actionbar" end,
							set = function(info, val)
								ShamanPower.opt.keybindSource = val
								ShamanPower:UpdateButtonKeybindText()
							end
						},
					}
				},
				texture_section = {
					order = 6,
					name = "Textures",
					type = "group",
					args = {
						texture_desc = {
							order = 0,
							type = "description",
							name = function()
								return "The background and border of the totem bar's panel - the box drawn behind the four totem buttons. (The icons, the flyouts, the cooldown bar and the Compact lines are not skinned by this.)"
									.. (PanelHidden() and PANEL_HIDDEN_NOTE or "")
							end,
						},
						skin = {
							order = 1,
							name = L["Background Textures"],
							desc = "The texture that fills the totem bar's panel (the box behind the totem buttons).",
							type = "select",
							width = 1.5,
							dialogControl = "LSM30_Background",
							values = AceGUIWidgetLSMlists.background,
							disabled = function(info)
								return not isShaman or PanelHidden()
							end,
							get = function(info)
								return ShamanPower.opt.skin
							end,
							set = function(info, val)
								ShamanPower.opt.skin = val
								ShamanPower:ApplySkin()
								ShamanPower:UpdateRoster()
							end
						},
						edges = {
							order = 2,
							name = L["Borders"],
							desc = "The border drawn around the totem bar's panel (the box behind the totem buttons).",
							type = "select",
							width = 1.5,
							dialogControl = "LSM30_Border",
							values = AceGUIWidgetLSMlists.border,
							disabled = function(info)
								return not isShaman or PanelHidden()
							end,
							get = function(info)
								return ShamanPower.opt.border
							end,
							set = function(info, val)
								ShamanPower.opt.border = val
								ShamanPower:ApplySkin()
								ShamanPower:UpdateRoster()
							end
						},
					}
				},
				cooldown_display_section = {
					order = 11,
					name = "Cooldown Display",
					type = "group",
					hidden = function(info)
						return not ShamanPower.opt.showCooldownBar
					end,
					args = {
						cdbar_display_desc = {
							order = 0,
							type = "description",
							name = "Customize how cooldowns and durations are displayed on the cooldown bar.",
						},
						cdbar_own_style = {
							order = 0.5,
							type = "toggle",
							name = "Do Not Mirror Totem Bar Style",
							desc = "Off: the shield and weapon imbue buttons work the way your totem bar style does (Totem Bar Style on General > Main). On: they use the style you pick below, whatever the totem bar uses.",
							width = "full",
							get = function(info) return ShamanPower.opt.cdbarOwnStyle == true end,
							set = function(info, val)
								ShamanPower.opt.cdbarOwnStyle = val and true or nil
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end,
						},
						cdbar_style = {
							order = 0.6,
							type = "select",
							name = "Cooldown Bar Style",
							desc = "Normal: the button is the one you assigned, lit only while it is up; another one that is up shows beside it, and yours grays out.\n\nTotemTimers Style: the button is the one that is up, with your assigned one in its corner.\n\nSingle Totem: the one that is up, without the corner.\n\nDynamic (PvP): the one that is up, and casting another one makes it your assigned one.\n\nGrid: your assigned one on the button, and every choice laid out beside it (no flyout): your assigned one edged in gold, the one that is up in green.",
							width = 1.4,
							hidden = function(info) return ShamanPower.opt.cdbarOwnStyle ~= true end,
							values = { normal = "Normal", totemtimers = "TotemTimers Style", single = "Single Totem", dynamic = "Dynamic (PvP)", grid = "Grid (every choice)" },
							sorting = { "normal", "totemtimers", "single", "dynamic", "grid" },
							get = function(info)
								local v = ShamanPower.opt.cdbarStyle
								if v == "normal" or v == "totemtimers" or v == "single" or v == "dynamic" or v == "grid" then return v end
								return "normal"
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarStyle = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end,
						},
						cdbar_show_progress_bars = {
							order = 1,
							type = "toggle",
							name = "Show Progress Bars",
							desc = "Progress bars on every item at once. Off: no item shows one, whatever its own Progress Bar setting says (those stay saved for when this is on again).",
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarShowProgressBars ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowProgressBars = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
							end
						},
						cdbar_show_color_sweep = {
							order = 2,
							type = "toggle",
							name = "Show Color Sweep Overlay",
							desc = "Show a gray sweep over the icon as time runs out.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarShowColorSweep ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowColorSweep = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
							end
						},
						cdbar_sweep_style = {
							order = 2.5,
							type = "select",
							name = "Sweep Style",
							desc = "Grays Out: the icon starts in color and gray covers it as time runs out. Fills Back In: the icon starts gray and its color comes back as time runs out. Clock Sweep: the classic clock sweep (shields and cooldowns; weapon imbues keep Vertical - Grays Out).",
							width = 1.2,
							values = {
								["greys"] = "Vertical - Grays Out",
								["fills"] = "Vertical - Fills Back In",
								["radial"] = "Clock Sweep",
							},
							disabled = function()
								return ShamanPower.opt.cdbarShowColorSweep == false
							end,
							get = function(info)
								return ShamanPower.opt.cdbarSweepStyle or "greys"
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarSweepStyle = val
								ShamanPower:UpdateCooldownBar()
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
							end
						},
						cdbar_sweep_direction = {
							order = 2.6,
							type = "select",
							name = "Sweep Direction",
							desc = "Where the gray (Grays Out) or color (Fills Back In) starts. With Clock Sweep, this only changes weapon imbues, which keep Vertical - Grays Out.",
							width = 1.2,
							values = { top = "From The Top", bottom = "From The Bottom" },
							sorting = { "top", "bottom" },
							hidden = function()
								return ShamanPower.opt.cdbarShowColorSweep == false
									or ((ShamanPower.opt.cdbarSweepStyle or "greys") == "radial" and ShamanPower.opt.cdbarShowImbues == false)
							end,
							get = function()
								return ShamanPower.opt.cdbarSweepDirection or (ShamanPower.opt.cdbarSweepStyle == "fills" and "bottom" or "top")
							end,
							set = function(_, val)
								ShamanPower.opt.cdbarSweepDirection = val
								ShamanPower:UpdateCooldownBar()
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end
							end,
						},
						cdbar_show_cd_text = {
							order = 3,
							type = "toggle",
							name = "Show Cooldown Text",
							desc = WithNotes("Show the time left as text on spell cooldowns and weapon imbues. Only used while Duration Text Location is set to None; any other location always shows the time. The shield's time shows only when Duration Text Location is set.",
								function() return (ShamanPower.opt.cdbarDurationTextLocation or "none") ~= "none" end, "Duration Text Location is set, so the time always shows. This setting only applies when the location is None."),
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarShowCDText ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowCDText = val
								if val and ShamanPower.EnableCountdownNumbers then ShamanPower:EnableCountdownNumbers() end
							end
						},
						cdbar_numbers_note = {
							order = 3.05,
							type = "description",
							name = "|cffffa040Turn on WoW's \"Show Numbers for Cooldowns\" setting to see the time left on the Cooldown Bar.|r",
							hidden = function()
								return not (ShamanPower.EngineCooldownsOn and ShamanPower:EngineCooldownsOn() and not ShamanPower:CountdownNumbersEnabled()
									and (ShamanPower.opt.cdbarShowCDText ~= false or (ShamanPower.opt.cdbarDurationTextLocation or "none") ~= "none"))
							end,
						},
						cdbar_numbers_button = {
							order = 3.06,
							type = "execute",
							name = "Turn on Show Numbers for Cooldowns",
							desc = "Turns on WoW's own cooldown numbers (Options > Action Bars). They then show on your action bars as well.",
							width = 1.6,
							hidden = function()
								return not (ShamanPower.EngineCooldownsOn and ShamanPower:EngineCooldownsOn() and not ShamanPower:CountdownNumbersEnabled()
									and (ShamanPower.opt.cdbarShowCDText ~= false or (ShamanPower.opt.cdbarDurationTextLocation or "none") ~= "none"))
							end,
							func = function() ShamanPower:EnableCountdownNumbers() end,
						},
						shield_charge_count = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowShields == false) and true or false end,
							order = 3.9,
							type = "toggle",
							name = "Show Shield Charge Count",
							desc = "Show the number of charges left in the corner of the shield button. Turn it off to show only the Shield Charge Bar.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarShowShieldCount ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowShieldCount = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
								if ShamanPower.UpdateCooldownBar then ShamanPower:UpdateCooldownBar() end
							end
						},
						shield_charge_colors = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowShields == false or ShamanPower.opt.cdbarShowShieldCount == false) and true or false end,
							order = 4,
							type = "toggle",
							name = "Color Shield Charges by Count",
							desc = "Color shield charge count based on remaining charges (Green=full, Yellow=half, Red=low). Disable for plain white text.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeColors ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.shieldChargeColors = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
							end
						},
						shield_charge_bar = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowShields == false) and true or false end,
							order = 4.1,
							type = "toggle",
							name = "Show Shield Charge Bar",
							desc = "Show a bar along the bottom of the shield button with one segment per charge, filled to the charges left: the same look as the charge bar on the Shield Charges display. It stays blue at every count, in and out of combat.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarShieldChargeBar and true or false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShieldChargeBar = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
								if ShamanPower.UpdateCooldownBar then ShamanPower:UpdateCooldownBar() end
							end
						},
						show_ankh_count = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowReincarnation == false) and true or false end,
							order = 4.5,
							type = "toggle",
							name = "Show Ankh Count on Reincarnation",
							desc = "Display the number of Ankhs in your inventory on the Reincarnation icon",
							width = "full",
							get = function(info)
								return ShamanPower.opt.showAnkhCount
							end,
							set = function(info, val)
								ShamanPower.opt.showAnkhCount = val
							end
						},
						spacer1 = {
							order = 5,
							type = "description",
							name = "\n",
							width = "full",
						},
						cdbar_progress_position = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowProgressBars == false) and true or false end,
							order = 6,
							type = "select",
							name = "Progress Bar Position",
							desc = "Position of the progress bar relative to icons",
							width = "full",
							values = {
								["left"] = "Left",
								["right"] = "Right",
								["top"] = "Top (Horizontal)",
								["top_vert"] = "Top (Vertical)",
								["bottom"] = "Bottom (Horizontal)",
								["bottom_vert"] = "Bottom (Vertical)",
								["on_icon"] = "On Icon (Left & Right)",
							},
							get = function(info)
								return ShamanPower.opt.cdbarProgressPosition or "left"
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarProgressPosition = val
								ShamanPower:RecreateCooldownBar()
							end
						},
						cdbar_progress_height = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowProgressBars == false) and true or false end,
							order = 7,
							type = "range",
							name = "Progress Bar Thickness",
							desc = "Size of the duration bar (height for horizontal bars, width for vertical bars)",
							width = "full",
							min = 3,
							max = 16,
							step = 1,
							get = function(info)
								return ShamanPower.opt.cdbarProgressBarHeight or 3
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarProgressBarHeight = val
								ShamanPower:UpdateCooldownBarProgressBars()
								ShamanPower:UpdateCooldownBarLayout()
							end
						},
						cdbar_gradient_direction = {
							-- Bar Gradient's direction for these bars (one per kind of bar; also on Appearance > Themes)
							order = 7.5, type = "select", name = "Progress Bar Gradient Direction", width = "full",
							desc = "Where the gradient starts on the cooldown bar's progress bars. Along the Bar follows each bar. Shown when Bar Gradient (Totem Bar > Duration Bars or Appearance > Themes) is not Flat.",
							hidden = function() return ShamanPower.opt.barGradient == nil or ShamanPower.opt.cdbarShowProgressBars == false end,
							values = function() return (ShamanPower:GradientDirectionValues("barGradient")) end,
							sorting = function() return select(2, ShamanPower:GradientDirectionValues("barGradient")) end,
							get = function() return ShamanPower:BarGradientDirection("cooldown") end,
							set = function(_, v) ShamanPower:SetBarGradientDirection("cooldown", v) end,
						},
						cdbar_spell_colors = {
							disabled = function(info) return (ShamanPower.opt.cdbarShowProgressBars == false) and true or false end,
							order = 8,
							type = "toggle",
							name = "Spell-Colored Progress Bars",
							desc = WithNotes("Color progress bars based on the spell"
								.. " (e.g. Lightning Shield = blue, Reincarnation = red, Flametongue = orange)."
								.. " The spell color replaces the green \"plenty of time\" color only:"
								.. " with less than 10 minutes left a bar still turns yellow, then red.",
								function() return ShamanPower.opt.cdbarShowProgressBars == false end,
								"\"Show Progress Bars\" is off, so there are no bars to color."),
							width = "full",
							get = function(info)
								return ShamanPower.opt.cdbarSpellColors or false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarSpellColors = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
							end
						},
						cdbar_timer_colors = {
							order = 3.04,
							type = "toggle",
							name = "Color the Shield and Imbue Timers",
							desc = "The shield's and the imbue's time left on the bar change color as they run out: the Buff Timers colors on"
								.. " Appearance > Colors & Borders (the same switch as there). While this is on, Time Turns Red While Running Out steps aside.",
							width = 1.0,
							get = function() return ShamanPower.opt.cdbarBuffTimerColors == true end,
							set = function(_, v)
								if v then ShamanPower.opt.cdbarBuffTimerColors = true else ShamanPower.opt.cdbarBuffTimerColors = nil end
								ShamanPower:CountdownChanged()
							end
						},
						cdbar_countdown_colors = {
							order = 3.03,
							type = "toggle",
							name = "Color the Cooldown Numbers",
							desc = "A cooldown's number on the bar changes color as it runs: the Cooldown Numbers colors on Appearance > Colors & Borders"
								.. " (the same switch as there). Only a number ShamanPower draws: with Time Text Position at None and Show Cooldown Text off"
								.. " there is nothing to color.",
							width = 1.0,
							get = function() return ShamanPower.opt.cdbarCountdownColors == true end,
							set = function(_, v)
								if v then ShamanPower.opt.cdbarCountdownColors = true else ShamanPower.opt.cdbarCountdownColors = nil end
								ShamanPower:CountdownChanged()
							end
						},
						cdbar_duration_text = {
							order = 3.01,   -- with Show Cooldown Text: the two decide where the time shows
							type = "select",
							name = "Duration Text Location",
							desc = "Where to show the remaining duration time",
							width = "full",
							values = {
								["none"] = "None",
								["inside"] = "Inside Bar",
								["outside"] = "Outside Bar",
								["icon"] = "On Icon",
							},
							get = function(info)
								return ShamanPower.opt.cdbarDurationTextLocation or "none"
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarDurationTextLocation = val
								if ShamanPower.RebuildShieldChargeContainer then ShamanPower:RebuildShieldChargeContainer() end   -- the engine-drawn shield display reads these once, when built
								if val ~= "none" and ShamanPower.EnableCountdownNumbers then ShamanPower:EnableCountdownNumbers() end
							end
						},
						cdbar_duration_text_size = {
							order = 3.02,
							type = "range",
							name = "Text Size",
							desc = "Font size for duration text on the cooldown bar",
							width = "full",
							min = 6, max = 20, step = 1,
							hidden = function()
								return (ShamanPower.opt.cdbarDurationTextLocation or "none") == "none"
							end,
							get = function(info)
								return ShamanPower.opt.cdbarDurationTextSize or 8
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarDurationTextSize = val
								ShamanPower:ApplyCdbarTextSize()
							end
						},
					}
				},
				color_section = {
					order = 19,
					name = "Status Colors",
					type = "group",
					disabled = function(info)
						return not isShaman
					end,
					args = {
						color_desc = {
							order = 0,
							type = "description",
							name = function()
								return "The totem bar's panel is tinted by how many of your assigned totems are down: all of them, some of them, or none."
									.. (PanelHidden() and PANEL_HIDDEN_NOTE or "")
							end,
						},
						color_good = {
							order = 1,
							name = L["Fully Buffed"],
							type = "color",
							disabled = StatusColorDisabled,
							get = function()
								return ShamanPower.opt.cBuffGood.r, ShamanPower.opt.cBuffGood.g, ShamanPower.opt.cBuffGood.b, ShamanPower.opt.cBuffGood.t
							end,
							set = function(info, r, g, b, t)
								ShamanPower:EnsureProfileTable("cBuffGood")
								ShamanPower.opt.cBuffGood.r = r
								ShamanPower.opt.cBuffGood.g = g
								ShamanPower.opt.cBuffGood.b = b
								ShamanPower.opt.cBuffGood.t = t
							end,
							hasAlpha = true
						},
						color_partial = {
							order = 2,
							name = L["Partially Buffed"],
							type = "color",
							disabled = StatusColorDisabled,
							width = 1.1,
							get = function()
								return ShamanPower.opt.cBuffNeedSome.r, ShamanPower.opt.cBuffNeedSome.g, ShamanPower.opt.cBuffNeedSome.b, ShamanPower.opt.cBuffNeedSome.t
							end,
							set = function(info, r, g, b, t)
								ShamanPower:EnsureProfileTable("cBuffNeedSome")
								ShamanPower.opt.cBuffNeedSome.r = r
								ShamanPower.opt.cBuffNeedSome.g = g
								ShamanPower.opt.cBuffNeedSome.b = b
								ShamanPower.opt.cBuffNeedSome.t = t
							end,
							hasAlpha = true
						},
						color_missing = {
							order = 3,
							name = L["None Buffed"],
							type = "color",
							disabled = StatusColorDisabled,
							get = function()
								return ShamanPower.opt.cBuffNeedAll.r, ShamanPower.opt.cBuffNeedAll.g, ShamanPower.opt.cBuffNeedAll.b, ShamanPower.opt.cBuffNeedAll.t
							end,
							set = function(info, r, g, b, t)
								ShamanPower:EnsureProfileTable("cBuffNeedAll")
								ShamanPower.opt.cBuffNeedAll.r = r
								ShamanPower.opt.cBuffNeedAll.g = g
								ShamanPower.opt.cBuffNeedAll.b = b
								ShamanPower.opt.cBuffNeedAll.t = t
							end,
							hasAlpha = true
						}
					}
				},
				raid_cd_section = {
					order = 18,
					name = "|cff0070ddRaid Cooldowns|r",
					type = "group",
					args = {
						raidCDEnabled = {
							order = 0.1,
							type = "toggle",
							width = "full",
							name = "Enable Raid Cooldowns",
							desc = "Off: no caller buttons, no alert when someone calls for a cooldown, and no calls sent from you. What the raid lead assigned is kept for when you turn it back on.",
							get = function() return not ShamanPower.opt.raidCooldownsOff end,
							set = function(_, val)
								ShamanPower.opt.raidCooldownsOff = (not val) or nil
								if ShamanPower.UpdateCallerButtons then ShamanPower:UpdateCallerButtons() end
							end,
						},
						no_group_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040Caller buttons only appear in a group, and only when you are an assigned caller (or raid lead / assist). Solo there is nothing on screen for the button settings to change. /spraid opens the assignments.|r",
							hidden = function() return not (ShamanPower.RaidCooldownsLoaded and GetNumGroupMembers() == 0) end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Raid Cooldowns is not loaded. These settings will not work and may not save. Turn on ShamanPower [Raid Cooldowns] in the AddOns list, then type /reload.|r",
							hidden = function() return not (not ShamanPower.RaidCooldownsLoaded) end,
						},
						raid_cd_desc = {
							order = 0,
							type = "description",
							name = function()
								local what = (SPCompat and SPCompat.RaidCooldownNames) and SPCompat.RaidCooldownNames("Bloodlust/Heroism") or "Bloodlust/Heroism, Mana Tide and Drums of Battle"
								return "Choose who calls for " .. what .. " in your raid.\nTwo jobs: the caller presses a button to ask for it, and the player assigned to cast it gets the alert and casts it.\n\nTurn on |cff00ff00ShamanPower [Raid Cooldowns]|r in the AddOns list to use this feature.\n"
							end,
						},
						raidCDButtonScale = {
							order = 1,
							name = "Caller Button Scale",
							desc = "Adjust the size of the raid cooldown caller buttons",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.5,
							max = 2.0,
							step = 0.05,
							get = function(info)
								return ShamanPower.opt.raidCDButtonScale or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDButtonScale = val
								ShamanPower:UpdateCallerButtonScale()
							end
						},
						raidCDButtonOpacity = {
							order = 2,
							name = "Caller Button Opacity",
							desc = "Adjust the opacity of the raid cooldown caller buttons",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.1,
							max = 1.0,
							step = 0.05,
							get = function(info)
								return ShamanPower.opt.raidCDButtonOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDButtonOpacity = val
								ShamanPower:UpdateCallerButtonOpacity()
							end
						},
						raidCDButtonShowFrame = {
							order = 2.5,
							name = "Show Caller Button Background and Border",
							desc = "Show the background and border behind the caller buttons. Turn this off (or use Hide Frame in the buttons' own settings) to show only icons.",
							type = "toggle",
							width = 1.5,
							get = function(info)
								return not ShamanPower.opt.raidCDButtonHideFrame
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDButtonHideFrame = not val
								if ShamanPower.UpdateCallerButtonFrameStyle then
									ShamanPower:UpdateCallerButtonFrameStyle()
								end
							end
						},
						raidCDShowWarningIcon = {
							order = 3,
							name = "Show Warning Icon",
							desc = "Show raid warning icon when calling cooldowns",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.raidCDShowWarningIcon ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDShowWarningIcon = val
							end
						},
						raidCDShowWarningText = {
							order = 4,
							name = "Show Warning Text",
							desc = "Show raid warning text when calling cooldowns",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.raidCDShowWarningText ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDShowWarningText = val
							end
						},
						raidCDPlaySound = {
							order = 5,
							name = "Play Sound",
							desc = "Play sound when calling cooldowns",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.raidCDPlaySound ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDPlaySound = val
							end
						},
						raidCDSoundVolume = {
							order = 5.5,
							name = "Sound Volume",
							desc = "Volume for raid cooldown sounds",
							type = "range",
							min = 0,
							max = 100,
							step = 1,
							width = "full",
							disabled = function() return not ShamanPower.opt.raidCDPlaySound end,
							get = function(info)
								return ShamanPower.opt.raidCDSoundVolume or 100
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDSoundVolume = val
							end
						},
						raidCDSoundVolume_testsound = {
							order = 5.5 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							func = function()
								ShamanPower:PlaySoundWithVolume(8959, ShamanPower.opt.raidCDSoundVolume or 100, false)
							end,
						},
						raidCDSoundVolumeNote = {
							order = 5.6,
							type = "description",
							name = "|cff888888Set WoW's Dialog volume to 100% to use this volume slider.|r",
							width = "full",
							-- (3.0.9.26) never shown: the slider works whether WoW's Dialog sound is on or off, at any
							-- Dialog volume (PlaySoundWithVolume sets the channel's volume itself, Ambience with Dialog off)
							hidden = true,
						},
						raidCDShowButtonAnimation = {
							order = 6,
							name = "Show Cooldown Sweep on Caller Buttons",
							desc = "Show cooldown animation on caller buttons",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.raidCDShowButtonAnimation ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.raidCDShowButtonAnimation = val
								-- show or clear the caller buttons' sweep now, not at the next cooldown
								if ShamanPower.UpdateCallerButtonCooldowns then ShamanPower:UpdateCallerButtonCooldowns() end
							end
						},
					}
				},
				sprange_section = {
					order = 15,
					name = "|cff0070ddTotem Range Tracker|r",
					type = "group",
					args = {
						not_shown_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040The range overlay is hidden right now. It shows by itself only for a non-shaman grouped with a shaman; click this page's power dot or type /sprange to show it while you adjust these.|r",
							hidden = function() return ShamanPower.spRangeHeld == true or not (ShamanPower.SPRangeLoaded and not (ShamanPower.spRangeFrame and ShamanPower.spRangeFrame:IsShown())) end,
						},
						-- (3.0.9.20) Only In Combat holds it out of a fight
						held_note = {
							order = 0.06,
							type = "description",
							name = "|cffffa040Only In Combat is on: the range overlay comes up when a fight starts.|r",
							hidden = function() return ShamanPower.spRangeHeld ~= true end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Totem Range Tracker is not loaded. Turn on ShamanPower [Totem Range]"
								.. " in the AddOns list, then type /reload to use these tracker settings."
								.. " Your own totems on the minimap work without it (Other > Minimap Totems).|r",
							hidden = function() return not (not ShamanPower.SPRangeLoaded) end,
						},
						sprange_desc = {
							order = 0,
							type = "description",
							-- a function: the minimap file loads after this one
							name = function() return "The optional range overlay shows non-shamans whether OTHER shamans' party buffs are in range."
								.. " It requires ShamanPower [Totem Range]."
								.. ((not ShamanPower.MinimapTotemsAvailable or not isShaman) and "\n" or "\n\nYour own totems on the"
								.. " minimap: Other > Minimap Totems.\n") end,
						},
						sprange_opacity = {
							order = 1,
							name = "Overlay Opacity",
							desc = "The whole overlay's opacity: its panel, title and icons. Each totem also has its own Opacity in its right-click menu.",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.2,
							max = 1.0,
							step = 0.1,
							get = function(info)
								return ShamanPower.opt.rangeTracker and ShamanPower.opt.rangeTracker.opacity or 1.0
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("rangeTracker")
								ShamanPower.opt.rangeTracker.opacity = val
								ShamanPower:UpdateSPRangeOpacity()
							end
						},
						sprange_icon_size = {
							hidden = true,   -- (3.0.9.2) each totem's own, in its right-click menu; this value is what an unset icon uses
							order = 2,
							name = "Icon Size",
							desc = "Adjust the size of the totem range overlay icons",
							type = "range",
							width = 1.5,
							min = 20,
							max = 60,
							step = 4,
							get = function(info)
								return ShamanPower.opt.rangeTracker and ShamanPower.opt.rangeTracker.iconSize or 36
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("rangeTracker")
								ShamanPower.opt.rangeTracker.iconSize = val
								ShamanPower:UpdateSPRangeFrame()
							end
						},
						sprange_vertical = {
							order = 3,
							name = "Layout",
							desc = "Horizontal: in a row. Vertical: in a column.",
							type = "select",
							values = { horizontal = "Horizontal", vertical = "Vertical" }, sorting = { "horizontal", "vertical" },
							width = 1.0,
							get = function(info)
								return (ShamanPower.opt.rangeTracker and ShamanPower.opt.rangeTracker.vertical) and "vertical" or "horizontal"
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("rangeTracker")
								ShamanPower.opt.rangeTracker.vertical = (val == "vertical")
								ShamanPower:UpdateSPRangeFrame()
								ShamanPower:UpdateSPRangeBorder()
							end
						},
						sprange_hide_names = {
							hidden = true,   -- (3.0.9.2) each totem's own, in its right-click menu; this value is what an unset icon uses
							order = 4,
							name = "Hide Names",
							desc = "Hide totem names below the icons",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.rangeTracker and ShamanPower.opt.rangeTracker.hideNames or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("rangeTracker")
								ShamanPower.opt.rangeTracker.hideNames = val
								ShamanPower:UpdateSPRangeFrame()
							end
						},
						sprange_hide_border = {
							order = 5,
							name = "Hide Border and Title",
							desc = "Hide the Totem Range Tracker's border and title.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower.opt.rangeTracker and ShamanPower.opt.rangeTracker.hideBorder or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("rangeTracker")
								ShamanPower.opt.rangeTracker.hideBorder = val
								ShamanPower:UpdateSPRangeBorder()
							end
						},
						sprange_show_mode = {
							hidden = true,   -- (3.0.9.2) each totem's own, in its right-click menu; this value is what an unset icon uses
							order = 5.1,
							type = "select",
							name = "Show Totem Icons",
							desc = "Always: every tracked totem shows, gray while no one has put it down and red while you are out of its range. Not While It's Missing: a totem no one has put down is hidden until someone does. Only While I'm in Range: a totem shows only while you have its buff. Only While I'm Out of Range: a totem shows only while it is down and you don't have its buff.",
							width = "full",
							values = { always = "Always", notmissing = "While Totem Is Down", inrange = "Only While I'm in Range", outofrange = "Only While I'm Out of Range" },
							sorting = { "always", "notmissing", "inrange", "outofrange" },
							get = function() return ShamanPower.opt.rangeTracker.showMode or "always" end,
							set = function(_, value)
								ShamanPower.opt.rangeTracker.showMode = (value ~= "always") and value or nil
								if ShamanPower.LayoutSPRangeButtons then ShamanPower:LayoutSPRangeButtons() end
								if ShamanPower.UpdateSPRangeStatus then ShamanPower:UpdateSPRangeStatus() end
							end,
						},
					}
				},
				partybuff_section = {
					order = 14,
					name = "|cff0070ddParty Buff Tracker|r",
					type = "group",
					args = {
						townNote = { order = 0.015, type = "description", width = "full",
							name = function() return "|cff3FA9F5Out of the way|r " .. (ShamanPower.opt.townWhere == "anywhere" and "outside a fight" or "in a city or inn") .. " (Appearance > Visibility > Out Of The Way)." end,
							hidden = function() return not (ShamanPower.TownCovers and ShamanPower:TownCovers("pb")) end },
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040This module is not loaded, so nothing on this page does anything right now (toggles may even snap back). Enable the ShamanPower [Party Totem Range] addon in the AddOns list and /reload.|r",
							hidden = function() return not (not ShamanPower.PartyRangeLoaded) end,
						},
						partybuff_engine_note = {
							order = 0.02,
							type = "description",
							name = "|cffffa040The dots show who has each totem's buff, including in combat and instances. A red dot means that player is missing the buff. The number counter is an estimate in combat.|r",
							hidden = function() return not (SPCompat and SPCompat.secretsRegime) end,
						},
						partybuff_desc = {
							order = 0,
							type = "description",
							name = "See which party members are in range of your totems. Totem Range Tracker shows which other shamans' totems affect you.\n\nTurn on |cff00ff00ShamanPower [Party Totem Range]|r in the AddOns list to use this feature.\n",
						},
						partybuff_display_mode = {
							order = 1,
							type = "select",
							name = "Display Mode",
							desc = "Choose how to display party member range information",
							width = 1.5,
							values = {
								["dots"] = "Dots Only",
								["numbers"] = "Numbers Only",
								["both"] = "Both Dots and Numbers",
								["none"] = "Disabled",
							},
							get = function(info)
								local showDots = ShamanPower.opt.showPartyRangeDots
								local showNumbers = ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled
								if showDots and showNumbers then return "both"
								elseif showDots then return "dots"
								elseif showNumbers then return "numbers"
								else return "none" end
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								if val == "dots" then
									ShamanPower.opt.showPartyRangeDots = true
									ShamanPower.opt.rangeCounter.enabled = false
								elseif val == "numbers" then
									ShamanPower.opt.showPartyRangeDots = false
									ShamanPower.opt.rangeCounter.enabled = true
								elseif val == "both" then
									ShamanPower.opt.showPartyRangeDots = true
									ShamanPower.opt.rangeCounter.enabled = true
								else
									ShamanPower.opt.showPartyRangeDots = false
									ShamanPower.opt.rangeCounter.enabled = false
								end
								ShamanPower:UpdatePartyRangeDots()
								ShamanPower:UpdateRangeCounters()
								ShamanPower:UpdatePartyDotPositions()   -- bars pad away from dots only while dots show
							end
						},
						partybuff_dot_position = {
							disabled = function(info) return (CompactOn()) and true or false end,
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.5,
							type = "select",
							name = "Dot Position",
							desc = WithNotes("Where the party dots sit on each totem button. Rows suit a horizontal bar; columns suit a vertical bar.",
								CompactOn, "Compact style is on: party dots always sit at the far end of each line, so this is ignored."),
							width = 1.2,
							values = {
								["corners"] = "Icon Corners",
								["above"] = "Above Icon (row)",
								["below"] = "Below Icon (row)",
								["left"] = "Left of Icon (column)",
								["right"] = "Right of Icon (column)",
							},
							get = function(info)
								return ShamanPower.opt.partyDotPosition or "corners"
							end,
							set = function(info, val)
								ShamanPower.opt.partyDotPosition = val
								ShamanPower:UpdatePartyDotPositions()
							end
						},
						partybuff_dot_outline = {
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.6,
							type = "toggle",
							name = "Dot Outline",
							desc = "Draw a thin dark ring under each dot so it stays visible on bright totem icons.",
							width = 0.9,
							get = function(info)
								return ShamanPower.opt.partyDotOutline ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.partyDotOutline = val
								ShamanPower:UpdatePartyDotPositions()
							end
						},
						partybuff_dot_shape = {
							-- one setting with Coverage's Dot Shape and Appearance > Themes
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.61,
							type = "select",
							name = "Dot Shape",
							desc = "The shape of the dots. The same setting as Dot Shape on the Coverage tab and on Appearance > Themes.",
							width = 0.9,
							values = function() return (ShamanPower:DotShapeValues()) end,
							sorting = function() return select(2, ShamanPower:DotShapeValues()) end,
							get = function(info) return ShamanPower.opt.dotShape or "default" end,
							set = function(info, val) ShamanPower:SetDotShape(val) end,
						},
						partybuff_class_colors = {
							-- one setting with the Class Colors cards on Appearance > Themes
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.62,
							type = "select",
							name = "Class Colors",
							desc = "The class colors of the party dots and the Totem Coverage dots: WoW's own, or ShamanPower's Subtle, Stronger, Vibrant or Muted (the same hue for every class). The same setting as the Class Colors cards on Appearance > Themes.",
							width = 0.9,
							values = function()
								local v = {}
								for _, set in ipairs(ShamanPower.CLASS_COLOR_SETS or {}) do v[set.key] = set.label end
								return v
							end,
							sorting = function()
								local o = {}
								for _, set in ipairs(ShamanPower.CLASS_COLOR_SETS or {}) do o[#o + 1] = set.key end
								return o
							end,
							get = function(info) return ShamanPower.ThemeClassColorSetGlobal and ShamanPower:ThemeClassColorSetGlobal() or "wow" end,
							set = function(info, val)
								-- the theme's own set is stored as nil, as the cards do
								if val == ShamanPower:ThemeClassColorSetDefault() then val = nil end
								ShamanPower:SetThemeField("classColors", val)
							end,
						},
						partybuff_dot_gem = {
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.63,
							type = "toggle",
							name = "Gem Dot Finish",
							desc = "A darker rim and a soft highlight on every party dot and Totem Coverage dot, cut to the Dot Shape (Ring has none). The same setting as on Appearance > Themes.",
							width = 0.9,
							get = function(info) return ShamanPower.opt.dotGem == true end,
							set = function(info, val) ShamanPower:SetDotGem(val) end,
						},
						partybuff_dots_missing_only = {
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.65,
							type = "toggle",
							name = "Only Show Players Missing the Buff",
							desc = MISSING_ONLY_DESC,
							width = "full",
							get = function(info) return ShamanPower.opt.partyDotsMissingOnly and true or false end,
							set = function(info, val)
								ShamanPower.opt.partyDotsMissingOnly = val or nil
								ShamanPower:UpdatePartyRangeDots()
							end
						},
						partybuff_dot_size = {
							hidden = function(info) return (not ShamanPower.opt.showPartyRangeDots) and true or false end,
							order = 1.7,
							type = "range",
							name = "Dot Size",
							min = 4, max = 10, step = 1,
							width = 0.9,
							get = function(info)
								return ShamanPower.opt.partyDotSize or 5
							end,
							set = function(info, val)
								ShamanPower.opt.partyDotSize = val
								ShamanPower:UpdatePartyDotPositions()
							end
						},
						partybuff_header_numbers = {
							order = 2,
							type = "header",
							name = "Counters",
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
							end,
						},
						partybuff_location = {
							order = 3,
							type = "select",
							name = "Counter Position",
							desc = "Where to display the range counter numbers",
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
							end,
							values = {
								["icon"] = "On Totem Icon",
								["unlocked"] = "Separate Movable Counter",
							},
							get = function(info)
								return (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location) or "icon"
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.location = val
								ShamanPower:UpdateRangeCounters()
							end
						},
						partybuff_move_counters = {
							order = 3.05,
							type = "execute",
							name = "Move the Counter Frames",
							desc = "Drag the four counter boxes where you want them, then press Done to come back here.",
							width = 1.4,
							hidden = function()
								local rc = ShamanPower.opt.rangeCounter
								return not (rc and rc.enabled and rc.location == "unlocked" and ShamanPower.UnlockModuleFrames)
							end,
							func = function() ShamanPower:UnlockModuleFrames("partyrange") end,
						},
						partybuff_move_counters_note = {
							order = 3.06,
							type = "description",
							name = "|cffffa040Counters keep their last positions. Use Move to place them.|r",
							hidden = function()
								local rc = ShamanPower.opt.rangeCounter
								return not (rc and rc.enabled and rc.location == "unlocked")
							end,
						},
						partybuff_colors = {
							order = 4,
							type = "toggle",
							name = "Use Element Colors",
							desc = "Color each number by its element. Your theme sets the colors (by default green Earth, red Fire, blue Water, white Air).",
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
							end,
							get = function(info)
								return ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.useElementColors ~= false
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.useElementColors = val
								ShamanPower:UpdateRangeCounters()
							end
						},
						partybuff_fontsize = {
							order = 5,
							type = "range",
							name = "Font Size",
							desc = "Size of the counter number",
							min = 8, max = 32, step = 1,
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
							end,
							get = function(info)
								return (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.fontSize) or 14
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.fontSize = val
								ShamanPower:UpdateRangeCounters()
							end
						},
						partybuff_header_frame = {
							order = 6,
							type = "header",
							name = "Separate Counter Settings",
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
						},
						partybuff_locked = {
							order = 6.5,
							type = "toggle",
							name = "Lock Counters and Let Clicks Through",
							desc = "Keep counters in place and let clicks pass through them.",
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							get = function(info)
								return ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.locked
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.locked = val
								ShamanPower:UpdateRangeCounterLock()
							end
						},
						partybuff_hide_frame = {
							order = 7,
							type = "toggle",
							name = "Hide Counter Background and Border",
							desc = "Hide the counter's background and border, leaving only the number.",
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							get = function(info)
								return ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.hideFrame
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.hideFrame = val
								ShamanPower:UpdateRangeCounterFrameStyle()
							end
						},
						partybuff_hide_label = {
							order = 8,
							type = "toggle",
							name = "Hide Element Label",
							desc = "Hide the element name below the counter (Earth, Fire, Water, Air)",
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							get = function(info)
								return ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.hideLabel
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.hideLabel = val
								ShamanPower:UpdateRangeCounterFrameStyle()
							end
						},
						partybuff_scale = {
							order = 9,
							type = "range",
							isPercent = true,
							name = "Counter Scale",
							desc = "Size of the separate counters.",
							min = 0.5, max = 3.0, step = 0.1,
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							get = function(info)
								return (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.scale) or 1.0
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.scale = val
								for element = 1, 4 do
									local frame = ShamanPower.rangeCounterFrames[element]
									if frame then
										ShamanPower:SetFrameScaleKeepCenter(frame, val)
										ShamanPower:SaveRangeCounterPosition(element)
									end
								end
							end
						},
						partybuff_opacity = {
							order = 10,
							type = "range",
							name = "Counter Opacity",
							desc = "How visible the separate counters are.",
							min = 0.1, max = 1, step = 0.05, isPercent = true,
							width = 1.5,
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							get = function(info)
								return (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.opacity) or 1.0
							end,
							set = function(info, val)
								if not ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter = {}
								end
								ShamanPower.opt.rangeCounter.opacity = val
								for element = 1, 4 do
									if ShamanPower.rangeCounterFrames[element] then
										ShamanPower.rangeCounterFrames[element]:SetAlpha(val)
									end
								end
							end
						},
						coverage_header = {
							order = 11.5,
							type = "header",
							name = "Totem Coverage List",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
						},
						coverage_desc = {
							order = 11.51,
							type = "description",
							name = "For each totem you have down, show the names of party members missing its buff in red. Names stay accurate in combat and instances. The border and player count show estimated range, like the number counters.",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
						},
						coverage_enabled = {
							order = 11.52,
							type = "toggle",
							name = "Enable Coverage",
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.enabled = val
								if ShamanPower.RebuildCoverage then ShamanPower:RebuildCoverage() end
								if ShamanPower.UpdatePartyRangeDots then ShamanPower:UpdatePartyRangeDots() end
							end,
						},
						coverage_hide_covered = {
							order = 11.53,
							type = "toggle",
							name = "Hide a Totem Once Everyone Is in Range",
							desc = "Hide a totem when everyone is in range. Show it again when someone is out of range.",
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.hideWhenCovered == false) end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.hideWhenCovered = val
								if ShamanPower.UpdateCoverage then ShamanPower:UpdateCoverage() end
							end,
						},
						coverage_icon_size = {
							order = 11.535,
							type = "range",
							name = "Icon Size",
							min = 20, max = 60, step = 4,
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.iconSize) or 36 end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_font = {
							order = 11.54,
							type = "range",
							name = "Name Size",
							min = 7, max = 14, step = 1,
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable())
								or (ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,   -- no names while the dots show
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.fontSize) or 9 end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.fontSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_dots = {
							order = 11.5402,
							type = "toggle",
							name = "Show Dots Instead of Names",
							desc = "Under each totem, a dot per party member instead of the list of names, like the totem bar's dots: class color with the buff, red without.",
							width = "full",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.dots = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_dot_size = {
							order = 11.5403,
							type = "range",
							name = "Dot Size",
							min = 4, max = 10, step = 1,
							width = 0.9,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()
								and ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.dotSize) or 5 end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.dotSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						-- the totem bar's dot options, same names and choices
						coverage_dot_outline = {
							order = 11.5404,
							type = "toggle",
							name = "Dot Outline",
							desc = "Draw a thin dark ring under each dot so it stays visible on bright totem icons.",
							width = 0.9,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()
								and ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.dotOutline == false) end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.dotOutline = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_dot_shape = {
							order = 11.5405,
							type = "select",
							name = "Dot Shape",
							desc = "The shape of the dots. The same setting as Dot Shape on the Dots & Counters tab and on Appearance > Themes.",
							width = 0.9,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()
								and ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							values = function() return (ShamanPower:DotShapeValues()) end,
							sorting = function() return select(2, ShamanPower:DotShapeValues()) end,
							get = function() return ShamanPower.opt.dotShape or "default" end,
							set = function(_, val) ShamanPower:SetDotShape(val) end,
						},
						coverage_show_timer = {
							order = 11.5408,
							type = "toggle",
							name = "Show Time Left Instead of Player Count",
							desc = "The totem's time left on its icon, in place of how many are out of range (\"1 OUT\").",
							width = "full",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.showTimer and true or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.showTimer = val or nil
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_plain_icon = {
							order = 11.5409,
							type = "toggle",
							name = "Plain Totem Icon (No Dim or Colored Outline)",
							desc = "No dim red tint and no red or green outline: just the totem icon as normal. Dots and the time left still show when they are on.",
							width = "full",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.plainIcon and true or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.plainIcon = val or nil
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_dots_missing_only = {
							order = 11.5406,
							type = "toggle",
							name = "Only Show Players Missing the Buff",
							desc = MISSING_ONLY_DESC,
							width = "full",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()
								and ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.dotsMissingOnly and true or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.dotsMissingOnly = val or nil
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_dot_position = {
							order = 11.5405,
							type = "select",
							name = "Dot Position",
							desc = "Where the dots sit on each totem icon. Rows suit a horizontal layout; columns suit a vertical one.",
							width = 1.2,
							values = {
								["corners"] = "Icon Corners",
								["above"] = "Above Icon (row)",
								["below"] = "Below Icon (row)",
								["left"] = "Left of Icon (column)",
								["right"] = "Right of Icon (column)",
							},
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()
								and ShamanPower.opt.coverage and ShamanPower.opt.coverage.dots) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.dotPosition) or "corners" end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.dotPosition = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_free = {
							order = 11.5405,
							type = "toggle",
							name = "Place Each Totem Freely",
							desc = "Give each watched totem its own position and size. Use Move the Coverage List or ALT+drag to move them. Turn this off to group them in a row or column, with one icon for each element.",
							width = "full",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.freeCells or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.freeCells = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						-- (3.0.9.9) Click Through, as the Totem Bar's; the mouse itself is ShamanPower_PartyRange.lua's
						coverage_click_through = {
							order = 11.5406,
							type = "select",
							width = 1.5,
							name = "Click Through",
							desc = "The list ignores the mouse: no tooltip, no right-click settings, no dragging. Clicks land on whatever is behind it. In Combat: only during fights, so it's yours again between them.",
							values = { off = "Off", combat = "In Combat", always = "Always" },
							sorting = { "off", "combat", "always" },
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageClickThrough and ShamanPower:CoverageClickThrough() or "off" end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.clickThrough = (val ~= "off") and val or nil
								if InCombatLockdown() then print("|cff0070ddShamanPower:|r Click Through changes when the fight ends.") end
								if ShamanPower.ApplyCoverageClickThrough then ShamanPower:ApplyCoverageClickThrough() end
							end,
						},
						coverage_sizes_desc = {
							order = 11.5406,
							type = "description",
							name = "Choose a size for each totem while Place Each Totem Freely is on:",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and ShamanPower.opt.coverage and ShamanPower.opt.coverage.freeCells) end,
						},
						coverage_size_1_1 = {
							order = 11.5411,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][1]
								return ((base and GetSpellInfo(base)) or "Strength of Earth") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(1, 1)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(1, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[101]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[101] = co.cells[101] or {}
								co.cells[101].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_1_2 = {
							order = 11.5416,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][2]
								return ((base and GetSpellInfo(base)) or "Stoneskin") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(1, 2)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(1, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[102]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[102] = co.cells[102] or {}
								co.cells[102].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_2_1 = {
							order = 11.5421,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][1]
								return ((base and GetSpellInfo(base)) or "Totem of Wrath") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 1)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[201]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[201] = co.cells[201] or {}
								co.cells[201].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_2_5 = {
							order = 11.5426,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][5]
								return ((base and GetSpellInfo(base)) or "Flametongue Totem") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 5)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 5)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[205]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[205] = co.cells[205] or {}
								co.cells[205].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_2_6 = {
							order = 11.5431,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][6]
								return ((base and GetSpellInfo(base)) or "Frost Resistance") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 6)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[206]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[206] = co.cells[206] or {}
								co.cells[206].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_3_1 = {
							order = 11.5436,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][1]
								return ((base and GetSpellInfo(base)) or "Mana Spring") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 1)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[301]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[301] = co.cells[301] or {}
								co.cells[301].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_3_2 = {
							order = 11.5441,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][2]
								return ((base and GetSpellInfo(base)) or "Healing Stream") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 2)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[302]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[302] = co.cells[302] or {}
								co.cells[302].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_3_3 = {
							order = 11.5446,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][3]
								return ((base and GetSpellInfo(base)) or "Mana Tide") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 3)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 3)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[303]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[303] = co.cells[303] or {}
								co.cells[303].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_3_6 = {
							order = 11.5451,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][6]
								return ((base and GetSpellInfo(base)) or "Fire Resistance") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 6)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[306]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[306] = co.cells[306] or {}
								co.cells[306].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_1 = {
							order = 11.5456,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][1]
								return ((base and GetSpellInfo(base)) or "Windfury Totem") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 1)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[401]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[401] = co.cells[401] or {}
								co.cells[401].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_2 = {
							order = 11.5461,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][2]
								return ((base and GetSpellInfo(base)) or "Grace of Air") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 2)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[402]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[402] = co.cells[402] or {}
								co.cells[402].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_3 = {
							order = 11.5466,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][3]
								return ((base and GetSpellInfo(base)) or "Wrath of Air") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 3)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 3)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[403]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[403] = co.cells[403] or {}
								co.cells[403].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_4 = {
							order = 11.5471,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][4]
								return ((base and GetSpellInfo(base)) or "Tranquil Air") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 4)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 4)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[404]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[404] = co.cells[404] or {}
								co.cells[404].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_6 = {
							order = 11.5476,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][6]
								return ((base and GetSpellInfo(base)) or "Nature Resistance") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 6)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[406]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[406] = co.cells[406] or {}
								co.cells[406].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_size_4_7 = {
							order = 11.5481,
							type = "range",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][7]
								return ((base and GetSpellInfo(base)) or "Windwall") .. " Icon Size"
							end,
							min = 20, max = 80, step = 4,
							width = 1.0,
							hidden = function()
								local co = ShamanPower.opt.coverage
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and co and co.freeCells) then return true end
								if not (ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 7)) then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 7)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function()
								local co = ShamanPower.opt.coverage or {}
								local c = co.cells and co.cells[407]
								return (c and c.iconSize) or co.iconSize or 36
							end,
							set = function(_, val)
								local co = ShamanPower.opt.coverage; co.cells = co.cells or {}; co.cells[407] = co.cells[407] or {}
								co.cells[407].iconSize = val
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_vertical = {
							order = 11.541,
							type = "select",
							values = { horizontal = "Horizontal", vertical = "Vertical" }, sorting = { "horizontal", "vertical" },
							name = "Layout",
							desc = "Horizontal: in a row. Vertical: in a column.",
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) or (ShamanPower.opt.coverage and ShamanPower.opt.coverage.freeCells) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.vertical) and "vertical" or "horizontal" end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.vertical = (val == "vertical")
								if ShamanPower.UpdateCoverageLayout then ShamanPower:UpdateCoverageLayout() end
							end,
						},
						coverage_hide_border = {
							order = 11.542,
							type = "toggle",
							name = "Hide Background and Title",
							desc = "Show the totem icons without a background or title. ALT+drag to move. Right-click for settings.",
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.opt.coverage and ShamanPower.opt.coverage.hideBorder or false end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.hideBorder = val
								if ShamanPower.UpdateCoverageBorder then ShamanPower:UpdateCoverageBorder() end
							end,
						},
						-- (3.0.9.20, the owner's ask) the list's corner button: Always, On Mouseover, Never
						coverage_settings_button = {
							order = 11.5425,
							type = "select",
							name = "Settings Button",
							desc = "The small button in the list's corner that opens its settings. On Mouseover: only while your mouse is over the list. Never: not at all. Either way, right-click the list for its settings.",
							values = { always = "Always", hover = "On Mouseover", never = "Never" },
							sorting = { "always", "hover", "never" },
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageSettingsButton and ShamanPower:CoverageSettingsButton() or "always" end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.settingsBtn = val
								if ShamanPower.UpdateCoverageBorder then ShamanPower:UpdateCoverageBorder() end
							end,
						},
						coverage_opacity = {
							order = 11.543,
							type = "range",
							name = "Opacity",
							min = 0.2, max = 1, step = 0.05, isPercent = true,
							width = 1.0,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return (ShamanPower.opt.coverage and ShamanPower.opt.coverage.opacity) or 1 end,
							set = function(_, val)
								ShamanPower.opt.coverage = ShamanPower.opt.coverage or {}
								ShamanPower.opt.coverage.opacity = val
								if ShamanPower.UpdateCoverageOpacity then ShamanPower:UpdateCoverageOpacity() end
							end,
						},
						coverage_watch_header = {
							order = 11.56,
							type = "header",
							name = "Totems To Watch",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
						},
						coverage_watch_desc = {
							order = 11.561,
							type = "description",
							name = "Choose which totems appear in the coverage list.",
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) end,
						},
						coverage_watch_1_1 = {
							order = 11.5625,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][1]
								return (base and GetSpellInfo(base)) or "Strength of Earth"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][1]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(1, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(1, 1) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[1][1]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_1_2 = {
							order = 11.563,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][2]
								return (base and GetSpellInfo(base)) or "Stoneskin"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[1] and ShamanPower.TotemBuffSpellIDs[1][2]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(1, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(1, 2) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[1][2]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_2_1 = {
							order = 11.5635,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][1]
								return (base and GetSpellInfo(base)) or "Totem of Wrath"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][1]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 1) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[2][1]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_2_5 = {
							order = 11.564,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][5]
								return (base and GetSpellInfo(base)) or "Flametongue Totem"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][5]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 5)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 5) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[2][5]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_2_6 = {
							order = 11.5645,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][6]
								return (base and GetSpellInfo(base)) or "Frost Resistance"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[2] and ShamanPower.TotemBuffSpellIDs[2][6]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(2, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(2, 6) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[2][6]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_3_1 = {
							order = 11.565,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][1]
								return (base and GetSpellInfo(base)) or "Mana Spring"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][1]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 1) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[3][1]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_3_2 = {
							order = 11.5655,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][2]
								return (base and GetSpellInfo(base)) or "Healing Stream"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][2]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 2) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[3][2]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_3_3 = {
							order = 11.566,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][3]
								return (base and GetSpellInfo(base)) or "Mana Tide"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][3]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 3)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 3) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[3][3]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_3_6 = {
							order = 11.5665,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][6]
								return (base and GetSpellInfo(base)) or "Fire Resistance"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[3] and ShamanPower.TotemBuffSpellIDs[3][6]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(3, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(3, 6) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[3][6]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_1 = {
							order = 11.567,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][1]
								return (base and GetSpellInfo(base)) or "Windfury Totem"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][1]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 1)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 1) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][1]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_2 = {
							order = 11.5675,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][2]
								return (base and GetSpellInfo(base)) or "Grace of Air"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][2]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 2)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 2) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][2]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_3 = {
							order = 11.568,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][3]
								return (base and GetSpellInfo(base)) or "Wrath of Air"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][3]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 3)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 3) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][3]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_4 = {
							order = 11.5685,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][4]
								return (base and GetSpellInfo(base)) or "Tranquil Air"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][4]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 4)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 4) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][4]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_6 = {
							order = 11.569,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][6]
								return (base and GetSpellInfo(base)) or "Nature Resistance"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][6]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 6)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 6) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][6]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_watch_4_7 = {
							order = 11.5695,
							type = "toggle",
							name = function()
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][7]
								return (base and GetSpellInfo(base)) or "Windwall"
							end,
							width = 1.0,
							hidden = function()
								if not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable()) then return true end
								local base = ShamanPower.TotemBuffSpellIDs and ShamanPower.TotemBuffSpellIDs[4] and ShamanPower.TotemBuffSpellIDs[4][7]
								if not base then return true end
								local totem = ShamanPower.GetTotemSpell and ShamanPower:GetTotemSpell(4, 7)
								return not (totem and SPCompat and SPCompat.SpellExists and SPCompat.SpellExists(totem))   -- not on this client
							end,
							disabled = function() return not (ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled) end,
							get = function() return ShamanPower.CoverageWatches and ShamanPower:CoverageWatches(4, 7) end,
							set = function(_, val)
								local base = ShamanPower.TotemBuffSpellIDs[4][7]
								if base and ShamanPower.SetCoverageWatch then ShamanPower:SetCoverageWatch(base, val) end
							end,
						},
						coverage_move = {
							order = 11.55,
							type = "execute",
							name = "Move the Coverage List",
							desc = "Unlocks just the list: drag its box where you want it, then press Done to come back here.",
							width = 1.2,
							hidden = function() return not (ShamanPower.CoverageAvailable and ShamanPower:CoverageAvailable() and ShamanPower.opt.coverage and ShamanPower.opt.coverage.enabled and ShamanPower.UnlockModuleFrames) end,
							func = function() ShamanPower:UnlockModuleFrames("coverage") end,
						},
						partybuff_reset = {
							order = 11,
							type = "execute",
							name = "Reset Frame Positions",
							desc = "Move the separate counters to the center of the screen.",
							hidden = function()
								return not (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.enabled)
									or (ShamanPower.opt.rangeCounter and ShamanPower.opt.rangeCounter.location ~= "unlocked")
							end,
							func = function()
								-- Clear saved positions
								if ShamanPower.opt.rangeCounter then
									ShamanPower.opt.rangeCounter.positions = {}
								end
								-- Reposition existing frames to center of screen
								for element = 1, 4 do
									local frame = ShamanPower.rangeCounterFrames[element]
									if frame then
										local xOffset = (element - 2.5) * 55  -- Spread horizontally
										frame:ClearAllPoints()
										frame:SetPoint("CENTER", UIParent, "CENTER", xOffset, 0)
									end
								end
							end
						},
					}
				},
				estrack_section = {
					order = 16,
					name = "|cff0070ddEarth Shield Tracker|r",
					type = "group",
					-- No Earth Shield on this client means nothing to track. The
					-- nav list drops any entry whose page resolves to nothing, so
					-- hiding the group removes the sidebar row with it.
					hidden = function() return ShamanPower.ESTrackerUnavailable == true end,
					args = {
						townNote = { order = 0.015, type = "description", width = "full",
							name = function() return "|cff3FA9F5Out of the way|r " .. (ShamanPower.opt.townWhere == "anywhere" and "outside a fight" or "in a city or inn") .. " (Appearance > Visibility > Out Of The Way)." end,
							hidden = function() return not (ShamanPower.TownCovers and ShamanPower:TownCovers("es")) end },
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040This module is not loaded, so nothing on this page does anything right now (toggles may even snap back). Enable the ShamanPower [Raid ES Tracker] addon in the AddOns list and /reload.|r",
							hidden = function() return not (not ShamanPower.ESTrackerLoaded) end,
						},
						estrack_desc = {
							order = 0,
							type = "description",
							name = "Track Earth Shields cast by other shamans in your party or raid. ALT+drag to move the tracker.\n\nTurn on |cff00ff00ShamanPower [Raid ES Tracker]|r in the AddOns list to use this feature.\n",
						},
						estrack_enabled = {
							order = 1,
							name = "Enable Earth Shield Tracker",
							desc = "Enable the Earth Shield tracker to show all Earth Shields in your party/raid",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.enabled = val
								if ShamanPower.SetESTrackerEnabled then ShamanPower:SetESTrackerEnabled(val) end
							end
						},
						estrack_opacity = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 2,
							name = "Opacity",
							desc = "Adjust the opacity of the Earth Shield tracker",
							type = "range",
							isPercent = true,
							width = "full",
							min = 0.2,
							max = 1.0,
							step = 0.1,
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.opacity or 1.0
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.opacity = val
								ShamanPower:UpdateESTrackerOpacity()
							end
						},
						estrack_icon_size = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 3,
							name = "Icon Size",
							desc = "Adjust the size of the Earth Shield tracker icons",
							type = "range",
							width = "full",
							min = 20,
							max = 60,
							step = 4,
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.iconSize or 40
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.iconSize = val
								ShamanPower:UpdateESTrackerFrame()
							end
						},
						estrack_options_header = {
							order = 4,
							type = "header",
							name = "Display Options",
						},
						estrack_vertical = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 5,
							name = "Layout",
							desc = "Horizontal: in a row. Vertical: in a column.",
							type = "select",
							values = { horizontal = "Horizontal", vertical = "Vertical" }, sorting = { "horizontal", "vertical" },
							width = "full",
							get = function(info)
								return (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.vertical) and "vertical" or "horizontal"
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.vertical = (val == "vertical")
								ShamanPower:UpdateESTrackerFrame()
								ShamanPower:UpdateESTrackerBorder()
							end
						},
						estrack_hide_names = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 6,
							name = "Hide Names",
							desc = "Hide player names on the Earth Shield tracker",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.hideNames or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.hideNames = val
								ShamanPower:UpdateESTrackerFrame()
							end
						},
						estrack_hide_border = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 7,
							name = "Hide Border and Title",
							desc = "Hide the tracker's border and title. ALT+drag to move it while they are hidden.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.hideBorder or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.hideBorder = val
								ShamanPower:UpdateESTrackerBorder()
							end
						},
						estrack_hide_charges = {
							disabled = function(info) return (not (ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.enabled)) and true or false end,
							order = 8,
							name = "Hide Charges",
							desc = "Hide the charge count on Earth Shield icons",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.esTracker and ShamanPower.opt.esTracker.hideCharges or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("esTracker")
								ShamanPower.opt.esTracker.hideCharges = val
								ShamanPower:UpdateESTrackerFrame()
							end
						},
					}
				},
				shieldcharges_section = {
					order = 17,
					name = "|cff0070ddShield Charge Display|r",
					type = "group",
					args = {
						both_off_note = {
							order = 0.06,
							type = "description",
							name = "|cffffa040Both displays are turned off, so scale, opacity, lock and the hide options have nothing to act on.|r",
							hidden = function() return not (ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.showPlayerShield == false and ShamanPower.opt.shieldChargeDisplay.showEarthShield == false) end,
						},
						hide_ooc_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040\"Hide Out of Combat\" is on, so the numbers only appear during a fight. Turn it off while you position or preview them.|r",
							hidden = function() return not (ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.hideOutOfCombat and not InCombatLockdown()) end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040This module is not loaded, so nothing on this page does anything right now (toggles may even snap back). Enable the ShamanPower [Shield Charge Display] addon in the AddOns list and /reload. Sound When Your Shield Drops works either way.|r",
							hidden = function() return not (not ShamanPower.ShieldChargesLoaded) end,
						},
						shieldcharges_desc = {
							order = 0,
							type = "description",
							name = function()
								if ShamanPower.ESTrackerUnavailable then
									return "Show your Lightning or Water Shield charges on screen. ALT+drag to move when unlocked.\n\nTurn on |cff00ff00ShamanPower [Shield Charge Display]|r in the AddOns list to use this feature.\n"
								end
								return "Show your shield charges and Earth Shield charges on your target. ALT+drag to move when unlocked.\n\nTurn on |cff00ff00ShamanPower [Shield Charge Display]|r in the AddOns list to use this feature.\n"
							end,
						},
						shieldcharges_player = {
							order = 1,
							name = "Show Player Shield Charges",
							desc = "Show Lightning Shield or Water Shield charge count",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.showPlayerShield
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.showPlayerShield = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_earth = {
							-- no Earth Shield on this client (one hidden: a second key silently replaced the first)
							hidden = function(info) return ShamanPower.ESTrackerUnavailable == true or (SPCompat and SPCompat.earthShieldExists == false) and true or false end,
							order = 2,
							name = "Show Earth Shield Charges",
							desc = "Show Earth Shield charge count on your current target",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.showEarthShield
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.showEarthShield = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_scale = {
							order = 3,
							name = "Scale",
							desc = "Adjust the size of the shield charge display (number, icon and charge bar)",
							type = "range",
							isPercent = true,
							width = "full",
							min = 0.5,
							max = 3.0,
							step = 0.1,
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.scale or 1.0
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.scale = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_opacity = {
							order = 4,
							name = "Opacity",
							desc = "Adjust the opacity of the shield charge display",
							type = "range",
							isPercent = true,
							width = "full",
							min = 0.1,
							max = 1.0,
							step = 0.1,
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.opacity or 1.0
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.opacity = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_show_icon = {
							order = 4.1,
							name = "Show Shield Icon",
							desc = function()
								local what = ShamanPower.ESTrackerUnavailable and "Lightning Shield or Water Shield"
									or "Lightning Shield or Water Shield for your own shield, Earth Shield for the one on your target"
								return "Show the shield's icon (" .. what .. ") with the charge count on it. With no shield up, and Hide When No Shields off, the icon is grayed out."
							end,
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.showIcon
							end,
							set = function(info, val)
								local s = ShamanPower.opt.shieldChargeDisplay
								if s then
									s.showIcon = val
									-- the number comes back when nothing else would be left on the display
									if not val and not s.showChargeBar then s.showNumber = true end
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_show_number = {
							order = 4.2,
							name = "Show Number",
							desc = "Show the charge count as a number. It can only be turned off while the shield icon or the charge bar is shown, so the display never goes blank.",
							type = "toggle",
							width = "full",
							disabled = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								return (not (s and (s.showIcon or s.showChargeBar))) and true or false
							end,
							get = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								if not s then return true end
								return (s.showNumber ~= false) or not (s.showIcon or s.showChargeBar)
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.showNumber = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_number_position = {
							-- only with the icon: without it the number is the whole display, in the center
							hidden = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								return (not (s and s.showIcon and s.showNumber ~= false)) and true or false
							end,
							order = 4.3,
							name = "Number Position",
							desc = "Where the number sits on the icon: large in the center, or smaller in the bottom-right corner.",
							type = "select",
							width = "full",
							values = {
								["center"] = "Center",
								["corner"] = "Bottom-Right Corner",
							},
							sorting = { "center", "corner" },
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.numberPosition or "center"
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.numberPosition = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_show_bar = {
							order = 4.4,
							name = "Show Charge Bar",
							desc = function()
								if ShamanPower.ESTrackerUnavailable then
									return "Show a bar with one segment per charge (3 for Lightning Shield or Water Shield), filled to the charges left: under, over or beside the display (Charge Bar Direction). The bar stays blue at every count."
								end
								return "Show a bar with one segment per charge (3 for Lightning Shield or Water Shield, 6 for Earth Shield), filled to the charges left: under, over or beside the display (Charge Bar Direction). The bar keeps the shield's color at every count: blue for your own shield, green for Earth Shield."
							end,
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.showChargeBar
							end,
							set = function(info, val)
								local s = ShamanPower.opt.shieldChargeDisplay
								if s then
									s.showChargeBar = val
									-- the number comes back when nothing else would be left on the display
									if not val and not s.showIcon then s.showNumber = true end
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						-- Shield Orbs: each shield has its own look (the same setting as on Appearance > Themes)
						shieldcharges_look_ls = SCLookRow(1, 4.441),
						shieldcharges_look_ws = SCLookRow(2, 4.4412),
						shieldcharges_look_es = SCLookRow(3, 4.4414),
						shieldcharges_orb_color = {
							hidden = function(info) return not (SCAnyLook("glow") or SCAnyLook("flat")) end,
							order = 4.443,
							name = "Orb Color",
							desc = "For Glowing and Flat Orbs. Charge Bar Color: the color the charge bar has (and a theme's Shield Colors). By Shield: Lightning, Water and Earth Shield each in their own color.",
							type = "select",
							width = 1.0,
							values = { bar = "Charge Bar Color", shield = "By Shield" },
							sorting = { "bar", "shield" },
							get = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								return s and s.orbColor or "bar"
							end,
							set = function(info, val)
								local s = ShamanPower.opt.shieldChargeDisplay
								if s then
									s.orbColor = (val ~= "bar") and val or nil
									ShamanPower:ShieldLookChanged()
								end
							end
						},
						shieldcharges_orb_empty = {
							hidden = function(info) return not SCAnyOrbs() end,
							order = 4.444,
							name = "Show Empty Orbs",
							desc = "A faint ring where a used charge was, so you always see how many the shield had.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								return not (s and s.orbEmpty == false)
							end,
							set = function(info, val)
								local s = ShamanPower.opt.shieldChargeDisplay
								if s then
									if val then s.orbEmpty = nil else s.orbEmpty = false end
									ShamanPower:ShieldLookChanged()
								end
							end
						},
						shieldcharges_orb_anim = SCAnimRow(1, 4.4445, "Animated Lightning",
							"Blizzard's lightning spell effect crackling over each Lightning Shield orb, as in Miska's aura."),
						shieldcharges_orb_anim_ws = SCAnimRow(2, 4.4446, "Animated Water",
							"Blizzard's icy blue spell effect glowing over each Water Shield orb."),
						shieldcharges_orb_anim_es = SCAnimRow(3, 4.4447, "Animated Earth",
							"Blizzard's green nature spell effect glowing over each Earth Shield orb."),
						shieldcharges_bar_direction = {
							-- only with the bar on
							hidden = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								return not (s and s.showChargeBar) and true or false
							end,
							order = 4.45,
							name = "Charge Bar Direction",
							desc = "Place the bar above, below, left or right of the icon or number. Vertical bars fill from the bottom. With both the icon and number off, choose Horizontal or Vertical and place the bar anywhere.",
							type = "select",
							width = "full",
							-- with the icon and the number both off there is nothing to sit beside: the bar
							-- is only flat or upright (Below / Above and Right / Left look the same), so the
							-- list is just Horizontal / Vertical; the stored side is kept for when they return
							values = function()
								if ShamanPower:ShieldChargeBarAlone() then return { below = "Horizontal", right = "Vertical" } end
								return { below = "Below", above = "Above", right = "Vertical, Right", left = "Vertical, Left" }
							end,
							sorting = function()
								if ShamanPower:ShieldChargeBarAlone() then return { "below", "right" } end
								return { "below", "above", "right", "left" }
							end,
							get = function(info)
								local s = ShamanPower.opt.shieldChargeDisplay
								local d = s and s.chargeBarDirection or "below"
								if ShamanPower:ShieldChargeBarAlone() then
									if d == "above" then return "below" end
									if d == "left" then return "right" end
								end
								return d
							end,
							set = function(info, val)
								local s = ShamanPower.opt.shieldChargeDisplay
								if s then
									local d = s.chargeBarDirection or "below"
									-- alone: picking the shape it already has keeps its side
									if ShamanPower:ShieldChargeBarAlone() and ((val == "below" and d == "above") or (val == "right" and d == "left")) then return end
									if val == "below" then s.chargeBarDirection = nil else s.chargeBarDirection = val end
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_locked = {
							order = 5,
							name = "Lock Position",
							desc = "Lock the shield charge displays in place (click-through)",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.locked
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.locked = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_hide_ooc = {
							order = 6,
							name = "Hide Out of Combat",
							desc = "Hide the shield charge display when not in combat",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.hideOutOfCombat
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.hideOutOfCombat = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						shieldcharges_hide_none = {
							order = 7,
							name = "Hide When No Shields",
							desc = "Hide the display when no shields are active",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.shieldChargeDisplay and ShamanPower.opt.shieldChargeDisplay.hideNoShields
							end,
							set = function(info, val)
								if ShamanPower.opt.shieldChargeDisplay then
									ShamanPower.opt.shieldChargeDisplay.hideNoShields = val
									ShamanPower:UpdateShieldChargeDisplays()
								end
							end
						},
						-- the same setting as Expiring Alerts > Sound: Shields (rows built above)
						shieldcharges_drop_sound = ShieldDropSoundToggle(8, "full",
							"Play a sound when your shield's last charge is used, including in combat."
							.. " Expiring Alerts > Sound: Shields shares this setting. It also plays when Earth Shield fades"
							.. " on your target if that Expiring Alerts alert is on."),
						shieldcharges_drop_sound_picker = ShieldDropSoundPicker(8.1, "full"),
						shieldcharges_drop_sound_testsound = ShieldDropSoundTest(8.15),
					}
				},
				reactivetotems_section = {
					order = 18,
					name = "|cff0070ddReactive Totems|r",
					type = "group",
					args = {
						master_off_note = {
							order = 0.06,
							type = "description",
							name = "|cffffa040Turn on Reactive Totems to use the settings below.|r",
							hidden = function() return not (ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.enabled == false) end,
						},
						engine_note = {
							order = 0.04,
							type = "description",
							name = "|cffffa040Alerts work in combat. They show the player's name, the debuff's icon and the time left, not the debuff's name. The Fear alert is for you only, while you are feared, charmed or asleep. Sounds only play out of combat.|r",
							hidden = function() return not (SPCompat and SPCompat.secretsRegime) end,
						},
						instance_only_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040\"Only Alert in Instances\" is on and you are not in one, so nothing will show out here. Use Test / Show All to preview.|r",
							hidden = function() return not (ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.onlyInInstance and not IsInInstance()) end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Reactive Totems is not loaded. These settings will not work and may not save. Turn on ShamanPower [Reactive Totems] in the AddOns list, then type /reload.|r",
							hidden = function() return not (not ShamanPower.ReactiveTotemsLoaded) end,
						},
						reactive_desc = {
							order = 0,
							type = "description",
							name = "Shows large totem icons when you or a party member is feared, poisoned or diseased.\n\n|cffff8800Note:|r Requires the |cff00ff00ShamanPower [Reactive Totems]|r module to be enabled in your AddOns list.\n",
						},
						reactive_enabled = {
							order = 1,
							name = "Enable Reactive Totems",
							desc = "Show the large totem icons when you or a party member is feared, poisoned or diseased.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.enabled = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_locked = {
							order = 1.5,
							name = "Lock Positions",
							desc = "Keep the alerts in place so they cannot be dragged.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.locked or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.locked = val
								end
							end
						},
						reactive_only_instance = {
							order = 1.6,
							name = "Only Alert in Dungeons, Raids, and Battlegrounds",
							desc = "Only show reactive totem alerts inside dungeons, raids, and battlegrounds",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.onlyInInstance or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.onlyInInstance = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_hide_when_active = {
							order = 1.7,
							name = "Hide When Totem Active",
							desc = "Hide the alert when the relevant cleansing totem is already placed",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.hideWhenTotemActive ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.hideWhenTotemActive = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_header_tracking = {
							order = 2,
							type = "header",
							name = "Debuff Tracking",
						},
						reactive_track_fear = {
							order = 3,
							name = "Track Fear/Charm",
							desc = "Show Tremor Totem icon when feared, charmed, or horrified",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.trackFear ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.trackFear = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_track_poison = {
							order = 4,
							name = "Track Poison",
							desc = "Show Poison Cleansing Totem icon when poisoned",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.trackPoison ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.trackPoison = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_track_disease = {
							order = 5,
							name = "Track Disease",
							desc = "Show Disease Cleansing Totem icon when diseased",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.trackDisease ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.trackDisease = val
									if ShamanPower.UpdateReactiveTotems then
										ShamanPower:UpdateReactiveTotems()
									end
								end
							end
						},
						reactive_header_appearance = {
							order = 6,
							type = "header",
							name = "Appearance",
						},
						reactive_icon_size = {
							order = 6.5,
							name = "Icon Size",
							desc = "Base size of the reactive totem icons in pixels",
							type = "range",
							width = 1.5,
							min = 32,
							max = 256,
							step = 4,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.iconSize or 64
								end
								return 64
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.iconSize = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_opacity = {
							order = 8,
							name = "Opacity",
							desc = "Adjust the opacity of the reactive totem icons",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.2,
							max = 1.0,
							step = 0.1,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.opacity or 1.0
								end
								return 1.0
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.opacity = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_hide_border = {
							order = 9,
							name = "Hide Border",
							desc = "Hide the border around the reactive totem icons",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.hideBorder or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.hideBorder = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_hide_background = {
							order = 10,
							name = "Hide Background",
							desc = "Hide the background behind the reactive totem icons",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.hideBackground or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.hideBackground = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_font_size = {
							order = 11,
							name = "Font Size",
							desc = "Size of the totem name text",
							type = "range",
							width = 1.5,
							min = 8,
							max = 24,
							step = 1,
							get = function(info)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.fontSize or 12
								end
								return 12
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.fontSize = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_hide_debuff_text = {
							order = 11.1,
							name = "Hide Debuff Text",
							desc = "Hide the debuff name/type text (e.g. 'PlayerName: Fear')",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return not ShamanPower_ReactiveTotems.showDebuffName
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.showDebuffName = not val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_show_debuff_icon = {
							order = 11.15,
							name = "Show Debuff Icon",
							desc = "Show the debuff's icon in the alert's corner, including in combat. Turn this off to show only the totem to drop.",
							type = "toggle",
							width = 1.0,
							hidden = function() return not (SPCompat and SPCompat.secretsRegime) end,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.showDebuffIcon and true or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.showDebuffIcon = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_hide_totem_text = {
							order = 11.2,
							name = "Hide Totem Name",
							desc = "Hide the totem name text (e.g. 'Tremor Totem')",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return not ShamanPower_ReactiveTotems.showTotemName
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.showTotemName = not val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						-- Show Spell Keybind (3.0.8): the key that casts each alert's own totem, under its name
						reactive_show_keybind = {
							order = 11.3,
							name = "Show Spell Keybind",
							desc = "Under each alert's totem name, show the key that casts that totem, like Shift-2."
								.. " Only a key for that exact totem counts: the totem on your action bars, or its flyout button in Keybind Mode."
								.. " The Earth and Water buttons' keys never show here, because they cast whichever totem is assigned."
								.. " When the totem has a key in both places, Keybind Shown (General > Keybinds) picks which one shows.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.showSpellKeybind and true or false
							end,
							set = function(info, val)
								if not ShamanPower_ReactiveTotems then return end
								ShamanPower_ReactiveTotems.showSpellKeybind = val and true or false
								-- a fresh key scan: its hook works the keys out and updates the alerts
								if ShamanPower.UpdateButtonKeybindText then ShamanPower:UpdateButtonKeybindText() end
								if ShamanPower.RefreshReactiveKeys then ShamanPower:RefreshReactiveKeys() end
							end
						},
						reactive_no_key = {
							order = 11.31,
							name = "When No Key Is Bound",
							desc = "What an alert shows when its totem has no key: nothing, or \"No Key Bound\" as a reminder to bind one.",
							type = "select",
							width = 1.0,
							values = { none = "Show Nothing", show = "Show 'No Key Bound'" },
							sorting = { "none", "show" },
							hidden = function()
								return not (ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.showSpellKeybind)
							end,
							get = function(info)
								return ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.noKeyText == "show" and "show" or "none"
							end,
							set = function(info, val)
								if not ShamanPower_ReactiveTotems then return end
								ShamanPower_ReactiveTotems.noKeyText = (val == "show") and "show" or "none"
								-- only the key captions: never the general appearance update, which
								-- in a fight on WoW: Forever showed the alerts' empty boxes
								if ShamanPower.RefreshReactiveKeyCaptions then
									ShamanPower:RefreshReactiveKeyCaptions()
								end
							end
						},
						reactive_key_status = {
							order = 11.32,
							type = "description",
							width = "full",
							name = function()
								if not ShamanPower.ReactiveKeyStatus then return "" end
								local text = "The keys found right now:\n" .. ShamanPower:ReactiveKeyStatus("\n")
								if SPCompat and SPCompat.secretsRegime then
									text = text .. "\n\nIn a fight the game draws these alerts: a key you change during a fight shows after it."
								end
								return text
							end,
							hidden = function()
								return not (ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.showSpellKeybind)
							end,
						},
						reactive_header_effects = {
							order = 12,
							type = "header",
							name = "Effects",
						},
						reactive_glow = {
							order = 13,
							name = "Show Glow Effect",
							desc = "Show a pulsing glow around the reactive totem icons",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.showGlow ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.showGlow = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_glow_intensity = {
							disabled = function(info) return (ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.showGlow == false) and true or false end,
							order = 13.5,
							name = "Glow Intensity",
							desc = WithNotes("Intensity of the pulsing glow effect",
								true, "Type /reload to see the new glow brightness."),
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.2,
							max = 1.0,
							step = 0.1,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.glowIntensity or 0.8
								end
								return 0.8
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.glowIntensity = val
								end
							end
						},
						reactive_sound = {
							order = 14,
							name = "Play Alert Sound",
							desc = "Play a sound when a reactive totem icon appears",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.playSound or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.playSound = val
								end
							end
						},
						reactive_sound_picker = {
							order = 14.1,
							name = "Alert Sound",
							desc = "Choose which sound to play for reactive totem alerts",
							type = "select",
							dialogControl = "LSM30_Sound",
							values = AceGUIWidgetLSMlists.sound,
							width = "double",
							disabled = function()
								if ShamanPower_ReactiveTotems then
									return not ShamanPower_ReactiveTotems.playSound
								end
								return true
							end,
							get = function()
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.soundName or "Raid Warning"
								end
								return "Raid Warning"
							end,
							set = function(_, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.soundName = val
								end
							end,
						},
						reactive_sound_picker_testsound = {
							order = 14.1 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							disabled = function()
								if ShamanPower_ReactiveTotems then
									return not ShamanPower_ReactiveTotems.playSound
								end
								return true
							end,
							func = function()
								ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.soundName or "Raid Warning"), ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.soundVolume or 100, true)
							end,
						},
						reactive_sound_volume = {
							order = 14.3,
							name = "Sound Volume",
							desc = "Volume for reactive totem alert sounds",
							type = "range",
							min = 0,
							max = 100,
							step = 1,
							width = "full",
							disabled = function()
								if ShamanPower_ReactiveTotems then
									return not ShamanPower_ReactiveTotems.playSound
								end
								return true
							end,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.soundVolume or 100
								end
								return 100
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.soundVolume = val
								end
							end
						},
						reactive_sound_volume_note = {
							order = 14.4,
							type = "description",
							name = "|cff888888Must have Dialog sound at 100% for this slider to work.|r",
							width = "full",
							hidden = true,   -- (3.0.9.26) no longer true: the slider works with Dialog on or off
						},
						reactive_font_outline = {
							order = 14.6,
							name = "Font Outline",
							desc = "Add outline to the text for better visibility",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPower_ReactiveTotems then
									return ShamanPower_ReactiveTotems.fontOutline ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPower_ReactiveTotems then
									ShamanPower_ReactiveTotems.fontOutline = val
									if ShamanPower.UpdateReactiveTotemAppearance then
										ShamanPower:UpdateReactiveTotemAppearance()
									end
								end
							end
						},
						reactive_header_buttons = {
							order = 15,
							type = "header",
							name = "Testing",
						},
						reactive_test = {
							order = 16,
							type = "execute",
							name = "Test Reactive Totems",
							desc = "Show all Reactive Totems alerts with a glow for 3 seconds.",
							func = function()
								if ShamanPower.TestReactiveTotems then
									ShamanPower:RunWithSettingsHidden(3.5, function() ShamanPower:TestReactiveTotems() end)
								end
							end
						},
						reactive_show = {
							order = 17,
							type = "execute",
							name = "Show All (Position)",
							desc = "Unlocks only the Reactive Totems alerts: drag each box where you want it, then press Done. It can't be done in a fight.",
							func = function()
								if ShamanPower.UnlockModuleFrames then ShamanPower:UnlockModuleFrames("reactive") end
							end
						},
						reactive_hide = {
							order = 18,
							hidden = function() return ShamanPower.UnlockModuleFrames ~= nil end,   -- (Done ends the move now)
							type = "execute",
							name = "Hide Placement Examples",
							desc = "Hide the example alerts again when you are done placing them.",
							func = function()
								if ShamanPower.HideAllReactiveFrames then
									ShamanPower:HideAllReactiveFrames()
								end
							end
						},
						reactive_reset = {
							order = 19,
							type = "execute",
							name = "Reset Positions",
							desc = "Move all Reactive Totems alerts to their default positions.",
							func = function()
								if ShamanPower.ResetReactiveTotemPositions then
									ShamanPower:ResetReactiveTotemPositions()
								end
							end
						},
					}
				},
				expiringalerts_section = {
					order = 19,
					name = "|cff0070ddExpiring Alerts|r",
					type = "group",
					args = {
						townNote = { order = 0.015, type = "description", width = "full",
							name = function() return "|cff3FA9F5Out of the way|r " .. (ShamanPower.opt.townWhere == "anywhere" and "outside a fight" or "in a city or inn") .. " (Appearance > Visibility > Out Of The Way)." end,
							hidden = function() return not (ShamanPower.TownCovers and ShamanPower:TownCovers("ea")) end },
						master_off_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040Expiring Alerts is off, including Test Alerts.|r",
							hidden = function() return not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.enabled == false) end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Expiring Alerts is not loaded. These settings will not work and may not save. Turn on ShamanPower [Expiring Alerts] in the AddOns list, then type /reload.|r",
							hidden = function() return not (not ShamanPower.ExpiringAlertsLoaded) end,
						},
						alerts_desc = {
							order = 0,
							type = "description",
							name = "Show scrolling alerts when shields or weapon imbues fade, or totems expire or are destroyed.\n\nTurn on |cff00ff00ShamanPower [Expiring Alerts]|r in the AddOns list to use this feature.\n",
						},
						alerts_enabled = {
							order = 1,
							name = "Enable Expiring Alerts",
							desc = "Enable scrolling text alerts for expiring buffs",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.enabled = val
								end
								if ShamanPower.UpdateShieldSounds then ShamanPower:UpdateShieldSounds() end
							end
						},
						alerts_header_display = {
							order = 2,
							type = "header",
							name = "Display Settings",
						},
						alerts_display_mode = {
							order = 3,
							name = "Display Mode",
							desc = "How to display alerts",
							type = "select",
							width = 1.0,
							values = {
								["text"] = "Text Only",
								["icon"] = "Icon Only",
								["both"] = "Icon + Text",
							},
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.displayMode or "both"
								end
								return "both"
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.displayMode = val
								end
							end
						},
						alerts_animation = {
							order = 4,
							name = "Animation Style",
							desc = "How alerts animate on screen",
							type = "select",
							width = 1.0,
							values = {
								["scrollUp"] = "Scroll Up",
								["scrollDown"] = "Scroll Down",
								["staticFade"] = "Fade in Place",
								["bounce"] = "Bounce",
							},
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.animationStyle or "scrollUp"
								end
								return "scrollUp"
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.animationStyle = val
								end
							end
						},
						alerts_text_size = {
							hidden = function(info) return (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.displayMode == "icon") and true or false end,
							order = 5,
							name = "Text Size",
							desc = "Size of alert text",
							type = "range",
							width = 1.5,
							min = 12,
							max = 36,
							step = 1,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.textSize or 24
								end
								return 24
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.textSize = val
									if ShamanPower.UpdateExpiringAlertsAppearance then
										ShamanPower:UpdateExpiringAlertsAppearance()
									end
								end
							end
						},
						alerts_icon_size = {
							hidden = function(info) return (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.displayMode == "text") and true or false end,
							order = 6,
							name = "Icon Size",
							desc = "Size of alert icons",
							type = "range",
							width = 1.5,
							min = 24,
							max = 64,
							step = 2,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.iconSize or 32
								end
								return 32
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.iconSize = val
									if ShamanPower.UpdateExpiringAlertsAppearance then
										ShamanPower:UpdateExpiringAlertsAppearance()
									end
								end
							end
						},
						alerts_duration = {
							order = 7,
							name = "Time on Screen",
							desc = "How long alerts stay on screen (seconds)",
							type = "range",
							width = 1.5,
							min = 1,
							max = 5,
							step = 0.5,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.duration or 2.5
								end
								return 2.5
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.duration = val
								end
							end
						},
						alerts_opacity = {
							order = 8,
							name = "Opacity",
							desc = "Opacity of alerts",
							type = "range",
							width = 1.5,
							min = 0.5,
							max = 1,
							step = 0.05,
							isPercent = true,   -- saved as 50-100
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return (ShamanPowerExpiringAlertsDB.opacity or 100) / 100
								end
								return 1
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.opacity = math.floor(val * 100 + 0.5)
								end
							end
						},
						alerts_font_outline = {
							hidden = function(info) return (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.displayMode == "icon") and true or false end,
							order = 9,
							name = "Font Outline",
							desc = "Add outline to text for better visibility",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.fontOutline ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.fontOutline = val
									if ShamanPower.UpdateExpiringAlertsAppearance then
										ShamanPower:UpdateExpiringAlertsAppearance()
									end
								end
							end
						},
						alerts_grow_up = {
							order = 9.3,
							name = "New Alerts Above Older Alerts",
							desc = "When more than one alert shows at once, the second and third stack above the first instead of below it.",
							type = "toggle",
							width = 1.0,
							get = function(info)
								return ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.growUp == true or false
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.growUp = val and true or false
								end
							end
						},
						alerts_line_spacing = {
							order = 9.6,
							name = "Line Spacing",
							desc = "How far apart alerts stack when more than one shows at once, from one alert's middle to the next.",
							type = "range",
							width = 1.5,
							min = 16,
							max = 80,
							step = 1,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.lineSpacing or 40
								end
								return 40
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.lineSpacing = val
								end
							end
						},
						alerts_header_shields = {
							order = 10,
							type = "header",
							name = "Shield Alerts",
						},
						alerts_shields_enabled = {
							order = 11,
							name = "Enable Shield Alerts",
							desc = "Show alerts when shields fade",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields then
									return ShamanPowerExpiringAlertsDB.shields.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.shields then ShamanPowerExpiringAlertsDB.shields = {} end
									ShamanPowerExpiringAlertsDB.shields.enabled = val
								end
							end
						},
						alerts_shields_lightning = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields and ShamanPowerExpiringAlertsDB.shields.enabled ~= false)) and true or false end,
							order = 12,
							name = SPCompat.SpellLabel(324, "Lightning Shield"),
							desc = "Alert when Lightning Shield fades",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields then
									return ShamanPowerExpiringAlertsDB.shields.lightning ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.shields then ShamanPowerExpiringAlertsDB.shields = {} end
									ShamanPowerExpiringAlertsDB.shields.lightning = val
								end
							end
						},
						alerts_shields_water = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields and ShamanPowerExpiringAlertsDB.shields.enabled ~= false)) and true or false end,
							order = 13,
							name = SPCompat.SpellLabel(SPCompat.FOREVER and 408510 or 24398, "Water Shield"),
							desc = "Alert when Water Shield fades",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields then
									return ShamanPowerExpiringAlertsDB.shields.water ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.shields then ShamanPowerExpiringAlertsDB.shields = {} end
									ShamanPowerExpiringAlertsDB.shields.water = val
								end
							end
						},
						alerts_shields_earth = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields and ShamanPowerExpiringAlertsDB.shields.enabled ~= false)) and true or false end,
							hidden = function(info) return (SPCompat and SPCompat.earthShieldExists == false) and true or false end,
							order = 14,
							name = SPCompat.SpellLabel(974, "Earth Shield") .. " (on target)",
							desc = "Alert when Earth Shield fades on your assigned target",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.shields then
									return ShamanPowerExpiringAlertsDB.shields.earthShield ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.shields then ShamanPowerExpiringAlertsDB.shields = {} end
									ShamanPowerExpiringAlertsDB.shields.earthShield = val
								end
							end
						},
						-- the same setting as on the Shield Charges page (rows built above): the core's,
						-- so it plays with Expiring Alerts or its Shield Alerts off too
						alerts_shields_sound = ShieldDropSoundToggle(15, 1.0, WithNotes(
							"Play a sound when your shield's last charge is used, including in combat. Shield Charges shares"
								.. " this setting. Your own shield sounds with Expiring Alerts on or off. Earth Shield"
								.. " fading on your target sounds if its alert is on.",
							function() return SPCompat.FOREVER end,
							"On WoW: Forever, the sound works in combat."
								.. " With Shield Alerts on, you also see an alert out of combat.")),
						alerts_shields_sound_picker = ShieldDropSoundPicker(15.5, "double"),
						alerts_shields_sound_picker_testsound = ShieldDropSoundTest(15.5 + 0.05),
						alerts_sound_volume = {
							order = 8.5,
							name = "Sound Volume",
							desc = "Volume for all expiring alert sounds (shields, totems, imbues)",
							type = "range",
							min = 0,
							max = 100,
							step = 1,
							width = 1.5,
							disabled = function()
								if ShamanPowerExpiringAlertsDB then
									local shieldSound = not ShieldDropSoundOff()   -- the core's switch (Anniversary plays it at this volume)
									local totemSound = ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.sound
									local imbueSound = ShamanPowerExpiringAlertsDB.weaponImbues and ShamanPowerExpiringAlertsDB.weaponImbues.sound
									return not (shieldSound or totemSound or imbueSound)
								end
								return true
							end,
							get = function(info)
								if ShamanPowerExpiringAlertsDB then
									return ShamanPowerExpiringAlertsDB.soundVolume or 100
								end
								return 100
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									ShamanPowerExpiringAlertsDB.soundVolume = val
								end
								-- (3.0.9.24) Lightning / Water Shield follow it until Shield Sound Volume is moved
								if ShamanPower.UpdateShieldSounds then ShamanPower:UpdateShieldSounds() end
							end
						},
						alerts_sound_volume_note = {
							order = 8.6,
							type = "description",
							name = "|cff888888Must have Dialog sound at 100% for this slider to work.|r",
							width = "full",
							hidden = true,   -- (3.0.9.26) no longer true: the slider works with Dialog on or off
						},
						alerts_header_totems = {
							order = 20,
							type = "header",
							name = "Totem Alerts",
						},
						alerts_totems_enabled = {
							order = 21,
							name = "Enable Totem Alerts",
							desc = "Show alerts when totems are destroyed or expire",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.enabled = val
								end
							end
						},
						alerts_totems_destroyed = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 22,
							name = "Totem Destroyed",
							desc = "Alert when a totem is destroyed by enemies",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.destroyed ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.destroyed = val
								end
							end
						},
						alerts_totems_destroyedChat = {
							order = 22.1, type = "toggle", width = "full",
							name = "Destroyed: Line in My Chat Window",
							desc = "When a totem is destroyed, add a line to your own chat window. Only you see it. Works in combat on WoW: Forever too.",
							disabled = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return not (t and t.enabled ~= false and t.destroyed ~= false) end,
							get = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return t and t.destroyedChat ~= false end,
							set = function(_, v)
								if not ShamanPowerExpiringAlertsDB then return end
								ShamanPowerExpiringAlertsDB.totems = ShamanPowerExpiringAlertsDB.totems or {}
								ShamanPowerExpiringAlertsDB.totems.destroyedChat = v
							end,
						},
						alerts_totems_destroyedCenter = {
							order = 22.2, type = "toggle", width = "full",
							name = "Destroyed: Big Text on My Screen",
							desc = "When a totem is destroyed, show big raid-warning-style text at the top of your screen. Drawn only on your screen; nothing is sent.",
							disabled = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return not (t and t.enabled ~= false and t.destroyed ~= false) end,
							get = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return t and t.destroyedCenter == true or false end,
							set = function(_, v)
								if not ShamanPowerExpiringAlertsDB then return end
								ShamanPowerExpiringAlertsDB.totems = ShamanPowerExpiringAlertsDB.totems or {}
								ShamanPowerExpiringAlertsDB.totems.destroyedCenter = v
							end,
						},
						alerts_totems_destroyedParty = {
							order = 22.3, type = "toggle", width = "full",
							name = "Destroyed: Tell My Group in Chat",
							desc = "When a totem is destroyed, say so in party, raid or instance chat so everyone sees it.",
							disabled = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return not (t and t.enabled ~= false and t.destroyed ~= false) end,
							get = function() local t = ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems; return t and t.destroyedParty == true or false end,
							set = function(_, v)
								if not ShamanPowerExpiringAlertsDB then return end
								ShamanPowerExpiringAlertsDB.totems = ShamanPowerExpiringAlertsDB.totems or {}
								ShamanPowerExpiringAlertsDB.totems.destroyedParty = v
							end,
						},
						alerts_totems_expired = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 23,
							name = "Totem Expired",
							desc = "Alert when a totem expires naturally (can be spammy)",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.expired or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.expired = val
								end
							end
						},
						alerts_totems_earth = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 24,
							name = "Earth Totems",
							desc = "Track Earth element totems",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.earth ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.earth = val
								end
							end
						},
						alerts_totems_fire = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 25,
							name = "Fire Totems",
							desc = "Track Fire element totems",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.fire ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.fire = val
								end
							end
						},
						alerts_totems_water = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 26,
							name = "Water Totems",
							desc = "Track Water element totems",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.water ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.water = val
								end
							end
						},
						alerts_totems_air = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 27,
							name = "Air Totems",
							desc = "Track Air element totems",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.air ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.air = val
								end
							end
						},
						alerts_totems_sound = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.enabled ~= false)) and true or false end,
							order = 28,
							name = "Play Sound",
							desc = "Play a sound when totem alerts appear",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.sound or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.sound = val
								end
							end
						},
						alerts_totems_sound_picker = {
							order = 28.5,
							name = "Totem Alert Sound",
							desc = "Choose which sound to play for totem alerts",
							type = "select",
							dialogControl = "LSM30_Sound",
							values = AceGUIWidgetLSMlists.sound,
							width = "double",
							disabled = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return not ShamanPowerExpiringAlertsDB.totems.sound
								end
								return true
							end,
							get = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return ShamanPowerExpiringAlertsDB.totems.soundName or "Alarm Clock Warning 3"
								end
								return "Alarm Clock Warning 3"
							end,
							set = function(_, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.totems then ShamanPowerExpiringAlertsDB.totems = {} end
									ShamanPowerExpiringAlertsDB.totems.soundName = val
								end
							end,
						},
						alerts_totems_sound_picker_testsound = {
							order = 28.5 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							disabled = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems then
									return not ShamanPowerExpiringAlertsDB.totems.sound
								end
								return true
							end,
							func = function()
								ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.totems and ShamanPowerExpiringAlertsDB.totems.soundName or "Alarm Clock Warning 3"), ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.soundVolume or 100, true)
							end,
						},
						alerts_header_imbues = {
							order = 30,
							type = "header",
							name = "Weapon Imbue Alerts",
						},
						alerts_imbues_enabled = {
							order = 31,
							name = "Enable Imbue Alerts",
							desc = "Show alerts when weapon imbues fade",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return ShamanPowerExpiringAlertsDB.weaponImbues.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.weaponImbues then ShamanPowerExpiringAlertsDB.weaponImbues = {} end
									ShamanPowerExpiringAlertsDB.weaponImbues.enabled = val
								end
							end
						},
						alerts_imbues_mainhand = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues and ShamanPowerExpiringAlertsDB.weaponImbues.enabled ~= false)) and true or false end,
							order = 32,
							name = "Main Hand",
							desc = "Alert when main hand weapon imbue fades",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return ShamanPowerExpiringAlertsDB.weaponImbues.mainHand ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.weaponImbues then ShamanPowerExpiringAlertsDB.weaponImbues = {} end
									ShamanPowerExpiringAlertsDB.weaponImbues.mainHand = val
								end
							end
						},
						alerts_imbues_offhand = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues and ShamanPowerExpiringAlertsDB.weaponImbues.enabled ~= false)) and true or false end,
							order = 33,
							name = "Off Hand",
							desc = "Alert when off hand weapon imbue fades",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return ShamanPowerExpiringAlertsDB.weaponImbues.offHand ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.weaponImbues then ShamanPowerExpiringAlertsDB.weaponImbues = {} end
									ShamanPowerExpiringAlertsDB.weaponImbues.offHand = val
								end
							end
						},
						alerts_imbues_sound = {
							disabled = function(info) return (not (ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues and ShamanPowerExpiringAlertsDB.weaponImbues.enabled ~= false)) and true or false end,
							order = 34,
							name = "Play Sound",
							desc = "Play a sound when weapon imbue alerts appear",
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return ShamanPowerExpiringAlertsDB.weaponImbues.sound or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.weaponImbues then ShamanPowerExpiringAlertsDB.weaponImbues = {} end
									ShamanPowerExpiringAlertsDB.weaponImbues.sound = val
								end
							end
						},
						alerts_imbues_sound_picker = {
							order = 34.5,
							name = "Imbue Alert Sound",
							desc = "Choose which sound to play for weapon imbue alerts",
							type = "select",
							dialogControl = "LSM30_Sound",
							values = AceGUIWidgetLSMlists.sound,
							width = "double",
							disabled = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return not ShamanPowerExpiringAlertsDB.weaponImbues.sound
								end
								return true
							end,
							get = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return ShamanPowerExpiringAlertsDB.weaponImbues.soundName or "Raid Warning"
								end
								return "Raid Warning"
							end,
							set = function(_, val)
								if ShamanPowerExpiringAlertsDB then
									if not ShamanPowerExpiringAlertsDB.weaponImbues then ShamanPowerExpiringAlertsDB.weaponImbues = {} end
									ShamanPowerExpiringAlertsDB.weaponImbues.soundName = val
								end
							end,
						},
						alerts_imbues_sound_picker_testsound = {
							order = 34.5 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							disabled = function()
								if ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues then
									return not ShamanPowerExpiringAlertsDB.weaponImbues.sound
								end
								return true
							end,
							func = function()
								ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.weaponImbues and ShamanPowerExpiringAlertsDB.weaponImbues.soundName or "Raid Warning"), ShamanPowerExpiringAlertsDB and ShamanPowerExpiringAlertsDB.soundVolume or 100, true)
							end,
						},
						alerts_header_testing = {
							order = 40,
							type = "header",
							name = "Testing & Position",
						},
						alerts_test = {
							order = 41,
							type = "execute",
							name = "Test Expiring Alerts",
							desc = "Show test alerts for each type",
							func = function()
								if ShamanPower.ExpiringAlertsTest then
									local sv = ShamanPowerExpiringAlertsDB
									local style = sv and sv.animationStyle or "scrollUp"
									local duration = sv and sv.duration or 2.5
									-- Fade duration PLUS its start delay, then the final sample at 1 s.
									local span = duration * (style == "staticFade" and 1.3 or style == "bounce" and 1.5 or 1.4)
									-- Preview release clears demo alerts; real queued alerts finish first.
									local backlog = 0
									if not ShamanPower.expiringAlertsDemoActive then
										backlog = #(ShamanPower.activeAlerts or {}) + #(ShamanPower.alertQueue or {})
									end
									ShamanPower:RunWithSettingsHidden(1 + span * (1 + math.ceil(backlog / 3)),
										ShamanPower.ExpiringAlertsTest)
								end
							end
						},
						alerts_show_pos = {
							order = 42,
							type = "execute",
							name = "Show Position Frame",
							desc = "Unlocks only the Expiring Alerts: drag their box where you want it, then press Done. It can't be done in a fight.",
							func = function()
								if ShamanPower.UnlockModuleFrames then ShamanPower:UnlockModuleFrames("expiring") end
							end
						},
						alerts_hide_pos = {
							order = 43,
							hidden = function() return ShamanPower.UnlockModuleFrames ~= nil end,   -- (Done ends the move now)
							type = "execute",
							name = "Hide Position Frame",
							desc = "Hide the box used to move alerts.",
							func = function()
								if ShamanPower.ExpiringAlertsHide then
									ShamanPower:ExpiringAlertsHide()
								end
								ShamanPower:SettingsTestDone()
							end
						},
						alerts_reset_pos = {
							order = 44,
							type = "execute",
							name = "Reset Position",
							desc = "Reset alert position to default (center of screen)",
							func = function()
								if ShamanPower.ExpiringAlertsReset then
									ShamanPower:ExpiringAlertsReset()
								end
							end
						},
					}
				},
				tremorreminder_section = {
					order = 19.5,
					name = "|cff0070ddTremor Reminder|r",
					type = "group",
					args = {
						master_off_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040Tremor Reminder is disabled, so these settings only show up in Test Alert.|r",
							hidden = function() return not (ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.enabled == false) end,
						},
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Tremor Reminder is not loaded. These settings will not work and may not save. Turn on ShamanPower [Tremor Reminder] in the AddOns list, then type /reload.|r",
							hidden = function() return not (not ShamanPower.TremorReminderLoaded) end,
						},
						tremor_desc = {
							order = 0,
							type = "description",
							name = function()
								local text = "Remind you to drop Tremor Totem when targeting mobs that cast fear, before anyone gets feared. A boss fight with fear, charm or sleep brings it up at the pull too, even if you haven't targeted the boss."
								text = text .. "\n\nThis is the heads-up before a fear lands. Reactive Totems is the other way around: it reacts after someone is already feared, poisoned or diseased."
								if SPCompat.FOREVER then
									text = text .. "\n\nInside dungeons and raids, WoW: Forever hides mob names, so there only boss fights bring it up."
								end
								return text .. "\n\nTurn on |cff00ff00ShamanPower [Tremor Reminder]|r in the AddOns list to use this feature.\n"
							end,
						},
						tremor_enabled = {
							order = 1,
							name = "Enable Tremor Reminder",
							desc = "Show the reminder when you target a known fear-casting mob, or when a boss fight that fears starts",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.enabled ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.enabled = val
								end
								if ShamanPower.TremorReminderRecheck then ShamanPower:TremorReminderRecheck() end
							end
						},
						tremor_hide_when_active = {
							order = 2,
							name = "Hide When Tremor Active",
							desc = "Hide the reminder when Tremor Totem is already placed",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.hideWhenTremorActive ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.hideWhenTremorActive = val
								end
								if ShamanPower.TremorReminderRecheck then ShamanPower:TremorReminderRecheck() end
							end
						},
						tremor_use_defaults = {
							order = 3,
							name = "Use Built-In Enemy List",
							desc = function()
								if SPCompat.FOREVER then
									return "Include the built-in list of fear-casting mobs and bosses (dungeons, raids and the open world)"
								end
								return "Include the built-in list of TBC fear-casting mobs and bosses"
							end,
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.useDefaultList ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.useDefaultList = val
								end
								if ShamanPower.TremorReminderRecheck then ShamanPower:TremorReminderRecheck() end
							end
						},
						tremor_display_mode = {
							order = 4,
							name = "Display Mode",
							desc = "How to display the reminder",
							type = "select",
							width = 1.5,
							values = {
								icon = "Icon Only",
								text = "Text Only",
								both = "Icon + Text",
							},
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.displayMode or "icon"
								end
								return "icon"
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.displayMode = val
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_manage_mobs = {
							order = 5,
							type = "execute",
							name = "Manage Mob List",
							desc = "Add or remove the enemies that trigger Tremor Reminder.",
							func = function()
								if ShamanPower.ShowMobList then
									ShamanPower:ShowMobList()
								else
									print("|cff0070ddShamanPower:|r Tremor Reminder is not loaded.")
								end
							end
						},
						tremor_header_appearance = {
							order = 10,
							type = "header",
							name = "Appearance",
						},
						tremor_icon_size = {
							order = 11,
							name = "Icon Size",
							desc = WithNotes("Size of the reminder icon",
								function() return ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.displayMode == "text" end, "Display Mode is Text only, which has no icon and no glow, so this does nothing right now."),
							type = "range",
							min = 32,
							max = 256,
							step = 1,
							width = 1.5,
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.iconSize or 64
								end
								return 64
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.iconSize = val
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_opacity = {
							order = 13,
							name = "Opacity",
							desc = "Opacity of the reminder icon",
							type = "range",
							min = 0.5,
							max = 1,
							step = 0.05,
							isPercent = true,   -- saved as 50-100
							width = 1.5,
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return (ShamanPowerTremorReminderDB.opacity or 100) / 100
								end
								return 1
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.opacity = math.floor(val * 100 + 0.5)
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_text_size = {
							order = 14,
							name = "Font Size",
							desc = "Size of the reminder text (for Text or Icon+Text modes)",
							type = "range",
							min = 12,
							max = 48,
							step = 1,
							width = 1.5,
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.textSize or 24
								end
								return 24
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.textSize = val
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_header_glow = {
							order = 20,
							type = "header",
							name = "Glow Effect",
						},
						tremor_show_glow = {
							order = 21,
							name = "Show Glow",
							desc = WithNotes("Show a pulsing glow effect around the icon",
								function() return ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.displayMode == "text" end, "Display Mode is Text only, which has no icon and no glow, so this does nothing right now."),
							type = "toggle",
							width = 1.0,
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.showGlow ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.showGlow = val
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_glow_color = {
							disabled = function(info) return (ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.showGlow == false) and true or false end,
							order = 22,
							name = "Glow Color",
							desc = WithNotes("Color of the glow effect",
								function() return ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.displayMode == "text" end, "Display Mode is Text only, which has no icon and no glow, so this does nothing right now."),
							type = "color",
							width = 1.0,
							get = function(info)
								if ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.glowColor then
									return ShamanPowerTremorReminderDB.glowColor.r or 1,
									       ShamanPowerTremorReminderDB.glowColor.g or 0.8,
									       ShamanPowerTremorReminderDB.glowColor.b or 0
								end
								return 1, 0.8, 0
							end,
							set = function(info, r, g, b)
								if ShamanPowerTremorReminderDB then
									if not ShamanPowerTremorReminderDB.glowColor then
										ShamanPowerTremorReminderDB.glowColor = {}
									end
									ShamanPowerTremorReminderDB.glowColor.r = r
									ShamanPowerTremorReminderDB.glowColor.g = g
									ShamanPowerTremorReminderDB.glowColor.b = b
									if ShamanPower.UpdateTremorReminderAppearance then
										ShamanPower:UpdateTremorReminderAppearance()
									end
								end
							end
						},
						tremor_header_sound = {
							order = 30,
							type = "header",
							name = "Sound",
						},
						tremor_play_sound = {
							order = 31,
							name = "Play Sound",
							desc = "Play a warning sound when targeting a fear-caster",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.playSound or false
								end
								return false
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.playSound = val
								end
							end
						},
						tremor_sound_picker = {
							order = 31.5,
							name = "Alert Sound",
							desc = "Choose which sound to play for tremor reminders",
							type = "select",
							dialogControl = "LSM30_Sound",
							values = AceGUIWidgetLSMlists.sound,
							width = "double",
							disabled = function()
								if ShamanPowerTremorReminderDB then
									return not ShamanPowerTremorReminderDB.playSound
								end
								return true
							end,
							get = function()
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.soundName or "Raid Warning"
								end
								return "Raid Warning"
							end,
							set = function(_, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.soundName = val
								end
							end,
						},
						tremor_sound_picker_testsound = {
							order = 31.5 + 0.05,
							type = "execute",
							name = "Test Sound",
							desc = "Play the selected sound at the selected volume.",
							width = 0.7,
							disabled = function()
								if ShamanPowerTremorReminderDB then
									return not ShamanPowerTremorReminderDB.playSound
								end
								return true
							end,
							func = function()
								ShamanPower:PlaySoundWithVolume(ShamanPower:GetSoundFile(ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.soundName or "Raid Warning"), ShamanPowerTremorReminderDB and ShamanPowerTremorReminderDB.soundVolume or 100, true)
							end,
						},
						tremor_sound_volume = {
							order = 32,
							name = "Sound Volume",
							desc = "Volume for tremor reminder sounds",
							type = "range",
							min = 0,
							max = 100,
							step = 1,
							width = "full",
							disabled = function()
								if ShamanPowerTremorReminderDB then
									return not ShamanPowerTremorReminderDB.playSound
								end
								return true
							end,
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.soundVolume or 100
								end
								return 100
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.soundVolume = val
								end
							end
						},
						tremor_sound_volume_note = {
							order = 33,
							type = "description",
							name = "|cff888888Must have Dialog sound at 100% for this slider to work.|r",
							width = "full",
							hidden = true,   -- (3.0.9.26) no longer true: the slider works with Dialog on or off
						},
						tremor_header_commands = {
							order = 40,
							type = "header",
							name = "Commands",
						},
						tremor_commands_desc = {
							order = 41,
							type = "description",
							name = "|cff888888Slash Commands:|r\n" ..
							       "  /sptremor show - Show the reminder to move it\n" ..
							       "  /sptremor test - Show test alert\n" ..
							       "  /sptremor reset - Reset position\n" ..
							       "  /sptremor add <mob> - Add mob to list\n" ..
							       "  /sptremor remove <mob> - Remove mob\n" ..
							       "  /sptremor list - Show all fear-casters\n",
						},
						tremor_test = {
							order = 42,
							type = "execute",
							name = "Test Tremor Reminder",
							desc = "Show a test alert",
							func = function()
								if ShamanPower.TremorReminderTest then
									ShamanPower:RunWithSettingsHidden(nil,
										ShamanPower.TremorReminderTest, ShamanPower.TremorReminderHide)
								end
							end
						},
						tremor_hide_test = {
							order = 42.5,
							type = "execute",
							name = "Stop Test",
							desc = "Hide the test alert",
							func = function()
								if ShamanPower.TremorReminderHide then
									ShamanPower:TremorReminderHide()
								end
								ShamanPower:SettingsTestDone()
							end
						},
						tremor_show_pos = {
							order = 43,
							type = "execute",
							name = "Show Position Frame",
							desc = "Unlocks only the Tremor Reminder: drag its box where you want it, then press Done. It can't be done in a fight.",
							func = function()
								if ShamanPower.UnlockModuleFrames then ShamanPower:UnlockModuleFrames("tremor") end
							end
						},
						tremor_reset_pos = {
							order = 44,
							type = "execute",
							name = "Reset Position",
							desc = "Reset position to default (center of screen)",
							func = function()
								if ShamanPower.TremorReminderReset then
									ShamanPower:TremorReminderReset()
								end
							end
						},
						tremor_lock_pos = {
							order = 45,
							name = "Lock Position",
							desc = "Keep ALT+drag from moving the reminder.",
							type = "toggle",
							width = "full",
							get = function(info)
								if ShamanPowerTremorReminderDB then
									return ShamanPowerTremorReminderDB.locked ~= false
								end
								return true
							end,
							set = function(info, val)
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.locked = val
								end
							end
						},
						tremor_reset_moblist = {
							order = 46,
							type = "execute",
							width = "full",
							name = "Reset Enemy List",
							desc = "Removes the enemies you added and restores the built-in ones you removed.",
							confirm = true,
							confirmText = "Reset the enemy list? This removes the enemies you added and restores the built-in ones you removed.",
							func = function()
								if ShamanPowerTremorReminderDB then
									ShamanPowerTremorReminderDB.fearCasters = {}
									if ShamanPower.RefreshMobList then
										ShamanPower:RefreshMobList()
									end
									print("|cff0070ddShamanPower|r [Tremor Reminder]: Mob list reset to defaults.")
								end
							end
						},
					}
				},
				totembar_items_section = {
					order = 7,
					name = "Totem Bar Items",
					type = "group",
					args = {
						totembar_desc = {
							order = 0,
							type = "description",
							name = "Choose which buttons appear on the mini totem bar.",
						},
						totembar_hide_unlearned = {
							order = 0.5,
							name = "Only Show Learned Elements",
							desc = "Hide an element's button until you have learned a totem for it. A new shaman starts with Earth and gains Fire, Water and Air as they level; the bar grows with them. Turn off to always show all four.",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.hideUnlearnedElements ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.hideUnlearnedElements = val
								ShamanPower:InvalidateElementLearned()
								ShamanPower:UpdateLayout()
							end
						},
						totembar_show_earth = {
							order = 1,
							type = "toggle",
							name = "Show Earth Totem",
							desc = "Show Earth totem button on the mini totem bar",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemBarShowEarth ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarShowEarth = val
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						totembar_show_fire = {
							order = 2,
							type = "toggle",
							name = "Show Fire Totem",
							desc = "Show Fire totem button on the mini totem bar",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemBarShowFire ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarShowFire = val
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						totembar_show_water = {
							order = 3,
							type = "toggle",
							name = "Show Water Totem",
							desc = "Show Water totem button on the mini totem bar",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemBarShowWater ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarShowWater = val
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						totembar_show_air = {
							order = 4,
							type = "toggle",
							name = "Show Air Totem",
							desc = "Show Air totem button on the mini totem bar",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemBarShowAir ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarShowAir = val
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						totembar_show_earthshield = {
							hidden = function(info) return (SPCompat and SPCompat.earthShieldExists == false) and true or false end,
							order = 5,
							type = "toggle",
							name = "Show Earth Shield",
							desc = "Show Earth Shield button on the mini totem bar (if you have the talent)",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemBarShowEarthShield ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemBarShowEarthShield = val
								ShamanPower:UpdateEarthShieldButton()
							end
						},
					}
				},
				totembar_order_section = {
					order = 8,
					name = "Totem Bar Order",
					type = "group",
					args = {
						totembar_order_desc = {
							order = 0,
							type = "description",
							name = "Choose the order of totem buttons on the mini totem bar.",
						},
						totem_bar_order_1 = {
							order = 1,
							type = "select",
							name = "1st Position",
							desc = "First totem button position",
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.totemBarOrder and ShamanPower.opt.totemBarOrder[1] or 1
							end,
							set = function(info, val)
								if not ShamanPower.opt.totemBarOrder then ShamanPower.opt.totemBarOrder = {1, 2, 3, 4} end
								for i = 2, 4 do
									if ShamanPower.opt.totemBarOrder[i] == val then
										ShamanPower.opt.totemBarOrder[i] = ShamanPower.opt.totemBarOrder[1]
										break
									end
								end
								ShamanPower.opt.totemBarOrder[1] = val
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						totem_bar_order_2 = {
							order = 2,
							type = "select",
							name = "2nd Position",
							desc = "Second totem button position",
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.totemBarOrder and ShamanPower.opt.totemBarOrder[2] or 2
							end,
							set = function(info, val)
								if not ShamanPower.opt.totemBarOrder then ShamanPower.opt.totemBarOrder = {1, 2, 3, 4} end
								for i = 1, 4 do
									if i ~= 2 and ShamanPower.opt.totemBarOrder[i] == val then
										ShamanPower.opt.totemBarOrder[i] = ShamanPower.opt.totemBarOrder[2]
										break
									end
								end
								ShamanPower.opt.totemBarOrder[2] = val
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						totem_bar_order_3 = {
							order = 3,
							type = "select",
							name = "3rd Position",
							desc = "Third totem button position",
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.totemBarOrder and ShamanPower.opt.totemBarOrder[3] or 3
							end,
							set = function(info, val)
								if not ShamanPower.opt.totemBarOrder then ShamanPower.opt.totemBarOrder = {1, 2, 3, 4} end
								for i = 1, 4 do
									if i ~= 3 and ShamanPower.opt.totemBarOrder[i] == val then
										ShamanPower.opt.totemBarOrder[i] = ShamanPower.opt.totemBarOrder[3]
										break
									end
								end
								ShamanPower.opt.totemBarOrder[3] = val
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
						totem_bar_order_4 = {
							order = 4,
							type = "select",
							name = "4th Position",
							desc = "Fourth totem button position",
							width = 1.2,
							values = {
								[1] = "Earth",
								[2] = "Fire",
								[3] = "Water",
								[4] = "Air",
							},
							get = function(info)
								return ShamanPower.opt.totemBarOrder and ShamanPower.opt.totemBarOrder[4] or 4
							end,
							set = function(info, val)
								if not ShamanPower.opt.totemBarOrder then ShamanPower.opt.totemBarOrder = {1, 2, 3, 4} end
								for i = 1, 3 do
									if ShamanPower.opt.totemBarOrder[i] == val then
										ShamanPower.opt.totemBarOrder[i] = ShamanPower.opt.totemBarOrder[4]
										break
									end
								end
								ShamanPower.opt.totemBarOrder[4] = val
								ShamanPower:UpdateMiniTotemBar()
								ShamanPower:LoadoutOrderChanged()   -- (3.0.9.9) the loadout in use keeps it
							end
						},
					}
				},
				totembar_duration_section = {
					order = 9,
					name = "Totem Duration Bars",
					type = "group",
					args = {
						compact_override_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040Compact style draws its own duration and pulse. This page does not change its lines"
								.. " (only cooldown sweeps on flyout icons). Use Totem Bar > Style instead.|r",
							hidden = function() return not (CompactOn()) end,
						},
						duration_desc = {
							order = 0,
							type = "description",
							name = "Show progress bars on totem buttons indicating remaining duration.",
						},
						duration_bar_position = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 1,
							type = "select",
							name = "Duration Bar Position",
							desc = "Position of the duration bar relative to totem icons (or None to disable)",
							width = 1.1,
							values = {
								["none"] = "None (Disabled)",
								["bottom"] = "Bottom (Horizontal)",
								["bottom_vert"] = "Bottom (Vertical)",
								["top"] = "Top (Horizontal)",
								["top_vert"] = "Top (Vertical)",
								["left"] = "Left",
								["right"] = "Right",
							},
							get = function(info)
								return ShamanPower.opt.durationBarPosition or "bottom"
							end,
							set = function(info, val)
								ShamanPower.opt.durationBarPosition = val
								ShamanPower:UpdateTotemProgressBarPositions()
								ShamanPower:UpdateMiniTotemBar()
							end
						},
						duration_bar_height = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 2,
							type = "range",
							name = "Duration Bar Thickness",
							desc = "Size of the duration bar (height for horizontal bars, width for vertical bars)",
							width = 0.8,
							min = 2,
							max = 26,
							step = 1,
							hidden = function()
								return ShamanPower.opt.durationBarPosition == "none"
							end,
							get = function(info)
								return ShamanPower.opt.durationBarHeight or 3
							end,
							set = function(info, val)
								ShamanPower.opt.durationBarHeight = val
								ShamanPower:UpdateTotemProgressBarHeight()
							end
						},
						duration_bar_opacity = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 2.05,
							type = "range",
							name = "Duration Bar Opacity",
							desc = "How visible the duration bars and their dark track are. At 0% the bars are gone and their time text stays.",
							width = 0.8,
							min = 0, max = 1, step = 0.05, isPercent = true,   -- (3.0.9.14, nano: down to 0%, the timer kept)
							hidden = function()
								return ShamanPower.opt.durationBarPosition == "none"
							end,
							get = function(info)
								return ShamanPower.opt.durationBarOpacity or 1
							end,
							set = function(info, val)
								if val >= 1 then ShamanPower.opt.durationBarOpacity = nil else ShamanPower.opt.durationBarOpacity = val end
								ShamanPower:ApplyDurationBarOpacity()
							end
						},
						-- (3.0.9.24, Doubt and isak on Discord) the time left as a clock sweep on each totem's icon
						duration_sweep = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 2.07,
							type = "select",
							name = "Time Left Sweep",
							desc = "A clock sweep on each totem's icon for its time left. Works with or without the bar.",
							width = 1.1,
							values = { none = "None", dark = "Darkens As It Runs Out", light = "Clears As It Runs Out" },
							sorting = { "none", "dark", "light" },
							get = function() return ShamanPower.opt.durationSweep or "none" end,
							set = function(_, val)
								if val == "none" then val = nil end
								ShamanPower.opt.durationSweep = val
								ShamanPower:UpdateTotemProgressBars()
							end
						},
						show_duration_text = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 3,
							type = "select",
							name = "Time Left Position",
							desc = "Where to show the remaining totem duration time",
							width = 1.1,
							values = {
								["none"] = "None",
								["inside_top"] = "Inside Bar (Top)",
								["inside_center"] = "Inside Bar (Center)",
								["inside_bottom"] = "Inside Bar (Bottom)",
								["above"] = "Above Bar",
								["below"] = "Below Bar",
								["icon_top"] = "On Icon (Top)",
								["icon"] = "On Icon (Center)",   -- (the saved "icon" it always was)
								["icon_bottom"] = "On Icon (Bottom)",
							},
							sorting = { "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "icon_top", "icon", "icon_bottom" },
							get = function(info)
								return ShamanPower.opt.durationTextLocation or "none"
							end,
							set = function(info, val)
								ShamanPower.opt.durationTextLocation = val
								ShamanPower:UpdateTotemProgressBarPositions()
								ShamanPower:UpdateTotemProgressBars()
							end
						},
						duration_text_size = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 3.5,
							type = "range",
							name = "Time Left Text Size",
							desc = "Font size for the duration time text",
							width = 1.0,
							min = 6,
							max = 20,
							step = 1,
							hidden = function()
								return ShamanPower.opt.durationTextLocation == "none" or ShamanPower.opt.durationTextLocation == nil
							end,
							get = function(info)
								return ShamanPower.opt.durationTextSize or 8
							end,
							set = function(info, val)
								ShamanPower.opt.durationTextSize = val
								ShamanPower:UpdateTotemProgressBarPositions()
								ShamanPower:UpdateTotemProgressBars()
							end
						},
						show_totem_cooldowns = {
							order = 3.7,
							type = "toggle",
							name = "Show Totem Cooldowns",
							desc = function()
								local elementals = ", Elementals"
								if SPCompat.FOREVER
									and SPCompat and SPCompat.SpellExists and not SPCompat.SpellExists(2894) then
									elementals = ""
								end
								return "Show cooldown swipe and remaining time on totems that have cooldowns"
									.. " (Grounding, Mana Tide" .. elementals
									.. ", etc). Displays on both the main totem button and in the flyout menu."
							end,
							width = "full",
							get = function(info)
								return ShamanPower.opt.showTotemCooldowns ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.showTotemCooldowns = val
								ShamanPower:SetupTotemProgressBars()  -- Re-enable/disable the update subsystem
								if not val and ShamanPower.ClearEngineCooldowns then ShamanPower:ClearEngineCooldowns() end
							end
						},
						totem_cooldown_sweep = {
							order = 3.75,
							type = "select",
							name = "Cooldown Style",
							desc = "How a totem's spell cooldown is drawn. Grays Out: the icon starts in color and gray covers it as time runs out. Fills Back In: the icon starts gray and its color comes back as time runs out. Clock Sweep: the classic clock sweep.",
							width = 1.0,
							values = {
								["radial"] = "Clock Sweep",
								["vertical"] = "Vertical - Grays Out",
								["reverse"] = "Vertical - Fills Back In",
							},
							disabled = function()
								return ShamanPower.opt.showTotemCooldowns == false
							end,
							get = function(info)
								return ShamanPower.opt.totemCooldownSweep or "radial"
							end,
							set = function(info, val)
								ShamanPower.opt.totemCooldownSweep = val
								ShamanPower:UpdateTotemCooldowns()
							end
						},
						totem_cooldown_direction = {
							order = 3.755,
							type = "select",
							name = "Sweep Direction",
							desc = "Where the gray (Grays Out) or color (Fills Back In) starts: From The Top or From The Bottom.",
							width = 1.0,
							values = { top = "From The Top", bottom = "From The Bottom" },
							sorting = { "top", "bottom" },
							hidden = function()
								return ShamanPower.opt.showTotemCooldowns == false or (ShamanPower.opt.totemCooldownSweep or "radial") == "radial"
							end,
							get = function()
								return ShamanPower.opt.totemCooldownSweepDirection or (ShamanPower.opt.totemCooldownSweep == "reverse" and "bottom" or "top")
							end,
							set = function(_, val)
								ShamanPower.opt.totemCooldownSweepDirection = val
								ShamanPower:UpdateTotemCooldowns()
							end,
						},
						totem_cooldown_edge = {
							order = 3.76,
							type = "toggle",
							name = "Clock Sweep Edge",
							desc = "The bright line that travels around the icon with the Clock Sweep. Off for a plain dark sweep.",
							width = 1.0,
							disabled = function()
								return ShamanPower.opt.showTotemCooldowns == false or (ShamanPower.opt.totemCooldownSweep or "radial") ~= "radial"
							end,
							get = function(info)
								return ShamanPower.opt.totemCooldownEdge ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemCooldownEdge = val
								if ShamanPower.ClearEngineCooldowns then ShamanPower:ClearEngineCooldowns() end   -- re-fed with the new edge setting
								ShamanPower:UpdateTotemCooldowns()
							end
						},
						totem_cooldown_text = {
							order = 3.78,
							type = "toggle",
							name = "Show Cooldown Time",
							desc = "Show the remaining time as a number on the totem. Turn off for just the swipe.",
							width = "full",
							disabled = function()
								return ShamanPower.opt.showTotemCooldowns == false
							end,
							get = function(info)
								return ShamanPower.opt.totemCooldownText ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.totemCooldownText = val
								if val and ShamanPower.EnableCountdownNumbers then ShamanPower:EnableCountdownNumbers() end
								ShamanPower:UpdateTotemCooldowns()
							end
						},
						totem_cooldown_numbers_note = {
							order = 3.785,
							type = "description",
							name = "|cffffa040Turn on WoW's \"Show Numbers for Cooldowns\" setting to see the time left.|r",
							hidden = function()
								return not (ShamanPower.EngineCooldownsOn and ShamanPower:EngineCooldownsOn() and ShamanPower.opt.showTotemCooldowns ~= false
									and ShamanPower.opt.totemCooldownText ~= false and not ShamanPower:CountdownNumbersEnabled())
							end,
						},
						totem_cooldown_numbers_button = {
							order = 3.786,
							type = "execute",
							name = "Turn on Show Numbers for Cooldowns",
							desc = "Turns on WoW's own cooldown numbers (Options > Action Bars). They then show on your action bars as well.",
							width = 1.6,
							hidden = function()
								return not (ShamanPower.EngineCooldownsOn and ShamanPower:EngineCooldownsOn() and ShamanPower.opt.showTotemCooldowns ~= false
									and ShamanPower.opt.totemCooldownText ~= false and not ShamanPower:CountdownNumbersEnabled())
							end,
							func = function() ShamanPower:EnableCountdownNumbers() end,
						},
						totem_cooldown_text_color = {
							order = 3.8,
							type = "color",
							name = "Cooldown Text Color",
							desc = "Color of the cooldown remaining time text on totem buttons",
							width = 1.0,
							disabled = function()
								return ShamanPower.opt.showTotemCooldowns == false or ShamanPower.opt.totemCooldownText == false
							end,
							get = function(info)
								local c = ShamanPower.opt.totemCooldownTextColor
								if c then
									return c.r or 1, c.g or 1, c.b or 1
								end
								return 1, 1, 1
							end,
							set = function(info, r, g, b)
								if not ShamanPower.opt.totemCooldownTextColor then
									ShamanPower.opt.totemCooldownTextColor = {}
								end
								ShamanPower.opt.totemCooldownTextColor.r = r
								ShamanPower.opt.totemCooldownTextColor.g = g
								ShamanPower.opt.totemCooldownTextColor.b = b
								ShamanPower:ApplyTotemCooldownTextColor()
							end
						},
						pulse_bar_position = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4,
							type = "select",
							name = "Pulse Bar Position",
							desc = "Position of the white pulse countdown bar for pulsing totems (Tremor, Healing Stream, etc)",
							width = 1.2,
							values = {
								["none"] = "None (Disabled)",
								["on_icon"] = "On Icon (Sliding Bar)",
								["on_icon_sweep"] = "On Icon (Clock Sweep)",
								["above"] = "Above (Horizontal)",
								["above_vert"] = "Above (Vertical)",
								["below"] = "Below (Horizontal)",
								["below_vert"] = "Below (Vertical)",
								["left"] = "Left",
								["right"] = "Right",
							},
							-- On Icon (Clock Sweep) is saved as On Icon plus pulseOnIconSweep (PulseVisualSync draws it)
							get = function(info)
								local pos = ShamanPower.opt.pulseBarPosition or "on_icon"
								if pos == "on_icon" and ShamanPower.opt.pulseOnIconSweep then return "on_icon_sweep" end
								return pos
							end,
							set = function(info, val)
								ShamanPower.opt.pulseOnIconSweep = (val == "on_icon_sweep") or nil
								ShamanPower.opt.pulseBarPosition = (val == "on_icon_sweep") and "on_icon" or val
								ShamanPower:UpdatePulseBarPositions()
							end
						},
						pulse_bar_size = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.5,
							type = "range",
							name = "Pulse Bar Thickness",
							desc = "Size of the pulse bar (height for horizontal bars, width for vertical bars)",
							width = 0.8,
							min = 2,
							max = 26,
							step = 1,
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none" or ShamanPower.opt.pulseBarPosition == "on_icon"
							end,
							get = function(info)
								return ShamanPower.opt.pulseBarSize or 4
							end,
							set = function(info, val)
								ShamanPower.opt.pulseBarSize = val
								ShamanPower:UpdatePulseBarPositions()
							end
						},
						pulse_bar_opacity = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.51,
							type = "range",
							name = "Pulse Bar Opacity",
							desc = "How visible the pulse bar is (the bar that fills up to each pulse of a totem like Healing Stream or Tremor). Its countdown text stays fully visible, even at 0%.",
							width = 0.8,
							min = 0, max = 1, step = 0.05, isPercent = true,   -- (3.0.9.14: down to 0%, as Duration Bar Opacity)
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none"
							end,
							get = function(info)
								return ShamanPower.opt.pulseBarOpacity or 1
							end,
							set = function(info, val)
								if val >= 1 then ShamanPower.opt.pulseBarOpacity = nil else ShamanPower.opt.pulseBarOpacity = val end
								-- the next pulse pass restarts the bars with it
								for _, c in pairs(ShamanPower.pulseOverlays or {}) do if c then c._pState = nil end end
							end
						},
						pulse_bar_color = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.515,
							type = "color",
							name = "Pulse Bar Color",
							desc = "Color of the pulse bar and the pulse wipe on the icon. White by default. A theme on Appearance > Themes can color it too; a color picked here shows over the theme (the Themes tab then says Custom), and Standard puts back the color you had before the theme.",
							width = 1.0,
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none"
							end,
							get = function(info)
								local c = ShamanPower.opt.pulseBarColor
								if c then return c.r or 1, c.g or 1, c.b or 1 end
								local r, g, b = ShamanPower:ThemeColor("tb.pulse", 1)
								if r then return r, g, b end   -- what the theme shows now
								return 1, 1, 1
							end,
							set = function(info, r, g, b)
								-- a setting like Cooldown Text Color: over a theme it shows and makes
								-- the Themes tab say Custom; Standard puts back the pre-theme colour
								ShamanPower.opt.pulseBarColor = { r = r, g = g, b = b }
								ShamanPower:RepaintPulseBarColors()
							end
						},
						pulse_flash_opacity = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.52,
							type = "range",
							name = "Pulse Flash Opacity",
							desc = "How bright the flash around the button is each time a totem like Healing Stream or Tremor pulses. 0% turns the flash off.",
							width = 0.8,
							min = 0, max = 1, step = 0.05, isPercent = true,
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none"
							end,
							get = function(info)
								return ShamanPower.opt.pulseFlashOpacity or 1
							end,
							set = function(info, val)
								if val >= 1 then ShamanPower.opt.pulseFlashOpacity = nil else ShamanPower.opt.pulseFlashOpacity = val end
							end
						},
						pulse_flash_color = {
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.53,
							type = "color",
							name = "Pulse Flash Color",
							desc = "Color of the flash around the button each time a totem like Healing Stream or Tremor pulses. Green by default.",
							width = 1.0,
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none" or ShamanPower.opt.pulseFlashOpacity == 0
							end,
							get = function(info)
								local c = ShamanPower.opt.pulseFlashColor
								if c then return c.r or 0.4, c.g or 1, c.b or 0.4 end
								return 0.4, 1, 0.4
							end,
							set = function(info, r, g, b)
								ShamanPower.opt.pulseFlashColor = { r = r, g = g, b = b }
								-- the next pulse pass restarts the flashes with it
								for _, c in pairs(ShamanPower.pulseOverlays or {}) do if c then c._pState = nil end end
							end
						},
						pulse_flash_shape = {
							-- Glow Shape: one setting with Appearance > Themes and Ready Reminders
							disabled = function(info) return (CompactOn()) and true or false end,
							order = 4.535,
							type = "select",
							name = "Pulse Flash Shape",
							desc = "The shape of the flash around the button at each pulse. The same setting as Glow Shape on Appearance > Themes and Ready Reminders (it also shapes the other alert glows).",
							width = 1.0,
							hidden = function()
								return ShamanPower.opt.pulseBarPosition == "none" or ShamanPower.opt.pulseFlashOpacity == 0
							end,
							values = function() return (ShamanPower:GlowShapeValues()) end,
							sorting = function() return select(2, ShamanPower:GlowShapeValues()) end,
							get = function() return ShamanPower.opt.glowShape or "default" end,
							set = function(_, v) ShamanPower:SetGlowShape(v) end,
						},
						pulse_proc_size = {
							order = 4.536,
							type = "range",
							name = "Proc Glow Thickness",
							desc = "How thick the Proc Glow ring is: it grows outward from the icon's edge. 20% by default. The same setting as on Appearance > Themes; each Ready Reminders icon has its own.",
							min = 0, max = 0.6, step = 0.01, isPercent = true,
							width = 1.0,
							hidden = function()
								return ShamanPower.opt.glowShape ~= "proc" or ShamanPower.opt.pulseBarPosition == "none" or ShamanPower.opt.pulseFlashOpacity == 0
							end,
							get = function() return ShamanPower:ProcGlowOut() end,
							set = function(_, v) ShamanPower:SetProcGlowOut(v) end,
						},
						pulse_time_display = {
							disabled = function(info) return (((ShamanPower.opt.pulseBarPosition or "none") == "none") and true or false) or (CompactOn()) end,
							order = 5,
							type = "select",
							name = "Pulse Time Position",
							desc = WithNotes("Where to show the time until next pulse",
								function() return (ShamanPower.opt.pulseBarPosition or "none") == "none" end, "The pulse time is drawn by the pulse bar. Set Pulse Bar Position to something other than None first."),
							width = 1.1,
							values = {
								["none"] = "None",
								["inside_top"] = "Inside Bar (Top)",
								["inside_center"] = "Inside Bar (Center)",
								["inside_bottom"] = "Inside Bar (Bottom)",
								["above"] = "Above Bar",
								["below"] = "Below Bar",
								["on_icon"] = "On Icon",
							},
							sorting = { "none", "inside_top", "inside_center", "inside_bottom", "above", "below", "on_icon" },
							get = function(info)
								return ShamanPower.opt.pulseTimeDisplay or "none"
							end,
							set = function(info, val)
								ShamanPower.opt.pulseTimeDisplay = val
								ShamanPower:UpdatePulseBarPositions()
							end
						},
						pulse_text_size = {
							disabled = function(info) return (((ShamanPower.opt.pulseBarPosition or "none") == "none") and true or false) or (CompactOn()) end,
							order = 5.5,
							type = "range",
							name = "Pulse Time Text Size",
							desc = "Font size for the pulse time text",
							width = 1.0,
							min = 6,
							max = 20,
							step = 1,
							hidden = function()
								return ShamanPower.opt.pulseTimeDisplay == "none" or ShamanPower.opt.pulseTimeDisplay == nil
							end,
							get = function(info)
								return ShamanPower.opt.pulseTextSize or 8
							end,
							set = function(info, val)
								ShamanPower.opt.pulseTextSize = val
								ShamanPower:UpdatePulseBarPositions()
							end
						},
					}
				},
				cdbar_items_section = {
					order = 12,
					name = "Cooldown Bar Items",
					type = "group",
					args = {
						unlock_cd_bar = {
							order = 0.5,
							name = "Unlock Bar (move)",
							desc = "Show a box you can drag to move the Cooldown Bar. Turn this off when done.",
							type = "toggle",
							width = "full",
							get = function(info)
							return ShamanPower.cdBarMoverShown or false
							end,
							set = function(info, val)
							ShamanPower:SetCooldownBarUnlocked(val)
							end
						},
						cdbar_items_desc = {
							order = 0,
							type = "description",
							name = "Choose which buttons appear on the cooldown bar.\n",
						},
						show_cooldown_bar = {
							order = 1,
							type = "toggle",
							name = "Enable Cooldown Bar",
							desc = "Show the Cooldown Bar for shields, Reincarnation, Nature's Swiftness and other spells.",
							width = "full",
							get = function(info)
								return ShamanPower.opt.showCooldownBar
							end,
							set = function(info, val)
								ShamanPower.opt.showCooldownBar = val
								ShamanPower:UpdateCooldownBar()
							end
						},
						cdbar_spacer1 = {
							order = 1.5,
							type = "description",
							name = " ",
							hidden = function() return not ShamanPower.opt.showCooldownBar end,
						},
						cdbar_show_shields = {
							order = 2,
							type = "toggle",
							name = "Shields (Lightning/Water Shield)",
							desc = "Show Lightning/Water Shield button on cooldown bar",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar end,
							get = function(info)
								return ShamanPower.opt.cdbarShowShields ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowShields = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						-- the shield button's right-click casts the other shield and keeps it on the button, in
						-- fights too (ApplyShieldButtonClicks); its own "Shield Button" band, under the list
						cdbar_shield_right_click_other = {
							order = 2.2,
							type = "toggle",
							name = function()
								return ((ShamanPower.ClicksSwapped and ShamanPower:ClicksSwapped()) and "Left" or "Right")
									.. "-Click Casts Your Other Shield"
							end,
							desc = WithNotes(function()
									local click = (ShamanPower.ClicksSwapped and ShamanPower:ClicksSwapped()) and "Left-click" or "Right-click"
									return click .. " the shield button to cast your other shield: Water Shield while the button is on"
										.. " Lightning Shield, Lightning Shield while it's on Water Shield. That shield then stays on the"
										.. " button, so your next click or key casts it again. Works in fights. If the cast doesn't"
										.. " go off (for example during the global cooldown), the button still switches to the other shield."
								end,
								function() return ShamanPower.ClicksSwapped and ShamanPower:ClicksSwapped() end,
									"Swap Left and Right Click is on, so this is the left-click. The right-click and your key cast the shield on the button.",
								function() return ShamanPower.FlyoutOpensOnRightClick and ShamanPower:FlyoutOpensOnRightClick() end,
									"\"Flyout Requires Right-Click\" is on and takes the right-click first, so this does nothing right now.",
								function() return ShamanPower.KnownShieldCount and ShamanPower:KnownShieldCount() < 2 end,
									"You know only one of the two shields right now, so there is nothing to switch to yet.",
								-- (3.0.9.26) Cooldown Bar > Clicks
								function() return ShamanPower.ShieldRemoveClickActive and ShamanPower:ShieldRemoveClickActive() end,
									"\"Right-Click Removes Your Shield\" (Cooldown Bar > Clicks) is on and takes the right-click first, so this does nothing right now."),
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar or ShamanPower.opt.cdbarShowShields == false end,
							disabled = function() return not isShaman end,
							get = function(info)
								return ShamanPower.opt.cdbarShieldRightClickOther == true
							end,
							set = function(info, val)
								if InCombatLockdown() then
									print("|cff0070ddShamanPower:|r the shield button's clicks cannot change in combat - try again after the fight.")
									return
								end
								ShamanPower.opt.cdbarShieldRightClickOther = val or nil
								ShamanPower:ApplyShieldButtonClicks()
							end
						},
						cdbar_show_recall = {
							order = 3,
							type = "toggle",
							name = function() return (GetSpellInfo(36936) or "Totemic Call") .. " (Recall Totems)" end,
							desc = function() return "Show " .. (GetSpellInfo(36936) or "Totemic Call") .. " button" end,
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar and not ShamanPower.opt.totemicCallOnTotemBar) or not ShamanPower:CooldownTypeExists(2) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowRecall ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowRecall = val
								if not InCombatLockdown() then
									ShamanPower:RecreateCooldownBar()
									ShamanPower:UpdateMiniTotemBar()
								end
							end
						},
						cdbar_recall_on_totembar = {
							order = 3.5,
							type = "toggle",
							name = "    |cff888888-> Show on Totem Bar instead|r",
							desc = "Move Totemic Call button to the totem bar instead of cooldown bar",
							width = "full",
							hidden = function()
								-- shown with the cooldown bar off too: the totem bar's Totemic Call button does not care about it,
								-- and these are the only switches that remove it
								return ShamanPower.opt.cdbarShowRecall == false
							end,
							get = function(info)
								return ShamanPower.opt.totemicCallOnTotemBar
							end,
							set = function(info, val)
								ShamanPower.opt.totemicCallOnTotemBar = val
								if not InCombatLockdown() then
									ShamanPower:RecreateCooldownBar()
									ShamanPower:UpdateMiniTotemBar()
								end
							end
						},
						cdbar_show_reincarnation = {
							order = 4,
							type = "toggle",
							name = SPCompat.SpellLabel(20608, "Reincarnation") .. " (Ankh)",
							desc = "Show Reincarnation cooldown on cooldown bar",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(3) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowReincarnation ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowReincarnation = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_ns = {
							order = 5,
							type = "toggle",
							name = SPCompat.SpellLabel(16188, "Nature's Swiftness"),
							desc = "Show Nature's Swiftness cooldown on cooldown bar",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(4) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowNS ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowNS = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_manatide = {
							order = 6,
							type = "toggle",
							name = SPCompat.SpellLabel(16190, "Mana Tide Totem"),
							desc = "Show Mana Tide Totem cooldown on cooldown bar",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(5) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowManaTide ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowManaTide = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_shamanistic_rage = {
							order = 7,
							type = "toggle",
							name = SPCompat.SpellLabel(30823, "Shamanistic Rage"),
							desc = "Show Shamanistic Rage cooldown on cooldown bar (Enhancement talent)",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(8) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowShamanisticRage ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowShamanisticRage = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_bloodlust = {
							order = 8,
							type = "toggle",
							name = SPCompat.SpellLabel(2825, "Bloodlust") .. " / " .. SPCompat.SpellLabel(32182, "Heroism"),
							desc = "Show Bloodlust/Heroism cooldown on cooldown bar",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(6) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowBloodlust ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowBloodlust = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_imbues = {
							order = 9,
							type = "toggle",
							name = "Weapon Imbues",
							desc = "Show Weapon Imbue button on cooldown bar",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar end,
							get = function(info)
								return ShamanPower.opt.cdbarShowImbues ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowImbues = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_elemental_mastery = {
							order = 10,
							type = "toggle",
							name = SPCompat.SpellLabel(16166, "Elemental Mastery"),
							desc = "Show " .. SPCompat.SpellLabel(16166, "Elemental Mastery") .. " cooldown on cooldown bar (Elemental talent)",
							width = "full",
							hidden = function() return (not ShamanPower.opt.showCooldownBar) or not ShamanPower:CooldownTypeExists(9) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowElementalMastery ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowElementalMastery = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						-- WoW: Forever cooldowns; hidden on clients whose data lacks the spell
						cdbar_show_rage_of_the_farseer = {
							order = 10.1,
							type = "toggle",
							name = SPCompat.SpellLabel(425336, "Rage of the Farseer"),
							desc = "Show the Rage of the Farseer cooldown on the cooldown bar (Enhancement capstone talent, WoW: Forever)",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar or not SPCompat.SpellExists(425336) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowRageOfTheFarseer ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowRageOfTheFarseer = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						cdbar_show_totemic_projection = {
							order = 10.2,
							type = "toggle",
							name = SPCompat.SpellLabel(437009, "Totemic Call"),
							desc = "Show the " .. SPCompat.SpellLabel(437009, "Totemic Call") .. " cooldown on the cooldown bar (WoW: Forever)",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar or not SPCompat.SpellExists(437009) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowTotemicProjection ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowTotemicProjection = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						-- (3.0.9.21) off until turned on (cdbarShowRiptide = false in the defaults)
						cdbar_show_riptide = {
							order = 10.3,
							type = "toggle",
							name = SPCompat.SpellLabel(408521, "Riptide"),
							desc = "Show the Riptide cooldown on the cooldown bar (Restoration, WoW: Forever)",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar or not SPCompat.SpellExists(408521) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowRiptide ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowRiptide = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
						-- (3.0.9.24, a CurseForge ask) off until turned on (cdbarShowGrounding = false in the defaults)
						cdbar_show_grounding = {
							order = 10.4,
							type = "toggle",
							name = SPCompat.SpellLabel(8177, "Grounding Totem"),
							desc = "Show the Grounding Totem cooldown on the cooldown bar",
							width = "full",
							hidden = function() return not ShamanPower.opt.showCooldownBar or not SPCompat.SpellExists(8177) end,
							get = function(info)
								return ShamanPower.opt.cdbarShowGrounding ~= false
							end,
							set = function(info, val)
								ShamanPower.opt.cdbarShowGrounding = val
								ShamanPower:RecreateCooldownBar()   -- waits for the end of combat by itself
							end
						},
					}
				},
				cdbar_order_section = {
					order = 13,
					name = "Cooldown Bar Order",
					type = "group",
					hidden = function(info)
						return not ShamanPower.opt.showCooldownBar
					end,
					args = {
						cdbar_order_desc = {
							order = 0,
							type = "description",
							name = "Choose the Cooldown Bar's button order. Only spells available in this version of the game are listed. Hidden and unlearned spells keep their place for when you use them.",
						},
					}
				},
				popout_section = {
					order = 20,
					name = "Pop-Out Trackers",
					type = "group",
					args = {
						popout_desc = {
							order = 0,
							type = "description",
							name = "Middle-click a totem or cooldown button to make it a separate tracker. Use its cog wheel to change its size, opacity and background. Middle-click again or use the cog menu to return it to the bar. ALT+drag to move it with the background hidden.",
						},
						popout_return_all = {
							order = 1,
							type = "execute",
							name = "Return All to Bars",
							desc = "Return all popped-out trackers back to their original bars",
							width = 1.2,
							func = function()
								if InCombatLockdown() then
									print("|cff0070ddShamanPower:|r Cannot modify pop-outs during combat")
									return
								end
								ShamanPower:ReturnAllPopOutsToBar()
							end,
						},
						popout_hide_all_frames = {
							order = 2,
							type = "toggle",
							name = "Hide Backgrounds on Current Trackers",
							desc = WithNotes("Hide the background and border of all Pop-Out Trackers, leaving only icons. ALT+drag still moves them.",
								true, "Applies to your current Pop-Out Trackers. Trackers added later keep their backgrounds until you use this again."),
							width = 1.2,
							get = function(info)
								return ShamanPower.opt.poppedOutHideAllFrames or false
							end,
							set = function(info, val)
								ShamanPower.opt.poppedOutHideAllFrames = val
								-- Apply to all existing pop-outs
								for key, frame in pairs(ShamanPower.poppedOutFrames) do
									ShamanPower.opt.poppedOutSettings = ShamanPower.opt.poppedOutSettings or {}
									ShamanPower.opt.poppedOutSettings[key] = ShamanPower.opt.poppedOutSettings[key] or {}
									-- never toggled = frame shown (nil counts as false)
									local wasHidden = ShamanPower.opt.poppedOutSettings[key].hideFrame and true or false
									if (val and true or false) ~= wasHidden then
										ShamanPower:TogglePopOutFrame(key)
									end
								end
							end,
						},
					}
				},
				totemflyouts_section = {
					order = 9.5,
					name = "Totem Flyouts",
					type = "group",
					args = {
						flyouts_off_note = {
							order = 0.05,
							type = "description",
							name = "|cffffa040Totem flyouts are turned off (Settings > Bars > Totem Bar > Bar),"
								.. " so this list has no effect until you turn them on.|r",
							hidden = function() return not (not ShamanPower.opt.showTotemFlyouts) end,
						},
						flyouts_desc = {
							order = 0,
							type = "description",
							name = "Choose which totems appear in the flyout menus. Disable totems you never use to keep your flyouts cleaner.\n",
						},
						-- Earth Totems
						earth_header = {
							order = 1,
							type = "header",
							name = "|cff8B4513Earth Totems|r",
						},
						earth_strength = {
							order = 1.1,
							type = "toggle",
							name = SPCompat.SpellLabel(8075, "Strength of Earth"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_1 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[1]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_1 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						earth_stoneskin = {
							order = 1.2,
							type = "toggle",
							name = SPCompat.SpellLabel(8071, "Stoneskin"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_2 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[2]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_2 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						earth_tremor = {
							order = 1.3,
							type = "toggle",
							name = SPCompat.SpellLabel(8143, "Tremor"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_3 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[3]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_3 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						earth_earthbind = {
							order = 1.4,
							type = "toggle",
							name = SPCompat.SpellLabel(2484, "Earthbind"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_4 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[4]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_4 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						earth_stoneclaw = {
							order = 1.5,
							type = "toggle",
							name = SPCompat.SpellLabel(5730, "Stoneclaw"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_5 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[5]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_5 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						earth_elemental = {
							order = 1.6,
							type = "toggle",
							name = SPCompat.SpellLabel(2062, "Earth Elemental"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.earth_6 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.EarthTotems[6]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.earth_6 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						-- Fire Totems
						fire_header = {
							order = 2,
							type = "header",
							name = "|cffFF4500Fire Totems|r",
						},
						fire_wrath = {
							order = 2.1,
							type = "toggle",
							name = SPCompat.SpellLabel(30706, "Totem of Wrath"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_1 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[1]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_1 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_searing = {
							order = 2.2,
							type = "toggle",
							name = SPCompat.SpellLabel(3599, "Searing"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_2 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[2]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_2 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_magma = {
							order = 2.3,
							type = "toggle",
							name = SPCompat.SpellLabel(8190, "Magma"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_3 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[3]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_3 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_nova = {
							order = 2.4,
							type = "toggle",
							name = SPCompat.SpellLabel(1535, "Fire Nova"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_4 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[4]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_4 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_flametongue = {
							order = 2.5,
							type = "toggle",
							name = SPCompat.SpellLabel(8227, "Flametongue"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_5 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[5]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_5 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_frostres = {
							order = 2.6,
							type = "toggle",
							name = SPCompat.SpellLabel(8181, "Frost Resistance"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_6 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[6]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_6 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						fire_elemental = {
							order = 2.7,
							type = "toggle",
							name = SPCompat.SpellLabel(2894, "Fire Elemental"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.fire_7 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.FireTotems[7]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.fire_7 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						-- Water Totems
						water_header = {
							order = 3,
							type = "header",
							name = "|cff00CED1Water Totems|r",
						},
						water_manaspring = {
							order = 3.1,
							type = "toggle",
							name = SPCompat.SpellLabel(5675, "Mana Spring"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_1 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[1]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_1 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						water_healingstream = {
							order = 3.2,
							type = "toggle",
							name = SPCompat.SpellLabel(5394, "Healing Stream"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_2 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[2]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_2 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						water_manatide = {
							order = 3.3,
							type = "toggle",
							name = SPCompat.SpellLabel(16190, "Mana Tide"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_3 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[3]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_3 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						water_poison = {
							order = 3.4,
							type = "toggle",
							name = SPCompat.SpellLabel(8166, "Poison Cleansing"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_4 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[4]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_4 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						water_disease = {
							order = 3.5,
							type = "toggle",
							name = SPCompat.SpellLabel(8170, "Disease Cleansing"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_5 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[5]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_5 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						water_fireres = {
							order = 3.6,
							type = "toggle",
							name = SPCompat.SpellLabel(8184, "Fire Resistance"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.water_6 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.WaterTotems[6]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.water_6 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						-- Air Totems
						air_header = {
							order = 4,
							type = "header",
							name = "|cff87CEEBAir Totems|r",
						},
						air_windfury = {
							order = 4.1,
							type = "toggle",
							name = SPCompat.SpellLabel(8512, "Windfury"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_1 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[1]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_1 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_graceofair = {
							order = 4.2,
							type = "toggle",
							name = SPCompat.SpellLabel(8835, "Grace of Air"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_2 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[2]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_2 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_wrathofair = {
							order = 4.3,
							type = "toggle",
							name = SPCompat.SpellLabel(3738, "Wrath of Air"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_3 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[3]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_3 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_tranquil = {
							order = 4.4,
							type = "toggle",
							name = SPCompat.SpellLabel(25908, "Tranquil Air"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_4 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[4]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_4 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_grounding = {
							order = 4.5,
							type = "toggle",
							name = SPCompat.SpellLabel(8177, "Grounding"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_5 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[5]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_5 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_natureres = {
							order = 4.6,
							type = "toggle",
							name = SPCompat.SpellLabel(10595, "Nature Resistance"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_6 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[6]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_6 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_windwall = {
							order = 4.7,
							type = "toggle",
							name = SPCompat.SpellLabel(15107, "Windwall"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_7 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[7]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_7 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
						air_sentry = {
							order = 4.8,
							type = "toggle",
							name = SPCompat.SpellLabel(6495, "Sentry"),
							width = 0.9,
							get = function() return ShamanPower.opt.flyoutTotems == nil or ShamanPower.opt.flyoutTotems.air_8 ~= false end,
							hidden = function() return not SPCompat.SpellExists(ShamanPower.AirTotems[8]) end,   -- totem not in this client's data
							set = function(_, val)
								ShamanPower.opt.flyoutTotems = ShamanPower.opt.flyoutTotems or {}
								ShamanPower.opt.flyoutTotems.air_8 = val
								ShamanPower:RecreateTotemFlyouts()
							end,
						},
					}
				},
				totemplates_section = {
					order = 10,
					name = "Totem Plates",
					type = "group",
					args = {
						module_missing_note = {
							order = 0.01,
							type = "description",
							name = "|cffffa040Totem Plates is not loaded. These settings will not work and may not save. Turn on ShamanPower [Totem Plates] in the AddOns list, then type /reload.|r",
							hidden = function() return not (not ShamanPower.TotemPlatesLoaded) end,
						},
						-- why a totem shows only its name: WoW's own nameplate options (only while one is off)
						nameplates_off_note = {
							order = 0.02,
							type = "description",
							width = "full",
							name = function() return TotemPlatesNameplateNote() or "" end,
							hidden = function() return TotemPlatesNameplateNote() == nil end,
						},
						nameplates_turn_on = {
							order = 0.03,
							type = "execute",
							name = "Turn On Friendly Nameplates",
							desc = "Turns on WoW's own friendly player nameplates and the Minions option under them, so your totems have a nameplate for their icon. Only when you click this, and only out of combat. You can turn them off again in WoW's Options > Gameplay > Nameplates.",
							width = "full",
							hidden = function()
								local tp = ShamanPower.opt.totemPlates
								return not (ShamanPower.TotemPlatesLoaded and ShamanPower.TotemPlatesNameplateGap and tp and tp.enabled
									and tp.showFriendly ~= false and ShamanPower:TotemPlatesNameplateGap("friendly"))
							end,
							disabled = function() return InCombatLockdown() end,
							func = function()
								if not ShamanPower:TurnOnFriendlyNameplates() then
									print("|cff0070ddShamanPower|r: |cffE64A4ACan't change WoW's nameplate options during a fight.|r Click it again once the fight is over.")
									return
								end
								ShamanPower:RefreshConfig()   -- the note and this button go once they are on
							end,
						},
						totemplates_desc = {
							order = 0,
							type = "description",
							-- WoW: Forever hides which totem is which inside dungeons and raids
							name = (SPCompat.FOREVER and "Replace totem nameplates with icons to recognize them quickly."
								or "Replace totem nameplates with icons to recognize them quickly in PvP and raids.")
								.. "\n\nTurn on |cff00ff00ShamanPower [Totem Plates]|r in the AddOns list to use this feature.\n",
						},
						totemplates_enabled = {
							order = 1,
							name = "Enable Totem Plates",
							desc = "Replace totem nameplates with clean icons",
							type = "toggle",
							width = "full",
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.enabled = val
								ShamanPower:ToggleTotemPlates()
							end
						},
						totemplates_show_enemy = {
							order = 2,
							name = "Show Enemy Totems",
							desc = SPCompat.FOREVER
								and "Replace enemy totem nameplates with icons. |cffffa040Inside dungeons and raids the game hides which totem is which, so no icons show there.|r"
								or "Replace enemy totem nameplates with icons",
							type = "toggle",
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showEnemy ~= false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showEnemy = val
							end
						},
						totemplates_show_friendly = {
							order = 3,
							name = "Show Friendly Totems",
							desc = SPCompat.FOREVER
								and "Replace friendly totem nameplates with icons. Needs WoW's friendly nameplates turned on (Shift+V). |cffffa040Inside dungeons and raids the game hides which totem is which, so no totem icons show there, enemy or friendly.|r"
								or "Replace friendly totem nameplates with icons. Needs WoW's friendly nameplates turned on (Shift+V). |cffffa040Friendly totem icons do not work inside dungeons and raids. Enemy totem icons work everywhere.|r",
							type = "toggle",
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showFriendly ~= false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showFriendly = val
							end
						},
						-- (3.0.9.22, Lixins on Discord 11-27; WoW: Forever) WoW's own pet and guardian nameplates off, totems'
						-- on (ShamanPower_TotemPlates.lua SetTotemPlatesOnlyTotems): read from WoW, never saved in a profile
						totemplates_only_totems = {
							order = 3.1,
							name = "Hide Minion Nameplates",   -- (the owner 12-05: "since thats what wow calls it")
							desc = "WoW: Forever counts totems as minions, so WoW's Minions nameplate option that friendly totem plates need also shows other players' pets and guardians. This turns WoW's own nameplates for pets and guardians off and keeps totems' on. It's WoW's option, so it stays until you turn this off. Only out of combat.",
							type = "toggle",
							width = "full",
							hidden = function()
								return not (SPCompat.FOREVER and ShamanPower.TotemPlatesOnlyTotemsAvailable and ShamanPower:TotemPlatesOnlyTotemsAvailable())
							end,
							disabled = function() return InCombatLockdown() end,
							get = function() return ShamanPower:TotemPlatesOnlyTotems() end,
							set = function(_, val)
								if not ShamanPower:SetTotemPlatesOnlyTotems(val) then
									print("|cff0070ddShamanPower|r: |cffE64A4ACan't change WoW's nameplate options during a fight.|r Click it again once the fight is over.")
								end
							end
						},
						-- 3.0.9.1 (A54): the Totems row (ShamanPower_Config TrackerIcons.lua draws it), Look and Where
						totemplates_totems_header = { order = 3.4, type = "header", name = "Totems" },
						totemplates_totems_desc = { order = 3.41, type = "description", width = "full",
							name = "Every totem that can have a plate. Click one to show or hide its plate. Right-click it to mark it Important: its plate glows so it stands out in a fight." },
						plateIcons = { order = 3.42, type = "description", width = "full", name = " ",
							desc = "Totems: click a totem to show or hide its plate; right-click it for Mark as Important, Glow Style (Use Glow Shape, Square, Round, Proc Glow),"
								.. " Glow Color, Size, Copy Important To, All Totems, Reset This Totem." },
						totemplates_look_header = { order = 3.5, type = "header", name = "Look" },
						totemplates_icon_position = { order = 3.51, type = "select", name = "Icon Position", width = 1.0,
							desc = "Where the icon sits on the totem's nameplate: above the totem (as before), or to its left or right.",
							values = { above = "Above the Totem", left = "Left of It", right = "Right of It" }, sorting = { "above", "left", "right" },
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.iconPosition or "above" end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v == "above" then ShamanPower.opt.totemPlates.iconPosition = nil else ShamanPower.opt.totemPlates.iconPosition = v end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_border_size = { order = 3.52, type = "range", name = "Border Size", min = 0, max = 6, step = 1, width = 1.0,
							desc = "How thick the icon's border is. 0 is no border. Its color follows the theme's enemy and friendly colors.",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() local v = ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.borderSize; if v == nil then return 2 end return v end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v == 2 then ShamanPower.opt.totemPlates.borderSize = nil else ShamanPower.opt.totemPlates.borderSize = v end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_offset_x = { order = 3.53, type = "range", name = "Horizontal Offset", min = -60, max = 60, step = 1, width = 1.0,
							desc = "Nudge the icon left or right from where Icon Position puts it.",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.offsetX or 0 end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v == 0 then ShamanPower.opt.totemPlates.offsetX = nil else ShamanPower.opt.totemPlates.offsetX = v end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_offset_y = { order = 3.54, type = "range", name = "Vertical Offset", min = -60, max = 60, step = 1, width = 1.0,
							desc = "Nudge the icon up or down from where Icon Position puts it.",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.offsetY or 0 end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v == 0 then ShamanPower.opt.totemPlates.offsetY = nil else ShamanPower.opt.totemPlates.offsetY = v end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_where_header = { order = 3.6, type = "header", name = "Where" },
						totemplates_only_pvp = { order = 3.61, type = "toggle", name = "Only in Arenas and Battlegrounds", width = 1.0,
							desc = "Totem Plates only where enemy totems matter most: arenas and battlegrounds. Off: everywhere.",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.onlyPvP == true end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v then ShamanPower.opt.totemPlates.onlyPvP = true else ShamanPower.opt.totemPlates.onlyPvP = nil end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_hide_raid = { order = 3.62, type = "toggle", name = "Hide in Raids", width = 1.0,
							desc = "No totem plates while you are in a raid group: forty friendly totems are noise there.",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.hideInRaid == false) end,
							set = function(_, v)
								ShamanPower:EnsureProfileTable("totemPlates")
								if v then ShamanPower.opt.totemPlates.hideInRaid = nil else ShamanPower.opt.totemPlates.hideInRaid = false end
								if ShamanPower.RefreshTotemPlatesLook then ShamanPower:RefreshTotemPlatesLook() end
							end },
						totemplates_size = {
							order = 4,
							name = "Icon Size",
							desc = "Size of the totem plate icons",
							type = "range",
							min = 20, max = 80, step = 2,
							width = 1.5,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.iconSize or 40
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.iconSize = val
								ShamanPower:UpdateTotemPlatesSize()
							end
						},
						totemplates_alpha = {
							order = 5,
							name = "Opacity",
							desc = "Opacity of the totem plate icons",
							type = "range",
							min = 0.3, max = 1.0, step = 0.1,
							isPercent = true,
							width = 1.5,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.alpha or 0.9
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.alpha = val
							end
						},
						totemplates_show_name = {
							order = 6,
							name = "Show Totem Name",
							desc = "Display the totem name below the icon",
							type = "toggle",
							width = "full",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showName or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showName = val
							end
						},
						totemplates_pulse_header = {
							order = 7,
							type = "header",
							name = "Pulse Timer",
							hidden = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
						},
						totemplates_pulse_enabled = {
							order = 8,
							name = "Show Pulse Timer",
							desc = "Show time until the next pulse for totems such as Tremor and Healing Stream.",
							type = "toggle",
							width = "full",
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showPulseTimer ~= false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showPulseTimer = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
						totemplates_pulse_text = {
							order = 9,
							name = "Countdown Text",
							desc = "Display the time until next pulse as text on the icon",
							type = "toggle",
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled and ShamanPower.opt.totemPlates.showPulseTimer) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showPulseText ~= false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showPulseText = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
						totemplates_pulse_bar = {
							order = 10,
							name = "Pulse Bar",
							desc = "Display a progress bar showing time until next pulse",
							type = "toggle",
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled and ShamanPower.opt.totemPlates.showPulseTimer) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showPulseBar ~= false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showPulseBar = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
						totemplates_pulse_cooldown = {
							order = 11,
							name = "Pulse Countdown Sweep",
							desc = "Display a cooldown swipe animation on the icon",
							type = "toggle",
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled and ShamanPower.opt.totemPlates.showPulseTimer) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.showPulseCooldown or false
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.showPulseCooldown = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
						totemplates_pulse_text_size = {
							order = 12,
							name = "Text Size",
							desc = "Font size for the pulse countdown text",
							type = "range",
							min = 8, max = 24, step = 1,
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled and ShamanPower.opt.totemPlates.showPulseTimer and ShamanPower.opt.totemPlates.showPulseText) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.pulseTextSize or 14
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.pulseTextSize = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
						totemplates_pulse_bar_height = {
							order = 13,
							name = "Bar Height",
							desc = "Height of the pulse progress bar",
							type = "range",
							min = 2, max = 12, step = 1,
							width = 1.0,
							disabled = function() return not (ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.enabled and ShamanPower.opt.totemPlates.showPulseTimer and ShamanPower.opt.totemPlates.showPulseBar) end,
							get = function(info)
								return ShamanPower.opt.totemPlates and ShamanPower.opt.totemPlates.pulseBarHeight or 4
							end,
							set = function(info, val)
								ShamanPower:EnsureProfileTable("totemPlates")
								ShamanPower.opt.totemPlates.pulseBarHeight = val
								ShamanPower:UpdateTotemPlatesPulseSettings()
							end
						},
					}
				},
				loadoutbar_section = {
					order = 11,
					name = "Loadout Bar",
					type = "group",
					disabled = function(info)
						return not isShaman
					end,
					args = {
						townNote = { order = 0.015, type = "description", width = "full",
							name = function() return "|cff3FA9F5Out of the way|r " .. (ShamanPower.opt.townWhere == "anywhere" and "outside a fight" or "in a city or inn") .. " (Appearance > Visibility > Out Of The Way)." end,
							hidden = function() return not (ShamanPower.TownCovers and ShamanPower:TownCovers("lb")) end },
						loadoutbar_desc = {
							order = 0,
							type = "description",
							name = "Customize the appearance of the on-screen totem loadout bar.\n",
						},
						loadoutbar_scale = {
							order = 1,
							name = "Scale",
							desc = "Adjust the size of the loadout bar",
							type = "range",
							isPercent = true,
							width = 1.5,
							min = 0.5,
							max = 2.0,
							step = 0.05,
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarScale or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarScale = val
								ShamanPower:UpdateLoadoutBar()
							end,
						},
						loadoutbar_opacity = {
							order = 2,
							name = "Opacity",
							desc = "Adjust the opacity/transparency of the loadout bar",
							type = "range",
							width = 1.5,
							min = 0.1,
							max = 1.0,
							step = 0.05,
							isPercent = true,
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarOpacity or 1.0
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarOpacity = val
								ShamanPower:UpdateLoadoutBar()
							end,
						},
						loadoutbar_locked = {
							order = 3,
							name = "Lock ALT+Drag",
							desc = "Stop ALT+drag from moving the loadout button. The Move button above still works.",
							type = "toggle",
							width = "full",
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarLocked
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarLocked = val
							end,
						},
						loadoutbar_hidenames = {
							order = 4,
							name = "Hide Loadout Names",
							desc = "Hide the name labels shown next to loadout buttons",
							type = "toggle",
							width = "full",
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarHideNames
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarHideNames = val
								ShamanPower:UpdateLoadoutBar()
							end,
						},
						loadoutbar_showtotems = {
							order = 5,
							name = "Show Totems on Current Loadout",
							desc = "Show the 4 totem icons on the active loadout button instead of the loadout icon, so you can see at a glance which totems are assigned",
							type = "toggle",
							width = "full",
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarShowTotems
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarShowTotems = val
								ShamanPower:UpdateLoadoutBar()
							end,
						},
						loadoutbar_clickcycle = {
							order = 6,
							name = "Click to Switch Loadouts",
							desc = "Left-click the loadout button for your next loadout, right-click for the previous one, as well as picking from the flyout. Out of combat.",
							type = "toggle",
							width = "full",
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarClickCycle == true
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarClickCycle = val and true or nil
								ShamanPower:UpdateLoadoutBar()   -- the flyout comes back with cycling off
							end,
						},
						loadoutbar_noflyout = {
							order = 6.1,
							name = "Hide Loadout Flyout",
							desc = "Hovering the loadout button no longer opens the flyout of your other loadouts: clicking is the only way to switch.",
							type = "toggle",
							width = "full",
							hidden = function() return not ShamanPower.opt.loadoutBarClickCycle end,
							disabled = function()
								return not isShaman or not ShamanPower.opt.showLoadoutBar
							end,
							get = function(info)
								return ShamanPower.opt.loadoutBarNoFlyout == true
							end,
							set = function(info, val)
								ShamanPower.opt.loadoutBarNoFlyout = val and true or nil
								ShamanPower:UpdateLoadoutBar()
							end,
						},
					}
				},
			}
		},
		totems = {
			order = 4,
			name = "Totem Assignments",
			type = "execute",
			guiHidden = true,
			func = function()
				if not (UnitAffectingCombat("player")) then
					ShamanPower:ToggleAssignmentWindow()
				end
			end
		},
		options = {
			order = 5,
			name = "ShamanPower Options",
			type = "execute",
			guiHidden = true,
			func = function()
				if not (UnitAffectingCombat("player")) then
					ShamanPower:OpenConfigWindow()
				end
			end
		}
	}
}

-- Window and cog controls use the same saved fields as their module pages.
-- Keep this UI-only wiring together; no module is required at options load time.
do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	local function Notify()
		local registry = LibStub("AceConfigRegistry-3.0", true)
		if registry then registry:NotifyChange("ShamanPower") end
	end
	local function OpenButton(name, method, loaded)
		return {
			order = 0.5, type = "execute", name = "Open " .. name, width = "full",
			disabled = function() return (loaded and not SP[loaded]) or not SP[method] end,
			func = function() if SP[method] then SP[method](SP) end end,
		}
	end
	SP.options.args.settings.args.settings_show.args.open_assignments =
		OpenButton("Totem Assignments", "ToggleAssignmentWindow")
	SP.options.args.settings.args.settings_show.args.open_assignments.disabled = function() return InCombatLockdown() end
	local range = pages.sprange_section.args
	range.open_window = OpenButton("Totem Range Picker", "ShowSPRangeConfig", "SPRangeLoaded")
	range.show_overlay = {
		order = 0.6, type = "toggle", name = "Enable Totem Range Tracker", width = "full",
		disabled = function() return not SP.SPRangeLoaded end,
		-- on also while it waits for a group (Show the Overlay)
		get = function() return SP.SPRangeOverlayOn ~= nil and SP:SPRangeOverlayOn() end,
		set = function(_, value)
			if not SP.SPRangeLoaded then return end
			if SP:SPRangeOverlayOn() ~= (value == true) then SP:ToggleSPRange() end
		end,
	}
	range.show_when = {
		order = 0.61, type = "select", name = "Show Tracker When", width = 1.5,
		desc = "Where the overlay may be up, whether it opened by itself or you opened it."
			.. " Solo it stays out of the way unless you pick Always; it comes back when you join a group.",
		disabled = function() return not SP.SPRangeLoaded end,
		values = { shaman = "In a group with a shaman", group = "In any group", always = "Always, Including Solo" },
		sorting = { "shaman", "group", "always" },
		get = function() return (SP.opt.rangeTracker and SP.opt.rangeTracker.showWhen) or "shaman" end,
		set = function(_, v)
			SP:EnsureProfileTable("rangeTracker")
			SP.opt.rangeTracker.showWhen = (v ~= "shaman") and v or nil
			if SP.UpdateSPRangeVisibility then SP:UpdateSPRangeVisibility() end
		end,
	}
	-- (3.0.9.20, Vetax) Only In Combat: ShamanPower_SPRange.lua SP:SetSPRangeOverlayShown
	range.combat_only = {
		order = 0.62, type = "toggle", name = "Only In Combat", width = "full",
		desc = "The overlay comes up when a fight starts and goes away when it ends. Show Tracker When still decides"
			.. " where it may come up. Out of a fight it keeps watching your totems, so it starts each fight showing what it saw before the pull.",
		disabled = function() return not SP.SPRangeLoaded end,
		get = function() return (SP.opt.rangeTracker and SP.opt.rangeTracker.combatOnly == true) or false end,
		set = function(_, v)
			SP:EnsureProfileTable("rangeTracker")
			SP.opt.rangeTracker.combatOnly = v and true or nil
			if SP.UpdateSPRangeVisibility then SP:UpdateSPRangeVisibility() end
		end,
	}
	-- Totems to Track (A18, 3.0.8): one row of totems (ShamanPower_Config TrackerIcons.lua draws it),
	-- clicks only: a click tracks a totem or stops tracking it (ShamanPower_RangeTracker.tracked,
	-- as the old switches wrote it). The text below is what "Search all settings" finds in it.
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	range.rangeIcons = {
		order = 6, type = "description", width = "full", name = " ",
		desc = "Totems to Track: Strength of Earth, Stoneskin, Totem of Wrath, Flametongue Totem, Frost Resistance,"
			.. " Mana Spring, Healing Stream, Fire Resistance, Mana Tide Totem, Windfury Totem, Grace of Air, Wrath of Air,"
			.. " Tranquil Air, Grounding, Nature Resistance, Windwall. Click a totem to track it or stop tracking it: it comes onto the"
			.. " overlay, or leaves it.",
		hidden = function() return not SP.SPRangeLoaded end,
	}
	SP.OptionCustomRow[range.rangeIcons] = "rangeIcons"
	pages.partybuff_section.args.open_coverage = {
		order = 0.5, type = "execute", name = "Open Totem Coverage Settings", width = "full",
		hidden = function() return not (SP.CoverageAvailable and SP:CoverageAvailable()) end,
		func = function() SP:OpenFrameSettings("coverage", SP.coverageFrame) end,
	}
	local es = pages.estrack_section.args
	es.open_window = OpenButton("Earth Shield Tracker", "ToggleESTracker", "ESTrackerLoaded")
	es.open_window.hidden = function() return SP.ESTrackerUnavailable == true end
	es.open_window.func = function()
		if not SP.ESTrackerUnavailable and SP.ESTrackerLoaded then SP:ToggleESTracker(); Notify() end
	end
	local reactive = pages.reactivetotems_section.args
	-- Hidden: this switch does nothing (the alerts cannot cast totems, on or off) and it
	-- was on to start. Its saved value (clickToCast) stays, as every saved setting does.
	reactive.click_to_cast = {
		order = 1.55, type = "toggle", name = "Click to Cast Totem (old setting)", width = "full",
		desc = "Keeps the old Click to Cast Totem setting in sync with the separate window. "
			.. "Turning this on does not make the alerts cast totems.",
		hidden = function() return true end,
		disabled = function() return not SP.ReactiveTotemsLoaded end,
		get = function() return ShamanPower_ReactiveTotems and ShamanPower_ReactiveTotems.clickToCast ~= false end,
		set = function(_, value)
			if not ShamanPower_ReactiveTotems then return end
			ShamanPower_ReactiveTotems.clickToCast = value
			if SP.UpdateReactiveTotemAppearance then SP:UpdateReactiveTotemAppearance() end
		end,
	}

	-- Assignment selectors are UI state only. No new SavedVariables or protocol.
	local selectedShaman = ""
	local function RaidDB()
		if not SP.RaidCooldownsLoaded or not SP.InitRaidCooldowns then return nil end
		SP:InitRaidCooldowns()
		return ShamanPower_RaidCooldowns
	end
	local function RaidLocked()
		return not (SP.RaidCooldownsLoaded and SP.CanAssignRaidCooldowns and SP:CanAssignRaidCooldowns())
	end
	local function NameValues(method)
		local values = { [""] = "None" }
		if SP.RaidCooldownsLoaded and SP[method] then
			for _, name in ipairs(SP[method](SP)) do values[name] = name end
		end
		return values
	end
	local function AssignmentChanged()
		SP:SendRaidCooldownSync()
		SP:UpdateRaidCooldownPanel()
	end
	local function HasBloodlust() return not (SPCompat and SPCompat.HasBloodlust) or SPCompat.HasBloodlust() end
	local function HasDrums() return not (SPCompat and SPCompat.HasDrums) or SPCompat.HasDrums() end
	-- TBC Anniversary (A18, 3.0.8): Bloodlust / Heroism, Mana Tide Totem and Drums of Battle are one
	-- row of icons (ShamanPower_Config TrackerIcons.lua); who casts each one and who may call for it
	-- are in its menu (the same saved assignments, sent to the raid the same way). WoW: Forever has
	-- only Mana Tide: its two rows below stay as they were.
	local function RaidIcons() return HasBloodlust() or HasDrums() end
	local raid = pages.raid_cd_section.args
	raid.open_window = OpenButton("Raid Cooldown Assignments", "ToggleRaidCooldownPanel", "RaidCooldownsLoaded")
	raid.assignment_header = { order = 7, type = "header", name = "Cooldown Assignments" }
	raid.raidIcons = {
		order = 7.05, type = "description", width = "full", name = " ",
		desc = "Cooldown Assignments: Bloodlust, Heroism, Mana Tide Totem, Drums of Battle. Click a cooldown to choose who"
			.. " casts it and who may call for it. Bloodlust Primary, Bloodlust Backup 1, Bloodlust Backup 2, Bloodlust Caller,"
			.. " Heroism Primary, Heroism Backup 1, Heroism Backup 2, Heroism Caller, Primary, Backup 1, Backup 2, Caller,"
			.. " Mana Tide Shaman, Selected Shaman's Mana Tide Caller, Mana Tide Caller, Drums Caller, Drums Group, Selected"
			.. " Group's Drummer, Group Drummer, Party Drummer, Clear Its Assignments.",
		hidden = function() return not RaidIcons() end,
	}
	SP.OptionCustomRow[raid.raidIcons] = "raidIcons"
	local function ManaTideValues()
		local values = { [""] = "Select a shaman" }
		if SP.RaidCooldownsLoaded and SP.GetManaTideShamans then
			for _, info in ipairs(SP:GetManaTideShamans()) do
				values[info.name] = info.name .. " (Group " .. info.group .. ")"
			end
		end
		return values
	end
	local function SelectedManaTide()
		if selectedShaman ~= "" and ManaTideValues()[selectedShaman] then return selectedShaman end
		return ""
	end
	raid.manatide_shaman = {
		order = 8, type = "select", name = "Mana Tide Shaman", width = 1.5,
		hidden = RaidIcons,
		disabled = function() return not SP.RaidCooldownsLoaded end,
		values = ManaTideValues, get = SelectedManaTide,
		set = function(_, value) selectedShaman = value end,
	}
	raid.manatide_caller = {
		order = 8.1, type = "select", name = "Mana Tide Caller for This Shaman", width = 1.5,
		hidden = RaidIcons,
		disabled = function() return RaidLocked() or SelectedManaTide() == "" end,
		values = function() return NameValues("GetRaidMembers") end,
		get = function()
			local db = RaidDB()
			local assignment = db and db.manatide[SelectedManaTide()]
			return assignment and assignment.caller or ""
		end,
		set = function(_, value)
			local name = SelectedManaTide()
			if RaidLocked() or name == "" then return end
			local mt = RaidDB().manatide
			mt[name] = mt[name] or {}
			mt[name].caller = value ~= "" and value or nil
			AssignmentChanged()
		end,
	}

	local tremor = pages.tremorreminder_section.args
	tremor.tremor_manage_mobs.order = 0.5
	tremor.tremor_manage_mobs.name = "Open Fear-Caster Mob List"
	tremor.tremor_manage_mobs.disabled = function() return not SP.TremorReminderLoaded end
	local selectedMob = ""
	local function FearDB()
		if not SP.TremorReminderLoaded or not ShamanPowerTremorReminderDB then return nil end
		ShamanPowerTremorReminderDB.fearCasters = ShamanPowerTremorReminderDB.fearCasters or {}
		return ShamanPowerTremorReminderDB
	end
	local function FearDefaults() return SP.GetDefaultFearCasters and SP:GetDefaultFearCasters() or {} end
	local function FearChanged()
		if SP.RefreshMobList then SP:RefreshMobList() end
	end
	local function AddFearName(name)
		if issecretvalue and issecretvalue(name) then return end
		local db = FearDB()
		if not db or type(name) ~= "string" then return end
		name = strtrim(name)
		if name == "" then return end
		db.fearCasters[name] = true
		FearChanged()
	end
	local function FearValues()
		local values = { [""] = "Select a mob" }
		local db = FearDB()
		if not db then return values end
		local defaults = FearDefaults()
		if db.useDefaultList ~= false then
			for name in pairs(defaults) do if db.fearCasters[name] ~= false then values[name] = name end end
		end
		for name, enabled in pairs(db.fearCasters) do
			if enabled and not defaults[name] then values[name] = name end
		end
		return values
	end
	tremor.fear_add_name = {
		order = 5, type = "input", name = "Add a Mob by Name", width = "full",
		desc = "Enter the exact mob name and press Enter to add it to the fear-caster list.",
		disabled = function() return not SP.TremorReminderLoaded end,
		get = function() return "" end, set = function(_, value) AddFearName(value) end,
	}
	tremor.fear_add_target = {
		order = 5.1, type = "execute", name = "Add Current Target", width = 1.5,
		disabled = function() return not SP.TremorReminderLoaded end,
		func = function()
			local name, blocked
			if SP.TremorReminderTargetName then name, blocked = SP:TremorReminderTargetName() end
			local hostile = UnitCanAttack("player", "target")
			if blocked or (issecretvalue and (issecretvalue(name) or issecretvalue(hostile))) then
				SP:Print("Cannot add this target now. Type its name in the list out of combat.")
			elseif name and hostile then AddFearName(name); Notify()
			else SP:Print("Target an enemy first.") end
		end,
	}
	tremor.fear_remove_select = {
		order = 5.2, type = "select", name = "Enemy to Remove", width = 1.5,
		disabled = function() return not SP.TremorReminderLoaded end,
		values = FearValues,
		get = function() return FearValues()[selectedMob] and selectedMob or "" end,
		set = function(_, value) selectedMob = value end,
	}
	tremor.fear_remove = {
		order = 5.3, type = "execute", name = "Remove Selected Mob", width = 1.5,
		disabled = function() return not SP.TremorReminderLoaded or selectedMob == "" or not FearValues()[selectedMob] end,
		func = function()
			local db = FearDB()
			if not db or selectedMob == "" or not FearValues()[selectedMob] then return end
			if FearDefaults()[selectedMob] then db.fearCasters[selectedMob] = false
			else db.fearCasters[selectedMob] = nil end
			selectedMob = ""
			FearChanged(); Notify()
		end,
	}
	tremor.fear_restore_defaults = {
		order = 5.4, type = "execute", name = "Restore Removed Built-In Enemies", width = "full",
		desc = "Restore hidden built-in mobs without removing custom additions.",
		disabled = function() return not SP.TremorReminderLoaded end,
		func = function()
			local db = FearDB()
			if not db then return end
			local defaults = FearDefaults()
			for name, enabled in pairs(db.fearCasters) do
				if enabled == false and defaults[name] then db.fearCasters[name] = nil end
			end
			FearChanged(); Notify()
		end,
	}

	-- Popped-Out Trackers (A18, 3.0.8): one icon per tracker you have popped out (ShamanPower_Config
	-- TrackerIcons.lua); a click opens its menu: Scale, Opacity, Hide Background, Flyout Direction,
	-- Open Its Settings Panel, Copy / Paste Settings, Return It to the Bar, Reset This Tracker (the
	-- same saved settings the old pick-one rows changed).
	local popout = pages.popout_section.args
	popout.popoutIcons = {
		order = 0.6, type = "description", width = "full", name = " ",
		desc = "Popped-Out Trackers: every tracker you have popped out (a totem button with its flyout, a single totem,"
			.. " a cooldown bar item, Earth Shield, Drop All). Click a tracker for its settings. Popped-Out Tracker,"
			.. " Selected Tracker Scale, Selected Tracker Opacity, Hide Background, Selected Tracker Flyout Direction,"
			.. " Return Selected Tracker to Bar, Open Pop-Out Settings. Scale, Opacity, Hide Background, Flyout Direction"
			.. " (Top, Bottom, Left, Right), Return to Bar, Copy Settings, Paste Settings, Copy Settings To,"
			.. " All Trackers, Reset Tracker Appearance, Open Tracker Settings.",
	}
	SP.OptionCustomRow[popout.popoutIcons] = "popoutIcons"

	-- Existing page setters also publish changes, so a dialog/cog that is already
	-- open refreshes. Wrapping once at definition time preserves their behaviour.
	local function NotifySetters(args, prefix)
		for key, option in pairs(args) do
			if (not prefix or key:sub(1, #prefix) == prefix) and type(option.set) == "function" then
				local setter = option.set
				option.set = function(...) setter(...); Notify() end
			end
		end
	end
	NotifySetters(range)
	NotifySetters(raid)
	NotifySetters(es)
	NotifySetters(reactive)
	NotifySetters(tremor)
	NotifySetters(popout)
	NotifySetters(pages.partybuff_section.args, "coverage_")
	local resetMobs = tremor.tremor_reset_moblist.func
	tremor.tremor_reset_moblist.func = function(...) resetMobs(...); Notify() end
	local returnPopouts = popout.popout_return_all.func
	popout.popout_return_all.func = function(...) returnPopouts(...); Notify() end
end

-- Native hosts share the custom display options; native layout and actions stay
-- Blizzard-owned. Lifetime widgets never touch Blizzard's spell cooldowns.
do
	local SP = ShamanPower
	local root = SP.options.args
	local pages = root.fluffy.args
	local bar = root.buttons.args.auto_button.args
	local mode = root.settings.args.settings_totemMode.args   -- Mode & Twisting: where the display modes live
	local duration = pages.totembar_duration_section.args
	-- Countdown Colors (3.0.9.1, A49): this bar's switch; the colors on Appearance > Colors & Borders
	duration.totem_timer_colors = { order = 2.95, type = "toggle", width = "full", name = "Color the Time Left",
		desc = "A totem's time left on its button changes color as it runs out: the Buff Timers colors on Appearance > Colors & Borders"
			.. " (the same switch as there).",
		get = function() return SP.opt.totemBarBuffTimerColors == true end,
		set = function(_, v)
			if v then SP.opt.totemBarBuffTimerColors = true else SP.opt.totemBarBuffTimerColors = nil end
			SP:CountdownChanged()
		end }
	duration.totem_countdown_colors = { order = 3.81, type = "toggle", width = "full", name = "Color the Cooldown Numbers",
		desc = "A totem's cooldown number on its button changes color as the cooldown runs: the Cooldown Numbers colors on Appearance"
			.. " > Colors & Borders (the same switch as there; One Color the Whole Time keeps your Cooldown Text Color).",
		disabled = function() return SP.opt.showTotemCooldowns == false or SP.opt.totemCooldownText == false end,
		get = function() return SP.opt.totemBarCountdownColors == true end,
		set = function(_, v)
			if v then SP.opt.totemBarCountdownColors = true else SP.opt.totemBarCountdownColors = nil end
			SP:CountdownChanged()
		end }
	local function NotifyNative()
		if SP.RefreshConfig then SP:RefreshConfig() end
		local registry = LibStub("AceConfigRegistry-3.0", true)
		if registry then registry:NotifyChange("ShamanPower") end
	end
	local function NativeLocked()
		return not HasLoadoutSetControls() or not SP.RefreshBlizzardTotemBar or InCombatLockdown()
	end
	local scaleRefreshQueued = false
	local function RefreshNative()
		if NativeTotemBarSelected() and SP.RefreshBlizzardTotemBar then
			SP:RefreshBlizzardTotemBar()
			NotifyNative()
		end
	end
	mode.use_blizzard_totem_bar = {
		order = 4.85, type = "toggle", name = "Use Blizzard's Totem Bar", width = "full",
		desc = "Use Blizzard's buttons and flyouts with ShamanPower's totem timers, pulse countdowns and party indicators. "
			.. "Change out of combat.",
		hidden = function() return not HasLoadoutSetControls() end,
		disabled = NativeLocked,
		get = function() return SP.opt.useBlizzardTotemBar == true end,
		set = function(_, value)
			if NativeLocked() then return end
			SP.opt.useBlizzardTotemBar = value
			-- the bar's move overlay would stay behind with its checkbox hidden
			if value and SP.SetTotemBarUnlocked and SP.opt.display and SP.opt.display.moverUnlocked then SP:SetTotemBarUnlocked(false) end
			SP:RefreshBlizzardTotemBar()
			NotifyNative()
		end,
	}
	mode.hide_blizzard_totem_bar = {
		order = 4.855, type = "toggle", name = "Hide Blizzard's Totem Bar", width = "full",
		desc = "While you use ShamanPower's bar, keep Blizzard's own totem bar hidden so you do not get two. It still shows in Edit Mode. Turn this off to keep both.",
		hidden = function() return not HasLoadoutSetControls() or NativeTotemBarSelected() end,
		get = function() return SP.opt.hideBlizzardTotemBar ~= false end,
		set = function(_, value)
			if value then SP.opt.hideBlizzardTotemBar = nil else SP.opt.hideBlizzardTotemBar = false end
			if SP.ApplyBlizzardTotemBarHiding then SP:ApplyBlizzardTotemBarHiding() end
		end,
	}
	mode.blizzard_totem_bar_note = {
		order = 4.86, type = "description", width = "full",
		hidden = function() return not NativeTotemBarSelected() end,
		name = "|cffffa040Blizzard controls the layout, visibility and flyouts. ShamanPower adds icon styles, duration bars, text, "
			.. "pulse countdowns, party dots and counters. Totem duration swipes show how long your totems have left. "
			.. "Blizzard's spell cooldowns stay the same. Compact Style needs ShamanPower's bar.|r",
	}
	mode.blizzard_totem_bar_scale_override = {
		order = 4.87, type = "toggle", name = "Customize Blizzard Bar Size", width = "full",
		desc = "Change Blizzard's bar size out of combat. Turn this off to keep its original size.",
		hidden = function() return not NativeTotemBarSelected() end,
		disabled = NativeLocked,
		get = function() return SP.opt.blizzardTotemBarScale ~= nil end,
		set = function(_, value)
			if NativeLocked() or not NativeTotemBarSelected() then return end
			SP.opt.blizzardTotemBarScale = value and 1 or nil
			SP:RefreshBlizzardTotemBar()
			NotifyNative()
		end,
	}
	mode.blizzard_totem_bar_scale = {
		order = 4.88, type = "range", name = "Blizzard Bar Size", width = 1.5,
		min = 0.5, max = 2, step = 0.05, isPercent = true,
		desc = "100% is Blizzard's original bar size. Your chosen size returns after Edit Mode.",
		hidden = function() return not NativeTotemBarSelected() end,
		disabled = function() return NativeLocked() or SP.opt.blizzardTotemBarScale == nil end,
		get = function() return SP.opt.blizzardTotemBarScale or 1 end,
		set = function(_, value)
			if NativeLocked() or not NativeTotemBarSelected() or SP.opt.blizzardTotemBarScale == nil then return end
			if type(value) ~= "number" or value ~= value or value < 0.5 or value > 2 then return end
			SP.opt.blizzardTotemBarScale = value
			-- A drag sets this many times a second; the full bar refresh is heavy.
			-- Apply once, shortly after the last change.
			if not scaleRefreshQueued then
				scaleRefreshQueued = true
				C_Timer.After(0.15, function()
					scaleRefreshQueued = false
					if SP.RefreshBlizzardTotemBar then SP:RefreshBlizzardTotemBar() end
				end)
			end
		end,
	}
	mode.blizzard_totem_bar_scale_reset = {
		order = 4.89, type = "execute", name = "Reset Blizzard Bar Size", width = 1.5,
		desc = "Restore Blizzard's original bar size. Out of combat only.",
		hidden = function() return not NativeTotemBarSelected() end,
		disabled = function() return NativeLocked() or SP.opt.blizzardTotemBarScale == nil end,
		func = function()
			if NativeLocked() or not NativeTotemBarSelected() then return end
			SP.opt.blizzardTotemBarScale = nil
			SP:RefreshBlizzardTotemBar()
			NotifyNative()
		end,
	}

	local function HideForNative(option)
		if not option then return end
		local previous = option.hidden
		option.hidden = function(info)
			if NativeTotemBarSelected() then return true end
			if type(previous) == "function" then return previous(info) end
			return previous
		end
	end
	local function HideFields(args, names)
		for _, name in ipairs(names) do HideForNative(args[name]) end
	end
	HideFields(pages, { "totembar_items_section", "totembar_order_section", "totemflyouts_section",
		"texture_section", "color_section" })
	HideFields(bar, { "unlock_totem_bar", "auto_enable", "show_dropall", "show_totem_flyouts" })
	HideFields(root.settings.args.settings_totemMode.args, { "dynamicMode", "dynamicModeDesc", "activeAsMainSpacer",
		"rightClickCastsAssigned", "rightClickDestroysTotem", "compactOptions" })
	HideFields(root.settings.args.settings_show.args, { "showparty", "showsingle" })
	HideFields(root.settings.args.settings_visibility.args, { "hideOutOfCombat", "hideWhenNoTotems",
		"fadeInsteadOfHide", "fadeOpacity", "fadeSmooth", "showWithTarget" })
	HideFields(pages.layout_section.args, { "layout", "totem_flyout_direction", "totem_flyout_button_size",
		"swap_flyout_clicks", "flyout_show_empty" })
	HideFields(pages.scale_section.args, { "buffscale" })
	HideFields(pages.opacity_section.args, { "totemBarOpacity", "totemBarFullOpacityWhenActive", "totemBarFadeNoTotem", "totemBarFadeNoTotemOpacity", "totemFlyoutOpacity" })
	HideFields(pages.padding_section.args, { "totemBarPadding" })
	HideFields(pages.visibility_section.args, { "hide_totem_bar_frame" })
	HideFields(duration, { "compact_override_note" })
	local compactDisabled, compactSetter = mode.compactStyle.disabled, mode.compactStyle.set
	mode.compactStyle.disabled = function(info)
		if NativeTotemBarSelected() then return true end
		if type(compactDisabled) == "function" then return compactDisabled(info) end
		return false
	end
	mode.compactStyle.set = function(...)
		if not NativeTotemBarSelected() then compactSetter(...) end
	end
	mode.blizzard_compact_note = {
		order = 4.75, type = "description", width = "full",
		hidden = function() return not NativeTotemBarSelected() end,
		name = "Compact style is available only on ShamanPower's bar.",
	}
	-- Rebuild geometry only after a settings action, never from the update tick.
	local function RefreshAfter(option)
		local setter = option.set
		option.set = function(...) setter(...); RefreshNative() end
	end
	RefreshAfter(mode.activeTotemAsMain)
	RefreshAfter(pages.layout_section.args.activeOverlayDirection)
	RefreshAfter(pages.layout_section.args.activeOverlayDistance)
	for _, name in ipairs({ "duration_bar_position", "duration_bar_height",
		"show_duration_text", "duration_text_size" }) do
		RefreshAfter(duration[name])
	end
	local durationDescription = duration.duration_desc.name
	duration.duration_desc.name = function()
		if NativeTotemBarSelected() then
			return "Use these settings for totem duration bars and text on Blizzard's bar. "
				.. "The swipe settings below show how long your totems have left. "
				.. "Blizzard's spell cooldowns stay the same."
		end
		return durationDescription
	end

	local function LifetimeOption(option, name, description, disabled)
		local oldName, oldDescription, oldDisabled, oldSetter = option.name, option.desc, option.disabled, option.set
		option.name = function(info)
			if NativeTotemBarSelected() then return name end
			if type(oldName) == "function" then return oldName(info) end
			return oldName
		end
		option.desc = function(info)
			if NativeTotemBarSelected() then return description end
			if type(oldDescription) == "function" then return oldDescription(info) end
			return oldDescription
		end
		option.disabled = function(info)
			if NativeTotemBarSelected() then return disabled and disabled() or false end
			if type(oldDisabled) == "function" then return oldDisabled(info) end
			return oldDisabled
		end
		option.set = function(...) oldSetter(...); RefreshNative() end
	end
	LifetimeOption(duration.show_totem_cooldowns, "Show Totem Lifetime Swipe",
		"Show ShamanPower's active-totem lifetime swipe. Duration bars and positioned text are independent; "
			.. "Blizzard's spell cooldowns are untouched.")
	LifetimeOption(duration.totem_cooldown_sweep, "Lifetime Swipe Style",
		"Draw the totem lifetime as a Clock Sweep, Vertical - Grays Out (gray covers the color), or Vertical - Fills Back In (color returns as time runs out).",
		function() return SP.opt.showTotemCooldowns == false end)
	RefreshAfter(duration.totem_cooldown_direction)
	LifetimeOption(duration.totem_cooldown_edge, "Radial Edge Line",
		"Draw the bright edge on ShamanPower's radial lifetime swipe.",
		function() return SP.opt.showTotemCooldowns == false or (SP.opt.totemCooldownSweep or "radial") ~= "radial" end)
	LifetimeOption(duration.totem_cooldown_text, "Show Time Left on Icon",
		"Show the totem's time left when Time Left Position is On Icon (Top, Center or Bottom). Other text locations have their own settings.",
		function() return not SP.ICON_TEXT_SIDE[SP.opt.durationTextLocation] end)
	LifetimeOption(duration.totem_cooldown_text_color, "Duration Text Color",
		"Color of the totem's time left on the icon.",
		function() return SP.opt.totemCooldownText == false or not SP.ICON_TEXT_SIDE[SP.opt.durationTextLocation] end)
	for _, name in ipairs({ "totem_cooldown_numbers_note", "totem_cooldown_numbers_button" }) do
		local option = duration[name]
		local oldHidden = option.hidden
		option.hidden = function(info)
			if not NativeTotemBarSelected() then return oldHidden(info) end
			return not (SP.EngineCooldownsOn and SP:EngineCooldownsOn() and SP.ICON_TEXT_SIDE[SP.opt.durationTextLocation]
				and SP.opt.totemCooldownText ~= false
				and not SP:CountdownNumbersEnabled())
		end
	end
	local enableNumbers = duration.totem_cooldown_numbers_button.func
	duration.totem_cooldown_numbers_button.func = function(...) enableNumbers(...); RefreshNative() end
end

-- Cooldown bar order: one dropdown per button that can exist on this client.
-- These were eight hand-written copies of one fixed list (Shield ... Shamanistic
-- Rage), so clients without some of those spells still offered them, and the
-- three newer buttons could not be placed at all.
do
	local section = ShamanPower.options.args.fluffy and ShamanPower.options.args.fluffy.args.cdbar_order_section
	local ordinals = { "1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th", "11th", "12th", "13th" }
	if section and section.args then
		-- (as many as the bar's items: types 1-11, 13 Riptide and 14 Grounding Totem (3.0.9.24); 12 is never a bar item)
		for i = 1, 13 do   -- ShamanPower.COOLDOWN_TYPE_COUNT less Earth Shield's slot; this file may load before it is defined
			section.args["cooldown_bar_order_" .. i] = {
				order = i,
				type = "select",
				name = ordinals[i] .. " Position",
				desc = "Which button sits in position " .. i .. ". Picking a button that is already placed swaps the two.",
				width = 1.5,
				hidden = function() return i > #ShamanPower:GetCooldownBarOrder() end,
				values = function() return ShamanPower:CooldownBarOrderChoices() end,
				get = function(info) return ShamanPower:GetCooldownBarOrder()[i] end,
				set = function(info, val) ShamanPower:SetCooldownBarOrderSlot(i, val) end,
			}
		end
	end
end

-- Grid is a visual style; Dynamic Mode remains an independent assignment policy.
do
	local SP = ShamanPower
	local mode = SP.options.args.settings.args.settings_totemMode.args
	local function GridLocked()
		return InCombatLockdown() or not SP.SetGridStyle or not SP.RefreshGridStyle
	end
	local function NotifyGrid()
		if SP.RefreshConfig then SP:RefreshConfig() end
		local config = rawget(_G, "ShamanPowerConfig")
		if config and config.PreviewChanged then config:PreviewChanged() end
	end
	mode.gridStyle = {
		order = 4.76, type = "toggle", name = "Grid Style", width = "full",
		desc = "Keep each element's existing totem choices visible in a row. "
			.. "Clicks and assignments keep their flyout controls. "
			.. "Only Show Learned Elements still applies. Change style out of combat.",
		disabled = GridLocked,
		get = function() return SP.opt.gridStyle == true end,
		set = function(_, value)
			if GridLocked() then return end
			SP:SetGridStyle(value)
			SP:FollowStyleSpot()   -- each style keeps its own spot
			NotifyGrid()
		end,
	}
	mode.gridDropAssigns = {
		order = 4.765, type = "toggle", name = "Left-Click Also Assigns", width = "full",
		desc = "Clicking a totem in the Grid drops it AND makes it that element's assigned totem, the way Dynamic Mode "
			.. "treats every drop: the highlight moves to it, and your keybind and Drop All cast it next. "
			.. "Off: left-click only drops, right-click assigns.",
		hidden = function() return not SP.opt.gridStyle end,
		get = function() return SP.opt.gridDropAssigns ~= false end,
		set = function(_, value) SP.opt.gridDropAssigns = value; NotifyGrid() end,
	}
	mode.gridSplit = {
		order = 4.77, type = "toggle", name = "Split by Element", width = "full",
		desc = "Make each row a separate Pop-Out Tracker. Use Unlock UI to move the four rows. "
			.. "Rows keep their Pop-Out Tracker positions. Middle-clicking a row splits the Grid; "
			.. "returning one row recombines it. Grid rows always keep their element border.",
		hidden = function() return not SP.opt.gridStyle end,
		disabled = GridLocked,
		get = function() return SP.opt.gridSplit == true end,
		set = function(_, value)
			if GridLocked() or not SP.opt.gridStyle then return end
			SP.opt.gridSplit = value
			SP:RefreshGridStyle()
			NotifyGrid()
		end,
	}
	local elementNames = { "Earth", "Fire", "Water", "Air" }
	for element, name in ipairs(elementNames) do
		local index = element
		mode["gridMove" .. element] = {
			order = 4.79 + element * 0.001, type = "execute", name = "Move the " .. name .. " Grid Row", width = 1.5,
			desc = "Unlocks only this row: drag its box where you want it, then press Done. It can't be done in a fight.",
			hidden = function() return not (SP.opt.gridStyle and SP.opt.gridSplit) end,
			disabled = GridLocked,
			func = function() SP:UnlockModuleFrames("grid_" .. name:lower()) end,
		}
		mode["gridOrientation" .. element] = {
			order = 4.78 + element * 0.001, type = "select", name = name .. " Row Direction", width = 1.5,
			values = { horizontal = "Horizontal", vertical = "Vertical" },
			sorting = { "horizontal", "vertical" },
			hidden = function() return not (SP.opt.gridStyle and SP.opt.gridSplit) end,
			disabled = GridLocked,
			get = function() return SP.opt.gridOrientation and SP.opt.gridOrientation[index] or "horizontal" end,
			set = function(_, value)
				if GridLocked() or not (SP.opt.gridStyle and SP.opt.gridSplit) then return end
				if value ~= "horizontal" and value ~= "vertical" then return end
				SP.opt.gridOrientation = SP.opt.gridOrientation or {}
				SP.opt.gridOrientation[index] = value
				SP:RefreshGridStyle()
				NotifyGrid()
			end,
		}
	end
	local function ClearGridBefore(option)
		if not option or not option.set then return end
		local setter = option.set
		option.set = function(info, value, ...)
			if value and SP.opt.gridStyle then
				if InCombatLockdown() or not SP.SetGridStyle then return end
				SP:SetGridStyle(false)
				if SP.opt.gridStyle then return end
			end
			setter(info, value, ...)
		end
	end
	ClearGridBefore(mode.compactStyle)
	ClearGridBefore(mode.activeTotemAsMain)
	ClearGridBefore(mode.use_blizzard_totem_bar)
end

-- Totem Rows (D48): a switch that goes with any totem bar style but Grid, and its
-- settings, under the style picker on Totem Bar > Style (onlyStyles below). The rows
-- are laid out out of combat: a change made in a fight waits for its end.
do
	local SP = ShamanPower
	local mode = SP.options.args.settings.args.settings_totemMode.args
	local function Locked() return InCombatLockdown() end
	local function Changed(laidOut)
		if not laidOut and SP.RefreshRowsStyle then SP:RefreshRowsStyle() end
		if SP.RefreshConfig then SP:RefreshConfig() end
		local config = rawget(_G, "ShamanPowerConfig")
		if config and config.PreviewChanged then config:PreviewChanged() end
	end
	local function Off() return not SP.opt.totemRows end
	local args = {
		rowsOn = {
			order = 0.5, type = "toggle", name = "Show Every Totem in Rows", width = "full",
			desc = "On: every element's totems also sit in a row of their own, which you can put anywhere"
				.. " with Unlock UI, next to the totem bar style you picked above. Left-click a totem in a row"
				.. " to drop it, right-click to make it your assigned one, as in the flyouts. With Show Main Totem"
				.. " Bar off, right-click does what the bar's right-click does (Totemic Call, or Pull That Totem"
				.. " Back, from the Clicks tab) and Shift+right-click makes it your assigned one. Change out of combat.",
			disabled = Locked,
			get = function() return SP.opt.totemRows == true end,
			set = function(_, value)
				if Locked() then return end
				if SP.SetTotemRows then SP:SetTotemRows(value) else SP.opt.totemRows = value or nil end
				Changed(true)
			end,
		},
		rowsGo = {
			order = 1, type = "select", name = "Row Direction", width = 1.5, hidden = Off,
			desc = "Horizontal: each row runs from side to side. Vertical: each row runs from top to bottom."
				.. " A row near the edge of your screen opens away from it, the way the flyouts do."
				.. " Change out of combat.",
			values = { across = "Horizontal", down = "Vertical" },
			sorting = { "across", "down" },
			disabled = Locked,
			get = function() return SP.opt.rowsGo == "down" and "down" or "across" end,
			set = function(_, value)
				if Locked() then return end
				SP.opt.rowsGo = (value == "down") and "down" or nil
				Changed()
			end,
		},
		rowsShowBar = {
			order = 2, type = "toggle", name = "Show Main Totem Bar", width = "full",
			-- (Blizzard's bar is the game's own: not ShamanPower's to hide)
			hidden = function() return Off() or (SP.opt.useBlizzardTotemBar and true or false) end,
			desc = "On: your main totem bar shows as well as the rows. Off: only the rows show, and the bar's"
				.. " pulse, duration bar, time left, party dots and effects show on the rows instead (on the totem"
				.. " that is down), and right-click on a row does what the bar's right-click does: Totemic Call, or"
				.. " Pull That Totem Back from the Clicks tab, with Shift+right-click to set your assigned totem."
				.. " Your keybinds still drop your assigned totems. Change out of combat.",
			disabled = Locked,
			get = function() return SP.opt.rowsShowBar ~= false end,
			set = function(_, value)
				if Locked() then return end
				if value then SP.opt.rowsShowBar = nil else SP.opt.rowsShowBar = false end
				Changed()
				if value then SP:UpdateLayout() end   -- the bar comes back
			end,
		},
		rowsKeepFlyouts = {
			order = 2.5, type = "toggle", name = "Keep Flyouts on Main Totem Bar", width = "full",
			-- (no main bar showing, or Blizzard's bar: there is no flyout of ours to keep)
			hidden = function() return Off() or SP.opt.rowsShowBar == false or (SP.opt.useBlizzardTotemBar and true or false) end,
			desc = "On: your main totem bar still opens its flyouts, as well as showing the rows. Off: the rows"
				.. " take the place of the flyouts. Change out of combat.",
			disabled = Locked,
			get = function() return SP.opt.rowsKeepFlyouts == true end,
			set = function(_, value)
				if Locked() then return end
				SP.opt.rowsKeepFlyouts = value and true or nil
				Changed()
			end,
		},
		rowsIconSize = {
			order = 7, type = "range", name = "Row Icon Size", width = 1.5, hidden = Off,
			desc = "How big the totems in the rows are. 100% is the size of the totems in the flyouts."
				.. " The mouse wheel over a row's box in Unlock UI changes it too.",
			min = 0.5, max = 2, step = 0.05, isPercent = true,
			disabled = Locked,
			get = function() return SP.opt.rowsScale or 1 end,
			-- only the rows here: rebuilding the settings page on every step of a drag made the slider
			-- jerky (the window refreshes the page itself when the slider is let go)
			set = function(_, value)
				if Locked() then return end
				if SP.SetTotemRowsScale then SP:SetTotemRowsScale(value) end   -- (lays the rows out itself)
			end,
		},
		rowsMove = {
			order = 9, type = "execute", name = "Move the Totem Rows", width = "full", hidden = Off,
			desc = "Unlocks only the rows: drag each row's box where you want it, then press Done. Right-click a row's box to come back here. It can't be done in a fight.",
			disabled = Locked,
			func = function() if SP.UnlockModuleFrames then SP:UnlockModuleFrames("rows") end end,
		},
	}
	-- one switch per row, all on to start
	for element, name in ipairs({ "Earth", "Fire", "Water", "Air" }) do
		local index = element
		args["rows" .. name] = {
			order = 2 + element, type = "toggle", name = name .. " Row", width = "full", hidden = Off,
			desc = "Off: no " .. name .. " row. With the main totem bar showing, its " .. name .. " button opens a flyout"
				.. " when you hover it again, as in TotemTimers Style.",
			disabled = Locked,
			get = function() return not (type(SP.opt.rowsOff) == "table" and SP.opt.rowsOff[index]) end,
			set = function(_, value)
				if Locked() then return end
				local off = type(SP.opt.rowsOff) == "table" and SP.opt.rowsOff or {}
				off[index] = (not value) or nil
				SP.opt.rowsOff = next(off) and off or nil
				Changed()
			end,
		}
	end
	mode.rowsOptions = { order = 4.79, type = "group", inline = true, name = "Totem Rows", args = args }
end

-- WoW: Forever cannot twist (ShamanPower.NoTotemTwisting): its twisting options
-- are not offered at all.
if ShamanPower.NoTotemTwisting then
	local mode = ShamanPower.options.args.settings.args.settings_totemMode.args
	for _, key in ipairs({ "twistSpacer", "enableTwisting", "twistTotemSelect", "twistTimerNoDecimals", "twistSoundEnabled",
		"twistSoundThreshold", "twistSoundPicker", "twistSoundPicker_testsound", "twistSoundVolume" }) do
		if mode[key] then mode[key].hidden = true end
	end
end

-- General > Main: one dropdown for the totem bar's style, so the choice made in
-- the setup tour is one click away afterwards. It reads and writes the same
-- flags as the Mode & Twisting toggles, through ShamanPowerStyles.lua. The
-- settings window previews a style while it is hovered in the list, and the
-- style toggles on Mode & Twisting do the same; OptionHoverStyle tells it
-- which options those are (keyed by the option table: AceConfig allows no
-- extra keys inside one).
do
	local SP = ShamanPower
	local main = SP.options.args.settings.args.settings_show.args
	local mode = SP.options.args.settings.args.settings_totemMode.args
	main.totemBarStyle = {
		order = 1.5, type = "select", name = "Totem Bar Style", width = 1.5,
		desc = function()
			local d = "Which bar you play with: one of the four looks of ShamanPower's bar, every totem laid out in a grid"
			if SPCompat.FOREVER then d = d .. ", or Blizzard's own totem bar with ShamanPower's timers, bars and dots on its slots" end
			return d .. ". Hover a style to see it in the live preview (the arrow tab on the right)."
				.. " Totem Bar > Style has each style's settings. Change out of combat."
		end,
		hidden = function() return not isShaman or not SP.TotemBarStyleList end,
		disabled = function() return InCombatLockdown() end,
		values = function()
			local v = {}
			for _, st in ipairs(SP:TotemBarStyleList()) do v[st.key] = st.label end
			return v
		end,
		sorting = function()
			local order = {}
			for _, st in ipairs(SP:TotemBarStyleList()) do order[#order + 1] = st.key end
			return order
		end,
		get = function() return SP:GetTotemBarStyle() end,
		set = function(_, value) SP:SetTotemBarStyle(value) end,
	}
	-- (3.0.9.21) right under it, with Dropped Totems picked: Enable a Second Totem Bar (the owner's wording), the
	-- second bar's style and Show Alerts On (ShamanPowerStyles.lua, ShamanPowerDropped.lua). The same three rows
	-- sit under the picker on Totem Bar > Style.
	local function droppedPicked() return SP.GetTotemBarStyle and SP:GetTotemBarStyle() == "dropped" or false end
	local function secondOn() return SP.SecondBarWanted and SP:SecondBarWanted() or false end
	main.second_bar = {
		order = 1.501, type = "toggle", name = "Enable a Second Totem Bar", width = "full",
		desc = "Show another totem bar style too.",
		hidden = function() return not isShaman or not droppedPicked() end,
		disabled = function() return InCombatLockdown() end,
		get = function() return SP.opt.droppedSecondBar == true end,
		set = function(_, value) SP:SetSecondTotemBar(value) end,
	}
	main.second_bar_style = {
		order = 1.502, type = "select", name = "Second Bar Style", width = 1.5,
		desc = "The second bar's style.",
		hidden = function() return not isShaman or not secondOn() end,
		disabled = function() return InCombatLockdown() end,
		values = function()
			local v = {}
			for _, st in ipairs(SP:SecondTotemBarStyleList()) do v[st.key] = st.label end
			return v
		end,
		sorting = function()
			local order = {}
			for _, st in ipairs(SP:SecondTotemBarStyleList()) do order[#order + 1] = st.key end
			return order
		end,
		get = function() return SP:SecondTotemBarStyle() or SP.opt.droppedSecondStyle or "normal" end,
		set = function(_, value) SP:SetSecondTotemBarStyle(value) end,
	}
	main.second_alerts = {
		order = 1.503, type = "select", name = "Show Alerts On", width = 1.5,
		desc = "Where the Effects tab's alerts play.",
		-- (Compact, Grid and Blizzard's Totem Bar play none: they stay on the dropped totems then)
		hidden = function() return not isShaman or not secondOn() or not (SP.SecondBarShowsAlerts and SP:SecondBarShowsAlerts()) end,
		values = { dropped = "Dropped Totems", bar = "Second Bar", both = "Both" },
		sorting = { "dropped", "bar", "both" },
		get = function()
			local v = SP.opt.droppedAlertsOn
			return (v == "dropped" or v == "bar") and v or "both"
		end,
		set = function(_, value)
			SP.opt.droppedAlertsOn = value
			if SP.CueMarksRefresh then SP:CueMarksRefresh() end
		end,
	}
	-- (3.0.9.21, the owner's wording) Show Duration Bars On / Show Timer Text On / Show Pulse On: the same picks as
	-- Show Alerts On, shown with it. Each bar's painter reads them on its next pass (SP:DroppedShowsOn).
	local function showOnPick(order, name, desc, key)
		return {
			order = order, type = "select", name = name, width = 1.5, desc = desc,
			hidden = main.second_alerts.hidden,
			values = { dropped = "Dropped Totems", bar = "Second Bar", both = "Both" },
			sorting = { "dropped", "bar", "both" },
			get = function()
				local v = SP.opt[key]
				return (v == "dropped" or v == "bar") and v or "both"
			end,
			set = function(_, value) SP.opt[key] = value end,
		}
	end
	main.second_duration = showOnPick(1.504, "Show Duration Bars On", "Where the duration bars show.", "droppedDurationOn")
	main.second_timer = showOnPick(1.505, "Show Timer Text On", "Where the time left text shows.", "droppedTimerOn")
	main.second_pulse = showOnPick(1.506, "Show Pulse On", "Where the pulse bar, its time and the pulse flash show.", "droppedPulseOn")
	-- right under it (3.0.8): the settings pages' look. On: every icon page (Cooldown Bar,
	-- Shield Charges, Totem Bar ...) draws its items as plain rows built from the same menus
	-- (ShamanPower_Config/ListLook.lua). Off to start for everyone. The row is lit, with a
	-- NEW tag, until it is used once (account-wide: db.global.oldLookSeen).
	main.oldSettingsLook = {
		order = 1.52, type = "toggle", name = "Use the Old Settings Look", width = "full",
		desc = "Show every setting as a plain text row instead of a row of icons. Both looks change the same settings.",
		get = function() return SP.opt.oldSettingsLook == true end,
		set = function(_, value)
			SP.opt.oldSettingsLook = value and true or nil
			if SP.db and SP.db.global then SP.db.global.oldLookSeen = true end
		end,
	}
	-- The icon screens (sheet A30: a click on an icon opens that item's own screen, every choice a
	-- picture) are held for 3.1.0: ShamanPower_Config/IconScreen.lua stays but is out of the Config
	-- TOCs, and its switch (main.iconScreens, "Click an Icon Opens Its Screen", order 1.53) is out of here.
	SP.OptionRowLit = {
		[main.oldSettingsLook] = function()
			local g = SP.db and SP.db.global
			return not (g and g.oldLookSeen)
		end,
	}
	-- right under the style picker too (same setting as on Mode & Twisting)
	main.hide_blizzard_totem_bar = {
		order = 1.55, type = "toggle", name = "Hide Blizzard's Totem Bar", width = "full",
		desc = "While you use ShamanPower's bar, keep Blizzard's own totem bar hidden so you do not get two. It still shows in Edit Mode. Turn this off to keep both.",
		hidden = function() return not isShaman or not HasLoadoutSetControls() or NativeTotemBarSelected() end,
		get = function() return SP.opt.hideBlizzardTotemBar ~= false end,
		set = function(_, value)
			if value then SP.opt.hideBlizzardTotemBar = nil else SP.opt.hideBlizzardTotemBar = false end
			if SP.ApplyBlizzardTotemBarHiding then SP:ApplyBlizzardTotemBarHiding() end
		end,
	}
	-- and under it, the totem timers WoW draws under the player frame (both clients)
	main.hide_player_totems = {
		order = 1.56, type = "toggle", name = "Hide Blizzard's Totem Timers", width = "full",
		desc = "Hide the small totem icons and timers WoW shows under your player frame. Your totems stay on ShamanPower's bar. They come back when you turn this off, or when ShamanPower is switched off.",
		hidden = function() return not isShaman end,
		get = function() return SP.opt.hidePlayerTotems and true or false end,
		set = function(_, value)
			if value then SP.opt.hidePlayerTotems = true else SP.opt.hidePlayerTotems = nil end
			SP:ApplyPlayerTotemFrame()
		end,
	}
	SP.OptionHoverStyle = {
		[main.totemBarStyle] = "select",
		[mode.dynamicMode] = "dynamic",
		[mode.activeTotemAsMain] = "totemtimers",
		[mode.compactStyle] = "compact",
	}
	if mode.gridStyle then SP.OptionHoverStyle[mode.gridStyle] = "grid" end
	if mode.use_blizzard_totem_bar then SP.OptionHoverStyle[mode.use_blizzard_totem_bar] = "blizzard" end
end

-- General > Main: where to get help. WoW cannot open links, so the invite sits in
-- a box the player can select and copy (Ctrl+A, Ctrl+C); typing in it changes nothing.
do
	local SP = ShamanPower
	local main = SP.options.args.settings.args.settings_show.args
	local INVITE = "https://discord.gg/shamanpower"
	-- WoW gives addons no clipboard: "Copy Link" opens ShamanPower's own box with the
	-- link already selected, so one Ctrl+C copies it (the usual way addons do this).
	main.community = {
		order = 90, type = "group", inline = true, name = "ShamanPower Discord",
		args = {
			about = {
				order = 1, type = "description", width = "full",
				name = "|cff5865F2Join the ShamanPower Discord|r - the best way to reach me directly.\n"
					.. "|cffffd200>|r  Get help setting ShamanPower up\n"
					.. "|cffffd200>|r  Report bugs straight to the developer\n"
					.. "|cffffd200>|r  Suggest new features and vote on ideas\n"
					.. "|cffffd200>|r  Try new builds before anyone else",
			},
			link = {
				order = 2, type = "input", name = "Invite link", width = "full",
				desc = "Click Copy Link, or click the box and press Ctrl+A then Ctrl+C, then paste it into your browser.",
				get = function() return INVITE end,
				set = function() end,   -- read-only: the box always shows the invite
			},
			copy = {
				order = 3, type = "execute", name = "Copy Link", width = "full",
				desc = "Opens a small box with the link selected: press Ctrl+C to copy it.",
				func = function()
					SP:ShowSPDialog({ key = "discordLink", title = "ShamanPower Discord",
						text = "The link is selected: press |cffFFD100Ctrl+C|r to copy it, then paste it into your browser.",
						editText = INVITE })
				end,
			},
		},
	}
	-- the Discord section's heading is the big gold featured one (Widgets SectionHeader)
	SP.OptionFeaturedHeader = SP.OptionFeaturedHeader or {}
	SP.OptionFeaturedHeader[main.community] = "Interface\\AddOns\\ShamanPower\\Media\\discord"   -- Discord's logo, transparent
end

-- General > Fonts: the typeface and outline of the text ShamanPower draws on
-- screen (ShamanPowerFonts.lua). "Default" keeps each element's designed font.
-- Hovering a font in a list shows it on the frames and in the live preview.
do
	local SP = ShamanPower
	local settings = SP.options.args.settings.args
	local function refresh() if SP.RefreshFonts then SP:RefreshFonts() end end
	local function fontValues(inheritLabel)
		return function()
			local v = { __default = inheritLabel or "Default" }
			for _, name in ipairs(SP:FontList()) do v[name] = name end
			return v
		end
	end
	local function fontSorting(first)
		return function()
			local order = { first }
			for _, name in ipairs(SP:FontList()) do order[#order + 1] = name end
			return order
		end
	end
	local function outlineValues(inheritLabel)
		local v = { __default = inheritLabel or "Default" }
		for _, o in ipairs(SP.FONT_OUTLINES) do v[o.value == "" and "__none" or o.value] = o.label end
		return v
	end
	local OUTLINE_ORDER = { "__default", "__none", "OUTLINE", "THICKOUTLINE" }
	local function toOutline(v) if v == "__default" then return nil elseif v == "__none" then return "" else return v end end
	local function fromOutline(o) if o == nil then return "__default" elseif o == "" then return "__none" else return o end end
	local function area(key)
		SP.opt.fontAreas = SP.opt.fontAreas or {}
		SP.opt.fontAreas[key] = SP.opt.fontAreas[key] or {}
		return SP.opt.fontAreas[key]
	end

	local args = {
		fonts_desc = {
			order = 0, type = "description", width = "full",
			name = "Choose the font for timers, charges, alerts, names and labels. Default keeps each part's usual font."
				.. " The list holds WoW's own fonts and every font your other addons share (ElvUI, SharedMedia and the like)."
				.. " Point at a font to see it before you pick it.",
		},
		fontName = {
			order = 1, type = "select", name = "Font", width = 1.5,
			desc = function() return "The font for everything ShamanPower draws on screen, unless a section below picks its own." .. SP:LocaleFontFallbackText() end,
			values = fontValues(), sorting = fontSorting("__default"),
			get = function() return SP.opt.fontName or "__default" end,
			set = function(_, v) SP.opt.fontName = (v ~= "__default") and v or nil; refresh() end,
		},
		fontOutline = {
			order = 2, type = "select", name = "Outline", width = 1,
			desc = "Choose an outline for the text. Default keeps each part's usual outline.",
			values = outlineValues(), sorting = OUTLINE_ORDER,
			get = function() return fromOutline(SP.opt.fontOutline) end,
			set = function(_, v) SP.opt.fontOutline = toOutline(v); refresh() end,
		},
		fonts_areas = { order = 10, type = "header", name = "Fonts for Each Part" },
		fonts_areas_desc = {
			order = 10.1, type = "description", width = "full",
			name = "Give one part of ShamanPower its own font or outline. \"Same as above\" follows the Font and Outline at the top.",
		},
		fonts_reset = {
			order = 19, type = "execute", name = "Reset All Fonts", width = "full",
			desc = "Back to the designed font and outline everywhere.",
			func = function() SP.opt.fontName, SP.opt.fontOutline, SP.opt.fontAreas = nil, nil, nil; refresh() end,
		},
	}
	for i, a in ipairs(SP.FONT_AREAS) do
		local key, desc = a.key, a.desc
		args["font_" .. key] = {
			order = 10 + i, type = "select", name = a.label, width = 1.5,
			desc = function() return desc .. SP:LocaleFontFallbackText() end,
			hidden = not isShaman and key ~= "labels",
			values = fontValues("Same as above"), sorting = fontSorting("__default"),
			get = function() local t = SP.opt.fontAreas and SP.opt.fontAreas[key]; return (t and t.name) or "__default" end,
			set = function(_, v) area(key).name = (v ~= "__default") and v or nil; refresh() end,
		}
		args["font_" .. key .. "_outline"] = {
			order = 10 + i + 0.5, type = "select", name = "Outline", width = 1,
			hidden = not isShaman and key ~= "labels",
			values = outlineValues("Same as above"), sorting = OUTLINE_ORDER,
			get = function() local t = SP.opt.fontAreas and SP.opt.fontAreas[key]; return fromOutline(t and t.outline) end,
			set = function(_, v) area(key).outline = toOutline(v); refresh() end,
		}
	end
	settings.settings_fonts = { order = 1.2, type = "group", name = "Fonts & Textures", args = args }

	-- the settings window previews a hovered font: option table -> area ("all" = the main font)
	SP.OptionHoverFont = { [args.fontName] = "all" }
	for _, a in ipairs(SP.FONT_AREAS) do SP.OptionHoverFont[args["font_" .. a.key]] = a.key end
end

-- (3.0.9.3) Appearance > Fonts & Textures: Number Sizes, every cooldown number and
-- time left in one place. The totem bar's cooldown numbers and Ready Reminders' page
-- sizes live here only; the time left texts are the same settings as on their own
-- pages (one setting, two places). An icon's own size (its right-click menu) wins.
do
	local SP = ShamanPower
	local args = SP.options.args.settings.args.settings_fonts.args
	local F = SP.options.args.fluffy.args
	local function node(section, key) local g = F[section]; return g and g.args and g.args[key] end
	local function call(f, ...) if type(f) == "function" then return f(...) end return f end
	local function auto(v) if (tonumber(v) or 0) <= 0 then return "Auto" end return tostring(math.floor(v + 0.5)) end
	SP.OptionSliderFormat = SP.OptionSliderFormat or {}

	args.sizes_header = { order = 30, type = "header", name = "Number Sizes", hidden = not isShaman }
	args.sizes_desc = {
		order = 30.1, type = "description", width = "full", hidden = not isShaman,
		name = "The size of every cooldown number and time left, in one place. Auto keeps each one's usual size."
			.. " A size picked in an icon's own right-click menu wins over these.",
	}
	args.size_totem_cd = {
		order = 31, type = "range", name = "Totem Bar Cooldown Numbers", width = 1.5,
		desc = "The number on a totem's button while its cooldown runs: on the totem bar, its flyouts and Totem Rows.",
		min = 0, max = 32, step = 1, hidden = not isShaman,
		get = function() return tonumber(SP.opt.totemCooldownTextSize) or 0 end,
		set = function(_, v)
			SP.opt.totemCooldownTextSize = ((tonumber(v) or 0) > 0) and v or nil
			SP:ApplyTotemCooldownTextSize()
		end,
	}
	SP.OptionSliderFormat[args.size_totem_cd] = auto
	-- the page's own slider, here too: grayed while its text is hidden there
	local function mirror(key, order, name, src, desc)
		if not src then return end
		args[key] = {
			order = order, type = "range", name = name, width = 1.5, desc = desc,
			min = src.min, max = src.max, step = src.step, hidden = not isShaman,
			disabled = function(info) return (call(src.hidden, info) or call(src.disabled, info)) and true or false end,
			get = src.get, set = src.set,
		}
	end
	mirror("size_totem_time", 32, "Totem Bar Time Left", node("totembar_duration_section", "duration_text_size"),
		"The time left on the totem bar's duration bars. The same setting as Time Left Text Size on Totem Bar > Duration Bars;"
			.. " grayed while Time Left Position is None there.")
	mirror("size_totem_pulse", 33, "Totem Bar Pulse Time", node("totembar_duration_section", "pulse_text_size"),
		"The time to a totem's next pulse. The same setting as Pulse Time Text Size on Totem Bar > Duration Bars;"
			.. " grayed while Pulse Time Position is None there.")
	mirror("size_cdbar_time", 34, "Cooldown Bar Time Text", node("cooldown_display_section", "cdbar_duration_text_size"),
		"The time left on the cooldown bar's items. The same setting as the cooldown bar's Time Text Size;"
			.. " grayed while its time text is turned off.")
	local function ready(key, order, name, opt, desc)
		args[key] = {
			order = order, type = "range", name = name, width = 1.5, desc = desc,
			min = 0, max = 40, step = 1,
			hidden = function() return not isShaman or not SP.ReadyReminderSetPageOpt end,   -- (its module is off)
			get = function() return tonumber(SP.ReadyReminderPageOpt and SP:ReadyReminderPageOpt(opt)) or 0 end,
			set = function(_, v) SP:ReadyReminderSetPageOpt(opt, v) end,
		}
		SP.OptionSliderFormat[args[key]] = auto
	end
	ready("size_ready_cd", 35, "Ready Reminders Countdown", "textSize",
		"The cooldown number on every Ready Reminders icon. An icon's own Countdown Text Size (its right-click menu) wins.")
	ready("size_ready_time", 36, "Ready Reminders Time Left", "buffTimeSize",
		"A buff's time left on every Ready Reminders icon. An icon's own Time Left Size (its right-click menu) wins.")
	args.sizes_reset = {
		order = 39, type = "execute", name = "Reset Number Sizes", width = "full", hidden = not isShaman,
		desc = "Every size above back to its usual size. Sizes picked in icons' own right-click menus stay.",
		func = function()
			args.size_totem_cd.set(nil, 0)
			for _, k in ipairs({ "size_totem_time", "size_totem_pulse", "size_cdbar_time" }) do
				if args[k] then args[k].set(nil, 8) end   -- (their usual size)
			end
			if SP.ReadyReminderSetPageOpt then
				SP:ReadyReminderSetPageOpt("textSize", 0)
				SP:ReadyReminderSetPageOpt("buffTimeSize", 0)
			end
		end,
	}
end

-- Appearance > Fonts & Textures, second half: the bar fills' texture
-- (ShamanPowerTextures.lua), and one button to apply the chosen look everywhere.
do
	local SP = ShamanPower
	local args = SP.options.args.settings.args.settings_fonts.args
	local function refresh() if SP.RefreshTextures then SP:RefreshTextures() end end
	local function texValues(inheritLabel)
		return function()
			local v = { __default = inheritLabel or "Default" }
			for _, name in ipairs(SP:TextureList()) do v[name] = name end
			return v
		end
	end
	local function texSorting()
		local order = { "__default" }
		for _, name in ipairs(SP:TextureList()) do order[#order + 1] = name end
		return order
	end
	local function areas()
		SP.opt.barTextureAreas = SP.opt.barTextureAreas or {}
		return SP.opt.barTextureAreas
	end

	args.textures_header = { order = 40, type = "header", name = "Bar Textures" }
	args.textures_desc = {
		order = 40.1, type = "description", width = "full",
		name = "Choose the texture for the bars ShamanPower draws: totem duration bars, cooldown bar progress bars and pulse sweeps."
			.. " Default keeps each bar's flat color; a texture is tinted with the same color."
			.. " The list holds WoW's bar, ShamanPower's own (with WeakAuras' Clean and Stripes) and every bar texture your other addons share. Point at one to see it.",
	}
	args.barTexture = {
		order = 41, type = "select", name = "Bar Texture", width = 1.5,
		desc = "The texture for every bar, unless an area below picks its own.",
		values = texValues(), sorting = texSorting,
		get = function() return SP.opt.barTexture or "__default" end,
		set = function(_, v) SP.opt.barTexture = (v ~= "__default") and v or nil; refresh() end,
	}
	for i, a in ipairs(SP.TEXTURE_AREAS) do
		local key = a.key
		args["texture_" .. key] = {
			order = 42 + i, type = "select", name = a.label, width = 1.5,
			desc = a.desc,
			hidden = not isShaman and key ~= "other",
			values = texValues((key == "shieldcharges") and "Default" or "Same as above"), sorting = texSorting,
			get = function() local t = SP.opt.barTextureAreas; return (t and t[key]) or "__default" end,
			set = function(_, v) areas()[key] = (v ~= "__default") and v or nil; refresh() end,
		}
	end
	args.textures_reset = {
		order = 49, type = "execute", name = "Reset All Bar Textures", width = "full",
		desc = "Back to each bar's designed flat color.",
		func = function() SP.opt.barTexture, SP.opt.barTextureAreas = nil, nil; refresh() end,
	}

	args.look_header = { order = 80, type = "header", name = "One Look Everywhere" }
	args.look_desc = {
		order = 80.1, type = "description", width = "full",
		name = "Use These Fonts and Textures Everywhere uses the Font, Outline and Bar Texture at the top of this page for every part of ShamanPower:"
			.. " this replaces the choices for individual parts, including Compact's line texture. Reset Fonts and Textures restores the default look.",
	}
	args.look_apply = {
		order = 81, type = "execute", name = "Use These Fonts and Textures Everywhere", width = 1.5,
		func = function() SP:ApplyLookEverywhere() end,
	}
	args.look_reset = {
		order = 82, type = "execute", name = "Reset Fonts and Textures", width = 1,
		desc = "Fonts, outline, bar textures and Compact's line texture back to their defaults.",
		func = function() SP:ResetLook() end,
	}

	-- the settings window previews a hovered texture: option table -> area ("all" = the main texture)
	SP.OptionHoverTexture = { [args.barTexture] = "all" }
	for _, a in ipairs(SP.TEXTURE_AREAS) do SP.OptionHoverTexture[args["texture_" .. a.key]] = a.key end

	-- Shield Charge Bars, also on the Shield Charges page: one setting, two places
	local sc = SP.options.args.fluffy.args.shieldcharges_section
	local area = args.texture_shieldcharges
	if sc and sc.args and area then
		sc.args.shieldcharges_bar_texture = {
			order = 4.46, type = "select", name = "Charge Bar Texture", width = "full",
			desc = "The texture of the charge bar and of the cooldown bar's Shield Charge Bar: its own, it never follows Bar Texture. The same setting as Shield Charge Bars on Appearance > Fonts & Textures.",
			hidden = function()
				local s = SP.opt.shieldChargeDisplay
				return not (s and s.showChargeBar and SCAnyLook("bar")) and true or false   -- orbs draw their own
			end,
			values = texValues("Default (as designed)"), sorting = texSorting,
			get = area.get, set = area.set,
		}
		SP.OptionHoverTexture[sc.args.shieldcharges_bar_texture] = "shieldcharges"
	end
end

-- General > Main (non-shamans): Windfury-only mode, set from the setup tour's
-- welcome or here. Everything else ShamanPower does is switched off while it is on.
do
	local SP = ShamanPower
	local main = SP.options.args.settings.args.settings_show.args
	main.windfuryOnly = {
		order = 0.5, type = "toggle", name = "Windfury-Only Mode", width = "full",
		desc = "Turns off every window, bar, icon and nameplate ShamanPower has on this character. It keeps quietly telling your group's shamans whether your weapon has Windfury, so their ShamanPower can show it.",
		-- WoW: Forever: Windfury is a party buff there, so the report is gone
		hidden = function() return isShaman or SPCompat.FOREVER end,
		get = function() return SP.opt.windfuryOnly == true end,
		set = function(_, v) SP:SetWindfuryOnly(v) end,
	}
end

-- Move the actual option objects, keeping hover maps and callbacks intact.
-- Old leaf paths are kept for settings links into groups split across tabs.
function ShamanPower.MoveSettingsOptions(sourcePath, destinationPath, keys)
	local function resolve(path)
		local node = ShamanPower.options
		for _, key in ipairs(path) do node = node.args[key] end
		return node
	end
	local source, destination = resolve(sourcePath), resolve(destinationPath)
	local aliases = ShamanPower.SettingsPathAliases or {}
	ShamanPower.SettingsPathAliases = aliases
	for _, key in ipairs(keys) do
		if source.args[key] then
			destination.args[key], source.args[key] = source.args[key], nil
			local path = {}
			for _, part in ipairs(destinationPath) do path[#path + 1] = part end
			path[#path + 1] = key
			aliases[table.concat(sourcePath, "/") .. "/" .. key] = path
		end
	end
end

-- Coverage has its own tab; dots and counters keep their existing entry path.
do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	local party = pages.partybuff_section
	local coverageKeys, watches, sizes = { "open_coverage" }, { "coverage_watch_desc" }, { "coverage_sizes_desc" }
	for key in pairs(party.args) do
		if key:match("^coverage_") then coverageKeys[#coverageKeys + 1] = key end
		if key:match("^coverage_watch_%d") then watches[#watches + 1] = key end
		if key:match("^coverage_size_%d") then sizes[#sizes + 1] = key end
	end
	local function byOrder(a, b) return party.args[a].order < party.args[b].order end
	table.sort(watches, byOrder)
	table.sort(sizes, byOrder)
	pages.coverage_section = {
		order = 14.1, type = "group", name = "Party Coverage", args = {},
		hidden = party.args.coverage_header.hidden,
	}
	-- Raid Coverage (WoW: Forever, 3.0.9.1): its own tab, its own settings (ShamanPower_RaidCoverage.lua);
	-- the section exists only on Forever, so the tab is absent on Anniversary
	if SPCompat and SPCompat.FOREVER then
		local function RO() return SP.RaidCoverageOpts and SP:RaidCoverageOpts() or {} end
		local function rcOff() return not (SP.RaidCoverageEnabled and SP:RaidCoverageEnabled()) end
		local function rcChanged() if SP.RaidCoverageChanged then SP:RaidCoverageChanged() end end
		local rc = {}
		rc.raidcov_desc = { order = 0, type = "description", width = "full",
			name = "A panel of its own for the totems that reach the whole raid, apart from Party Coverage. In a raid, each raid-wide totem"
				.. " you have down and turned on gets a cell: who it watches, how many of them have the buff, and the names of the ones who do not." }
		rc.raidcov_enabled = { order = 1, type = "toggle", width = "full", name = "Enable Raid Coverage",
			desc = "Show the Raid Coverage panel in a raid, for the totems whose cells you turn on below.",
			get = function() return not rcOff() end,
			set = function(_, v) RO().enabled = v and true or nil; rcChanged() end }
		rc.raidCoverageIcons = { order = 2, type = "description", width = "full", name = " ",
			desc = "Raid Coverage: Strength of Earth, Grace of Air, Windfury Totem, Flametongue Totem, Fire Resistance, Frost Resistance,"
				.. " Nature Resistance. Click a totem to turn its cell on or off; right-click it for who its cell watches: Watch, Melee, Ranged,"
				.. " Tanks, Healers, Everyone, Custom, Roles, Classes, Specs, People, Add a Name, Copy Who It Watches To, All Raid-Wide Totems, Reset This Totem." }
		SP.OptionCustomRow[rc.raidCoverageIcons] = "raidCoverageIcons"
		rc.raidcov_missing_only = { order = 3, type = "toggle", width = 1.0, name = "Only Show Who Is Missing", disabled = rcOff,
			desc = "Under a cell, list only the people who do not have the buff. Off: everyone it watches, in class color when they have it.",
			get = function() return RO().missingOnly ~= false end,
			set = function(_, v) if v then RO().missingOnly = nil else RO().missingOnly = false end; rcChanged() end }
		rc.raidcov_show_count = { order = 4, type = "toggle", width = 1.0, name = "Show How Many Have It", disabled = rcOff,
			desc = "Adds the count to the line under a cell: Melee 7/9 means 7 of the 9 people it watches have the buff. Off: the line says"
				.. " only who it watches. In a fight inside an instance the game keeps buffs from addons, so the count stays off there and the"
				.. " names answer instead.",
			get = function() return RO().showCount ~= false end,
			set = function(_, v) if v then RO().showCount = nil else RO().showCount = false end; rcChanged() end }
		rc.raidcov_no_names = { order = 5, type = "toggle", width = 1.0, name = "Don't Show Names", disabled = rcOff,
			desc = "Nothing under a cell but its line: the icon and, say, Ranged 1/1. No names, in or out of a fight.",
			get = function() return RO().noNames == true end,
			set = function(_, v) RO().noNames = v and true or nil; rcChanged() end }
		rc.raidcov_icon_size = { order = 10, type = "range", width = 1.0, name = "Icon Size", min = 20, max = 64, step = 1, disabled = rcOff,
			get = function() return RO().iconSize or 36 end, set = function(_, v) RO().iconSize = v; rcChanged() end }
		rc.raidcov_opacity = { order = 11, type = "range", width = 1.0, name = "Opacity", min = 0.1, max = 1, step = 0.01, isPercent = true, disabled = rcOff,
			get = function() return RO().opacity or 1 end, set = function(_, v) RO().opacity = v; rcChanged() end }
		rc.raidcov_font = { order = 12, type = "range", width = 1.0, name = "Text Size", min = 7, max = 14, step = 1, disabled = rcOff,
			desc = "The names under a cell.",
			get = function() return RO().fontSize or 9 end, set = function(_, v) RO().fontSize = v; rcChanged() end }
		rc.raidcov_caption_color = { order = 12.5, type = "color", width = 1.0, name = "Text Color", disabled = rcOff,
			desc = "The line under a cell: who it watches and the count, like Ranged 1/1. Soft gray to start.",
			get = function() return SP:RaidCoverageCaptionRGB() end,
			set = function(_, r, g, b) RO().captionColor = { r = r, g = g, b = b }; rcChanged() end }
		rc.raidcov_vertical = { order = 13, type = "select", width = 1.0, name = "Layout", disabled = rcOff,
			values = { horizontal = "Horizontal", vertical = "Vertical" }, sorting = { "horizontal", "vertical" },
			get = function() return RO().vertical and "vertical" or "horizontal" end,
			set = function(_, v) RO().vertical = (v == "vertical") or nil; rcChanged() end }
		rc.raidcov_free = { order = 15, type = "toggle", width = "full", name = "Place Each Totem Freely", disabled = rcOff,
			desc = "No panel: each totem's cell stands on its own where you put it. ALT+drag a cell to move it, or use Unlock UI, where each"
				.. " cell has a box of its own. Off: the cells sit together in the Raid Coverage panel.",
			get = function() return RO().freeCells == true end,
			set = function(_, v) RO().freeCells = v and true or nil; rcChanged() end }
		rc.raidcov_hide_border = { order = 14, type = "toggle", width = 1.0, name = "Hide Background", disabled = rcOff,
			desc = "No panel behind the cells. ALT+drag moves it then, and a right-click opens these settings.",
			get = function() return RO().hideBorder == true end,
			set = function(_, v) RO().hideBorder = v and true or nil; rcChanged() end }
		rc.raidcov_move = { order = 20, type = "execute", width = "full", name = "Move the Raid Coverage",
			desc = "Hides this window and draws a box around the Raid Coverage panel on your screen. Drag it where you want it, then press Done to come back here.",
			disabled = function() return rcOff() or not SP.UnlockModuleFrames or InCombatLockdown() end,
			func = function() SP:UnlockModuleFrames("raidcoverage") end }
		pages.raidcoverage_section = { order = 14.15, type = "group", name = "Raid Coverage", args = rc }
		SP.OrderSettingsBands(pages.raidcoverage_section, {
			{ header = "raidcov_totems_header", name = "Totems", keys = { "raidCoverageIcons", "raidcov_missing_only", "raidcov_show_count", "raidcov_no_names" } },
			{ keys = { "raidcov_desc", "raidcov_enabled" } },   -- under the pictures (every icon page, 2026-10-17)
			{ header = "raidcov_look_header", name = "Look", keys = { "raidcov_icon_size", "raidcov_opacity", "raidcov_font", "raidcov_caption_color", "raidcov_vertical", "raidcov_hide_border", "raidcov_free" } },
			{ header = "raidcov_position_header", name = "Position", keys = { "raidcov_move" } },
		})
	end
	SP.MoveSettingsOptions({ "fluffy", "partybuff_section" }, { "fluffy", "coverage_section" }, coverageKeys)
	SP.options.args.fluffy.args.partybuff_section.args.partybuff_enabled = { order = 0.05, type = "toggle", width = "full",
		name = "Enable Party Buff Tracker", desc = "Turn the Party Buff Tracker on or off: its dots and counters, Coverage and the Party Strip.",
		get = function() return SP.opt.partyBuffOff ~= true end,
		set = function(_, v)
			if v then SP.opt.partyBuffOff = nil else SP.opt.partyBuffOff = true end
			SP:UpdatePartyRangeDots(); SP:UpdateRangeCounters()
			if SP.RebuildCoverage then SP:RebuildCoverage() end
			if SP.RebuildPartyStrip then SP:RebuildPartyStrip() end
		end }
	SP.OrderSettingsBands(party, {
		{ keys = { "partybuff_enabled" } },
		{ keys = { "partybuff_desc", "module_missing_note", "partybuff_engine_note" } },
		{ keys = { "partybuff_display_mode" } },
		{ header = "look_header", name = "Look", keys = {
			"partybuff_scale", "partybuff_opacity", "partybuff_fontsize", "partybuff_dot_size",
			"partybuff_dot_outline", "partybuff_dot_shape", "partybuff_class_colors", "partybuff_dot_gem", "partybuff_dot_position", "partybuff_dots_missing_only", "partybuff_hide_frame", "partybuff_hide_label", "partybuff_colors",
		}, names = { partybuff_scale = "Scale", partybuff_opacity = "Opacity", partybuff_fontsize = "Text Size",
			partybuff_hide_frame = "Hide Background" } },
		{ header = "position_header", name = "Position", keys = {
			"partybuff_location", "partybuff_move_counters_note",
			"partybuff_move_counters", "partybuff_locked", "partybuff_reset",
		}, names = { partybuff_move_counters = "Move the Counters", partybuff_locked = "Prevent Dragging and Let Clicks Through",
			partybuff_reset = "Reset Counter Positions" } },
	})
	-- Totems to Watch and Per-Totem Icon Size (A18, 3.0.8): one row of totems (ShamanPower_Config
	-- TrackerIcons.lua draws it): a click watches a totem or stops watching it (opt.coverage.tracked),
	-- its right-click menu holds its own icon size (opt.coverage.cells, as the sliders saved it). The
	-- old switches and sliders leave the page; the text below is what "Search all settings" finds.
	local cov = pages.coverage_section.args
	for _, key in ipairs(watches) do cov[key] = nil end
	for _, key in ipairs(sizes) do cov[key] = nil end
	cov.coverageIcons = {
		type = "description", width = "full", name = " ",
		desc = "Totems to Watch: Strength of Earth, Stoneskin, Flametongue Totem, Frost Resistance, Mana Spring, Healing"
			.. " Stream, Mana Tide, Fire Resistance, Windfury Totem, Grace of Air, Tranquil Air, Grounding, Nature Resistance, Windwall."
			.. " Choose which totems appear in the coverage list: click a totem to watch it or stop watching it. Right-click"
			.. " it for its own icon size: Per-Totem Icon Size, Icon Size, Choose a size for each totem while Place Each Totem"
			.. " Freely is on, Copy Icon Size To, All Totems, Reset Icon Size, Watch This Totem, Stop Watching This Totem.",
		hidden = function() return not (SP.CoverageAvailable and SP:CoverageAvailable()) end,
	}
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[cov.coverageIcons] = "coverageIcons"
	-- Totem Plates > Totems (A54): the icon row TrackerIcons.lua draws
	local plates = SP.options.args.fluffy.args.totemplates_section and SP.options.args.fluffy.args.totemplates_section.args
	if plates and plates.plateIcons then SP.OptionCustomRow[plates.plateIcons] = "plateIcons" end
	SP.OrderSettingsBands(pages.coverage_section, {
		{ header = "coverage_watch_header", name = "Totems to Watch", keys = { "coverageIcons" } },
		{ keys = { "coverage_desc" } },   -- under the pictures (every icon page, 2026-10-17)
		{ keys = { "coverage_enabled", "open_coverage" } },
		{ header = "look_header", name = "Look", keys = {
			"coverage_icon_size", "coverage_opacity", "coverage_show_timer", "coverage_plain_icon", "coverage_dots", "coverage_dot_size", "coverage_dot_outline", "coverage_dot_shape", "coverage_dot_position", "coverage_dots_missing_only", "coverage_font", "coverage_hide_border",
		}, names = { coverage_font = "Text Size", coverage_hide_border = "Hide Background" } },
		{ header = "behaviour_header", name = "Behavior", keys = {
			"coverage_hide_covered", "coverage_free", "coverage_vertical", "coverage_click_through",
		} },
		{ header = "position_header", name = "Position", keys = { "coverage_move" }, names = { coverage_move = "Move the Coverage List" } },
	})
	cov.coverage_free.desc = "Every watched totem gets its own spot and size (right-click a totem in Totems to Watch for its size)."
		.. " Use Move below or ALT+drag to move the icons. Turn this off to group them in a row or column, with one icon for each element."
end

-- (3.0.9.24, #38, MozartXD on Discord) Party Buff Tracker > Nameplate Buffs: your totems' buffs on friendly players'
-- nameplates, out in the world (ShamanPower_PartyRange.lua SP.PlateBuffs). Settings: opt.plateBuffs.
do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	local function O()
		SP:EnsureProfileTable("plateBuffs")
		return SP.opt.plateBuffs
	end
	local function Off() return not (SP.opt.plateBuffs and SP.opt.plateBuffs.enabled == true) end
	local function Changed(what) if SP.PlateBuffsChanged then SP:PlateBuffsChanged(what) end end
	pages.platebuffs_section = {
		order = 14.3, type = "group", name = "Nameplate Buffs",
		args = {
			platebuffs_desc = { order = 1, type = "description",
				name = "Your totems' buffs as small icons on each friendly player's nameplate. A missing icon: they're out"
					.. " of that totem's range. Out in the world only: WoW keeps friendly nameplates to itself in dungeons"
					.. " and raids. WoW's friendly nameplates need to be on." },
			platebuffs_module_missing = { order = 2, type = "description",
				name = "|cffffa040This module is not loaded, so nothing on this page does anything right now. Enable the ShamanPower [Party Totem Range] addon in the AddOns list and /reload.|r",
				hidden = function() return SP.PartyRangeLoaded and true or false end },
			platebuffs_enabled = { order = 3, type = "toggle", width = "full",
				name = "Show Your Totem Buffs On Friendly Nameplates",
				desc = "Only buffs from your own totems.",
				get = function() return not Off() end,
				set = function(_, v) O().enabled = v and true or false; Changed("show") end },
			platebuffs_position = { order = 4, type = "select", width = 1.2, name = "Position",
				desc = "Where the icons sit on the nameplate.",
				values = { above = "Above The Name", left = "Left Of The Bar", right = "Right Of The Bar" },
				sorting = { "above", "left", "right" },
				disabled = Off,
				get = function() return O().position or "above" end,
				set = function(_, v) O().position = v; Changed("position") end },
			platebuffs_size = { order = 5, type = "range", width = 1.2, name = "Icon Size", min = 10, max = 40, step = 1,
				disabled = Off,
				get = function() return O().size or 18 end,
				set = function(_, v) O().size = v; Changed("size") end },
		},
	}
end

-- Party Buff Tracker > Party Strip: one marker per party member for each totem buff
-- picked in the Totems row (ShamanPower_Config TTIcons.lua draws it), on screen with or
-- without that totem down (ShamanPower_PartyRange draws it). Settings in the profile:
-- opt.partyStrip (defaults in ShamanPowerValues).
do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	local function O()
		SP:EnsureProfileTable("partyStrip")
		return SP.opt.partyStrip
	end
	local function On() return SP.opt.partyStrip and SP.opt.partyStrip.enabled == true or false end
	local function Off() return not On() end
	local function Changed(what)
		if SP.PartyStripSettingChanged then SP:PartyStripSettingChanged(what) end
	end
	-- how many totems the strip shows (picked and learned), and how many are picked
	local function Counts()
		if not SP.PartyStripCounts then return 0, 0 end
		return SP:PartyStripCounts()
	end
	local function Shown() return (Counts()) end
	local function Picked() return select(2, Counts()) end
	-- two or more totems in one strip: each line's icon is its label
	local function SharedLines() return Shown() > 1 and not O().breakUp end
	pages.partystrip_section = {
		order = 14.2, type = "group", name = "Party Strip",
		args = {
			partystrip_desc = {
				order = 1, type = "description",
				name = "A small strip with one marker for each party member, for each totem buff you pick. It stays on"
					.. " screen even when that totem is not down, so you always see who has your buff. A filled dot in their"
					.. " class color: they have it. A red circle with a slash: they are missing it.",
			},
			partystrip_module_missing = {
				order = 2, type = "description",
				name = "|cffffa040This module is not loaded, so nothing on this page does anything right now. Enable the ShamanPower [Party Totem Range] addon in the AddOns list and /reload.|r",
				hidden = function() return SP.PartyRangeLoaded and true or false end,
			},
			partystrip_enabled = {
				order = 3, type = "toggle", width = "full",
				name = "Enable Party Strip",
				desc = "Show the Party Strip while you are in a group. In a raid it shows your own party.",
				get = function() return On() end,
				set = function(_, val)
					O().enabled = val and true or false
					Changed("show")
				end,
			},
			-- the Totems row: the settings window draws it (TTIcons.lua); the text is what a search finds
			partystrip_totems = {
				order = 4, type = "description", width = "full",
				name = "Click a totem to show or hide it on the strip. Strength of Earth, Windfury, Mana Spring and every"
					.. " other totem that gives your party a buff.",
				hidden = function() return Off() or not SP.PartyStripTotems end,
			},
			partystrip_none_note = {
				order = 5, type = "description",
				name = function()
					local _, picked = Counts()
					if picked > 0 then
						return "|cffffa040The totems you picked show on the strip once you learn them.|r"
					end
					return "|cffffa040Pick a totem above to show the strip.|r"
				end,
				hidden = function() return Off() or not SP.PartyStripCounts or Shown() > 0 end,
			},
			partystrip_breakup = {
				order = 6, type = "toggle", width = "full",
				name = "Separate Strip for Each Totem",
				desc = "Give each totem you picked a strip of its own, instead of one line each in a single strip. Each"
					.. " strip has its own box in Unlock UI: drag it anywhere, and the mouse wheel over it sets that strip's"
					.. " size. They start one under the other. With one totem picked it keeps its own strip, spot and size.",
				-- (shown while it is on, so it can be turned off, whatever is picked)
				hidden = function() return Off() or (not O().breakUp and Picked() < 2) end,
				get = function() return O().breakUp == true end,
				set = function(_, val)
					O().breakUp = val and true or false
					Changed("breakup")
				end,
			},
			partystrip_onlydown = {
				order = 6.5, type = "toggle", width = "full",
				name = "Only While The Totem Is Down",
				desc = "A totem's line shows only while you have that totem down, and goes when it is not. Off: the line"
					.. " stays on screen whether the totem is down or not, so you always see who has your buff.",
				hidden = Off,
				get = function() return O().onlyDown == true end,
				set = function(_, val)
					O().onlyDown = val and true or false
					Changed("totems")
				end,
			},
			partystrip_reports_note = {
				order = 7, type = "description",
				name = "|cffffa040Windfury: each party member's own ShamanPower (or the Windfury WeakAura) reports it. Anyone who doesn't report it shows a gray question mark.|r",
				hidden = function()
					return Off() or not (SP.PartyStripWatchesReports and SP:PartyStripWatchesReports())
				end,
			},
			partystrip_combat_note = {
				order = 8, type = "description",
				name = "It keeps working in fights and in dungeons. A change made here during a fight shows when the fight ends.",
				hidden = Off,
			},
			partystrip_icon = {
				order = 9, type = "toggle", width = 1.0,
				name = "Show Totem Icon",
				desc = "The totem's icon at the start of the strip. It is grayed out while you have no such totem down.",
				hidden = function() return Off() or SharedLines() end,
				get = function() return O().showIcon == true end,
				set = function(_, val)
					O().showIcon = val and true or false
					Changed("layout")
				end,
			},
			partystrip_icon_note = {
				order = 10, type = "description",
				name = "With more than one totem, each line starts with its totem's icon so you can tell them apart. An"
					.. " icon is grayed out while you have no such totem down.",
				hidden = function() return Off() or not SharedLines() end,
			},
			partystrip_names = {
				order = 11, type = "toggle", width = 1.0,
				name = "Show Names",
				desc = "Each party member's name, in their class color, next to their marker (once, by the first totem).",
				hidden = Off,
				get = function() return O().showNames == true end,
				set = function(_, val)
					O().showNames = val and true or false
					Changed("layout")
				end,
			},
			partystrip_layout = {
				order = 12, type = "select", width = 1.0,
				name = "Layout",
				desc = "In a Row: party members side by side, one line for each totem. In a Column: party members one above"
					.. " the other, one column for each totem.",
				hidden = Off,
				values = { row = "In a Row", column = "In a Column" },
				sorting = { "row", "column" },
				get = function() return (O().layout == "column") and "column" or "row" end,
				set = function(_, val)
					O().layout = (val == "column") and "column" or "row"
					Changed("layout")
				end,
			},
			partystrip_size = {
				order = 13, type = "range", width = 1.0, isPercent = true,
				name = "Size",
				desc = function()
					if O().breakUp then
						return "How big the strips are. This sets every strip; in Unlock UI the mouse wheel over a strip"
							.. " sets that one."
					end
					return "How big the strip is."
				end,
				min = 0.5, max = 3, step = 0.05,
				hidden = Off,
				get = function() return tonumber(O().scale) or 1 end,
				set = function(_, val)
					O().scale = val
					Changed("scale")
				end,
			},
			partystrip_opacity = {
				order = 14, type = "range", width = 1.0, isPercent = true,
				name = "Background Opacity",
				desc = "How solid the strip's background is. The markers and names always stay fully visible.",
				min = 0, max = 1, step = 0.05,
				hidden = Off,
				get = function() return tonumber(O().bgOpacity) or 0.8 end,
				set = function(_, val)
					O().bgOpacity = val
					Changed("panel")
				end,
			},
			partystrip_move = {
				order = 15, type = "execute", width = 1.4,
				name = function()
					if O().breakUp and Shown() > 1 then return "Move the Party Strips" end
					return "Move the Party Strip"
				end,
				desc = "Drag the strip where you want it, then press Done to come back here. Unlock UI moves it too.",
				hidden = function() return Off() or not SP.UnlockModuleFrames end,
				func = function() SP:UnlockModuleFrames("partystrip") end,
			},
		},
	}
	SP.OrderSettingsBands(pages.partystrip_section, {
		{ keys = { "partystrip_desc", "partystrip_module_missing" } },
		{ keys = { "partystrip_enabled", "partystrip_combat_note" } },
		{ header = "totems_header", name = "Totems", keys = {
			"partystrip_totems", "partystrip_none_note", "partystrip_breakup", "partystrip_onlydown", "partystrip_reports_note",
		} },
		{ header = "look_header", name = "Look", keys = {
			"partystrip_icon", "partystrip_icon_note", "partystrip_names", "partystrip_layout", "partystrip_size", "partystrip_opacity",
		} },
		{ header = "position_header", name = "Position", keys = { "partystrip_move" } },
	})
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[pages.partystrip_section.args.partystrip_totems] = "stripTotems"
end

-- Drop All has its own tab, separate from the order of the visible buttons.
do
	local SP = ShamanPower
	local buttons, pages = SP.options.args.buttons.args, SP.options.args.fluffy.args
	local bar = buttons.auto_button
	local keys = { "show_dropall", "dropall_totem_sets", "dropall_totem_sets_sync", "dropall_totem_sets_adopt",
		"drop_order_header", "drop_order_1", "drop_order_2", "drop_order_3", "drop_order_4",
		"exclude_from_drop_all_header", "exclude_earth", "exclude_fire", "exclude_water", "exclude_air" }
	for key in pairs(bar.args) do
		if key:match("^exclude_.*_empty_note$") then keys[#keys + 1] = key end
	end
	buttons.dropall_section = { order = 3.1, type = "group", name = "Drop All", args = {}, disabled = bar.disabled }
	SP.MoveSettingsOptions({ "buttons", "auto_button" }, { "buttons", "dropall_section" }, keys)
	bar.name = "Totem Bar"
	bar.args.auto_desc.name = "Configure the totem bar and its flyout menus."
	bar.args.auto_enable.name = "Enable Totem Bar"
	bar.args.show_cooldown_bar = nil -- the identical toggle stays on Cooldown Bar > Items
	SP.SettingsPathAliases["buttons/auto_button/show_cooldown_bar"] = {
		"fluffy", "cdbar_items_section", "show_cooldown_bar",
	}
	-- A15 (3.0.8): the Bar tab is the Totem Bar's icon page (ShamanPower_Config TotemBarIcons.lua): a
	-- Buttons row (each element, Drop All and, on TBC Anniversary, Earth Shield: click on / off the bar,
	-- right-click its settings, drag an element to its place on the bar) and the Totems rows (every
	-- totem, a line per element: click in / out of its flyout, right-click its settings). Items, Order,
	-- Drop All and Flyouts are no tabs any more: their rows are clicks, a drag or lines in the menus
	-- (the old groups stay as their holders, unreached; their addresses land here). The Earth Shield
	-- flyout rows are in Earth Shield's menu (how flyouts open stays on Clicks).
	do
		local items = pages.totembar_items_section.args
		SP.MoveSettingsOptions({ "fluffy", "totembar_items_section" }, { "buttons", "auto_button" }, { "totembar_hide_unlearned" })
		local hu = bar.args.totembar_hide_unlearned
		if hu then
			local previous = hu.hidden
			hu.hidden = function(info)
				if NativeTotemBarSelected() then return true end   -- (Blizzard's own buttons are on screen)
				if type(previous) == "function" then return previous(info) end
				return previous
			end
		end
		items.totembar_desc = nil
		bar.args.auto_desc = nil   -- (the rows' captions say what to do)
		bar.args.show_es_flyout, bar.args.es_flyout_filter = nil, nil
		-- what a search finds in the two rows (they draw themselves, so this text is never shown): every
		-- button, every totem and every word their right-click menus draw, the old tabs' rows included
		local BUTTONS_SEARCH = "Buttons: Earth, Fire, Water, Air, Drop All, Earth Shield. Drop All Icon, Next Totem, Pick an Icon. Show Earth Totem, Show Fire Totem,"
			.. " Show Water Totem, Show Air Totem, Show Earth Shield, Show Drop All Button: click a button to show or hide it on"
			.. " the bar, right-click it for its settings, drag an element to change its place on the bar (Button Order, 1st"
			.. " Button, 2nd Button, 3rd Button, 4th Button, Totem Bar Order). Drop All: 1st, 2nd, 3rd, 4th, Not Dropped (Drop"
			.. " All Order, 1st in Drop All Order, Exclude from Drop All, Exclude Earth, Exclude Fire, Exclude Water, Exclude"
			.. " Air). Drop Order. Blizzard Totem Sets: Drop All Casts Call of the Elements, Call of the Elements Follows My"
			.. " Assignments, My Assignments Follow Blizzard's Totem Bar. Earth Shield: Flyout, Show Earth Shield Flyout,"
			.. " Players In The Flyout, Earth Shield Flyout Filter, Tanks, Healers, Damage, Warriors, Paladins, Hunters,"
			.. " Rogues, Priests, Shamans, Mages, Warlocks, Druids, Everyone; Running Out, Running Out At. Keybind: Button Key,"
			.. " Flyout Key, Set Keys In Keybind Mode. Hide This Button, Show This Button, Reset This Button."
		local TOTEMS_SEARCH = "Totems in the Flyouts: every totem, a line per element (Earth Totems, Fire Totems, Water"
			.. " Totems, Air Totems): click a totem to show or hide it in its flyout (Totem Flyouts, which totems appear in the"
			.. " flyout menus), right-click it for its settings. Pulse Bar, Pulse Flash (Only Show Pulse Bars for Specific"
			.. " Totems, Only Show Pulse Flash for Specific Totems), Counts As Temporary (Totems That Count as Temporary, Put"
			.. " Your Usual Totem Back), Keybind, Its Key, Copy Settings, Paste Settings, Copy Settings To, All Totems, Hide"
			.. " From The Flyout, Show In The Flyout, Quick Totem, Not a Quick Totem, Quick Totem 1, Quick Totem 2, Reset This"
			.. " Totem. Strength of Earth, Stoneskin, Tremor, Earthbind,"
			.. " Stoneclaw, Earth Elemental, Totem of Wrath, Searing, Magma, Fire Nova, Flametongue, Frost Resistance, Fire"
			.. " Elemental, Mana Spring, Healing Stream, Mana Tide, Poison Cleansing, Disease Cleansing, Fire Resistance,"
			.. " Windfury, Grace of Air, Wrath of Air, Tranquil Air, Grounding, Nature Resistance, Windwall, Sentry."
		local BUTTONS_SEARCH_RECALL = BUTTONS_SEARCH .. " Totemic Call, Totemic Recall: Bar (Cooldown Bar or Totem Bar), its"
			.. " settings, the same as on the Cooldown Bar page."
		bar.args.tb_buttons = { type = "description", width = "full", name = " ", desc = function()
			return (SP:RecallOnTotemBarPage() or SP:CallOnTotemBarPage()) and BUTTONS_SEARCH_RECALL or BUTTONS_SEARCH
		end }
		bar.args.tb_totems = { type = "description", width = "full", name = " ", desc = TOTEMS_SEARCH }
		bar.args.tb_flyouts_note = { type = "description", width = "full",
			name = "|cffffa040Totem flyouts are turned off (Show Totem Flyouts), so a click on a totem has no effect until you"
				.. " turn them on.|r",
			hidden = function() return NativeTotemBarSelected() or SP.opt.showTotemFlyouts ~= false end }
		SP.OptionCustomRow = SP.OptionCustomRow or {}
		SP.OptionCustomRow[bar.args.tb_buttons] = "tbButtons"
		SP.OptionCustomRow[bar.args.tb_totems] = "tbTotems"
		-- the old tabs' addresses (settings links, patch notes, search paths kept in old notes) open this tab
		for _, old in ipairs({ "fluffy/totembar_items_section", "fluffy/totembar_order_section", "fluffy/totemflyouts_section",
			"buttons/dropall_section" }) do
			SP.SettingsPathAliases[old] = { "buttons", "auto_button" }
		end
	end
	-- (3.0.9.9, A90) Call Flyout on Drop All (WoW: Forever; ShamanPowerTotemSets.lua). (3.0.9.12, A98) here, under the three
	-- Call lines of the Buttons row, from Totem Bar > Clicks: the same switch and saved setting
	bar.args.call_flyout = {
		type = "toggle", width = "full",
		name = "Call Flyout on Drop All",
		desc = function()
			-- (3.0.9.24, Klown: "I can not toggle this on and idk why") why it can't change right now, when it can't
			local why
			if not (SP.HasTotemSets and SP:HasTotemSets()) then why = "You haven't learned a Call yet."
			elseif SP:FlyoutBoxMode() then why = "Blizzard-Style Flyout Arrows is on."
			elseif not SP.opt.showTotemFlyouts then why = "Show Totem Flyouts is off."
			elseif SP.CallBarsMain and SP:CallBarsMain() then why = "Show Extra Totem Bars is on, so each Call has its own Drop All."
			end
			-- (3.0.9.26, A158-A160) with Drop All Casts Call of the Elements off too: the Call's totems one per click
			return "Drop All opens a flyout of your other Calls, like the totem flyouts: on hover, or on right-click with Flyout"
				.. " Requires Right-Click on (then a right-click on Drop All doesn't cast Totemic Recall). Open Call Flyout in"
				.. " Drop All's right-click menu picks Hover, Right-Click or Shift+Click for it alone. Pick a Call and Drop All"
				.. " casts it from then on, and your four totems follow it: a totem you pick in an element's flyout becomes that"
				.. " Call's totem. With Drop All Casts Call of the Elements off, Drop All drops the Call's totems one per click"
				.. " instead, and the flyout shows all three Calls (Highlight My Call in Drop All's right-click menu lights yours)."
				.. " Call of the Elements stays as it is meanwhile."
				.. " Works in fights too. Right-click a Call in the flyout to pick its four totems. Not with Blizzard-Style"
				.. " Flyout Arrows. Change it out of combat." .. (why and ("\n\nCan't change right now: " .. why) or "")
		end,
		hidden = function() return not SPCompat.FOREVER end,
		disabled = function()
			return not (SP.HasTotemSets and SP:HasTotemSets()) or SP:FlyoutBoxMode() or not SP.opt.showTotemFlyouts
				or (SP.CallBarsMain and SP:CallBarsMain() ~= nil)   -- (3.0.9.24: it does nothing while extra bars show)
		end,
		get = function() return SP.opt.dropAllCallFlyout == true end,
		set = function(_, value)
			if InCombatLockdown() then print("|cff0070ddShamanPower:|r Call Flyout on Drop All changes out of combat.") return end
			if SP.SetCallFlyout then SP:SetCallFlyout(value) end
		end,
	}
	-- (3.0.9.14, mockups A109 + A110) Quick Totems (ShamanPowerQuickTotems.lua): the switch, where they go, their size and
	-- keys. Which totems: each totem's right-click menu in the Totems rows above (Quick Totem). Out of combat, as the bar.
	-- (Their band: ShamanPowerPageLayouts.lua, which lays this page out last.)
	do
		local function quickOff() return not SP.opt.quickTotems or InCombatLockdown() end
		local function changed() if SP.QuickTotemsChanged then SP:QuickTotemsChanged() end end
		bar.args.quick_desc = { type = "description", width = "full", fontSize = "medium",
			name = "Up to two small buttons at each element's corners, each dropping a totem of that element in one click. Pick"
				.. " them in a totem's right-click menu above (Quick Totem). Your main totem stays as it is." }
		bar.args.quick_on = { type = "toggle", width = "full", name = "Show Quick Totems",
			desc = "Shows the totems you picked as Quick Totem 1 and 2 at each element's corners. While one of them is down it"
				.. " lights up in its element's color with its time left; while it cools down it shows its seconds. Change it out of combat.",
			disabled = function() return InCombatLockdown() end,
			get = function() return SP.opt.quickTotems == true end,
			set = function(_, v) SP.opt.quickTotems = v and true or false; changed() end }
		bar.args.quick_style_note = { type = "description", width = "full",
			name = "|cffffa040Quick Totems show on the Normal, TotemTimers, Single Totem and Dynamic (PvP) styles, with Totem Rows"
				.. " off. The bar's style or Totem Rows hides them now.|r",
			hidden = function() return not SP.opt.quickTotems or not SP.QuickTotemsStyleOK or SP:QuickTotemsStyleOK() end }
		bar.args.quick_where = { type = "select", width = 1.0, name = "Where",
			values = { auto = "Auto", above = "Above", below = "Below", left = "Left", right = "Right" },
			sorting = { "auto", "above", "below", "left", "right" },
			desc = "Auto: the side away from your flyouts (below a bar whose flyouts open up), so they never meet a flyout."
				.. " Duration bars, pulse timers and time text on their side move out past them. Picked on the flyout's side,"
				.. " they keep room for the flyout tab, so nothing moves when a fight starts.",
			disabled = quickOff,
			get = function() return SP.opt.quickTotemSide or "auto" end,
			set = function(_, v) SP.opt.quickTotemSide = v; changed() end }
		bar.args.quick_size = { type = "range", width = 1.0, name = "Size", min = 0.3, max = 0.6, step = 0.01, isPercent = true,
			desc = "Their size, as a share of the totem button: at half (50%), two fit across it.",
			disabled = quickOff,
			get = function() return SP.opt.quickTotemSize or 0.5 end,
			set = function(_, v) SP.opt.quickTotemSize = v; changed() end }
		bar.args.quick_keys = { type = "toggle", width = 1.0, name = "Show Their Keys",
			desc = "Each quick totem's key in its corner: the key you set on it in Keybind Mode, or its spell's key on your"
				.. " action bars (the order Keybind Shown picks). Set their keys in Keybind Mode, like every button.",
			disabled = quickOff,
			get = function() return SP.opt.quickTotemKeys ~= false end,
			set = function(_, v) SP.opt.quickTotemKeys = v and true or false; changed() end }
	end
	SP.OrderSettingsBands(bar, {
		{ keys = { "auto_enable" } },
		{ header = "buttons_header", name = "Buttons", keys = { "tb_buttons", "call_flyout", "totembar_hide_unlearned" } },
		{ header = "flyouts_header", name = "Totems in the Flyouts", keys = {
			"show_totem_flyouts", "tb_flyouts_note", "tb_totems",
		} },
		{ header = "position_header", name = "Position", keys = { "unlock_totem_bar" },
			names = { unlock_totem_bar = "Move the Totem Bar" } },
	})
	SP.OrderSettingsBands(buttons.dropall_section, {
		{ keys = { "show_dropall" } },
		{ header = "sets_header", name = "Blizzard Totem Sets", keys = {
			"dropall_totem_sets", "dropall_totem_sets_sync", "dropall_totem_sets_adopt",
		} },
		{ header = "drop_order_header", name = "Drop All Order", keys = {
			"drop_order_1", "drop_order_2", "drop_order_3", "drop_order_4",
		} },
		{ header = "exclude_from_drop_all_header", name = "Exclude from Drop All", keys = {
			"exclude_earth", "exclude_earth_empty_note", "exclude_fire", "exclude_fire_empty_note",
			"exclude_water", "exclude_water_empty_note", "exclude_air", "exclude_air_empty_note",
		} },
	})
	pages.totembar_order_section.name = "Button Order"
	for i, ordinal in ipairs({ "1st", "2nd", "3rd", "4th" }) do
		buttons.dropall_section.args["drop_order_" .. i].name = ordinal .. " in Drop All Order"
		pages.totembar_order_section.args["totem_bar_order_" .. i].name = ordinal .. " Button"
	end
end

-- The loadout editor rebuilds its args after every edit. Rehome these same
-- three objects after each rebuild, not just on the first settings load.
do
	local SP = ShamanPower
	local bar = SP.options.args.fluffy.args.loadoutbar_section
	PlaceLoadoutBarOptions = function()
		SP.MoveSettingsOptions({ "buttons", "loadouts_section" }, { "fluffy", "loadoutbar_section" }, {
			"show_bar", "move_bar", "move_hint",
		})
		local args = bar.args
		if args.show_bar then args.show_bar.order = 2001 end
		if args.move_bar then args.move_bar.order, args.move_bar.name = 5001, "Move" end
		if args.move_hint then
			args.move_hint.order = 5003
			args.move_hint.name = "ALT+drag moves the loadout button while Lock Position is off. Move works either way."
		end
	end
	PlaceLoadoutBarOptions()
	SP.OrderSettingsBands(bar, {
		{ keys = { "loadoutbar_desc" } },
		{ keys = { "show_bar" } },
		{ header = "look_header", name = "Look", keys = {
			"loadoutbar_scale", "loadoutbar_opacity", "loadoutbar_hidenames", "loadoutbar_showtotems",
		} },
		{ header = "behaviour_header", name = "Behavior", keys = { "loadoutbar_clickcycle", "loadoutbar_noflyout" } },
		{ header = "position_header", name = "Position", keys = { "move_bar", "loadoutbar_locked", "move_hint" },
			names = { move_bar = "Move the Loadout Bar", loadoutbar_locked = "Prevent Alt-Drag" } },
	})
end

do
	local SP = ShamanPower
	local page = SP.options.args.fluffy.args.cdbar_items_section
	local items = {}
	for key in pairs(page.args) do
		if key ~= "cdbar_items_desc" and key ~= "show_cooldown_bar" and key ~= "unlock_cd_bar"
			and key ~= "cdbar_shield_right_click_other" then
			items[#items + 1] = key
		end
	end
	table.sort(items, function(a, b) return page.args[a].order < page.args[b].order end)
	SP.OrderSettingsBands(page, {
		{ keys = { "cdbar_items_desc" } },
		{ keys = { "show_cooldown_bar" } },
		{ header = "items_header", name = "Buttons to Show", keys = items },
		{ header = "shield_button_header", name = "Shield Button", keys = { "cdbar_shield_right_click_other" } },
		{ header = "position_header", name = "Position", keys = { "unlock_cd_bar" },
			names = { unlock_cd_bar = "Move (unlock bar)" } },
	})
end

-- General > Custom Sounds (3.0.9.20, LuVaN, Dibul and others on Discord; the owner named the tab: "Sounds" would
-- read as where every volume is set): the player's own sound files (ShamanPowerMedia.lua), each added once under
-- the name they choose, then in every sound list ShamanPower has. Not "Sounds": no volume here.
do
	local SP = ShamanPower
	local settings = SP.options.args.settings.args
	local FOLDER = SP.CUSTOM_SOUND_DIR and SP.CUSTOM_SOUND_DIR:gsub("\\$", "") or "Interface\\AddOns\\ShamanPower_MySounds"
	local typedFile, typedName, said = "", "", nil
	local function redraw()
		if SP.RefreshConfig then SP:RefreshConfig() end
	end
	-- (the settings window keeps gold and strips other colors: Tree.lua KEEP_COLORS) a problem in gold
	local STATE = {
		found = "Found",
		missing = "|cffffd200Not found:|r check the file name. Just put the file in the folder? Close WoW and start it again.",
		unknown = "|cffffd200Your game sound is off,|r so the file can't be checked.",
		taken = "|cffffd200Another addon has a sound with this name:|r remove this one and add it again with another name.",
		reload = "|cffffd200The new file plays from your next /reload.|r",
	}
	local yours = { order = 3, type = "group", inline = true, name = "Your Sounds", args = {},
		hidden = function() return #SP:CustomSounds() == 0 end }
	local function rebuild()
		local args = {}
		for i, e in ipairs(SP:CustomSounds()) do
			local name = e.name
			args["s" .. i] = { order = i, type = "description", width = "full", fontSize = "medium",
				name = function()
					local st = SP.customSoundState and SP.customSoundState[name]
					return name .. " (" .. e.file .. ")" .. (st and STATE[st] and ("   " .. STATE[st]) or "")
				end }
			args["p" .. i] = { order = i + 0.1, type = "execute", width = 0.75, name = "Play",
				desc = "Plays " .. name .. " the way a sound list plays it.",
				disabled = function()
					local st = SP.customSoundState and SP.customSoundState[name]
					return st ~= "found" and st ~= "unknown"
				end,
				func = function() SP:PlaySoundWithVolume(SP:GetSoundFile(name), nil, true) end }
			args["r" .. i] = { order = i + 0.2, type = "execute", width = 0.75, name = "Remove",
				desc = "Takes " .. name .. " off this list. It leaves the sound lists at your next /reload; a setting that"
					.. " picked it plays Raid Warning from then on. The file in the folder stays.",
				func = function()
					for j, x in ipairs(SP:CustomSounds()) do
						if x == e then SP:RemoveCustomSound(j) break end
					end
					said = "Removed " .. name .. ". It leaves the sound lists at your next /reload."
					rebuild()
					redraw()
				end }
		end
		yours.args = args
	end
	SP.RebuildCustomSoundRows = rebuild
	if SP.RegisterCustomSounds then hooksecurefunc(SP, "RegisterCustomSounds", rebuild) end

	settings.settings_customsounds = { type = "group", name = "Custom Sounds", order = 2.95, args = {
		cs_desc = { order = 0, type = "description", fontSize = "medium",
			name = "Use your own sound files anywhere ShamanPower lets you pick a sound. Add as many as you like,"
				.. " each under the name you choose." },
		folder = { order = 1, type = "group", inline = true, name = "Put Your Sounds in Their Folder", args = {
			about = { order = 1, type = "description", width = "full",
				name = "Make a folder called |cffffffffShamanPower_MySounds|r in your AddOns folder, next to the"
					.. " ShamanPower folder, and put your |cffffffff.ogg|r or |cffffffff.mp3|r files in it."
					.. " ShamanPower's updates never touch that folder." },
			path = { order = 2, type = "input", width = "full", name = "Folder",
				desc = "Click Copy Folder Path, or click the box and press Ctrl+A then Ctrl+C.",
				get = function() return FOLDER end,
				set = function() end },   -- read-only: the box always shows the folder
			copy = { order = 3, type = "execute", width = "full", name = "Copy Folder Path",
				desc = "Opens a small box with the folder path selected: press Ctrl+C to copy it.",
				func = function()
					SP:ShowSPDialog({ key = "customSoundsFolder", title = "Custom Sounds Folder",
						text = "The path is selected: press |cffFFD100Ctrl+C|r to copy it.", editText = FOLDER })
				end },
			restart = { order = 4, type = "description", width = "full",
				name = "|cffffd200WoW only sees new files when the game starts.|r After you put a file in the folder,"
					.. " close WoW and start it again (a /reload isn't enough)." },
		} },
		add = { order = 2, type = "group", inline = true, name = "Add a Sound", args = {
			file = { order = 1, type = "input", width = "full", name = "File Name",
				desc = "The file's name, like airhorn.ogg. In a folder inside ShamanPower_MySounds? Type the folder"
					.. " too, like voices\\airhorn.ogg.",
				get = function() return typedFile end,
				set = function(_, v) typedFile = v or "" end },
			name = { order = 2, type = "input", width = "full", name = "Name",
				desc = "What it's called in the sound lists. Leave it empty to use the file's name.",
				get = function() return typedName end,
				set = function(_, v) typedName = v or "" end },
			go = { order = 3, type = "execute", width = "full", name = "Add Sound",
				desc = "Adds the sound. From then on it's in every sound list in ShamanPower.",
				func = function()
					local ok, st = SP:AddCustomSound(typedFile, typedName)
					if not ok then
						said = "|cffffd200" .. tostring(st) .. "|r"
					else
						local mine = SP:CustomSounds()
						local name = mine[#mine].name
						typedFile, typedName = "", ""
						if st == "found" then
							said = "Added " .. name .. ". It's in every sound list now."
						elseif st == "missing" then
							said = "Added " .. name .. ", but its file isn't there. Check the file name. Just put the"
								.. " file in the folder? Close WoW and start it again."
						elseif st == "reload" then
							said = "Added " .. name .. ". It plays this file from your next /reload."
						else
							said = "Added " .. name .. ". Your game sound is off, so the file couldn't be checked."
						end
					end
					rebuild()
					redraw()
				end },
			said = { order = 4, type = "description", width = "full", fontSize = "medium",
				hidden = function() return said == nil end,
				name = function() return said or "" end },
		} },
		yours = yours,
	} }
end

-- General > Keybinds: everything about keys in one place (Look & Feel > Visibility
-- held these before). The Keybind Mode button is added by ShamanPowerKeybindMode.lua.
do
	local SP = ShamanPower
	local settings = SP.options.args.settings.args
	settings.settings_keybinds = { type = "group", name = "Keybinds", order = 2.9, args = {
		keybinds_desc = { order = 0, type = "description", name = "Bind keys to ShamanPower's buttons and choose which key the buttons show." },
	} }
	SP.MoveSettingsOptions({ "fluffy", "visibility_section" }, { "settings", "settings_keybinds" }, { "show_button_keybinds", "keybind_source" })
	local args = settings.settings_keybinds.args
	if args.show_button_keybinds then args.show_button_keybinds.order = 1 end
	if args.keybind_source then args.keybind_source.order = 2 end
	-- the owner's ask (3.0.9.1), in his words: a key keeps casting with its icon turned off (SP:KeyOnlyButton)
	args.keybinds_work_when_off = { order = 3, type = "toggle", width = "full",
		name = "Keybinds Still Work Even If Icon Is Turned Off",
		desc = "A key you bound keeps casting after you turn its icon off: turn the shield off on the Cooldown Bar and its"
			.. " key still casts your shield. Pick the places below. Off: a key does nothing while its icon is off.",
		get = function() return SP.opt.keybindsWorkWhenOff == true end,
		set = function(_, v)
			if v then SP.opt.keybindsWorkWhenOff = true else SP.opt.keybindsWorkWhenOff = nil end
			SP:SetupKeybindings()   -- (out of combat; in a fight it runs as the fight ends)
		end }
	-- one switch per place, shown with the main switch on (on unless turned off: SP:KeysWhenOff)
	local function place(order, key, name, desc)
		args["keys_when_off_" .. key] = { order = order, type = "toggle", width = "full", name = name, desc = desc,
			hidden = function() return SP.opt.keybindsWorkWhenOff ~= true end,
			get = function() return SP.opt["keysOff" .. key] ~= false end,
			set = function(_, v)
				if v then SP.opt["keysOff" .. key] = nil else SP.opt["keysOff" .. key] = false end
				SP:SetupKeybindings()
			end }
	end
	place(3.1, "TotemBar", "Totem Bar", "Its four totem buttons, Drop All and Earth Shield.")
	place(3.2, "Flyouts", "Totem Flyouts", "A totem you took out of its flyout (Totem Bar > Bar > Totems in the Flyouts) that has a key from Keybind Mode.")
	place(3.3, "Cdbar", "Cooldown Bar", "Its items (your shield, Totemic Call, Nature's Swiftness, Mana Tide, Bloodlust or Heroism, the weapon imbue),"
		.. " and the shields and imbues in their flyouts.")
	-- (3.0.9.20, a player's ask) the hover key (ShamanPower.lua UpdateFlyoutHoverKeys): set with Set Key right under it
	-- (ShamanPowerKeybindMode.lua flyout_hover_set, the owner's ask) or in WoW's Key Bindings
	args.flyout_hover_key = { order = 4, type = "description", width = "full", fontSize = "medium",
		name = function()
			-- (the owner's wording: "drop mouse overed totem", spelled right)
			local k = GetBindingKey("SHAMANPOWER_FLYOUT_HOVER")
			return "Drop Moused-Over Totem" .. (k and ("  |cffFFD100" .. k .. "|r") or "")
		end }
	-- (3.0.9.24, #24, the owner's ask 12-09, his name) the pop-out key (ShamanPower:PopOutKey), drawn as a key box as
	-- Drop Moused-Over Totem is (ShamanPowerKeybindMode.lua); set, it takes over from middle-click
	args.popout_hover_key = { order = 4.5, type = "description", width = "full", fontSize = "medium",
		name = function()
			local k = GetBindingKey("SHAMANPOWER_POPOUT_HOVER")
			return "Rebind Middle-Click Pop-Out" .. (k and ("  |cffFFD100" .. k .. "|r") or "")
		end }
	-- (3.0.9.24, #42) each Totem Wheel's key (ShamanPowerWheel.lua), drawn as a key box (ShamanPowerKeybindMode.lua)
	for w = 1, 4 do
		args["wheel_key_" .. w] = { order = 4.6 + w / 100, type = "description", width = "full", fontSize = "medium",
			name = function()
				local k = GetBindingKey("SHAMANPOWER_WHEEL" .. w)
				return "Totem Wheel " .. w .. (k and ("  |cffFFD100" .. k .. "|r") or "")
			end }
	end
	-- (3.0.9.24, #51, Dumb on Discord: "get the flyout menu open and then press 1->4") ShamanPower.lua FLYOUT_NUM_BIND
	args.flyout_number_keys = { order = 4.7, type = "toggle", width = "full", name = "Number Keys In Open Flyouts",
		desc = function()
			local d = "While a totem flyout is open, 1, 2, 3... drop its totems in order. The same keys in every flyout, in fights too."
			if SP.FlyoutBoxMode and SP:FlyoutBoxMode() then d = d .. "\n\n|cffffa040Can't change right now: not with Blizzard-Style Flyout Arrows.|r" end
			return d
		end,
		disabled = function() return SP.FlyoutBoxMode and SP:FlyoutBoxMode() or false end,
		get = function() return SP.opt.flyoutNumberKeys == true end,
		set = function(_, v)
			if v then SP.opt.flyoutNumberKeys = true else SP.opt.flyoutNumberKeys = nil end
			if not InCombatLockdown() then SP:UpdateFlyoutHoverKeys() end   -- (in a fight: SetupKeybindings as it ends)
		end }
end

-- Appearance is grouped by the thing being styled, not by slider type.
do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	local function group(key, name, order)
		pages[key] = { type = "group", name = name, order = order, args = {} }
	end
	local function move(source, destination, keys)
		SP.MoveSettingsOptions({ "fluffy", source }, { "fluffy", destination }, keys)
	end
	group("totembar_appearance", "Totem Bar", 1.1)
	group("cooldownbar_appearance", "Cooldown Bar", 1.2)
	group("flyout_appearance", "Flyouts", 1.3)
	group("appearance_resets", "Shared Resets", 1.4)
	move("layout_section", "totembar_appearance", { "layout", "activeOverlayDirection", "activeOverlayDistance" })
	-- (3.0.9.22, mockup A122; Turtle on Discord 11-29, the owner 12-04) Call Bars, WoW: Forever: a bar for each Call
	-- ticked, the totem bar being the first (ShamanPowerCallBars.lua). Placeholder names until the owner picks.
	-- (the owner 12-05: "ITS OWN SECTION ABOVE TOTEM ROWS") its own section on Totem Bar > Style, right above Totem
	-- Rows (4.79)
	if SPCompat.FOREVER and isShaman then
		local ta = {}
		SP.options.args.settings.args.settings_totemMode.args.callBarsOptions = {
			order = 4.78, type = "group", inline = true, name = "Show Extra Totem Bars", args = ta,   -- (the owner's name, 12-06)
		}
		-- (the owner 12-05: "show call of elements bar" "show call of ancestors bar" and "show call of spirits bar" as 3
		-- separate toggles ... leaving elements on by default so they always have the main bar showing") a switch per Call
		local NAMES = { "Show Call of Elements Bar", "Show Call of Ancestors Bar", "Show Call of Spirits Bar" }
		local DESCS = {
			"The totem bar on Call of the Elements. Turn it off with another Call on and the totem bar goes on that Call.",
			"Call of the Ancestors' own bar: its four totems (set on Totem Bar > Bar) and its own Drop All. Move it in"
				.. " Unlock UI. No bar until you learn the Call. For the Normal and TotemTimers styles.",
			"Call of the Spirits' own bar: its four totems (set on Totem Bar > Bar) and its own Drop All. Move it in"
				.. " Unlock UI. No bar until you learn the Call. For the Normal and TotemTimers styles.",
		}
		for page = 1, 3 do
			ta["call_bars_" .. page] = {
				order = page, type = "toggle", width = "full", name = NAMES[page], desc = DESCS[page],
				disabled = function() return InCombatLockdown() end,
				get = function() return SP.CallBarTicked and SP:CallBarTicked(page) or false end,
				set = function(_, v) SP:SetCallBarTicked(page, v) end,
			}
		end
	end
	move("scale_section", "totembar_appearance", { "buffscale" })
	move("opacity_section", "totembar_appearance", { "totemBarOpacity", "totemBarFullOpacityWhenActive", "totemBarFadeNoTotem", "totemBarFadeNoTotemOpacity" })
	move("padding_section", "totembar_appearance", { "totemBarPadding" })
	move("visibility_section", "totembar_appearance", { "hide_totem_bar_frame" })
	move("layout_section", "cooldownbar_appearance", { "cdbarLayout" })
	move("scale_section", "cooldownbar_appearance", { "cooldownBarScale" })
	move("opacity_section", "cooldownbar_appearance", { "cooldownBarOpacity", "cooldownBarFullOpacityWhenActive" })
	move("padding_section", "cooldownbar_appearance", { "cooldownBarPadding" })
	move("visibility_section", "cooldownbar_appearance", { "hide_cooldown_bar_frame" })
	move("layout_section", "flyout_appearance", { "totem_flyout_direction", "cdbar_flyout_direction",
		"totem_flyout_button_size", "flyout_blizzard_arrows", "flyout_style", "flyout_frame_opacity", "flyout_arrows_always", "flyout_reset" })
	move("scale_section", "flyout_appearance", { "cooldownFlyoutButtonSize" })
	move("opacity_section", "flyout_appearance", { "totemFlyoutOpacity", "cooldownFlyoutOpacity" })
	local compact = SP.options.args.settings.args.settings_totemMode.args.compactOptions
	pages.flyout_appearance.args.compact = {
		type = "group", inline = true, name = "Compact Flyouts", args = {}, hidden = compact.hidden,
	}
	SP.MoveSettingsOptions({ "settings", "settings_totemMode", "compactOptions" },
		{ "fluffy", "flyout_appearance", "compact" }, { "compactFlyoutSize" })
	move("scale_section", "appearance_resets", { "scale_desc", "scale_reset" })
	move("opacity_section", "appearance_resets", { "opacity_desc", "opacity_reset" })
	move("padding_section", "appearance_resets", { "padding_desc", "padding_reset" })
	-- Frame Edges: one setting for both bars (and Appearance > Themes)
	local function frameEdgeRow(hiddenKey)
		return {
			type = "select", name = "Frame Edge", width = 1.0,
			desc = "Add a shadow, raised edge or thick border to the Totem Bar, Cooldown Bar and ShamanPower's panels. The same setting as Frame Edge on Appearance > Themes.",
			hidden = function() return ShamanPower.opt[hiddenKey] and true or false end,
			values = function() return (ShamanPower:FrameEdgeValues()) end,
			sorting = function() return select(2, ShamanPower:FrameEdgeValues()) end,
			get = function() return ShamanPower.opt.frameEdge or "default" end,
			set = function(_, v) ShamanPower:SetFrameEdge(v) end,
		}
	end
	pages.totembar_appearance.args.frame_edge = frameEdgeRow("hideTotemBarFrame")
	pages.cooldownbar_appearance.args.frame_edge = frameEdgeRow("hideCooldownBarFrame")
	-- Icon Shape: one per bar (and on Appearance > Themes)
	local function iconShapeRow(kind, what)
		return {
			type = "select", name = "Icon Shape", width = 1.0,
			desc = "The shape of " .. what .. ": Square, Flat (the picture's border removed), Rounded or Circle."
				.. " ShamanPower Minimal's boxes and the cooldown sweep take the same shape. The same setting as on Appearance > Themes.",
			values = function() return (ShamanPower:IconShapeValues()) end,
			sorting = function() return select(2, ShamanPower:IconShapeValues()) end,
			get = function() return ShamanPower:IconShapeOf(kind) or "default" end,
			set = function(_, v) ShamanPower:SetIconShape(v, kind) end,
		}
	end
	pages.totembar_appearance.args.icon_shape = iconShapeRow("totem", "the totem bar's icons, its flyouts, pop-outs and Drop All")
	pages.cooldownbar_appearance.args.icon_shape = iconShapeRow("cooldown", "the cooldown bar's icons and its shield and imbue flyouts")
	-- Keep Borders Square: with a shaped icon, borders follow the shape as a ring unless this is on
	local function bordersSquareRow(kind)
		return {
			type = "toggle", name = "Keep Borders Square", width = 1.0,
			desc = "With Rounded or Circle icons, borders (Element-Colored Borders, Ready Reminders' border) follow the shape. Turn this on to keep them square. One setting for every bar (and on Appearance > Themes).",
			hidden = function() local k = ShamanPower:IconShapeOf(kind); return k ~= "rounded" and k ~= "circle" end,
			get = function() return ShamanPower.opt.iconBordersSquare == true end,
			set = function(_, v) ShamanPower:SetIconBordersSquare(v) end,
		}
	end
	pages.totembar_appearance.args.icon_borders_square = bordersSquareRow("totem")
	pages.cooldownbar_appearance.args.icon_borders_square = bordersSquareRow("cooldown")
	-- Dark Icons (3.0.9.13): one switch per bar, with any Icon Shape (and on Appearance > Themes)
	local function darkRow(kind, what)
		return {
			type = "toggle", name = "Dark Icons", width = 1.0,
			desc = "A black edge and a slight dark vignette on " .. what .. "; the pictures stay as they are. Works with every"
				.. " Icon Shape. The same setting as on Appearance > Themes; the Dark theme card turns it on.",
			get = function() return ShamanPower:IconDarkOf(kind) end,
			set = function(_, v) ShamanPower:SetIconDark(v, kind) end,
		}
	end
	pages.totembar_appearance.args.icon_dark = darkRow("totem", "the totem bar's icons, its flyouts, pop-outs, Drop All and Totemic Call")
	pages.cooldownbar_appearance.args.icon_dark = darkRow("cooldown", "the cooldown bar's icons and its shield and imbue flyouts")
	-- Gradients: Bar Gradient (Totem Bar > Duration Bars) and Outline Gradient
	-- (here), one setting each with Appearance > Themes. Two-Tone adds its colors,
	-- Fade Out how much color is left at the faded end.
	local function gradientRows(args, field, name, part, desc, order, hiddenAll)
		local opt = function() return ShamanPower.opt end
		local function notKind(k) return function() return opt()[field] ~= k end end
		args[field] = {
			order = order, type = "select", name = name, desc = desc, width = 1.0,
			values = function() return (ShamanPower:GradientValues()) end,
			sorting = function() return select(2, ShamanPower:GradientValues()) end,
			get = function() return opt()[field] or "default" end,
			set = function(_, v) ShamanPower:SetGradientField(field, v) end,
		}
		if field ~= "barGradient" then args[field .. "_direction"] = {
			order = order + 0.0005, type = "select", name = part .. " Gradient Direction", width = 1.0,
			desc = (field == "outlineGradient")
				and "Where the gradient starts: from the top edge down by default, or from the bottom, the left or the right. The same setting as on Appearance > Themes."
				or "Where the gradient starts. Along the Bar follows each bar: left to right, or bottom to top on a vertical bar. The others are the same on every bar. The same setting as on Appearance > Themes.",
			hidden = function() return opt()[field] == nil end,
			values = function() return (ShamanPower:GradientDirectionValues(field)) end,
			sorting = function() return select(2, ShamanPower:GradientDirectionValues(field)) end,
			get = function() return opt()[field .. "Direction"] or "default" end,
			set = function(_, v) ShamanPower:SetGradientField(field .. "Direction", v) end,
		} end
		args[field .. "_own"] = {
			order = order + 0.001, type = "toggle", width = "full",
			name = "Start From Each " .. part .. "'s Own Color",
			desc = "On: each " .. strlower(part) .. " starts in its own color (Earth green, Fire red...) and shades into the second color. Off: every one starts in the first color.",
			hidden = notKind("two"),
			get = function() return opt()[field .. "Color1"] == nil end,
			set = function(_, v)
				if v then opt()[field .. "Color1"] = nil else opt()[field .. "Color1"] = { r = 0.25, g = 0.66, b = 0.96 } end
				ShamanPower:RefreshGradients()
			end,
		}
		args[field .. "_color1"] = {
			order = order + 0.002, type = "color", name = part .. " First Color", width = 1.0,
			hidden = function() return opt()[field] ~= "two" or opt()[field .. "Color1"] == nil end,
			get = function() local c = opt()[field .. "Color1"] or {}; return c.r or 1, c.g or 1, c.b or 1 end,
			set = function(_, r, g, b) opt()[field .. "Color1"] = { r = r, g = g, b = b }; ShamanPower:RefreshGradients() end,
		}
		args[field .. "_color2"] = {
			order = order + 0.003, type = "color", name = part .. " Second Color", width = 1.0,
			desc = "The color the gradient shades into. WoW gold by default.",
			hidden = notKind("two"),
			get = function() local c = opt()[field .. "Color2"] or {}; return c.r or 1, c.g or 0.82, c.b or 0 end,
			set = function(_, r, g, b) opt()[field .. "Color2"] = { r = r, g = g, b = b }; ShamanPower:RefreshGradients() end,
		}
		args[field .. "_fade"] = {
			order = order + 0.004, type = "range", name = part .. " Fade To", width = 1.0,
			desc = "How much of the color is left at the faded end: 0% fades right into the game world.",
			min = 0, max = 1, step = 0.01, isPercent = true,
			hidden = notKind("fade"),
			get = function() local f = opt()[field .. "Fade"]; if f == nil then return 0.15 end return f end,
			set = function(_, v) opt()[field .. "Fade"] = v; ShamanPower:RefreshGradients() end,
		}
		if hiddenAll then
			for _, k in ipairs({ "", "_direction", "_own", "_color1", "_color2", "_fade" }) do
				local row = args[field .. k]
				if row then
					local h = row.hidden
					row.hidden = function(...)
						if hiddenAll() then return true end
						if type(h) == "function" then return h(...) end
						return h
					end
				end
			end
		end
	end
	SP.GradientRows = gradientRows   -- Shield Charges' own Charge Bar Gradient (below)
	gradientRows(pages.totembar_appearance.args, "outlineGradient", "Outline Gradient", "Outline",
		"Shades the element-colored borders round each totem, and the totem bar, cooldown bar and panel borders. The same setting as Outline Gradient on Appearance > Themes.", 50)
	gradientRows(pages.totembar_duration_section.args, "barGradient", "Bar Gradient", "Bar",
		"Shades ShamanPower's bars: duration and pulse bars, the cooldown bar's progress bars and Ready Reminders' bar (never Shield Charges). The same setting as Bar Gradient on Appearance > Themes.", 2.07)
	-- Bar Gradient's direction, one per kind of bar (and on Appearance > Themes)
	local function barDirectionRow(area, name, what, order, hiddenExtra)
		return {
			order = order, type = "select", name = name, width = 1.0,
			desc = "Where the gradient starts on " .. what .. ". Along the Bar follows each bar: left to right, or bottom to top on a vertical bar. Shown when Bar Gradient (Totem Bar > Duration Bars or Appearance > Themes) is not Flat.",
			hidden = function() return ShamanPower.opt.barGradient == nil or (hiddenExtra and hiddenExtra()) or false end,
			values = function() return (ShamanPower:GradientDirectionValues("barGradient")) end,
			sorting = function() return select(2, ShamanPower:GradientDirectionValues("barGradient")) end,
			get = function() return ShamanPower:BarGradientDirection(area) end,
			set = function(_, v) ShamanPower:SetBarGradientDirection(area, v) end,
		}
	end
	SP.BarDirectionRow = barDirectionRow   -- Ready Reminders adds its own
	local dargs = pages.totembar_duration_section.args
	dargs.barGradient_dir_duration = barDirectionRow("duration", "Duration Bars Direction", "the totem duration bars", 2.0705)
	dargs.barGradient_dir_pulse = barDirectionRow("pulse", "Pulse Bars Direction", "the pulse bars", 2.0706)
	pages.totembar_duration_section.args.duration_bar_background = {
		order = 2.06, type = "toggle", name = "Duration Bar Background", width = 1.2,
		desc = "The dark track behind the duration bar. Turn it off to show only the colored bar, like the pulse bars. Also on the pop-out trackers' bars.",
		disabled = function() return (CompactOn()) and true or false end,
		hidden = function() return ShamanPower.opt.durationBarPosition == "none" end,
		get = function() return ShamanPower.opt.durationBarBackground ~= false end,
		set = function(_, v) ShamanPower:SetDurationBarBackground(v) end,
	}
	SP.OrderSettingsBands(pages.totembar_appearance, {
		{ keys = { "layout" }, names = { layout = "Layout" } },
		{ header = "look_header", name = "Look", keys = {
			"buffscale", "totemBarOpacity", "totemBarPadding", "hide_totem_bar_frame", "frame_edge", "icon_shape", "icon_dark", "icon_borders_square",
			"outlineGradient", "outlineGradient_direction", "outlineGradient_own", "outlineGradient_color1", "outlineGradient_color2", "outlineGradient_fade",
		}, names = { buffscale = "Scale", totemBarOpacity = "Opacity", totemBarPadding = "Button Spacing",
			hide_totem_bar_frame = "Hide Background" } },
		{ header = "behaviour_header", name = "Behavior", keys = {
			"totemBarFullOpacityWhenActive", "totemBarFadeNoTotem", "totemBarFadeNoTotemOpacity", "activeOverlayDirection", "activeOverlayDistance",
		} },
	})
	SP.OrderSettingsBands(pages.cooldownbar_appearance, {
		{ keys = { "cdbarLayout" }, names = { cdbarLayout = "Layout" } },
		{ header = "look_header", name = "Look", keys = {
			"cooldownBarScale", "cooldownBarOpacity", "cooldownBarPadding", "hide_cooldown_bar_frame", "frame_edge", "icon_shape", "icon_dark", "icon_borders_square",
		}, names = { cooldownBarScale = "Scale", cooldownBarOpacity = "Opacity", cooldownBarPadding = "Button Spacing",
			hide_cooldown_bar_frame = "Hide Background" } },
		{ header = "behaviour_header", name = "Behavior", keys = { "cooldownBarFullOpacityWhenActive" } },
	})
	SP.OrderSettingsBands(pages.flyout_appearance, {
		{ header = "totem_header", name = "Totem Bar Flyouts", keys = {
			"totem_flyout_direction", "totem_flyout_button_size", "totemFlyoutOpacity", "compact",
		}, names = { totem_flyout_button_size = "Icon Size", totemFlyoutOpacity = "Opacity" } },
		{ header = "cooldown_header", name = "Cooldown Bar Flyouts", keys = {
			"cdbar_flyout_direction", "cooldownFlyoutButtonSize", "cooldownFlyoutOpacity",
		}, names = { cooldownFlyoutButtonSize = "Icon Size", cooldownFlyoutOpacity = "Opacity" } },
		{ header = "shared_header", name = "Shared Look", keys = {
			"flyout_blizzard_arrows", "flyout_style", "flyout_frame_opacity", "flyout_arrows_always",
		} },
		{ header = "reset_header", name = "Reset", keys = { "flyout_reset" } },
	})
	local resets = pages.appearance_resets.args
	resets.scale_desc.name = "These resets affect more than this tab. Positions are not changed."
	resets.opacity_desc.name = "Opacity includes both bars, their flyouts and the settings that make active buttons fully visible."
	resets.padding_desc.name = "Button spacing includes both bars. Each reset asks first."
	resets.scale_reset.name = "Reset Shared Sizes"
	resets.scale_reset.desc = "Reset totem bar scale, cooldown bar scale, assignments scale and cooldown flyout icon size."
	resets.opacity_reset.name = "Reset Shared Opacity"
	resets.opacity_reset.desc = resets.opacity_desc.name
	resets.padding_reset.name = "Reset Both Bars' Spacing"
	resets.padding_reset.desc = resets.padding_desc.name
	SP.OrderSettingsBands(pages.appearance_resets, {
		{ keys = { "scale_desc", "opacity_desc", "padding_desc" } },
		{ keys = { "scale_reset", "opacity_reset", "padding_reset" } },
	})
	pages.flyout_appearance.args.flyout_reset.desc = "Reset how flyouts look, open and close, including arrows,"
		.. " action bar keybinds, the Empty choice and totem icon size. Mouse button swaps and positions stay the same."
	SP.SettingsPathAliases["fluffy/scale_section"] = { "fluffy", "totembar_appearance" }
	SP.SettingsPathAliases["fluffy/opacity_section"] = { "fluffy", "totembar_appearance" }
	SP.SettingsPathAliases["fluffy/padding_section"] = { "fluffy", "totembar_appearance" }
end

-- Effects (ShamanPowerCues.lua): a short animation on a button when something
-- happens to it. Every one is off until turned on here.
do
	local SP = ShamanPower
	local STYLES = { shake = "Shake", pop = "Pop", flash = "Flash", glow = "Glow" }
	local STYLE_ORDER = { "shake", "pop", "flash", "glow" }
	-- each effect's list: today's styles, then the two new ones it adds
	-- (ShamanPowerThemeEffects.lua). Values, sorting.
	local function plus(values, order, k1, n1, k2, n2)
		local v, o = {}, {}
		for k, n in pairs(values) do v[k] = n end
		for i, k in ipairs(order) do o[i] = k end
		v[k1], v[k2] = n1, n2
		o[#o + 1] = k1
		o[#o + 1] = k2
		return v, o
	end
	local function apply() if SP.ApplyCueSettings then SP:ApplyCueSettings() end end
	local function toggle(order, key, name, desc)
		return { order = order, type = "toggle", width = "full", name = name, desc = desc,
			get = function() return SP.opt[key] and true or false end,
			set = function(_, v) SP.opt[key] = v; apply() end }
	end
	local function style(order, key, onKey, fallback, name, values, sorting)
		return { order = order, type = "select", width = "full", name = name,
			values = values or STYLES, sorting = sorting or STYLE_ORDER,
			disabled = function() return not SP.opt[onKey] end,
			get = function() return SP.opt[key] or fallback end,
			set = function(_, v) SP.opt[key] = v; apply() end }
	end
	-- each bar's Effects Look and Signature Moves (ShamanPowerThemeEffects.lua).
	-- The player's own settings: a theme never changes them.
	local LOOKS = { standard = "Standard", elemental = "Elemental", signal = "Signal" }
	local LOOK_ORDER = { "standard", "elemental", "signal" }
	local function lookChanged() if SP.ApplyTheme then SP:ApplyTheme() end; apply() end
	local function look(order, key, desc)
		return { order = order, type = "select", width = "full", name = "Effects Look", desc = desc,
			values = LOOKS, sorting = LOOK_ORDER,
			get = function() return SP.opt[key] or "standard" end,
			set = function(_, v) SP.opt[key] = (v ~= "standard") and v or nil; lookChanged() end }
	end
	local function signature(order, key, lookKey, elemental, signal)
		return { order = order, type = "toggle", width = "full", name = "Signature Moves",
			desc = "Uses the look's own animation for each effect below (Elemental: " .. elemental .. ". Signal: " .. signal
				.. "). Turn it off to put your own styles back. Needs an Effects Look other than Standard.",
			disabled = function() return (SP.opt[lookKey] or "standard") == "standard" end,
			get = function() return SP.opt[key] == true end,
			set = function(_, v) SP.opt[key] = v and true or nil; lookChanged() end }
	end
	local mainline = SPCompat.FOREVER
	-- Totem Expiring Soon's list: today's two, the two the Effects Looks added, and Turns red
	-- (the cooldown bar's Running Out look, one more choice: nothing changes unless it is picked)
	local function expiringStyles()
		local v, o = plus({ pulse = "Pulse", glow = "Glow" }, { "pulse", "glow" }, "drain", "Shrinking Border", "underbar", "Bar Below Icon")
		v.red = "Turns red"
		o[#o + 1] = "red"
		return v, o
	end
	-- The cooldown bar's "running out" moment (ShamanPowerCues.lua): one saved setting each,
	-- shown on Cooldown Bar > Display (Show Items Only When Running Out) and > Effects (the
	-- running-out effects): change it in either place.
	local function runOutSecs(order, otherPage, disabled)
		return { order = order, type = "range", width = "full", min = 10, max = 300, step = 5,
			name = "Seconds Before a Shield or Imbue Ends",
			desc = "When a shield or weapon imbue counts as running out. A shield also counts as running out on its last charge."
				.. " The same setting as on Cooldown Bar > " .. otherPage .. ": change it in either place.",
			disabled = disabled,
			get = function() return SP.opt.cdbarRunOutSecs or 60 end,
			set = function(_, v) SP.opt.cdbarRunOutSecs = v; apply() end }
	end
	local function almostSecs(order, otherPage, disabled)
		return { order = order, type = "range", width = "full", min = 0, max = 30, step = 1,
			name = "Seconds Before a Cooldown Is Ready",
			desc = "When a cooldown counts as almost ready (0: only once it is ready, so Cooldown Almost Ready never plays)."
				.. " The same setting as on Cooldown Bar > " .. otherPage .. ": change it in either place.",
			disabled = disabled,
			get = function() local s = SP.opt.cdbarAlmostSecs if s == nil then s = 5 end return s end,
			set = function(_, v) SP.opt.cdbarAlmostSecs = v; apply() end }
	end
	-- Each bar's effects sit with the bar they animate (Totem Bar > Effects,
	-- Cooldown Bar > Effects): a player who sees a button shake looks there.
	SP.options.args.fluffy.args.totembar_effects_section = { type = "group", name = "Effects", order = 1.35, args = {
		effects_desc = { order = 0, type = "description", name = "A short animation on a totem button when something happens to its totem, so you notice it mid-fight."
			.. " Every effect is off until you turn it on, and the look starts as Standard. The Test button plays the chosen styles on your bar." },
		totem_note = { order = 1.05, type = "description", name = "|cffa0a0a0Played on ShamanPower's own totem buttons: not with the Compact, Grid or Blizzard's Totem Bar styles.|r" },
		totemCueLook = look(1.06, "totemCueLook", "Choose the Totem Bar effects' look. Standard: the original look. Elemental: a ring and glow in the element's color, with cracked stone for destroyed totems. Signal: a thin border and a bar along the bottom, with a red slash and corner flag for destroyed totems."),
		totemCueSignature = signature(1.07, "totemCueSignature", "totemCueLook",
			"Crumble, Shrinking Ring, Shrinking Border", "Blinking Border, Shrinking Underline, Bar Below Icon"),
		totemCueDestroyed = toggle(1.1, "totemCueDestroyed", "Totem Destroyed",
			"When a totem is killed before its time, its button plays the style below in red. Your own right-click dismiss, Totemic Call and dying do not count."),
		totemCueDestroyedStyle = style(1.2, "totemCueDestroyedStyle", "totemCueDestroyed", "shake", "Destroyed Style",
			plus(STYLES, STYLE_ORDER, "crumble", "Crumble", "frameblink", "Blinking Border")),
		totemCueDestroyedMark = { order = 1.3, type = "toggle", width = "full", name = "Red X Until Recast",
			desc = "A red X on the button when a totem is destroyed, until you drop that element again (5 seconds at most). Its own switch:"
				.. " with Totem Destroyed off, the X alone. Off: an X on a button now goes.",
			get = function() return SP.opt.totemCueDestroyedMark == true end,
			set = function(_, v) SP.opt.totemCueDestroyedMark = v and true or false; if SP.CueMarksRefresh then SP:CueMarksRefresh() end end },
		totemCueDestroyedMarkStays = { order = 1.35, type = "toggle", width = "full", name = "Keep the Red X Until Recast",
			desc = function()
				if SP.DroppedActive and SP:DroppedActive() and not (SP.DroppedAlertsOn and SP:DroppedAlertsOn() ~= "dropped") then
					return "The X stays on the totem until the fight ends, then for a few seconds more (or until you drop that element again), instead of fading after 5 seconds. Out of a fight it fades after 5 seconds. Off: an X held now fades."
				end
				return "The X stays on the button until you drop that element again, instead of fading after 5 seconds. Off: an X held now fades."
			end,
			disabled = function() return SP.opt.totemCueDestroyedMark ~= true end,
			get = function() return SP.opt.totemCueDestroyedMarkStays and true or false end,
			set = function(_, v) SP.opt.totemCueDestroyedMarkStays = v and true or false; if SP.CueMarksRefresh then SP:CueMarksRefresh() end end },
		totemCueExpired = toggle(1.4, "totemCueExpired", "Totem Expired",
			"When a totem runs out, its button plays the style below in white."),
		totemCueExpiredStyle = style(1.5, "totemCueExpiredStyle", "totemCueExpired", "pop", "Expired Style",
			plus(STYLES, STYLE_ORDER, "ringin", "Shrinking Ring", "underline", "Shrinking Underline")),
		totemCueExpiring = toggle(1.6, "totemCueExpiring", "Totem Expiring Soon",
			"Over a totem's last seconds its button pulses darker, or its edges glow orange, until it runs out or you drop it again."),
		totemCueExpiringStyle = style(1.7, "totemCueExpiringStyle", "totemCueExpiring", "pulse", "Expiring Style",
			expiringStyles()),
		totemCueExpiringSecs = { order = 1.8, type = "range", width = "full", name = "Warn Before Totem Ends (Seconds)",
			min = 3, max = 15, step = 1,
			disabled = function() return not SP.opt.totemCueExpiring end,
			get = function() return SP.opt.totemCueExpiringSecs or 5 end,
			set = function(_, v) SP.opt.totemCueExpiringSecs = v end },
		totem_test = { order = 1.9, type = "execute", name = "Test Totem Bar Effects",
			desc = "Earth plays Totem Destroyed, Fire Totem Expired and Water Totem Expiring Soon, in the styles chosen above.",
			func = function() if SP.TestTotemCues then SP:TestTotemCues() end end },

	} }
	-- (3.0.9.2) each totem's own effects are in its right-click menu (Totem Bar > Bar, the Totems row):
	-- the switches leave this tab; what they hold stays every totem's start (ShamanPowerCues.lua TotemCueOpt)
	do
		local a = SP.options.args.fluffy.args.totembar_effects_section.args
		for _, k in ipairs({ "totemCueDestroyed", "totemCueDestroyedStyle", "totemCueDestroyedMark", "totemCueDestroyedMarkStays",
			"totemCueExpired", "totemCueExpiredStyle", "totemCueExpiring", "totemCueExpiringStyle", "totemCueExpiringSecs" }) do
			if a[k] then a[k].hidden = true end
		end
		-- (3.0.9.2) Proc Glow is one more style for each (the game's ring in the effect's color)
		for _, k in ipairs({ "totemCueDestroyedStyle", "totemCueExpiredStyle", "totemCueExpiringStyle" }) do
			local opt = a[k]
			if opt and type(opt.values) == "table" and type(opt.sorting) == "table" and not opt.values.proc then
				local v, o = {}, {}
				for key, label in pairs(opt.values) do v[key] = label end
				for i, key in ipairs(opt.sorting) do o[i] = key end
				v.proc = "Proc Glow"
				o[#o + 1] = "proc"
				opt.values, opt.sorting = v, o
			end
		end
		a.totem_moved_note = { order = 1.055, type = "description",
			name = "Each totem's effects are in its own right-click menu: Totem Bar > Bar, the Totems row. When Destroyed (with the Red X),"
				.. " When It Expires, Expiring Soon and Out of Range, each with Apply to All Totems and Apply to All Totems of its element."
				.. " The Effects Look and the Test button below are for every totem." }
	end
	SP.options.args.fluffy.args.cdbar_effects_section = { type = "group", name = "Effects", order = 1.36, args = {
		effects_desc = { order = 0, type = "description", name = "A short animation on a cooldown bar button when something happens to it, so you notice it mid-fight."
			.. " Every effect is off until you turn it on, and the look starts as Standard. The Test button plays the chosen styles on your bar." },
		cdbarCueLook = look(2.02, "cdbarCueLook", "Choose the Cooldown Bar effects' look. Standard: the original look. Elemental: a ring and glow in the element's color. Signal: a thin border and a bar along the bottom."),
		cdbarCueSignature = signature(2.03, "cdbarCueSignature", "cdbarCueLook",
			"Shine, Element flare, Shield burst, and Frame drains for Running Out and Cooldown Almost Ready",
			"Dot, Corner flag, Border blink + flag, and Bar under it for Running Out and Cooldown Almost Ready"),
		cdbarCueReady = toggle(2.1, "cdbarCueReady", "Cooldown Ready",
			"When a cooldown on the bar is ready again, its button plays the style below in gold."),
		cdbarCueReadyStyle = style(2.2, "cdbarCueReadyStyle", "cdbarCueReady", "pop", "Ready Style",
			plus(STYLES, STYLE_ORDER, "shine", "Shine", "dot", "Dot")),
		cdbarCueImbue = toggle(2.3, "cdbarCueImbue", "Weapon Imbue Gone",
			"When a weapon imbue drops off (it ran out, or the weapon was swapped), the imbue button plays the style below in blue."),
		cdbarCueImbueStyle = style(2.4, "cdbarCueImbueStyle", "cdbarCueImbue", "shake", "Imbue Style",
			plus(STYLES, STYLE_ORDER, "flare", "Element flare", "flag", "Corner flag")),
		cdbarCueImbueMark = { order = 2.45, type = "toggle", width = "full", name = "Red X Until You Imbue Again",
			desc = "A red X on the imbue button when the imbue drops off, until you put one on again (5 seconds at most). Its own switch:"
				.. " with Weapon Imbue Gone off, the X alone. Off: an X on the button now goes.",
			get = function() return SP.opt.cdbarCueImbueMark and true or false end,
			set = function(_, v) SP.opt.cdbarCueImbueMark = v and true or false; apply(); if SP.CueMarksRefresh then SP:CueMarksRefresh() end end },
		cdbarCueMarkStays = { order = 2.46, type = "toggle", width = "full", name = "Keep the Red X Until You Recast",
			desc = "The X stays on the button until you cast again, instead of fading after 5 seconds. Off: an X held now fades.",
			hidden = true,   -- (the items' menus carry it; this is their shared default)
			get = function() return SP.opt.cdbarCueMarkStays and true or false end,
			set = function(_, v) SP.opt.cdbarCueMarkStays = v and true or false; apply(); if SP.CueMarksRefresh then SP:CueMarksRefresh() end end },
		cdbarCueShield = toggle(2.5, "cdbarCueShield", "Shield Gone",
			mainline and ("When your Lightning or Water Shield is gone, the shield button plays the style below in blue."
				.. " In combat, the button pulses red while no shield is up instead."
				.. " This only appears at 100% Cooldown Bar opacity: below that, the red would show through the shield icon.")
			or "When your Lightning or Water Shield is gone, the shield button plays the style below in blue."),
		cdbarCueShieldStyle = style(2.6, "cdbarCueShieldStyle", "cdbarCueShield", "shake", "Shield Style",
			plus(STYLES, STYLE_ORDER, "burst", "Shield burst", "blinkflag", "Frame blink + flag")),
		cdbarCueShieldMark = { order = 2.65, type = "toggle", width = "full", name = "Red X Until You Cast a Shield Again",
			desc = "Also put a red X on the shield button until you cast a shield again (5 seconds at most)."
				.. (mainline and " In a fight it shows while no shield is up instead, like Shield Gone's red pulse (at 100% Cooldown Bar opacity)." or ""),
			get = function() return SP.opt.cdbarCueShieldMark and true or false end,
			set = function(_, v) SP.opt.cdbarCueShieldMark = v and true or false; apply(); if SP.CueMarksRefresh then SP:CueMarksRefresh() end end },
		-- Turns Red While Missing: a shield or imbue that is gone, red until you cast it again
		cdbarCueMissing = toggle(2.67, "cdbarCueMissing", "Turns Red While Missing",
			"While your shield or a weapon imbue is gone, its button turns red until you cast it again (with two weapons: either hand)."
				.. (mainline and " In a fight on WoW: Forever the shield's red sits under the game's shield icon, so it shows the moment the icon goes (at 100% Cooldown Bar opacity)." or "")),
		-- Glow While Missing: the same moment, the button's edges glow red (and Proc Glow plays round it, when chosen)
		cdbarCueMissingGlow = toggle(2.675, "cdbarCueMissingGlow", "Glow While Missing",
			"While your shield or a weapon imbue is gone, the button's edges glow red until you cast it again (with two weapons: either hand). With Proc Glow as your Glow Shape, that plays round the button too."
				.. (mainline and " In a fight on WoW: Forever the shield's glow sits under the game's shield icon, so it shows the moment the icon goes (at 100% Cooldown Bar opacity)." or "")),
		-- Time Only While Running Out (the shield): its time out of sight while there is plenty, up when running out
		cdbarCueTimeOnly = toggle(2.705, "cdbarCueTimeOnly", "Time Only While Running Out",
			"The shield's time stays out of sight while there is plenty left, and shows the moment it is running out (Running Out At)."
				.. (mainline and " In a fight on WoW: Forever the game draws it, so it is exact to the second." or "")),
		-- Running Out: the button that is running out (its last seconds) plays a look until you cast it again
		cdbarCueRunning = toggle(2.7, "cdbarCueRunning", "Running Out",
			"Over the last moments of your shield or weapon imbue" .. (mainline and "" or " (and your Earth Shield)")
				.. ", its button plays the style below until you cast it again. A shield also counts as running out on its last charge."
				.. (mainline and " In a fight on WoW: Forever only the shield's time counts: the game hides its charges there (its number still turns red on the last one)." or "")),
		cdbarCueRunningStyle = style(2.71, "cdbarCueRunningStyle", "cdbarCueRunning", "red", "Running Out Style",
			{ red = "Turns red", pulse = "Pulse", glow = "Glow", drain = "Frame drains", underbar = "Bar under it" },
			{ "red", "pulse", "glow", "drain", "underbar" }),
		cdbarRunOutSecs = runOutSecs(2.72, "Display (Show Items Only When Running Out)",
			function() return not (SP.opt.cdbarCueRunning or SP.opt.cdbarCueTimeColor) end),
		-- Cooldown Almost Ready: a cooldown's last seconds, in the Cooldown Ready gold
		cdbarCueAlmost = toggle(2.75, "cdbarCueAlmost", "Cooldown Almost Ready",
			"Over a cooldown's last seconds, its button plays the style below in gold, until it is ready."),
		cdbarCueAlmostStyle = style(2.76, "cdbarCueAlmostStyle", "cdbarCueAlmost", "glow", "Almost Ready Style",
			{ pulse = "Pulse", glow = "Glow", drain = "Frame drains", underbar = "Bar under it" },
			{ "pulse", "glow", "drain", "underbar" }),
		cdbarAlmostSecs = almostSecs(2.77, "Display (Show Items Only When Running Out)",
			function() return not (SP.opt.cdbarCueAlmost or SP.opt.cdbarCueTimeColor) end),
		-- why it isn't showing: at 0 seconds there are no last seconds
		cdbar_almost_zero = { order = 2.775, type = "description", width = "full",
			name = "|cffffa040At 0 seconds the Cooldown Almost Ready effect never plays. Raise Seconds Before a Cooldown Is Ready to see it.|r",
			hidden = function() return not (SP.opt.cdbarCueAlmost and SP.opt.cdbarAlmostSecs == 0) end },
		cdbarCueTimeColor = toggle(2.8, "cdbarCueTimeColor", "Time Turns Red While Running Out",
			"The time on a button that is running out turns red (gold on a cooldown that is almost ready). On a button"
				.. " that turns red, the time stays white so you can read it."),
		cdbar_test = { order = 2.9, type = "execute", name = "Test Cooldown Bar Effects",
			desc = "The first cooldown plays Cooldown Ready, the imbue button Weapon Imbue Gone and the shield button"
				.. " Shield Gone, in the styles chosen above. Running Out and Cooldown Almost Ready play for 3 seconds,"
				.. " then Turns Red While Missing for 3 more when it is on.",
			func = function() if SP.TestCooldownCues then SP:TestCooldownCues() end end },
	} }
	-- Cooldown Bar > Display: Show Items Only When Running Out, under its own heading
	local display = SP.options.args.fluffy.args.cooldown_display_section
	if display and display.args then
		local d = display.args
		local function d50Off() return not SP.opt.cdbarRunOutOnly end
		d.runout_header = { order = 90, type = "header", name = "Show Only When Running Out" }
		d.cdbarRunOutOnly = { order = 90.1, type = "toggle", width = "full", name = "Show Items Only When Running Out",
			desc = "Shields, weapon imbues and cooldowns stay out of sight until they are running out, then come up with their time left."
				.. " A shield or imbue that is gone stays up until you cast it again. Hidden items keep their spots, so nothing on the bar moves;"
				.. " in a fight a click on a hidden item's spot still casts it. With the Grid style the shield and imbue stay up (every choice is laid out beside them)."
				.. (mainline and (" On WoW: Forever your shield stays on the bar during a fight: the game doesn't tell addons when it runs out there."
					.. " After a /reload in a fight, a cooldown that was already counting down stays on the bar until it is ready.") or ""),
			get = function() return SP.opt.cdbarRunOutOnly and true or false end,
			set = function(_, v) SP.opt.cdbarRunOutOnly = v and true or false; apply() end }
		d.cdbarRunOutSecs = runOutSecs(90.2, "Effects (Running Out)", d50Off)
		d.cdbarAlmostSecs = almostSecs(90.3, "Effects (Cooldown Almost Ready)", d50Off)
		d.cdbarRunOutReady = { order = 90.4, type = "select", width = "full", name = "When a Cooldown Is Ready",
			desc = "Hide It Again: a cooldown goes out of sight again once it is ready, after its Cooldown Ready flash (Cooldown Bar > Effects)."
				.. " Keep It Up Until Used: it stays in sight from its last seconds until you use it.",
			values = { hide = "Hide It Again", keep = "Keep It Up Until Used" }, sorting = { "hide", "keep" },
			disabled = d50Off,
			get = function() return (SP.opt.cdbarRunOutReady == "keep") and "keep" or "hide" end,
			set = function(_, v) SP.opt.cdbarRunOutReady = v; apply() end }
	end
	-- the Effects page used to be Appearance > Effects: its old address lands here
	SP.SettingsPathAliases["fluffy/effects_appearance"] = { "fluffy", "totembar_effects_section" }
	-- (3.0.9.2) the Totem Bar's Effects tab is gone: each totem's effects are in its menu on Totem Bar > Bar
	SP.SettingsPathAliases["fluffy/totembar_effects_section"] = { "buttons", "auto_button" }
	SP.options.args.fluffy.args.totembar_effects_section.hidden = true
	for _, group in ipairs({ "totembar_effects_section", "cdbar_effects_section" }) do
		for key in pairs(SP.options.args.fluffy.args[group].args) do
			if key ~= "effects_desc" then SP.SettingsPathAliases["fluffy/effects_appearance/" .. key] = { "fluffy", group, key } end
		end
	end
end

do
	local SP = ShamanPower
	local pages = SP.options.args.fluffy.args
	pages.element_colors_section = { order = 6.1, type = "group", name = "Element Colors", args = {} }
	SP.MoveSettingsOptions({ "fluffy", "layout_section" }, { "fluffy", "element_colors_section" }, {
		"element_color_palette", "element_color_1", "element_color_2", "element_color_3", "element_color_4",
		"element_color_reset",
	})
	pages.element_colors_section.args.element_color_palette.name = "Element Colors"
	pages.element_colors_section.args.element_color_reset.name = "Reset Element Colors"
	pages.button_tints_section = {
		order = 6.2, type = "group", name = "Button Tints", args = {},
		hidden = pages.color_section.hidden, disabled = pages.color_section.disabled,
	}
	-- Mana tint contributes its options after this file has loaded.
	for _, key in ipairs({ "manaTint", "manaTintColor" }) do
		SP.SettingsPathAliases["fluffy/color_section/" .. key] = { "fluffy", "button_tints_section", key }
	end
end

-- Style selection stays on General. This page shows the selected style's
-- controls, while common click behavior and twisting get their own tabs.
do
	local SP = ShamanPower
	local settings, pages = SP.options.args.settings.args, SP.options.args.fluffy.args
	local mode = settings.settings_totemMode
	mode.name = "Style"
	settings.settings_totemClicks = {
		order = 2.1, type = "group", name = "Clicks", args = {}, disabled = SP.options.args.fluffy.disabled,
	}
	settings.settings_totemTwisting = { order = 2.2, type = "group", name = "Twisting", args = {} }
	-- what twisting is, in one line above Enable (G's settings review, 3.0.9.1)
	settings.settings_totemTwisting.args.twist_desc = {
		type = "description", width = "full",
		-- WoW: Forever cannot twist: without this gate the line alone would bring the Twisting tab back there
		hidden = function() return SP.NoTotemTwisting end,
		name = "Twisting drops Windfury Totem, then another Air totem, then Windfury again before its buff runs out, so your group has both. The timer and sound below tell you when to go back to Windfury.",
	}
	SP.MoveSettingsOptions({ "settings", "settings_totemMode" }, { "settings", "settings_totemClicks" }, {
		"rightClickCastsAssigned", "rightClickDestroysTotem",
	})
	SP.MoveSettingsOptions({ "fluffy", "layout_section" }, { "settings", "settings_totemClicks" }, {
		"layout_desc", "swap_flyout_clicks", "flyout_requires_click", "shift_right_click_pulls_totem", "swap_all_clicks", "flyout_close_on_cast",
		"flyout_route_bar_keys", "flyout_arrow_only", "flyout_single_open", "flyout_combat_header",
	})
	SP.MoveSettingsOptions({ "fluffy", "layout_section" }, { "fluffy", "totemflyouts_section" }, { "flyout_show_empty" })
	SP.MoveSettingsOptions({ "settings", "settings_totemMode" }, { "settings", "settings_totemTwisting" }, {
		"enableTwisting", "twistTotemSelect", "twistTimerNoDecimals", "twistSoundEnabled", "twistSoundThreshold",
		"twistSoundPicker", "twistSoundPicker_testsound", "twistSoundVolume",
	})
	settings.settings_totemClicks.args.layout_desc.name =
		"Choose how bar buttons and flyout menus respond to clicks and keys."
	-- 3.0.8: the Totem Assignments window's right-click (GitHub #5)
	settings.settings_totemClicks.args.assign_right_click = {
		type = "select", width = 1.5,
		name = "Right-Click Action",
		desc = "What a right-click on a totem in the Totem Assignments window does. Previous Totem: it changes to the totem"
			.. " before it, as always. Clear Assignment: that element is left with no totem. Left-click and the mouse wheel"
			.. " still step through the totems both ways.",
		values = { previous = "Previous Totem", clear = "Clear Assignment" },
		sorting = { "previous", "clear" },
		get = function() return SP.opt.assignRightClick == "clear" and "clear" or "previous" end,
		set = function(_, value) SP.opt.assignRightClick = (value == "clear") and "clear" or "previous" end,
	}
	-- 3.0.9: Click Through The Totem Bar (a user's ask: a bar mid-screen caught the mouse in fights).
	-- The mouse itself is ShamanPowerClickThrough.lua's
	settings.settings_totemClicks.args.click_through = {
		type = "select", width = 1.5,
		name = "Click Through The Totem Bar",
		desc = "The bar ignores the mouse: no tooltip, no click, no flyout from hovering. Clicks land on whatever is behind it."
			.. " Your keybinds still cast and still open the flyouts. In Combat: the game turns it on the moment a fight"
			.. " starts and off when it ends, so the bar is yours again between fights.",
		values = { off = "Off", combat = "In Combat", always = "Always" },
		sorting = { "off", "combat", "always" },
		get = function() return SP:TotemBarClickThrough() end,
		set = function(_, value)
			SP.opt.totemBarClickThrough = value
			if InCombatLockdown() then print("|cff0070ddShamanPower:|r Click Through The Totem Bar changes when the fight ends.") end
			SP:ApplyClickThrough()
		end,
	}
	-- (3.0.9.12, A98) Call Flyout on Drop All moved to Totem Bar > Bar (Buttons): old links land there
	SP.SettingsPathAliases["settings/settings_totemClicks/call_flyout"] = { "buttons", "auto_button", "call_flyout" }
	SP.OrderSettingsBands(settings.settings_totemClicks, {
		{ keys = { "layout_desc" } },
		{ header = "button_header", name = "Bar Buttons", keys = {
			"click_through", "swap_all_clicks", "rightClickCastsAssigned", "rightClickDestroysTotem",
		} },
		{ header = "flyout_header", name = "Flyouts", keys = {
			"swap_flyout_clicks", "flyout_requires_click", "shift_right_click_pulls_totem", "flyout_arrow_only",
			"flyout_single_open", "flyout_close_on_cast", "flyout_route_bar_keys",
		} },
		{ header = "assign_window_header", name = "Assignment Window", keys = { "assign_right_click" } },
	})
	-- Appearance > Visibility: the two bars' auto-hide rules, one band each (both named: a header
	-- stands in for the section's own label when it comes first)
	SP.OrderSettingsBands(settings.settings_visibility, {
		{ header = "totem_bar_header", name = "Totem Bar Auto-Hide", keys = {
			"hideOutOfCombat", "hideWhenNoTotems", "fadeInsteadOfHide", "fadeOpacity", "fadeSmooth", "showWithTarget",
		} },
		{ header = "cdbar_header", name = "Cooldown Bar Auto-Hide", keys = {
			"cdbarHideOutOfCombat", "cdbarFadeInsteadOfHide", "cdbarFadeOpacity", "cdbarFadeSmooth", "cdbarShowWithTarget",
		} },
	})
	SP.OrderSettingsBands(settings.settings_totemTwisting, {
		{ keys = { "twist_desc", "enableTwisting", "twistTotemSelect" } },
		{ header = "look_header", name = "Look", keys = { "twistTimerNoDecimals" } },
		{ header = "sound_header", name = "Sound", keys = {
			"twistSoundEnabled", "twistSoundPicker", "twistSoundPicker_testsound", "twistSoundVolume", "twistSoundThreshold",
		}, names = { twistSoundEnabled = "Play Sound", twistSoundPicker = "Sound", twistSoundVolume = "Volume" } },
	})
	local function onlyStyles(key, allowed)
		local option = mode.args[key]
		if not option then return end
		local previous = option.hidden
		option.hidden = function(info)
			if type(previous) == "function" then
				if previous(info) then return true end
			elseif previous then return true end
			local style = SP.GetTotemBarStyle and SP:GetTotemBarStyle() or "normal"
			-- (3.0.9.21) with a second bar: its style's options show too
			local second = SP.SecondTotemBarStyle and SP:SecondTotemBarStyle()
			return not (allowed[style] or (second and allowed[second]))
		end
	end
	-- A style's own on/off switch is the style picker above: Dynamic, Compact, Grid and
	-- Blizzard's Totem Bar keep theirs hidden. (Under Grid, Dynamic Mode changed nothing on
	-- the totems either: Grid's Left-Click Also Assigns decides what a drop does.)
	onlyStyles("dynamicMode", {})
	onlyStyles("dynamicModeDesc", { normal = true, dynamic = true, grid = true })
	-- Both activeTotemAsMain styles ARE this switch (turning it off = Normal, in the
	-- style picker above); only Blizzard's Totem Bar still needs it for this look
	onlyStyles("activeTotemAsMain", { blizzard = true })
	onlyStyles("singleTotemDesc", { single = true })
	onlyStyles("compactStyle", {})
	onlyStyles("compactOptions", { compact = true })
	onlyStyles("gridStyle", {})
	for _, key in ipairs({ "gridDropAssigns", "gridSplit",
		"gridOrientation1", "gridOrientation2", "gridOrientation3", "gridOrientation4" }) do
		onlyStyles(key, { grid = true })
	end
	-- Totem Rows' switch and settings: with every style but Grid (Grid lays every totem out in rows itself)
	onlyStyles("rowsOptions", { normal = true, totemtimers = true, single = true, dynamic = true, compact = true, blizzard = true, dropped = true })
	onlyStyles("use_blizzard_totem_bar", {})
	-- The native scale controls already have their exact native-only predicate.
	for _, key in ipairs({ "activeAsMainSpacer", "compactSpacer", "twistSpacer" }) do
		if mode.args[key] then mode.args[key].hidden = true end
	end
	-- the style picker itself leads the page (the same setting as on General > Main)
	local pick = {}
	for k, v in pairs(SP.options.args.settings.args.settings_show.args.totemBarStyle) do pick[k] = v end
	pick.order = 0.1
	mode.args.style_pick = pick
	if SP.OptionHoverStyle then SP.OptionHoverStyle[pick] = "select" end
	-- (3.0.9.21) Enable a Second Totem Bar, its style, Show Alerts On and the other Show ... On picks, under the picker here too
	for i, key in ipairs({ "second_bar", "second_bar_style", "second_alerts", "second_duration", "second_timer", "second_pulse" }) do
		local src = SP.options.args.settings.args.settings_show.args[key]
		if src then
			local t = {}
			for k, v in pairs(src) do t[k] = v end
			t.order = 0.1 + i / 100
			mode.args["style_" .. key] = t
		end
	end
	mode.args.style_note = {
		order = 0.2, type = "description", width = "full",
		name = function()
			local key = SP.GetTotemBarStyle and SP:GetTotemBarStyle() or "normal"
			key = (SP.SecondTotemBarStyle and SP:SecondTotemBarStyle()) or key   -- (3.0.9.21: the second bar's options)
			local style = SP.TotemBarStyle and SP:TotemBarStyle(key)
			if key == "dropped" then
				return "Dropped Totems shows only the totems you have down, centered, so there is nothing to click: Drop All, the"
					.. " Clicks tab, the flyout rows and Twisting are set aside while it is on. Its looks are the Duration Bars,"
					.. " Pulse Timer and Effects tabs, and the Totem Bar Icon Shape. Show Every Totem in Rows works with it."
			end
			return "The options below are for " .. (style and style.label or key)
				.. " and change with the style you pick. "
				.. (SP.NoTotemTwisting and "Clicks has its own tab." or "Clicks and Twisting have their own tabs.")
		end,
	}
	-- Dropped Totems has no clicks and no flyouts: the Clicks tab's rows, Twisting, the Flyouts page and
	-- the Empty choice step aside while it is on (a tab with no rows is no tab); the note above says so
	do
		local function aside(group)
			if not (group and group.args) then return end
			for _, option in pairs(group.args) do
				local previous = option.hidden
				option.hidden = function(info)
					if type(previous) == "function" then
						if previous(info) then return true end
					elseif previous then return true end
					-- (3.0.9.21: with a second bar, its clicks, flyouts and Twisting are back)
					if SP.SecondBarWanted and SP:SecondBarWanted() then return false end
					return SP.GetTotemBarStyle and SP:GetTotemBarStyle() == "dropped" or false
				end
			end
		end
		aside(settings.settings_totemClicks)
		aside(settings.settings_totemTwisting)
		aside(SP.options.args.fluffy.args.flyout_appearance)
	end
	SP.SettingsPathAliases["fluffy/layout_section"] = { "fluffy", "totembar_appearance" }
	-- Empty sits on the Style page, under Hide Blizzard's Totem Bar: every style
	-- but Blizzard's own bar (its flyouts are Blizzard's) offers it
	mode.args.flyout_show_empty = pages.totemflyouts_section.args.flyout_show_empty
	pages.totemflyouts_section.args.flyout_show_empty = nil
	mode.args.flyout_show_empty.order = 4.856
	onlyStyles("flyout_show_empty", { normal = true, totemtimers = true, single = true, dynamic = true, compact = true, grid = true, blizzard = true })   -- (Dropped Totems has no flyouts)
end

-- Module pages keep their controls and callbacks; only their reading order changes.
do
	local SP = ShamanPower
	-- Show the Overlay sits under Show Overlay, its switch (A18 Q12: it was left out of this order)
	SP.options.args.fluffy.args.sprange_section.args.sprange_move = { type = "execute", width = "full", name = "Move the Totem Range Tracker",
		desc = "Unlocks only the Totem Range Tracker: drag its box where you want it, then press Done. It can't be done in a fight.",
		hidden = function() return not SP.UnlockModuleFrames end, func = function() SP:UnlockModuleFrames("sprange") end }
	SP.OrderSettingsBands(SP.options.args.fluffy.args.sprange_section, {
		-- (3.0.9.20) combat_only listed here: unlisted rows fall to the end of the page (after Position)
		{ keys = { "module_missing_note", "not_shown_note" } },   -- a warning stays on top; the rest goes under the pictures (2026-10-17)
		{ header = "tracked_header", name = "Totems to Track", keys = { "rangeIcons" } },
		{ keys = { "sprange_desc" } },
		{ keys = { "show_overlay", "show_when", "combat_only", "open_window" } },
		-- (3.0.9.2) each totem's own look is in its right-click menu above (Icon Size, names, Show and
		-- the rest); what is left here is the overlay's own
		{ header = "look_header", name = "Overlay", keys = {
			"sprange_vertical", "sprange_opacity", "sprange_hide_border",
		} },
		{ header = "position_header", name = "Position", keys = { "sprange_move" } },
	})
	-- (3.0.9.9, sheet A91) Other > Minimap Totems: your own totems on the minimap, a page of their own (they
	-- were at the bottom of Totem Range Tracker, which looked switched off with the tracker off: a Discord
	-- report). The same saved settings as before; new: Marker Opacity, Ring Opacity and a ring per element.
	-- Its sidebar switch is Totem markers on the minimap (Window.lua). WoW: Forever only (MinimapTotemsAvailable).
	local function refresh() if SP.RefreshMinimapTotems then SP.RefreshMinimapTotems() end end
	local mm = {
		minimapTotemMarkers = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
			order = 0.1, type = "toggle", name = "Totem markers on the minimap", width = "full",
			get = function() return ShamanPower.opt.minimapTotemMarkers ~= false end,
			set = function(_, value) ShamanPower.opt.minimapTotemMarkers = value; ShamanPower:RefreshMinimapTotems() end,
		},
		minimapTotemRings = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
			order = 0.2, type = "toggle", name = "Show Estimated Range Rings", width = "full",
			desc = "Show an estimated range ring. It may differ from your spell's range, including talent bonuses."
				.. " Totems with unknown range show only a pin. Drop a moved totem again to update its marker.",
			get = function() return ShamanPower.opt.minimapTotemRings ~= false end,
			set = function(_, value) ShamanPower.opt.minimapTotemRings = value; ShamanPower:RefreshMinimapTotems() end,
		},
		minimapTotemPinSize = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
			order = 0.3, type = "range", name = "Minimap Totem Marker Size", min = 8, max = 28, step = 1,
			get = function() return ShamanPower.opt.minimapTotemPinSize or 14 end,
			set = function(_, value) ShamanPower.opt.minimapTotemPinSize = value; ShamanPower:RefreshMinimapTotems() end,
		},
		minimapRingColorMode = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
			order = 0.25, type = "toggle", name = "Use My Own Ring Colors", width = "full",
			desc = "Pick a color for each element's range ring on the minimap. Off: each ring takes its element's color (a theme's palette if one is on).",
			get = function() return ShamanPower.opt.minimapRingColorMode == "custom" end,
			set = function(_, value)
				ShamanPower.opt.minimapRingColorMode = value and "custom" or nil
				ShamanPower.RefreshMinimapTotems()
				if ShamanPower.ThemeCheckChange then ShamanPower:ThemeCheckChange() end
			end,
		},
		minimapRingColor1 = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman or ShamanPower.opt.minimapRingColorMode ~= "custom" end,
			order = 0.251, type = "color", name = "Earth Ring", width = 1.2,
			get = function()
				local c = ShamanPower.opt.minimapRingColors and ShamanPower.opt.minimapRingColors[1] or ShamanPower.ElementColors[1]
				return c.r, c.g, c.b
			end,
			set = function(_, r, g, b)
				ShamanPower.opt.minimapRingColors = ShamanPower.opt.minimapRingColors or {}
				ShamanPower.opt.minimapRingColors[1] = { r = r, g = g, b = b }
				ShamanPower.RefreshMinimapTotems()
				if ShamanPower.ThemeCheckChange then ShamanPower:ThemeCheckChange() end
			end,
		},
		minimapRingColor2 = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman or ShamanPower.opt.minimapRingColorMode ~= "custom" end,
			order = 0.252, type = "color", name = "Fire Ring", width = 1.2,
			get = function()
				local c = ShamanPower.opt.minimapRingColors and ShamanPower.opt.minimapRingColors[2] or ShamanPower.ElementColors[2]
				return c.r, c.g, c.b
			end,
			set = function(_, r, g, b)
				ShamanPower.opt.minimapRingColors = ShamanPower.opt.minimapRingColors or {}
				ShamanPower.opt.minimapRingColors[2] = { r = r, g = g, b = b }
				ShamanPower.RefreshMinimapTotems()
				if ShamanPower.ThemeCheckChange then ShamanPower:ThemeCheckChange() end
			end,
		},
		minimapRingColor3 = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman or ShamanPower.opt.minimapRingColorMode ~= "custom" end,
			order = 0.253, type = "color", name = "Water Ring", width = 1.2,
			get = function()
				local c = ShamanPower.opt.minimapRingColors and ShamanPower.opt.minimapRingColors[3] or ShamanPower.ElementColors[3]
				return c.r, c.g, c.b
			end,
			set = function(_, r, g, b)
				ShamanPower.opt.minimapRingColors = ShamanPower.opt.minimapRingColors or {}
				ShamanPower.opt.minimapRingColors[3] = { r = r, g = g, b = b }
				ShamanPower.RefreshMinimapTotems()
				if ShamanPower.ThemeCheckChange then ShamanPower:ThemeCheckChange() end
			end,
		},
		minimapRingColor4 = {
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman or ShamanPower.opt.minimapRingColorMode ~= "custom" end,
			order = 0.254, type = "color", name = "Air Ring", width = 1.2,
			get = function()
				local c = ShamanPower.opt.minimapRingColors and ShamanPower.opt.minimapRingColors[4] or ShamanPower.ElementColors[4]
				return c.r, c.g, c.b
			end,
			set = function(_, r, g, b)
				ShamanPower.opt.minimapRingColors = ShamanPower.opt.minimapRingColors or {}
				ShamanPower.opt.minimapRingColors[4] = { r = r, g = g, b = b }
				ShamanPower.RefreshMinimapTotems()
				if ShamanPower.ThemeCheckChange then ShamanPower:ThemeCheckChange() end
			end,
		},
	}
	mm.minimapTotemMarkers.hidden = function() return true end   -- (the sidebar's switch is the page's on / off)
	mm.minimapTotemPinSize.width = 1.5
	mm.mm_desc = { order = 0, type = "description", width = "full", fontSize = "medium",
		name = "Open world only: in dungeons and raids WoW hides where you are, so there are no markers there.",
		hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end }
	mm.minimapMarkerOpacity = { order = 0.31, type = "range", width = 1.5, name = "Marker Opacity", min = 0.1, max = 1,
		step = 0.01, isPercent = true,
		desc = "How solid the totem markers are. Lower: you see what is under them (a herb, an ore).",
		hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
		get = function() return SP.opt.minimapMarkerOpacity or 1 end,
		set = function(_, v) SP.opt.minimapMarkerOpacity = v; refresh() end }
	mm.minimapRingOpacity = { order = 0.21, type = "range", width = 1.5, name = "Ring Opacity", min = 0.1, max = 1,
		step = 0.01, isPercent = true,
		desc = "How solid the range rings are.",
		hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
		disabled = function() return SP.opt.minimapTotemRings == false end,
		get = function() return SP.opt.minimapRingOpacity or 0.65 end,
		set = function(_, v) SP.opt.minimapRingOpacity = v; refresh() end }
	for e, n in ipairs({ "Earth", "Fire", "Water", "Air" }) do
		mm["minimapRing" .. e] = { order = 0.22 + e / 1000, type = "toggle", width = 1.0, name = n .. " Totems",
			desc = "A range ring round your " .. n .. " totem's marker. Off: only its marker.",
			hidden = function() return not ShamanPower.MinimapTotemsAvailable or not isShaman end,
			disabled = function() return SP.opt.minimapTotemRings == false end,
			get = function() return SP.opt["minimapRing" .. e] ~= false end,
			set = function(_, v) if v then SP.opt["minimapRing" .. e] = nil else SP.opt["minimapRing" .. e] = false end; refresh() end }
	end
	SP.options.args.fluffy.args.minimaptotems_section = { type = "group", name = "Minimap Totems", order = 60, args = mm,
		hidden = function() return not (ShamanPower.MinimapTotemsAvailable and isShaman) end }   -- (no page on Anniversary)
	SP.OrderSettingsBands(SP.options.args.fluffy.args.minimaptotems_section, {
		{ keys = { "minimapTotemMarkers", "mm_desc" } },
		{ header = "markers_header", name = "Markers", keys = { "minimapTotemPinSize", "minimapMarkerOpacity" },
			names = { minimapTotemPinSize = "Marker Size" } },
		{ header = "rings_header", name = "Range Rings", keys = { "minimapTotemRings", "minimapRingOpacity",
			"minimapRing1", "minimapRing2", "minimapRing3", "minimapRing4" } },
		{ header = "colors_header", name = "Ring Colors", keys = { "minimapRingColorMode", "minimapRingColor1",
			"minimapRingColor2", "minimapRingColor3", "minimapRingColor4" } },
	})
	SP.options.args.fluffy.args.estrack_section.args.estrack_move = { type = "execute", width = "full", name = "Move the Earth Shield Tracker",
		desc = "Unlocks only the Earth Shield Tracker: drag its box where you want it, then press Done. It can't be done in a fight.",
		hidden = function() return not SP.UnlockModuleFrames end, func = function() SP:UnlockModuleFrames("estracker") end }
	SP.OrderSettingsBands(SP.options.args.fluffy.args.estrack_section, {
		{ keys = { "estrack_desc", "module_missing_note" } },
		{ keys = { "estrack_enabled", "open_window" } },
		{ header = "estrack_options_header", name = "Look", keys = {
			"estrack_icon_size", "estrack_opacity", "estrack_vertical", "estrack_hide_names",
			"estrack_hide_border", "estrack_hide_charges",
		} },
		{ header = "position_header", name = "Position", keys = { "estrack_move" } },
	})
	SP.options.args.fluffy.args.raid_cd_section.args.raidcd_move = { type = "execute", width = "full", name = "Move the Raid Cooldown Callers",
		desc = "Unlocks only the Raid Cooldowns callers: drag its box where you want it, then press Done. It can't be done in a fight.",
		hidden = function() return not SP.UnlockModuleFrames end, func = function() SP:UnlockModuleFrames("raidcd") end }
	SP.OrderSettingsBands(SP.options.args.fluffy.args.raid_cd_section, {
		{ keys = { "module_missing_note", "no_group_note" } },   -- a warning stays on top
		-- TBC Anniversary: the row of icons; WoW: Forever: Mana Tide's two rows, as they were
		{ header = "assignment_header", name = "Cooldown Assignments", keys = {
			"raidIcons", "manatide_shaman", "manatide_caller",
		} },
		-- the words and Enable Raid Cooldowns under the pictures (every icon page, 2026-10-17; A18 Q12 had it on top)
		{ keys = { "raid_cd_desc" } },
		{ keys = { "raidCDEnabled", "open_window" } },
		{ header = "warnings_header", name = "Warnings", keys = {
			"raidCDShowWarningIcon", "raidCDShowWarningText",
		} },
		{ header = "look_header", name = "Look", keys = {
			"raidCDButtonScale", "raidCDButtonOpacity", "raidCDButtonShowFrame", "raidCDShowButtonAnimation",
		}, names = { raidCDButtonScale = "Scale", raidCDButtonOpacity = "Opacity" } },
		{ header = "sound_header", name = "Sound", keys = {
			"raidCDPlaySound", "raidCDSoundVolume_testsound", "raidCDSoundVolume", "raidCDSoundVolumeNote",
		}, names = { raidCDSoundVolume = "Volume" } },
		{ header = "position_header", name = "Position", keys = { "raidcd_move" } },
	})
	-- Shield Charges' own colors and gradient: nothing from Bar Texture or Bar Gradient
	do
		local scArgs = SP.options.args.fluffy.args.shieldcharges_section.args
		local NAMES = { "Lightning Shield Charge Color", "Water Shield Charge Color", "Earth Shield Charge Color" }
		local function noBar() return not SCBarOn() end
		for w = 1, 3 do
			scArgs["shieldcharges_color_" .. w] = {
				order = 20 + w, type = "color", name = NAMES[w], width = 1.0,
				desc = "The color of this shield's charge bar and orbs (Shield Icon Orbs keep their icons). Any color you like. Also on Appearance > Themes.",
				hidden = function() return noBar() or w > SCShields() end,
				get = function() if SP.ShieldChargeColorOf then return SP:ShieldChargeColorOf(w) end return 0.2, 0.6, 1 end,
				set = function(_, r, g, b) if SP.SetShieldChargeColor then SP:SetShieldChargeColor(w, r, g, b) end end,
			}
		end
		scArgs.shieldcharges_color_default = {
			order = 24, type = "execute", name = "Default Charge Colors", width = 1.0,
			desc = "Each shield's charges back to their usual color.",
			hidden = noBar,
			func = function() if SP.SetShieldChargeColor then for w = 1, 3 do SP:SetShieldChargeColor(w, nil) end end end,
		}
		if SP.GradientRows then
			SP.GradientRows(scArgs, "chargeGradient", "Charge Bar Gradient", "Charge Bar",
				"Shades the charge bar (and the Glowing and Flat orbs): Shield Charges' own gradient, never Bar Gradient's. Also the cooldown bar's Shield Charge Bar, and on Appearance > Themes.", 25,
				function() return noBar() or not (SCAnyLook("bar") or SCAnyLook("glow") or SCAnyLook("flat")) end)
		end
	end
	SP.OrderSettingsBands(SP.options.args.fluffy.args.shieldcharges_section, {
		{ keys = { "shieldcharges_desc", "module_missing_note", "hide_ooc_note", "both_off_note" } },
		{ keys = { "shieldcharges_player", "shieldcharges_earth" } },
		{ header = "look_header", name = "Look", keys = {
			"shieldcharges_show_icon", "shieldcharges_show_number", "shieldcharges_number_position", "shieldcharges_show_bar",
			"shieldcharges_look_ls", "shieldcharges_look_ws", "shieldcharges_look_es", "shieldcharges_orb_color", "shieldcharges_orb_empty",
			"shieldcharges_orb_anim", "shieldcharges_orb_anim_ws", "shieldcharges_orb_anim_es",
			"shieldcharges_bar_direction", "shieldcharges_bar_texture", "shieldcharges_scale", "shieldcharges_opacity",
		} },
		{ header = "charge_colors_header", name = "Colors & Gradient", keys = {
			"shieldcharges_color_1", "shieldcharges_color_2", "shieldcharges_color_3", "shieldcharges_color_default",
			"chargeGradient", "chargeGradient_direction", "chargeGradient_own", "chargeGradient_color1", "chargeGradient_color2", "chargeGradient_fade",
		} },
		{ header = "behaviour_header", name = "Behavior", keys = {
			"shieldcharges_hide_ooc", "shieldcharges_hide_none",
		} },
		{ header = "sound_header", name = "Sound", keys = {
			"shieldcharges_drop_sound", "shieldcharges_drop_sound_picker", "shieldcharges_drop_sound_testsound",
		}, names = { shieldcharges_drop_sound_picker = "Sound" } },
		{ header = "position_header", name = "Position", keys = { "shieldcharges_locked" },
			names = { shieldcharges_locked = "Prevent Dragging and Let Clicks Through" } },
	})
	-- Reactive Totems and Expiring Alerts: their icon pages (A16) are banded at the end of this file
	SP.OrderSettingsBands(SP.options.args.fluffy.args.tremorreminder_section, {
		{ keys = { "tremor_desc", "module_missing_note", "master_off_note" } },
		{ keys = { "tremor_enabled", "tremor_display_mode", "tremor_manage_mobs" } },
		{ header = "mob_list_header", name = "Mob List", keys = {
			"tremor_use_defaults", "fear_add_name", "fear_add_target", "fear_remove_select", "fear_remove",
			"fear_restore_defaults", "tremor_reset_moblist",
		} },
		{ header = "tremor_header_appearance", name = "Look", keys = {
			"tremor_icon_size", "tremor_opacity", "tremor_text_size", "tremor_glow_color",
		}, names = { tremor_text_size = "Text Size" } },
		{ header = "tremor_header_glow", name = "Behavior", keys = {
			"tremor_hide_when_active", "tremor_show_glow",
		} },
		{ header = "tremor_header_sound", name = "Sound", keys = {
			"tremor_play_sound", "tremor_sound_picker", "tremor_sound_picker_testsound",
			"tremor_sound_volume", "tremor_sound_volume_note",
		}, names = { tremor_sound_picker = "Sound", tremor_sound_volume = "Volume" } },
		{ header = "position_header", name = "Position", keys = {
			"tremor_show_pos", "tremor_lock_pos", "tremor_reset_pos",
		}, names = { tremor_show_pos = "Move the Tremor Reminder", tremor_lock_pos = "Prevent Alt-Drag", tremor_reset_pos = "Reset Tremor Reminder Position" } },
		{ header = "tremor_header_commands", name = "Test", keys = {
			"tremor_test", "tremor_hide_test", "tremor_commands_desc",
		} },
	})
end

-- Target Tracker's page (D45, 2026-10-02): the Spells row, the Rules card and Position, plus
-- (v2) Nameplates while your debuffs can show on one.
-- Each spell's own settings are in its right-click menu and the rules are lines of their
-- own, both drawn by the settings window (ShamanPower_Config TTIcons.lua, TTRules.lua);
-- the on / off is the switch beside Target Tracker in the sidebar. The module
-- (ShamanPower_TargetTracker) loads after this file, or not at all: it is asked only when
-- a row is drawn or used.
do
	local SP = ShamanPower
	local function Loaded() return type(SP.TT_GetPage) == "function" end
	local function NotLoaded() return not Loaded() end
	local function Call(name, ...)
		local fn = SP[name]
		if type(fn) == "function" then return fn(SP, ...) end
	end
	local function Page(opt, fallback)
		local v = Call("TT_GetPage", opt)
		if v == nil then return fallback end
		return v
	end
	-- Move only while a debuff shows in the spot you place (its own Position, in its right-click menu:
	-- 3.0.9.22), Move Purge only while Purge shows on the screen
	local PLATE_DEBUFFS = { "fs", "frs", "ss" }
	local function DebuffsAt(where)
		for _, key in ipairs(PLATE_DEBUFFS) do
			if (Call("TT_Get", key, "showOn") or "screen") == where then return true end
		end
		return false
	end
	local function DebuffsInSpot() return DebuffsAt("screen") end
	local function PurgeOnScreen() return (Call("TT_Get", "purge", "showOn") or "screen") == "screen" end
	-- your debuffs can show on a nameplate: your target's (a debuff's Position), or every enemy's
	-- (a debuff's Every Nameplate, or a rule that turns Every Nameplate on). The Nameplates
	-- section shows only then: its rows place those icons and hide WoW's own (Purge on a
	-- nameplate always sits right of the health bar, and WoW shows no icon of its own for it)
	local function PlatesUsed()
		if DebuffsAt("plate") then return true end
		for _, key in ipairs(PLATE_DEBUFFS) do
			if Call("TT_Get", key, "everyPlate") then return true end
		end
		local rules = Call("TT_Rules")
		if type(rules) == "table" then
			for _, r in ipairs(rules) do
				if type(r) == "table" and r.part == "plates:on" then return true end
			end
		end
		return false
	end
	local function NoPlates() return NotLoaded() or not PlatesUsed() end
	-- what a search finds in the Spells row and the Rules card (they draw themselves, so this
	-- text is never shown): every word the row, its menus and the card draw, and the places
	-- the Rules list offers (the bosses only show once a place is picked: too many to list)
	local ICONS_SEARCH = "Flame Shock, Frost Shock, Stormstrike and Purge. Show: In And Out Of Combat, Only In"
		.. " Combat or Only Out Of Combat. Places: Open World, Dungeons, Raids, Battlegrounds, Arenas; Copy Show And"
		.. " Places To All Spells. Position: A Spot You Place, Your Target's Nameplate or Under The Target Frame."
		.. " Look: Icon Size, Show Time Left, Sweep (Radial (Clock), Vertical - Grays Out, Vertical - Fills Back In or None), Sweep Direction (From The Top or From The Bottom), Show Charges, Glow, Show The Buff's"
		.. " Picture; Copy Look To All Spells. Skip Long Buffs, Longer Than, Check Every Boss, Warn When It's"
		.. " Missing, Show On Every Enemy's Nameplate. Copy Settings, Paste Settings, Copy Settings To, All Spells,"
		.. " Hide This Spell, Show This Spell, Reset This Spell. Flame Shock, Frost Shock and Stormstrike show while"
		.. " they are on your target; Purge lights up when your target has a Magic buff you can remove."
		.. " Next Shock (Flame Shock's menu): Show Next Shock; When Flame Shock Is On, Show Earth Shock or Frost Shock;"
		.. " Show Flame Shock Again At (seconds left); Look When It's Time to Cast."
	local RULES_SEARCH = "Rules. Example: in Molten Core, fighting Shazzrah, turn the Purge Reminder on. Any Raid,"
		.. " Any Dungeon, Battlegrounds, Arenas, Open World, Any Boss, Anyone, A Target You Name. Purge Reminder,"
		.. " Missing Warnings, Every Enemy's Nameplate, Flame Shock, Frost Shock, Stormstrike: On or Off. Add Rule."
	local rulesSearch
	local function RulesSearch()
		if rulesSearch then return rulesSearch end
		local text = RULES_SEARCH
		if SPCompat and SPCompat.FOREVER then
			text = text .. " On WoW: Forever a boss rule turns on at the pull; a rule that names a target works in the open world."
		end
		local places = Call("TT_RulePlaces")
		if type(places) ~= "table" or #places == 0 then return text end   -- not there yet: asked again next time
		local names = {}
		for i, p in ipairs(places) do names[i] = tostring(p.text) end
		rulesSearch = text .. " " .. table.concat(names, ", ") .. "."
		return rulesSearch
	end
	local args = {
		module_missing_note = {
			type = "description", width = "full", hidden = Loaded,
			name = "|cffffa040Target Tracker is not loaded. Turn on ShamanPower [Target Tracker] in the AddOns list, then type /reload.|r",
		},
		-- the Spells row and the Rules card: the settings window draws them (TTIcons.lua,
		-- TTRules.lua); the text is what a search finds
		iconsHeader = { type = "header", name = "Spells" },
		ttIcons = { type = "description", width = "full", hidden = NotLoaded, desc = ICONS_SEARCH,
			name = "Click a spell to show or hide it. Right-click it to set it up: Show, Places, Look and more. Copy"
				.. " and paste the settings from spell to spell." },
		rulesHeader = { type = "header", name = "Rules" },
		ttRules = { type = "description", width = "full", hidden = NotLoaded, desc = RulesSearch,
			name = "Turn one of these on or off by itself in a place or against a boss: in a raid, a dungeon,"
				.. " Battlegrounds, Arenas or the open world, fighting any boss, one boss, anyone or a target you name." },
		positionHeader = { type = "header", name = "Position" },
		-- (3.0.9.22: Where Your Debuffs Show is each debuff's own Position now, in its right-click menu)
		arrange = { type = "select", name = "Arrange As", width = 1.0, hidden = NotLoaded,
			desc = "Your debuffs side by side in a row, or one above the other in a column.",
			values = { row = "Row", column = "Column" }, sorting = { "row", "column" },
			get = function() return Page("arrange", "row") end,
			set = function(_, v) Call("TT_SetPage", "arrange", v) end },
		-- the Nameplates section (only while your debuffs can show on a nameplate: PlatesUsed):
		-- where they sit on one (your target's, and every enemy's for Every Nameplate), a nudge
		-- from there, and WoW's own icons for them
		platesHeader = { type = "header", name = "Nameplates" },
		plateSpot = { type = "select", name = "Position on Nameplate", width = 1.4, hidden = NoPlates,
			desc = "Where your debuffs sit on a nameplate: your target's, and every enemy's for the spells with Show On"
				.. " Every Enemy's Nameplate on. Below the health bar puts them under its cast bar, so they never cover a cast you"
				.. " want to interrupt. Purge sits right of the health bar.",
			values = { above = "Above the name", below = "Below the health bar", left = "Left of the health bar",
				right = "Right of the health bar" },
			sorting = { "above", "below", "left", "right" },
			get = function() return Page("plateSpot", "above") end,
			set = function(_, v) Call("TT_SetPage", "plateSpot", v) end },
		plateY = { type = "range", name = "Up / Down", min = -60, max = 120, step = 1, width = 1.0, hidden = NoPlates,
			desc = "Moves your debuffs on nameplates up (higher numbers) or down (lower numbers) from the Spot On The Nameplate.",
			get = function() return Page("plateY", 0) end,
			set = function(_, v) Call("TT_SetPage", "plateY", v) end },
		plateX = { type = "range", name = "Left / Right", min = -80, max = 80, step = 1, width = 1.0, hidden = NoPlates,
			desc = "Moves your debuffs on nameplates right (higher numbers) or left (lower numbers) from the Spot On The Nameplate.",
			get = function() return Page("plateX", 0) end,
			set = function(_, v) Call("TT_SetPage", "plateX", v) end },
		-- (WoW: Forever redraws WoW's row without them, as the game hides which spell each of WoW's icons is
		-- in a fight; Anniversary hides WoW's icon for each of them)
		hideGame = { type = "toggle", name = "Hide WoW's Own Icons", width = 1.4, hidden = NoPlates,
			desc = function()
				if SPCompat and SPCompat.FOREVER then
					return "WoW's nameplates can show your Flame Shock, Frost Shock and Stormstrike too. On: on a nameplate"
						.. " where Target Tracker shows your spells (your target's, and every enemy's for the spells with"
						.. " Show On Every Enemy's Nameplate on), WoW's own row of your debuffs is redrawn without them, in fights too. You"
						.. " see each spell once, and your other debuffs stay. With Above the name, yours sit at the name and"
						.. " your other debuffs go on top of them. Off: WoW's row stays as it is, and Above the name puts"
						.. " yours on top of it. To hide every one of your debuffs on enemy nameplates, not only the ones"
						.. " Target Tracker shows, turn off Personal Debuffs in WoW's Nameplates settings."
				end
				return "WoW's nameplates can show your Flame Shock, Frost Shock and Stormstrike too. On: WoW's own icon"
					.. " for one of them hides on a nameplate where Target Tracker shows that spell (your target's, and"
					.. " every enemy's for the spells with Show On Every Enemy's Nameplate on), so you see it once. Your other debuffs stay,"
					.. " and with Above the name yours sit on top of them. Off: WoW's icons stay, and Above the name puts"
					.. " yours on top of WoW's row. To hide every one of your debuffs on enemy nameplates, not only the"
					.. " ones Target Tracker shows, turn off Personal Debuffs in WoW's Nameplates settings."
			end,
			get = function() return Page("hideGame", true) and true or false end,
			set = function(_, v) Call("TT_SetPage", "hideGame", v and true or false) end },
		move = { type = "execute", name = "Move Your Debuffs", width = 1.0,
			desc = "Unlocks just your debuffs' box: drag it where you want it, then press Done to come back here.",
			hidden = function() return NotLoaded() or not DebuffsInSpot() end,
			func = function() Call("TT_Move", "debuffs") end },
		movePurge = { type = "execute", name = "Move Purge", width = 1.0,
			desc = "Unlocks just Purge's box: drag it where you want it, then press Done to come back here.",
			hidden = function() return NotLoaded() or not PurgeOnScreen() end,
			func = function() Call("TT_Move", "purge") end },
		spacing = { type = "range", name = "Spacing", min = 0, max = 40, step = 1, width = 1.0, hidden = NotLoaded,
			desc = "The gap between your debuffs.",
			get = function() return Page("spacing", 6) end,
			set = function(_, v) Call("TT_SetPage", "spacing", v) end },
		-- the two spots, and the nameplate nudges (Up / Down, Left / Right) back to 0
		reset = { type = "execute", name = "Reset Position", width = 1.0,
			desc = "Puts your debuffs and Purge back at their default positions, and Up / Down and Left /"
				.. " Right on nameplates back to 0.",
			hidden = function() return NotLoaded() or not (DebuffsInSpot() or PurgeOnScreen() or PlatesUsed()) end,
			func = function()
				Call("TT_ResetPositions")
				Call("TT_SetPage", "plateY", 0)
				Call("TT_SetPage", "plateX", 0)
			end },
	}
	-- Position as D45 drew it; the Nameplates section under it (its heading hides with its rows)
	args.enabled = { type = "toggle", width = "full", name = "Enable Target Tracker", hidden = NotLoaded,
		desc = "Turn Target Tracker on or off. Every spell's settings stay as they are.",
		get = function() return ShamanPower.TT_Enabled and ShamanPower:TT_Enabled() or false end,
		set = function(_, v) if ShamanPower.TT_SetEnabled then ShamanPower:TT_SetEnabled(v) end end }
	SP.OrderSettingsBands({ args = args }, {
		{ keys = { "module_missing_note" } },   -- a warning stays on top
		{ header = "iconsHeader", name = "Spells", keys = { "ttIcons" } },
		{ header = "rulesHeader", name = "Rules", keys = { "ttRules" } },
		{ keys = { "enabled" } },   -- under the pictures (every icon page, 2026-10-17)
		{ header = "positionHeader", name = "Position", keys = { "move", "movePurge", "arrange", "spacing", "reset" },
			names = { move = "Move the Debuffs", movePurge = "Move the Purge Reminder", arrange = "Layout", reset = "Reset Target Tracker Positions" } },
		{ header = "platesHeader", name = "Nameplates", keys = { "plateSpot", "hideGame", "plateY", "plateX" } },
	})
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[args.ttIcons] = "ttIcons"
	SP.OptionCustomRow[args.ttRules] = "ttRules"
	SP.options.args.fluffy.args.targettracker_section = { order = 9.6, type = "group", name = "Target Tracker", args = args }
end


-- Totem Bar > Duration Bars: which totems get the pulse bar and the pulse flash is each totem's
-- menu on Totem Bar > Bar now (A15: ShamanPower_Config TotemBarIcons.lua, Pulse Bar / Pulse
-- Flash), in place of "Only Show Pulse Bars / Pulse Flash for Specific Totems" and their two
-- lists of 9. The saved lists are the same (pulseOnlySome / pulseTotemsOff, pulseFlashOnlySome /
-- pulseFlashTotemsOff: ShamanPower:PulsePartsOff reads them); one line says where they went.
do
	local SP = ShamanPower
	local sec = SP.options.args.fluffy.args.totembar_duration_section
	local args = sec and sec.args
	if args then
		args.pulse_totems_note = {
			order = 9, type = "description", width = "full",
			name = "Which totems get the pulse bar and the pulse flash: right-click a totem on Totem Bar > Bar, then Pulse Bar"
				.. " or Pulse Flash.",
			hidden = function() return SP.opt.pulseBarPosition == "none" end,
		}
	end
end

-- Shield Charges: the charge bar shown with neither the icon nor the number (nothing for
-- it to sit beside, so its direction is only Horizontal or Vertical)
function ShamanPower:ShieldChargeBarAlone()
	local s = self.opt and self.opt.shieldChargeDisplay
	if s and s.showChargeBar and not s.showIcon and s.showNumber == false then return true end
	return false
end

-- Cooldown Bar (A13, 3.0.8): one page, no tabs. The Items row (ShamanPower_Config
-- CdbarIcons.lua: click an item to show or hide it, right-click it for its settings, drag
-- it to move it), then only what is about the whole bar: Bar (Appearance > Cooldown
-- Bar's rows), Progress Bars and Time, Effects (the look; which effect each item plays is
-- in its menu) and Position. The same option objects as before (moved, not copied); the
-- old groups stay as their holders (the item menus and Appearance > Themes read them there)
-- and their old addresses land on this page. On / off: the switch beside Cooldown Bar in
-- the sidebar (Window.lua POWER_CDBAR). The Cooldown Bar Flyouts rows (Appearance >
-- Flyouts) move into the shield's and the imbue's menu > Flyout.
do
	local SP = ShamanPower
	local F = SP.options.args.fluffy.args
	local items, disp, fx, app = F.cdbar_items_section.args, F.cooldown_display_section.args,
		F.cdbar_effects_section.args, F.cooldownbar_appearance.args
	SP.MoveSettingsOptions({ "fluffy", "flyout_appearance" }, { "fluffy", "cdbar_items_section" },
		{ "cdbar_flyout_direction", "cooldownFlyoutButtonSize", "cooldownFlyoutOpacity" })
	-- what a search finds in the Items row (it draws itself, so this text is never shown): every item and
	-- every word its right-click menu draws, so a search for a setting that moved into a menu lands here
	local CDBAR_ICONS_SEARCH = "Items: Lightning Shield, Water Shield, Totemic Call, Totemic Recall, Reincarnation, Ankh,"
		.. " Nature's Swiftness, Mana Tide Totem, Bloodlust, Heroism, Weapon Imbue, Shamanistic Rage, Elemental Mastery,"
		.. " Lightning Mastery, Rage of the Farseer, Totemic Projection, Riptide, Grounding Totem. Click an item to show or hide it on the bar, right-click it for its"
		.. " settings, drag it to change its place (the bar's order). Show: Only When Running Out, Only When Missing,"
		.. " Count Oils and Stones as Your Imbue, Only When Almost Ready,"
		.. " Then Hide Again, Until Used; Running Out At, Almost Ready At (seconds). Where: Cooldown Bar or Totem Bar."
		.. " Look: Button Style (Same As The Totem Bar), Sweep (Radial, Vertical - Grays Out, Vertical - Fills Back In or"
		.. " None), Sweep Direction, Progress Bar, Progress Bar Color (Spell Color), Time Left On The Icon, Ankh Count."
		.. " Charges: Charge Count, Color The Count, Charge Bar. Effects: Cooldown Ready, Cooldown Almost Ready, Shield"
		.. " Gone, Weapon Imbue Gone, Red X Until You Cast A Shield Again, Red X Until You Imbue Again, Turns Red While"
		.. " Missing, Running Out, Time Turns Red While Running Out, Test This Item's Effects. Clicks: Right-Click Casts"
		.. " Your Other Shield. Flyout: Cooldown Flyout Direction, Icon Size, Opacity. Keybind: Set Keys In Keybind Mode."
		.. " Copy Settings, Paste Settings, Copy Settings To, Copy To All Items, Hide This Item, Reset This Item."
		.. " Add an Item or Spell (your own, by name or ID, clickable), Remove From the Cooldown Bar."
	local args = {
		cdbarIcons = { type = "description", width = "full", name = " ", desc = function()
			-- (Totemic Recall, or WoW: Forever's Totemic Call, on the totem bar: its icon is on Totem Bar > Bar, and the
			-- search finds it there. Anniversary's Totemic Recall item is named Totemic Call: both names go.)
			local text = CDBAR_ICONS_SEARCH
			if ShamanPower:RecallOnTotemBarPage() then
				text = text:gsub(SPCompat.FOREVER and "Totemic Recall, " or "Totemic Call, Totemic Recall, ", "")
			end
			if ShamanPower:CallOnTotemBarPage() then text = text:gsub("Totemic Call, ", "") end
			return text
		end },
		cdbar_fx_note = { type = "description", width = "full",
			name = "Which effect each item plays, and when: right-click the item, then Effects." },
		-- at the top, where it is seen: a button into Unlock UI (Done there ends it), as the other pages'
		-- Move buttons; the old "Unlock Bar (move)" switch stays in the old tab's table, unused here
		cdbar_move = { type = "execute", width = "full", name = "Move the Cooldown Bar",
			desc = "Unlocks only the Cooldown Bar: drag its box where you want it, then press Done. It can't be done in a fight.",
			func = function() SP:UnlockModuleFrames("cooldownbar") end },
		-- (3.0.9.2, the owner: room for the glows) Button Spacing on Appearance > Cooldown Bar, here too
		cdbar_spacing = { type = "range", width = 1.0, name = "Space Between Icons", min = 0, max = 20, step = 1,
			desc = "The space between the cooldown bar's buttons, in pixels, so glows have room. The same as Button Spacing on Appearance > Cooldown Bar.",
			disabled = function() return not SP.opt.showCooldownBar end,
			get = function() return SP.opt.cooldownBarPadding or 2 end,
			set = function(_, v) SP.opt.cooldownBarPadding = v; SP:UpdateCooldownBar() end },
		-- 3.0.9: Click Through The Cooldown Bar, as the Totem Bar's (ShamanPowerClickThrough.lua)
		cdbar_click_through = {
			type = "select", width = 1.5,
			name = "Click Through The Cooldown Bar",
			desc = "The bar ignores the mouse: no tooltip, no click, no flyout from hovering. Clicks land on whatever is behind it."
			.. " Your keybinds still cast. In Combat: the game turns it on the moment a fight starts and off when it"
			.. " ends, so the bar is yours again between fights.",
			values = { off = "Off", combat = "In Combat", always = "Always" },
			sorting = { "off", "combat", "always" },
			get = function() return SP:CooldownBarClickThrough() end,
			set = function(_, value)
				SP.opt.cdbarClickThrough = value
				if InCombatLockdown() then print("|cff0070ddShamanPower:|r Click Through The Cooldown Bar changes when the fight ends.") end
				SP:ApplyClickThrough()
			end,
		},
		-- (3.0.9.22, splash on Discord 11-29) a clickable icon lights up under the mouse, as the totem bar's buttons do
		cdbar_mouseover_highlight = {
			type = "toggle", width = "full",
			name = "Highlight On Mouseover",
			desc = "An icon you can click lights up while your mouse is on it, the same faint white the totem bar's buttons"
				.. " show. Reincarnation can't be cast with a click, so it never lights up.",
			get = function() return SP.opt.cdbarMouseoverHighlight == true end,
			set = function(_, v) SP.opt.cdbarMouseoverHighlight = v and true or nil; SP:ApplyCdbarHighlight() end,
		},
		-- (3.0.9.26, Hot Dork on Discord 12-19) the shield and imbue buttons click like the totem bar's (Totem Bar >
		-- Clicks: Right-Click Pulls That Totem Back; the totem flyouts' cast and assign clicks). Each off to start.
		cdbar_remove_shield = {
			type = "toggle", width = "full",
			name = "Right-Click Removes Your Shield",
			desc = WithNotes(function()
				local text = "Right-clicking the shield button takes your Lightning Shield or Water Shield off."
				if SPCompat.FOREVER then text = text .. " It works like Right-Click Pulls That Totem Back on the totem bar." end
				text = text .. " Works in fights. It takes the right-click before Right-Click Casts Your Other Shield. Your key"
					.. " and the left-click still cast your shield. When Flyout Requires Right-Click opens your shield flyout"
					.. " with the right-click, shift+right-click removes your shield instead."
				if SPCompat.FOREVER then
					text = text .. " With Swap Left and Right Click on, the two clicks trade: left-click removes, right-click casts."
				end
				return text
			end,
				function() return SP.ShieldFlyoutTakesRightClick and SP:ShieldFlyoutTakesRightClick() end,
				"\"Flyout Requires Right-Click\" is on and the shield flyout takes the right-click, so shift+right-click removes your shield."),
			get = function() return SP.opt.cdbarRightClickRemovesShield == true end,
			set = function(_, v)
				SP.opt.cdbarRightClickRemovesShield = v and true or nil
				if InCombatLockdown() then print("|cff0070ddShamanPower:|r Right-Click Removes Your Shield changes when the fight ends.") end
				SP:RecreateCooldownBar()
			end,
		},
		-- (TBC Anniversary only: on WoW: Forever the game's way to take an imbue off doesn't see shaman imbues)
		cdbar_remove_imbue = {
			type = "toggle", width = "full",
			name = "Right-Click Removes Your Weapon Imbue",
			desc = WithNotes("Right-clicking the weapon imbue button takes the imbue off your main hand, and"
				.. " shift+right-click takes it off your off hand. Works in fights. While this is on, the button's right-click"
				.. " no longer puts your imbue on your off hand; the flyout still can. Left-click and your key still cast"
				.. " your imbue. When Flyout Requires Right-Click opens your imbue flyout with the right-click,"
				.. " shift+right-click takes the imbue off your main hand instead.",
				function() return SP.ImbueFlyoutTakesRightClick and SP:ImbueFlyoutTakesRightClick() end,
				"\"Flyout Requires Right-Click\" is on and the imbue flyout takes the right-click, so shift+right-click"
				.. " takes the imbue off your main hand.",
				function() return SP.CdbarFlyoutsLikeTotems and SP:CdbarFlyoutsLikeTotems() end,
				"Flyouts Click Like the Totem Flyouts is on: with two weapons, shift+left-click in the flyout puts an imbue"
				.. " on your off hand."),
			hidden = function() return SPCompat.FOREVER and true or false end,
			get = function() return SP.opt.cdbarRightClickRemovesImbue == true end,
			set = function(_, v)
				SP.opt.cdbarRightClickRemovesImbue = v and true or nil
				if InCombatLockdown() then print("|cff0070ddShamanPower:|r Right-Click Removes Your Weapon Imbue changes when the fight ends.") end
				SP:RecreateCooldownBar()
			end,
		},
		cdbar_flyouts_like_totems = {
			type = "toggle", width = "full",
			name = "Flyouts Click Like the Totem Flyouts",
			desc = function()
				local text = "In the shield and weapon imbue flyouts, left-click only casts: the button keeps the shield or imbue"
					.. " it has. Right-click puts it on the button without casting. This is how the totem flyouts click."
					.. " With two weapons, shift+left-click casts the imbue on your off hand and shift+right-click makes it"
					.. " your off hand's.\n\nOff: left-click casts and puts it on the button. The shield's right-click puts it"
					.. " on the button without casting, and the imbue's right-click casts it on your off hand."
				if SPCompat.FOREVER then
					text = text .. "\n\nSwap Left and Right Click trades the two clicks."
				else
					text = text .. "\n\nSwap Left and Right Click in Flyouts trades the two clicks, as on the totem flyouts."
				end
				return text
			end,
			get = function() return SP.opt.cdbarFlyoutsClickLikeTotems == true end,
			set = function(_, v)
				SP.opt.cdbarFlyoutsClickLikeTotems = v and true or nil
				if InCombatLockdown() then print("|cff0070ddShamanPower:|r Flyouts Click Like the Totem Flyouts changes when the fight ends.") end
				SP:RecreateCooldownBar()
			end,
		},
	}
	local function take(src, keys) for _, k in ipairs(keys) do if src[k] then args[k] = src[k] end end end
	take(app, { "cdbarLayout", "icon_shape", "icon_dark", "cooldownBarScale", "cooldownBarOpacity", "cooldownBarPadding",
		"hide_cooldown_bar_frame", "cooldownBarFullOpacityWhenActive", "frame_edge", "icon_borders_square" })
	take(disp, { "cdbar_show_progress_bars", "cdbar_progress_position", "cdbar_progress_height", "cdbar_gradient_direction", "cdbar_duration_text",
		"cdbar_duration_text_size", "cdbar_countdown_colors", "cdbar_timer_colors", "cdbar_numbers_note", "cdbar_numbers_button" })
	take(fx, { "cdbarCueLook", "cdbarCueSignature", "cdbar_test" })
	take(SP.options.args.fluffy.args.cdbar_items_section.args, { "show_cooldown_bar" })
	-- two to a line where they pair up
	for _, k in ipairs({ "cdbarLayout", "icon_shape", "icon_dark", "cooldownBarScale", "cooldownBarOpacity", "cooldownBarPadding",
		"hide_cooldown_bar_frame", "cooldownBarFullOpacityWhenActive", "frame_edge", "icon_borders_square",
		"cdbar_progress_position", "cdbar_progress_height", "cdbar_gradient_direction", "cdbar_duration_text",
		"cdbar_duration_text_size", "cdbar_countdown_colors", "cdbar_timer_colors", "cdbarCueLook", "cdbarCueSignature" }) do
		if args[k] then args[k].width = 1.0 end
	end
	if args.cdbarCueSignature then
		args.cdbarCueSignature.desc = "Sets each effect's style to the look's own move (Elemental: Shine, Element flare, Shield"
			.. " burst, and Frame drains for Running Out and Cooldown Almost Ready. Signal: Dot, Corner flag, Border blink +"
			.. " flag, and Bar under it for Running Out and Cooldown Almost Ready). Turning it off puts your own styles back."
			.. " Needs an Effects Look other than Standard."
	end
	if args.cdbar_test then
		args.cdbar_test.desc = "The first cooldown plays Cooldown Ready, the imbue Weapon Imbue Gone and the shield Shield Gone,"
			.. " in the styles each item has (right-click an item, then Effects). Running Out and Cooldown Almost Ready play"
			.. " for 3 seconds, then Turns Red While Missing for 3 more when it is on."
	end
	-- the bar-wide rows ask the items now: any item with a progress bar, any with its time on the icon
	local function anyItem(name, shared)
		if SP.CdItemAny then return SP:CdItemAny(name) end
		return shared()
	end
	local function anyBar() return anyItem("progressBar", function() return SP.opt.cdbarShowProgressBars ~= false end) end
	local function anyTime() return anyItem("timeOnIcon", function() return SP.opt.cdbarShowCDText ~= false end) end
	local function noBars() return not anyBar() end
	if args.cdbar_progress_position then args.cdbar_progress_position.disabled = noBars end
	if args.cdbar_progress_height then args.cdbar_progress_height.disabled = noBars end
	if args.cdbar_gradient_direction then
		args.cdbar_gradient_direction.hidden = function() return SP.opt.barGradient == nil or noBars() end
	end
	local function numbersHidden()
		return not (SP.EngineCooldownsOn and SP:EngineCooldownsOn() and not SP:CountdownNumbersEnabled()
			and (anyTime() or (SP.opt.cdbarDurationTextLocation or "none") ~= "none"))
	end
	if args.cdbar_numbers_note then args.cdbar_numbers_note.hidden = numbersHidden end
	if args.cdbar_numbers_button then args.cdbar_numbers_button.hidden = numbersHidden end
	F.cdbar_page = { type = "group", name = "Cooldown Bar", order = 12, args = args }
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[args.cdbarIcons] = "cdbarIcons"
	SP.OrderSettingsBands(F.cdbar_page, {
		{ header = "items_header", name = "Items", keys = { "cdbarIcons" } },
		{ keys = { "show_cooldown_bar" } },   -- under the pictures (every icon page, 2026-10-17)
		{ header = "bar_header", name = "Bar", keys = { "cdbarLayout", "icon_shape", "icon_dark", "cooldownBarScale", "cooldownBarOpacity",
			"cooldownBarPadding", "hide_cooldown_bar_frame", "cooldownBarFullOpacityWhenActive", "frame_edge", "icon_borders_square" } },
		{ header = "clicks_header", name = "Clicks", keys = { "cdbar_click_through", "cdbar_mouseover_highlight",
			"cdbar_remove_shield", "cdbar_remove_imbue", "cdbar_flyouts_like_totems" } },
		{ header = "progress_header", name = "Progress Bars and Time", keys = { "cdbar_show_progress_bars", "cdbar_progress_position", "cdbar_progress_height",
			"cdbar_gradient_direction", "cdbar_duration_text", "cdbar_duration_text_size", "cdbar_countdown_colors", "cdbar_timer_colors", "cdbar_numbers_note", "cdbar_numbers_button" },
			names = { cdbar_duration_text = "Time Text Position", cdbar_duration_text_size = "Time Text Size" } },
		{ header = "position_header", name = "Position & Size", keys = { "cdbar_move", "cdbar_spacing" } },
		{ header = "effects_header", name = "Effects", keys = { "cdbar_fx_note", "cdbarCueLook", "cdbarCueSignature" } },
		{ header = "test_header", name = "Test", keys = { "cdbar_test" } },
	})
	-- the old tabs' addresses (settings links, patch notes, search paths kept in old notes) open this page
	for _, old in ipairs({ "cdbar_items_section", "cdbar_order_section", "cooldown_display_section", "cdbar_effects_section",
		"cooldownbar_appearance" }) do
		SP.SettingsPathAliases["fluffy/" .. old] = { "fluffy", "cdbar_page" }
	end
end

-- Shield Charges (A17, 3.0.8): one page. The Shields row (ShamanPower_Config ShieldIcons.lua:
-- click a shield to show or hide its charges, right-click it for all of its settings: each
-- shield owns its own, nothing shared), then only Position (Lock Position, Move). On / off:
-- the switch beside Shield Charges in the sidebar (Window.lua POWER_SHIELDCHARGES). The old
-- group stays as the holder of its rows (Expiring Alerts and Appearance > Themes still build
-- from the same helpers); its old address lands on this page.
do
	local SP = ShamanPower
	local F = SP.options.args.fluffy.args
	local sc = F.shieldcharges_section.args
	-- what a search finds in the Shields row (it draws itself, so this text is never shown): every shield
	-- and every word its right-click menu draws, so a search for a setting that moved into a menu lands here
	local SHIELDS_SEARCH = "Shields: Lightning Shield, Water Shield, Earth Shield. Show Player Shield Charges, Show Earth"
		.. " Shield Charges: click a shield to show or hide its charges, right-click it for its settings. Show: While It's Up,"
		.. " Always (Gray While It's Not Up), In Fights, While It's Up, In Fights (Gray While It's Not Up); Hide Out of Combat,"
		.. " Hide When No Shields. Scale, Opacity. Icon & Number: Shield Icon, Show Shield Icon, Number, Show Number, Number"
		.. " Position (Center, Bottom-Right Corner). Charge Bar: Show Charge Bar, Look (Bar, Glowing Orbs, Shield Icon Orbs,"
		.. " Flat Orbs, Storm Orbs, Tide Orbs, Bubble Orbs, Foam Orbs, Stone Ring Orbs, Leaf Wreath Orbs, Spiked Stone Orbs),"
		.. " Lightning Shield Look, Water Shield Look, Earth Shield Look, Direction, Charge Bar Direction (Below, Above, Vertical),"
		.. " Texture, Charge Bar Texture, Orb Color, Empty Orbs, Show Empty Orbs, Animated Lightning, Animated Water, Animated"
		.. " Earth. Color: Charge Color, Lightning Shield Charge Color, Water Shield Charge Color, Earth Shield Charge Color,"
		.. " Gradient, Charge Bar Gradient, Gradient Direction, Start From Its Own Color, First Color, Second Color, Fade To,"
		.. " Default Color, Default Charge Colors. Sound: Sound When It Drops, Sound When Your Shield Drops, Shield Drop Sound,"
		.. " Test Sound. Copy Settings, Paste Settings, Copy Settings To, Copy To All Shields, Hide This Shield, Reset This Shield."
	local function anyFightsOnly()
		if InCombatLockdown() or not SP.ShieldOpt then return nil end
		local names = {}
		local noEarth = SP.ESTrackerUnavailable or (SPCompat and SPCompat.FOREVER)
		for _, s in ipairs({ "LS", "WS", "ES" }) do
			if not (s == "ES" and noEarth) and SP:ShieldOpt(s, "enabled") then
				local show = SP:ShieldOpt(s, "show")
				if show == "fights" or show == "fightsUp" then
					names[#names + 1] = (s == "LS" and "Lightning Shield") or (s == "WS" and "Water Shield") or "Earth Shield"
				end
			end
		end
		if #names == 0 then return nil end
		return names
	end
	local args = {
		shieldIcons = { type = "description", width = "full", name = " ", desc = SHIELDS_SEARCH },
		-- What You See (A17c): each shield's real display (ShieldIcons.lua draws it)
		shieldPreview = { type = "description", width = "full", name = " ",
			desc = "What You See: each shield's charges as they look on your screen, with its own settings. Click one to watch it use its charges." },
		-- a shield whose Show is a fights-only choice: says why it isn't on screen now
		shieldcharges_fights_note = { type = "description", width = "full",
			name = function()
				local n = anyFightsOnly()
				if not n then return "" end
				local who = table.concat(n, " and ")
				return "|cffffa040" .. who .. ((#n > 1) and " show" or " shows") .. " only in fights, so you won't see "
					.. ((#n > 1) and "them" or "it") .. " now. Its menu's Show changes that.|r"
			end,
			hidden = function() return anyFightsOnly() == nil end },
		-- at the top of Position: a button into Unlock UI (Done there ends it), a box per shield
		shieldcharges_move = { type = "execute", width = 1.0, name = "Move",
			desc = "Hides this window and draws a box round each shield's charges on your screen. Drag them where you want"
				.. " them, then press Done. The mouse wheel over a box is that shield's Scale. It can't be done in a fight.",
			func = function()
				if SP.ShieldChargesRefuseInCombat and SP.ShieldChargesRefuseInCombat() then return end
				SP:UnlockModuleFrames("shieldcharges")
			end },
	}
	args.module_missing_note = sc.module_missing_note
	args.shieldcharges_locked = sc.shieldcharges_locked
	if args.shieldcharges_locked then
		args.shieldcharges_locked.width = 1.0
		args.shieldcharges_locked.desc = "Locks every shield's charges in place (click-through)."
		local set = args.shieldcharges_locked.set
		args.shieldcharges_locked.set = function(info, v)
			if SP.ShieldChargesRefuseInCombat and SP.ShieldChargesRefuseInCombat() then return end
			set(info, v)
		end
	end
	-- (WoW: Forever) ONE switch: on = the Cooldown Manager set up for the shields (the first-time dialog does the same)
	-- and its own shield icon hidden; off = the game's icon back, and (3.0.9.26) what the setup changed of the player's
	-- (the layout in use, the Cooldown Manager on, the Tracked Buffs bar) put back
	args.shieldcharges_cdm = { type = "toggle", width = 1.5, name = "Set Up The Cooldown Manager",
		desc = "On: ShamanPower sets up WoW's Cooldown Manager to watch Lightning Shield and Water Shield (one reload) and hides WoW's own shield icon. Off: WoW's shield icon shows again, and WoW's Cooldown Manager goes back to the layout you used before (one reload).",
		hidden = function() return not (SPCompat and SPCompat.FOREVER) end,
		get = function() return SP.opt.cdmHideShieldIcon == true end,
		set = function(_, v)
			if not v then
				-- (3.0.9.26, ResidentRedhead) what the setup changed goes back: a question, its button reloads (nothing of
				-- the player's changed: the switch just goes off, as before)
				if SP.CdmPutBackAsk and SP:CdmPutBackAsk() then return end
				SP.opt.cdmHideShieldIcon = false
				if SP.ShieldGoneBindQueue then SP:ShieldGoneBindQueue() end
			elseif SP.ShieldGoneCdmReady and SP:ShieldGoneCdmReady() and SP.ShieldGoneLayoutComplete and SP:ShieldGoneLayoutComplete() then
				SP.opt.cdmHideShieldIcon = true   -- (ShamanPower's layout is up and whole: nothing to set up, just the icon)
				if SP.ShieldGoneBindQueue then SP:ShieldGoneBindQueue() end
			elseif SP.ShieldGoneOffer then
				SP:ShieldGoneOffer()   -- the dialog: Set It Up and Reload (the switch is on after the reload) or Not Now (it stays off)
			end
		end }
	args.shieldcharges_cdm_desc = { type = "description", width = "full",
		name = "During a fight, WoW hides your Lightning Shield and Water Shield from addons. "
			.. "Turn this on and ShamanPower sets up WoW's Cooldown Manager to watch them for you, "
			.. "hides WoW's own shield icon so you don't see it twice, and reloads once.",
		hidden = function() return not (SPCompat and SPCompat.FOREVER) end }
	-- (3.0.9.9) Sound: how loud your shield's drop sound is, as Expiring Alerts' Alert Volume (a Discord ask)
	args.shieldcharges_sound_volume = { type = "range", width = 1.5, name = "Shield Sound Volume", min = 0, max = 100, step = 1,
		desc = "How loud Lightning Shield and Water Shield's Sound When Shield Ends plays. Earth Shield's plays at"
			.. " Expiring Alerts' Alert Volume."
			.. ((SPCompat and SPCompat.FOREVER) and (" Below 100 needs the shield in WoW's Cooldown Manager (In Fights,"
			.. " above). Without it, WoW plays the sound at full volume.") or ""),
		disabled = function() return not (SP.ShieldSoundOn and (SP:ShieldSoundOn(1) or SP:ShieldSoundOn(2))) end,
		get = function() return SP.ShieldSoundVolume and SP:ShieldSoundVolume() or 100 end,
		set = function(_, v) if SP.SetShieldSoundVolume then SP:SetShieldSoundVolume(v) end end }
	F.shieldcharges_page = { type = "group", name = "Shield Charges", order = 17, args = args }
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[args.shieldIcons] = "shieldIcons"
	SP.OptionCustomRow[args.shieldPreview] = "shieldPreview"
	F.shieldcharges_page.args.shieldcharges_enabled = { order = 0.05, type = "toggle", width = "full", name = "Enable Shield Charges",
		desc = "Turn the on-screen shield charges on or off. Off remembers which shields were on; On brings those back.",
		hidden = function() return not (SP.ShieldChargesLoaded and SP.ShieldOpt and SP.SetShieldOpt) end,
		get = function() return (SP:ShieldOpt("LS", "enabled") or SP:ShieldOpt("WS", "enabled") or SP:ShieldOpt("ES", "enabled")) and true or false end,
		set = function(_, v)
			SP:EnsureProfileTable("shieldChargeDisplay")
			local d = SP.opt.shieldChargeDisplay
			if v then
				local last = type(d.lastOn) == "table" and d.lastOn or { LS = true, WS = true, ES = true }
				for _, w in ipairs({ "LS", "WS", "ES" }) do if last[w] then SP:SetShieldOpt(w, "enabled", true) end end
			else
				d.lastOn = { LS = SP:ShieldOpt("LS", "enabled") and true or false, WS = SP:ShieldOpt("WS", "enabled") and true or false,
					ES = SP:ShieldOpt("ES", "enabled") and true or false }
				for _, w in ipairs({ "LS", "WS", "ES" }) do SP:SetShieldOpt(w, "enabled", false) end
			end
		end }
	SP.OrderSettingsBands(F.shieldcharges_page, {
		{ keys = { "module_missing_note", "shieldcharges_fights_note" } },   -- a warning stays on top
		{ header = "shields_header", name = "Shields", keys = { "shieldIcons" } },
		{ keys = { "shieldcharges_enabled" } },   -- under the pictures (every icon page, 2026-10-17)
		{ header = "cdm_header", name = "In Fights (WoW: Forever)", keys = { "shieldcharges_cdm", "shieldcharges_cdm_desc" } },
		{ header = "preview_header", name = "Preview", keys = { "shieldPreview" } },
		{ header = "sound_header", name = "Sound", keys = { "shieldcharges_sound_volume" } },
		{ header = "position_header", name = "Position", keys = { "shieldcharges_move", "shieldcharges_locked" },
			names = { shieldcharges_move = "Move the Shield Charges", shieldcharges_locked = "Prevent Dragging and Let Clicks Through" } },
	})
	-- the old page's rows wrote the shared keys every shield read before the split: gone (each shield's
	-- menu has its own now). The old group keeps only what this page shares with it.
	for _, k in ipairs({ "both_off_note", "hide_ooc_note", "shieldcharges_player", "shieldcharges_earth", "shieldcharges_scale",
		"shieldcharges_opacity", "shieldcharges_show_icon", "shieldcharges_show_number", "shieldcharges_number_position",
		"shieldcharges_show_bar", "shieldcharges_look_ls", "shieldcharges_look_ws", "shieldcharges_look_es",
		"shieldcharges_orb_color", "shieldcharges_orb_empty", "shieldcharges_orb_anim", "shieldcharges_orb_anim_ws",
		"shieldcharges_orb_anim_es", "shieldcharges_bar_direction", "shieldcharges_bar_texture", "shieldcharges_hide_ooc",
		"shieldcharges_hide_none", "shieldcharges_drop_sound", "shieldcharges_drop_sound_picker",
		"shieldcharges_drop_sound_testsound", "shieldcharges_color_1", "shieldcharges_color_2", "shieldcharges_color_3",
		"shieldcharges_color_default", "chargeGradient", "chargeGradient_direction", "chargeGradient_own",
		"chargeGradient_color1", "chargeGradient_color2", "chargeGradient_fade", "look_header", "charge_colors_header",
		"behaviour_header", "sound_header" }) do
		sc[k] = nil
	end
	-- Appearance > Themes, Shield Charge Display: one row per shield (Q5) drawn from these (Themes.lua
	-- MODULE_EXTRAS): its own Charge Bar Texture and Gradient, the same settings as its menu here
	do
		local NAME = { LS = "Lightning Shield", WS = "Water Shield", ES = "Earth Shield" }
		local function texValues()
			local v = { default = "Default (as designed)" }
			for _, name in ipairs(SP.TextureList and SP:TextureList() or {}) do v[name] = name end
			return v
		end
		local function texSorting()
			local o = { "default" }
			for _, name in ipairs(SP.TextureList and SP:TextureList() or {}) do o[#o + 1] = name end
			return o
		end
		local function gradValues()
			local v = {}
			for _, g in ipairs(SP.GRADIENTS or {}) do v[g.key] = g.label end
			return v
		end
		local function gradSorting()
			local o = {}
			for _, g in ipairs(SP.GRADIENTS or {}) do o[#o + 1] = g.key end
			return o
		end
		local DIRS = { default = "Along the Bar (default)", ttb = "Top to Bottom", btt = "Bottom to Top", ltr = "Left to Right",
			rtl = "Right to Left" }
		local DIR_ORDER = { "default", "ttb", "btt", "ltr", "rtl" }
		for _, w in ipairs({ "LS", "WS", "ES" }) do
			local function gone()
				if not (SP.ShieldOpt and SP.ShieldChargesLoaded) then return true end
				if w == "ES" and (SP.ESTrackerUnavailable or SPCompat.FOREVER) then return true end
				return not SP:ShieldOpt(w, "bar")
			end
			local function look() return SP.ShieldOpt and SP:ShieldOpt(w, "look") or "bar" end
			local function noGradient() return gone() or not (look() == "bar" or look() == "glow" or look() == "flat") end
			local function grad() return SP.ShieldOpt and SP:ShieldOpt(w, "gradient") or "default" end
			local function set(name) return function(_, v) if not InCombatLockdown() then SP:SetShieldOpt(w, name, v) end end end
			sc["sctheme_texture_" .. w] = { type = "select", name = "Charge Bar Texture",
				desc = NAME[w] .. "'s own bar texture (the Bar look): it never follows Bar Texture. The same setting as its menu on"
					.. " Shield Charges > Charge Bar > Texture.",
				hidden = function() return gone() or look() ~= "bar" end,
				values = texValues, sorting = texSorting,
				get = function() return SP:ShieldOpt(w, "texture") or "default" end, set = set("texture") }
			sc["sctheme_gradient_" .. w] = { type = "select", name = "Charge Bar Gradient",
				desc = "Shades " .. NAME[w] .. "'s charge bar (and its Glowing and Flat orbs): its own, never Bar Gradient's. The same"
					.. " setting as its menu on Shield Charges > Color > Gradient.",
				hidden = noGradient, values = gradValues, sorting = gradSorting,
				get = function() return grad() end, set = set("gradient") }
			sc["sctheme_gradientDirection_" .. w] = { type = "select", name = "Gradient Direction",
				desc = "Where the gradient starts on screen.",
				hidden = function() return noGradient() or grad() == "default" end,
				values = DIRS, sorting = DIR_ORDER,
				get = function() return SP:ShieldOpt(w, "gradientDirection") or "default" end, set = set("gradientDirection") }
			sc["sctheme_gradientColor2_" .. w] = { type = "color", name = "Gradient Second Color",
				desc = "The color the Two-Tone gradient shades into. WoW gold to start.",
				hidden = function() return noGradient() or grad() ~= "two" end,
				get = function()
					local c = SP:ShieldOpt(w, "gradientColor2") or {}
					return c.r or 1, c.g or 0.82, c.b or 0
				end,
				set = function(_, r, g, b) if not InCombatLockdown() then SP:SetShieldOpt(w, "gradientColor2", { r = r, g = g, b = b }) end end }
		end
	end
	-- the old address (settings links, patch notes, Unlock UI's right-click) opens this page
	SP.SettingsPathAliases = SP.SettingsPathAliases or {}
	SP.SettingsPathAliases["fluffy/shieldcharges_section"] = { "fluffy", "shieldcharges_page" }
end

-- Expiring Alerts and Reactive Totems (A16, 3.0.8): icon pages. Each page keeps only what is
-- about the whole page; every alert is an icon in an Alerts row (ShamanPower_Config
-- AlertIcons.lua: click an alert on or off, right-click it for everything about that one
-- alert). On / off: the switch beside each page in the sidebar (Window.lua POWER_EXPIRING /
-- POWER_REACTIVE: the setting the Enable rows had). The rows that moved into the menus are
-- gone from the pages; their saved keys stay, and each alert uses them until it has its own.
do
	local SP = ShamanPower
	local F = SP.options.args.fluffy.args
	SP.OptionCustomRow = SP.OptionCustomRow or {}

	-- ---- Expiring Alerts ------------------------------------------------------------------
	local ea = F.expiringalerts_section.args
	-- what a search finds in the Alerts row (it draws itself, so this text is never shown): every alert
	-- and every word its right-click menu draws, the old rows' names too
	local EA_ICONS_SEARCH = "Alerts: Lightning Shield, Water Shield, Earth Shield (on your target), Earth Totems, Fire Totems,"
		.. " Water Totems, Air Totems, Main Hand, Off Hand. Shield Alerts, Totem Alerts, Weapon Imbue Alerts, Enable Shield"
		.. " Alerts, Enable Totem Alerts, Enable Imbue Alerts: click an alert to turn it on or off, right-click it for its"
		.. " settings. It Shows. When One Is Destroyed: Totem Destroyed, Alert On My Screen, Line in My Chat Window, Big Text"
		.. " on My Screen, Tell My Group in Chat, Copy When One Is Destroyed To All Totems. When One Expires, Totem Expired."
		.. " Put Your Usual Totem Back, Also Show a Text Alert, Open Totem Bar > Effects. Sound: Sound When It Drops, Sound"
		.. " When Your Shield Drops, Play Sound, Totem Alert Sound, Imbue Alert Sound, Test Sound, Copy Sound To All Shields,"
		.. " Copy Sound To All Totems, Copy Sound To Off Hand, Copy Sound To Main Hand. Copy Settings, Paste Settings, Copy"
		.. " Settings To, All Alerts, Turn This Alert Off, Turn This Alert On, Reset This Alert."
	ea.eaIcons = { type = "description", width = "full", name = " ", desc = EA_ICONS_SEARCH }
	for _, k in ipairs({ "alerts_desc", "alerts_enabled", "alerts_header_display", "alerts_header_shields",
		"alerts_shields_enabled", "alerts_shields_lightning", "alerts_shields_water", "alerts_shields_earth",
		"alerts_shields_sound", "alerts_shields_sound_picker", "alerts_shields_sound_picker_testsound", "alerts_sound_volume_note",
		"alerts_header_totems", "alerts_totems_enabled", "alerts_totems_destroyed", "alerts_totems_destroyedChat",
		"alerts_totems_destroyedCenter", "alerts_totems_destroyedParty", "alerts_totems_expired", "alerts_totems_earth",
		"alerts_totems_fire", "alerts_totems_water", "alerts_totems_air", "alerts_totems_sound", "alerts_totems_sound_picker",
		"alerts_totems_sound_picker_testsound", "alerts_header_imbues", "alerts_imbues_enabled", "alerts_imbues_mainhand",
		"alerts_imbues_offhand", "alerts_imbues_sound", "alerts_imbues_sound_picker", "alerts_imbues_sound_picker_testsound",
		"alerts_header_testing" }) do
		ea[k] = nil
	end
	-- two to a line where they pair up
	for _, k in ipairs({ "alerts_display_mode", "alerts_font_outline", "alerts_icon_size", "alerts_text_size", "alerts_opacity",
		"alerts_line_spacing", "alerts_grow_up", "alerts_animation", "alerts_duration", "alerts_sound_volume" }) do
		if ea[k] then ea[k].width = 1.0 end
	end
	-- Volume: every alert's sound (each has its own now)
	local function anyAlertSound()
		if SP.ShieldSoundOn and (SP:ShieldSoundOn(1) or SP:ShieldSoundOn(2)
			or (not SPCompat.FOREVER and SP:ShieldSoundOn(3))) then return true end
		if not SP.ExpiringAlertOpt then return false end
		for _, key in ipairs({ "earth", "fire", "water", "air", "mh", "oh" }) do
			if SP:ExpiringAlertOpt(key, "sound") then return true end
		end
		return false
	end
	if ea.alerts_sound_volume then
		ea.alerts_sound_volume.desc = "How loud every alert's sound is: the totems', the weapon imbues'"
			.. (SPCompat.FOREVER and "." or ", and your shields'.")
			.. " Each alert's own sound is in its menu (right-click it)."
			.. (SPCompat.FOREVER and " Your own shields' sound is played by the game, so this doesn't change it." or "")
		ea.alerts_sound_volume.disabled = function() return not anyAlertSound() end
	end
	-- Test Alerts: Put Your Usual Totem Back's line too, while that text alert is on (A16 Q9)
	if ea.alerts_test then
		ea.alerts_test.desc = "Shows a Lightning Shield, a totem and a weapon imbue line at the alerts' spot, the totem and the"
			.. " weapon with their own sounds (Earth Totems' and Main Hand's). With Totem Bar > Effects > Also Show a Text Alert"
			.. " on, a Put Windfury back line too."
		ea.alerts_test.func = function()
			if not SP.ExpiringAlertsTest then return end
			local sv = ShamanPowerExpiringAlertsDB
			local style = sv and sv.animationStyle or "scrollUp"
			local duration = sv and sv.duration or 2.5
			-- Fade duration PLUS its start delay, then the final sample at 1 s.
			local span = duration * (style == "staticFade" and 1.3 or style == "bounce" and 1.5 or 1.4)
			-- Preview release clears demo alerts; real queued alerts finish first. Three show at a
			-- time: the test's lines (three, or four with the reminder line) after any already up.
			local backlog = 0
			if not SP.expiringAlertsDemoActive then
				backlog = #(SP.activeAlerts or {}) + #(SP.alertQueue or {})
			end
			local lines = (SP.ExpiringAlertsTestHasReminder and SP:ExpiringAlertsTestHasReminder()) and 4 or 3
			SP:RunWithSettingsHidden(1 + span * math.ceil((backlog + lines) / 3), SP.ExpiringAlertsTest)
		end
	end
	SP.OptionCustomRow[ea.eaIcons] = "eaIcons"
	SP.OrderSettingsBands(F.expiringalerts_section, {
		{ keys = { "module_missing_note", "master_off_note" } },
		{ header = "alerts_header", name = "Alerts", keys = { "eaIcons" } },
		{ header = "look_header", name = "Look", keys = { "alerts_display_mode", "alerts_font_outline", "alerts_icon_size",
			"alerts_text_size", "alerts_opacity", "alerts_line_spacing", "alerts_grow_up" },
			names = { alerts_font_outline = "Text Outline (If Not Set Under Fonts & Textures)" } },
		{ header = "behaviour_header", name = "Animation", keys = { "alerts_animation", "alerts_duration" } },
		{ header = "sound_header", name = "Sound", keys = { "alerts_sound_volume" },
			names = { alerts_sound_volume = "Alert Volume" } },
		{ header = "position_header", name = "Position", keys = { "alerts_show_pos", "alerts_hide_pos", "alerts_reset_pos" },
			names = { alerts_show_pos = "Move the Expiring Alerts", alerts_hide_pos = "Finish Moving", alerts_reset_pos = "Reset Expiring Alert Position" } },
		{ header = "test_header", name = "Test", keys = { "alerts_test" } },
	})

	-- ---- Reactive Totems ------------------------------------------------------------------
	local rt = F.reactivetotems_section.args
	local RT_ICONS_SEARCH = "Alerts: Fear (Tremor Totem), Poison (Poison Cleansing Totem), Disease (Disease Cleansing"
		.. " Totem). Debuff Tracking, Track Fear/Charm, Track Poison, Track Disease: click an alert to turn it on or off,"
		.. " right-click it for its settings. It Shows. Hide While Its Totem Is Down, Hide When Totem Active. Look: Icon Size,"
		.. " Opacity, Text Size, Font Size, Outline, Font Outline, Background, Hide Background, Border, Hide Border, Debuff"
		.. " Text, Hide Debuff Text, Debuff Icon, Show Debuff Icon, Totem Name, Hide Totem Name, Text Position, Below the Icon,"
		.. " Inside the Icon, Above the Icon, Copy Look To All Alerts. Spell"
		.. " Keybind: Show Spell Keybind, When No Key Is Bound, Key Now, the keys found right now, Set Keys In Keybind Mode,"
		.. " Copy Spell Keybind To All Alerts. Glow: Show Glow Effect, Glow Intensity, Copy Glow To All Alerts. Sound: Play"
		.. " Sound, Play Alert Sound, Sound, Alert Sound, Volume, Sound Volume, Test Sound, Copy Sound To All Alerts. Copy"
		.. " Settings, Paste Settings, Copy Settings To, All Alerts, Turn This Alert Off, Turn This Alert On, Reset This Alert."
	rt.rtIcons = { type = "description", width = "full", name = " ", desc = RT_ICONS_SEARCH }
	for _, k in ipairs({ "reactive_desc", "reactive_enabled", "reactive_header_tracking", "reactive_track_fear",
		"reactive_track_poison", "reactive_track_disease", "reactive_header_appearance", "reactive_icon_size", "reactive_opacity",
		"reactive_hide_border", "reactive_hide_background", "reactive_font_size", "reactive_hide_debuff_text",
		"reactive_show_debuff_icon", "reactive_hide_totem_text", "reactive_show_keybind", "reactive_no_key", "reactive_key_status",
		"reactive_header_effects", "reactive_glow", "reactive_glow_intensity", "reactive_sound", "reactive_sound_picker",
		"reactive_sound_picker_testsound", "reactive_sound_volume", "reactive_sound_volume_note", "reactive_font_outline",
		"reactive_hide_when_active", "reactive_header_buttons" }) do
		rt[k] = nil
	end
	if rt.reactive_test then
		rt.reactive_test.desc = "Shows every alert for 3 seconds, each with its own look and glow, and plays each alert's own sound."
	end
	SP.OptionCustomRow[rt.rtIcons] = "rtIcons"
	-- (3.0.9.26, A140; Didonko's ask on Discord 12-17, the owner's picks 12-26) the Reactive Totems Bar: a button per
	-- alert that turns it off or on, or casts its totem (ShamanPower_ReactiveTotems.lua, SP:ReactiveBarOpt). Each
	-- alert's light in Cast the Totem is in its menu (the Alerts row above).
	local function BarLoaded() return SP.ReactiveBarOpt ~= nil end
	local function BarOff() return not (BarLoaded() and SP:ReactiveBarOpt("on") == true) end
	rt.reactive_bar_show = {
		type = "toggle", width = "full", name = "Show Reactive Totems Bar",
		desc = "A small bar with a button for each alert. Click a button to turn its alert off or on, in a fight too."
			.. " Move it in Unlock UI.",
		disabled = function() return not BarLoaded() end,
		get = function() return not BarOff() end,
		set = function(_, v) if BarLoaded() then SP:SetReactiveBarOpt("on", v and true or false) end end,
	}
	rt.reactive_bar_click = {
		type = "select", width = 1.6, name = "What a Click Does",
		desc = "Turn the Alert Off or On: a click on a button turns its alert off or on.\n\nCast the Totem: a left-click"
			.. " casts the totem, a right-click turns its alert off or on, and the button lights up while someone needs the"
			.. " totem. How it lights up: right-click the alert above.",
		values = { switch = "Turn the Alert Off or On", cast = "Cast the Totem" },
		sorting = { "switch", "cast" },
		disabled = BarOff,
		get = function() return BarLoaded() and SP:ReactiveBarOpt("click") or "switch" end,
		set = function(_, v) if BarLoaded() then SP:SetReactiveBarOpt("click", v) end end,
	}
	rt.reactive_bar_layout = {
		type = "select", width = 1.0, name = "Layout",
		values = { horizontal = "Horizontal", vertical = "Vertical" },
		sorting = { "horizontal", "vertical" },
		disabled = BarOff,
		get = function() return BarLoaded() and SP:ReactiveBarOpt("layout") or "horizontal" end,
		set = function(_, v) if BarLoaded() then SP:SetReactiveBarOpt("layout", v) end end,
	}
	rt.reactive_bar_size = {
		type = "range", width = 1.0, name = "Icon Size", min = 16, max = 64, step = 1,
		disabled = BarOff,
		get = function() return BarLoaded() and SP:ReactiveBarOpt("size") or 26 end,
		set = function(_, v) if BarLoaded() then SP:SetReactiveBarOpt("size", v) end end,
	}
	-- (3.0.9.26; sayanel on Discord 12-19: "In a BG the cleansing totem alert pops all the time even if I'm super far
	-- away from the target", Didonko 12-17, a CurseForge comment 12-25; the owner picked both, off to start) who the
	-- alerts are for (ShamanPower_ReactiveTotems.lua SP:ReactiveUnitWanted): the alerts, their sound and the Reactive
	-- Totems Bar's light
	local function RTsv() return ShamanPower_ReactiveTotems end
	local function RTset(key, v)
		local sv = RTsv()
		if not sv then return end
		sv[key] = v and true or false
		if SP.UpdateReactiveTotems then SP:UpdateReactiveTotems() end
		if SP.reactiveEngineBuilt and SP.ApplyReactiveEngineVisibility then SP:ApplyReactiveEngineVisibility() end
		if SP.ApplyReactiveBarLights then SP:ApplyReactiveBarLights() end
		if SP.ReactiveNearSync then SP:ReactiveNearSync() end
	end
	rt.reactive_only_near = {
		type = "toggle", width = "full", name = "Only Warn About People Near Me",
		desc = function()
			local yards = (SPCompat and SPCompat.FOREVER) and "30 yards"
				or "30 yards for Tremor Totem, 20 for the cleansing totems; 30 inside dungeons and raids"
			return "A party member's alert shows only while they're within reach of your totems (" .. yards .. " from you)."
				.. " Your own alerts always show. Where the game can't tell how far away someone is, their alert shows."
		end,
		disabled = function() local sv = RTsv() return sv ~= nil and sv.onlyAboutMe == true end,
		get = function() local sv = RTsv() return sv ~= nil and sv.onlyNearMe == true end,
		set = function(_, v) RTset("onlyNearMe", v) end,
	}
	rt.reactive_only_me = {
		type = "toggle", width = "full", name = "Only Warn About Me",
		desc = "Only your own fears, poisons and diseases. A party member's alert never shows.",
		get = function() local sv = RTsv() return sv ~= nil and sv.onlyAboutMe == true end,
		set = function(_, v) RTset("onlyAboutMe", v) end,
	}
	SP.OrderSettingsBands(F.reactivetotems_section, {
		{ keys = { "module_missing_note", "engine_note", "instance_only_note", "master_off_note" } },
		{ header = "alerts_header", name = "Alerts", keys = { "rtIcons" } },
		{ header = "behaviour_header", name = "Behavior", keys = { "reactive_only_instance", "reactive_only_near", "reactive_only_me" } },
		{ header = "bar_header", name = "Reactive Totems Bar", keys = { "reactive_bar_show", "reactive_bar_click",
			"reactive_bar_layout", "reactive_bar_size" } },
		{ header = "position_header", name = "Position", keys = { "reactive_show", "reactive_locked", "reactive_hide", "reactive_reset" },
			names = { reactive_show = "Move the Reactive Totems", reactive_locked = "Prevent Alt-Drag", reactive_hide = "Finish Moving",
				reactive_reset = "Reset Reactive Totem Positions" } },
		{ header = "test_header", name = "Test", keys = { "reactive_test" } },
	})
end

-- (3.0.9.17, A111) Windfury Proc's own page: Settings > Alerts & Reminders > Windfury Proc (ShamanPower_WindfuryProc,
-- WoW: Forever only: the page exists only there). Its font and outline: Appearance > Fonts & Textures > Windfury Proc.
do
	local SP = ShamanPower
	if SPCompat and SPCompat.FOREVER then
		local function db() local d = rawget(_G, "ShamanPowerWindfuryProcDB") return type(d) == "table" and d or nil end
		local function opt(key, fallback)
			local d = db()
			if d and d[key] ~= nil then return d[key] end
			local def = SP.WindfuryProcDefaults
			if def and def[key] ~= nil then return def[key] end
			return fallback
		end
		local function set(key, value)
			local d = db()
			if not d then return end
			d[key] = value
			if SP.UpdateWindfuryProcAppearance then SP:UpdateWindfuryProcAppearance() end
		end
		local function off() return not db() end
		local function soundOff() return off() or not opt("playSound", true) end
		local glowShapes, glowOrder = {}, {}
		if SP.GlowShapeValues then glowShapes, glowOrder = SP:GlowShapeValues() end
		local function shapeNow() return opt("glowShape") or (SP.opt and SP.opt.glowShape) or "default" end
		local function icdOff() return off() or not opt("weapon", true) or opt("showICD", true) == false end
		-- (3.0.9.26, Xuei on Discord 12-02) Icon: the proc's own, a WoW icon, or Your Own Picture: the player's picture
		-- files from their own folder, added and named the way General > Custom Sounds adds sounds (ShamanPowerMedia.lua)
		local function iconSource() return opt("iconSource", "proc") end
		local PIC_FOLDER = SP.CUSTOM_PICTURE_DIR and SP.CUSTOM_PICTURE_DIR:gsub("\\$", "") or "Interface\\AddOns\\ShamanPower_MyPictures"
		local picFile, picName, picSaid = "", "", nil
		-- (the settings window keeps gold and strips other colors: Tree.lua KEEP_COLORS) a problem in gold
		local PIC_STATE = {
			found = "Found",
			missing = "|cffffd200Not found:|r check the file name. Just put the file in the folder? Close WoW and start it again.",
			unknown = "|cffffd200Can't be checked here,|r so the proc keeps its own icon.",
		}
		local function ownHidden() return iconSource() ~= "own" end
		-- Your Pictures: a line, then Show and Remove side by side per picture (Custom Sounds' Play and Remove), straight
		-- on the page (child groups would turn the page into tabs), rebuilt when the list changes
		local wfArgs
		local function rebuildPictures()
			if not wfArgs then return end
			for k in pairs(wfArgs) do
				if type(k) == "string" and k:match("^wf_pic_[psr]%d+$") then wfArgs[k] = nil end
			end
			for i, e in ipairs(SP.CustomPictures and SP:CustomPictures() or {}) do
				local name = e.name
				wfArgs["wf_pic_p" .. i] = { order = 17 + i * 0.01, type = "description", width = "full", fontSize = "medium",
					hidden = ownHidden,
					name = function()
						local st = SP.customPictureState and SP.customPictureState[name]
						return name .. " (" .. e.file .. ")" .. (st and PIC_STATE[st] and ("   " .. PIC_STATE[st]) or "")
					end }
				wfArgs["wf_pic_s" .. i] = { order = 17 + i * 0.01 + 0.003, type = "execute", width = 0.75, name = "Show",
					hidden = ownHidden,
					desc = "Shows the Windfury Proc alert once with " .. name .. ", without its sound.",
					disabled = function()
						return off() or not SP.WindfuryProcShowPicture
							or not (SP.customPictureState and SP.customPictureState[name] == "found")
					end,
					func = function() SP:WindfuryProcShowPicture(name) end }
				wfArgs["wf_pic_r" .. i] = { order = 17 + i * 0.01 + 0.006, type = "execute", width = 0.75, name = "Remove",
					hidden = ownHidden,
					desc = "Takes " .. name .. " off this list. If Windfury Proc shows it, the proc's own icon shows"
						.. " instead. The file in the folder stays.",
					func = function()
						for j, x in ipairs(SP:CustomPictures()) do
							if x == e then SP:RemoveCustomPicture(j) break end
						end
						picSaid = "Removed " .. name .. "."
						rebuildPictures()
						if SP.RefreshConfig then SP:RefreshConfig() end
						if SP.UpdateWindfuryProcAppearance then SP:UpdateWindfuryProcAppearance() end
					end }
			end
		end
		SP.RebuildCustomPictureRows = rebuildPictures
		if SP.CheckCustomPictures then hooksecurefunc(SP, "CheckCustomPictures", rebuildPictures) end
		SP.options.args.fluffy.args.windfuryproc_section = { order = 19.7, type = "group", name = "|cff0070ddWindfury Proc|r", args = {
			module_missing_note = {
				order = 0.01, type = "description", width = "full",
				name = "|cffffa040Windfury Proc is not loaded. These settings will not work and may not save. Turn on ShamanPower [Windfury Proc] in the AddOns list, then type /reload.|r",
				hidden = function() return SP.WindfuryProcLoaded == true end,
			},
			wf_desc = {
				order = 0.1, type = "description", width = "full", fontSize = "medium",
				name = "An alert on your screen each time Windfury procs on you, from your weapon's Windfury Weapon or a Windfury Totem."
					.. " It shows for a moment and plays a sound.\n",
			},
			wf_enabled = {
				order = 1, type = "toggle", width = "full", name = "Enable Windfury Proc",
				desc = "Show the alert each time Windfury procs on you",
				disabled = off,
				get = function() return opt("enabled", false) == true end,
				set = function(_, v) set("enabled", v and true or false) end,
			},
			wf_header_procs = { order = 2, type = "header", name = "Procs" },
			wf_weapon = {
				order = 3, type = "toggle", width = "full", name = "Windfury Weapon Procs",
				desc = "Show it when your weapon's Windfury Weapon procs",
				disabled = off,
				get = function() return opt("weapon", true) ~= false end,
				set = function(_, v) set("weapon", v and true or false) end,
			},
			wf_totem = {
				order = 4, type = "toggle", width = "full", name = "Windfury Totem Procs",
				desc = "Show it when a Windfury Totem procs on you",
				disabled = off,
				get = function() return opt("totem", true) ~= false end,
				set = function(_, v) set("totem", v and true or false) end,
			},
			wf_time = {
				order = 5, type = "range", width = "full", name = "Time On Screen (seconds)",
				desc = "How long it stays up after each proc. A proc while it shows keeps it up this long from that proc.",
				min = 1, max = 3, step = 0.1,
				disabled = off,
				get = function() return opt("showTime", 1.5) end,
				set = function(_, v) set("showTime", v) end,
			},
			-- (3.0.9.17) Windfury Weapon's internal cooldown, 1.5 seconds (WoW: Forever's spell data; Windfury Totem has
			-- none), and its look: Ready Reminders' While On Cooldown rows, those that fit 1.5 seconds
			wf_header_icd = { order = 6, type = "header", name = "Internal Cooldown" },
			wf_icd = {
				order = 6.1, type = "toggle", width = "full", name = "Show Internal Cooldown",
				desc = "After a Windfury Weapon proc it can't proc again for 1.5 seconds. Its icon shows that time"
					.. " running down: when it's done, it can proc again. The alert stays up until then."
					.. " Windfury Totem has no internal cooldown.",
				disabled = function() return off() or not opt("weapon", true) end,
				get = function() return opt("showICD", true) ~= false end,
				set = function(_, v) set("showICD", v and true or false) end,
			},
			wf_icd_sweep = {
				order = 6.2, type = "select", width = 1.5, name = "Sweep",
				desc = "Clock Sweep: the dark sweep round the icon. Color Fills In: the icon's color comes back as it runs.",
				values = { radial = "Clock Sweep", vertical = "Color Fills In", none = "None" }, sorting = { "radial", "vertical", "none" },
				disabled = icdOff,
				get = function() return opt("icdSweep", "radial") end,
				set = function(_, v) set("icdSweep", v) end,
			},
			wf_icd_direction = {
				order = 6.3, type = "select", width = 1.5, name = "Sweep Direction",
				desc = "The edge the color comes back from.",
				values = { top = "From The Top", bottom = "From The Bottom" }, sorting = { "top", "bottom" },
				hidden = function() return opt("icdSweep", "radial") ~= "vertical" end,
				disabled = icdOff,
				get = function() return opt("icdSweepDirection", "bottom") end,
				set = function(_, v) set("icdSweepDirection", v) end,
			},
			wf_icd_bar = {
				order = 6.4, type = "select", width = 1.5, name = "Progress Bar",
				desc = "A thin bar that drains as it runs.",
				values = { none = "None", below = "Below The Icon", above = "Above The Icon" }, sorting = { "none", "below", "above" },
				disabled = icdOff,
				get = function() return opt("icdBar", "none") end,
				set = function(_, v) set("icdBar", v) end,
			},
			wf_icd_bar_height = {
				order = 6.5, type = "range", width = "full", name = "Bar Height",
				min = 2, max = 12, step = 1,
				hidden = function() return opt("icdBar", "none") == "none" end,
				disabled = icdOff,
				get = function() return opt("icdBarHeight", 4) end,
				set = function(_, v) set("icdBarHeight", v) end,
			},
			wf_icd_bar_color = {
				order = 6.6, type = "color", width = "full", name = "Bar Color",
				hidden = function() return opt("icdBar", "none") == "none" end,
				disabled = icdOff,
				get = function() local c = opt("icdBarColor") or {} return c.r or 0.3, c.g or 0.8, c.b or 1.0 end,
				set = function(_, r, g, b) set("icdBarColor", { r = r, g = g, b = b }) end,
			},
			wf_icd_gray = {
				order = 6.7, type = "toggle", width = "full", name = "Gray Out The Icon",
				desc = "The icon gray while it can't proc.",
				disabled = icdOff,
				get = function() return opt("icdGray", false) == true end,
				set = function(_, v) set("icdGray", v and true or false) end,
			},
			wf_icd_countdown = {
				order = 6.8, type = "toggle", width = "full", name = "Show Countdown",
				desc = "The seconds left, like 1.2.",
				disabled = icdOff,
				get = function() return opt("icdCountdown", true) ~= false end,
				set = function(_, v) set("icdCountdown", v and true or false) end,
			},
			wf_icd_count_position = {
				order = 6.85, type = "select", width = 1.5, name = "Countdown Position",
				values = { center = "Center", top = "Top", bottom = "Bottom", below = "Below The Icon", above = "Above The Icon" },
				sorting = { "center", "top", "bottom", "below", "above" },
				hidden = function() return opt("icdCountdown", true) == false end,
				disabled = icdOff,
				get = function() return opt("icdCountdownPosition", "center") end,
				set = function(_, v) set("icdCountdownPosition", v) end,
			},
			wf_icd_count_size = {
				order = 6.9, type = "range", width = "full", name = "Countdown Text Size",
				desc = "0: sized to the icon. Its font and outline: Appearance > Fonts & Textures > Windfury Proc.",
				min = 0, max = 40, step = 1,
				hidden = function() return opt("icdCountdown", true) == false end,
				disabled = icdOff,
				get = function() return opt("icdCountdownSize", 0) end,
				set = function(_, v) set("icdCountdownSize", v) end,
			},
			wf_icd_count_colors = {
				order = 6.95, type = "toggle", width = "full", name = "Color the Cooldown Numbers",
				desc = "The countdown changes color as it runs: the Cooldown Numbers colors on Appearance > Colors & Borders. Off: white.",
				hidden = function() return opt("icdCountdown", true) == false end,
				disabled = icdOff,
				get = function() return opt("icdCountdownColors", false) == true end,
				set = function(_, v) set("icdCountdownColors", v and true or false) end,
			},
			wf_header_appearance = { order = 10, type = "header", name = "Appearance" },
			wf_display_mode = {
				order = 11, type = "select", width = 1.5, name = "Display Mode",
				desc = "What it shows: the proc's icon, the word WINDFURY!, or both",
				values = { icon = "Icon Only", both = "Icon + Text", text = "Text Only" }, sorting = { "icon", "both", "text" },
				disabled = off,
				get = function() return opt("displayMode", "icon") end,
				set = function(_, v) set("displayMode", v) end,
			},
			wf_icon_source = {
				order = 11.1, type = "select", width = 1.5, name = "Icon",
				desc = "The picture it shows. The Proc's Icon: Windfury Weapon's or Windfury Totem's, whichever procced."
					.. " A WoW Icon: one you pick from the game's icons. Your Own Picture: a picture file of yours.",
				values = { proc = "The Proc's Icon", wow = "A WoW Icon", own = "Your Own Picture" }, sorting = { "proc", "wow", "own" },
				disabled = function() return off() or opt("displayMode", "icon") == "text" end,
				get = function() return iconSource() end,
				set = function(_, v) set("iconSource", v) end,
			},
			wf_icon_wow = {
				order = 11.2, type = "execute", width = 1.5, name = "Pick an Icon",
				desc = "Opens the icon picker. The icon you pick shows on every proc.",
				hidden = function() return iconSource() ~= "wow" end,
				disabled = function() return off() or opt("displayMode", "icon") == "text" end,
				func = function()
					SP:OpenIconPicker({ icon = opt("iconWow") }, function(selected) set("iconWow", selected) end)
				end,
			},
			wf_icon_picture = {
				order = 11.3, type = "select", width = 1.5, name = "Picture",
				desc = "One of your pictures, by the name you gave it. Add a picture below.",
				values = function()
					local v = {}
					for _, e in ipairs(SP.CustomPictures and SP:CustomPictures() or {}) do v[e.name] = e.name end
					return v
				end,
				hidden = function() return iconSource() ~= "own" end,
				disabled = function() return off() or opt("displayMode", "icon") == "text" end,
				get = function() return opt("iconPicture") end,
				set = function(_, v) set("iconPicture", v) end,
			},
			-- Your Own Picture: the folder, Add a Picture and Your Pictures, as General > Custom Sounds has them (as
			-- headings and rows: three child groups would turn the page into tabs)
			wf_header_pic_folder = { order = 15, type = "header", name = "Put Your Pictures in Their Folder", hidden = ownHidden },
			wf_pic_about = { order = 15.1, type = "description", width = "full", hidden = ownHidden,
				name = "Make a folder called |cffffffffShamanPower_MyPictures|r in your AddOns folder, next to the"
					.. " ShamanPower folder, and put your |cffffffff.tga|r or |cffffffff.blp|r pictures in it. A square"
					.. " picture works best, like 64 x 64 or 128 x 128. ShamanPower's updates never touch that folder." },
			wf_pic_path = { order = 15.2, type = "input", width = "full", name = "Folder", hidden = ownHidden,
				desc = "Click Copy Folder Path, or click the box and press Ctrl+A then Ctrl+C.",
				get = function() return PIC_FOLDER end,
				set = function() end },   -- read-only: the box always shows the folder
			wf_pic_copy = { order = 15.3, type = "execute", width = "full", name = "Copy Folder Path", hidden = ownHidden,
				desc = "Opens a small box with the folder path selected: press Ctrl+C to copy it.",
				func = function()
					SP:ShowSPDialog({ key = "customPicturesFolder", title = "Your Pictures Folder",
						text = "The path is selected: press |cffFFD100Ctrl+C|r to copy it.", editText = PIC_FOLDER })
				end },
			wf_pic_restart = { order = 15.4, type = "description", width = "full", hidden = ownHidden,
				name = "|cffffd200WoW only sees new files when the game starts.|r After you put a file in the folder,"
					.. " close WoW and start it again (a /reload isn't enough)." },
			wf_header_pic_add = { order = 16, type = "header", name = "Add a Picture", hidden = ownHidden },
			new_pic_file = { order = 16.1, type = "input", width = "full", name = "File Name", hidden = ownHidden,
				desc = "The file's name, like wolf.tga: a .tga or .blp picture. In a folder inside ShamanPower_MyPictures?"
					.. " Type the folder too, like wolves\\wolf.tga.",
				disabled = off,
				get = function() return picFile end,
				set = function(_, v) picFile = v or "" end },
			new_pic_name = { order = 16.2, type = "input", width = "full", name = "Name", hidden = ownHidden,
				desc = "What it's called in the Picture list. Leave it empty to use the file's name.",
				disabled = off,
				get = function() return picName end,
				set = function(_, v) picName = v or "" end },
			new_pic_go = { order = 16.3, type = "execute", width = "full", name = "Add Picture", hidden = ownHidden,
				desc = "Adds the picture to your Picture list, and shows it on every proc.",
				disabled = off,
				func = function()
					local ok, st = SP:AddCustomPicture(picFile, picName)
					if not ok then
						picSaid = "|cffffd200" .. tostring(st) .. "|r"
					else
						local mine = SP:CustomPictures()
						local e = mine[#mine]
						picFile, picName = "", ""
						set("iconPicture", e.name)
						if st == "missing" then
							picSaid = "Added " .. e.name .. ", but its file isn't there. Check the file name. Just put the"
								.. " file in the folder? Close WoW and start it again."
						elseif st == "unknown" then
							picSaid = "Added " .. e.name .. ". Its file can't be checked here, so the proc keeps its own icon."
						else
							picSaid = "Added " .. e.name .. ". It shows on every proc now."
						end
					end
					rebuildPictures()
					if SP.RefreshConfig then SP:RefreshConfig() end
				end },
			wf_pic_said = { order = 16.4, type = "description", width = "full", fontSize = "medium",
				hidden = function() return ownHidden() or picSaid == nil end,
				name = function() return picSaid or "" end },
			wf_header_pic_yours = { order = 17, type = "header", name = "Your Pictures",
				hidden = function() return ownHidden() or not SP.CustomPictures or #SP:CustomPictures() == 0 end },
			-- (each picture's line and Remove: rebuildPictures, 17.01 and up)
			wf_icon_size = {
				order = 12, type = "range", width = "full", name = "Icon Size",
				min = 32, max = 128, step = 1,
				disabled = off,
				get = function() return opt("iconSize", 64) end,
				set = function(_, v) set("iconSize", v) end,
			},
			wf_opacity = {
				order = 13, type = "range", width = "full", name = "Opacity",
				min = 0.1, max = 1, step = 0.01, isPercent = true,
				disabled = off,
				get = function() return opt("opacity", 1) end,
				set = function(_, v) set("opacity", v) end,
			},
			wf_text_size = {
				order = 14, type = "range", width = "full", name = "Font Size",
				desc = "The size of the word WINDFURY!. Its font and outline: Appearance > Fonts & Textures > Windfury Proc.",
				min = 12, max = 48, step = 1,
				disabled = off,
				get = function() return opt("textSize", 24) end,
				set = function(_, v) set("textSize", v) end,
			},
			wf_header_glow = { order = 20, type = "header", name = "Glow Effect" },
			wf_show_glow = {
				order = 21, type = "toggle", width = "full", name = "Show Glow",
				desc = "A glow round the icon while it shows",
				disabled = off,
				get = function() return opt("showGlow", true) ~= false end,
				set = function(_, v) set("showGlow", v and true or false) end,
			},
			-- (its own Glow Shape, as a Ready Reminder icon has: until one is picked it shows Appearance > Themes')
			wf_glow_shape = {
				order = 21.5, type = "select", width = 1.5, name = "Glow Shape",
				desc = "The glow's shape: Square, Round or Proc Glow. Until you pick one it follows Appearance > Themes > Glow Shape.",
				values = glowShapes, sorting = glowOrder,
				disabled = function() return off() or not opt("showGlow", true) end,
				get = function() return shapeNow() end,
				set = function(_, v) set("glowShape", v) end,
			},
			wf_glow_color = {
				order = 22, type = "color", width = "full", name = "Glow Color",
				disabled = function() return off() or not opt("showGlow", true) end,
				get = function() local c = opt("glowColor") or {} return c.r or 1, c.g or 0.8, c.b or 0 end,
				set = function(_, r, g, b) set("glowColor", { r = r, g = g, b = b }) end,
			},
			wf_glow_thick = {
				order = 22.5, type = "range", width = "full", name = "Glow Thickness",
				desc = "How thick the Proc Glow ring is. It grows outward from the icon's edge.",
				min = 0, max = 0.6, step = 0.01, isPercent = true,
				hidden = function() return shapeNow() ~= "proc" end,
				disabled = function() return off() or not opt("showGlow", true) end,
				get = function() return opt("glowThick") or (SP.ProcGlowOut and SP:ProcGlowOut()) or 0.2 end,
				set = function(_, v) set("glowThick", v) end,
			},
			wf_header_sound = { order = 30, type = "header", name = "Sound" },
			wf_play_sound = {
				order = 31, type = "toggle", width = "full", name = "Play Sound",
				desc = "Play a sound on each proc (at most once a second)",
				disabled = off,
				get = function() return opt("playSound", true) ~= false end,
				set = function(_, v) set("playSound", v and true or false) end,
			},
			wf_sound = {
				order = 32, type = "select", dialogControl = "LSM30_Sound", width = "double", name = "Alert Sound",
				desc = "The sound it plays on a Windfury Weapon proc. A Windfury Totem proc plays it too, until you pick"
					.. " another Windfury Totem Sound.",
				values = AceGUIWidgetLSMlists and AceGUIWidgetLSMlists.sound or {},
				disabled = soundOff,
				get = function() return opt("soundName", "Raid Warning") end,
				set = function(_, v) set("soundName", v) end,
			},
			-- (3.0.9.26, a CurseForge comment 12-25) a second sound for the totem's procs: until one is picked (nil) it is
			-- Alert Sound's; picking Alert Sound's own sound goes back to that, so it follows Alert Sound again
			wf_sound_totem = {
				order = 32.5, type = "select", dialogControl = "LSM30_Sound", width = "double", name = "Windfury Totem Sound",
				desc = "The sound it plays on a Windfury Totem proc. Until you pick another, it's the same as Alert Sound."
					.. " Sound Volume sets both.",
				values = AceGUIWidgetLSMlists and AceGUIWidgetLSMlists.sound or {},
				disabled = function() return soundOff() or not opt("totem", true) end,
				get = function() return opt("soundTotemName") or opt("soundName", "Raid Warning") end,
				set = function(_, v)
					if v == opt("soundName", "Raid Warning") then set("soundTotemName", nil) else set("soundTotemName", v) end
				end,
			},
			wf_sound_volume = {
				order = 33, type = "range", width = "full", name = "Sound Volume",
				min = 0, max = 100, step = 1,
				disabled = soundOff,
				get = function() return opt("soundVolume", 100) end,
				set = function(_, v) set("soundVolume", v) end,
			},
			wf_header_position = { order = 40, type = "header", name = "Position" },
			wf_move = {
				order = 41, type = "execute", width = 1.5, name = "Move Windfury Proc",
				desc = "Unlock UI on it: drag it where you want it, then Done. Turn Windfury Proc on first.",
				disabled = function() return off() or not opt("enabled", false) end,
				func = function() SP:UnlockModuleFrames("windfury") end,
			},
			wf_test = {
				order = 42, type = "execute", width = 1.5, name = "Test Windfury Proc",
				desc = "Show it once, as a proc does, with its sound",
				disabled = off,
				func = function() if SP.WindfuryProcTest then SP:WindfuryProcTest() end end,
			},
			-- (3.0.9.20, A120) the Fight Log: each fight's Windfury damage once it ends, ranked in the Windfury Log window
			wf_header_log = { order = 50, type = "header", name = "Fight Log" },
			wf_log_desc = {
				order = 50.5, type = "description", width = "full", fontSize = "medium",
				name = "When each fight ends, keeps how much damage your Windfury Weapon and Windfury Totem procs did, and ranks"
					.. " your fights in the Windfury Log. One log for each character.\n",
			},
			wf_log = {
				order = 51, type = "toggle", width = "full", name = "Keep A Fight Log",
				desc = "Save each fight's Windfury damage, procs and share of your damage when the fight ends (WoW: Forever shows"
					.. " these numbers only after a fight). Turn Windfury Proc on first.",
				disabled = function() return off() or not opt("enabled", false) end,
				get = function() return opt("fightLog", false) == true end,
				set = function(_, v) set("fightLog", v and true or false) end,
			},
			wf_log_best = {
				order = 52, type = "toggle", width = 1.5, name = "Show New Best Fight",
				desc = "When a fight beats your best, NEW BEST FIGHT! shows for a moment where the Windfury Proc alert does",
				disabled = function() return off() or not opt("enabled", false) or not opt("fightLog", false) end,
				get = function() return opt("fightLogBest", true) ~= false end,
				set = function(_, v) set("fightLogBest", v and true or false) end,
			},
			wf_log_chat = {
				order = 53, type = "toggle", width = 1.5, name = "Print Each Fight In Chat",
				desc = "One line in your chat after each fight with Windfury damage",
				disabled = function() return off() or not opt("enabled", false) or not opt("fightLog", false) end,
				get = function() return opt("fightLogChat", false) == true end,
				set = function(_, v) set("fightLogChat", v and true or false) end,
			},
			wf_log_open = {
				order = 54, type = "execute", width = 1.5, name = "Open Windfury Log",
				desc = "Your fights ranked by Windfury damage. A key for it: the game's Key Bindings > ShamanPower > Open Windfury Log.",
				disabled = function() return off() or not SP.ToggleWindfuryLog end,
				func = function() SP:ToggleWindfuryLog(true) end,
			},
			wf_log_reset = {
				order = 55, type = "execute", width = 1.5, name = "Reset Windfury Log",
				desc = "Clear every fight in this character's Windfury Log (it asks first)",
				disabled = function() return off() or not SP.ResetWindfuryLog end,
				func = function()
					SP:ShowSPDialog({
						key = "windfury_log_reset",
						title = "Reset Windfury Log?",
						text = "This clears every fight in this character's Windfury Log, its bests and totals. It can't be undone.",
						buttons = {
							{ text = "Reset", onClick = function() SP:ResetWindfuryLog() end },
							{ text = "Cancel" },
						},
					})
				end,
			},
		} }
		wfArgs = SP.options.args.fluffy.args.windfuryproc_section.args
		rebuildPictures()
	end
end

-- (3.0.9.17, A117) Frame Buff Indicators' own page: Settings > Group Tools > Frame Buff Indicators (the module
-- ShamanPower_HealingTracker, WoW: Forever only: the page exists only there): Riptide and Ancestral Healing on the
-- party and raid frames, each with its own look. Its font and outline: Appearance > Fonts & Textures > Frame Buff
-- Indicators.
do
	local SP = ShamanPower
	if SPCompat and SPCompat.FOREVER then
		local function db() local d = rawget(_G, "ShamanPowerHealingTrackerDB") return type(d) == "table" and d or nil end
		-- sub: a buff's own table ("riptide", "ancestral"); nil: the module's own settings
		local function opt(key, fallback, sub)
			local d, def = db(), SP.HealingTrackerDefaults
			if sub then d, def = d and d[sub], def and def[sub] end
			if type(d) == "table" and d[key] ~= nil then return d[key] end
			if type(def) == "table" and def[key] ~= nil then return def[key] end
			return fallback
		end
		local function set(key, value, sub)
			local d = db()
			if not d then return end
			if sub then
				if type(d[sub]) ~= "table" then d[sub] = {} end
				d = d[sub]
			end
			d[key] = value
			if SP.UpdateHealingTrackerAppearance then SP:UpdateHealingTrackerAppearance() end
		end
		local function off() return not db() end
		local function idle() return off() or not opt("enabled", false) end
		local page = { order = 19.8, type = "group", name = "|cff0070ddFrame Buff Indicators|r", args = {
			module_missing_note = {
				order = 0.01, type = "description", width = "full",
				name = "|cffffa040Frame Buff Indicators is not loaded. These settings will not work and may not save. Turn on ShamanPower [Frame Buff Indicators] in the AddOns list, then type /reload.|r",
				hidden = function() return SP.HealingTrackerLoaded == true end,
			},
			ht_desc = {
				order = 0.1, type = "description", width = "full", fontSize = "medium",
				name = "Your Riptide and Ancestral Healing on WoW's own party and raid frames: an icon on each player who has"
					.. " one, darkening as it runs out, with the seconds left. Each has its own size and spot. It works in fights.\n",
			},
			ht_enabled = {
				order = 1, type = "toggle", width = "full", name = "Enable Frame Buff Indicators",
				desc = "Show your Riptide and Ancestral Healing on the party and raid frames",
				disabled = off,
				get = function() return opt("enabled", false) == true end,
				set = function(_, v) set("enabled", v and true or false) end,
			},
			ht_party = {
				order = 3, type = "toggle", width = "full", name = "Party Frames",
				desc = "On WoW's raid-style party frames",
				disabled = idle,
				get = function() return opt("party", true) ~= false end,
				set = function(_, v) set("party", v and true or false) end,
			},
			ht_raid = {
				order = 4, type = "toggle", width = "full", name = "Raid Frames",
				desc = "On WoW's raid frames",
				disabled = idle,
				get = function() return opt("raid", true) ~= false end,
				set = function(_, v) set("raid", v and true or false) end,
			},
		} }
		-- (the owner, 11-18: "more like ready reminders and all the others not just endless toggles") each buff's own
		-- settings are in its icon's right-click menu (ShamanPower_Config/HealingIcons.lua), as Shield Charges' are
		page.args.healingIcons = { type = "description", width = "full", name = " ",
			desc = "Riptide, Ancestral Healing: Icon Size, Position, Offset X, Offset Y, Show Sweep, Show Time Left, Time Text Size" }
		SP.options.args.fluffy.args.healingtracker_section = page
		SP.OptionCustomRow = SP.OptionCustomRow or {}
		SP.OptionCustomRow[page.args.healingIcons] = "healingIcons"
		SP.OrderSettingsBands(page, {
			{ keys = { "module_missing_note" } },   -- a warning stays on top
			{ header = "buffs_header", name = "Buffs", keys = { "healingIcons" } },
			{ keys = { "ht_enabled", "ht_desc" } },   -- under the pictures (every icon page, 2026-10-17)
			{ header = "frames_header", name = "Frames", keys = { "ht_party", "ht_raid" } },
		})
	end
end
