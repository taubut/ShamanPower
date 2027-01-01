-- ShamanPower_Config :: Assign
-- The totem assignment window, rebuilt in pure Lua on the Core/Widgets kit.
-- Replaces the legacy XML assignment window. Nothing here is secure, so the
-- window may be built, shown and redrawn in combat; only the actions that
-- reach macros / secure bars are gated, and the engine already gates those.
--
-- Engine boundary: this file never writes ShamanPower_Assignments. Cells call
-- ShamanPower:PerformCycle / PerformCycleBackwards / PerformClearAssignment; every
-- other write mirrors the exact sequence the XML window used (spec §3.4, §3.5, §3.8).

-- "First Surname" on WoW: Forever (SPCompat.UnitName); other clients unchanged
local UnitName = (SPCompat and SPCompat.UnitName) or UnitName
local GetRaidRosterInfo = (SPCompat and SPCompat.GetRaidRosterInfo) or GetRaidRosterInfo
local ADDON, ns = ...
local Core    = ns.Core
local Widgets = ns.Widgets

local Assign = {}
ns.Assign = Assign
_G.ShamanPowerAssign = Assign

local SP = ShamanPower

-- Geometry -------------------------------------------------------------------
local PAD        = 14
local FOREVER    = SPCompat and SPCompat.FOREVER
local NAME_W     = FOREVER and 190 or 150   -- (WoW: Forever names are two words)
-- The Earth Shield column only exists where Earth Shield does (not on WoW: Forever)
local ES_W       = ShamanPower.ESTrackerUnavailable and 0 or 56
local CELL_W     = 84
local CELL_H     = 50
local CELL_GAP   = 6
local ROW_H      = 58
local ROW_GAP    = 4
local HEADER_H   = 52
local COLHEAD_H  = 26
local FOOTER_H   = 48
local MAX_ROWS   = 10   -- rows visible before the body scrolls
-- Raid Buffs (WoW: Forever, 3.0.9.1): the strip over the rows for the four totems that reach the whole raid
local RAIDBUFFS_H = FOREVER and 78 or 0

local WIN_W = PAD + NAME_W + ES_W + 4 * CELL_W + 3 * CELL_GAP + PAD

local ELEMENTS = {
	{ label = "Earth", r = 0.72, g = 0.52, b = 0.32 },
	{ label = "Fire",  r = 1.00, g = 0.36, b = 0.22 },
	{ label = "Water", r = 0.42, g = 0.58, b = 1.00 },
	{ label = "Air",   r = 0.86, g = 0.88, b = 0.98 },
}
-- Theme looks (Appearance > Themes, ShamanPowerTheme.lua), spot win.assign: a
-- theme recolours these in place and puts today's numbers back on Standard;
-- an open window repaints at the end of this file.
if SP and SP.ThemeBind then
	for e = 1, 4 do SP:ThemeBind(ELEMENTS[e], "win.assign", e) end
end

-- The window's own element (D32: a Group Tools window, so Water): the header band's
-- light, the title's underline, the switches and the content's light. The cells'
-- tints above follow the player's palette and stay as they are.
local ELEMENT = "water"
local CHECK_SCALE = 0.62   -- Twist and the Raid Resistance ticks: the settings sidebar's small switch
local function ElementRGB()
	if SP and SP.BrandElementRGB then return SP:BrandElementRGB(ELEMENT) end
	return 0.400, 0.553, 0.949   -- #668DF2 without the brand kit
end

local function CellX(e)
	return NAME_W + ES_W + (e - 1) * (CELL_W + CELL_GAP)
end

-- ---------------------------------------------------------------------------
-- Raid-wide totems (WoW: Forever since the 10-15 patch): Strength of Earth, Windfury,
-- Grace of Air and Flametongue reach the whole raid. Windfury and Flametongue exclude
-- each other; Grace of Air stacks with either.
-- ---------------------------------------------------------------------------
local RAID_WIDE = FOREVER and { [1] = { [1] = true }, [2] = { [5] = true }, [4] = { [1] = true, [2] = true } } or {}
local RAID_CHIPS = FOREVER and {
	{ element = 1, index = 1 },   -- Strength of Earth
	{ element = 4, index = 2 },   -- Grace of Air
	{ element = 4, index = 1 },   -- Windfury
	{ element = 2, index = 5 },   -- Flametongue
} or {}
local WF, FT = RAID_CHIPS[3], RAID_CHIPS[4]
local demoGroup = {}   -- [name] = subgroup, for the demo's pretend shamans

local function IsRaidWide(e, idx) return RAID_WIDE[e] and RAID_WIDE[e][idx] or false end

