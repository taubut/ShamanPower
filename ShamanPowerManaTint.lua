-- ============================================================================
-- Mana tint: a totem or cooldown you cannot afford right now is tinted, the way
-- Blizzard's action bars show it (opt.manaTint, off by default; the colour is
-- opt.manaTintColor). Event-driven: the game says when a spell's usability
-- changes (SPELL_UPDATE_USABLE), and the buttons are re-checked then and when
-- their spells change. Nothing runs while nothing changes.
-- ============================================================================

local SP = ShamanPower
if not SP then return end
if select(2, UnitClass("player")) ~= "SHAMAN" then return end

local secret = issecretvalue or function() return false end
local IsSpellUsable = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell

SP.MANA_TINT_DEFAULT = { r = 0.45, g = 0.45, b = 1.0 }   -- Blizzard's "not enough mana" blue

-- The buttons cast by name, which is the highest rank known, while the spell
-- IDs they carry are rank 1: ask about the name, or a button you cannot afford
-- at your rank stays untinted while rank 1 is still affordable. A spell whose
-- name the client cannot read (an encrypted row on Forever) is asked about
-- by its ID, as before. (GetSpellInfo by ID is cached per ID on Forever, so
-- this makes no garbage.)
local function castName(spellID)
	return spellID and (GetSpellInfo(spellID) or spellID) or nil
end
-- (3.0.9.17) a totem with a rank picked (its right-click menu): asked about that rank, by its spell ID
local function totemCast(spellID)
	local rankID = spellID and SPCompat.TotemPickedRank and SPCompat.TotemPickedRank(spellID)
	return rankID or castName(spellID)
end

-- true = not enough mana, false = can cast, nil = unknown (hidden in combat) or no spell
local function lacksMana(spell)
	if not spell or not IsSpellUsable then return nil end
	local ok, usable, noMana = pcall(IsSpellUsable, spell)
	if not ok or secret(usable) or secret(noMana) then return nil end
	return noMana and true or false
end

-- colour one icon; tinted[icon] remembers which icons we coloured and why ("mana" / "range"), so turning
-- the option off (or getting the mana back, or the target coming in range) restores exactly those.
-- (3.0.9.24) red: the totem bar's Out of Range tint (below); not enough mana wins over it
local tinted = setmetatable({}, { __mode = "k" })
SP.RANGE_TINT_COLOR = { r = 1, g = 0.32, b = 0.32 }
local function paint(icon, spell, on, red)
	if not icon then return end
	local noMana = on and lacksMana(spell)
	if noMana then
		local c = SP.opt.manaTintColor or SP.MANA_TINT_DEFAULT
		icon:SetVertexColor(c.r or 0.45, c.g or 0.45, c.b or 1)
		tinted[icon] = "mana"
	elseif red then
		local c = SP.RANGE_TINT_COLOR
		icon:SetVertexColor(c.r, c.g, c.b)
		tinted[icon] = "range"
	elseif tinted[icon] == "range" or noMana == false or not on then
		if tinted[icon] then icon:SetVertexColor(1, 1, 1); tinted[icon] = nil end
	end
	-- nil (hidden right now): leave the icon as it is until the game says more
end

function SP:UpdateManaTint()
	if not self.opt then return end
	local on = self.opt.manaTint == true
	local red = self._rangeTintRed == true   -- (3.0.9.24) the target past Lightning Bolt's range
	-- (3.0.9.24) Drop All too, for the range tint (it has no one spell to afford)
	paint((_G.ShamanPowerAutoDropAll and _G.ShamanPowerAutoDropAll.icon) or _G["ShamanPowerAutoDropAllIcon"], nil, on, red)
	-- the totem bar: each element's assigned totem (a flyout pick made in this fight first)
	for element = 1, 4 do
		local idx = self:AssignedIndex(element)
		local spell = totemCast(idx and idx > 0 and self:GetTotemSpell(element, idx) or nil)
		local btn = self.totemButtons and self.totemButtons[element]
		paint(btn and btn.icon, spell, on, red)
		paint(_G["ShamanPowerAutoTotem" .. element .. "Icon"], spell, on, red)
		-- that element's flyout
		local flyout = self.totemFlyouts and self.totemFlyouts[element]
		if flyout and flyout.buttons then
			for _, fb in ipairs(flyout.buttons) do paint(fb.icon, totemCast(fb.spellID), on) end
		end
		-- (3.0.9.9) Totem Rows with Keep Flyouts on Main Totem Bar: the rows are copies, buttons of their own
		local copies = self.RowsCopies and self:RowsCopies(element)
		if copies then
			for _, c in ipairs(copies) do paint(c.icon, totemCast(c.spellID), on) end
		end
	end
	-- the cooldown bar
	if self.cooldownButtons then
		for i = 1, #self.cooldownButtons do
			local b = self.cooldownButtons[i]
			paint(b and b.icon, b and castName(b.spellID), on)
		end
	end
