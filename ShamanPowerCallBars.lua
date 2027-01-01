-- ShamanPowerCallBars.lua
-- (3.0.9.22, mockup A122) Call Bars, WoW: Forever. Turtle on Discord 11-29: "is it possible to create multiple totem
-- bars? so 1 for call of the elements, 1 for call of the ancestors and 1 for call of the spirits?" The owner, 12-04:
-- "Allow the user to show all 3 calls bars at once ... so they can easily set those 3 calls bars and then toggle to
-- show them all at once", "allow for free placement. let the user move them all around if they want. and if they
-- havent learned a call yet dont have a grayed out one", "we shouldnt force all 3, let them pick, 1 2 or 3".
--
-- Totem Bar > Style > Call Bars: (the owner, 12-05) Show Call of Elements Bar (on to start), Show Call of Ancestors Bar
-- and Show Call of Spirits Bar (off to start). Every Call turned on and learned gets a bar; a Call not learned yet has
-- none. With Elements alone nothing changes. The totem bar is the first of them (Elements, then Ancestors, then
-- Spirits): it goes on that Call as a pick on Drop All's Call flyout does, and that flyout is put away meanwhile
-- (each Call has its own bar). Each other Call gets a bar of its own: its four totems as set on Totem
-- Bar > Bar, a separator and its Drop All, in the totem bar's look (layout, totem order, spacing, icon shape, borders,
-- its panel), with a box of its own in Unlock UI. Until it is moved, a bar sits next to the totem bar and follows it:
-- under it (above it when the bar is low on the screen), or beside it when the bar is vertical.
--
-- A click on a totem casts that totem, a right-click Totemic Recall (the totem bar's own right-click). Drop All drops
-- its Call ((3.0.9.26, A158-A160) or, with Drop All Casts Call of the Elements off, its totems one per click), a
-- right-click Totemic Recall; the Call's own key (Key Bindings) shows on it. Each bar shows the time of its
-- own totems only (duration bar, time left and pulse), and the totem bar leaves a totem that is another bar's to that
-- bar (SP:CallBarsTakesTotem, asked by ShamanPower.lua's duration bars, dropped-totem overlays and pulse). (The owner,
-- 12-05) each totem button opens its flyout as the totem bar's do (see Flyouts below).
--
-- The bars are children of the totem bar's frame: they show, hide, fade and scale with it. Their buttons are secure, so
-- they are made, set and moved out of a fight (a change in one waits for its end); the times are drawn in fights too.
-- Normal and TotemTimers Style (also as the second bar beside Dropped Totems) only: the other styles stay one bar.
local SP = ShamanPower
if not (SP and SPCompat and SPCompat.FOREVER) then return end

local SUMMON = { 66842, 66843, 66844 }   -- the Calls (ShamanPowerTotemSets.lua)
local NAMES = { "Call of the Elements", "Call of the Ancestors", "Call of the Spirits" }
local BINDINGS = { "SHAMANPOWER_CALL_ELEMENTS", "SHAMANPOWER_CALL_ANCESTORS", "SHAMANPOWER_CALL_SPIRITS" }
local RECALL = 36936                     -- Totemic Recall
local STYLES = { normal = true, totemtimers = true }
local BTN, PAD, SEP = 26, 4, 12          -- the totem bar's button, padding and separator room (UpdateMiniTotemBar)
local GAP = 20                           -- between two bars on their starting spots: clear of the Unlock boxes and their Reset tabs
local TEXTS = { "insideTextTop", "insideTextBottom", "aboveBarText", "belowBarText", "iconText" }
local ANCHORS = { "CENTER", "TOP", "BOTTOM", "LEFT", "RIGHT", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
local isSecret = issecretvalue or function() return false end
local frames = {}                        -- [page] = that Call's bar, made the first time it shows
-- extra = the Calls with a bar of their own, in order (nil: none); main = the totem bar's Call (nil: Call Bars off);
-- gen = bumped on each layout (CallBarsTakesTotem's answers are kept until then)
local CB = { gen = 0, takes = {} }

local function spellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return (GetSpellInfo(id))
end
local function spellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	return GetSpellTexture(id)
end
local function known(id)
	if IsPlayerSpell then return IsPlayerSpell(id) end
	return IsSpellKnown and IsSpellKnown(id)
end

-- the totem down (its name as GetElementTotemInfo gives it) is this spell's, as the dropped-totem overlay asks it
local function Matches(name, id)
	if not (name and id) or isSecret(name) or name == "" then return false end
	if SPCompat.HasTotemCastAliases(id) and SPCompat.TotemNameMatches(name, id) then return true end
	local own = GetSpellInfo(id)
	if not own or own == "" then return false end
	return (name:find(own, 1, true) or own:find(name, 1, true)) and true or false
end

function SP:CallBarsName(page)
	return spellName(SUMMON[page]) or NAMES[page]
end

-- On: Ancestors' or Spirits' bar turned on; and what it needs: a shaman with the Calls, the bar in an icon style
function SP:CallBarsOn()
	local o = self.opt
	if not (o and self.autoButton and (self:CallBarTicked(2) or self:CallBarTicked(3))) then return false end
	if self:IsOff() or not (self.HasTotemSets and self:HasTotemSets()) then return false end
	local key = self.BarStyleKey and self:BarStyleKey() or "normal"
	if not STYLES[key] then return false end
	if self.RowsCarryBar and self:RowsCarryBar() then return false end
	return true
end

-- a Call's switch: Show Call of Elements Bar on to start, the other two off
function SP:CallBarTicked(page)
	local t = self.opt and self.opt.callBarShown
	local v
	if type(t) == "table" then v = t[page] end   -- (nil when nothing is saved: Elements on)
	if page == 1 then return v ~= false end
	return v == true
end

-- The Calls with a bar now, in order: turned on and learned. The first is the totem bar's. Elements alone (the
-- other two not learned yet): none, the bar as before.
function SP:CallBarsPages()
	local out = {}
	if not self:CallBarsOn() then return out end
	local learned = self:KnownTotemSetPages()
	for page = 1, 3 do
		if learned[page] and self:CallBarTicked(page) then out[#out + 1] = page end
	end
	if out[1] == 1 and not out[2] then out[1] = nil end
	return out
end

-- The Call the totem bar is kept on while Call Bars is on (nil: off). ShamanPowerTotemSets.lua puts the Call flyout
-- away and leaves the bar on it meanwhile.
function SP:CallBarsMain()
	return self:CallBarsPages()[1]
end

-- ShamanPower.lua's totem bar asks before it draws a totem's time or its dropped-totem overlay: true when the totem
-- down in this element is another Call bar's and not the bar's own, so that bar shows it instead.
function SP:CallBarsTakesTotem(element, name)
	local extra = CB.extra
	if not extra or not name or isSecret(name) then return false end
	if element == 4 and self.opt.enableTotemTwisting then return false end   -- (the bar's Air twists: every Air totem is its)
	local idx = self:AssignedIndex(element)
	local c = CB.takes[element]
	if c and c.gen == CB.gen and c.name == name and c.idx == idx then return c.res end
	local own = idx > 0 and self:GetTotemSpell(element, idx) or nil
	local res = false
	if not (own and Matches(name, own)) then
		for _, page in ipairs(extra) do
			local f = frames[page]
			local id = f and f.spells[element]
			if id and Matches(name, id) then res = true break end
		end
	end
	if not c then c = {}; CB.takes[element] = c end
	c.gen, c.name, c.idx, c.res = CB.gen, name, idx, res
	return res
end

-- ---------------------------------------------------------------------------
-- (3.0.9.26, A158-A160) Drop All Casts Call of the Elements off: a bar's Drop All drops its Call's totems one per click
-- (ShamanPowerTotemSets.lua SP:CallDropList, the totem bar's own list). f.spSeq = its steps, f.spSeqKey = the name the
-- game's cast-sequence manager files it under, f.spStep = the count kept from your own casts (when the game can't say)
-- ---------------------------------------------------------------------------

local function SeqKey(text)
	if text and type(SecureCmdOptionParse) == "function" then
		local ok, parsed = pcall(SecureCmdOptionParse, text)
		if ok and type(parsed) == "string" and parsed ~= "" then return parsed end
	end
	return text
end

-- the step its next click drops (0: none), as the totem bar's Drop All asks (ShamanPower.lua DropAllStep)
local function StepOf(f)
	local seq = f.spSeq
	if not seq or #seq == 0 then return 0 end
	local query = QueryCastSequence
	if f.spSeqKey and type(query) == "function" and not SP._dropAllQueryBroken then
		local ok, index = pcall(query, f.spSeqKey)
		if ok and type(index) == "number" and not isSecret(index) and index >= 1 and index <= #seq then return index end
	end
	local i = f.spStep or 1
	if i < 1 or i > #seq then i = 1 end
	return i
end

-- its icon: the totem its next click drops (one per click), else its Call's
local function DropIcon(f)
	local d = f.dropAll
	if not d then return end
	if f.spSeq then
		local step = f.spSeq[StepOf(f)]
		d.icon:SetTexture(step and step.icon or 136024)
	elseif f.spOnePer then
		d.icon:SetTexture(136024)   -- (no totems to drop)
	else
		d.icon:SetTexture(spellIcon(SUMMON[f.spPage]) or 136024)
	end
end
local function DropIcons()
	for _, f in pairs(frames) do
		if f:IsShown() then DropIcon(f) end
	end
end

-- a totem of yours went through: a bar whose next step it was moves on (the count; the game's own answer leads)
local function SameTotem(step, spellID)
	if not (step and spellID) then return false end
	if step.spellID == spellID then return true end
	local ranks = step.spellID and SPCompat.SpellRanks and SPCompat.SpellRanks(step.spellID)
	if type(ranks) == "table" then
		if ranks[spellID] then return true end
		for _, r in ipairs(ranks) do if r == spellID then return true end end
	end
	local a, b = GetSpellInfo(spellID), step.spellName
	return type(a) == "string" and type(b) == "string" and (a == b or a .. " Totem" == b or b .. " Totem" == a)
end
local function OwnCast(spellID)
	local any = false
	for _, f in pairs(frames) do
		local seq = f.spSeq
		if seq and #seq > 0 and f:IsShown() then
			local i = f.spStep or 1
			if i < 1 or i > #seq then i = 1 end
			if SameTotem(seq[i], spellID) then f.spStep = (i < #seq) and (i + 1) or 1 end
			any = true
		end
	end
	if any then C_Timer.After(0, DropIcons) end   -- (the game's manager moves on in its own handler for the same event)
end
-- every bar's sequence starts over (a fight's end, a death): the count with it
local function StartOver()
	for _, f in pairs(frames) do f.spStep = 1 end
	C_Timer.After(0, DropIcons)
end

-- ---------------------------------------------------------------------------
-- A bar
-- ---------------------------------------------------------------------------

local function Tip(btn)
	if not (SP.opt and SP.opt.ShowTooltips) then return end
	GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
	if btn.spSpell then
		GameTooltip:SetSpellByID(btn.spSpell)
	else
		GameTooltip:AddLine(SP:CallBarsName(btn.spPage), 1, 1, 1)
		-- (3.0.9.26) a Drop All with one per click: the totem its next click drops, as the totem bar's Drop All says
		local f = frames[btn.spPage]
		if f and f.dropAll == btn and f.spSeq then
			local step = f.spSeq[StepOf(f)]
			if step then GameTooltip:AddLine("Next: " .. (SP.Elements[step.element] or "") .. " - " .. step.spellName, 0, 1, 0) end
		end
	end
	GameTooltip:Show()
end

-- a button as the totem bar's (SPTotemButtonTemplate): the icon and the faint white on mouseover
local function NewButton(f, name)
	local b = CreateFrame("Button", name, f, "SecureActionButtonTemplate")
	b:SetSize(BTN, BTN)
	b:RegisterForClicks("AnyUp", "AnyDown")
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetAllPoints(b)
	b.icon = icon
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b)
	hl:SetColorTexture(1, 1, 1, 0.3)
	hl:SetBlendMode("ADD")
	b:SetScript("OnEnter", Tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local key = b:CreateFontString(nil, "OVERLAY")
	SP:SetSPFont(key, "labels", 9, "OUTLINE", "Fonts\\ARIALN.TTF")
	key:SetPoint("TOPRIGHT", b, "TOPRIGHT", 1, 0)
	key:SetTextColor(0.9, 0.9, 0.9, 1)
	key:Hide()
	b.keybindText = key
	return b
end

-- the duration bar and its time texts, as SetupTotemProgressBars makes them for a totem button
local function NewTimes(b)
	local t = {}
	t.bg = b:CreateTexture(nil, "OVERLAY")
	t.bg:SetColorTexture(0, 0, 0, 0.7)
	t.bg:Hide()
	t.bar = b:CreateTexture(nil, "OVERLAY", nil, 1)
	t.bar:Hide()
	local host = SP:DurationTextHost(b, t)   -- the time texts' frame
	for _, key in ipairs(TEXTS) do
		local fs = host:CreateFontString(nil, "OVERLAY", nil, (key == "insideTextTop" or key == "insideTextBottom") and 7 or nil)
		SP:SetSPFont(fs, "timers", key == "iconText" and 9 or 8, "OUTLINE")
		fs:SetTextColor(1, 1, 1)
		fs:Hide()
		t[key] = fs
	end
	b.times = t
end

local function Bar(page)
	local f = frames[page]
	if f then return f end
	if InCombatLockdown() or not SP.autoButton then return nil end
	local base = "ShamanPowerCallBar" .. page
	f = CreateFrame("Frame", base, SP.autoButton, "BackdropTemplate")
	f:SetSize(BTN + 2 * PAD, BTN + 2 * PAD)
	f:SetClampedToScreen(true)
	f:EnableMouse(false)
	f:Hide()
	f.spPage, f.buttons, f.spells = page, {}, {}
	local A = SP.FlyoutArrowArt
	for element = 1, 4 do
		local b = NewButton(f, base .. "Totem" .. element)
		b.element, b.spPage = element, page
		NewTimes(b)
		-- the pulse: Earth, Fire and Water have pulsing totems (as the totem bar's SetupPulseOverlays)
		if element <= 3 then
			b.pulse = SP:CreatePulseOverlay(b)
			SP:ThemePaintPulse(b.pulse, element)
		end
		-- an Empty slot: the totem bar's faded totem in the element's color (ShowEmptySlotArt)
		local art = b:CreateTexture(nil, "ARTWORK", nil, 1)
		art:SetAllPoints(b.icon)
		local c = A and A.empty and (A.empty[element] or A.empty[1])
		if c then
			art:SetTexture(A.texture)
			art:SetTexCoord(c[1], c[2], c[3], c[4])
		end
		art:Hide()
		b.emptyArt = art
		f.buttons[element] = b
	end
	local d = NewButton(f, base .. "DropAll")
	d.spPage, d.spSpell = page, SUMMON[page]
	d:SetAttribute("type1", "spell")
	d:SetAttribute("spell1", SUMMON[page])
	d.icon:SetTexture(spellIcon(SUMMON[page]) or 136024)
	-- (3.0.9.26) one per click: a press starts its sequence's reset clock (Start Over After); the icon looks again once
	-- that time has passed (the count starts over with the game's)
	d:SetScript("PostClick", function(_, _, down)
		if down or not f.spSeq then return end
		local at = GetTime()
		f.spPressAt = at
		local secs = SP:DropAllResetSetting()
		if secs > 0 then
			C_Timer.After(secs + 2, function()
				if f.spPressAt ~= at then return end   -- (pressed again since: that press's timer looks)
				f.spStep = 1
				DropIcon(f)
			end)
		end
	end)
	f.dropAll = d
	local sep = f:CreateTexture(nil, "ARTWORK")
	sep:SetColorTexture(0.5, 0.5, 0.5, 0.8)   -- (the totem bar's separator line)
	f.sep = sep
	frames[page] = f
	return f
end

-- One totem button: that Call's totem of its element (idx 0: Empty). Returns the spell.
local function SetTotem(b, element, idx)
	local id = idx and idx > 0 and SP:GetTotemSpell(element, idx) or nil
	b.spSpell = id
	b:SetAttribute("type1", "spell")   -- (an Empty one too: a flyout pick in a fight gives it its spell)
	if id then
		-- (its picked rank, as the bar's; 3.0.9.26: the Call your bar is on holds your assignments, so its main copy's rank)
		if b.spPage == SP:CallPage() and SP.MainTotemCast then
			b:SetAttribute("spell1", SP:MainTotemCast(element, id, GetSpellInfo(id)))
		else
			b:SetAttribute("spell1", SPCompat.TotemCastSpell(id, GetSpellInfo(id)))
		end
		b.icon:SetTexture(SP:GetTotemIcon(element, idx) or spellIcon(id))
		b.emptyArt:Hide()
	else
		b:SetAttribute("spell1", nil)
		b.icon:SetTexture(nil)   -- (the art has rounded corners: nothing peeks out behind them)
		b.emptyArt:Show()
	end
	-- (3.0.9.26) its R1 (R2...) while it casts the main copy, as the totem bar's button
	local rank
	if id and b.spPage == SP:CallPage() and SP.StoredCopyMain and SP:StoredCopyMain(element) then
		local copy = SP:TotemCopyMain(element)
		if copy and SP:TotemBaseIndex(copy) == idx then rank = select(2, SP:TotemCopyParts(copy)) end
	end
	if rank or b.spCopyMark then SP:PaintCopyMark(b, rank) end
	return id
end

-- (3.0.9.26, Draqone on Discord 12-20: "when I enable a double totem bar, for example Ancestors + Elements, style
-- settings like transparency, dark icons and so on only apply to Elements") Dark Icons: the totem bar's switch
-- (ApplyIconDark) on these bars' totems and Drop All too. Off: nothing is made.
local function Darken(f)
	if not (SP.DarkIcon and SP.IconDarkOf) then return end
	local on = SP:IconDarkOf("totem")
	for _, b in pairs(f.buttons) do SP:DarkIcon(b, b.icon, "totem", on) end
	SP:DarkIcon(f.dropAll, f.dropAll.icon, "totem", on)
end

-- The look: the totem bar's panel (its background and border, their colors and Frame Edges), the icon shape, the
-- Themes borders and the duration bars' colors
local function Dress(f)
	local o, main = SP.opt, SP.autoButton
	local framed = LSM and not o.hideTotemBarFrame and main.GetBackdrop and main:GetBackdrop() ~= nil
	if framed then
		local r, g, b, a = main:GetBackdropColor()
		local er, eg, eb, ea = main:GetBackdropBorderColor()
		local sig = tostring(o.skin) .. ":" .. tostring(o.border) .. ":" .. table.concat({ r or 1, g or 1, b or 1, a or 1, er or 1, eg or 1, eb or 1, ea or 1 }, ",")
		if f.spPanelSig ~= sig then
			f.spPanelSig = sig
			f:SetBackdrop({ bgFile = LSM:Fetch("background", o.skin), edgeFile = LSM:Fetch("border", o.border), tile = false,
				tileSize = 8, edgeSize = 8, insets = { left = 0, right = 0, top = 0, bottom = 0 } })
			f:SetBackdropColor(r or 1, g or 1, b or 1, a or 1)
			f:SetBackdropBorderColor(er or 1, eg or 1, eb or 1, ea or 1)
			if not f.spEdged and SP.EdgeFrame then f.spEdged = true; SP:EdgeFrame(f) end
		end
	elseif f.spPanelSig then
		f.spPanelSig = nil
		f:SetBackdrop(nil)
	end
	local t = o.theme
	local borders = type(t) == "table" and t.borders == true
	local alpha = o.durationBarOpacity or 1
	for element, b in pairs(f.buttons) do
		SP:ShapeIconTexture(b.icon, b.icon, "totem")
		if borders or b.spThemeBorder then SP:ThemeBorderEdges(b, borders, "tb.boxes", element) end
		local c = SP.DurationBarColors[element]
		if c then SP:SetSPBarColor(b.times.bar, "duration", c[1], c[2], c[3], 1) end
		for _, key in ipairs(TEXTS) do SP:ThemePaintDurationText(b.times[key], element) end
		b.times.bg:SetAlpha(SP:DurationTrackAlpha(alpha))
		b.times.bar:SetAlpha(alpha)
	end
	SP:ShapeIconTexture(f.dropAll.icon, f.dropAll.icon, "totem")
	Darken(f)
end

-- Keybind Shown (opt.showButtonKeybinds): a totem's key as the totem bar finds one, Drop All's its Call's own
local function Keys(f)
	local on = SP.opt.showButtonKeybinds
	local function set(b, text)
		if on and text then
			b.keybindText:SetText(text)
			b.keybindText:Show()
		else
			b.keybindText:SetText("")
			b.keybindText:Hide()
		end
	end
	for element, b in pairs(f.buttons) do
		-- (3.0.9.24) its own key from Keybind Mode too (a CLICK key on the button)
		set(b, SP:ButtonKeybindText(b.spSpell and GetSpellInfo(b.spSpell) or nil, "CLICK " .. b:GetName() .. ":LeftButton", element))
	end
	set(f.dropAll, SP:ButtonKeybindText(nil, BINDINGS[f.spPage]))
end

-- (3.0.9.24, Klown on Discord: "second won't let me keybind at all") Keybind Mode (ShamanPowerKeybindMode.lua): each
-- shown extra bar's buttons and the key each takes. Drop All: its Call's own key (Key Bindings > ShamanPower > Call of
-- the ...), which does what the button does (its Call, or (3.0.9.26) its totems one per click). A totem button, and each totem in its flyout: a key on the button itself, as
-- Quick Totems have. { button, binding action, name in Keybind Mode }
function SP:CallBarKeyButtons()
	local out = {}
	local cast = (SP.opt and SP.opt.swapFlyoutClickButtons) and "RightButton" or "LeftButton"   -- (FlyOne's cast click)
	for page = 1, 3 do
		local f = frames[page]
		if f and f:IsShown() then
			local call = SP:CallBarsName(page)
			if f.dropAll and f.dropAll:IsShown() then out[#out + 1] = { f.dropAll, BINDINGS[page], call } end
			for element = 1, 4 do
				local b = f.buttons[element]
				if b and b:IsShown() then
					local spell = b.spSpell and GetSpellInfo(b.spSpell)
					out[#out + 1] = { b, "CLICK " .. b:GetName() .. ":LeftButton", (spell or "Empty slot") .. " (" .. call .. " bar)" }
					for idx, fb in pairs(b.spHolder and b.spHolder.spButtons or {}) do
						local id = idx > 0 and SP:GetTotemSpell(element, idx)
						if id and fb:GetName() then
							out[#out + 1] = { fb, "CLICK " .. fb:GetName() .. ":" .. cast, (GetSpellInfo(id) or "Totem") .. " (" .. call .. " flyout)" }
						end
					end
				end
			end
		end
	end
	return out
end

-- ---------------------------------------------------------------------------
-- Where a bar sits: its own spot once moved in Unlock UI (UIParent units, against the nearest of UIParent's points,
-- as Dropped Totems keeps its spot), else next to the totem bar
-- ---------------------------------------------------------------------------

local function AnchorAt(name, w, h)
	local x = name:find("LEFT") and 0 or (name:find("RIGHT") and w or w / 2)
	local y = name:find("TOP") and h or (name:find("BOTTOM") and 0 or h / 2)
	return x, y
end
local function PlaceAt(f, rec)
	local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, rec.anchor, (rec.x or 0) * k, (rec.y or 0) * k)
end
-- the bar's spot as Unlock UI left it, worked out from the point it hangs on
local function SpotNow(f)
	local point, rel, relPoint, x, y = f:GetPoint(1)
	if not (point and rel and rel.GetLeft and rel:GetLeft()) then return nil end
	local res = rel:GetEffectiveScale()
	local rl, rr, rb, rt = rel:GetLeft() * res, rel:GetRight() * res, rel:GetBottom() * res, rel:GetTop() * res
	local rx = relPoint:find("LEFT") and rl or (relPoint:find("RIGHT") and rr or (rl + rr) / 2)
	local ry = relPoint:find("TOP") and rt or (relPoint:find("BOTTOM") and rb or (rb + rt) / 2)
	local fes = f:GetEffectiveScale()
	local w, h = f:GetWidth() * fes, f:GetHeight() * fes
	local px = point:find("LEFT") and w / 2 or (point:find("RIGHT") and -w / 2 or 0)
	local py = point:find("TOP") and -h / 2 or (point:find("BOTTOM") and h / 2 or 0)
	local ues = UIParent:GetEffectiveScale()
	local cx, cy = (rx + (x or 0) * fes + px) / ues, (ry + (y or 0) * fes + py) / ues
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local best, bestD, bx, by
	for _, a in ipairs(ANCHORS) do
		local ax, ay = AnchorAt(a, W, H)
		local dd = (cx - ax) ^ 2 + (cy - ay) ^ 2
		if not bestD or dd < bestD then best, bestD, bx, by = a, dd, ax, ay end
	end
	return { anchor = best, x = cx - bx, y = cy - by }
end

local function Spots()
	local d = SP.opt and SP.opt.display
	return d and d.callBarSpots
end

-- the cooldown bar straight under the totem bar (its starting spot): the bars under the totem bar go under it too
local function CooldownRoom(f)
	local cd, main = SP.cooldownBar, SP.autoButton
	if not (cd and cd:IsVisible() and cd:GetTop() and main:GetBottom()) then return 0 end
	local cs, ms = cd:GetEffectiveScale(), main:GetEffectiveScale()
	local top, bottom, left, right = cd:GetTop() * cs, cd:GetBottom() * cs, cd:GetLeft() * cs, cd:GetRight() * cs
	local mBottom, mLeft, mRight = main:GetBottom() * ms, main:GetLeft() * ms, main:GetRight() * ms
	if top > mBottom + 2 or top < mBottom - 80 * ms or right < mLeft or left > mRight then return 0 end
	return (mBottom - bottom) / f:GetEffectiveScale()
end

-- Next to the totem bar, the rank-th Call bar the farthest: under it, or above it when the bar is in the bottom half
-- of the screen (never off it); a vertical bar's go beside it, on the side with more room
local function DefaultSpot(f, rank)
	local main = SP.autoButton
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local cx, cy = main:GetCenter()
	local k = main:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local x, y = cx and cx * k or W / 2, cy and cy * k or H / 2
	f:ClearAllPoints()
	if SP:TotemBarSquare() or SP:IsTotemBarHorizontal() then
		local step = GAP + (rank - 1) * (f:GetHeight() + GAP)
		if y < H / 2 then
			f:SetPoint("BOTTOMLEFT", main, "TOPLEFT", 0, step)
		else
			f:SetPoint("TOPLEFT", main, "BOTTOMLEFT", 0, -(step + CooldownRoom(f)))
		end
	else
		local step = GAP + (rank - 1) * (f:GetWidth() + GAP)
		if x < W / 2 then
			f:SetPoint("TOPLEFT", main, "TOPRIGHT", step, 0)
		else
			f:SetPoint("TOPRIGHT", main, "TOPLEFT", -step, 0)
		end
	end
end

local function Place(f, page, rank)
	local spots = Spots()
	local rec = spots and spots[page]
	if rec and rec.anchor then PlaceAt(f, rec) else DefaultSpot(f, rank) end
end

-- ---------------------------------------------------------------------------
-- The layout, as UpdateMiniTotemBar lays the totem bar out in the icon styles (Drop All without Totemic Call: that
-- one stays on the totem bar alone)
-- ---------------------------------------------------------------------------

-- (3.0.9.26, A158-A160) what its Drop All's click does: its Call (Drop All Casts Call of the Elements on, as always), or
-- with it off that Call's four totems one per click, the macro its Call's key runs too (SP:UpdateCallKeyButtons). Out of
-- a fight (Layout). Then its icon, and its Call small in the corner (Show Call Icon In Corner).
local function DropKind(f, page, idx)
	local d = f.dropAll
	local was = f.spSeqKey
	f.spOnePer = SP:CallOnePerClick()
	if f.spOnePer then
		local steps, text = SP:CallDropList(page, idx)
		local m = text and ("/castsequence " .. text) or nil
		d:SetAttribute("type1", m and "macro" or nil)
		d:SetAttribute("macrotext1", m)
		d:SetAttribute("spell1", nil)
		d.spSpell = nil
		f.spSeq = text and steps or nil
		f.spSeqKey = SeqKey(text)
	else
		d:SetAttribute("type1", "spell")
		d:SetAttribute("spell1", SUMMON[page])
		d:SetAttribute("macrotext1", nil)
		d.spSpell = SUMMON[page]
		f.spSeq, f.spSeqKey = nil, nil
	end
	if f.spSeqKey ~= was then f.spStep = 1 end   -- (a new sequence starts at its first totem)
	DropIcon(f)
	if SP.PaintCallCorner then SP:PaintCallCorner(d, page) end
end

local FlyLayout   -- (Flyouts, below)
local function Layout(f, page, rank)
	local o = SP.opt
	local idx = SP:CallTotems(page) or {}
	for element = 1, 4 do f.spells[element] = SetTotem(f.buttons[element], element, idx[element]) end
	local recall = known(RECALL) and spellName(RECALL) or nil
	for _, b in pairs(f.buttons) do
		b:SetAttribute("type2", recall and "spell" or nil)
		b:SetAttribute("spell2", recall)
	end
	f.dropAll:SetAttribute("type2", recall and "spell" or nil)
	f.dropAll:SetAttribute("spell2", recall)
	DropKind(f, page, idx)

	local order = o.totemBarOrder or { 1, 2, 3, 4 }
	local shown = {}
	for pos = 1, 4 do
		local e = order[pos]
		if e and SP:IsElementShown(e) and not SP:IsElementPoppedOut(e) then shown[#shown + 1] = e end
	end
	local n = #shown
	for _, b in pairs(f.buttons) do b:Hide() end
	if n == 0 then return false end

	local horiz, square = SP:IsTotemBarHorizontal(), SP:TotemBarSquare()
	local spacing = SP:TotemBarSpacing()
	local drop = SP:ShowsDropAllButton()
	local lead = (drop and o.dropAllFirst) and (BTN + SEP) or 0   -- (Drop All dragged to the start: the totems after it)
	for i, e in ipairs(shown) do
		local b = f.buttons[e]
		local x, y
		b.spSquareRow = nil   -- (FlyoutGoesBelow: a Square's top row opens up, its bottom row down)
		if square then
			local sx, sy, row = SP:TotemSquareSlot(i, BTN, BTN, spacing)
			x, y = PAD + lead + sx, -PAD - sy
			b.spSquareRow = row
		elseif horiz then
			x, y = PAD + lead + (i - 1) * (BTN + spacing), -PAD
		else
			x, y = PAD, -PAD - lead - (i - 1) * (BTN + spacing)
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
		b:Show()
	end

	local d, sep = f.dropAll, f.sep
	d:ClearAllPoints()
	sep:ClearAllPoints()
	local w, h
	if square then
		local sw, sh = SP:TotemSquareSize(n, BTN, BTN, spacing)
		w, h = 2 * PAD + sw + (drop and (SEP + BTN) or 0), 2 * PAD + math.max(sh, BTN)
		sep:SetSize(2, sh)
		if lead > 0 then
			sep:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + BTN + SEP / 2 - 1, -PAD)
			d:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD)
		else
			sep:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + sw + SEP / 2 - 1, -PAD)
			d:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + sw + SEP, -PAD)
		end
	else
		local along = n * BTN + (n - 1) * spacing
		local at = lead > 0 and (PAD + BTN + SEP / 2 - 1) or (PAD + along + SEP / 2 - 1)
		local dropAt = lead > 0 and PAD or (PAD + along + SEP)
		if horiz then
			w, h = 2 * PAD + along + (drop and (SEP + BTN) or 0), 2 * PAD + BTN
			sep:SetSize(2, BTN)
			sep:SetPoint("TOPLEFT", f, "TOPLEFT", at, -PAD)
			d:SetPoint("TOPLEFT", f, "TOPLEFT", dropAt, -PAD)
		else
			w, h = 2 * PAD + BTN, 2 * PAD + along + (drop and (SEP + BTN) or 0)
			sep:SetSize(BTN, 2)
			sep:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -at)
			d:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -dropAt)
		end
	end
	sep:SetShown(drop)
	d:SetShown(drop)
	f:SetSize(w, h)
	Dress(f)
	Keys(f)
	Place(f, page, rank)
	FlyLayout(f)   -- (after Place: which way a flyout opens goes by where the bar is)
	return true
end

-- ---------------------------------------------------------------------------
-- The times: each bar its own totems' (the Duration Bars tab's bar and time left, with the totem bar's settings)
-- ---------------------------------------------------------------------------

local function HideTimes(t)
	t.bg:Hide()
	t.bar:Hide()
	for _, key in ipairs(TEXTS) do t[key]:Hide() end
end

-- the duration bar and its texts where the Duration Bars tab puts them (UpdateTotemProgressBarPositions, without the
-- party dots' and flyout tabs' room: these buttons have neither)
local function PlaceTimes(b)
	local o = SP.opt
	local pos, size = o.durationBarPosition or "bottom", o.durationBarHeight or 3
	local sig = pos .. ":" .. size .. ":" .. (o.durationTextLocation or "none")
	if b.spTimesSig == sig then return end
	b.spTimesSig = sig
	local t = b.times
	t.bg:ClearAllPoints(); t.bar:ClearAllPoints()
	t.insideTextTop:ClearAllPoints(); t.insideTextBottom:ClearAllPoints(); t.aboveBarText:ClearAllPoints(); t.belowBarText:ClearAllPoints()
	local sideways = false
	if pos == "bottom" then
		t.bg:SetHeight(size); t.bg:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1); t.bg:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -1)
		t.bar:SetHeight(size); t.bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1)
	elseif pos == "bottom_vert" then
		t.bg:SetWidth(size); t.bg:SetHeight(BTN); t.bg:SetPoint("TOP", b, "BOTTOM", 0, -1)
		t.bar:SetWidth(size); t.bar:SetPoint("TOP", t.bg, "TOP", 0, 0)
	elseif pos == "top" then
		t.bg:SetHeight(size); t.bg:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 1); t.bg:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 1)
		t.bar:SetHeight(size); t.bar:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 1)
	elseif pos == "top_vert" then
		t.bg:SetWidth(size); t.bg:SetHeight(BTN); t.bg:SetPoint("BOTTOM", b, "TOP", 0, 1)
		t.bar:SetWidth(size); t.bar:SetPoint("BOTTOM", t.bg, "BOTTOM", 0, 0)
	elseif pos == "left" then
		sideways = true
		t.bg:SetWidth(size); t.bg:SetPoint("TOPRIGHT", b, "TOPLEFT", -1, 0); t.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -1, 0)
		t.bar:SetWidth(size); t.bar:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -1, 0)
	elseif pos == "right" then
		sideways = true
		t.bg:SetWidth(size); t.bg:SetPoint("TOPLEFT", b, "TOPRIGHT", 1, 0); t.bg:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 1, 0)
		t.bar:SetWidth(size); t.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 1, 0)
	end
	t.insideTextTop:SetPoint("TOP", t.bg, "TOP", 0, -1)
	t.insideTextBottom:SetPoint("BOTTOM", t.bg, "BOTTOM", 0, 1)
	if sideways then
		local l, r = (pos == "left") and "RIGHT" or "LEFT", (pos == "left") and "LEFT" or "RIGHT"
		t.aboveBarText:SetPoint(l, t.bg, r, (pos == "left") and -1 or 1, 0)
		t.belowBarText:SetPoint(r, t.bg, l, (pos == "left") and 1 or -1, 0)
	else
		t.aboveBarText:SetPoint("BOTTOM", t.bg, "TOP", 0, 1)
		t.belowBarText:SetPoint("TOP", t.bg, "BOTTOM", 0, -1)
	end
	-- (3.0.9.24) None: no bar, so the time sits right under the button (Above Bar: right above it)
	if pos == "none" then
		t.bg:SetHeight(size); t.bg:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1); t.bg:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -1)
		t.bar:SetHeight(size); t.bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -1)
		for _, fs in ipairs({ t.insideTextTop, t.insideTextBottom, t.belowBarText }) do
			fs:ClearAllPoints(); fs:SetPoint("TOP", b, "BOTTOM", 0, -1)
		end
		t.aboveBarText:ClearAllPoints(); t.aboveBarText:SetPoint("BOTTOM", b, "TOP", 0, 1)
	end
	if o.durationTextLocation == "inside_center" and pos ~= "none" then   -- (Inside Bar (Center) is the Top text, at the bar's middle)
		t.insideTextTop:ClearAllPoints()
		t.insideTextTop:SetPoint("CENTER", t.bg, "CENTER", 0, 0)
	end
	SP:AnchorIconText(t.iconText, b, o.durationTextLocation)
end

local function Paint(b)
	local t = b.times
	local id = b.spSpell
	local remaining, dur
	if id then
		local h, name, start, d = SP:GetElementTotemInfo(b.element)
		if h and not isSecret(h) and not isSecret(start) and not isSecret(d) and type(start) == "number" and type(d) == "number"
			and d > 0 and Matches(name, id) then
			remaining, dur = start + d - GetTime(), d
		end
	end
	if not remaining or remaining <= 0 then
		if t.on then t.on = nil; HideTimes(t) end
		return
	end
	t.on = true
	PlaceTimes(b)
	local o = SP.opt
	local barPos = o.durationBarPosition or "bottom"
	local loc = o.durationTextLocation or "none"
	-- (as the second bar beside Dropped Totems: Show Duration Bars On / Show Timer Text On, as the totem bar)
	if SP.SecondBarShows then
		if not SP:SecondBarShows("duration") then barPos = "none" end
		if not SP:SecondBarShows("timer") then loc = "none" end
	end
	if barPos == "none" then
		t.bg:Hide()
		t.bar:Hide()
	else
		local pct = math.min(1, remaining / dur)
		local size = o.durationBarHeight or 3
		if barPos == "left" or barPos == "right" or barPos == "top_vert" or barPos == "bottom_vert" then
			t.bar:SetHeight(math.max(1, BTN * pct))
			t.bar:SetWidth(size)
		else
			t.bar:SetWidth(math.max(1, BTN * pct))
			t.bar:SetHeight(size)
		end
		t.bg:Show()
		t.bar:Show()
	end
	SP:CountdownPaintTimerTexts("totem", remaining, dur, t.insideTextTop, t.insideTextBottom, t.aboveBarText, t.belowBarText, t.iconText)
	local fs
	if loc == "inside_top" or loc == "inside_center" then fs = t.insideTextTop
	elseif loc == "inside_bottom" then fs = t.insideTextBottom
	elseif loc == "above" then fs = t.aboveBarText
	elseif loc == "below" then fs = t.belowBarText
	elseif SP.ICON_TEXT_SIDE[loc] then fs = t.iconText end
	for _, key in ipairs(TEXTS) do
		if t[key] ~= fs then t[key]:Hide() end
	end
	if fs then
		SP:SetSPFont(fs, "timers", o.durationTextSize or 8, "OUTLINE")
		fs:SetText(SP.FormatDuration(remaining))
		fs:Show()
	end
end

local function PaintAll()
	local extra = CB.extra
	if not extra then return end
	for _, page in ipairs(extra) do
		local f = frames[page]
		if f and f:IsShown() then
			for _, b in pairs(f.buttons) do
				if b:IsShown() then Paint(b) end
			end
		end
	end
end

-- (3.0.9.26, Draqone on Discord 12-20) Full Opacity When Totem Placed and Fade Elements With No Totem Down, as
-- UpdateTotemBarOpacity sets the totem bar's buttons: each button by its own totem. These bars take Opacity from the
-- totem bar's frame (their parent): a button at full looks past it (as Totemic Call on the bar,
-- UpdateTotemicCallOpacity), a faded one takes its share of it. A fade rule holding the bar down: that alone.
local function Opacity()
	local o, extra = SP.opt, CB.extra
	if not (o and extra) then return end
	local opacity = o.totemBarOpacity or 1.0
	local full = o.totemBarFullOpacityWhenActive and not SP.totemBarFaded
	local fade = (not SP.totemBarFaded) and o.totemBarFadeNoTotem and (o.totemBarFadeNoTotemOpacity or 0.4) or nil
	for _, page in ipairs(extra) do
		local f = frames[page]
		if f then
			for _, b in pairs(f.buttons) do
				local up = false
				if (full or fade) and b.spSpell then
					local h, name = SP:GetElementTotemInfo(b.element)
					up = (h and not isSecret(h) and Matches(name, b.spSpell)) and true or false
				end
				b:SetIgnoreParentAlpha((full and up) and true or false)
				b:SetAlpha((fade and not up and opacity > 0) and math.min(1, fade / opacity) or 1)
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Flyouts (the owner, 12-05: "THE USER NEEDS TO BE ABLE TO SHOW THE FLYOUTS ON EVERY SINGLE BAR"). Each totem button
-- opens its element's totems as the totem bar's buttons do, with the same settings: Show Totem Flyouts, on hover or on
-- right-click (Flyout Requires Right-Click), their size, opacity, direction and order, the totems hidden from them and
-- Empty. A click casts the totem; the other click (right-click, left with Swap Flyout Clicks) makes it that Call's
-- totem, in a fight too: hidden secure helpers put it on the button and in the game's slot of that Call (as the totem
-- bar's SPFS and SPFM do), and it is saved when the fight ends (SetCallTotem). The snippets are the Call flyout's
-- (ShamanPowerTotemSets.lua): a holder over the button with the flyout buttons, the button's own scripts wrapped.
-- Not with Blizzard-Style Flyout Arrows (box flyouts), as the Call flyout.
-- ---------------------------------------------------------------------------

