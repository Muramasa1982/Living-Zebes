--!strict
-- Where the wounds of the ones made of several pictures open: the middle of each on its picture, and how long its tears are. All the
-- others tear where their bodies are (nemici.luau).
local Squarci = {}

-- By boss: which of its pictures, how wide they are where they are drawn for the left alone, whether they lie in front, and the wounds.
local OF: { [string]: { any } } = {
	["bosses/kraid.json"] = {
		{ "/head_", nil, true, { { 87, 35, 20 }, { 135, 19, 16 }, { 129, 66, 18 } } },
		{ "/body%.png", nil, false, { { 60, 70, 15 }, { 128, 90, 16 }, { 100, 36, 13 } } },
	},
	["bosses/phantoon.json"] = { { "/phantoon_body", nil, false, { { 22, 22, 15 }, { 58, 32, 16 }, { 22, 48, 11 }, { 62, 58, 9 } } } },
	["bosses/ridley.json"] = { { "/ridley_body_", 104, false, { { 66, 62, 11 }, { 50, 27, 8 }, { 62, 84, 9 }, { 36, 45, 7 } } } },
	["bosses/ceres_ridley.json"] = { { "/ridley_body_", 104, false, { { 66, 62, 11 }, { 50, 27, 8 }, { 62, 84, 9 }, { 36, 45, 7 } } } },
	["bosses/draygon.json"] = { { "/draygon_body_", 128, false, { { 78, 46, 16 }, { 18, 15, 11 }, { 68, 74, 15 }, { 96, 60, 11 } } } },
	["bosses/spore_spawn.json"] = { { "/spore_spawn_", nil, true, { { 30, 52, 13 }, { 68, 88, 13 }, { 66, 50, 10 }, { 28, 86, 10 } } } },
	["bosses/botwoon.json"] = { { "/botwoon_head_", nil, true, { { 24, 26, 5 } } } },
	["bosses/mother_brain.json"] = {
		{ "/mother_brain_head_", nil, false, { { 17, 15, 9 }, { 38, 14, 9 }, { 12, 31, 7 } } },
		{ "/mother_brain_body_", nil, false, { { 30, 48, 13 }, { 28, 72, 11 }, { 46, 30, 9 }, { 50, 72, 9 } } },
	},
}
-- How far each half of Spore Spawn's shell has gone from the other.
local APART = { cracked = 4, ajar = 8, parting = 12, half_open = 16, wide_opening = 20, nearly_open = 22, open = 24, open_core_bright = 24, open_core_glowing = 24 }

-- The wounds on one of a boss's pictures, and whether it lies in front; none where it has none. The second says whether it is a boss
-- told of here at all.
function Squarci.on(definition: string, picture: any): ({ any }?, boolean, boolean)
	local parts = OF[definition]
	if parts == nil then
		return nil, false, false
	end
	local path = picture:picture()
	for _, part in parts do
		if string.find(path, part[1]) ~= nil then
			local places = {}
			local over = if part[2] ~= nil and string.find(path, "right") ~= nil then part[2] - 1 else nil
			local apart = APART[string.match(path, "/spore_spawn_([%a_]+)%.png$") or ""] or 0
			for _, place in part[4] do
				local x = if over ~= nil then over - place[1] else place[1]
				local y = place[2] + (if place[2] < 69 then -apart else apart)
				table.insert(places, { if picture:mirrored() then picture:width() - 1 - x else x, y, place[3] })
			end
			return places, part[3], true
		end
	end
	return nil, false, true
end

return Squarci
