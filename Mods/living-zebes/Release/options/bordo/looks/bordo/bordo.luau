--!strict
-- The inside of Samus's ship, seen from behind her seat: she works the keys, and on the glass before her stands the ship's navigation,
-- which holds all its computer knows. Whole pixels and the game's own letters.
local VOICES = require("looks/bordo/voci.luau")
local SAID = require("looks/bordo/inglese.luau").said
local THINGS = require("looks/bordo/raccolta.luau")
local Animali = require("looks/bordo/animali.luau")
local PLATES = require("looks/bordo/tavole.luau")
local Bordo = {}

-- The cabin comes up out of the dark, then the screen opens; as she leaves, the other way about.
local DARK, OPENS, SHUTS = 8, 118, 20
-- The land beyond the glass with the screen put away, and the art book.
local VIEW, BOOK = 99, 9
-- Untouched this long on its first page, the screen leaves the glass to the view.
local REST = 660
local TEXT, DIM, WARM, RED, LINE = { 0.72, 1, 0.86 }, { 0.30, 0.58, 0.48 }, { 1, 0.76, 0.28 }, { 1, 0.36, 0.30 }, { 0.16, 0.50, 0.40 }
local GREEN, BLUE = { 0.45, 1, 0.55 }, { 0.35, 0.85, 1 }
local GEAR = { "varia_suit", "gravity_suit", "morph_ball", "bombs", "spring_ball", "screw_attack", "hi_jump_boots", "space_jump", "speed_booster", "grapple_beam", "xray_scope", "charge_beam", "ice_beam", "wave_beam", "spazer", "plasma_beam" }
local BOSSES = { "BOMB TORIZO", "SPORE SPAWN", "KRAID", "CROCOMIRE", "PHANTOON", "BOTWOON", "DRAYGON", "GOLDEN TORIZO", "RIDLEY", "MOTHER BRAIN" }
-- The middle of the cabin's picture, and the size of each of Samus's.
local MIDDLE, HERS_W, HERS_H = 320, 120, 114
-- Where her fingertips come down for each key, from the middle.
local KEYS = { -58, -61, -65, -68, -72, -75, -79, -82 }
local METALS = { { { 0.45, 0.22, 0.08 }, { 0.80, 0.46, 0.20 }, { 1, 0.74, 0.44 } }, { { 0.28, 0.33, 0.40 }, { 0.60, 0.68, 0.76 }, { 0.92, 0.97, 1 } }, { { 0.50, 0.33, 0.02 }, { 0.95, 0.72, 0.12 }, { 1, 0.95, 0.60 } } }

local function parts(text: string, by: string): { string }
	return string.split(text, by)
end

-- The rain of the place, where it has any: the cabin's weather is the game's own.
function Bordo.load_particle_rain(self: any, rain: any)
	self.rain = rain
	self:draw_base()
end

function Bordo.on_cue(self: any, cue: string, _x: number, _y: number)
	local told = string.match(cue, "^bordo dati (.+)$")
	if told ~= nil then
		local all = parts(told, ";")
		local data = { figures = {}, arms = {}, gear = all[3], areas = {}, bosses = all[5], kinds = parts(all[6], ","), tanks = {}, saves = tonumber(all[8]), worn = tonumber(all[9]) or 0, goals = all[10] or "", plates = all[11] or "", m = {} }
		for _, n in parts(all[1], ",") do
			table.insert(data.figures, tonumber(n))
		end
		for _, two in parts(all[2], ",") do
			local a, b = string.match(two, "^(%d+)-(%d+)$")
			table.insert(data.arms, { tonumber(a), tonumber(b) })
		end
		for _, four in parts(all[4], ",") do
			local a, b, c, d = string.match(four, "^(%d+)-(%d+)-(%d+)-(%d+)$")
			table.insert(data.areas, { tonumber(a), tonumber(b), tonumber(c), tonumber(d) })
		end
		for _, two in parts(all[7], ",") do
			local a, b = string.match(two, "^(%d+)-(%d+)$")
			table.insert(data.tanks, { tonumber(a), tonumber(b) })
		end
		for _, one in parts(all[12] or "", ",") do
			local name, value = string.match(one, "^(%w+):(%d+)$")
			if name ~= nil then
				data.m[name] = tonumber(value)
			end
		end
		self.low, self.gaze_x, self.gaze_y, self.leafed = 0, 0, 0, nil
		self.passing, self.watched, self.wetness, self.bolts, self.dark_since = nil, nil, nil, self:random_below(9), 0
		self.data, self.since, self.seated, self.shut, self.turned = data, self:updates(), self:updates(), nil, self:updates()
		return
	end
	local page, row, sheet, pick = string.match(cue, "^bordo vedi (%d+) (%d+) (%d) (%d+)$")
	if page ~= nil then
		page, row, sheet, pick = tonumber(page), tonumber(row), tonumber(sheet), tonumber(pick)
		if page ~= self.page or row ~= self.row or sheet ~= self.sheet or pick ~= self.pick then
			self.turned = self:updates()
		end
		if self.page ~= nil and page ~= self.page then
			self.leafed, self.leaf_right = self:updates(), if self.page == BOOK and page == 1 then true elseif self.page == 1 and page == BOOK then false else page > self.page
		end
		self.page, self.row, self.sheet, self.pick, self.told = page, row, sheet, pick, self:updates()
	elseif cue == "bordo chiudi" then
		self.shut = self:updates()
	end
end

local function over(self: any, x: number, y: number, w: number, h: number, c: { number }, a: number?)
	self.sopra:rect(x, y, w, h, c[1], c[2], c[3], a or 1)
end

local function word(self: any, name: string): string
	self.said = self.said or {}
	local known = self.said[name]
	if known == nil then
		known = SAID(self, "bordo_" .. name)
		self.said[name] = known
	end
	return known
end

local function box(self: any, x: number, y: number, w: number, h: number, c: { number }, a: number?)
	self.tratto:rect(x, y, w, h, c[1], c[2], c[3], a or 1)
end


-- How much of the blank after a stop or a comma is given back: each sign of the font is as wide as any other, and the two together
-- would leave a hole in the line.
local TIGHT = 5

local function wide(text: string): number
	local _, stops = string.gsub(text, "[%.,] ", "")
	return 8 * (utf8.len(text) :: number) - TIGHT * stops
end

