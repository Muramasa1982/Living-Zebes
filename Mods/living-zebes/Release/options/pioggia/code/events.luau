--!strict
-- What the rain (looks/viva_pioggia) cannot see for itself: where the ship really is. It only looks on.
local Events = {}

function Events.step(room)
	for _, thing in room:objects() do
		if thing:data_file() == "objects/gunship.json" then
			local x, y = thing:position()
			room:shows("viva_pioggia nave", x, y)
		end
	end
end

return Events
