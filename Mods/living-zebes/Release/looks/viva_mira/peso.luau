--!strict
-- The weight of her body: she leans into a run, more the faster she goes, throws herself back as she stops, and gives at the knees
-- as she lands. Ideas from how she moves on the Game Boy Advance: a stop held for twelve updates, a landing in three.
local Peso = {}

local STOPS, LANDS = 14, 10

function Peso.landed(look: any, speed: number)
	if speed > 1.2 then
		look.lands = { age = 0, deep = math.clamp(math.floor(speed * 0.55 + 0.5), 1, 3) }
	end
end

function Peso.step(look: any)
	local player = look:room():player()
	local speed_x = player:speed()
	local facing = if player:facing() == "right" then 1 else -1
	local goes = speed_x * facing
	local runs = player:on_ground() and player:does("running")
	if look.lands ~= nil then
		look.lands.age += 1
		if look.lands.age >= LANDS or not player:on_ground() then
			look.lands = nil
		end
	end
	if runs and goes > 0.6 then
		look.ran = math.min((look.ran or 0) + 1, 60)
		look.fastest = math.max((look.fastest or 0) * 0.96, goes)
		look.stops = nil
		look.leans_to = if goes > 5 then 3 elseif goes > 2.2 or look.ran < 9 then 2 else 1
	else
		if (look.ran or 0) >= 12 and player:on_ground() and look.facing == facing then
			look.stops = { age = 0, hard = if (look.fastest or 0) > 3.4 then 3 else 2 }
		end
		look.ran, look.fastest, look.leans_to = 0, 0, 0
	end
	look.facing = facing
	if look.stops ~= nil then
		look.stops.age += 1
		if look.stops.age > STOPS or not player:on_ground() then
			look.stops = nil
		else
			local age = look.stops.age
			if look.stops.hard >= 3 and age < 9 and age % 2 == 1 and not look:shows("reduced_motion") then
				-- Her feet scrape the ground: a little of its dust.
				local body = player:body()
				local face = look:room():liquid_surface()
				look:throw(if face ~= nil and body.y + body.height > face + 2 then "bolla" else "striscio", body.x + body.width / 2 + facing * (4 + look:random() * 7), body.y + body.height - 1, facing * (0.5 + look:random() * 0.9), -0.15 - look:random() * 0.35, { life = 14 + look:random_below(12) })
			end
			look.leans_to = if age < 9 then -look.stops.hard elseif age < 12 then -1 else 0
		end
	end
	-- It moves a pixel at a time, quicker as she stops than as she sets off.
	local leans, to = look.leans or 0, look.leans_to or 0
	if not player:on_ground() then
		look.leans = 0
	elseif leans ~= to and (look:updates() % 2 == 0 or look.stops ~= nil) then
		look.leans = leans + (if to > leans then 1 else -1)
	end
end

-- How far her body goes, the way she faces and down.
function Peso.moves(look: any): (number, number)
	local down = 0
	if look.lands ~= nil then
		local age, deep = look.lands.age, look.lands.deep
		down = if age < 1 then 1 elseif age < 5 then deep elseif age < 8 then math.max(deep - 1, 1) else 1
	end
	return (look.leans or 0) * (if look:room():player():facing() == "right" then 1 else -1), down
end

return Peso
