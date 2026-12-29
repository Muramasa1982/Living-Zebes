--!strict
-- Tells the look of her suit (looks/viva_mira) how little energy she has left, from when the alarm sounds. Nothing of play follows.
local Events = {}

local told, since = -1, 0

function Events.step(room)
	local samus = room:player()
	local energy = samus:amount("energy")
	local level = if energy <= 0 or energy > 30 then 0 elseif energy > 20 then 1 elseif energy > 10 then 2 else 3
	since += 1
	-- A room entered since has a look that has not been told.
	if level ~= told or level > 0 and since >= 20 then
		told, since = level, 0
		local x, y = samus:position()
		room:shows("viva_vita_" .. level, x, y)
	end
end

return Events
