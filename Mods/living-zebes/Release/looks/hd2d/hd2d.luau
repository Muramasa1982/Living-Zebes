--!strict
-- Light and depth over the room: what each part shows now. Told of shots, blows and dying bosses by cues (code/hd2d.luau).
local Hd = {}

-- What shots shine in: power, ice, wave, spazer, plasma, missile, super missile, bomb, power bomb, an enemy's, a boss's end.
local COLOURS: { { number } } = {
	{ 1, 0.84, 0.42 }, { 0.40, 0.72, 1 }, { 0.78, 0.44, 1 }, { 0.95, 0.95, 0.40 }, { 0.36, 1, 0.48 }, { 1, 0.60, 0.26 },
	{ 0.46, 1, 0.56 }, { 1, 0.56, 0.22 }, { 1, 0.74, 0.44 }, { 1, 0.5, 0.3 }, { 1, 0.66, 0.30 },
	-- And the enemies' own, by code/luci.luau: a ghost's blue flame, a flame, lava, green, cyan, red, pale.
	{ 0.24, 0.62, 1 }, { 1, 0.70, 0.30 }, { 1, 0.42, 0.12 }, { 0.32, 1, 0.46 }, { 0.32, 0.94, 1 }, { 1, 0.24, 0.16 }, { 0.78, 0.94, 0.90 },
}
-- How a blow of each colours the room: how strongly, for how many updates and how far its own light reaches; and the light where it burst:
-- how far it reaches, for how many updates, how strong.
local BLOWS: { { number } } = {
	{ 0.50, 24, 90, 110, 9, 0.7 }, { 0.72, 34, 110, 130, 12, 0.9 }, { 0.58, 26, 100, 120, 10, 0.8 }, { 0.50, 24, 95, 110, 9, 0.7 }, { 0.58, 26, 105, 120, 10, 0.9 },
	{ 0.40, 18, 90, 130, 12, 1.0 }, { 0.62, 28, 130, 170, 16, 1.2 }, { 0, 1, 1, 110, 12, 0.9 }, { 0.85, 84, 260, 420, 60, 1.3 }, { 0, 1, 1, 60, 6, 0.4 }, { 0.90, 96, 240, 380, 70, 1.4 },
}
-- Each area: its shade, its light and how much colour it keeps; what stands before the eye, its dark and its rim; how its floors shine and
-- waver; and what floats in it, and how often.
type Air = { shade: { number }, shine: { number }, keeps: number, stands: number, dark: { number }, rim: { number }, floor: number, wet: number, mote: string, often: number }
local AIRS: { [string]: Air } = {
	crateria = { shade = { 0.86, 0.96, 1.18 }, shine = { 0.98, 1.01, 1.07 }, keeps = 1.08, stands = 0, dark = { 0.010, 0.014, 0.026 }, rim = { 0.07, 0.10, 0.17 }, floor = 0.30, wet = 1, mote = "pulviscolo", often = 0.05 },
	brinstar = { shade = { 0.88, 1.10, 0.98 }, shine = { 1.03, 1.05, 0.96 }, keeps = 1.12, stands = 1, dark = { 0.007, 0.018, 0.014 }, rim = { 0.05, 0.15, 0.09 }, floor = 0, wet = 0, mote = "lucciola", often = 0.10 },
	norfair = { shade = { 1.16, 0.90, 0.88 }, shine = { 1.08, 1.0, 0.92 }, keeps = 1.10, stands = 2, dark = { 0.022, 0.009, 0.007 }, rim = { 0.26, 0.09, 0.03 }, floor = 0, wet = 0, mote = "scintilla", often = 0.20 },
	wrecked_ship = { shade = { 0.92, 1.0, 1.12 }, shine = { 0.99, 1.02, 1.04 }, keeps = 0.94, stands = 3, dark = { 0.012, 0.016, 0.021 }, rim = { 0.08, 0.12, 0.14 }, floor = 0.42, wet = 0.4, mote = "pulviscolo", often = 0.08 },
	maridia = { shade = { 0.84, 1.0, 1.18 }, shine = { 0.96, 1.04, 1.06 }, keeps = 1.10, stands = 4, dark = { 0.006, 0.016, 0.026 }, rim = { 0.05, 0.13, 0.17 }, floor = 0.20, wet = 1, mote = "", often = 0 },
	tourian = { shade = { 1.04, 1.02, 0.92 }, shine = { 1.02, 1.03, 0.97 }, keeps = 1.0, stands = 3, dark = { 0.018, 0.018, 0.013 }, rim = { 0.13, 0.13, 0.08 }, floor = 0.42, wet = 0, mote = "pulviscolo", often = 0.06 },
	ceres = { shade = { 0.94, 1.0, 1.10 }, shine = { 1.0, 1.02, 1.05 }, keeps = 1.02, stands = 5, dark = { 0.014, 0.017, 0.024 }, rim = { 0.12, 0.15, 0.20 }, floor = 0.46, wet = 0, mote = "", often = 0 },
}
-- What stands before the eye goes by so many times as fast as the room; how far apart they stand.
local FASTER, APART = 1.5, 400
local IN_FRONT = { ["bosses/spore_spawn.json"] = true, ["bosses/botwoon.json"] = true }
local ENDS = 11
-- The colour a boss comes apart in, where it is not fire: Phantoon is a ghost, and goes in the cold light of its own flames.
local GHOST = 12
local COLD = { colours = { { red = 0.92, green = 0.98, blue = 1 }, { red = 0.36, green = 0.74, blue = 1 }, { red = 0.10, green = 0.30, blue = 0.86 }, { red = 0.05, green = 0.10, blue = 0.36 } } }
local ENDED: { [string]: boolean } = {}
for _, name in { "kraid", "phantoon", "draygon", "ridley", "spore_spawn", "botwoon", "crocomire", "bomb_torizo", "golden_torizo", "mother_brain" } do
	ENDED["bosses/" .. name .. ".json"] = true
