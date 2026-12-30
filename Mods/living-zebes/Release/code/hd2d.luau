--!strict
-- What the light over the room (looks/hd2d) cannot see for itself: where shots shine and in what colour, where a strong one struck, and
-- which boss is coming apart. It only looks on: nothing of play follows from it.
local LIGHTS = require("code/luci.luau")
local Hd = {}

-- Each shot's colour by its place among the look's (COLOURS there), by the first of these its hit is of.
local KINDS: { { any } } = {
	{ "power_bomb", 9 }, { "bomb", 8 }, { "super_missile", 7 }, { "missile", 6 }, { "ice", 2 }, { "plasma", 5 }, { "wave", 3 }, { "spazer", 4 }, { "beam", 1 },
}
-- The bosses that come apart as they die.
local BOSSES: { [string]: boolean } = {
	["bosses/kraid.json"] = true, ["bosses/phantoon.json"] = true, ["bosses/draygon.json"] = true, ["bosses/ridley.json"] = true,
	["bosses/spore_spawn.json"] = true, ["bosses/botwoon.json"] = true, ["bosses/crocomire.json"] = true, ["bosses/bomb_torizo.json"] = true,
	["bosses/golden_torizo.json"] = true, ["bosses/mother_brain.json"] = true,
}
local was: { [any]: { any } } = {}
local last_room: any, ending: any = nil, nil
-- The bosses seen alive in this room: one that lies dead as it is entered does nothing.
local fought: { [string]: boolean } = {}
local known_kinds: { [string]: { any } } = {}

-- What a shot is to the look, worked out once for each mix of kinds.
local function kind_of(kinds: string): { any }
	local known = known_kinds[kinds]
	if known == nil then
		local spaced, colour = " " .. kinds .. " ", 1
		for _, one in KINDS do
			if string.find(spaced, " " .. one[1] .. " ", 1, true) ~= nil then
				colour = one[2]
				break
			end
		end
		local strong = colour == 6 or colour == 7 or string.find(spaced, " charged ", 1, true) ~= nil
		known = { colour, strong, "hd s " .. colour .. (if strong then " 1" else " 0"), "hd f " .. colour, "hd c " .. colour }
		known_kinds[kinds] = known
	end
	return known
end

function Hd.step(room: any)
	local there = {}
	for _, shot in room:shots() do
		local x, y, w, h = shot:area()
		x, y = x + w / 2, y + h / 2
		if shot:side() == "player" then
			local known = was[shot]
			if known == nil then
				local _, kinds = shot:hit()
				known = { x, y, kind_of(tostring(kinds)), w * h, false }
			end
			known[1], known[2] = x, y
			local kind = known[3]
			if kind[1] < 8 then
				room:shows(kind[3], x, y)
			elseif not known[5] and w * h > known[4] * 1.4 then
				known[5] = true
				room:shows(kind[4], x, y)
			end
			there[shot] = known
		else
			-- An enemy's shines as what it is, and a stone or a thorn does not; where one meets a liquid it is told as a weight.
			local light = LIGHTS[tostring(shot:shown_timeline())]
			if light ~= nil then
				room:shows(if light[2] == 2 then "hd s " .. light[1] .. " 0" else "hd s " .. light[1] .. " 2", x, y)
			else
				room:shows("hd p", x, y)
			end
		end
	end
	local ended = {}
	for shot, known in was do
		if there[shot] == nil and known[3][1] < 8 then
			table.insert(ended, known)
		end
	end
	was = there
	if #ended > 0 then
		local hurt = {}
		for _, enemy in room:enemies() do
			if enemy:hurt_flash_left() > 0 then
				local x, y = enemy:position()
				table.insert(hurt, { x, y })
			end
		end
		for _, known in ended do
			-- A strong one that struck an enemy colours the room; any other only lights where it struck.
			local struck = false
			if known[3][2] then
				for _, at in hurt do
					struck = struck or (math.abs(at[1] - known[1]) < 90 and math.abs(at[2] - known[2]) < 90)
				end
			end
			room:shows(if struck then known[3][4] else known[3][5], known[1], known[2])
		end
	end
	-- A boss with nothing left cracks until it is gone; one that only seemed to die, and rises again, does not fly apart.
	if room ~= last_room then
		last_room, ending, fought = room, nil, {}
	end
	local dying, lives = nil, false
	for _, enemy in room:enemies() do
		local file = enemy:data_file()
		if BOSSES[file] then
			if enemy:energy() > 0 then
				fought[file] = true
			elseif fought[file] then
				local x, y = enemy:position()
				dying = { x, y, file }
			end
			lives = lives or (ending ~= nil and ending[3] == file and enemy:energy() > 0)
		end
	end
	if dying ~= nil then
		room:shows("hd muore", dying[1], dying[2])
	elseif ending ~= nil then
		room:shows(if lives then "hd vive" else "hd finito", ending[1], ending[2])
	end
	ending = dying
end

return Hd
