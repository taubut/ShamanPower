-- ============================================================================
-- Bar textures: one place that decides what the bar fills ShamanPower draws
-- look like (totem duration bars, cooldown bar progress, pulse sweeps, other
-- small bars). The companion of ShamanPowerFonts.lua.
--
-- A bar fill is set through SP:SetSPBarColor(tex, area, r, g, b, a) instead of
-- tex:SetColorTexture(r, g, b, a). With no texture chosen that is exactly the
-- old flat colour call; with one chosen, the LibSharedMedia statusbar texture is
-- tinted with the same colour. A StatusBar goes through
-- SP:SetSPStatusBarTexture(bar, area, defaultPath). Every call is remembered
-- (weak keys), so changing the texture restyles everything without a reload.
--
-- Compact's lines keep their own setting (Mode & Twisting > Compact > Line
-- Texture); "Apply This Look Everywhere" writes that one too.
-- ============================================================================

local SP = ShamanPower
if not SP then return end

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)

SP.TEXTURE_AREAS = {
	{ key = "duration", label = "Totem Duration Bars", desc = "The bars that run down under your totems, on pop-outs, Grid and Blizzard's bar." },
	{ key = "cooldown", label = "Cooldown Bar",        desc = "The progress bars on the cooldown bar and the weapon imbue bars." },
	{ key = "pulse",    label = "Pulse Sweeps",        desc = "The sweep that shows a totem's next pulse (Tremor, Poison Cleansing ...) and Totem Plates' pulse bar." },
	{ key = "other",    label = "Ready Reminders Bars",          desc = "Ready Reminders' cooldown bar." },
	{ key = "shieldcharges", label = "Shield Charge Bars", desc = "Shield Charges' charge bar and the cooldown bar's Shield Charge Bar. Their own texture: they never follow Bar Texture." },
}

