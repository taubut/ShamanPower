-- ShamanPowerTown: Out Of The Way (A27, 2026-10-10). One rule, read in one place: in a rested
-- area (a city or an inn), or anywhere (Where: Anywhere Outside A Fight), out of a fight, not
-- inside an instance, and with no enemy targeted (red or yellow: anything you can attack),
-- the displays that follow the rule get out of the way: hidden, or faded to Appearance >
-- Visibility's Faded Opacity. Any one of the four ending brings them back at once. Each module
-- asks the rule when it draws itself and is told when the rule changes; the bars that take
-- clicks in a fight (the cooldown, loadout and controller bars) are hidden by a secure state
-- driver that shows them the moment a fight starts, since a fight ends town but Show is
-- protected then. Off by default; each module has its own line under the switch.
-- (3.0.9.26, Hot Dork) Three more switches under Where, each off to start: any target (a friend
-- or yourself too) and one of your totems down end the rule like an enemy target does; the
-- mouse over a faded display brings that one display back to full (below, Hover).
local SP = ShamanPower

local Town = { inTown = false, listeners = {}, drivers = {}, hover = {}, hoverOn = {}, hoverGen = {} }
SP.Town = Town
-- the modules with a line under the switch (Appearance > Visibility > In Town)
SP.TOWN_MODULES = {
	{ key = "rr", name = "Ready Reminders" }, { key = "sc", name = "Shield Charges" }, { key = "cd", name = "Cooldown Bar" },
	{ key = "tb", name = "Totem Bar (and its flyouts)" }, { key = "lb", name = "Loadout Bar" },
	{ key = "ctl", name = "Controller Bar", forever = true }, { key = "ea", name = "Expiring Alerts" },
	{ key = "es", name = "Earth Shield Tracker" }, { key = "pb", name = "Party Buff Tracker" },
	{ key = "mb", name = "Mana Bar" },
}

-- a plain true (a hidden value is neither true nor false here)
local function yes(v)
	if issecretvalue and issecretvalue(v) then return false end
	return v == true
end

local function compute()
	local o = SP.opt
	if not (o and o.hideInTown == true) then return false end
	if SP.IsOff and SP:IsOff() then return false end
	if InCombatLockdown() or yes(UnitAffectingCombat("player")) then return false end
	if (o.townWhere or "town") == "town" and not yes(IsResting()) then return false end   -- (Where: In A City Or Inn)
	if yes((IsInInstance())) then return false end   -- a dungeon, raid, battleground or arena
	if yes(UnitExists("target")) and yes(UnitCanAttack("player", "target")) and not yes(UnitIsDeadOrGhost("target")) then return false end
	if o.townShowAnyTarget == true and yes(UnitExists("target")) then return false end   -- (3.0.9.26) anyone: a friend, yourself
	if o.townShowTotems == true and SP.HasAnyTotemsPlaced then   -- (3.0.9.26) one of your totems down
		local ok, down = pcall(SP.HasAnyTotemsPlaced, SP)
		if ok and yes(down) then return false end
	end
	return true
end