local FLY = SP.CallFlyoutSnippets
local WRAPS = { "OnEnter", "OnLeave", "OnClick" }
local EKEY = { "earth", "fire", "water", "air" }
-- after a pick: the flyout sorted round the button's new totem, and closed (the totem bar's SPFU)
local RESORT = [[
	local h, b = self:GetFrameRef("hdr"), self:GetFrameRef("btn")
	if not (h and b) then return end
	h:ChildUpdate("assignment", b:GetAttribute("spell1"))
	h:ChildUpdate("relayout", true)
	h:ChildUpdate("show", false)
]]

local function FlyoutsOn()
	local o = SP.opt
	return (o and o.showTotemFlyouts and FLY and not SP:FlyoutBoxMode()) and true or false
end

-- a hidden secure button a pick's macro presses (the totem bar's FlyoutAssignHelper)
local function Helper(name, h, template)
	local x = _G[name] or CreateFrame("Button", name, h, template or "SecureActionButtonTemplate")
	x:SetSize(1, 1)
	x:ClearAllPoints()
	x:SetPoint("CENTER", h, "CENTER")
	x:EnableMouse(false)
	x:RegisterForClicks("AnyUp", "AnyDown")
	if not template then x:SetAttribute("useOnKeyDown", false) end
	return x
end