end
-- Rooms under the open sky, where nothing could stand so near the eye.
local OPEN = { ["rooms/crateria/landing_site.room"] = true, ["rooms/crateria/west_ocean.room"] = true, ["rooms/crateria/east_ocean.room"] = true, ["rooms/crateria/gauntlet_entrance.room"] = true }
-- Rooms of Crateria that were built, where no rock hangs.
local BUILT = { ["rooms/crateria/statues_hallway.room"] = true, ["rooms/crateria/statues.room"] = true, ["rooms/crateria/bowling_alley.room"] = true }

-- The cues it knows, read once.
local CUES: { [string]: { any } } = {}
for i = 1, #COLOURS do
	CUES["hd s " .. i .. " 0"] = { "s", i, 0.60, 135 }
	CUES["hd s " .. i .. " 1"] = { "s", i, 0.80, 175 }
	CUES["hd s " .. i .. " 2"] = { "s", i, 0.26, 80 }
	if BLOWS[i] ~= nil then
		CUES["hd f " .. i] = { "f", i }
		CUES["hd c " .. i] = { "c", i }
	end
end

local function dice(n: number): number
	local v = math.sin(n * 12.9898) * 43758.5453
	return v - math.floor(v)
end

-- Gives a shader a value only where it is not the one it has: each giving costs memory that must be gathered up again.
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

-- Which parts are on, asked once for the room.
local function parts(self: any): any
	if self.on == nil then
		local lens = self:pen("lente")
		self.on = {
			glow = lens:value("bagliore"), colour = lens:value("colore"), blows = lens:value("tinta") > 0, shadows = self:pen("ombre"):value("ombre") > 0,
			before = self:pen("primo"):value("primo") > 0, floors = self:pen("riflessi"):value("riflessi") > 0, lava = self:pen("lava"):value("lava") > 0,
			cracks = self:pen("crepe"):value("crepe") > 0,
		}
	end
	return self.on
end

local function blow(self: any, i: number, x: number, y: number)
	local how = BLOWS[i]
	if how[1] <= 0 or not parts(self).blows then
		return
	end
	local now = self.blow
	-- A weaker one does not cut a stronger one short.
	if now ~= nil and now.hard * (1 - now.age / now.life) > how[1] then
		return
	end
	self.blow = { x = x, y = y, colour = COLOURS[i], hard = how[1], life = how[2], reach = how[3], age = 0, from = if now ~= nil then now.shown or 0 else 0, shown = 0 }
end

