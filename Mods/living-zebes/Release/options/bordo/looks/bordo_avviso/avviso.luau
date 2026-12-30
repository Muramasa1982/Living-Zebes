--!strict
-- What the ship's computer has to tell as she plays, in from the left at the foot of the view, held a while and out again, one after
-- another: an enemy met for the first time, a goal reached with its medal, a new plate of the art book.
local THINGS = require("looks/bordo/raccolta.luau")
local SAID = require("looks/bordo/inglese.luau").said
local Avviso = {}

local COMES, STAYS = 10, 130
local METALS = { { { 0.45, 0.22, 0.08 }, { 0.80, 0.46, 0.20 }, { 1, 0.74, 0.44 } }, { { 0.28, 0.33, 0.40 }, { 0.60, 0.68, 0.76 }, { 0.92, 0.97, 1 } }, { { 0.50, 0.33, 0.02 }, { 0.95, 0.72, 0.12 }, { 1, 0.95, 0.60 } } }
local FONT = "messages/lettering/text_font.json"

function Avviso.on_cue(self: any, cue: string, _x: number, _y: number)
	local kind, what = string.match(cue, "^bordo (%l+) (.+)$")
	if kind == "nuovo" or kind == "meta" or kind == "tavola" or kind == "somma" then
		self.told = self.told or {}
		table.insert(self.told, { kind, what })
		if #self.told == 1 then
			self.since = self:updates()
		end
	end
end

function Avviso.draw(self: any)
	if self.told == nil or #self.told == 0 then
		return
	end
	local age = self:updates() - self.since
	local kind, what = self.told[1][1], self.told[1][2]
	-- Several at once are told of more quickly.
	local stays = if #self.told > 1 then 75 elseif kind == "nuovo" then STAYS else STAYS + 40
	if age >= stays + COMES then
		table.remove(self.told, 1)
		self.since = self:updates()
		return
	end
	local head, name, metal, path = SAID(self, "bordo_nuovo"), what, nil, nil
	if kind == "meta" then
		local one = THINGS.medals[tonumber(what)]
		head, name, metal, path = SAID(self, "bordo_raggiunto"), SAID(self, "bordo_d" .. what), one[3], one[4]
	elseif kind == "tavola" then
		head, name = SAID(self, "bordo_nuovatav"), SAID(self, "bordo_w" .. what)
	elseif kind == "somma" then
		head, name = SAID(self, "bordo_gia"), what .. " " .. SAID(self, "bordo_obtav")
	end
	local before = if metal ~= nil then 26 elseif kind == "tavola" then 24 else 0
	local long = 8 * math.max(utf8.len(head) :: number, utf8.len(name) :: number) + 14 + before
	local view = self:room():view()
	local out = if age < COMES then 1 - age / COMES elseif age > stays then (age - stays) / COMES else 0
	local x, y = math.floor(view.x + 8 - (long + 10) * out * out), math.floor(view.y + view.height) - 34
	local pen = self:pen("piano")
	local edge = if metal ~= nil then METALS[metal][2] elseif kind == "tavola" then { 1, 0.76, 0.28 } else { 0.35, 1, 0.65 }
	pen:tint(1, 1, 1, 1)
	pen:rect(x, y, long, 24, 0.01, 0.06, 0.05, 0.85)
	pen:rect(x, y, 2, 24, edge[1], edge[2], edge[3], 1)
	pen:rect(x + 2, y, long - 2, 1, 0.16, 0.5, 0.4, 1)
	pen:rect(x + 2, y + 23, long - 2, 1, 0.16, 0.5, 0.4, 1)
	if metal ~= nil then
		-- Its medal, with a light that crosses it once.
		local m, glint = METALS[metal], age - COMES
		for row = 0, 21 do
			local d = row - 10.5
			local half = math.floor(math.sqrt(math.max(121 - d * d, 0)) + 0.5)
			local face = math.floor(math.sqrt(math.max(76 - d * d, 0)) + 0.5)
			local rim = if row < 8 then m[3] else m[2]
			pen:rect(x + 16 - half, y + 1 + row, half * 2, 1, rim[1], rim[2], rim[3], 1)
			if face > 0 then
				pen:rect(x + 16 - face, y + 1 + row, face * 2, 1, m[1][1], m[1][2], m[1][3], 1)
			end
			local at = glint * 2 - 11 - row
			if at > -half and at < half - 3 then
				pen:rect(x + 16 + at, y + 1 + row, 3, 1, 1, 1, 1, 0.55)
			end
		end
		pen:picture(path, x + 8, y + 4)
	elseif kind == "tavola" then
		-- A little picture in a frame.
		pen:rect(x + 6, y + 4, 20, 16, 1, 0.76, 0.28, 1)
		pen:rect(x + 7, y + 5, 18, 14, 0.03, 0.10, 0.16, 1)
		pen:rect(x + 19, y + 7, 3, 3, 1, 0.95, 0.7, 1)
		for k = 0, 5 do
			pen:rect(x + 12 - k, y + 12 + k, 1 + k * 2, 1, 0.20, 0.55, 0.45, 1)
			pen:rect(x + 19 - k, y + 13 + k, math.min(1 + k * 2, 6 + k), 1, 0.12, 0.38, 0.34, 1)
		end
		pen:rect(x + 6, y + 19, 20, 1, 1, 0.76, 0.28, 1)
	end
	pen:tint(edge[1] * 0.9, edge[2] * 0.95, edge[3], 1)
	pen:words(head, x + 7 + before, y + 4, FONT)
	-- The name is typed.
	pen:tint(0.85, 1, 0.92, 1)
	local shown = math.clamp((age - COMES) // 2, 0, utf8.len(name) :: number)
	pen:words(string.sub(name, 1, (utf8.offset(name, shown + 1) or #name + 1) - 1), x + 7 + before, y + 13, FONT)
	pen:tint(1, 1, 1, 1)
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
Avviso.on_cue = quiet(Avviso.on_cue)
Avviso.draw = quiet(Avviso.draw)

return Avviso
