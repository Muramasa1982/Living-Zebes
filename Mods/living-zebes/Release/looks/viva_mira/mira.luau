--!strict
-- How hard each weapon kicks, and her body drawn with all it does: the kick, her weight (peso.luau), the hot cannon (calore.luau) and
-- her suit failing (allarme.luau). Each is an option's, on where its own look.json gives its number.
local POSE = require("looks/viva_mira/pose.luau")
local Peso = require("looks/viva_mira/peso.luau")
local Calore = require("looks/viva_mira/calore.luau")
local Allarme = require("looks/viva_mira/allarme.luau")
local Arco = require("looks/viva_mira/arco.luau")
local Mira = {}

-- For each beam, by its folder among her shots: how far the cannon is driven back, how far her body goes, in pixels, and for how many updates.
local BEAMS: { [string]: { number } } = {
	power = { 2, 1, 7 },
	ice = { 2, 1, 8 },
	wave = { 3, 1, 9 },
	ice_wave = { 3, 1, 10 },
	spazer = { 3, 2, 10 },
	spazer_ice = { 3, 2, 11 },
	spazer_wave = { 4, 2, 11 },
	spazer_ice_wave = { 4, 2, 12 },
	plasma = { 4, 2, 13 },
	plasma_ice = { 4, 3, 13 },
	plasma_wave = { 5, 3, 14 },
	plasma_ice_wave = { 5, 3, 15 },
}
local OTHERS = { 4, 2, 13 }
-- What a full charge adds, and the most there is.
local CHARGED, MOST = { 2, 1, 7 }, { 6, 4, 22 }
local CUES: { [string]: { number } } = { viva_missile = { 4, 2, 14 }, viva_super_missile = { 6, 4, 22 } }

-- The colour each beam shines in, by the first of these its name holds, and that of missiles.
local SHINES: { { any } } = { { "plasma", 0.35, 1, 0.45 }, { "ice", 0.4, 0.78, 1 }, { "wave", 0.85, 0.42, 1 }, { "spazer", 1, 0.82, 0.3 }, { "", 1, 0.5, 0.18 } }

local function on(self: any, name: string): boolean
	return self:pen("colpo"):value(name) > 0.5
end

local function kick(self: any, hard: { number })
	local now = self.kicked
	-- One shot may be made of several; a lighter one never cuts a harder one short as it begins.
	if now ~= nil and now.age < 3 and now.hard[1] + now.hard[2] > hard[1] + hard[2] then
		return
	end
	self.kicked = { age = 0, hard = hard }
end

-- Her suit shines in the colour of what she fires, a moment, as it does on the Game Boy Advance; less where she fires on and on.
local function shines(self: any, name: string, full: boolean)
	if not on(self, "shines") then
		return
	end
	local now = self:updates()
	if self.shone ~= nil and now - self.shone.at < 2 then
		return
	end
	local again = self.shone ~= nil and now - self.shone.at < 16
	for _, colour in SHINES do
		if string.find(name, colour[1], 1, true) ~= nil then
			self.shone = { at = now, colour = colour, much = if full then 0.8 elseif again then 0.42 else 0.68, lasts = if full then 9 else 5, bursts = true }
			return
		end
	end
end

function Mira.load_shot_in_depth(self: any, shot: any)
	local beam, picture = string.match(shot:timeline(), "samus/shots/([%w_]+)/([%w_]+)%.json$")
	if beam ~= nil then
		local hard = BEAMS[beam] or OTHERS
		local full = string.find(picture, "charged", 1, true) ~= nil
		Calore.fired(self, hard[1], full)
		shines(self, beam, full)
		if full then
			hard = { math.min(hard[1] + CHARGED[1], MOST[1]), math.min(hard[2] + CHARGED[2], MOST[2]), math.min(hard[3] + CHARGED[3], MOST[3]) }
		end
		kick(self, hard)
	end
	-- Sent off between two of the eight ways it shows its own picture, turned as it goes, which the game's own model of it is not.
	local aimed = self.aimed
	if aimed ~= nil and self:updates() - aimed.at <= 4 and math.abs(aimed.angle - aimed.step * 45) > 1.5 then
		return
	end
	self:draw_base()
end

