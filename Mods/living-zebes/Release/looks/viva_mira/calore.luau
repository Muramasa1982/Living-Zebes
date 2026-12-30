--!strict
-- How hot the cannon is: fired without a pause or charged for too long it glows, and left alone it lets off steam and cools.
local Calore = {}

-- A shot's heat, and what each pixel of its kick adds; how long a full charge is held before it heats, and how fast then.
local SHOT, HARDER, FULL, HELD, GATHERS = 0.034, 0.009, 45, 40, 1 / 170
-- How long it is left alone before it cools, and how fast; and how hot it has to have been to let off steam.
local RESTS, COOLS, STEAMS = 26, 1 / 120, 0.5

function Calore.fired(look: any, hard: number, full: boolean)
	-- One shot may be made of several, all of them in one update.
	if look.shot_at ~= look:updates() then
		look.shot_at = look:updates()
		look.heat = math.min((look.heat or 0) + SHOT + HARDER * hard + (if full then 0.08 else 0), 1)
		look.rested = 0
	end
end

function Calore.step(look: any)
	local heat = look.heat or 0
	look.rested = (look.rested or 0) + 1
	if look:room():player():charge_shown() ~= nil then
		look.gathered = (look.gathered or 0) + 1
		look.rested = 0
		if look.gathered > FULL + HELD then
			heat = math.min(heat + GATHERS, 1)
		end
	else
		look.gathered = 0
	end
	if look.rested > RESTS then
		if look.steams == nil and heat > STEAMS then
			look.steams = 0
		end
		heat = math.max(heat - COOLS, 0)
	else
		look.steams = nil
	end
	if heat <= 0.12 then
		look.steams = nil
	end
	look.heat = heat
end

-- The cannon shakes a pixel back and forth while a charge is held in it too long.
function Calore.shakes(look: any): number
	if (look.gathered or 0) > FULL + HELD and (look.heat or 0) > 0.3 and not look:shows("reduced_motion") then
		return if look:updates() % 4 < 2 then 1 else 0
	end
	return 0
end

-- What comes off it, at its muzzle and the way it points: steam to both sides at first and then rising, and drops of metal white-hot.
function Calore.gives_off(look: any, x: number, y: number, way_x: number, way_y: number)
	local heat = look.heat or 0
	local long = math.sqrt(way_x * way_x + way_y * way_y)
	if long == 0 then
		return
	end
	local on_x, on_y = way_x / long, way_y / long
	local steams = look.steams
	if steams ~= nil then
		look.steams = steams + 1
		local bursts = steams < 14
		if steams % (if bursts then 1 else 3) == 0 then
			for _, side in { -1, 1 } do
				local back = 1 + look:random() * 7
				local hard = if bursts then 1.3 + look:random() * 1.3 else 0.1 + look:random() * 0.3
				-- Out of both sides at once, and then only rising off it.
				if bursts or on_x * side < 0 or on_x == 0 then
					local face = look:room():liquid_surface()
					look:throw(if face ~= nil and y > face then "bolla" else "vapore", x - on_x * back - on_y * side * 3, y - on_y * back + on_x * side * 3, -on_y * side * hard + (look:random() - 0.5) * 0.5,
						on_x * side * hard - (if bursts then 0.1 else 0.25), { life = 22 + look:random_below(20), size = if bursts then 1 + look:random_below(2) else 1 })
				end
			end
		end
	elseif heat > 0.8 and look:updates() % 9 == 0 and look:random() < 0.7 then
		look:throw("brace", x - on_x * look:random() * 6, y + 3, (look:random() - 0.5) * 0.7, look:random() * 0.3)
	end
end

return Calore