-- Settings (AceDB profile):
--   opt.barTexture             LibSharedMedia statusbar name, or nil = as designed
--   opt.barTextureAreas[key]   a name for one area
-- 3.0.8: Lightning / Water / Earth Shield each have their own Charge Bar Texture and
-- Gradient (Shield Charges, each shield's menu): the areas "shieldchargesLS" / "WS" /
-- "ES", kept in opt.shieldChargeDisplay (barTexture<S>, chargeGradient<S> and its
-- Direction / Color1 / Color2 / Fade). "shieldcharges" stays the cooldown bar's
-- Shield Charge Bar's own (opt.barTextureAreas.shieldcharges, opt.chargeGradient*).
local SHIELD_AREA = { shieldchargesLS = "LS", shieldchargesWS = "WS", shieldchargesES = "ES" }
local SHIELD_GRAD = { shieldchargesLS = "chargeGradientLS", shieldchargesWS = "chargeGradientWS", shieldchargesES = "chargeGradientES" }
local SHIELD_TEX = { shieldchargesLS = "barTextureLS", shieldchargesWS = "barTextureWS", shieldchargesES = "barTextureES" }
local function shieldStore()
	local o = SP.opt
	local s = o and o.shieldChargeDisplay
	return type(s) == "table" and s or nil
end
local function texturePath(name)
	if not name or not LSM then return nil end
	return LSM:Fetch("statusbar", name, true)
end

-- The texture path for an area, or nil = the call site's own design.
function SP:TextureFor(area)
	local o = self.opt
	if not o then return nil end
	local per = area and o.barTextureAreas and o.barTextureAreas[area]
	if SHIELD_TEX[area] then local sc = shieldStore(); per = sc and sc[SHIELD_TEX[area]] or nil end
	-- Shield Charges are their own thing: their bars never follow Bar Texture
	local own = (area == "shieldcharges") or SHIELD_AREA[area] ~= nil
	local name = per
	if not own then name = per or o.barTexture end
	-- a texture being hovered in the settings list, shown without saving it
	-- ("__default" previews the design for the main row, the main texture for an area)
	local pv = SP._texPreview
	if pv then
		if pv.area == area then
			if pv.name ~= "__default" then name = pv.name elseif own then name = nil else name = o.barTexture end
		elseif pv.area == "all" and not per and not own then
			if pv.name == "__default" then name = nil else name = pv.name end
		end
	end
	return texturePath(name)
end

-- Gradients (Appearance > Themes > Shapes & Textures, and each part's page; Miska's
-- request). Bars: opt.barGradient; outlines: opt.outlineGradient. Each is nil
-- (flat, today's), "shade", "glass", "two" (Two-Tone) or "fade" (Fade Out), with
-- <prefix>Color1 (nil = the part's own color), <prefix>Color2 (Two-Tone's second,
-- WoW gold by default) and <prefix>Fade (Fade Out's end opacity, 15% by default).
-- SetGradient takes color objects: two are reused, so painting makes no tables.
SP.GRADIENTS = {
	{ key = "default", label = "Flat (default)" },
	{ key = "shade",   label = "Shade" },
	{ key = "glass",   label = "Glass" },
	{ key = "two",     label = "Two-Tone" },
	{ key = "fade",    label = "Fade Out" },
}
local GOLD = { r = 1, g = 0.82, b = 0 }
local gradA, gradB
local function gradColors()
	if not gradA and CreateColor then gradA, gradB = CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 1) end
	return gradA, gradB
end
local function mixc(v, to, t) return v + (to - v) * t end
-- the start / end colors of a gradient on a part colored r, g, b, a:
-- "along" runs the length of a bar (or top to bottom of an outline), "across" its width
local function gradientEnds(kind, prefix, r, g, b, a, src)
	local o = src or SP.opt
	if kind == "shade" then
		return "along", r * 0.45, g * 0.45, b * 0.45, a, r, g, b, a
	elseif kind == "glass" then
		return "across", r * 0.4, g * 0.4, b * 0.4, a, mixc(r, 1, 0.55), mixc(g, 1, 0.55), mixc(b, 1, 0.55), a
	elseif kind == "two" then
		local c1, c2 = o[prefix .. "Color1"], o[prefix .. "Color2"] or GOLD
		local r1, g1, b1 = r, g, b
		if type(c1) == "table" then r1, g1, b1 = c1.r or r, c1.g or g, c1.b or b end
		return "along", r1, g1, b1, a, c2.r or 1, c2.g or 0.82, c2.b or 0, a
	elseif kind == "fade" then
		local f = o[prefix .. "Fade"]
		if f == nil then f = 0.15 end
		return "along", r, g, b, a, r, g, b, a * f
	end
	return nil
end
-- Gradient Direction (opt.barGradientDirection / opt.outlineGradientDirection):
-- where the gradient starts on screen. nil = the style's own way (bars: along the
-- bar; outlines: top to bottom). [2] = the start sits at SetGradient's max end
-- (the right, or the top), so the two colors swap.
local GRAD_DIRS = { ttb = { "VERTICAL", true }, btt = { "VERTICAL", false }, ltr = { "HORIZONTAL", false }, rtl = { "HORIZONTAL", true } }
function SP:GradientDirectionValues(field)
	local v = { default = (field == "outlineGradient") and "Top to Bottom (default)" or "Along the Bar (default)" }
	local order = { "default" }
	for _, d in ipairs({ { "ttb", "Top to Bottom" }, { "btt", "Bottom to Top" }, { "ltr", "Left to Right" }, { "rtl", "Right to Left" } }) do
		if not (field == "outlineGradient" and d[1] == "ttb") then v[d[1]] = d[2]; order[#order + 1] = d[1] end
	end
	return v, order
end
-- Each kind of bar (a TEXTURE_AREAS key) has its own direction:
-- opt.barGradientDirections[area]; nil = Along the Bar. The first build had one
-- direction for every bar (opt.barGradientDirection): it still counts until a
-- bar gets its own, then it is copied onto each.
function SP:BarGradientDirection(area)
	local o = self.opt
	local d = o and o.barGradientDirections
	return (d and d[area]) or (o and o.barGradientDirection) or "default"
end
function SP:SetBarGradientDirection(area, v)
	local o = self.opt
	if not o then return end
	if o.barGradientDirection then
		o.barGradientDirections = o.barGradientDirections or {}
		for _, a in ipairs(SP.TEXTURE_AREAS) do
			if o.barGradientDirections[a.key] == nil then o.barGradientDirections[a.key] = o.barGradientDirection end
		end
		o.barGradientDirection = nil
	end
	if v == "default" then v = nil end
	if v then
		o.barGradientDirections = o.barGradientDirections or {}
		o.barGradientDirections[area] = v
	elseif o.barGradientDirections then
		o.barGradientDirections[area] = nil
	end
	self:RefreshGradients()
end
-- The gradient style for a kind of bar. Shield Charges are their own thing:
-- their bars (Shield Charges' and the cooldown bar's Shield Charge Bar) take
-- Charge Bar Gradient (opt.chargeGradient*), never Bar Gradient.
local function barKind(area)
	if area == "shieldcharges" then return SP.opt and SP.opt.chargeGradient end
	if SHIELD_GRAD[area] then local sc = shieldStore(); return sc and sc[SHIELD_GRAD[area]] or nil end
	return SP.opt and SP.opt.barGradient
end
-- a bar fill's gradient as numbers (3.0.9.26, split out of paintBarGradient for Orb Curve's own orbs): way, the
-- SetGradient orientation, then its min-side and max-side colors (r1, g1, b1, a1, r2, g2, b2, a2); nil: no gradient
local function barGradientEnds(r, g, b, a, vertical, kindOverride, area)
	local o = SP.opt
	local kind = kindOverride or barKind(area)
	local charge = (area == "shieldcharges")
	local shieldPrefix = SHIELD_GRAD[area]   -- one shield's own gradient (its values in opt.shieldChargeDisplay)
	local sc = shieldPrefix and shieldStore() or nil
	local way, r1, g1, b1, a1, r2, g2, b2, a2
	if shieldPrefix then
		way, r1, g1, b1, a1, r2, g2, b2, a2 = gradientEnds(kind, shieldPrefix, r, g, b, a or 1, sc or {})
	else
		way, r1, g1, b1, a1, r2, g2, b2, a2 = gradientEnds(kind, charge and "chargeGradient" or "barGradient", r, g, b, a or 1)
	end
	if not way then return nil end
	local dir
	if shieldPrefix then
		dir = sc and GRAD_DIRS[sc[shieldPrefix .. "Direction"]] or nil
	elseif o and charge then
		dir = GRAD_DIRS[o.chargeGradientDirection]
	elseif o then
		local dirs = o.barGradientDirections
		dir = GRAD_DIRS[(dirs and dirs[area or "other"]) or o.barGradientDirection]
	end
	local orient
	if dir then
		-- a picked direction: the start color on that side. Glass starts with its shine.
		if way == "across" then r1, g1, b1, a1, r2, g2, b2, a2 = r2, g2, b2, a2, r1, g1, b1, a1 end
		if dir[2] then r1, g1, b1, a1, r2, g2, b2, a2 = r2, g2, b2, a2, r1, g1, b1, a1 end
		orient = dir[1]
	elseif way == "along" then
		orient = vertical and "VERTICAL" or "HORIZONTAL"
	else
		orient = vertical and "HORIZONTAL" or "VERTICAL"
	end
	return way, orient, r1, g1, b1, a1, r2, g2, b2, a2
end
-- a bar fill: t colored r, g, b, a, the bar running left-right (vertical: bottom-top)
local function paintBarGradient(t, r, g, b, a, vertical, kindOverride, area)
	local way, orient, r1, g1, b1, a1, r2, g2, b2, a2 = barGradientEnds(r, g, b, a, vertical, kindOverride, area)
	local A, B = gradColors()
	if not way or not (A and t.SetGradient) then
		if t.spGrad then t.spGrad = nil; t:SetVertexColor(r, g, b, a or 1) end
		return false
	end
	A:SetRGBA(r1, g1, b1, a1); B:SetRGBA(r2, g2, b2, a2)
	t:SetGradient(orient, A, B)
	t.spGrad = true
	return true
end
SP.PaintBarGradient = function(_, t, r, g, b, a, vertical, kindOverride, area) return paintBarGradient(t, r, g, b, a, vertical, kindOverride, area) end
-- (3.0.9.26) the same gradient's ends for one kind of bar (area), as numbers: way, orientation, r1..a2 (nil: none)
SP.BarGradientEnds = function(_, area, r, g, b, a, vertical) return barGradientEnds(r, g, b, a, vertical, nil, area) end
-- the settings' preview cards: a gradient kind's two ends on a color (see gradientEnds)
function SP:GradientEnds(kind, prefix, r, g, b, a) return gradientEnds(kind, prefix, r, g, b, a or 1) end

-- an outline's four edges (top, bottom, left, right), colored r, g, b: top to bottom
-- ("along") or its lighter top ("glass"). Each edge a solid white texture tinted.
function SP:PaintOutlineEdges(top, bottom, left, right, r, g, b, a, kindOverride)
	local kind = kindOverride or (self.opt and self.opt.outlineGradient)
	a = a or 1
	local way, r1, g1, b1, a1, r2, g2, b2, a2 = gradientEnds(kind, "outlineGradient", r, g, b, a)
	local A, B = gradColors()
	if not way or not A then return false end
	-- top edge: the start color; bottom: the end; sides run between them (VERTICAL: min = bottom)
	if way == "across" then
		-- glass on an outline: its shine first (light at the top, dark at the bottom)
		r1, g1, b1, r2, g2, b2 = r2, g2, b2, r1, g1, b1
	end
	-- Gradient Direction: bottom to top / right to left start on the far side
	local dir = self.opt and self.opt.outlineGradientDirection
	if dir == "btt" or dir == "rtl" then r1, g1, b1, a1, r2, g2, b2, a2 = r2, g2, b2, a2, r1, g1, b1, a1 end
	if dir == "ltr" or dir == "rtl" then
		-- left edge: the start color; right: the end; top and bottom run between them (HORIZONTAL: min = left)
		if left then left:SetVertexColor(r1, g1, b1, a1); left.spGrad = true end
		if right then right:SetVertexColor(r2, g2, b2, a2); right.spGrad = true end
		A:SetRGBA(r1, g1, b1, a1); B:SetRGBA(r2, g2, b2, a2)
		if top and top.SetGradient then top:SetGradient("HORIZONTAL", A, B); top.spGrad = true end
		if bottom and bottom.SetGradient then bottom:SetGradient("HORIZONTAL", A, B); bottom.spGrad = true end
		return true
	end
	if top then top:SetVertexColor(r1, g1, b1, a1); top.spGrad = true end
	if bottom then bottom:SetVertexColor(r2, g2, b2, a2); bottom.spGrad = true end
	A:SetRGBA(r2, g2, b2, a2); B:SetRGBA(r1, g1, b1, a1)
	if left and left.SetGradient then left:SetGradient("VERTICAL", A, B); left.spGrad = true end
	if right and right.SetGradient then right:SetGradient("VERTICAL", A, B); right.spGrad = true end
	return true
end
-- a ring outline (a border that follows a Rounded / Circle icon): the Outline
-- Gradient over the whole ring, the same colors and direction as the edges
function SP:PaintOutlineRing(t, r, g, b, a)
	a = a or 1
	local way, r1, g1, b1, a1, r2, g2, b2, a2 = gradientEnds(self.opt and self.opt.outlineGradient, "outlineGradient", r, g, b, a)
	local A, B = gradColors()
	if not way or not (A and t.SetGradient) then
		t:SetVertexColor(r, g, b, a)
		t.spGrad = nil
		return false
	end
	if way == "across" then r1, g1, b1, r2, g2, b2 = r2, g2, b2, r1, g1, b1 end   -- glass: its shine first
	local dir = self.opt.outlineGradientDirection
	if dir == "btt" or dir == "rtl" then r1, g1, b1, a1, r2, g2, b2, a2 = r2, g2, b2, a2, r1, g1, b1, a1 end
	if dir == "ltr" or dir == "rtl" then
		A:SetRGBA(r1, g1, b1, a1); B:SetRGBA(r2, g2, b2, a2)   -- the start on the left
		t:SetGradient("HORIZONTAL", A, B)
	else
		A:SetRGBA(r2, g2, b2, a2); B:SetRGBA(r1, g1, b1, a1)   -- the start at the top (VERTICAL: min = bottom)
		t:SetGradient("VERTICAL", A, B)
	end
	t.spGrad = true
	return true
end
function SP:GradientValues()
	local v, order = {}, {}
	for _, s in ipairs(SP.GRADIENTS) do v[s.key] = s.label; order[#order + 1] = s.key end
	return v, order
end
-- a change of either gradient (or its colors / fade): every bar and outline repaints
function SP:RefreshGradients()
	self:RefreshTextures()
	if self.ShieldChargeStyleChanged then self:ShieldChargeStyleChanged() end   -- orbs draw their own fill
	if self.RepaintFrameEdges then self:RepaintFrameEdges() end
	if self.ThemePaintTotemBorders then self:ThemePaintTotemBorders() end
end
function SP:SetGradientField(field, value)
	if not self.opt then return end
	if value == "default" then value = nil end
	self.opt[field] = value
	self:RefreshGradients()
end

local registry = setmetatable({}, { __mode = "k" })
-- Bumped whenever TextureFor's answers can change; the per-area answer is cached
-- for the generation, so per-tick callers do one table read.
local gen = 0
local areaPath, areaGen = {}, {}
local function pathFor(area)
	local key = area or "other"
	if areaGen[key] ~= gen then areaPath[key] = SP:TextureFor(area) or false; areaGen[key] = gen end
	return areaPath[key] or nil
end

local function paintFill(t, path, r, g, b, a, area)
	local vertical = t:GetHeight() > t:GetWidth()
	if path then
		if t.spBarTex ~= path then t:SetTexture(path); t.spBarTex = path end
		if not paintBarGradient(t, r, g, b, a, vertical, nil, area) then t:SetVertexColor(r, g, b, a or 1) end
	elseif barKind(area) then
		-- a gradient on a flat bar: white, shaded by the gradient's own colors
		if t.spBarTex ~= "grad" then t:SetColorTexture(1, 1, 1, 1); t.spBarTex = "grad" end
		paintBarGradient(t, r, g, b, a, vertical, nil, area)
	else
		if t.spBarTex or t.spGrad then t:SetVertexColor(1, 1, 1, 1); t.spBarTex = nil; t.spGrad = nil end
		t:SetColorTexture(r, g, b, a)
	end
end

-- Drop-in for tex:SetColorTexture(r, g, b, a) on a bar fill.
function SP:SetSPBarColor(t, area, r, g, b, a)
	if not t then return end
	local rec = registry[t]
	if rec and rec.gen == gen and rec.area == area and rec.r == r and rec.g == g and rec.b == b and rec.a == a then
		return   -- nothing changed since the last paint
	end
	if not rec then rec = { kind = "fill" }; registry[t] = rec end
	rec.area, rec.r, rec.g, rec.b, rec.a, rec.gen = area, r, g, b, a, gen
	paintFill(t, pathFor(area), r, g, b, a, area)
end

-- Drop-in for bar:SetStatusBarTexture(defaultPath) on a StatusBar.
function SP:SetSPStatusBarTexture(bar, area, defaultPath)
	if not bar then return end
	local rec = registry[bar]
	if bar.spOwnTexture then
		-- another look draws this bar's fill (Shield Orbs): remember the area, paint nothing
		if not rec then rec = { kind = "bar" }; registry[bar] = rec end
		rec.area, rec.path, rec.gen = area, defaultPath, nil
		return
	end
	if rec and rec.gen == gen and rec.area == area and rec.path == defaultPath and bar.spBarTex ~= nil then return end
	if not rec then
		rec = { kind = "bar" }; registry[bar] = rec
		-- Bar Gradient: the bar's color, however it is set, shades its fill
		hooksecurefunc(bar, "SetStatusBarColor", function(self, r, g, b, a)
			local own = registry[self]
			-- the caller's color, kept: a texture swap puts it back (reading a
			-- gradient-painted fill back gives white)
			if own then own.cr, own.cg, own.cb, own.ca = r, g, b, a end
			if self.spOwnTexture then return end   -- a look that draws its own fill (Shield Orbs)
			local fill = self.GetStatusBarTexture and self:GetStatusBarTexture()
			if fill then paintBarGradient(fill, r, g, b, a, self:GetOrientation() == "VERTICAL", nil, own and own.area) end
		end)
	end
	rec.area, rec.path, rec.gen = area, defaultPath, gen
	local want = pathFor(area) or defaultPath
	if bar.spBarTex == want then return end
	-- keep the tint the caller gave the fill texture across the swap
	local old = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
	local r, g, b, a
	if rec.cr then
		r, g, b, a = rec.cr, rec.cg, rec.cb, rec.ca or 1
	elseif old and old.GetVertexColor then
		r, g, b, a = old:GetVertexColor()
	end
	bar:SetStatusBarTexture(want)
	bar.spBarTex = want
	local new = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
	if new and r and new.SetVertexColor then
		new:SetVertexColor(r, g, b, a)
		if not bar.spOwnTexture then paintBarGradient(new, r, g, b, a, bar:GetOrientation() == "VERTICAL", nil, area) end
	end
end

-- A frame still in use hangs off UIParent (or WorldFrame: nameplates); settings
-- previews are rebuilt and their old frames detached, so a refresh skips those
-- (they re-paint the next time their own code sets them).
local function live(obj)
	local p = obj:GetParent()
	while p do
		if p == UIParent or p == WorldFrame then return true end
		p = p:GetParent()
	end
	return false
end

-- Re-apply every remembered bar: called when a texture setting changes.
function SP:RefreshTextures()
	if SP.RepaintGlows then SP:RepaintGlows() end   -- Glow Shape (a profile change can switch it)
	if SP.RepaintFrameEdges then SP:RepaintFrameEdges() end   -- Frame Edges, the same
	if SP.ApplyIconShapes then SP:ApplyIconShapes() end        -- and Icon Shape
	gen = gen + 1
	for obj, rec in pairs(registry) do
		if live(obj) then
			rec.gen = gen
			if rec.kind == "fill" then
				paintFill(obj, pathFor(rec.area), rec.r, rec.g, rec.b, rec.a, rec.area)
			else
				local path = rec.path
				rec.path = nil          -- force the swap check below
				rec.gen = nil
				obj.spBarTex = nil      -- (a gradient change repaints too)
				self:SetSPStatusBarTexture(obj, rec.area, path)
			end
		end
	end
end

-- Settings hover: show `name` for `area` ("all" = the main texture) until cleared.
function SP:PreviewTexture(area, name)
	if area and name then SP._texPreview = { area = area, name = name } else SP._texPreview = nil end
	self:RefreshTextures()
end

-- A saved texture another addon registers only after our bars were painted
-- fell back to the design: apply it the moment it arrives.
if LSM and LSM.RegisterCallback then
	local function saved(o, key)
		if o.barTexture == key then return true end
		local sc = type(o.shieldChargeDisplay) == "table" and o.shieldChargeDisplay or nil
		if sc and (sc.barTextureLS == key or sc.barTextureWS == key or sc.barTextureES == key) then return true end
		if type(o.barTextureAreas) == "table" then
			for _, name in pairs(o.barTextureAreas) do
				if name == key then return true end
			end
		end
		return false
	end
	LSM.RegisterCallback(SP.TEXTURE_AREAS, "LibSharedMedia_Registered", function(_, mediatype, key)
		if mediatype == "statusbar" and SP.opt and saved(SP.opt, key) then SP:RefreshTextures() end
	end)
end

-- Dot Shape (Appearance > Themes and Party Buff Tracker, one setting): the party
-- dots and Totem Coverage's dots. opt.dotShape nil = the round dot ShamanPower
-- always drew.
local SHAPES = "Interface\\AddOns\\ShamanPower\\Media\\Textures\\"
SP.DOT_SHAPES = {
	{ key = "default", label = "Round (default)", file = "Interface\\AddOns\\ShamanPower\\textures\\dot" },
	{ key = "orb",     label = "Soft Orb",        file = SHAPES .. "Circle_Smooth" },
	{ key = "ring",    label = "Ring",            file = SHAPES .. "Ring_40px" },
	{ key = "square",  label = "Square",          file = "Interface\\Buttons\\WHITE8x8" },
	{ key = "diamond", label = "Diamond",         file = SHAPES .. "Diamond" },
}
local dotFile = {}
for _, s in ipairs(SP.DOT_SHAPES) do dotFile[s.key] = s.file end
function SP:DotTexture()
	local k = self.opt and self.opt.dotShape
	return (k and dotFile[k]) or dotFile.default
end
-- Gem Dot Finish (Appearance > Themes under Class Colors, and Party Buff Tracker;
-- opt.dotGem): a darker rim and a soft highlight laid over every party and
-- coverage dot, cut to its Dot Shape (Ring has nothing inside to light: none).
local GEM_FILE = { default = SHAPES .. "Gem_Round", orb = SHAPES .. "Gem_Round",
	square = SHAPES .. "Gem_Square", diamond = SHAPES .. "Gem_Diamond" }
function SP:DotGemTexture()
	if not (self.opt and self.opt.dotGem) then return nil end
	return GEM_FILE[self.opt.dotShape or "default"]
end
-- a dot texture's gem: made the first time it is wanted, then it follows the
-- dot's own Show / Hide / SetShown
local function gemFollow(d)
	local g = d.spGem
	if g then g:SetShown(g.spOn and d:IsShown() or false) end
end
function SP:DotGem(dot)
	if not dot then return end
	local file = self:DotGemTexture()
	local g = dot.spGem
	if not file then
		if g then g.spOn = nil; g:Hide() end
		return
	end
	if not g then
		local layer, sub = dot:GetDrawLayer()
		g = dot:GetParent():CreateTexture(nil, layer or "OVERLAY", nil, math.min(7, (tonumber(sub) or 0) + 1))
		g:SetAllPoints(dot)
		dot.spGem = g
		hooksecurefunc(dot, "Show", gemFollow)
		hooksecurefunc(dot, "Hide", gemFollow)
		hooksecurefunc(dot, "SetShown", gemFollow)
	end
	if g.spFile ~= file then g:SetTexture(file); g.spFile = file end
	g.spOn = true
	gemFollow(dot)
end
function SP:SetDotGem(on)
	if not self.opt then return end
	if on then self.opt.dotGem = true else self.opt.dotGem = nil end
	if self.UpdatePartyDotPositions then self:UpdatePartyDotPositions() end
	if self.UpdateCoverageLayout then self:UpdateCoverageLayout() end
end
function SP:DotShapeValues()
	local v, order = {}, {}
	for _, s in ipairs(SP.DOT_SHAPES) do v[s.key] = s.label; order[#order + 1] = s.key end
	return v, order
end
function SP:SetDotShape(key)
	if not self.opt then return end
	if key == "default" then key = nil end
	self.opt.dotShape = key
	if self.UpdatePartyDotPositions then self:UpdatePartyDotPositions() end
	if self.UpdateCoverageLayout then self:UpdateCoverageLayout() end
end

-- Glow Shape (Appearance > Themes, Totem Bar > Duration Bars, Ready Reminders; one
-- setting): the pulse flash round the totem buttons and the ready / alert glows
-- round Ready Reminders, Reactive Totems, Tremor Reminder and the cooldown bar.
-- opt.glowShape nil = today's square glows. A glow keeps its size, color and
-- animation; only its texture changes.
SP.GLOW_SHAPES = {
	{ key = "default", label = "Square (default)", file = "Interface\\Buttons\\UI-ActionButton-Border" },
	{ key = "round",   label = "Round",            file = SHAPES .. "ring_glow3" },
	-- 3.0.8, a shaman tank's ask: Proc Glow, WeakAuras' Proc Glow (its code, below), on
	-- Ready Reminders; the other glows keep their square art under it
	{ key = "proc",    label = "Proc Glow" },
}
local glowKind = setmetatable({}, { __mode = "k" })   -- [texture] = "border" (pulse flash) | "alert"
local function glowShapeDef(key)
	for _, s in ipairs(SP.GLOW_SHAPES) do if s.key == key then return s end end
end
-- a texture takes a shape (kind = "border" / "alert": the default art for each)
local function paintShape(t, kind, shape)
	local def = shape and glowShapeDef(shape)
	if def and def.file and shape ~= "default" then
		t:SetTexture(def.file); t:SetTexCoord(0, 1, 0, 1)
	elseif kind == "alert" then
		t:SetTexture("Interface\\SpellActivationOverlay\\IconAlert"); t:SetTexCoord(0.00781250, 0.50781250, 0.27734375, 0.52734375)
	else
		t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); t:SetTexCoord(0, 1, 0, 1)
	end
end
local function paintGlow(t, kind)
	paintShape(t, kind, SP.opt and SP.opt.glowShape)
end
-- a sample for the Themes cards: the shape on a texture, whatever the setting is
function SP:PaintGlowShape(t, key) paintShape(t, "alert", key) end

-- Proc Glow: WeakAuras' Proc Glow, its code as it ships in LibCustomGlow-1.0 (the game's
-- proc burst, then its looping swirl, on a frame over the icon)
local GlowParent = UIParent
-- ProcGlow

