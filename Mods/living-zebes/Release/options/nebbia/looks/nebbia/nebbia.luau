--!strict
-- The mist of each area, and what stirs it: Samus, whatever else moves, her shots, blasts, and what bursts as it dies.
local Nebbia = {}

-- Its colour; how thick, behind and before what stands there; how high over the ground; and how much of it lies everywhere.
local AIRS: { [string]: { any } } = {
	crateria = { 0.56, 0.64, 0.78, 0.66, 0.40, 30, 0.035, 0 },
	brinstar = { 0.40, 0.56, 0.48, 0.52, 0.32, 27, 0.03, 0 },
	norfair = { 0.74, 0.48, 0.36, 0.54, 0.32, 25, 0.02, 0.05 },
	wrecked_ship = { 0.54, 0.65, 0.72, 0.72, 0.44, 34, 0.04, 0 },
	maridia = { 0.38, 0.58, 0.72, 0.52, 0.32, 29, 0.035, 0 },
	tourian = { 0.58, 0.63, 0.50, 0.60, 0.38, 26, 0.03, 0 },
	ceres = { 0.52, 0.58, 0.66, 0.36, 0.20, 20, 0.02, 0 },
}
-- How far each kind of burst reaches, in pixels, and how hard it drives the mist out.
local BURSTS: { [string]: { number } } = { colpo = { 26, 1.6 }, missile = { 58, 3.6 }, bomba = { 64, 4.2 }, potente = { 230, 7 }, morte = { 54, 3.0 }, salto = { 34, 1.5 }, porta = { 60, 2.6 } }
local MOST = 8

-- Gives a shader a value only where it is not the one it has: each giving costs, and most of them never change.
local function give(self: any, to: any, whose: string, name: string, a: number, b: number?, c: number?, d: number?)
	self.given = self.given or {}
	local key = whose .. name
	local had = self.given[key]
	if had ~= nil and had[1] == a and had[2] == b and had[3] == c and had[4] == d then
		return
	end
	self.given[key] = { a, b, c, d }
	to:set(name, a, b, c, d)
end

local function burst(self: any, kind: string, x: number, y: number)
	self.bursts = self.bursts or {}
	local how = BURSTS[kind]
	if how ~= nil and #self.bursts < 6 then
		table.insert(self.bursts, { x, y, how[1], how[2] })
	end
end

function Nebbia.on_cue(self: any, cue: string, x: number, y: number)
	if string.sub(cue, 1, 9) == "nebbia c " then
		local reach, vx, vy = string.match(cue, "^nebbia c (%-?%d+) (%-?%d+) (%-?%d+)$")
		self.shots = self.shots or {}
		if reach ~= nil and #self.shots < 10 then
			table.insert(self.shots, { x, y, tonumber(vx) :: number / 10, tonumber(vy) :: number / 10, tonumber(reach) :: number / 10 })
		end
	elseif string.sub(cue, 1, 9) == "nebbia g " then
		-- What blows: wings, engines, steam.
		local span, across, down = string.match(cue, "^nebbia g (%d+) (%-?%d+) (%-?%d+)$")
		self.wings = self.wings or {}
		if span ~= nil then
			table.insert(self.wings, { x, y, tonumber(across) :: number / 10, tonumber(down) :: number / 10, tonumber(span) :: number })
		end
	elseif cue == "nebbia nave" then
		self.ship = { x, y }
	elseif string.sub(cue, 1, 9) == "nebbia b " then
		burst(self, string.sub(cue, 10), x, y)
	end
end

function Nebbia.on_enemy_died(self: any, x: number, y: number, _death: any)
	burst(self, "morte", x, y)
end

function Nebbia.on_player_landed(self: any, x: number, y: number, landing: any)
	if (landing.speed or 0) > 2 then
		burst(self, "salto", x, y - 4)
	end
end