-- the shamans assigned that totem, in sync order
local function Providers(e, idx)
	local out = {}
	for _, name in ipairs(SP.SyncList or {}) do
		local a = ShamanPower_Assignments and ShamanPower_Assignments[name]
		if a and a[e] == idx then out[#out + 1] = name end
	end
	return out
end

-- the shamans who can cast it (their SELF says so; yourself by the spell)
local function Knows(name, e, idx)
	if name == SP.player then return SP:TotemExistsOnClient(e, idx) and SP:KnowsTotem(e, idx) and true or false end
	local info = SP.AllShamans and SP.AllShamans[name]
	return info and info[e] and info[e][idx] and info[e][idx].known or false
end

local function Clashing(e, idx)
	if not (WF and FT) then return false end
	if e == WF.element and idx == WF.index then return #Providers(FT.element, FT.index) > 0 end
	if e == FT.element and idx == FT.index then return #Providers(WF.element, WF.index) > 0 end
	return false
end

local function SubgroupOf(name)
	if demoGroup[name] then return demoGroup[name] end
	if not IsInRaid() then return nil end
	for i = 1, GetNumGroupMembers() do
		local n, _, subgroup = GetRaidRosterInfo(i)
		if n and (n == name or SP:RemoveRealmName(n) == name) then return subgroup end
	end
	return nil
end

local SPEC_LABEL = { ele = "Ele", enh = "Enh", resto = "Resto" }
local function SpecOf(name)
	local spec
	if name == SP.player and SP.SpecGuess then spec = SP:SpecGuess() end
	if not spec then
		local info = SP.AllShamans and SP.AllShamans[name]
		spec = info and info.spec
	end
	return spec and SPEC_LABEL[spec] or nil
end

local frame
local rows = {}

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------
local function Opt()
	return SP and SP.opt or {}
end

local function Tooltips()
	local o = Opt()
	return o.ShowTooltips ~= false
end

local function MarkDirty()
	if frame then frame._dirty = true end
end
Assign.MarkDirty = MarkDirty

local function ClassHex(class)
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if not c then return "|cffffffff" end
	return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
end

-- The engine gates these itself and returns silently; the window says why.
local function CombatBlocked()
	if InCombatLockdown() then
		if UIErrorsFrame then
			UIErrorsFrame:AddMessage("Can't change assignments in combat", 1, 0.25, 0.25)
		end
		return true
	end
	return false
end

local function NotifyOptions()
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end

-- The Free Assignment switch (D32 C2, the settings' switch): the brand kit's tiny
-- totem box on its duration bar, in the window's element, 38 x 18 like the pill it
-- replaces. :Paint(on) shows the state. Without the brand kit (a new file loads only
-- after a full restart) today's pill.
local function MakePill(parent)
	if SP.CreateTotemSwitch then
		local sw = SP:CreateTotemSwitch(parent, { element = ELEMENT })
		sw.Paint = sw.SetChecked
		return sw
	end
	local track = CreateFrame("Button", nil, parent)
	track:SetSize(38, 18)
	track.tex = track:CreateTexture(nil, "BACKGROUND")
	track.tex:SetAllPoints(track)
	Core:MakeBorder(track, "border")
	track.knob = track:CreateTexture(nil, "OVERLAY")
	track.knob:SetSize(12, 12)
	track.knob:SetColorTexture(0.95, 0.96, 0.98, 1)
	function track:Paint(on)
		self.tex:SetColorTexture(Core:ColorIf(on, "accent", "off"))
		self.knob:ClearAllPoints()
		if on then
			self.knob:SetPoint("RIGHT", self, "RIGHT", -3, 0)
		else
			self.knob:SetPoint("LEFT", self, "LEFT", 3, 0)
		end
	end
	track:Paint(false)
	return track
end

-- Twist and the Raid Resistance ticks: the same switch, small (the settings
-- sidebar's), its label beside it. Without the brand kit today's square checkbox.
local function MakeCheck(parent, labelText)
	local b
	if SP.CreateTotemSwitch then
		b = SP:CreateTotemSwitch(parent, { scale = CHECK_SCALE, element = ELEMENT })
		b.Paint = b.SetChecked
	else
		b = CreateFrame("Button", nil, parent)
		b:SetSize(14, 14)
		Core:SolidTex(b, "windowBg", "BACKGROUND")
		Core:MakeBorder(b, "border")
		b.fill = b:CreateTexture(nil, "ARTWORK")
		b.fill:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
		b.fill:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
		b.fill:SetColorTexture(Core:Color("accentHi"))
		function b:Paint(on)
			self.fill:SetShown(on and true or false)
			Core:SetBorderColor(self, on and "accent" or "border")
		end
	end
	b.label = b:CreateFontString(nil, "OVERLAY")
	b.label:SetFontObject(Core.fonts.rowDim)
	b.label:SetPoint("LEFT", b, "RIGHT", 5, 0)
	b.label:SetText(labelText)
	-- Let the label be part of the hit area (as tall as the checkbox was, at least).
	b.spHitPad = math.max(0, (14 - b:GetHeight()) / 2)
	b:SetHitRectInsets(0, -(b.label:GetStringWidth() + 8), -b.spHitPad, -b.spHitPad)
	b:Paint(false)
	return b
end

local function FooterButton(parent, text, width, primary)
	return Core:MakeButton(parent, text, width, primary)   -- the shared button look
end

-- ---------------------------------------------------------------------------
-- Group roster (for the Earth Shield picker) -- mirrors the XML dropdown
-- ---------------------------------------------------------------------------
local function GroupMembers()
	local members = {}
	local inRaid = IsInRaid()
	if inRaid then
		for i = 1, GetNumGroupMembers() do
			local name, _, subgroup, _, _, class = GetRaidRosterInfo(i)
			if name then
				table.insert(members, { name = name, class = class, subgroup = subgroup or 1 })
			end
		end
	elseif IsInGroup() then
		table.insert(members, { name = UnitName("player"), class = select(2, UnitClass("player")), subgroup = 1 })
		for i = 1, GetNumSubgroupMembers() do
			local unit = "party" .. i
			local name = UnitName(unit)
			if name then
				table.insert(members, { name = name, class = select(2, UnitClass(unit)), subgroup = 1 })
			end
		end
	else
		table.insert(members, { name = UnitName("player"), class = select(2, UnitClass("player")), subgroup = 1 })
	end
	table.sort(members, function(a, b)
		if a.subgroup ~= b.subgroup then return a.subgroup < b.subgroup end
		return a.name < b.name
	end)
	return members, inRaid
end

-- Exact write sequence of the old dropdown (spec §3.4).
local function SetEarthShieldTarget(shaman, target)
	ShamanPower_EarthShieldAssignments = ShamanPower_EarthShieldAssignments or {}
	ShamanPower_EarthShieldAssignments[shaman] = target
	SP:SendMessage(SP.EncodeESAssign and SP:EncodeESAssign(shaman, target) or ("ESASSIGN " .. shaman .. " " .. (target or "NONE")))
	SP:UpdateLayout()
	if target then
		SP:UpdateMiniTotemBar()
		SP:UpdateEarthShieldButton()
	end
	if shaman == SP.player then
		SP:UpdateEarthShieldMacroButton()
	end
	MarkDirty()
end

local function ShowEarthShieldPicker(anchor, shaman)
	local members, inRaid = GroupMembers()
	local items = { { key = false, text = "|cff8A94A6None|r" } }
	for _, m in ipairs(members) do
		local prefix = inRaid and ("|cff5A6678G" .. m.subgroup .. "|r  ") or ""
		table.insert(items, { key = m.name, text = prefix .. ClassHex(m.class) .. m.name .. "|r" })
	end
	local current = ShamanPower_EarthShieldAssignments and ShamanPower_EarthShieldAssignments[shaman] or false
	Widgets:ShowPopup(anchor, items, current, function(key)
		SetEarthShieldTarget(shaman, key or nil)
	end, { width = 180 })
end

-- ---------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------
-- Right-Click an Assignment (Totem Bar > Clicks): "previous" steps back (as always),
-- "clear" leaves that element with no totem.
local function RightClickClears()
	return Opt().assignRightClick == "clear"
end

-- action: "next" / "previous" / "clear", with the same checks for each
local function CellAction(cell, action)
	local row = cell.row
	if not row or not row.name then return end
	if Assign.demo then return end
	if CombatBlocked() then return end
	if not SP:CanControl(row.name) then return end
	if action == "clear" then
		SP:PerformClearAssignment(row.name, cell.element)
	elseif action == "previous" then
		SP:PerformCycleBackwards(row.name, cell.element)
	else
		SP:PerformCycle(row.name, cell.element)
	end
	MarkDirty()
end

local function CellOnClick(cell, button)
	if button == "RightButton" then
		CellAction(cell, RightClickClears() and "clear" or "previous")
	else
		CellAction(cell, "next")
	end
end

-- the wheel steps both ways whatever a right-click does
local function CellOnWheel(cell, delta)
	CellAction(cell, delta < 0 and "next" or "previous")
end

local function CellTooltip(cell)
	if not Tooltips() then return end
	local row = cell.row
	if not row or not row.name then return end
	local a = ShamanPower_Assignments and ShamanPower_Assignments[row.name]
	local idx = a and a[cell.element] or 0
	local names = SP.TotemNames and SP.TotemNames[cell.element]
	local title = (idx and idx > 0 and names and names[idx] and SP:GetTotemName(cell.element, idx)) or "Unassigned"
	local tip = Core:Tooltip()
	tip:SetOwner(cell, "ANCHOR_CURSOR")
	tip:AddLine(title)
	tip:AddLine(ELEMENTS[cell.element].label .. " totem for " .. row.name, Core:Color("textDim"))
	if idx > 0 and IsRaidWide(cell.element, idx) then
		tip:AddLine("Reaches the whole raid", Core:Color("accentHi"))
		if Clashing(cell.element, idx) then
			local other = (cell.element == WF.element and idx == WF.index) and SP:GetTotemName(FT.element, FT.index) or SP:GetTotemName(WF.element, WF.index)
			tip:AddLine("Clashes with " .. other .. ": the raid gets one of the two, not both", Core:Color("warn"))
		end
	end
	if SP:CanControl(row.name) then
		tip:AddHint("Left-click / wheel down: next totem")
		if RightClickClears() then
			tip:AddHint("Wheel up: previous totem")
			tip:AddHint("Right-click: clear (no totem)")
		else
			tip:AddHint("Right-click / wheel up: previous totem")
		end
	else
		tip:AddLine(" ")
		tip:AddLine("Group leader or assistant only", Core:Color("warn"))
	end
	tip:Show()
end

local function MakeCell(row, e)
	local el = ELEMENTS[e]
	local cell = CreateFrame("Button", nil, row)
	cell:SetSize(CELL_W, CELL_H)
	cell:SetPoint("LEFT", row, "LEFT", CellX(e), 0)
	cell.row = row
	cell.element = e

	cell.bg = cell:CreateTexture(nil, "BACKGROUND")
	cell.bg:SetAllPoints(cell)
	cell.bg:SetColorTexture(el.r, el.g, el.b, 0.10)
	Core:MakeBorder(cell, "borderSoft")

	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(36, 36)
	cell.icon:SetPoint("CENTER")
	cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

	cell.empty = cell:CreateFontString(nil, "OVERLAY")
	cell.empty:SetFontObject(Core.fonts.row)
	cell.empty:SetPoint("CENTER")
	cell.empty:SetText("–")
	cell.empty:SetTextColor(Core:Color("textMute"))

	if FOREVER then
		-- RAID / CLASH: a small tag in the cell's top right corner
		local pip = CreateFrame("Frame", nil, cell)
		pip:SetSize(34, 12)
		pip:SetPoint("TOPRIGHT", cell, "TOPRIGHT", -2, -2)
		pip:SetFrameLevel(cell:GetFrameLevel() + 2)
		pip.bg = pip:CreateTexture(nil, "BACKGROUND")
		pip.bg:SetAllPoints(pip)
		pip.text = pip:CreateFontString(nil, "OVERLAY")
		pip.text:SetFontObject(Core.fonts.tiny)
		pip.text:SetPoint("CENTER", pip, "CENTER", 0, 0)
		pip:Hide()
		cell.pip = pip
	end

	cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	cell:EnableMouseWheel(true)
	cell:SetScript("OnClick", CellOnClick)
	cell:SetScript("OnMouseWheel", CellOnWheel)
	cell:SetScript("OnEnter", function(self)
		if self._control then
			for _, t in pairs(self.spBorder) do t:SetColorTexture(el.r, el.g, el.b, 0.9) end
			self.bg:SetColorTexture(el.r, el.g, el.b, 0.22)
		end
		CellTooltip(self)
	end)
	cell:SetScript("OnLeave", function(self)
		Core:SetBorderColor(self, "borderSoft")
		self.bg:SetColorTexture(el.r, el.g, el.b, 0.10)
		Core:Tooltip():Hide()
	end)
	return cell
end

local function TwistOnClick(check)
	local row = check.row
	local name = row and row.name
	if not name then return end
	if Assign.demo then return end
	-- Self always; others only with control (the receiver enforces this too).
	if name ~= SP.player and not SP:CanControl(name) then return end
	ShamanPower_TwistAssignments = ShamanPower_TwistAssignments or {}
	local checked = not (ShamanPower_TwistAssignments[name] or false)
	ShamanPower_TwistAssignments[name] = checked
	SP:SendMessage("TWIST " .. name .. " " .. (checked and "1" or "0"))
	if name == SP.player then
		SP.opt.enableTotemTwisting = checked
		SP:UpdateMiniTotemBar()
		SP:UpdateSPMacros()
		NotifyOptions()
		if checked then SP:SetupTwistTimer() else SP:HideTwistTimer() end
	end
	MarkDirty()
end

local function EsOnClick(btn, button)
	local row = btn.row
	if not row or not row.name then return end
	if Assign.demo then return end
	if CombatBlocked() then return end
	if not SP:CanControl(row.name) then return end
	local info = SP.AllShamans and SP.AllShamans[row.name]
	if not (info and info.hasEarthShield) then return end
	if button == "RightButton" then
		SetEarthShieldTarget(row.name, nil)
	else
		ShowEarthShieldPicker(btn, row.name)
	end
end

local function MakeRow(parent, index)
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(WIN_W - PAD * 2, ROW_H - ROW_GAP)
	Core:RowBg(row)

	row.selfBar = row:CreateTexture(nil, "ARTWORK")
	row.selfBar:SetWidth(2)
	row.selfBar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
	row.selfBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.selfBar:SetColorTexture(Core:Color("accent"))

	row.nameFS = row:CreateFontString(nil, "OVERLAY")
	row.nameFS:SetFontObject(Core.fonts.row)
	row.nameFS:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -10)
	row.nameFS:SetWidth(NAME_W - 20)
	row.nameFS:SetJustifyH("LEFT")
	if FOREVER then
		row.nameFS:SetWordWrap(false)   -- (a name too wide takes the smaller font instead)
		row.subFS = row:CreateFontString(nil, "OVERLAY")
		row.subFS:SetFontObject(Core.fonts.tiny)
		row.subFS:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 9)
		row.subFS:SetWidth(NAME_W - 20)
		row.subFS:SetJustifyH("LEFT")
		row.subFS:SetWordWrap(false)
	end

	row.twist = MakeCheck(row, "Twist")
	-- (its middle, and so its label's, where the checkbox's was)
	row.twist:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 12, 10 + (14 - row.twist:GetHeight()) / 2)
	row.twist.row = row
	row.twist:SetScript("OnClick", TwistOnClick)
	if SP.NoTotemTwisting then row.twist:Hide() end   -- WoW: Forever cannot twist
	row.twist:SetScript("OnEnter", function(self)
		if not Tooltips() then return end
		local tip = Core:Tooltip()
		tip:SetOwner(self, "ANCHOR_CURSOR")
		tip:AddLine("Totem Twisting")
		local partner = SP.GetTwistTotemName and SP:GetTwistTotemName() or "Grace of Air"
		tip:AddLine("Enable Air totem twisting (Windfury + " .. partner .. ")")
		tip:Show()
	end)
	row.twist:SetScript("OnLeave", function() Core:Tooltip():Hide() end)

	-- Earth Shield target
	local es = CreateFrame("Button", nil, row)
	es:SetSize(44, CELL_H)
	es:SetPoint("LEFT", row, "LEFT", NAME_W + 4, 0)
	es.row = row
	es.bg = es:CreateTexture(nil, "BACKGROUND")
	es.bg:SetAllPoints(es)
	es.bg:SetColorTexture(0.30, 0.65, 0.35, 0.10)
	Core:MakeBorder(es, "borderSoft")
	es.icon = es:CreateTexture(nil, "ARTWORK")
	es.icon:SetSize(26, 26)
	es.icon:SetPoint("TOP", es, "TOP", 0, -4)
	es.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	es.icon:SetTexture(SP.EarthShield and SP.EarthShield.icon or "Interface\\Icons\\Spell_Nature_SkinOfEarth")
	es.text = es:CreateFontString(nil, "OVERLAY")
	es.text:SetFontObject(Core.fonts.tiny)
	es.text:SetPoint("BOTTOM", es, "BOTTOM", 0, 4)
	es.text:SetWidth(50)
	es.text:SetJustifyH("CENTER")
	es:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	es:SetScript("OnClick", EsOnClick)
	es:SetScript("OnEnter", function(self)
		if self._control then Core:SetBorderColor(self, "on") end
		if not Tooltips() then return end
		local target = ShamanPower_EarthShieldAssignments and ShamanPower_EarthShieldAssignments[self.row.name]
		local tip = Core:Tooltip()
		tip:SetOwner(self, "ANCHOR_CURSOR")
		tip:AddLine("Earth Shield")
		tip:AddLine(target and ("Target: " .. target) or "No target assigned", Core:Color("textDim"))
		if self._control then
			tip:AddHint("Left-click: choose target")
			tip:AddHint("Right-click: clear")
		end
		tip:Show()
	end)
	es:SetScript("OnLeave", function(self)
		Core:SetBorderColor(self, "borderSoft")
		Core:Tooltip():Hide()
	end)
	row.es = es

	row.cells = {}
	for e = 1, 4 do
		row.cells[e] = MakeCell(row, e)
	end
	return row
