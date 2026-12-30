--!strict
-- What the enemies' shots, hits and wounds look like. Told of them by cues (code/events.luau).
local SHOTS = require("looks/viva_nemici/colpi.luau")
local BODIES = require("looks/viva_nemici/corpi.luau")
local TEARS = require("looks/viva_nemici/squarci.luau")
local VIVI = require("looks/viva_nemici/vivi.luau")
local Nemici = {}

local FLASH, KICK, FELT = 9, 10, 6
local LEAST_KICK = { laser = 2, fire = 2, soul = 1, acid = 2, goo = 1, spore = 1, bomb = 3, wave = 1, stone = 1 }
-- What the wounds of each let out, by what it is made of (corpi.luau): the blood it bleeds in its remains, chips of stone, sparks, embers,
-- or off a ghost a cold breath; and the colour its tears are lit in from within.
local INSIDE: { [string]: { any } } = {
	carne = { "drops", { 0.78, 0.05, 0.06 }, { 1, 0.20, 0.12 } }, molle = { "drops", { 0.78, 0.05, 0.06 }, { 1, 0.24, 0.18 } }, pesce = { "drops", { 0.78, 0.05, 0.06 }, { 1, 0.20, 0.12 } },
	guscio = { "drops", { 0.80, 0.34, 0.12 }, { 1, 0.42, 0.14 } }, corazza = { "drops", { 0.80, 0.34, 0.12 }, { 1, 0.42, 0.14 } }, spinoso = { "drops", { 0.70, 0.22, 0.16 }, { 1, 0.32, 0.18 } },
	insetto = { "drops", { 0.66, 0.80, 0.14 }, { 0.80, 1, 0.24 } }, alato = { "drops", { 0.74, 0.92, 0.18 }, { 0.80, 1, 0.24 } }, gelatina = { "drops", { 0.40, 0.90, 0.48 }, { 0.50, 1, 0.58 } },
	pianta = { "drops", { 0.52, 0.78, 0.22 }, { 0.62, 0.94, 0.28 } }, nocciolo = { "drops", { 0.52, 0.78, 0.22 }, { 0.74, 0.96, 0.30 } }, pirata = { "drops", { 0.62, 0.05, 0.12 }, { 1, 0.20, 0.16 } },
	corazzato = { "sparks", { 0.62, 0.05, 0.12 }, { 1, 0.42, 0.14 } }, macchina = { "arcs", { 1, 0.8, 0.4 }, { 1, 0.50, 0.14 } }, roccia = { "chips", { 0.66, 0.62, 0.56 }, { 1, 0.50, 0.14 } },
	fuoco = { "embers", { 1, 0.52, 0.10 }, { 1, 0.62, 0.16 } }, spettro = { "breath", { 0.40, 0.72, 1 }, { 0.36, 0.74, 1 } }, nulla = { "none", { 0.6, 0.6, 0.6 }, { 0.6, 0.6, 0.6 } },
}
local PUFFS = 90
-- The ones that stand in front of the player.
local IN_FRONT = { ["bosses/spore_spawn.json"] = true, ["bosses/botwoon.json"] = true, ["enemies/face_block.json"] = true, ["enemies/skultera.json"] = true, ["enemies/shaktool.json"] = true, ["enemies/mochtroid.json"] = true, ["enemies/beetom.json"] = true }
-- Where the wounds of one made of a single picture open, across and down its body.
local ON_BODY = { { 0.5, 0.36 }, { 0.4, 0.66 }, { 0.62, 0.52 }, { 0.55, 0.18 } }

local function on(self: any, name: string): boolean
	return self:pen("corpo"):value(name) > 0.5
end

local function centre(body: any): (number, number)
	return body.x + body.width / 2, body.y + body.height / 2
end

-- The enemy that stands at a place, and what is kept of it.
local function at_place(self: any, x: number, y: number): any
	for _, enemy in self.enemies or {} do
		if not enemy:gone() then
			local ex, ey = enemy:position()
			if math.abs(ex - x) < 1.5 and math.abs(ey - y) < 1.5 then
				return enemy
			end
		end
	end
	return nil
end

