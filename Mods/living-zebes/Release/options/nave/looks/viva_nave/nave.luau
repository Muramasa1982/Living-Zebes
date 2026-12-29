--!strict
-- The ship as it hovers, comes down and leaves. Told of it by cues (code/events.luau).
local Nave = {}

-- From the ship's place: its picture's corner, the foot of its engines, and how far each lies from its middle.
local LEFT, TOP, FOOT, MIDDLE, APART = -95, -26, 60, 1, 41
-- What each thing it does asks of its engines.
local ASKS: { [string]: number } = { descend_to_land = 2.4, landing_brakes = 3, wait_for_engines = 1.6, fire_up_engines = 2.8, steady_liftoff = 3, accelerating_liftoff = 3.2, away = 0 }
local RINGS = 4

local function dust(self: any, side: number, fast: number, big: number)
	local x = self.x + MIDDLE + side * (APART + self:random() * 26)
	self:throw("fumo", x, self.ground - 1 - self:random() * 3, side * fast * (0.5 + self:random() * 0.8), -0.04 - self:random() * 0.12, { size = big + self:random_below(2), life = 46 + self:random_below(40) })
end

local function heard(self: any, sound: string, gain: number)
	-- As far from her, so much quieter.
	local her = self:room():player():body()
	local away = math.max(math.abs(her.x - self.x) - 90, 0) + math.max(math.abs(her.y - self.y) - 90, 0)
	gain *= math.clamp(1 - away / 300, 0, 1)
	if gain > 0.02 then
		self:play_sound(sound, gain)
	end
end

local function begins(self: any, phase: string, before: string?)
	if phase == "descend_to_land" then
		self:play_sound("nave_discesa", 1)
		self.hums = 300
	elseif phase == "landing_brakes" then
		self:play_sound("nave_atterra", 1)
		self.hums, self.burst = 100, 26
	elseif phase == "wait_for_engines" then
		self:play_sound("nave_accende", 1)
		self.hums = 9999
	elseif phase == "steady_liftoff" then
		self:play_sound("nave_decollo", 1)
		self.hums, self.burst = 9999, 30
	elseif before == nil then
		self.hums = 10
	end
end

function Nave.on_cue(self: any, cue: string, x: number, y: number)
	local phase = string.match(cue, "^viva_nave ([%w_]+)$")
	if phase == nil then
		return
	end
	self.x, self.y, self.told = x, y, self:updates()
	if phase ~= self.phase then
		begins(self, phase, self.phase)
		self.phase = phase
	end
end

function Nave.step(self: any)
	if self.phase == nil then
		return
	end
	local now = self:updates()
	local asks = if now - self.told > 2 then 0 else ASKS[self.phase] or 1.05
	-- The ground under it, looked for from its foot.
	local room = self:room()
	if self.ground == nil or now % 4 == 0 then
		self.ground = self.y + FOOT + 160
		for down = 0, 160 do
			if room:solid_at(math.floor(self.x + MIDDLE), math.floor(self.y + FOOT + down)) then
				self.ground = math.floor(self.y + FOOT + down)
				break
			end
		end
	end
	local high = self.ground - (self.y + FOOT)
	self.power = (self.power or asks) + math.clamp(asks - (self.power or asks), -0.03, 0.09)
	if self.phase == "away" then
		return
	end
	self.hums = (self.hums or 10) - 1
	if self.hums <= 0 then
		heard(self, "nave_campo", 0.8)
		self.hums = 96
	end
	if self:shows("reduced_motion") or high >= 150 then
		return
	end
	local close = 1 - high / 150
	if self.burst ~= nil and self.burst > 0 then
		self.burst -= 1
		for side = -1, 1, 2 do
			for _ = 1, 2 do
				dust(self, side, 3.4 * close, 3)
			end
		end
	end
	if self.power > 1.5 then
		for side = -1, 1, 2 do
			if self:random() < close * 0.85 then
				dust(self, side, 1.1 * self.power * close, 2)
			end
		end
	elseif now % 7 == 0 then
		dust(self, if now % 14 == 0 then 1 else -1, 0.55, 1)
	end
	if self:random() < 0.10 * self.power * close then
		local side = if self:random() < 0.5 then 1 else -1
		self:throw("grana", self.x + MIDDLE + side * APART + (self:random() - 0.5) * 50, self.ground - 1, (self:random() - 0.5) * 0.25, -0.16 - self:random() * 0.3 * self.power, { life = 40 + self:random_below(46) })
	end
end

function Nave.draw(self: any)
	local piega, anello, vetro, luce = self:pen("piega"), self:pen("anello"), self:pen("vetro"), self:pen("luce")
	piega:set_shown(false)
	if self.phase == nil or self.phase == "away" or self.ground == nil then
		return
	end
	local room = self:room()
	local view = room:view()
	if self.x + 130 < view.x or self.x - 130 > view.x + view.width or self.y + 220 < view.y or self.y - 60 > view.y + view.height then
		return
	end
	local now, power = self:updates(), self.power or 1
	local x, foot = math.floor(self.x) + MIDDLE, math.floor(self.y) + FOOT
	local deep = math.clamp(self.ground - foot, 8, 84)
	local calm, soft = self:shows("reduced_motion"), self:shows("soft_flashes")
	if not calm then
		piega:set_shown(true)
		piega:carry("field", power, 184, deep + 12, APART)
		piega:rect(x - 92, foot - 8, 184, deep + 12)
	end
	local beats = if soft then 0.8 else 0.78 + 0.16 * math.sin(now * 0.13) + 0.06 * math.sin(now * 0.71)
	for side = -1, 1, 2 do
		local at = x + side * APART
		for i = 0, RINGS - 1 do
			local along = ((now * (0.006 + 0.005 * power)) + i / RINGS) % 1
			local wide = math.floor(15 + 30 * along) * 2
			local tall = math.floor(3 + 3 * along) * 2 + 1
			anello:carry("ring", wide, tall, 0.42 * math.sin(math.pi * math.min(along * 1.25, 1)) * math.min(power, 1.8) * (if soft then 0.6 else 1), i + side)
			anello:rect(at - wide / 2, foot - 3 + math.floor(deep * along) - math.floor(tall / 2), wide, tall)
		end
		-- The engines' mouths.
		local lit = math.min(0.34 * power * beats, 0.95)
		luce:rect(at - 13, foot - 1, 26, 1, 0.55, 0.9, 1, lit)
		luce:rect(at - 9, foot, 18, 1, 0.3, 0.7, 1, lit * 0.7)
		luce:light(at, foot + 6, 44 + 14 * power, 0.34 * power * beats, 0.42, 0.78, 1, { air = true })
	end
	-- The glint on its visor, now and then.
	local glint = now % 300
	if glint < 64 and not soft then
		vetro:carry("glint", 60 + glint * 2.4)
		vetro:picture("objects/gunship/gunship_hull.png", math.floor(self.x) + LEFT, math.floor(self.y) + TOP)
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
Nave.on_cue = quiet(Nave.on_cue)
Nave.step = quiet(Nave.step)
Nave.draw = quiet(Nave.draw)

return Nave
