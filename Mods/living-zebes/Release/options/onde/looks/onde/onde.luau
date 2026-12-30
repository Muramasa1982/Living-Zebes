--!strict
-- What pushes the room's liquid about, and the lightning over the open water. The game tells who goes through the liquid, whoever draws it.
local Onde = {}

local floor, abs, max, min, exp = math.floor, math.abs, math.max, math.min, math.exp

-- Each liquid: how readily it hands a wave on, what it loses, how thick it is, how hard it is drawn level, how much a body moves it.
local FATTA: { [number]: { number } } = {
	[0] = { 0.42, 0.014, 0.05, 0.0016, 1.0 },
	[1] = { 0.07, 0.16, 0.16, 0.0060, 0.45 },
	[2] = { 0.34, 0.024, 0.07, 0.0020, 0.8 },
}
local PIU = 16
local SOPRA = 56
-- Where the water lies under an open sky, and how high it swells there.
local MARE: { [string]: number } = { west_ocean = 1, east_ocean = 1 }

local CUES: { [string]: { number } } = {}
CUES["hd p"] = { 0.30, 5 }
for i = 1, 18 do
	CUES["hd s " .. i .. " 0"] = { 0.10, 5 }
	CUES["hd s " .. i .. " 1"] = { 0.20, 7 }
	CUES["hd s " .. i .. " 2"] = { 0.10, 4 }
	CUES["hd f " .. i] = { 0.55, 12 }
	CUES["hd c " .. i] = { 0.25, 9 }
end

local function specie_di(kind: string): number?
	if string.find(kind, "liquids/lava", 1, true) == 1 then
		return 1
	elseif string.find(kind, "liquids/acid", 1, true) == 1 then
		return 2
	elseif string.find(kind, "liquids/water", 1, true) == 1 then
		return 0
	end
	return nil
end

local function da(self: any, a: any, di: string, nome: string, x: number, y: number?, z: number?, w: number?)
	local chiave = di .. nome
	local prima = self.dati[chiave]
	if prima ~= nil and prima[1] == x and prima[2] == y and prima[3] == z and prima[4] == w then
		return
	end
	self.dati[chiave] = { x, y, z, w }
	a:set(nome, x, y, z, w)
end

local function comincia(self: any)
	if self.dati ~= nil then
		return
	end
	self.dati, self.spinte, self.colpi = {}, {}, {}
	self.passati, self.detto, self.disegna = 0, 0, -10
	self.mare = 0
	for nome, quanto in MARE do
		if string.find(self:room():name(), nome, 1, true) ~= nil then
			self.mare = quanto
		end
	end
	self.attesa = 150 + self:random_below(200)
end

local function spinta(self: any, x: number, largo: number, giu: number, via: number)
	if #self.spinte < PIU and (abs(giu) > 0.004 or abs(via) > 0.004) then
		table.insert(self.spinte, { x, largo, giu, via })
	end
end

-- ---------------------------------------------------------------- the lightning

-- A way down by leaps of a few pixels, each pixel of it kept.
local function saetta(self: any, punti: { any }, x: number, y: number, fino: number, pende: number, passo: number, peso: number): { any }
	local nodi = {}
	while y < fino do
		local nx = x + pende + self:random_below(passo * 2 + 1) - passo
		local ny = min(fino, y + 3 + self:random_below(6))
		for r = 1, ny - y do
			table.insert(punti, { floor(x + (nx - x) * r / (ny - y) + 0.5), y + r, peso })
		end
		x, y = nx, ny
		table.insert(nodi, { x, y })
	end
	return nodi
end