function Mira.on_cue(self: any, cue: string)
	-- She aims any way round (the option of that name): the angle, and the pose it is told from.
	local angle, step = string.match(cue, "^viva_mira (%-?[%d%.]+) (%-?%d)$")
	if angle ~= nil then
		self.aimed = { angle = tonumber(angle), step = tonumber(step), at = self:updates() }
		return
	elseif cue == "viva_mira no" then
		self.aimed = nil
		return
	end
	if CUES[cue] ~= nil then
		kick(self, CUES[cue])
		shines(self, "", cue == "viva_super_missile")
	else
		Allarme.told(self, cue)
	end
end

function Mira.on_player_landed(self: any, _x: number, _y: number, landing: any)
	if on(self, "weighs") then
		Peso.landed(self, landing.speed)
	end
end

-- She kicks off a wall: a little of its dust where her foot was.
function Mira.on_player_wall_jumped(self: any, x: number, y: number, _jump: any)
	if on(self, "weighs") and not self:shows("reduced_motion") then
		for i = 1, 7 do
			self:throw("striscio", x + (self:random() - 0.5) * 3, y - 4 - self:random() * 9, (self:random() - 0.5) * 1.3, 0.2 + self:random() * 0.7, { life = 14 + self:random_below(14), size = if i < 3 then 2 else 1 })
		end
	end
end

-- How much of a kick is left: all of it for two updates, and then less and less slowly.
local function left(age: number, lasts: number): number
	if age < 2 then
		return if age < 0 then 0 else 1
	end
	return math.max(1 - (age - 1) / math.max(lasts - 1, 1), 0) ^ 1.4
end

-- Where the muzzle is, across and down her picture, with the kick and her body's way.
local function known_x(pose: any, back: number, goes: number): number
	return pose[1] - pose[3] * back + goes
end

local function known_y(pose: any, back: number, goes: number): number
	return pose[2] - pose[4] * back + goes
end

-- Her body's picture, and what is known of it; nothing known of a ball or a spin.
local function shown(self: any): (any, { any }?)
	for _, picture in self:room():player():pictures() do
		local name = string.match(picture:picture(), "samus/body/([%w_]+)%.png$")
		if name ~= nil then
			return picture, if picture:mirrored() then nil else POSE[name]
		end
	end
	return nil, nil
end

-- How far the kick drives the cannon back, and her body, across and down.
local function driven(self: any, pose: { any }): (number, number, number)
	local kicked = self.kicked
	local way_x, way_y = pose[3], pose[4]
	if kicked == nil or way_x == 0 and way_y == 0 or not on(self, "kicks") then
		return 0, 0, 0
	end
	local hard = kicked.hard
	local back = math.floor(hard[1] * left(kicked.age, hard[3]) + 0.5)
	local goes = math.floor(hard[2] * left(kicked.age - 1, hard[3]) + 0.5)
	if way_x ~= 0 and way_y ~= 0 then
		back = math.floor(back * 0.75 + 0.5)
	end
	-- With her arm bent there is less of it for the cannon to go back into.
	if way_y == 0 and math.abs(pose[1] - 36) < 17 then
		back = math.floor(back * 0.7 + 0.5)
	end
	-- Fired up it presses her down, and fired down it lifts her, only off the ground.
	local down = 0
	if way_x == 0 then
		down = -way_y * goes
	elseif way_y < 0 then
		down = math.floor(goes / 2)
	end
	if way_y > 0 and self:room():player():on_ground() then
		down = 0
	end
	return back, -way_x * goes, down
end

function Mira.step(self: any)
	if self.kicked ~= nil then
		self.kicked.age += 1
		if self.kicked.age > self.kicked.hard[3] + 1 then
			self.kicked = nil
		end
	end
	if on(self, "weighs") then
		Peso.step(self)
	end
	if on(self, "heats") then
		Calore.step(self)
		local body, pose = shown(self)
		if body ~= nil and pose ~= nil and (pose[3] ~= 0 or pose[4] ~= 0) then
			Calore.gives_off(self, body:x() + pose[1], body:y() + pose[2], pose[3], pose[4])
		end
	end
	if self.shone ~= nil and self.shone.bursts then
		-- The flash at the muzzle bursts in four.
		self.shone.bursts = false
		local body, pose = shown(self)
		if body ~= nil and pose ~= nil and (pose[3] ~= 0 or pose[4] ~= 0) then
			local c = self.shone.colour
			local x, y, fast = body:x() + pose[1] + pose[3] * 3, body:y() + pose[2] + pose[4] * 3, if self.shone.lasts > 5 then 2.1 else 1.5
			for _, way in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
				self:throw("stella", x, y, way[1] * fast + pose[3] * 0.6, way[2] * fast + pose[4] * 0.6, { colours = { { red = 1, green = 1, blue = 0.92 }, { red = c[2], green = c[3], blue = c[4] }, { red = c[2] * 0.6, green = c[3] * 0.6, blue = c[4] * 0.6 } }, life = if self.shone.lasts > 5 then 12 else 8, size = if self.shone.lasts > 5 then 2 else 1 })
			end
		end
	end
	if on(self, "ails") then
		Allarme.step(self)
	end