function Hd.on_cue(self: any, cue: string, x: number, y: number)
	if cue == "hd muore" then
		self.dying = { x = x, y = y }
		return
	elseif cue == "hd vive" then
		self.dying, self.run = nil, 0
		return
	elseif cue == "hd finito" then
		self.dying = { x = x, y = y, over = true }
		return
	end
	local known = CUES[cue]
	if known == nil then
		return
	end
	if known[1] == "s" then
		self.coming = self.coming or {}
		if #self.coming < 12 then
			table.insert(self.coming, { x, y, known[2], known[3], known[4] })
		end
	else
		local how = BLOWS[known[2]]
		self.bursts = self.bursts or {}
		if #self.bursts < 6 then
			table.insert(self.bursts, { x = x, y = y, colour = COLOURS[known[2]], reach = how[4], life = how[5], strong = how[6], age = 0 })
		end
		if known[1] == "f" then
			blow(self, known[2], x, y)
		end
	end
end

-- One that goes at once, without a while of dying.
function Hd.on_enemy_died(self: any, x: number, y: number, death: any)
	self.ghost = tostring(death.definition) == "bosses/phantoon.json"
	if self.dying == nil and ENDED[tostring(death.definition)] then
		self.dying = { x = x, y = y, over = true }
	end
end

-- The liquid is drawn as it is; only what it is and where it lies is noted.
function Hd.draw_liquid(self: any, liquid: any)
	if self.liquid_kind == nil then
		self.liquid_kind = liquid:kind()
		-- Its veins shine in its own colour.
		local c = liquid:average_colour()
		if c ~= nil then
			local most = math.max(c.red, c.green, c.blue, 0.01)
			self.liquid_colour = if string.find(self.liquid_kind, "acid", 1, true) ~= nil then { 0.56, 0.84, 0.10 } else { (c.red / most) ^ 1.5, (c.green / most) ^ 1.5, (c.blue / most) ^ 1.5 }
		end
	end
	self:draw_base()
end

-- A boss's end: it cracks as it dies, and flies apart as it goes.
-- What flies off one as it goes: embers, or off a ghost cold sparks that sink slowly.
local function ember(self: any, x: number, y: number, vx: number, vy: number, how: any)
	if self.ghost then
		how.colours = COLD.colours
		vx, vy = vx * 0.6, vy * 0.6
	end
	self:throw("tizzone", x, y, vx, vy, how)
end

local function dying(self: any)
	if self.dying ~= nil and not self.dying.over then
		for _, enemy in self:room():enemies() do
			if enemy:definition() == "bosses/phantoon.json" then
				self.ghost = true
			end
		end
	end
	local on = parts(self).cracks
	local told = self.dying
	if told ~= nil and not told.over then
		self.dies = (self.dies or 0) + 1
		-- What is left lying of one cools.
		self.run = if self.dies < 1000 then math.min((self.run or 0) + 1 / 130, 1) else math.max((self.run or 0) - 1 / 120, 0)
		if on and self.dies < 1000 and self:random() < 0.25 + self.run * 0.5 then
			ember(self, told.x + (self:random() - 0.5) * 60, told.y + (self:random() - 0.5) * 60, (self:random() - 0.5) * 2.4, -0.6 - self:random() * 1.8, { size = 1, life = 34 + self:random_below(24) })
		end
	elseif told ~= nil then
		-- Gone.
		self.dying, self.run, self.dies = nil, 0, 0
		if on then
			for _ = 1, 70 do
				local way, fast = self:random() * math.pi * 2, 0.8 + self:random() * 3.4
				ember(self, told.x + (self:random() - 0.5) * 70, told.y + (self:random() - 0.5) * 70, math.cos(way) * fast, math.sin(way) * fast - 1, { life = 60 + self:random_below(70), size = if self:random() < 0.35 then 3 else 2 })
			end
			self.bursts = self.bursts or {}
			local how = BLOWS[ENDS]
			table.insert(self.bursts, { x = told.x, y = told.y, colour = COLOURS[if self.ghost then GHOST else ENDS], reach = how[4], life = how[5], strong = how[6], age = 0 })
			blow(self, ENDS, told.x, told.y)
			if self.ghost and self.blow ~= nil then
				self.blow.colour = COLOURS[GHOST]
			end
		end
	end
