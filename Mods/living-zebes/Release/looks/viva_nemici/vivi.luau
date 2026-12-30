--!strict
-- What Samus has, for the enemies: weight as they land, turn and stop; dust from under them; a trail as they rush; the area's light and
-- her shots' on their edges; cold air off the frozen. Seen from how each goes from one update to the next: nothing of play is asked or changed.
local Vivi = {}

local FLASH, LASTS, FILLS = 7, 9, 9
-- What is no beast: it neither gives nor breathes.
local STIFF = { "phantoon", "covern", "rinka", "polyp", "fune", "namihe", "atomic", "reflec", "shutter", "kamer", "platform", "chozo", "corpse", "zebetite", "eye_door", "face_block", "spark", "boulder", "shaktool", "glass", "turret", "cannon", "kzan", "hibashi", "waffle", "nail", "rinka", "dead_", "powamp", "fune", "namihe", "polyp", "magdollite" }
-- And what goes on walls and ceilings: its feet are not always under it.
local CLINGS = { "zoomer", "zeela", "sova", "geruta", "viola", "yard", "sciser", "zero", "owtch", "oum", "wall_pirate", "ninja", "stoke", "sbug", "metroid" }
-- Each area's light: its colour, how strong, and which way it comes from, as on her suit.
local AIRS: { [string]: { number } } = {
	crateria = { 0.55, 0.70, 1.00, 0.30, -0.5, -1 },
	brinstar = { 0.55, 1.00, 0.60, 0.22, -0.4, -1 },
	norfair = { 1.00, 0.45, 0.15, 0.38, 0.2, 1 },
	wrecked_ship = { 0.60, 0.80, 0.90, 0.22, 0.5, -1 },
	maridia = { 0.40, 0.80, 1.00, 0.30, 0.2, -1 },
	tourian = { 0.85, 0.90, 0.60, 0.22, 0, -1 },
	ceres = { 0.75, 0.85, 1.00, 0.26, -0.3, -1 },
}