local function ProcGlowResetter(framePool, frame)
    frame:Hide()
    frame:ClearAllPoints()
    frame:SetScript("OnShow", nil)
    frame:SetScript("OnHide", nil)
    local parent = frame:GetParent()
    if frame.key and parent[frame.key] then
        parent[frame.key] = nil
    end
end

local ProcGlowPool = CreateFramePool("Frame", GlowParent, nil, ProcGlowResetter)
SP.ProcGlowPool = ProcGlowPool

local function InitProcGlow(f, loopOnly)
    f.ProcStart = f:CreateTexture(nil, "ARTWORK")
    f.ProcStart:SetBlendMode("ADD")
    f.ProcStart:SetAtlas("UI-HUD-ActionBar-Proc-Start-Flipbook")
    f.ProcStart:SetAlpha(1)
    f.ProcStart:SetSize(150, 150)
    f.ProcStart:SetPoint("CENTER")

    f.ProcLoop = f:CreateTexture(nil, "ARTWORK")
    f.ProcLoop:SetAtlas("UI-HUD-ActionBar-Proc-Loop-Flipbook")
    f.ProcLoop:SetAlpha(0)
    f.ProcLoop:SetAllPoints()

    f.ProcLoopAnim = f:CreateAnimationGroup()
    f.ProcLoopAnim:SetLooping("REPEAT")
    f.ProcLoopAnim:SetToFinalAlpha(true)

    local alphaRepeat = f.ProcLoopAnim:CreateAnimation("Alpha")
    alphaRepeat:SetChildKey("ProcLoop")
    alphaRepeat:SetFromAlpha(1)
    alphaRepeat:SetToAlpha(1)
    alphaRepeat:SetDuration(.001)
    alphaRepeat:SetOrder(0)
    f.ProcLoopAnim.alphaRepeat = alphaRepeat

    local flipbookRepeat = f.ProcLoopAnim:CreateAnimation("FlipBook")
    flipbookRepeat:SetChildKey("ProcLoop")
    flipbookRepeat:SetDuration(1)
    flipbookRepeat:SetOrder(0)
    flipbookRepeat:SetFlipBookRows(6)
    flipbookRepeat:SetFlipBookColumns(5)
    flipbookRepeat:SetFlipBookFrames(30)
    flipbookRepeat:SetFlipBookFrameWidth(0)
    flipbookRepeat:SetFlipBookFrameHeight(0)
    f.ProcLoopAnim.flipbookRepeat = flipbookRepeat
    if loopOnly then return end   -- ShamanPower: the loop alone (SP.ProcGlow_Plain below)

    f.ProcStartAnim = f:CreateAnimationGroup()
    f.ProcStartAnim:SetToFinalAlpha(true)

    local flipbookStartAlphaIn = f.ProcStartAnim:CreateAnimation("Alpha")
    flipbookStartAlphaIn:SetChildKey("ProcStart")
    flipbookStartAlphaIn:SetDuration(.001)
    flipbookStartAlphaIn:SetOrder(0)
    flipbookStartAlphaIn:SetFromAlpha(1)
    flipbookStartAlphaIn:SetToAlpha(1)

    local flipbookStart = f.ProcStartAnim:CreateAnimation("FlipBook")
    flipbookStart:SetChildKey("ProcStart")
    flipbookStart:SetDuration(0.7)
    flipbookStart:SetOrder(1)
    flipbookStart:SetFlipBookRows(6)
    flipbookStart:SetFlipBookColumns(5)
    flipbookStart:SetFlipBookFrames(30)
    flipbookStart:SetFlipBookFrameWidth(0)
    flipbookStart:SetFlipBookFrameHeight(0)

    local flipbookStartAlphaOut = f.ProcStartAnim:CreateAnimation("Alpha")
    flipbookStartAlphaOut:SetChildKey("ProcStart")
    flipbookStartAlphaOut:SetDuration(.001)
    flipbookStartAlphaOut:SetOrder(2)
    flipbookStartAlphaOut:SetFromAlpha(1)
    flipbookStartAlphaOut:SetToAlpha(0)

    f.ProcStartAnim.flipbookStart = flipbookStart
    f.ProcStartAnim:SetScript("OnFinished", function(self)
        self:GetParent().ProcLoopAnim:Play()
        self:GetParent().ProcLoop:Show()
    end)