end

local function ConfigureRow(row, name, index, inCombat)
	row.name = name
	local isSelf = (name == SP.player)
	local control = SP:CanControl(name)
	local leader = SP:CheckLeader(name)

	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 0, -((index - 1) * ROW_H))
	row.selfBar:SetShown(isSelf)

	row.nameFS:SetText(name)
	if FOREVER then
		-- spec and group under the name, one short line; a wide name steps down a font size
		row.nameFS:SetFontObject(Core.fonts.row)
		if row.nameFS:GetStringWidth() > NAME_W - 20 then row.nameFS:SetFontObject(Core.fonts.link) end
		local parts = {}
		local spec = SpecOf(name)
		if spec then parts[#parts + 1] = spec end
		local group = SubgroupOf(name)
		if group then parts[#parts + 1] = "group " .. group end
		row.subFS:SetText(table.concat(parts, "  ·  "))
		row.subFS:SetTextColor(Core:Color("textDim"))
	end
	if control then
		row.nameFS:SetTextColor(Core:Color("text"))
	elseif leader then
		row.nameFS:SetTextColor(Core:Color("on"))
	else
		row.nameFS:SetTextColor(Core:Color("warn"))
	end

	-- Twist
	local twisting = ShamanPower_TwistAssignments and ShamanPower_TwistAssignments[name] or false
	row.twist:Paint(twisting)
	row.twist.label:SetTextColor(Core:ColorIf(twisting, "text", "textDim"))

	-- Earth Shield
	local info = SP.AllShamans and SP.AllShamans[name]
	local hasES = ES_W > 0 and info and info.hasEarthShield
	row.es._control = control and not inCombat
	if hasES then
		row.es:Show()
		local target = ShamanPower_EarthShieldAssignments and ShamanPower_EarthShieldAssignments[name]
		if target then
			row.es.text:SetText(Ambiguate and Ambiguate(target, "short") or target)
			row.es.text:SetTextColor(Core:Color("on"))
			row.es.icon:SetDesaturated(false)
		else
			row.es.text:SetText("assign")
			row.es.text:SetTextColor(Core:Color("textMute"))
			row.es.icon:SetDesaturated(true)
		end
		row.es:SetAlpha(row.es._control and 1 or 0.55)
	else
		row.es:Hide()
	end

	-- Cells
	local a = ShamanPower_Assignments and ShamanPower_Assignments[name] or {}
	for e = 1, 4 do
		local cell = row.cells[e]
		local idx = a[e] or 0
		local icon = idx > 0 and SP.TotemIcons and SP.TotemIcons[e] and SP.TotemIcons[e][idx]
		if icon then
			cell.icon:SetTexture(icon)
			cell.icon:Show()
			cell.empty:Hide()
		else
			cell.icon:Hide()
			cell.empty:Show()
		end
		cell._control = control and not inCombat
		cell:SetAlpha(cell._control and 1 or 0.55)
		if cell.pip then
			if idx > 0 and IsRaidWide(e, idx) then
				local clash = Clashing(e, idx)
				cell.pip.text:SetText(clash and "CLASH" or "RAID")
				cell.pip.text:SetTextColor(0.06, 0.08, 0.12)
				if clash then cell.pip.bg:SetColorTexture(Core:Color("warn")) else cell.pip.bg:SetColorTexture(Core:Color("accentHi")) end
				cell.pip:Show()
			else
				cell.pip:Hide()
			end
		end
	end
	row:Show()
end

-- ---------------------------------------------------------------------------
-- Raid Resistance strip (WoW: Forever only; ShamanPowerResist.lua does the work)
-- On Forever the resistance totems reach the whole raid, so one shaman per
-- resistance is enough. A tick is a request: the chosen shaman's own client
-- asks them (or switches straight away with Free Assign / auto-accept on).
-- ---------------------------------------------------------------------------
local STRIP_GAP = 12
local SLOT_NAME = { [2] = "Fire", [3] = "Water", [4] = "Air" }

local function ResistStripOn()
	return SP.RESIST_REQUESTS ~= nil and Opt().resistRequests ~= false and Opt().enabled ~= false
end

local function ResistTickOnClick(check)
	local r = check.resist
	if not SP:CanRequestResist() then
		if UIErrorsFrame then
			local why = "Resistance requests work in a raid (try /sp resisttest to practice)"
			if SP:ResistActive() then
				why = "Only shamans running ShamanPower, or the raid leader or an assistant, can request resistances"
			end
			UIErrorsFrame:AddMessage(why, 1, 0.25, 0.25)
		end
		return
	end
	SP:SetResistNeeded(r.key, not SP:IsResistNeeded(r.key))
	MarkDirty()
end

local function ResistTooltip(owner, r)
	if not Tooltips() then return end
	local totem = SPCompat.SpellLabel(SP:GetTotemSpell(r.element, 6), (SP.TotemNames[r.element][6] or r.label) .. " Totem")
	local tip = Core:Tooltip()
	tip:SetOwner(owner, "ANCHOR_CURSOR")
	tip:AddLine("Need " .. r.label)
	tip:AddLine("Ask one shaman to drop " .. totem .. " in their " .. SLOT_NAME[r.element] .. " slot. ShamanPower"
		.. " picks the shaman whose party loses the least from the change. They can accept or pass. With Free Assign or auto-accept"
		.. " on, the assignment changes right away.")
	tip:AddLine(" ")
	tip:AddLine("On WoW: Forever this totem reaches every raid member within 30 yards of it, not just the shaman's"
		.. " party: drop it where the raid stands.", 0.4, 0.8, 1)
	tip:AddLine(" ")
	tip:AddLine("Uncheck to end the request and restore that shaman's previous assignment.")
	tip:AddLine("Any shaman running ShamanPower, or the raid leader or an assistant, can tick this.",
		Core:Color("textDim"))
	tip:Show()
end

local function BuildResistStrip(parent)
	local strip = CreateFrame("Frame", nil, parent)
	strip:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", PAD, FOOTER_H + 1)
	strip:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -PAD, FOOTER_H + 1)
	strip:SetHeight(1)

	local rule = strip:CreateTexture(nil, "ARTWORK")
	rule:SetHeight(1)
	rule:SetPoint("TOPLEFT", strip, "TOPLEFT", -PAD + 1, 0)
	rule:SetPoint("TOPRIGHT", strip, "TOPRIGHT", PAD - 1, 0)
	rule:SetColorTexture(Core:Color("border"))

	local title = strip:CreateFontString(nil, "OVERLAY")
	title:SetFontObject(Core.fonts.section)
	title:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, -8)
	title:SetText("RAID RESISTANCE")
	strip.title = title

	local innerW = WIN_W - PAD * 2
	local colW = math.floor((innerW - STRIP_GAP * 2) / 3)
	strip.cols = {}
	for i, r in ipairs(SP.RESIST_REQUESTS) do
		local col = CreateFrame("Frame", nil, strip)
		col:SetWidth(colW)
		col:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * (colW + STRIP_GAP), -28)
		col:EnableMouse(true)
		col:SetScript("OnEnter", function(self) ResistTooltip(self, r) end)
		col:SetScript("OnLeave", function() Core:Tooltip():Hide() end)

		local check = MakeCheck(col, "Need " .. r.label)
		check:SetPoint("TOPLEFT", col, "TOPLEFT", 0, 0)
		-- the label wraps inside its column instead of running into the next one
		local cw = check:GetWidth()
		check.label:ClearAllPoints()
		check.label:SetPoint("TOPLEFT", check, "TOPRIGHT", 5, 0)
		check.label:SetWidth(colW - cw - 5)
		check.label:SetJustifyH("LEFT")
		check.label:SetWordWrap(true)
		check:SetHitRectInsets(0, -(colW - cw), -check.spHitPad, -check.spHitPad)
		check.resist = r
		check:SetScript("OnClick", ResistTickOnClick)
		check:SetScript("OnEnter", function(self) ResistTooltip(self, r) end)
		check:SetScript("OnLeave", function() Core:Tooltip():Hide() end)
		col.check = check

		local status = col:CreateFontString(nil, "OVERLAY")
		status:SetFontObject(Core.fonts.tiny)
		status:SetPoint("TOPLEFT", check.label, "BOTTOMLEFT", -(cw + 5), -6)
		status:SetWidth(colW)
		status:SetJustifyH("LEFT")
		status:SetWordWrap(true)
		col.status = status
		strip.cols[i] = col
	end

	local note = strip:CreateFontString(nil, "OVERLAY")
	note:SetFontObject(Core.fonts.tiny)
	note:SetWidth(innerW)
	note:SetJustifyH("LEFT")
	note:SetWordWrap(true)
	strip.note = note
	return strip
