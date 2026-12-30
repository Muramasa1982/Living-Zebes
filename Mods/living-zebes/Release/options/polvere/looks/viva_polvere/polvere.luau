--!strict
local Polvere = {}

local function puff(look: any, x: number, y: number, count: number, across: number, up: number)
	local face = look:room():liquid_surface()
	-- In the water no dust rises.
	if look:shows("reduced_motion") or (face ~= nil and y > face + 4) then
		return
	end
	local ground = look:room():colours_at(math.floor(x), math.floor(y))[1] or { red = 0.5, green = 0.5, blue = 0.5 }
	local c = { red = ground.red * 0.6 + 0.3, green = ground.green * 0.6 + 0.3, blue = ground.blue * 0.6 + 0.3 }
	for i = 1, count do
		local side = if across ~= 0 then across elseif i % 2 == 0 then 1 else -1
		look:throw("sbuffo", x + side * look:random() * 8, y - 1 - look:random() * 2, side * (0.4 + look:random() * 1.7), -up * look:random(),
			{ colours = { c, { red = c.red * 0.8, green = c.green * 0.8, blue = c.blue * 0.8 } }, size = 1 + look:random_below(2) })
	end
end

function Polvere.on_player_landed(self: any, x: number, y: number, landing: any)
	if landing.speed > 1.5 then
		puff(self, x, y + 2, math.floor(4 + landing.speed * 2.2), 0, 0.5)
	end
end

function Polvere.on_player_wall_jumped(self: any, x: number, y: number, _jump: any)
	puff(self, x, y - 8, 7, 0, 0.8)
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
Polvere.on_player_landed = quiet(Polvere.on_player_landed)
Polvere.on_player_wall_jumped = quiet(Polvere.on_player_wall_jumped)

return Polvere
