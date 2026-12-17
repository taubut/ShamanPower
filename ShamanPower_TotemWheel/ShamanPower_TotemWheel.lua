-- ShamanPower_TotemWheel.lua (the Totem Wheel module: Settings > Bars > Totem Wheel)
-- (3.0.9.24, #42, Diex1000 on Discord: "Hold a key to open a wheel, release over a slot to use it. Each wheel holds
-- whatever the player puts in it.") 4 wheels, each with any totems the player puts on it (any element, up to 12; the
-- same totem on as many wheels as they like), its own name (Wheel 1 to Wheel 4 until renamed), Turn On (on), Cast On
-- Release (on) and Set As Main Totem (off). Hold the wheel's key: the ring opens at the cursor. Move toward a totem and
-- let go; let go near the middle and nothing happens. Its own module since A139 (the owner, 12-17: "this should all be a
-- new MODULE please too. Call it Totem Wheel"), with the look picked by picture (ShamanPower_Config/WheelIcons.lua):
-- Background Opacity, Pointing At A Totem (Blue Edge / Gray Out The Others), The Middle's Circle (Circle / No Circle /
-- Nothing), In The Middle (Logo + Name / Logo Only / Name Only), Icon Size. The settings page: WH.BuildPage, below.
--  * In a fight: letting go casts and / or sets the main totem, as a flyout pick does. A wheel's totems, their ranks
--    and its switches are fixed in a fight (attributes on secure buttons, pushed out of combat; a change made in a
--    fight lands when it ends).
--  * Each wheel is a hidden secure button (ShamanPowerWheel1..4), its key routed by SetupKeybindings
--    (SHAMANPOWER_WHEEL1..4, KeybindButtons), registered for both edges. A wrapped OnClick: on the key's press it
--    saves where the cursor is (UIParent's GetMousePosition, a fraction of the screen) and casts nothing; on the
--    release it works out the direction moved (atan2 in degrees, as WoW's secure functions have it), picks that
--    slot and sets the button's action from what was pushed for it. The ring itself is an ordinary frame (PreClick
--    shows it, PostClick hides it), drawn from the same numbers, so what lights is what fires.
--  * Set As Main Totem: the slot's action is a macro that clicks a helper of ours (SPWheelSet<e>_<i>: writes the
--    totem button's spell, as the flyout's SPFS does), and the flyout's SPFM helper when it exists (Blizzard's totem
--    bar, for Call of the Elements); PostClick then lands it on the Lua side as a flyout pick does.
-- Fields only, no file locals past these few (ShamanPower.lua's own limit does not reach here).

local SP = ShamanPower
if not SP then return end

local WH = { COUNT = 4, MAX = 12, DEAD = 20, buttons = {}, slots = {} }
SP.Wheels = WH

-- the settings (profile): opt.totemWheels[w] = { on (nil = on), name, totems = { "e:i", ... }, cast (nil = on), main }
function WH.Cfg(w)
	SP:EnsureProfileTable("totemWheels")
	local t = SP.opt.totemWheels
	if type(t[w]) ~= "table" then t[w] = {} end
	if type(t[w].totems) ~= "table" then t[w].totems = {} end
	return t[w]
end
-- the look and the module's switch (profile): opt.totemWheel = { enabled (nil = on), opacity, point, circle, middle,
-- iconSize }; nil = the new player's picks (A139: See-Through, Gray Out The Others, Circle, Logo + Name, 40 px)
-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers, off to start: cdOn, cdStyle (Clock Sweep "radial", Vertical -
-- Grays Out "vertical", Vertical - Fills Back In "reverse", None "none"), cdDir (Sweep Direction; nil: as the Totem
-- Bar's), cdEdge (Clock Sweep Edge), cdText (Show Cooldown Time): the Totem Bar's own cooldown choices, the wheel's own
WH.LOOK = { opacity = 0.5, point = "gray", circle = "circle", middle = "logoname", iconSize = 40,
	cdOn = false, cdStyle = "radial", cdEdge = true, cdText = true }
function WH.Look(k)
	local o = SP.opt and SP.opt.totemWheel
	local v
	if type(o) == "table" then v = o[k] end   -- (a saved false stays false)
	if v == nil then return WH.LOOK[k] end
	return v
end
-- the cooldown look the core draws with (ShamanPower:TotemCooldownLook); nil while Show Totem Cooldown Timers is off
function WH.CdLook()
	if WH.Look("cdOn") ~= true then return nil end
	return { style = WH.Look("cdStyle"), direction = WH.Look("cdDir"), edge = WH.Look("cdEdge") ~= false,
		text = WH.Look("cdText") ~= false }
end
function WH.SetLook(k, v)
	SP:EnsureProfileTable("totemWheel")
	if v == WH.LOOK[k] then v = nil end
	SP.opt.totemWheel[k] = v
	WH.LookChanged()
end
-- the module's switch (the Totem Wheel page's, in the sidebar): off, no wheel opens
function WH.ModuleOn()
	local o = SP.opt and SP.opt.totemWheel
	return not (type(o) == "table" and o.enabled == false)
