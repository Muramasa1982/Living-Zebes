--!strict
-- Where the picture behind the room is given depth, and where the room's water must be shown what is drawn after it.
local Profondita = {}

-- The rooms darkened by a picture that lies over all of them and under their water: nothing can be read there without losing it.
local DARKENED = { ["rooms/maridia/halfie_climb.room"] = true, ["rooms/maridia/east_cactus_alley.room"] = true, ["rooms/maridia/colosseum.room"] = true }

function Profondita.draw(self: any)
	local room = self:room()
	local wet, dark = room:liquid_surface() ~= nil, DARKENED[room:name()] == true
	self:pen("sfondo"):set_shown(not dark)
	self:pen("acqua"):set_shown(wet and not dark)
end


-- As the title's demos begin, the game sets this mod's files aside while the room still shows this look: it then goes dark until the next room.
local function told(self: any, ok: boolean, ...: any): ...any
	if ok then
		return ...
	end
	local wrong = (...)
	if string.find(tostring(wrong), "does not exist in the assets", 1, true) == nil then
		error(wrong, 0)
	end
	self.set_aside = true
	return
end

local function quiet(f: any): any
	return function(self: any, ...: any): ...any
		if self.set_aside then
			return
		end
		return told(self, pcall(f, self, ...))
	end
end
Profondita.draw = quiet(Profondita.draw)

return Profondita