end

local TONE = { ok = "on", warn = "warn", busy = "accentHi", dim = "textMute" }

-- Paints the strip and returns the height it takes (0 when hidden).
local function UpdateResistStrip()
	local strip = frame.resist
	if not strip then return 0 end
	if not ResistStripOn() then
		strip:Hide()
		return 0
	end
	strip:Show()
	local canTick = SP:CanRequestResist()
	local colH = 0
	for _, col in ipairs(strip.cols) do
		local r = col.check.resist
		local on = SP:IsResistNeeded(r.key)
		local labelColor = "textMute"
		if on then labelColor = "text" elseif canTick then labelColor = "textDim" end
		col.check:Paint(on)
		col.check.label:SetTextColor(Core:Color(labelColor))
		local text, tone = SP:GetResistStatus(r.key)
		col.status:SetText(text)
		col.status:SetTextColor(Core:Color(TONE[tone] or "textMute"))
		local h = math.max(14, col.check.label:GetStringHeight()) + 6 + col.status:GetStringHeight()
		col:SetHeight(h)
		if h > colH then colH = h end
	end
	local noteText
	local practiceLine = SP:GetResistPracticeLine()
	if practiceLine then
		noteText = "|cffffd200" .. practiceLine .. "|r"
	elseif SP:ResistPracticeOwner() then
		noteText = "|cffffd200Practice request from " .. SP:ResistPracticeOwner() .. ".|r"
	end
	local h = 28 + colH + 8
	if noteText then
		strip.note:SetText(noteText)
		strip.note:ClearAllPoints()
		strip.note:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, -h)
		strip.note:Show()
		h = h + strip.note:GetStringHeight() + 8
	else
		strip.note:Hide()
	end
	h = math.ceil(h)
	strip:SetHeight(h)
	return h
