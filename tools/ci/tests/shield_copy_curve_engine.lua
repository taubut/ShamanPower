-- client: forever
-- regime: secrets
-- regime: gameparts
-- (3.0.9.26, the review's S5; built on the reviewer's engine check) WoW: Forever, where the game draws the charges in a
-- fight: Show a Second Copy (killerstroke) has its own game layer, parented to the copy, apart from the shield's; and
-- Orb Curve (f8) gives the game's copy one slot per orb, each lined up (within 1 px) with the orb the addon draws out of
-- a fight, in each place the bar can sit, shown by the game from that many charges. The gameparts regime refuses what
-- the game refuses on its aura buttons: nothing here may trip it.
local SP = ShamanPower
if not (SP.CreateShieldChargeDisplays and SP.EnsureShieldChargeEngine and SP.ShieldChargeCopyFrameOf) then skip("no Shield Charges here") end
check("the secret regime is on", SPCompat.secretsRegime == true)
SP:EnsureProfileTable("shieldChargeDisplay")
if not (SP.shieldChargeFrames and SP.shieldChargeFrames.player) then SP:CreateShieldChargeDisplays() end
local f = SP.shieldChargeFrames.player
local LS = {}
for _, id in ipairs(SP.ShieldAuraSets[1].ids) do LS[id] = true end
local KN = SPCompat.KnowsSpellID
SPCompat.KnowsSpellID = function(id) if LS[id] then return true end return KN(id) end
__sim.W.fireEvent("SPELLS_CHANGED")

-- the second copy: a game layer of its own
SP:SetShieldOpt("LS", "enabled", true)
SP:SetShieldOpt("LS", "icon", true)
SP:SetShieldOpt("LS", "bar", true)
SP:SetShieldOpt("LS", "look", "glow")
SP:SetShieldOpt("LS", "number", false)
SP:SetShieldOpt("LS", "show", "always")
SP:SetShieldOpt("LS", "copy", true)
SP:SetShieldOpt("LS", "copyScale", 1.5)
SP:UpdateShieldChargeDisplays()
local c = SP:ShieldChargeCopyFrameOf(1)
check("the copy is made", c ~= nil)
SP:EnsureShieldChargeEngine(f, "player", 1)
if c then SP:EnsureShieldChargeEngine(c, "player", 1.5) end
check("the shield has a game layer", f.engine ~= nil)
check("the copy has its own, on the copy", c ~= nil and c.engine ~= nil and c.engine ~= f.engine and c.engine:GetParent() == c)
SP:SetShieldOpt("LS", "copy", nil)

-- Orb Curve: one game slot per orb, on the addon's own orbs
local function switches(engine)
	local out = {}
	local function walk(fr)
		for _, ch in ipairs({ fr:GetChildren() }) do
			if ch.GetObjectType and ch:GetObjectType() == "StatusBar" then
				local lo, hi = ch:GetMinMaxValues()
				if hi == lo + 1 then out[#out + 1] = ch end
			end
			walk(ch)
		end
	end
	if engine then walk(engine) end
	return out
end
for _, case in ipairs({ { nil, nil, "glow" }, { "right", nil, "glow" }, { "right", true, "storm" }, { "above", nil, "storm" },
	{ "left", true, "glow" } }) do
	local name = tostring(case[1] or "below") .. (case[2] and " + Mirror" or "") .. ", " .. case[3]
	SP:SetShieldOpt("LS", "look", case[3])
	SP:SetShieldOpt("LS", "direction", case[1])
	SP:SetShieldOpt("LS", "mirror", case[2])
	SP:SetShieldOpt("LS", "curve", 0.5)
	SP:EnsureShieldChargeEngine(f, "player", 1)
	SP:UpdateShieldChargeDisplays()
	local cb = f.chargeBars and f.chargeBars[1]
	local cv = cb and cb.spCurve
	check(name .. ": the addon's curve on", cv ~= nil and cv.on)
	local sws = switches(f.engine)
	checkEq(name .. ": one game switch per orb", #sws, 3)
	if cv and cv.on then
		local bx, by = cb:GetCenter()
		local lined = true
		for _, b in ipairs(sws) do
			local i = (b:GetMinMaxValues())
			local sx, sy = b:GetCenter()
			if not (sx and bx and math.abs((sx - bx) - cv.x[i]) < 1 and math.abs((sy - by) - cv.y[i]) < 1) then lined = false end
		end
		check(name .. ": each game orb on the addon's (within 1 px)", lined)
	end
	__sim.auraApplications(2)
	local shown = {}
	for _, b in ipairs(sws) do shown[(b:GetMinMaxValues())] = b:IsShown() end
	check(name .. ": 2 charges: orbs 1 and 2 shown, 3 not", shown[1] and shown[2] and not shown[3])
	__sim.auraApplications(3)
end

-- put back
SP:ResetShield("LS")
SPCompat.KnowsSpellID = KN
__sim.W.fireEvent("SPELLS_CHANGED")
finish()
