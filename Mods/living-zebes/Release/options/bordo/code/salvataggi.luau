--!strict
-- How many times the game has been saved: a fact for each, so that the saved game itself says so.
local Count = {}

function Count.of(room): number
	local n = 0
	while room:has_fact("bordo.v" .. (n + 1)) do
		n += 1
	end
	return n
end

function Count.one_more(room)
	room:record_fact("bordo.v" .. (Count.of(room) + 1))
end

return Count
