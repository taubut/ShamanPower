-- ShamanPowerStyles.lua
-- One list of the totem bar's styles, shared by the setup tour's style cards,
-- the General page's style dropdown, the Mode & Twisting hover previews and the
-- what's-new card. The flags themselves stay where they always were
-- (compactStyle, dynamicTotemMode, activeTotemAsMain, gridStyle and
-- useBlizzardTotemBar); this file is the one place that reads and writes them
-- as a set, so every surface agrees on which style is "on".
local SP = ShamanPower
if not SP then return end

local function HasGrid() return SP.SetGridStyle ~= nil end
local function HasBlizzardBar()
	return SPCompat.FOREVER and SP.HasTotemBar and SP:HasTotemBar() and SP.RefreshBlizzardTotemBar ~= nil
end

-- key    stable id used by the tour, the dropdown and the what's-new card
-- label  the name every surface shows
-- only   client / module gate (nil = always)
-- apply  sets that style's flags on o, any table shaped like opt (a copy for
--        a preview, or the live options); nothing here touches the bar
-- is     reads the flags back; evaluated in the order of PRECEDENCE below
SP.TOTEM_BAR_STYLES = {
	{ key = "normal", label = "Normal",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = false; o.dynamicTotemMode = false; o.activeTotemAsMain = false; o.activeAssignedCorner = nil; o.droppedTotems = nil end,
	  is = function(o) return true end },
	{ key = "totemtimers", label = "TotemTimers Style",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = false; o.dynamicTotemMode = false; o.activeTotemAsMain = true; o.activeAssignedCorner = nil; o.droppedTotems = nil end,
	  is = function(o) return o.activeTotemAsMain == true end },
	{ key = "dynamic", label = "Dynamic (PvP)",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = false; o.dynamicTotemMode = true; o.activeTotemAsMain = false; o.activeAssignedCorner = nil; o.droppedTotems = nil end,
	  is = function(o) return o.dynamicTotemMode == true end },
	-- Single Totem: the active totem without the assigned totem in the corner. The
	-- button shows the totem that is down, a click always drops the assigned one,
	-- and it goes back to the assigned one the moment the dropped totem is gone.
	{ key = "single", label = "Single Totem",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = false; o.dynamicTotemMode = false; o.activeTotemAsMain = true; o.activeAssignedCorner = false; o.droppedTotems = nil end,
	  is = function(o) return o.activeTotemAsMain == true and o.activeAssignedCorner == false end },
	{ key = "compact", label = "Compact (lines)",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = true; o.dynamicTotemMode = false; o.activeTotemAsMain = false; o.activeAssignedCorner = nil; o.droppedTotems = nil end,
	  is = function(o) return o.compactStyle == true end },
	-- Dropped Totems: only the totems that are down, centered, nothing else (ShamanPowerDropped.lua)
	{ key = "dropped", label = "Dropped Totems",
	  apply = function(o) o.gridStyle = false; o.useBlizzardTotemBar = nil; o.compactStyle = false; o.dynamicTotemMode = false; o.activeTotemAsMain = false; o.activeAssignedCorner = nil; o.droppedTotems = true end,
	  is = function(o) return o.droppedTotems == true end },
	{ key = "grid", label = "Grid (every totem)", only = HasGrid,
	  apply = function(o) o.useBlizzardTotemBar = nil; o.compactStyle = false; o.activeTotemAsMain = false; o.activeAssignedCorner = nil; o.gridStyle = true; o.droppedTotems = nil end,
	  is = function(o) return o.gridStyle == true end },
	{ key = "blizzard", label = "Blizzard's Totem Bar", only = HasBlizzardBar,
	  apply = function(o) o.gridStyle = false; o.compactStyle = false; o.useBlizzardTotemBar = true; o.activeAssignedCorner = nil; o.droppedTotems = nil end,
	  is = function(o) return o.useBlizzardTotemBar == true end },
}
-- Blizzard's bar wins over Grid, Grid over the four looks of ShamanPower's bar,
-- Compact over Dynamic over Single Totem over the display with a corner (Single Totem is
-- the same display with the corner off); Normal is what is left. (Totem Rows is not a
-- style: a switch that goes with any of them but Grid, ShamanPowerRows.lua.)
local PRECEDENCE = { "blizzard", "grid", "dropped", "compact", "dynamic", "single", "totemtimers", "normal" }