end

-- The rooms darkened by a picture that lies over all of them and under their water: nothing can be read there without losing it.
local DARKENED = { ["rooms/maridia/halfie_climb.room"] = true, ["rooms/maridia/east_cactus_alley.room"] = true, ["rooms/maridia/colosseum.room"] = true }

-- The way her cannon points in each of her five poses, down more.
local DOWN = { [-2] = -1, [-1] = -1, [0] = 0, [1] = 1, [2] = 1 }

-- How the arm of the picture shown is turned to the angle she aims at, in turns to the right, and how far its end goes; nothing where
-- the picture is not yet the pose she aims in.
local function turned(self: any, pose: { any }?): (number, number, number)
	local aimed = self.aimed
	if aimed == nil or pose == nil or self:updates() - aimed.at > 3 or pose[4] ~= DOWN[aimed.step] or (pose[3] == 0) ~= (math.abs(aimed.step) == 2) then
		return 0, 0, 0
	end
	local side = if self:room():player():facing() == "left" then -1 else 1
	if pose[3] ~= 0 and pose[3] ~= side then
		return 0, 0, 0
	end
	local across, down = Arco.moves(aimed.angle, aimed.step)
	return math.rad(aimed.angle - aimed.step * 45) * side, across * side, down
end

-- The line she aims along, from the end of her cannon to what it meets: dots that run out along it, and a spark where it ends.
local function sight(self: any, pen: any, x: number, y: number, way_x: number, way_y: number)
	local room, now = self:room(), self:updates()
	local view = room:view()
	local marks = {}
	for _, enemy in room:enemies() do
		local body = enemy:body()
		if body ~= nil and enemy:hittable() ~= false then
			table.insert(marks, body)
		end
	end
	local far, met = 0, false
	while far < 420 and not met do
		far += 2
		local px, py = x + way_x * far, y + way_y * far
		if px < view.x or px > view.x + view.width or py < view.y or py > view.y + view.height then
			break
		end
		met = room:solid_at(px, py)
		for _, b in marks do
			if px >= b.x and px <= b.x + b.width and py >= b.y and py <= b.y + b.height then
				met = true
				self.on_mark = now
				break
			end
		end
	end
	local r, g, b = 1, 0.24, 0.20
	for d = 3, far, 1 do
		local beat = (d - now) % 8
		if beat < 3 then
			local fade = math.max(1 - d / 460, 0.25)
			pen:rect(math.floor(x + way_x * d), math.floor(y + way_y * d), 1, 1, r, g, b, (if beat == 0 then 0.9 else 0.5) * fade)
		end
	end
	if met then
		local px, py = math.floor(x + way_x * far), math.floor(y + way_y * far)
		pen:rect(px - 1, py, 3, 1, r, g, b, 0.9)
		pen:rect(px, py - 1, 1, 3, r, g, b, 0.9)
		pen:rect(px, py, 1, 1, 1, 0.9, 0.8, 1)
		if self.on_mark == now then
			local wide = 4 + now // 5 % 2
			for _, c in { { -wide, -wide }, { wide, -wide }, { -wide, wide }, { wide, wide } } do
				pen:rect(px + c[1], py + c[2], 1, 1, r, g, b, 0.9)
			end
		end
	end
end

