--!strict
local Letto: any = require("looks/ambiente/letto.luau")
return Letto.make(function(self: any): string
	return if self.rain ~= nil and self.rain:falls() then "pioggia" else "vento"
end, false, 2880)