local function kept(self: any, enemy: any): any
	self.kept = self.kept or {}
	local of = self.kept[enemy]
	if of == nil then
		of = { made = BODIES[enemy:definition()] or { "nulla", { 1, 0.3, 0.2 }, { 0.6, 0.2, 0.15 }, false }, wounds = 0, told = -99, shake = 0, opens = 0, crooked = self:random_below(200) }
		self.kept[enemy] = of
	end
	return of
end

local function shades(c: { number }): { any }
	return { { red = math.min(c[1] + 0.35, 1), green = math.min(c[2] + 0.35, 1), blue = math.min(c[3] + 0.35, 1) }, { red = c[1], green = c[2], blue = c[3] }, { red = c[1] * 0.55, green = c[2] * 0.55, blue = c[3] * 0.55 } }
end

local function puff(self: any, x: number, y: number, speed_x: number, speed_y: number, wide: number, life: number, colour: { number })
	self.puffs = self.puffs or {}
	if #self.puffs < PUFFS then
		table.insert(self.puffs, { x = x, y = y, sx = speed_x, sy = speed_y, wide = wide, age = 0, life = life, colour = colour, own = self:random() })
	end
end

-- A shot is fired: whoever stands by it lights up and gives with it.
local function fired(self: any, shot: any)
	if not on(self, "fires") then
		return
	end
	local owner, near = nil, 56 * 56
	for _, enemy in self.enemies or {} do
		local body = if enemy:gone() then nil else enemy:body()
		if body ~= nil then
			local ex, ey = centre(body)
			local dx = math.max(math.abs(ex - shot.x) - body.width / 2, 0)
			local dy = math.max(math.abs(ey - shot.y) - body.height / 2, 0)
			if dx * dx + dy * dy < near then
				owner, near = enemy, dx * dx + dy * dy
			end
		end
	end
	if owner ~= nil and shot.kind ~= "stone" then
		local of = kept(self, owner)
		of.lit = { x = shot.x, y = shot.y, age = 0, colour = shot.colour }
		of.kick = { age = 0, hard = LEAST_KICK[shot.kind] or 1, from_x = shot.x }
	end
end

-- Whether a place lies under the room's liquid: nothing smokes, burns on or drifts as a cloud there.
local function under(self: any, y: number): boolean
	local face = self:room():liquid_surface()
	return face ~= nil and y > face
end

-- What would smoke or glow in the air goes up as bubbles in the water.
local function bubbles(self: any, x: number, y: number, count: number)
	for _ = 1, count do
		self:throw("bolla", x + (self:random() - 0.5) * 8, y + (self:random() - 0.5) * 6, (self:random() - 0.5) * 0.3, -0.25 - self:random() * 0.3, { life = 24 + self:random_below(26) })
	end
end

-- A shot is over: acid bursts into a cloud, fire into embers, a laser into sparks, a ghost's flame into a cold breath, spittle into drops.
local function over(self: any, shot: any)
	local x, y = shot.x, shot.y
	if under(self, y) then
		if shot.kind ~= "stone" and shot.kind ~= "goo" and (on(self, "clouds") or on(self, "fires")) then
			bubbles(self, x, y, 5)
		end
		return
	end
	if shot.kind == "goo" then
		if on(self, "clouds") then
			for _ = 1, 3 do
				self:throw("goccia", x, y, (self:random() - 0.5) * 1.2, -0.2 - self:random() * 0.6, { colours = shades({ shot.colour[1] * 0.7, shot.colour[2] * 0.7, shot.colour[3] * 0.7 }), life = 12 + self:random_below(12) })
			end
		end
		return
	elseif shot.kind == "soul" then
		if on(self, "fires") then
			for _ = 1, 3 do
				puff(self, x + (self:random() - 0.5) * 6, y - 2, (self:random() - 0.5) * 0.25, -0.25 - self:random() * 0.3, 5 + self:random() * 4, 26 + self:random_below(18), { 0.30, 0.62, 1 })
			end
		end
		return
	end
	if (shot.kind == "acid" or shot.kind == "spore") and on(self, "clouds") then
		for _ = 1, 7 do
			local way = self:random() * math.pi * 2
			local fast = 0.2 + self:random() * 0.6
			puff(self, x, y - 2, math.cos(way) * fast, math.sin(way) * fast * 0.6 - 0.1, 9 + self:random() * 8, 46 + self:random_below(34), shot.colour)
		end
		for _ = 1, 5 do
			self:throw("goccia", x, y, (self:random() - 0.5) * 2, -0.4 - self:random() * 1.2, { colours = shades(shot.colour), life = 18 + self:random_below(18) })
		end
	elseif (shot.kind == "fire" or shot.kind == "bomb" or shot.kind == "laser") and on(self, "fires") then
		for _ = 1, if shot.kind == "laser" then 4 else 7 do
			local way = self:random() * math.pi * 2
			self:throw("favilla", x, y, math.cos(way) * (0.4 + self:random()), math.sin(way) * (0.4 + self:random()) - 0.2, { colours = shades(shot.colour), life = 10 + self:random_below(12) })
		end
	end
