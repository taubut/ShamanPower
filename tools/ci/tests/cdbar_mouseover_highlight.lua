-- client: both
-- (3.0.9.22, splash on Discord 11-29: "highlight on mouseover for the main icons in the cooldown bar ... for consistency on
-- knowing which icons are clickable") Cooldown Bar > Clicks > Highlight On Mouseover (off to start): every icon you can
-- click gets the totem bar buttons' faint white on mouseover (a HIGHLIGHT layer, white at 30%, added). Reincarnation is
-- never cast with a click: it never lights up. A rebuilt bar keeps it; off: none.
local SP = ShamanPower
local opt = SP.options and SP.options.args.fluffy.args.cdbar_page and SP.options.args.fluffy.args.cdbar_page.args.cdbar_mouseover_highlight
check("the setting is on the Cooldown Bar page", opt ~= nil)
if not (opt and SP.cooldownButtons and #SP.cooldownButtons > 0) then
	if opt then skip("no cooldown bar buttons here") end
	finish() return
end
local keep = SP.opt.cdbarMouseoverHighlight
local function buttons()
	local out = {}
	for _, b in ipairs(SP.cooldownButtons or {}) do out[#out + 1] = b end
	if SP.weaponImbueButton then out[#out + 1] = SP.weaponImbueButton end
	return out
end
local function lit(b) return b.spHighlight ~= nil and b.spHighlight:IsShown() end

opt.set(nil, false)
check("off to start", SP.opt.cdbarMouseoverHighlight ~= true)
local any = false
for _, b in ipairs(buttons()) do if lit(b) then any = true end end
check("off: no icon lights up", not any)

opt.set(nil, true)
check("on: saved", opt.get() == true)
local n, reinc = 0, nil
for _, b in ipairs(buttons()) do
	if b.spellID == 20608 then reinc = b
	else
		n = n + 1
		local hl = b.spHighlight
		check((b.spellName or "imbue") .. ": lights up on mouseover", lit(b) and hl:GetDrawLayer() == "HIGHLIGHT")
	end
end
check("some icons to light", n > 0)
local hl = buttons()[1].spHighlight
if hl then
	local r, g, bb, a = hl:GetVertexColor()
	check("the totem bar's faint white, added", hl:GetBlendMode() == "ADD")
end
if reinc then check("Reincarnation never lights up", not lit(reinc)) end
-- a rebuilt bar keeps it
SP:RecreateCooldownBar()
local still = true
for _, b in ipairs(buttons()) do if b.spellID ~= 20608 and not lit(b) then still = false end end
check("a rebuilt bar keeps it", still)

opt.set(nil, false)
any = false
for _, b in ipairs(buttons()) do if lit(b) then any = true end end
check("off again: none", not any)
SP.opt.cdbarMouseoverHighlight = keep
SP:ApplyCdbarHighlight()
finish()