end

local function SetupProcGlow(f, options)
    f.key = "_ProcGlow" .. options.key -- for resetter
    f:SetScript("OnHide", function(self)
        if self.ProcStartAnim:IsPlaying() then
            self.ProcStartAnim:Stop()
        end
        if self.ProcLoopAnim:IsPlaying() then
            self.ProcLoopAnim:Stop()
        end
    end)
    f:SetScript("OnShow", function(self)
        if self.startAnim then
            if not self.ProcStartAnim:IsPlaying() and not self.ProcLoopAnim:IsPlaying() then
                --[[
to future me:
i wish you'r ok, if you wonder where are this constants coming from, check:
https://github.com/Gethe/wow-ui-source/blob/eb4459c679a1bd8919cad92934ea83c4f5e77e8b/Interface/FrameXML/ActionButton.lua#L816
https://github.com/Gethe/wow-ui-source/blob/d8e8ebf572c3b28237cf83e8fc5c0583b5453a2b/Interface/FrameXML/ActionButtonTemplate.xml#L5-L14
                ]]
                local width, height = self:GetSize()
                self.ProcStart:SetSize((width / 42 * 150) / 1.4, (height / 42 * 150) / 1.4)
                self.ProcStart:Show()
                self.ProcLoop:Hide()
                self.ProcStartAnim:Play()
            end
        else
            if not self.ProcLoopAnim:IsPlaying() then
                self.ProcStart:Hide()
                self.ProcLoop:Show()
                self.ProcLoopAnim:Play()
            end
        end
    end)
    if not options.color then
        f.ProcStart:SetDesaturated(nil)
        f.ProcStart:SetVertexColor(1, 1, 1, 1)
        f.ProcLoop:SetDesaturated(nil)
        f.ProcLoop:SetVertexColor(1, 1, 1, 1)
    else
        f.ProcStart:SetDesaturated(1)
        f.ProcStart:SetVertexColor(options.color[1], options.color[2], options.color[3], options.color[4])
        f.ProcLoop:SetDesaturated(1)
        f.ProcLoop:SetVertexColor(options.color[1], options.color[2], options.color[3], options.color[4])
    end
    f.ProcLoopAnim.flipbookRepeat:SetDuration(options.duration)
    f.startAnim = options.startAnim
end

local ProcGlowDefaults = {
    frameLevel = 8,
    color = nil,
    startAnim = true,
    xOffset = 0,
    yOffset = 0,
    duration = 1,
    key = ""
}

