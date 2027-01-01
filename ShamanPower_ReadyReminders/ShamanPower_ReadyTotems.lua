-- ============================================================================
-- ShamanPower Ready Reminders: totems (3.0.9.26, the owner's ask; mockups A153-A155)
-- Every totem is a built-in reminder, one per totem (not per rank), after the spells: Earth, Fire, Water, Air, each
-- element in the totem bar's own order (Totems In The Flyouts). Off to start: none shows until you turn it on. Learned,
-- a respec or a level up: on the page and on screen as the spells are (not learned yet: dark on the page).
-- While the totem is down its icon shows the seconds it has left (Time Left in its menu). Its Show says what follows:
--   While It's Down                     the icon goes with the totem
--   While It's Down, Then Its Cooldown  (a totem with a cooldown, and its default there) dimmed, its cooldown counting
--                                       down, then gone; a cooldown already over by then: gone with the totem
--   Always (Dim When It's Not Down)     always there, dimmed while the totem isn't down (its cooldown on it if one runs)
-- When It Runs Out: the moment the totem is gone (its time up, or destroyed) its Sound plays, and its Effect shows where
-- the icon stays on screen. A Totemic Recall, your own right-click, a totem dropped over it, your death, a flight or a
-- loading screen are not "runs out": nothing plays. Nothing plays at a login or a reload either.
-- The totem is read as the totem bar reads it (ShamanPower:GetElementTotemInfo: the game's answer, or in a fight on
-- WoW: Forever the model built from your own casts, plain numbers either way; a hidden answer keeps the last one); its
-- cooldown the way a spell's is (the game's flags and duration objects on WoW: Forever: R.totemCooldown and
-- drawCooldown in the Ready Reminders file). It runs in that file's pass: nothing runs while no totem reminder is on,
-- and the number ticks only while a shown totem is down or cooling.
-- ============================================================================

local SP = ShamanPower
if not SP then return end
local API = SP.ReadyTotemAPI   -- the Ready Reminders file's own helpers (it loads first, shamans only)
if not API then return end

local IconOpt, color = API.IconOpt, API.color
local secret = issecretvalue or function() return false end
local GONE_WAIT = 0.5   -- seconds: a totem gone before its time waits this long for a recall's or a drop's word

local T = { of = {}, list = {}, cd = {}, worldAt = 0 }
SP.ReadyTotems = T

local function stateOf(f)
	local st = T.of[f]
	if not st then
		st = {}
		T.of[f] = st
		f.totemSt = st
	end
	return st
end

-- ---------------------------------------------------------------------------
-- The entries: every totem in the totem bar's lists (a totem this game doesn't have is left out by the Ready Reminders
-- file's own check, as a spell is)
-- ---------------------------------------------------------------------------
-- its name as the spells' are named on this page: the spell's own ("Magma Totem"; the game's words in another language)
local function totemName(element, idx, id)
	local short = SP.TotemNames and SP.TotemNames[element] and SP.TotemNames[element][idx]
	local full = short and (short:find("Totem", 1, true) and short or (short .. " Totem")) or nil
	return SPCompat.SpellLabel(id, full) or SPCompat.SpellName(id) or full or "Totem"
end

do
	for element = 1, 4 do
		local set = SP.Totems and SP.Totems[element]
		if type(set) == "table" then
			local idxs = {}
			for idx, id in pairs(set) do
				if type(idx) == "number" and type(id) == "number" then idxs[#idxs + 1] = idx end
			end
			table.sort(idxs)
			for _, idx in ipairs(idxs) do
				local id = set[idx]
				-- the key: "totem" and the totem's first rank (no spell's key starts so, a Custom Reminder's is "custom...")
				local e = { key = "totem" .. id, name = totemName(element, idx, id), ids = { id }, def = false,
					totem = { element = element, index = idx }, order = 2000 + element * 100 + idx }
				if API.add(e) then T.list[#T.list + 1] = e end
			end
		end
	end
end

-- each element's totems in the totem bar's order (the player's Totems In The Flyouts, else the game's)
local orderScratch, orderRank = {}, {}   -- (reused: SPELLS_CHANGED comes often)
function T.Order()
	local scratch, moved = orderScratch, false
	T.optSeen = SP.opt   -- (the profile this order was read for: T.Fresh)
	for element = 1, 4 do
		local rank = orderRank
		wipe(rank)
		if SP.FlyoutOrder then
			local ok, order = pcall(SP.FlyoutOrder, SP, element, scratch)
			if ok and type(order) == "table" then
				for i, idx in ipairs(order) do rank[idx] = i end
			end
		end
		for _, e in ipairs(T.list) do
			local t = e.totem
			if t.element == element then
				local o = 2000 + element * 100 + (rank[t.index] or (50 + t.index))
				if e.order ~= o then e.order = o; moved = true end
			end
		end
	end
	if moved then API.changed() end   -- (only a real change: the page and the layouts told)
end

-- (Then Its Cooldown is offered only for these) a totem with a cooldown of its own, from the game's spell data
function T.HasCooldown(e)
	local v = T.cd[e.key]
	if v ~= nil then return v end
	local id = e.ids[1]
	if not (type(id) == "number" and GetSpellBaseCooldown) then return false end
	local ok, ms = pcall(GetSpellBaseCooldown, id)
	-- only a real answer is kept (no answer yet, or a hidden one: asked again next time)
	if not (ok and type(ms) == "number" and not secret(ms)) then return false end
	v = ms > 2500   -- (2.5 s or less: the global cooldown only)
	T.cd[e.key] = v
	return v
end
function T.Forget() wipe(T.cd) end

-- its Show: "down" | "cooldown" | "always"; unset: Then Its Cooldown for a totem with a cooldown, else While It's Down
function T.Show(e)
	local v = IconOpt(e, "totemShow")
	if v == "always" or v == "down" then return v end
	if T.HasCooldown(e) then return "cooldown" end
	return "down"
end

-- ---------------------------------------------------------------------------
-- The totem: down (true, start, duration: plain numbers) or not; a hidden answer keeps the last one
-- ---------------------------------------------------------------------------
local function readDown(e, st, now)
	local el = e.totem.element
	local have, name, start, dur, _, slot = SP:GetElementTotemInfo(el)
	if secret(have) or secret(name) or secret(start) or secret(dur) or secret(slot) then return st.down, st.start, st.dur end
	local down = false
	if have and type(start) == "number" and type(dur) == "number" and dur > 0 and start + dur > now then
		local idx = SP.GetActiveTotemIndex and SP:GetActiveTotemIndex(el)
		down = idx ~= nil and idx == e.totem.index
	end
	if down then
		st.down, st.start, st.dur, st.slot = true, start, dur, slot
	else
		st.down, st.start, st.dur = false, nil, nil
	end
	return st.down, st.start, st.dur
end

-- WoW's own red (each game's RED_FONT_COLOR), read once
local function redRGB()
	local c = T.red
	if not c then
		local g = rawget(_G, "RED_FONT_COLOR")
		if type(g) == "table" and type(g.r) == "number" then c = { g.r, g.g, g.b } else c = { 1, 0.1, 0.1 } end
		T.red = c
	end
	return c[1], c[2], c[3]
end

-- Countdown Colors' White / Yellow / Red preset: its n-th color (1: more than half left, 2: half and under, 3: under a quarter)
local WYR_FALLBACK = { { 1, 1, 1 }, { 1, 1, 0.1 }, { 1, 0.1, 0.1 } }
function T.WyrColor(n)
	for _, p in ipairs(SP.COUNTDOWN_PRESETS or {}) do
		if p[1] == "wyr" and type(p[3]) == "table" and p[3][n] then return p[3][n] end
	end
	return WYR_FALLBACK[n] or WYR_FALLBACK[1]
end

-- the number while the totem is down: its text built only when it changes, its color only when that changes
local function paintNumber(f, e, st, left, dur)
	if IconOpt(e, "totemTime") == false then
		if f.countShown ~= nil then f.count:SetText(""); f.countShown = nil end
		return
	end
	local tenths = tonumber(IconOpt(e, "totemTenths")) or 3
	local key
	if tenths > 0 and left < tenths then key = -1 - math.floor(left * 10)   -- (tenths of a second: 2.4)
	elseif left >= 60 then key = 100000 + math.ceil(left / 60)              -- (minutes: 2m)
	elseif tenths > 0 then key = math.floor(left)                            -- (whole seconds down to the tenths: 3, then 2.9)
	else key = math.ceil(left) end                                           -- (whole seconds to the end: 1, then gone)
	if f.countShown ~= "totem" or st.txtKey ~= key then
		local s
		if key < 0 then s = string.format("%.1f", (-1 - key) / 10)
		elseif key >= 100000 then s = string.format("%dm", key - 100000)
		else s = tostring(key) end
		f.count:SetText(s)
		f.countShown, st.txtKey = "totem", key
	end
	local red = tonumber(IconOpt(e, "totemRed")) or 5
	local ck
	if red > 0 and left <= red then
		ck = "red"
	else
		local how = IconOpt(e, "totemColor") or "fade"
		if how == "white" or how == "own" then
			ck = how
		elseif SP.CountdownOn and SP:CountdownOn("ready", "buff") then
			ck = SP:CountdownBucket(left, dur, "buff")   -- (Buff Timers on for Ready Reminders: those colors)
		else
			-- Changes As It Runs Out: white, then yellow, then red (Countdown Colors' White / Yellow / Red, by the same bands)
			local share = (dur and dur > 0) and left / dur or 1
			ck = (share > (SP.COUNTDOWN_HALF or 0.5)) and -1 or (share > (SP.COUNTDOWN_LAST or 0.25)) and -2 or -3
		end
	end
	if st.ck ~= ck then
		st.ck = ck
		local r, g, b = 1, 1, 1
		if ck == "red" then r, g, b = redRGB()
		elseif ck == "own" then r, g, b = color(IconOpt(e, "totemColorOwn"), 1, 1, 1)
		elseif type(ck) == "number" and ck < 0 then
			local c = T.WyrColor(-ck)
			r, g, b = c[1], c[2], c[3]
		elseif type(ck) == "number" and SP.CountdownColorN then r, g, b = SP:CountdownColorN(ck, "buff") end
		f.count:SetTextColor(r, g, b)
		f.count.spCdBucket = nil   -- (ours: Countdown Colors leave it alone)
	end
end

-- the Progress Bar while the totem is down: the time it has left. WoW: Forever: the game drains it from a duration
-- object of ours (one per icon, set once per drop); Anniversary: its value each pass
local function paintBar(f, e, st, left, dur, start)
	local bs = IconOpt(e, "barStyle") or "none"
	if bs == "none" then
		if f.bar:IsShown() then f.bar:Hide() end
		return
	end
	local D = C_DurationUtil
	local Enum_ = rawget(_G, "Enum")
	local Dir = Enum_ and Enum_.StatusBarTimerDirection
	local bound = false
	if API.engineOn() and D and D.CreateDuration and f.bar.SetTimerDuration and Dir and Dir.RemainingTime then
		if st.barStart == start then
			bound = true
		else
			if not st.dur0 then local ok, d = pcall(D.CreateDuration); st.dur0 = ok and d or false end
			if st.dur0 and pcall(st.dur0.SetTimeFromStart, st.dur0, start, dur) then
				local interp = Enum_.StatusBarInterpolation and Enum_.StatusBarInterpolation.Immediate
				bound = pcall(f.bar.SetTimerDuration, f.bar, st.dur0, interp, Dir.RemainingTime) and true or false
			end
			st.barStart = bound and start or nil
		end
	end
	if not bound then f.bar:SetValue(math.max(0, math.min(1, left / dur))) end
	if not f.bar:IsShown() then f.bar:Show() end
end

local function paintDown(f, e, st, left, dur, start)
	local a = IconOpt(e, "opacity") or 1
	local want = a * (f.fade or 1)
	if st.alpha ~= want then f:SetAlpha(want); st.alpha = want end
	f.fadeBase = a
	paintNumber(f, e, st, left, dur)
	paintBar(f, e, st, left, dur, start)
end

-- out of the down look: the number back to plain white for the cooldown's own (its colors are Countdown Colors')
local function leaveDown(f, st)
	f.count:SetTextColor(1, 1, 1)
	f.count.spCdBucket = nil
	st.ck, st.txtKey, st.barStart, st.alpha = nil, nil, nil, nil
end

-- the cooldown's parts off (Always, the cooldown over: the dim look alone)
local function clearCooling(f)
	f.cooldown:Hide(); f.overlay:Hide()
	if f.engineSheet then f.engineSheet:Hide() end
	SP:ReadyUnbindCount(f)
	f.count:SetText(""); f.countShown = nil
	f.ecdOn, f.ecdDur, f.readyDur, f.readyDurStart = nil, nil, nil, nil
	if f.bar:IsShown() then f.bar:Hide() end
	API.mouseBack(f)
end

local function hide(f, st)
	if f:IsShown() then
		API.stopGlowPulse(f)
		f:Hide()
	end
	f.totemFx = nil
	st.phase = nil
	f.gridReady = false
end

-- ---------------------------------------------------------------------------
-- When It Runs Out
-- ---------------------------------------------------------------------------
local function moment(f, st)
	if (f.fade or 1) < 1 then return end   -- (faded out of a fight: quiet, as every reminder is)
	local now = GetTime()
	if now - (T.worldAt or 0) < 3 then return end   -- (a loading screen takes totems)
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end
	if UnitOnTaxi and UnitOnTaxi("player") then return end
	API.readySound(f)
	f.totemFx = true                 -- its Effect, where the icon stays on screen (setReady, below)
	f.glowSpent, f.glowAt = nil, nil -- (Glow For (Seconds) counts from now)
	-- a moment: the effect (glow, pulse or both) ends after Glow For's seconds (3 to start; 0: while the icon stays up).
	-- It is never played again for the same run-out (a /reload, a loading screen: first sight, nothing plays)
	local secs = tonumber(IconOpt(f.entry, "glowFor")) or 0
	st.fxAt = now
	if secs > 0 then
		C_Timer.After(secs, function()
			if st.fxAt ~= now then return end   -- (a newer moment, or dropped again meanwhile)
			st.fxAt = nil
			if f.totemFx then f.totemFx = nil; API.stopGlowPulse(f) end
		end)
	end
	SP.readyWake = true
end

-- a totem gone before its time: after GONE_WAIT, a Totemic Recall, your own right-click or a totem of that element
-- down again (dropped over it, or the same one again) is not "runs out"
local function verdict(f)
	local st = T.of[f]
	local at = st and st.goneAt
	if not at then return end
	st.goneAt = nil
	if st.down then return end
	local recall = SP._totemRecallAt
	if recall and at - recall < 2 then return end
	local dismissed = st.goneSlot and SP._totemDismissedAt and SP._totemDismissedAt[st.goneSlot]
	if dismissed and at - dismissed < 2 then return end
	local have = SP:GetElementTotemInfo(f.entry.totem.element)
	if not secret(have) and have then return end
	moment(f, st)
end

-- ---------------------------------------------------------------------------
-- What the Ready Reminders file calls
-- ---------------------------------------------------------------------------
-- each pass, while the reminder is on (and placed). true: a number is ticking (the passes keep coming)
function T.Pass(f, now)
	local e = f.entry
	local st = stateOf(f)
	if not f:IsShown() then st.phase = nil end   -- (hidden, Move the Icons, a preview: the next look drawn whole)
	local down, start, dur = readDown(e, st, now)
	if down then
		st.lastEnd, st.lastSlot, st.goneAt, st.fxAt = start + dur, st.slot, nil, nil
		f.totemFx = nil
		if st.phase ~= "down" then
			st.phase = "down"
			API.setReady(f, true)   -- bright, the cooldown's parts off (a totem down plays no Effect: setReady knows)
			leaveDown(f, st)
			st.alpha = nil
		end
		paintDown(f, e, st, start + dur - now, dur, start)
		if not f:IsShown() then f:Show() end
		f.gridReady = true
		st.was = true
		return true
	end
	if st.was == true then
		-- gone: by the clock (its time was up) at once; before its time, a moment later (the word of a recall, your own
		-- right-click or a drop over it can trail the slot's update)
		if st.lastEnd and now >= st.lastEnd - 0.5 then
			moment(f, st)
		else
			st.goneAt, st.goneSlot = now, st.lastSlot
			if not st.verdictFn then st.verdictFn = function() verdict(f) end end
			C_Timer.After(GONE_WAIT, st.verdictFn)
		end
	end
	st.was = false
	local show = T.Show(e)
	if show == "down" then hide(f, st) return false end
	local cooling, cs, cdur, rem = API.cooldown(f, e, now)
	if cooling then
		if st.phase ~= "cool" then
			if st.phase == "down" then leaveDown(f, st) end
			st.phase = "cool"
		end
		if not f:IsShown() then f:Show() end
		API.drawCooldown(f, cs, cdur, rem)   -- dimmed as While It's Not Down sets it, its countdown, its sweep
		f.gridReady = true
		return true
	end
	if show == "always" then
		if st.phase ~= "dim" then
			if st.phase == "down" then leaveDown(f, st) end
			st.phase = "dim"
			clearCooling(f)
		end
		API.setReady(f, false)   -- dimmed (its Effect while it has just run out: f.totemFx)
		if not f:IsShown() then f:Show() end
		f.gridReady = true
		return false
	end
	hide(f, st)   -- (Then Its Cooldown, the cooldown over)
	return false
end

-- off screen (switched off, Only In Combat out of a fight, the module off): first sight again when it comes back
function T.Idle(f)
	local st = f and T.of[f]
	if st then st.was, st.phase, st.goneAt = nil, nil, nil end
	if f then f.totemFx = nil end
end

-- any setting, a theme, an import: the look drawn whole on the next pass
function T.Appearance(f)
	local st = T.of[f]
	if st then st.phase, st.ck, st.txtKey, st.barStart, st.alpha = nil, nil, nil, nil, nil end
end

-- the previews, the setup tour and Unlock UI: as if the totem were down, its time left counting (t: seconds)
function T.Demo(f, t)
	local st = stateOf(f)
	local dur = 20
	local left = dur - (t % dur)
	if st.phase ~= "demo" then
		st.phase = "demo"
		API.setReady(f, true)
		leaveDown(f, st)
	end
	paintDown(f, f.entry, st, left, dur, GetTime() - (dur - left))
	API.mouseBack(f)
	f.gridReady = true
end

-- ---------------------------------------------------------------------------
-- Events: a loading screen (first sight again), spells learned (a cooldown, names), the totem bar's order
-- ---------------------------------------------------------------------------
T.ev = CreateFrame("Frame")
T.ev:RegisterEvent("PLAYER_LOGIN")
T.ev:RegisterEvent("PLAYER_ENTERING_WORLD")
T.ev:RegisterEvent("PLAYER_LEAVING_WORLD")   -- (a loading screen starting: its slot updates may come before it ends)
T.ev:RegisterEvent("SPELLS_CHANGED")
T.ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEAVING_WORLD" then
		T.worldAt = GetTime()
		for _, st in pairs(T.of) do st.was, st.goneAt = nil, nil end
		return
	end
	if event == "PLAYER_LOGIN" then
		for _, e in ipairs(T.list) do e.name = totemName(e.totem.element, e.totem.index, e.ids[1]) end
	elseif not (SP.ReadyRemindersEnabled and SP.ReadyRemindersEnabled()) then
		T.stale = true   -- (Ready Reminders off: nothing to do until it's on; the order is read again then)
		return
	end
	T.Forget()
	T.Order()
end)
-- spells changed while Ready Reminders was off: read again where the order is used (the pass, the page's list), however
-- it came back on (its switch, /spready on, the setup tour, a profile, an import)
-- (a profile switch, copy, import or reset brings its own Totems In The Flyouts: a new SP.opt, so read again too)
function T.Fresh()
	if (T.stale or T.optSeen ~= SP.opt) and SP.ReadyRemindersEnabled and SP.ReadyRemindersEnabled() then
		T.stale, T.optSeen = nil, SP.opt
		T.Forget()
		T.Order()
	end
end
if hooksecurefunc and type(SP.SetFlyoutOrder) == "function" then hooksecurefunc(SP, "SetFlyoutOrder", function() T.Order() end) end
-- Countdown Colors changed (Appearance > Colors & Borders): the numbers take the new Buff Timers colors
if hooksecurefunc and type(SP.ReadyCountdownChanged) == "function" then
	hooksecurefunc(SP, "ReadyCountdownChanged", function() for _, st in pairs(T.of) do st.ck = nil end end)
end

-- the settings preview borrows each totem turned on (the ones off stay out of its layout)
do
	local reg = SP.PreviewRegistry and SP.PreviewRegistry.readyreminders
	if reg and type(reg.frames) == "table" then
		for _, e in ipairs(T.list) do
			reg.frames[#reg.frames + 1] = function()
				if not (SP.ReadyReminderUsable(e) and SP.ReadyReminderOn(e)) then return nil end
				return SP.readyReminderFrames[e.key] or SP:CreateReadyReminderFrame(e)
			end
		end
	end
end

-- Theme (Appearance > Themes, spot mod.readyreminders): each totem's cooldown Sweep Direction, as every reminder's,
-- and its Time Left's Your Own Color ("default": the shared one; a color: this totem's own)
if SP.ThemeSpotSettings then
	local entries = {}
	for _, e in ipairs(T.list) do
		local key = e.key
		entries[#entries + 1] = { key = "sweepDirection." .. key, label = e.name .. " Sweep Direction",
			get = function() return SP:ReadyReminderOwnOpt(key, "sweepDirection") or "default" end,
			set = function(v)
				if v == "default" then SP:ReadyReminderSetIconOpt(key, "sweepDirection", nil)
				elseif v == "top" or v == "bottom" then SP:ReadyReminderSetIconOpt(key, "sweepDirection", v) end
			end }
		entries[#entries + 1] = { key = "totemColorOwn." .. key, label = e.name .. " Time Left Color",
			mayBeColor = true,
			get = function()
				local c = SP:ReadyReminderOwnOpt(key, "totemColorOwn")
				if type(c) ~= "table" then return "default" end
				local r, g, b = color(c, 1, 1, 1)
				return { r = r, g = g, b = b }
			end,
			set = function(v)
				if v == "default" then SP:ReadyReminderSetIconOpt(key, "totemColorOwn", nil)
				elseif type(v) == "table" then
					SP:ReadyReminderSetIconOpt(key, "totemColorOwn", { r = v.r or v[1], g = v.g or v[2], b = v.b or v[3] })
				end
			end }
	end
	SP:ThemeSpotSettings("mod.readyreminders", entries)
end

-- the support code's line
function T.Diag()
	local on, shown = 0, 0
	for _, e in ipairs(T.list) do
		if SP.ReadyReminderOn(e) then on = on + 1 end
		local f = SP.readyReminderFrames and SP.readyReminderFrames[e.key]
		if f and f:IsShown() then shown = shown + 1 end
	end
	return string.format("totems=%d on=%d shown=%d", #T.list, on, shown)
end
