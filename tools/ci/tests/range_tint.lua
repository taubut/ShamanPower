-- client: both
-- (3.0.9.24, Trevan on Discord: "I don't really know at what range I should drop totems so melee are in range... use
-- lightning bolt, who has same range"; the owner's pick: tint the whole totem bar red) Appearance > Colors & Borders >
-- Out of Range Tint: Tint Red When Your Target Is Out of Range (off to start). The totem bar and Drop All turn red while
-- an enemy target is past Lightning Bolt's range; Low-Mana Tint wins over it on a totem you can't afford.
local SP = ShamanPower
if not (SP.UpdateRangeTint and SP.RangeTintOut) then skip("no range tint here") end
local o = SP.opt
local keep = { tint = o.rangeTint, mana = o.manaTint, exists = UnitExists, attack = UnitCanAttack, dead = UnitIsDeadOrGhost,
	c = C_Spell and C_Spell.IsSpellInRange, g = rawget(_G, "IsSpellInRange"), usable = C_Spell and C_Spell.IsSpellUsable,
	gusable = rawget(_G, "IsUsableSpell") }
local target, inRange = true, true
UnitExists = function(u) if u == "target" then return target end return keep.exists(u) end
UnitCanAttack = function() return true end
UnitIsDeadOrGhost = function(u) if u == "target" then return false end return keep.dead(u) end
local function rangeFn(spell, unit) if unit ~= "target" then return nil end return inRange end
if C_Spell then C_Spell.IsSpellInRange = rangeFn end
IsSpellInRange = function(s, u) local r = rangeFn(s, u); if r == nil then return nil end return r and 1 or 0 end

local btn = SP.totemButtons[1]
local drop = _G.ShamanPowerAutoDropAll
local function red(icon) local r, g = icon:GetVertexColor(); return r > 0.9 and g < 0.5 end
local function white(icon) local r, g, b = icon:GetVertexColor(); return r > 0.99 and g > 0.99 and b > 0.99 end

-- the switch
local row = SP.options.args.fluffy.args.button_tints_section and SP.options.args.fluffy.args.button_tints_section.args.rangeTint
check("the switch is on Appearance > Colors & Borders", row ~= nil and row.name == "Tint Red When Your Target Is Out of Range")
check("off to start", o.rangeTint ~= true)

-- off: nothing turns red even out of range
inRange = false
SP:UpdateRangeTint()
check("off, target out of range: no red", white(btn.icon))

-- on
row.set(nil, true)
check("on, target out of range: the totem button red", red(btn.icon))
check("on, target out of range: Drop All red", drop and (drop.icon or _G.ShamanPowerAutoDropAllIcon) and red(drop.icon or _G.ShamanPowerAutoDropAllIcon))
inRange = true
SP:UpdateRangeTint()
check("in range: back to white", white(btn.icon))
inRange = false
SP:UpdateRangeTint()
check("out again: red", red(btn.icon))
target = false
SP:UpdateRangeTint()
check("no target: white", white(btn.icon))
target = true

-- a range the game hides: left as it is
SP:UpdateRangeTint()
if __sim.secret and SPCompat.FOREVER then   -- (Anniversary hides nothing)
	inRange = __sim.secret(false)
	SP:UpdateRangeTint()
	check("hidden range: no change (still red)", red(btn.icon))
	inRange = false
end

-- Low-Mana Tint wins on a totem you can't afford
o.manaTint = true
local A = __sim.A
for sid in pairs(A.spells) do A.noMana[sid] = true end   -- (every spell: not enough mana, as mana_tint_rows.lua)
SP:UpdateManaTint()
local r, g, b = btn.icon:GetVertexColor()
check("not enough mana and out of range: the mana tint wins", b > 0.9 and r < 0.6, string.format("%.2f %.2f %.2f", r, g, b))
for sid in pairs(A.noMana) do A.noMana[sid] = nil end
o.manaTint = keep.mana

row.set(nil, false)
SP:UpdateManaTint()
check("off again: white", white(btn.icon))
check("off again: nothing saved", o.rangeTint == nil)

UnitExists, UnitCanAttack, UnitIsDeadOrGhost = keep.exists, keep.attack, keep.dead
if C_Spell then C_Spell.IsSpellInRange, C_Spell.IsSpellUsable = keep.c, keep.usable end
IsSpellInRange, IsUsableSpell = keep.g, keep.gusable
SP._rangeTintRed = nil
SP:UpdateManaTint()
finish()
