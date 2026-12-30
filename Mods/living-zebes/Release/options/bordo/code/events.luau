--!strict
-- The ship's computer: what Samus has done is counted as she plays, and shown once she is aboard, before the ship asks to save.
-- Nothing is counted in the saved game but as facts of its own, which the game keeps with the rest.
local DATA = require("code/bordo_dati.luau")
local SAVED = require("code/salvataggi.luau")
local GOALS = require("code/bordo_mete.luau")
local Events = {}

-- The page that is none: the land beyond the glass, with the screen put away.
local VIEW, BOOK = 99, 9
local PAGES, BEASTS, OPENS, CLOSES, DIGITS = 9, 5, 34, 21, "0123456789abcdefghijklmnopqrstuv"
-- What is counted besides the kills: shots by weapon (1 to 10), ammunition, kills of any kind, harm taken, updates, pixels gone.
local COUNTS = { "a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8", "a9", "a10", "ammo", "kills", "harm", "time", "way", "deaths", "jumps", "calm", "doors", "t1", "t2", "t3", "t4", "t5", "t6", "view" }
-- What there is to choose on a page: the ways in, the things of the collection, the medals.
local CHOICES: { [number]: number } = { [1] = 8, [6] = 21, [7] = #GOALS.goals, [BOOK] = #GOALS.plates }
local AMMO = { "missiles", "super_missiles", "power_bombs" }
local GEAR = { "varia_suit", "gravity_suit", "morph_ball", "bombs", "spring_ball", "screw_attack", "hi_jump_boots", "space_jump", "speed_booster", "grapple_beam", "xray_scope", "charge_beam", "ice_beam", "wave_beam", "spazer", "plasma_beam" }

local counts: { [string]: number } = {}
-- As they were last written: the value, and which writing of it that was.
local kept: { [string]: { number } } = {}
local id: string?, writing = nil, 0
local updates, last_room = 0, nil
local known_shots, alive = {}, {}
local had: { [string]: number } = {}
local last_x, last_y = nil, nil
-- The screen: open since when, page, row, and how long a way has been held.
local open, page, row, held, done, leaving, sheet, was_firing, was_asking = nil, 1, 1, 0, false, nil, 0, true, true
local picks: { [number]: number } = {}
local calm, dying = 0, false
local beside = false

local function keys(): { string }
	local all = table.clone(COUNTS)
	for i = 1, DATA.many do
		table.insert(all, "k" .. i)
	end
	return all
end
local KEYS = keys()

-- A fact can be written and not unwritten: each writing of a count has a number of its own, and its digits each a fact.
local function write(room, key: string, version: number, value: number)
	local head, place = "bordo." .. key .. "." .. version, 0
	repeat
		local digit = value % 32
		value = value // 32
		place += 1
		room:record_fact(head .. "." .. place .. string.sub(DIGITS, digit + 1, digit + 1))
	until value == 0
	room:record_fact(head)
end

local function read(room, key: string): { number }
	local version = 0
	while room:has_fact("bordo." .. key .. "." .. (version + 1)) do
		version += 1
	end
	local value, times, place = 0, 1, 0
	while version > 0 do
		place += 1
		local found = nil
		for digit = 0, 31 do
			if room:has_fact("bordo." .. key .. "." .. version .. "." .. place .. string.sub(DIGITS, digit + 1, digit + 1)) then
				found = digit
				break
			end
		end
		if found == nil then
			break
		end
		value += found * times
		times *= 32
	end
	return { value, version }
end

-- Whose game this is: another than the one counted has its own counts read; the same one loaded again goes on with what it has.
local function look_whose(room)
	if id ~= nil and room:has_fact("bordo.id." .. id) and (writing == 0 or room:has_fact("bordo.w." .. writing)) and not room:has_fact("bordo.w." .. (writing + 1)) then
		return
	end
	local same = id ~= nil and room:has_fact("bordo.id." .. id) and not room:has_fact("bordo.w." .. (writing + 1))
	writing = 0
	while room:has_fact("bordo.w." .. (writing + 1)) do
		writing += 1
	end
	for _, key in KEYS do
		kept[key] = read(room, key)
		if not same then
			counts[key] = kept[key][1]
		end
	end
	if not same then
		-- Its name: read back digit by digit, or made of how long the game has run, which no two share but by chance.
		local name = ""
		if room:has_fact("bordo.id") then
			for place = 1, 6 do
				for digit = 0, 31 do
					local d = string.sub(DIGITS, digit + 1, digit + 1)
					if room:has_fact("bordo.i" .. place .. d) then
						name ..= d
						break
					end
				end
			end
		else
			local player = room:player()
			local x, y = player:position()
			local seed = math.floor(updates * 7919 + x * 131 + y * 17 + player:amount("energy") * 3) % 1073741824
			for place = 1, 6 do
				local digit = seed % 32
				seed = seed // 32
				local d = string.sub(DIGITS, digit + 1, digit + 1)
				room:record_fact("bordo.i" .. place .. d)
				name ..= d
			end
			room:record_fact("bordo.id")
			room:record_fact("bordo.id." .. name)
			-- A game begun before: the rooms something was taken, opened or beaten in are rooms she has been in.
			for i, proofs in DATA.proofs do
				for _, fact in proofs do
					if room:has_fact(fact) then
						room:record_fact("bordo.r" .. i)
						break
					end
				end
			end
		end
		id = name
	end
end

local function keep(room)
	local changed = false
	for _, key in KEYS do
		local value = counts[key] or 0
		local was = kept[key] or { 0, 0 }
		if value ~= was[1] then
			kept[key] = { value, was[2] + 1 }
			write(room, key, was[2] + 1, value)
			changed = true
		end
	end
	if changed then
		writing += 1
		room:record_fact("bordo.w." .. writing)
	end
end

local function add(key: string, by: number)
	counts[key] = (counts[key] or 0) + by
end

local function weapon(kinds: string): string?
	local has = function(kind: string): boolean
		return string.find(" " .. kinds .. " ", " " .. kind .. " ", 1, true) ~= nil
	end
	if has("super_missile") then
		return "a9"
	elseif has("missile") then
		return "a8"
	elseif has("power_bomb") then
		return "a10"
	elseif has("bomb") then
		return "a7"
	elseif has("charged") then
		return "a6"
	elseif has("plasma") then
		return "a5"
	elseif has("spazer") then
		return "a4"
	elseif has("wave") then
		return "a3"
	elseif has("ice") then
		return "a2"
	elseif has("beam") then
		return "a1"
	end
	return nil
end

local function count(room, player)
	add("time", 1)
	local x, y = player:position()
	if last_x ~= nil then
		local far = math.abs(x - last_x) + math.abs(y - last_y)
		if far < 24 then
			add("way", far)
		end
	end
	last_x, last_y = x, y
	local here = DATA.rooms[room:path()]
	if here ~= nil then
		add("t" .. here[2], 1)
	end
	if player:pressed("jump") and player:is_on_ground() then
		add("jumps", 1)
	end
	if player:is_dying() ~= dying then
		dying = not dying
		if dying then
			add("deaths", 1)
		end
	end
	calm += 1
	-- What she fires: a beam that leaves as three is one shot.
	local there, fired = {}, {}
	for _, shot in room:shots() do
		there[shot] = true
		if not known_shots[shot] and shot:side() == "player" then
			local _, kinds = shot:hit()
			local by = weapon(kinds)
			if by ~= nil then
				fired[by] = true
			end
		end
	end
	known_shots = there
	for by in fired do
		if by ~= "a8" and by ~= "a9" and by ~= "a10" then
			add(by, 1)
		end
	end
	for i, what in AMMO do
		local now = player:amount(what)
		local spent = (had[what] or now) - now
		if spent > 0 and spent < 12 then
			add("a" .. (7 + i), spent)
			add("ammo", spent)
		end
		had[what] = now
	end
	local energy = player:amount("energy")
	if had.energy ~= nil and energy < had.energy then
		add("harm", had.energy - energy)
		calm = 0
	end
	had.energy = energy
	counts.calm = math.max(counts.calm or 0, calm)
	-- The enemies: known once she has one before her, and counted as it dies.
	local still = {}
	for _, enemy in room:enemies() do
		local kind = DATA.kinds[enemy:data_file()]
		if kind ~= nil then
			local dead = enemy:is_dead()
			if dead and alive[enemy] then
				add("k" .. kind, 1)
				add("kills", 1)
			end
			still[enemy] = not dead
			if updates % 16 == 0 and not dead and not room:has_fact("bordo.s" .. kind) then
				local ex, ey = enemy:position()
				if math.abs(ex - x) < 190 and math.abs(ey - y) < 110 then
					room:record_fact("bordo.s" .. kind)
					room:shows("bordo nuovo " .. DATA.names[kind], 0, 0)
				end
			end
		end
	end
	alive = still
end

-- What the goals and the plates are measured by, as things stand.
local METROIDS, PIRATES, FRIENDS = {}, {}, {}
for i, name in DATA.names do
	if name == "METROID" or name == "MOCHTROID" then
		table.insert(METROIDS, i)
	elseif string.find(name, "PIRATE", 1, true) ~= nil then
		table.insert(PIRATES, i)
	elseif name == "DACHORA" or name == "ETECOON" then
		table.insert(FRIENDS, i)
	end
end
local function gauges(room, player): { [string]: number }
	local m: { [string]: number } = { kills = counts.kills or 0, ammo = counts.ammo or 0, way = (counts.way or 0) / 25, jumps = counts.jumps or 0, calm = (counts.calm or 0) / 60, deaths = counts.deaths or 0, minutes = (counts.time or 0) / 3600, view = (counts.view or 0) / 60, saves = SAVED.of(room), shots = 0, seen = 0, items = 0, rooms = 0, bosses = 0, gear = 0, metroids = 0, pirates = 0, friends = 0, energy = 0, plates = 0, varia = if player:owns("varia_suit") then 1 else 0 }
	for i = 1, 10 do
		m.shots += counts["a" .. i] or 0
	end
	for i = 1, DATA.many do
		if (counts["k" .. i] or 0) > 0 or room:has_fact("bordo.s" .. i) then
			m.seen += 1
		end
	end
	for _, i in METROIDS do
		m.metroids += counts["k" .. i] or 0
	end
	for _, i in PIRATES do
		m.pirates += counts["k" .. i] or 0
	end
	for _, i in FRIENDS do
		m.friends += if room:has_fact("bordo.s" .. i) then 1 else 0
	end
	for _, thing in GEAR do
		m.gear += if player:owns(thing) then 1 else 0
	end
	for _, items in DATA.items do
		for _, item in items do
			m.items += if room:has_fact(item) then 1 else 0
		end
	end
	for _, item in DATA.tanks[1] do
		m.energy += if room:has_fact(item) then 1 else 0
	end
	for i, fact in DATA.bosses do
		local beaten = if room:has_fact(fact) then 1 else 0
		m["boss" .. i] = beaten
		m.bosses += beaten
	end
	local been, of = { 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0, 0 }
	for _, one in DATA.rooms do
		of[one[2]] += 1
		if room:has_fact("bordo.r" .. one[1]) then
			been[one[2]] += 1
			m.rooms += 1
		end
	end
	for area = 1, 6 do
		m["area" .. area] = math.floor(100 * been[area] / math.max(of[area], 1))
	end
	for i = 1, #GOALS.plates do
		m.plates += if room:has_fact("bordo.q" .. i) then 1 else 0
	end
	m.percent = math.floor(100 * (m.items / 100 + m.rooms / 255 + m.bosses / 10 + m.seen / DATA.many) / 4)
	return m
end

-- What has been reached since it was last asked is kept with the game, and told of as it comes; what a game begun before had already
-- reached is told of all at once.
local function reached(room, player)
	local m, new, first = gauges(room, player), {}, not room:has_fact("bordo.mete")
	for i, one in GOALS.plates do
		if m[one[1]] >= one[2] and not room:has_fact("bordo.q" .. i) then
			room:record_fact("bordo.q" .. i)
			m.plates += 1
			table.insert(new, "bordo tavola " .. i)
		end
	end
	for i, one in GOALS.goals do
		if m[one[1]] >= one[2] and not room:has_fact("bordo.g" .. i) then
			room:record_fact("bordo.g" .. i)
			table.insert(new, "bordo meta " .. i)
		end
	end
	if first then
		room:record_fact("bordo.mete")
		if #new > 3 then
			room:shows("bordo somma " .. #new, 0, 0)
			return
		end
	end
	for _, cue in new do
		room:shows(cue, 0, 0)
	end
end

-- All the screen shows, as one line: figures, energy and arms, gear, the areas, the bosses, the enemies.
local function told(room, player): string
	local parts = {}
	local figures = {}
	for _, key in COUNTS do
		table.insert(figures, tostring(math.floor(counts[key] or 0)))
	end
	table.insert(parts, table.concat(figures, ","))
	local arms = {}
	for _, what in { "energy", "reserve_energy", "missiles", "super_missiles", "power_bombs" } do
		table.insert(arms, player:amount(what) .. "-" .. player:capacity(what))
	end
	table.insert(parts, table.concat(arms, ","))
	local gear = {}
	for _, thing in GEAR do
		table.insert(gear, if player:owns(thing) then "1" else "0")
	end
	table.insert(parts, table.concat(gear, ""))
	local areas, been, of = {}, {}, {}
	for _, room_of in DATA.rooms do
		of[room_of[2]] = (of[room_of[2]] or 0) + 1
		if room:has_fact("bordo.r" .. room_of[1]) then
			been[room_of[2]] = (been[room_of[2]] or 0) + 1
		end
	end
	for area, items in DATA.items do
		local found = 0
		for _, item in items do
			if room:has_fact(item) then
				found += 1
			end
		end
		table.insert(areas, found .. "-" .. #items .. "-" .. (been[area] or 0) .. "-" .. of[area])
	end
	table.insert(parts, table.concat(areas, ","))
	local bosses = {}
	for _, fact in DATA.bosses do
		table.insert(bosses, if room:has_fact(fact) then "1" else "0")
	end
	table.insert(parts, table.concat(bosses, ""))
	local kinds = {}
	for i = 1, DATA.many do
		local kills = counts["k" .. i] or 0
		table.insert(kinds, if kills > 0 or room:has_fact("bordo.s" .. i) then tostring(kills) else "")
	end
	table.insert(parts, table.concat(kinds, ","))
	local tanks = {}
	for _, places in DATA.tanks do
		local found = 0
		for _, item in places do
			if room:has_fact(item) then
				found += 1
			end
		end
		table.insert(tanks, found .. "-" .. #places)
	end
	table.insert(parts, table.concat(tanks, ","))
	table.insert(parts, tostring(SAVED.of(room)))
	-- The suit she has on now, whichever she owns.
	table.insert(parts, if player:can("gravity_look") then "2" elseif player:can("varia_look") then "1" else "0")
	local held_goals, held_plates, m = {}, {}, {}
	for i = 1, #GOALS.goals do
		table.insert(held_goals, if room:has_fact("bordo.g" .. i) then "1" else "0")
	end
	for i = 1, #GOALS.plates do
		table.insert(held_plates, if room:has_fact("bordo.q" .. i) then "1" else "0")
	end
	for name, value in gauges(room, player) do
		table.insert(m, name .. ":" .. math.floor(value))
	end
	table.insert(parts, table.concat(held_goals, ""))
	table.insert(parts, table.concat(held_plates, ""))
	table.insert(parts, table.concat(m, ","))
	return table.concat(parts, ";")
end

local function browse(room, player)
	-- Shut before the ship asks, since its question holds everything still.
	if leaving ~= nil then
		leaving -= 1
		if leaving <= 0 then
			open, done, leaving = nil, true, nil
		end
		return
	end
	local age = updates - open
	if page == VIEW then
		add("view", 1)
	end
	local moved = false
	-- Told by what is held as well: a press of the shot is kept from her while she faces us.
	local firing = player:holds("attack") or player:holds("cancel")
	local shot = firing and not was_firing
	was_firing = firing
	-- By what is held too, whichever way of playing answers it: keys, a controller, a finger on the glass.
	local asks = player:holds("jump") or player:holds("confirm")
	local leaves = asks and not was_asking or player:pressed("jump") or player:pressed("confirm")
	was_asking = asks
	if age > OPENS then
		if page == VIEW and not leaves and (shot or player:pressed("left") or player:pressed("right") or player:pressed("up") or player:pressed("down") or player:pressed("menu_left") or player:pressed("menu_right")) then
			-- The screen comes back.
			page, sheet = if player:pressed("left") or player:pressed("menu_left") then PAGES else 1, 0
			room:play_sound("samus_menu_cursor")
			room:shows("bordo vedi " .. page .. " " .. row .. " " .. sheet .. " " .. (picks[page] or 1), 0, 0)
			return
		elseif shot and page == BEASTS then
			sheet, moved = (sheet + 1) % 3, true
		elseif shot and page == BOOK then
			sheet, moved = 1 - sheet, true
		elseif shot and page == 1 then
			page, sheet, moved = (picks[1] or 1) + 1, 0, true
		elseif leaves then
			-- One press, from wherever she is, and she goes: what lets her out is never a thing to be found.
			room:play_sound("samus_menu_confirm")
			room:shows("bordo chiudi", 0, 0)
			leaving = CLOSES
			return
		end
		if (player:pressed("right") or player:pressed("menu_right")) then
			-- Before the first page and past the last the screen is put away, and the land is before her.
			page, moved, sheet = if page == PAGES then VIEW else page + 1, true, 0
		elseif (player:pressed("left") or player:pressed("menu_left")) then
			page, moved, sheet = if page == 1 then VIEW else page - 1, true, 0
		end
		local way = if player:holds("down") then 1 elseif player:holds("up") then -1 else 0
		held = if way == 0 then 0 else held + 1
		local steps = way ~= 0 and (held == 1 or held > 18 and held % 4 == 0)
		if steps and CHOICES[page] ~= nil then
			picks[page], moved = ((picks[page] or 1) - 1 + way) % CHOICES[page] + 1, true
		elseif steps and page == BEASTS then
			row, moved = math.clamp(row + way, 1, DATA.many), true
		end
		if moved then
			room:play_sound("samus_menu_cursor")
		end
	end
	room:shows("bordo vedi " .. page .. " " .. row .. " " .. sheet .. " " .. (picks[page] or 1), 0, 0)
end

function Events.step(room)
	updates += 1
	local player = room:player()
	local path = room:path()
	if path ~= last_room or updates % 60 == 0 then
		look_whose(room)
		if path ~= last_room then
			if last_room ~= nil then
				add("doors", 1)
			end
			last_room, last_x, known_shots, alive = path, nil, {}, {}
			had = {}
			local here = DATA.rooms[path]
			if here ~= nil then
				room:record_fact("bordo.r" .. here[1])
			end
		end
	end
	if open == nil then
		count(room, player)
		if updates % 90 == 45 and id ~= nil then
			reached(room, player)
		end
	end
	local near = false
	for _, thing in room:objects() do
		local file = thing:data_file()
		-- The creatures that are no enemies have their sheets too.
		local kind = DATA.kinds[file]
		if kind ~= nil and updates % 16 == 0 and not room:has_fact("bordo.s" .. kind) then
			local x, y = thing:position()
			local px, py = player:position()
			if math.abs(px - x) < 190 and math.abs(py - y) < 110 then
				room:record_fact("bordo.s" .. kind)
				room:shows("bordo nuovo " .. DATA.names[kind], 0, 0)
			end
		end
		if file == "objects/gunship.json" then
			local phase = tostring(thing:phase())
			-- Where the game no longer lets its hatch be held (2.3.0, not yet out), the computer rests, and the ship does as it always did.
			local holds = (thing :: any).set_phase ~= nil
			if phase == "ask_to_save" and not done and holds then
				if open == nil then
					open, held, page, sheet = updates, 0, 1, 0
					keep(room)
					reached(room, player)
					room:shows("bordo dati " .. told(room, player), 0, 0)
					room:play_sound("samus_menu_confirm")
				end
				-- The hatch is held shut over her: the ship asks only once she has done.
				thing:set_phase("wait_for_hatch_to_close")
				thing:set_timer(2)
			elseif open == nil and phase ~= "wait_for_hatch_to_close" and phase ~= "refill_or_leave" and phase ~= "ask_to_save" then
				done = false
			elseif open ~= nil then
				thing:set_timer(2)
			end
			if open ~= nil then
				browse(room, player)
			end
		elseif string.find(file, "save_station", 1, true) then
			local x, y = thing:position()
			local px, py = player:position()
			near = near or math.abs(px - x) < 40 and math.abs(py - y) < 72
		end
	end
	-- She steps up to where the game is saved: the counts go with it.
	if near and not beside then
		keep(room)
	end
	beside = near
end

return Events