end

-- ---------------------------------------------------------------------------
-- Raid Buffs strip (WoW: Forever): who covers the whole raid, one chip per totem;
-- click a chip to pick the shaman who provides it
-- ---------------------------------------------------------------------------
local CHIP_GAP = 8

local function ShowProviderPicker(chip)
	local c = chip.chip
	if Assign.demo then return end
	if CombatBlocked() then return end
	local items = { { key = false, text = "|cff8A94A6No one|r" } }
	local inRaid = IsInRaid()
	for _, name in ipairs(SP.SyncList or {}) do
		if Knows(name, c.element, c.index) then
			local g = inRaid and SubgroupOf(name)
			local prefix = g and ("|cff5A6678G" .. g .. "|r  ") or ""
			local text = prefix .. name
			if not SP:CanControl(name) then text = "|cff8A94A6" .. text .. "|r" end
			items[#items + 1] = { key = name, text = text }
		end
	end
	local providers = Providers(c.element, c.index)
	Widgets:ShowPopup(chip, items, providers[1] or false, function(key)
		if CombatBlocked() then return end
		if key then
			if not SP:CanControl(key) then
				if UIErrorsFrame then UIErrorsFrame:AddMessage("Only " .. key .. ", the raid leader or an assistant can change " .. key .. "'s totems", 1, 0.25, 0.25) end
				return
			end
			SP:PerformAssignTotem(key, c.element, c.index)
		else
			for _, name in ipairs(Providers(c.element, c.index)) do
				if SP:CanControl(name) then SP:PerformClearAssignment(name, c.element) end
			end
		end
		MarkDirty()
	end, { width = 200 })
end

local function ChipTooltip(chip)
	if not Tooltips() then return end
	local c = chip.chip
	local tip = Core:Tooltip()
	tip:SetOwner(chip, "ANCHOR_CURSOR")
	tip:AddLine(SP:GetTotemName(c.element, c.index))
	tip:AddLine("Reaches the whole raid within 30 yards of the totem.", Core:Color("textDim"))
	local providers = Providers(c.element, c.index)
	if #providers == 0 then
		tip:AddLine("Nobody is assigned it yet.", Core:Color("warn"))
	elseif #providers > 1 then
		tip:AddLine("Assigned to " .. #providers .. " shamans: one would do, the others could cover something else.", Core:Color("textDim"))
	end
	if (c == WF or c == FT) and Clashing(c.element, c.index) then
		tip:AddLine("Windfury and Flametongue do not stack: the raid gets one of the two.", Core:Color("warn"))
	end
	tip:AddHint("Click: pick the shaman who provides it")
	tip:Show()
end

local function BuildRaidStrip(parent)
	local strip = CreateFrame("Frame", nil, parent)
	strip:SetPoint("TOPLEFT", parent, "TOPLEFT", PAD, -(HEADER_H + 4))
	strip:SetSize(WIN_W - PAD * 2, RAIDBUFFS_H)

	local title = strip:CreateFontString(nil, "OVERLAY")
	title:SetFontObject(Core.fonts.section)
	title:SetPoint("TOPLEFT", strip, "TOPLEFT", 12, -6)
	title:SetText("RAID BUFFS")
	local sub = strip:CreateFontString(nil, "OVERLAY")
	sub:SetFontObject(Core.fonts.tiny)
	sub:SetPoint("LEFT", title, "RIGHT", 8, 0)
	sub:SetText("who covers the whole raid")

	local innerW = WIN_W - PAD * 2
	local chipW = math.floor((innerW - CHIP_GAP * (#RAID_CHIPS - 1)) / #RAID_CHIPS)
	strip.chips = {}
	for i, c in ipairs(RAID_CHIPS) do
		local el = ELEMENTS[c.element]
		local chip = CreateFrame("Button", nil, strip)
		chip:SetSize(chipW, 40)
		chip:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * (chipW + CHIP_GAP), -26)
		chip.chip = c
		Core:RowBg(chip)
		Core:MakeBorder(chip, "borderSoft")
		chip.stripe = chip:CreateTexture(nil, "ARTWORK")
		chip.stripe:SetWidth(3)
		chip.stripe:SetPoint("TOPLEFT", chip, "TOPLEFT", 0, 0)
		chip.stripe:SetPoint("BOTTOMLEFT", chip, "BOTTOMLEFT", 0, 0)
		chip.stripe:SetColorTexture(el.r, el.g, el.b, 1)
		chip.name = chip:CreateFontString(nil, "OVERLAY")
		chip.name:SetFontObject(Core.fonts.row)
		chip.name:SetPoint("TOPLEFT", chip, "TOPLEFT", 10, -5)
		chip.name:SetWidth(chipW - 14)
		chip.name:SetJustifyH("LEFT")
		chip.name:SetWordWrap(false)
		chip.who = chip:CreateFontString(nil, "OVERLAY")
		chip.who:SetFontObject(Core.fonts.tiny)
		chip.who:SetPoint("BOTTOMLEFT", chip, "BOTTOMLEFT", 10, 5)
		chip.who:SetWidth(chipW - 14)
		chip.who:SetJustifyH("LEFT")
		chip.who:SetWordWrap(false)
		chip:SetScript("OnClick", ShowProviderPicker)
		chip:SetScript("OnEnter", function(self)
			if self._control then Core:SetBorderColor(self, "on") end
			ChipTooltip(self)
		end)
		chip:SetScript("OnLeave", function(self)
			Core:SetBorderColor(self, "borderSoft")
			Core:Tooltip():Hide()
		end)
		strip.chips[i] = chip
	end
	return strip
end

-- The strip only earns its space in a raid (or in the demo); in a party the
-- grid already says who drops what.
local function RaidStripH()
	if frame and frame.raid and (Assign.demo or IsInRaid()) then return RAIDBUFFS_H end
	return 0
end

local function UpdateRaidStrip(inCombat)
	local strip = frame.raid
	if not strip then return end
	local h = RaidStripH()
	if h > 0 then strip:Show() else strip:Hide() end
	if frame._raidH ~= h then
		frame._raidH = h
		frame.colhead:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(HEADER_H + 4 + h))
	end
	if h == 0 then return end
	for _, chip in ipairs(strip.chips) do
		local c = chip.chip
		chip.name:SetText(SP:GetTotemName(c.element, c.index) or "")
		local providers = Providers(c.element, c.index)
		local other = (c == WF and FT) or (c == FT and WF) or nil
		local otherHas = other and #Providers(other.element, other.index) > 0
		if #providers > 0 then
			local who = providers[1]
			if #providers > 1 then who = who .. " +" .. (#providers - 1) end
			chip.who:SetText(who)
			chip.who:SetTextColor(Core:Color(otherHas and "warn" or "textDim"))
			chip.name:SetTextColor(Core:Color("text"))
		elseif otherHas then
			chip.who:SetText("not with " .. (SP:GetTotemName(other.element, other.index) or ""))
			chip.who:SetTextColor(Core:Color("textMute"))
			chip.name:SetTextColor(Core:Color("textMute"))
		else
			chip.who:SetText("no one yet")
			chip.who:SetTextColor(Core:Color("warn"))
			chip.name:SetTextColor(Core:Color("text"))
		end
		chip._control = not inCombat and not Assign.demo
		chip:SetAlpha(chip._control and 1 or 0.7)
	end
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------
local function SavePosition()
	Opt().assignWindowPos = SP:SavePositionRecord(frame)
end

local function RestorePosition()
	local pos = Opt().assignWindowPos
	frame:ClearAllPoints()
	if pos and pos.anchor then
		SP:ApplyPositionRecord(frame, pos)
	elseif pos and pos.point then
		frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
		Opt().assignWindowPos = SP:SavePositionRecord(frame)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
end

local function BuildFrame()
	if frame then return frame end

	frame = CreateFrame("Frame", "ShamanPowerAssignFrame", UIParent)
	frame.spElement = ELEMENT   -- its menus (the Earth Shield list, Tools) are lit in Water (Widgets:MenuElement)
	frame:SetSize(WIN_W, HEADER_H + RAIDBUFFS_H + COLHEAD_H + ROW_H + FOOTER_H)
	-- Saved position is in frame units: apply the saved scale before it.
	frame:SetScale(Opt().configscale or 0.9)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition()
	end)
	frame:Hide()
	tinsert(UISpecialFrames, "ShamanPowerAssignFrame")
	local level = frame:GetFrameLevel()
	local er, eg, eb = ElementRGB()

	Core:SolidTex(frame, "windowBg", "BACKGROUND", nil, true)
	-- The content lit by the window's element, faintly, from its top left (the settings
	-- content's light, D32b: 11% of the element over the window's navy); placed again
	-- when the window grows or shrinks with the roster
	local wr, wg, wb = Core:Color("windowBg")
	local lit = Core:Light(frame, WIN_W, frame:GetHeight(), 0.05, 0, 1)
	Core:RegisterFadeLight(lit, er * 0.11 + wr * 0.89, eg * 0.11 + wg * 0.89, eb * 0.11 + wb * 0.89)
	frame:HookScript("OnSizeChanged", function(self, w, h)
		if w and h and w > 0 and h > 0 then Core:PlaceLight(lit, self, w, h, 0.05, 0, 1) end
	end)

	-- Header band (the settings window's, D32b): from the top edge to the old header's
	-- bottom (it sat 1 in), sidebarBg lit from its top left by the element (26% over
	-- its navy), a 1px line along its bottom in place of the accent glow under it
	local BAND_H = HEADER_H + 1
	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	header:SetHeight(BAND_H)
	Core:SolidTex(header, "sidebarBg", "BACKGROUND", nil, true)
	local lr, lg, lb = Core:Color("bandLight")
	local bandLight = Core:Light(header, WIN_W, BAND_H, 0.12, 0, 1.2, 2)
	Core:RegisterFadeLight(bandLight, er * 0.26 + lr * 0.74, eg * 0.26 + lg * 0.74, eb * 0.26 + lb * 0.74)
	local bandEdge = header:CreateTexture(nil, "BORDER")
	bandEdge:SetHeight(1)
	bandEdge:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
	bandEdge:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
	bandEdge:SetColorTexture(Core:Color("border"))

	-- The wordmark lockup (D32): the totem graphic beside "ShamanPower", as in the
	-- settings sidebar, scaled to the name (Core:Lockup). The name's middle stays
	-- where it was: 6 above the old header's middle.
	local mid = 1 + HEADER_H / 2 - 6
	local _, brandSize = Core.fonts.brand:GetFont()
	brandSize = brandSize or 16
	local logo, logoW, logoGap, name = Core:Lockup(header, brandSize, "ShamanPower")
	local brandX = PAD + 1
	if logo then
		logo:SetPoint("TOPLEFT", header, "TOPLEFT", brandX, -(mid - 14 * brandSize / 19))
		brandX = brandX + logoW + logoGap
	end
	local brand = header:CreateFontString(nil, "OVERLAY")
	brand:SetFontObject(Core.fonts.brand)
	brand:SetPoint("LEFT", header, "TOPLEFT", brandX, -mid)
	brand:SetText(name)

	local sub = header:CreateFontString(nil, "OVERLAY")
	sub:SetFontObject(Core.fonts.tiny)
	sub:SetPoint("TOPLEFT", brand, "BOTTOMLEFT", 1, -2)
	sub:SetText("TOTEM ASSIGNMENTS")

	-- the element's underline under the name, on the band's line
	local underline = header:CreateTexture(nil, "ARTWORK")
	underline:SetSize(44, 3)
	underline:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", brandX, 0)
	underline:SetColorTexture(er, eg, eb, 1)

	-- Close
	local close = Core:CloseButton(frame, 22)
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -10)
	close:SetScript("OnClick", function() Assign:Hide() end)

	-- Free Assignment
	local pill = MakePill(header)
	pill:SetPoint("RIGHT", close, "LEFT", -18, -6)
	local pillLabel = header:CreateFontString(nil, "OVERLAY")
	pillLabel:SetFontObject(Core.fonts.rowDim)
	pillLabel:SetPoint("RIGHT", pill, "LEFT", -8, 0)
	pillLabel:SetText(SHAMANPOWER_FREEASSIGN or "Free Assignment")
	pill:SetScript("OnClick", function(self)
		local o = Opt()
		o.freeassign = not o.freeassign
		local me = SP.AllShamans and SP.AllShamans[SP.player]
		if o.freeassign then
			SP:SendMessage("FREEASSIGN YES")
			if me then me.freeassign = true end
		else
			SP:SendMessage("FREEASSIGN NO")
			if me then me.freeassign = false end
		end
		self:Paint(o.freeassign)
		MarkDirty()
	end)
	Core:AttachTooltip(pill, SHAMANPOWER_FREEASSIGN or "Free Assignment",
		SHAMANPOWER_FREEASSIGN_DESC or "Let anyone in the group change your assignments.")
	frame.pill = pill

	if FOREVER then frame.raid = BuildRaidStrip(frame) end

	-- Column headers --------------------------------------------------------
	local colhead = CreateFrame("Frame", nil, frame)
	frame.colhead = colhead
	frame._raidH = RAIDBUFFS_H
	colhead:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(HEADER_H + 4 + RAIDBUFFS_H))
	colhead:SetSize(WIN_W - PAD * 2, COLHEAD_H)

	local shamanLbl = colhead:CreateFontString(nil, "OVERLAY")
	shamanLbl:SetFontObject(Core.fonts.section)
	shamanLbl:SetPoint("BOTTOMLEFT", colhead, "BOTTOMLEFT", 12, 6)
	shamanLbl:SetText("SHAMAN")

	if ES_W > 0 then
		local esLbl = colhead:CreateFontString(nil, "OVERLAY")
		esLbl:SetFontObject(Core.fonts.section)
		esLbl:SetPoint("BOTTOM", colhead, "BOTTOMLEFT", NAME_W + 4 + 22, 6)
		esLbl:SetText("ES")
	end

	frame.elementHeads = {}   -- for a theme repaint
	for e = 1, 4 do
		local el = ELEMENTS[e]
		local l = colhead:CreateFontString(nil, "OVERLAY")
		l:SetFontObject(Core.fonts.section)
		l:SetPoint("BOTTOM", colhead, "BOTTOMLEFT", CellX(e) + CELL_W / 2, 6)
		l:SetText(strupper(el.label))
		l:SetTextColor(el.r, el.g, el.b)
		frame.elementHeads[e] = l
	end

	local rule = colhead:CreateTexture(nil, "ARTWORK")
	rule:SetHeight(1)
	rule:SetPoint("BOTTOMLEFT", colhead, "BOTTOMLEFT", 0, 0)
	rule:SetPoint("BOTTOMRIGHT", colhead, "BOTTOMRIGHT", 0, 0)
	rule:SetColorTexture(Core:Color("border", 0.6))

	-- Body (scrolls past MAX_ROWS) ---------------------------------------------
	local scroll = CreateFrame("ScrollFrame", nil, frame)
	scroll:SetPoint("TOPLEFT", colhead, "BOTTOMLEFT", 0, -4)
	scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOTER_H)
	local body = CreateFrame("Frame", nil, scroll)
	body:SetSize(WIN_W - PAD * 2, ROW_H)
	scroll:SetScrollChild(body)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local maxS = math.max(0, body:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(maxS, self:GetVerticalScroll() - delta * ROW_H)))
	end)
	frame.scroll, frame.body = scroll, body
	Core:AttachScrollbar(scroll, body, { offset = 4 })

	local empty = body:CreateFontString(nil, "OVERLAY")
	empty:SetFontObject(Core.fonts.rowDim)
	empty:SetPoint("CENTER", scroll, "CENTER", 0, 0)
	empty:Hide()
	frame.empty = empty

	-- Footer ----------------------------------------------------------------
	local footRule = frame:CreateTexture(nil, "ARTWORK")
	footRule:SetHeight(1)
	footRule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, FOOTER_H)
	footRule:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, FOOTER_H)
	footRule:SetColorTexture(Core:Color("border"))

	local tools = FooterButton(frame, "Tools", 70, false)
	tools:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 11)
	-- (3.0.9.26, soul on Discord: "way too small to read and there's no scale option") the menu is the
	-- right-click menus' (ContextMenu), for its Scale slider: Totem Assignments Scale, the one setting
	-- (opt.configscale, its row on Appearance > Fonts & Textures too). The menu hangs off a still spot
	-- where Tools was, so the slider stays under the mouse while the window grows or shrinks around its
	-- center.
	local toolsSpot = CreateFrame("Frame", nil, UIParent)
	toolsSpot.spElement = ELEMENT
	local function ToolsItems()
		local items = {
			{ text = "Totem Range", onClick = function()
				if SP.InitSPRange then SP:InitSPRange() end
				if SP.CreateSPRangeFrame then SP:CreateSPRangeFrame() end
				if SP.ShowSPRangeConfig then SP:ShowSPRangeConfig() end
			end },
			{ text = "Raid CDs", onClick = function()
				if SP.ToggleRaidCooldownPanel then SP:ToggleRaidCooldownPanel() end
			end },
		}
		if not ShamanPower.ESTrackerUnavailable then
			items[#items + 1] = { text = "ES Tracker", onClick = function()
				if SP.ToggleESTracker then SP:ToggleESTracker() end
			end }
		end
		items[#items + 1] = { text = "Options", onClick = function()
			if ns.SPConfig and ns.SPConfig.Toggle then ns.SPConfig:Toggle() else SP:OpenConfigWindow() end
		end }
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Scale", tip = "How big this window is. The same setting as Totem Assignments Scale on"
			.. " Appearance > Fonts & Textures.",
			slider = { min = 0.4, max = 3.0, step = 0.05, isPercent = true,
				get = function() return Opt().configscale or 0.9 end,
				set = function(v)
					Opt().configscale = v
					if frame and not Assign.demo and math.abs(frame:GetScale() - v) > 0.001 then   -- (as Redraw does)
						SP:SetFrameScaleKeepCenter(frame, v)
						SavePosition()
					end
					NotifyOptions()   -- (the settings page's row follows)
				end } }
		return items
	end
	tools:SetScript("OnClick", function(self)
		local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local l, b = self:GetLeft(), self:GetBottom()
		if not (l and b) then return end
		toolsSpot:ClearAllPoints()
		toolsSpot:SetSize(self:GetWidth() * s, self:GetHeight() * s)
		toolsSpot:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * s, b * s)
		frame.toolsMenuOpen = true
		ns.ContextMenu:Open(toolsSpot, { items = ToolsItems, above = true, x = 0, y = -6,
			onClose = function() frame.toolsMenuOpen = nil end })
	end)
	Core:AttachTooltip(tools, "Tools", "Trackers, options and this window's scale")   -- (3.0.9.26: Scale)

	local auto = FooterButton(frame, "Auto-Assign", 100, true)
	auto:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 11)
	auto:SetScript("OnClick", function()
		if CombatBlocked() then return end
		SP:AutoAssign()
		MarkDirty()
	end)
	Core:AttachTooltip(auto, "Auto-Assign", (SHAMANPOWER_AUTOASSIGN_DESC or "") .. "\nGroup leader or assistant only when grouped.")

	local clear = FooterButton(frame, "Clear", 70, false)
	clear:SetPoint("RIGHT", auto, "LEFT", -8, 0)
	clear:SetScript("OnClick", function()
		if CombatBlocked() then return end
		ShamanPower_ClearAssignments()
		MarkDirty()
	end)
	Core:AttachTooltip(clear, "Clear", SHAMANPOWER_CLEAR_DESC)

	local refresh = FooterButton(frame, "Refresh", 76, false)
	refresh:SetPoint("RIGHT", clear, "LEFT", -8, 0)
	refresh:SetScript("OnClick", function()
		ShamanPower_RefreshAssignments()
		MarkDirty()
	end)
	Core:AttachTooltip(refresh, "Refresh", SHAMANPOWER_REFRESH_DESC)

	if SP.RESIST_REQUESTS then frame.resist = BuildResistStrip(frame) end

	local combat = frame:CreateFontString(nil, "OVERLAY")
	combat:SetFontObject(Core.fonts.tiny)
	combat:SetTextColor(Core:Color("warn"))
	combat:SetPoint("LEFT", tools, "RIGHT", 14, 0)
	combat:SetText("Locked in combat")
	combat:Hide()
	frame.combat = combat

	-- The settings window's edge (a soft 1.5px `border` line, in place of the 2px
	-- accent frame) and the four elements along the top, over everything
	local edge = CreateFrame("Frame", nil, frame)
	edge:SetAllPoints(frame)
	edge:SetFrameLevel(level + 10)
	Core:MakeBorder(edge, "border", 1.5)
	if SP.CreateElementStripe then
		local stripe = SP:CreateElementStripe(frame)
		stripe:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
		stripe:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
		stripe:SetFrameLevel(level + 11)
	end

	-- Refresh: one throttled poll while shown, plus immediate redraw whenever
	-- the engine's "state changed" hook fires. The poll is what catches the
	-- writers that never call UpdateLayout (dynamic mode, respec validation).
	frame:SetScript("OnUpdate", function(self, elapsed)
		self._t = (self._t or 0) + elapsed
		if self._dirty or self._t >= 0.25 then
			self._t = 0
			self._dirty = false
			Assign:Redraw()
		end
	end)
	frame:SetScript("OnShow", function(self) self._dirty = true end)
	frame:SetScript("OnHide", function(self)
		Widgets:HidePopup()
		if self.toolsMenuOpen and ns.ContextMenu then ns.ContextMenu:Close() end   -- (3.0.9.26) its Tools menu goes with it
	end)

	return frame
