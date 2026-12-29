--!strict
-- A station saves the game, and one more saving is written down with the rest.
local COUNT = require("code/salvataggi.luau")
local It = {}

function It.request_save(self)
	COUNT.one_more(self:room())
	self:base_request_save()
end

return It
