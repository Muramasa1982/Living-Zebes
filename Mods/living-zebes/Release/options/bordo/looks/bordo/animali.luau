--!strict
-- What may pass before the ship while she looks out: the creatures of Crateria, each where and when it would be about, and now and then
-- something stranger. Acid rain keeps to their holes all but those with a shell; the gentle ones come out when it is dry.
local Animali = {}

local DRY, WET = 1, 2

-- A picture of the game's, as dark as the distance makes it.
local function seen(pen: any, path: string, x: number, y: number, far: number, flash: number)
	local k = 1 - far * 0.55 + flash * 0.4
	pen:tint(k * (1 - far * 0.12), k, k * (1 + far * 0.18), 1)
	pen:carry("flash", 0)
	pen:picture(path, math.floor(x + 0.5), math.floor(y + 0.5))
	pen:tint(1, 1, 1, 1)
end

-- Where the ground is under a place across the glass.
local function ground(c: any, x: number): number
	local best, near = c.y1 - 20, math.huge
	for _, at in c.wet do
		local far = math.abs(at[1] - x)
		if far < near then
			best, near = at[2], far
		end
	end
	return best
end

-- Each: how often it is chosen beside the others, in what weather, for how long, and how it is drawn at an age, in updates; it gives where
-- it is, for her to look at.
type Event = { often: number, when: { number }, lasts: number, storm: boolean?, draw: (any, any, number) -> (number?, number?) }
local EVENTS: { Event } = {}
local function event(e: Event)
	table.insert(EVENTS, e)
end

