--!strict
-- What is left of the enemies. As one dies its pictures are broken where they stood into pieces, by what it is made of; each falls as
-- a body does, turns, bounces, slides on slopes, comes to lie on the side it lies best on, and stays until
-- the room is left. Samus's feet, blasts and shots move them. All of it is only seen.
local NATURE: { [string]: string } = require("looks/resti/nature.luau")
local MATTER = require("looks/resti/materie.luau")
local Parti = require("looks/resti/parti.luau")

type Pixel = { number }
type Piece = {
	pixels: { Pixel }, size: number, foot: { number }, side: { number }, head: { number },
	x: number, y: number, vx: number, vy: number, turn: number, spin: number,
	kind: string, still: boolean, calm: number, lift: number, hot: number, burnt: number, bleeds: number, seed: number, wide: number, age: number, slips: number,
}
type Kept = { pieces: { Piece }, stains: { { number } }, drops: { { number } } }

local Resti: { [string]: any } = { blood = option("sangue") }

-- At most this many pieces and stains lie in a room, the oldest going first.
local PIECES, STAINS, DROPS = 220, 320, 180
-- The ways a piece's reach is known for, of a whole turn.
local WAYS = 16
local STEP = 2 * math.pi / WAYS
-- How much slower than a first thought everything is thrown, for the pull the place truly has.
local LIGHT = 0.77
local PULL = MATTER.PULL
-- A room begins with nothing on its floor: what was left in it went as she left.
local function kept(): Kept
	return { pieces = {}, stains = {}, drops = {} }
end

-- The first time it is asked anything here.
local function ready(self: any)
	if self.lot == nil then
		local room = self:room()
		self.lot, self.made, self.area = kept(), {}, string.lower(room:area())
	end
end

local function between(look: any, low: number, high: number): number
	return low + look:random() * (high - low)
end

local function way_of(turn: number): number
	return math.floor(turn / STEP + 0.5) % WAYS + 1
end