local function Holder(b)
	if b.spHolder then return b.spHolder end
	local h = CreateFrame("Frame", b:GetName() .. "Fly", b, "SecureHandlerBaseTemplate")
	h:SetAllPoints(b)
	h:EnableMouse(false)
	h.spButtons = {}
	local u = Helper("SPCBU" .. b.spPage .. b.element, h, "SecureHandlerClickTemplate")
	u:SetFrameRef("hdr", h)
	u:SetFrameRef("btn", b)
	u:SetAttribute("_onclick", RESORT)
	b.spHolder = h
	return h
end

local function FlyTip(fb)
	if not (SP.opt and SP.opt.ShowTooltips) then return end
	GameTooltip:SetOwner(fb, "ANCHOR_RIGHT")
	if fb.totemIndex == 0 then
		GameTooltip:SetText("Empty")
		GameTooltip:AddLine("Leave this element of " .. SP:CallBarsName(fb.spPage) .. " with no totem.", 1, 1, 1, true)
	else
		local id = SP:GetTotemSpell(fb.element, fb.totemIndex)
		if id then GameTooltip:SetSpellByID(SPCompat.TotemTooltipID(id) or id) end
		GameTooltip:AddLine(" ")
		local cast, set = "Left-click:", "Right-click:"
		if SP.opt.swapFlyoutClickButtons then cast, set = set, cast end
		GameTooltip:AddLine("|cff00ff00" .. cast .. "|r Cast totem", 1, 1, 1)
		GameTooltip:AddLine("|cffffcc00" .. set .. "|r Set as " .. SP:CallBarsName(fb.spPage) .. "'s totem", 1, 1, 1)
	end
	GameTooltip:Show()
