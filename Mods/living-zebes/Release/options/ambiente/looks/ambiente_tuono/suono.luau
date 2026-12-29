--!strict
-- Thunder, heard through the hull a while after the game's own lightning lit the sky: not after each, since one rolls longer than the next
-- takes to come. Where it rains with no lightning in sight, one now and then, far off.
local Tuono: { [string]: any } = {}

function Tuono.load_particle_rain(self: any, rain: any)
	self.rain = rain
	self:draw_base()
end

function Tuono.on_cue(self: any, cue: string, _x: number, _y: number)
	if string.sub(cue, 1, 11) == "bordo dati " then
		self.aboard, self.told, self.due, self.free, self.far = true, self:updates(), nil, self:updates() + 40, self:updates() + 700 + self:random_below(900)
	elseif string.sub(cue, 1, 11) == "bordo vedi " then
		self.told = self:updates()
	elseif cue == "bordo chiudi" then
		self.aboard = false
	end
end

function Tuono.step(self: any)
	if not self.aboard then
		return
	end
	local now = self:updates()
	if now - self.told > 30 then
		self.aboard = false
		return
	end
	local bright = self:room():colour_effect_brightness("crateria_lightning")
	if bright ~= nil then
		if bright > 0.6 and self.due == nil and now > self.free then
			self.due, self.loud = now + 45 + self:random_below(80), 0.7 + self:random() * 0.5
		end
	elseif self.rain ~= nil and self.rain:falls() and now > self.far then
		self.due, self.loud, self.far = now, 0.32 + self:random() * 0.2, now + 1500 + self:random_below(1800)
	end
	if self.due ~= nil and now >= self.due then
		self.due, self.free = nil, now + 480 + self:random_below(420)
		self:play_sound("nave_tuono_" .. (1 + self:random_below(3)), self.loud)
	end
end

return Tuono
