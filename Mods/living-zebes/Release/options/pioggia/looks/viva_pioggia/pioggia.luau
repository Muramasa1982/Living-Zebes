--!strict
-- The rain as water: each drop has its size, and so its speed and how readily the wind turns it; it breaks on what is there to meet it.
-- Presentation alone: nothing of play reads it.
local SCAFO = require("looks/viva_pioggia/scafo.luau")
local ABOVE, BELOW = SCAFO.above, SCAFO.below
local Pioggia = {}

-- How many fall at once, near and far; how far past the display's sides they go on.
local NEAR, FAR, ASIDE, OVER = 230, 170, 26, 40
-- The steady wind, across for each pixel fallen, and the gusts over it.
local STEADY, GUST = 0.16, 0.75
-- The ship's picture from its place, and its size; and the blocks nobody sees, which hold Samus up on it from before it has come.
local LEFT, TOP, WIDE = -95, -26, 192
local BLOCKS = { x = 1056, y = 1088, right = 1264, bottom = 1200 }
-- How much water runs and drips at once, at most.
local RUNS, DRIPS = 26, 40
local floor, abs, sqrt, max, min = math.floor, math.abs, math.sqrt, math.max, math.min

-- ---------------------------------------------------------------- what is solid

-- A tile: 0 open, 1 whole, 2 asked pixel by pixel. Kept as first asked, and asked again now and then, as blocks break and grow back.
local function tile_of(self: any, column: number, row: number): number
	local x, y = column * 16, row * 16
	if x >= BLOCKS.x and x < BLOCKS.right and y >= BLOCKS.y and y < BLOCKS.bottom and self.seen:tile_picture_at(x + 8, y + 8) == "" then
		return 0
	end
	local seen, solid = self.seen, 0
	for down = 0, 15, 5 do
		for across = 0, 15, 5 do
			if seen:solid_at(x + across, y + down) then
				solid += 1
			end
		end
	end
	return if solid == 0 then 0 elseif solid == 16 then 1 else 2
end

local function solid(self: any, x: number, y: number): boolean
	if y < 0 or x < 0 or x >= self.wide or y >= self.high then
		return false
	end
	local column, row = x // 16, y // 16
	local key = row * 1024 + column
	local tile = self.tiles[key]
	if tile == nil then
		tile = tile_of(self, column, row)
		self.tiles[key] = tile
	end
	return tile == 1 or (tile == 2 and self.seen:solid_at(floor(x), floor(y)))
end

-- ---------------------------------------------------------------- water that has landed

local function drip(self: any, x: number, y: number, vx: number, vy: number)
	if #self.drips < DRIPS then
		table.insert(self.drips, { x = x, y = y, vx = vx, vy = vy, age = 0 })
	end
end

-- A drop breaks on the ground: a crown thrown up and out, leaning away from a slope, and on the flat a ring that opens a moment.
local function breaks(self: any, x: number, y: number, big: boolean, vx: number)
	local tilt = 0
	if not solid(self, x - 3, y) then
		tilt -= 1
	end
	if not solid(self, x + 3, y) then
		tilt += 1
	end
	if solid(self, x - 3, y - 3) then
		tilt += 1
	end
	if solid(self, x + 3, y - 3) then
		tilt -= 1
	end
	local strong = if big then 1 else 0.6
	for _ = 1, if big then 3 + self:random_below(2) else 1 + self:random_below(2) do
		local up = (0.42 + self:random() * 0.62) * strong
		self:throw("schizzo", x, y - 1, (self:random() * 2 - 1) * 0.55 * strong + vx * 0.16 + tilt * 0.45, -up, { life = 9 + self:random_below(10) })
	end
	if big and self:random() < 0.05 then
		self:throw("acido", x, y - 1, self.wind * 0.5 + (self:random() - 0.5) * 0.1, -0.12 - self:random() * 0.1, { life = 30 + self:random_below(26) })
	end
	if big and tilt == 0 and #self.rings < 40 and self:random() < 0.5 then
		table.insert(self.rings, { x = floor(x), y = floor(y), age = 0 })
	elseif tilt ~= 0 and #self.runs < RUNS and self:random() < 0.12 then
		table.insert(self.runs, { x = x, y = floor(y), way = if tilt > 0 then 1 else -1, speed = 0.3, age = 0 })
	end