-- ShamanPower: where the glow sits on r, its mask and its fill (shared by ProcGlow_Start and ProcGlow_Plain)
local function placeProcGlow(f, r, options)
    f:SetFrameLevel(r:GetFrameLevel() + options.frameLevel)

    local width, height = r:GetSize()
    local xOffset = options.xOffset + width * 0.2
    local yOffset = options.yOffset + height * 0.2
    f:SetPoint("TOPLEFT", r, "TOPLEFT", -xOffset, yOffset)
    f:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", xOffset, -yOffset)

    -- ShamanPower: the ring never covers the icon (a mask over the icon's box hides that part),
    -- so a bigger frame makes the band thicker outward with its inner edge on the icon's edge
    if not f.spMask then
        f.spMask = f:CreateMaskTexture()
        f.spMask:SetTexture("Interface\\AdventureMap\\BrokenIsles\\AM_29", "CLAMPTOWHITE", "CLAMPTOWHITE")
        f.ProcLoop:AddMaskTexture(f.spMask)
    end
    f.spMask:ClearAllPoints()
    f.spMask:SetAllPoints(r)
    -- ShamanPower: the band between the icon's edge and the ring's inner edge filled in, in the
    -- glow's color, so Proc Glow Thickness is one solid glow from the icon's edge out to the ring
    -- (the ring's inner edge sits at 57% of the frame's half-width)
    if not f.spFill then
        f.spFill = {}
        for i = 1, 4 do
            local t = f:CreateTexture(nil, "ARTWORK", nil, -1)
            t:SetTexture("Interface\\Buttons\\WHITE8X8")
            t:SetBlendMode("BLEND")   -- (the color as it is: added onto the ground it would shift, green on orange to yellow)
            f.spFill[i] = t
        end
    end
    local F = f.spFill
    local inX = 0.57 * (width / 2 + xOffset) - width / 2 + 2    -- the ring's inner edge, out from the icon's edge (+2: no seam)
    local inY = 0.57 * (height / 2 + yOffset) - height / 2 + 2
    local c = options.color or { 1, 0.82, 0, 1 }
    for i = 1, 4 do F[i]:SetVertexColor(c[1], c[2], c[3], 1); F[i]:ClearAllPoints() end
    if inX > 2 and inY > 2 then
        F[1]:SetPoint("BOTTOMLEFT", r, "TOPLEFT", -inX, 0); F[1]:SetPoint("TOPRIGHT", r, "TOPRIGHT", inX, inY)
        F[2]:SetPoint("TOPLEFT", r, "BOTTOMLEFT", -inX, 0); F[2]:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", inX, -inY)
        F[3]:SetPoint("TOPRIGHT", r, "TOPLEFT", 0, 0); F[3]:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", -inX, 0)
        F[4]:SetPoint("TOPLEFT", r, "TOPRIGHT", 0, 0); F[4]:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", inX, 0)
        for i = 1, 4 do F[i]:Show() end
    else
        for i = 1, 4 do F[i]:Hide() end
    end
end

function SP.ProcGlow_Start(r, options)
    if not r then
        return
    end
    options = options or {}
    setmetatable(options, { __index = ProcGlowDefaults })
    local key = "_ProcGlow" .. options.key
    local f, new
    if r[key] then
        f = r[key]
    else
        f, new = ProcGlowPool:Acquire()
        if new then
            InitProcGlow(f)
        end
        r[key] = f
    end
    f:SetParent(r)
    placeProcGlow(f, r, options)
    SetupProcGlow(f, options)
    f:Show()
end

-- ShamanPower (3.0.9.15): a Proc Glow on a part the game shows and hides (a Ready Stacks part on the game's
-- aura button, WoW: Forever). The game refuses a frame moved there from elsewhere ("Frame:SetParent():
-- Reparenting disallowed as child object would inherit forbidden aspects", a player's /sperrors), so this one
-- is made on r itself, never pooled, and carries no script: the ring's loop only (no start burst), started once
-- and looping with r. Nothing to stop: the part it sits on is rebuilt, never reused.
function SP.ProcGlow_Plain(r, options)
    if not r then
        return
    end
    options = options or {}
    setmetatable(options, { __index = ProcGlowDefaults })
    local f = CreateFrame("Frame", nil, r)
    InitProcGlow(f, true)
    f.ProcStart:Hide()   -- (made with the rest; this one never bursts)
    placeProcGlow(f, r, options)
    local c = options.color
    if c then
        f.ProcLoop:SetDesaturated(1)
        f.ProcLoop:SetVertexColor(c[1], c[2], c[3], c[4])
    end
    f.ProcLoopAnim.flipbookRepeat:SetDuration(options.duration)
    f.ProcLoop:Show()
    f.ProcLoopAnim:Play()
    return f
end

function SP.ProcGlow_Stop(r, key)
    key = key or ""
    local f = r["_ProcGlow" .. key]
    if f then
        ProcGlowPool:Release(f)
    end
end
function SP:ProcGlowOn() return self.opt and self.opt.glowShape == "proc" end
-- Proc Glow Thickness (Appearance > Themes, Totem Bar > Duration Bars; Ready Reminders icons each
-- have their own): how thick the ring is, as a share of the icon's size. The ring's inner edge
-- sits on the icon's edge (the mask above); the band grows outward from there. 20% by default.
SP.PROC_GLOW_OUT = 0.2
function SP:ProcGlowOut() return tonumber(self.opt and self.opt.procGlowOut) or SP.PROC_GLOW_OUT end
-- quiet: no start burst (a glow redone while the thickness slider moves: the ring just follows);
-- thick: this icon's own thickness (nil: the shared setting)
function SP:ProcGlowOptions(frame, color, key, quiet, thick)
	local w, h = frame:GetSize()
	local o = tonumber(thick) or self:ProcGlowOut()
	return { color = color, key = key or "", startAnim = not quiet, xOffset = (tonumber(w) or 0) * o, yOffset = (tonumber(h) or 0) * o }
end
function SP:SetProcGlowOut(v)
	if not self.opt then return end
	v = tonumber(v)
	if v ~= nil then v = math.max(0, math.min(0.6, v)) end
	if v ~= nil and math.abs(v - SP.PROC_GLOW_OUT) < 0.0001 then v = nil end
	self.opt.procGlowOut = v
	if self.ReadyReminderGlowRefresh then self:ReadyReminderGlowRefresh(nil, true) end   -- (glowing icons take it now, no burst; the others on their next glow)
end
-- Proc Glow on a frame of ours, in a color from its settings (plain numbers: never a color read
-- back from a widget, that is secret in a fight on WoW: Forever); white = the game's gold
function SP:ProcGlowStart(frame, r, g, b, key)
	if not (frame and self:ProcGlowOn() and SP.ProcGlow_Start) then return end
	local c = { r or 1, g or 1, b or 1, 1 }
	if issecretvalue and (issecretvalue(c[1]) or issecretvalue(c[2]) or issecretvalue(c[3])) then c = nil
	elseif c[1] > 0.98 and c[2] > 0.98 and c[3] > 0.98 then c = nil end
	SP.ProcGlow_Start(frame, self:ProcGlowOptions(frame, c, key))
end
function SP:ProcGlowStop(frame, key)
	if frame and SP.ProcGlow_Stop then SP.ProcGlow_Stop(frame, key or "") end
end
-- a glow texture joins the setting (call after creating it)
function SP:ShapeGlow(t, kind)
	if not t then return end
	glowKind[t] = kind or "border"
	paintGlow(t, glowKind[t])
end
function SP:GlowShapeValues()
	local v, order = {}, {}
	for _, s in ipairs(SP.GLOW_SHAPES) do v[s.key] = s.label; order[#order + 1] = s.key end
	return v, order
end
function SP:RepaintGlows()
	for t, kind in pairs(glowKind) do paintGlow(t, kind) end
end
function SP:SetGlowShape(key)
	if not self.opt then return end
	if key == "default" then key = nil end
	self.opt.glowShape = key
	self:RepaintGlows()
	if self.ReadyReminderGlowRefresh then self:ReadyReminderGlowRefresh() end   -- (Proc Glow on / off on glowing icons)
end

-- Frame Edges (Appearance > Themes, Appearance > Totem Bar / Cooldown Bar; one
-- setting): an edge round the frames ShamanPower draws a backdrop for (the
-- totem bar, the cooldown bar, pop-outs, module panels). opt.frameEdge nil =
-- today's plain border only. The edge is its own frame just under the frame,
-- anchored to the backdrop's outer corners (so it follows a backdrop stretched
-- past flyout tabs); the backdrop, its colors and size never change. It follows
-- the frame's own SetBackdrop (none = no edge) and border color (a theme's).
SP.FRAME_EDGES = {
	{ key = "default", label = "Plain (default)" },
	{ key = "shadow",  label = "Drop Shadow" },
	{ key = "bevel",   label = "Raised Edge" },
	{ key = "thick",   label = "Thick" },
}
local edged = setmetatable({}, { __mode = "k" })
local paintFrameOutline   -- below: Outline Gradient on a backdrop's own border
local SHADOW_EDGE = { edgeFile = SHAPES .. "Border_DropShadow", edgeSize = 8 }
local THICK_EDGE = { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 3 }
local function lift(v) v = v * 1.6 + 0.15; if v > 1 then return 1 end return v end
local function drawEdge(frame, kind)
	local e = frame.spEdge
	if not kind or not frame.backdropInfo then
		-- (3.0.9.17) never asked whether it shows: inside the game's aura buttons (Totem Coverage's green border copy,
		-- PaintFrameEdgeOnce) WoW: Forever answers that with a secret, and testing it was an error (a profile switch
		-- to one with no Frame Edges repaints it)
		if e then e:Hide() end
		return
	end
	if not e then
		e = CreateFrame("Frame", nil, frame, "BackdropTemplate")
		e:EnableMouse(false)
		e.bevel = {}
		for i = 1, 4 do e.bevel[i] = e:CreateTexture(nil, "BORDER") end
		frame.spEdge = e
	end
	-- under the frame's own backdrop. (3.0.9.17) What is read back from the frame may be a secret inside the game's aura
	-- buttons on WoW: Forever (as its shown state is): then the level stays and the edge takes the default color
	local lv = frame:GetFrameLevel()
	if issecretvalue and issecretvalue(lv) then lv = nil end
	if lv then e:SetFrameLevel(math.max(0, lv - 1)) end
	local tl, br = frame.TopLeftCorner or frame, frame.BottomRightCorner or frame
	local o, dx, dy = 2, 0, 0
	if kind == "shadow" then o, dx, dy = 5, 2, -2 elseif kind == "thick" then o = 3 end
	e:ClearAllPoints()
	e:SetPoint("TOPLEFT", tl, "TOPLEFT", -o + dx, o + dy)
	e:SetPoint("BOTTOMRIGHT", br, "BOTTOMRIGHT", o + dx, -o + dy)
	local r, g, b, a = frame:GetBackdropBorderColor()
	if issecretvalue and (issecretvalue(r) or issecretvalue(g) or issecretvalue(b) or issecretvalue(a)) then r, g, b, a = nil, nil, nil, nil end
	r, g, b, a = r or 0.3, g or 0.3, b or 0.3, a or 1
	local B = e.bevel
	if kind == "bevel" then
		e:SetBackdrop(nil)
		-- light from the top left: a lighter top and left edge, a dark bottom and right
		B[1]:ClearAllPoints(); B[1]:SetPoint("TOPLEFT", e, "TOPLEFT"); B[1]:SetPoint("TOPRIGHT", e, "TOPRIGHT"); B[1]:SetHeight(2)
		B[2]:ClearAllPoints(); B[2]:SetPoint("TOPLEFT", e, "TOPLEFT"); B[2]:SetPoint("BOTTOMLEFT", e, "BOTTOMLEFT"); B[2]:SetWidth(2)
		B[3]:ClearAllPoints(); B[3]:SetPoint("BOTTOMLEFT", e, "BOTTOMLEFT"); B[3]:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT"); B[3]:SetHeight(2)
		B[4]:ClearAllPoints(); B[4]:SetPoint("TOPRIGHT", e, "TOPRIGHT"); B[4]:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT"); B[4]:SetWidth(2)
		for i = 1, 2 do B[i]:SetColorTexture(lift(r), lift(g), lift(b), a); B[i]:Show() end
		for i = 3, 4 do B[i]:SetColorTexture(r * 0.3, g * 0.3, b * 0.3, a); B[i]:Show() end
	else
		for i = 1, 4 do B[i]:Hide() end
		if kind == "shadow" then
			e:SetBackdrop(SHADOW_EDGE)
			e:SetBackdropBorderColor(0, 0, 0, 0.85)
		else
			e:SetBackdrop(THICK_EDGE)
			e:SetBackdropBorderColor(r, g, b, a)
			paintFrameOutline(e)   -- Outline Gradient on the thick edge too
		end
	end
	e:Show()