-- The font has neither per cent, stroke nor plus: they are drawn.
local function say(self: any, text: string, x: number, y: number, c: { number })
	local run, at, stop = "", x, false
	local function out()
		if run ~= "" then
			self.testo:tint(c[1], c[2], c[3], 1)
			self.testo:words(run, at, y, "messages/lettering/text_font.json")
			at += 8 * utf8.len(run) :: number
			run = ""
		end
	end
	for _, code in utf8.codes(text) do
		local char = utf8.char(code)
		if char == "%" then
			out()
			self.testo:rect(at, y, 2, 2, c[1], c[2], c[3], 1)
			self.testo:rect(at + 5, y + 5, 2, 2, c[1], c[2], c[3], 1)
			for i = 0, 6 do
				self.testo:rect(at + 6 - i, y + i, 1, 1, c[1], c[2], c[3], 1)
			end
			at += 8
		elseif char == "/" then
			out()
			for i = 0, 6 do
				self.testo:rect(at + 5 - i // 2 * 1, y + i, 1, 1, c[1], c[2], c[3], 1)
			end
			at += 8
		elseif char == ":" then
			out()
			self.testo:rect(at + 3, y + 1, 2, 2, c[1], c[2], c[3], 1)
			self.testo:rect(at + 3, y + 5, 2, 2, c[1], c[2], c[3], 1)
			at += 8
		elseif char == "+" then
			out()
			self.testo:rect(at + 1, y + 3, 5, 1, c[1], c[2], c[3], 1)
			self.testo:rect(at + 3, y + 1, 1, 5, c[1], c[2], c[3], 1)
			at += 8
		elseif char == " " and stop then
			out()
			at += 8 - TIGHT
		else
			run ..= char
		end
		stop = char == "." or char == ","
	end
	out()
end

local function cut(text: string, most: number): string
	local long = utf8.len(text) :: number
	return if long <= most then text else string.sub(text, 1, (utf8.offset(text, most + 1) :: number) - 1)
end

local function right(self: any, text: string, x: number, y: number, c: { number })
	say(self, text, x - wide(text), y, c)
end

local function arrow(self: any, x: number, y: number, way: string, c: { number })
	for i = 0, 3 do
		if way == "left" then
			box(self, x + i, y + 3 - i, 1, 1 + 2 * i, c)
		elseif way == "right" then
			box(self, x + 3 - i, y + 3 - i, 1, 1 + 2 * i, c)
		elseif way == "up" then
			box(self, x + 3 - i, y + 1 + i, 1 + 2 * i, 1, c)
		else
			box(self, x + 3 - i, y + 5 - i, 1 + 2 * i, 1, c)
		end
	end
end

local function bar(self: any, x: number, y: number, w: number, share: number, c: { number }, tall: number?)
	local h = tall or 5
	local cells = w // 4
	local full = math.floor(cells * math.clamp(share, 0, 1) * math.min(self.age / 16, 1) + 0.5)
	if share > 0 and full == 0 then
		full = 1
	end
	for i = 0, cells - 1 do
		local lit = i < full
		box(self, x + i * 4, y, 3, h, if lit then c else LINE, if lit then 1 else 0.35)
	end
end

local function title(self: any, text: string, x: number, y: number, w: number)
	say(self, text, x, y, WARM)
	local from = x + wide(text) + 4
	if from < x + w then
		box(self, from, y + 3, x + w - from, 1, LINE)
	end
end

local function count(n: number): string
	local text, out = tostring(math.floor(n)), ""
	while #text > 3 do
		out = "." .. string.sub(text, -3) .. out
		text = string.sub(text, 1, -4)
	end
	return text .. out
end

local function clock(updates: number): string
	local s = math.floor(updates / 60)
	return string.format("%02d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
end

local function lay(self: any, text: string, x: number, y: number, w: number, first: number, c: { number }): number
	local at = x + first
	for _, one in parts(text, " ") do
		local long = 8 * (utf8.len(one) :: number)
		if at > x and at + long > x + w then
			at, y = x, y + 9
		end
		say(self, one, at, y, c)
		at += long + (if string.find(one, "[%.,]$") ~= nil then 8 - TIGHT else 8)
	end
	return y + 9
end

-- Layers of pictures, each at its own time, through a window: `ox` and `oy` is the part of them at its corner. What is not alive is still.
-- A picture on the glass. What a pen carries goes to the next drawing alone, so each is given it anew: how much larger from which corner
-- (`self.lens`), and whether only its shape is known (`self.shape`).
local function paint(self: any, path: string, x: number, y: number, from_x: number, from_y: number, w: number, h: number)
	local pen, lens = self.figura, self.lens
	pen:carry("lens", if lens then lens[1] else 0, if lens then lens[2] else 0, if lens then lens[3] else 0)
	pen:carry("shown", 1, if self.shape then 1 else 0)
	pen:picture_part(path, x, y, from_x, from_y, w, h)
end

local function moving(self: any, layers: any, alive: boolean, x: number, y: number, w: number, h: number, ox: number, oy: number)
	for _, layer in layers do
		local all = 0
		for _, f in layer do
			all += f[8]
		end
		local at = if alive then self:updates() % all else 0
		for _, f in layer do
			if at < f[8] and (alive or f[1] ~= "") then
				if f[1] ~= "" then
					local cx, cy = math.max(ox - f[6], 0), math.max(oy - f[7], 0)
					local tx, ty = f[6] - ox + cx, f[7] - oy + cy
					local tw, th = math.min(f[4] - cx, w - tx), math.min(f[5] - cy, h - ty)
					if tw > 0 and th > 0 then
						paint(self, f[1], x + tx, y + ty, f[2] + cx, f[3] + cy, tw, th)
					end
				end
				break
			end
			at -= f[8]
		end
	end
end

-- A creature in the glass it is kept in: drawn up row by row, afloat a little, with the bubbles that rise past it.
local function picture(self: any, v: any, met: boolean, x: number, y: number, w: number, h: number)
	local now = self:updates()
	local kept = h >= 90 and w >= 150
	local top, foot = 2, h - 2
	self.figura:carry("shown", 1, 0)
	if kept then
		self.figura:picture_part("looks/bordo/teca.png", x, y, 0, 0, math.min(w, 171), h)
		top, foot = 13, 80
	else
		box(self, x, y, w, h, { 0.01, 0.06, 0.06 }, 0.9)
		for _, edge in { { x, y, w, 1 }, { x, y + h - 1, w, 1 }, { x, y, 1, h }, { x + w - 1, y, 1, h } } do
			box(self, edge[1], edge[2], edge[3], edge[4], LINE)
		end
	end
	local room = foot - top
	local pw, ph = math.min(v[11], if kept then 104 else w - 4), math.min(v[12], room)
	local built = math.clamp(self.age / 14, 0, 1)
	local afloat = if ph < room - 6 and built >= 1 then math.floor(math.sin(now * 0.035) * 2 + 0.5) else 0
	local px, py = x + (w - pw) // 2, y + top + (room - ph) // 2 + afloat
	self.shape = not met
	-- As it waits in the game. One not met yet is a shape, and holds still.
	moving(self, v[17], met, px, py, pw, math.max(math.floor(ph * built), 1), (v[11] - pw) // 2, 0)
	self.shape = false
	local wide = if kept then 96 else w - 10
	if built < 1 then
		over(self, x + (w - wide) // 2, py + math.floor(ph * built), wide, 1, TEXT, 0.7)
	end
	for k = 0, 8 do
		local rise = (now * (0.35 + k % 3 * 0.12) + k * 41) % room
		local bx = x + (w - wide) // 2 + (k * 47 + 9) % wide + math.floor(math.sin(rise * 0.2 + k) * 1.5)
		over(self, bx, y + foot - 1 - math.floor(rise), if k % 4 == 0 then 2 else 1, if k % 4 == 0 then 2 else 1, { 0.45, 0.85, 1 }, 0.55 * (1 - rise / room))
	end
	if kept then
		self.sopra:tint(1, 1, 1, 1)
		self.sopra:picture_part("looks/bordo/vetro.png", x, y, 0, 0, math.min(w, 171), h)
	end
end

local function arms(self: any, of: { number }): string
	local list = {}
	for _, k in of do
		table.insert(list, word(self, "f" .. k))
	end
	local more = if #list > 4 then " +" .. (#list - 4) else ""
	return if #list > 0 then table.concat(list, ", ", 1, math.min(#list, 4)) .. more else "-"
end

-- The game shows her energy, the map and her arms over the cabin too: each has its own instrument to be read in, let into the console.
local function sockets(self: any, vx: number, vy: number, vw: number, vh: number)
	local far = vx + vw - 1
	for _, one in { { vx + 4, vy + 5, 52, 29 }, { far - 53, vy + 4, 50, 31 }, { far - 32, vy + vh - 42, 28, 38 } } do
		local x, y, w, h = one[1], one[2], one[3], one[4]
		over(self, x, y, w, h, { 0.20, 0.26, 0.32 }, 1)
		over(self, x, y, w, 1, { 0.42, 0.52, 0.58 }, 1)
		over(self, x + 1, y + 1, w - 2, h - 2, { 0.04, 0.06, 0.09 }, 1)
		over(self, x + 2, y + 2, w - 4, h - 4, { 0.01, 0.05, 0.05 }, 1)
		for i = 0, (h - 6) // 3 do
			over(self, x + 2, y + 2 + i * 3, w - 4, 1, { 0.05, 0.16, 0.14 }, 0.35)
		end
		for _, c in { { x + 1, y + 1 }, { x + w - 2, y + 1 }, { x + 1, y + h - 2 }, { x + w - 2, y + h - 2 } } do
			over(self, c[1], c[2], 1, 1, { 0.50, 0.60, 0.64 }, 1)
		end
	end
end

-- The navigation: the planet she stands on, turned under its grid, and the ways into the rest.
local function course(self: any, x: number, y: number, w: number, h: number)
	local now, data = self:updates(), self.data
	local wide = w >= 300
	local px, py = x + (if wide then 26 else 2), y + (h - 104) // 2
	local mx, my = px + 50, py + 52
	-- Stars, each at its own beat.
	for i = 0, 25 do
		local sx, sy = x + (i * 61) % (if wide then 156 else 110), y + (i * 37) % h
		local beat = (now + i * 31) % 160
		if (sx - mx) ^ 2 + (sy - my) ^ 2 > 54 * 54 then
			box(self, sx, sy, 1, 1, TEXT, if beat < 12 then 1 else 0.35)
		end
	end
	self.figura:carry("shown", 1, 0)
	self.figura:picture_part("cinematics/ceres_destruction/zebes_planet.png", px, py, 0, 0, 99, math.max(math.floor(104 * math.min(self.age / 20, 1)), 1))
	-- The grid that turns with it: meridians, and a ring that sweeps from pole to pole.
	for m = 0, 5 do
		local turn = (m / 6 + now * 0.0011) % 1
		local across = math.cos(turn * math.pi)
		for d = -48, 48, 3 do
			over(self, math.floor(mx + across * math.sqrt(math.max(50 * 50 - d * d, 0))), my + d, 1, 1, BLUE, 0.42 * (1 - math.abs(across) * 0.6))
		end
	end
	local sweep = now % 180 - 50
	if math.abs(sweep) < 50 then
		local half = math.floor(math.sqrt(50 * 50 - sweep * sweep))
		over(self, mx - half, my + sweep, half * 2, 1, GREEN, 0.55)
	end
	-- Where the ship stands.
	local at_x, at_y, near = mx - 12, my - 30, now % 60
	if near < 40 then
		local r = 3 + near // 8
		for _, c in { { -r, -r, 3, 1 }, { -r, -r, 1, 3 }, { r - 2, -r, 3, 1 }, { r, -r, 1, 3 }, { -r, r, 3, 1 }, { -r, r - 2, 1, 3 }, { r - 2, r, 3, 1 }, { r, r - 2, 1, 3 } } do
			over(self, at_x + c[1], at_y + c[2], c[3], c[4], WARM)
		end
	end
	over(self, at_x - 1, at_y - 1, 3, 3, WARM)
	if wide then
		say(self, word(self, "gravita"), x + 2, y + 1, DIM)
		say(self, word(self, "clima" .. (self.climate or 4)), x + 2, y + h - 9, if self.climate == 1 or self.climate == 3 then WARM else DIM)
	end
	local rx = x + (if wide then 199 else 112)
	local rw = x + w - rx
	local items, of = 0, 0
	for _, a in data.areas do
		items += a[1]
		of += a[2]
	end
	for i, two in { { "pianeta", "ZEBES" }, { "zona", "CRATERIA" }, { "stato", word(self, "atterrata") }, { "tempo", clock(data.figures[14]) }, { "oggetti", string.format("%d%%", math.floor(100 * items / of + 0.0001)) } } do
		say(self, word(self, two[1]), rx, y + 2 + (i - 1) * 11, WARM)
		right(self, two[2], rx + rw, y + 2 + (i - 1) * 11, TEXT)
	end
	box(self, rx, y + 57, rw, 1, LINE)
	for i = 1, 8 do
		local ey, on = y + 59 + (i - 1) * 10, i == self.pick
		box(self, rx, ey, rw, 9, if on then { 0.12, 0.50, 0.39 } else { 0.04, 0.16, 0.13 }, if on then 0.95 else 0.8)
		box(self, rx, ey, 2, 9, if on then WARM else LINE)
		say(self, word(self, "p" .. i), rx + 10, ey + 1, if on then { 1, 1, 1 } else DIM)
		if on and now % 40 < 28 then
			arrow(self, rx + rw - 10, ey + 1, "right", WARM)
		end
	end
end

-- The armour bay: she stands on the ring, and the arms put the suit she wears together from her feet up.
local FEET, HEAD = 128, 10
local function bay(self: any, x: number, y: number)
	local now = self:updates()
	self.figura:carry("shown", 1, 0)
	self.figura:picture("looks/bordo/sala.png", x, y)
	local suit = self.data.worn
	local hx, hy = x + 36, y - 9
	-- How high the light has come; once she is whole it passes over her now and then.
	local at = FEET - (self.age - 16) * 1.35
	local corpo = self:pen("corpo")
	corpo:carry("worn", suit, math.max(math.floor(at), -20))
	corpo:picture("pause/pause_equipment_samus.png", hx, hy)
	local level = if at > HEAD then at else (now * 0.9) % 420 + HEAD
	local working = at > HEAD and self.age > 16
	if working or level < FEET then
		local ly = math.floor(hy + level)
		over(self, x + 26, ly, 84, 1, { 0.55, 1, 0.94 }, if working then 0.8 else 0.28)
		-- The beams from the tips of the arms.
		for i, tip in { { 13, 48 }, { 122, 48 }, { 23, 28 }, { 112, 28 } } do
			local tx, ty = x + tip[1], y + tip[2]
			local side = if i % 2 == 1 then 1 else -1
			local ex = x + 68 - side * (18 - (now * 3 + i * 9) % 36 + 0)
			if working or i < 3 then
				for k = 0, 24 do
					local s = k / 24
					if working or k % 3 == now // 2 % 3 then
						over(self, math.floor(tx + (ex - tx) * s), math.floor(ty + (ly - ty) * s), if working then 2 else 1, 1, { 0.35, 0.95, 0.88 }, if working then 0.75 else 0.35)
					end
				end
				over(self, tx - 1, ty - 1, 3, 3, { 0.9, 1, 1 }, if working then 1 else 0.5)
			end
		end
		-- What flies off where it is joined.
		if working then
			for k = 0, 9 do
				local seed = (now + k * 7) % 14
				over(self, x + 40 + (k * 29 + now // 14 * 13) % 56, ly + math.floor(seed * seed * 0.12) - 1, 1, 1, if k % 3 == 0 then { 1, 1, 1 } else { 0.35, 1, 0.9 }, 1 - seed / 14)
			end
		end
	end
	-- Motes rise from the ring.
	for k = 0, 7 do
		local rise = (now * 0.4 + k * 17) % 60
		over(self, x + 68 + math.floor(math.cos(k * 0.785 + now * 0.004) * 33), y + 116 + math.floor(math.sin(k * 0.785 + now * 0.004) * 7 - rise), 1, 1, { 0.35, 0.95, 0.88 }, 0.7 * (1 - rise / 60))
	end
	return suit
end

local function gear(self: any, from: number, to: number, x: number, y: number, w: number, pitch: number)
	for i = from, to do
		local ty = y + (i - from) * pitch
		local has = string.sub(self.data.gear, i, i) == "1"
		box(self, x, ty + 1, 5, 5, if has then { 0.35, 1, 0.55 } else LINE, if has then 1 else 0.6)
		say(self, if has then cut(word(self, GEAR[i]), (w - 9) // 8) else "-----", x + 9, ty, if has then TEXT else DIM)
	end
end

local function systems(self: any, x: number, y: number, w: number, h: number)
	local wide = w >= 300
	local bx, bw, pitch = x, w, 17
	if wide then
		local suit = bay(self, x + 92, y)
		local ty = lay(self, word(self, if suit == 2 then "g2" elseif suit == 1 then "g1" else "tuta0"), x, y, 90, 0, WARM)
		box(self, x, ty, 86, 1, LINE)
		gear(self, 1, 8, x, ty + 7, 90, 14)
		bx, bw, pitch = x + 234, w - 234, 13
	end
	local names, colours = { "energia", "riserva", "missili", "super", "potenti" }, { { 0.95, 0.38, 0.62 }, { 0.95, 0.62, 0.30 }, TEXT, { 0.45, 0.95, 0.45 }, { 0.98, 0.80, 0.30 } }
	for i, arm in self.data.arms do
		local ay = y + (i - 1) * pitch
		say(self, word(self, names[i]), bx, ay, TEXT)
		right(self, if wide then tostring(arm[1]) else arm[1] .. "/" .. arm[2], bx + bw, ay, TEXT)
		bar(self, bx, ay + 8, bw, if arm[2] > 0 then arm[1] / arm[2] else 0, colours[i], 3)
	end
	if wide then
		gear(self, 9, 16, bx, y + 69, bw, 9)
	else
		gear(self, 1, 8, x, y + 92, w // 2, 9)
		gear(self, 9, 16, x + w // 2, y + 92, w // 2, 9)
	end
end

local function fights(self: any, x: number, y: number, w: number, h: number)
	local f = self.data.figures
	local wide = w >= 300
	local lw = if wide then 214 else w
	title(self, word(self, "colpi"), x, y, lw)
	local colours = { { 0.95, 0.85, 0.35 }, { 0.45, 0.80, 1 }, { 0.72, 0.45, 1 }, { 0.55, 1, 0.35 }, { 0.35, 1, 0.55 }, { 1, 0.62, 0.25 }, { 0.65, 0.75, 1 }, { 0.95, 0.40, 0.40 }, { 0.40, 0.95, 0.45 }, { 1, 0.75, 0.30 } }
	local most, all = 1, 0
	for i = 1, 10 do
		most = math.max(most, f[i])
		all += f[i]
	end
	local pitch = if wide then 12 else 10
	for i = 1, 10 do
		local ry = y + 13 + (i - 1) * pitch
		say(self, word(self, "a" .. i), x, ry, TEXT)
		-- By its root, so that what is seldom fired is still seen beside what is fired without end.
		bar(self, x + 84, ry + 1, lw - 84 - 54, math.sqrt(f[i] / most), colours[i], 5)
		right(self, count(f[i]), x + lw, ry, if f[i] > 0 then TEXT else DIM)
	end
	local six = { { "totale", count(all) }, { "usate", count(f[11]) }, { "uccisi", count(f[12]) }, { "danni", count(f[13]) }, { "tempo", clock(f[14]) }, { "strada", count(f[15] / 25) } }
	if wide then
		local sx, sw = x + lw + 14, w - lw - 14
		box(self, sx - 7, y, 1, h, LINE)
		for i, two in six do
			local sy = y + (i - 1) * 23
			say(self, word(self, two[1]), sx, sy, WARM)
			right(self, two[2], sx + sw, sy + 10, TEXT)
		end
	else
		for i, two in six do
			local left = (i - 1) % 2 == 0
			local sy = y + 118 + (i - 1) // 2 * 11
			say(self, word(self, two[1]), if left then x else x + w // 2 + 4, sy, WARM)
			right(self, two[2], if left then x + w // 2 - 4 else x + w, sy, TEXT)
		end
	end
end

local function ways(self: any, x: number, y: number, w: number, h: number)
	local data = self.data
	local items, of, rooms, there = 0, 0, 0, 0
	for _, a in data.areas do
		items += a[1]
		of += a[2]
		rooms += a[3]
		there += a[4]
	end
	local half = w // 2
	for side = 0, 1 do
		local sx, sw = x + side * (half + 4), half - 4
		local got, all = if side == 0 then items else rooms, if side == 0 then of else there
		say(self, word(self, if side == 0 then "oggetti" else "stanze"), sx, y, WARM)
		right(self, string.format("%d%%", math.floor(100 * got / all + 0.0001)), sx + sw, y, TEXT)
		bar(self, sx, y + 9, sw, got / all, if side == 0 then WARM else BLUE, 7)
	end
	local wide = w >= 300
	local lw, ty = if wide then 222 else w, y + 21
	title(self, word(self, "zona"), x, ty, lw)
	for i, a in data.areas do
		local ay = ty + 11 + (i - 1) * 16
		local touched = a[1] > 0 or a[3] > 0
		say(self, word(self, "area" .. i), x, ay, if touched then TEXT else DIM)
		right(self, if a[2] > 0 then a[1] .. "/" .. a[2] else "-", x + lw - 64, ay, if a[1] == a[2] and a[2] > 0 then GREEN else TEXT)
		right(self, a[3] .. "/" .. a[4], x + lw, ay, if a[3] == a[4] then GREEN else TEXT)
		bar(self, x, ay + 9, lw - 64, a[1] / math.max(a[2], 1), WARM, 3)
		bar(self, x + lw - 56, ay + 9, 56, a[3] / a[4], BLUE, 3)
	end
	if not wide then
		return
	end
	local bx = x + lw + 14
	title(self, word(self, "boss"), bx, ty, w - lw - 14)
	for i, name in BOSSES do
		local ry = ty + 11 + (i - 1) * 11
		local down = string.sub(data.bosses, i, i) == "1"
		box(self, bx, ry + 1, 5, 5, if down then { 0.35, 1, 0.55 } else RED, if down then 1 else 0.55)
		say(self, if down then name else string.rep("-", #name), bx + 9, ry, if down then TEXT else DIM)
	end
end

-- All that is known of one enemy: where it lives, how it carries itself, what hurts it and what does not, and how it is best fought.
local function sheet(self: any, x: number, y: number, w: number, h: number)
	local v, kills = VOICES[self.row], self.data.kinds[self.row]
	local met = kills ~= ""
	title(self, if met then v[1] else "--------", x, y, w - 52)
	right(self, self.row .. "/" .. #VOICES, x + w, y, DIM)
	local wide = w >= 300
	local fw = if wide then 104 else 70
	picture(self, v, met, x, y + 11, fw, 48)
	local sx, sy = x + fw + 8, y + 12
	local sw = x + w - sx
	if not met then
		say(self, word(self, "ignoto"), sx, sy, DIM)
		return
	end
	local four = { { "tipo", word(self, "n" .. v[2]) }, { "energia", count(v[3]) }, { "contatto", count(v[4]) }, { "uccisi", count(tonumber(kills) :: number) } }
	for i, two in four do
		if wide then
			local left = i % 2 == 1
			local ax = if left then sx else sx + sw // 2 + 6
			say(self, word(self, two[1]), ax, sy + (i - 1) // 2 * 11, WARM)
			right(self, two[2], ax + sw // 2 - 6, sy + (i - 1) // 2 * 11, TEXT)
		else
			say(self, word(self, two[1]), sx, sy + (i - 1) * 9, WARM)
			right(self, two[2], sx + sw, sy + (i - 1) * 9, TEXT)
		end
	end
	local places = {}
	for _, a in v[5] do
		table.insert(places, word(self, "area" .. a))
	end
	if wide then
		say(self, word(self, "zona"), sx, sy + 24, WARM)
		lay(self, table.concat(places, ", "), sx, sy + 24, sw, 8 * (utf8.len(word(self, "zona")) :: number) + 8, TEXT)
	end
	local ty = y + 63
	for _, two in { { "debole", arms(self, v[6]), GREEN }, { "forte", arms(self, v[7]), RED }, { "condotta", word(self, "c" .. v[13]), TEXT }, { "tattica", word(self, "t" .. v[14]), { 1, 1, 1 } } } do
		say(self, word(self, two[1] :: string), x, ty, WARM)
		ty = lay(self, two[2] :: string, x, ty, w, 8 * (utf8.len(word(self, two[1] :: string)) :: number) + 8, two[3] :: { number }) + 2
	end
end

-- What a creature can leave: its picture in the game, and where in it, wide, high.
local LEFT: { { any } } = {
	{ "pickups/small_energy_timeline/projectile_enemy_pickup_energy_small_ringed.png", 1, 1, 6, 6 },
	{ "pickups/big_energy_timeline/projectile_enemy_pickup_energy_big_bright.png", 1, 1, 14, 14 },
	{ "samus/shots/shared/pictures/missile_right.png", 23, 21, 15, 6 },
	{ "samus/shots/shared/pictures/super_missile_right.png", 21, 21, 15, 6 },
	{ "samus/shots/shared/pictures/power_bomb_bright.png", 0, 0, 8, 8 },
}

-- Where it comes from: the creature in its glass, and what is told of it.
local function story(self: any, x: number, y: number, w: number, h: number)
	local v = VOICES[self.row]
	title(self, v[1], x, y, w)
	local wide = w >= 300
	local px = if wide then 171 else w
	picture(self, v, true, x, y + 13, px, if wide then 100 else 58)
	local tx, ty = if wide then x + 180 else x, if wide then y + 13 else y + 76
	title(self, word(self, "origine"), tx, ty, x + w - tx)
	ty = lay(self, word(self, "o" .. v[16]), tx, ty + 13, x + w - tx, 0, TEXT)
	-- What few know of it, once it has been beaten enough.
	local secret = v[19]
	if wide and secret[1] > 0 and (tonumber(self.data.kinds[self.row]) or 0) >= secret[2] then
		title(self, word(self, "segreto"), tx, ty + 6, x + w - tx)
		lay(self, word(self, "s" .. secret[1]), tx, ty + 18, x + w - tx, 0, WARM)
	end
	-- What it leaves behind, out of a hundred.
	local leaves = v[18]
	if wide and #leaves > 0 then
		say(self, word(self, "lascia") .. " %", x, y + 116, WARM)
		local many = 0
		for _, n in leaves do
			many += if n > 0 then 1 else 0
		end
		local at, pitch = x, math.min(px // many, 48)
		for i, n in leaves do
			if n > 0 then
				local p = LEFT[i]
				self.figura:carry("shown", 1, 0)
				self.figura:picture_part(p[1], at + (16 - p[4]) // 2, y + 132 - p[5] // 2, p[2], p[3], p[4], p[5])
				say(self, tostring(n), at + 18, y + 128, TEXT)
				at += pitch
			end
		end
	end
end

local function beasts(self: any, x: number, y: number, w: number, h: number)
	if self.sheet == 2 and self.data.kinds[self.row] ~= "" then
		story(self, x, y, w, h)
		return
	elseif self.sheet >= 1 then
		sheet(self, x, y, w, h)
		return
	end
	local kinds = self.data.kinds
	local known = 0
	for i = 1, #VOICES do
		if kinds[i] ~= "" then
			known += 1
		end
	end
	local lw = if w >= 300 then 180 else 100
	title(self, word(self, "schede") .. " " .. known .. "/" .. #VOICES, x, y, lw)
	local shown = (h - 12) // 10
	local first = math.clamp(self.row - shown // 2, 1, math.max(#VOICES - shown + 1, 1))
	for i = first, math.min(first + shown - 1, #VOICES) do
		local ry = y + 13 + (i - first) * 10
		local met = kinds[i] ~= ""
		if i == self.row then
			box(self, x - 2, ry - 1, lw, 10, LINE, 0.75)
		end
		say(self, cut(if met then VOICES[i][1] else "--------", (lw - 8) // 8), x, ry, if i == self.row then { 1, 1, 1 } elseif met then TEXT else DIM)
	end
	-- How far down the list this is.
	box(self, x + lw, y + 12, 2, shown * 10, LINE, 0.4)
	box(self, x + lw, y + 12 + math.floor((shown * 10 - 12) * (self.row - 1) / (#VOICES - 1)), 2, 12, TEXT)
	local v, kills = VOICES[self.row], kinds[self.row]
	local met = kills ~= ""
	local rx, rw = x + lw + 10, w - lw - 10
	picture(self, v, met, rx, y, rw, 92)
	-- Clear of her head, which stands before the foot of the screen.
	local ty = y + 95
	if not met then
		say(self, word(self, "ignoto"), rx, ty, DIM)
		return
	end
	for _, two in { { "tipo", word(self, "n" .. v[2]) }, { "energia", count(v[3]) }, { "contatto", count(v[4]) }, { "uccisi", count(tonumber(kills) :: number) } } do
		say(self, word(self, two[1]), rx + 16, ty, WARM)
		right(self, two[2], rx + rw, ty, TEXT)
		ty += 9
	end
end

-- How far she has come in each thing that a medal is given for.
local function measures(self: any): { [string]: number }
	return setmetatable({}, { __index = function(_: any, name: string): number
		return self.data.m[name] or 0
	end }) :: any
end

-- A cell of a grid of things, and its picture in it, or its shape alone.
local function cell(self: any, x: number, y: number, path: string, has: boolean, on: boolean)
	box(self, x, y, 26, 22, if on then { 0.12, 0.50, 0.39 } else { 0.02, 0.09, 0.08 }, 0.9)
	for _, e in { { x, y, 26, 1 }, { x, y + 21, 26, 1 }, { x, y, 1, 22 }, { x + 25, y, 1, 22 } } do
		box(self, e[1], e[2], e[3], e[4], if on then WARM elseif has then GREEN else LINE, if on or has then 1 else 0.6)
	end
	self.figura:carry("shown", 1, if has then 0 else 1)
	self.figura:picture(path, x + 5, y + 3)
end

local function trove(self: any, x: number, y: number, w: number, h: number)
	local d = self.data
	local columns = if w >= 300 then 7 else 6
	local pitch = if w >= 300 then 28 else 27
	local found, of = 0, 0
	local function owned(i: number): (number, number)
		if i <= #GEAR then
			return if string.sub(d.gear, i, i) == "1" then 1 else 0, 1
		end
		local t = d.tanks[i - #GEAR]
		return t[1], t[2]
	end
	for i, path in THINGS.things do
		local n, all = owned(i)
		found += n
		of += all
		cell(self, x + (i - 1) % columns * pitch, y + 13 + (i - 1) // columns * 24, path, n > 0, i == self.pick)
	end
	title(self, word(self, "trovati") .. " " .. found .. "/" .. of, x, y, w)
	local n, all = owned(self.pick)
	local rx, ry = if w >= 300 then x + 206 else x, if w >= 300 then y + 14 else y + 114
	local rw = x + w - rx
	if w >= 300 then
		box(self, rx - 7, y + 12, 1, 72, LINE)
	end
	ry = lay(self, word(self, "g" .. self.pick), rx, ry, rw, 0, if n > 0 then { 1, 1, 1 } else DIM) + 3
	if all > 1 then
		say(self, n .. "/" .. all, rx, ry, if n == all then GREEN else TEXT)
		bar(self, rx + 48, ry + 1, rw - 48, n / all, WARM, 5)
		ry += 12
	else
		box(self, rx, ry + 1, 5, 5, if n > 0 then GREEN else RED)
		ry += 11
	end
	local ty = if w >= 300 then y + 92 else ry
	lay(self, if n > 0 then word(self, "h" .. self.pick) else word(self, "ignoto"), x, ty, w - (if w >= 300 then 0 else 0), 0, if n > 0 then TEXT else DIM)
end

local function medal(self: any, x: number, y: number, metal: number, path: string, won: boolean, on: boolean)
	local m = if won then METALS[metal] else { { 0.03, 0.09, 0.08 }, { 0.06, 0.17, 0.15 }, { 0.10, 0.25, 0.21 } }
	-- A disc, row by row: rim, face, and a light on its upper left.
	for row = 0, 21 do
		local d = row - 10.5
		local half = math.floor(math.sqrt(math.max(121 - d * d, 0)) + 0.5)
		local face = math.floor(math.sqrt(math.max(76 - d * d, 0)) + 0.5)
		box(self, x + 11 - half, y + row, half * 2, 1, if row < 8 then m[3] else m[2])
		if face > 0 then
			box(self, x + 11 - face, y + row, face * 2, 1, m[1])
		end
	end
	if on then
		for _, e in { { x - 2, y - 2, 7, 1 }, { x - 2, y - 2, 1, 7 }, { x + 17, y - 2, 7, 1 }, { x + 23, y - 2, 1, 7 }, { x - 2, y + 23, 7, 1 }, { x - 2, y + 17, 1, 7 }, { x + 17, y + 23, 7, 1 }, { x + 23, y + 17, 1, 7 } } do
			box(self, e[1], e[2], e[3], e[4], WARM)
		end
	end
	self.figura:carry("shown", 1, if won then 0 else 1)
	self.figura:picture(path, x + 3, y + 3)
end

-- What a goal or a plate is measured by, in words: a boss by its name, an area by its own.
local function measured(self: any, name: string): string
	local boss, area = string.match(name, "^boss(%d+)$"), string.match(name, "^area(%d)$")
	if boss ~= nil then
		return BOSSES[tonumber(boss) :: number]
	elseif area ~= nil then
		return word(self, "area" .. area) .. " %"
	end
	return word(self, "m_" .. name)
end

local WORTH = { 10, 25, 50 }

-- The goals, a leaf of so many at a time.
local function medals(self: any, x: number, y: number, w: number, h: number)
	local m, all = measures(self), THINGS.medals
	local columns = if w >= 300 then 8 else 6
	local a_leaf = columns * 3
	local pitch = w // columns
	local won, points = 0, 0
	for i, one in all do
		if string.sub(self.data.goals, i, i) == "1" then
			won += 1
			points += WORTH[one[3]]
		end
	end
	local leaf = (self.pick - 1) // a_leaf
	for i = leaf * a_leaf + 1, math.min((leaf + 1) * a_leaf, #all) do
		local one, at = all[i], i - leaf * a_leaf - 1
		medal(self, x + at % columns * pitch + (pitch - 22) // 2, y + 13 + at // columns * 28, one[3], one[4], string.sub(self.data.goals, i, i) == "1", i == self.pick)
	end
	title(self, word(self, "vinte") .. " " .. won .. "/" .. #all .. (if w >= 300 then "   " .. word(self, "punti") .. " " .. points else ""), x, y, w - 40)
	right(self, (leaf + 1) .. "/" .. math.ceil(#all / a_leaf), x + w, y, WARM)
	local one = all[self.pick]
	local has = string.sub(self.data.goals, self.pick, self.pick) == "1"
	local at = if has then one[2] else math.min(m[one[1]], one[2])
	local ty = y + 13 + 3 * 28 + 2
	say(self, word(self, "d" .. self.pick), x, ty, if has then METALS[one[3]][3] else TEXT)
	right(self, "+" .. WORTH[one[3]], x + w, ty, if has then GREEN else DIM)
	say(self, measured(self, one[1]), x, ty + 11, DIM)
	bar(self, x, ty + 22, w - 116, at / one[2], METALS[one[3]][2], 5)
	right(self, count(at) .. "/" .. count(one[2]), x + w, ty + 21, if has then GREEN else TEXT)
end

-- A plate of the art book in its frame: the wall behind, and before it what it is of, that moves as it does in the game; or a film,
-- which goes slowly over what the frame leaves out, and is whole where `all`. `times` larger from its corner.
local function plate(self: any, one: any, x: number, y: number, w: number, h: number, times: number, all: boolean)
	self.lens = nil
	if not all then
		box(self, x, y, w, h, { 0, 0, 0 }, 1)
	end
	local film = one[7]
	if film ~= nil then
		local fw, fh, across = film[2], film[3], film[4]
		local k = self.age // film[6] % film[5]
		local scale = if all then math.min(w / fw, h / fh) else math.max(w / fw, h / fh)
		local part_w, part_h = math.min(math.floor(w / scale + 0.5), fw), math.min(math.floor(h / scale + 0.5), fh)
		local over_h = fh - part_h
		local from = math.floor(over_h * (0.5 - 0.5 * math.cos(self.age * 0.011)))
		local px, py = x + (w - part_w * scale) / 2, y + (h - part_h * scale) / 2
		self.lens = { x, y, scale * times }
		paint(self, film[1], x + (px - x) / scale, y + (py - y) / scale, k % across * fw + (fw - part_w) // 2, k // across * fh + from, part_w, part_h)
		self.lens = nil
		-- The names written on it, in the language of the game: only where it is whole, that they fit.
		if all and film[7] ~= nil then
			for _, n in film[7] do
				local name = word(self, n[1])
				local lx, ly = math.floor(px + part_w * scale * n[2]), math.floor(py + part_h * scale * n[3])
				over(self, lx, ly, 8 * (utf8.len(name) :: number) + 8, 12, { 0.01, 0.06, 0.05 }, 0.82)
				over(self, lx, ly, 1, 12, WARM)
				say(self, name, lx + 5, ly + 2, { 1, 1, 1 })
			end
		end
		return
	end
	if times ~= 1 then
		self.lens = { x, y, times }
	end
	local wall = one[3]
	if wall ~= nil then
		for sx = -wall[4], w - 1, wall[2] do
			for sy = -wall[5], h - 1, wall[3] do
				local cx, cy = math.max(-sx, 0), math.max(-sy, 0)
				local tw, th = math.min(wall[2] - cx, w - sx - cx), math.min(wall[3] - cy, h - sy - cy)
				if tw > 0 and th > 0 then
					paint(self, wall[1], x + sx + cx, y + sy + cy, cx, cy, tw, th)
				end
			end
		end
	end
	moving(self, one[6], true, x, y, w, h, (one[4] - w) // 2, (one[5] - h) // 2)
	self.lens = nil
end

-- The art book: its plates one by one, and those not earned yet with what earns them.
local function book(self: any, x: number, y: number, w: number, h: number)
	local i = self.pick
	local one, has = PLATES[i], string.sub(self.data.plates, i, i) == "1"
	local wide = w >= 300
	local fw, fh = if wide then 224 else w, if wide then 126 else 100
	if has then
		plate(self, one, x, y, fw, fh, 1, false)
		-- Developed from the top down, as it is turned to.
		local out = math.clamp(self.age / 16, 0, 1)
		if out < 1 then
			over(self, x, y + math.floor(fh * out), fw, fh - math.floor(fh * out), { 0.01, 0.05, 0.05 }, 1)
			over(self, x, y + math.floor(fh * out), fw, 1, TEXT, 0.8)
		end
	else
		box(self, x, y, fw, fh, { 0.01, 0.05, 0.05 }, 1)
		for k = 0, fh // 6 do
			box(self, x, y + k * 6 + self:updates() // 8 % 6, fw, 1, LINE, 0.18)
		end
		-- A lock.
		local lx, ly = x + fw // 2, y + fh // 2 - 12
		for _, e in { { -9, 0, 18, 14 }, { -6, -8, 3, 8 }, { 3, -8, 3, 8 }, { -5, -10, 10, 3 } } do
			box(self, lx + e[1], ly + e[2], e[3], e[4], DIM)
		end
		box(self, lx - 1, ly + 5, 2, 5, { 0.01, 0.05, 0.05 })
	end
	for _, e in { { x, y, fw, 1 }, { x, y + fh - 1, fw, 1 }, { x, y, 1, fh }, { x + fw - 1, y, 1, fh } } do
		over(self, e[1], e[2], e[3], e[4], if has then WARM else LINE, 0.9)
	end
	if wide then
		-- How much of the book there is.
		local pitch = math.min((w - 60) // #PLATES, 6)
		for k = 1, #PLATES do
			local got = string.sub(self.data.plates, k, k) == "1"
			box(self, x + (k - 1) * pitch + 4, y + h - 8, pitch - 2, 5, if k == i then WARM elseif got then GREEN else LINE, if k == i or got then 1 else 0.5)
		end
	end
	local tx, ty, tw = if wide then x + fw + 9 else x, if wide then y else y + fh + 3, if wide then w - fw - 9 else w
	local held = 0
	for k = 1, #PLATES do
		held += if string.sub(self.data.plates, k, k) == "1" then 1 else 0
	end
	say(self, word(self, "tavola") .. " " .. i .. "/" .. #PLATES, tx, ty, WARM)
	box(self, tx, ty + 10, tw, 1, LINE)
	if has then
		ty = lay(self, word(self, "w" .. i), tx, ty + 15, tw, 0, { 1, 1, 1 }) + 4
		lay(self, word(self, "z" .. i), tx, ty, tw, 0, TEXT)
	else
		local at = math.min(measures(self)[one[1]], one[2])
		say(self, word(self, "chiusa"), tx, ty + 15, RED)
		ty = lay(self, measured(self, one[1]), tx, ty + 30, tw, 0, TEXT) + 3
		bar(self, tx, ty, tw, at / one[2], WARM, 5)
		say(self, count(at) .. "/" .. count(one[2]), tx, ty + 9, DIM)
	end
	if wide then
		right(self, held .. "/" .. #PLATES, x + w, y + h - 9, GREEN)
	end
end

local function records(self: any, x: number, y: number, w: number, h: number)
	local d = self.data
	local f, m = d.figures, measures(self)
	local wide = w >= 300
	local lw = if wide then 208 else w
	local arm, best = "-", 0
	for i = 1, 10 do
		if f[i] > best then
			best, arm = f[i], word(self, "a" .. i)
		end
	end
	local prey, most = "-", 0
	for i, k in d.kinds do
		local n = tonumber(k) or 0
		if n > most then
			most, prey = n, VOICES[i][1]
		end
	end
	local lines = { { "saves", count(d.saves) }, { "deaths", count(f[16]) }, { "jumps", count(f[17]) }, { "doors", count(f[19]) }, { "calm", clock(f[18]) }, { "perkill", if f[12] > 0 then string.format("%d", math.floor(m.shots / f[12] + 0.5)) else "-" }, { "arma", arm }, { "preda", prey } }
	for i, two in lines do
		local ly = y + (i - 1) * 13
		local name = word(self, two[1])
		say(self, name, x, ly, WARM)
		right(self, cut(two[2], lw // 8 - (utf8.len(name) :: number) - 1), x + lw, ly, TEXT)
		box(self, x, ly + 9, lw, 1, LINE, 0.35)
	end
	say(self, word(self, "totale2"), x, y + 110, WARM)
	right(self, m.percent .. "%", x + lw, y + 110, { 1, 1, 1 })
	bar(self, x, y + 121, lw, m.percent / 100, GREEN, 7)
	if not wide then
		return
	end
	local rx = x + lw + 14
	local rw = x + w - rx
	title(self, word(self, "tempozone"), rx, y, rw)
	local longest = 1
	for i = 1, 6 do
		longest = math.max(longest, f[19 + i])
	end
	for i = 1, 6 do
		local ly = y + 13 + (i - 1) * 21
		say(self, word(self, "area" .. i), rx, ly, TEXT)
		bar(self, rx, ly + 11, rw - 68, f[19 + i] / longest, BLUE, 4)
		right(self, clock(f[19 + i]), rx + rw, ly + 9, DIM)
	end
end

-- What lies beyond the glass: the sky and the ground of the place, without the ship, since she is in it, and between
-- them the land further off, that only a pilot's seat is high enough to see.
local SEAT = 64
local SKY, SKY_WIDE, SKY_HIGH = "backdrops/upper_crateria/scrolling_sky_landing_site.png", 256, 2048
-- The far bolt stays as long as this after the sky lights, and is another once it was dark this long.
local QUIET = 40

-- Draws a strip that joins its own ends across the glass, `from` pixels along it.
local function strip(pen: any, path: string, wide: number, high: number, x0: number, x1: number, y: number, from: number, flash: number, from_y: number?)
	local x = x0
	while x < x1 do
		local from_x = (x - x0 + from) % wide
		local run = math.min(wide - from_x, x1 - x)
		pen:carry("flash", flash)
		pen:picture_part(path, x, y, from_x, from_y or 0, run, high)
		x += run
	end
end

-- The tiles of the ground, and where rain meets it, looked for again only as the view moves.
local function survey(self: any, x0: number, x1: number, y0: number, y1: number, anew: boolean)
	local room = self:room()
	self.ground = {}
	for ty = (y0 + SEAT) // 16 * 16, y1 + SEAT, 16 do
		for tx = x0 // 16 * 16, x1, 16 do
			if tx >= 0 and ty >= 0 then
				local path = room:tile_picture_at(tx + 8, ty + 8)
				if path ~= "" then
					table.insert(self.ground, { path, tx, ty - SEAT })
				end
			end
		end
	end
	if anew then
		self.wet = {}
		for x = x0, x1, 7 do
			for y = y0 + SEAT + 80, y1 + SEAT, 2 do
				if room:solid_at(x, y) then
					table.insert(self.wet, { x, y - SEAT })
					break
				end
			end
		end
	end
end

-- `hid`: the screen is on, and hides the middle of the glass, where nothing need be drawn.
local function outside(self: any, vx: number, vy: number, vw: number, now: number, hid: boolean)
	local pen = self:pen("fuori")
	local x0, x1, y0, y1 = vx + 8, vx + vw - 8, vy + 26, vy + 194
	local hx0, hx1 = vx + (vw - 372) // 2 + 1, vx + (vw + 372) // 2 - 9
	local function dot(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
		if x >= x0 and x + w <= x1 and not (hid and x > hx0 and x < hx1 and y > vy + 32 and y < vy + 172) then
			pen:rect(x, y, w, h, r, g, b, a)
		end
	end
	-- The weather is the game's: its rain falls or not, and its own lightning lights this sky as it lights the room's.
	local rains = self.rain ~= nil and self.rain:falls()
	self.wetness = if self.wetness == nil then (if rains then 1 else 0) else math.clamp(self.wetness + (if rains then 1 else -1) / 240, 0, 1)
	local wet = self.wetness
	-- It comes in gusts, thinner and thicker.
	local gust = math.sin(now * 0.011) * 0.5 + math.sin(now * 0.0043 + 2) * 0.5
	local bright = self:room():colour_effect_brightness("crateria_lightning")
	local storm = bright ~= nil
	local flash = math.clamp((bright or 0) * 1.05, 0, 1)
	if flash > 0.3 then
		if now - self.dark_since > QUIET then
			self.bolts += 1
		end
		self.dark_since = now
	end
	local shown, count = storm and now - self.dark_since < 5, self.bolts
	if self:shows("soft_flashes") then
		flash *= 0.35
	end
	self.climate = if wet > 0.5 then (if storm then 1 else 2) elseif storm then 3 else 4
	strip(pen, SKY, SKY_WIDE, y1 - y0, x0, x1, y0, x0 % SKY_WIDE, flash, math.clamp(y0 + SEAT, 0, SKY_HIGH - (y1 - y0)))
	if shown then
		pen:picture_part("looks/bordo/fulmini.png", x0 + 40 + count * 149 % (x1 - x0 - 120), vy + 34, count % 3 * 40, 0, 40, 74)
	end
	strip(pen, "looks/bordo/monti.png", 512, 84, x0, x1, vy + 74, 0, flash)
	-- Three winged things that ride the wind before the peaks.
	for i = 0, 2 do
		local along = (now * (0.22 + i * 0.03) + i * 26) % 900
		local bx, by = x1 - math.floor(along), vy + 70 + i * 6 + math.floor(math.sin(now * 0.013 + i * 2) * 5)
		local up = (now // 9 + i) % 3
		dot(bx, by, 2, 1, 0.05, 0.05, 0.07, 1)
		dot(bx - 2, by - (if up == 0 then 1 elseif up == 1 then 0 else -1), 2, 1, 0.05, 0.05, 0.07, 1)
		dot(bx + 2, by - (if up == 0 then 1 elseif up == 1 then 0 else -1), 2, 1, 0.05, 0.05, 0.07, 1)
	end
	strip(pen, "looks/bordo/foschia.png", 512, 26, x0, x1, vy + 122, now // 14, flash)
	strip(pen, "looks/bordo/cresta.png", 512, 86, x0, x1, vy + 88, 0, flash)
	-- The wreck's one lamp that still has power.
	local lamp = now % 150
	if lamp < 34 then
		local lit = if lamp < 5 then 0.5 elseif lamp < 20 then 1 else 0.4
		local lx, ly = x0 + 348, vy + 88 + 8
		dot(lx - 1, ly, 3, 1, 0.55, 0.05, 0.04, lit * 0.5)
		dot(lx, ly - 1, 1, 3, 0.55, 0.05, 0.04, lit * 0.5)
		dot(lx, ly, 1, 1, 0.95, 0.25, 0.16, lit)
	end
	strip(pen, "looks/bordo/foschia.png", 512, 26, x0, x1, vy + 140, 200 + now // 6, flash)
	local key = vx .. " " .. vy
	if self.ground_key ~= key or now % 60 == 0 then
		survey(self, x0, x1, y0, y1, self.ground_key ~= key)
		self.ground_key = key
	end
	for _, tile in self.ground do
		if not (hid and tile[2] > hx0 and tile[2] < hx1 - 8 and tile[3] < vy + 164) then
			pen:carry("flash", flash)
			pen:picture_part(tile[1], tile[2], tile[3], 0, 0, 16, 16)
		end
	end
	-- Whatever passes there now, and where, for her to look at.
	if not hid then
		self.watched, self.watched_y = Animali.draw(self, pen, { x0 = x0, x1 = x1, y0 = y0, y1 = y1, wet = self.wet, flash = flash }, now, wet > 0.5, storm)
	else
		self.watched = nil
	end
	-- Rain on the wind, near and far, and where it strikes the ground.
	for i = 0, math.floor(wet * (100 + gust * 28)) - 1 do
		local near = i % 3 == 0
		local fall = (now * (if near then 9 else 6) + i * 53) % (y1 - y0)
		local rx = x0 + (i * 71 + math.floor(-fall * (0.26 + gust * 0.16))) % (x1 - x0 - 1)
		dot(rx, y0 + math.floor(fall), 1, if near then 7 else 4, 0.36, 0.40, 0.42, if near then 0.55 else 0.3)
	end
	for i, at in self.wet do
		local beat = (now + i * 37) % 46
		-- The rain is acid: where it meets the rock a thread of vapour goes up, and leans on the wind.
		if i % 4 == 0 then
			local up = (now + i * 53) % 130
			if up < 60 then
				dot(at[1] + math.floor(-up * 0.12 + math.sin(up * 0.16 + i) * 1.5), at[2] - 2 - up // 5, 1, if up < 30 then 2 else 1, 0.46, 0.52, 0.44, 0.34 * (1 - up / 60) * wet)
			end
		end
		if beat < 9 and i % 8 < wet * 8 then
			local high = beat // 3
			dot(at[1] - 1 - high, at[2] - 1 - math.min(high, 1), 1, 1, 0.38, 0.44, 0.50, 0.7)
			dot(at[1] + 1 + high, at[2] - 1 - math.min(high, 1), 1, 1, 0.38, 0.44, 0.50, 0.7)
		end
	end
	-- Rain that beats on the glass itself: it strikes, bursts in a ring, clings, and the heavy drops run.
	local lit = 1 + flash * 0.8
	-- Dry, the cold of the surface has the glass: frost comes in from its corners.
	if wet < 1 then
		local w = math.min((x1 - x0) // 2, 120)
		pen:tint(1, 1, 1, 1 - wet)
		pen:carry("flash", 0)
		pen:picture_part("looks/bordo/brina.png", x0, y0, 0, 0, w, 92)
		pen:carry("flash", 0)
		pen:picture_part("looks/bordo/brina.png", x1 - w, y0, 240 - w, 0, w, 92)
		pen:tint(1, 1, 1, 1)
	end
	for i = 0, math.floor(wet * (124 + gust * 16)) - 1 do
		local lasts = 96 + i * 37 % 150
		local age, turn = (now + i * 61) % lasts, (now + i * 61) // lasts
		local seed = (i * 7919 + turn * 104729) % 99991
		local dx, dy = x0 + 4 + seed % (x1 - x0 - 8), y0 + 3 + seed // 7 * 31 % (y1 - y0 - 10)
		local big = i % 4 == 0
		if age < 2 then
			local r = if big then 2 else 1
			dot(dx - r, dy, r * 2 + 1, 1, 0.84, 0.94, 1, 0.9)
			dot(dx, dy - r, 1, r * 2 + 1, 0.84, 0.94, 1, 0.9)
		elseif age < 9 then
			local r = if big then 2 + (age - 1) // 2 else 1 + (age - 1) // 2
			local fade = 0.95 - age * 0.07
			for _, c in { { -r, -r // 2 }, { r, -r // 2 }, { 0, -r - 1 }, { -r + 1, r - 1 }, { r - 1, r - 1 }, { 0, r } } do
				dot(dx + c[1], dy + c[2], 1, 1, 0.66, 0.78, 0.86, fade)
			end
			dot(dx, dy, 1, 1, 0.80, 0.90, 0.96, 0.7)
		else
			-- What clings: a bead dark below and bright above, as glass drops are; the heavy ones let go, by fits, and leave a trail.
			local wait, down, aside = 24 + seed % 30, 0, 0
			if big and age > wait then
				local t = age - wait
				down = math.floor((t + math.sin(t * 0.19 + i) * 5) * 0.62)
				aside = math.floor(math.sin(down * 0.11 + i) * 2.4 + 0.5)
			end
			local at = dy + down
			if at < y1 - 3 then
				if big then
					for k = 3, math.min(down, 30), 3 do
						dot(dx + math.floor(math.sin((down - k) * 0.11 + i) * 2.4 + 0.5), at - k, 1, if k < 12 then 2 else 1, 0.52, 0.64, 0.72, 0.42 * (1 - k / 33) * lit)
					end
					dot(dx + aside, at - 1, 2, 3, 0.30, 0.38, 0.46, 0.75)
					dot(dx + aside, at - 1, 1, 1, 0.86, 0.94, 1, 0.85)
				else
					local fade = math.min((lasts - age) / 30, 1)
					dot(dx, dy, 1, 2, 0.34, 0.42, 0.50, 0.6 * fade)
					dot(dx, dy, 1, 1, 0.70, 0.80, 0.88, 0.6 * fade * lit)
				end
			end
		end
	end
end

-- What she has kept of the adventures before this one, along the edge of the desk, and what makes the place hers.
-- { which, how far from the middle }: few, and apart from one another.
local KEPT = { { 1, -158 }, { 6, -112 }, { 5, 146 }, { 3, 197 } }
local HUNG = { { 8, 194, 24 } }
-- And what this one adds, as it is earned: { which, how far from the middle, what is measured, how much of it }, on the desk and hung.
local EARNED = { { 11, -181, "rooms", 30 }, { 12, -135, "boss3", 1 }, { 13, 122, "gear", 8 }, { 15, 171, "items", 50 }, { 16, 97, "friends", 2 } }
local PINNED = { { 14, -188, 30, "boss9", 1 } }
local function keepsakes(self: any, vx: number, vy: number, _vw: number, now: number)
	local pen, mx = self:pen("samus"), vx + _vw // 2
	-- The lamp, never put out, and the pool of light about it, in steps.
	local lx, breath = mx - 201, if now // 40 % 7 == 0 then 0.9 else 1
	for i, r in { 34, 23, 13 } do
		for d = -r, r, 2 do
			local half = math.floor(math.sqrt(r * r - d * d))
			pen:rect(lx - half, vy + 180 + d, half * 2, 2, 1, 0.62, 0.22, (0.035 + i * 0.016) * breath)
		end
	end
	pen:picture_part("looks/bordo/ricordi.png", lx - 8, vy + 171, 7 * 16, 0, 16, 16)
	for _, one in KEPT do
		local x = mx + one[2]
		pen:picture_part("looks/bordo/ricordi.png", x - 8, vy + 173 - (if math.abs(one[2]) < 140 then -2 else 0), one[1] * 16, 0, 16, 16)
	end
	local m = measures(self)
	for _, one in EARNED do
		if m[one[3]] >= one[4] then
			pen:picture_part("looks/bordo/ricordi.png", mx + one[2] - 8, vy + 173 - (if math.abs(one[2]) < 140 then -2 else 0), one[1] * 16, 0, 16, 16)
		end
	end
	-- The moss that glows in its jar, the steam of the mug.
	for k = 0, 2 do
		local t = (now // 3 + k * 23) % 70
		if t < 30 then
			pen:rect(mx + 142 + (k * 5 + t // 9) % 7, vy + 186 - t // 6, 1, 1, 0.75, 1, 0.8, 1 - t / 34)
		end
	end
	for k = 0, 8 do
		local t = (now // 2 + k * 5) % 45
		pen:rect(mx - 115 + math.floor(math.sin(t * 0.22 + k // 5 * 2) * 1.8 + 0.5) + k % 2 * 3, vy + 181 - t // 3, 1, 1, 0.86, 0.90, 0.95, 0.42 * (1 - t / 46))
	end
	-- The charms sway on their cords as the ship rides at rest.
	local hung = table.clone(HUNG)
	for _, one in PINNED do
		if m[one[4]] >= one[5] then
			table.insert(hung, { one[1], one[2], one[3] })
		end
	end
	for i, one in hung do
		local lean = math.sin(now * 0.021 + i * 1.7) * 0.10
		for d = 0, one[3] do
			pen:rect(mx + one[2] + math.floor(lean * d + 0.5), vy + 26 + d, 1, 1, 0.42, 0.36, 0.28, 1)
		end
		pen:picture_part("looks/bordo/ricordi.png", mx + one[2] - 7 + math.floor(lean * one[3] + 0.5), vy + 26 + one[3], one[1] * 16, 0, 16, 16)
	end
end

-- The cabin: the glass that looks out on the room, the desk and its instruments, and Samus from behind, whose hand goes to the key of the
-- page shown.
-- Where on the screen she is looking, from -2 to 2 across and -1 to 1 down: at what is chosen, and now and then at what
-- stands beside it.
local ROVE = { { -2, -1 }, { -1, 0 }, { -2, 1 }, { 0, 0 }, { 1, -1 }, { 2, 0 }, { 1, 1 }, { 0, -1 } }
local function looked_at(self: any, now: number): (number, number)
	local still = now - self.turned
	if self.page == VIEW or now - self.since < OPENS - 16 or self.resting then
		if self.watched ~= nil then
			local view = self:room():view()
			return math.clamp(math.floor((self.watched - view.x - view.width / 2) / 70 + 0.5), -2, 2), if (self.watched_y or 0) - view.y < 80 then -1 else 0
		end
		-- The land: a slow look from one end of the glass to the other.
		return math.floor(math.sin((now - self.seated) * 0.018) * 2.4 + 0.5), 0
	elseif self.leafed ~= nil and now - self.leafed < 20 then
		return if self.leaf_right then 2 else -2, -1
	elseif self.page == 1 then
		if still % 300 > 210 then
			return -2, 0
		end
		return 2, if self.pick < 3 then -1 elseif self.pick < 6 then 0 else 1
	elseif self.page == 5 and self.sheet >= 1 then
		return (still // 16) % 5 - 2, math.min(still // 80 % 4, 2) - 1
	elseif self.page == 5 then
		if still % 220 > 70 then
			return 2, -1
		end
		local down = math.clamp(self.row - math.clamp(self.row - 6, 1, #VOICES - 11), 0, 11)
		return -2, if down < 4 then -1 elseif down < 8 then 0 else 1
	elseif self.page == 6 then
		if still % 260 > 80 then
			return 1, if still % 260 > 170 then 1 else -1
		end
		return math.min((self.pick - 1) % 7 // 2 - 2, 0), (self.pick - 1) // 7 - 1
	end
	if self.page == 7 and still % 260 < 150 then
		return math.clamp((self.pick - 1) % 8 // 2 + ((self.pick - 1) % 8 // 4) - 2, -2, 2), (self.pick - 1) // 8 - 1
	end
	local at = ROVE[(still // 75) % #ROVE + 1]
	return at[1], at[2]
end

local function cabin(self: any, vx: number, vy: number, vw: number, vh: number, now: number)
	self.interno:picture_part("looks/bordo/abitacolo.png", vx, vy, MIDDLE - vw // 2, 0, vw, vh)
	local mx = vx + vw // 2
	-- The trace of the engines, in the right well.
	local gx, gy = mx + 175, vy + 198
	for i = 0, 23 do
		local t = (i + now * 0.6) * 0.42
		local up = math.sin(t) * 7 * (0.7 + 0.3 * math.sin(now * 0.02)) + math.sin(t * 2.7) * 2.5
		box(self, gx + i, gy + 13 + math.floor(up + 0.5), 1, 1, { 0.35, 1, 0.65 })
	end
	-- Lamps of the overhead panel.
	for i = 0, 9 do
		local side = if i < 5 then -1 else 1
		local lx = mx + side * (96 + i % 5 * 11)
		if (now + i * 47) % (110 + i * 17) < 70 then
			box(self, lx - 1, vy + 15, 2, 1, if i % 4 == 0 then RED elseif i % 3 == 0 then WARM else { 0.35, 1, 0.55 })
		end
	end
	-- Her keys, that of the page shown lit; the light of the screen on the desk's edge.
	local pressed = now - self.turned
	for i, at in KEYS do
		local lit = i == self.page
		box(self, mx + at - 1, vy + 220, 3, 3, if lit then (if pressed < 6 then { 1, 1, 1 } else GREEN) else { 0.30, 0.44, 0.52 })
		box(self, mx + at - 1, vy + 223, 3, 1, { 0.02, 0.05, 0.05 })
	end
	local down = pressed >= 2 and pressed < 12
	local gx, gy = looked_at(self, now)
	if now % 3 == 0 then
		self.gaze_x += math.clamp(gx - self.gaze_x, -1, 1)
		if now % 6 == 0 then
			self.gaze_y += math.clamp(gy - self.gaze_y, -1, 1)
		end
	end
	-- She breathes: a pixel up and down.
	local breath = if now % 130 < 58 then 1 else 0
	-- As the screen comes on she settles back in her seat, out of its way.
	-- And lower still before a sheet, whose words fill the screen to its foot.
	local to = if self.page == VIEW or now - self.since < OPENS - 16 or self.resting then 0 elseif self.page == 5 and self.sheet >= 1 then 27 else 12
	self.low += math.clamp(to - self.low, -1, 1)
	local low = self.low
	keepsakes(self, vx, vy, vw, now)
	-- At home she sits in what she wears beneath the armour, which stands in its bay (the systems' page).
	self:pen("samus"):picture_part("looks/bordo/samus.png", mx - 60, vy + vh - HERS_H + 8 + breath + low, ((self.gaze_y + 1) * 5 + self.gaze_x + 2) * HERS_W, if down then HERS_H else 0, HERS_W, HERS_H)
end

-- How she leaves is said on every page, at rest, before a plate and in the dark of a narrow display, and stays there: a plate of its own
-- that breathes.
local function way_out(self: any, vx: number, vy: number, vw: number, vh: number)
	-- In the console's own place, or in the corner of a display too narrow for the console.
	local way, beat = parts(word(self, "esci"), " - "), self:updates() % 90
	local long = 0
	for _, one in way do
		long = math.max(long, 8 * (utf8.len(one) :: number))
	end
	local ww = long + 10
	local wx, wy = if vw > 380 then vx + vw // 2 + 139 - long // 2 - 5 else vx + vw - ww - 6, if vw > 380 then vy + 199 else vy + vh - 30
	over(self, wx, wy, ww, 24, { 0.02, 0.10, 0.09 }, 0.92)
	local edge = if beat < 45 then WARM else { 0.62, 0.47, 0.17 }
	for _, e in { { wx, wy, ww, 1 }, { wx, wy + 23, ww, 1 }, { wx, wy, 1, 24 }, { wx + ww - 1, wy, 1, 24 } } do
		over(self, e[1], e[2], e[3], e[4], edge, 1)
	end
	for i, one in way do
		say(self, one, wx + ww // 2 - 4 * (utf8.len(one) :: number), wy + 4 + (i - 1) * 10, if i == 1 then WARM else { 1, 1, 1 })
	end
end

-- What the desk's own displays say: the page above, the buttons below.
local function captions(self: any, vx: number, vy: number, vw: number)
	local mx = vx + vw // 2
	if self.page == VIEW and self:updates() - self.turned > 420 then
		-- The rest is said once; then nothing else stands between her and the land.
		return
	end
	if self.page ~= VIEW then
		local name = word(self, "p" .. self.page - 1)
		local long = 8 * (utf8.len(name) :: number)
		say(self, name, mx - long // 2, vy + 7, { 0.85, 1, 0.92 })
		arrow(self, mx - 78, vy + 6, "left", WARM)
		arrow(self, mx + 74, vy + 6, "right", WARM)
	end
	self.radar:carry("dial", 30, 1)
	self.radar:rect(mx - 205, vy + 196, 30, 30)
	local function two(text: string, at: number)
		local lines = parts(text, " - ")
		for i, one in lines do
			say(self, one, at + (58 - 8 * (utf8.len(one) :: number)) // 2, vy + 203 + (i - 1) * 10, if i == 1 then WARM else TEXT)
		end
	end
	if self.page == VIEW then
		two(word(self, "visore"), mx - 168)
	elseif self.page == 1 then
		two(word(self, "apri"), mx - 168)
	elseif self.page == BOOK and string.sub(self.data.plates, self.pick, self.pick) == "1" then
		two(word(self, "zoom"), mx - 168)
	elseif self.page == 5 then
		two(word(self, if self.sheet == 1 and self.data.kinds[self.row] ~= "" then "storia" elseif self.sheet >= 1 then "lista" else "scheda"), mx - 168)
	else
		arrow(self, mx - 168 + 22, vy + 202, "left", WARM)
		arrow(self, mx - 168 + 32, vy + 202, "right", WARM)
		local page = word(self, "pagina")
		say(self, page, mx - 168 + (58 - 8 * (utf8.len(page) :: number)) // 2, vy + 213, TEXT)
	end
end

function Bordo.draw(self: any)
	if self.data == nil or self.page == nil then
		return
	end
	local now = self:updates()
	local gone = now - self.since
	local share, black, inside = 0, 0, true
	if self.shut ~= nil then
		local after = now - self.shut
		if after >= SHUTS then
			self.data = nil
			return
		end
		share = if self.page == VIEW then 0 else 1 - after / 7
		black = if after < 13 then math.clamp((after - 6) / 6, 0, 1) else 1 - (after - 13) / 7
		inside = after < 13
	else
		if now - self.told > 3 and gone > 3 then
			return
		end
		-- The view first, then the screen; at once if she is quicker than that.
		if self.turned > self.since + 6 and gone < OPENS - 14 then
			self.since -= OPENS - 14 - gone
			gone = OPENS - 14
		end
		share = math.clamp((gone - OPENS + 14) / 14, 0, 1)
		local still = now - self.turned
		if self.page == VIEW then
			-- The screen is put away, and she looks out for as long as she likes.
			share, self.resting = math.clamp(1 - (still + 1) / 14, 0, 1), true
		elseif self.page == 1 and still > REST and gone > OPENS then
			share, self.resting = math.clamp(1 - (still - REST) / 14, 0, 1), true
		elseif self.resting then
			self.resting, self.since, share = false, now - OPENS + 14, 0
		end
		black = if gone < DARK then gone / DARK else 1 - (gone - DARK) / 10
		-- Its lamps catch at the second try.
		if gone >= DARK + 5 and gone < DARK + 8 then
			black = 0.8
		end
		inside = gone >= DARK
	end
	self.tratto, self.testo, self.figura, self.radar, self.interno, self.sopra = self:pen("tratto"), self:pen("testo"), self:pen("figura"), self:pen("radar"), self:pen("interno"), self:pen("sopra")
	local view = self:room():view()
	local vx, vy, vw, vh = math.floor(view.x), math.floor(view.y), math.ceil(view.width) + 1, math.ceil(view.height) + 1
	-- On a display as narrow as the console's there is room for the screen alone.
	local cabined = vw > 380
	-- A plate looked at closely takes all the view, in the dark.
	local near = self.page == BOOK and self.sheet == 1 and self.shut == nil and inside and share >= 1 and string.sub(self.data.plates, self.pick, self.pick) == "1"
	if inside and not near then
		outside(self, vx, vy, vw, now, share >= 1 and vw > 380)
		if cabined then
			cabin(self, vx, vy, vw, vh, now)
			sockets(self, vx, vy, vw, vh)
		else
			self.interno:picture_part("looks/bordo/abitacolo.png", vx, vy, MIDDLE - vw // 2, 0, vw, vh)
		end
	end
	if black > 0 then
		self:pen("buio"):rect(vx, vy, vw, vh, 0, 0, 0, math.clamp(black, 0, 1))
	end
	if inside and self.shut == nil and gone > OPENS - 14 then
		way_out(self, vx, vy, vw, vh)
	end
	if share <= 0 or not inside then
		if inside and cabined and self.page == VIEW and self.shut == nil then
			captions(self, vx, vy, vw)
		end
		return
	end
	if near then
		self.age = now - self.turned
		self:pen("notte"):rect(vx, vy, vw, vh, 0, 0, 0, 1)
		if self.age >= 4 then
			local times = math.min(vw / 224, vh / 126)
			local one = PLATES[self.pick]
			if one[7] ~= nil then
				plate(self, one, vx, vy, vw, vh, 1, true)
			else
				plate(self, one, math.floor(vx + (vw - 224 * times) / 2), math.floor(vy + (vh - 126 * times) / 2), 224, 126, times, true)
			end
			local name = word(self, "w" .. self.pick)
			if self.age < 200 then
				local long = 8 * (utf8.len(name) :: number)
				over(self, vx + 8, vy + vh - 22, long + 12, 14, { 0.01, 0.06, 0.05 }, 0.85)
				say(self, name, vx + 14, vy + vh - 19, WARM)
			end
		end
		return
	end
	local w, h = if cabined then 372 else 246, if cabined then 151 else vh - 44
	local x, y = vx + (vw - w) // 2, vy + (if cabined then 30 else 37)
	-- It opens as a tube does: a line across, and then the whole height.
	local open_w, open_h = math.floor(w * math.min(share * 2.5, 1)), math.max(math.floor(h * math.clamp(share * 1.7 - 0.7, 0, 1)), 3)
	local ox, oy = x + (w - open_w) // 2, y + (h - open_h) // 2
	local fondo = self:pen("fondo")
	fondo:carry("pane", open_w, open_h, 0.9)
	fondo:rect(ox, oy, open_w, open_h)
	if share < 1 then
		box(self, ox, oy + open_h // 2, open_w, 1, TEXT, 1 - share)
		return
	end
	-- Its corners, all the frame a picture on glass has.
	for _, c in { { x, y, 14, 1 }, { x, y, 1, 14 }, { x + w - 14, y, 14, 1 }, { x + w - 1, y, 1, 14 }, { x, y + h - 1, 14, 1 }, { x, y + h - 14, 1, 14 }, { x + w - 14, y + h - 1, 14, 1 }, { x + w - 1, y + h - 14, 1, 14 } } do
		box(self, c[1], c[2], c[3], c[4], TEXT, 0.8)
	end
	self.age = now - self.turned
	if cabined then
		captions(self, vx, vy, vw)
	end
	local cx, cy, cw, ch = x + 6, y + 6, w - 12, h - 12
	if self.page == 1 then
		course(self, cx, cy, cw, ch)
	elseif self.page == 2 then
		systems(self, cx, cy, cw, ch)
	elseif self.page == 3 then
		fights(self, cx, cy, cw, ch)
	elseif self.page == 4 then
		ways(self, cx, cy, cw, ch)
	elseif self.page == 5 then
		beasts(self, cx, cy, cw, ch)
	elseif self.page == 6 then
		trove(self, cx, cy, cw, ch)
	elseif self.page == 7 then
		medals(self, cx, cy, cw, ch)
	elseif self.page == BOOK then
		book(self, cx, cy, cw, ch)
	else
		records(self, cx, cy, cw, ch)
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
Bordo.on_cue = quiet(Bordo.on_cue)
Bordo.draw = quiet(Bordo.draw)

return Bordo