end

-- a pick (after the secure helpers): out of a fight it is saved now (its hook lays the bars out again); in one, the
-- button shows it and its time now, and it is saved when the fight ends
local function FlyPicked(fb, button)
	if button ~= "LeftButton" and button ~= "RightButton" then return end
	if fb.spAssign and button ~= fb.spAssign then return end   -- (the cast click)
	local page, e, idx = fb.spPage, fb.element, fb.totemIndex
	if not InCombatLockdown() then
		SP:SetCallTotem(page, e, idx)
		return
	end
	local b, f = fb.spBar, frames[page]
	local id = idx > 0 and SP:GetTotemSpell(e, idx) or nil
	b.spSpell = id
	if f then f.spells[e] = id end
	b.icon:SetTexture(id and (SP:GetTotemIcon(e, idx) or spellIcon(id)) or nil)
	b.emptyArt:SetShown(not id)
	CB.gen = CB.gen + 1
	CB.picks = CB.picks or {}
	CB.picks[page] = CB.picks[page] or {}
	CB.picks[page][e] = idx
	PaintAll()
	if SP.UpdateActiveTotemOverlays then SP:UpdateActiveTotemOverlays() end
end

-- one flyout button (idx 0: Empty) and its two helpers: the button's spell (SPCBS) and the game's slot (SPCBM)
local function FlyButton(b, idx)
	local h = Holder(b)
	local fb = h.spButtons[idx]
	if fb then return fb end
	local tag = b.spPage .. b.element .. "_" .. idx
	fb = CreateFrame("Button", "SPCBF" .. tag, h, "SPFlyoutButtonTemplate")
	fb:Hide()
	fb:SetIgnoreParentAlpha(true)
	SP:SetSnippet(fb, "_childupdate-show", FLY.SHOW)
	SP:SetSnippet(fb, "_childupdate-assignment", FLY.ASSIGNMENT)
	SP:SetSnippet(fb, "_childupdate-relayout", FLY.RELAYOUT)
	SP:SetSnippet(fb, "_onleave", FLY.LEAVE)
	fb:SetAttribute("spFlyoutProtocol", true)
	fb:SetAttribute("isFlyoutButton", true)
	fb.icon = _G[fb:GetName() .. "Icon"]
	fb.element, fb.totemIndex, fb.spPage, fb.spBar = b.element, idx, b.spPage, b
	local S = Helper("SPCBS" .. tag, h)
	S:SetAttribute("type", "attribute")
	S:SetAttribute("attribute-frame", b)
	S:SetAttribute("attribute-name", "spell1")
	fb.spSet, fb.spSlot = S, Helper("SPCBM" .. tag, h)
	fb.spMacro = "/click SPCBS" .. tag .. "\n/click SPCBM" .. tag .. "\n/click SPCBU" .. b.spPage .. b.element
	fb:HookScript("OnEnter", FlyTip)
	fb:HookScript("OnLeave", function() GameTooltip:Hide() end)
	fb:SetScript("PostClick", FlyPicked)
	h.spButtons[idx] = fb
	return fb