local function among(file: string, names: { string }): boolean
	for _, name in names do
		if string.find(file, name, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- A shot of hers comes: its flash, on whoever stands by.
function Vivi.shot(self: any, shot: any)
	local x, y = shot:middle()
	self.flashes = self.flashes or {}
	table.insert(self.flashes, { shot = shot, x = x, y = y, age = 0, colour = nil })
end

local function vivid(self: any, picture: any): { number }
	self.colours = self.colours or {}
	local known = self.colours[picture:picture()]
	if known == nil then
		local best = -1
		known = { 0.6, 0.8, 1 }
		for _, pixel in picture:pixels() do
			local c = pixel.colour
			local most, least = math.max(c.red, c.green, c.blue), math.min(c.red, c.green, c.blue)
			if (most - least) * (0.4 + most) > best and most > 0.1 then
				best, known = (most - least) * (0.4 + most), { c.red / most, c.green / most, c.blue / most }
			end
		end
		self.colours[picture:picture()] = known
	end
	return known
end

-- Dust from under its feet, of the ground's own colour.
local function dust(self: any, x: number, y: number, wide: number, hard: number)
	local face = self:room():liquid_surface()
	if self:shows("reduced_motion") or (face ~= nil and y > face + 2) then
		return
	end
	local ground = self:room():colours_at(math.floor(x), math.floor(y + 3))[1]
	if ground == nil then
		return
	end
	local c = { red = ground.red * 0.7 + 0.13, green = ground.green * 0.7 + 0.13, blue = ground.blue * 0.7 + 0.14 }
	local count = math.floor(math.min(2 + hard * 1.4 + wide * 0.06, 12))
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		self:throw("sbuffo", x + side * wide * (0.12 + 0.42 * self:random()), y - 1 - self:random() * self:random() * 7, side * (0.15 + self:random() * 0.42 * hard), -0.05 - self:random() * 0.17 * hard,
			{ colours = { c, { red = c.red * 0.8, green = c.green * 0.8, blue = c.blue * 0.8 } }, size = if self:random() < 0.3 then 2 else 1, life = 10 + self:random_below(20) })
	end
end

-- One update of one enemy: how it goes now against how it went.
function Vivi.moves(self: any, enemy: any, of: any, view: any)
	if of.stiff == nil then
		local file = enemy:definition()
		of.stiff, of.clings, of.fast, of.slow, of.lean, of.squash, of.trail = among(file, STIFF), among(file, CLINGS), 0, 0, 0, 0, {}
	end
	for i = #of.trail, 1, -1 do
		of.trail[i].age += 1
		if of.trail[i].age > LASTS then
			table.remove(of.trail, i)
		end
	end
	local body = enemy:body()
	if of.stiff or body == nil then
		return
	end
	local vx, vy = of.went_x or 0, of.went_y or 0
	local was_x, was_y = of.was_x or vx, of.was_y or vy
	of.was_x, of.was_y = vx, vy
	-- Set down elsewhere at once: that is no way of going.
	if math.abs(vx) > 14 or math.abs(vy) > 14 then
		of.fast, of.squash, of.lean = 0, 0, 0
		return
	end
	local x, foot = body.x + body.width / 2, body.y + body.height
	if x < view.x - 40 or x > view.x + view.width + 40 or foot < view.y - 20 or body.y > view.y + view.height + 20 then
		return
	end
	local frozen = of.cold ~= nil and self:updates() - of.cold <= 2
	if frozen then
		of.squash, of.lean = 0, 0
		if self:random() < 0.10 then
			self:throw("gelo", body.x + self:random() * body.width, body.y + body.height * (0.4 + 0.6 * self:random()), (self:random() - 0.5) * 0.2, 0.05 + self:random() * 0.1)
		end
		return
	end
	-- The weight it lands with goes on down for a moment, and it comes up again.
	of.squash = of.squash * 0.78
	if of.squash < 0.35 then
		of.squash = 0
	end
	if not of.clings then
		if was_y > 1.4 and vy < 0.3 and vy > -0.6 and self:room():solid_at(math.floor(x), math.floor(foot + 3)) then
			of.squash = math.min(was_y * 0.9 + body.height * 0.03, body.height * 0.16, 7)
			dust(self, x, foot, body.width, was_y)
		elseif was_y > -0.5 and vy < -1.6 and self:room():solid_at(math.floor(x), math.floor(foot - vy + 3)) then
			dust(self, x, foot - vy, body.width * 0.7, -vy * 0.6)
		end
		-- Its head comes after its feet as it starts, turns and stops.
		of.slow += (vx - of.slow) * 0.16
		local to = math.clamp((of.slow - vx) * 1.5, -3, 3)
		of.lean += (to - of.lean) * 0.4
	end
	-- One that rushes leaves its own pictures behind it.
	local goes = math.sqrt(vx * vx + vy * vy)
	of.fast = if goes > 3.1 then math.min(of.fast + 1, 6) else math.max(of.fast - 1, 0)
	if of.fast >= 2 and goes > 3.1 and self:updates() % 2 == 0 and not self:shows("reduced_motion") then
		local pictures = enemy:pictures()
		if #pictures <= 3 then
			for _, picture in pictures do
				if picture:solidity() > 0.9 then
					table.insert(of.trail, { picture = picture, age = 0, strength = math.clamp((goes - 2.6) / 3, 0.25, 0.8) })
				end
			end
		end
	end
end

function Vivi.step(self: any)
	if self.flashes == nil then
		self.flashes = {}
	end
	if #self.flashes == 0 then
		return
	end
	local lasting = {}
	for _, flash in self.flashes or {} do
		if flash.colour == nil and not flash.shot:gone() then
			local picture = flash.shot:picture_seen()
			if picture ~= nil then
				flash.colour = vivid(self, picture)
			end
		end
		flash.age += 1
		if flash.age < FLASH then
			table.insert(lasting, flash)
		end
	end
	self.flashes = lasting
end

-- How far it is pressed down and leans now, in whole pixels.
function Vivi.gives(of: any): (number, number)
	if of.stiff ~= false then
		return 0, 0
	end
	return math.floor(of.squash + 0.5), math.round(of.lean)
end

function Vivi.trails(self: any, of: any)
	if of.trail == nil or #of.trail == 0 then
		return
	end
	local pen, c = self:pen("scia"), of.made[2]
	for _, one in of.trail do
		if one.age >= 1 then
			local left = 1 - one.age / (LASTS + 1)
			pen:tint(c[1] * (0.45 + 0.4 * left), c[2] * (0.45 + 0.4 * left), c[3] * (0.45 + 0.4 * left), 0.55 * left * left * one.strength)
			pen:picture_seen(one.picture)
		end
	end
end

local function light(pen: any, of: any, picture: any, x: number, y: number, reach: number, whole: number, colour: { number }, strength: number)
	pen:tint(colour[1], colour[2], colour[3], math.min(strength, 1))
	pen:carry("lume", x, y, reach, whole)
	if of.went_x ~= 0 or of.went_y ~= 0 then
		pen:carry("scorre", of.went_x or 0, of.went_y or 0)
	end
	pen:picture_seen(picture)
end

-- The area's light along its edges, and her shots' as they leave and go by.
function Vivi.lights(self: any, of: any, pictures: { any }, x: number, y: number, count: number): number
	if of.stiff ~= false or count >= FILLS then
		return count
	end
	local pen = self:pen("luce")
	if self.air == nil then
		self.air, self.soft = AIRS[self:room():area()] or AIRS.crateria, self:shows("soft_flashes")
	end
	local air = self.air
	for i, picture in pictures do
		if i > 3 then
			break
		end
		local solid = picture:solidity()
		if solid > 0.5 then
			light(pen, of, picture, x + air[5] * 4000, y + air[6] * 4000, 0, 0.04, air, air[4] * solid)
			for _, flash in self.flashes do
				if math.abs(flash.x - x) < 90 and math.abs(flash.y - y) < 90 then
					light(pen, of, picture, flash.x, flash.y, 74, 0.25, flash.colour or { 0.7, 0.85, 1 }, (if self.soft then 0.3 else 0.85) * (1 - flash.age / FLASH))
				end
			end
		end
	end
	return count + 1
end

return Vivi
