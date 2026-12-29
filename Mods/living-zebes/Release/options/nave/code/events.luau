--!strict
-- What the ship's look (looks/viva_nave) cannot see for itself: where the ship is and what it is doing. It only looks on.
local Events = {}

function Events.step(room)
	for _, thing in room:objects() do
		if thing:data_file() == "objects/gunship.json" then
			local x, y = thing:position()
			room:shows("viva_nave " .. tostring(thing:phase()), x, y)
		end
	end
end

return Events
