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

return Profondita