end

function Nemici.load_shot_in_depth(self: any, shot: any)
	if on(self, "weighs") then
		VIVI.shot(self, shot)
	end
	self:draw_base()
end

function Nemici.on_cue(self: any, cue: string, x: number, y: number)
	if cue == "viva_gelato" then
		local enemy = at_place(self, x, y)
		if enemy ~= nil then
			kept(self, enemy).cold = self:updates()
		end
		return
	end
	local id, file = string.match(cue, "^viva_colpo (%d+) (.+)$")
	if id ~= nil then
		self.shots = self.shots or {}
		local shot = self.shots[id]
		if shot == nil then
			local made = SHOTS[file]
			if made == nil then
				return
			end
			shot = { x = x, y = y, px = x, py = y, kind = made[1], colour = { made[2], made[3], made[4] }, age = 0, last = self:updates() }
			self.shots[id] = shot
			fired(self, shot)
		end
		shot.px, shot.py, shot.x, shot.y, shot.last = shot.x, shot.y, x, y, self:updates()
		return
	end
	if cue == "viva_colpito" or string.sub(cue, 1, 12) == "viva_ferito_" then
		local enemy = at_place(self, x, y)
		if enemy == nil then
			return
		end
		local of = kept(self, enemy)
		if cue == "viva_colpito" then
			of.felt = 0
		else
			of.wounds, of.told = tonumber(string.sub(cue, 13)) or 1, self:updates()
		end
	end
end

-- What comes off a wounded one: drops of itself, sparks, smoke.
local function bleeds(self: any, enemy: any, of: any)
	local body = enemy:body()
	if body == nil then
		return
	end
	-- One that is not to be seen gives itself away by nothing.
	local seen = false
	for _, picture in enemy:pictures() do
		seen = seen or picture:solidity() > 0.9
	end
	if not seen then
		return
	end
	local often = if of.wounds == 2 then 13 else 34
	of.next = (of.next or often) - 1
	if of.next > 0 then
		return
	end
	of.next = math.floor(often * (0.6 + self:random() * 0.8))
	local x, y = body.x + body.width * (0.2 + 0.6 * self:random()), body.y + body.height * (0.25 + 0.5 * self:random())
	local inside, boss = INSIDE[of.made[1]] or INSIDE.nulla, of.made[4]
	local how = inside[1]
	local wet = under(self, y)
	if how == "none" then
		return
	elseif how == "breath" then
		for _ = 1, of.wounds do
			puff(self, x, y, (self:random() - 0.5) * 0.3, -0.2 - self:random() * 0.25, 5 + self:random() * 5, 34 + self:random_below(24), inside[2])
		end
		return
	elseif how == "chips" then
		for _ = 1, 2 + of.wounds do
			self:throw("goccia", x, y, (self:random() - 0.5) * 1.4, -0.3 - self:random() * 0.8, { colours = shades({ inside[2][1] * 0.75, inside[2][2] * 0.75, inside[2][3] * 0.75 }), life = 30 + self:random_below(20), size = if self:random() < 0.3 then 2 else 1 })
		end
		return
	elseif how == "embers" then
		if wet then
			bubbles(self, x, y, 2)
			return
		end
		for _ = 1, 1 + of.wounds * 2 do
			self:throw("favilla", x, y, (self:random() - 0.5) * 0.8, -0.3 - self:random() * 0.5, { colours = shades(inside[2]), life = 14 + self:random_below(16) })
		end
		return
	elseif how == "drops" then
		for _ = 1, of.wounds + (if boss then 2 else 0) do
			self:throw("goccia", x, y, (self:random() - 0.5) * 0.9, -0.2 - self:random() * 0.7, { colours = shades({ inside[2][1] * 0.8, inside[2][2] * 0.8, inside[2][3] * 0.8 }), life = 26 + self:random_below(16), size = if boss and self:random() < 0.4 then 2 else 1 })
		end
	else
		for _ = 1, 2 + of.wounds * 2 do
			self:throw("scheggia", x, y, (self:random() - 0.5) * 2.4, -0.3 - self:random() * 1.4, { life = 10 + self:random_below(12) })
		end
		if how == "arcs" then
			of.arc = { x = x, y = y, age = 0 }
		end
	end
	-- Only what is burnt within smokes: a machine, or armour; and in the water it lets out bubbles.
	if wet and how ~= "drops" then
		bubbles(self, x, y, 2)
	elseif of.wounds == 2 and (how == "arcs" or how == "sparks") then
		self:throw("fumo", x, body.y + body.height * 0.2, (self:random() - 0.5) * 0.3, -0.3 - self:random() * 0.2)
	end