-- Wavers, rolling as they go, in a loose flight.
event({ often = 10, when = { DRY }, lasts = 620, draw = function(pen, c, age)
	local w = "enemies/waver_gauntlet_entrance/waver_"
	local ROLL = { "level_facing_", "rolling_facing_|_tilted", "rolling_facing_|_edge_on", "rolling_facing_|_underside", "rolling_facing_|_edge_on", "rolling_facing_|_tilted" }
	local side = if c.seed % 2 == 0 then "right" else "left"
	local way = if side == "right" then 1 else -1
	local mx, my
	for i = 0, 2 + c.seed % 3 do
		local along = age * 1.15 - i * 34 - 40
		local x = if way == 1 then c.x0 + along else c.x1 - along
		local y = c.y0 + 34 + c.seed % 24 + i % 2 * 15 + math.sin(age * 0.045 + i * 0.9) * 13
		local turn = ROLL[(age // 9 + i * 2) % #ROLL + 1]
		local name = if string.find(turn, "|", 1, true) ~= nil then string.gsub(turn, "|", side) else turn .. side
		seen(pen, w .. name .. ".png", x - 20, y - 12, 0.55 + i * 0.08, c.flash)
		if i == 0 then
			mx, my = x, y
		end
	end
	return mx, my
end })

-- A cloud of Mellows over something on the ground.
event({ often = 9, when = { DRY, WET }, lasts = 560, draw = function(pen, c, age)
	local WINGS = { "raised", "level", "lowered", "level" }
	local mid = c.x0 + 60 + c.seed * 37 % (c.x1 - c.x0 - 120)
	local come = math.min(age / 90, 1) - math.max((age - 470) / 90, 0)
	local y = ground(c, mid) - 26 - (1 - come) * 90
	for i = 0, 6 do
		local t = age * (0.05 + i * 0.006) + i * 1.9
		seen(pen, "enemies/mellow/fly_wings_" .. WINGS[(age // 3 + i) % 4 + 1] .. ".png", mid + math.sin(t) * (16 + i * 3) - 8, y + math.sin(t * 1.7 + i) * 9 - 8, 0.45, c.flash)
	end
	return mid, y
end })

-- A Reo, great and near, that swoops past.
event({ often = 7, when = { DRY }, lasts = 260, draw = function(pen, c, age)
	local way = if c.seed % 2 == 0 then 1 else -1
	local along = age / 260
	local x = if way == 1 then c.x0 - 30 + (c.x1 - c.x0 + 60) * along else c.x1 + 30 - (c.x1 - c.x0 + 60) * along
	local y = c.y0 + 14 + math.sin(along * math.pi) * 62
	local legs = if along > 0.3 and along < 0.6 then "legs_spread" else "legs_tucked"
	seen(pen, "enemies/rio/rio_wings_" .. (if age // 4 % 2 == 0 then "up_" else "level_") .. legs .. ".png", x - 15, y - 16, 0.3, c.flash)
	return x, y
end })

-- A Ripper on its level way, in any weather: its armour minds no rain.
event({ often = 8, when = { DRY, WET }, lasts = 900, draw = function(pen, c, age)
	local x, y = c.x1 + 20 - age * 0.62, c.y0 + 48 + c.seed % 34
	local eye = if age % 90 < 6 then "glinting" elseif age % 90 < 40 then "lit" else "dark"
	seen(pen, "enemies/ripper/ripper_flying_left_eye_" .. eye .. ".png", x - 12, y - 8, 0.4, c.flash)
	return x, y
end })

-- Geemers that crawl along the ground before the ship.
event({ often = 12, when = { DRY, WET }, lasts = 1100, draw = function(pen, c, age)
	local way = if c.seed % 2 == 0 then 1 else -1
	local mx, my
	for i = 0, c.seed % 3 do
		local along = age * 0.42 - i * 38 - 10
		local x = if way == 1 then c.x0 + along else c.x1 - along
		if x > c.x0 - 20 and x < c.x1 + 20 then
			local y = ground(c, x)
			seen(pen, "enemies/zoomer/spiny_crawler_upside_up_spines_turned" .. (if way == 1 then age // 5 % 5 else 4 - age // 5 % 5) * 12 .. ".png", x - 16, y - 24, 0.12, c.flash)
			mx, my = mx or x, my or y
		end
	end
	return mx, my
end })

-- A Sciser at its own pace.
event({ often = 7, when = { DRY, WET }, lasts = 1200, draw = function(pen, c, age)
	local STEPS = { "tucked", "mid", "out", "mid" }
	local rests = age % 260 > 190
	local gone = (age // 260 * 190 + math.min(age % 260, 190)) * 0.5
	local x = c.x1 + 10 - gone
	local y = ground(c, x)
	seen(pen, "enemies/sciser_crateria_kihunter/sciser_upside_up_legs_" .. (if rests then "tucked" else STEPS[age // 7 % 4 + 1]) .. ".png", x - 16, y - 24, 0.12, c.flash)
	return x, y
end })

-- A Dachora: it runs in, stops, puts its head to the ground, looks at the ship, and runs on.
event({ often = 6, when = { DRY }, lasts = 640, draw = function(pen, c, age)
	local LEGS = { "far_leg_back", "far_leg_passing", "far_leg_reaching", "near_leg_back", "near_leg_passing", "near_leg_reaching" }
	local stop = 60 + c.seed * 53 % (c.x1 - c.x0 - 160)
	local arrives = stop / 2.6
	local x, picture
	if age < arrives then
		x, picture = age * 2.6, "running_right_" .. LEGS[age // 4 % 6 + 1]
	elseif age < arrives + 260 then
		local t = age - arrives
		x = stop
		picture = "standing_facing_right_" .. (if t < 30 then "head_up" elseif t < 50 then "head_lowered" elseif t < 130 then "head_to_ground" elseif t < 150 then "head_raising" elseif t % 70 < 8 then "eye_shut" else "neck_stretched")
	else
		x, picture = stop + (age - arrives - 260) * 2.9, "running_right_" .. LEGS[age // 4 % 6 + 1]
	end
	x += c.x0 - 30
	local y = ground(c, x)
	seen(pen, "objects/dachora/dachora_" .. picture .. ".png", x - 29, y - 57, 0.10, c.flash)
	return x, y - 30
end })

-- The three Etecoons, one after the other.
event({ often = 6, when = { DRY }, lasts = 520, draw = function(pen, c, age)
	local RUN = { "bunched", "pushing_off", "stretched", "pushing_off" }
	local HOP = { "crouch", "arms_raising", "arms_up", "arms_flung" }
	local mx, my
	for i = 0, 2 do
		local t = age - i * 26
		if t > 0 then
			local stops = t > 150 and t < 270
			local x = c.x0 - 14 + (if t < 150 then t elseif t < 270 then 150 else t - 120) * 1.5
			local y = ground(c, x)
			if stops then
				local beat = (t + i * 7) % 40
				seen(pen, "objects/etecoon/etecoon_hop_" .. HOP[beat // 10 + 1] .. "_facing_right.png", x - 16, y - 29 - math.sin(math.min(beat / 40, 1) * math.pi) * 13, 0.10, c.flash)
			else
				seen(pen, "objects/escape_etecoon/etecoon_running_right_" .. RUN[t // 4 % 4 + 1] .. ".png", x - 14, y - 26, 0.10, c.flash)
			end
			if i == 1 then
				mx, my = x, y - 14
			end
		end
	end
	return mx, my
end })

-- A Kihunter on its round over the rocks, that turns its head to the light of the ship and thinks better of it.
event({ often = 4, when = { DRY, WET }, lasts = 700, draw = function(pen, c, age)
	local turns = 250 + c.seed % 160
	local back = age > turns + 60
	local x = c.x1 + 30 - (if age < turns then age else turns) * 0.9 + (if back then (age - turns - 60) * 1.5 else 0)
	local y = c.y0 + 62 + math.sin(age * 0.05) * 6
	local side = if back then "right" else "left"
	local WINGS = { "raised", "mid", "level", "mid" }
	seen(pen, "enemies/ki_hunter_green/ki_hunter_wings_facing_" .. side .. "_" .. WINGS[age // 2 % 4 + 1] .. ".png", x - 32, y - 27, 0.42, c.flash)
	seen(pen, "enemies/ki_hunter_green/ki_hunter_hovering_facing_" .. side .. ".png", x - 32, y - 27, 0.42, c.flash)
	return x, y
end })

-- A ship of the pirates, high up: its lamps, its engine, and a long low sound no one hears through the hull.
event({ often = 5, when = { DRY, WET }, lasts = 900, draw = function(pen, c, age)
	local x, y = c.x0 - 40 + age * 0.55, c.y0 + 16 + c.seed % 12
	local ink = 0.07 + c.flash * 0.05
	for _, r in { { 0, 3, 34, 3 }, { 6, 1, 20, 2 }, { 12, -1, 8, 2 }, { 4, 6, 24, 2 }, { 30, 4, 7, 1 }, { -5, 4, 5, 1 } } do
		pen:rect(math.floor(x) + r[1], math.floor(y) + r[2], r[3], r[4], ink, ink * 0.9, ink * 1.3, 0.9)
	end
	if age % 64 < 8 then
		pen:rect(math.floor(x) + 36, math.floor(y) + 4, 1, 1, 1, 0.3, 0.25, 1)
	elseif age % 64 > 32 and age % 64 < 38 then
		pen:rect(math.floor(x) + 15, math.floor(y) - 2, 1, 1, 0.8, 0.95, 1, 0.9)
	end
	for i = 0, 4 do
		pen:rect(math.floor(x) - 6 - i, math.floor(y) + 4, 1, 1, 0.55, 0.35, 0.9, 0.5 * (1 - i / 5) * (0.7 + age % 3 * 0.15))
	end
	return x + 15, y
end })

-- Falling stars, where the sky is dry.
event({ often = 5, when = { DRY }, lasts = 420, draw = function(pen, c, age)
	local mx
	for i = 0, 5 do
		local t = age - i * 63 - c.seed % 20
		if t >= 0 and t < 26 then
			local x = c.x0 + 40 + (c.seed * 71 + i * 97) % (c.x1 - c.x0 - 80) - t * 3.4
			local y = c.y0 + 4 + i * 5 + t * 1.5
			for k = 0, 11 do
				pen:rect(math.floor(x + k * 1.7), math.floor(y - k * 0.75), if k == 0 then 2 else 1, 1, 0.95, 0.92, 0.8 + k * 0.01, (1 - k / 12) * (if t > 18 then (26 - t) / 8 else 1))
			end
			mx = x
		end
	end
	return mx, if mx ~= nil then c.y0 + 10 else nil
end })

-- In the wreck on the ridge a light goes from window to window, where no one has lived for ages.
event({ often = 3, when = { DRY, WET }, lasts = 460, draw = function(pen, c, age)
	local at = age // 46
	local lit = math.sin(age % 46 / 46 * math.pi)
	local x, y = c.x0 + 318 + at % 5 * 9 + (if at > 4 then 3 else 0), c.y0 + 82 + at % 3 * 4
	pen:rect(x - 1, y - 1, 4, 3, 0.35, 0.75, 1, lit * 0.25)
	pen:rect(x, y, 2, 1, 0.75, 0.95, 1, lit * 0.9)
	return x, y
end })

-- A Metroid, a long way off, alone.
event({ often = 1, when = { DRY, WET }, lasts = 800, draw = function(pen, c, age)
	local PULSE = { "dark", "glowing", "bright", "brightest", "bright", "glowing" }
	local x = c.x0 + 30 + age * 0.4 + math.sin(age * 0.02) * 14
	local y = c.y0 + 46 + math.sin(age * 0.033) * 12
	local fade = math.min(age / 80, 1) * math.min((800 - age) / 80, 1)
	pen:tint(0.55, 0.7, 0.65, fade * 0.9)
	pen:carry("flash", 0)
	pen:picture("enemies/metroid/metroid_nuclei_" .. PULSE[age // 9 % 6 + 1] .. ".png", math.floor(x) - 24, math.floor(y) - 16)
	local SHELL = { "rounded", "swollen", "rounded", "peaked" }
	pen:tint(0.6, 0.8, 0.7, fade * 0.72)
	pen:picture("enemies/metroid/shell/effect_actor_effect_actor_metroid_shell_" .. SHELL[age // 14 % 4 + 1] .. ".png", math.floor(x) - 24, math.floor(y) - 16)
	pen:tint(1, 1, 1, 1)
	return x, y
end })

-- In a storm, only as the sky lights up: great wings among the clouds, and a tail.
local WINGS = {
	{ "...#..............#...", "..###............###..", ".#####....##....#####.", "########.####.########", "..##.############.##..", ".......######.........", "........####..........", ".........###..........", "..........##..........", "...........##.........", ".............##.......", "...............#......" },
	{ "......................", "..........##..........", ".........####.........", "..##################..", "######################", "####..#########..#####", "##......#####......###", "#........###........##", "..........##.........#", "...........##.........", ".............##.......", "...............#......" },
}
event({ often = 3, when = { WET }, storm = true, lasts = 900, draw = function(pen, c, age)
	local x, y = c.x1 + 20 - age * 0.55, c.y0 + 14 + math.sin(age * 0.02) * 6
	if c.flash > 0.12 then
		for row, line in WINGS[age // 14 % 2 + 1] do
			local from = 1
			while true do
				local a, b = string.find(line, "#+", from)
				if a == nil then
					break
				end
				pen:rect(math.floor(x) + (a :: number) * 2, math.floor(y) + row * 2, ((b :: number) - (a :: number) + 1) * 2, 2, 0.10, 0.07, 0.12, 0.85)
				from = (b :: number) + 1
			end
		end
		return x + 22, y + 10
	end
	return nil, nil
end })

local function choose(look: any, kind: number, storm: boolean, last: number): number?
	local all = 0
	for i, e in EVENTS do
		if i ~= last and table.find(e.when, kind) ~= nil and (not e.storm or storm) then
			all += e.often
		end
	end
	local at = look:random() * all
	for i, e in EVENTS do
		if i ~= last and table.find(e.when, kind) ~= nil and (not e.storm or storm) then
			at -= e.often
			if at <= 0 then
				return i
			end
		end
	end
	return nil
end

-- Told each frame: draws what is passing, chooses the next once the last is gone a while, and gives where it is.
function Animali.draw(look: any, pen: any, c: any, now: number, wet: boolean, storm: boolean): (number?, number?)
	local on = look.passing
	if on == nil then
		on = { from = now + 50 + look:random_below(110), last = 0 }
		look.passing = on
	end
	if now < on.from then
		return nil, nil
	end
	if on.which == nil then
		on.which, on.seed = choose(look, if wet then WET else DRY, storm, on.last), look:random_below(997)
	end
	local e = if on.which ~= nil then EVENTS[on.which] else nil
	local age = now - on.from
	if e == nil or age >= e.lasts then
		on.last, on.which, on.from = on.which or 0, nil, now + 120 + look:random_below(420)
		return nil, nil
	end
	c.seed = on.seed
	return e.draw(pen, c, age)
end

return Animali