end
function WH.On(w)
	if not WH.ModuleOn() then return false end
	local t = SP.opt and SP.opt.totemWheels
	local c = t and t[w]
	return not (type(c) == "table" and c.on == false)
end
function WH.Name(w)
	local t = SP.opt and SP.opt.totemWheels
	local c = t and t[w]
	local n = type(c) == "table" and c.name or nil
	if type(n) == "string" and n ~= "" then return n end
	return "Wheel " .. w
end
function WH.CastOn(w) return WH.Cfg(w).cast ~= false end
function WH.MainOn(w) return WH.Cfg(w).main == true end

-- every totem the player can put in a wheel: { e, i, id, name, icon }, by element then the totem list's order
function WH.AllTotems()
	local out = {}
	for e = 1, 4 do
		local list = SP.Totems and SP.Totems[e]
		if list then
			local idx = {}
			for i in pairs(list) do if type(i) == "number" and i > 0 then idx[#idx + 1] = i end end
			table.sort(idx)
			for _, i in ipairs(idx) do
				local id = SP:GetTotemSpell(e, i)
				local name = id and GetSpellInfo(id)
				if name then
					local icon = SP.GetTotemIcon and SP:GetTotemIcon(e, i) or (select(3, GetSpellInfo(id)))
					out[#out + 1] = { e = e, i = i, id = id, name = name, icon = icon, key = e .. ":" .. i }
				end
			end
		end
	end
	return out
end
-- a wheel's slots: its totems the player knows, in the order picked
function WH.Slots(w)
	local list = {}
	for _, key in ipairs(WH.Cfg(w).totems) do
		local e, i = string.match(tostring(key), "^(%d):(%d+)$")
		e, i = tonumber(e), tonumber(i)
		if e and i and SP:KnowsTotem(e, i) and #list < WH.MAX then
			local id = SP:GetTotemSpell(e, i)
			local name = id and GetSpellInfo(id)
			if name then
				local cast = (SPCompat.TotemCastSpell and SPCompat.TotemCastSpell(id, name)) or name
				list[#list + 1] = { e = e, i = i, id = id, name = name, cast = cast,
					icon = (SP.GetTotemIcon and SP:GetTotemIcon(e, i)) or (select(3, GetSpellInfo(id))) }
			end
		end
	end
	return list
end
function WH.HasTotem(w, key)
	for _, k in ipairs(WH.Cfg(w).totems) do if k == key then return true end end
	return false
end
-- add (on) or take out a totem: the settings page's click
function WH.SetTotem(w, key, on)
	local list = WH.Cfg(w).totems
	for k = #list, 1, -1 do if list[k] == key then table.remove(list, k) end end
	if on and #list < WH.MAX then list[#list + 1] = key end
	WH.Changed()
end
-- (A139) a totem onto wheel w at place `at` (nil: the end): a drag up from All Your Totems, or along / onto a wheel
-- (from: the wheel it came off, for a move). A wheel holds a totem once; full (WH.MAX): not added. Returns true if done.
function WH.PlaceTotem(w, key, at, from)
	if from and from ~= w then
		local src = WH.Cfg(from).totems
		for k = #src, 1, -1 do if src[k] == key then table.remove(src, k) end end
	end
	local list = WH.Cfg(w).totems
	local was
	for k = #list, 1, -1 do if list[k] == key then was = k; table.remove(list, k) end end
	if not was and #list >= WH.MAX then
		if from and from ~= w then table.insert(WH.Cfg(from).totems, key) end   -- (full: it stays where it was)
		WH.Changed()
		return false
	end
	at = math.max(1, math.min(tonumber(at) or (#list + 1), #list + 1))
	table.insert(list, at, key)
	WH.Changed()
	return true
end
-- every totem off wheel w (its Take Every Totem Off)
function WH.ClearWheel(w)
	WH.Cfg(w).totems = {}
	WH.Changed()
end
-- how many wheels a totem is on (All Your Totems' green line)
function WH.OnWheels(key)
	local n = 0
	for w = 1, WH.COUNT do
		if WH.HasTotem(w, key) then n = n + 1 end
	end
	return n
end

-- ---------------------------------------------------------------------------
-- The secure side
-- ---------------------------------------------------------------------------
-- key press: where the cursor is, and nothing to cast. Release: the slot in the direction moved, its action.
WH.PRE = [[
	if down then
		local ui = self:GetFrameRef("ui")
		local x, y
		if ui then x, y = ui:GetMousePosition() end
		self:SetAttribute("sp-ox", x)
		self:SetAttribute("sp-oy", y)
		self:SetAttribute("sp-picked", nil)
		self:SetAttribute("type", nil)
		self:SetAttribute("spell", nil)
		self:SetAttribute("macrotext", nil)
		return
	end
	self:SetAttribute("type", nil)
	self:SetAttribute("spell", nil)
	self:SetAttribute("macrotext", nil)
	self:SetAttribute("sp-picked", nil)
	local n = self:GetAttribute("sp-n") or 0
	local ox, oy = self:GetAttribute("sp-ox"), self:GetAttribute("sp-oy")
	local ui = self:GetFrameRef("ui")
	local x, y
	if ui then x, y = ui:GetMousePosition() end
	if n == 0 or not (ox and oy and x and y) then return end
	local dx = (x - ox) * (self:GetAttribute("sp-w") or 1)
	local dy = (y - oy) * (self:GetAttribute("sp-h") or 1)
	local dead = self:GetAttribute("sp-dead") or 20
	if dx * dx + dy * dy < dead * dead then return end
	local a = (90 - atan2(dy, dx)) % 360
	local step = 360 / n
	local k = floor((a + step / 2) / step) % n + 1
	self:SetAttribute("sp-picked", k)
	local t = self:GetAttribute("sp-type" .. k)
	if t == "spell" then
		self:SetAttribute("spell", self:GetAttribute("sp-spell" .. k))
		self:SetAttribute("type", "spell")
	elseif t == "macro" then
		self:SetAttribute("macrotext", self:GetAttribute("sp-macro" .. k))
		self:SetAttribute("type", "macro")
	end
]]
WH.POST = [[
	if not down then self:SetAttribute("type", nil) end
]]

function WH.Header()
	if WH.header then return WH.header end
	WH.header = CreateFrame("Frame", "ShamanPowerWheelHeader", UIParent, "SecureHandlerBaseTemplate")
	return WH.header
end
-- a wheel's button (out of combat, once)
function WH.Button(w)
	local b = WH.buttons[w]
	if b or InCombatLockdown() then return b end
	b = CreateFrame("Button", "ShamanPowerWheel" .. w, UIParent, "SecureActionButtonTemplate")
	b:SetSize(1, 1)
	b:SetPoint("CENTER")
	b:Hide()
	b:RegisterForClicks("AnyDown", "AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b.spWheel = w
	-- self:GetFrameRef("ui") in the snippet: the game's own call turns UIParent into a handle for it
	local setRef = rawget(_G, "SecureHandlerSetFrameRef")
	if setRef then setRef(b, "ui", UIParent) end
	WH.Header():WrapScript(b, "OnClick", WH.PRE, WH.POST)
	b:SetScript("PreClick", function(self, _, down) if down then WH.Open(self.spWheel) end end)
	b:SetScript("PostClick", function(self, _, down)
		if down then return end
		WH.Close()
		local k = self:GetAttribute("sp-picked")
		local slot = k and WH.slots[self.spWheel] and WH.slots[self.spWheel][k]
		if slot and WH.MainOn(self.spWheel) then WH.Land(slot.e, slot.i) end
	end)
	WH.buttons[w] = b
	return b
end
-- Set As Main Totem's helper: writes the totem bar button's spell (the "attribute" action), as the flyout's SPFS
function WH.SetHelper(e, i, cast)
	local name = "SPWheelSet" .. e .. "_" .. i
	local totemBtn = _G["ShamanPowerAutoTotem" .. e]
	if not totemBtn or InCombatLockdown() then return _G[name] and name or nil end
	local h = _G[name] or CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	h:SetSize(1, 1)
	h:SetPoint("CENTER")
	h:Hide()
	h:RegisterForClicks("AnyUp", "AnyDown")
	h:SetAttribute("useOnKeyDown", false)
	h:SetAttribute("type", "attribute")
	h:SetAttribute("attribute-frame", totemBtn)
	h:SetAttribute("attribute-name", "spell1")
	h:SetAttribute("attribute-value", cast)
	return name
end
-- each slot's action onto its wheel's button (out of combat)
function WH.Push()
	if InCombatLockdown() then WH.pending = true return end
	WH.pending = nil
	for w = 1, WH.COUNT do
		local list = WH.On(w) and WH.Slots(w) or {}
		WH.slots[w] = list
		local b = WH.Button(w)
		if b then
			b:SetAttribute("sp-n", #list)
			b:SetAttribute("sp-w", UIParent:GetWidth())
			b:SetAttribute("sp-h", UIParent:GetHeight())
			b:SetAttribute("sp-dead", WH.DEAD)
			local cast, main = WH.CastOn(w), WH.MainOn(w)
			for k = 1, WH.MAX do
				local s = list[k]
				local t, spell, macro
				if s and main then
					local lines = {}
					local set = WH.SetHelper(s.e, s.i, s.cast)
					if set then lines[#lines + 1] = "/click " .. set end
					if _G["SPFM" .. s.e .. "_" .. s.i] then lines[#lines + 1] = "/click SPFM" .. s.e .. "_" .. s.i end
					if cast then lines[#lines + 1] = "/cast " .. s.cast end
					if #lines > 0 then t, macro = "macro", table.concat(lines, "\n") end
				elseif s and cast then
					t, spell = "spell", s.cast
				end
				b:SetAttribute("sp-type" .. k, t)
				b:SetAttribute("sp-spell" .. k, spell)
				b:SetAttribute("sp-macro" .. k, macro)
			end
		end
	end
end
-- Set As Main Totem on the Lua side, as a flyout pick (ShamanPower.lua, the flyout buttons' PostClick)
function WH.Land(e, i)
	if InCombatLockdown() then
		local totemBtn = SP.totemButtons and SP.totemButtons[e]
		local icons = SP.TotemIcons and SP.TotemIcons[e]
		if totemBtn and totemBtn.icon and icons and icons[i] then
			totemBtn.icon:SetTexture(icons[i])
			if SP.ShowEmptySlotArt then SP:ShowEmptySlotArt(e, false) end
		end
		SP.pendingAssignments = SP.pendingAssignments or {}
		SP.pendingAssignments[e] = i
		if SP.MarkAssignedInFlyout then SP:MarkAssignedInFlyout(e) end
		if SP.UpdateActiveTotemOverlays then SP:UpdateActiveTotemOverlays() end
		return
	end
	ShamanPower_Assignments[SP.player] = ShamanPower_Assignments[SP.player] or {}
	ShamanPower_Assignments[SP.player][e] = i
	SP:UpdateMiniTotemBar()
	SP:UpdateDropAllButton()
	SP:UpdateSPMacros()
	SP:SendMessage("ASSIGN " .. SP.player .. " " .. e .. " " .. i)
	if SP.UpdateFlyoutVisibility then SP:UpdateFlyoutVisibility(e) end
end

-- ---------------------------------------------------------------------------
-- The ring (an ordinary frame: shown and hidden in fights too)
-- ---------------------------------------------------------------------------
WH.BLUE = { 0.247, 0.663, 0.961 }
WH.ICON, WH.GAP = 40, 18
function WH.Ring()
	if WH.ring then return WH.ring end
	local f = CreateFrame("Frame", "ShamanPowerWheelRing", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetSize(10, 10)
	f:Hide()
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints(f)
	f.bg:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.bg:SetVertexColor(0.06, 0.09, 0.15, 0.92)
	f.mid = CreateFrame("Frame", nil, f)
	f.mid:SetSize(110, 110)
	f.mid:SetPoint("CENTER")
	f.midRing = f.mid:CreateTexture(nil, "BORDER")
	f.midRing:SetAllPoints(f.mid)
	f.midRing:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.midRing:SetVertexColor(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1)
	f.midFill = f.mid:CreateTexture(nil, "ARTWORK")
	f.midFill:SetPoint("TOPLEFT", 3, -3)
	f.midFill:SetPoint("BOTTOMRIGHT", -3, 3)
	f.midFill:SetTexture("Interface\\Common\\CommonMaskCircle")
	f.midFill:SetVertexColor(0.06, 0.09, 0.15, 1)
	-- (A139) the ShamanPower logo, the brand kit's own (as the settings window's), still
	if SP.CreateTotemBuild then
		f.logo = SP:CreateTotemBuild(f.mid)
		f.logo:SetGraphicHeight(40)
		f.logo:SetFrameLevel(f.mid:GetFrameLevel() + 3)
	end
	f.name = f.mid:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(f.name, "labels", 14, "")
	f.name:SetWidth(100)
	f.name:SetWordWrap(true)
	f.line = f:CreateLine(nil, "ARTWORK")
	f.line:SetThickness(3)
	f.line:SetColorTexture(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1)
	f.icons = {}
	f:SetScript("OnUpdate", function(self) WH.Track(self) end)
	WH.ring = f
	return f
end
function WH.Open(w)
	local list = WH.slots[w]
	if not (list and #list > 0) then return end
	if WH.demoOn then return end   -- (the settings window's live preview has the ring: the key still casts)
	local f = WH.Ring()
	local scale = UIParent:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	f.ox, f.oy = cx / scale, cy / scale
	f.openedAt = GetTime()
	WH.Layout(f, w, list)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", f.ox, f.oy)
	f:Show()
	WH.CooldownsFresh(f)
	WH.Cooldowns(f)   -- (Show Totem Cooldown Timers: drawn on the first frame)
end
-- the ring for wheel w's slots (list): its size, the totems round it, the look (the live preview draws it too)
function WH.Layout(f, w, list)
	f.w, f.list, f.picked = w, list, nil
	WH.ICON = math.max(24, math.min(64, tonumber(WH.Look("iconSize")) or 40))   -- (A139: Icon Size)
	local n = #list
	local r = math.max(90, (n * (WH.ICON + WH.GAP)) / (2 * math.pi))
	local size = 2 * (r + WH.ICON / 2 + 16)
	f:SetSize(size, size)
	local step = 360 / n
	for k = 1, math.max(n, #f.icons) do
		local b = f.icons[k]
		if k <= n then
			if not b then
				b = CreateFrame("Frame", nil, f)
				b:SetSize(WH.ICON, WH.ICON)
				b.edge = b:CreateTexture(nil, "BACKGROUND")
				b.edge:SetPoint("TOPLEFT", -2, 2)
				b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
				b.tex = b:CreateTexture(nil, "ARTWORK")
				b.tex:SetAllPoints(b)
				b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				WH.MakeCooldown(b)
				f.icons[k] = b
			end
			local theta = math.rad(90 - (k - 1) * step)
			b:ClearAllPoints()
			b:SetPoint("CENTER", f, "CENTER", r * math.cos(theta), r * math.sin(theta))
			b.tex:SetTexture(list[k].icon)
			b:Show()
		elseif b then
			b:Hide()
		end
	end
	WH.ApplyLook(f)
	f.line:Hide()
	WH.Paint(f, nil)
end
-- (A139) the look the page's pictures pick: the background's strength, the middle's circle (Circle: the blue ring and
-- its fill; No Circle: the logo and name on their own; Nothing: an empty middle), what is in the middle (Logo + Name,
-- Logo Only, Name Only)
function WH.ApplyLook(f)
	local op = tonumber(WH.Look("opacity")) or 0.5
	f.bg:SetVertexColor(0.06, 0.09, 0.15, op)
	f.bg:SetShown(op > 0)
	local circle, middle = WH.Look("circle"), WH.Look("middle")
	f.midRing:SetShown(circle == "circle")
	f.midFill:SetShown(circle == "circle")
	local logo = circle ~= "nothing" and (middle == "logoname" or middle == "logo")
	local named = circle ~= "nothing" and (middle == "logoname" or middle == "name")
	f.named = named
	if f.logo then
		f.logo:ClearAllPoints()
		f.logo:SetPoint("CENTER", f.mid, "CENTER", 0, named and 10 or 0)
		f.logo:SetShown(logo and true or false)
	end
	f.name:ClearAllPoints()
	if logo and f.logo then
		f.name:SetPoint("TOP", f.logo, "BOTTOM", 0, -5)
		SP:SetSPFont(f.name, "labels", 12, "")
	else
		f.name:SetPoint("CENTER", f.mid, "CENTER", 0, 0)
		SP:SetSPFont(f.name, "labels", 14, "")
	end
	f.name:SetShown(named and true or false)
end
function WH.Close()
	if WH.ring then WH.ring:Hide() end
end
-- the slot the cursor points at, as the secure side works it out (nil: in the middle)
function WH.PickAt(ox, oy, x, y, n)
	if n == 0 then return nil end
	local dx, dy = x - ox, y - oy
	if dx * dx + dy * dy < WH.DEAD * WH.DEAD then return nil end
	local a = (90 - math.deg(math.atan2(dy, dx))) % 360
	local step = 360 / n
	return math.floor((a + step / 2) / step) % n + 1
end
function WH.Paint(f, k)
	-- (A139) Gray Out The Others: while one is pointed at, every other totem gray and faded back
	local gray = k and WH.Look("point") == "gray"
	for i, b in ipairs(f.icons) do
		if i == k then b.edge:SetColorTexture(WH.BLUE[1], WH.BLUE[2], WH.BLUE[3], 1); b:SetSize(WH.ICON + 8, WH.ICON + 8)
		else b.edge:SetColorTexture(0, 0, 0, 1); b:SetSize(WH.ICON, WH.ICON) end
		local dim = gray and i ~= k
		b.tex:SetDesaturated(dim and true or false)
		if dim then b.tex:SetVertexColor(0.7, 0.7, 0.7) else b.tex:SetVertexColor(1, 1, 1) end
		b:SetAlpha(dim and 0.6 or 1)
	end
	if k and f.list[k] then
		f.name:SetText(f.list[k].name)
		f.line:SetStartPoint("CENTER", f.mid)
		f.line:SetEndPoint("CENTER", f.icons[k])
		f.line:Show()
	else
		f.name:SetText(WH.Name(f.w))
		f.line:Hide()
	end
end
function WH.Track(f)
	-- a key let go where the game never told us (a loading screen, the window losing focus): put away
	if GetTime() - (f.openedAt or 0) > 30 then f:Hide() return end
	local scale = UIParent:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local k = WH.PickAt(f.ox, f.oy, x / scale, y / scale, #f.list)
	if k ~= f.picked then
		f.picked = k
		WH.Paint(f, k)
	end
	-- Show Totem Cooldown Timers: ten times a second, as the totem bar's cooldown pass
	local now = GetTime()
	if now >= (f.cdAt or 0) then
		f.cdAt = now + 0.1
		WH.Cooldowns(f)
	end
end

-- ---------------------------------------------------------------------------
-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers: each totem's cooldown on the ring, drawn by the core the
-- way the flyouts' are (ShamanPower:PaintTotemCooldownLook): on WoW: Forever the game's own cooldown widget, so it
-- works in fights; the wheel's own style, direction, edge and time (WH.CdLook)
-- ---------------------------------------------------------------------------
-- an icon's cooldown pieces, as a flyout button's: the Cooldown widget (its child: the engine's end signal finds the
-- icon by it), the time's text above it, .icon for the core's sweeps
function WH.MakeCooldown(b)
	b.icon = b.tex
	-- square, as the ring's icons are: the Totem Bar's Icon Shape stays off the sweeps drawn on them
	if SP.SetIconShapeOwn then SP:SetIconShapeOwn(b.tex, "default") end
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(b.tex)
	cd:SetDrawSwipe(true)
	cd:SetSwipeColor(0, 0, 0, 0.8)
	if cd.SetDrawBling then cd:SetDrawBling(false) end
	cd:SetHideCountdownNumbers(true)
	b.cooldown = cd
	local hold = CreateFrame("Frame", nil, b)
	hold:SetAllPoints(b)
	hold:SetFrameLevel(cd:GetFrameLevel() + 1)
	if SP.KeepAboveCooldown then SP:KeepAboveCooldown(b, hold, 2) end
	local t = hold:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	if SP.AdoptSPFont then SP:AdoptSPFont(t, "timers") end
	if SP.SizeTotemCooldownText then SP:SizeTotemCooldownText(t) end
	t:SetPoint("CENTER", b, "CENTER", 0, 0)
	local c = SP.opt and SP.opt.totemCooldownTextColor
	t:SetTextColor(c and c.r or 1, c and c.g or 1, c and c.b or 1)
	t:SetShadowOffset(1, -1)
	t:Hide()
	b.cooldownText = t
end
-- an icon's cooldown taken off
function WH.ClearCooldown(b)
	if not b.spCd then return end
	b.spCd = nil
	if SP.ClearTotemCooldownVisual then SP:ClearTotemCooldownVisual(b) end
	b.cooldownText:Hide()
end
-- the ring opening (fresh): the game's widgets styled for the wheel's Show Cooldown Time, every icon asked afresh
function WH.CooldownsFresh(f)
	local look = WH.CdLook()
	for _, b in ipairs(f.icons) do
		b._engineCDKey = nil
		if look and SP.StyleEngineCooldown then SP:StyleEngineCooldown(b.cooldown, look) end
	end
	f.cdAt = nil
end
function WH.Cooldowns(f)
	local look = WH.CdLook()
	local list = f.list or {}
	for k, b in ipairs(f.icons) do
		local s = list[k]
		if look and s and s.id and b:IsShown() and SP.PaintTotemCooldownLook then
			SP:PaintTotemCooldownLook(b, s.id, look)
			b.spCd = true
		else
			WH.ClearCooldown(b)
		end
	end
end
-- a totem's own cooldown in seconds (nil: none; the global cooldown is not one)
function WH.BaseCooldown(id)
	if not (id and GetSpellBaseCooldown) then return nil end
	local ok, sec = pcall(function()
		local ms = GetSpellBaseCooldown(id)
		if type(ms) == "number" and ms > 1500 then return ms / 1000 end
	end)
	if ok then return sec end
	return nil
end
-- the live preview: with Show Totem Cooldown Timers on, the wheel's totem with the shortest real cooldown (Earthbind,
-- Grounding ...) shows it running over and over, its own length, as the player's choices draw it. A wheel with no
-- totem that has a cooldown: none (a totem with none never shows one; the page's pictures show the styles)
function WH.DemoCooldowns(f)
	for _, b in ipairs(f.icons) do WH.ClearCooldown(b) end
	local look = WH.CdLook()
	local b, len
	for k, s in ipairs(f.list or {}) do
		local cd = WH.BaseCooldown(s.id)
		if cd and f.icons[k] and (not len or cd < len) then b, len = f.icons[k], cd end
	end
	if not (look and b and SP.PaintTotemCooldownLook) then f:SetScript("OnUpdate", nil) return end
	f.demoCdStart, f.demoIcon = GetTime(), b
	local function paint(self)
		local now = GetTime()
		if now - self.demoCdStart >= len then self.demoCdStart = now end
		SP:PaintTotemCooldownLook(b, nil, look, self.demoCdStart, len)
		b.spCd = true
	end
	local tick = 0
	f:SetScript("OnUpdate", function(self, el)
		tick = tick + (el or 0)
		if tick < 0.05 then return end
		tick = 0
		paint(self)
	end)
	paint(f)
end

-- ---------------------------------------------------------------------------
-- Keys and changes
-- ---------------------------------------------------------------------------
for w = 1, WH.COUNT do
	SP.KeybindButtons["SHAMANPOWER_WHEEL" .. w] = "ShamanPowerWheel" .. w
end
function WH.Changed()
	WH.Push()
	if SP.SetupKeybindings then SP:SetupKeybindings() end
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:RegisterEvent("SPELLS_CHANGED")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:RegisterEvent("UI_SCALE_CHANGED")
	f:RegisterEvent("DISPLAY_SIZE_CHANGED")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then WH.Close() end
		if event == "PLAYER_REGEN_ENABLED" and not WH.pending then return end
		if InCombatLockdown() then WH.pending = true return end
		WH.Push()
	end)
end
-- the flyouts made again (their SPFM helpers): the slots' macros again
if hooksecurefunc and SP.SetupTotemFlyouts then hooksecurefunc(SP, "SetupTotemFlyouts", function() WH.Push() end) end

-- ---------------------------------------------------------------------------
-- (A139) The look changed, the module's switch, Reset Page Settings
-- ---------------------------------------------------------------------------
-- a look change: the ring if it's open, the live preview, the page
function WH.LookChanged()
	local f = WH.ring
	if f and f:IsShown() and f.list and not WH.demoOn then
		WH.ApplyLook(f); WH.Paint(f, f.picked)
		WH.CooldownsFresh(f); WH.Cooldowns(f)   -- (Show Totem Cooldown Timers' choices)
	end
	if WH.demoOn then SP:TotemWheelDemo(true) end
	local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
	if reg then reg:NotifyChange("ShamanPower") end
end
function SP:TotemWheelModuleOn() return WH.ModuleOn() end
function SP:SetTotemWheelModuleOn(v)
	SP:EnsureProfileTable("totemWheel")
	if v then SP.opt.totemWheel.enabled = nil else SP.opt.totemWheel.enabled = false end
	if not v then WH.Close() end
	WH.Changed()
end
-- Reset Page Settings: the look, and each wheel's name and switches. The totems on the wheels and their keys stay
-- (the keys are WoW's own bindings), and so does the module's switch (the sidebar's).
function SP:TotemWheelResetPage()
	if InCombatLockdown() then return end
	SP:EnsureProfileTable("totemWheel")
	local t = SP.opt.totemWheel
	local keepOn = t.enabled
	for k in pairs(t) do t[k] = nil end
	t.enabled = keepOn
	for w = 1, WH.COUNT do
		local c = WH.Cfg(w)
		c.name, c.on, c.cast, c.main = nil, nil, nil, nil
	end
	WH.Changed()
	WH.LookChanged()
end

-- ---------------------------------------------------------------------------
-- (A139) The live preview: the first wheel you've put totems on (none yet: your first six totems), as your look picks
-- draw it, pointing at its second totem; the ring itself, borrowed into the settings window's pane
-- ---------------------------------------------------------------------------
function SP:TotemWheelDemo(on)
	local f = WH.Ring()
	if not on then
		WH.demoOn = nil
		for _, b in ipairs(f.icons) do WH.ClearCooldown(b) end   -- (the preview's cooldown: never on the real ring)
		f:SetScript("OnUpdate", function(self) WH.Track(self) end)
		f:Hide()
		return
	end
	WH.demoOn = true
	local w, list = 1, nil
	for i = 1, WH.COUNT do
		local s = WH.Slots(i)
		if #s > 0 then w, list = i, s break end
	end
	if not list then
		list = {}
		for _, t in ipairs(WH.AllTotems()) do
			if #list < 6 then list[#list + 1] = { e = t.e, i = t.i, id = t.id, name = t.name, icon = t.icon } end
		end
	end
	if #list == 0 then f:Hide() return end
	f:SetScript("OnUpdate", nil)
	WH.Layout(f, w, list)
	f.picked = math.min(2, #list)
	WH.Paint(f, f.picked)
	f:Show()
	WH.DemoCooldowns(f)   -- (Show Totem Cooldown Timers on: the totem pointed at, cooling down over and over)
end
if SP.RegisterPreview then
	SP:RegisterPreview("totemwheel", { frame = function() return WH.Ring() end, demo = "SP:TotemWheelDemo", pad = 24,
		pane = { maxScale = 1.6 } })
end

-- ---------------------------------------------------------------------------
-- (A139) Settings > Bars > Totem Wheel (fluffy.totemwheel_page). Your Wheels, All Your Totems and the look's pictures
-- are drawn by ShamanPower_Config/WheelIcons.lua (SP.OptionCustomRow, below); each wheel's key by the key box
-- (Widgets.lua KEYBOXES). The descriptions' text is what the settings search finds.
-- ---------------------------------------------------------------------------
if SP.options and SP.options.args and SP.options.args.fluffy and SP.options.args.fluffy.args then
	local a = {
		intro = { type = "description", width = "full", fontSize = "medium",
			name = "Hold a wheel's key: its totems open in a ring at your cursor. Move toward one and let go. Let go in the"
				.. " middle and nothing happens. Works in fights." },
		wheelRows = { type = "description", width = "full", name = " ",
			desc = "Your Wheels: Wheel 1, Wheel 2, Wheel 3, Wheel 4. Drag a totem along its wheel, onto another wheel, or"
				.. " down to take it off. Click a wheel's name: Rename, Turn On, Cast On Release, Set As Main Totem, Take Every"
				.. " Totem Off." },
		wheelPool = { type = "description", width = "full", name = " ",
			desc = "All Your Totems: drag a totem up onto a wheel; the same totem on as many wheels as you like. Put It On." },
		wheelLook = { type = "description", width = "full", name = " ",
			desc = "Look: Background (Solid, See-Through, None), Pointing At A Totem (Blue Edge, Gray Out The Others), The"
				.. " Middle's Circle (Circle, No Circle, Nothing), In The Middle (Logo + Name, Logo Only, Name Only)." },
		opacity = { type = "range", name = "Background Opacity", min = 0, max = 1, step = 0.05, isPercent = true,
			desc = "How dark the wheel's background is. The Background pictures above set it too.",
			get = function() return tonumber(WH.Look("opacity")) or 0.5 end,
			set = function(_, v) WH.SetLook("opacity", v) end },
		iconSize = { type = "range", name = "Icon Size", min = 24, max = 64, step = 1,
			desc = "How big the totems on the wheel are.",
			get = function() return tonumber(WH.Look("iconSize")) or 40 end,
			set = function(_, v) WH.SetLook("iconSize", v) end },
		-- (3.0.9.24, the owner 12-17) Show Totem Cooldown Timers: the Totem Bar's cooldown choices, the wheel's own
		cdOn = { type = "toggle", width = "full", name = "Show Totem Cooldown Timers",
			desc = "Show each totem's cooldown on the wheel, so you can see what isn't ready yet.",
			get = function() return WH.Look("cdOn") == true end,
			set = function(_, v)
				WH.SetLook("cdOn", v and true or false)
				if v and WH.Look("cdText") ~= false and SP.EnableCountdownNumbers then SP:EnableCountdownNumbers() end
			end },
		cdLook = { type = "description", width = "full", name = " ",
			desc = "Cooldown Style: Clock Sweep, Vertical - Grays Out, Vertical - Fills Back In, None." },
		cdDir = { type = "select", name = "Sweep Direction",
			desc = "Where the gray (Grays Out) or color (Fills Back In) starts: From The Top or From The Bottom.",
			values = { top = "From The Top", bottom = "From The Bottom" }, sorting = { "top", "bottom" },
			hidden = function() local s = WH.Look("cdStyle") return s ~= "vertical" and s ~= "reverse" end,
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdDir") or (WH.Look("cdStyle") == "reverse" and "bottom" or "top") end,
			set = function(_, v) WH.SetLook("cdDir", v) end },
		cdEdge = { type = "toggle", width = "full", name = "Clock Sweep Edge",
			desc = "The bright line that travels around the icon with the Clock Sweep. Off for a plain dark sweep.",
			hidden = function() return WH.Look("cdStyle") ~= "radial" end,
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdEdge") ~= false end,
			set = function(_, v) WH.SetLook("cdEdge", v and true or false) end },
		cdText = { type = "toggle", width = "full", name = "Show Cooldown Time",
			desc = "Show the time left as a number on the totem. Off for just the sweep.",
			disabled = function() return WH.Look("cdOn") ~= true end,
			get = function() return WH.Look("cdText") ~= false end,
			set = function(_, v)
				WH.SetLook("cdText", v and true or false)
				if v and SP.EnableCountdownNumbers then SP:EnableCountdownNumbers() end
			end },
		cdNote = { type = "description", width = "full",
			name = "|cffffa040Turn on WoW's \"Show Numbers for Cooldowns\" setting to see the time left.|r",
			hidden = function()
				return not (WH.Look("cdOn") == true and WH.Look("cdText") ~= false and SP.EngineCooldownsOn
					and SP:EngineCooldownsOn() and SP.CountdownNumbersEnabled and not SP:CountdownNumbersEnabled())
			end },
	}
	for w = 1, WH.COUNT do
		a["key" .. w] = { type = "description", width = "full", fontSize = "medium",
			name = function()
				local k = GetBindingKey("SHAMANPOWER_WHEEL" .. w)
				return WH.Name(w) .. (k and ("  |cffFFD100" .. k .. "|r") or "")
			end }
	end
	local group = { type = "group", name = "Totem Wheel", order = 12.6, args = a }
	SP.options.args.fluffy.args.totemwheel_page = group
	SP.OptionCustomRow = SP.OptionCustomRow or {}
	SP.OptionCustomRow[a.wheelRows] = "wheelRows"
	SP.OptionCustomRow[a.wheelPool] = "wheelPool"
	SP.OptionCustomRow[a.wheelLook] = "wheelLook"
	SP.OptionCustomRow[a.cdLook] = "wheelCdLook"
	for w = 1, WH.COUNT do SP.OptionCustomRow[a["key" .. w]] = "keybox_wheel" .. w end
	if SP.OrderSettingsBands then
		SP.OrderSettingsBands(group, {
			{ header = "wheels_header", name = "Your Wheels", keys = { "wheelRows" } },
			{ header = "pool_header", name = "All Your Totems", keys = { "wheelPool" } },
			{ header = "look_header", name = "Look", keys = { "wheelLook", "opacity", "iconSize" } },
			{ header = "cd_header", name = "Show Totem Cooldown Timers",
				keys = { "cdOn", "cdLook", "cdDir", "cdEdge", "cdText", "cdNote" } },
			{ header = "keys_header", name = "Keys", keys = { "key1", "key2", "key3", "key4" } },
			{ keys = { "intro" } },
		})
	end
end