end

-- ---------------------------------------------------------------------------
-- Redraw
-- ---------------------------------------------------------------------------
function Assign:Redraw()
	if not frame or not frame:IsShown() then return end
	local o = Opt()
	local list = SP.SyncList or {}
	local n = #list
	local inCombat = InCombatLockdown()

	Core:SyncOpacity()
	local scale = o.configscale or 0.9
	if not Assign.demo and math.abs(frame:GetScale() - scale) > 0.001 then
		SP:SetFrameScaleKeepCenter(frame, scale)
		SavePosition()
	end

	for i, name in ipairs(list) do
		local row = rows[i]
		if not row then
			row = MakeRow(frame.body, i)
			rows[i] = row
		end
		ConfigureRow(row, name, i, inCombat)
	end
	for i = n + 1, #rows do
		rows[i]:Hide()
		rows[i].name = nil
	end

	UpdateRaidStrip(inCombat)
	local stripH = UpdateResistStrip()
	if frame._stripH ~= stripH then
		frame._stripH = stripH
		frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOTER_H + stripH)
	end

	local visible = math.max(1, math.min(n, MAX_ROWS))
	frame.body:SetHeight(math.max(n, 1) * ROW_H)
	frame:SetHeight(HEADER_H + 4 + RaidStripH() + COLHEAD_H + 4 + visible * ROW_H + FOOTER_H + stripH + 2)
	if n <= MAX_ROWS then frame.scroll:SetVerticalScroll(0) end

	if n == 0 then
		frame.empty:SetText(SP.player and "No shamans in your group" or "Not ready yet")
		frame.empty:Show()
	else
		frame.empty:Hide()
	end

	frame.pill:Paint(o.freeassign and true or false)
	frame.combat:SetShown(inCombat)