end

-- What stands before the eye: which of them are in view, and each gone nearly clear while anything that matters is behind it.
local function before(self: any, air: Air)
	local room = self:room()
	local view = room:view()
	local far = view.x * FASTER
	local fought = false
	local enemies = room:enemies()
	for _, enemy in enemies do
		fought = fought or enemy:boss() ~= nil
	end
	if self.items == nil or self:updates() % 40 == 0 then
		self.items = room:items_lying()
	end
	-- They are seen only going by: while the view stands still, nothing is before the room.
	if self.view_was == nil or math.abs(view.x - self.view_was) > 0.4 then
		self.still = 0
	else
		self.still = (self.still or 0) + 1
	end
	self.view_was = view.x
	local passing = self.still < 24
	local her = room:player():body()
	self.shown = self.shown or {}
	local seen, all = {}, {}
	for i = math.floor((far - 200) / APART), math.floor((far + view.width + 200) / APART) do
		local own = dice(i + room:width() * 0.137)
		if dice(i * 3.7 + 1.3) < 0.80 then
			local x = (i + 0.2 + 0.6 * own) * APART - far
			local wide = 20 + 18 * dice(i * 5.1 + 2.7)
			if x > -140 and x < view.width + 140 then
				local at = view.x + x
				local clear = fought or at < 70 or at > room:width() - 70
				local function behind(left: number, width: number, over: number)
					if left < at + wide + over and left + width > at - wide - over then
						clear = true
					end
				end
				behind(her.x, her.width, 64)
				if not clear then
					for _, enemy in enemies do
						local body = enemy:body()
						if body ~= nil and body.y < view.y + view.height and body.y + body.height > view.y then
							behind(body.x, body.width, 26)
						end
					end
					for _, item in self.items do
						local r = item.body or item
						if r.x ~= nil then
							behind(r.x, r.width or 16, 20)
						end
					end
					for _, light in self.lights or {} do
						behind(light[1] - 4, 8, 12)
					end
				end
				local had = self.shown[i]
				local goal = if not passing then 0 elseif clear then 0.12 else 0.88
				local now = if had == nil then 0 else had + math.clamp(goal - had, -0.08, 0.035)
				seen[i] = now
				table.insert(all, { x, wide, now, own })
			end
		end
	end
	self.shown, self.standing = seen, all
end

function Hd.step(self: any)
	local on = parts(self)
	local room = self:room()
	local air = AIRS[room:area()] or AIRS.crateria
	self.lights, self.coming = self.coming or {}, {}
	local lasting = {}
	for _, burst in self.bursts or {} do
		burst.age += 1
		if burst.age < burst.life then
			table.insert(lasting, burst)
		end
	end
	self.bursts = lasting
	if self.blow ~= nil then
		self.blow.age += 1
		if self.blow.age >= self.blow.life then
			self.blow = nil
		end
	end
	dying(self)
	if on.before and self:pass("vicini"):resting() == false then
		before(self, air)
	end
	local calm = self:shows("reduced_motion")
	local view = room:view()
	if on.colour > 0 and not calm and air.often > 0 and self:random() < air.often then
		local x, y = view.x + self:random() * view.width, view.y + self:random() * view.height
		-- Only in the room's own air.
		local face = room:liquid_surface()
		if x > 0 and x < room:width() and y > 0 and y < room:height() and not room:solid_at(x, y) and (face == nil or y < face) then
			if air.mote == "scintilla" then
				self:throw(air.mote, x, y, (self:random() - 0.5) * 0.4, -0.15 - self:random() * 0.35, { life = 80 + self:random_below(80), sway = 1 + self:random() * 3 })
			else
				self:throw(air.mote, x, y, (self:random() - 0.5) * 0.24, (self:random() - 0.5) * 0.16, { life = 150 + self:random_below(120), sway = 1 + self:random() * 4 })
			end
		end
	end
	if on.lava and not calm and self.liquid_kind ~= nil and string.find(self.liquid_kind, "liquids/lava", 1, true) ~= nil then
		local surface = room:liquid_surface()
		if surface ~= nil and surface < view.y + view.height and self:random() < 0.035 then
			local x = view.x + self:random() * view.width
			if not room:solid_at(x, surface - 4) then
				for _ = 1, 3 + self:random_below(4) do
					self:throw("schizzo", x, surface - 1, (self:random() - 0.5) * 1.1, -0.9 - self:random() * 1.5)
				end
			end
		end
	end
