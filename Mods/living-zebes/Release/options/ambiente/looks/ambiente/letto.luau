--!strict
-- A sound that goes on all the while she is aboard: two pieces of it, each a look of its own, take turns, one coming up as the other goes
-- down. What it is follows the weather of the place, which is the game's own.
local Letto = {}

function Letto.make(what: (any) -> string, second: boolean, lasts: number): any
	local Bed: { [string]: any } = {}

	function Bed.load_particle_rain(self: any, rain: any)
		self.rain = rain
		self:draw_base()
	end

	local function hush(self: any)
		if self.sounding ~= nil and self:updates() < self.ends then
			self:play_sound("nave_" .. self.sounding .. "_fine")
		end
		self.sounding = nil
	end

	function Bed.on_cue(self: any, cue: string, _x: number, _y: number)
		if string.sub(cue, 1, 11) == "bordo dati " then
			self.aboard, self.told, self.kind, self.turn = self:updates(), self:updates(), nil, 0
		elseif self.aboard ~= nil and string.sub(cue, 1, 11) == "bordo vedi " then
			self.told = self:updates()
		elseif cue == "bordo chiudi" then
			self.aboard = nil
			hush(self)
		end
	end

	function Bed.step(self: any)
		if self.aboard == nil then
			return
		end
		local now = self:updates()
		if now - self.told > 30 then
			self.aboard = nil
			hush(self)
			return
		end
		local kind = what(self)
		if kind ~= self.kind then
			-- The weather turned: what was heard goes down, and the other begins from its start.
			if self.kind ~= nil then
				if second then
					hush(self)
				end
				self.aboard = now
			end
			self.kind, self.turn = kind, 0
		end
		-- The two follow each other a little before the end of each.
		if now - self.aboard >= ((if second then 1 else 0) + self.turn * 2) * (lasts - 120) then
			self.turn += 1
			self.sounding, self.ends = kind, now + lasts
			self:play_sound("nave_" .. kind .. (if second then "_b" else "_a"))
		end
	end

	return Bed
end

return Letto