end

local f = CreateFrame("Frame")
if SPCompat and SPCompat.StressRegister then SPCompat.StressRegister(f, "Mana Tint") end
f:RegisterEvent("SPELL_UPDATE_USABLE")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("PLAYER_TOTEM_UPDATE")
f:SetScript("OnEvent", function()
	if SP:IsOff() then return end   -- switched off: the buttons are down (re-tinted by ButtonsUpdate on switch-on)
	if SP.opt and (SP.opt.manaTint == true or next(tinted)) then SP:UpdateManaTint() end
end)

-- (3.0.9.24, Trevan on Discord: "I don't really know at what range I should drop totems so melee are in range... use
-- lightning bolt, who has same range") Tint Red When Your Target Is Out of Range (opt.rangeTint, off to start): the
-- totem bar and Drop All turn red while an enemy target is past Lightning Bolt's range (30 yards), so your totems
-- won't reach the melee around it. Asked of the game a few times a second, only while the switch is on and you have
-- an enemy targeted; a range the game hides (a secret) changes nothing.
local LIGHTNING_BOLT = 403
function SP:RangeTintOut()
	if not (self.opt and self.opt.rangeTint == true) or self:IsOff() then return false end
	if not (UnitExists("target") and UnitCanAttack("player", "target")) or UnitIsDeadOrGhost("target") then return false end
	local name = GetSpellInfo(LIGHTNING_BOLT)
	local inRange = (C_Spell and C_Spell.IsSpellInRange) or rawget(_G, "IsSpellInRange")
	if not (name and inRange) then return false end
	local ok, r = pcall(inRange, name, "target")
	if not ok or secret(r) then return nil end   -- (hidden: unknown, the tint stays as it is)
	return r == false or r == 0
end
local rangeFrame = CreateFrame("Frame")
local rangeWait = 0
function SP:UpdateRangeTint()
	local out = self:RangeTintOut()
	if out == nil then return end
	if (self._rangeTintRed == true) ~= out then
		self._rangeTintRed = out or nil
		self:UpdateManaTint()
	end
	local watch = self.opt and self.opt.rangeTint == true and not self:IsOff() and UnitExists("target")
	rangeFrame:SetShown(watch and true or false)
end
rangeFrame:Hide()
rangeFrame:SetScript("OnUpdate", function(_, el)
	rangeWait = rangeWait - el
	if rangeWait > 0 then return end
	rangeWait = 0.2
	SP:UpdateRangeTint()
end)
rangeFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
rangeFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
rangeFrame:SetScript("OnEvent", function() SP:UpdateRangeTint() end)

-- the buttons' spells change with assignments and rebuilt bars
for _, name in ipairs({ "ButtonsUpdate", "UpdateDynamicTotemIcons", "RecreateCooldownBar" }) do
	if type(SP[name]) == "function" then
		hooksecurefunc(SP, name, function()
			if SP.opt and (SP.opt.manaTint == true or SP._rangeTintRed) and not SP:IsOff() then SP:UpdateManaTint() end
		end)
	end
end

-- Settings: Appearance > Colors & Borders > Low-Mana Tint (ShamanPowerAppearancePage.lua names the rows there)
do
	local sec = SP.options and SP.options.args.fluffy and SP.options.args.fluffy.args.button_tints_section
	if sec and sec.args then
		sec.args.manaTint = {
			order = 50, type = "toggle", name = "Tint Totems You Cannot Afford", width = "full",
			desc = "Color a totem or cooldown button blue while you do not have the mana for it, like Blizzard's action bars."
				.. " Changes the moment your mana crosses the cost.",
			get = function() return SP.opt.manaTint == true end,
			set = function(_, v) SP.opt.manaTint = v or nil; SP:UpdateManaTint() end,
		}
		sec.args.manaTintColor = {
			order = 51, type = "color", name = "Tint Color",
			disabled = function() return SP.opt.manaTint ~= true end,
			get = function() local c = SP.opt.manaTintColor or SP.MANA_TINT_DEFAULT; return c.r, c.g, c.b end,
			set = function(_, r, g, b) SP.opt.manaTintColor = { r = r, g = g, b = b }; SP:UpdateManaTint() end,
		}
		-- (3.0.9.24, Trevan) off to start
		sec.args.rangeTint = {
			order = 52, type = "toggle", name = "Tint Red When Your Target Is Out of Range", width = "full",
			desc = "The totem bar and Drop All turn red while your enemy target is past Lightning Bolt's range (30 yards)."
				.. " Your totems won't reach the melee around it from there.",
			get = function() return SP.opt.rangeTint == true end,
			set = function(_, v) SP.opt.rangeTint = v or nil; SP._rangeTintRed = nil; SP:UpdateManaTint(); SP:UpdateRangeTint() end,
		}
	end
end
