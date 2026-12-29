--!strict
-- Samus aiming any way round: her shots leave along the angle, from where her cannon ends at it. Without the button, all is as it was.
local STATO = require("code/mira_stato.luau")
local Arco = require("code/arco.luau")
local Samus = {}
local STEPS: { [string]: number } = { up = -2, diagonal_up = -1, forward = 0, diagonal_down = 1, down = 2 }

-- Whether she aims by the angle now, in the pose nearest it.
local function aims(self: any): boolean
	return STATO.on and STEPS[self:aim()] == STATO.step
end

local function side(self: any): number
	return if self:facing() == "left" then -1 else 1
end

function Samus.muzzle_point(self: any)
	local x, y = self:base_muzzle_point()
	if aims(self) then
		local across, down = Arco.moves(STATO.angle, STATO.step)
		x += math.floor(across * side(self) + 0.5)
		y += math.floor(down + 0.5)
	end
	return x, y
end

function Samus.on_fired(self: any, weapon: any, shots: any)
	self:base_on_fired(weapon, shots)
	if not aims(self) then
		return
	end
	local way = side(self)
	local turn = math.rad(STATO.angle - STATO.step * 45) * way
	local c, s = math.cos(turn), math.sin(turn)
	local mx, my = self:muzzle_point()
	self.sent = self.sent or {}
	for _, shot in shots do
		local vx, vy = shot:velocity()
		if vx ~= 0 or vy ~= 0 then
			local nx, ny = vx * c - vy * s, vx * s + vy * c
			shot:set_velocity(nx, ny)
			shot:set_launched_with(nx, ny)
			shot:set_lean(math.floor(math.deg(turn) + 0.5))
			local x, y = shot:position()
			local ox, oy = x - mx, y - my
			shot:set_position(mx + ox * c - oy * s, my + ox * s + oy * c)
			local long = math.sqrt(nx * nx + ny * ny)
			table.insert(self.sent, { shot = shot, x = nx / long, y = ny / long })
		end
	end
end

-- One that gains speed keeps to its line.
function Samus.after_state(self: any)
	self:base_after_state()
	if self.sent ~= nil then
		for i = #self.sent, 1, -1 do
			local one = self.sent[i]
			-- One that is gone is asked in vain, and let go of.
			local there, over = pcall(function()
				if one.shot:has_ended() then
					return true
				end
				local vx, vy = one.shot:velocity()
				local fast = vx * one.x + vy * one.y
				if fast > 0 and math.abs(vx * one.y - vy * one.x) > 0.02 then
					one.shot:set_velocity(one.x * fast, one.y * fast)
				end
				return false
			end)
			if not there or over then
				table.remove(self.sent, i)
			end
		end
	end
	-- What her looks show it by.
	local now = aims(self)
	if now or self.showed then
		local x, y = self:position()
		self:room():shows(if now then string.format("viva_mira %.1f %d", STATO.angle, STATO.step) else "viva_mira no", x, y)
	end
	self.showed = now
end

return Samus
