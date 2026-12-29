--!strict
-- Tells the look of her cannon's kick (looks/viva_mira) that a missile has left it: it sees her beams for itself. Nothing of play follows.
local Events = {}

local COUNTS: { [string]: string } = { missiles = "viva_missile", super_missiles = "viva_super_missile" }
local had: { [string]: number } = {}

function Events.step(room)
	local samus = room:player()
	for count, cue in COUNTS do
		local now = samus:amount(count)
		if had[count] ~= nil and now == had[count] - 1 then
			local x, y = samus:position()
			room:shows(cue, x, y)
		end
		had[count] = now
	end
end

return Events