-- the switch covers this module (on, and the module's own line not turned off)
function SP:TownCovers(module)
	local o = self.opt
	if not (o and o.hideInTown == true) then return false end
	local mods = o.townModules
	return not (type(mods) == "table" and mods[module] == false)
end
-- the rule hides (or fades) this module's display right now
function SP:TownHides(module) return Town.inTown and self:TownCovers(module) end
function SP:InTown() return Town.inTown end
function SP:TownFades() return self.opt ~= nil and self.opt.townHow == "fade" end
function SP:TownFadeAlpha()
	local v = tonumber(self.opt and self.opt.fadeOpacity) or 0.25
	if v > 1 then v = v / 100 end
	if v < 0 then v = 0 elseif v > 1 then v = 1 end
	return v
end
-- (3.0.9.26) the mouse is over this display while the rule fades it (Show When I Mouse Over Them):
-- the rule still holds (its own rules do not take over under the mouse), the display is at full
function SP:TownHovered(module)
	return Town.hover[module] == true and Town.inTown and self:TownFades() and self:TownCovers(module)
		and self.opt.townShowMouseover == true
end
-- what a display's own opacity is multiplied by: the fade while the rule fades it, else 1
function SP:TownAlphaMul(module)
	if self:TownHides(module) and self:TownFades() and not self:TownHovered(module) then return self:TownFadeAlpha() end
	return 1
end

-- a bar that takes clicks in a fight: hidden by a secure state driver that shows it the moment a
-- fight starts (Show is protected then); off the driver, the bar's own code shows it again
function SP:TownDriveHidden(frame, on)
	if not frame then return end
	if on then
		if not Town.drivers[frame] and RegisterStateDriver then
			Town.drivers[frame] = true
			pcall(RegisterStateDriver, frame, "visibility", "[combat] show; hide")
		end
	elseif Town.drivers[frame] then
		Town.drivers[frame] = nil
		if UnregisterStateDriver then pcall(UnregisterStateDriver, frame, "visibility") end
	end
end

-- a module's hook, run when the rule changes (with whether it is in town)
function SP:OnTownChange(fn) Town.listeners[#Town.listeners + 1] = fn end

local function apply()
	local function run(name) local fn = SP[name]; if fn then local ok, err = pcall(fn, SP); if not ok and geterrorhandler then geterrorhandler()(err) end end end
	run("UpdateTotemBarVisibility")
	run("TownApplyCooldownBar")
	run("TownApplyLoadoutBar")
	run("TownApplyController")
	run("TownApplyESTracker")
	run("UpdateCoverage")
	run("UpdatePartyStrip")
	run("UpdateShieldChargeDisplays")
	for _, fn in ipairs(Town.listeners) do
		local ok, err = pcall(fn, Town.inTown)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end

-- (3.0.9.26) Show When I Mouse Over Them: a display the rule fades comes back to full while the mouse
-- is over it, and fades again when the mouse leaves. A hidden frame gets no OnEnter, so this needs
-- Hide or Fade on Fade (the switch is grayed on Hide), and only the displays that take the mouse can
-- be moused over: the totem bar (its buttons, Drop All, the flyouts), the Cooldown Bar (and its
-- flyouts), the Loadout Bar, the Controller Bar and the Earth Shield Tracker. The rest let the mouse
-- through to the world on purpose. Nothing polls: OnEnter / OnLeave hooks, put once on each of
-- those frames and their children that take the mouse (out of a fight, while the rule fades them:
-- see hoverHookAll for when the frames are walked), and a short wait after a leave so crossing the
-- gap between two buttons does not blink. Only the display under the mouse is drawn again.
local HOVER_WAIT = 0.25
local hooked = setmetatable({}, { __mode = "k" })   -- [frame] = the display (module key) it belongs to
local HOVER_APPLY = { tb = "UpdateTotemBarVisibility", cd = "TownApplyCooldownBar", lb = "TownApplyLoadoutBar",
	ctl = "TownApplyController", es = "TownApplyESTracker" }
local HOVER_ORDER = { "tb", "cd", "lb", "ctl", "es" }

local function hoverApply(module)
	local fn = SP[HOVER_APPLY[module]]
	if not fn then return end
	local ok, err = pcall(fn, SP)
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function hoverEnter(frame)
	local module = hooked[frame]
	if not module then return end
	Town.hoverOn[module] = frame
	if Town.hover[module] then return end
	local o = SP.opt
	if not (Town.inTown and o and o.townShowMouseover == true and SP:TownFades() and SP:TownCovers(module)) then return end
	Town.hover[module] = true
	hoverApply(module)
end

local function hoverLeave(frame)
	local module = hooked[frame]
	if not module or Town.hoverOn[module] ~= frame then return end
	Town.hoverOn[module] = nil
	if not Town.hover[module] then return end
	local gen = (Town.hoverGen[module] or 0) + 1
	Town.hoverGen[module] = gen
	C_Timer.After(HOVER_WAIT, function()
		-- the mouse went on to another frame of the same display meanwhile: it stays
		if Town.hoverGen[module] ~= gen or Town.hoverOn[module] or not Town.hover[module] then return end
		Town.hover[module] = nil
		hoverApply(module)
	end)
end

local hookTree
local function hookKids(module, depth, ...)
	for i = 1, select("#", ...) do hookTree((select(i, ...)), module, depth) end
end
local hookedEnter = setmetatable({}, { __mode = "k" })   -- [frame] = its OnEnter right after the hook
-- one frame: hooked only if it takes the mouse (only those get OnEnter). Never the game's own parts (WoW:
-- Forever): an AuraContainer and everything in it is left alone, as a script there is refused or turns
-- the game's Show into an error in a fight.
local function hookOne(frame, module)
	if frame.IsForbidden and frame:IsForbidden() then return false end
	if frame.GetObjectType and frame:GetObjectType() == "AuraContainer" then return false end
	local mouse = (frame.IsMouseEnabled and frame:IsMouseEnabled()) or (frame.IsMouseMotionEnabled and frame:IsMouseMotionEnabled())
	-- a SetScript since (a module building the frame again) drops the hooks: put them on again
	if mouse and frame.HookScript and (hooked[frame] == nil or frame:GetScript("OnEnter") ~= hookedEnter[frame]) then
		hooked[frame] = hooked[frame] or module
		frame:HookScript("OnEnter", hoverEnter)
		frame:HookScript("OnLeave", hoverLeave)
		hookedEnter[frame] = frame:GetScript("OnEnter")
	end
	return true
end
hookTree = function(frame, module, depth)
	if not frame or depth > 6 or type(frame) ~= "table" then return end
	local ok, goOn = pcall(hookOne, frame, module)
	if ok and goOn and frame.GetChildren then hookKids(module, depth + 1, frame:GetChildren()) end
end

local currentModule
local function addRoot(frame) hookTree(frame, currentModule, 0) end
local hoverRoots = {
	tb = function(add)
		add(SP.autoButton); add(_G.ShamanPowerAutoDropAll); add(_G.ShamanPowerEarthShieldBtn); add(_G.ShamanPowerCompactShieldBtn)
		if SP.totemButtons then for e = 1, 4 do add(SP.totemButtons[e]) end end   -- (their flyouts are their children)
		if SP.GridFadeFrames then SP:GridFadeFrames(add) end
		if SP.RowsFadeFrames then SP:RowsFadeFrames(add) end
	end,
	cd = function(add) add(SP.cooldownBar) end,   -- (its flyouts are its buttons' children)
	lb = function(add) add(SP.loadoutAnchor) end,
	ctl = function(add) add(_G.ShamanPowerControllerBar) end,
	es = function(add) add(SP.esTrackerFrame) end,
}

-- The walk is done when the rule starts holding with the switch on (or a setting changed), and again only
-- after the bars made or rebuilt frames (Town.hookGen, bumped by the layout functions hooked below): an
-- ordinary event (a target change, a totem) only decides show or fade.
Town.hookGen, Town.walkedGen = 1, 0
local function hoverHookAll()
	Town.walkedGen = Town.hookGen
	for _, module in ipairs(HOVER_ORDER) do
		if SP:TownCovers(module) then
			currentModule = module
			local ok, err = pcall(hoverRoots[module], addRoot)
			if not ok and geterrorhandler then geterrorhandler()(err) end
		end
	end
	currentModule = nil
end
local function hoverWanted()
	local o = SP.opt
	return Town.inTown and o and o.townShowMouseover == true and SP:TownFades()
end
local walkQueued
local function walkNow()
	walkQueued = nil
	if hoverWanted() and not InCombatLockdown() and Town.walkedGen ~= Town.hookGen then hoverHookAll() end
end
-- a bar made or rebuilt its frames: hook them a frame later (once, however many rebuilt meanwhile)
function SP:TownHoverFramesChanged()
	Town.hookGen = Town.hookGen + 1
	if not walkQueued and hoverWanted() then
		walkQueued = true
		C_Timer.After(0, walkNow)
	end
end
for _, name in ipairs({ "CreateTotemButtons", "UpdateTotemButtons", "RecreateTotemFlyouts", "RebuildTotemFlyout",
	"CreateCooldownBar", "UpdateCooldownBar", "CreateLoadoutBar", "UpdateLoadoutBar" }) do
	if type(SP[name]) == "function" then hooksecurefunc(SP, name, function() SP:TownHoverFramesChanged() end) end
end

-- the rule again (an event, a setting): the modules draw themselves when it changes
function SP:TownRefresh(force)
	local now = compute()
	local changed = now ~= Town.inTown
	local o = self.opt
	local wanted = now and o and o.townShowMouseover == true and self:TownFades()
	if not wanted or changed then wipe(Town.hover); wipe(Town.hoverOn) end   -- (3.0.9.26) a fresh start
	if changed or force then
		Town.inTown = now
		apply()
	end
	if wanted and not InCombatLockdown() and (changed or force or Town.walkedGen ~= Town.hookGen) then hoverHookAll() end
end

-- (3.0.9.26) a totem down (Show While One of My Totems Is Down) is read a frame later, once the
-- shadow totem model (WoW: Forever) has the change too, as the totem bar's own Auto-Hide does
local totemQueued
local function totemCheck()
	totemQueued = nil
	SP:TownRefresh()
end

local f = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
	"ZONE_CHANGED_NEW_AREA", "PLAYER_TARGET_CHANGED", "PLAYER_TOTEM_UPDATE" }) do
	f:RegisterEvent(ev)
end
if f.RegisterUnitEvent then pcall(f.RegisterUnitEvent, f, "UNIT_FACTION", "target") end
f:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(0.5, function() SP:TownRefresh() end) return end   -- (the options and the bars are up)
	if event == "PLAYER_TOTEM_UPDATE" then
		local o = SP.opt
		if o and o.hideInTown == true and o.townShowTotems == true and not totemQueued then
			totemQueued = true
			C_Timer.After(0, totemCheck)
		end
		return
	end
	SP:TownRefresh()
end)
