-- client: both
-- (3.0.9.22, Angus on Discord: "Can it announce in /say chat through the add on as well?"; the owner: "grounding
-- only, lets make a special setting just for groundings") Expiring Alerts, Air Totems' menu, When a Totem Is
-- Destroyed: Announce Grounding in /say (the owner's name, 12-06). Off to start. On: a Grounding Totem gone before its time says "Grounding
-- Totem used!" in /say inside instances, in group chat outside them, nothing solo; never for another totem; with
-- the chat locked only you are told. Not in the other elements' menus.
local SP = ShamanPower
local ea = ShamanPowerExpiringAlertsDB
check("Expiring Alerts is loaded", SP.ExpiringAlertsLoaded == true and type(ea) == "table")
if not (SP.ExpiringAlertsLoaded and SP.GroundingSay and SP.TotemDestroyedAlert) then finish() return end
local gName, _, gIcon = GetSpellInfo(8177)
if not gName then skip("no Grounding Totem in this client's spell data") end

local keep = { inst = IsInInstance, inGroup = IsInGroup, inRaid = IsInRaid, send = C_ChatInfo.SendChatMessage,
	lock = C_ChatInfo.InChatMessagingLockdown, totems = ea.totems, own = ea.alertOwn, enabled = ea.enabled }
ea.enabled = true
ea.totems = { enabled = true, destroyed = true, air = true }
ea.alertOwn = nil
local inside, group, locked = true, false, false
IsInInstance = function() return inside, inside and "party" or "none" end
IsInGroup = function(cat) if cat == LE_PARTY_CATEGORY_INSTANCE then return false end return group end
IsInRaid = function() return false end
local sent = {}
C_ChatInfo.SendChatMessage = function(msg, channel) sent[#sent + 1] = { msg = msg, channel = channel } end
C_ChatInfo.InChatMessagingLockdown = function() return locked end
local said = {}
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, msg, ...) said[#said + 1] = tostring(msg) return add(self, msg, ...) end
__sim.advance(3)   -- (past the alerts' settling in)

local AIR = { 0.6, 0.8, 1 }
local function gone(name, icon)
	SP:TotemDestroyedAlert(name, AIR, 4, icon)
	__sim.advance(0.6)   -- (past the one-of-each guard)
end

-- the menu: Air Totems only
local function sub(items, text) for _, x in ipairs(items or {}) do if x.text == text and not x.label then return x end end end
local row = SP.ExpiringAlertsRow
local function line(key, element)
	local menu = row and row.def.menu({ key = key, kind = "totem", element = element, name = key })
	local d = sub(menu, "When a Totem Is Destroyed")
	return d and d.sub and sub(d.sub(), "Announce Grounding in /say")
end
local L = line("air", 4)
check("Air Totems: When a Totem Is Destroyed > Announce Grounding in /say", L ~= nil)
check("Fire Totems: not there (Grounding only)", line("fire", 2) == nil)
check("off to start", L and select(1, L.value()) == "Off")
checkEq("off: nothing said", (function() gone(gName, gIcon) return #sent end)(), 0)

-- on, through the menu
local on = L and sub(L.sub(), "On")
if on then on.onClick() end
check("turned on: saved", ea.totems.groundingSay == true)
check("turned on: the line says On", L and select(1, L.value()) == "On")

-- in a dungeon: /say
gone(gName, gIcon)
check("Grounding destroyed in a dungeon: said in /say", #sent == 1 and sent[1].channel == "SAY", sent[1] and sent[1].channel)
checkEq("what it says", sent[1] and sent[1].msg, gName .. " used!")

-- another air totem: nothing
local wName, _, wIcon = GetSpellInfo(8512)
gone(wName or "Windfury Totem", wIcon)
checkEq("Windfury Totem destroyed: nothing said", #sent, 1)

-- a totem the game gives no name (WoW: Forever): known by its picture
gone("", gIcon)
check("no name, Grounding's picture: still said", #sent == 2 and sent[2].msg == gName .. " used!", sent[2] and sent[2].msg)

-- outside an instance: the game blocks addon /say, so the group's chat; solo nothing
inside, group = false, true
gone(gName, gIcon)
check("outside, in a party: said in party chat", #sent == 3 and sent[3].channel == "PARTY", sent[3] and sent[3].channel)
group = false
gone(gName, gIcon)
checkEq("outside, on your own: nothing sent", #sent, 3)

-- the chat locked (WoW: Forever's boss fights): nothing sent, only you told
inside, locked = true, true
local n = #said
gone(gName, gIcon)
checkEq("chat locked: nothing sent", #sent, 3)
local told
for i = n + 1, #said do if said[i]:find("used: the game locks chat", 1, true) then told = true end end
check("chat locked: you're told in your own chat", told == true)
locked = false

-- WoW: Forever in a fight: the core's own record says it went
if SP.OnShadowTotemGone then
	SP:OnShadowTotemGone(4, { name = gName, icon = gIcon, slot = 4 }, "destroyed")
	__sim.advance(0.6)
	check("in a fight (the core's record): said", #sent == 4 and sent[4].channel == "SAY")
end

-- Show Alert off for Air: nothing at all, as the rest of When a Totem Is Destroyed
ea.totems.destroyed = false
gone(gName, gIcon)
checkEq("Show Alert off: nothing said", #sent, SP.OnShadowTotemGone and 4 or 3)
ea.totems.destroyed = true

-- off again
local off = L and sub(L.sub(), "Off")
if off then off.onClick() end
local before = #sent
gone(gName, gIcon)
checkEq("off again: nothing said", #sent, before)

-- Reset This Page puts it back off
ea.totems.groundingSay = true
if SP.ExpiringAlertsResetPage then
	SP.ExpiringAlertsResetPage(SP)
	check("Reset This Page: off again", ea.totems.groundingSay == false)
end

IsInInstance, IsInGroup, IsInRaid = keep.inst, keep.inGroup, keep.inRaid
C_ChatInfo.SendChatMessage, C_ChatInfo.InChatMessagingLockdown = keep.send, keep.lock
DEFAULT_CHAT_FRAME.AddMessage = add
ea.totems, ea.alertOwn, ea.enabled = keep.totems, keep.own, keep.enabled
finish()
