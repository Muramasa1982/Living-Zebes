--!strict
-- Gives each area an air of its own: the colours and thickness of its mist, the light through it, and what floats in it.
-- With REDUCED MOTION nothing drifts and nothing is thrown.
local Atmosfera = {}

type Air = {
	mist: { number }, far: number, near: number, low: number,
	beam: { number }, shafts: number, lean: number, wavers: number, from_below: number,
	mote: string, often: number,
}

local AIRS: { [string]: Air } = {
	-- Cold, damp and blue under the storm.
	crateria = { mist = { 0.42, 0.52, 0.68 }, far = 0.42, near = 0.075, low = 0.6, beam = { 0.55, 0.68, 0.95 }, shafts = 0.23, lean = 0.5, wavers = 0, from_below = 0, mote = "polvere", often = 0.10 },
	-- Close and green, thick with spores.
	brinstar = { mist = { 0.30, 0.58, 0.42 }, far = 0.46, near = 0.08, low = 0.35, beam = { 0.62, 0.95, 0.60 }, shafts = 0.30, lean = 0.4, wavers = 0, from_below = 0, mote = "spora", often = 0.22 },
	-- Heat that glows from beneath.
	norfair = { mist = { 0.72, 0.30, 0.14 }, far = 0.44, near = 0.07, low = 0.9, beam = { 1.0, 0.42, 0.14 }, shafts = 0.30, lean = 0.12, wavers = 0.5, from_below = 1, mote = "cenere", often = 0.16 },
	-- Dead air, pale and still.
	wrecked_ship = { mist = { 0.40, 0.50, 0.58 }, far = 0.52, near = 0.09, low = 0.75, beam = { 0.60, 0.78, 0.88 }, shafts = 0.16, lean = 0.6, wavers = 0, from_below = 0, mote = "polvere", often = 0.16 },
	-- Light wavering down through the water.
	maridia = { mist = { 0.20, 0.42, 0.62 }, far = 0.48, near = 0.07, low = 0.4, beam = { 0.45, 0.82, 1.0 }, shafts = 0.33, lean = 0.3, wavers = 1, from_below = 0, mote = "plancton", often = 0.16 },
	-- Sick and clinical.
	tourian = { mist = { 0.44, 0.50, 0.36 }, far = 0.40, near = 0.07, low = 0.7, beam = { 0.80, 0.86, 0.55 }, shafts = 0.18, lean = 0.2, wavers = 0, from_below = 0, mote = "polvere", often = 0.12 },
	-- Clean and cold.
	ceres = { mist = { 0.50, 0.58, 0.70 }, far = 0.30, near = 0.05, low = 0.8, beam = { 0.75, 0.85, 1.0 }, shafts = 0.14, lean = 0.3, wavers = 0, from_below = 0, mote = "polvere", often = 0.07 },
}
local ELSEWHERE = AIRS.crateria

local function between(look: any, least: number, most: number): number
	return least + look:random() * (most - least)
end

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

function Atmosfera.on_cue(self: any, cue: string, _x: number, _y: number)
	if cue == "nebbia qui" then
		self.shared = self:updates()
	end
end

function Atmosfera.draw(self: any)
	local own = if self.shared ~= nil and self:updates() - self.shared < 60 then 0.35 else 1
	local air = AIRS[self:room():area()] or ELSEWHERE
	local calm = if self:shows("reduced_motion") then 1 else 0
	local far, near = self:pen("lontano"), self:pen("vicino")
	give(self, far, "f", "colour", air.mist[1], air.mist[2], air.mist[3])
	give(self, far, "f", "density", air.far * own)
	give(self, far, "f", "low", air.low)
	give(self, near, "n", "colour", air.mist[1], air.mist[2], air.mist[3])
	give(self, near, "n", "beam", air.beam[1], air.beam[2], air.beam[3])
	give(self, near, "n", "density", air.near * own)
	give(self, near, "n", "shafts", air.shafts)
	give(self, self:pass("aria"), "a", "lean", air.lean)
	give(self, self:pass("aria"), "a", "wavers", if air.wavers == 1 and self:room():liquid_surface() == nil then 0 else air.wavers)
	give(self, self:pass("aria"), "a", "from_below", air.from_below)
	give(self, near, "n", "calm", calm)
	give(self, self:pass("aria"), "a", "calm", calm)
end

function Atmosfera.step(self: any)
	if self:shows("reduced_motion") then
		return
	end
	local air = AIRS[self:room():area()] or ELSEWHERE
	if self:random() >= air.often * self:pen("lontano"):value("strength") then
		return
	end
	local view = self:room():view()
	local room = self:room()
	-- Within the room, where the display shows past it.
	local x = between(self, math.max(view.x, 0), math.min(view.x + view.width, room:width()))
	local y = between(self, math.max(view.y, 0), math.min(view.y + view.height, room:height()))
	local kind = air.mote
	local face = room:liquid_surface()
	if face ~= nil and y > face then
		kind = "plancton"
	elseif kind == "plancton" then
		kind = "polvere"
	end
	if kind == "cenere" then
		self:throw(kind, x, y, between(self, -0.22, 0.22), between(self, 0.06, 0.24), { life = 150 + self:random_below(90), sway = between(self, 1, 3) })
	elseif kind == "plancton" then
		self:throw(kind, x, y, between(self, -0.08, 0.08), -between(self, 0.04, 0.18), { life = 170 + self:random_below(110), sway = between(self, 1, 3) })
	elseif kind == "spora" then
		self:throw(kind, x, y, between(self, -0.12, 0.12), between(self, -0.12, 0.08), { life = 170 + self:random_below(110), sway = between(self, 2, 5) })
	else
		self:throw(kind, x, y, between(self, -0.1, 0.1), between(self, -0.02, 0.09), { life = 170 + self:random_below(110), sway = between(self, 1, 3) })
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
Atmosfera.on_cue = quiet(Atmosfera.on_cue)
Atmosfera.draw = quiet(Atmosfera.draw)
Atmosfera.step = quiet(Atmosfera.step)

return Atmosfera
