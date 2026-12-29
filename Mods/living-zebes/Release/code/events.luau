--!strict
-- What the enemies' look (looks/viva_nemici) cannot see for itself: each shot of theirs, by what it shows, each hit they take, and how
-- near its end one is that takes many. It only looks on: nothing of play follows from it.
local HEALTH = require("code/vite.luau")
local LIGHT = require("code/hd2d.luau")
local Events = {}

local ids, last_id = {}, 0
local flashes, left, was_there = {}, {}, {}
local updates = 0

-- Only what is still in the room is kept in mind.
local function only_those(of, there)
	local kept = {}
	for thing, what in of do
		if there[thing] then
			kept[thing] = what
		end
	end
	return kept
end

-- How many times over a hit counts on an enemy: by the reaction that names the most of its kinds, once where none does.
local function counts(reactions, kinds: string): number
	local most, times = 0, 1
	for _, reaction in reactions do
		local named, all = 0, true
		for kind in string.gmatch(reaction[1], "%S+") do
			named += 1
			if string.find(" " .. kinds .. " ", " " .. kind .. " ", 1, true) == nil then
				all = false
				break
			end
		end
		if all and named > most then
			most, times = named, reaction[2]
		end
	end
	return times
end

function Events.step(room)
	LIGHT.step(room)
	updates += 1
	-- Her shots as they stood before this update: one that struck may be gone.
	local hers, now = was_there, {}
	local there = {}
	for _, shot in room:shots() do
		there[shot] = true
		local side = shot:side()
		local x, y = shot:position()
		if side == "enemies" then
			if ids[shot] == nil then
				last_id += 1
				ids[shot] = last_id
			end
			room:shows("viva_colpo " .. ids[shot] .. " " .. tostring(shot:shown_timeline()), x, y)
		elseif side == "player" then
			local damage, kinds = shot:hit()
			table.insert(now, { x, y, damage, kinds })
		end
	end
	was_there = now
	for _, enemy in room:enemies() do
		there[enemy] = true
		local x, y = enemy:position()
		local flash = enemy:hurt_flash_left()
		local file = enemy:data_file()
		local tough = HEALTH[file]
		if enemy:is_frozen() then
			room:shows("viva_gelato", x, y)
		end
		if flash > (flashes[enemy] or 0) then
			room:shows("viva_colpito", x, y)
			if tough ~= nil then
				local best, near = nil, 96 * 96
				for _, list in { hers, now } do
					for _, shot in list do
						local away = (shot[1] - x) ^ 2 + (shot[2] - y) ^ 2
						if away < near then
							best, near = shot, away
						end
					end
				end
				if best ~= nil then
					left[enemy] = (left[enemy] or tough[1]) - best[3] * counts(tough[2], best[4])
				end
			end
		end
		flashes[enemy] = flash
		if tough ~= nil and left[enemy] ~= nil and updates % 6 == 0 and not enemy:is_frozen() then
			local share = left[enemy] / tough[1]
			if share <= 0.55 then
				room:shows(if share <= 0.25 then "viva_ferito_2" else "viva_ferito_1", x, y)
			end
		end
	end
	if updates % 120 == 0 then
		ids, flashes, left = only_those(ids, there), only_those(flashes, there), only_those(left, there)
	end
end

return Events