end

function Nemici.step(self: any)
	local now = self:updates()
	local around = self:room():enemies()
	self.enemies = around
	local still = {}
	local lives, view = on(self, "weighs"), self:room():view()
	if lives then
		VIVI.step(self)
	end
	for _, enemy in around do
		local of = if lives and not enemy:gone() then kept(self, enemy) elseif self.kept ~= nil then self.kept[enemy] else nil
		if of ~= nil then
			-- How far it went in this update, for what is laid over it to slide along with it.
			if not enemy:gone() then
				local ex, ey = enemy:position()
				of.went_x, of.went_y = ex - (of.at_x or ex), ey - (of.at_y or ey)
				of.at_x, of.at_y = ex, ey
				of.near = lives and ex > view.x - 70 and ex < view.x + view.width + 70 and ey > view.y - 60 and ey < view.y + view.height + 60
				if of.near then
					VIVI.moves(self, enemy, of, view)
				elseif of.trail ~= nil and #of.trail > 0 then
					of.trail = {}
				end
			end
			still[enemy] = of
			if of.lit ~= nil then
				of.lit.age += 1
				if of.lit.age > FLASH then
					of.lit = nil
				end
			end
			if of.kick ~= nil then
				of.kick.age += 1
				if of.kick.age > KICK then
					of.kick = nil
				end
			end
			if of.felt ~= nil then
				of.felt += 1
				if of.felt > FELT then
					of.felt = nil
				end
			end
			if of.arc ~= nil then
				of.arc.age += 1
				if of.arc.age > 6 then
					of.arc = nil
				end
			end
			if now - of.told > 14 then
				of.wounds = 0
			end
			of.opens += math.clamp((if of.wounds == 2 then 0.85 elseif of.wounds == 1 then 0.4 else 0) - of.opens, -0.05, 0.02)
			if of.wounds > 0 and on(self, "fails") then
				bleeds(self, enemy, of)
				if of.wounds == 2 then
					of.shake -= 1
					if of.shake < -36 and self:random() < 0.06 then
						of.shake = 7
					end
				end
			end
		end
	end
	self.kept = still
	-- Her visor's worth of shots: those not told of since the last update are over.
	local flying = {}
	for id, shot in self.shots or {} do
		if now - shot.last > 1 then
			over(self, shot)
		else
			flying[id] = shot
			shot.age += 1
			local dx, dy = shot.x - shot.px, shot.y - shot.py
			if under(self, shot.y) then
				if (shot.kind == "fire" or shot.kind == "laser" or shot.kind == "bomb") and on(self, "fires") and shot.age % 5 == 1 then
					bubbles(self, shot.x - dx, shot.y - dy, 1)
				end
			elseif shot.kind == "acid" and on(self, "clouds") then
				if shot.age % 4 == 1 then
					puff(self, shot.x - dx, shot.y - dy, dx * 0.12 + (self:random() - 0.5) * 0.2, dy * 0.12 - 0.05, 5 + self:random() * 4, 26 + self:random_below(16), shot.colour)
				end
				if shot.age % 9 == 3 then
					self:throw("goccia", shot.x, shot.y + 1, dx * 0.3, 0.1, { colours = shades(shot.colour), life = 16 + self:random_below(10) })
				end
			elseif shot.kind == "spore" and on(self, "clouds") then
				if shot.age % 11 == 1 then
					puff(self, shot.x, shot.y, (self:random() - 0.5) * 0.15, -0.03, 5 + self:random() * 3, 34 + self:random_below(20), shot.colour)
				end
			elseif shot.kind == "fire" and on(self, "fires") and shot.age % 4 == 1 then
				self:throw("favilla", shot.x - dx, shot.y - dy + (self:random() - 0.5) * 4, dx * 0.2 + (self:random() - 0.5) * 0.3, dy * 0.2 - 0.1, { colours = shades(shot.colour), life = 12 + self:random_below(12) })
			end
		end
	end
	self.shots = flying
	local puffs = {}
	for _, p in self.puffs or {} do
		p.age += 1
		if p.age < p.life then
			p.x += p.sx
			p.y += p.sy
			p.sx *= 0.95
			p.sy = p.sy * 0.95 - 0.004
			p.wide += 0.09
			table.insert(puffs, p)
		end
	end
	self.puffs = puffs