end

-- ---------------------------------------------------------------------------
-- Open / close
-- ---------------------------------------------------------------------------
function Assign:Show()
	BuildFrame()
	RestorePosition()
	if SP.ScanSpells then SP:ScanSpells() end
	if IsInGroup() then
		SP:SendSelf()
		SP:SendMessage("REQ")
	end
	frame:Show()
	frame:Raise()
	-- the resistance coverage lines are only kept current while needed: fresh on open
	if SP.RecomputeResist and ResistStripOn() then SP.RecomputeResist() end
	self:Redraw()
	if SOUNDKIT and SOUNDKIT.IG_SPELLBOOK_OPEN then PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN) end
end

function Assign:Hide()
	if not frame then return end
	frame:Hide()
	if SOUNDKIT and SOUNDKIT.IG_SPELLBOOK_CLOSE then PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE) end
end

function Assign:Toggle()
	if frame and frame:IsShown() then self:Hide() else self:Show() end
end

function Assign:IsShown()
	return frame and frame:IsShown() or false
end

-- ---------------------------------------------------------------------------
-- Setup-wizard preview: a fake three-shaman roster (you + two others who also
-- run ShamanPower), drawn by the real rows; one of them keeps changing an
-- assignment so the window is seen doing its job. No comms, no clicks.
-- ---------------------------------------------------------------------------
local DEMO_OTHERS = {
	{ name = "Nazgrel",  assign = { 1, 6, 2, 1 }, es = true,  esTarget = "Tank", spec = "enh",   group = 1 },
	{ name = "Drakthul", assign = { 2, 1, 3, 2 }, es = false,                     spec = "resto", group = 3 },
}
function Assign:Demo(on)
	BuildFrame()
	if on then
		if self.demo then self:Redraw() return end
		self.demo = true
		self._savedSync = SP.SyncList
		SP.AllShamans = SP.AllShamans or {}
		ShamanPower_Assignments = ShamanPower_Assignments or {}
		ShamanPower_TwistAssignments = ShamanPower_TwistAssignments or {}
		ShamanPower_EarthShieldAssignments = ShamanPower_EarthShieldAssignments or {}
		local list = { SP.player }
		for _, d in ipairs(DEMO_OTHERS) do
			list[#list + 1] = d.name
			SP.AllShamans[d.name] = { hasEarthShield = d.es, freeassign = true, _demo = true, spec = d.spec }
			demoGroup[d.name] = d.group
			ShamanPower_Assignments[d.name] = { d.assign[1], d.assign[2], d.assign[3], d.assign[4] }
			ShamanPower_TwistAssignments[d.name] = (d.name == "Nazgrel")
			if d.esTarget then ShamanPower_EarthShieldAssignments[d.name] = d.esTarget end
		end
		SP.SyncList = list
		frame:Show()
		self:Redraw()
		-- Nazgrel's fire totem keeps getting re-assigned by the raid leader
		local tick = 0
		if self._demoTicker then self._demoTicker:Cancel() end
		self._demoTicker = C_Timer.NewTicker(2.0, function()
			if not Assign.demo then return end
			tick = tick + 1
			local a = ShamanPower_Assignments["Nazgrel"]
			local n = SP.TotemNames and SP.TotemNames[2] and #SP.TotemNames[2] or 6
			if a and SPCompat.FOREVER then
				n = SP:GetTotemIndexLimit(2)
				if n == 0 then
					a[2] = 0
				else
					for _ = 1, n do
						a[2] = (a[2] % n) + 1
						if SP:TotemExistsOnClient(2, a[2]) then break end
					end
				end
			elseif a then
				a[2] = (a[2] % n) + 1
			end
			Assign:Redraw()
		end)
	else
		if not self.demo then return end
		self.demo = false
		if self._demoTicker then self._demoTicker:Cancel(); self._demoTicker = nil end
		for _, d in ipairs(DEMO_OTHERS) do
			if SP.AllShamans and SP.AllShamans[d.name] and SP.AllShamans[d.name]._demo then SP.AllShamans[d.name] = nil end
			if ShamanPower_Assignments then ShamanPower_Assignments[d.name] = nil end
			if ShamanPower_TwistAssignments then ShamanPower_TwistAssignments[d.name] = nil end
			if ShamanPower_EarthShieldAssignments then ShamanPower_EarthShieldAssignments[d.name] = nil end
			demoGroup[d.name] = nil
		end
		SP.SyncList = self._savedSync
		self._savedSync = nil
		frame:Hide()
		self:Redraw()
	end
end
function SP:AssignDemo(on) Assign:Demo(on) end
if SP.RegisterPreview then
	SP:RegisterPreview("assign", { frame = "ShamanPowerAssignFrame", demo = "SP:AssignDemo", pad = 24 })
end

-- ---------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------
-- Every entry point (minimap click, /sp totems, drag-handle click, keybind)
-- calls this global at call time, so defining it here routes them all to
-- this window.
function ShamanPower_ToggleAssignments()
	ShamanPowerAssign:Toggle()
end

-- ...and whenever a raid resistance request changes.
if SP and SP.RESIST_REQUESTS then SP.ResistChanged = MarkDirty end

-- Immediate redraw on the engine's de-facto state-changed hook.
if SP and type(SP.UpdateLayout) == "function" then
	hooksecurefunc(SP, "UpdateLayout", function() MarkDirty() end)
end

-- A theme change (Appearance > Themes): the column headings and the cells take
-- the new element tints (a hovered cell's hover reads ELEMENTS live)
if SP and SP.OnThemeChanged then
	SP:OnThemeChanged(function()
		if not frame then return end
		if frame.elementHeads then
			for e = 1, 4 do
				local el = ELEMENTS[e]
				frame.elementHeads[e]:SetTextColor(el.r, el.g, el.b)
			end
		end
		for i = 1, #rows do
			local cells = rows[i].cells
			if cells then
				for e = 1, 4 do
					local el = ELEMENTS[e]
					cells[e].bg:SetColorTexture(el.r, el.g, el.b, 0.10)
				end
			end
		end
	end)
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:RegisterEvent("GROUP_ROSTER_UPDATE")
watcher:SetScript("OnEvent", function() MarkDirty() end)

SLASH_SHAMANPOWERASSIGN1 = "/spa"
SLASH_SHAMANPOWERASSIGN2 = "/spassign"
SlashCmdList["SHAMANPOWERASSIGN"] = function() Assign:Toggle() end

return Assign
