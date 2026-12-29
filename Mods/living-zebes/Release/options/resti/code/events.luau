--!strict
-- What the remains' look cannot see for itself: where her shots end and where her bombs burst. It only looks on.
local Events = {}
local was: { [any]: { any } } = {}

function Events.step(room: any)
	local there = {}
	for _, shot in room:shots() do
		if shot:side() == "player" then
			local x, y = shot:position()
			local _, _, w, h = shot:area()
			local known = was[shot]
			if known == nil then
				local _, kinds = shot:hit()
				known = { x, y, w * h, kinds, false }
			end
			known[1], known[2] = x, y
			-- A bomb takes up more of the room as it bursts.
			if not known[5] and w * h > known[3] * 1.4 and string.find(known[4], "bomb") ~= nil then
				known[5] = true
				room:shows(if string.find(known[4], "power") ~= nil then "resti potente" else "resti bomba", x, y)
			end
			there[shot] = known
		end
	end
	for shot, known in was do
		if there[shot] == nil and not known[5] then
			local kinds = known[4]
			room:shows(if string.find(kinds, "missile") ~= nil then "resti missile" elseif string.find(kinds, "bomb") ~= nil then "resti bomba" else "resti colpo", known[1], known[2])
		end
	end
	was = there
end

return Events