end
-- Outline Gradient on a backdrop's own border (the frame's, or a Thick edge):
-- the top edge and corners the start color, the bottom the end, the sides shaded
paintFrameOutline = function(frame)
	if not frame.backdropInfo or not frame.TopEdge then return end
	local kind = SP.opt and SP.opt.outlineGradient
	local r, g, b, a = frame:GetBackdropBorderColor()
	if issecretvalue and (issecretvalue(r) or issecretvalue(g) or issecretvalue(b) or issecretvalue(a)) then r, g, b, a = nil, nil, nil, nil end   -- (3.0.9.17, as in drawEdge)
	r, g, b, a = r or 1, g or 1, b or 1, a or 1
	if kind then
		SP:PaintOutlineEdges(frame.TopEdge, frame.BottomEdge, frame.LeftEdge, frame.RightEdge, r, g, b, a)
		local tr, tg, tb, ta = frame.TopEdge:GetVertexColor()
		local br, bg, bb, ba = frame.BottomEdge:GetVertexColor()
		if frame.TopLeftCorner then frame.TopLeftCorner:SetVertexColor(tr, tg, tb, ta) end
		if frame.TopRightCorner then frame.TopRightCorner:SetVertexColor(tr, tg, tb, ta) end
		if frame.BottomLeftCorner then frame.BottomLeftCorner:SetVertexColor(br, bg, bb, ba) end
		if frame.BottomRightCorner then frame.BottomRightCorner:SetVertexColor(br, bg, bb, ba) end
		frame.spOutlineGrad = true
	elseif frame.spOutlineGrad then
		frame.spOutlineGrad = nil
		for _, k in ipairs({ "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner" }) do
			local t = frame[k]
			if t then t:SetVertexColor(r, g, b, a); t.spGrad = nil end
		end
	end
end
local function paintEdge(frame)
	drawEdge(frame, SP.opt and SP.opt.frameEdge)
	paintFrameOutline(frame)
end
-- (3.0.9.6) today's edge on a frame, once, with no hooks: for a frame that may not be touched in a
-- fight (inside the game's aura buttons: Totem Coverage's game-drawn green border, a copy of its
-- cell's). noShadow: no Drop Shadow of its own (the cell's shadow under it is the one).
function SP:PaintFrameEdgeOnce(frame, noShadow)
	if not (frame and frame.SetBackdrop) then return end
	local kind = SP.opt and SP.opt.frameEdge
	if noShadow and kind == "shadow" then kind = nil end
	drawEdge(frame, kind)
	paintFrameOutline(frame)
end
-- the Themes tab's cards: one edge kind on a sample frame
function SP:PaintFrameEdgePreview(frame, kind)
	if kind == "default" then kind = nil end
	drawEdge(frame, kind)
end
local themeHooked = false
-- a frame joins the setting (call once its backdrop is set up)
function SP:EdgeFrame(frame)
	if not frame or not frame.SetBackdrop then return end
	if not edged[frame] then
		edged[frame] = true
		hooksecurefunc(frame, "SetBackdrop", paintEdge)
		hooksecurefunc(frame, "SetBackdropBorderColor", paintEdge)
		if not themeHooked and SP.OnThemeChanged then
			themeHooked = true
			SP:OnThemeChanged(function() SP:RepaintFrameEdges() end)
		end
	end
	paintEdge(frame)
end
function SP:RepaintFrameEdges()
	for f in pairs(edged) do paintEdge(f) end
