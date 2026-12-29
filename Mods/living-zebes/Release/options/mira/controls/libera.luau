--!strict
-- LIBERA: the cartridge's controls, but for the button that has her stand and aim any way round. The aim goes toward where the stick
-- points, quickly and smoothly; with keys, up and down turn it for as long as they are held, faster and faster.
local STATO = require("code/mira_stato.luau")
local Libera = {}

-- As steep as she aims with her feet on the ground, and off it, in degrees down; straight up anywhere.
local GROUND, AIR = 62, 90
local STANDS = { standing = true, crouching = true, running = true, moonwalking = true, landing = true, turning = true, wall_stopped = true, changing_posture = true }
local FLIES = { jumping = true, falling = true, spin_jumping = false }

local function free(self: any, inputs: any, situation: any): any
	local stick = inputs.stick
	local far = math.sqrt(stick.x * stick.x + stick.y * stick.y)
	local side = if situation.facing == "left" then -1 else 1
	if not STATO.on then
		-- It begins where she aims already.
		local from: { [string]: number } = { up = -90, diagonal_up = -45, diagonal_down = 45, down = 90 }
		self.angle, self.pace = from[situation.aim] or 0, 0
	end
	local want, turns = nil, nil
	if far > 0.35 then
		local across = stick.x * side
		-- Pointed behind her, she turns; nearly straight up or down, she stays as she faces.
		if across < -0.22 * far then
			turns = if side == 1 then "left" else "right"
			across = -across
		end
		want = math.deg(math.atan2(stick.y, math.max(across, 0)))
		self.pace = 0
	elseif far < 0.12 then
		local down = (if inputs.down.held then 1 else 0) - (if inputs.up.held then 1 else 0)
		if down == 0 then
			self.pace = 0
		else
			self.pace = math.min((self.pace or 0) + 0.12, 3)
			self.angle += down * (0.6 + self.pace)
		end
		if inputs.left.held and side == 1 then
			turns = "left"
		elseif inputs.right.held and side == -1 then
			turns = "right"
		end
	end
	if want ~= nil then
		local off = want - self.angle
		self.angle += if math.abs(off) < 0.7 then off else off * 0.34
	end
	self.angle = math.clamp(self.angle, -90, if situation.on_ground then GROUND else AIR)
	local step = math.clamp(math.floor(self.angle / 45 + 0.5), -2, if situation.on_ground then 1 else 2)
	-- Between two of her poses she keeps the one she is in a little longer, so that she never flutters between them.
	if STATO.on and step ~= STATO.step and math.abs(self.angle - STATO.step * 45) < 25 then
		step = STATO.step
	end
	STATO.on, STATO.angle, STATO.step = true, self.angle, step
	return { turns = turns, step = step }
end

function Libera.step(self: any, inputs: any, situation: any, _configuration: any): any
	local asked: { [string]: any } = {
		up = inputs.up, down = inputs.down, left = inputs.left, right = inputs.right,
		use_in_hand = inputs.attack, jump = inputs.jump, run = inputs.run, angle_up = inputs.angle_up, angle_down = inputs.angle_down,
		item_select = inputs.item_select, item_cancel = inputs.item_cancel,
		use_missile = inputs.missile, use_super_missile = inputs.super_missile, use_power_bomb = inputs.power_bomb, use_xray = inputs.xray, use_grapple = inputs.grapple,
	}
	local state = situation.state
	local may = situation.on_ground and STANDS[state] or not situation.on_ground and FLIES[state]
	if not inputs.free_aim.held or not may or situation.in_anothers_hands or situation.held_to_cartridge or situation.form == "crawling" then
		STATO.on = false
		return asked
	end
	local aim = free(self, inputs, situation)
	asked.up, asked.down, asked.left, asked.right, asked.angle_up, asked.angle_down, asked.run = false, false, false, false, false, false, false
	asked.stand_still = true
	if aim.turns ~= nil then
		asked[aim.turns] = true
	end
	if aim.step == -2 then
		asked.aim_up = true
	elseif aim.step == -1 then
		asked.angle_up = true
	elseif aim.step == 1 then
		asked.angle_down = true
	elseif aim.step == 2 then
		asked.down = true
	end
	return asked
end

return Libera
