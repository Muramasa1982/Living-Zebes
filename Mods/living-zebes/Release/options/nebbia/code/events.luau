--!strict
-- What stirs the mist that its look cannot see for itself: where her shots are, where they end and where her bombs burst. It only looks on.
local Events = {}
local was: { [any]: { any } } = {}

local told = 0

-- What beats the air to stay up in it: half the span of its wings, how hard they drive it down, and how many updates a beat takes, as its
-- pictures show it; one quicker than the eye drives it without a rest.
-- And whether it ever stands on the ground, where it does not beat them: only of those may that be asked.
local WINGS: { [string]: { number } } = {
	ki_hunter_green = { 20, 2.6, 5, 1 }, ki_hunter_yellow = { 20, 2.8, 5, 1 }, ki_hunter_red = { 20, 3.0, 5, 1 },
	rio = { 15, 2.0, 8 }, geruta = { 21, 4.0, 62 }, holtz = { 19, 4.0, 44 },
	mellow = { 8, 1.1, 8 }, mella = { 8, 1.3, 8 }, maridia_fly = { 8, 1.3, 8 }, fireflea = { 9, 0.7, 6 },
	geega = { 8, 1.2, 16 }, zeb = { 8, 1.1, 8 }, zebbo = { 8, 1.1, 8 }, gamet = { 8, 1.3, 6 },
	metroid = { 13, 1.6, 48 }, mochtroid = { 9, 1.0, 40 }, ridley = { 52, 6.5, 60 },
}
-- What blows of itself: which way, how wide and how hard. And what goes about without being alive.
local JETS: { [string]: { number } } = {
	ceres_steam_down = { 0, 1, 7, 3.2 }, ceres_steam_up = { 0, -1, 7, 3.2 }, ceres_steam_left = { -1, 0, 7, 3.2 }, ceres_steam_right = { 1, 0, 7, 3.2 },
	floor_vent = { 0, -1, 9, 1.8 },
}
local MOVES: { [string]: boolean } = { elevator = true, gate = true, escape_gate = true, ceres_elevator_door = true }
-- How hard the ship's engines blow in each thing it does.
local ENGINES: { [string]: number } = { descend_to_land = 4.5, landing_brakes = 6, wait_for_engines = 3.2, fire_up_engines = 5, steady_liftoff = 6, accelerating_liftoff = 6, away = 0 }

-- What each thing is to the air, asked of it once; and where those that move and the doors were. A thing may be gone by the next update, so
-- none is asked anything but as the room gives it.
local kinds: { [any]: any } = {}
local places: { [any]: { number } } = {}
local caps: { [any]: { number } } = {}
-- Whether anything among the room's objects stirs the air: where nothing does, they are looked through only now and then.
local stirs = false
local last_room: any = nil

local function whole(n: number): string
	return tostring(math.floor(n * 10 + 0.5))
end

local function kind_of(thing: any): any
	local kind = kinds[thing]
	if kind == nil then
		local name = string.match(thing:data_file() or "", "([%w_]+)%.json$") or ""
		local jet = JETS[name]
		kind = if name == "gunship" then { is = "ship" } elseif jet ~= nil then { is = "jet", across = jet[1], down = jet[2], span = jet[3], hard = jet[4] }
			elseif MOVES[name] then { is = "mover" } elseif string.sub(name, 1, 9) == "door_cap_" then { is = "cap" } else { is = "" }
		kinds[thing] = kind
	end
	return kind
end