end
function SP:FrameEdgeValues()
	local v, order = {}, {}
	for _, s in ipairs(SP.FRAME_EDGES) do v[s.key] = s.label; order[#order + 1] = s.key end
	return v, order
end
function SP:SetFrameEdge(key)
	if not self.opt then return end
	if key == "default" then key = nil end
	self.opt.frameEdge = key
	self:RepaintFrameEdges()
end

-- Icon Shape (Appearance > Themes, and each bar's own page): one shape per bar.
--   opt.iconShape          the totem bar: its buttons, flyouts, the dropped-totem
--                          overlays, pop-outs and Drop All
--   opt.iconShapeCooldown  the cooldown bar: its buttons and the shield and imbue flyouts
--   opt.iconShapeReady     Ready Reminders
-- nil = Square (today: nothing is ever masked or trimmed). Flat trims the icon
-- picture's own frame where a bar shows the whole picture (the totem bar does);
-- Rounded and Circle trim it too, and a mask cuts the icon and the things drawn
-- on it (highlight, sweeps, dark layer, the split imbue half) to the shape; the
-- cooldown swipe takes the shape. ShamanPower Minimal's boxes follow their bar
-- (ShamanPowerThemeBoxes.lua); a border follows the shape as a ring unless
-- opt.iconBordersSquare (Keep Borders Square).
SP.ICON_SHAPES = {
	{ key = "default", label = "Square (default)" },
	{ key = "flat",    label = "Flat" },
	{ key = "rounded", label = "Rounded", file = SHAPES .. "Mask_Rounded" },
	{ key = "circle",  label = "Circle",  file = SHAPES .. "Mask_Circle" },
}
local MASK_FILE = { rounded = SHAPES .. "Mask_Rounded", circle = SHAPES .. "Mask_Circle" }
local RING_FILE = { rounded = SHAPES .. "Ring_Rounded", circle = SHAPES .. "Ring_Circle" }
local SHAPE_KEY = { totem = "iconShape", cooldown = "iconShapeCooldown", ready = "iconShapeReady" }
SP.ICON_SHAPE_KEYS = SHAPE_KEY
-- (reading never writes: until a shape is picked, the cooldown bar keeps the
-- totem bar's shape, as when one shape covered both)
function SP:IconShapeOf(kind)
	local o = self.opt
	if not o then return nil end
	if kind == "cooldown" and not o.iconShapeSplit then return o.iconShapeCooldown or o.iconShape end
	return o[SHAPE_KEY[kind] or "iconShape"]
end
-- the first shape picked splits them: the cooldown bar keeps the shape it had
local function splitIconShapes(o)
	if o.iconShapeSplit then return end
	o.iconShapeSplit = true
	if o.iconShape and o.iconShapeCooldown == nil then o.iconShapeCooldown = o.iconShape end
end
function SP:IconShapeMaskFile(shape) return MASK_FILE[shape] end
-- An icon with a shape of its own (3.0.9, Ready Reminders: a circle Earth Shock beside a
-- square Stormstrike): own = "default" | "flat" | "rounded" | "circle", nil = its bar's shape.
-- Every reading of a shape here takes it as an optional last argument.
local function shapeOr(kind, own)
	if own == nil then return SP:IconShapeOf(kind) end
	if own == "default" then return nil end
	return own
end
-- the ring a border draws round a shaped icon; nil = the square border
function SP:BorderRingFile(kind, own)
	if self.opt and self.opt.iconBordersSquare then return nil end
	return RING_FILE[shapeOr(kind, own)]
end
-- the ring an Element-Colored Border becomes round a Rounded / Circle icon, px
-- thick on an icon size wide: Ring_<Shape>_1..12 are 1..12 px of 64
local RING_STEP = { rounded = SHAPES .. "Ring_Rounded_", circle = SHAPES .. "Ring_Circle_" }
function SP:BorderRingSizedFile(kind, px, size, own)
	if self.opt and self.opt.iconBordersSquare then return nil end
	local base = RING_STEP[shapeOr(kind, own)]
	if not base then return nil end
	local k = math.floor(64 * (px or 2) / math.max(size or 32, 8) + 0.5)
	if k < 1 then k = 1 elseif k > 12 then k = 12 end
	return base .. k
end
local TRIM = 0.08
local isSecret = issecretvalue or function() return false end
local shapedTex = setmetatable({}, { __mode = "k" })   -- [texture] = the region whose rectangle the shape covers
local texKind = setmetatable({}, { __mode = "k" })     -- [texture] = "totem" | "cooldown" | "ready"
local iconKind = setmetatable({}, { __mode = "k" })    -- [icon] = its bar: textures drawn on it follow
local shapedCd = setmetatable({}, { __mode = "k" })    -- [cooldown] = its bar
local ownShape = setmetatable({}, { __mode = "k" })    -- [icon region | cooldown] = its own shape key (SetIconShapeOwn)
-- the icon picture itself: Flat / Rounded / Circle trim its frame where it shows
-- the whole picture; back on Square the trim comes off again. (3.0.9.26, Raylan) On
-- Square, Icon Border Sides trims the frame on each side turned off (Ready Reminders
-- keep theirs). The trim set is kept on the texture (spTrimL / T / R / B; a mark from
-- before them meant all four), so only a picture showing it, or the whole picture, is
-- changed: coordinates set by anything else are left alone.
local function trimArt(t, on, kind)
	local ulx, uly, _, _, _, _, lrx, lry = t:GetTexCoord()
	if isSecret(ulx) or type(ulx) ~= "number" then return end
	local l, top, r, b = 0, 0, 0, 0
	if on then
		l, top, r, b = TRIM, TRIM, TRIM, TRIM
	elseif kind ~= "ready" and SP.ThemeBorderSideOn then
		if not SP:ThemeBorderSideOn(1) then top = TRIM end
		if not SP:ThemeBorderSideOn(2) then b = TRIM end
		if not SP:ThemeBorderSideOn(3) then l = TRIM end
		if not SP:ThemeBorderSideOn(4) then r = TRIM end
	end
	local mine = ulx == 0 and uly == 0 and lrx == 1 and lry == 1
	if not mine and t.spTrimmed then
		mine = math.abs(ulx - (t.spTrimL or TRIM)) < 0.001 and math.abs(uly - (t.spTrimT or TRIM)) < 0.001
			and math.abs(lrx - (1 - (t.spTrimR or TRIM))) < 0.001 and math.abs(lry - (1 - (t.spTrimB or TRIM))) < 0.001
	end
	if not mine then
		t.spTrimmed, t.spTrimL, t.spTrimT, t.spTrimR, t.spTrimB = nil, nil, nil, nil, nil
		return
	end
	if math.abs(ulx - l) > 0.001 or math.abs(uly - top) > 0.001 or math.abs(lrx - (1 - r)) > 0.001 or math.abs(lry - (1 - b)) > 0.001 then
		t:SetTexCoord(l, 1 - r, top, 1 - b)
	end
	if l + top + r + b > 0 then
		t.spTrimmed, t.spTrimL, t.spTrimT, t.spTrimR, t.spTrimB = true, l, top, r, b
	else
		t.spTrimmed, t.spTrimL, t.spTrimT, t.spTrimR, t.spTrimB = nil, nil, nil, nil, nil
	end
end
-- (3.0.9.14, a CurseForge report from battlegrounds) a part the game has made forbidden (one drawn on its own
-- aura buttons: Maelstrom Weapon, Clearcasting) takes no call from an addon: left as it is. IsForbidden is the one
-- call the game always answers
local function forbidden(x)
	return type(x) == "table" and x.IsForbidden ~= nil and x:IsForbidden() and true or false
end
-- (3.0.9.16, Mononders in Alterac Valley, on 3.0.9.14: the same error again) IsForbidden answers false for a part
-- that only sits on a forbidden one (it says "explicitly marked"), yet the game refuses every call on that part.
-- So the shape goes on in a protected call: a refusal of the game's leaves the part as it is; any other error is
-- still reported
local function guarded(fn, x, y)
	local ok, err = pcall(fn, x, y)
	if ok then return end
	local s = tostring(err)
	if s:find("forbidden", 1, true) or s:find("secret", 1, true) then return end
	geterrorhandler()(err)
end
local function shapeTextureNow(t, icon)
	local kind = texKind[t] or "totem"
	local shape = shapeOr(kind, ownShape[icon])
	if t == icon then trimArt(t, shape ~= nil, kind) end
	local file = MASK_FILE[shape]
	if t.spShapeMask then t:RemoveMaskTexture(t.spShapeMask); t.spShapeMask = nil end
	if not file then return end
	-- one mask per (frame, region): a mask masks textures of its own frame
	local host = t:GetParent()
	host.spShapeMasks = host.spShapeMasks or {}
	local m = host.spShapeMasks[icon]
	if not m then
		m = host:CreateMaskTexture()
		m:SetAllPoints(icon)
		host.spShapeMasks[icon] = m
	end
	if m.spFile ~= file then m:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); m.spFile = file end
	t:AddMaskTexture(m)
	t.spShapeMask = m
end
local function shapeTexture(t, icon)
	if forbidden(t) or forbidden(icon) then return end
	guarded(shapeTextureNow, t, icon)
end
local function shapeCooldownNow(cd)
	local k = shapeOr(shapedCd[cd] or "totem", ownShape[cd])
	if k and MASK_FILE[k] then
		cd:SetSwipeTexture(MASK_FILE[k])
		if cd.SetUseCircularEdge then cd:SetUseCircularEdge(k == "circle") end
		cd.spShaped = true
	elseif cd.spShaped then
		cd:SetSwipeTexture("Interface\\Buttons\\WHITE8X8")
		if cd.SetUseCircularEdge then cd:SetUseCircularEdge(false) end
		cd.spShaped = nil
	end
end
local function shapeCooldown(cd)
	if forbidden(cd) then return end
	guarded(shapeCooldownNow, cd)
end
-- a texture drawn on an icon joins its bar's setting (icon: the region it sits
-- on; kind: the bar, else the icon's own bar, else the totem bar)
function SP:ShapeIconTexture(t, icon, kind)
	if not (t and t.AddMaskTexture and icon) then return end
	kind = kind or iconKind[icon] or texKind[t] or "totem"
	texKind[t] = kind
	if t == icon then iconKind[icon] = kind end
	-- Square: nothing to do (unless Icon Border Sides trims the picture's frame: ApplyIconShapes' last pass does it)
	if shapedTex[t] == nil and not shapeOr(kind, ownShape[icon]) then shapedTex[t] = icon return end
	shapedTex[t] = icon
	shapeTexture(t, icon)
end
-- an icon's own shape (nil: back to its bar's): the textures drawn on that region take it now,
-- and a cooldown's swipe given here too (Ready Reminders: the icon, its backing and its swipe)
function SP:SetIconShapeOwn(icon, own, cd)
	if not icon then return end
	if own == ownShape[icon] and (cd == nil or own == ownShape[cd]) then return end
	ownShape[icon] = own
	if own ~= nil then self._iconShaped = true end   -- (ApplyIconShapes keeps walking from now on)
	for t, ic in pairs(shapedTex) do
		if ic == icon then shapeTexture(t, icon) end
	end
	if cd then
		ownShape[cd] = own
		if shapedCd[cd] then shapeCooldown(cd) end
	end
end
function SP:IconShapeOwn(icon) return ownShape[icon] end
function SP:ShapeCooldown(cd, kind)
	if not (cd and cd.SetSwipeTexture) then return end
	shapedCd[cd] = kind or shapedCd[cd] or "totem"
	shapeCooldown(cd)
end
local ICON_PARTS = { "icon2", "darkOverlay", "greyOverlay", "cdSweep", "bg" }
local function shapeButton(btn, kind)
	if type(btn) ~= "table" then return end
	local icon = rawget(btn, "icon")
	if not (icon and icon.AddMaskTexture) then return end
	SP:ShapeIconTexture(icon, icon, kind)
	local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
	if hl then SP:ShapeIconTexture(hl, icon, kind) end
	for _, k in ipairs(ICON_PARTS) do
		local t = rawget(btn, k)
		if type(t) == "table" and t.AddMaskTexture then SP:ShapeIconTexture(t, icon, kind) end
	end
	local bar = rawget(btn, "cdBar")
	local fill = bar and bar.GetStatusBarTexture and bar:GetStatusBarTexture()
	if fill then SP:ShapeIconTexture(fill, icon, kind) end
	local gray = rawget(btn, "cdBarGray")   -- (the gray copy under a colored sweep)
	if gray then SP:ShapeIconTexture(gray, icon, kind) end
	local cd = rawget(btn, "cooldown")
	if type(cd) == "table" then SP:ShapeCooldown(cd, kind) end
end
-- every button ShamanPower has made so far (built again after a bar or flyout is rebuilt)
function SP:ApplyIconShapes()
	local o = self.opt
	-- never shaped and every Icon Border Side drawn: today's code path
	local sidesOff = self.ThemeBorderSidesOff and self:ThemeBorderSidesOff() or 0
	if not (o and (o.iconShape or o.iconShapeCooldown or o.iconShapeReady or self._iconShaped or sidesOff > 0)) then return end
	self._iconShaped = true
	for e = 1, 4 do
		shapeButton(self.totemButtons and self.totemButtons[e], "totem")
		local fl = self.totemFlyouts and self.totemFlyouts[e]
		for _, b in ipairs(fl and (fl.allButtons or fl.buttons) or {}) do shapeButton(b, "totem") end
		-- (Totem Rows' copies of them, Keep Flyouts on Main Totem Bar: shaped as the flyout's own)
		for _, b in ipairs(self.RowsCopies and self:RowsCopies(e) or {}) do shapeButton(b, "totem") end
		for _, b in ipairs(self.QuickTotemButtons and self:QuickTotemButtons(e) or {}) do shapeButton(b, "totem") end   -- (Quick Totems)
		shapeButton(self.activeTotemOverlays and self.activeTotemOverlays[e], "totem")
		local gcd = _G["ShamanPowerGCD" .. e]
		if gcd then SP:ShapeCooldown(gcd, "totem") end
	end
	for _, b in ipairs(self.cooldownButtons or {}) do shapeButton(b, "cooldown") end
	for _, fl in ipairs({ self.shieldFlyout or false, self.weaponImbueFlyout or false }) do
		if fl then for _, b in ipairs(fl.allButtons or fl.buttons or {}) do shapeButton(b, "cooldown") end end
	end
	-- the Earth Shield button sits on the totem bar; its template icon has no .icon key
	local esIcon = _G.ShamanPowerEarthShieldBtnIcon
	if esIcon then
		SP:ShapeIconTexture(esIcon, esIcon, "totem")
		if _G.ShamanPowerEarthShieldBtnHighlight then SP:ShapeIconTexture(_G.ShamanPowerEarthShieldBtnHighlight, esIcon, "totem") end
	end
	shapeButton(self.esActiveOverlay, "totem")
	for _, f in pairs(self.poppedOutFrames or {}) do shapeButton(type(f) == "table" and rawget(f, "button"), "totem") end
	-- Drop All and Totemic Call on the bar: their template icons have no .icon key either (as the
	-- Earth Shield button): the global icon, its highlight and its cooldown take the totem bar's shape
	for _, name in ipairs({ "ShamanPowerAutoDropAll", "ShamanPowerAutoTotemicCall" }) do
		local btn, icon = _G[name], _G[name .. "Icon"]
		if btn and rawget(btn, "icon") then
			shapeButton(btn, "totem")
		elseif btn and icon then
			SP:ShapeIconTexture(icon, icon, "totem")
			local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
			if hl then SP:ShapeIconTexture(hl, icon, "totem") end
			local cd = rawget(btn, "cooldown")
			if type(cd) == "table" then SP:ShapeCooldown(cd, "totem") end
		end
	end
	if _G.ShamanPowerGCD5 then SP:ShapeCooldown(_G.ShamanPowerGCD5, "totem") end
	for t, icon in pairs(shapedTex) do shapeTexture(t, icon) end
	for cd in pairs(shapedCd) do shapeCooldown(cd) end
end
function SP:IconShapeValues()
	local v, order = {}, {}
	for _, s in ipairs(SP.ICON_SHAPES) do v[s.key] = s.label; order[#order + 1] = s.key end
	return v, order
end
-- kind: "totem" (default), "cooldown" or "ready"
function SP:SetIconShape(key, kind)
	if not self.opt then return end
	if key == "default" then key = nil end
	splitIconShapes(self.opt)   -- (a first split copies the old shape before this one changes)
	self.opt[SHAPE_KEY[kind] or "iconShape"] = key
	self:RefreshIconShapes()
end
-- a shape or Keep Borders Square changed: icons, borders, Minimal boxes, Ready Reminders
function SP:RefreshIconShapes()
	self:ApplyIconShapes()
	if self.ApplyIconDark then self:ApplyIconDark() end   -- (Dark Icons: the shape's own picture)
	if self.ThemePaintTotemBorders then self:ThemePaintTotemBorders() end
	for e = 1, 4 do   -- the dropped-totem overlays' edges (a ring on Rounded / Circle)
		local ov = self.activeTotemOverlays and self.activeTotemOverlays[e]
		if ov and self.ThemePaintOverlayBorder then self:ThemePaintOverlayBorder(ov, e) end
	end
	if self.esActiveOverlay and self.ShapeOverlayEdge then self:ShapeOverlayEdge(self.esActiveOverlay, 0.2, 0.8, 0.2) end   -- (its green)
	if self.ThemeBoxesRefresh then self:ThemeBoxesRefresh() end
	if self.UpdateAllReadyReminderAppearance then self:UpdateAllReadyReminderAppearance() end
end
function SP:SetIconBordersSquare(on)
	if not self.opt then return end
	if on then self.opt.iconBordersSquare = true else self.opt.iconBordersSquare = nil end
	self:RefreshIconShapes()
end

-- Dark Icons (3.0.9.13, mockup A102): each icon keeps its own picture and gets a black
-- edge over its outside (inside the button: the gaps between buttons stay open) and a
-- slight dark vignette inside that edge. One picture laid over the icon
-- (Media/Textures/Dark_<Shape>_<k>.tga, tools/make_dark_icons.py), so it follows the
-- icon's size by itself and every Icon Shape: Square and Flat take the square one,
-- Rounded and Circle their own (the edge follows the shape). One switch per bar, as the
-- shapes; the Dark theme card turns all three on:
--   opt.iconDark          the totem bar: its buttons, flyouts, pop-outs, Drop All, Totemic Call
--   opt.iconDarkCooldown  the cooldown bar: its buttons and the shield and imbue flyouts
--   opt.iconDarkReady     Ready Reminders (their border turns black too)
-- nil = off: today's look, nothing is made. The edge is about 5 screen pixels on each
-- bar at its usual size (k / 64 of the icon: the totem bar's 6, the cooldown bar's
-- smaller buttons 7, Ready Reminders' bigger ones 5).
local DARK = { key = { totem = "iconDark", cooldown = "iconDarkCooldown", ready = "iconDarkReady" },
	k = { totem = 6, cooldown = 7, ready = 5 }, file = { rounded = "Rounded", circle = "Circle" } }
SP.ICON_DARK_KEYS = DARK.key
function SP:IconDarkOf(kind)
	local o = self.opt
	return (o and o[DARK.key[kind] or "iconDark"] == true) and true or false
end
-- one icon's dark look. host: the frame its picture is on; icon: the picture; kind: its bar;
-- own: the icon's own shape (Ready Reminders). Off: hidden (made only the first time it is on).
function SP:DarkIcon(host, icon, kind, on, own)
	if not (host and icon and host.CreateTexture) then return end
	local d = rawget(host, "spDark")
	if not on then
		if d then d:Hide() end
		return
	end
	if not d then
		d = host:CreateTexture(nil, "OVERLAY", nil, -5)   -- (over the icon and its shading; under borders, text and glows)
		host.spDark = d
	end
	if d.spIcon ~= icon then d:ClearAllPoints(); d:SetAllPoints(icon); d.spIcon = icon end
	local round = DARK.file[shapeOr(kind, own)]
	local file = SHAPES .. "Dark_" .. (round or "Square") .. "_" .. (DARK.k[kind] or 6)
	if d.spFile ~= file then d:SetTexture(file); d.spFile = file end
	-- (3.0.9.26, Raylan) Icon Border Sides: the square edge loses each side turned off (its black band is k / 64 of
	-- the picture); Rounded / Circle stay whole, Ready Reminders keep theirs
	local l, r, t, b = 0, 1, 0, 1
	if kind ~= "ready" and not round and SP.ThemeBorderSideOn then
		local e = (DARK.k[kind] or 6) / 64
		if not SP:ThemeBorderSideOn(1) then t = e end
		if not SP:ThemeBorderSideOn(2) then b = 1 - e end
		if not SP:ThemeBorderSideOn(3) then l = e end
		if not SP:ThemeBorderSideOn(4) then r = 1 - e end
	end
	if (d.spL or 0) ~= l or (d.spR or 1) ~= r or (d.spT or 0) ~= t or (d.spB or 1) ~= b then   -- (unset: the whole picture)
		d:SetTexCoord(l, r, t, b)
		d.spL, d.spR, d.spT, d.spB = l, r, t, b
	end
	d:Show()
end
local function darkButton(btn, kind, on)
	if type(btn) ~= "table" then return end
	local icon = rawget(btn, "icon")
	if not (icon and icon.GetObjectType) then
		local name = btn.GetName and btn:GetName()
		icon = name and _G[name .. "Icon"]   -- (Drop All, Totemic Call, Earth Shield: template icons)
	end
	if icon then SP:DarkIcon(btn, icon, kind, on) end
end
-- every button ShamanPower has made so far (again after a bar or flyout is rebuilt, and on a shape change)
function SP:ApplyIconDark()
	local o = self.opt
	if not (o and (o.iconDark or o.iconDarkCooldown or o.iconDarkReady or self._iconDarked)) then return end   -- never on: today's code path
	self._iconDarked = true
	local tb, cd = self:IconDarkOf("totem"), self:IconDarkOf("cooldown")
	for e = 1, 4 do
		darkButton(self.totemButtons and self.totemButtons[e], "totem", tb)
		local fl = self.totemFlyouts and self.totemFlyouts[e]
		for _, b in ipairs(fl and (fl.allButtons or fl.buttons) or {}) do darkButton(b, "totem", tb) end
		for _, b in ipairs(self.RowsCopies and self:RowsCopies(e) or {}) do darkButton(b, "totem", tb) end
		for _, b in ipairs(self.QuickTotemButtons and self:QuickTotemButtons(e) or {}) do darkButton(b, "totem", tb) end   -- (Quick Totems)
	end
	for _, f in pairs(self.poppedOutFrames or {}) do darkButton(type(f) == "table" and rawget(f, "button"), "totem", tb) end
	darkButton(_G.ShamanPowerAutoDropAll, "totem", tb)
	darkButton(_G.ShamanPowerAutoTotemicCall, "totem", tb)
	darkButton(_G.ShamanPowerEarthShieldBtn, "totem", tb)
	for _, b in ipairs(self.cooldownButtons or {}) do darkButton(b, "cooldown", cd) end
	for _, fl in ipairs({ self.shieldFlyout or false, self.weaponImbueFlyout or false }) do
		if fl then for _, b in ipairs(fl.allButtons or fl.buttons or {}) do darkButton(b, "cooldown", cd) end end
	end
end
-- kind: "totem" (default), "cooldown" or "ready"
function SP:SetIconDark(on, kind)
	if not self.opt then return end
	self.opt[DARK.key[kind] or "iconDark"] = on and true or nil
	self:ApplyIconDark()
	if kind == "ready" and self.UpdateAllReadyReminderAppearance then self:UpdateAllReadyReminderAppearance() end   -- (Ready Reminders draw their own)
end

-- a rebuilt bar or flyout gets the shape (and the dark look) again
for _, name in ipairs({ "CreateTotemButtons", "CreateTotemFlyout", "CreateCooldownBar", "CreateWeaponImbueButton",
	"CreateActiveTotemOverlay", "SetupGCDSwipes", "UpdateCooldownBar", "CreateEarthShieldButton", "CreateESActiveOverlay" }) do
	if type(SP[name]) == "function" then hooksecurefunc(SP, name, function() SP:ApplyIconShapes(); SP:ApplyIconDark() end) end
end

-- Statusbar names for a picker (LibSharedMedia's list: Blizzard's, ShamanPower's
-- four shipped bars, and every texture other installed addons register).
function SP:TextureList()
	local out = {}
	if LSM then for _, name in ipairs(LSM:List("statusbar")) do out[#out + 1] = name end end
	return out
end

-- One look everywhere: the main font, outline and texture for every area (the
-- per-area choices are cleared), and Compact's lines take the texture too.
function SP:ApplyLookEverywhere()
	local o = self.opt
	if not o then return end
	o.fontAreas, o.barTextureAreas = nil, nil
	if o.barTexture then o.compactLineTexture = o.barTexture end
	if self.RefreshFonts then self:RefreshFonts() end
	self:RefreshTextures()
	if self.ApplyCompactStyle and not InCombatLockdown() then pcall(self.ApplyCompactStyle, self) end
end

-- Back to the designed look: fonts, outline, bar textures and Compact's lines.
function SP:ResetLook()
	local o = self.opt
	if not o then return end
	o.fontName, o.fontOutline, o.fontAreas = nil, nil, nil
	o.barTexture, o.barTextureAreas = nil, nil
	o.compactLineTexture = nil
	if self.RefreshFonts then self:RefreshFonts() end
	self:RefreshTextures()
	if self.ApplyCompactStyle and not InCombatLockdown() then pcall(self.ApplyCompactStyle, self) end
end