end

-- The rooms darkened by a picture that lies over all of them and under their water: nothing can be read there without losing it.
local DARKENED = { ["rooms/maridia/halfie_climb.room"] = true, ["rooms/maridia/east_cactus_alley.room"] = true, ["rooms/maridia/colosseum.room"] = true }

function Nemici.draw(self: any)
	local corpo, luce, nube, scarica = self:pen("corpo"), self:pen("luce"), self:pen("nube"), self:pen("scarica")
	local fronte = self:pen("fronte")
	corpo:set_shown(false)
	fronte:set_shown(false)
	local acqua = self:pen("acqua")
	acqua:set_shown(false)
	local wet = self:room():liquid_surface() ~= nil
	local reads = not (wet and DARKENED[self:room():name()])
	local calm, soft = self:shows("reduced_motion"), self:shows("soft_flashes")
	local view, lit, lives = self:room():view(), 0, on(self, "weighs")
	for enemy, of in self.kept or {} do
		-- Of one that is far nothing is asked.
		if (not lives or of.near) and not enemy:gone() then
			local body = enemy:body()
			if body ~= nil and (body.x + body.width < view.x - 60 or body.x > view.x + view.width + 60 or body.y + body.height < view.y - 60 or body.y > view.y + view.height + 60) then
				continue
			end
			local pictures = enemy:pictures()
			local x, y = 0, 0
			if body ~= nil then
				x, y = centre(body)
			end
			local goes, sinks, leans = 0, 0, 0
			if of.trail ~= nil then
				VIVI.trails(self, of)
				lit = VIVI.lights(self, of, pictures, x, y, lit)
				sinks, leans = VIVI.gives(of)
			end
			if of.kick ~= nil then
				local left = math.max(1 - math.max(of.kick.age - 2, 0) / (KICK - 2), 0)
				goes -= math.sign(of.kick.from_x - x) * math.floor(of.kick.hard * left + 0.5)
			end
			if of.felt ~= nil and on(self, "feels") then
				local her = self:room():player():body()
				goes += math.sign(x - (her.x + her.width / 2)) * (if of.felt < 3 then 2 else 1)
			end
			if of.shake > 0 and not calm then
				goes += if of.shake % 4 < 2 then 1 else -1
			end
			-- One made of many parts keeps them together: it is not moved.
			if #pictures > 3 then
				goes, sinks, leans = 0, 0, 0
			end
			local opens = if on(self, "fails") then of.opens else 0
			if reads and (goes ~= 0 or sinks ~= 0 or leans ~= 0 or opens > 0.03) then
				local c = (INSIDE[of.made[1]] or INSIDE.nulla)[3]
				local beats = if soft then 0.8 else 0.7 + 0.3 * math.sin(self:updates() * 0.14 + of.crooked)
				local largest = nil
				for _, picture in pictures do
					if largest == nil or picture:width() * picture:height() > largest:width() * largest:height() then
						largest = picture
					end
				end
				for _, picture in pictures do
					if picture:solidity() > 0.9 then
						local places, in_front, told_of = nil, false, false
						if opens > 0.03 then
							places, in_front, told_of = TEARS.on(enemy:definition(), picture)
							if not told_of and picture == largest and body ~= nil then
								places = {}
								local reach = math.clamp(math.min(body.width, body.height) * 0.22, 4.5, 14)
								for i, place in ON_BODY do
									if i < 4 or reach > 9 then
										table.insert(places, { math.floor(body.x + body.width * place[1]) - picture:x(), math.floor(body.y + body.height * place[2]) - picture:y(), reach })
									end
								end
							end
						end
						if places ~= nil or goes ~= 0 or sinks ~= 0 or leans ~= 0 then
							local pen = if in_front or IN_FRONT[enemy:definition()] then fronte else corpo
							pen:set_shown(true)
							if wet then
								acqua:set_shown(true)
								acqua:rect(picture:x(), picture:y(), 1, 1, 0, 0, 0, 1)
							end
							pen:carry("moved", goes, sinks, of.crooked, leans)
							pen:carry("scorre", of.went_x or 0, of.went_y or 0)
							pen:carry("wound", c[1] * (0.7 + 0.3 * beats), c[2] * (0.7 + 0.3 * beats), c[3] * (0.7 + 0.3 * beats), if places ~= nil then beats else 0)
							for i, place in places or {} do
								-- They open one after another.
								pen:carry("tear_" .. i, place[1], place[2], place[3], math.clamp(opens * 1.55 - 0.3 * (i - 1), 0, 1))
							end
							pen:picture_seen(picture)
							if places ~= nil and of.made[4] and not soft then
								scarica:light(picture:x() + places[1][1], picture:y() + places[1][2], places[1][3] * 2.2, 0.35 * opens * beats, c[1], c[2], c[3])
							end
						end
					end
				end
			end
			if of.lit ~= nil then
				local left = 1 - of.lit.age / FLASH
				for _, picture in pictures do
					luce:tint(of.lit.colour[1], of.lit.colour[2], of.lit.colour[3], (if soft then 0.3 else 0.9) * left * picture:solidity())
					luce:carry("lume", of.lit.x, of.lit.y, 64, 0.25)
					luce:carry("scorre", of.went_x or 0, of.went_y or 0)
					luce:picture_seen(picture)
				end
			end
			if of.arc ~= nil and body ~= nil then
				local ax, ay, seed = of.arc.x, of.arc.y, math.floor(of.arc.age / 2) * 7 + math.floor(of.arc.x)
				local across = if seed % 2 == 0 then -1 else 1
				for i = 1, 14 do
					seed = (seed * 73 + 41) % 1009
					if seed % 5 == 0 then
						across = -across
					end
					ax += if seed % 3 ~= 0 then across else 0
					ay += if seed % 4 ~= 1 then 1 else 0
					scarica:rect(math.floor(ax) - across, math.floor(ay), 1, 1, 0.25, 0.55, 1, 0.75)
					scarica:rect(math.floor(ax), math.floor(ay), 1, 1, 0.92, 1, 1, 1)
				end
				scarica:light(of.arc.x, of.arc.y, 40, 0.7 * (1 - of.arc.age / 7), 0.6, 0.85, 1)
			end
		end
	end
	if on(self, "fires") then
		for _, shot in self.shots or {} do
			if shot.kind ~= "stone" and shot.kind ~= "wave" and shot.kind ~= "goo" and shot.kind ~= "spore" then
				local strong = if shot.kind == "acid" then 0.22 else 0.8
				scarica:light(shot.x, shot.y, if shot.kind == "bomb" then 70 else 44, strong * (if shot.age < 4 then 1.4 else 1), shot.colour[1], shot.colour[2], shot.colour[3], { air = true })
			end
		end
	end
	for _, p in self.puffs or {} do
		local wide = math.floor(p.wide)
		local left = math.min(p.age / 5, 1) * math.min((p.life - p.age) / (p.life * 0.6), 1)
		local x, y = math.floor(p.x - wide / 2), math.floor(p.y - wide / 2)
		nube:carry("puff", wide, left, p.own)
		nube:carry("corner", x, y)
		nube:rect(x, y, wide, wide, p.colour[1], p.colour[2], p.colour[3], 1)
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
Nemici.on_cue = quiet(Nemici.on_cue)
Nemici.step = quiet(Nemici.step)
Nemici.draw = quiet(Nemici.draw)

return Nemici