end

-- And on a body: smaller, and carried along with it.
local function sprays(self: any, x: number, y: number, way: number, big: boolean, vx: number, vy: number)
	for _ = 1, if big then 2 else 1 do
		if #self.sprays < 90 then
			table.insert(self.sprays, { x = x, y = y - 1, vx = way * (0.15 + self:random() * 0.5) + (self:random() - 0.5) * 0.5 + vx, vy = -0.25 - self:random() * 0.55 + min(vy, 0.5), age = self:random_below(5) })
		end
	end
end

local function lands(self: any)
	local ship = self.ship
	-- Rings.
	for i = #self.rings, 1, -1 do
		local ring = self.rings[i]
		ring.age += 1
		if ring.age > 8 then
			self.rings[i] = self.rings[#self.rings]
			self.rings[#self.rings] = nil
		end
	end
	-- What runs down the slopes.
	for i = #self.runs, 1, -1 do
		local run = self.runs[i]
		run.age += 1
		local gone = run.age > 110
		if run.hull then
			-- Along the hull, faster where it falls away more, and off its edge.
			local at = floor(run.x) + 1
			local ahead = ABOVE[at + run.way * 2]
			if ship == nil then
				gone = true
			elseif ahead == nil or ahead < 0 then
				drip(self, ship.x + LEFT + run.x, ship.y + TOP + BELOW[max(min(at, WIDE - 2), 3)], run.way * 0.2, 0)
				gone = true
			else
				local falls = ahead - ABOVE[at]
				if falls < 0 then
					run.way, run.speed = -run.way, 0.1
				end
				run.speed = min(run.speed + 0.012 + max(falls, 0) * 0.03, 1.6) * 0.97
				run.x += run.way * run.speed / (1 + max(falls, 0) * 0.5)
			end
		else
			run.speed = min(run.speed + 0.03, 1)
			local x, y = run.x + run.way * run.speed, run.y
			if solid(self, x, y - 1) then
				gone = true
			else
				local down = 0
				while down <= 4 and not solid(self, x, y + down) do
					down += 1
				end
				if down > 4 then
					drip(self, x, y, run.way * 0.35, 0.2)
					gone = true
				end
				run.x, run.y = x, y + down
			end
		end
		if gone then
			self.runs[i] = self.runs[#self.runs]
			self.runs[#self.runs] = nil
		end
	end
	-- What drips: it starts from rest and gathers speed.
	for i = #self.drips, 1, -1 do
		local one = self.drips[i]
		one.age += 1
		one.vy = min(one.vy + 0.17, 6)
		one.vx += (self.wind * one.vy - one.vx) * 0.02
		local x, y = one.x + one.vx, one.y + one.vy
		if solid(self, x, y) then
			y = floor(y)
			while y > one.y - 1 and solid(self, x, y - 1) do
				y -= 1
			end
			breaks(self, x, y, one.vy > 3, 0)
			one.age = 999
		end
		one.x, one.y = x, y
		if one.age > 200 then
			self.drips[i] = self.drips[#self.drips]
			self.drips[#self.drips] = nil
		end
	end
	for i = #self.sprays, 1, -1 do
		local one = self.sprays[i]
		one.age += 1
		one.vy += 0.13
		one.x += one.vx
		one.y += one.vy
		if one.age > 13 or solid(self, one.x, one.y) then
			self.sprays[i] = self.sprays[#self.sprays]
			self.sprays[#self.sprays] = nil
		end
	end
end

-- ---------------------------------------------------------------- the drops that fall

-- Whether rain comes down to a place on the wind as it blows, from the top of the display: past no ground and no hull.
local function open_above(self: any, x: number, y: number, top: number): boolean
	local ship = self.ship
	for up = 0, y - top, 8 do
		local from_x, from_y = x - self.wind * up, y - up
		if solid(self, from_x, from_y) then
			return false
		end
		if ship ~= nil then
			local at = ABOVE[floor(from_x - ship.x - LEFT) + 1]
			local down = from_y - ship.y - TOP
			if at ~= nil and at >= 0 and down >= at and down < 88 then
				return false
			end
		end
	end
	return true
end

-- A new drop over the display, as far aside as the wind will bring it back from.
local function anew(self: any, drop: any, view: any, anywhere: boolean)
	local fall = view.height + OVER
	local blown = self.wind * fall
	local from = view.x - ASIDE - max(blown, 0)
	drop.x = from + self:random() * (view.width + 2 * ASIDE + abs(blown))
	drop.y = if anywhere then view.y - OVER + self:random() * fall else view.y - 2 - self:random() * OVER
	-- The bigger falls faster, is longer, and the wind turns it less.
	local big = self:random()
	if drop.near then
		drop.vy, drop.long, drop.turns, drop.seen = 8.3 + big * 2.2, 10 + floor(big * 4.99), 0.10 - big * 0.045, 0.66 + big * 0.18
	else
		drop.vy, drop.long, drop.turns, drop.seen = 5.6 + big * 1.5, 6 + floor(big * 2.99), 0.16 - big * 0.05, 0.34 + big * 0.14
	end
	drop.vx = self.wind * drop.vy
	drop.falls = self.raining
	if anywhere and not open_above(self, drop.x, drop.y, view.y - OVER) then
		drop.y = view.y - 2 - self:random() * OVER
	end
end

-- Everything it may break on, as an oval that lies in its body; where each is, how it moves.
local function bodies(self: any, view: any): { any }
	local found, was, now = {}, self.were or {}, {}
	local function add(id: any, body: any, share: number)
		local wide, high = body.width * 0.5 * share, body.height * 0.5
		local x, y = body.x + body.width * 0.5, body.y + high
		if wide < 3 or high < 3 or x + wide < view.x or x - wide > view.x + view.width or y + high < view.y or y - high > view.y + view.height then
			return
		end
		local before = was[id]
		now[id] = { x = x, y = y }
		table.insert(found, { x = x, y = y, wide = wide, high = high, vx = if before then math.clamp(x - before.x, -6, 6) else 0, vy = if before then math.clamp(y - before.y, -6, 6) else 0 })
	end
	add(0, self.seen:player():body(), 0.95)
	for i, enemy in self.seen:enemies() do
		if i > 8 then
			break
		end
		add(i, enemy:body(), 0.9)
	end
	self.were = now
	return found
end

local function blows(self: any)
	-- Between gusts the steady wind; a gust, due after a wait of its own, eases in and out, mostly the wind's own way.
	if self.gust == 0 then
		self.until_gust -= 1
		if self.until_gust <= 0 then
			local strength = GUST * (0.45 + 0.55 * self:random())
			self.gust = if self:random() < 0.7 then strength else -strength
			self.lasts, self.blown = 48 + self:random() * 60, 0
		end
	else
		self.blown += 1
		if self.blown >= self.lasts then
			self.gust, self.until_gust = 0, 150 + self:random() * 270
		end
	end
	self.wind = STEADY + (if self.gust == 0 then 0 else self.gust * math.sin(math.pi * min(self.blown / self.lasts, 1)))
end

local function falls(self: any, view: any)
	local ship, met = self.ship, bodies(self, view)
	local left, right, bottom = view.x - ASIDE, view.x + view.width + ASIDE, view.y + view.height + 16
	local tiles, wind, wide, high = self.tiles, self.wind, self.wide, self.high
	local hull_x, hull_y = 0, 0
	if ship ~= nil then
		hull_x, hull_y = ship.x + LEFT, ship.y + TOP
	end
	for _, drop in self.drops do
		if not drop.falls then
			if self.raining and self:random() < 0.05 then
				anew(self, drop, view, false)
			end
			continue
		end
		drop.vx += (wind * drop.vy - drop.vx) * drop.turns
		if ship ~= nil and ship.blast > 0 then
			-- The ship's field drives the rain out from under it.
			local off, under = drop.x - ship.x, drop.y - ship.y - 60
			if under > 0 and under < 84 and abs(off) < 112 then
				drop.vx += (if off < 0 then -1 else 1) * ship.blast * (1 - under / 84)
			end
		end
		local was_x, was_y = drop.x, drop.y
		local x, y = was_x + drop.vx, was_y + drop.vy
		local over = false
		-- The ship.
		if ship ~= nil then
			local at = floor(x - hull_x) + 1
			local top = ABOVE[at]
			if top ~= nil and top >= 0 then
				local down = y - hull_y
				if down >= top and down <= BELOW[at] then
					-- Only one that comes from over it breaks on it; one it comes down upon is gone.
					if was_y - hull_y - ship.vy <= top + 3 then
						local lean = (ABOVE[min(at + 3, WIDE)] or top) - (ABOVE[max(at - 3, 1)] or top)
						sprays(self, x, hull_y + top, math.clamp(lean * 0.12, -1, 1), drop.near, ship.vx * 0.6, ship.vy)
						if #self.runs < RUNS and self:random() < 0.08 then
							table.insert(self.runs, { hull = true, x = at - 1, y = 0, way = if at < WIDE / 2 then -1 else 1, speed = 0.1, age = -80 })
						end
					end
					over = true
				end
			end
		end
		-- Samus and the others.
		if not over then
			for _, body in met do
				local across = (x - body.x) / body.wide
				if across > -1 and across < 1 then
					local edge = body.high * sqrt(1 - across * across)
					local down = y - body.y
					if down >= -edge and down <= edge then
						if was_y - body.y - body.vy <= -edge + 4 then
							sprays(self, x, body.y - edge, across, drop.near, body.vx * 0.5, body.vy)
						end
						over = true
						break
					end
				end
			end
		end
		-- The ground.
		if not over and x >= 0 and y >= 0 and x < wide and y < high then
			local tile = tiles[(y // 16) * 1024 + x // 16]
			if tile ~= 0 and solid(self, x, y) then
				over = true
				if was_x >= 0 and was_x < wide and not solid(self, was_x, was_y) then
					local steps = floor(drop.vy)
					for step = 1, steps do
						local at_x, at_y = was_x + drop.vx * step / steps, was_y + drop.vy * step / steps
						if solid(self, at_x, at_y) then
							if at_x > left and at_x < right and at_y < bottom then
								breaks(self, at_x, floor(at_y), drop.near, drop.vx)
							end
							break
						end
					end
				end
			end
		end
		drop.x, drop.y = x, y
		if over or y > bottom then
			anew(self, drop, view, false)
		elseif x < left - max(wind, 0) * (y - view.y + OVER) - 60 or x > right - min(wind, 0) * (y - view.y + OVER) + 60 then
			anew(self, drop, view, false)
		end
	end
end

-- ---------------------------------------------------------------- the storm

local function jagged(self: any, pixels: { any }, x: number, y: number, to: number, lean: number): { any }
	local joints = { { x = x, y = y } }
	while y < to do
		local next_x, next_y = x + lean + self:random_below(9) - 4, min(to, y + 3 + self:random_below(7))
		for row = 1, next_y - y do
			table.insert(pixels, { x = x + math.round((next_x - x) * row / (next_y - y)), y = y + row })
		end
		x, y = next_x, next_y
		table.insert(joints, { x = x, y = y })
	end
	return joints
end

local function strikes(self: any, view: any)
	local pixels: { any } = {}
	local bottom = floor(view.height * (0.55 + self:random() * 0.25))
	local across, open = 0, -1
	for _ = 1, 12 do
		local at, sky = floor(view.width * (0.08 + self:random() * 0.84)), 0
		for y = 0, bottom, 8 do
			if self.seen:tile_picture_at(view.x + at, view.y + y) == "" then
				sky += 1
			end
		end
		if sky > open then
			across, open = at, sky
		end
	end
	local joints = jagged(self, pixels, across, 0, bottom, 0)
	self.trunk = #pixels
	for _ = 1, 1 + self:random_below(2) do
		local from = joints[2 + self:random_below(max(1, #joints * 2 // 3 - 1))]
		if from ~= nil then
			jagged(self, pixels, from.x, from.y, from.y + floor((bottom - from.y) * (0.33 + self:random() * 0.17)), if self:random_below(2) == 0 then -2 else 2)
		end
	end
	self.bolt = pixels
end

-- ---------------------------------------------------------------- the look

function Pioggia.load_particle_rain(self: any, rain: any)
	if not self:shows("effects_3d") then
		self:draw_base()
		return
	end
	self.rain, self.seen = rain, self:room()
	self.wide, self.high = self.seen:width(), self.seen:height()
	self.tiles, self.drops, self.runs, self.drips, self.sprays, self.rings = {}, {}, {}, {}, {}, {}
	self.gust, self.until_gust, self.blown, self.lasts, self.wind, self.flash = 0, 150, 0, 1, STEADY, 0
	for i = 1, NEAR + FAR do
		self.drops[i] = { near = i <= NEAR, falls = false, x = 0, y = 0, vx = 0, vy = 1, long = 7, turns = 0.1, seen = 0.5 }
	end
end

function Pioggia.on_cue(self: any, cue: string, x: number, y: number)
	if cue ~= "viva_pioggia nave" then
		return
	end
	local before = self.ship
	local vx, vy = 0, 0
	if before ~= nil and abs(y - before.y) < 40 then
		vx, vy = x - before.x, y - before.y
	end
	self.ship = { x = x, y = y, vx = vx, vy = vy, told = self:updates(), blast = if abs(vy) > 0.4 then 0.55 else 0 }
end

function Pioggia.step(self: any)
	if self.rain == nil then
		return
	end
	local view, now = self.seen:view(), self:updates()
	if self.ship ~= nil and now - self.ship.told > 3 then
		self.ship = nil
	end
	-- A few of the tiles are asked again each time.
	if now % 90 == 0 then
		self.tiles = {}
	end
	self.raining = self.rain:falls()
	blows(self)
	if self.over == nil or abs(view.x - self.over.x) > 60 or abs(view.y - self.over.y) > 60 then
		-- As though it had rained all along.
		for _, drop in self.drops do
			anew(self, drop, view, true)
		end
	end
	self.over = { x = view.x, y = view.y }
	falls(self, view)
	lands(self)
	if self.raining then
		-- The wet hull lets go of a drop now and then, from its lowest places; so do the ledges.
		local ship = self.ship
		if ship ~= nil and self:random() < 0.16 then
			local at = 4 + self:random_below(WIDE - 8)
			if BELOW[at] >= BELOW[at - 2] and BELOW[at] >= BELOW[at + 2] then
				drip(self, ship.x + LEFT + at, ship.y + TOP + BELOW[at] + 1, 0, max(ship.vy, 0))
			end
		end
		if self:random() < 0.10 then
			local x = floor(view.x + self:random() * view.width)
			local under = self.seen:ceiling_below(x, view.y, view.y + view.height - 20)
			if under ~= nil and not solid(self, x, under) and solid(self, x, under - 1) then
				local up = 2
				while up < 72 and solid(self, x, under - up) do
					up += 5
				end
				if up < 72 and open_above(self, x, under - up, view.y - OVER) then
					drip(self, x, under, 0, 0)
				end
			end
		end
	end
	-- The lightning, the room's own.
	local flash = self.seen:colour_effect_brightness("crateria_lightning") or 0
	if self:shows("soft_flashes") then
		flash = self.flash + math.clamp(flash - self.flash, -0.2, 0.2)
	end
	self.flash = flash
	if not self.raining or flash <= 0.1 then
		self.bolt = nil
	elseif self.bolt == nil and flash >= 0.5 then
		strikes(self, view)
	end
end

-- A value is given only where it is not the one it has.
local function give(self: any, pen: string, name: string, value: number)
	local key = pen .. name
	if self[key] ~= value then
		self[key] = value
		self:pen(pen):set(name, value)
	end
end

function Pioggia.draw(self: any)
	local fulmine, lontana, cielo, acqua, gocce = self:pen("fulmine"), self:pen("lontana"), self:pen("cielo"), self:pen("acqua"), self:pen("gocce")
	local here = self.rain ~= nil and self.over ~= nil
	fulmine:set_shown(here and self.bolt ~= nil)
	lontana:set_shown(here and self.raining)
	cielo:set_shown(here and self.raining)
	if not here then
		return
	end
	local view, flash = self.seen:view(), floor(self.flash * 32 + 0.5) / 32
	local far_lit = min(1, 0.5 + flash)
	give(self, "gocce", "flash", flash)
	if self.raining then
		give(self, "cielo", "far_lit", far_lit)
		give(self, "lontana", "far_lit", far_lit)
		give(self, "lontana", "flash", flash)
		cielo:rect(view.x, view.y, view.width, view.height)
		lontana:rect(view.x, view.y, view.width, view.height)
		if self.bolt ~= nil then
			give(self, "fulmine", "far_lit", far_lit)
			local lit = min(1, 2 * flash)
			for i, pixel in self.bolt do
				local x, y = view.x + pixel.x, view.y + pixel.y
				fulmine:rect(x - 1, y, 3, 1, 0.66, 0.58, 0.96, 0.5 * lit)
				if i <= self.trunk then
					fulmine:rect(x, y, 1, 1, 0.96, 0.97, 1, lit)
				else
					fulmine:rect(x, y, 1, 1, 0.86, 0.84, 1, 0.85 * lit)
				end
			end
		end
	end
	local left, right, top, bottom = view.x - 12, view.x + view.width + 12, view.y - 2, view.y + view.height + 14
	for _, drop in self.drops do
		if drop.falls and drop.x > left and drop.x < right and drop.y > top and drop.y < bottom and drop.x >= 0 and drop.x < self.wide then
			local long = drop.long
			gocce:rect(floor(drop.x) - long, floor(drop.y) - long + 1, 2 * long + 1, long, math.clamp(drop.vx / 24 + 0.5, 0, 1), drop.vy / 16, long / 16, drop.seen)
		end
	end
	for _, ring in self.rings do
		local out, fades = 1 + ring.age // 2, 0.5 - ring.age * 0.055
		acqua:rect(ring.x - out, ring.y - 1, 1 + ring.age // 4, 1, 0.8, 0.86, 1, fades)
		acqua:rect(ring.x + out - ring.age // 4, ring.y - 1, 1 + ring.age // 4, 1, 0.8, 0.86, 1, fades)
	end
	for _, one in self.sprays do
		acqua:rect(floor(one.x), floor(one.y), 1, 1, 0.8, 0.86, 1, if one.age > 9 then 0.45 else 0.9)
	end
	local ship = self.ship
	for _, run in self.runs do
		local x, y = run.x, run.y - 1
		if run.hull then
			if ship == nil then
				continue
			end
			x, y = ship.x + LEFT + run.x, ship.y + TOP + ABOVE[max(min(floor(run.x) + 1, WIDE - 2), 3)]
		end
		acqua:rect(floor(x), floor(y), 1, 1, 0.86, 0.92, 1, 0.8)
		acqua:rect(floor(x - run.way), floor(y), 1, 1, 0.7, 0.78, 0.95, 0.35)
	end
	for _, one in self.drips do
		local long = 1 + floor(one.vy * 0.8)
		acqua:rect(floor(one.x), floor(one.y) - long, 1, long, 0.8, 0.86, 1, 0.35)
		acqua:rect(floor(one.x), floor(one.y), 1, 1, 0.86, 0.92, 1, 0.8)
	end
end


-- As the title's demos begin, the game sets this mod's files aside while the room still shows this look: it then goes dark until the next room.
local function told(self: any, ok: boolean, ...: any): ...any
	if ok then
		return ...
	end
	local wrong = (...)
	if string.find(tostring(wrong), "does not exist in the assets", 1, true) == nil then
		error(wrong, 0)
	end
	self.set_aside = true
	return
end

local function quiet(f: any): any
	return function(self: any, ...: any): ...any
		if self.set_aside then
			return
		end
		return told(self, pcall(f, self, ...))
	end
end
Pioggia.on_cue = quiet(Pioggia.on_cue)
Pioggia.step = quiet(Pioggia.step)
Pioggia.draw = quiet(Pioggia.draw)

return Pioggia