-- Told once an update: where each thing that moves is, and how far it went.
function Nebbia.step(self: any)
	local room, player = self:room(), self:room():player()
	local flow = self:pass("nebbia")
	local body = player:body()
	local px, py = body.x + body.width / 2, body.y + body.height / 2
	local things = {}
	local vx, vy = 0, 0
	if self.last_x ~= nil and math.abs(px - self.last_x) < 40 and math.abs(py - self.last_y) < 40 then
		vx, vy = px - self.last_x, py - self.last_y
	end
	self.last_x, self.last_y = px, py
	table.insert(things, { px, py, vx, vy, if vx == 0 and vy == 0 then 0 else 9 })
	-- Her shots and theirs. A wide one also sets the air turning at both its sides, as a paddle does.
	local view = room:view()
	local beaten = {}
	local function seen_by(one: any, over: number): boolean
		return one[1] > view.x - over and one[1] < view.x + view.width + over and one[2] > view.y - over and one[2] < view.y + view.height + over
	end
	-- At a full run, or as a spark, she drags the air after her and it closes in from both sides.
	if math.abs(vx) + math.abs(vy) > 5 then
		table.insert(beaten, { px, py, vx * 0.55, vy * 0.55, 13 })
	end
	for _, shot in self.shots or {} do
		if seen_by(shot, 20) then
			local fast = math.sqrt(shot[3] * shot[3] + shot[4] * shot[4])
			if fast > 0.05 and #things < 6 then
				local share = math.min(fast * 0.6, 6) / fast
				table.insert(things, { shot[1], shot[2], shot[3] * share, shot[4] * share, shot[5] })
				if shot[5] >= 9 and #beaten < 2 then
					table.insert(beaten, { shot[1], shot[2], shot[3] * share * 0.7, shot[4] * share * 0.7, shot[5] })
				end
			end
		end
	end
	self.shots = {}
	-- Wings: the hardest beaten of those in view.
	local wings = {}
	for _, wing in self.wings or {} do
		if seen_by(wing, wing[5] * 2) then
			table.insert(wings, wing)
		end
	end
	self.wings = {}
	table.sort(wings, function(a: any, b: any): boolean
		return (math.abs(a[3]) + math.abs(a[4])) * a[5] > (math.abs(b[3]) + math.abs(b[4])) * b[5]
	end)
	for _, wing in wings do
		if #beaten < 6 then
			table.insert(beaten, wing)
		end
	end
	for i = 1, 6 do
		local one = beaten[i]
		if one ~= nil then
			give(self, flow, "", "w" .. (i - 1), one[1], one[2], one[3], one[4])
		end
	end
	local function span(i: number): number
		return if beaten[i] ~= nil then beaten[i][5] else 0
	end
	give(self, flow, "", "s0", span(1), span(2), span(3), span(4))
	give(self, flow, "", "s1", span(5), span(6))
	-- Whatever else moves in view.
	local seen = {}
	for _, enemy in room:enemies() do
		local b = enemy:body()
		if b ~= nil and b.x + b.width > view.x and b.x < view.x + view.width and b.y + b.height > view.y and b.y < view.y + view.height then
			local ex, ey = b.x + b.width / 2, b.y + b.height / 2
			local old = (self.old_enemies or {})[enemy]
			local size = b.width + b.height
			seen[enemy] = { ex, ey, if old ~= nil then ey - old[2] else 0 }
			if old ~= nil and old[3] > 2.2 and ey - old[2] < 0.3 and size > 40 then
				-- Something heavy has come down.
				self.bursts = self.bursts or {}
				table.insert(self.bursts, { ex, b.y + b.height - 3, math.min(size * 0.8, 120), math.min(old[3] * 0.35 + size * 0.012, 4.5) })
			end
			if old ~= nil and #things < MOST then
				local dx, dy = ex - old[1], ey - old[2]
				if math.abs(dx) + math.abs(dy) > 0.4 and math.abs(dx) + math.abs(dy) < 24 then
					table.insert(things, { ex, ey, dx, dy, math.clamp((b.width + b.height) * 0.36, 9, 56) })
				end
			end
		end
	end
	self.old_enemies = seen
	local reach = {}
	for i = 1, MOST do
		local thing = things[i]
		if thing ~= nil then
			give(self, flow, "", "m" .. (i - 1), thing[1], thing[2], thing[3], thing[4])
		end
		reach[i] = if thing ~= nil then thing[5] else 0
	end
	give(self, flow, "", "g0", reach[1], reach[2], reach[3], reach[4])
	give(self, flow, "", "g1", reach[5], reach[6], reach[7], reach[8])
	-- What burst is told until it has been drawn once, however many updates that takes.
	if self.drawn then
		self.told, self.drawn = {}, false
	end
	local told = self.told or {}
	self.told = told
	while #told < 3 and self.bursts ~= nil and #self.bursts > 0 do
		table.insert(told, table.remove(self.bursts, 1))
	end
	for i = 1, 3 do
		local one = told[i]
		if one ~= nil then
			give(self, flow, "", "b" .. (i - 1), one[1], one[2], one[3], one[4])
		else
			give(self, flow, "", "b" .. (i - 1), 0, 0, 0, 0)
		end
	end
	self.age = (self.age or 0) + 1
end

function Nebbia.draw(self: any)
	local room = self:room()
	local air = AIRS[string.lower(room:area())] or AIRS.crateria
	local mist = self:pass("nebbia")
	self.drawn = true
	give(self, mist, "", "tall", air[6])
	if self.ship ~= nil then
		give(self, mist, "", "hangs", self.ship[1] - 95, self.ship[2] - 26, 192, 88)
	end
	give(self, mist, "", "everywhere", air[7])
	give(self, mist, "", "heat", air[8])
	give(self, mist, "", "water", room:liquid_surface() or 1000000)
	give(self, mist, "", "calm", if self:shows("reduced_motion") then 1 else 0)
	give(self, mist, "", "room_size", room:width(), room:height())
	give(self, mist, "", "begun", if (self.age or 0) > 2 then 1 else 0)
	local banks = self:pass("banchi")
	give(self, banks, "b", "much_behind", air[4])
	give(self, banks, "b", "much_before", air[5])
	give(self, banks, "b", "calm", if self:shows("reduced_motion") then 1 else 0)
	for _, name in { "dietro", "davanti" } do
		give(self, self:pen(name), name, "colour", air[1], air[2], air[3])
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
Nebbia.on_cue = quiet(Nebbia.on_cue)
Nebbia.on_enemy_died = quiet(Nebbia.on_enemy_died)
Nebbia.on_player_landed = quiet(Nebbia.on_player_landed)
Nebbia.step = quiet(Nebbia.step)
Nebbia.draw = quiet(Nebbia.draw)

return Nebbia