local function objects(room: any, anew: boolean)
	local doors, moved = {}, {}
	stirs = false
	for _, thing in room:objects() do
		local kind = kind_of(thing)
		if kind.is ~= "" then
			local x, y = thing:position()
			if kind.is == "cap" then
				doors[thing] = { x, y }
			else
				stirs = true
				if kind.is == "ship" then
					-- It hangs in the air: the mist lies on the ground beneath it, and not along its back. Its engines blow it out from under it.
					if told % 4 == 0 then
						room:shows("nebbia nave", x, y)
					end
					local hard = ENGINES[tostring(thing:phase())] or 2.2
					if hard > 0 then
						for side = -1, 1, 2 do
							room:shows("nebbia g 15 0 " .. whole(hard), x + 1 + side * 41, y + 58)
						end
					end
				elseif kind.is == "jet" then
					local hard = kind.hard * (0.65 + 0.35 * math.sin(told * 0.19 + x))
					room:shows("nebbia g " .. kind.span .. " " .. whole(kind.across * hard) .. " " .. whole(kind.down * hard), x + kind.across * 8, y + kind.down * 8)
				else
					local before = places[thing]
					moved[thing] = { x, y }
					if before ~= nil then
						local vx, vy = x - before[1], y - before[2]
						if math.abs(vx) + math.abs(vy) > 0.2 and math.abs(vx) + math.abs(vy) < 16 then
							room:shows("nebbia c 140 " .. whole(vx) .. " " .. whole(vy), x, y)
						end
					end
				end
			end
		end
	end
	-- A door that has opened lets the air of the next room in.
	if not anew then
		for thing, at in caps do
			if doors[thing] == nil then
				room:shows("nebbia b porta", at[1], at[2])
			end
		end
	end
	caps, places = doors, moved
end

function Events.step(room: any)
	-- The other air of the room (atmosfera) keeps its light and gives up its mist while this one is here.
	if told % 20 == 0 then
		room:shows("nebbia qui", 0, 0)
	end
	told += 1
	local anew = room ~= last_room
	if anew then
		last_room, kinds = room, {}
	end
	if anew or stirs or told % 16 == 0 then
		objects(room, anew)
	end
	for i, enemy in room:enemies() do
		local wings = kinds[enemy]
		if wings == nil then
			wings = WINGS[string.match(enemy:data_file() or "", "([%w_]+)%.json$") or ""] or false
			kinds[enemy] = wings
		end
		if wings and not enemy:is_dead() and not enemy:is_frozen() and (wings[4] == nil or not enemy:is_on_ground()) then
			-- The stroke down drives it, the one up hardly.
			local hard = if wings[3] < 10 then 1 else math.max(math.sin((told + i * 7) / wings[3] * math.pi * 2), 0) ^ 0.7
			if hard > 0.05 then
				local x, y = enemy:position()
				room:shows("nebbia g " .. wings[1] .. " 0 " .. whole(wings[2] * hard), x, y)
			end
		end
	end
	local there = {}
	for _, shot in room:shots() do
		-- Each drives the air as it is wide and as it is fast: theirs as well as hers.
		local bx, by, bw, bh = shot:area()
		local vx, vy = shot:velocity()
		if string.find((select(2, shot:hit())) or "", "bomb") == nil then
			room:shows("nebbia c " .. whole(math.clamp(math.min(bw, bh) * 0.5 + 4, 6, 20)) .. " " .. whole(vx) .. " " .. whole(vy), bx + bw / 2, by + bh / 2)
		end
		if shot:side() == "player" then
			local x, y = shot:position()
			local _, _, w, h = shot:area()
			local known = was[shot]
			if known == nil then
				local _, kinds = shot:hit()
				known = { x, y, w * h, kinds, false }
			end
			known[1], known[2] = x, y
			if string.find(known[4], "bomb") ~= nil and not known[5] and w * h > known[3] * 1.4 then
				-- A bomb takes up more of the room as it bursts.
				known[5] = true
				room:shows(if string.find(known[4], "power") ~= nil then "nebbia b potente" else "nebbia b bomba", x, y)
			end
			there[shot] = known
		end
	end
	for shot, known in was do
		if there[shot] == nil and not known[5] then
			room:shows(if string.find(known[4], "missile") ~= nil then "nebbia b missile" else "nebbia b colpo", known[1], known[2])
		end
	end
	was = there
end

return Events
