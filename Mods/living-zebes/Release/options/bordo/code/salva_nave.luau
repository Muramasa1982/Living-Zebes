--!strict
-- The ship saves the game, and one more saving is written down with the rest.
local COUNT = require("code/salvataggi.luau")
local It = {}

function It.save(self)
	COUNT.one_more(self:room())
	self:base_save()
end

return It