end

-- The two strongest lights now, and the shadows they throw behind who stands in them.
local function shadows(self: any)
	local pen = self:pen("ombre")
	local best: { any } = {}
	for _, burst in self.bursts or {} do
		table.insert(best, { burst.x, burst.y, burst.reach, 0.80 * math.min(burst.strong, 1) * (1 - burst.age / burst.life), burst.colour, 0.34 })
	end
	for _, light in self.lights or {} do
		table.insert(best, { light[1], light[2], light[5], light[4], COLOURS[light[3]], 0.22 })
	end
	if #best == 0 then
		pen:set_shown(false)
		return
	end
	pen:set_shown(true)
	table.sort(best, function(a: any, b: any): boolean
		return a[4] * a[3] > b[4] * b[3]
	end)
	local soft = if self:shows("soft_flashes") then 0.5 else 1
	local room = self:room()
	local casters = { room:player() }
	for _, enemy in room:enemies() do
		if #casters < 6 then
			local body = enemy:body()
			if body ~= nil and math.abs(body.x + body.width / 2 - best[1][1]) < best[1][3] + 40 and math.abs(body.y + body.height / 2 - best[1][2]) < best[1][3] + 40 then
				table.insert(casters, enemy)
			end
		end
	end
	for i = 1, math.min(#best, 3) do
		local light = best[i]
		local reach, c = light[3], light[5]
		pen:carry("lamp", light[1], light[2], reach, light[4] * light[6] * soft)
		pen:carry("larger", 1)
		pen:carry("shines", 1)
		pen:rect(light[1] - reach, light[2] - reach, reach * 2, reach * 2, c[1], c[2], c[3], 1)
	end
	for i = 1, math.min(#best, 2) do
		local light = best[i]
		for _, who in casters do
			for k, picture in who:pictures() do
				if k > 8 then
					break
				end
				local x, y = picture:x() + picture:width() / 2, picture:y() + picture:height() / 2
				local far = math.sqrt((x - light[1]) ^ 2 + (y - light[2]) ^ 2)
				-- A light right upon them throws none, or it would flicker at each shot.
				local much = math.min(light[4] * 1.35, 0.9) * math.clamp((far - 12) / 26, 0, 1) * math.clamp(1.25 - far / light[3], 0, 1) * soft * picture:solidity()
				if much > 0.03 and picture:width() < 200 then
					pen:carry("lamp", light[1], light[2], light[3] * 1.7, much)
					pen:carry("larger", 1.42)
					pen:carry("shines", 0)
					pen:picture_seen(picture)
				end
			end
		end
	end
end

local function cracks(self: any)
	local back, front = self:pen("crepe"), self:pen("crepe_davanti")
	local run = self.run or 0
	back:set_shown(run > 0)
	front:set_shown(run > 0)
	if run <= 0 or self.dying == nil then
		return
	end
	for _, enemy in self:room():enemies() do
		local kind = enemy:definition()
		if string.sub(kind, 1, 7) == "bosses/" then
			local pen = if IN_FRONT[kind] then front else back
			for i, picture in enemy:pictures() do
				if picture:solidity() > 0.2 then
					if self.ghost then
						pen:tint(0.42, 0.80, 1, picture:solidity())
					else
						pen:tint(1, 0.78, 0.36, picture:solidity())
					end
					pen:carry("run", run, i * 1.7, picture:x(), picture:y())
					pen:picture_seen(picture)
				end
			end
		end
	end
	if self.ghost then
		back:light(self.dying.x, self.dying.y, 90 + 60 * run, 0.9 * run, 0.30, 0.66, 1, { air = true })
	else
		back:light(self.dying.x, self.dying.y, 90 + 60 * run, 0.9 * run, 1, 0.6, 0.25, { air = true })
	end
end

function Hd.draw(self: any)
	local on = parts(self)
	local room = self:room()
	local air = AIRS[room:area()] or AIRS.crateria
	local calm = if self:shows("reduced_motion") then 1 else 0
	local soft = if self:shows("soft_flashes") then 0.45 else 1
	-- The lens.
	local lens = self:pen("lente")
	local now = 0
	if self.blow ~= nil then
		local b = self.blow
		local left = 1 - b.age / b.life
		-- It comes over three updates and goes slowly.
		now = math.max(b.hard * math.min((b.age + 1) / 3, 1) * left * left * (3 - 2 * left), b.from * (1 - math.min(b.age / 3, 1))) * soft
		b.shown = now / soft
		give(self, lens, "l", "blow", b.colour[1], b.colour[2], b.colour[3])
		give(self, lens, "l", "blow_at", b.x, b.y, b.reach, now)
	else
		give(self, lens, "l", "blow_at", 0, 0, 1, 0)
	end
	lens:set_shown(on.glow > 0 or on.colour > 0 or now > 0)
	if on.colour > 0 then
		give(self, lens, "l", "shade", air.shade[1], air.shade[2], air.shade[3])
		give(self, lens, "l", "shine", air.shine[1], air.shine[2], air.shine[3])
		give(self, lens, "l", "keeps", air.keeps)
	end
	-- Where a strong one burst.
	if on.shadows then
		for _, burst in self.bursts or {} do
			lens:light(burst.x, burst.y, burst.reach, burst.strong * (1 - burst.age / burst.life) * soft, burst.colour[1], burst.colour[2], burst.colour[3], { air = true })
		end
		shadows(self)
	else
		self:pen("ombre"):set_shown(false)
	end
	if on.cracks then
		cracks(self)
	else
		self:pen("crepe"):set_shown(false)
		self:pen("crepe_davanti"):set_shown(false)
	end
	-- Floors.
	local floors = self:pen("riflessi")
	floors:set_shown(on.floors and air.floor > 0)
	give(self, floors, "r", "shining", air.floor)
	give(self, floors, "r", "wet", air.wet * (1 - calm))
	-- Lava and acid.
	local lava = self:pen("lava")
	local surface = room:liquid_surface()
	local kind = self.liquid_kind
	local hot = on.lava and surface ~= nil and kind ~= nil and string.find(kind, "water", 1, true) == nil
	lava:set_shown(hot)
	if hot then
		give(self, lava, "v", "surface", surface)
		give(self, lava, "v", "calm", calm)
		local c = self.liquid_colour
		if c ~= nil then
			give(self, lava, "v", "ember", c[1], c[2], c[3])
			give(self, lava, "v", "core", math.min(0.45 + 0.60 * c[1], 1), 0.45 + 0.55 * c[2], 0.25 + 0.55 * c[3])
		end
		give(self, lava, "v", "hard", if c ~= nil and c[2] > c[1] then 0.7 else 1)
	end
	-- What stands before the eye: only where the room is wide enough for it to go by.
	local near = self:pass("vicini")
	local view = room:view()
	local goes = on.before and room:width() > view.width * 1.5 and not OPEN[room:name()]
	near:set_resting(not goes)
	self:pen("primo"):set_shown(goes and self.standing ~= nil and #self.standing > 0)
	if goes then
		give(self, near, "n", "kind", if BUILT[room:name()] then 3 else air.stands)
		give(self, near, "n", "calm", calm)
		give(self, near, "n", "sunk", math.floor(view.y * 0.5 * 2) / 2)
		for i = 1, 3 do
			local one = if self.standing ~= nil then self.standing[i] else nil
			if one ~= nil then
				give(self, near, "n", "c" .. (i - 1), one[1], one[2], one[3], one[4])
			else
				give(self, near, "n", "c" .. (i - 1), 0, 0, 0, 0)
			end
		end
		local pen = self:pen("primo")
		give(self, pen, "p", "dark", air.dark[1], air.dark[2], air.dark[3])
		give(self, pen, "p", "rim", air.rim[1], air.rim[2], air.rim[3])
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
Hd.on_cue = quiet(Hd.on_cue)
Hd.on_enemy_died = quiet(Hd.on_enemy_died)
Hd.draw_liquid = quiet(Hd.draw_liquid)
Hd.step = quiet(Hd.step)
Hd.draw = quiet(Hd.draw)

return Hd
