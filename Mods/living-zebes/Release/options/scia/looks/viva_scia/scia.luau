--!strict
-- Keeps her last pictures while she moves fast, and draws them fading. None with REDUCED MOTION, nor where the game shows echoes of its own.
local Scia = {}

-- How many updates apart pictures are kept, and how many each lasts.
local EVERY, LASTS = 2, 11
-- How fast she must run and fall, in pixels an update, before she leaves any.
local RUNS, FALLS = 2.7, 4.2

local function leaves(player: any): number
	if player:does("boosting") or player:does("shinesparking") or player:does("crystal_flashing") then
		return 0
	elseif player:does("screw_attacking") then
		return 0.5
	elseif player:does("spin_jumping") then
		return 0.75
	end
	local across, down = player:speed()
	if player:on_ground() then
		return math.clamp((math.abs(across) - RUNS) / 2, 0, 0.6)
	end
	return math.clamp((down - FALLS) / 2, 0, 0.6)
end

function Scia.step(self: any)
	local kept = {}
	for _, one in self.kept or {} do
		one.age += 1
		if one.age < LASTS then
			table.insert(kept, one)
		end
	end
	self.kept = kept
	if self:shows("reduced_motion") or self:updates() % EVERY ~= 0 then
		return
	end
	local player = self:room():player()
	local strength = leaves(player)
	if strength <= 0 then
		return
	end
	for _, picture in player:pictures() do
		if string.find(picture:picture(), "samus/body", 1, true) == 1 then
			table.insert(kept, { picture = picture, age = 0, strength = strength })
		end
	end
end

function Scia.draw(self: any)
	local pen = self:pen("scia")
	for _, one in self.kept or {} do
		-- Not the one just kept: it lies where she is, and between two updates would show ahead of her.
		if one.age < 1 then
			continue
		end
		local left = 1 - one.age / LASTS
		pen:tint(0.18 + 0.3 * left, 0.5 + 0.3 * left, 1, 0.6 * left * left * one.strength)
		pen:picture_seen(one.picture)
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
Scia.step = quiet(Scia.step)
Scia.draw = quiet(Scia.draw)

return Scia