function Mira.draw(self: any)
	local colpo, aria, scarica = self:pen("colpo"), self:pen("aria"), self:pen("scarica")
	colpo:set_shown(false)
	aria:set_shown(false)
	local acqua = self:pen("acqua")
	acqua:set_shown(false)
	local wet = self:room():liquid_surface() ~= nil
	local reads = not (wet and DARKENED[self:room():name()])
	local body, pose = shown(self)
	if body == nil then
		return
	end
	local grounded = self:room():player():on_ground()
	local dimmed = 0
	if on(self, "ails") then
		dimmed = Allarme.dims(self)
		Allarme.draw(self, scarica)
	end
	local back, body_x, body_y, hot = 0, 0, 0, 0
	if pose ~= nil then
		back, body_x, body_y = driven(self, pose)
		if grounded and on(self, "weighs") then
			local leans, sinks = Peso.moves(self)
			body_x += leans
			body_y += sinks
		end
		if on(self, "heats") and (pose[3] ~= 0 or pose[4] ~= 0) then
			hot = self.heat or 0
			back += Calore.shakes(self)
		end
	end
	if hot < 0.08 then
		hot = 0
	end
	local turn, far_x, far_y = turned(self, pose)
	local shine = 0
	if self.shone ~= nil then
		-- A full charge has the game's own flash first, all of her in one colour: hers comes as that ends.
		local age = self:updates() - self.shone.at - (if self.shone.lasts > 5 then 3 else 0)
		shine = if age < 0 then 0 elseif age < 2 then self.shone.much else self.shone.much * math.max(1 - (age - 1) / (self.shone.lasts - 1), 0)
		if self:shows("soft_flashes") or self:shows("reduced_motion") then
			shine *= 0.4
		end
		if shine < 0.05 then
			shine = 0
		end
	end
	if reads and (turn ~= 0 or far_x ~= 0 or far_y ~= 0 or back ~= 0 or body_x ~= 0 or body_y ~= 0 or hot > 0 or dimmed > 0 or shine > 0) then
		if wet then
			acqua:set_shown(true)
			acqua:rect(body:x(), body:y(), 1, 1, 0, 0, 0, 1)
		end
		local known = pose or { 0, 0, 0, 0, 0, 0 }
		colpo:set_shown(true)
		colpo:carry("cannon", known[1], known[2], known[3], known[4])
		colpo:carry("back", back, 9)
		colpo:carry("body", body_x, body_y, known[5], if grounded then known[6] else 0)
		colpo:carry("hot", hot)
		colpo:carry("turned", turn, far_x, far_y, 0)
		colpo:carry("dimmed", dimmed)
		if shine > 0 then
			colpo:carry("shine", self.shone.colour[2], self.shone.colour[3], self.shone.colour[4], shine)
		end
		colpo:picture_seen(body)
		if turn ~= 0 or far_x ~= 0 or far_y ~= 0 then
			-- The hatch that opens for missiles is a picture of its own, and turns with the cannon it is on.
			for _, other in self:room():player():pictures() do
				if string.find(other:picture(), "cannon", 1, true) ~= nil and not other:mirrored() then
					colpo:carry("cannon", known[1] + body:x() - other:x(), known[2] + body:y() - other:y(), known[3], known[4])
					colpo:carry("back", back, 9)
					colpo:carry("turned", turn, far_x, far_y, 1)
					colpo:picture_seen(other)
				end
			end
		end
	end
	if self.aimed ~= nil and pose ~= nil and self:updates() - self.aimed.at <= 3 and (pose[3] ~= 0 or pose[4] ~= 0) then
		local side = if self:room():player():facing() == "left" then -1 else 1
		local angle = math.rad(self.aimed.angle)
		sight(self, scarica, body:x() + pose[1] + 0.5 + far_x + body_x, body:y() + pose[2] + 0.5 + far_y + body_y, math.cos(angle) * side, math.sin(angle))
	end
	if hot > 0 then
		local x, y = body:x() + known_x(pose, back, body_x), body:y() + known_y(pose, back, body_y)
		scarica:light(x, y, 30, 0.75 * hot, 1, 0.38, 0.1)
		if reads and hot > 0.4 and not self:shows("reduced_motion") then
			aria:set_shown(true)
			aria:carry("hot", math.min((hot - 0.4) * 2.2, 1.3))
			aria:rect(math.floor(x) - 13, math.floor(y) - 28, 26, 24)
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
Mira.on_cue = quiet(Mira.on_cue)
Mira.on_player_landed = quiet(Mira.on_player_landed)
Mira.on_player_wall_jumped = quiet(Mira.on_player_wall_jumped)
Mira.step = quiet(Mira.step)
Mira.draw = quiet(Mira.draw)

return Mira
