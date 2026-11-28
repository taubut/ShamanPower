-- client: both
-- regime: aurasounds
-- (3.0.9.20) A shield's sound plays only while its alert is on in Expiring Alerts (its icon lit): a
-- grayed-out icon is silent, as a totem's is (a player: "I have shield charges section off, and expiring
-- alerts the shields are disabled, but I'm still hearing it?"; the owner: "when an icon is GREYED OUT...
-- turn the sound off too"). The sound setting itself is kept and comes back with the icon. WoW: Forever:
-- the game's registration for that shield goes and comes back with the icon, and ShamanPower's own play
-- (Shield Sound Volume below 100) follows it too. Anniversary: ShamanPower's own UNIT_AURA path.
local SP = ShamanPower
local W, A = __sim.W, __sim.A
local FOREVER = SPCompat.FOREVER
local o = SP.opt
local ea = ShamanPowerExpiringAlertsDB
check("Expiring Alerts is loaded", SP.ExpiringAlertsLoaded == true and type(ea) == "table")
check("its alert on / off is here", type(SP.SetExpiringAlertOn) == "function" and type(SP.ExpiringAlertOn) == "function")

local SETS = {}
for _, set in ipairs(SP.ShieldAuraSets) do
	if set.name == "Lightning Shield" then SETS[1] = set elseif set.name == "Water Shield" then SETS[2] = set end
end
check("both shields' ranks are here", SETS[1] ~= nil and SETS[2] ~= nil)
local IDS = { {}, {} }
for kind = 1, 2 do for _, id in ipairs(SETS[kind].ids) do IDS[kind][id] = true end end

-- as set in game: the sound on, one shared sound for every shield; Expiring Alerts and both shield alerts on
if type(ea.shields) ~= "table" then ea.shields = {} end
local keep = { enabled = ea.enabled, lightning = ea.shields.lightning, water = ea.shields.water, group = ea.shields.enabled }
o.shieldDropSound = true
for _, k in ipairs({ "shieldDropSoundLS", "shieldDropSoundWS", "shieldDropSoundES" }) do o[k] = nil end
o.shieldSoundVolume = nil
ea.enabled = true
local function alert(key, on)
	SP:SetExpiringAlertOn(key, on)
	__sim.advance(0.1)
end
alert("LS", true)
alert("WS", true)

local played = 0
local play = SP.PlaySoundWithVolume
SP.PlaySoundWithVolume = function() played = played + 1 end

W.fireEvent("PLAYER_ENTERING_WORLD")
__sim.advance(0.1)

if FOREVER then
	local function gameSound(kind)
		for _, r in pairs(A.auraSounds or {}) do if IDS[kind][r.spellID] then return true end end
		return false
	end
	check("both alerts on: the game plays Lightning Shield's drop", gameSound(1))
	check("both alerts on: and Water Shield's", gameSound(2))
	alert("LS", false)
	check("Lightning Shield's icon grayed out: its game sound is gone", not gameSound(1))
	check("Water Shield's stays", gameSound(2))
	check("the sound setting itself is kept", SP:ShieldSoundOn(1) == true)
	alert("LS", true)
	check("icon lit again: the game plays it again", gameSound(1))
	alert("LS", false)
	alert("WS", false)
	check("both grayed out: no game sound for either", not gameSound(1) and not gameSound(2))
	alert("LS", true)
	alert("WS", true)
	check("both lit again: both back", gameSound(1) and gameSound(2))

	-- Shield Sound Volume below 100: ShamanPower plays it, from the Cooldown Manager's word
	local hookHas = SP.ShieldHookHas
	SP.ShieldHookHas = function() return true end
	SP:SetShieldSoundVolume(40)
	local function hookDrop(kind)
		local n = played
		SP:ShieldSoundHook(kind, false)
		__sim.advance(1.5)   -- (past the one-sound-per-drop throttle too)
		return played - n
	end
	checkEq("Shield Sound Volume 40, alert on: ShamanPower plays the drop", hookDrop(1), 1)
	alert("LS", false)
	checkEq("40, icon grayed out: no sound", hookDrop(1), 0)
	checkEq("40: Water Shield's alert still on, its drop plays", hookDrop(2), 1)
	alert("LS", true)
	checkEq("40, icon lit again: it plays again", hookDrop(1), 1)
	SP:SetShieldSoundVolume(nil)
	SP.ShieldHookHas = hookHas
else
	-- your shields, as the game answers out of combat
	local on, inst = { false, false }, { 100, 200 }
	local get = C_UnitAuras.GetPlayerAuraBySpellID
	C_UnitAuras.GetPlayerAuraBySpellID = function(id)
		for kind = 1, 2 do
			if IDS[kind][id] then
				if not on[kind] then return nil end
				return { auraInstanceID = inst[kind], spellId = SETS[kind].ids[1], name = SETS[kind].name }
			end
		end
		return get and get(id)
	end
	local function putOn(kind)
		inst[kind] = inst[kind] + 1
		on[kind] = true
		W.fireEvent("UNIT_AURA", "player",
			{ addedAuras = { { auraInstanceID = inst[kind], spellId = SETS[kind].ids[1], name = SETS[kind].name } } })
		__sim.advance(0.3)
	end
	local function drop(kind)
		played = 0
		on[kind] = false
		W.fireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { inst[kind] } })
		__sim.advance(1.5)   -- (past the one-second throttle too)
		return played
	end
	putOn(1)
	checkEq("alert on: Lightning Shield's drop plays its sound", drop(1), 1)
	alert("LS", false)
	putOn(1)
	checkEq("icon grayed out: no sound when it drops", drop(1), 0)
	check("the sound setting itself is kept", SP:ShieldSoundOn(1) == true)
	putOn(2)
	checkEq("Water Shield's alert still on: its drop plays", drop(2), 1)
	alert("LS", true)
	putOn(1)
	checkEq("icon lit again: the sound plays again", drop(1), 1)
	C_UnitAuras.GetPlayerAuraBySpellID = get
end

-- put back
SP.PlaySoundWithVolume = play
ea.enabled = keep.enabled
ea.shields.lightning, ea.shields.water, ea.shields.enabled = keep.lightning, keep.water, keep.group
o.shieldDropSound = nil
SP:UpdateShieldSounds()
finish()