-- Through the water it runs out to the sides more than down, forking as it goes, and stops at the rock.
local function ramo(self: any, punti: { any }, x: number, y: number, verso: number, lungo: number, peso: number)
	local room = self:room()
	local su = 0.35 + self:random() * 0.75
	while lungo > 0 do
		local dx = verso * (2 + self:random_below(4))
		local dy = floor((self:random() * 2.4 - 0.55) * 3 * su + 0.5)
		local tanti = max(abs(dx), abs(dy))
		for r = 1, tanti do
			local px, py = floor(x + dx * r / tanti + 0.5), floor(y + dy * r / tanti + 0.5)
			if py <= self.faccia + 1 then
				py = floor(self.faccia) + 2
			end
			if room:solid_at(px, py) then
				return
			end
			table.insert(punti, { px, py, peso, #punti })
		end
		x, y = x + dx, max(y + dy, self.faccia + 2)
		lungo -= tanti
		if peso > 0.4 and self:random() < 0.24 then
			ramo(self, punti, x, y, if self:random() < 0.75 then verso else -verso, lungo * 0.55, peso * 0.6)
		end
	end
end

local function cade(self: any)
	local room = self:room()
	local vista, faccia = room:view(), self.faccia
	if faccia < vista.y + 40 or faccia > vista.y + vista.height - 8 then
		return false
	end
	local dove = nil
	for _ = 1, 10 do
		local x = floor(vista.x + vista.width * (0.08 + 0.84 * self:random()))
		-- Never upon Samus: it does her nothing, and would look as though it did.
		local lei = room:player():body()
		local libera = not room:solid_at(x, floor(faccia) + 6) and abs(x - lei.x - lei.width / 2) > 58
		for y = max(vista.y, 0), faccia - 4, 8 do
			if room:tile_picture_at(x, y) ~= "" or room:solid_at(x, y) then
				libera = false
				break
			end
		end
		if libera then
			dove = x
			break
		end
	end
	if dove == nil then
		return false
	end
	local cielo: { any }, acqua: { any } = {}, {}
	local nodi = saetta(self, cielo, dove + self:random_below(41) - 20, floor(vista.y) - 4, floor(faccia), 0, 4, 1)
	for _ = 1, 2 + self:random_below(2) do
		local n = nodi[2 + self:random_below(max(1, #nodi - 4))]
		if n ~= nil then
			saetta(self, cielo, n[1], n[2], n[2] + 14 + self:random_below(34), if self:random() < 0.5 then -3 else 3, 3, 0.5)
		end
	end
	local x = nodi[#nodi][1]
	for i = 1, 4 + self:random_below(2) do
		ramo(self, acqua, x, floor(faccia) + 2, if i % 2 == 0 then 1 else -1, 26 + self:random_below(34), if i <= 2 then 1 else 0.7)
	end
	self.fulmine = { x = x, cielo = cielo, acqua = acqua, eta = 0, gocce = {} }
	for _ = 1, 12 do
		table.insert(self.fulmine.gocce, { x = x, y = faccia - 1, vx = (self:random() * 2 - 1) * 1.1, vy = -0.9 - self:random() * 1.7 })
	end
	spinta(self, x, 9, 1.5, 0)
	return true
end

-- How bright it is after so many updates: it strikes, falters, strikes again, and goes.
local function vivo(eta: number, dolce: boolean): number
	if dolce then
		return 0.55 * max(0, 1 - eta / 34) * min(1, eta / 5)
	end
	if eta < 3 then
		return 1
	elseif eta < 6 then
		return 0.35
	elseif eta < 10 then
		return 0.9
	end
	return max(0, 0.85 * (1 - (eta - 10) / 24))
end

-- ---------------------------------------------------------------- the look

function Onde.on_cue(self: any, cue: string, x: number, y: number)
	local noto = CUES[cue]
	if noto == nil then
		return
	end
	comincia(self)
	if #self.colpi < 12 then
		table.insert(self.colpi, { x, y, noto[1], noto[2] })
	end
end

function Onde.step(self: any)
	comincia(self)
	self.passati += 1
	local f = self.fulmine
	if f ~= nil then
		f.eta += 1
		for _, g in f.gocce do
			g.vy += 0.11
			g.x += g.vx
			g.y += g.vy
		end
		if f.eta > 40 then
			self.fulmine = nil
		end
	end
	if self.faccia ~= nil then
		for _, c in self.colpi do
			local lontano = abs(c[2] - self.faccia)
			if lontano < c[4] * 1.6 then
				spinta(self, c[1], c[4], c[3] * (1 - lontano / (c[4] * 1.6)), 0)
			end
		end
		if self.mare > 0 and self.specie == 0 and not self:shows("reduced_motion") then
			self.attesa -= 1
			if self.attesa <= 0 then
				self.attesa = if cade(self) then 330 + self:random_below(420) else 30
			end
		end
	end
	self.colpi = {}
end

local function muove(self: any, liquid: any, specie: number)
	local passo, fatta = self:pass("onda"), FATTA[specie]
	da(self, passo, "o", "riposo", floor(liquid:level()))
	da(self, passo, "o", "corsa", fatta[1])
	da(self, passo, "o", "perde", fatta[2])
	da(self, passo, "o", "denso", fatta[3])
	da(self, passo, "o", "torna", fatta[4])
	da(self, passo, "o", "ferma", if self:shows("reduced_motion") then 1 else 0)
	if self.passati == 0 then
		return
	end
	local prima, ora = self.detto, self:updates()
	self.detto, self.passati = ora, 0
	for _, corpo in liquid:bodies() do
		-- Only what stands near the face moves it: the deeper its top, the less.
		local tocca = exp(-corpo.deep / 11)
		local dentro, eraDentro = corpo.under, corpo.under_was
		if tocca > 0.03 and (dentro > 0 or eraDentro > 0) then
			local giu = math.clamp(dentro - eraDentro, -9, 9) * 0.13
			local via = math.clamp(corpo.x - corpo.x_was, -8, 8) * 0.085 * min(1, max(dentro, eraDentro) / 18)
			spinta(self, corpo.x, corpo.reach + 3, giu * tocca, via * tocca)
		end
	end
	for _, goccia in liquid:drops() do
		if goccia.lands > prima and goccia.lands <= ora then
			spinta(self, goccia.x, 3, min(0.35, 0.22 * goccia.weight), 0)
		end
	end
	for i, s in self.spinte do
		passo:set("u" .. tostring(i - 1), s[1], s[2], s[3] * fatta[5], s[4] * fatta[5])
	end
	da(self, passo, "o", "urti", #self.spinte)
	self.spinte = {}
end

local function colori(liquid: any, specie: number): { number }
	if specie == 0 then
		local c = liquid:average_colour()
		local r, g, b = 0.3, 0.5, 0.9
		if c ~= nil then
			local alto = max(c.red, c.green, c.blue, 0.01) / 0.8
			r, g, b = c.red / alto, c.green / alto, c.blue / alto
		end
		return { r + (1 - r) * 0.25, g + (1 - g) * 0.25, b + (1 - b) * 0.25, r * 0.45, g * 0.45, b * 0.45 }
	end
	local tutti = liquid:colours()
	local tanto, caldo = tutti[1], tutti[1]
	for _, c in tutti do
		if c.red * 0.2126 + c.green * 0.7152 + c.blue * 0.0722 > caldo.red * 0.2126 + caldo.green * 0.7152 + caldo.blue * 0.0722 then
			caldo = c
		end
	end
	return { tanto.red, tanto.green, tanto.blue, caldo.red, caldo.green, caldo.blue }
end

function Onde.on_player_burned(self: any, _x: number, _y: number, burn: any)
	if burn.source == "acid" then
		self.brucia = self:updates()
	end
end

function Onde.draw_liquid(self: any, liquid: any)
	comincia(self)
	local specie = specie_di(liquid:kind())
	-- Maridia's glass tube keeps the water out of its air, and lets it in as it bursts: that water is left to the one that draws the tube.
	if specie == nil or not self:base_draws() or string.find(self:room():name(), "glass_tunnel", 1, true) ~= nil then
		self.faccia = nil
		self.disegna = -10
		self:draw_base()
		return
	end
	if liquid:lies_below_room() then
		self.faccia = nil
		return
	end
	self.disegna, self.specie = self:updates(), specie
	local faccia, livello = floor(liquid:surface()), floor(liquid:level())
	-- What rests within the room's top row of tiles fills the room, and has no face.
	local aperta = (if specie == 0 then livello else faccia) > 16
	self.faccia = if aperta then faccia else nil
	muove(self, liquid, specie)
	local pen = self:pen("liquido")
	da(self, pen, "l", "specie", specie)
	da(self, pen, "l", "surface", faccia)
	da(self, pen, "l", "surfaced", if aperta then 1 else 0)
	da(self, pen, "l", "steady", if self:shows("reduced_motion") then 1 else 0)
	da(self, pen, "l", "mare", self.mare)
	if self.tinte == nil then
		self.tinte = colori(liquid, specie)
	end
	local t = self.tinte
	if specie == 0 then
		da(self, pen, "l", "shallow", t[1], t[2], t[3], 1)
		da(self, pen, "l", "deep", t[4], t[5], t[6], 1)
		da(self, pen, "l", "darkens", if self:shows("lighting") then 1 else 0)
	else
		da(self, pen, "l", "body", t[1], t[2], t[3], 1)
		da(self, pen, "l", "hot", t[4], t[5], t[6], 1)
		if specie == 2 then
			da(self, pen, "l", "burning", if self.brucia ~= nil and self:updates() - self.brucia <= 1 then 1 else 0)
		end
	end
	local come = liquid:splashing()
	if come ~= nil then
		da(self, pen, "l", "splash_crown", come.crown)
		da(self, pen, "l", "splash_drops", come.drops)
		da(self, pen, "l", "splash_jet", if come.jets then 1 else 0)
		da(self, pen, "l", "splash_cools", if come.cools then 1 else 0)
	end
	for i, s in liquid:splashes() do
		da(self, pen, "l", "splash" .. tostring(i - 1), s.x, s.at, 0, s.high)
		da(self, pen, "l", "crossing" .. tostring(i - 1), s.along, s.reach)
	end
	da(self, pen, "l", "rings_until", liquid:splashes_until())
	if liquid:way_until() >= self:time() - 1 then
		for i, p in liquid:way() do
			da(self, pen, "l", "trail" .. tostring(i - 1), p.x, p.y, p.at, p.speed)
		end
	end
	da(self, pen, "l", "trail_until", liquid:way_until())
	local lei = self:room():player():body()
	da(self, pen, "l", "player", lei.x, lei.y, lei.x + lei.width, lei.y + lei.height)
	local f = self.fulmine
	da(self, pen, "l", "folgore", if f ~= nil then f.x else 0, faccia, if f ~= nil then vivo(f.eta, self:shows("soft_flashes")) else 0)
	local vista = self:room():view()
	local cima = if aperta then max(vista.y, faccia - SOPRA) else vista.y
	-- Within the room: past its sides, where a wide display shows only the dark, there is nothing to hold it.
	local da_x, a_x = max(vista.x, 0), min(vista.x + vista.width, self:room():width())
	if cima < vista.y + vista.height and da_x < a_x then
		pen:rect(da_x, cima, a_x - da_x, vista.y + vista.height - cima)
	end
end

-- Its splashes are thrown on the moving face, in the place of the game's plain ones.
local function sua(self: any): boolean
	return self.disegna ~= nil and self:updates() - self.disegna <= 1 and not self:shows("reduced_motion")
end

function Onde.draw_diving_splash(self: any, _e: any)
	if not (sua(self) and self.specie == 0) then
		self:draw_base()
	end
end

function Onde.draw_lava_spray(self: any, _e: any)
	if not (sua(self) and self.specie ~= 0) then
		self:draw_base()
	end
end

function Onde.draw(self: any)
	comincia(self)
	local lampo, rami = self:pen("lampo"), self:pen("rami")
	local f = self.fulmine
	lampo:set_shown(f ~= nil)
	rami:set_shown(f ~= nil)
	if f == nil then
		return
	end
	local quanto = vivo(f.eta, self:shows("soft_flashes"))
	local vista = self:room():view()
	-- The sky lights up behind the rocks.
	lampo:rect(vista.x, vista.y, vista.width, vista.height, 0.46, 0.52, 0.86, 0.13 * quanto)
	for _, p in f.cielo do
		local forte = p[3] * quanto
		lampo:rect(p[1] - 2, p[2], 5, 1, 0.40, 0.46, 1, 0.16 * forte)
		lampo:rect(p[1] - 1, p[2], 3, 1, 0.62, 0.70, 1, 0.45 * forte)
		if p[3] > 0.8 then
			lampo:rect(p[1], p[2], 1, 1, 0.97, 0.98, 1, forte)
		end
	end
	-- It spreads through the water from where it struck, and goes out from there too.
	local giunto = f.eta * 9
	for _, p in f.acqua do
		local via = abs(p[1] - f.x)
		if via <= giunto then
			local forte = p[3] * quanto * max(0.25, 1 - via / 120)
			if (p[1] * 7 + p[2] * 13 + f.eta // 2 * 5) % 9 ~= 0 then
				rami:rect(p[1] - 1, p[2], 3, 1, 0.16, 0.44, 1, 0.34 * forte)
				rami:rect(p[1], p[2] - 1, 1, 3, 0.16, 0.44, 1, 0.24 * forte)
				rami:rect(p[1], p[2], 1, 1, 0.62, 0.84, 1, forte)
			end
		end
	end
	for _, g in f.gocce do
		if self.faccia ~= nil and g.y < self.faccia then
			rami:rect(floor(g.x), floor(g.y), 1, 1, 0.82, 0.93, 1, 0.9)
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
Onde.on_cue = quiet(Onde.on_cue)
Onde.step = quiet(Onde.step)
Onde.on_player_burned = quiet(Onde.on_player_burned)
Onde.draw_liquid = quiet(Onde.draw_liquid)
Onde.draw_diving_splash = quiet(Onde.draw_diving_splash)
Onde.draw_lava_spray = quiet(Onde.draw_lava_spray)
Onde.draw = quiet(Onde.draw)

return Onde
