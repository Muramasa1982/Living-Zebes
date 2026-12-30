--!strict
-- Her suit as it is about to give, from when the alarm of low energy sounds: sparks, a discharge across it, its light failing for a
-- moment, and smoke at the last. The less energy is left, the oftener.
local Allarme = {}

-- For each cue of code/events.luau: how many updates from one burst to the next, at least and at most.
local EVERY: { { number } } = { { 80, 130 }, { 45, 85 }, { 22, 50 } }
local FLICKERS = { 0.45, 0.45, 0, 0.55, 0.55, 0.55, 0, 0, 0.35, 0.35 }

function Allarme.told(look: any, cue: string): boolean
	local level = string.match(cue, "^viva_vita_(%d)$")
	if level == nil then
		return false
	end
	look.ail = tonumber(level) or 0
	return true
end

local function somewhere(look: any, body: any): (number, number)
	return body.x + body.width * (0.15 + 0.7 * look:random()), body.y + body.height * (0.08 + 0.72 * look:random())
end

function Allarme.step(look: any)
	local ail = look.ail or 0
	look.burst = (look.burst or 99) + 1
	if ail == 0 then
		look.waits = nil
		return
	end
	local body = look:room():player():body()
	local every = EVERY[ail]
	look.waits = (look.waits or 12) - 1
	if look.waits <= 0 then
		look.waits = every[1] + look:random_below(every[2] - every[1])
		look.burst = 0
		local x, y = somewhere(look, body)
		look.at_x, look.at_y = x, y
		for _ = 1, 4 + ail * 2 + look:random_below(3) do
			local way = look:random() * math.pi * 2
			local fast = 0.6 + look:random() * 1.7
			look:throw("scintilla", x, y, math.cos(way) * fast, math.sin(way) * fast - 0.9, { life = 12 + look:random_below(12) })
		end
	elseif look.burst > 14 and look:random() < 0.012 * ail then
		-- And a spark by itself, now and then.
		local x, y = somewhere(look, body)
		look:throw("scintilla", x, y, (look:random() - 0.5) * 1.6, -0.6 - look:random())
	end
	if ail >= 2 and look:updates() % (if ail == 3 then 11 else 23) == 0 then
		local back = if look:room():player():facing() == "right" then 0.1 else 0.9
		-- In the water nothing smokes: what burns in it goes up as bubbles.
		local face = look:room():liquid_surface()
		local kind = if face ~= nil and body.y + body.height * 0.25 > face then "bolla" else "fumo"
		look:throw(kind, body.x + body.width * back + (look:random() - 0.5) * 4, body.y + body.height * 0.25, (look:random() - 0.5) * 0.2, -0.35 - look:random() * 0.2)
	end
end

-- How much of her light has gone.
function Allarme.dims(look: any): number
	if (look.ail or 0) == 0 or look:shows("soft_flashes") then
		return 0
	end
	return FLICKERS[(look.burst or 99) + 1] or 0
end

-- The discharge: a crooked line of pixels over her, anew every two updates.
function Allarme.draw(look: any, pen: any)
	local burst = look.burst or 99
	if (look.ail or 0) == 0 or burst > 8 or look.at_x == nil then
		return
	end
	local body = look:room():player():body()
	local x, y = look.at_x, look.at_y
	x = math.clamp(x, body.x - 3, body.x + body.width + 3)
	y = math.clamp(y, body.y, body.y + body.height)
	local seed = math.floor(burst / 2) * 7 + math.floor(look.at_x)
	local to_left = seed % 2 == 0
	local across, down = if to_left then -1 else 1, if y > body.y + body.height / 2 then -1 else 1
	for i = 1, 14 + (look.ail or 0) * 5 do
		seed = (seed * 73 + 41) % 1009
		if seed % 5 == 0 then
			across = -across
		end
		if seed % 3 ~= 0 then
			x += across
		end
		if seed % 4 ~= 1 then
			y += down
		end
		-- White-hot in the middle of its life, blue about it.
		pen:rect(math.floor(x) - across, math.floor(y), 1, 1, 0.25, 0.55, 1, 0.75)
		pen:rect(math.floor(x), math.floor(y), 1, 1, if i % 5 == 0 then 0.55 else 0.92, if i % 5 == 0 then 0.85 else 1, 1, 1)
	end
	if not look:shows("soft_flashes") then
		pen:light(look.at_x, look.at_y, 46, 0.9 * (1 - burst / 9), 0.6, 0.85, 1)
	end
end

return Allarme
