--!strict
-- The lights on her suit. A shot is only looked at as it comes (load_shot_in_depth): whatever draws it goes on doing so.
local Luce = {}

local FLASH, FILLS = 7, 60

-- Each area's light: its colour, how strong, and which way it comes from, across and down.
local AIRS: { [string]: { number } } = {
	crateria = { 0.55, 0.70, 1.00, 0.34, -0.5, -1 },
	brinstar = { 0.55, 1.00, 0.60, 0.26, -0.4, -1 },
	norfair = { 1.00, 0.45, 0.15, 0.42, 0.2, 1 },
	wrecked_ship = { 0.60, 0.80, 0.90, 0.26, 0.5, -1 },
	maridia = { 0.40, 0.80, 1.00, 0.34, 0.2, -1 },
	tourian = { 0.85, 0.90, 0.60, 0.26, 0, -1 },
	ceres = { 0.75, 0.85, 1.00, 0.30, -0.3, -1 },
}

-- The most vivid colour of a picture, as bright as it can be; worked out once for each.
local function colour_of(look: any, picture: any): { number }
	look.colours = look.colours or {}
	local known = look.colours[picture:picture()]
	if known == nil then
		local best = -1
		known = { 0.6, 0.8, 1 }
		for _, pixel in picture:pixels() do
			local c = pixel.colour
			local most, least = math.max(c.red, c.green, c.blue), math.min(c.red, c.green, c.blue)
			if (most - least) * (0.4 + most) > best and most > 0.1 then
				best = (most - least) * (0.4 + most)
				known = { c.red / most, c.green / most, c.blue / most }
			end
		end
		look.colours[picture:picture()] = known
	end
	return known
end

function Luce.load_shot_in_depth(self: any, shot: any)
	local x, y = shot:middle()
	self.flashes = self.flashes or {}
	table.insert(self.flashes, { shot = shot, x = x, y = y, age = 0, colour = nil })
	self:draw_base()
end

function Luce.step(self: any)
	local lasting = {}
	for _, flash in self.flashes or {} do
		if flash.colour == nil and not flash.shot:gone() then
			local picture = flash.shot:picture_seen()
			if picture ~= nil then
				flash.colour = colour_of(self, picture)
			end
		end
		flash.age += 1
		if flash.age < FLASH then
			table.insert(lasting, flash)
		end
	end
	self.flashes = lasting
	if self:room():player():charge_shown() ~= nil then
		self.charged = (self.charged or 0) + 1
	else
		self.charged = 0
	end
end

local function light(pen: any, body: any, x: number, y: number, reach: number, whole: number, colour: { number }, strength: number)
	pen:tint(colour[1], colour[2], colour[3], math.min(strength, 1))
	pen:carry("from", x, y)
	pen:carry("reach", reach)
	pen:carry("whole", whole)
	pen:picture_seen(body)
end

function Luce.draw(self: any)
	local room = self:room()
	local player = room:player()
	local body = nil
	for _, picture in player:pictures() do
		if string.find(picture:picture(), "samus/body", 1, true) == 1 then
			body = picture
		end
	end
	if body == nil then
		return
	end
	local pen = self:pen("luce")
	local x, y = player:position()
	local air = AIRS[room:area()] or AIRS.crateria
	light(pen, body, x + air[5] * 4000, y + air[6] * 4000, 0, 0.05, air, air[4] * body:solidity())
	local soft = self:shows("soft_flashes")
	local charge = player:charge_shown()
	if charge ~= nil then
		local full = math.clamp((self.charged or 0) / FILLS, 0, 1)
		local beats = if soft then 1 else 0.85 + 0.15 * math.sin(self:updates() * 0.5)
		light(pen, body, charge:x() + charge:width() / 2, charge:y() + charge:height() / 2, 34 + 22 * full, 0.3, colour_of(self, charge), (0.35 + 0.6 * full) * beats)
	end
	for _, flash in self.flashes or {} do
		local left = 1 - flash.age / FLASH
		light(pen, body, flash.x, flash.y, 52, 0.35, flash.colour or { 0.7, 0.85, 1 }, (if soft then 0.35 else 0.95) * left)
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
Luce.step = quiet(Luce.step)
Luce.draw = quiet(Luce.draw)

return Luce