local byKey = {}
for _, st in ipairs(SP.TOTEM_BAR_STYLES) do byKey[st.key] = st end

function SP:TotemBarStyle(key)
	local st = byKey[key]
	if st and (not st.only or st.only()) then return st end
	return nil
end

-- The styles this client and character can use, in display order.
function SP:TotemBarStyleList()
	local list = {}
	for _, st in ipairs(self.TOTEM_BAR_STYLES) do
		if not st.only or st.only() then list[#list + 1] = st end
	end
	return list
end

-- (3.0.9.21, the owner from a player's ask: Dropped Totems in the middle of the screen and the Normal bar above
-- the action bars) Enable a Second Totem Bar: with Dropped Totems picked, the bar shows too, in a style of the
-- player's (droppedSecondStyle). The bar's flags are that style's, so everything that reads them sees it;
-- droppedTotems stays on beside them, and the dropped totems sit on a spot of their own (ShamanPowerDropped.lua).
function SP:SecondBarWanted(o)
	o = o or self.opt
	return (o and o.droppedTotems == true and o.droppedSecondBar == true) and true or false
end

-- The second bar's style (nil: no second bar): read from the bar's flags, Dropped Totems aside
function SP:SecondTotemBarStyle(o)
	o = o or self.opt
	if not self:SecondBarWanted(o) then return nil end
	for _, key in ipairs(PRECEDENCE) do
		local st = byKey[key]
		if key ~= "dropped" and st and (not st.only or st.only()) and st.is(o) then return key end
	end
	return "normal"
end

-- The style the bar's own buttons follow: the second bar's with one, else the picked style
function SP:BarStyleKey(o)
	return self:SecondTotemBarStyle(o) or self:GetTotemBarStyle(o)
end

-- The styles the second bar can be: every one but Dropped Totems
function SP:SecondTotemBarStyleList()
	local list = {}
	for _, st in ipairs(self:TotemBarStyleList()) do
		if st.key ~= "dropped" then list[#list + 1] = st end
	end
	return list
end

-- Which style o (default: the live options) is showing.
function SP:GetTotemBarStyle(o)
	o = o or self.opt
	if not o then return "normal" end
	if self:SecondBarWanted(o) then return "dropped" end   -- (the bar under it in its second style)
	for _, key in ipairs(PRECEDENCE) do
		local st = byKey[key]
		if st and (not st.only or st.only()) and st.is(o) then return key end
	end
	return "normal"
end

-- Set the style's flags on o without touching the bar: previews work on a
-- shallow copy of the options. Returns false for a style this client lacks.
function SP:ApplyTotemBarStyleTo(o, key)
	local st = self:TotemBarStyle(key)
	if not (st and o) then return false end
	st.apply(o)
	return true
end

-- Switch the live bar to a style. Out of combat only (the bar's frames are
-- secure); says so and returns false otherwise. Grid and Blizzard's bar go
-- through their own setters so their frames are built or torn down; the four
-- looks of ShamanPower's bar refresh the way the Mode & Twisting toggles do.
function SP:SetTotemBarStyle(key)
	local st = self:TotemBarStyle(key)
	if not (st and self.opt) then return false end
	if InCombatLockdown() then
		print("|cff0070ddShamanPower:|r Cannot change the totem bar style during combat")
		return false
	end
	local o = self.opt
	-- (3.0.9.21) Dropped Totems with Enable a Second Totem Bar: the bar takes the second bar's style
	-- (barKey), and Dropped Totems goes on beside it
	local barKey = key
	if key == "dropped" and o.droppedSecondBar == true then
		local second = o.droppedSecondStyle
		if second == "dropped" or not self:TotemBarStyle(second) then second = "normal"; o.droppedSecondStyle = second end
		barKey = second
	end
	local barSt = self:TotemBarStyle(barKey) or st
	-- Leave the current style through its own setter first, while the new flags
	-- are still off: Grid tears its rows down, Blizzard's bar gives the custom
	-- bar back, Compact restores the icon bar. Doing this after the new flags
	-- landed would run those teardowns with the next style already "on"
	-- (ApplyCompactStyle's layout pass is hooked by the Blizzard-bar code).
	if o.gridStyle and barKey ~= "grid" and self.SetGridStyle then self:SetGridStyle(false) end
	-- Grid lays every totem out in its own rows: Totem Rows lets go of the flyouts' buttons
	-- first (it comes back by itself when Grid is left, if its switch is still on)
	if barKey == "grid" and self.RowsLetGo then self:RowsLetGo() end
	if o.useBlizzardTotemBar and barKey ~= "blizzard" then
		o.useBlizzardTotemBar = nil
		if self.RefreshBlizzardTotemBar then self:RefreshBlizzardTotemBar() end
	end
	if o.compactStyle and barKey ~= "compact" then
		o.compactStyle = false
		if self.ApplyCompactStyle then self:ApplyCompactStyle() end
	end
	if o.droppedTotems and key ~= "dropped" then
		o.droppedTotems = nil
		if self.ApplyDroppedTotems then self:ApplyDroppedTotems() end   -- the Normal bar's parts back, Drop All as it was
	end
	barSt.apply(o)
	if key == "dropped" then o.droppedTotems = true end   -- (a second bar's flags clear it: on again beside them)
	if barKey == "grid" then
		if self.SetGridStyle then self:SetGridStyle(true) end   -- builds the rows and refreshes the bar itself
	elseif barKey == "blizzard" then
		if self.SetTotemBarUnlocked and o.display and o.display.moverUnlocked then self:SetTotemBarUnlocked(false) end
		if self.RefreshBlizzardTotemBar then self:RefreshBlizzardTotemBar() end   -- what the Mode & Twisting toggle does
	else
		if self.ApplyCompactStyle then self:ApplyCompactStyle() end
		if self.UpdateLayout then self:UpdateLayout() end
		if self.UpdateMiniTotemBar then self:UpdateMiniTotemBar() end
		if self.UpdateActiveTotemOverlays then self:UpdateActiveTotemOverlays() end
	end
	if key == "dropped" and self.ApplyDroppedTotems then self:ApplyDroppedTotems() end
	if barKey ~= "grid" and barKey ~= "blizzard" and self.UpdateTotemBarFrame then
		self:UpdateTotemBarFrame()   -- (Dropped Totems alone has no frame)
	end
	if self.FollowStyleSpot then self:FollowStyleSpot() end   -- each style keeps its own spot
	if self.RefreshConfig then self:RefreshConfig() end
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
	local cfg = rawget(_G, "ShamanPowerConfig")
	if cfg and cfg.PreviewChanged then cfg:PreviewChanged() end
	return true
end

-- (3.0.9.21) Enable a Second Totem Bar on or off, and its style. Kept with Dropped Totems off too, so picking
-- Dropped Totems again brings the second bar back as it was. Out of combat only, as a style change.
local function NotInFight()
	if InCombatLockdown() then
		print("|cff0070ddShamanPower:|r Cannot change the totem bar style during combat")
		return false
	end
	return true
end
function SP:SetSecondTotemBar(on)
	if not (self.opt and NotInFight()) then return false end
	self.opt.droppedSecondBar = on and true or false
	if self.opt.droppedTotems == true then return self:SetTotemBarStyle("dropped") end
	return true
end
function SP:SetSecondTotemBarStyle(key)
	if key == "dropped" or not (self.opt and self:TotemBarStyle(key)) or not NotInFight() then return false end
	self.opt.droppedSecondStyle = key
	if self:SecondBarWanted() then return self:SetTotemBarStyle("dropped") end
	return true
end
