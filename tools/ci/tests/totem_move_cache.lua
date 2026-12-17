-- client: both
-- Both displays and both spells share one comparison. Use a private totem model.
local SP = ShamanPower
local MB = SP.MANA_BAR
if not (MB and SP.TotemMoveSpell) then skip("no Mana Bar") end
local model = { shadowTotems = {}, auraGen = { player = 1 }, _totemInfoGen = 1 }
local reads, scans = 0, 0
local costs = { [437009] = 380 }
function model:GetElementTotemInfo(i)
	scans = scans + 1
	return self.shadowTotems[i] ~= nil, "test", GetTime(), 30
end
local original = MB.CastCost
MB.CastCost = function(id)
	reads = reads + 1
	return costs[id]
end
local function choose() return SP.TotemMoveSpell(model) end
local ok, err = pcall(function()
	check("empty answer cached", not choose() and not choose() and scans == 4 and reads == 0)
	for i = 1, 4 do
		model.shadowTotems[i] = { name = "test", spellID = i }
		costs[i] = 150
	end
	model._totemInfoGen = 2
	for i = 1, 40 do assert(choose() == 437009) end
	check("forty requests share five cost reads", reads == 5 and scans == 8)
	costs[1] = 50
	model.auraGen.player = 2
	check("aura change favors Recall", choose() == 36936 and reads == 10)
	costs[437009] = 375
	model._moveGen = nil
	check("spell cost change gives cached tie", not choose() and not choose() and reads == 15)
	costs[1] = nil
	model._totemInfoGen = 3
	check("unknown cost cached briefly", not choose() and not choose() and reads == 16)
	costs[1] = 150
	model._moveUntil = 0
	check("retry after expiry", choose() == 437009 and reads == 21)
end)
MB.CastCost = original
if not ok then error(err) end
finish()