end

-- which way a flyout opens: Totem Flyout Direction, its Auto by where this bar is (a Square's rows: up and down)
local function GoesBelow(f, b)
	if b.spSquareRow and SP:TotemBarSquare() then return SP:FlyoutGoesBelow(b) end
	local dir = SP.opt.totemFlyoutDirection or "auto"
	if dir == "below" then return true end
	if dir == "above" then return false end
	local _, cy = f:GetCenter()
	if not cy then return SP:FlyoutGoesBelow(b) end
	return cy * f:GetEffectiveScale() > UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2
end

-- one button's flyout, out of a fight: which totems, their clicks, the helpers, where each sits, how it opens
local function FlyOne(f, b, element)
	local o, page = SP.opt, f.spPage
	local h = Holder(b)
	local size = SP:TotemFlyoutButtonSize()
	local alpha = (o.totemFlyoutOpacity or 1) * SP:TotemFlyoutFadeMultiplier()
	local swapped = o.swapFlyoutClickButtons and true or false
	local castN, assignN = swapped and "2" or "1", swapped and "1" or "2"
	local hidden = type(o.flyoutTotems) == "table" and o.flyoutTotems or nil
	local rankOf = {}
	for i, idx in ipairs(SP:FlyoutOrder(element)) do rankOf[idx] = i end
	for _, fb in pairs(h.spButtons) do fb.spIn = nil end
	local list = {}
	local function slot(fb, idx)
		local action, spell = SP:TotemBarSlotSpell(element, idx, page)
		fb.spSlot:SetAttribute("type", action and "multispell" or nil)
		fb.spSlot:SetAttribute("action", action)
		fb.spSlot:SetAttribute("spell", spell)
	end
	for idx, id in pairs(SP.Totems[element] or {}) do
		local name = SP.PlayerKnowsTotem(id) and SPCompat.TotemCastSpell(id, GetSpellInfo(id)) or nil
		if name then
			local fb = FlyButton(b, idx)
			fb:SetAttribute("mySpell", name)
			fb:SetAttribute("myTotemIndex", rankOf[idx] or idx)
			for _, n in ipairs({ "1", "2" }) do
				fb:SetAttribute("type" .. n, nil)
				fb:SetAttribute("spell" .. n, nil)
				fb:SetAttribute("macrotext" .. n, nil)
			end
			fb:SetAttribute("type" .. castN, "spell")
			fb:SetAttribute("spell" .. castN, name)
			fb:SetAttribute("type" .. assignN, "macro")
			fb:SetAttribute("macrotext" .. assignN, fb.spMacro)
			fb.spAssign = swapped and "LeftButton" or "RightButton"
			fb.spSet:SetAttribute("attribute-value", name)
			slot(fb, idx)
			fb.icon:SetTexture(SP:GetTotemIcon(element, idx) or spellIcon(id))
			fb.icon:SetTexCoord(0, 1, 0, 1)
			fb.spIn, fb.spRank = true, rankOf[idx] or idx
			fb.spOff = (hidden and hidden[EKEY[element] .. "_" .. idx] == false) and true or false
			list[#list + 1] = fb
		end
	end
	-- Empty (Show Empty Choice in Flyouts): either click leaves the element with no totem in this Call
	if o.flyoutShowEmpty ~= false and #list > 0 then
		local fb = FlyButton(b, 0)
		fb:SetAttribute("mySpell", nil)
		fb:SetAttribute("myTotemIndex", SP:FlyoutEmptyRank(element))
		for _, n in ipairs({ "1", "2" }) do
			fb:SetAttribute("type" .. n, "macro")
			fb:SetAttribute("spell" .. n, nil)
			fb:SetAttribute("macrotext" .. n, fb.spMacro)
		end
		fb.spAssign = nil
		fb.spSet:SetAttribute("attribute-value", nil)
		slot(fb, 0)
		local A = SP.FlyoutArrowArt
		local c = A and A.empty and (A.empty[element] or A.empty[1])
		if c then
			fb.icon:SetTexture(A.texture)
			fb.icon:SetTexCoord(c[1], c[2], c[3], c[4])
		end
		fb.spIn, fb.spRank = true, SP:FlyoutEmptyRank(element)
		fb.spOff = (hidden and hidden[EKEY[element] .. "_0"] == false) and true or false
		list[#list + 1] = fb
	end
	-- how it opens and which way (the snippets read these)
	local across = not SP:IsTotemBarHorizontal()
	local left = (o.layout == "VerticalLeft") and not SP:CompactActive()
	local below = GoesBelow(f, b)
	h:SetAttribute("OpenMenu", SP:FlyoutOpensOnRightClick() and "click" or "mouseover")
	h:SetAttribute("spOpener", "RightButton")
	h:SetAttribute("flyoutButtonSize", size)
	h:SetAttribute("flyoutSpacing", 0)
	h:SetAttribute("flyoutIsHorizontal", across)
	h:SetAttribute("isVerticalLeft", left)
	h:SetAttribute("flyoutGoesBelow", below)
	-- each button where the relayout snippet would put it, the totem on the button left out
	table.sort(list, function(a, c) return a.spRank < c.spRank end)
	local current = b:GetAttribute("spell1")
	local n = 0
	for _, fb in ipairs(list) do
		local cur = fb:GetAttribute("mySpell") == current   -- (Empty: while the button has no totem)
		fb:SetAttribute("isCurrentAssignment", cur)
		fb:SetAttribute("flyoutHidden", fb.spOff)
		fb:SetSize(size, size)
		fb:SetAlpha(alpha)
		fb:Hide()
		if not cur and not fb.spOff then
			local along = n * size
			n = n + 1
			fb:ClearAllPoints()
			if across then
				if left then fb:SetPoint("RIGHT", h, "LEFT", -along, 0) else fb:SetPoint("LEFT", h, "RIGHT", along, 0) end
			elseif below then
				fb:SetPoint("TOP", h, "BOTTOM", 0, -along)
			else
				fb:SetPoint("BOTTOM", h, "TOP", 0, along)
			end
		end
	end
	-- a totem not learned any more (or Empty turned off): out of the flyout
	for _, fb in pairs(h.spButtons) do
		if not fb.spIn then
			fb:SetAttribute("isCurrentAssignment", true)
			fb:SetAttribute("flyoutHidden", true)
			fb:Hide()
		end
	end
	if not b.spWrapped then
		SecureHandlerWrapScript(b, "OnEnter", h, FLY.WRAP_ENTER)
		SecureHandlerWrapScript(b, "OnLeave", h, FLY.WRAP_LEAVE)
		SecureHandlerWrapScript(b, "OnClick", h, FLY.WRAP_CLICK)
		b.spWrapped = true
	end
end

-- no flyout on this button: its scripts as they were, its flyout shut
local function FlyOff(b)
	if b.spWrapped then
		for _, script in ipairs(WRAPS) do pcall(SecureHandlerUnwrapScript, b, script) end
		b.spWrapped = nil
	end
	local h = b.spHolder
	if h then
		for _, fb in pairs(h.spButtons) do fb:Hide() end
	end
end

FlyLayout = function(f)
	local on = FlyoutsOn()
	for element, b in pairs(f.buttons) do
		if on and b:IsShown() then FlyOne(f, b, element) else FlyOff(b) end
	end
end

-- every Call bar's pulse overlay (fn(overlay, element))
local function EachPulse(fn)
	for _, f in pairs(frames) do
		for element, b in pairs(f.buttons) do
			if b.pulse then fn(b.pulse, element) end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Refresh: out of a fight (a call in one waits for its end)
-- ---------------------------------------------------------------------------

local Queue
local function Refresh()
	CB.queued = nil
	if not SP.opt then return end
	if InCombatLockdown() then CB.pending = true return end
	CB.pending = nil
	local pages = SP:CallBarsPages()
	local main = pages[1]
	local was = CB.main
	-- the totem bar on the first Call (SelectCall: as a pick on the Call flyout)
	if main and SP:CallPage() ~= main and not CB.selecting then
		CB.selecting = true
		local ok, err = pcall(SP.SelectCall, SP, main)
		CB.selecting = nil
		if not ok then geterrorhandler()(err) end
		if SP:CallPage() ~= main then
			-- the game can't say what that Call holds yet (a loading screen): again in a moment, a few times
			CB.tries = (CB.tries or 0) + 1
			if CB.tries <= 10 then C_Timer.After(1, Queue) end
		else
			CB.tries = nil
		end
	end
	CB.main = main
	local extra = {}
	for i = 2, #pages do extra[#extra + 1] = pages[i] end
	CB.extra = extra[1] and extra or nil
	CB.gen = CB.gen + 1
	local want = {}
	for rank, page in ipairs(extra) do
		local f = Bar(page)
		if f and Layout(f, page, rank) then
			want[page] = true
			f:Show()
		end
	end
	for page, f in pairs(frames) do
		if not want[page] then
			f:Hide()
			for _, b in pairs(f.buttons) do
				if b.pulse then SP:PulseVisualStop(b.pulse) end
			end
		end
	end
	-- (3.0.9.26) a button's totem may have changed, or a bar came or went: the totem bar's opacity pass again, and
	-- these bars' with it (Opacity, from its hook)
	if CB.extra or was then SP:UpdateTotemBarOpacity() end
	PaintAll()
	-- switched on or off: the Call flyout put away or back (and, with no flyout, the bar back on Elements)
	if (main ~= nil) ~= (was ~= nil) and SP.UpdateDropAllButton then SP:UpdateDropAllButton() end
end

Queue = function()
	if CB.queued then return end
	CB.queued = true
	C_Timer.After(0, Refresh)
end

-- the switches (Totem Bar > Style > Call Bars), out of a fight
function SP:SetCallBarTicked(page, on)
	if InCombatLockdown() or not self.opt then return false end
	local t = type(self.opt.callBarShown) == "table" and self.opt.callBarShown or {}
	if page ~= 1 then
		t[page] = on and true or nil
	elseif on then
		t[1] = nil
	else
		t[1] = false
	end
	self.opt.callBarShown = next(t) ~= nil and t or nil
	Refresh()
	-- (3.0.9.24) SP_Ancestors / SP_Spirits follow the switches (made while their bar is on)
	if self.UpdateSPMacros then self:UpdateSPMacros() end
	return true
end

-- Unlock UI: a box for each Call bar showing; moving it keeps the bar there, Reset puts it next to the totem bar again
function SP:SaveCallBarSpot(page)
	local f = frames[page]
	if InCombatLockdown() or not (f and f:IsShown()) then return end
	local rec = SpotNow(f)
	if not rec then return end
	self:EnsureProfileTable("display")
	local d = self.opt.display
	d.callBarSpots = d.callBarSpots or {}
	d.callBarSpots[page] = rec
	PlaceAt(f, rec)
	Queue()   -- (its flyouts open the way its new spot wants)
end

function SP:ResetCallBarSpot(page)
	local spots = Spots()
	if spots then
		spots[page] = nil
		if not next(spots) then self.opt.display.callBarSpots = nil end
	end
	Refresh()
end

-- (the owner, 12-05: "I TOLD YOU I WANT THE USER TO BE ABLE TO PLACE THEM FUCKING INDEPENDANTLY") Unlock UI makes a box
-- only for a module in the preview registry (SetMasterUnlock): each Call bar is one, by its frame
if SP.RegisterPreview and SP.PreviewRegistry then
	for page = 2, 3 do
		if not SP.PreviewRegistry["callbar" .. page] then
			SP:RegisterPreview("callbar" .. page, { frame = "ShamanPowerCallBar" .. page })
		end
	end
end
if SP.UnlockModules then
	for page = 2, 3 do   -- (Elements is the totem bar whenever it is ticked: the first Call)
		table.insert(SP.UnlockModules, {
			key = "callbar" .. page, label = NAMES[page],
			enabled = function()
				local f = frames[page]
				return (CB.extra ~= nil and f ~= nil and f:IsShown()) and true or false
			end,
			frames = function()
				local f = frames[page]
				if CB.extra and f and f:IsShown() then return { f } end
				return {}
			end,
			save = function() SP:SaveCallBarSpot(page) end,
			reset = function() SP:ResetCallBarSpot(page) end,
		})
	end
end

-- what moves the bars: the totem bar laid out, styled, dressed or keyed again, a Call's totems changed (Totem Bar >
-- Bar, a loadout, Blizzard's bar), a Call learned, a fight's end
for _, name in ipairs({ "UpdateMiniTotemBar", "UpdateLayout", "UpdateTotemBarFrame", "ApplySkin", "UpdateDropAllButton",
	"UpdateButtonKeybindText", "RefreshIconShapes", "ThemePaintTotemBorders", "UpdateTotemProgressBarPositions",
	"ApplyDurationBarOpacity", "SetTotemBarStyle", "ApplyDroppedTotems", "WriteTotemSet", "SetCallTotem",
	"SyncBoundLoadout", "ApplyEarlyCallPicks" }) do
	if type(SP[name]) == "function" then
		hooksecurefunc(SP, name, function()
			if SP.opt and (SP:CallBarTicked(2) or SP:CallBarTicked(3) or CB.main) then Queue() end
		end)
	end
end
-- the flyouts' settings (Totem Bar > Bar and Clicks): on or off, the clicks, size, order, which totems, a rank
for _, name in ipairs({ "UpdateTotemFlyoutEnabled", "UpdateFlyoutClickBehavior", "ApplyTotemFlyoutButtonSize", "SetFlyoutOrder",
	"RecreateTotemFlyouts", "RebuildTotemFlyout", "RefreshTotemCasts" }) do
	if type(SP[name]) == "function" then
		hooksecurefunc(SP, name, function()
			if CB.extra then Queue() end
		end)
	end
end
-- their opacity (Flyout Opacity, and the bar's fade), at once
if type(SP.UpdateTotemFlyoutOpacity) == "function" then
	hooksecurefunc(SP, "UpdateTotemFlyoutOpacity", function()
		if not CB.extra then return end
		local a = (SP.opt.totemFlyoutOpacity or 1) * SP:TotemFlyoutFadeMultiplier()
		for _, f in pairs(frames) do
			for _, b in pairs(f.buttons) do
				for _, fb in pairs(b.spHolder and b.spHolder.spButtons or {}) do fb:SetAlpha(a) end
			end
		end
	end)
end
-- the times: with the totem bar's own (its loop runs while a totem is down)
if type(SP.UpdateTotemProgressBars) == "function" then hooksecurefunc(SP, "UpdateTotemProgressBars", PaintAll) end
-- the pulse: the totem bar's pass (UpdatePulseGlow, Earth, Fire and Water) leaves another Call's totem to its bar, and
-- that bar's button pulses here (as the totem bar's: its Pulse Bar and Pulse Flash, Show Pulse On)
if type(SP.UpdatePulseGlow) == "function" then
	hooksecurefunc(SP, "UpdatePulseGlow", function(_, element, data, start)
		local extra = CB.extra
		if not extra then return end
		local shows = not (SP.SecondBarShows and not SP:SecondBarShows("pulse"))
		for _, page in ipairs(extra) do
			local f = frames[page]
			local b = f and f.buttons[element]
			local o = b and b.pulse
			if o then
				local mine = false
				if data and start and shows and f:IsShown() and b:IsShown() and b.spSpell then
					local have, name = SP:GetElementTotemInfo(element)
					mine = (have and not isSecret(have) and Matches(name, b.spSpell)) and true or false
				end
				if mine then
					local barOff
					barOff, o._noFlash = SP:PulsePartsOff(data)
					o._noBar = barOff
					local age = SP:PulseVisualSync(o, start, data.interval, GetTime())
					SP:PulseVisualText(o, data.interval - (age % data.interval), (not barOff and SP.opt.pulseTimeDisplay) or "none")
				else
					SP:PulseVisualStop(o)
				end
			end
		end
	end)
end
if type(SP.UpdatePulseBarPositions) == "function" then
	hooksecurefunc(SP, "UpdatePulseBarPositions", function() EachPulse(function(o) SP:PositionPulseWipe(o) end) end)
end
if type(SP.RepaintPulseBarColors) == "function" then
	hooksecurefunc(SP, "RepaintPulseBarColors", function() EachPulse(function(o, e) SP:ThemePaintPulse(o, e) end) end)
end
-- a theme or a color changed one element's duration bar: the Call bars' too
if type(SP.ThemePaintDurationBars) == "function" then
	hooksecurefunc(SP, "ThemePaintDurationBars", function()
		if CB.extra then Queue() end
	end)
end

-- (3.0.9.26, Draqone on Discord 12-20) the totem bar's opacity rules and Dark Icons, on these bars at once (alpha and
-- a texture: in a fight too). UpdateTotemBarVisibility: a fade rule out of a fight sets the bar's buttons itself.
for _, name in ipairs({ "UpdateTotemBarOpacity", "UpdateTotemBarVisibility" }) do
	if type(SP[name]) == "function" then hooksecurefunc(SP, name, Opacity) end
end
if type(SP.ApplyIconDark) == "function" then
	hooksecurefunc(SP, "ApplyIconDark", function()
		for _, f in pairs(frames) do Darken(f) end
	end)
end
-- (3.0.9.26, A158-A160) one per click: each bar's Drop All icon follows your casts (the totem bar's own pass), and starts
-- over with the game's sequence on a death
if type(SP.DropAllOwnCast) == "function" then hooksecurefunc(SP, "DropAllOwnCast", function(_, spellID) OwnCast(spellID) end) end
if type(SP.OnDropAllSequenceReset) == "function" then hooksecurefunc(SP, "OnDropAllSequenceReset", StartOver) end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
events:RegisterEvent("PLAYER_TOTEM_UPDATE")
events:SetScript("OnEvent", function(_, event)
	if not SP.opt then return end
	if event == "PLAYER_TOTEM_UPDATE" then
		PaintAll()
	elseif event == "PLAYER_REGEN_ENABLED" then
		StartOver()   -- (3.0.9.26) one per click: the game starts each sequence over when a fight ends (reset=combat)
		-- the flyout picks made in the fight, saved now (the helpers already put them on the buttons and in the game)
		local picks = CB.picks
		CB.picks = nil
		if picks then
			for page, t in pairs(picks) do
				for element, idx in pairs(t) do SP:SetCallTotem(page, element, idx) end
			end
		end
		if CB.pending or picks then Queue() end
	elseif SP:CallBarTicked(2) or SP:CallBarTicked(3) or CB.main then
		Queue()
	end
end)
