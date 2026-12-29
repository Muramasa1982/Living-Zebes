--!strict
-- How far the end of her cannon goes from where the nearest of her five poses has it, for any angle between them, facing right: along the
-- line between the two poses' own ends, so that nothing leaps as one gives way to the next.
local ENDS = { [-2] = { 37, 10 }, [-1] = { 54, 16 }, [0] = { 48, 36 }, [1] = { 54, 43 }, [2] = { 39, 51 } }
local Arco = {}
function Arco.moves(angle: number, step: number): (number, number)
	local low = math.clamp(math.floor(angle / 45), -2, 1)
	local share = angle / 45 - low
	local a, b, own = ENDS[low], ENDS[low + 1], ENDS[step]
	return a[1] + (b[1] - a[1]) * share - own[1], a[2] + (b[2] - a[2]) * share - own[2]
end
return Arco