-- A piece from its pixels, each { x, y, red, green, blue } in the room: kept about its own middle, in a square it can turn in.
local function piece_of(look: any, pixels: { Pixel }, kind: string): Piece
	local left, right, top, bottom = math.huge, -math.huge, math.huge, -math.huge
	for _, p in pixels do
		left, right = math.min(left, p[1]), math.max(right, p[1])
		top, bottom = math.min(top, p[2]), math.max(bottom, p[2])
	end
	local mx, my = (left + right + 1) / 2, (top + bottom + 1) / 2
	local reach = 0
	for _, p in pixels do
		reach = math.max(reach, (p[1] + 0.5 - mx) ^ 2 + (p[2] + 0.5 - my) ^ 2)
	end
	local half = math.ceil(math.sqrt(reach) + 0.5)
	local own = {}
	for _, p in pixels do
		table.insert(own, { math.floor(p[1] + 0.5 - mx + half), math.floor(p[2] + 0.5 - my + half), p[3], p[4], p[5] })
	end
	local foot, side, head = {}, {}, {}
	local skip = math.max(#own // 60, 1)
	for way = 1, WAYS do
		local c, s = math.cos((way - 1) * STEP), math.sin((way - 1) * STEP)
		local low, far, high = 0, 0, 0
		for i = 1, #own, skip do
			local qx, qy = own[i][1] + 0.5 - half, own[i][2] + 0.5 - half
			local px, py = c * qx - s * qy, s * qx + c * qy
			low, high, far = math.max(low, py), math.max(high, -py), math.max(far, math.abs(px))
		end
		foot[way], side[way], head[way] = low + 0.4, far + 0.3, high + 0.4
	end
	return {
		pixels = own, size = half * 2, foot = foot, side = side, head = head, x = mx, y = my, vx = 0, vy = 0, turn = 0, spin = 0,
		kind = kind, still = false, calm = 0, lift = 0, hot = 0, burnt = 0, bleeds = 0, seed = look:random(), wide = math.min(right - left, bottom - top) + 1, age = 0, slips = 0,
	}
end

-- Its picture, made for this look the first time it is drawn: what is not of it is magenta, which its shader leaves out.
local KEY = { red = 1, green = 0, blue = 1 }
local function picture_of(self: any, piece: Piece): any
	local made = self.made[piece]
	if made == nil then
		local colours = table.create(piece.size * piece.size, KEY)
		for _, p in piece.pixels do
			if p[1] >= 0 and p[2] >= 0 and p[1] < piece.size and p[2] < piece.size then
				colours[p[2] * piece.size + p[1] + 1] = { red = p[3], green = p[4], blue = p[5] }
			end
		end
		made = self:make_picture(piece.size, piece.size, colours)
		self.made[piece] = made
	end
	return made
end

local function add(list: { any }, one: any, most: number)
	table.insert(list, one)
	if #list > most then
		table.remove(list, 1)
	end
end

local function add_piece(self: any, piece: Piece)
	table.insert(self.lot.pieces, piece)
	if #self.lot.pieces > PIECES then
		local gone = table.remove(self.lot.pieces, 1) :: Piece
		self.made[gone] = nil
	end
end

local function add_drop(self: any, x: number, y: number, vx: number, vy: number, kind: string, big: boolean?)
	add(self.lot.drops, { x, y, vx, vy, if big then 2 else 1, 0, MATTER.INDEX[kind] }, DROPS)
end

-- Which colours an enemy that shows no picture as it dies is taken to be made of.
local function block_of(x: number, y: number, body: any, colours: { any }): { Pixel }
	local w, h = 16, 16
	if body ~= nil then
		x, y, w, h = math.floor(body.x), math.floor(body.y), math.min(math.floor(body.width), 48), math.min(math.floor(body.height), 48)
	else
		x, y = math.floor(x - 8), math.floor(y - 8)
	end
	local pixels = {}
	for iy = 0, h - 1 do
		for ix = 0, w - 1 do
			local c = colours[(ix // 3 + iy // 2 * 5) % #colours + 1]
			table.insert(pixels, { x + ix, y + iy, c.red, c.green, c.blue })
		end
	end
	return pixels
end

function Resti.on_enemy_died(self: any, x: number, y: number, death: any)
	ready(self)
	local kind = NATURE[death.definition] or "carne"
	if kind == "nulla" then
		return
	end
	local matter = MATTER.OF[kind]
	-- Its pixels as they were shown, the ones in front over those behind.
	local at: { [number]: Pixel } = {}
	local count = 0
	for _, picture in death.pictures do
		if picture:solidity() > 0.4 and picture:width() * picture:height() < 90000 then
			for _, p in picture:pixels() do
				local key = p.y * 4096 + p.x
				if at[key] == nil then
					count += 1
				end
				at[key] = { p.x, p.y, p.colour.red, p.colour.green, p.colour.blue }
			end
		end
	end
	local all: { Pixel } = {}
	for _, p in at do
		table.insert(all, p)
	end
	if count < 12 then
		if #death.colours == 0 then
			return
		end
		all = block_of(x, y, death.body, death.colours)
		count = #all
		at = {}
		for _, p in all do
			at[p[2] * 4096 + p[1]] = p
		end
	end
	local mx, my = 0, 0
	for _, p in all do
		mx += p[1]
		my += p[2]
	end
	mx, my = mx / count, my / count
	-- Where the pieces are cut about: so many points of it, apart from one another.
	local many = math.clamp(math.floor(count / matter.grain + 0.5), matter.few, matter.many + (if count > 4000 then 8 else 0))
	local apart = math.sqrt(count / many) * 0.72
	local seeds: { Pixel } = {}
	for _ = 1, many * 6 do
		local p = all[self:random_below(count) + 1]
		local clear = true
		for _, s in seeds do
			if (s[1] - p[1]) ^ 2 + (s[2] - p[2]) ^ 2 < apart * apart then
				clear = false
				break
			end
		end
		if clear then
			table.insert(seeds, p)
			if #seeds >= many then
				break
			end
		end
	end
	local rough = matter.rough
	local owner: { [number]: number } = {}
	local lots: { { Pixel } } = {}
	for i = 1, #seeds do
		lots[i] = {}
	end
	for _, p in all do
		local best, near = 1, math.huge
		-- The breaks wander: every few pixels the distance is told a little wrong, the same for neighbours.
		local jag = ((p[1] // 2 * 73 + p[2] // 2 * 151) % 17 / 17 - 0.5) * rough
		for i, s in seeds do
			local d = math.sqrt((s[1] - p[1]) ^ 2 + (s[2] - p[2]) ^ 2) + jag * (if i % 2 == 0 then 1 else -1)
			if d < near then
				best, near = i, d
			end
		end
		if near < 22 then
			owner[p[2] * 4096 + p[1]] = best
			table.insert(lots[best], p)
		end
	end
	local hit = death.hit
	local push_x, push_y = 0, 0
	local burnt, blown = 0, 1
	if hit ~= nil then
		push_x, push_y = math.clamp(hit.way_x, -3, 3) * 0.35, math.clamp(hit.way_y, -3, 3) * 0.2
		for _, what in hit.kinds do
			if string.find(what, "plasma") ~= nil then
				burnt = 0.5
			elseif string.find(what, "missile") ~= nil or string.find(what, "bomb") ~= nil then
				burnt, blown = math.max(burnt, 0.35), 1.45
			elseif string.find(what, "screw") ~= nil or string.find(what, "speed") ~= nil or string.find(what, "shine") ~= nil then
				blown = 1.7
			end
		end
	end
	local frozen = death.frozen
	local surface = self:room():liquid_surface()
	local size = math.clamp(math.sqrt(count) / 16, 0.7, 2.2)
	local torn = matter.torn
	for i, lot in lots do
		if #lot >= 4 then
			local pixels = {}
			for _, p in lot do
				local red, green, blue = p[3], p[4], p[5]
				-- How near a break it is: a neighbour of another piece, or one further.
				local depth = 0
				for near = 1, 2 do
					for _, way in { { near, 0 }, { -near, 0 }, { 0, near }, { 0, -near } } do
						local other = owner[(p[2] + way[2]) * 4096 + p[1] + way[1]]
						if other ~= nil and other ~= i then
							depth = near
							break
						end
					end
					if depth > 0 then
						break
					end
				end
				if frozen then
					local pale = if depth == 1 then 0.85 else 0.52
					red, green, blue = red + (0.70 - red) * pale, green + (0.90 - green) * pale, blue + (1 - blue) * pale
				elseif depth > 0 and (Resti.blood or matter.blood == nil or matter.hot) then
					local c = torn[depth]
					-- Not one even line: here and there the inside shows, and here and there it does not.
					if depth == 1 or (p[1] * 5 + p[2] * 3) % 4 ~= 0 then
						red, green, blue = c[1], c[2], c[3]
					end
				elseif depth > 0 then
					red, green, blue = red * 0.55, green * 0.5, blue * 0.55
				end
				table.insert(pixels, { p[1], p[2], red, green, blue })
			end
			local piece = piece_of(self, pixels, kind)
			local dx, dy = piece.x - mx, piece.y - my
			local far = math.max(math.sqrt(dx * dx + dy * dy), 1)
			local speed = between(self, 0.7, 1.9) * math.sqrt(size) * blown / math.sqrt(matter.weight)
			if frozen then
				speed *= 1.15
			end
			piece.vx = dx / far * speed + push_x + between(self, -0.3, 0.3)
			piece.vy = dy / far * speed * 0.8 + push_y - between(self, 0.7, 1.9) * math.min(blown, 1.35)
			piece.vx, piece.vy = piece.vx * LIGHT, piece.vy * LIGHT
			piece.spin = (between(self, -0.22, 0.22) + piece.vx * 0.05) * LIGHT
			piece.hot = if matter.hot and not frozen then 1 else 0
			piece.burnt = burnt * between(self, 0.4, 1)
			piece.bleeds = if frozen or matter.blood == nil or not Resti.blood then 0 else math.floor(matter.wet * between(self, 0, 3.4))
			if frozen then
				piece.kind = "ghiaccio"
			end
			add_piece(self, piece)
		end
	end
	if frozen then
		return
	end
	-- What it held comes out of it.
	if (Resti.blood or kind == "macchina" or kind == "pianta" or kind == "gelatina") and count > 60 then
		local held = math.min(matter.held, 1 + count // 110)
		for i = 1, held do
			local part = matter.holds[(i - 1 + self:random_below(#matter.holds)) % #matter.holds + 1]
			-- A wing comes down as a leaf does.
			local piece = piece_of(self, Parti.of(part), if part == "ala" then "pianta" elseif kind == "guscio" or kind == "corazza" then "carne" else kind)
			piece.x, piece.y = mx + between(self, -4, 4), my + between(self, -4, 4)
			piece.vx, piece.vy = (between(self, -1.5, 1.5) * blown + push_x) * LIGHT, -between(self, 1.1, 2.6) * LIGHT
			piece.spin = between(self, -0.3, 0.3) * LIGHT
			piece.turn = between(self, 0, 6)
			piece.bleeds = 1
			add_piece(self, piece)
		end
	end
	if matter.blood ~= nil and Resti.blood or matter.hot then
		local drops = math.floor(math.clamp(count / 11, 10, 60) * matter.wet)
		for i = 1, drops do
			local angle, speed = between(self, 0, 2 * math.pi), between(self, 0.5, 2.7) * math.sqrt(size) * LIGHT
			add_drop(self, mx + between(self, -5, 5), my + between(self, -5, 5), math.cos(angle) * speed + push_x * 1.4, math.sin(angle) * speed - 0.8, kind, i % 3 == 0)
		end
	end
	if surface ~= nil and my > surface then
		self.stirred = self:updates()
	end
end

-- Whether a piece may be at a place there: solid ground, as it stops what stands on it.
local function wake(piece: Piece)
	piece.still, piece.calm, piece.lift = false, 0, 0
end

-- Moved from a place, as by a blast there: harder the nearer it is.
local function blast(self: any, x: number, y: number, reach: number, force: number)
	for _, piece in self.lot.pieces do
		local dx, dy = piece.x - x, piece.y - y
		local far = math.sqrt(dx * dx + dy * dy)
		if far < reach then
			local hard = force * LIGHT * (1 - far / reach) / (MATTER.OF[piece.kind] or MATTER.ICE).weight
			far = math.max(far, 2)
			piece.vx += dx / far * hard + (piece.seed - 0.5) * hard * 0.5
			piece.vy += math.min(dy / far, 0.1) * hard - hard * 0.55
			piece.spin += (piece.seed - 0.5) * hard * 0.25
			wake(piece)
		end
	end
end

function Resti.on_cue(self: any, cue: string, x: number, y: number)
	ready(self)
	if cue == "resti bomba" then
		blast(self, x, y, 46, 4.6)
	elseif cue == "resti potente" then
		blast(self, x, y, 210, 6)
	elseif cue == "resti colpo" then
		blast(self, x, y, 13, 1.7)
	elseif cue == "resti missile" then
		blast(self, x, y, 34, 3.4)
	end
end

function Resti.on_player_landed(self: any, x: number, y: number, landing: any)
	ready(self)
	local speed = landing.speed or 3
	if speed > 2.4 then
		blast(self, x, y + 2, 20 + speed * 2, math.min(speed * 0.42, 2.6))
	end
end

local function stain(self: any, x: number, y: number, wide: number, kind: string, runs: number)
	add(self.lot.stains, { math.floor(x), math.floor(y), wide, MATTER.INDEX[kind], 0, runs, 0 }, STAINS)
end

local function move_drops(self: any, room: any, surface: number?)
	local drops = self.lot.drops
	for i = #drops, 1, -1 do
		local d = drops[i]
		d[6] += 1
		d[4] = math.min(d[4] + PULL, 5)
		local x, y = d[1] + d[3], d[2] + d[4]
		if surface ~= nil and y > surface then
			-- In water it hangs, spreads and is gone.
			d[3] *= 0.86
			d[4] = math.min(d[4], 0.25) * 0.9
			if d[6] > 70 then
				table.remove(drops, i)
				continue
			end
		end
		if d[6] > 260 or y > room:height() + 20 then
			table.remove(drops, i)
		elseif room:solid_at(x, y) then
			if d[6] > 1 then
				if not room:solid_at(d[1], y) then
					-- Against a wall: it sticks and runs down it.
					stain(self, d[1], d[2], 1, MATTER.NAMES[d[7]], 2 + self:random_below(9))
				elseif d[4] > 0 then
					local top = math.floor(y)
					for _ = 1, 6 do
						if not room:solid_at(d[1], top - 1) then
							break
						end
						top -= 1
					end
					stain(self, d[1] - 2, top, d[5] + 2 + self:random_below(4), MATTER.NAMES[d[7]], 0)
				end
			end
			table.remove(drops, i)
		else
			d[1], d[2] = x, y
		end
	end
end

-- One update of one piece's fall.
local function move(self: any, room: any, piece: Piece, surface: number?, burns: boolean)
	local matter = MATTER.OF[piece.kind] or MATTER.ICE
	local way = way_of(piece.turn)
	local foot, side, head = piece.foot[way], piece.side[way], piece.head[way]
	local under = surface ~= nil and piece.y > surface
	if under then
		piece.vx *= 0.93
		piece.spin *= 0.93
		if matter.floats then
			-- It comes up, and rides the surface.
			local deep = piece.y - (surface :: number)
			piece.vy = piece.vy * 0.9 - math.min(deep * 0.02, 0.07) + (if deep < 2 then 0.03 else 0)
			piece.vx += math.sin(self:updates() * 0.03 + piece.seed * 9) * 0.004
		else
			piece.vy = math.min(piece.vy + matter.fall * 0.286, 0.85) * 0.97
		end
		if burns then
			piece.burnt = math.min(piece.burnt + 0.01, 1)
		end
	else
		-- All are pulled alike; the air holds back the light ones.
		piece.vy = if piece.vy > matter.most then math.max(piece.vy - 0.1, matter.most) else math.min(piece.vy + matter.fall, matter.most)
		piece.vx *= if matter.ash then 0.96 else 0.995
		-- What the air bears up sways as it comes down.
		if matter.most < 2 and not matter.ash and piece.vy >= matter.most * 0.8 then
			piece.vx += math.sin(piece.age * 0.13 + piece.seed * 6) * 0.045
			piece.spin = piece.spin * 0.96 + math.cos(piece.age * 0.13 + piece.seed * 6) * 0.004
		end
	end
	if piece.bleeds > 0 and not under and piece.age % 5 == 0 and piece.age < 50 and math.abs(piece.vy) + math.abs(piece.vx) > 1 then
		add_drop(self, piece.x, piece.y, piece.vx * 0.3, piece.vy * 0.2, piece.kind)
	end
	piece.age += 1
	local steps = math.ceil(math.max(math.abs(piece.vx), math.abs(piece.vy), 1) / 2)
	local grounded = false
	for _ = 1, steps do
		-- Across: over a low step or up a slope, or back off a wall.
		if piece.vx ~= 0 then
			local ahead = if piece.vx > 0 then 1 else -1
			local nx = piece.x + piece.vx / steps
			local edge = nx + ahead * math.min(side, 5)
			if room:solid_at(edge, piece.y + math.min(foot, 4) - 1) or room:solid_at(edge, piece.y) then
				local risen = false
				if math.abs(piece.vx) > 0.12 and not room:solid_at(edge, piece.y + foot - 5) and not room:solid_at(nx, piece.y - 3) then
					piece.x, piece.y, risen = nx, piece.y - 1.2, true
					piece.vx *= 0.93
				end
				if not risen then
					piece.vx = -piece.vx * matter.bounce
					piece.spin = -piece.spin * 0.6
				end
			else
				piece.x = nx
			end
		end
		local ny = piece.y + piece.vy / steps
		if piece.vy >= 0 and room:solid_at(piece.x, ny + foot - piece.lift) then
			grounded = true
			local top = math.floor(ny + foot - piece.lift)
			for _ = 1, 8 do
				if not room:solid_at(piece.x, top - 1) then
					break
				end
				top -= 1
			end
			local impact = piece.vy
			piece.y = top - foot + piece.lift
			if impact > 0.58 and matter.bounce > 0.08 then
				piece.vy = -impact * matter.bounce * (0.7 + piece.seed * 0.5)
				if piece.vy > -0.27 then
					piece.vy = 0
				end
				-- It turns as it strikes: with the way it goes, and with the side it fell on.
				piece.spin = piece.spin * 0.45 + piece.vx * 0.09 + (self:random() - 0.5) * impact * 0.09
				if piece.bleeds > 0 and impact > 0.92 then
					piece.bleeds -= 1
					stain(self, piece.x - piece.wide * 0.3, top, 2 + self:random_below(3 + piece.wide // 3), piece.kind, 0)
				end
			else
				piece.vy = 0
			end
			break
		elseif piece.vy < 0 and room:solid_at(piece.x, ny - math.min(head, 6)) then
			piece.vy = -piece.vy * 0.3
		else
			piece.y = ny
		end
	end
	piece.turn += piece.spin
	if grounded and piece.vy == 0 then
		piece.vx *= matter.slide
		-- Down a slope it goes on, unless it clings.
		local base = piece.y + foot
		local left, right = room:solid_at(piece.x - 4, base - 1), room:solid_at(piece.x + 4, base - 1)
		local free_left, free_right = not room:solid_at(piece.x - 4, base + 2), not room:solid_at(piece.x + 4, base + 2)
		if left ~= right or free_left ~= free_right then
			local down = if right or free_left then -1 else 1
			if left and not free_right or right and not free_left then
				down = if right then -1 else 1
			end
			piece.vx += down * (0.05 + matter.slide * 0.09)
		end
		-- It rocks over onto the side it lies lowest on.
		local now, before, after = piece.foot[way], piece.foot[(way - 2) % WAYS + 1], piece.foot[way % WAYS + 1]
		if before < now - 0.05 or after < now - 0.05 then
			piece.spin = piece.spin * 0.7 + (if after < before then 1 else -1) * 0.035
		else
			piece.spin *= 0.55
		end
		if math.abs(piece.vx) < 0.10 and math.abs(piece.spin) < 0.03 then
			piece.calm += 1
			if piece.calm > 10 then
				piece.still, piece.vx, piece.spin = true, 0, 0
				piece.turn = (way - 1) * STEP
				-- On top of what lies there already, as a heap.
				local below = 0
				for _, other in self.lot.pieces do
					if other ~= piece and other.still and math.abs(other.x - piece.x) < (other.wide + piece.wide) * 0.26 and math.abs(other.y - piece.y) < 9 then
						below += 1
					end
				end
				local raise = math.min(below, 4) * 1.5
				if raise > 0 and not room:solid_at(piece.x, piece.y - head - raise) then
					piece.lift = raise
					piece.y -= raise
				end
				if piece.bleeds > 0 then
					stain(self, piece.x - piece.wide // 3, piece.y + foot + piece.lift, piece.wide * 3 // 4 + self:random_below(5), piece.kind, 0)
					piece.bleeds = 0
				end
			end
		else
			piece.calm = 0
		end
	elseif under and matter.floats then
		piece.calm = 0
	end
end

-- Her body goes among them: what she walks into goes the way she goes, a little faster or slower than she, and leaps from a run.
local function shove(self: any, player: any)
	local body = player:body()
	local sx, sy = player:speed()
	local moves = math.abs(sx)
	if moves < 0.2 and sy < 1.5 then
		return
	end
	local left, right, top, bottom = body.x - 1, body.x + body.width + 1, body.y, body.y + body.height + 2
	for _, piece in self.lot.pieces do
		local half = piece.wide * 0.35
		if piece.x + half > left and piece.x - half < right and piece.y > top and piece.y - half < bottom then
			local matter = MATTER.OF[piece.kind] or MATTER.ICE
			-- Now and then one goes under her foot, and is left behind.
			if self:random() < 0.035 then
				piece.slips = self:updates() + 26
			end
			if moves >= 0.2 and self:updates() > piece.slips then
				local to = sx * (0.72 + piece.seed * 0.55) / math.sqrt(matter.weight)
				if math.abs(piece.vx) < math.abs(to) or piece.vx * to < 0 then
					local was = piece.still
					wake(piece)
					piece.vx += (to - piece.vx) * 0.45
					piece.spin += sx * 0.035 * (0.5 + piece.seed)
					if was and moves > 1.2 then
						piece.vy = -math.min(moves * (0.25 + piece.seed * 0.45), 2.4) * LIGHT / matter.weight
					end
				end
			end
		end
	end
end

-- The heap a piece lay on is gone from under it: it falls.
local function settle(self: any, room: any)
	local n = #self.lot.pieces
	if n == 0 then
		return
	end
	for k = 0, 3 do
		local piece = self.lot.pieces[(self:updates() * 4 + k) % n + 1]
		if piece.still then
			local way = way_of(piece.turn)
			local held = room:solid_at(piece.x, piece.y + piece.foot[way] + piece.lift + 1)
			if held and piece.lift > 0 then
				local below = 0
				for _, other in self.lot.pieces do
					if other ~= piece and other.still and math.abs(other.x - piece.x) < (other.wide + piece.wide) * 0.26 and math.abs(other.y - piece.y) < 9 then
						below += 1
					end
				end
				held = below > 0
			end
			if not held then
				wake(piece)
			end
		end
	end
end

-- Once each update of play, by the game.
function Resti.step(self: any)
	ready(self)
	local room = self:room()
	local surface = room:liquid_surface()
	local hot = self.area == "norfair" or self.area == "tourian"
	shove(self, room:player())
	local low = room:height() + 60
	local pieces = self.lot.pieces
	for i = #pieces, 1, -1 do
		local piece = pieces[i]
		if piece.hot > 0 then
			piece.hot = math.max(piece.hot - 0.004, 0)
		end
		if not piece.still then
			move(self, room, piece, surface, hot)
			-- Lost below the room, or burnt away in lava.
			if piece.y > low or piece.burnt >= 1 then
				table.remove(pieces, i)
				self.made[piece] = nil
			elseif room:solid_at(piece.x, piece.y) and piece.age > 3 then
				-- Shut in by a wall, as where a block grew back: it is let up.
				piece.y -= 1
				piece.calm += 1
				if piece.calm > 40 then
					piece.still = true
				end
			end
		end
	end
	settle(self, room)
	move_drops(self, room, surface)
	for _, s in self.lot.stains do
		if s[5] < 900 then
			s[5] += 1
			if s[7] < s[6] and s[5] % 7 == 0 and not room:solid_at(s[1], s[2] + s[7] + 1) then
				s[7] += 1
			end
		end
	end
end

function Resti.draw(self: any)
	local room = self:room()
	ready(self)
	local view = room:view()
	local left, right, top, bottom = view.x - 24, view.x + view.width + 24, view.y - 24, view.y + view.height + 24
	local on_ground, pen, wet = self:pen("macchie"), self:pen("pezzi"), self:pen("gocce")
	for _, s in self.lot.stains do
		if s[1] > left and s[1] < right and s[2] > top and s[2] < bottom then
			local blood = MATTER.OF[MATTER.NAMES[s[4]]].blood
			if blood ~= nil then
				-- Bright as it falls, dark as it dries.
				local dry = math.clamp(s[5] / 880, 0, 1)
				dry = math.floor(dry * 4) / 4
				local r, g, b = blood[1][1] + (blood[2][1] - blood[1][1]) * dry, blood[1][2] + (blood[2][2] - blood[1][2]) * dry, blood[1][3] + (blood[2][3] - blood[1][3]) * dry
				on_ground:rect(s[1], s[2], s[3], 1, r, g, b, 0.9)
				if s[6] > 0 then
					on_ground:rect(s[1], s[2] + 1, 1, math.max(s[7], 1), r * 0.85, g * 0.85, b * 0.85, 0.75)
				elseif s[3] > 3 then
					on_ground:rect(s[1] + 1, s[2] + 1, s[3] - 2, 1, r * 0.8, g * 0.8, b * 0.8, 0.85)
					if s[3] > 6 then
						on_ground:rect(s[1] + 2, s[2] - 1, s[3] - 4, 1, r, g, b, 0.75)
					end
				end
			end
		end
	end
	-- Where acid was spilt it eats at the ground a while, and smokes.
	local now = self:updates()
	for i, s in self.lot.stains do
		if s[5] < 420 and MATTER.OF[MATTER.NAMES[s[4]]].acid and s[1] > left and s[1] < right and s[2] > top and s[2] < bottom then
			local up = (now + i * 31) % 56
			if up < 34 then
				local c = MATTER.OF[MATTER.NAMES[s[4]]].blood :: any
				wet:rect(s[1] + (i * 7 + now // 56 * 3) % math.max(s[3], 1) + math.floor(math.sin(up * 0.2 + i) * 1.4), s[2] - 1 - up // 3, 1, if up < 16 then 2 else 1, c[1][1] * 0.8, c[1][2] * 0.85, c[1][3] + 0.25, 0.5 * (1 - up / 34) * (1 - s[5] / 420))
			end
		end
	end
	for _, piece in self.lot.pieces do
		if piece.x > left and piece.x < right and piece.y > top and piece.y < bottom then
			local half = piece.size // 2
			pen:carry("turned", (way_of(piece.turn) - 1) * STEP, piece.hot, math.floor(piece.burnt * 4) / 4)
			local x, y = math.floor(piece.x + 0.5), math.floor(piece.y + 0.5)
			if piece.drawn ~= now then
				piece.went_x, piece.went_y = x - (piece.at_x or x), y - (piece.at_y or y)
				piece.at_x, piece.at_y, piece.drawn = x, y, now
			end
			pen:carry("scorre", piece.went_x, piece.went_y)
			pen:picture_made(picture_of(self, piece), x - half, y - half)
		end
	end
	for _, d in self.lot.drops do
		local blood = MATTER.OF[MATTER.NAMES[d[7]]].blood
		if blood ~= nil then
			local c = blood[1]
			local long = if math.abs(d[4]) > 1.6 then 2 else 1
			wet:rect(math.floor(d[1]), math.floor(d[2]) - long + 1, d[5], d[5] - 1 + long, c[1], c[2], c[3], if d[4] <= 0.23 and d[6] > 30 then 0.4 else 1)
		end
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
Resti.on_enemy_died = quiet(Resti.on_enemy_died)
Resti.on_cue = quiet(Resti.on_cue)
Resti.on_player_landed = quiet(Resti.on_player_landed)
Resti.step = quiet(Resti.step)
Resti.draw = quiet(Resti.draw)

return Resti
